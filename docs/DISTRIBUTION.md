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
   python tools/test_pico.py --godot $godot
   python -X utf8 tools/teacher_package.py --json test-output/release-<verze>/obsah-ucitele.json
   ```

3. Celý Test-All v jednom čerstvém běhu přes `tools/Invoke-HiddenDesktop.ps1`; čistý log ze složky
   `test-output/hidden-desktop/` zkopíruj do `test-output/release-<verze>/test-all.log` (bez přesměrování `*>`,
   které v PowerShellu 5.1 kazí diakritiku). Server: `python tools/test_school_ai.py`.
4. `python -X utf8 tools/make_release.py --teacher-json <záznam> --test-all-log <log>` složí `releases/<verze>/`,
   ověří obsah APK (jen mapy PICO, jen učebna 04, bez složky učitele), ZIPy přečte zpět a zapíše
   `BUILD_INFO.json` a `SHA256SUMS.txt`.
5. Push a `gh release create v<verze>` s osmi přílohami a názvem `SPŠSOL Academy – Angličtina <verze> – <podtitul>`.
   Po nahrání porovnej seznam příloh, velikosti a SHA‑256 (`digest` v API) s místními soubory a v
   `gh release list` ověř, že název začíná `SPŠSOL` (PowerShell 5.1 čte UTF‑8 bez BOM jako Windows‑1250).

## Podpis a instalace

- APK podepisuje Godot debug klíč `%APPDATA%\Godot\keystores\debug.keystore` (certifikát `3449ce02…`), stejný jako
  u plné hry. Bez něj nejde další verze nainstalovat přes starou. Klíč nepatří do Gitu.
- PICO: vždy `adb install -r`, odinstalace smaže postup. Návod [NAVOD_PICO4.md](../NAVOD_PICO4.md).
- Windows EXE je bez Authenticode podpisu; SmartScreen může varovat. Návod [SPUSTENI-WINDOWS.txt](../SPUSTENI-WINDOWS.txt).

## Vydání 1.0.0

První vydání samostatné hry. Výsledky sestavení a testů doplní tento oddíl po ověření.
