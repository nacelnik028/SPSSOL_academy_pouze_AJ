"""Obsah Godot PCK (formát 2–4, bez šifrování) a rozdíl dvou balíčků po složkách.

python tools/pck_contents.py <a.pck> [<b.pck>] [--depth 3] [--top 25]

Bez druhého souboru vypíše velikosti po složkách; se dvěma porovná, co přibylo
a ubylo (velikost uložených dat v balíčku, tedy po případné kompresi exportu).
"""
import argparse
import struct
from collections import defaultdict
from pathlib import Path


def entries(path: Path) -> dict:
    return entries_from_bytes(path.read_bytes(), path)


def entries_from_bytes(data: bytes, source="data") -> dict:
    offset = data.find(b"GDPC")
    if offset < 0:
        raise SystemExit(f"{source}: není Godot PCK")
    pos = offset + 4
    version, major, minor, patch = struct.unpack_from("<IIII", data, pos); pos += 16
    flags = 0
    base = 0
    if version >= 2:
        flags, base = struct.unpack_from("<IQ", data, pos); pos += 12
    if version >= 3:
        directory = struct.unpack_from("<Q", data, pos)[0]; pos += 8
        pos += 16 * 4
        pos = offset + directory if not flags & 2 else directory
    else:
        pos += 16 * 4
    count = struct.unpack_from("<I", data, pos)[0]; pos += 4
    result = {}
    for _ in range(count):
        length = struct.unpack_from("<I", data, pos)[0]; pos += 4
        name = data[pos:pos + length].rstrip(b"\0").decode("utf-8", "replace"); pos += length
        _ofs, size = struct.unpack_from("<QQ", data, pos); pos += 16
        pos += 16
        if version >= 2:
            pos += 4
        result[name] = size
    return result


def group(files: dict, depth: int) -> dict:
    out = defaultdict(int)
    for name, size in files.items():
        parts = name.replace("res://", "").split("/")
        out["/".join(parts[:depth]) if len(parts) > depth else "/".join(parts)] += size
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("a", type=Path)
    parser.add_argument("b", type=Path, nargs="?")
    parser.add_argument("--depth", type=int, default=3)
    parser.add_argument("--top", type=int, default=25)
    args = parser.parse_args()
    a = entries(args.a)
    if not args.b:
        for key, size in sorted(group(a, args.depth).items(), key=lambda kv: -kv[1])[:args.top]:
            print(f"{size:>12,} B  {key}")
        print(f"{sum(a.values()):>12,} B  celkem ({len(a)} souborů)")
        return
    b = entries(args.b)
    ga, gb = group(a, args.depth), group(b, args.depth)
    rows = [(gb.get(k, 0) - ga.get(k, 0), k, ga.get(k, 0), gb.get(k, 0)) for k in set(ga) | set(gb)]
    rows = [r for r in rows if r[0] != 0]
    for delta, key, before, after in sorted(rows, key=lambda r: -abs(r[0]))[:args.top]:
        print(f"{delta:>+12,} B  {key}  ({before:,} → {after:,})")
    print(f"{sum(b.values()) - sum(a.values()):>+12,} B  celkem ({len(a)} → {len(b)} souborů)")


if __name__ == "__main__":
    main()
