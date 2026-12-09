"""Malý balíček Obsah učitele: releases/<verze>/SPSSOL-Academy-Anglictina-<verze>-obsah-ucitele.zip, bez hry.

Pro učitele, který upravuje rozhovory a teorii učebny 04 a nahrává je do brýlí PICO. Hru pro
Windows (přes 150 MB) k tomu nepotřebuje. Balíček má:

  ZACNI-TADY.txt                     krátký postup
  obsah/04-konverzace/               stejná složka jako vedle EXE (package_files): texty, návod
                                     JAK-UPRAVOVAT.txt, Editor obsahu.html, Nahrát do brýlí PICO.bat
  obsah/04-konverzace/_adb/          adb z Android SDK Platform-Tools (adb_files)
  obsah/04-konverzace/_kontrola/     kontrola obsahu bez hry: Python (python.exe, DLL, unicodedata.pyd,
                                     python3XX.zip se standardní knihovnou, python3XX._pth, licence)
                                     z instalace, která tento skript spouští (nic se nestahuje),
                                     kontrola.py (= tools/content_check.py), conversation_source.py,
                                     vestavěný katalog a seznam nahraných hlasů

„Nahrát do brýlí PICO.bat“ zkontroluje obsah hrou vedle složky, a když tam hra není, přibaleným
Pythonem: stejná čtečka (conversation_source.py, shodu se hrou hlídá tools/conversation_parity.py)
a stejné hlášení (shodu hlídá tests/conversation_source.gd). Složky začínající _ hra, Python, editor
ani skript za obsah nepovažují, do brýlí se nenahrají.

Po zabalení skript ZIP rozbalí do dočasné složky s diakritikou a přibalený Python spustí bez
proměnných prostředí Pythonu: nezměněná složka = kód 0 a stejné hlášení jako kontrola v repozitáři,
rozbitá kopie = kód 1, chybějící složka = kód 2.

  python -X utf8 tools/teacher_package.py [--platform-tools <složka>] [--out <složka>] [--json <soubor>]
"""
import argparse
import datetime
import hashlib
import io
import json
import modulefinder
import os
from pathlib import Path
import py_compile
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import content_check  # noqa: E402
from conversation_source import CONTENT, PLATFORM_TOOLS, SourceError, adb_files, package_files, source_hash  # noqa: E402

PREFIX = "obsah/04-konverzace"
CHECK = f"{PREFIX}/_kontrola"
TAG = f"python{sys.version_info.major}{sys.version_info.minor}"
RUNTIME_FILES = ("python.exe", f"{TAG}.dll", "python3.dll", "vcruntime140.dll", "vcruntime140_1.dll")
# Jediné rozšíření, které kontrola potřebuje (conversation_source.norm). hashlib, json a re
# mají vestavěné moduly v DLL, ostatní volitelná rozšíření se při kontrole nenačtou.
EXTENSIONS = ("unicodedata",)
# Balíky, které kontrola nepoužívá; modulefinder by je jinak přidal přes nepoužité větve.
EXCLUDES = ["tkinter", "test", "unittest", "pydoc", "doctest", "_pyrepl", "idlelib", "asyncio", "email", "http", "xml",
            "urllib.request", "multiprocessing", "concurrent", "ctypes", "sqlite3", "logging", "lib2to3", "ensurepip",
            "venv", "curses", "dbm", "turtle", "turtledemo", "pydoc_data", "zoneinfo", "tomllib", "wsgiref", "xmlrpc"]
INNER_DATE = (1980, 1, 1, 0, 0, 0)


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def version() -> str:
    found = re.search(r'^config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"), re.M)
    return found.group(1)


def stdlib_modules(base: Path):
    """[(název, soubor .py)] modulů standardní knihovny, které kontrola importuje (i v nepoužitých
    větvích, aby přibalený Python nikdy nenarazil na chybějící modul), a celý balík encodings."""
    lib = base / "Lib"
    finder = modulefinder.ModuleFinder(path=[str(ROOT / "tools"), str(lib), str(base / "DLLs")], excludes=EXCLUDES)
    finder.run_script(str(ROOT / "tools" / "content_check.py"))
    found = {}
    for name, module in finder.modules.items():
        path = Path(module.__file__) if module.__file__ else None
        if path is None or path.suffix != ".py" or "site-packages" in path.parts:
            continue
        if path.is_relative_to(lib):
            found[name] = path
    for path in (lib / "encodings").glob("*.py"):
        found["encodings" if path.stem == "__init__" else f"encodings.{path.stem}"] = path
    return sorted(found.items())


def stdlib_zip(base: Path) -> bytes:
    """python3XX.zip: přeložené moduly (.pyc s otiskem zdroje, bez data a bez místních cest)."""
    lib = base / "Lib"
    buffer = io.BytesIO()
    with tempfile.TemporaryDirectory(prefix="academy-pyc-") as scratch, \
            zipfile.ZipFile(buffer, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for _name, path in stdlib_modules(base):
            relative = path.relative_to(lib).as_posix()
            compiled = Path(scratch) / "module.pyc"
            py_compile.compile(str(path), cfile=str(compiled), dfile=relative, doraise=True,
                               invalidation_mode=py_compile.PycInvalidationMode.UNCHECKED_HASH)
            member = zipfile.ZipInfo(relative[:-3] + ".pyc", INNER_DATE)
            member.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(member, compiled.read_bytes(), compresslevel=9)
    return buffer.getvalue()


def runtime_entries():
    """{cesta v balíčku: obsah} složky _kontrola."""
    base = Path(sys.base_prefix)
    if os.name != "nt":
        raise SystemExit("Balíček se sestavuje ve Windows (přibalený Python je pro Windows x64).")
    missing = [name for name in RUNTIME_FILES if not (base / name).is_file()]
    missing += [f"DLLs/{name}.pyd" for name in EXTENSIONS if not (base / "DLLs" / f"{name}.pyd").is_file()]
    if missing:
        raise SystemExit(f"{base}: chybí {', '.join(missing)} (je potřeba Python pro Windows z python.org)")
    entries = {f"{CHECK}/{name}": (base / name).read_bytes() for name in RUNTIME_FILES}
    entries.update({f"{CHECK}/{name}.pyd": (base / "DLLs" / f"{name}.pyd").read_bytes() for name in EXTENSIONS})
    entries[f"{CHECK}/{TAG}.zip"] = stdlib_zip(base)
    # Jen tyto cesty, bez site, proměnných prostředí a registru (jako vložitelný Python z python.org).
    entries[f"{CHECK}/{TAG}._pth"] = f"{TAG}.zip\r\n.\r\n".encode("ascii")
    entries[f"{CHECK}/LICENSE-PYTHON.txt"] = (base / "LICENSE.txt").read_bytes()
    entries[f"{CHECK}/kontrola.py"] = (ROOT / "tools" / "content_check.py").read_bytes()
    entries[f"{CHECK}/conversation_source.py"] = (ROOT / "tools" / "conversation_source.py").read_bytes()
    entries[f"{CHECK}/{content_check.CATALOG}"] = (ROOT / "data" / "english" / content_check.CATALOG).read_bytes()
    audio = json.loads((ROOT / "data" / "english" / content_check.AUDIO).read_text(encoding="utf-8"))
    voices = {"lines": [{"voice": line["voice"], "text": line["text"]} for line in audio["lines"]]}
    entries[f"{CHECK}/{content_check.AUDIO}"] = (json.dumps(voices, ensure_ascii=False, indent=1) + "\n").encode("utf-8")
    entries[f"{CHECK}/PRECTI.txt"] = (
        "Kontrola obsahu bez hry pro „Nahrát do brýlí PICO.bat“.\r\n"
        "Skript ji spustí sám, když vedle složky obsah není hra pro Windows.\r\n"
        f"Python {sys.version.split()[0]} (Python Software Foundation, licence v LICENSE-PYTHON.txt),\r\n"
        "kontrola.py a conversation_source.py čtou složku stejně jako hra.\r\n"
        "Nic tu neupravuj; složky začínající _ hra za obsah nepovažuje.\r\n").encode("utf-8-sig")
    return entries


def start_here(number: str) -> bytes:
    text = f"""SPŠSOL Academy – Angličtina {number} · obsah učebny 04 pro učitele

Balíček slouží k úpravě rozhovorů a teorie učebny 04 (Konverzace v angličtině)
a k jejich nahrání do brýlí PICO. Hru pro Windows k tomu nepotřebuješ.

1. Rozbal celý ZIP do vlastní složky (například do Dokumentů).
2. Otevři složku obsah\\04-konverzace a přečti JAK-UPRAVOVAT.txt.
3. Rozhovory uprav dvojklikem na Editor obsahu.html (Edge nebo Chrome, bez internetu)
   nebo v Poznámkovém bloku.
4. Připoj brýle kabelem USB-C a dvakrát klikni na Nahrát do brýlí PICO.bat.
   Skript obsah zkontroluje, najde brýle a nahraje ho do běžné edice i do edice AI.
   Poprvé je v brýlích potřeba zapnout ladění USB; skript řekne jak.
5. V brýlích otevři v předsíni učebny 04 výběr rozhovoru, Obsah učitele
   a stiskni Načíst obsah znovu.

Balíček patří k verzi hry {number}. V brýlích má být stejná verze, jinak může kontrola
hlásit něco jiného než hra. Uložené výsledky studentů zůstávají.
Složku můžeš použít i s hrou pro Windows: rozbal ZIP do složky hry, složka obsah
pak leží vedle EXE a hra ji načte sama.

Licence: Python v obsah\\04-konverzace\\_kontrola\\LICENSE-PYTHON.txt,
adb (Android SDK Platform-Tools) v obsah\\04-konverzace\\_adb\\NOTICE.txt.
"""
    return text.replace("\n", "\r\n").encode("utf-8-sig")


def build(number: str, platform_tools: Path, out: Path) -> Path:
    entries = {"ZACNI-TADY.txt": start_here(number)}
    entries.update({name: path.read_bytes() for name, path in package_files()})
    entries.update({name: path.read_bytes() for name, path in adb_files(platform_tools)})
    entries.update(runtime_entries())
    out.mkdir(parents=True, exist_ok=True)
    destination = out / f"SPSSOL-Academy-Anglictina-{number}-obsah-ucitele.zip"
    stamp = datetime.datetime.now().timetuple()[:6]
    with zipfile.ZipFile(destination, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name in sorted(entries):
            member = zipfile.ZipInfo(name, stamp)
            member.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(member, entries[name], compresslevel=9)
    with zipfile.ZipFile(destination) as archive:
        assert archive.testzip() is None
        assert sorted(archive.namelist()) == sorted(entries)
        assert all(archive.read(name) == value for name, value in entries.items())
    return destination


def run_check(python: Path, script: Path, folder: Path, report: Path):
    """Přibalený Python jako ze skriptu, bez PYTHON* proměnných a bez cesty k jinému Pythonu."""
    environment = {key: value for key, value in os.environ.items() if not key.upper().startswith("PYTHON")}
    environment["PATH"] = str(Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32")
    environment["PYTHONHOME"] = environment["PYTHONPATH"] = str(folder / "neexistuje")
    if report.exists():
        report.unlink()
    finished = subprocess.run([str(python), "-I", "-B", "-X", "utf8", str(script), f"--check-content={folder}",
                               f"--check-content-report={report}"], env=environment, capture_output=True, timeout=120)
    text = report.read_bytes().decode("utf-8") if report.exists() else ""
    return finished.returncode, text, finished.stderr.decode("utf-8", "replace")


SYSTEM_TOOLS = ("find", "findstr", "robocopy", "choice", "powershell", "sort", "timeout", "where")


def bare_system_tools(script: str) -> list:
    """Řádky skriptu, které volají nástroj Windows bez cesty %SYS%: unixové nástroje z Gitu v PATH
    (find, sort, timeout) se jmenují stejně a chovají se jinak (GNU find prochází celý disk)."""
    found = []
    for number, line in enumerate(script.splitlines(), 1):
        text = line.strip()
        if text.lower().startswith(("rem ", "echo ", "::")):
            continue
        # Příkaz v uvozovkách za „adb shell“ běží v brýlích (Android), ne ve Windows.
        text = re.sub(r'\bshell\s+"[^"]*"', 'shell ""', text)
        if re.search(r"(?:^|[|&(]|\^\||'|do )\s*(?:%s)(?:\.exe)?\b" % "|".join(SYSTEM_TOOLS), text, re.I):
            found.append(f"{number}: {text[:80]}")
    return found


def run_script(folder: Path) -> str:
    """„Nahrát do brýlí PICO.bat“ jen s kontrolou (SPSSOL_JEN_KONTROLA=1): brýlí se nedotkne."""
    environment = {key: value for key, value in os.environ.items() if not key.upper().startswith(("SPSSOL_", "PYTHON"))}
    environment.update(SPSSOL_BEZ_PAUZY="1", SPSSOL_JEN_KONTROLA="1")
    finished = subprocess.run(["cmd", "/c", str(folder / "Nahrát do brýlí PICO.bat")], env=environment,
                              capture_output=True, timeout=180)
    return finished.stdout.decode("utf-8", "replace")


def verify(destination: Path) -> dict:
    """Rozbalí balíček a spustí přibalenou kontrolu na nezměněné, rozbité a chybějící složce."""
    with tempfile.TemporaryDirectory(prefix="academy-ucitel-") as scratch:
        tree = Path(scratch) / "balíček učitele"
        with zipfile.ZipFile(destination) as archive:
            archive.extractall(tree)
        folder = tree / "obsah" / "04-konverzace"
        tools = folder / "_kontrola"
        for name in ("JAK-UPRAVOVAT.txt", "Editor obsahu.html", "Nahrát do brýlí PICO.bat", "teorie/temata.txt",
                     "_adb/adb.exe", "_kontrola/python.exe", "_kontrola/kontrola.py", f"_kontrola/{TAG}._pth"):
            assert (folder / name).is_file(), name
        assert (tree / "ZACNI-TADY.txt").is_file()
        bare = bare_system_tools((folder / "Nahrát do brýlí PICO.bat").read_bytes().decode("utf-8"))
        assert not bare, "skript volá nástroje Windows bez %SYS%: " + "; ".join(bare)
        # _kontrola a _adb nejsou obsah: otisk je stejný jako u složky v repozitáři.
        assert source_hash(folder) == source_hash(CONTENT)
        python, script, report = tools / "python.exe", tools / "kontrola.py", Path(scratch) / "zprava.txt"
        results = {}
        code, text, errors = run_check(python, script, folder, report)
        expected = content_check.check(str(folder))
        assert code == expected["code"] == 0 and text == expected["text"], (code, errors, text[:400])
        assert "Obsah je stejný jako vestavěný obsah hry." in text and source_hash(CONTENT) in text
        results["unchanged"] = code
        broken = Path(scratch) / "rozbitá kopie"
        shutil.copytree(folder, broken, ignore=lambda where, names: [name for name in names
                                                                      if name.startswith("_") and (Path(where) / name).is_dir()])
        victim = sorted((broken / "hotel").glob("[!_]*.txt"))[0]
        victim.write_text(victim.read_text(encoding="utf-8") + "řádek bez dvojtečky\n", encoding="utf-8")
        code, text, errors = run_check(python, script, broken, report)
        expected = content_check.check(str(broken))
        assert code == expected["code"] == 1 and text == expected["text"] and "CHYBY (1)" in text, (code, errors, text[:400])
        results["broken"] = code
        code, text, errors = run_check(python, script, Path(scratch) / "neexistuje", report)
        assert code == 2 and "CHYBA: složka neexistuje" in text, (code, errors)
        results["missing"] = code
        # Skutečný skript z balíčku (bez hry vedle složky): krok 1 přibalenou kontrolou, pak konec.
        output = run_script(folder)
        assert "Krok 1 ze 3" in output and "Obsah je stejný jako vestavěný obsah hry." in output \
            and "Jen kontrola" in output and "Krok 2" not in output, output[-1500:]
        victim = sorted((folder / "hotel").glob("[!_]*.txt"))[0]
        original = victim.read_bytes()
        victim.write_bytes(original + "řádek bez dvojtečky\n".encode("utf-8"))
        output = run_script(folder)
        victim.write_bytes(original)
        assert "CHYBY (1)" in output and "Do brýlí se nic nenahrálo" in output and "Krok 2" not in output, output[-1500:]
        results["script"] = "kontrola bez hry: nezměněná složka prošla, chyba zastavila nahrání"
        # -B: přibalená kontrola nic nezapisuje do složky učitele.
        assert not any(tools.rglob("__pycache__")), "kontrola zapsala __pycache__"
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--platform-tools", type=Path, default=PLATFORM_TOOLS)
    parser.add_argument("--out", type=Path, default=None, help="výchozí releases/<verze>")
    parser.add_argument("--json", type=Path, default=None, help="záznam o balíčku (velikost, SHA-256, kontrola)")
    args = parser.parse_args()
    number = version()
    try:
        destination = build(number, args.platform_tools, args.out or ROOT / "releases" / number)
    except SourceError as error:
        raise SystemExit(str(error))
    results = verify(destination)
    with zipfile.ZipFile(destination) as archive:
        members = archive.infolist()
    record = {
        "version": number,
        "file": destination.name,
        "bytes": destination.stat().st_size,
        "sha256": sha(destination.read_bytes()),
        "files": len(members),
        "unpacked_bytes": sum(item.file_size for item in members),
        "python": sys.version.split()[0],
        "content_sha256": source_hash(CONTENT),
        "check": results,
    }
    destination.with_name(destination.name + ".sha256").write_text(f"{record['sha256']}  {destination.name}\n", encoding="utf-8")
    if args.json:
        args.json.write_text(json.dumps(record, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(record, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
