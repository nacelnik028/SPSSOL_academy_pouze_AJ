"""Kontrola složky učitele obsah/04-konverzace bez hry: stejné hlášení a kódy jako ContentCheck.gd.

„Nahrát do brýlí PICO.bat“ nechá obsah zkontrolovat hru vedle složky (ZIP hry pro Windows).
Malý balíček Obsah učitele (tools/teacher_package.py) hru nemá: skript pak spustí tento soubor
přibaleným Pythonem ze složky _kontrola (tam se jmenuje kontrola.py):

  python -I -B -X utf8 kontrola.py --check-content=<složka> [--check-content-report=<soubor>]

Kódy jako ve hře: 0 = obsah jde nahrát (doporučení můžou zůstat), 1 = chyby (soubor a řádek),
2 = složka nejde přečíst. Složku čte conversation_source.load_folder(), stejně jako hra
(shodu čteček hlídá tools/conversation_parity.py). Text hlášení je znak po znaku stejný jako
ContentCheck.check() ve hře; hlídá to tests/conversation_source.gd. Při změně hlášení uprav obojí.

Vestavěný katalog a seznam nahraných hlasů leží v balíčku vedle skriptu, v repozitáři v data/english.
"""
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from conversation_source import ROOT, load_folder  # noqa: E402

FOLDER_ARG = "--check-content"
REPORT_ARG = "--check-content-report"
CATALOG = "conversations.json"
AUDIO = "conversation_audio.json"
ENV_NAMES = {"hotel": "hotel", "airport": "letiště", "restaurant": "restaurace"}


def data_file(name: str) -> Path:
    """Balíček: soubor vedle skriptu (_kontrola). Repozitář: data/english."""
    local = HERE / name
    return local if local.is_file() else ROOT / "data" / "english" / name


def argument(name: str, args) -> str:
    """Jako ContentCheck.argument(): hodnota za „název=“, bez mezer a uvozovek na okrajích."""
    for arg in args:
        if arg.startswith(name + "="):
            return arg[len(name) + 1:].strip().removeprefix('"').removesuffix('"')
    return ""


def godot_format(text: str, values: dict) -> str:
    """String.format(Dictionary) v Godotu: každé {klíč} nahradí hodnotou, v pořadí klíčů."""
    for key, value in values.items():
        text = text.replace("{" + str(key) + "}", str(value))
    return text


def clip_keys(path: Path) -> set:
    """Klíče hlas|text nahraných replik (ConversationSpeech.read_manifest)."""
    if not path.is_file():
        return set()
    parsed = json.loads(path.read_text(encoding="utf-8-sig"))
    return {f"{line['voice']}|{line['text']}" for line in parsed.get("lines", [])} if isinstance(parsed, dict) else set()


def lines_without_clip(catalog: dict, clips: set) -> set:
    """Jako ConversationSpeech.lines_without_clip(): repliky a reakce správných odpovědí bez klipu."""
    found = set()
    characters = catalog.get("characters", {})
    for conv in catalog.get("conversations", []):
        for variant in conv.get("variants", []):
            for turn in conv.get("turns", []):
                voice = str(characters.get(str(turn.get("speaker", conv.get("character", ""))), {}).get("voice", "jenny"))
                reaction = ""
                for option in turn.get("options", []):
                    if option.get("correct", False):
                        reaction = str(option.get("reaction", ""))
                for text in (godot_format(str(turn.get("npc", "")), variant), godot_format(reaction, variant)):
                    if text != "" and f"{voice}|{text}" not in clips:
                        found.add(f"{voice}|{text}")
    return found


def check(folder: str, catalog_path: Path = None, audio_path: Path = None) -> dict:
    """{"code", "text"} složky, stejně jako ContentCheck.check() ve hře."""
    lines = ["Kontrola obsahu učebny 04 (Konverzace v angličtině)", "Složka: " + folder, ""]
    if folder == "" or not Path(folder).is_dir():
        lines.append("CHYBA: složka neexistuje nebo nejde otevřít.")
        return {"code": 2, "text": "\n".join(lines) + "\n"}
    catalog_path = catalog_path or data_file(CATALOG)
    try:
        builtin = json.loads(catalog_path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        builtin = None
    if not isinstance(builtin, dict):
        lines.append("CHYBA: hra nemá vestavěný katalog rozhovorů.")
        return {"code": 2, "text": "\n".join(lines) + "\n"}
    catalog, report = load_folder(Path(folder), builtin)
    counts = []
    for env in catalog["environments"]:
        count = sum(1 for conv in catalog["conversations"] if conv["environment"] == env["id"])
        counts.append(f"{ENV_NAMES.get(env['id'], env['id'])} {count}")
    lines.append(f"Souborů: {report['files']}. Rozhovorů ve hře: {len(catalog['conversations'])} ({', '.join(counts)}).")
    if report["source"] == "unchanged":
        lines.append("Obsah je stejný jako vestavěný obsah hry.")
    silent = len(lines_without_clip(catalog, clip_keys(audio_path or data_file(AUDIO))))
    if silent > 0:
        lines.append(f"Replik bez nahraného hlasu: {silent}. V běžné edici zůstanou potichu (text a pohyb úst fungují), AI edice je namluví za běhu.")
    if report["errors"]:
        lines.append("")
        lines.append(f"CHYBY ({len(report['errors'])}). Oprav je; do té doby hra tyto rozhovory spustí v původní verzi a nové vynechá:")
        lines += ["  " + str(line) for line in report["errors"]]
    if report["replaced"]:
        lines.append("Ve vestavěné verzi by běžely: " + ", ".join(report["replaced"]))
    if report["dropped"]:
        lines.append("Vynechané nové soubory: " + ", ".join(report["dropped"]))
    if report["warnings"]:
        lines.append("")
        lines.append(f"DOPORUČENÍ ({len(report['warnings'])}), hra je přesto použije:")
        lines += ["  " + str(line) for line in report["warnings"]]
    lines.append("")
    lines.append(f"Otisk obsahu: {report['hash']} (stejný ukáže školní AI server, jinak Volný rozhovor s AI nenabídne).")
    return {"code": 1 if report["errors"] else 0, "text": "\n".join(lines) + "\n"}


def main(args) -> int:
    result = check(argument(FOLDER_ARG, args))
    path = argument(REPORT_ARG, args)
    if path != "":
        try:
            Path(path).write_bytes(result["text"].encode("utf-8"))
        except OSError:
            pass
    sys.stdout.reconfigure(errors="replace")
    print(result["text"])
    return result["code"]


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
