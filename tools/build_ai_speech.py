"""Build the optional native speech runtime from checked official artifacts (Windows and Android)."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import filecmp
from pathlib import Path
import shutil
import subprocess
import tarfile
import urllib.request
import zipfile
import os

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT/"test-output/ai-deps"
SOURCE = ROOT/"native/ai_speech"
RUNTIME = ROOT/"ai_runtime"
SHERPA = "https://github.com/k2-fsa/sherpa-onnx/releases/download/"
GODOT_REF = "e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77"
WHISPER_REF = "9386f239401074690479731c1e41683fbbeac557"
WINDOWS_SHERPA = "sherpa-onnx-v2.0.3-win-x64-shared-MT-MinSizeRel"
JENNY_REF = "cf910fb59f1d79ab3b625a63993a108751c6c25d"
JENNY_MODEL = "en_GB-jenny_dioco-medium.onnx"
JENNY_URL = f"https://huggingface.co/rhasspy/piper-voices/resolve/{JENNY_REF}/en/en_GB/jenny_dioco/medium/"
ASSETS = {
    "godot-cpp.tar.gz": ("https://codeload.github.com/godotengine/godot-cpp/tar.gz/"+GODOT_REF, "d4c03daf46c8bef4544614182b0762c3e32789151c7f8f44e8eb2053d5cddeba"),
    "whisper-src.tar.gz": ("https://codeload.github.com/ggml-org/whisper.cpp/tar.gz/"+WHISPER_REF, "0cc49e22729edd3cd2e7727522b456f459e1860fe65e975b39ce1a194857f9d5"),
    "sherpa-windows.tar.bz2": (SHERPA+"v2.0.3/"+WINDOWS_SHERPA+".tar.bz2", "5e2619053f877c6cd4927320bc79fcd310dc96c17050ac208febeb4df00277f4"),
    "sherpa-android.tar.bz2": (SHERPA+"v2.0.3/sherpa-onnx-v2.0.3-android.tar.bz2", "2a30b222abae6d5cf544df4a1c27944279449c25dbb9c755097189cb45db1df0"),
    JENNY_MODEL: (JENNY_URL+JENNY_MODEL, "62ba183a504cfcd8816ec1b50ee856ed318ccc9dd22fd0bedd7d839c95dfa20e"),
    JENNY_MODEL+".json": (JENNY_URL+JENNY_MODEL+".json", "e489b3990e455d6378f12dbb4afa11e8e692a0168f1ed8e5c285dd2f08547567"),
    "jenny-MODEL_CARD": (JENNY_URL+"MODEL_CARD", "851f5b7ffe4b50ff3235192baef96a1943cda6b4bfa1c9badcf6cf78b6ffc292"),
    "lexicon-en-us.txt": (SHERPA+"tts-models/lexicon-en-us.txt", "8b67ae549a465eee78f92ecb74644ad90c3c58ce65f19c68baf85878a10ef73a"),
    "tiny.en.bin": ("https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.en-q5_1.bin", "c77c5766f1cef09b6b7d47f21b546cbddd4157886b3b5d6d4f709e91e66c7c2b"),
    "sherpa-license.txt": ("https://raw.githubusercontent.com/k2-fsa/sherpa-onnx/v2.0.3/LICENSE", "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30"),
    "llvm.zip": ("https://github.com/mstorsjo/llvm-mingw/releases/download/20261117/llvm-mingw-20261117-ucrt-x86_64.zip", "4d002e330a0f703625aa5ccbc37e96f8f824413e163bfc7336774aabd2c3a412"),
}


def download(name):
    target = CACHE/name
    url, expected = ASSETS[name]
    if not target.is_file():
        temporary = target.with_suffix(target.suffix+".download")
        request = urllib.request.Request(url,headers={"User-Agent":"SPSSOL Academy development"})
        with urllib.request.urlopen(request,timeout=90) as response, temporary.open("wb") as file:
            shutil.copyfileobj(response,file)
        temporary.replace(target)
    with target.open("rb") as file:
        if hashlib.file_digest(file,"sha256").hexdigest() != expected:
            raise RuntimeError("SHA256 mismatch for "+name)
    mark = target.with_suffix(target.suffix+".extracted")
    if mark.is_file() and mark.read_text() == expected:
        return
    if target.suffix in {".gz",".bz2"}:
        with tarfile.open(target) as archive:
            archive.extractall(CACHE,filter="data")
    elif target.suffix == ".zip":
        with zipfile.ZipFile(target) as archive:
            archive.extractall(CACHE)
    else:
        return
    mark.write_text(expected)


def run(args):
    subprocess.run([str(value) for value in args],check=True,cwd=ROOT)


def stage_file(source, target):
    if not target.is_file() or not filecmp.cmp(source,target,shallow=False):
        shutil.copy2(source,target)


def stage_models():
    import json
    import onnx
    from onnxruntime.quantization import QuantType, quantize_dynamic

    models = RUNTIME/"models"
    models.mkdir(parents=True,exist_ok=True)
    config = json.loads((CACHE/(JENNY_MODEL+".json")).read_text(encoding="utf-8"))
    model = onnx.load(CACHE/JENNY_MODEL)
    onnx.helper.set_model_props(model,{
        "n_speakers":str(config["num_speakers"]), "model_type":"vits", "comment":"piper",
        "language":"English", "has_espeak":"1", "voice":config["espeak"]["voice"],
        "sample_rate":str(config["audio"]["sample_rate"]),
    })
    intermediate = CACHE/"jenny-sherpa.onnx"
    quantized = CACHE/"jenny-sherpa-int8.onnx"
    onnx.save(model,intermediate)
    quantize_dynamic(intermediate,quantized,weight_type=QuantType.QUInt8)
    onnx.checker.check_model(str(quantized))
    stage_file(quantized,models/"jenny.onnx")
    stage_file(CACHE/"tiny.en.bin",models/"whisper.bin")
    phonemes = {symbol:ids[0] for symbol,ids in config["phoneme_id_map"].items()}
    # sherpa-onnx accepts one code point per phoneme. Use private-use
    # characters for Piper's diphthongs and map the lexicon to those IDs.
    aliases = {"".join(cluster):chr(0xE000+phonemes["".join(cluster)]) for cluster in config["vowel_clusters"]}
    tokens = [(aliases.get(symbol,symbol),index) for symbol,index in phonemes.items()]
    tokens.sort(key=lambda token: token[1])
    (models/"tokens.txt").write_text("".join(f"{symbol} {index}\n" for symbol,index in tokens),encoding="utf-8",newline="\n")
    with (CACHE/"lexicon-en-us.txt").open(encoding="utf-8") as source, (models/"lexicon.txt").open("w",encoding="utf-8",newline="\n") as out:
        for line in source:
            words, split, phones = line.partition(" || ")
            for cluster, alias in aliases.items():
                phones = phones.replace(" ".join(cluster),alias)
            out.write(words+split+phones)
    notices = RUNTIME/"notices"
    notices.mkdir(exist_ok=True)
    stage_file(CACHE/"jenny-MODEL_CARD",notices/"jenny-MODEL_CARD.txt")


def build(target, cmake, ninja, sdk):
    windows = CACHE/WINDOWS_SHERPA
    stage = RUNTIME/target
    stage.mkdir(parents=True,exist_ok=True)
    build_dir = CACHE/("build-"+target)
    params = [
        f"-DCMAKE_MAKE_PROGRAM={ninja}", "-DCMAKE_BUILD_TYPE=Release",
        f"-DGODOT_CPP={CACHE/('godot-cpp-'+GODOT_REF)}", f"-DWHISPER_CPP={CACHE/('whisper.cpp-'+WHISPER_REF)}",
        f"-DSHERPA_HEADERS={windows/'include'}",
    ]
    if target == "windows":
        llvm = CACHE/"llvm-mingw-20261117-ucrt-x86_64/bin"
        library = windows/"lib"
        params += [f"-DCMAKE_C_COMPILER={llvm/'clang.exe'}", f"-DCMAKE_CXX_COMPILER={llvm/'clang++.exe'}",
                   f"-DSHERPA_C_API={library/'sherpa-onnx-c-api.lib'}"]
        files = ("academy_speech.dll","onnxruntime.dll","onnxruntime_providers_shared.dll","sherpa-onnx-c-api.dll")
    else:
        ndk = sdk/"ndk/29.0.14206865"
        library = CACHE/"jniLibs/arm64-v8a"
        params += [f"-DCMAKE_TOOLCHAIN_FILE={ndk/'build/cmake/android.toolchain.cmake'}",
                   "-DANDROID_ABI=arm64-v8a", "-DANDROID_PLATFORM=android-29", "-DANDROID_STL=c++_static",
                   "-DGGML_CPU_ARM_ARCH=armv8-a", f"-DSHERPA_C_API={library/'libsherpa-onnx-c-api.so'}",
                   f"-DORT_LIBRARY={library/'libonnxruntime.so'}"]
        files = ("libacademy_speech.so","libonnxruntime.so","libsherpa-onnx-c-api.so")
    run([cmake,"-G","Ninja","-S",SOURCE,"-B",build_dir,*params])
    run([cmake,"--build",build_dir,"--target","academy_speech","--parallel","8"])
    stage_file(build_dir/files[0],stage/files[0])
    for name in files[1:]:
        stage_file(library/name,stage/name)
    notices = RUNTIME/"notices"
    notices.mkdir(exist_ok=True)
    licenses = {
        "sherpa-onnx-LICENSE.txt": CACHE/"sherpa-license.txt",
        "whisper.cpp-LICENSE.txt": CACHE/("whisper.cpp-"+WHISPER_REF)/"LICENSE",
        "godot-cpp-LICENSE.txt": CACHE/("godot-cpp-"+GODOT_REF)/"LICENSE.md",
        "onnxruntime-LICENSE.txt": SOURCE/"licenses/onnxruntime-LICENSE.txt",
        "onnxruntime-ThirdPartyNotices.txt": SOURCE/"licenses/onnxruntime-ThirdPartyNotices.txt",
    }
    for file, source in licenses.items():
        shutil.copy2(source,notices/file)
    shutil.copy2(SOURCE/"academy_speech.gdextension.in",RUNTIME/"academy_speech.gdextension")
    print(target, sum((stage/f).stat().st_size for f in files), "bytes of native runtime", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--target",choices=("windows","android","both"),default="both")
    parser.add_argument("--models-only",action="store_true",help="Prepare only the models and voice credits")
    parser.add_argument("--cmake",default="cmake")
    parser.add_argument("--ninja",default="ninja")
    parser.add_argument("--sdk",type=Path,default=Path(os.getenv("ANDROID_HOME",Path(os.environ.get("LOCALAPPDATA","."))/"Android/Sdk")))
    args = parser.parse_args()
    CACHE.mkdir(parents=True,exist_ok=True)
    inputs = set(ASSETS)
    if args.target=="windows": inputs.remove("sherpa-android.tar.bz2")
    if args.target=="android": inputs.remove("llvm.zip")
    if args.models_only:
        inputs = {JENNY_MODEL,JENNY_MODEL+".json","jenny-MODEL_CARD","tiny.en.bin","lexicon-en-us.txt"}
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(download,sorted(inputs)))
    stage_models()
    if args.models_only: return
    ninja = Path(shutil.which(args.ninja) or args.ninja).resolve()
    cmake = Path(shutil.which(args.cmake) or args.cmake).resolve()
    for target in ("windows","android") if args.target=="both" else (args.target,):
        build(target,cmake,ninja,args.sdk.resolve())


if __name__ == "__main__":
    main()
