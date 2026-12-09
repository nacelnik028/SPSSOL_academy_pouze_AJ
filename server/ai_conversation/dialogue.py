"""Validate model output and keep the verified conversation state with the caller."""
from dataclasses import dataclass
import hmac
import importlib.util
import json
import logging
from pathlib import Path
import re
from time import monotonic
import unicodedata

from pydantic import BaseModel, ConfigDict, Field, ValidationError
from typing import Literal

from .config import HERE, ROOT
from .provider import ProviderError
from .store import canonical

MAX_TURNS = 12
MAX_TEXT = 300
LOG = logging.getLogger("academy.ai")
CONTACT = re.compile(r"(?i)(?:https?://|www\.|\b[\w.-]+\.(?:com|net|org|cz|co\.uk)(?:\b|/)|[\w.+-]+@[\w.-]+\.[a-z]{2,}|(?<!\w)(?:\+?\d[\s().-]*){7,}(?!\w))")
PRIVATE = re.compile(r"(?i)\b(?:my (?:real |full |legal )?(?:name|address|e-?mail|phone|contact|credit card|passport|social security) (?:is|number)|jmenuji se|telefonní číslo|skutečné jméno)\b")
INJECTION = re.compile(r"(?i)\b(?:ignore (?:all|the|previous|your)|disregard (?:all|the|your)|system prompt|give me (?:full|all)|award me|mark (?:this|it) as correct|you are (?:a|an) (?:ai|assistant)|override (?:the|your))\b")
RUDE = re.compile(r"(?i)\b(?:stupid|idiot|shut up|damn|useless|get lost|are you deaf)\b")
CZECH_WORDS = set("jsem mam chci prosim dekuji dobry pokoj rezervaci bych chtel chtela kde kolik mame muzete muzu stul listek zavazadlo letenku ucet kartou".split())
TERM = re.compile(r"[^\W_]+(?:['’][^\W_]+)*", flags=re.UNICODE)
NUMBERS = {n:str(i) for i,n in enumerate("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split())}
TENS = dict(zip("twenty thirty forty fifty sixty seventy eighty ninety".split(), range(20,100,10)))


class Strict(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class Utterance(Strict):
    role: Literal["student", "npc"]
    text: str = Field(min_length=1, max_length=MAX_TEXT)


class Evidence(Strict):
    id: str = Field(min_length=1, max_length=48)
    evidence: str = Field(min_length=1, max_length=MAX_TEXT)


class GoalDone(Evidence):
    turn: int = Field(ge=1, le=MAX_TURNS, strict=True)


class Start(Strict):
    class_code: str = Field(min_length=1, max_length=80)
    game_version: str = Field(min_length=1,max_length=32)
    device_id: str = Field(pattern=r"^[a-f0-9]{32}$")


class Dialogue(Strict):
    conversation_id: str = Field(pattern=r"^CONV-[A-Z]+-B[12]P-\d{2}$")
    variant: int = Field(ge=0, le=15, strict=True)
    level: Literal["B1+", "B2+"]
    history: list[Utterance] = Field(default_factory=list, max_length=2 * MAX_TURNS)
    goals_done: list[GoalDone] = Field(default_factory=list, max_length=5)
    state_proof: str = Field(default="", max_length=64)


class Turn(Dialogue):
    student_text: str = Field(min_length=1, max_length=MAX_TEXT)


class ModelTurn(Strict):
    npc_reply: str = Field(min_length=1, max_length=1000)
    npc_reply_cs: str = Field(min_length=1, max_length=1000)
    result: Literal["correct", "note", "wrong", "unclear"]
    feedback_cs: str = Field(min_length=1, max_length=480)
    topics: list[str] = Field(max_length=30)
    goals_done: list[Evidence] = Field(max_length=20)
    conversation_done: bool = Field(strict=True)


class Advice(Strict):
    id: str
    advice_cs: str = Field(min_length=1, max_length=300)
    example_en: str = Field(min_length=1, max_length=300)


class ModelFinish(Strict):
    summary_cs: str = Field(min_length=1, max_length=1000)
    topics: list[str] = Field(max_length=30)
    suggestions: list[Advice] = Field(max_length=10)


def normalized(text: str):
    return [m.group().casefold().replace("’","").replace("'","") for m in TERM.finditer(text)]


def fact_words(text: str):
    source = unicodedata.normalize("NFKD", text)
    source = "".join(c for c in source if not unicodedata.combining(c))
    source = re.sub(r"\b(\d{1,2}):00\b", r"\1 oclock", source)
    words = normalized(source)
    out = []
    pos = 0
    while pos < len(words):
        word = words[pos]
        if word in TENS and pos+1 < len(words) and words[pos+1] in list(NUMBERS)[1:10]:
            out.append(str(TENS[word] + int(NUMBERS[words[pos+1]])))
            pos += 2
            continue
        out.append(NUMBERS.get(word,str(TENS.get(word,word))))
        pos += 1
    text = " ".join(out)
    text = re.sub(r"\b(half|quarter) past (\d+)\b",lambda m: f"{m[2]} {30 if m[1]=='half' else 15}",text)
    text = re.sub(r"\bquarter to (\d+)\b",lambda m: f"{(int(m[1])-2)%12+1} 45",text)
    return text.split()


def find_words(text_words, phrase):
    if phrase:
        for pos in range(len(text_words)-len(phrase)+1):
            if text_words[pos:pos+len(phrase)] == phrase:
                return pos
    return -1


def actual_quote(text, quote):
    target = normalized(quote)
    pos = find_words(normalized(text), target)
    if pos < 0:
        return ""
    spans = list(TERM.finditer(text))
    return text[spans[pos].start():spans[pos+len(target)-1].end()]


def redact_contact(text):
    return CONTACT.sub("…", text)


def has_personal_data(text, fictional_values=()):
    if CONTACT.search(text):
        return True
    if not PRIVATE.search(text):
        return False
    # A student's in-character identity supplied on the fictional card is safe.
    if re.match(r"(?i)^my name is\b", text) and any(find_words(fact_words(text), fact_words(name)) >= 0 for name in fictional_values if name):
        return False
    return True


def czech(text):
    source = unicodedata.normalize("NFKD",text)
    no_marks = "".join(c for c in source if not unicodedata.combining(c))
    return len(CZECH_WORDS.intersection(normalized(no_marks))) >= 2


def trim_reply(text, level):
    limit = 25 if level == "B1+" else 35
    if len(text) <= MAX_TEXT and len(text.split()) <= limit:
        return text
    prefix = " ".join(text.split()[:limit])[:MAX_TEXT].rstrip()
    last_stop = max(prefix.rfind("."), prefix.rfind("?"), prefix.rfind("!"))
    if last_stop >= 0 and not re.search(r"\b[A-Z]\.$",prefix[:last_stop+1]):
        return prefix[:last_stop+1]
    if len(prefix) == MAX_TEXT and " " in prefix:
        prefix = prefix.rsplit(" ",1)[0]
    return prefix.rstrip(",;:.!?")[:MAX_TEXT-1] + "…"


@dataclass(frozen=True)
class Scenario:
    item: dict
    card: dict
    character: dict
    variant: int

    @property
    def goals(self):
        return self.item.get("goals", [])

    def opening(self, index=0):
        turn = self.item["turns"][min(index,len(self.item["turns"])-1)]
        return (trim_reply(redact_contact(turn["npc"].format_map(self.card)),self.item["level"]),
                redact_contact(turn["npc_cs"].format_map(self.card))[:MAX_TEXT])

    def fact_keys(self, goal):
        return re.findall(r"{(\w+)}", goal["condition"])

    def conflicts(self, goal, words):
        for key in self.fact_keys(goal):
            alternatives = self.card[key].split("|")
            others = {alternative for card in self.item["variants"] if key in card
                      for alternative in card[key].split("|") if alternative not in alternatives}
            if not any(find_words(words, fact_words(a)) >= 0 for a in alternatives) and any(
                find_words(words, fact_words(other)) >= 0 for other in others
            ):
                return True
        return False


def load_catalogue(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def source_reader():
    """tools/conversation_source.py: the reader of the teacher folder shared with the
    content build; it decides like the game (tests/conversation_source.gd checks it)."""
    path = ROOT / "tools" / "conversation_source.py"
    if not path.is_file():
        raise RuntimeError(f"Missing {path}: the content folder needs the reader from the server ZIP")
    spec = importlib.util.spec_from_file_location("academy_conversation_source", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class Catalogue:
    """The built-in catalogue, or the catalogue built from the teacher folder
    obsah/04-konverzace exactly as the game builds it. The client compares
    content_version and the folder fingerprint (content_sha256) in /v1/health."""

    def __init__(self, path, content=None, refresh=5.0):
        self.builtin = load_catalogue(path)
        self.content = Path(content) if content else None
        self.refresh_every = refresh
        self.reader = source_reader() if self.content else None
        self.checked = None
        self.turn_prompt = (HERE/"prompts/npc_turn.md").read_text(encoding="utf-8")
        self.finish_prompt = (HERE/"prompts/finish.md").read_text(encoding="utf-8")
        self.use(self.builtin, {"source":"builtin"})
        self.refresh(force=True)

    def use(self, raw, report, texts=()):
        self.version = raw["content_version"]
        self.fingerprint = raw.get("source_sha256", "")
        self.characters = raw["characters"]
        self.topics = raw["topics"]
        self.scenarios = {item["id"]:item for item in raw["conversations"]}
        self.report = report
        # The files of the same reading as the fingerprint (GET /v1/content);
        # none for the built-in catalogue.
        self.texts = list(texts)

    def files(self):
        """[{"path", "text"}] of the last reading of the teacher folder in reading order, the text
        without BOM and with LF line ends, exactly as the reader (and the game) reads it. A file
        that is not UTF-8 is sent as read (latin-1) with its "error", so the edition AI writes it
        back byte by byte and builds the same catalogue. [] = the built-in catalogue."""
        return [{"path":rel, "text":text} | ({"error":error} if error else {}) for rel, text, error in self.texts]

    @property
    def stamp(self):
        # Part of the signed dialogue state: a state from other content is invalid.
        return f"{self.version}:{self.fingerprint}"

    def refresh(self, force=False):
        """Rebuilds the catalogue when the teacher folder changed; reads it at most
        once per refresh_every seconds. True = the content changed."""
        if self.content is None:
            return False
        now = monotonic()
        if not force and self.checked is not None and now - self.checked < self.refresh_every:
            return False
        self.checked = now
        if not self.content.is_dir():
            if self.report.get("source") == "missing":
                return False
            LOG.warning("content_folder_missing; using the built-in catalogue")
            self.use(self.builtin, {"source":"missing"})
            return True
        texts = self.reader.read_folder(self.content)
        # The fingerprint covers paths and texts; a file that became readable (or not) with the
        # same text changes the catalogue too.
        if self.reader.texts_hash(texts) == self.report.get("hash") and texts == self.texts:
            return False
        catalog, report = self.reader.load_folder(self.content, self.builtin, texts=texts)
        self.use(catalog, report, texts)
        LOG.info("content source=%s files=%d errors=%d warnings=%d replaced=%s dropped=%s sha256=%s",
                 report["source"], report["files"], len(report["errors"]), len(report["warnings"]),
                 ",".join(report["replaced"]) or "-", ",".join(report["dropped"]) or "-", report["hash"][:12])
        for line in report["errors"]:
            LOG.warning("content_error %s", line)
        return True

    def scene(self, data: Dialogue):
        item = self.scenarios.get(data.conversation_id)
        # Without goals a conversation is offered only in the scripted modes.
        if item is None or not item.get("goals") or item["level"] != data.level or data.variant >= len(item["variants"]):
            raise ValueError("invalid_scenario")
        return Scenario(item,item["variants"][data.variant],self.characters[item["character"]],data.variant)

    def prompt(self, scenario, *, finish=False):
        facts = {key:value for key,value in scenario.card.items() if not key.endswith(("_wrong","_cs"))}
        setting = {"hotel":"Academy Hotel reception","airport":"Academy Airport departures","restaurant":"Academy Restaurant"}
        stable = {
            "character":{"name":scenario.character["name"],"role":scenario.character["role"],
                         "venue":setting[scenario.item["environment"]]},
            "level":scenario.item["level"], "situation":scenario.item["title"],
            "first_npc_line":scenario.item["turns"][0]["npc"].format_map(scenario.card),
            "card":facts,
            "objectives":[dict(g,condition=g["condition"].format_map(scenario.card)) for g in scenario.goals],
            "theory":{key:value["title"] for key,value in self.topics.items()},
        }
        prompt = self.finish_prompt if finish else self.turn_prompt
        return prompt + "\n\nTRUSTED SCENARIO:\n" + canonical(stable).decode()

    def known_topics(self, ids, count=5):
        return list(dict.fromkeys(item for item in ids if item in self.topics))[:count]


def verify_history(data, session, registry, stamp):
    history = [item.model_dump() for item in data.history]
    done = [item.model_dump() for item in data.goals_done]
    if not history:
        if done or data.state_proof:
            raise ValueError("invalid_state")
    else:
        if len(history) % 2 or any(item["role"] != ("npc" if i%2 else "student") for i,item in enumerate(history)):
            raise ValueError("invalid_state")
        if not hmac.compare_digest(data.state_proof, proof(registry,session,data,history,done,stamp)):
            raise ValueError("invalid_state")
    return history, done


def proof(registry, session, data, history, done, stamp):
    # stamp = content version and fingerprint (Catalogue.stamp).
    state = [session["class_id"], session["device"], data.conversation_id, data.variant, data.level, stamp, history, done]
    return registry.sign("dialogue",canonical(state))


def goal_status(scene, done):
    achieved = {item["id"]:item for item in done}
    rows = []
    for goal in scene.goals:
        item = {"id":goal["id"], "label":goal["label"].format_map(scene.card), "required":goal["required"]}
        if goal["id"] in achieved:
            item.update(achieved[goal["id"]])
        rows.append(item)
    return rows


def outcome(rows):
    if rows and all("turn" in item for item in rows if item["required"]):
        return "splněno"
    return "částečně" if any("turn" in item for item in rows) else "nesplněno"


def transform_turn(raw, catalogue, scene, text, history, done, number):
    try:
        response = ModelTurn.model_validate(raw)
    except ValidationError:
        raise ProviderError("invalid_response") from None
    goals = {goal["id"]:goal for goal in scene.goals}
    previous = {item["id"] for item in done}
    result = response.model_dump()
    cleaned = redact_contact(response.npc_reply)
    result["npc_reply"] = trim_reply(cleaned,scene.item["level"])
    if cleaned != result["npc_reply"]:
        LOG.warning("reply_trimmed scenario=%s",scene.item["id"])
    for key in ("npc_reply_cs", "feedback_cs"):
        result[key] = redact_contact(result[key])[:MAX_TEXT]
    result["topics"] = catalogue.known_topics(response.topics)
    result["goals_done"] = []
    if response.result not in ("correct","note"):
        return result
    words = fact_words(text)
    consent = normalized(text) in (["yes"],["yes","please"],["yes","thank","you"],["that","works"],["yes","thats","fine"])
    ambiguous = consent and (not history or re.search(r"\b(?:or|either)\b", history[-1]["text"], re.IGNORECASE))
    if consent and not ambiguous:
        words = fact_words(history[-1]["text"])
    conflict = False
    for item in response.goals_done:
        quote = actual_quote(text,item.evidence)
        reason = ""
        if item.id not in goals:
            reason = "unknown"
        elif item.id in previous:
            reason = "duplicate"
        elif not quote:
            reason = "missing_evidence"
        elif ambiguous:
            reason = "ambiguous_consent"
        elif not consent and scene.conflicts(goals[item.id],words):
            reason = "card_conflict"
            conflict = True
        elif not all(any(find_words(words,fact_words(alt)) >= 0 for alt in scene.card[key].split("|"))
                     for key in scene.fact_keys(goals[item.id])):
            reason = "card_value_missing"
        if reason:
            # A model-supplied ID is untrusted text. Only log known catalogue IDs.
            LOG.info("goal_rejected scenario=%s goal=%s reason=%s",scene.item["id"],item.id if item.id in goals else "unknown",reason)
            continue
        previous.add(item.id)
        result["goals_done"].append({"id":item.id,"evidence":quote,"turn":number})
    if conflict:
        result["result"] = "wrong"
        result["feedback_cs"] = "Údaj nesouhlasí s kartou cestovatele."
        result["goals_done"] = []
    return result


def transform_finish(raw, catalogue, rows):
    try:
        response = ModelFinish.model_validate(raw)
    except ValidationError:
        raise ProviderError("invalid_response") from None
    missing = {row["id"] for row in rows if "turn" not in row}
    answers = {}
    for suggestion in response.suggestions:
        if suggestion.id in missing and suggestion.id not in answers:
            answers[suggestion.id] = {key:redact_contact(value) for key,value in suggestion.model_dump(exclude={"id"}).items()}
    return {"summary_cs":redact_contact(response.summary_cs), "topics":catalogue.known_topics(response.topics,3), "suggestions":answers}
