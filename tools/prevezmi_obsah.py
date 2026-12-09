"""Převezme upravenou složku obsahu učebny 04 od učitele do repozitáře (obsah/04-konverzace).

Učitel upravuje svou kopii složky vedle hry nebo v brýlích PICO. Tento skript ji porovná
s repozitářem, zkontroluje ji stejně jako hra (mírná kontrola) i jako generátor (přísná
kontrola: tools/build_conversations.py) a s --apply ji převezme:

  python -X utf8 tools/prevezmi_obsah.py "D:\\Hra\\obsah\\04-konverzace"      # jen ukáže změny
  python -X utf8 tools/prevezmi_obsah.py --pico                              # složka z brýlí PICO
  python -X utf8 tools/prevezmi_obsah.py <složka> --diff                     # i rozdíly řádků
  python -X utf8 tools/prevezmi_obsah.py <složka> --apply --zmena "Popis změny pro CHANGES"

--apply zapíše jen soubory, které čtečka používá (teorie a složky prostředí), s konci řádků LF
a bez BOM, takže otisk složky v repozitáři je stejný jako otisk složky učitele a hra učitele
po aktualizaci pozná svůj obsah jako vestavěný. Soubory, které ve složce učitele chybí, smaže
jen s --smazat. Předchozí stav uloží do test-output/prevzeti-obsahu/<čas>/zaloha/ a pak spustí
generátor. --zmena zvýší CONTENT_VERSION a doplní CHANGES. Nic necommituje.
"""
import argparse, contextlib, difflib, io, json, shutil, subprocess, sys, tempfile
from datetime import date, datetime
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from conversation_source import (CONTENT, PLATFORM_TOOLS, ROOT, SourceError, load_folder, read_folder,  # noqa: E402
                                 source_files, texts_hash)

GENERATOR = ROOT / "tools" / "build_conversations.py"
CATALOG = ROOT / "data" / "english" / "conversations.json"
RUNS = ROOT / "test-output" / "prevzeti-obsahu"
# Běžná edice a edice AI; „Nahrát do brýlí PICO.bat“ nahrává do každé nainstalované.
PACKAGES = {"cz.academy.anglictina": "běžná edice", "cz.academy.anglictina.ai": "edice AI"}
DEVICE_DIR = "files/obsah/04-konverzace"
SHOWN = 20


class Stop(Exception):
    """Převzetí končí s hlášením pro uživatele."""


# --- Složka z brýlí PICO --------------------------------------------------------------------

def adb_path(given):
    for candidate in [given, shutil.which("adb"), PLATFORM_TOOLS / "adb.exe", CONTENT / "_adb" / "adb.exe"]:
        if candidate and Path(candidate).is_file():
            return str(candidate)
    raise Stop("chybí adb (Android SDK platform-tools nebo obsah/04-konverzace/_adb)")


def adb(tool, serial, *args, binary=False):
    command = [tool] + (["-s", serial] if serial else []) + list(args)
    result = subprocess.run(command, capture_output=True, timeout=120)
    if result.returncode != 0:
        message = (result.stderr or result.stdout).decode("utf-8", "replace").strip()
        raise Stop(f"adb {' '.join(args[:2])}: {message or 'kód ' + str(result.returncode)}")
    return result.stdout if binary else result.stdout.decode("utf-8", "replace")


def device_files(tool, serial, package):
    """Soubory složky obsahu hry v brýlích ([] = složka chybí), None = edice není nainstalovaná."""
    installed = subprocess.run([tool, "-s", serial, "shell", "pm", "path", package], capture_output=True, timeout=60)
    if b"package:" not in installed.stdout:
        return None
    listing = adb(tool, serial, "exec-out", f"run-as {package} sh -c 'test -d {DEVICE_DIR} && find {DEVICE_DIR} -type f -print0'",
                  binary=True)
    return sorted(name.decode("utf-8", "replace") for name in listing.split(b"\0") if name)


def pull_package(tool, serial, package, names, target: Path) -> Path:
    target.mkdir(parents=True, exist_ok=True)
    for name in names:
        rel = name[len(DEVICE_DIR) + 1:]
        if "'" in name or "\ufffd" in name or not rel or ".." in rel.split("/"):
            raise Stop(f"soubor v brýlích má nepovolený název: {name}")
        data = adb(tool, serial, "exec-out", f"run-as {package} cat '{name}'", binary=True)
        path = target / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    return target


def pull_from_pico(tool, serial, target: Path, package=None) -> Path:
    """Stáhne files/obsah/04-konverzace hry z brýlí (run-as jako Nahrát do brýlí PICO.bat).
    Bez --balicek projde běžnou edici i edici AI; když mají obě různou složku, je potřeba vybrat."""
    devices = [line.split()[0] for line in adb(tool, None, "devices").splitlines()[1:]
               if len(line.split()) >= 2 and line.split()[1] == "device"]
    if serial is None:
        if not devices:
            raise Stop("nevidím žádné brýle (adb devices); připoj je kabelem a povol ladění USB")
        if len(devices) > 1:
            raise Stop(f"připojených brýlí je {len(devices)} ({', '.join(devices)}); vyber jedny přes --serial")
        serial = devices[0]
    elif serial not in devices:
        raise Stop(f"brýle {serial} nejsou připojené (vidím: {', '.join(devices) or 'nic'})")
    packages = [package] if package else list(PACKAGES)
    found = {name: device_files(tool, serial, name) for name in packages}
    installed = [name for name in packages if found[name] is not None]
    if not installed:
        raise Stop(f"v brýlích {serial} není hra SPŠSOL Academy ({', '.join(packages)})")
    with_folder = [name for name in installed if found[name]]
    if not with_folder:
        raise Stop(f"v brýlích {serial} hra nemá složku {DEVICE_DIR} (obsah se do nich zatím nenahrál)")
    pulled = {name: pull_package(tool, serial, name, found[name], target.parent / f"{target.name}-{name}") for name in with_folder}
    texts = {name: {path.relative_to(folder).as_posix(): path.read_bytes() for path in folder.rglob("*") if path.is_file()}
             for name, folder in pulled.items()}
    first = with_folder[0]
    differing = [name for name in with_folder[1:] if texts[name] != texts[first]]
    if differing:
        raise Stop("běžná edice a edice AI mají v brýlích různou složku obsahu; vyber jednu přes --balicek "
                   + " nebo ".join(with_folder))
    shutil.copytree(pulled[first], target)
    editions = ", ".join(PACKAGES.get(name, name) for name in with_folder)
    print(f"Z brýlí {serial} staženo {len(found[first])} souborů ({editions}) do {target}")
    return target


# --- Porovnání a kontroly ------------------------------------------------------------------

def compare(teacher, repository):
    """(nové, změněné, chybějící) relativní cesty; texty jsou [(rel, text, chyba)]."""
    theirs = {rel: text for rel, text, _ in teacher}
    ours = {rel: text for rel, text, _ in repository}
    new = [rel for rel in theirs if rel not in ours]
    changed = [rel for rel in theirs if rel in ours and theirs[rel] != ours[rel]]
    missing = [rel for rel in ours if rel not in theirs]
    return new, changed, missing


def print_report(report):
    if report["source"] == "unchanged":
        print("Hra: složka je stejná jako obsah v repozitáři.")
        return
    print(f"Hra (mírná kontrola): {report['files']} souborů, chyb {len(report['errors'])}, "
          f"doporučení {len(report['warnings'])}")
    for error in report["errors"]:
        print(f"  CHYBA: {error}")
    for conv_id in report["replaced"]:
        print(f"  ve vestavěné verzi by běžel: {conv_id}")
    for rel in report["dropped"]:
        print(f"  vynechaný soubor: {rel}")
    for warning in report["warnings"]:
        print(f"  doporučení: {warning}")


def merged_folder(teacher_dir: Path, new, changed, missing, delete: bool, target: Path) -> Path:
    """Složka repozitáře po převzetí (jen soubory čtečky) pro přísnou kontrolu generátoru."""
    for rel, path in source_files(CONTENT):
        if rel in missing and delete:
            continue
        (target / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target / rel)
    for rel in new + changed:
        (target / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(teacher_dir / rel, target / rel)
    return target


def strict_check(folder: Path):
    """Chyby generátoru pro složku (prázdný seznam = projde)."""
    sys.path.insert(0, str(GENERATOR.parent))
    import build_conversations
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            build_conversations.build(check_only=True, root=folder)
    except SourceError as error:
        return str(error).splitlines()
    return []


def unified(rel, old, new):
    return "".join(difflib.unified_diff(old.splitlines(True), new.splitlines(True), f"repozitář/{rel}", f"učitel/{rel}"))


# --- Převzetí ------------------------------------------------------------------------------

def backup(run: Path) -> Path:
    target = run / "zaloha" / "04-konverzace"
    for rel, path in source_files(CONTENT):
        (target / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target / rel)
    return target


def bump_version(change: str):
    """CONTENT_VERSION + 1, CONTENT_DATE dnes a nový řádek CHANGES v generátoru."""
    text = GENERATOR.read_text(encoding="utf-8")
    lines = text.split("\n")
    version_at = next(i for i, line in enumerate(lines) if line.startswith("CONTENT_VERSION = "))
    date_at = next(i for i, line in enumerate(lines) if line.startswith("CONTENT_DATE = "))
    changes_at = next(i for i, line in enumerate(lines) if line.startswith("CHANGES = ["))
    end_at = next(i for i in range(changes_at, len(lines)) if lines[i] == "]")
    version = int(lines[version_at].split("=")[1]) + 1
    today = date.today().isoformat()
    lines[version_at] = f"CONTENT_VERSION = {version}"
    lines[date_at] = f'CONTENT_DATE = "{today}"'
    lines.insert(end_at, f"    ({version}, {json.dumps(today)}, {json.dumps(change, ensure_ascii=False)}),")
    GENERATOR.write_bytes("\n".join(lines).encode("utf-8"))
    return version


def apply(teacher, new, changed, missing, delete, run: Path, change):
    saved = backup(run)
    print(f"Záloha předchozího obsahu: {saved}")
    theirs = {rel: text for rel, text, _ in teacher}
    for rel in new + changed:
        path = CONTENT / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(theirs[rel].encode("utf-8"))
    if delete:
        for rel in missing:
            (CONTENT / rel).unlink()
            if not any((CONTENT / rel).parent.iterdir()):
                (CONTENT / rel).parent.rmdir()
    print(f"Převzato: nové {len(new)}, změněné {len(changed)}, smazané {len(missing) if delete else 0}")
    if change:
        print(f"Verze obsahu zvýšena na {bump_version(change)} (CHANGES doplněné).")
    sys.stdout.flush()
    result = subprocess.run([sys.executable, "-X", "utf8", str(GENERATOR)], cwd=ROOT)
    if result.returncode != 0:
        raise Stop(f"generátor skončil s chybou; obsah vrátíš ze zálohy {saved}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=Path, help="složka obsah/04-konverzace od učitele")
    parser.add_argument("--pico", action="store_true", help="stáhnout složku z připojených brýlí PICO")
    parser.add_argument("--serial", help="sériové číslo brýlí, když je jich připojeno víc")
    parser.add_argument("--balicek", choices=list(PACKAGES), help="edice hry v brýlích (bez volby obě, pokud mají stejnou složku)")
    parser.add_argument("--adb", help="cesta k adb.exe")
    parser.add_argument("--diff", action="store_true", help="vypsat rozdíly řádků změněných souborů")
    parser.add_argument("--apply", action="store_true", help="převzít obsah do repozitáře a spustit generátor")
    parser.add_argument("--smazat", action="store_true", help="smazat soubory, které ve složce učitele chybí")
    parser.add_argument("--zmena", help="popis změny: zvýší CONTENT_VERSION a doplní CHANGES")
    parser.add_argument("--vse", action="store_true", help="vypsat všechny chyby generátoru")
    args = parser.parse_args()
    if bool(args.folder) == args.pico:
        parser.error("zadej složku učitele, nebo --pico")
    run = RUNS / datetime.now().strftime("%Y%m%d-%H%M%S")
    try:
        if args.pico:
            teacher_dir = pull_from_pico(adb_path(args.adb), args.serial, run / "z-bryli" / "04-konverzace", args.balicek)
        else:
            teacher_dir = args.folder.resolve()
            if teacher_dir == CONTENT.resolve():
                raise Stop("to je složka repozitáře; zadej kopii od učitele")
        if not teacher_dir.is_dir():
            raise Stop(f"složka neexistuje: {teacher_dir}")
        teacher = read_folder(teacher_dir)
        if not teacher:
            raise Stop(f"ve složce {teacher_dir} nejsou soubory obsahu (teorie/temata.txt, složky prostředí)")
        repository = read_folder(CONTENT)
        builtin = json.loads(CATALOG.read_text(encoding="utf-8"))
        new, changed, missing = compare(teacher, repository)
        print(f"Složka učitele: {teacher_dir}")
        print(f"Otisk: {texts_hash(teacher)} (repozitář {texts_hash(repository)})")
        if not (new or changed or missing):
            print("Složka učitele je stejná jako obsah v repozitáři; není co převzít.")
            return 0
        ours = {rel: text for rel, text, _ in repository}
        theirs = {rel: text for rel, text, _ in teacher}
        for label, items in (("nový", new), ("změněný", changed), ("chybí u učitele", missing)):
            for rel in items:
                print(f"  {label}: {rel}")
                if args.diff and label == "změněný":
                    print(unified(rel, ours[rel], theirs[rel]), end="")
        catalog, report = load_folder(teacher_dir, builtin, texts=teacher)
        print_report(report)
        if missing and not args.smazat:
            print(f"  Soubory, které učitel nemá ({len(missing)}), zůstanou; smaže je jen --smazat.")
        with tempfile.TemporaryDirectory(prefix="prevzeti-") as scratch:
            errors = strict_check(merged_folder(teacher_dir, new, changed, missing, args.smazat, Path(scratch) / "04-konverzace"))
        if errors:
            print(f"Generátor (přísná kontrola): {len(errors)} chyb")
            shown = errors if args.vse else errors[:SHOWN]
            for error in shown:
                print(f"  CHYBA: {error}")
            if len(shown) < len(errors):
                print(f"  … a dalších {len(errors) - len(shown)} chyb (všechny vypíše --vse)")
        else:
            print("Generátor (přísná kontrola): bez chyb")
        if not args.apply:
            print("Nic se nezměnilo. Převzetí: znovu s --apply (a --zmena \"popis\").")
            return 1 if errors or report["errors"] else 0
        if errors or report["errors"]:
            raise Stop("obsah má chyby, nic se nepřevzalo; oprav je ve složce učitele a spusť skript znovu")
        apply(teacher, new, changed, missing, args.smazat, run, args.zmena)
        same = texts_hash(read_folder(CONTENT)) == texts_hash(teacher)
        print("Otisk složky v repozitáři je " + ("stejný jako u učitele: hra učitele po aktualizaci pozná obsah jako vestavěný."
                                               if same else "jiný než u učitele (soubory navíc v repozitáři)."))
        print("Dál: " + ("" if args.zmena else "zvyš CONTENT_VERSION a doplň CHANGES v tools/build_conversations.py; ")
              + "python tools/build_conversation_audio.py a import v Godotu (nové repliky), "
              "aktualizuj stránku Notionu Angličtina (docs/konverzace/notion.md) a spusť Test-All.")
        return 0
    except Stop as stop:
        sys.stdout.flush()
        print(f"CHYBA: {stop}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
