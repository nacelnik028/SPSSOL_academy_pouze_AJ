"""Čitelný zdroj učebny 04 (obsah/04-konverzace): čtečka a zapisovač jednoho zápisu.

Stejný zápis čte tools/build_conversations.py, později hra (GDScript) a webový editor
(JavaScript). Pravidla zápisu jsou v obsah/04-konverzace/JAK-UPRAVOVAT.txt; při změně
pravidel uprav všechny tři čtečky a test jejich shody.

Složka:
  teorie/temata.txt            STRÁNKA (obecné stránky teorie) a TÉMA (štítky teorie)
  <prostředí>/_prostredi.txt   PROSTŘEDÍ a POSTAVA
  <prostředí>/*.txt            jeden ROZHOVOR na soubor (soubory začínající _ se přeskočí)
Pořadí: prostředí podle názvu složky, rozhovory podle názvu souboru, tahy podle souboru.

Řádek je „klíč: hodnota“; klíče se porovnávají bez ohledu na velikost písmen a diakritiku
(SPRÁVNĚ = spravne). Údaje karty jsou „klíč = hodnota“ pod ÚDAJE KARTY. Řádky začínající #
a prázdné řádky se přeskočí (v textu STRÁNKY se z nich stane prázdný řádek).
"""
import copy
import hashlib
import os
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONTENT = ROOT / "obsah" / "04-konverzace"
THEORY = Path("teorie") / "temata.txt"
ENV_FILE = "_prostredi.txt"
SKIP_FOLDERS = {"teorie"}

VARIANT_LINE = re.compile(r"^([a-z][a-z0-9_]*)\s*=\s*(.*)$")
KIND_NAMES = {"grammar": "gramatika", "function": "funkce", "vocabulary": "slovní zásoba"}
KIND_KEYS = {"grammar": "grammar", "gramatika": "grammar", "function": "function", "funkce": "function",
             "vocabulary": "vocabulary", "slovni zasoba": "vocabulary"}
SECTION_KEYS = {"co": "co", "vzorec": "vzorec", "kdy": "kdy", "chyby": "chyby", "vhodne": "vhodné", "nevhodne": "nevhodné",
                "fraze": "fráze", "frazova": "frázová", "brit": "brit", "vyslovnost": "výslovnost"}
YES = {"ano", "yes", "true", "1"}
NO = {"ne", "no", "false", "0"}
REQUIRED = {"povinny": True, "required": True, "nepovinny": False, "optional": False}


class SourceError(Exception):
    pass


# Okraje řádků a hodnot se ořezávají jako strip_edges() v Godotu (znaky do mezery),
# aby hra, server a generátor ze stejného souboru přečetly stejný text.
EDGE = "".join(chr(code) for code in range(33))
BOM = b"\xef\xbb\xbf"
UTF8_ERROR = "soubor není v kódování UTF-8 (v Poznámkovém bloku ho ulož s kódováním UTF-8)"


def norm(key: str) -> str:
    """Klíč bez diakritiky, malými písmeny, s jednou mezerou mezi slovy."""
    plain = "".join(ch for ch in unicodedata.normalize("NFKD", key) if not unicodedata.combining(ch))
    return " ".join(plain.lower().split())


def read_text(path: Path):
    """(text bez BOM s konci řádků \\n, chyba nebo ""), jako ConversationSource.read_text() ve hře.
    Soubor mimo UTF-8 se přečte po bajtech (stačí na ID rozhovoru a otisk složky)."""
    try:
        data = path.read_bytes()
    except OSError:
        return "", "soubor nejde přečíst"
    if data.startswith(BOM):
        data = data[3:]
    try:
        text, error = data.decode("utf-8"), ""
    except UnicodeDecodeError:
        text, error = data.decode("latin-1"), UTF8_ERROR
    return text.replace("\r\n", "\n").replace("\r", "\n"), error


def source_lines(source):
    """(číslo řádku, řádek bez koncových mezer) včetně prázdných a komentářů; source je soubor nebo text."""
    if isinstance(source, Path):
        text, error = read_text(source)
        if error:
            raise SourceError(f"{source.name}: {error}")
        source = text
    lines = [(number, raw.rstrip(" \t")) for number, raw in enumerate(source.split("\n"), 1)]
    if lines and lines[-1][1] == "" and source.endswith("\n"):
        lines.pop()
    return lines


def content_lines(source):
    return [(n, line.strip(EDGE)) for n, line in source_lines(source) if line.strip(EDGE) and not line.strip(EDGE).startswith("#")]


def split_key(line: str, where: str):
    key, sep, value = line.partition(":")
    if not sep:
        raise SourceError(f"{where}: řádek nemá tvar „klíč: text“ (každý text musí být na jednom řádku za klíčem): {line}")
    return norm(key), key.strip(EDGE), value.strip(EDGE)


def parts(value: str, count: int, where: str, what: str):
    items = [p.strip(EDGE) for p in value.split("|")]
    if len(items) != count:
        raise SourceError(f"{where}: {what} má {count} částí oddělených |, je {len(items)}: {value}")
    return items


def yes_no(value: str, where: str, what: str) -> bool:
    plain = norm(value)
    if plain in YES:
        return True
    if plain in NO:
        return False
    raise SourceError(f"{where}: {what} má hodnotu ano nebo ne, je „{value}“")


# --- čtení ------------------------------------------------------------------

def parse_theory(source):
    topics, pages = {}, {}
    current = None
    for number, line in source_lines(source):
        where = f"{THEORY.as_posix()}:{number}"
        stripped = line.strip(EDGE)
        # Block headers are upper case (STRÁNKA, TÉMA), so "Téma: …" in a page stays text.
        raw_head = stripped.partition(":")[0].strip(EDGE) if ":" in stripped else ""
        head = norm(raw_head) if raw_head.isupper() else ""
        if head in ("stranka", "tema"):
            value = stripped.partition(":")[2].strip(EDGE)
            if head == "stranka":
                page_id, title = parts(value, 2, where, "STRÁNKA")
                if page_id in pages:
                    raise SourceError(f"{where}: stránka {page_id} je v souboru dvakrát")
                current = {"kind": "page", "id": page_id, "page": {"title": title, "body": []}}
                pages[page_id] = current["page"]
            else:
                topic_id, level, kind, title = parts(value, 4, where, "TÉMA")
                if norm(kind) not in KIND_KEYS:
                    raise SourceError(f"{where}: neznámý druh tématu „{kind}“ (gramatika, funkce, slovní zásoba)")
                if topic_id in topics:
                    raise SourceError(f"{where}: téma {topic_id} je v souboru dvakrát")
                topic = {"id": topic_id, "level": level, "kind": KIND_KEYS[norm(kind)], "title": title, "sections": [], "examples": [], "summary": ""}
                topics[topic_id] = topic
                current = {"kind": "topic", "id": topic_id, "topic": topic, "where": where}
            continue
        if current is None:
            if stripped and not stripped.startswith("#"):
                raise SourceError(f"{where}: text před první STRÁNKOU nebo TÉMATEM: {stripped}")
            continue
        if current["kind"] == "page":
            current["page"]["body"].append("" if not stripped or stripped.startswith("#") else line)
            continue
        if not stripped or stripped.startswith("#"):
            continue
        key, raw_key, value = split_key(stripped, where)
        topic = current["topic"]
        if key == "priklad":
            turn_id, english, czech = parts(value, 3, where, "příklad")
            topic["examples"].append({"turn": turn_id, "en": english, "cs": czech})
        elif key == "shrnuti":
            topic["summary"] = value
        elif key in SECTION_KEYS:
            topic["sections"].append((key, value))
        else:
            raise SourceError(f"{where}: neznámé pole „{raw_key}“ v tématu {topic['id']}")
    for page in pages.values():
        while page["body"] and page["body"][-1] == "":
            page["body"].pop()
        page["body"] = "\n".join(page["body"])
    for topic in topics.values():
        if not topic["summary"]:
            raise SourceError(f"{THEORY.as_posix()}: téma {topic['id']} nemá shrnutí")
    return topics, pages


def parse_environment(source, rel: str):
    env, characters, current = None, {}, None
    for number, line in content_lines(source):
        where = f"{rel}:{number}"
        key, raw_key, value = split_key(line, where)
        if key == "prostredi":
            if env is not None:
                raise SourceError(f"{where}: soubor prostředí má jen jeden řádek PROSTŘEDÍ")
            env = {"id": value, "title": "", "icon": "", "description": ""}
            current = env
        elif key == "postava":
            if env is None:
                raise SourceError(f"{where}: POSTAVA patří až za PROSTŘEDÍ")
            if value in characters:
                raise SourceError(f"{where}: postava {value} je v souboru dvakrát")
            current = {"id": value, "name": "", "role": "", "outfit": "", "voice": "", "environment": env["id"]}
            characters[value] = current
        elif current is None:
            raise SourceError(f"{where}: soubor musí začínat řádkem PROSTŘEDÍ: …")
        elif current is env and key in ("nazev", "ikona", "popis"):
            env[{"nazev": "title", "ikona": "icon", "popis": "description"}[key]] = value
        elif current is not env and key in ("jmeno", "role", "obleceni", "hlas"):
            current[{"jmeno": "name", "role": "role", "obleceni": "outfit", "hlas": "voice"}[key]] = value
        else:
            raise SourceError(f"{where}: neznámé pole „{raw_key}“")
    if env is None:
        raise SourceError(f"{rel}: chybí řádek PROSTŘEDÍ")
    return env, characters


def new_turn(conv, number):
    return {"id": f"{conv['id']}-T{number}", "level": "", "npc": "", "npc_cs": "", "options": [], "topics": [], "hint": "", "speaker": "",
            "open": {"intent": "", "need": [], "avoid": [], "polite": False, "negation_ok": False, "ok": [], "bad": []}}


CONV_SINGLE = {"uroven": "level", "postava": "character", "nazev": "title", "zadani": "goal", "karta": "card"}
TURN_SINGLE = {"replika": "npc", "preklad": "npc_cs", "napoveda": "hint", "mluvi": "speaker", "uroven": "level"}
CUE_KEYS = {"prejit na misto": "station", "cedule": "sign", "ukazat predmet": "prop"}
OPTION_KEYS = {"spravne": (True, False), "spatne": (False, False), "spatne gramaticky": (False, True)}


def parse_conversation(source, env_id: str, rel: str):
    conv = turn = option = variant = None
    seen = set()
    cues = {}
    for number, line in content_lines(source):
        where = f"{rel}:{number}"
        match = VARIANT_LINE.match(line)
        if match:
            if variant is None:
                raise SourceError(f"{where}: údaj „{match.group(1)} = …“ patří pod řádek ÚDAJE KARTY")
            if match.group(1) in variant:
                raise SourceError(f"{where}: údaj {match.group(1)} je v této variantě dvakrát")
            variant[match.group(1)] = match.group(2).strip(EDGE)
            continue
        key, raw_key, value = split_key(line, where)
        if key == "rozhovor":
            if conv is not None:
                raise SourceError(f"{where}: jeden soubor obsahuje jen jeden ROZHOVOR")
            conv = {"id": value, "environment": env_id, "level": "", "character": "", "title": "", "goal": "", "card": "",
                    "station": "", "station_title": "", "cues": [], "goals": [], "variants": [], "turns": [], "source": f"{rel}:{number}"}
            continue
        if conv is None:
            raise SourceError(f"{where}: soubor musí začínat řádkem ROZHOVOR: …")
        if key == "udaje karty":
            if turn is not None:
                raise SourceError(f"{where}: ÚDAJE KARTY patří před první TAH")
            variant = {}
            conv["variants"].append(variant)
            continue
        if key == "tah":
            found = re.fullmatch(r"[Tt]?\s*(\d+)", value)
            if not found:
                raise SourceError(f"{where}: TAH má číslo, například TAH: T3")
            turn = new_turn(conv, int(found.group(1)))
            conv["turns"].append(turn)
            variant = option = None
            seen = set()
            continue
        if turn is None:
            variant = None
            if key in CONV_SINGLE:
                if key in seen:
                    raise SourceError(f"{where}: pole „{raw_key}“ je v rozhovoru dvakrát")
                seen.add(key)
                conv[CONV_SINGLE[key]] = value
            elif key == "misto":
                if key in seen:
                    raise SourceError(f"{where}: pole „{raw_key}“ je v rozhovoru dvakrát")
                seen.add(key)
                conv["station"], conv["station_title"] = parts(value, 2, where, "místo")
            elif key == "cil ai":
                goal_id, required, label, condition = parts(value, 4, where, "cíl AI")
                if norm(required) not in REQUIRED:
                    raise SourceError(f"{where}: cíl AI je povinný nebo nepovinný, je „{required}“")
                conv["goals"].append({"id": goal_id, "label": label, "condition": condition, "required": REQUIRED[norm(required)]})
            else:
                hint = " Údaje karty se píšou jako klíč = hodnota." if VARIANT_LINE.match(raw_key + "=") else ""
                raise SourceError(f"{where}: neznámé pole „{raw_key}“ v záhlaví rozhovoru.{hint}")
            continue
        if key in ("proc", "reakce"):
            if option is None:
                raise SourceError(f"{where}: „{raw_key}“ patří hned pod SPRÁVNĚ nebo ŠPATNĚ")
            field = "explanation" if key == "proc" else "reaction"
            if option[field]:
                raise SourceError(f"{where}: odpověď už má pole „{raw_key}“")
            option[field] = value
            continue
        option = None
        if key in OPTION_KEYS:
            correct, grammar_error = OPTION_KEYS[key]
            option = {"text": value, "correct": correct, "explanation": "", "reaction": "", "grammar_error": grammar_error}
            turn["options"].append(option)
        elif key in TURN_SINGLE or key in CUE_KEYS or key in ("temata", "co sdelit", "zdvorile", "zapor nevadi"):
            if key in seen:
                raise SourceError(f"{where}: pole „{raw_key}“ je v tahu dvakrát")
            seen.add(key)
            if key in TURN_SINGLE:
                turn[TURN_SINGLE[key]] = value
            elif key in CUE_KEYS:
                cues.setdefault(turn["id"], {"station": "", "sign": "", "prop": ""})[CUE_KEYS[key]] = value
            elif key == "temata":
                turn["topics"] = [t.strip(EDGE) for t in value.split(",") if t.strip(EDGE)]
            elif key == "co sdelit":
                turn["open"]["intent"] = value
            elif key == "zdvorile":
                turn["open"]["polite"] = yes_no(value, where, "zdvořile")
            else:
                turn["open"]["negation_ok"] = yes_no(value, where, "zápor nevadí")
        elif key == "musi obsahovat":
            group = [alt.strip(EDGE) for alt in value.split("|") if alt.strip(EDGE)]
            if group:
                turn["open"]["need"].append(group)
        elif key == "nesmi obsahovat":
            avoid = "|".join(alt.strip(EDGE) for alt in value.split("|") if alt.strip(EDGE))
            if avoid:
                turn["open"]["avoid"].append(avoid)
        elif key in ("priklad spravne", "priklad spatne"):
            if value:
                turn["open"]["ok" if key == "priklad spravne" else "bad"].append(value)
        else:
            raise SourceError(f"{where}: neznámé pole „{raw_key}“ v tahu {turn['id'].rsplit('-', 1)[1]}")
    if conv is None:
        raise SourceError(f"{rel}: chybí řádek ROZHOVOR")
    for turn in conv["turns"]:
        turn["level"] = turn["level"] or conv["level"]
        if turn["id"] in cues:
            cue = cues[turn["id"]]
            conv["cues"].append({"turn": turn["id"], "station": cue["station"], "sign": cue["sign"].replace(r"\n", "\n"), "prop": cue["prop"]})
    return conv


def environment_folders(root: Path):
    return sorted((p for p in root.iterdir() if p.is_dir() and not p.name.startswith(("_", ".")) and p.name not in SKIP_FOLDERS),
                  key=lambda p: p.name.lower())


def conversation_files(folder: Path):
    # Přípona bez ohledu na velikost písmen i na serveru s Linuxem (jako hra).
    return sorted((p for p in folder.iterdir() if p.is_file() and p.suffix.lower() == ".txt" and not p.name.startswith("_")),
                  key=lambda p: p.name.lower())


LAYOUT = ROOT / "scripts" / "english" / "conversation" / "ConversationLayout.gd"


def game_stations():
    """({prostředí: [stanoviště]}, {stanoviště: [předměty]}) z ConversationLayout.STATIONS a STATION_PROPS.
    Stanoviště staví hra (ConversationStations.gd), složka učitele je jen vybírá."""
    text = LAYOUT.read_text(encoding="utf-8")
    block = re.search(r"const STATIONS := \{(.*?)\n\}", text, re.S).group(1)
    stations = {env: re.findall(r'"([a-z_]+)"', items) for env, items in re.findall(r'"([a-z]+)":\s*\[([^\]]*)\]', block)}
    block = re.search(r"const STATION_PROPS := \{(.*?)\}\n", text, re.S).group(1)
    props = {station: re.findall(r'"([a-z_]+)"', items) for station, items in re.findall(r'"([a-z_]+)":\s*\[([^\]]*)\]', block)}
    return stations, props


def scene_key(station: str) -> str:
    """Stanoviště, jehož vybavení se ukáže (ConversationLayout.scene_key)."""
    return "airport_security" if station == "airport_security_pickup" else station


def source_files(root: Path = CONTENT):
    """(relativní cesta, soubor) všech souborů, které čtečka používá, v pořadí čtení."""
    files = []
    if (root / THEORY).is_file():
        files.append((THEORY.as_posix(), root / THEORY))
    for folder in environment_folders(root):
        if (folder / ENV_FILE).is_file():
            files.append((f"{folder.name}/{ENV_FILE}", folder / ENV_FILE))
        files += [(f"{folder.name}/{path.name}", path) for path in conversation_files(folder)]
    return files


def read_folder(root: Path = CONTENT):
    """[(relativní cesta, text, chyba)] všech souborů čtečky v pořadí čtení."""
    return [(rel, *read_text(path)) for rel, path in source_files(root)]


def texts_hash(texts) -> str:
    """Otisk přečtených souborů [(relativní cesta, text, …)]."""
    digest = hashlib.sha256()
    for item in texts:
        digest.update((item[0] + "\x1e" + item[1] + "\x1e").encode("utf-8"))
    return digest.hexdigest()


def source_hash(root: Path = CONTENT) -> str:
    """Otisk obsahu složky (bez BOM, konce řádků jako LF). Stejně ho počítá hra
    (ConversationSource.source_hash) i školní AI server: shoda s katalogem = složka je
    zabalený obsah; hra a server se stejným otiskem mají stejný obsah."""
    return texts_hash(read_folder(root))


def package_files(root: Path = CONTENT):
    """(cesta v balíčku, soubor) celé složky pro učitele vedle EXE: obsah/04-konverzace/…
    Bez podsložek začínajících _ nebo . (zálohy editoru). Hra ji čte, když se otisk liší
    od zabaleného katalogu (ConversationSource.gd)."""
    prefix = "obsah/04-konverzace"
    files = []
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root)
        if path.is_file() and not any(part.startswith(("_", ".")) for part in rel.parts[:-1]) and not rel.name.startswith("."):
            files.append((f"{prefix}/{rel.as_posix()}", path))
    return files


PLATFORM_TOOLS = Path(os.environ.get("LOCALAPPDATA", "")) / "Android" / "Sdk" / "platform-tools"
ADB_FILES = ("adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll", "NOTICE.txt")


def adb_files(platform_tools: Path = PLATFORM_TOOLS):
    """(cesta v balíčku, soubor) programu adb pro „Nahrát do brýlí PICO.bat“: složka _adb ve složce
    obsahu vedle EXE (Android SDK Platform-Tools, licence v NOTICE.txt). V Gitu není."""
    missing = [name for name in ADB_FILES if not (platform_tools / name).is_file()]
    if missing:
        raise SourceError(f"{platform_tools}: chybí {', '.join(missing)} (Android SDK Platform-Tools)")
    return [(f"obsah/04-konverzace/_adb/{name}", platform_tools / name) for name in ADB_FILES]


def load(root: Path = CONTENT):
    """(topics, pages, environments, characters, conversations) ve struktuře build_conversations.py."""
    if not root.is_dir():
        raise SourceError(f"chybí složka {root}")
    topics, pages = parse_theory(root / THEORY)
    environments, characters, conversations = [], {}, []
    for folder in environment_folders(root):
        env_path = folder / ENV_FILE
        if not env_path.exists():
            raise SourceError(f"{folder.name}/: chybí {ENV_FILE}")
        env, chars = parse_environment(env_path, f"{folder.name}/{ENV_FILE}")
        environments.append(env)
        for char_id, char in chars.items():
            if char_id in characters:
                raise SourceError(f"{folder.name}/{ENV_FILE}: postava {char_id} už je v jiném prostředí")
            characters[char_id] = char
        for path in conversation_files(folder):
            conversations.append(parse_conversation(path, env["id"], f"{folder.name}/{path.name}"))
    return topics, pages, environments, characters, conversations


# --- složka učitele ve hře a na školním AI serveru ---------------------------
# Stejná rozhodnutí jako ConversationSource.load_folder() a check() ve hře (shodu hlídá
# tests/conversation_source.gd přes tools/conversation_parity.py). Tvrdá chyba vyřadí jen
# dotčený rozhovor: běží ve vestavěné verzi, nový se vynechá. Pravidla kvality generátoru
# (build_conversations.validate) jsou tu jen doporučení. Stejný otisk složky ve hře a na
# serveru tak znamená stejný katalog.

GAME_LEVELS = ["B1+", "B2+"]
GAME_MIN_TURNS = {"B1+": 9, "B2+": 10}
MAX_TURNS = 100       # SaveValidator.conversation(): součty 1–100
MAX_VARIANTS = 21     # a indexy variant 0–20
ICONS = ["bell", "plane", "plate"]
FACT = re.compile(r"\{([a-z_0-9]+)\}")
GOAL_ID = re.compile(r"^[a-z][a-z0-9_]{0,47}$")
CONVERSATION_ID = re.compile(r"(?mi)^\s*ROZHOVOR\s*:\s*(\S+)")


def option_ids(turn_id: str):
    """Stabilní ID možností nezávislá na obsahu: správná možnost není vždy první."""
    order = ["a", "b", "c"]
    digest = int(hashlib.sha256(turn_id.encode()).hexdigest(), 16)
    for i in range(2, 0, -1):
        j = digest % (i + 1)
        digest //= 3
        order[i], order[j] = order[j], order[i]
    return order


def topic_entries(topics):
    return {t["id"]: {"title": t["title"], "level": t["level"], "kind": t["kind"], "summary": t["summary"]} for t in topics.values()}


def catalogue_entry(conv, topics):
    """Rozhovor v katalogu hry (data/english/conversations.json); neznámé štítky teorie se vynechají."""
    entry = {k: conv[k] for k in ("id", "environment", "level", "character", "title", "goal",
                                "card", "station", "station_title", "cues", "variants", "goals")}
    entry["turns"] = []
    for turn in conv["turns"]:
        ids = option_ids(turn["id"])
        options = [{"id": ids[i], "text": o["text"], "correct": o["correct"], "explanation": o["explanation"], "reaction": o["reaction"],
                    **({"grammar_error": True} if o["grammar_error"] else {})} for i, o in enumerate(turn["options"])]
        options.sort(key=lambda o: o["id"])
        entry["turns"].append({"id": turn["id"], "level": turn["level"], "speaker": turn["speaker"] or conv["character"], "npc": turn["npc"],
                               "npc_cs": turn["npc_cs"], "hint": turn["hint"], "topics": [t for t in turn["topics"] if t in topics],
                               "options": options, "open": turn["open"]})
    return entry


def godot_slice(text: str, separator: str, index: int) -> str:
    pieces = text.split(separator)
    return pieces[index] if index < len(pieces) else ""


def godot_int(text: str) -> int:
    digits = "".join(ch for ch in text if "0" <= ch <= "9")
    return int(digits) if digits else 0


def note(rel: str, turn: str, text: str) -> str:
    return f"{rel}: {turn + ': ' if turn else ''}{text}"


def turn_label(turn_id: str) -> str:
    return turn_id[turn_id.rfind("-") + 1:]


def missing_facts(text: str, facts) -> list:
    return [key for key in FACT.findall(text) if key not in facts]


def filled(text: str, facts) -> str:
    return FACT.sub(lambda m: facts.get(m.group(1), m.group(0)), text)


def check_conversation(conv, characters, topics, stations, props):
    """(chyby, doporučení) jednoho rozhovoru jako ConversationSource.check() ve hře. Chyba = rozhovor
    nejde hrát nebo by poškodil uložení, proto běží ve vestavěné verzi."""
    errors, warnings = [], []
    rel, env, conv_id, level = conv["source"], conv["environment"], conv["id"], conv["level"]
    upper = env.upper()
    if not re.search(f"^CONV-{upper}-(B1P|B2P)-(0[1-9]|[1-9][0-9])$", conv_id):
        errors.append(note(rel, "", f"ID {conv_id} neodpovídá vzoru CONV-{upper}-B1P-NN nebo CONV-{upper}-B2P-NN (NN je číslo 01–99)"))
    if level not in GAME_LEVELS:
        errors.append(note(rel, "", f"úroveň rozhovoru je B1+ nebo B2+, je „{level}“"))
    elif godot_slice(conv_id, "-", 2) != level.replace("+", "P"):
        errors.append(note(rel, "", f"úroveň {level} nesouhlasí s ID {conv_id}"))
    if conv["character"] not in characters:
        errors.append(note(rel, "", f"neznámá postava „{conv['character']}“ (postavy jsou v souboru _prostredi.txt)"))
    if conv["title"] == "":
        errors.append(note(rel, "", "chybí název"))
    env_stations = stations.get(env, [])
    if conv["station"] == "":
        errors.append(note(rel, "", "chybí místo"))
    elif conv["station"] not in env_stations:
        errors.append(note(rel, "", f"neznámé místo „{conv['station']}“ (prostředí {env} má: {', '.join(env_stations)})"))
    if conv["goal"] == "":
        warnings.append(note(rel, "", "chybí zadání"))
    if conv["card"] == "":
        warnings.append(note(rel, "", "chybí karta"))
    if conv["station_title"] == "":
        warnings.append(note(rel, "", "místo nemá český název (za |)"))
    variants, turns = conv["variants"], conv["turns"]
    if not variants:
        errors.append(note(rel, "", "chybí ÚDAJE KARTY (aspoň jedna varianta)"))
    elif len(variants) > MAX_VARIANTS:
        errors.append(note(rel, "", f"nejvýš {MAX_VARIANTS} variant ÚDAJŮ KARTY"))
    elif len(variants) < 2:
        warnings.append(note(rel, "", "doporučeny aspoň 2 varianty ÚDAJŮ KARTY (Zkouška losuje)"))
    if not turns:
        errors.append(note(rel, "", "rozhovor nemá žádný TAH"))
    elif len(turns) > MAX_TURNS:
        errors.append(note(rel, "", f"nejvýš {MAX_TURNS} tahů"))
    elif len(turns) < GAME_MIN_TURNS.get(level, 0):
        warnings.append(note(rel, "", f"{len(turns)} tahů je méně, než je u úrovně {level} obvyklé ({GAME_MIN_TURNS[level]})"))
    numbers = set()
    for turn in turns:
        number = godot_int(godot_slice(turn["id"], "-T", 1))
        if number in numbers:
            errors.append(note(rel, turn_label(turn["id"]), "číslo tahu je v rozhovoru dvakrát"))
        numbers.add(number)
    for number in range(1, len(turns) + 1):
        if len(numbers) == len(turns) and number not in numbers:
            warnings.append(note(rel, "", f"čísla tahů nejdou po řadě od T1 (chybí T{number}); nový tah dostane další volné číslo"))
            break
    for each in GAME_LEVELS:
        if sum(1 for t in turns if t["level"] == each) < 2:
            warnings.append(note(rel, "", f"doporučeny aspoň dva tahy úrovně {each}"))
    # Cíle AI řídí jen Volný rozhovor s AI.
    goals = conv["goals"]
    if goals and (len(goals) < 3 or len(goals) > 5 or sum(1 for g in goals if g["required"]) < 2):
        warnings.append(note(rel, "", "Volný rozhovor s AI potřebuje 3–5 cílů AI, aspoň dva povinné"))
    goal_ids = set()
    for goal in goals:
        if goal["id"] in goal_ids or not GOAL_ID.search(goal["id"]):
            warnings.append(note(rel, "", f"neplatné nebo opakované ID cíle AI „{goal['id']}“"))
        goal_ids.add(goal["id"])
        for facts in variants:
            if missing_facts(goal["label"] + goal["condition"], facts):
                warnings.append(note(rel, "", f"cíl AI {goal['id']} používá údaj, který v některých ÚDAJÍCH KARTY chybí"))
                break
    cues = {cue["turn"]: cue for cue in conv["cues"]}
    current = conv["station"]
    grammar_errors = 0
    for turn in turns:
        label = turn_label(turn["id"])
        if turn["level"] not in GAME_LEVELS:
            errors.append(note(rel, label, f"úroveň tahu je B1+ nebo B2+, je „{turn['level']}“"))
        if turn["speaker"] and turn["speaker"] not in characters:
            errors.append(note(rel, label, f"neznámá postava „{turn['speaker']}“ v poli mluví"))
        if turn["npc"] == "":
            errors.append(note(rel, label, "chybí replika"))
        options = turn["options"]
        if len(options) != 3 or sum(1 for o in options if o["correct"]) != 1:
            errors.append(note(rel, label, f"tah má přesně 3 odpovědi: jednu SPRÁVNĚ a dvě ŠPATNĚ (nebo ŠPATNĚ GRAMATICKY), má {len(options)}"))
        if turn["npc_cs"] == "":
            warnings.append(note(rel, label, "chybí překlad"))
        if turn["hint"] == "":
            warnings.append(note(rel, label, "chybí nápověda"))
        if not turn["topics"]:
            warnings.append(note(rel, label, "tah nemá témata teorie"))
        for tag in turn["topics"]:
            if tag not in topics:
                warnings.append(note(rel, label, f"téma {tag} není v teorie/temata.txt, ve hře se nezobrazí"))
        answer = turn["open"]
        if not answer["need"]:
            warnings.append(note(rel, label, "bez řádku „musí obsahovat“ student vlastní odpověď nepíše a hned vybírá ze tří možností"))
        elif answer["intent"] == "" or len(answer["ok"]) < 2 or not answer["bad"]:
            warnings.append(note(rel, label, "vlastní odpověď: doplň co sdělit, dva příklady správně a jeden příklad špatně (kontrolují se jimi pravidla)"))
        for o in options:
            if o["grammar_error"]:
                grammar_errors += 1
                if "gramat" not in o["explanation"].lower():
                    warnings.append(note(rel, label, "u ŠPATNĚ GRAMATICKY má „proč“ vysvětlit gramatiku"))
            if o["explanation"] == "" or o["reaction"] == "":
                warnings.append(note(rel, label, f"odpověď „{o['text'][:40]}“ nemá proč nebo reakci"))
        cue = cues.get(turn["id"], {})
        if cue:
            if cue["station"]:
                if cue["station"] in env_stations:
                    current = cue["station"]
                else:
                    errors.append(note(rel, label, f"neznámé místo „{cue['station']}“ v poli přejít na místo"))
            if cue["prop"] and cue["prop"] not in props.get(scene_key(current), []):
                warnings.append(note(rel, label, f"předmět „{cue['prop']}“ na místě {current} není, neukáže se"))
        texts = [turn["npc"], turn["npc_cs"], turn["hint"], conv["card"], cue.get("sign", "")]
        for o in options:
            texts += [o["text"], o["explanation"], o["reaction"]]
        texts += answer["ok"] + answer["bad"]
        for group in answer["need"]:
            texts += group
        for index, facts in enumerate(variants):
            missing = next(((text, keys) for text in texts for keys in [missing_facts(text, facts)] if keys), None)
            if missing:
                errors.append(note(rel, label, f"údaj {{{missing[1][0]}}} není v ÚDAJÍCH KARTY {index + 1}: {missing[0][:60]}"))
                break
            if len({filled(o["text"], facts).lower() for o in options}) != len(options):
                warnings.append(note(rel, label, f"dvě odpovědi mají po dosazení ÚDAJŮ KARTY {index + 1} stejný text"))
    if grammar_errors > 1:
        warnings.append(note(rel, "", "ŠPATNĚ GRAMATICKY je v rozhovoru víckrát (doporučeno nejvýš jednou)"))
    return errors, warnings


def conversation_id(text: str) -> str:
    """ID rozhovoru i ze souboru, který nejde přečíst celý."""
    found = CONVERSATION_ID.search(text)
    return found.group(1) if found else ""


def builtin_conversation(builtin, conv_id):
    return next((item for item in builtin.get("conversations", []) if item["id"] == conv_id), {})


def load_folder(root, builtin, texts=None, stations=None, props=None):
    """(katalog, hlášení) složky učitele jako ConversationSource.load_folder() ve hře.

    builtin je vestavěný katalog (data/english/conversations.json), texts případně už přečtené
    soubory z read_folder(). Hlášení: source (unchanged = zabalený obsah, folder = ze složky),
    files, hash, errors, warnings, replaced (ID ve vestavěné verzi) a dropped (vynechané nové soubory).
    Stanoviště bere z katalogu (server nemá skripty hry), jinak z ConversationLayout.gd."""
    if stations is None or props is None:
        layout = (builtin["stations"], builtin["station_props"]) if "stations" in builtin and "station_props" in builtin else game_stations()
        stations = layout[0] if stations is None else stations
        props = layout[1] if props is None else props
    report = {"source": "folder", "dir": str(root), "files": 0, "hash": "", "errors": [], "warnings": [], "replaced": [], "dropped": []}
    texts = read_folder(Path(root)) if texts is None else texts
    by_path = {item[0]: item[1] for item in texts}
    unreadable = {item[0]: item[2] for item in texts if item[2]}
    report["files"] = len(texts)
    report["hash"] = texts_hash(texts)
    if not unreadable and report["hash"] == builtin.get("source_sha256", ""):
        report["source"] = "unchanged"
        return builtin, report
    for path, error in unreadable.items():
        report["errors"].append(f"{path}: {error}")
    theory = THEORY.as_posix()
    topics = builtin.get("topics", {})
    if theory not in by_path:
        report["warnings"].append(f"{theory}: soubor chybí, použije se vestavěná teorie")
    elif theory not in unreadable:
        try:
            topics = topic_entries(parse_theory(by_path[theory])[0])
        except SourceError as error:
            report["errors"].append(f"{error} (použije se vestavěná teorie)")
    folders = {}
    for item in texts:
        if item[0] != theory:
            folders.setdefault(godot_slice(item[0], "/", 0), []).append(item[0])
    builtin_envs = {env["id"]: env for env in builtin.get("environments", [])}
    characters = copy.deepcopy(builtin.get("characters", {}))
    envs, parsed = {}, {}
    for folder, paths in folders.items():
        env_rel = f"{folder}/{ENV_FILE}"
        files = [path for path in paths if path != env_rel]
        data = None
        if env_rel not in by_path:
            report["errors"].append(f"{env_rel}: soubor chybí")
        elif env_rel not in unreadable:
            try:
                data = parse_environment(by_path[env_rel], env_rel)
            except SourceError as error:
                report["errors"].append(str(error))
        env_id = data[0]["id"] if data else ""
        if env_id == "":
            # Rozbitý _prostredi.txt: prostředí podle ID rozhovorů CONV-HOTEL-…
            for path in files:
                prefix = godot_slice(conversation_id(by_path[path]), "-", 1).lower()
                if prefix in builtin_envs:
                    env_id = prefix
                    break
        if env_id not in builtin_envs:
            report["errors"].append(f"{folder}/: prostředí „{env_id}“ hra nezná (zná {', '.join(builtin_envs)}); složka se nepoužije")
            continue
        if env_id in envs:
            report["errors"].append(f"{folder}/: prostředí {env_id} už je v jiné složce; složka se nepoužije")
            continue
        env = copy.deepcopy(builtin_envs[env_id])
        if data:
            own_env, own_characters = data
            for key in ("title", "icon", "description"):
                if own_env[key] != "":
                    env[key] = own_env[key]
            if env["icon"] not in ICONS:
                report["warnings"].append(f"{env_rel}: ikona „{env['icon']}“ není ({', '.join(ICONS)}), použije se vestavěná")
                env["icon"] = builtin_envs[env_id]["icon"]
            for char_id, person in own_characters.items():
                base = characters.get(char_id)
                if base is None:
                    report["errors"].append(f"{env_rel}: postava {char_id} ve hře není (postavy mají modely a hlasy ve hře); použij jednu z: {', '.join(characters)}")
                    continue
                if person["outfit"] != base["outfit"] or person["voice"] != base["voice"]:
                    report["warnings"].append(f"{env_rel}: oblečení a hlas postavy {char_id} jsou dané modelem ve hře, zůstanou {base['outfit']} a {base['voice']}")
                for key in ("name", "role"):
                    if person[key] != "":
                        base[key] = person[key]
        envs[env_id] = env
        parsed[env_id] = []
        for path in files:
            failed = {"failed": conversation_id(by_path[path]), "source": path}
            if path in unreadable:
                parsed[env_id].append(failed)
                continue
            try:
                conv = parse_conversation(by_path[path], env_id, path)
            except SourceError as error:
                report["errors"].append(str(error))
                parsed[env_id].append(failed)
                continue
            conv["source"] = path
            parsed[env_id].append(conv)
    environments, conversations, used = [], [], set()
    for builtin_env in builtin.get("environments", []):
        env_id = builtin_env["id"]
        own = []
        if env_id not in envs:
            report["warnings"].append(f"složka prostředí {env_id} chybí, použije se vestavěný obsah")
        else:
            for conv in parsed[env_id]:
                failed = "failed" in conv
                conv_id = conv["failed"] if failed else conv["id"]
                if conv_id in used:
                    report["errors"].append(f"{conv['source']}: ID {conv_id} už má jiný rozhovor; soubor se nepoužije")
                    continue
                if not failed:
                    errors, warnings = check_conversation(conv, characters, topics, stations, props)
                    report["warnings"] += warnings
                    report["errors"] += errors
                    failed = bool(errors)
                entry = builtin_conversation(builtin, conv_id) if failed else catalogue_entry(conv, topics)
                if failed and (not entry or entry["environment"] != env_id):
                    report["dropped"].append(conv["source"])
                    continue
                if failed:
                    report["replaced"].append(conv_id)
                own.append(entry)
                used.add(conv_id)
            if not own:
                report["errors"].append(f"prostředí {env_id} nemá žádný použitelný rozhovor, použije se vestavěný obsah")
            else:
                for item in builtin.get("conversations", []):
                    if item["environment"] == env_id and item["id"] not in used:
                        report["warnings"].append(f"rozhovor {item['id']} ({item['title']}) ve složce není, ve hře nebude")
        if not own:
            own = [item for item in builtin.get("conversations", []) if item["environment"] == env_id and item["id"] not in used]
            used.update(item["id"] for item in own)
            environments.append(builtin_env)
        else:
            environments.append(envs[env_id])
        conversations += own
    catalog = {"content_version": builtin.get("content_version", 0), "content_date": builtin.get("content_date", ""),
               "levels": builtin.get("levels", GAME_LEVELS), "environments": environments, "characters": characters,
               "topics": topics, "conversations": conversations, "source_sha256": report["hash"], "teacher_content": True}
    return catalog, report


# --- zápis ------------------------------------------------------------------

CONVERSATION_HEADER = """\
# Rozhovor učebny 04 / Konverzace v angličtině. Jak upravovat: ../JAK-UPRAVOVAT.txt
# Řádky začínající # hra přeskočí. ID za ROZHOVOR a TAH neměň: drží uložené výsledky a hlas.
"""


def write_conversation(conv) -> str:
    out = [CONVERSATION_HEADER, f"ROZHOVOR: {conv['id']}", f"úroveň: {conv['level']}", f"postava: {conv['character']}",
           f"místo: {conv['station']} | {conv['station_title']}", f"název: {conv['title']}", f"zadání: {conv['goal']}", f"karta: {conv['card']}"]
    if conv["goals"]:
        out += ["", "# Cíle pro Volný rozhovor s AI: ID | povinný/nepovinný | česky pro studenta | anglicky pro AI"]
        out += [f"cíl AI: {g['id']} | {'povinný' if g['required'] else 'nepovinný'} | {g['label']} | {g['condition']}" for g in conv["goals"]]
    for index, variant in enumerate(conv["variants"], 1):
        out.append("")
        if index == 1:
            out.append("# Údaje karty: první varianta je pro Učím se, Zkouška losuje ze všech. V textech jako {klíč}.")
        out.append(f"ÚDAJE KARTY: {index}")
        out += [f"{key} = {value}" for key, value in variant.items()]
    cues = {cue["turn"]: cue for cue in conv["cues"]}
    for turn in conv["turns"]:
        out += ["", "", f"TAH: {turn['id'].rsplit('-', 1)[1]}", f"úroveň: {turn['level']}"]
        if turn["speaker"]:
            out.append(f"mluví: {turn['speaker']}")
        out += [f"replika: {turn['npc']}", f"překlad: {turn['npc_cs']}", f"témata: {', '.join(turn['topics'])}", f"nápověda: {turn['hint']}"]
        cue = cues.get(turn["id"])
        if cue:
            if cue["station"]:
                out.append(f"přejít na místo: {cue['station']}")
            if cue["sign"]:
                out.append("cedule: " + cue["sign"].replace("\n", r"\n"))
            if cue["prop"]:
                out.append(f"ukázat předmět: {cue['prop']}")
        for option in turn["options"]:
            label = "ŠPATNĚ GRAMATICKY" if option["grammar_error"] else ("SPRÁVNĚ" if option["correct"] else "ŠPATNĚ")
            out += ["", f"{label}: {option['text']}", f"  proč: {option['explanation']}", f"  reakce: {option['reaction']}"]
        answer = turn["open"]
        out += ["", "# Vlastní odpověď studenta (kontrola bez internetu)", f"co sdělit: {answer['intent']}"]
        out += [f"musí obsahovat: {' | '.join(group)}" for group in answer["need"]]
        out += [f"nesmí obsahovat: {' | '.join(avoid.split('|'))}" for avoid in answer["avoid"]]
        if answer["polite"]:
            out.append("zdvořile: ano")
        if answer["negation_ok"]:
            out.append("zápor nevadí: ano")
        out += [f"příklad správně: {text}" for text in answer["ok"]]
        out += [f"příklad špatně: {text}" for text in answer["bad"]]
    return "\n".join(out) + "\n"


ENVIRONMENT_HEADER = """\
# Prostředí učebny 04 a jeho postavy. Jak upravovat: ../JAK-UPRAVOVAT.txt
# ikona: bell / plane / plate; oblečení a hlas postav jsou dané modely a nahrávkami ve hře.
"""


def write_environment(env, characters) -> str:
    out = [ENVIRONMENT_HEADER, f"PROSTŘEDÍ: {env['id']}", f"název: {env['title']}", f"ikona: {env['icon']}", f"popis: {env['description']}"]
    for char in characters.values():
        out += ["", f"POSTAVA: {char['id']}", f"jméno: {char['name']}", f"role: {char['role']}", f"oblečení: {char['outfit']}", f"hlas: {char['voice']}"]
    return "\n".join(out) + "\n"


THEORY_HEADER = """\
# Teorie ke Konverzaci v angličtině (učebna 04). Jak upravovat: ../JAK-UPRAVOVAT.txt
# Výstup: souhrn tématu ve hře, docs/konverzace/teorie/*.md a stránka Angličtina v Notionu.
#
# STRÁNKA: id | název             obecná stránka; text pod ní je Markdown až do další STRÁNKY nebo TÉMATU
#                                 (řádek začínající # se vynechá, nadpisy piš tučně)
# TÉMA: ID | úroveň | druh | název  druh: gramatika, funkce nebo slovní zásoba; úroveň podle SERR (A2, B1, B2, B2+)
#   shrnutí: jedna věta (hra: nápověda a souhrn)
#   co / vzorec / kdy / chyby                 (gramatika)
#   co / vhodné / nevhodné                    (komunikační funkce)
#   co / fráze / frázová / brit / výslovnost  (slovní zásoba)
#   příklad: ID tahu | anglická věta přesně z tahu (první varianta karty) | český překlad
"""

GROUP_TITLES = {"grammar": "gramatika", "function": "komunikační funkce", "vocabulary": "slovní zásoba"}


def write_theory(topics, pages) -> str:
    out = [THEORY_HEADER]
    for page_id, page in pages.items():
        out += ["", f"STRÁNKA: {page_id} | {page['title']}", page["body"]]
    group = None
    for topic in topics.values():
        current = (topic["kind"], topic["level"] if topic["kind"] == "grammar" else "")
        if current != group:
            group = current
            title = GROUP_TITLES[topic["kind"]] + (f" {topic['level']}" if current[1] else "")
            out += ["", "", f"# --- {title} " + "-" * max(4, 72 - len(title))]
        out += ["", f"TÉMA: {topic['id']} | {topic['level']} | {KIND_NAMES[topic['kind']]} | {topic['title']}", f"shrnutí: {topic['summary']}"]
        out += [f"{SECTION_KEYS[key]}: {value}" for key, value in topic["sections"]]
        out += [f"příklad: {ex['turn']} | {ex['en']} | {ex['cs']}" for ex in topic["examples"]]
    return "\n".join(out) + "\n"


def slug(text: str, limit: int = 40) -> str:
    plain = norm(text)
    words = re.sub(r"[^a-z0-9]+", " ", plain).split()
    kept = []
    for word in words:
        if kept and len("-".join(kept + [word])) > limit:
            break
        kept.append(word[:limit])
    # A shortened name does not end with a preposition or conjunction.
    while len(kept) > 1 and kept[-1] in {"a", "i", "k", "o", "s", "u", "v", "z", "na", "do", "se", "ve", "ze", "po", "pro"}:
        kept.pop()
    return "-".join(kept) or "rozhovor"
