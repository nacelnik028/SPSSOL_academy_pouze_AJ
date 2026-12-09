"""A/B čas snímku: střídavé běhy grafického testu učeben ve dvou kopiích projektu.

python tools/ab_frame_times.py --godot <console exe> --before test-output/ab-before [--after .]
       [--rooms 0304] [--runs 6] [--frames 480] [--variant gl_compatibility-pico] [--out soubor.json]
       [--before-args "--realtime-lighting --clean-rooms"] [--after-args "..."]

--before . s --before-args porovná v jedné kopii projektu vzhled s vypnutými novinkami
(přepínače hry, např. --realtime-lighting, --clean-rooms, --legacy-grade,
--procedural-furniture) proti výchozímu.

Spouští střídavě before, after, before, after… (každá kopie --runs krát) test
tests/quality_rooms_<rooms>.gd se snímky do test-output/ab-frames/ (žádné snímky
do docs/). Z řádků „QUALITY ROOMS … <pohled>: avg frame X ms, N draw calls“ spočítá
pro každý pohled medián, minimum a maximum. Střídání ruší vliv ohřevu GPU a
procesů na pozadí; jeden běh nic nedokazuje.
"""
import argparse
import json
import re
import statistics
import subprocess
from pathlib import Path

LINE = re.compile(r"QUALITY ROOMS \S+ (\S+) (\S+) (\S+): avg frame ([\d.]+) ms, (\d+) draw calls")
BUILD = re.compile(r"build (\d+) ms")
VARIANTS = {
    "forward_plus": [],
    "gl_compatibility": ["--rendering-method", "gl_compatibility"],
    "gl_compatibility-pico": ["--rendering-method", "gl_compatibility"],
}


def run(godot: str, project: Path, rooms: str, variant: str, frames: int, stage: str, extra=()):
    args = [godot, "--path", str(project)] + VARIANTS[variant] + ["--script", f"tests/quality_rooms_{rooms}.gd", "--",
            "--screenshots", "--dir=../../test-output/ab-frames", f"--stage={stage}", f"--frames={frames}"] + list(extra)
    if variant.endswith("-pico"):
        args.append("--pico-profile")
    out = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=900).stdout
    views = {}
    for match in LINE.finditer(out):
        views[match.group(3)] = {"ms": float(match.group(4)), "draw_calls": int(match.group(5))}
    build = BUILD.search(out)
    return views, int(build.group(1)) if build else None


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--before", required=True, type=Path)
    parser.add_argument("--after", default=Path("."), type=Path)
    parser.add_argument("--rooms", default="0304")
    parser.add_argument("--runs", default=6, type=int)
    parser.add_argument("--frames", default=480, type=int)
    parser.add_argument("--variant", default="gl_compatibility-pico", choices=sorted(VARIANTS))
    parser.add_argument("--out", type=Path)
    parser.add_argument("--before-args", default="", help="game switches of the before runs")
    parser.add_argument("--after-args", default="", help="game switches of the after runs")
    args = parser.parse_args()
    extra = {"before": args.before_args.split(), "after": args.after_args.split()}
    samples = {"before": {}, "after": {}}
    builds = {"before": [], "after": []}
    for index in range(args.runs):
        for side, project in (("before", args.before), ("after", args.after)):
            views, build = run(args.godot, project.resolve(), args.rooms, args.variant, args.frames, f"ab-{side}-{index + 1}", extra[side])
            for view, value in views.items():
                samples[side].setdefault(view, []).append(value)
            if build is not None:
                builds[side].append(build)
            print(f"{side} {index + 1}: " + ", ".join(f"{v} {d['ms']:.3f} ms/{d['draw_calls']}" for v, d in sorted(views.items())), flush=True)
    report = {"rooms": args.rooms, "variant": args.variant, "runs": args.runs, "frames": args.frames, "views": {},
              "args": extra,
              "build_ms": {side: statistics.median(values) if values else None for side, values in builds.items()}}
    for side, views in samples.items():
        for view, values in views.items():
            ms = [v["ms"] for v in values]
            report["views"].setdefault(view, {})[side] = {
                "median_ms": round(statistics.median(ms), 3), "min_ms": min(ms), "max_ms": max(ms),
                "draw_calls": statistics.median([v["draw_calls"] for v in values]), "runs": len(ms)}
    for view, sides in sorted(report["views"].items()):
        line = f"{view}: " + "  ".join(f"{side} {d['median_ms']:.3f} ms ({d['draw_calls']:.0f} volání)" for side, d in sides.items())
        if "before" in sides and "after" in sides:
            change = (sides["after"]["median_ms"] / sides["before"]["median_ms"] - 1) * 100
            sides["change_percent"] = round(change, 1)
            line += f"  změna {change:+.1f} %"
        print(line)
    print("build (medián):", report["build_ms"])
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
