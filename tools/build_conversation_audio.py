"""Offline voices of the conversation characters (04 / Konverzace v angličtině).

Started from tools/build_london_audio.py (London, removed in 2.4.0). Asset creation
only: Piper 1.5+ and ffmpeg on PATH. The pinned Piper voice is downloaded
to test-output/ai-deps/ and used only to generate clips.
Runtime exports need neither Python, the model, the Internet nor a TTS engine.

Each question and reaction to a correct answer, in every card variant of
data/english/conversations.json, gets a normal and a slow clip, mono MP3
16 kbit/s 16 kHz, in assets/audio/conversation/. The manifest
data/english/conversation_audio.json maps id -> voice -> exact text -> files ->
SHA256 (ConversationSpeech looks lines up by voice and text). Clips whose text
did not change are kept when the model matches (synthesis is stochastic; the clips are the
verified ones with their hashes). Unused clips are deleted.

Voices (licences in data/english/AUDIO_LICENSE.txt):
  jenny      Jenny (Dioco), Piper medium, British English.
  jenny_low  the same voice synthesised, then lowered by ffmpeg (asetrate 0.86,
             tempo restored) for the male characters; a derived rendering of the
             same permitted generated speech, not another person's voice.
Usage: python tools/build_conversation_audio.py [--model PATH] [--force]
"""
import argparse, hashlib, json, subprocess, wave
from pathlib import Path
from build_ai_speech import CACHE, JENNY_MODEL, JENNY_URL, download

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/audio/conversation"
MANIFEST = ROOT / "data/english/conversation_audio.json"
WORK = ROOT / "test-output/tts-conversation"
SLOW = 1.5
LOW_RATE = 0.86
VOICES = {
    "jenny": {"name": "Jenny (Dioco)", "source": "https://github.com/dioco-group/jenny-tts-dataset",
              "model": JENNY_URL + "MODEL_CARD", "pitch": 1.0},
    "jenny_low": {"name": "Jenny (Dioco), lowered pitch", "source": "https://github.com/dioco-group/jenny-tts-dataset",
                  "model": JENNY_URL + "MODEL_CARD", "pitch": LOW_RATE},
}


def lines_needed():
    catalogue = json.loads((ROOT / "data/english/conversations.json").read_text(encoding="utf-8"))
    wanted = {}
    for conv in catalogue["conversations"]:
        for variant in conv["variants"]:
            for turn in conv["turns"]:
                voice = catalogue["characters"][turn["speaker"]]["voice"]
                reaction = next(option["reaction"] for option in turn["options"] if option["correct"])
                for line in (turn["npc"], reaction):
                    text = line.format(**variant)
                    key = voice + "|" + text
                    if key not in wanted:
                        wanted[key] = {"id": "CA" + hashlib.sha1(key.encode("utf-8")).hexdigest()[:10], "voice": voice, "text": text, "turns": []}
                    if turn["id"] not in wanted[key]["turns"]:
                        wanted[key]["turns"].append(turn["id"])
    return list(wanted.values()), catalogue["content_version"]


def sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def encode(wav: Path, target: Path, pitch: float):
    filters = ["-ac", "1", "-ar", "16000"]
    if pitch != 1.0:
        filters = ["-af", "asetrate=22050*%.3f,aresample=22050,atempo=%.4f" % (pitch, 1.0 / pitch), "-ac", "1", "-ar", "16000"]
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav)] + filters +
                   ["-c:a", "libmp3lame", "-b:a", "16k", str(target)], check=True)


def duration(path: Path) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", str(path)],
                         capture_output=True, text=True, check=True).stdout.strip()
    return round(float(out), 3)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--model", type=Path)
    parser.add_argument("--force", action="store_true", help="synthesise every clip again")
    args = parser.parse_args()
    from piper import PiperVoice, SynthesisConfig
    model_path = args.model
    if model_path is None:
        CACHE.mkdir(parents=True,exist_ok=True)
        download(JENNY_MODEL)
        download(JENNY_MODEL+".json")
        model_path = CACHE / JENNY_MODEL
    model_digest = sha(model_path)
    voice_model = PiperVoice.load(str(model_path))
    OUT.mkdir(parents=True, exist_ok=True)
    WORK.mkdir(parents=True, exist_ok=True)
    old = {}
    if MANIFEST.exists():
        previous_manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        if previous_manifest.get("model_sha256") == model_digest:
            old = {row["id"]:row for row in previous_manifest.get("lines",[])}
    needed, content_version = lines_needed()
    rows, made = [], 0
    for line in needed:
        row = dict(line)
        previous = old.get(line["id"])
        for variant, scale in [("normal", 1.0), ("slow", SLOW)]:
            target = OUT / f"{line['id']}-{variant}.mp3"
            reuse = (not args.force and previous is not None and previous.get("text") == line["text"] and target.exists()
                     and sha(target) == previous.get(variant + "_sha256"))
            if not reuse:
                wav = WORK / f"{line['id']}-{variant}.wav"
                with wave.open(str(wav), "wb") as stream:
                    voice_model.synthesize_wav(line["text"], stream, SynthesisConfig(length_scale=scale))
                encode(wav, target, VOICES[line["voice"]]["pitch"])
                made += 1
            row[variant] = "res://" + target.relative_to(ROOT).as_posix()
            row[variant + "_sha256"] = sha(target)
            row[variant + "_seconds"] = duration(target)
        rows.append(row)
    keep = {Path(r["normal"]).name for r in rows} | {Path(r["slow"]).name for r in rows}
    removed = 0
    for path in OUT.glob("*.mp3"):
        if path.name not in keep:
            path.unlink(); removed += 1
            imported = path.with_suffix(".mp3.import")
            if imported.exists(): imported.unlink()
    total = sum(p.stat().st_size for p in OUT.glob("*.mp3"))
    manifest = {"format": 1, "content_version": content_version, "voices": VOICES,
                "model_sha256": model_digest,
                "encoding": "mono MP3 16 kbit/s 16 kHz; slow = Piper length_scale %.1f" % SLOW,
                "total_bytes": total, "lines": rows}
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Konverzace audio: {len(rows)} replik, {len(rows) * 2} klipů, nově syntetizováno {made}, smazáno {removed}, celkem {total} B")


if __name__ == "__main__":
    main()
