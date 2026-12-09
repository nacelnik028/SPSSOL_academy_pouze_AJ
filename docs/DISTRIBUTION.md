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
z commitu `fa726df` (ikona hry, bubliny EN a CZ); pozdější commity mění jen kontrolu ikony v sestavení AI,
dokumentaci a manifesty sestavení (`make_release.py` hlídá, že se nic z balíčků nezměnilo). Před výměnou ikony
bylo vydání sestavené z `ed45b79` a ověřené stejně; tyto balíčky se nezveřejnily. Součty všech příloh jsou
v `BUILD_INFO.json` a `SHA256SUMS.txt` vydání.

| Sestavení | Velikost | SHA‑256 |
|---|---:|---|
| běžné EXE `SPSSOL-Academy-Anglictina.exe` (vložený PCK, bez DLL) | 263 870 480 B | `9ace5241affc…` |
| běžné APK `cz.academy.anglictina` | 120 087 796 B | `7c0df196947d…` |
| EXE edice AI (+ 5 DLL, 28 046 336 B) | 321 895 208 B | `32008640e795…` |
| APK edice AI `cz.academy.anglictina.ai` | 195 202 686 B | `2e5dc6b9aa6a…` |
| Obsah učitele (49 souborů, po zabalení sám ověřen) | 9 754 655 B | `a127f5de8258…` |

Ikona souboru EXE: běžné EXE nese všech 7 velikostí ICO (16–256 px), EXE edice AI 6 velikostí, které zapisuje
Godot (bez 24 px). APK mají adaptivní ikonu (popředí, tmavé pozadí, monochromatická vrstva) a ikonu 192 px.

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

Ověření v brýlích PICO 4 Ultra (A9210, 9. 12.) s oběma APK z vydání (instalace `adb install -r`, součty jako
výše; celý audit proběhl i se sestavením z `ed45b79` před výměnou ikony, se stejným výsledkem). Audity ladicího sestavení (`ContentDeviceAudit`, `AiLocalAudit`) běží v izolovaném profilu a mačkají
skutečné ovládací prvky hry. Uložení všech čtyř her v brýlích (obě edice Angličtiny, plná hra 2.4.10 a 2.4.1 AI)
se před během a po něm porovnávají. Po úklidu v brýlích nezůstal obsah učitele ani soubory auditu. Řídicí skript,
úprava editorem a důkazy (logy, snímky) jsou v `test-output/release-1.0.0/pico-audit/` (`run_pico_audit.py`,
`editor_edit.mjs`, `evidence/`, běh před výměnou ikony v `evidence-pred-ikonou/`). Všechny běhy skončily bez selhání a v lozích není chyba skriptu.

- **Editor obsahu:** `editor_obsahu_check.mjs` 17 z 17. Skutečný `Editor obsahu.html` z balíčku Obsah učitele
  (Edge bez okna, složka v úložišti prohlížeče) změnil první repliku `CONV-HOTEL-B1P-01` a uložil ji. Rozdíl je
  jeden řádek, kontrola editoru hlásí „Bez chyb“.
- **Nahrání kabelem:** `Nahrát do brýlí PICO.bat` z balíčku (přibalený adb a kontrola) nahrál 28 souborů do běžné
  edice i edice AI; otisk změněného souboru v brýlích odpovídá.
- **Běžná edice:** hra čte složku učitele (21 rozhovorů), změněná replika je v katalogu i v ústech postavy,
  seznámení se zavře kartou na panelu, návrat do předsíně, stránka Obsah učitele ukáže „Ze složky nahrané kabelem“.
- **Edice AI, hlas za běhu:** hlas načtený bez Whisperu za 2,8 s, upravenou repliku začne mluvit 0,7 s po zobrazení
  a dozní za 6,8 s. Druhé nahrání z editoru se po Načíst obsah znovu projeví bez restartu hry.
- **Volný rozhovor s AI** (falešný poskytovatel, HTTPS po Wi‑Fi s dočasnou certifikační autoritou): nastavení
  učitele přes formulář (ověření TLS, katalogu a kódu třídy), hotel Učím se B1+, letiště Zkouška B2+, restaurace
  Učím se B2+. Odpověď serveru přijde za 0,19–0,40 s, nativní hlas hraje (špička −10 až −12 dBFS) a shrnutí se uloží.
  Výpadek serveru uprostřed rozhovoru hra ohlásí a uloží náhradní shrnutí, po restartu serveru proběhne další rozhovor.
- **Obsah ze školního serveru přes Wi‑Fi:** uložení nastavení učitele stáhne složku serveru, hlas za běhu namluví
  staženou repliku. Změna během rozhovoru počká na další výběr a server s vestavěným obsahem staženou složku smaže.
- **Hlavní menu a pauza ve VR** (snímky obrazovky brýlí; menu ze sestavení `ed45b79`, výměna ikony ho nemění):
  menu hned po spuštění s názvem „SPŠSOL Academy –
  Angličtina“, Vstoupit do učebny, Vybrat prostředí, Ovládání, Studijní materiály, Nastavení, Ukončit hru
  a „Vytvořil Vít Kellner“. Pauza: Pokračovat, Studijní materiály, Nastavení, Ovládání VR, Komfort VR, Uložit
  a hlavní menu, bez „Kam jít“.
- **Výkon:** 72 FPS při ručním hraní (menu, učebna, panel, pauza). Krátký pokles k 60–62 FPS jen při načítání
  hlasu.
- **Ikona:** v obou APK jsou všechny vrstvy nové ikony (ověřeno rozbalením APK); knihovnu aplikací PICO adb
  otevřít neumí, takže pohled na ikonu přímo v brýlích zbývá ručně.

Neověřeno v brýlích: chůze ke stěnám joystickem (uzavření učebny hlídá `conversation_world` nad exportovanou hrou:
stěny bez mezer, odmítnutý teleport ven, záchranná síť) a skutečný školní server s klíčem Claude a mikrofonem.
Viz otevřené body v [PROGRESS.md](../PROGRESS.md).
