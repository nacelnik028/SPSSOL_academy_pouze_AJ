# Pravidla pro práci na SPŠSOL Academy – Angličtina

Platná pravidla k 9. 12. 2026. Projekt je samostatná hra jen s učebnou 04 / Konverzace v angličtině, vzniklá
z plné SPŠSOL Academy 2.4.10 (soukromý repozitář `nacelnik028/IT_support`, místně
`C:\Users\vit\Documents\SPSSOL-Academy`). Pravidla učebny 04 jsou převzatá odtamtud; vše o ostatních učebnách,
chodbě, rozcestníku a misích pro tento projekt neplatí.

## Začátek práce

- Nejdřív přečti [PROGRESS.md](PROGRESS.md) (stav a otevřené body) a [README.md](README.md). Navazuj na projekt.
- Hra je **blbuvzdorná**: jedna uzavřená učebna, žádný teleport ani průchod ven, hlavní menu hned po startu
  (i ve VR), v pauze není „Kam jít“ ani praktický úvod. Nové funkce to nesmí porušit (`ExportSmoke` hlásí
  `sealed=true`, hlídají `vr_teleport`, `xr_modes`, `room_surfaces_04`).
- Hlavní menu nabízí jen angličtinu, tlačítko **Ovládání**, **Studijní materiály** (jen zápisy z Notionu
  Angličtina, `data/knowledge/english_notion.json`) a podpis **Vytvořil Vít Kellner**. Nechávej je.
- Cíl rozhraní: vyzná se úplný nováček. Jasný začátek, srozumitelné názvy, dostupná pomoc, předvídatelné návraty.

## Git a GitHub

- Repozitář `https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ`. **Bez výslovného požadavku uživatele
  nevytvářej commity a nic neposílej na GitHub.** Release jen na výslovný požadavek.
- EXE, APK, ZIPy vydání (`releases/`), `build/` a `test-output/` Git nesleduje. Debug klíč APK do Gitu nepatří.
- Plnou hru v `C:\Users\vit\Documents\SPSSOL-Academy` jen čti, neměň.

## Testy

- Rychle: `tools/Test-All.ps1 -GodotPath <console exe> -Quick` nebo `-Only a,b`. Před vydáním celý Test-All
  (33 sad) v jednom čerstvém běhu, nejlépe přes `tools/Invoke-HiddenDesktop.ps1 -Command "& tools/Test-All.ps1 ..."`
  (skrytá plocha, nekrade fokus). Test-All selže na každém řádku `SCRIPT ERROR:`, `ERROR:` nebo `WARNING:`.
- Testy s oknem (`tests/*_captures.gd`, `render_quality`, `ai_performance`) spouštěj přes Invoke-HiddenDesktop.
  Přímé volání Godotu s oknem dostane `--audio-driver Dummy`.
- Testy používají `SaveManager.path_override` a vlastní konfiguraci, nikdy hráčův `academy_save.json`.
  Soubory podle čísla procesu na začátku smaž (viz `tests/pause_repair.gd`). Paralelní běhy si můžou sahat
  do `user://`; `conversation_runtime_voice` pouštěj samostatně.
- Školní server: `python tools/test_school_ai.py` (falešný poskytovatel, potřebuje Python s `tzdata`).
- Statické proměnné ve skriptech sítě nepoužívej.

## Uložení

- `GameManager` drží jen větev `conversation`; soubor `{"edition":"anglictina","conversation":…}`, schéma 2
  doplní `SaveManager`. `SaveValidator` odmítne rozpracovanou relaci, neznámé klíče nastavení a AI pokusy
  s dalšími poli. Nedokončený rozhovor se neukládá.
- `GameManager.save()` uvnitř `begin_save_batch()`/`end_save_batch()` jen poznamená uložení. Na Androidu jdou
  automatická uložení na pozadí (`SaveManager.save_game_background()`, na PC přepínač `--async-saves`).
- `GameShell.save_and_menu()` vrací výsledek uložení; při chybě zůstane hráč v pauze s „Zkusit uložit znovu“.

## Učebna a rozhovory

- Učebna `ConversationRoom.gd`: stěny z = 7 a 19, x = −1 a 21, předěl x = 12, předsíň s tabulemi Hotel,
  Letiště a Restaurace. Prostředí (`ConversationSets.gd`) se staví až při prvním výběru během zatmění, skrytá
  mají `PROCESS_MODE_DISABLED`. Rekvizity podle stanovišť `ConversationStations.gd`.
- Režimy **Učím se** a **Zkouška** (`ConversationManager.MODES`). Přepis a překlad replik patří jen do učení.
  Logika `ConversationManager.gd` je bez uzlů, uložení ve větvi `conversation` (`SaveValidator.conversation()`).
- Obsah se píše jen do `obsah/04-konverzace/` (návod `JAK-UPRAVOVAT.txt`): jeden rozhovor = jeden soubor
  ve složce prostředí, `_prostredi.txt` s postavami, `teorie/temata.txt`. Generuje
  `python -X utf8 tools/build_conversations.py` (`--check` jen ověří): `data/english/conversations.json`,
  hodnoticí sada, přehled pro učitele `docs/konverzace/` a teorie. Generované soubory ručně neupravuj.
  Při změně obsahu zvyš `CONTENT_VERSION` a doplň `CHANGES`.
- Tři čtečky složky musí odpovídat: hra (`ConversationSource.gd`), Python (`tools/conversation_source.py`)
  a jádro webového editoru (`<script id="jadro">` v `Editor obsahu.html`). Shodu hlídá
  `tools/conversation_parity.py --js` v sadě `conversation_source`, rozhraní editoru `node tools/editor_obsahu_check.mjs`.
  Hlášení `tools/content_check.py` musí být znak po znaku stejné jako `ContentCheck.gd`.
- Složku do repozitáře převezmi jen přes `python -X utf8 tools/prevezmi_obsah.py <složka>|--pico` (bez `--apply`
  jen ukáže změny). `Nahrát do brýlí PICO.bat` nahrává do `cz.academy.anglictina` i `cz.academy.anglictina.ai`
  přes `run-as`; nástroje Windows volá jen pevnou cestou `%SYS%`.
- Každý scénář má aspoň dva tahy B1+ a dva B2+. Správná možnost je nejdelší nejvýš ve 40 % tahů. ID rozhovorů
  `CONV-<PROSTŘEDÍ>-B1P-NN` / `-B2P-NN` a ID tahů zůstávají stabilní.
- Vlastní odpovědi ve scénářových režimech hodnotí jen offline `OpenAnswerMatcher.gd` za `AnswerEvaluator.gd`.
  Opravy dělej v datech (`need`, `avoid`, `ok`, `bad`), ne v nárocích `tests/conversation_open.gd`
  (chybná odpověď nesmí dostat bod).
- Změněné repliky vyžadují `python tools/build_conversation_audio.py` (Piper) a import v Godotu. Vestavěný obsah
  nesmí mít repliku bez klipu (`conversation_runtime_voice`); hlas za běhu je jen náhrada pro složku učitele.
- Teorie je publikovaná na stránce Notionu **Angličtina** (`docs/konverzace/notion.md`): před zápisem stránku
  načti, měň jen generovanou část, obsah uživatele nemaž.
- Karty panelu jsou na vrstvách 3 (VR paprsek) a 5 (PC zaměřovač). Jeden stisk = jedna odpověď
  (revizní token karty, `PRESS_GAP_MS`). Rozbalovací seznamy (`OptionButton`) mají `ACTION_MODE_BUTTON_RELEASE`,
  aby tažení paprskem ve VR posouvalo stránku a neotevíralo nabídku.

## AI rozhovor a školní server

- Volný rozhovor s AI je jen v edici AI (feature `academy_ai`). Běžné APK je bez INTERNET a RECORD_AUDIO,
  běžná Windows bez řečových knihoven. Audio studenta se zpracuje v zařízení, nikdy se neposílá ani neukládá.
  Jediný síťový skript je `AiConversationClient.gd`.
- Klíč Claude jen v prostředí serveru `ANTHROPIC_API_KEY`; testy běží s falešným poskytovatelem. AI pokusy
  ve `conversation.ai_attempts` nesou jen skóre, cíle a témata. Viz [docs/AI_ROZHOVOR.md](docs/AI_ROZHOVOR.md).
- Server čte stejnou složku obsahu (`ACADEMY_AI_CONTENT`), health vrací `content_sha256`, `GET /v1/content`
  ji předá edici AI v PICO (`ContentSync.gd`: zápis do `.nove`, kontrola otisku, výměna; při chybě zůstane
  dosavadní složka). Server je stejný jako u plné hry 2.4.10 (katalog 5).

## Vzhled, světlo a zvuk

- Povrchy `RoomSurfaces.gd` + PBR textury (`SurfaceTextures.gd`, `assets/textures/pbr/`, PICO jen `*_mobile.jpg`).
  Limity materiálů: předsíň ≤ 8, každé prostředí ≤ 14 (`room_surfaces_04`, `pbr_textures`).
- Pečené postavy `assets/models/characters/` (`tools/blender/characters.py`) a nábytek
  `assets/models/conversation/` (`tools/blender/conversation_models.py`); normálové mapy jen na PC.
- Zapečené světlo `tools/bake_lightmaps.ps1` → `assets/lightmaps/` (PC i PICO). **Po každé změně statických dílů
  učebny nebo prostředí zapeč znovu**; `tests/baked_lighting.gd` hlídá nezapečené díly. V učebně nejsou světla
  se stíny: na PC jsou všechna `BAKE_DYNAMIC`, na PICO zapečená celá.
- Sokly `Trim.gd`, stopy používání `Grime.gd`, tónování `ColorGrade.gd` (hlídá `room_polish`).
- Zvuky `tools/build_service_audio.py` → `data/service_audio.json` (15 klipů); hudba menu
  `tools/build_menu_ambience.py`. Odevzdání ve Zkoušce má vždy stejné neutrální potvrzení. [Zvuky](docs/ZVUKY.md)

## PICO 4 / VR

- Headset PICO 4 Ultra (A9210) přes ADB; když ho `adb devices` nevidí, `adb kill-server` + `adb start-server`.
- **Hru na headsetu nikdy neodinstalovávej** (smaže postup). Instaluj jen `adb install -r`, předtím zazálohuj save.
- APK podepisuje Godot debug klíč `%APPDATA%\Godot\keystores\debug.keystore` (certifikát `3449ce02…`).
  Bez stejného klíče nejde nová verze nainstalovat přes starou. Klíč neztrať a nedávej do Gitu.
- Úzké hrdlo PICO je GPU; `PicoPerformance.gd` osvětluje po vrcholech, nové materiály musí fungovat
  i s vertex lighting. Časy snímku `PxrMetric` / `ACADEMY_PERF`, A/B varianty `user://pico_bench.cfg`
  (`adb shell run-as cz.academy.anglictina`).
- Pohyb `Locomotion.gd` (chůze joystickem výchozí), teleport jen na podlahu učebny. Ve VR se skrytá stránka
  UI jen označí `ui.stale` a kreslí se při zobrazení.

## Sestavení a vydání

- Godot 4.7.2: `C:\Users\vit\Documents\škola\2026-2027\WVA\Godot_v4.7.2-stable_win64.exe\`
  (`Godot_v4.7.2-stable_win64_console.exe` pro testy).
- Běžná edice: `tools/build_windows.py` (`build/SPSSOL-Academy-Anglictina.exe`), `tools/build_platforms.py
  --pico-only` (`build/pico4/SPSSOL-Academy-Anglictina-PICO4.apk`). Edice AI: `tools/build_ai_exports.py
  --target both` (`test-output/ai-exports/`). Balíček učitele `tools/teacher_package.py`.
- Vydání skládá `tools/make_release.py` do `releases/<verze>/`: osm příloh GitHub Release (AI APK, AI Windows ZIP,
  AI server ZIP, Obsah učitele ZIP, `NAVOD-INSTALACE.txt`, `NAVOD-SKOLNI-AI-SERVER.md`, `BUILD_INFO.json`,
  `SHA256SUMS.txt`), běžná edice do `releases/<verze>/bezna-edice/`. Postup v [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).
- Název vydání `SPŠSOL Academy – Angličtina X.Y.Z – <podtitul>`, značka `vX.Y.Z`. Po nahrání ověř seznam příloh,
  velikosti a SHA‑256 a v `gh release list`, že název začíná `SPŠSOL` (PowerShell 5.1 kazí UTF‑8 bez BOM).
- Skripty vydání v PowerShellu 5.1 spouštěj bez přesměrování `*>`.
