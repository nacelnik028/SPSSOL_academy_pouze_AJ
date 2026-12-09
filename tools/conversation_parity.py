"""Shoda čtení složky učitele obsah/04-konverzace ve hře a v Pythonu (školní AI server).

Volá ho tests/conversation_source.gd: hra uloží výsledky ConversationSource.load_folder()
pro sadu ukázkových složek (i rozbitých) do JSON a tento skript pro stejné složky spustí
conversation_source.load_folder() a porovná katalog i hlášení (chyby, doporučení, nahrazené
a vynechané rozhovory, otisk). Shoda znamená, že server se stejnou složkou postaví stejný
katalog jako hra. S --js porovná se hrou i třetí čtečku, jádro webového editoru
(obsah/04-konverzace/Editor obsahu.html, v Node přes tools/conversation_parity_js.mjs): katalog
a hlášení všech složek, zápis rozhovorů (stejný text jako write_conversation) a aktuálnost dat
hry vložených do editoru (build_conversations.editor_data).

  python -X utf8 tools/conversation_parity.py --cases <soubor.json> [--out <výpis.txt>] [--js]

Soubor: {"builtin": cesta ke katalogu, "cases": [{"name", "dir", "plain", "catalog", "report"}]};
plain = vestavěný katalog bez otisku (složka se přečte celá).
"""
import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from conversation_source import CONTENT, load_folder, parse_conversation, read_text, write_conversation  # noqa: E402

JS = Path(__file__).resolve().parent / "conversation_parity_js.mjs"

REPORT_KEYS = ("source", "files", "hash", "errors", "warnings", "replaced", "dropped")


def difference(a, b, path="") -> str:
    """První rozdíl (hra, Python) s cestou, nebo prázdný text."""
    if isinstance(a, bool) or isinstance(b, bool):
        return "" if a is b else f"{path}: {a!r} ≠ {b!r}"
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return "" if a == b else f"{path}: {a} ≠ {b}"
    if type(a) is not type(b):
        return f"{path}: {type(a).__name__} ≠ {type(b).__name__}"
    if isinstance(a, dict):
        for key in a:
            if key not in b:
                return f"{path}.{key} chybí v Pythonu"
        for key in b:
            if key not in a:
                return f"{path}.{key} chybí ve hře"
        for key in a:
            found = difference(a[key], b[key], f"{path}.{key}")
            if found:
                return found
        return ""
    if isinstance(a, list):
        for index in range(min(len(a), len(b))):
            found = difference(a[index], b[index], f"{path}[{index}]")
            if found:
                return found
        return "" if len(a) == len(b) else f"{path}: {len(a)} ≠ {len(b)} položek"
    if a == b:
        return ""
    a, b = str(a), str(b)
    # Úryvek od 40 znaků před prvním rozdílem.
    first = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
    start = max(0, first - 40)
    return f"{path} (znak {first}): „{a[start:start + 100]}“ ≠ „{b[start:start + 100]}“"


def run_js(cases: Path):
    """(výsledek Node, chyba) jádra editoru pro stejné složky."""
    node = shutil.which("node")
    if node is None:
        return None, "chybí Node.js (node), jádro editoru nejde ověřit"
    with tempfile.TemporaryDirectory(prefix="parity-js-") as scratch:
        out = Path(scratch) / "js.json"
        result = subprocess.run([node, str(JS), "--cases", str(cases), "--out", str(out), "--writes", str(CONTENT)],
                                capture_output=True, timeout=300)
        if result.returncode != 0 or not out.exists():
            message = (result.stderr or result.stdout).decode("utf-8", "replace").strip().splitlines()
            return None, message[-1] if message else f"kód {result.returncode}"
        return json.loads(out.read_text(encoding="utf-8")), ""


def js_lines(data, cases: Path, builtin):
    """(řádky výpisu, počet rozdílů) třetí čtečky proti hře."""
    result, error = run_js(cases)
    if result is None:
        return [f"PARITY JS CHYBA: {error}"], 1
    lines, failures = [], 0
    for problem in result["problems"]:
        failures += 1
        lines.append(f"PARITY JS CHYBA: {problem}")
    for case in data["cases"]:
        js = result["cases"].get(case["name"])
        found = "složka chybí ve výsledku Node" if js is None else (
            difference({k: case["report"].get(k) for k in REPORT_KEYS}, {k: js["report"].get(k) for k in REPORT_KEYS}, "hlášení")
            or difference(case["catalog"], js["catalog"], "katalog"))
        if found:
            failures += 1
            lines.append(f"PARITY JS ROZDÍL {case['name']}: {found}")
        else:
            lines.append(f"PARITY JS SHODA {case['name']}: {js['report']['source']}, {len(js['report']['errors'])} chyb, "
                         f"{len(js['report']['warnings'])} doporučení")
    written = 0
    for rel, text in result["writes"].items():
        source, _ = read_text(CONTENT / rel)
        env = rel.split("/")[0] if "/" in rel else "hotel"
        expected = write_conversation(parse_conversation(source, env, rel))
        found = difference(expected, text, rel)
        if found:
            failures += 1
            lines.append(f"PARITY JS ZÁPIS ROZDÍL {found}")
        written += 1
    if written:
        lines.append(f"PARITY JS ZÁPIS SHODA: {written} rozhovorů včetně šablony se zapíšou stejně jako v Pythonu")
    from build_conversations import EDITOR, EDITOR_DATA, editor_data
    match = EDITOR_DATA.search(EDITOR.read_text(encoding="utf-8"))
    found = "chybí blok hra-data" if not match else difference(editor_data(builtin), json.loads(match.group(2)), "data editoru")
    if found:
        failures += 1
        lines.append(f"PARITY JS DATA EDITORU ROZDÍL (spusť tools/build_conversations.py): {found}")
    else:
        lines.append("PARITY JS DATA EDITORU SHODA s katalogem")
    lines.append(f"PARITY JS čas {result['ms']} ms")
    return lines, failures


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--cases", required=True, type=Path)
    # Výpis v UTF-8 pro Godot (výstup procesu čte Windows v kódové stránce systému).
    parser.add_argument("--out", type=Path)
    parser.add_argument("--js", action="store_true", help="porovnat i jádro webového editoru (Node)")
    args = parser.parse_args()
    data = json.loads(args.cases.read_text(encoding="utf-8"))
    builtin = json.loads(Path(data["builtin"]).read_text(encoding="utf-8"))
    plain = {key: value for key, value in builtin.items() if key != "source_sha256"}
    failures = 0
    lines = []
    for case in data["cases"]:
        catalog, report = load_folder(Path(case["dir"]), plain if case.get("plain") else builtin)
        found = difference({k: case["report"].get(k) for k in REPORT_KEYS}, {k: report[k] for k in REPORT_KEYS}, "hlášení")
        found = found or difference(case["catalog"], catalog, "katalog")
        if found:
            failures += 1
            lines.append(f"PARITY ROZDÍL {case['name']}: {found}")
        else:
            lines.append(f"PARITY SHODA {case['name']}: {report['source']}, {len(report['errors'])} chyb, {len(report['warnings'])} doporučení, "
                         f"{len(catalog['conversations'])} rozhovorů")
    if args.js:
        more, extra = js_lines(data, args.cases, builtin)
        lines += more
        failures += extra
    print("\n".join(lines))
    if args.out:
        args.out.write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
