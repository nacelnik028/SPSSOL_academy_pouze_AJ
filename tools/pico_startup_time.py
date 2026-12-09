"""Measure the cold start of the game on a connected PICO headset.

Each run force-stops the game, clears logcat, starts the launcher activity and
waits for the line "VR initialized" (GameShell.start_vr, printed after the
whole world, including rooms 01/02 and their surfaces, is built). The time is
taken from logcat epoch timestamps: ActivityManager "Start proc" of the game
process -> "VR initialized". Player data is never touched.

  python tools/pico_startup_time.py --runs 3 --label 2.3.5
"""
import argparse
import json
import os
from pathlib import Path
import re
import statistics
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = 'cz.academy.anglictina'
ACTIVITY = PACKAGE + '/com.godot.game.GodotAppLauncher'
STAMP = re.compile(r'^\s*(\d+\.\d+)')


def adb(executable, *arguments, timeout=60):
    return subprocess.run([str(executable), *arguments], capture_output=True, text=True,
                          encoding='utf-8', errors='replace', timeout=timeout).stdout


def one_run(executable, wait):
    adb(executable, 'shell', 'am', 'force-stop', PACKAGE)
    time.sleep(2)
    adb(executable, 'logcat', '-c')
    adb(executable, 'shell', 'am', 'start', '-n', ACTIVITY)
    deadline = time.time() + wait
    while time.time() < deadline:
        time.sleep(1)
        log = adb(executable, 'logcat', '-d', '-v', 'epoch', 'ActivityManager:I', 'godot:V', '*:S')
        start = next((line for line in log.splitlines() if 'Start proc' in line and PACKAGE in line), None)
        ready = next((line for line in log.splitlines() if 'VR initialized' in line), None)
        if start and ready:
            return round(float(STAMP.match(ready).group(1)) - float(STAMP.match(start).group(1)), 2)
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--adb', type=Path, default=Path(os.environ.get('LOCALAPPDATA', '')) / 'Android/Sdk/platform-tools/adb.exe')
    parser.add_argument('--runs', type=int, default=3)
    parser.add_argument('--wait', type=int, default=60)
    parser.add_argument('--label', default='current')
    parser.add_argument('--out', type=Path, default=ROOT / 'test-output/pico-startup')
    args = parser.parse_args()
    package = adb(args.adb, 'shell', 'dumpsys', 'package', PACKAGE)
    version = dict(re.findall(r'(versionCode|versionName)=(\S+)', package))
    times = [one_run(args.adb, args.wait) for _ in range(args.runs)]
    measured = [value for value in times if value is not None]
    report = {'label': args.label, 'installed_version': version, 'seconds': times,
              'median': statistics.median(measured) if measured else None}
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / f'startup-{args.label}.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
