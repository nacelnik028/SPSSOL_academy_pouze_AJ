"""Shrnutí měření PicoBench z logcatu PICO (scripts/xr/PicoBench.gd).

python tools/pico_bench_report.py <logcat.txt> [--json výstup.json]

Logcat musí být ve formátu `adb logcat -v time` a obsahovat řádky hry
`ACADEMY_BENCH begin/end view=… variant=…` a systémové řádky `PxrMetric`
(FrmGpu, FrmCpu, FPS=x/72). Pro každý pohled a variantu vezme PxrMetric mezi
begin a end a vypíše medián FrmGpu, FrmCpu a FPS a podíl sekund s 72 FPS.
PICO vykresluje jen s nasazeným headsetem; sekundy s FPS=0 se vynechají.
"""
import argparse
import json
import re
import statistics
import sys
from datetime import datetime
from pathlib import Path

STAMP = re.compile(r'^(\d\d-\d\d \d\d:\d\d:\d\d\.\d+)')
BENCH = re.compile(r'ACADEMY_BENCH (begin|end) view=(\S+) variant=(\S+)')
METRIC = re.compile(r'PxrMetric.*?FPS=(\d+)/(\d+).*?FrmCpu=([\d.]+)ms,FrmGpu=([\d.]+)ms')


def stamp(line):
    match = STAMP.match(line)
    return datetime.strptime('2000-' + match.group(1), '%Y-%m-%d %H:%M:%S.%f') if match else None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('log', type=Path)
    parser.add_argument('--json', type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    metrics = []
    windows = []
    open_window = {}
    for line in args.log.read_text(encoding='utf-8', errors='replace').splitlines():
        when = stamp(line)
        if when is None:
            continue
        found = METRIC.search(line)
        if found:
            fps, target, cpu, gpu = int(found.group(1)), int(found.group(2)), float(found.group(3)), float(found.group(4))
            if fps > 0:
                metrics.append((when, fps, target, cpu, gpu))
            continue
        found = BENCH.search(line)
        if found:
            key = (found.group(2), found.group(3))
            if found.group(1) == 'begin':
                open_window[key] = when
            elif key in open_window:
                windows.append((key[0], key[1], open_window.pop(key), when))
    rows = []
    for view, variant, start, end in windows:
        inside = [m for m in metrics if start < m[0] <= end]
        if not inside:
            continue
        rows.append({
            'view': view, 'variant': variant, 'seconds': len(inside),
            'gpu_ms_median': round(statistics.median(m[4] for m in inside), 2),
            'cpu_ms_median': round(statistics.median(m[3] for m in inside), 2),
            'fps_median': statistics.median(m[1] for m in inside),
            'full_rate_share': round(sum(1 for m in inside if m[1] >= m[2] - 1) / len(inside), 2),
        })
    print('| Pohled | Varianta | Sekund | FrmGpu medián | FrmCpu medián | FPS medián | Podíl ≥ 71 FPS |')
    print('|---|---|---:|---:|---:|---:|---:|')
    for row in rows:
        print(f"| {row['view']} | {row['variant']} | {row['seconds']} | {row['gpu_ms_median']:.2f} ms | {row['cpu_ms_median']:.2f} ms | {row['fps_median']} | {row['full_rate_share']:.0%} |")
    if args.json:
        args.json.write_text(json.dumps(rows, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
