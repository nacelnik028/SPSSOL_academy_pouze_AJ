"""Export the existing game with official Godot templates and verify deliverables."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILDS = ROOT / "build"
LOGS = ROOT / "test-output" / "platform-build"


def replace_verified(candidate, target):
    # Windows scanners can briefly retain an APK after signature verification.
    # Retry only the atomic replacement; never delete the previous artifact.
    for attempt in range(20):
        try:
            candidate.replace(target)
            return
        except PermissionError:
            if attempt == 19:
                raise
            time.sleep(0.25)


def run(command, name, *, cwd=ROOT, env=None, timeout=900, clean=True):
    log = LOGS / (name + ".log")
    flags = {"creationflags": subprocess.CREATE_NO_WINDOW} if os.name == "nt" else {}
    with log.open("w", encoding="utf-8") as output:
        result = subprocess.run([str(x) for x in command], cwd=cwd, env=env,
                                stdout=output, stderr=subprocess.STDOUT, timeout=timeout, **flags)
    content = log.read_text(encoding="utf-8", errors="replace")
    if result.returncode or (clean and re.search(r"(?m)^(SCRIPT ERROR:|ERROR:|WARNING:)", content)):
        raise RuntimeError(f"{name}: exit {result.returncode}\n{content[-6000:]}")
    print(f"{name}: PASS", flush=True)
    return content


def configure_android(sdk, jdk, templates):
    for required in [sdk / "platform-tools/adb.exe", jdk / "bin/java.exe", templates / "android_source.zip"]:
        if not required.exists():
            raise FileNotFoundError(f"Required Android tool: {required}")
    settings = Path(os.environ["APPDATA"]) / "Godot/editor_settings-4.7.tres"
    content = settings.read_text(encoding="utf-8-sig")
    for key, value in {"export/android/java_sdk_path": jdk, "export/android/android_sdk_path": sdk}.items():
        line = key + " = " + json.dumps(value.as_posix())
        pattern = r"^" + re.escape(key) + r" = .*$"
        content = re.sub(pattern, lambda _: line, content, flags=re.M) if re.search(pattern, content, re.M) else content + "\n" + line + "\n"
    settings.write_text(content, encoding="utf-8")
    android = ROOT / "android"
    build = android / "build"
    if not (build / "build.gradle").exists():
        build.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(templates / "android_source.zip") as archive:
            archive.extractall(build)
        (android / ".build_version").write_text(templates.name, encoding="utf-8")
    (android / ".gdignore").touch()
    environment = os.environ.copy()
    environment.update(JAVA_HOME=str(jdk), ANDROID_HOME=str(sdk))
    environment["PATH"] = str(jdk / "bin") + os.pathsep + environment["PATH"]
    return environment


def checksum(path):
    with path.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    return {"file": path.relative_to(ROOT).as_posix(), "bytes": path.stat().st_size, "sha256": digest}


def record_pico_build(apk, version, verification):
    source_files = [ROOT / "project.godot", ROOT / "export_presets.cfg"]
    for folder in ["scripts", "scenes", "data", "assets"]:
        source_files += sorted(path for path in (ROOT / folder).rglob("*") if path.is_file())
    info = {"engine": version, "export": "Android ARM64 signed Debug", "artifact": checksum(apk),
            "source_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
            "sources": [checksum(path) for path in source_files], "verification": verification,
            "hardware_tracking": "NOT TESTED", "pico_72_fps": "NOT MEASURED"}
    normalized=sorted([{'file':item['file'],'sha256':item['sha256']} for item in info['sources']],key=lambda item:item['file'])
    info['source_manifest_sha256']=hashlib.sha256(json.dumps(normalized,sort_keys=True,separators=(',',':')).encode()).hexdigest()
    (apk.parent / "BUILD_INFO.json").write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")


def verify_windows(exe, embedded=False):
    # Run the actual release executable from an unrelated folder, with all DLLs.
    results = {}
    pack=exe.with_suffix(".pck")
    if embedded:
        from build_windows import embedded_pack
        embedded_pack(exe.read_bytes())
    elif not pack.is_file() or pack.read_bytes()[:4]!=b"GDPC": raise RuntimeError("The Windows package requires its external .pck")
    prefix="portable-" if embedded else ""
    with tempfile.TemporaryDirectory(prefix="SPSSOL-Academy-Anglictina-Windows.zip." if embedded else "academy-standalone-") as folder:
        isolated = Path(folder)
        if embedded:
            # Explorer extracts only the clicked EXE from a ZIP. Reproduce that
            # exact dependency boundary, with no neighbouring pack or project.
            shutil.copy2(exe,isolated/exe.name)
        else:
            for source in exe.parent.iterdir():
                if source.is_file(): shutil.copy2(source, isolated / source.name)
        game_exe=isolated/exe.name
        workdir=isolated/"unrelated working directory"
        workdir.mkdir()
        for graphical in [False, True]:
            name = prefix+("native-graphical" if graphical else "native-headless")
            if embedded and graphical:
                renamed=isolated/"Anglictina portable.exe"
                game_exe.rename(renamed); game_exe=renamed
            game_log = LOGS / (name + "-game.log")
            command = [game_exe, "--log-file", game_log]
            if not graphical: command += ["--headless"]
            command += ["--", "--test-world", "--export-smoke"]
            run(command, name, cwd=workdir, timeout=60)
            content = game_log.read_text(encoding="utf-8")
            from build_windows import game_version, smoke_flags
            for expected in smoke_flags(game_version(), ai=False):
                if expected not in content: raise RuntimeError(f"Missing native evidence: {expected}")
            if re.search(r"(?m)^(SCRIPT ERROR:|ERROR:|WARNING:)", content): raise RuntimeError(content)
            results[name] = "PASS"
        if embedded:
            if list(isolated.rglob("*.pck")): raise RuntimeError("EXE-only verification must not have any external PCK")
            results["exe_only_in_zip_temp"]= "PASS"
            results["renamed_executable"]= "PASS"
    return results


def import_project(engine, project, log_name, environment):
    # Importing can normalize away explicit XR defaults required by Vendors.
    # Preserve the authored configuration, including those false values.
    config=project/"project.godot"
    original=config.read_bytes()
    try: run([engine,"--headless","--editor","--path",project,"--import"],log_name,env=environment)
    finally: config.write_bytes(original)


def export_windows(engine, exe, environment, portable_exe=None):
    # PC VR uses Godot's built-in OpenXR. The vendor GDExtension is needed by
    # the Android exporter/runtime only. Stage the same sources without this
    # Android dependency, including its early desktop hand-tracking warning.
    with tempfile.TemporaryDirectory(prefix="academy-pc-export-") as folder:
        project=Path(folder)
        for name in ["assets","data","scenes","scripts"]: shutil.copytree(ROOT/name,project/name)
        shutil.copy2(ROOT/"project.godot",project/"project.godot")
        preset=(ROOT/"export_presets.cfg").read_text(encoding="utf-8").split("[preset.1]",1)[0]
        # This optional Release pipeline intentionally also prepares an external-PCK variant.
        preset=preset.replace("binary_format/embed_pck=true","binary_format/embed_pck=false")
        (project/"export_presets.cfg").write_text(preset,encoding="utf-8")
        import_project(engine,project,"windows-import",environment)
        run([engine,"--headless","--path",project,"--export-release","Windows Desktop",exe,"--quit"],"windows-export",env=environment)
        if portable_exe is not None:
            portable_exe.parent.mkdir(parents=True,exist_ok=True)
            portable_preset=preset.replace("binary_format/embed_pck=false","binary_format/embed_pck=true")
            if portable_preset==preset: raise RuntimeError("Expected an external-PCK base export preset")
            (project/"export_presets.cfg").write_text(portable_preset,encoding="utf-8")
            run([engine,"--headless","--path",project,"--export-release","Windows Desktop",portable_exe,"--quit"],"windows-portable-export",env=environment)
    stale=exe.parent/"libgodotopenxrvendors.dll"
    if stale.exists(): stale.unlink()
    pack=exe.with_suffix(".pck")
    if not pack.is_file(): raise RuntimeError("Windows export did not produce its PCK")
    version=run([engine,"--version"],"windows-engine-version").strip()
    official=Path(os.environ["APPDATA"])/"Godot/export_templates"/".".join(version.split(".")[:4])/"windows_release_x86_64.exe"
    if exe.read_bytes()!=official.read_bytes(): raise RuntimeError("The executable must match the unmodified official export template")


def package_windows(portable_exe):
    destination=portable_exe.parent
    for source in [ROOT/"README.md",ROOT/"GODOT-LICENSE.txt",ROOT/"NAVOD_PICO4.md",ROOT/"SPUSTENI-WINDOWS.txt"]:
        shutil.copy2(source,destination/source.name)
    shutil.copytree(ROOT/"docs",destination/"docs",dirs_exist_ok=True)
    shutil.copytree(ROOT/"addons/godotopenxrvendors",destination/"licenses/OpenXR-Vendors",
                    ignore=shutil.ignore_patterns(".bin",".gitignore","*.gdextension*","*CHANGES*"),dirs_exist_ok=True)
    (destination/"SHA256SUMS.txt").write_text(checksum(portable_exe)["sha256"]+"  "+portable_exe.name+"\n",encoding="utf-8")
    archive=BUILDS/"SPSSOL-Academy-Anglictina-Windows.zip"
    staged_archive=archive.with_suffix(".zip.tmp")
    with zipfile.ZipFile(staged_archive,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as output:
        for source in destination.rglob("*"):
            if source.is_file():
                if source.suffix.lower()==".pck": raise RuntimeError("The portable download must not depend on a separate PCK")
                output.write(source,source.relative_to(destination))
    with zipfile.ZipFile(staged_archive) as zipped:
        if zipped.testzip() is not None: raise RuntimeError("Windows ZIP CRC failed")
        if hashlib.sha256(zipped.read(portable_exe.name)).hexdigest()!=checksum(portable_exe)["sha256"]: raise RuntimeError("The ZIP contains a different executable")
        # Validate precisely the single file Explorer extracts when clicked.
        with tempfile.TemporaryDirectory(prefix="academy-zip-extract-") as folder:
            target=Path(folder)/portable_exe.name
            with zipped.open(portable_exe.name) as source, target.open("wb") as output: shutil.copyfileobj(source,output)
            results=verify_windows(target,embedded=True)
    results["zip_crc"]= "PASS"
    # Replace the previous download only after the new EXE-only launch passes.
    staged_archive.replace(archive)
    return archive,results


def verify_apk(apk, sdk, environment, ai=False):
    tools = sdk / "build-tools/36.1.0"
    signature=run([tools / "apksigner.bat", "verify", "--verbose", "--print-certs", apk], "apk-signature", env=environment)
    certificate="3449ce02012b69d3d0b9d19eea1706521e290fac48ab7ff1d5d20bea8c003997"
    if certificate not in signature.lower(): raise RuntimeError("APK signing certificate changed")
    preset=(ROOT/"export_presets.cfg").read_text(encoding="utf-8")
    version_code=int(re.search(r"version/code=(\d+)",preset).group(1))
    version_name=re.search(r'version/name="([^"]+)"',preset).group(1)
    game_version=re.search(r'^config/version="([^"]+)"',(ROOT/'project.godot').read_text(encoding='utf-8'),re.M).group(1)
    if game_version!=version_name: raise RuntimeError('Displayed game version differs from APK version/name')
    # aapt on Windows cannot reliably decode a Unicode absolute argv path.
    badging = run([tools / "aapt.exe", "dump", "badging", apk.name], "apk-badging", cwd=apk.parent)
    if "native-code: 'arm64-v8a'" not in badging: raise RuntimeError("APK must be ARM64 only")
    package = "cz.academy.anglictina.ai" if ai else "cz.academy.anglictina"
    label = "SPŠSOL Academy – Angličtina AI" if ai else "SPŠSOL Academy – Angličtina"
    for expected in [f"package: name='{package}'", f"versionCode='{version_code}'", f"versionName='{version_name}'", f"application-label:'{label}'"]:
        if expected not in badging: raise RuntimeError("Unexpected APK identity: " + expected)
    with zipfile.ZipFile(apk) as archive:
        if archive.testzip() is not None: raise RuntimeError("APK ZIP CRC failed")
        names = archive.namelist()
        for suffix in ["libgodot_android.so", "libopenxr_loader.so", "libgodotopenxrvendors.so"]:
            if not any(name.endswith(suffix) for name in names): raise RuntimeError("Missing " + suffix)
    text = run([tools / "aapt.exe", "dump", "xmltree", apk.name, "AndroidManifest.xml"], "apk-manifest", cwd=apk.parent)
    for expected in ["IMMERSIVE_HMD", "pvr.app.type", '"vr"', '"OpenXR"']:
        if expected not in text: raise RuntimeError("Missing PICO manifest entry: " + expected)
    for forbidden in ["EYE_TRACKING", "FACE_TRACKING", "Enterprise"]:
        if forbidden in text: raise RuntimeError("Unexpected hardware requirement: " + forbidden)
    # Hardware is explicitly unavailable in this stage. Verification never
    # installs or queries unrelated Android devices; use the hardware checklist.
    device_result = "NOT RUN: verification was off-device"
    return {"signature": "PASS", "certificate_sha256":certificate,"zip_crc": "PASS", "arm64_and_openxr_manifest": "PASS", "version_code": version_code, "version_name": version_name, "device": device_result}



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--sdk", type=Path, default=Path(os.environ.get("LOCALAPPDATA", "")) / "Android/Sdk")
    parser.add_argument("--jdk", type=Path, default=Path("C:/Program Files/Eclipse Adoptium/jdk-17.0.19.10-hotspot"))
    parser.add_argument("--verify-only", action="store_true", help="Verify and package the already exported binaries")
    platforms = parser.add_mutually_exclusive_group()
    platforms.add_argument("--windows-only",action="store_true",help="Build Windows downloads and preserve the existing PICO artifact")
    platforms.add_argument("--pico-only",action="store_true",help="Build and verify PICO without changing any Windows artifacts")
    args = parser.parse_args()
    engine = args.godot.resolve(strict=True)
    LOGS.mkdir(parents=True, exist_ok=True)
    for platform in (["pico4"] if args.pico_only else ["windows", "pico4"]): (BUILDS / platform).mkdir(parents=True, exist_ok=True)
    (BUILDS / ".gdignore").touch()
    version = run([engine, "--version"], "engine-version").strip()
    templates = Path(os.environ["APPDATA"]) / "Godot/export_templates" / ".".join(version.split(".")[:4])
    environment = os.environ.copy() if args.windows_only else configure_android(args.sdk.resolve(), args.jdk.resolve(), templates)
    if not args.verify_only and not args.windows_only:
        import_project(engine,ROOT,"import",environment)
    if args.pico_only:
        apk = BUILDS / "pico4/SPSSOL-Academy-Anglictina-PICO4.apk"
        candidate = apk if args.verify_only else apk.with_suffix(".candidate.apk")
        android_engine = engine.with_name(engine.name.replace("_console.exe", ".exe"))
        if not android_engine.exists(): android_engine = engine
        if not args.verify_only:
            run([android_engine, "--headless", "--path", ROOT, "--export-debug", "PICO 4", candidate, "--quit"], "pico4-export", env=environment)
        android = verify_apk(candidate, args.sdk.resolve(), environment)
        if candidate != apk:
            replace_verified(candidate, apk)
            record_pico_build(apk, version, android)
        manifest = BUILDS / "VERIFICATION.json"
        report = json.loads(manifest.read_text(encoding="utf-8")) if manifest.exists() else {"engine": version}
        same_apk = any(item.get("sha256") == checksum(apk)["sha256"] for item in report.get("artifacts", []))
        report["pico4"] = {**(report.get("pico4", {}) if same_apk else {}), **android}
        report["artifacts"] = [item for item in report.get("artifacts", []) if item.get("file") != checksum(apk)["file"]] + [checksum(apk)]
        manifest.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        print(json.dumps({"artifact": checksum(apk), "pico4": android}, indent=2))
        return
    exe = BUILDS / "windows/SPSSOL-Academy-Anglictina.exe"
    apk = BUILDS / "pico4/SPSSOL-Academy-Anglictina-PICO4.apk"
    portable_exe=BUILDS/"windows-portable/SPSSOL-Academy-Anglictina.exe"
    if not args.verify_only: export_windows(engine,exe,environment,portable_exe)
    windows = verify_windows(exe)
    # The Windows console launcher can keep waiting for pipes inherited by
    # Gradle's daemon after the actual editor has exited. Run the editor binary
    # directly with explicit log handles for this subprocess.
    android_engine=engine.with_name(engine.name.replace("_console.exe",".exe"))
    if not android_engine.exists(): android_engine=engine
    if not args.verify_only and not args.windows_only:
        run([android_engine, "--headless", "--path", ROOT, "--export-debug", "PICO 4", apk, "--quit"], "pico4-export", env=environment)
    previous_path=BUILDS/"VERIFICATION.json"
    previous=json.loads(previous_path.read_text(encoding="utf-8")) if previous_path.exists() else {}
    android = previous.get("pico4",{}) if args.windows_only else verify_apk(apk, args.sdk.resolve(), environment)
    if not args.windows_only and not args.verify_only: record_pico_build(apk, version, android)
    archive,portable_results=package_windows(portable_exe)
    pack=exe.with_suffix(".pck")
    (exe.parent/"SHA256SUMS.txt").write_text("\n".join(checksum(path)["sha256"]+"  "+path.name for path in [exe,pack])+"\n",encoding="utf-8")
    report = {"engine": version, "windows": windows, "portable_windows":portable_results,"pico4": android,
              "hardware_tracking": "NOT TESTED", "pico_72_fps": "NOT MEASURED",
              "windows_distribution":{"primary_download":"single EXE with embedded project data","embedded_pck":True,"folder_variant":"build/windows with external PCK and unmodified official runtime","authenticode":"UNSIGNED; no signing certificate available","smartscreen":"Unknown-publisher warnings may remain; no reputation bypass or security settings changed"},
              "artifacts": [checksum(exe), checksum(pack), checksum(portable_exe), checksum(archive)]+([checksum(apk)] if apk.exists() else [])}
    if previous_path.exists():
        # EXE stays identical between releases; PCK identifies this game's build.
        if any(item.get("sha256")==checksum(pack)["sha256"] for item in previous.get("artifacts",[])):
            packaged=previous.get("windows",{}).get("packaged_tests")
            if packaged: report["windows"]["packaged_tests"]=packaged
        if any(item.get("sha256")==checksum(portable_exe)["sha256"] for item in previous.get("artifacts",[])):
            for key in ["packaged_tests","defender_custom_scan"]:
                if key in previous.get("portable_windows",{}): report["portable_windows"][key]=previous["portable_windows"][key]
    (BUILDS / "VERIFICATION.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
