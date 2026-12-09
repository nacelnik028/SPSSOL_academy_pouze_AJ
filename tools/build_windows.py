"""Build and verify the standalone Windows Debug EXE with the matching official template."""
import argparse
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]


def embedded_pack(binary):
    if binary[:2] != b'MZ':
        raise ValueError('Expected a Windows executable with an embedded Godot pack')
    pe = struct.unpack_from('<I', binary, 0x3c)[0]
    if binary[pe:pe + 4] != b'PE\0\0' or struct.unpack_from('<H', binary, pe + 4)[0] != 0x8664:
        raise ValueError('Expected a Windows x86_64 PE executable')
    count = struct.unpack_from('<H', binary, pe + 6)[0]
    optional_size = struct.unpack_from('<H', binary, pe + 20)[0]
    sections = pe + 24 + optional_size
    # Authenticode appends a certificate table, after up to seven alignment
    # bytes. The game pack still ends before that table, not at the EXE's EOF.
    security_entry = pe + 24 + 112 + 4 * 8
    certificate_start, certificate_size = struct.unpack_from('<II', binary, security_entry)
    pack_end = len(binary)
    if certificate_start or certificate_size:
        if not certificate_start or certificate_size < 8 or certificate_start + certificate_size != len(binary):
            raise ValueError('Invalid Authenticode certificate table')
        for padding in range(8):
            candidate = certificate_start - padding
            if binary[candidate - 4:candidate] == b'GDPC' and not any(binary[candidate:certificate_start]):
                pack_end = candidate
                break
        else:
            raise ValueError('Embedded pack footer not found before Authenticode signature')
    if binary[pack_end - 4:pack_end] != b'GDPC':
        raise ValueError('Embedded pack footer not found')
    pack_size = struct.unpack_from('<Q', binary, pack_end - 12)[0]
    pack_start = pack_end - 12 - pack_size
    if pack_start <= sections + 40 * count or binary[pack_start:pack_start + 4] != b'GDPC':
        raise ValueError('Invalid embedded pack footer')
    for index in range(count):
        entry = sections + 40 * index
        if binary[entry:entry + 8].rstrip(b'\0') in [b'pck', b'.pck']:
            raw_size, raw_start = struct.unpack_from('<II', binary, entry + 16)
            if not raw_start <= pack_start < raw_start + 8 or raw_start + raw_size > len(binary):
                raise ValueError('Invalid embedded pack PE section')
            return entry, raw_start, pack_start, pack_size
    raise ValueError('Embedded pack PE section not found')


def sign_debug(executable, logs):
    if os.name != 'nt':
        raise ValueError('Local debug signing requires Windows')
    original = executable.read_bytes()
    original_pack = embedded_pack(original)
    report = logs / 'windows-debug-signature.json'
    signing_env = os.environ.copy()
    # PowerShell 7's inherited module paths can break Windows PowerShell 5.1.
    signing_env.pop('PSModulePath', None)
    run(['powershell.exe', '-NoProfile', '-NonInteractive', '-File',
         ROOT / 'tools/Sign-WindowsDebug.ps1', '-ExePath', executable,
         '-ReportPath', report], logs / 'windows-debug-signing.log', env=signing_env)
    info = json.loads(report.read_text(encoding='utf-8-sig'))
    binary = executable.read_bytes()
    signed_pack = embedded_pack(binary)
    start, size = original_pack[2:]
    signed_start, signed_size = signed_pack[2:]
    if size != signed_size or original[start:start + size] != binary[signed_start:signed_start + signed_size]:
        raise ValueError('Signing changed embedded game content')
    verify_debug_signature(binary, info)
    info.pop('signed_content_base64')
    info['pe_digest_verified'] = True
    info['embedded_pck_sha256'] = hashlib.sha256(binary[signed_start:signed_start + signed_size]).hexdigest()
    report.write_text(json.dumps(info, indent=2) + '\n', encoding='utf-8')
    return info


def add_publisher_options(parser):
    parser.add_argument('--sign-thumbprint', help='Approved publisher certificate in the current user Windows My store')
    parser.add_argument('--timestamp-url', help='RFC 3161 timestamp URL from the signing provider')
    parser.add_argument('--signtool', type=Path, help='Windows SDK signtool.exe (defaults to PATH)')


def publisher_options(parser, args):
    if not args.sign_thumbprint:
        if args.timestamp_url or args.signtool:
            parser.error('--timestamp-url and --signtool require --sign-thumbprint')
        return None
    thumbprint = args.sign_thumbprint.replace(' ', '').upper()
    if os.name != 'nt' or not re.fullmatch(r'[0-9A-F]{40}', thumbprint):
        parser.error('Publisher signing requires Windows and a 40-digit certificate thumbprint')
    url = urlsplit(args.timestamp_url or '')
    if url.scheme not in ('https', 'http') or not url.hostname or url.username or url.password:
        parser.error('Supply the signing provider RFC 3161 URL through --timestamp-url')
    signtool = args.signtool or shutil.which('signtool.exe')
    if not signtool or not Path(signtool).is_file():
        parser.error('Install Windows SDK SignTool and pass its location through --signtool')
    return Path(signtool).resolve(), thumbprint, args.timestamp_url


def sign_publisher(executable, logs, options):
    signtool, thumbprint, timestamp_url = options
    original = executable.read_bytes()
    _, _, start, length = embedded_pack(original)
    signing_env = os.environ.copy()
    signing_env.pop('PSModulePath', None)
    signing_env['ACADEMY_SIGNING_CERT'] = thumbprint
    certificate = """
$ErrorActionPreference = 'Stop'
$cert = Get-Item -LiteralPath ('Cert:\\CurrentUser\\My\\' + $env:ACADEMY_SIGNING_CERT)
if (-not $cert.HasPrivateKey -or $cert.Subject -eq $cert.Issuer) {
    throw 'Select an issued publisher certificate with an accessible private key.'
}
"""
    powershell = ['powershell.exe', '-NoProfile', '-NonInteractive', '-Command']
    run(powershell + [certificate], logs / 'publisher-certificate.log', env=signing_env)
    with tempfile.TemporaryDirectory(prefix='academy-signing-', dir=executable.parent) as folder:
        signed = Path(folder) / executable.name
        shutil.copy2(executable, signed)
        run([signtool, 'sign', '/s', 'My', '/sha1', thumbprint, '/fd', 'SHA256',
             '/tr', timestamp_url, '/td', 'SHA256', signed], logs / 'publisher-sign.log')
        run([signtool, 'verify', '/pa', '/all', '/tw', '/v', signed], logs / 'publisher-verify.log')
        signing_env['ACADEMY_SIGNED_EXE'] = str(signed)
        signature = """
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'
$signature = Get-AuthenticodeSignature -LiteralPath $env:ACADEMY_SIGNED_EXE
if ($signature.Status -ne 'Valid' -or -not $signature.TimeStamperCertificate -or
    $signature.SignerCertificate.Thumbprint -ne $env:ACADEMY_SIGNING_CERT) {
    throw 'Windows could not verify the expected publisher signature and timestamp.'
}
@{
    status = [string]$signature.Status
    publisher = $signature.SignerCertificate.Subject
    signer_thumbprint = $signature.SignerCertificate.Thumbprint
    timestamp_authority = $signature.TimeStamperCertificate.Subject
} | ConvertTo-Json -Compress
"""
        report = json.loads(run(powershell + [signature], logs / 'publisher-authenticode.log', env=signing_env))
        binary = signed.read_bytes()
        _, _, signed_start, signed_length = embedded_pack(binary)
        if length != signed_length or original[start:start + length] != binary[signed_start:signed_start + signed_length]:
            raise ValueError('Signing changed embedded game content')
        report['embedded_pck_sha256'] = hashlib.sha256(binary[signed_start:signed_start + signed_length]).hexdigest()
        signed.replace(executable)
    return report


def smoke_flags(game_version, ai):
    """EXPORT_SMOKE lines of scripts/world/ExportSmoke.gd that every package must print."""
    feature = 'true' if ai else 'false'
    return ['EXPORT_SMOKE menu=menu page=menu', f'EXPORT_SMOKE game_version={game_version}',
            'EXPORT_SMOKE usability_menu=true', 'EXPORT_SMOKE world=world english=true inside=true',
            'EXPORT_SMOKE sealed=true', f'EXPORT_SMOKE ai_feature={feature} ai_runtime={feature}',
            *conversation_smoke_flags(), 'EXPORT_SMOKE return_menu=true saved=true']


def game_version():
    return re.search(r'^config/version="([^"]+)"', (ROOT/'project.godot').read_text(encoding='utf-8'), re.M).group(1)


def conversation_smoke_flags():
    catalog = json.loads((ROOT/'data/english/conversations.json').read_text(encoding='utf-8'))
    speech = json.loads((ROOT/'data/english/conversation_audio.json').read_text(encoding='utf-8'))
    count = len(catalog["conversations"])
    return [f"content_version={catalog['content_version']}", f"speech_clips={len(speech['lines'])*2}",
            f"conversation=true conversations={count} completed={count}"]


def verify_debug_signature(binary, info):
    # The CMS signature authenticates SpcIndirectDataContent. Confirm that its
    # SHA256 DigestInfo is the digest of this exact PE, excluding only checksum,
    # security-directory entry and the certificate table (Authenticode rules).
    pe = struct.unpack_from('<I', binary, 0x3c)[0]
    checksum = pe + 24 + 64
    security_entry = pe + 24 + 112 + 4 * 8
    certificate_start = struct.unpack_from('<I', binary, security_entry)[0]
    digest = hashlib.sha256(binary[:checksum] + binary[checksum + 4:security_entry]
                            + binary[security_entry + 8:certificate_start]).digest()
    # Confirm this layout's computed digest against the Windows-signed content;
    # templates with incompatible hashing layouts fail the comparison below.
    content = base64.b64decode(info['signed_content_base64'])
    sha256_digest_info = bytes.fromhex('3031300d060960864801650304020105000420') + digest
    if not info['cms_signature_verified'] or not content.endswith(sha256_digest_info):
        raise ValueError('Authenticode SHA256 does not match the signed executable')


def run(args, log, cwd=None, env=None, allowed=()):
    result = subprocess.run([str(x) for x in args], cwd=cwd, capture_output=True,
                            encoding='utf-8', errors='replace', timeout=300, env=env)
    output = result.stdout + result.stderr
    log.write_text(output, encoding='utf-8')
    diagnostics = [line for line in output.splitlines() if line.startswith(('SCRIPT ERROR:', 'ERROR:', 'WARNING:'))]
    if result.returncode or any(not any(re.fullmatch(pattern,line) for pattern in allowed) for line in diagnostics):
        raise RuntimeError(f'{log.name} failed (exit {result.returncode}):\n{output}')
    return output.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', required=True, type=Path)
    parser.add_argument('--template', type=Path, help='Official matching Windows x86_64 Debug template')
    parser.add_argument('--runner', type=Path, help='Wine executable for Linux verification')
    parser.add_argument('--sign-debug', action='store_true', help='Sign using a local self-signed Windows test certificate')
    parser.add_argument('--ai',action='store_true',help='Build the separate AI development package under test-output')
    add_publisher_options(parser)
    args = parser.parse_args()
    publisher = publisher_options(parser, args)
    if args.sign_debug and (publisher or args.ai):
        parser.error('--sign-debug is for the standard Windows build without a publisher certificate')
    if args.ai:
        command = [sys.executable,str(ROOT/'tools/build_ai_exports.py'),'--godot',str(args.godot),'--target','windows']
        if publisher:
            signtool, thumbprint, timestamp_url = publisher
            command += ['--signtool',str(signtool),'--sign-thumbprint',thumbprint,'--timestamp-url',timestamp_url]
        return subprocess.run(command,check=True).returncode
    engine = args.godot.resolve(strict=True)
    build = ROOT / 'build'
    build.mkdir(exist_ok=True)
    logs = ROOT / 'test-output'
    logs.mkdir(exist_ok=True)
    target = build / 'SPSSOL-Academy-Anglictina.exe'
    runner = [args.runner.resolve(strict=True)] if args.runner else []
    game_version=re.search(r'^config/version="([^"]+)"', (ROOT/'project.godot').read_text(encoding='utf-8'), re.M).group(1)
    version = run([engine, '--headless', '--version'], logs / 'windows-editor-version.log').split()[0]
    if args.template:
        template = args.template.resolve(strict=True)
    else:
        base = Path(os.environ['APPDATA']) / 'Godot' if os.name == 'nt' else Path(os.environ.get('XDG_DATA_HOME', str(Path.home()/'.local/share'))) / 'godot'
        template = base / 'export_templates' / '.'.join(version.split('.')[:4]) / 'windows_debug_x86_64.exe'
        template = template.resolve(strict=True)
    template_version = run(runner+[template, '--headless', '--version'], logs / 'windows-template-version.log').split()[0]
    if version != template_version:
        raise ValueError(f'Editor/template mismatch: {version} / {template_version}')
    with tempfile.TemporaryDirectory(prefix='academy-windows-build-') as tmp:
        temporary = Path(tmp).resolve()
        identity = None
        if os.name == 'nt':
            import windows_identity
            branded_template = temporary/'academy_debug_x86_64.exe'
            shutil.copy2(template, branded_template)
            windows_identity.apply(branded_template, game_version)
            template = branded_template
        project = temporary / 'project'
        project.mkdir()
        for folder in ['assets', 'data', 'scenes', 'scripts']:
            shutil.copytree(ROOT / folder, project / folder)
        # JSON whitespace is not game content. Compact only the isolated export
        # copy; preserve every key, ID, value and the authored source catalogues.
        # Keep a compact offline package without imposing a hosting size limit.
        for catalog in (project / 'data').rglob('*.json'):
            original = json.loads(catalog.read_text(encoding='utf-8-sig'))
            compact = json.dumps(original, ensure_ascii=False, separators=(',', ':'))
            if json.loads(compact) != original:
                raise ValueError('JSON export compaction changed content: ' + str(catalog))
            catalog.write_text(compact, encoding='utf-8')
        shutil.copy2(ROOT / 'project.godot', project / 'project.godot')
        preset = (ROOT / 'export_presets.cfg').read_text(encoding='utf-8-sig').split('[preset.1]',1)[0]
        preset = preset.replace('binary_format/embed_pck=false', 'binary_format/embed_pck=true')
        preset = preset.replace('[preset.0.options]', '[preset.0.options]\ncustom_template/debug='
                                + json.dumps(template.as_posix()) + '\ndebug/export_console_wrapper=0')
        (project / 'export_presets.cfg').write_text(preset, encoding='utf-8')
        authored=(project/'project.godot').read_bytes()
        run([engine, '--headless', '--editor', '--import', '--quit', '--path', project], logs / 'windows-build-import.log')
        (project/'project.godot').write_bytes(authored)
        run([engine, '--headless', '--path', project, '--script', ROOT / 'tools/compress_export_content.gd'], logs / 'windows-content-compression.log')
        result = temporary / 'SPSSOL-Academy-Anglictina.exe'
        # Godot's isolated, compressed export can retain editor resources at
        # process exit. The log keeps the diagnostics; the pack and runtime
        # below must still pass validation before replacing the output.
        export_cleanup = (
            r'WARNING: \d+ ObjectDB instances were leaked at exit \(run with `--verbose` for details\)\.',
            r'ERROR: \d+ resources still in use at exit \(run with --verbose for details\)\.',
        )
        run([engine, '--headless', '--path', project, '--export-debug', 'Windows Desktop', result, '--quit'],
            logs / 'windows-build-export.log', allowed=export_cleanup)
        signature = sign_publisher(result, logs, publisher) if publisher else None
        if args.sign_debug: signature = sign_debug(result, logs)
        binary = result.read_bytes()
        embedded_pack(binary)
        if os.name == 'nt':
            identity = windows_identity.read(result)
            assert identity['ProductName'] == identity['FileDescription'] == windows_identity.PRODUCT
            assert identity['FileVersion'] == identity['ProductVersion'] == game_version
            identity['icon_sizes'] = windows_identity.icon_sizes(result)
            assert identity['icon_sizes'] == [16, 24, 32, 48, 64, 128, 256], identity['icon_sizes']
        isolated=temporary/'EXE only with spaces'
        isolated.mkdir()
        renamed=isolated/'Datacenter Academy.exe'
        shutil.copy2(result,renamed)
        workdir=temporary/'unrelated working directory'
        workdir.mkdir()
        output=run(runner+[renamed,'--headless','--audio-driver','Dummy','--','--test-world','--export-smoke'], logs/'windows-build-smoke.log',cwd=workdir)
        for expected in smoke_flags(game_version, ai=False):
            if expected not in output: raise RuntimeError('Missing export evidence: '+expected)
        if list(isolated.glob('*.pck')): raise RuntimeError('Unexpected external pack')
        staged=target.with_suffix('.exe.tmp'); shutil.copy2(result,staged); staged.replace(target)
        # A leftover external PCK could shadow the newly embedded project.
        legacy_pack=target.with_suffix('.pck')
        if legacy_pack.exists():
            with tempfile.NamedTemporaryFile(prefix='obsolete-pack-',suffix='.bak',dir=build,delete=False) as archive:
                archive_name=Path(archive.name)
            shutil.move(legacy_pack,archive_name)
        info={'engine':version,'game_version':game_version,'export':'Windows x86_64 Debug','bytes':len(binary),
              'sha256':hashlib.sha256(binary).hexdigest(),'embedded_pck':True,
              'verification':'Wine headless EXE-only smoke' if runner else 'Native Windows headless EXE-only smoke',
              'native_windows_graphical_verified':False,'json_export':'lossless whitespace compaction + native Godot ZSTD container in isolated build copy'}
        if signature:
            info['code_signing'] = signature
        if identity:
            info['windows_identity'] = identity
        source_files=[ROOT/'project.godot',ROOT/'export_presets.cfg']
        for folder in ['assets','data','scenes','scripts']:
            source_files+=sorted(path for path in (ROOT/folder).rglob('*') if path.is_file())
        info['source_commit']=subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip()
        info['source_worktree_dirty']=bool(subprocess.check_output(['git','status','--porcelain','--','project.godot','export_presets.cfg','assets','data','scenes','scripts'],cwd=ROOT,text=True).strip())
        info['source_note']=('Local working source with uncommitted changes' if info['source_worktree_dirty'] else 'Committed source at source_commit')+'; file hashes identify the exact exported state.'
        info['sources']=[{'file':path.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()} for path in source_files]
        normalized=sorted(info['sources'],key=lambda item:item['file'])
        info['source_manifest_sha256']=hashlib.sha256(json.dumps(normalized,sort_keys=True,separators=(',',':')).encode()).hexdigest()
        (build/'BUILD_INFO.json').write_text(json.dumps(info,indent=2)+'\n',encoding='utf-8')
        sums=build/'SHA256SUMS'
        retained=[line for line in sums.read_text(encoding='utf-8').splitlines() if not line.endswith('  SPSSOL-Academy-Anglictina.exe')] if sums.exists() else []
        sums.write_text(info['sha256']+'  SPSSOL-Academy-Anglictina.exe\n'+'\n'.join(retained)+ ('\n' if retained else ''),encoding='utf-8')
        print(json.dumps(info,indent=2))


if __name__ == '__main__':
    main()
