"""Build development-only AI packages. No installation, release, or live API calls."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

from build_platforms import ROOT
from build_windows import add_publisher_options, game_version, publisher_options, sign_publisher, smoke_flags

OUT = ROOT/"test-output/ai-exports"
WIN_PRESET = "Windows – AI rozhovor"
PICO_PRESET = "PICO 4 – AI rozhovor"


def check_log(name, flag):
    text = (OUT/name).read_text(encoding="utf-8")
    if flag not in text:
        raise RuntimeError(f"Missing {flag} in {name}")


def measure(path):
    with path.open("rb") as f:
        digest = hashlib.file_digest(f,"sha256").hexdigest()
    return {"path":str(path),"bytes":path.stat().st_size,"sha256":digest}


def android_report(apk, sdk, ai):
    from test_pico import inspect_manifest
    manifest = inspect_manifest(apk,sdk,ai)
    return measure(apk) | manifest


def export(engine, preset, path, log, env=None):
    with log.open("w",encoding="utf-8") as output:
        result = subprocess.run(
            [str(engine),"--headless","--path",str(ROOT),"--export-debug",preset,str(path),"--quit"],
            cwd=ROOT,env=env,stdout=output,stderr=subprocess.STDOUT,timeout=720,
        )
    if result.returncode or not path.is_file():
        contents = log.read_text(encoding="utf-8",errors="replace")
        raise RuntimeError(f"{preset} export failed:\n{contents[-10000:]}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True)
    parser.add_argument("--target",choices=("windows","android","both"),default="both")
    parser.add_argument("--sdk",type=Path,default=Path(os.environ.get("LOCALAPPDATA","."))/"Android/Sdk")
    parser.add_argument("--jdk",type=Path,default=Path("C:/Program Files/Eclipse Adoptium/jdk-17.0.19.10-hotspot"))
    parser.add_argument("--comparison",action="store_true",help="Build a default APK locally for the size comparison")
    add_publisher_options(parser)
    args = parser.parse_args()
    publisher = publisher_options(parser, args)
    if publisher and args.target=="android":
        parser.error("Publisher signing applies only to the Windows executable")
    engine = args.godot.resolve(strict=True)
    OUT.mkdir(parents=True,exist_ok=True)
    manifest = OUT/"verification.json"
    report = json.loads(manifest.read_text(encoding="utf-8")) if manifest.is_file() else {}
    if args.target in {"windows","both"}:
        directory = OUT/"windows"
        directory.mkdir(exist_ok=True)
        binary = directory/"SPSSOL-Academy-Anglictina-AI.exe"
        export(engine,WIN_PRESET,binary,OUT/"windows-export.log")
        # Godot's own resource editing (modify_resources in the preset) puts the game icon into the EXE,
        # scaled to its fixed sizes (the regular EXE keeps all sizes of the ICO, 24 px included).
        import windows_identity
        icon_sizes = windows_identity.icon_sizes(binary)
        assert icon_sizes == [16, 32, 48, 64, 128, 256], icon_sizes
        signature = sign_publisher(binary, OUT, publisher) if publisher else None
        log = OUT/"windows-smoke.log"
        with log.open("w",encoding="utf-8") as output:
            result = subprocess.run([str(binary),"--headless","--audio-driver","Dummy","--","--test-world","--export-smoke","--ai-speech-smoke"],
                                    stdout=output,stderr=subprocess.STDOUT,cwd=OUT,timeout=170)
        if result.returncode:
            raise RuntimeError(f"Windows AI smoke exited with {result.returncode}\n"+log.read_text(encoding="utf-8",errors="replace")[-3000:])
        check_log(log.name,"EXPORT_SMOKE ai_speech=true")
        for flag in smoke_flags(game_version(), ai=True):
            check_log(log.name,flag)
        report["windows"] = measure(binary)
        report["windows"]["icon_sizes"] = icon_sizes
        if signature:
            report["windows"]["code_signing"] = signature
        report["windows"]["sidecar_bytes"] = sum(p.stat().st_size for p in directory.glob("*.dll"))
    if args.target in {"android","both"}:
        editor = engine.with_name(engine.name.replace("_console.exe",".exe"))
        if not editor.is_file(): editor = engine
        env = os.environ | {"JAVA_HOME":str(args.jdk),"ANDROID_HOME":str(args.sdk)}
        env["PATH"] = str(args.jdk/"bin")+os.pathsep+env["PATH"]
        apk = OUT/"SPSSOL-Academy-Anglictina-AI.apk"
        export(editor,PICO_PRESET,apk,OUT/"pico-ai-export.log",env)
        report["pico_ai"] = android_report(apk,args.sdk,True)
        if args.comparison:
            base = OUT/"SPSSOL-Academy-Anglictina-PICO4-offline.apk"
            export(editor,"PICO 4",base,OUT/"pico-offline-export.log",env)
            report["pico_offline"] = android_report(base,args.sdk,False)
            report["pico_ai_delta_bytes"] = apk.stat().st_size-base.stat().st_size
    manifest.write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
    print(json.dumps(report,indent=2))


if __name__ == "__main__":
    main()
