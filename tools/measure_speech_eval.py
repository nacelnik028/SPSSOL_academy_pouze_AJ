"""Measure CPU inference and score the synthetic corpus for an offline recognizer."""
import argparse
import json
from pathlib import Path
import re
import statistics
import subprocess
from time import perf_counter
import wave

import numpy as np
import psutil

from build_speech_eval import ROOT, OUT, contains, words

DEPS = ROOT / "test-output/ai-deps"
THREADS = 2


def pcm(path):
    with wave.open(str(path), "rb") as file:
        assert file.getframerate() == 16000
        return file.readframes(file.getnframes())


def sherpa(deps):
    import sherpa_onnx as lib

    model = deps/"zipformer"
    decoder = lib.OnlineRecognizer.from_transducer(
        tokens=str(model/"tokens.txt"), encoder=str(model/"encoder-epoch-99-avg-1.int8.onnx"),
        decoder=str(model/"decoder-epoch-99-avg-1.onnx"), joiner=str(model/"joiner-epoch-99-avg-1.int8.onnx"),
        num_threads=THREADS, decoding_method="modified_beam_search", max_active_paths=4,
    )

    def decode(path):
        stream = decoder.create_stream()
        samples = np.frombuffer(pcm(path), dtype="<i2").astype(np.float32)/32768
        stream.accept_waveform(16000, samples)
        stream.accept_waveform(16000, np.zeros(8000, np.float32))
        stream.input_finished()
        while decoder.is_ready(stream):
            decoder.decode_stream(stream)
        return decoder.get_result(stream), None

    return decode


def vosk(deps):
    import vosk as lib

    lib.SetLogLevel(-1)
    model = lib.Model(str(deps/"vosk-model-small-en-us-0.15"))

    def decode(path):
        recognizer = lib.KaldiRecognizer(model, 16000)
        recognizer.AcceptWaveform(pcm(path))
        return json.loads(recognizer.FinalResult())["text"], None

    return decode


def whisper(deps, name):
    executable = deps/"whisper/Release/whisper-cli.exe"

    def decode(path):
        result = subprocess.run(
            [str(executable), "-m", str(deps/(name+".bin")), "-l", "en", "-t", str(THREADS), "-ng", "-nt", "-mc", "0", str(path)],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=True,
        )
        timing = re.search(r"total time\s*=\s*(\d+(?:\.\d+)?)", result.stderr)
        return result.stdout.strip(), float(timing[1]) if timing else None

    return decode


def measure_tts(deps):
    import sherpa_onnx as lib

    model = deps/"vits-piper-en_GB-jenny_dioco-medium-int8"
    started = perf_counter()
    tts = lib.OfflineTts(lib.OfflineTtsConfig(model=lib.OfflineTtsModelConfig(vits=lib.OfflineTtsVitsModelConfig(
        model=str(model/"en_GB-jenny_dioco-medium.onnx"), tokens=str(model/"tokens.txt"), lexicon=str(deps/"lexicon-en-us.txt"),
    ), num_threads=THREADS), max_num_sentences=1))
    load = (perf_counter()-started)*1000
    rows = []
    for text in ["Certainly. What would you like with that?", "I'll ask the chef to check the ingredients before we prepare your meal.", "I understand. Could you tell me how many people are travelling with you?"] * 3:
        started = perf_counter()
        audio = tts.generate(text)
        rows.append((perf_counter()-started)*1000)
        if not len(audio.samples):
            raise RuntimeError("Piper generated no audio")
    return {"load_ms":round(load,1), "sentence_times_ms":[round(value,1) for value in rows], "median_ms":round(statistics.median(rows),1)}


def edits(reference, actual):
    previous = list(range(len(actual)+1))
    for i, expected in enumerate(reference,1):
        current = [i]
        for j, word in enumerate(actual,1):
            current.append(min(current[-1]+1, previous[j]+1, previous[j-1]+(expected != word)))
        previous = current
    return previous[-1]


def measure(args):
    source = json.loads(args.manifest.read_text(encoding="utf-8"))
    started = perf_counter()
    decoders = {"sherpa":sherpa, "vosk":vosk}
    native = None
    if args.engine == "native":
        native = json.loads(args.manifest.with_name("native-transcripts.json").read_text(encoding="utf-8"))
        transcripts = {row["file"]:row for row in native["rows"]}

        def decode(path):
            row = transcripts[path.name]
            return row["text"], row["ms"]
    else:
        decode = decoders[args.engine](args.deps) if args.engine in decoders else whisper(args.deps, args.engine)
    load = native["smoke"]["load_ms"] if native else (perf_counter()-started)*1000
    rows = []
    for item in source["items"]:
        started = perf_counter()
        transcript, internal_time = decode(args.manifest.parent/item["file"])
        ms = round(internal_time if native else (perf_counter()-started)*1000,1)
        reference, actual = words(item["text"]), words(transcript)
        rows.append(dict(item, transcript=transcript, reference_words=len(reference), edits=edits(reference,actual),
                         kept=all(contains(actual, fact) for fact in item["facts"]), elapsed_ms=ms, engine_ms=internal_time))
    with_data = [row for row in rows if row["facts"]]
    times = [row["elapsed_ms"] for row in rows if 3 <= row["seconds"] <= 8] or [row["elapsed_ms"] for row in rows]
    ms = statistics.median(times)
    result = {
        "engine":args.engine, "threads":THREADS, "count":len(rows), "keyed":len(with_data),
        "wer_pct":round(100*sum(row["edits"] for row in rows)/sum(row["reference_words"] for row in rows),2),
        "key_facts_pct":round(100*sum(row["kept"] for row in with_data)/max(1,len(with_data)),2),
        "load_ms":round(load,1), "median_3_to_8_s_ms":round(ms,1),
        "p90_3_to_8_s_ms": round(statistics.quantiles(times,n=10)[8],1) if len(times)>1 else ms,
        "matched_facts":sum(row["kept"] for row in with_data),
    }
    if native:
        result["speech_smoke"] = native["smoke"]
    if args.engine in decoders:
        memory = psutil.Process().memory_info()
        result["peak_working_set_mib"] = round(getattr(memory,"peak_wset",memory.rss)/2**20,1)
    if args.tts:
        result["tts"] = measure_tts(args.deps)
        result["combined_peak_mib"] = round(getattr(psutil.Process().memory_info(), "peak_wset", psutil.Process().memory_info().rss)/2**20,1)
    report = {"metrics":result,"samples":rows}
    dest = args.manifest.with_name(f"{args.manifest.stem}-{args.engine}.json")
    dest.write_text(json.dumps(report, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", choices=["sherpa","vosk","tiny.en","base.en","native"])
    parser.add_argument("--manifest", type=Path, default=OUT/"manifest.json")
    parser.add_argument("--deps", type=Path, default=DEPS)
    parser.add_argument("--tts", action="store_true")
    measure(parser.parse_args())
