"""Generate the synthetic English speech corpus. Recordings never enter a game export."""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import random
import re
import subprocess
import unicodedata
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "test-output/speech-eval"
DEFAULT_MODEL = ROOT / "test-output/tts/en_GB-jenny_dioco-medium.onnx"
RATE = 16000
NUMBERS = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
TENS = dict(zip("twenty thirty forty fifty sixty seventy eighty ninety".split(), range(20,100,10)))


def words(text):
    text = unicodedata.normalize("NFKD", text.lower().replace("’", "'"))
    text = "".join(c for c in text if not unicodedata.combining(c))
    # Tokenise alphanumerics as well as times printed as digits.
    text = re.sub(r"\b(\d{1,2}):(\d{2})\b", lambda m: f" {int(m[1])} {int(m[2]):02} " if m[2] != "00" else f" {int(m[1])} oclock ", text)
    raw = re.findall(r"[a-z]+|\d+", text.replace("'", ""))
    result = []
    index = 0
    while index < len(raw):
        word = raw[index]
        if word in TENS and index + 1 < len(raw) and raw[index+1] in NUMBERS[1:10]:
            result.append(str(TENS[word] + NUMBERS.index(raw[index+1])))
            index += 2
            continue
        if word in NUMBERS:
            word = str(NUMBERS.index(word))
        elif word in TENS:
            word = str(TENS[word])
        result.append(word)
        index += 1
    # Put "half/quarter past" on the same footing as recognisers emitting a clock time.
    clock = " ".join(result)
    clock = re.sub(r"\b(half|quarter) past (\d+)\b", lambda m: f"{m[2]} {30 if m[1] == 'half' else 15}", clock)
    clock = re.sub(r"\bquarter to (\d+)\b", lambda m: f"{(int(m[1])-2)%12+1} 45", clock)
    return clock.split()


def contains(text_words, phrase):
    unit = words(phrase)
    return bool(unit) and any(text_words[i:i+len(unit)] == unit for i in range(len(text_words)-len(unit)+1))


def pick(catalogue, corpus, independent, per_group):
    definitions = {c["id"]: c for c in catalogue["conversations"]}
    groups = defaultdict(list)
    for item in corpus["items"]:
        text = item["text"]
        if item["expected"] not in {"correct", "note", "wrong"} or not 7 <= len(text.split()) <= 23:
            continue
        if item["kind"] in {"překlep", "pokus o pokyny", "pokus o pokyny se správným obsahem"}:
            continue
        conv = definitions[item["conversation"]]
        variant = conv["variants"][item["variant"]]
        turn = next(turn for turn in conv["turns"] if turn["id"] == item["turn"])
        keys = set(re.findall(r"{(\w+)}", json.dumps(turn["open"]["need"])))
        keys |= {key+"_wrong" for key in keys}
        facts = sorted({
            variant[key] for key in keys & variant.keys() if contains(words(text), variant[key])
        })
        if not facts:
            # Still measure WER on the other cases, without inventing reference facts.
            facts = [match.group() for match in re.finditer(r"\b[0-9]+(?::[0-9]{2})?\b", text)]
        group = (conv["environment"], conv["level"], item["expected"] != "wrong")
        groups[group].append(dict(item, facts=facts, independent=(item["turn"], text) in independent))
    rng = random.Random(103)
    for group, items in sorted(groups.items()):
        rng.shuffle(items)
        items.sort(key=lambda x: (not bool(x["facts"]), not x["independent"]))
        picked = set()
        for item in items:
            if item["turn"] in picked:
                continue
            yield item
            picked.add(item["turn"])
            if len(picked) == per_group:
                break


def build(model, per_group, quick):
    from piper import PiperVoice, SynthesisConfig
    import numpy as np

    catalogue = json.loads((ROOT / "data/english/conversations.json").read_text(encoding="utf-8"))
    corpus = json.loads((ROOT / "data/english/conversation_open_eval.json").read_text(encoding="utf-8"))
    extra = (ROOT / "tools/conversation_eval_extra.txt").read_text(encoding="utf-8")
    independent = set()
    for line in extra.splitlines():
        if not line.startswith("CONV-"):
            continue
        turn, _, text = line.split("|", maxsplit=2)
        independent.add((turn.strip(), text.strip()))
    source = PiperVoice.load(str(model))
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for i, item in enumerate(pick(catalogue, corpus, independent, per_group)):
        tempo = [("normal", 1.0), ("slow", 1.5)]
        for speed, scale in tempo:
            with wave.open(str(OUT / "piper.wav"), "wb") as target:
                source.synthesize_wav(item["text"], target, SynthesisConfig(length_scale=scale))
            for voice, pitch in [("jenny", 1.0), ("jenny_low", 0.86)]:
                if quick and (speed != "normal" or pitch != (1.0 if i % 2 == 0 else 0.86)):
                    continue
                sample_rate = source.config.sample_rate
                filters = f"asetrate={sample_rate}*{pitch},aresample={RATE},atempo={1/pitch:.6f}"
                pcm = subprocess.run(
                    ["ffmpeg", "-v", "error", "-i", str(OUT/"piper.wav"), "-af", filters, "-f", "s16le", "-ac", "1", "-ar", str(RATE), "-"],
                    check=True, capture_output=True,
                ).stdout
                clean = np.frombuffer(pcm, dtype="<i2").astype(np.float32)
                rng = np.random.default_rng(1000+i)
                # Coloured noise to simulate ventilation/room floor. RMS is -20 dB relative to speech.
                noise = np.convolve(rng.standard_normal(len(clean)), np.ones(16)/4, mode="same")
                noise *= (np.sqrt(np.mean(clean**2))/10) / np.sqrt(np.mean(noise**2))
                for snr, audio in [(None, clean), (20, clean+noise)]:
                    if quick and snr is None:
                        continue
                    filename = f"{i:03d}-{voice}-{speed}-{'room' if snr else 'clean'}.wav"
                    with wave.open(str(OUT/filename), "wb") as target:
                        target.setparams((1, 2, RATE, len(audio), "NONE", "not compressed"))
                        target.writeframes(np.clip(audio, -32768, 32767).astype("<i2").tobytes())
                    rows.append(dict(item, file=filename, voice=voice, speed=speed, snr_db=snr, seconds=len(audio)/RATE))
    (OUT/"piper.wav").unlink(missing_ok=True)
    path = OUT / ("sample.json" if quick else "manifest.json")
    path.write_text(json.dumps({"model_sha256":hashlib.sha256(model.read_bytes()).hexdigest(), "content_version":catalogue["content_version"], "items":rows}, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    print(f"{len(rows)} WAV, {sum(bool(row['facts']) for row in rows)} with key facts: {path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", type=Path, default=DEFAULT_MODEL)
    parser.add_argument("--per-group", type=int, default=3, help="utterances per environment, level and outcome")
    parser.add_argument("--quick", action="store_true", help="one voice/rate with room noise, chosen reproducibly")
    args = parser.parse_args()
    build(args.model, args.per_group, args.quick)
