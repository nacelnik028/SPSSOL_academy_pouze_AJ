"""Install, launch and observe the PICO APK on a connected, authorized headset.

Collects `adb logcat` output of the game for a fixed time and summarises the
ACADEMY_PERF lines (FPS, worst frame, draw calls) plus any Godot script errors.
Real frame rates exist only while someone wears the headset: without it the
runtime keeps the session idle and frames are not rendered.

  python tools/pico_device_check.py --install --seconds 90
"""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = 'cz.academy.anglictina'
ACTIVITY = PACKAGE + '/com.godot.game.GodotAppLauncher'
PERF = re.compile(r'ACADEMY_PERF fps=([\d.]+) worst_ms=([\d.]+) process_ms=([\d.]+) physics_ms=([\d.]+) draw=(\d+) objects=(\d+) primitives=(\d+)')


def adb(executable, *arguments, check=True, timeout=120):
    result = subprocess.run([str(executable), *arguments], capture_output=True, text=True,
                            encoding='utf-8', errors='replace', timeout=timeout)
    if check and result.returncode:
        raise RuntimeError(f'adb {" ".join(arguments)} failed:\n{result.stdout}\n{result.stderr}')
    return result.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--adb', type=Path, default=Path(os.environ.get('LOCALAPPDATA', '')) / 'Android/Sdk/platform-tools/adb.exe')
    parser.add_argument('--apk', type=Path, default=ROOT / 'build/pico4/SPSSOL-Academy-Anglictina-PICO4.apk')
    parser.add_argument('--install', action='store_true', help='adb install -r (keeps the player data)')
    parser.add_argument('--seconds', type=int, default=60)
    parser.add_argument('--out', type=Path, default=ROOT / 'test-output/pico-device')
    args = parser.parse_args()
    devices = [line.split() for line in adb(args.adb, 'devices', '-l').splitlines()[1:] if line.strip()]
    ready = [line for line in devices if len(line) > 1 and line[1] == 'device']
    if len(ready) != 1:
        raise SystemExit(f'Expected exactly one authorized headset, found: {devices}')
    serial = ready[0][0]
    model = adb(args.adb, '-s', serial, 'shell', 'getprop', 'ro.product.model').strip()
    args.out.mkdir(parents=True, exist_ok=True)
    report = {'serial_suffix': serial[-4:], 'model': model, 'os': adb(args.adb, '-s', serial, 'shell', 'getprop', 'ro.build.display.id').strip()}
    if args.install:
        started = time.time()
        report['install'] = adb(args.adb, '-s', serial, 'install', '-r', str(args.apk), timeout=600).strip().splitlines()[-1]
        report['install_seconds'] = round(time.time() - started, 1)
    package = adb(args.adb, '-s', serial, 'shell', 'dumpsys', 'package', PACKAGE)
    report['installed_version'] = dict(re.findall(r'(versionCode|versionName)=(\S+)', package))
    adb(args.adb, '-s', serial, 'shell', 'am', 'force-stop', PACKAGE)
    adb(args.adb, '-s', serial, 'logcat', '-c')
    launched = time.time()
    adb(args.adb, '-s', serial, 'shell', 'am', 'start', '-n', ACTIVITY)
    time.sleep(args.seconds)
    log = adb(args.adb, '-s', serial, 'logcat', '-d', '-v', 'time', 'godot:V', 'GodotXR:V', 'AndroidRuntime:E', 'DEBUG:F', '*:S')
    pid = adb(args.adb, '-s', serial, 'shell', 'pidof', PACKAGE, check=False).strip()
    report['observed_seconds'] = round(time.time() - launched, 1)
    report['process_running'] = bool(pid)
    if pid:
        memory = adb(args.adb, '-s', serial, 'shell', 'dumpsys', 'meminfo', PACKAGE, check=False)
        total = re.search(r'TOTAL PSS:\s+(\d+)', memory) or re.search(r'TOTAL\s+(\d+)', memory)
        report['memory_pss_mib'] = round(int(total.group(1)) / 1024) if total else None
    (args.out / 'logcat.txt').write_text(log, encoding='utf-8')
    samples = [tuple(float(value) for value in match.groups()) for match in PERF.finditer(log)]
    report['perf_samples'] = len(samples)
    if samples:
        report['fps_min'] = min(sample[0] for sample in samples)
        report['fps_avg'] = round(sum(sample[0] for sample in samples) / len(samples), 1)
        report['worst_frame_ms_max'] = max(sample[1] for sample in samples)
        report['draw_calls_max'] = int(max(sample[4] for sample in samples))
    report['vr_initialized'] = 'VR initialized' in log
    report['script_errors'] = [line for line in log.splitlines() if re.search(r'SCRIPT ERROR|USER ERROR|ERROR:', line)][:40]
    report['native_crash'] = 'Fatal signal' in log or ' F DEBUG ' in log or 'FATAL EXCEPTION' in log
    (args.out / 'report.json').write_text(json.dumps(report, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == '__main__':
    main()
