"""Složí vydání SPŠSOL Academy – Angličtina z ověřených sestavení do releases/<verze>/.

Přílohy GitHub Release (osm souborů, jako u hlavní hry od 2.4.10):

  SPSSOL-Academy-Anglictina-<verze>-AI-PICO4.apk        edice AI pro PICO 4 / PICO 4 Ultra
  SPSSOL-Academy-Anglictina-<verze>-AI-Windows-x64.zip  edice AI pro Windows (EXE, 5 DLL, licence,
                                                        návody, obsah/04-konverzace s _adb)
  SPSSOL-Academy-Anglictina-<verze>-AI-server.zip       školní AI server (server/ai_conversation,
                                                        katalog, čtečka složky a složka bez _adb a .bat)
  SPSSOL-Academy-Anglictina-<verze>-obsah-ucitele.zip   balíček Obsah učitele (tools/teacher_package.py)
  NAVOD-INSTALACE.txt, NAVOD-SKOLNI-AI-SERVER.md, BUILD_INFO.json, SHA256SUMS.txt

Běžná edice bez sítě (APK a Windows ZIP) se uloží do releases/<verze>/bezna-edice/ s vlastními součty.

Vstupy: test-output/ai-exports (tools/build_ai_exports.py --target both), build/ (tools/build_windows.py),
build/pico4 (tools/build_platforms.py --pico-only), záznam balíčku učitele (--teacher-json) a log
celého Test-All v jednom čerstvém běhu (--test-all-log). Zdroje musí odpovídat commitu HEAD.

  python -X utf8 tools/make_release.py --teacher-json <soubor> --test-all-log <soubor>
"""
import argparse
import datetime
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import conversation_source as content  # noqa: E402

NAME = "SPSSOL-Academy-Anglictina"
TITLE = "SPŠSOL Academy – Angličtina"
REPOSITORY = "nacelnik028/SPSSOL_academy_pouze_AJ"
AI_PACKAGE = "cz.academy.anglictina.ai"
CODE = ["project.godot", "export_presets.cfg", "scripts", "scenes", "assets", "data", "addons", "native",
        "server", "tools", "tests", "obsah", "ai_runtime"]
# What the packages and the server ZIP are made of: these must match the commit the builds name.
EXPORTED = ["project.godot", "export_presets.cfg", "scripts", "scenes", "assets", "data", "addons", "native",
            "server", "obsah", "ai_runtime", "tools/conversation_source.py"]
DLLS = ["libgodotopenxrvendors.dll", "academy_speech.dll", "onnxruntime.dll", "onnxruntime_providers_shared.dll",
        "sherpa-onnx-c-api.dll"]
LICENCES = {
    "licence/GODOT-LICENSE.txt": "GODOT-LICENSE.txt",
    "licence/OpenXR-Vendors-LICENSE.txt": "addons/godotopenxrvendors/LICENSE",
    "licence/AUDIO_LICENSE.txt": "data/english/AUDIO_LICENSE.txt",
    "licence/SPEECH_LICENSE.txt": "data/english/SPEECH_LICENSE.txt",
    "licence/PICO-ovladace-CREDITS.md": "assets/models/xr/CREDITS.md",
    "licence/Textury-CREDITS.md": "assets/textures/pbr/CREDITS.md",
    "licence/Postavy-CREDITS.md": "assets/models/characters/CREDITS.md",
    "licence/Nabytek-04-CREDITS.md": "assets/models/conversation/CREDITS.md",
}
AI_LICENCES = {f"licence/{path.name}": path.relative_to(ROOT).as_posix()
               for path in sorted((ROOT / "ai_runtime/notices").glob("*.txt"))}
GUIDES = ["NAVOD_PICO4.md", "docs/SKOLNI_AI_SPRAVCE.md", "docs/SKOLNI_AI_UCITEL.md"]
TEACHER_NOTE = (
    "\n\nObsah učebny pro učitele je ve složce obsah\\04-konverzace vedle EXE:\n"
    "JAK-UPRAVOVAT.txt, Editor obsahu.html (Edge nebo Chrome) a Nahrát do brýlí PICO.bat.\n"
    "Hra složku načte při startu nebo tlačítkem Načíst obsah znovu v předsíni učebny.\n"
)


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def record(path: Path) -> dict:
    return {"file": path.name, "bytes": path.stat().st_size, "sha256": digest(path)}


def load(path: Path):
    data = path.read_bytes()
    text = data.decode("utf-16") if data[:2] in (b"\xff\xfe", b"\xfe\xff") else data.decode("utf-8-sig")
    return json.loads(text) if path.suffix == ".json" else text


def git(*args: str) -> str:
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True, encoding="utf-8").strip()


def game_version() -> str:
    match = re.search(r'^config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8"), re.M)
    assert match, "project.godot nemá config/version"
    return match.group(1)


def version_code() -> int:
    text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    codes = {int(value) for value in re.findall(r'^version/code=(\d+)', text, re.M)}
    assert len(codes) == 1, f"export_presets.cfg má různé version/code: {codes}"
    return codes.pop()


def write_zip(destination: Path, members: dict) -> dict:
    """members: name in ZIP -> Path or bytes. Written to .tmp, verified, then renamed."""
    staged = destination.with_suffix(".zip.tmp")
    names = sorted(members)
    assert len(set(names)) == len(names)
    with zipfile.ZipFile(staged, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as output:
        for name in names:
            value = members[name]
            if isinstance(value, Path):
                assert value.is_file(), value
                output.write(value, name)
            else:
                output.writestr(name, value)
    with zipfile.ZipFile(staged) as verify:
        assert verify.testzip() is None, destination
        assert sorted(verify.namelist()) == names, destination
        for name in names:
            value = members[name]
            expected = digest(value) if isinstance(value, Path) else hashlib.sha256(value).hexdigest()
            with verify.open(name) as stream:
                assert hashlib.file_digest(stream, "sha256").hexdigest() == expected, (destination, name)
    staged.replace(destination)
    return record(destination)


def check_apk(apk: Path, ai: bool):
    with zipfile.ZipFile(apk) as package:
        assert package.testzip() is None, apk
        names = package.namelist()
        assert package.read("assets/data/knowledge/english_notion.json") == (ROOT / "data/knowledge/english_notion.json").read_bytes()
    pbr = [name for name in names if "/pbr/" in name]
    assert any("_mobile" in name for name in pbr) and not any(t in name for name in pbr for t in ("_albedo", "_normal", "_orm")), apk
    assert any("world_mobile" in name for name in names) and not any("world_pc" in name for name in names), apk
    assert not any(name.endswith("_normal.png") for name in names), apk
    assert not any("obsah/" in name or name.endswith(".bat") for name in names), apk
    # Only room 04: nothing of the removed classrooms travels in the package.
    for removed in ("network_lab", "programming", "server_room", "models/office", "models/devices", "missions.json"):
        assert not any(removed in name for name in names), (apk, removed)
    speech = [name for name in names if name.endswith(".so") and "academy_speech" in name]
    assert bool(speech) == ai, (apk, speech)


def install_guide(version: str, content_version: int) -> str:
    tag = f"v{version}"
    return f"""{TITLE} {version} · instalace AI edice

Hra obsahuje jen učebnu 04 / Konverzace v angličtině: předsíň s tabulemi
Hotel, Letiště a Restaurace, 21 rozhovorů, režimy Učím se a Zkouška a volný
rozhovor s AI přes školní server. Po spuštění se ukáže hlavní menu.
Porovnejte SHA-256 staženého souboru s přílohou SHA256SUMS.txt.
Ve Windows použijte Get-FileHash -Algorithm SHA256 -LiteralPath 'cesta-k-souboru'.
https://github.com/{REPOSITORY}/releases/tag/{tag}

PICO 4 a PICO 4 Ultra
Použijte {NAME}-{version}-AI-PICO4.apk a příkaz
adb -s <sériové-číslo> install -r <cesta-k-APK>. Hra má vlastní ID
{AI_PACKAGE}, s plnou hrou SPŠSOL Academy se nepřepíše. Při pozdější
aktualizaci instalujte vždy přes install -r: odinstalace smaže postup.
Spusťte {TITLE} (AI) z knihovny headsetu.
https://github.com/{REPOSITORY}/blob/{tag}/NAVOD_PICO4.md

Windows x64
Rozbalte celý {NAME}-{version}-AI-Windows-x64.zip do nové složky.
Spusťte SPSSOL-Academy-Anglictina-AI.exe. Pět DLL musí být vedle EXE.
Postup se ukládá do %APPDATA%\\Godot\\app_userdata\\SPSSOL Academy Anglictina.
Před aktualizací zazálohujte academy_save.json a academy_save.json.last-good.bak.
EXE je bez Authenticode podpisu. Při upozornění SmartScreen předejte školnímu IT
ověřený SHA-256.

Školní AI server
Rozbalte {NAME}-{version}-AI-server.zip. Postup pro Python, třídy, spuštění
služby a HTTPS je v příloze NAVOD-SKOLNI-AI-SERVER.md a v docs/SKOLNI_AI_SPRAVCE.md.
Ověřte content_version {content_version} na /v1/health a nastavte ve hře HTTPS adresu
a kód třídy. Klíč poskytovatele patří jen do prostředí školního serveru.
Server je stejný jako u plné hry SPŠSOL Academy 2.4.10 (katalog {content_version}).

V předsíni zvolte hotel, letiště či restauraci a vyberte rozhovor. Tři možnosti
a Vlastní slova fungují offline. Volný rozhovor s AI přijme nejvýš 12 tahů.
Učím se nabízí přepis a překlad. Ovládání najdete v hlavním menu i v pauze,
Studijní materiály (angličtina z Notionu) tamtéž.

Obsah učebny pro učitele je ve Windows ZIPu ve složce obsah\\04-konverzace.
APK pro brýle složku nemá: učitel bez hry pro Windows ji upraví v příloze
{NAME}-{version}-obsah-ucitele.zip (postup v ZACNI-TADY.txt) a nahraje
skriptem Nahrát do brýlí PICO.bat. Edice AI v brýlích si upravený obsah
stáhne i ze školního serveru přes Wi-Fi.
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--teacher-json", type=Path, required=True)
    parser.add_argument("--test-all-log", type=Path, required=True)
    parser.add_argument("--platform-tools", type=Path, default=content.PLATFORM_TOOLS)
    parser.add_argument("--allow-dirty", action="store_true", help="jen pro zkoušku skriptu: nekontroluje shodu s HEAD")
    args = parser.parse_args()

    version = game_version()
    code = version_code()
    catalogue = json.loads((ROOT / "data/english/conversations.json").read_text(encoding="utf-8"))
    content_version = int(catalogue["content_version"])
    content_sha = content.source_hash()
    source = git("rev-parse", "HEAD")
    if not args.allow_dirty:
        subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", *CODE], cwd=ROOT, check=True)

    test_all = load(args.test_all_log)
    passed = re.search(r"TEST-ALL PASS: (\d+) sad \(vybráno (\d+) z (\d+)\)", test_all)
    assert passed and passed.group(1) == passed.group(2) == passed.group(3), "Test-All neprošel celý"
    assert not re.search(r"^(?:SCRIPT ERROR:|ERROR:)", test_all, re.M)

    ai_dir = ROOT / "test-output/ai-exports"
    ai_report = load(ai_dir / "verification.json")
    win_build = load(ROOT / "build/BUILD_INFO.json")
    pico_build = load(ROOT / "build/pico4/BUILD_INFO.json")
    for name, log in (("Windows AI", "windows-smoke.log"),):
        assert f"EXPORT_SMOKE game_version={version}" in (ai_dir / log).read_text(encoding="utf-8"), name
    assert win_build["game_version"] == version, win_build["game_version"]
    # The packages were exported at build_commit; later commits (tests, documentation, build
    # manifests) must not touch anything that goes into them.
    build_commit = win_build["source_commit"]
    assert pico_build["source_commit"] == build_commit, "Windows a PICO jsou z různých commitů"
    if not args.allow_dirty:
        subprocess.run(["git", "diff", "--exit-code", build_commit, "HEAD", "--", *EXPORTED], cwd=ROOT, check=True)

    release = ROOT / "releases" / version
    regular = release / "bezna-edice"
    release.mkdir(parents=True, exist_ok=True)
    regular.mkdir(exist_ok=True)
    artifacts = {}

    # PICO AI APK.
    ai_apk = ai_dir / f"{NAME}-AI.apk"
    assert digest(ai_apk) == ai_report["pico_ai"]["sha256"], "APK AI se liší od ověřeného exportu"
    check_apk(ai_apk, True)
    apk = release / f"{NAME}-{version}-AI-PICO4.apk"
    shutil.copy2(ai_apk, apk)
    artifacts["pico_ai"] = record(apk) | {"package": AI_PACKAGE, "version_code": code}

    # Windows AI ZIP.
    windows = ai_dir / "windows"
    exe = windows / f"{NAME}-AI.exe"
    assert digest(exe) == ai_report["windows"]["sha256"], "EXE AI se liší od ověřeného exportu"
    teacher_files = dict(content.package_files())
    assert "obsah/04-konverzace/Nahrát do brýlí PICO.bat" in teacher_files
    assert "obsah/04-konverzace/Editor obsahu.html" in teacher_files
    assert not any("/_zalohy/" in name for name in teacher_files)
    windows_teacher = teacher_files | dict(content.adb_files(args.platform_tools))
    guides = {name: ROOT / name for name in GUIDES}
    licences = {name: ROOT / path for name, path in (LICENCES | AI_LICENCES).items()}
    start = (ROOT / "SPUSTENI-WINDOWS.txt").read_text(encoding="utf-8-sig").rstrip() + TEACHER_NOTE
    members = {exe.name: exe} | {name: windows / name for name in DLLS} | licences | guides | windows_teacher
    members["SPUSTENI.txt"] = start.replace("\n", "\r\n").encode("utf-8-sig")
    artifacts["windows_ai"] = write_zip(release / f"{NAME}-{version}-AI-Windows-x64.zip", members)
    artifacts["windows_ai"].update(executable=record(exe), dlls=[record(windows / name) for name in DLLS],
                                   authenticode="NotSigned", teacher_files=len(windows_teacher))

    # School AI server ZIP.
    server = {}
    for path in sorted((ROOT / "server/ai_conversation").rglob("*")):
        relative = path.relative_to(ROOT).as_posix()
        if path.is_file() and not any(part in {"__pycache__", ".venv", ".pytest_cache"} for part in path.parts) \
                and not path.name.endswith((".pyc", ".sqlite3", ".db")):
            server[relative] = path
    assert "server/ai_conversation/api.py" in server and "server/ai_conversation/requirements.txt" in server
    server["data/english/conversations.json"] = ROOT / "data/english/conversations.json"
    server["tools/conversation_source.py"] = ROOT / "tools/conversation_source.py"
    server |= guides
    server |= {name: path for name, path in teacher_files.items() if not name.endswith(".bat")}
    artifacts["server_ai"] = write_zip(release / f"{NAME}-{version}-AI-server.zip", server)
    artifacts["server_ai"].update(catalogue_sha256=digest(ROOT / "data/english/conversations.json"),
                                  content_sha256=content_sha)

    # Teacher package (tools/teacher_package.py checked itself after packing).
    teacher = load(args.teacher_json)
    teacher_zip = release / teacher["file"]
    assert teacher["version"] == version and teacher_zip.name == f"{NAME}-{version}-obsah-ucitele.zip"
    assert teacher["content_sha256"] == content_sha
    artifacts["teacher_package"] = record(teacher_zip)
    assert all(artifacts["teacher_package"][key] == teacher[key] for key in ("bytes", "sha256"))
    artifacts["teacher_package"].update(files=teacher["files"], check=teacher["check"])

    # Guides.
    guide = release / "NAVOD-INSTALACE.txt"
    guide.write_text(install_guide(version, content_version).replace("\n", "\r\n"), encoding="utf-8", newline="")
    artifacts["install_guide"] = record(guide)
    server_guide = release / "NAVOD-SKOLNI-AI-SERVER.md"
    text = (ROOT / "docs/NAVOD-SKOLNI-AI-SERVER.md").read_text(encoding="utf-8")
    server_guide.write_text(text.replace("{verze}", version).replace("{obsah}", str(content_version)), encoding="utf-8")
    artifacts["school_server_guide"] = record(server_guide)

    # Regular (offline) edition, kept locally.
    standard_apk = ROOT / "build/pico4" / f"{NAME}-PICO4.apk"
    assert digest(standard_apk) == pico_build["artifact"]["sha256"]
    check_apk(standard_apk, False)
    local_apk = regular / f"{NAME}-{version}-PICO4.apk"
    shutil.copy2(standard_apk, local_apk)
    standard_exe = ROOT / "build" / f"{NAME}.exe"
    # The regular EXE is exported without addons; like the full game, its ZIP carries the same vendor DLL as the AI edition.
    vendor = windows / "libgodotopenxrvendors.dll"
    assert digest(standard_exe) == win_build["sha256"]
    sums = "".join(f"{entry['sha256']}  {entry['file']}\n" for entry in (record(standard_exe), record(vendor)))
    regular_members = {standard_exe.name: standard_exe, vendor.name: vendor} | {
        name: ROOT / path for name, path in LICENCES.items()} | guides | windows_teacher
    regular_members["SPUSTENI-WINDOWS.txt"] = ((ROOT / "SPUSTENI-WINDOWS.txt").read_text(encoding="utf-8-sig").rstrip()
                                               + TEACHER_NOTE).replace("\n", "\r\n").encode("utf-8-sig")
    regular_members["SHA256SUMS.txt"] = sums.encode("utf-8")
    regular_zip = write_zip(regular / f"{NAME}-{version}-Windows-x64.zip", regular_members)
    local = {"pico": record(local_apk), "windows_zip": regular_zip, "windows_executable": record(standard_exe)}
    (regular / "SHA256SUMS.txt").write_text("".join(f"{e['sha256']}  {e['file']}\n" for e in (local["pico"], regular_zip)),
                                            encoding="utf-8")

    # Manifest and sums of the eight GitHub assets.
    manifest = {
        "title": TITLE, "game_version": version, "version_code": code, "content_version": content_version,
        "content_sha256": content_sha, "source_commit": source, "build_commit": build_commit, "repository": REPOSITORY,
        "engine": win_build.get("engine", ""), "verified_on": datetime.date.today().isoformat(),
        "test_all": {"suites": int(passed.group(1)), "log": args.test_all_log.name},
        "artifacts": artifacts, "local_offline": local,
    }
    build_info = release / "BUILD_INFO.json"
    build_info.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    assets = [artifacts[key] for key in ("pico_ai", "windows_ai", "server_ai", "install_guide", "school_server_guide",
                                         "teacher_package")] + [record(build_info)]
    (release / "SHA256SUMS.txt").write_text("".join(f"{e['sha256']}  {e['file']}\n" for e in assets), encoding="utf-8")
    listed = sorted(path.name for path in release.iterdir() if path.is_file() and not path.name.endswith((".sha256", ".tmp")))
    expected = sorted([entry["file"] for entry in assets] + ["SHA256SUMS.txt"])
    assert listed == expected, (listed, expected)
    for entry in assets + [record(release / "SHA256SUMS.txt")]:
        print(entry["file"], entry["bytes"], entry["sha256"])
    for entry in local.values():
        print("bezna-edice/" + entry["file"], entry["bytes"], entry["sha256"])


if __name__ == "__main__":
    main()
