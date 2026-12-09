"""Run desktop regressions against the actual Godot resources inside the PICO APK.

Android libraries, headset startup, tracking and FPS still require a real PICO.
Only native Android extension discovery is disabled in the temporary desktop pack.
"""
import argparse
import hashlib
import json
from pathlib import Path
import platform
import re
import os
import subprocess
import tempfile
import zipfile

from test_windows import ROOT, run, isolate_test
from build_windows import game_version as source_version, smoke_flags


def inspect_manifest(apk, sdk, ai):
    aapt = max((sdk/"build-tools").glob("*/aapt.exe"),key=lambda p: tuple(map(int,re.findall(r"\\d+",p.parent.name))))
    output = subprocess.check_output([str(aapt),"dump","badging",str(apk)],text=True,encoding="utf-8",errors="replace")
    permission = ["android.permission."+name for name in ("INTERNET","RECORD_AUDIO") if f"android.permission.{name}" in output]
    package = re.search(r"package: name='([^']+)'",output).group(1)
    expected = "cz.academy.anglictina.ai" if ai else "cz.academy.anglictina"
    if package!=expected or len(permission)!=(2 if ai else 0):
        raise RuntimeError("Unexpected AI/standard package identity or permission profile")
    with zipfile.ZipFile(apk) as archive:
        names = set(archive.namelist())
        options = {item for item in names if item.startswith("assets/ai_runtime/")}
        libraries = {f"lib/arm64-v8a/{name}" for name in ("libacademy_speech.so","libonnxruntime.so","libsherpa-onnx-c-api.so")}
        models = {f"assets/ai_runtime/models/{name}" for name in ("whisper.bin","jenny.onnx","lexicon.txt","tokens.txt")}
        verified = options and models.issubset(names) and libraries.issubset(names)
        if ai and not verified or not ai and (options or libraries & names):
            raise RuntimeError("Unexpected offline speech models or native libraries in APK")
        payload = sum(archive.getinfo(name).compress_size for name in libraries | models if name in names)
    return {"package":package,"permissions":permission,"speech_payload_compressed_bytes":payload}


def verify_ai_resources(engine, apk, sdk):
    manifest = inspect_manifest(apk,sdk,True)
    with tempfile.TemporaryDirectory(prefix="academy-ai-apk-") as directory:
        temporary = Path(directory)
        pack = temporary/"apk-ai-resources.zip"
        with zipfile.ZipFile(apk) as android, zipfile.ZipFile(pack,"w") as desktop:
            catalogs = ('data/english/conversations.json', 'data/english/conversation_audio.json',
                        'data/knowledge/english_notion.json')
            for name in catalogs:
                if android.read('assets/'+name) != (ROOT/name).read_bytes():
                    raise RuntimeError('Outdated AI APK data: '+name)
            for entry in android.infolist():
                if entry.is_dir() or not entry.filename.startswith("assets/"): continue
                name = entry.filename.removeprefix("assets/")
                if name==".godot/extension_list.cfg":
                    desktop.writestr(name,"res://ai_runtime/academy_speech.gdextension\n")
                else: desktop.writestr(name,android.read(entry))
        libraries = temporary/"ai_runtime/windows"
        libraries.mkdir(parents=True)
        for path in (ROOT/"ai_runtime/windows").glob("*.dll"):
            (libraries/path.name).write_bytes(path.read_bytes())
        log = ROOT/"test-output/ai-exports/pico-ai-model-smoke.log"
        log.parent.mkdir(parents=True,exist_ok=True)
        if not run([engine,"--headless","--audio-driver","Dummy","--path",temporary,"--main-pack",pack,
                    "--","--test-world","--export-smoke","--ai-speech-smoke"],temporary,log):
            raise RuntimeError("PC smoke on APK assets failed")
        evidence = log.read_text(encoding="utf-8")
        if "EXPORT_SMOKE ai_speech=true" not in evidence:
            raise RuntimeError("Speech smoke did not run on the APK models")
        for flag in smoke_flags(source_version(), ai=True):
            if flag not in evidence:
                raise RuntimeError('Missing AI APK smoke evidence: '+flag)
        controllers_log = log.with_name("pico-ai-controllers-smoke.log")
        if not run([engine,"--headless","--audio-driver","Dummy","--path",temporary,"--main-pack",pack,
                    "--script",ROOT/"tests/pico_controllers.gd"],temporary,controllers_log):
            raise RuntimeError("Controller models or inputs in APK did not pass")
    print(json.dumps(manifest))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', required=True, type=Path)
    parser.add_argument('--apk', type=Path, default=ROOT / 'build/pico4/SPSSOL-Academy-Anglictina-PICO4.apk')
    parser.add_argument("--ai",action="store_true",help="Verify AI APK manifest and run its models via the Windows bridge")
    parser.add_argument("--sdk",type=Path,default=Path(os.environ.get("LOCALAPPDATA","."))/"Android/Sdk")
    parser.add_argument("--manifest-only",action="store_true")
    args = parser.parse_args()
    engine = args.godot.resolve(strict=True)
    apk = args.apk.resolve(strict=True)
    if args.manifest_only:
        print(json.dumps(inspect_manifest(apk,args.sdk,args.ai)))
        return
    if args.ai:
        verify_ai_resources(engine,apk,args.sdk)
        return
    inspect_manifest(apk,args.sdk,False)
    info = json.loads((apk.parent / 'BUILD_INFO.json').read_text(encoding='utf-8'))
    with apk.open('rb') as source:
        digest = hashlib.file_digest(source, 'sha256').hexdigest()
    if digest != info['artifact']['sha256']:
        raise RuntimeError('APK differs from its build record')
    for item in info['sources']:
        with (ROOT / item['file']).open('rb') as source:
            if hashlib.file_digest(source, 'sha256').hexdigest() != item['sha256']:
                raise RuntimeError('APK source snapshot is outdated: ' + item['file'])
    game_version = re.search(r'^config/version="([^"]+)"', (ROOT / 'project.godot').read_text(encoding='utf-8'), re.M).group(1)
    logs = ROOT / 'test-output/pico-package'
    logs.mkdir(parents=True, exist_ok=True)
    results = {'current_source_snapshot': True}
    with tempfile.TemporaryDirectory(prefix='academy-pico-pack-') as folder:
        temporary = Path(folder)
        pack = temporary / 'apk-resources.zip'
        with zipfile.ZipFile(apk) as android, zipfile.ZipFile(pack, 'w') as desktop:
            if android.testzip() is not None:
                raise RuntimeError('APK CRC failed')
            for entry in android.infolist():
                if not entry.filename.startswith('assets/') or entry.is_dir():
                    continue
                name = entry.filename.removeprefix('assets/')
                data = android.read(entry)
                if name == '.godot/extension_list.cfg':
                    data = b''
                desktop.writestr(name, data)
            # These are raw packaged JSON files, not files from the checkout.
            for name in ['data/english/conversations.json', 'data/english/conversation_audio.json',
                         'data/knowledge/english_notion.json']:
                if android.read('assets/' + name) != (ROOT / name).read_bytes():
                    raise RuntimeError('Outdated packaged catalog: ' + name)
        results['packaged_catalogs_match'] = True
        for graphical in [False, True]:
            name = 'desktop_resources_graphical' if graphical else 'desktop_resources_headless'
            command = [engine, '--main-pack', pack, '--audio-driver', 'Dummy']
            command += ['--rendering-method', 'gl_compatibility'] if graphical else ['--headless']
            command += ['--', '--test-world', '--export-smoke']
            # The headset always draws with the PICO profile. Since 2.4.6 the APK carries
            # only its textures (*_mobile.jpg) and lightmaps, so the window runs with it too.
            if graphical: command.append('--pico-profile')
            log = logs / (name + '.log')
            # The APK carries ETC2/ASTC room textures and ASTC HDR lightmaps for the
            # headset; a desktop GPU has neither, so Godot converts them with a
            # warning. Only those warnings are expected here; on the PICO the
            # formats are native.
            expected_warnings = [r'^WARNING: Image format ETC2_RGBA?8 not supported by hardware, converting to RGBA8\.$',
                                 r'^WARNING: Image format ASTC_4x4_HDR not supported by hardware, converting to RGBAHalf\.$'] if graphical else []
            results[name] = run(command, temporary, log, allowed=expected_warnings)
            output = log.read_text(encoding='utf-8')
            for expected in smoke_flags(game_version, ai=False):
                if expected not in output:
                    raise RuntimeError('Missing packaged smoke evidence: ' + expected)
        # Suites may extend shared helpers (e.g. model_gallery -> network_helpers):
        # copy every test with res://tests/ redirected to this folder.
        # Only script references move (a test may check that res://tests/ is absent),
        # and screenshot folders go to a writable folder (res:// is read-only here).
        shots = temporary / 'shots'
        shots.mkdir(exist_ok=True)
        for path in (ROOT / 'tests').glob('*.gd'):
            text = isolate_test(path.read_text(encoding='utf-8'), 'pico')
            text = re.sub(r'(extends\s+|preload\(|load\()"res://tests/', lambda match: match.group(1) + '"' + temporary.as_posix() + '/', text)
            text = re.sub(r'''res://docs/ui-review/[^"']*/''', shots.as_posix() + '/', text)
            (temporary / path.name).write_text(text, encoding='utf-8')
        for path in (ROOT / 'tests').glob('*.json'):
            (temporary / path.name).write_bytes(path.read_bytes())
        for name in ['package_content', 'conversation_model', 'conversation_content', 'conversation_world', 'pause_repair',
                     'xr_modes', 'pico_vr', 'vr_keyboard', 'vr_menu_overlay', 'vr_teleport', 'vr_scroll', 'vr_comfort', 'save_background']:
            script = temporary / (name + '.gd')
            command = [engine, '--headless', '--audio-driver', 'Dummy', '--main-pack', pack, '--script', script, '--']
            if name == 'conversation_world':
                command += ['--verify-packaged']
            if name in ['package_content', 'conversation_content']:
                command += [f'--reference={ROOT.as_posix()}']
            if name == 'package_content':
                command += [f'--inventory-out={(logs/"inventory.json").as_posix()}']
            results[name] = run(command, temporary, logs / (name + '.log'))
    report = {'apk_sha256': digest, 'runtime': platform.system() + ' Godot with actual APK resources',
              'android_native_runtime': 'NOT RUN: requires an authorized PICO headset', 'results': results}
    (logs / 'results.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    if not all(results.values()):
        raise SystemExit(1)
    manifest = ROOT / 'build/VERIFICATION.json'
    verification = json.loads(manifest.read_text(encoding='utf-8'))
    if not any(item.get('sha256') == digest for item in verification['artifacts']):
        raise RuntimeError('Tested APK is missing from the distribution manifest')
    verification['pico4']['desktop_resource_tests'] = report
    manifest.write_text(json.dumps(verification, indent=2) + '\n', encoding='utf-8')
    print('PICO PACKAGE RESOURCES PASS: ' + digest, flush=True)


if __name__ == '__main__':
    main()
