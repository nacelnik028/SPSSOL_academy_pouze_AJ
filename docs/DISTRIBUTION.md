# SPŠSOL Academy – Angličtina · distribuce

## GitHub Releases

Vydání jsou na [GitHub Releases](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/releases) repozitáře
`nacelnik028/SPSSOL_academy_pouze_AJ` (veřejný). Stejně jako u plné hry od 2.4.10 má každé vydání osm příloh:

| Příloha | Obsah |
|---|---|
| `SPSSOL-Academy-Anglictina-<verze>-AI-PICO4.apk` | edice AI pro PICO 4 / PICO 4 Ultra (`cz.academy.anglictina.ai`) |
| `SPSSOL-Academy-Anglictina-<verze>-AI-Windows-x64.zip` | `SPSSOL-Academy-Anglictina-AI.exe`, 5 DLL, licence, návody, `SPUSTENI.txt`, `obsah/04-konverzace` s `_adb` |
| `SPSSOL-Academy-Anglictina-<verze>-AI-server.zip` | `server/ai_conversation`, katalog, `tools/conversation_source.py`, `obsah/04-konverzace` bez `_adb` a `.bat`, návody |
| `SPSSOL-Academy-Anglictina-<verze>-obsah-ucitele.zip` | balíček Obsah učitele (složka, editor, skript pro PICO, Python pro kontrolu, adb) |
| `NAVOD-INSTALACE.txt` | instalace edice AI, serveru a obsahu |
| `NAVOD-SKOLNI-AI-SERVER.md` | server na učitelském PC (ze šablony `docs/NAVOD-SKOLNI-AI-SERVER.md`) |
| `BUILD_INFO.json` | verze, zdrojový commit, velikosti a SHA‑256 všech balíčků, Test-All |
| `SHA256SUMS.txt` | součty sedmi předchozích příloh |

Běžná edice bez sítě (APK `cz.academy.anglictina` a Windows ZIP se složkou učitele) zůstává místně
v `releases/<verze>/bezna-edice/` s vlastními součty. Na Google Drive se toto vydání nenahrává.

## Postup vydání

1. Zvyš `config/version` v `project.godot` a `version/name` + `version/code` obou předvoleb Androidu
   v `export_presets.cfg`. Commit jen na výslovný požadavek uživatele.
2. Sestavení (konzolový Godot 4.7.2, Android SDK a JDK 17):

   ```powershell
   python tools/build_windows.py --godot $godot
   python tools/build_platforms.py --godot $godot --pico-only
   python tools/build_ai_exports.py --godot $godot --target both
   python -X utf8 tools/teacher_package.py --json test-output/release-<verze>/obsah-ucitele.json
   ```

3. Celý Test-All v jednom čerstvém běhu přes `tools/Invoke-HiddenDesktop.ps1`; čistý log ze složky
   `test-output/hidden-desktop/` zkopíruj do `test-output/release-<verze>/test-all.log` (bez přesměrování `*>`,
   které v PowerShellu 5.1 kazí diakritiku). Pak testy hotových balíčků, také na skryté ploše
   (`$editor` je plný editor Godotu, `$godot` konzolový):

   ```powershell
   python tools/test_pico.py --godot $godot
   python tools/test_pico.py --godot $godot --ai --apk test-output/ai-exports/SPSSOL-Academy-Anglictina-AI.apk
   python tools/test_windows.py --godot $editor
   python tools/test_school_ai.py --godot $godot --openssl 'C:\Program Files\Git\mingw64\bin\openssl.exe'
   ```

   Grafické sady s GPU (`render_quality`, `conversation_captures` i s `--pico-profile`, `character_captures`,
   `conversation_menu_captures`, `ai_performance`) a pytest serveru `server/ai_conversation/tests`.
4. `python -X utf8 tools/make_release.py --teacher-json <záznam> --test-all-log <log>` složí `releases/<verze>/`,
   ověří obsah APK (jen mapy PICO, jen učebna 04, bez složky učitele), ZIPy přečte zpět a zapíše
   `BUILD_INFO.json` a `SHA256SUMS.txt`. Commit sestavení (`source_commit` v `build/BUILD_INFO.json`) zapíše jako
   `build_commit` a zkontroluje, že pozdější commity (testy, dokumentace, manifesty) nezměnily nic, co je v balíčcích.
5. Push a `gh release create v<verze>` s osmi přílohami a názvem `SPŠSOL Academy – Angličtina <verze> – <podtitul>`.
   Po nahrání porovnej seznam příloh, velikosti a SHA‑256 (`digest` v API) s místními soubory a v
   `gh release list` ověř, že název začíná `SPŠSOL` (PowerShell 5.1 čte UTF‑8 bez BOM jako Windows‑1250).

## Podpis a instalace

- APK podepisuje Godot debug klíč `%APPDATA%\Godot\keystores\debug.keystore` (certifikát `3449ce02…`), stejný jako
  u plné hry. Bez něj nejde další verze nainstalovat přes starou. Klíč nepatří do Gitu.
- PICO: vždy `adb install -r`, odinstalace smaže postup. Návod [NAVOD_PICO4.md](../NAVOD_PICO4.md).
- Windows EXE je bez Authenticode podpisu; SmartScreen může varovat. Návod [SPUSTENI-WINDOWS.txt](../SPUSTENI-WINDOWS.txt).

## Vydání 1.0.0

První vydání samostatné hry (9. 12. 2026), GitHub Release
[v1.0.0](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/releases/tag/v1.0.0). Balíčky jsou sestavené
z commitu `ed45b79`; druhý commit přidává jen opravy testů, dokumentaci a manifesty sestavení (`make_release.py`
hlídá, že se nic z balíčků nezměnilo). Součty všech příloh jsou v `BUILD_INFO.json` a `SHA256SUMS.txt` vydání.

| Sestavení | Velikost | SHA‑256 |
|---|---:|---|
| běžné EXE `SPSSOL-Academy-Anglictina.exe` (vložený PCK, bez DLL) | 263 984 520 B | `56caed5dd60c…` |
| běžné APK `cz.academy.anglictina` | 120 092 055 B | `2cf03c0938f3…` |
| EXE edice AI + 5 DLL (28 046 336 B) | 322 010 256 B | `c1dc60e98c34…` |
| APK edice AI `cz.academy.anglictina.ai` | 195 207 005 B | `61e763459c4d…` |
| Obsah učitele (49 souborů, po zabalení sám ověřen) | 9 754 655 B | `a127f5de8258…` |

Obsah: katalog 5, otisk `eb00a0a1…` stejný jako plná hra 2.4.10, takže je kompatibilní i stávající školní AI server.

Ověření na PC (Windows 11, RTX 5060), vše bez chyb a varování:

- **Test-All** 32 z 32 sad v jednom čerstvém běhu na skryté ploše.
- **Grafické sady s GPU:** `render_quality` (9 kontrol), `conversation_captures` (30 snímků 720p/1080p/4K,
  192 kontrol; profil PICO 11 snímků, 78 kontrol), `character_captures` (8), `conversation_menu_captures` (32),
  `ai_performance` (rozpoznání věty 5 s za 444 ms, první slovo hlasu 234 ms po odpovědi serveru).
- **Běžné APK** (`test_pico.py`, prostředky skutečného APK v Godotu na PC): obsah balíčku 12 994 kontrol
  (2 078 souborů), model 5 069, obsah 6 665, svět 658, pauza 365, XR 103, PICO VR 83, klávesnice VR 321,
  menu ve VR 32, teleport 56, posun 12, pohodlí 21, uložení na pozadí 32.
- **APK edice AI** (`test_pico.py --ai`): oprávnění INTERNET a RECORD_AUDIO jen v edici AI, model řeči
  v balíčku (75 MB komprimovaně), ovladače PICO 57 kontrol.
- **Běžné EXE** (`test_windows.py`): spuštění bez okna i s oknem, obsah balíčku 13 967 kontrol (2 238 souborů),
  model 5 069, obsah 6 665, svět 658, pauza 387, XR 103.
- **EXE edice AI:** spuštění s `EXPORT_SMOKE game_version=1.0.0`, `sealed=true`, `ai_feature=true`.
- **Školní AI server:** pytest 27 z 27, `test_school_ai.py` se skutečnou hrou 47 kontrol (tři třídy, limit tahů,
  restart serveru se stejnými kódy a tokeny).

Neověřeno: běh v brýlích PICO 4 Ultra (APK této hry tam zatím nebylo nainstalované) a skutečný školní server
s klíčem Claude. Viz otevřené body v [PROGRESS.md](../PROGRESS.md).
