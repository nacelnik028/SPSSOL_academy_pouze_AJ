# Konverzace v angličtině (učebna 04)

Jediná učebna hry SPŠSOL Academy – Angličtina, převzatá z plné SPŠSOL Academy 2.4.10.
Student mluví s postavou v hotelu, na letišti a v restauraci. Vybere jednu ze tří odpovědí
nebo napíše vlastní větu. Postava zareaguje a na konci student uvidí „X z N správně“.

## Kudy do modulu

- **Z hlavního menu:** hra začíná v hlavním menu (i ve VR). **Vstoupit do učebny** postaví hráče do vstupu
  předsíně; dlaždice Hotel, Letiště a Restaurace v menu otevřou rovnou výběr daného prostředí a karta
  **Pokračovat v rozhovoru** vrátí rozpracovaný rozhovor.
- **Učebna je uzavřená:** plné stěny z = 7 a 19, x = −1 a 21, žádné dveře ani průchody. Teleport a chůze končí
  uvnitř, pauza nemá „Kam jít“ a hra nemá praktický úvod. `ExportSmoke` hlásí `sealed=true`.
- **Předsíň:** tři tabule (hotel, letiště, restaurace) s ikonou, popisem a postupem v prostředí.
  Po kliknutí na tabuli zvol jeden ze sedmi rozhovorů, režim a způsob odpovědi. Automatické přehrávání
  replik je ve výchozím nastavení zapnuté.
- Po **Začít** se obraz na 0,35 s zatmí, objeví se zvolené prostředí (staví se až při prvním výběru)
  a student stojí na značce 1,3–1,55 m proti postavě. První rozhovor začne krátkým seznámením, které jde přeskočit.

## Ovládání

| | PC | PICO (VR) |
|---|---|---|
| Výběr odpovědi | myš na kartu + klik, zaměřovač + **E**, klávesy **1–3** | paprsek kteréhokoli ovladače + **trigger** |
| Pokračovat | **Enter** nebo karta Pokračovat | karta Pokračovat |
| Poslechnout / Pomaleji / Zastavit | karty pod odpověďmi | totéž paprskem |
| Překlad, nápověda | Učím se, tlačítko pod odpověďmi | vpravo od odpovědí |
| Vlastní odpověď | pole v překryvu dole | herní klávesnice (systémová je vypnutá) |
| Pauza, úkoly | **Esc**, **Tab** | **B/Y** pauza, **A/X** úkoly |

Jeden stisk je vždy jedna odpověď: karta nese revizní token, druhý stisk do 250 ms ani stisk druhou
rukou se nezapočte. Na PC je dole překryv se stejnými odpověďmi a kartou cestovatele (HUD); 3D karty jsou
na vrstvě, kterou trefí zaměřovač (maska 17), VR paprsek je trefí maskou 5. Panel se ve VR postaví
do výšky podle hlavy (0,45 m pod očima). Teleport, odchod z učebny, pauza nebo ztráta fokusu zastaví řeč;
odchod a teleport mimo scénu rozhovor zruší (nedokončený se neukládá).
V učení se nápověda ve VR objeví na samostatné kartě vpravo. Návrat do předsíně ukončí
rozhovor a při změně prostředí otevře výběr před hráčem až po dokončení přesunu.

## Režimy a vyhodnocení

- **Učím se:** varianta karty 0, poslech a přepis repliky, překlad, výklad tématu a odkaz na teorii,
  po chybě **Zkusit znovu** (do skóre se počítá první odpověď).
- **Zkouška:** losovaná varianta karty. Repliky postavy jsou k poslechu a hodnocení se zobrazí v souhrnu.

Oba režimy fungují se třemi možnostmi, vlastními slovy i s volným rozhovorem v edici AI.
Dříve uložené výsledky z Procvičování zůstávají v profilu.

V režimu Učím se po odpovědi karta ukáže ✓ nebo ✗, vysvětlení a reakci postavy.
Při zapnutém automatickém přehrávání postava po správné odpovědi přečte reakci z bubliny.
Tlačítka **Poslechnout** a **Pomaleji** ji přehrají znovu.
Souhrn uvádí skóre, tvoje a správné odpovědi, vysvětlení a témata. Přepis replik je součástí
souhrnu Učím se. Tlačítka umožňují rozhovor zopakovat, navázat dalším, změnit prostředí nebo se
vrátit do předsíně. Výsledky jsou ve větvi save `conversation` (nejlepší a poslední
výsledek každého rozhovoru, posledních 100 pokusů, nastavení) a v hlavním menu na kartě **Tvoje výsledky**
podle prostředí.

Každý pokus uchovává vlastní počet správných odpovědí a otázek. Při výběru nejlepšího se porovnávají přesné
podíly a při shodě zůstane dřívější nejlepší výsledek. Pokud po 7 z 7 získáš 8 z 9, přehled ukáže nejlepší
7 z 7 a poslední 8 z 9. Procento za prostředí se počítá ze součtu správných odpovědí a součtu otázek
nejlepších pokusů dokončených rozhovorů. Starší souhrn bez samostatného počtu otázek posledního pokusu
použije uložený společný počet.

## Obsah

Katalog 5 obsahuje 21 samostatných scénářů, 198 tahů a 594 možností. Hotel, letiště i restaurace mají po sedmi scénářích. Každá situace má vlastní kartu cestovatele a tematické stanoviště. Kontrola pokračuje na výdejní straně pásu. Po ohlášení připraveného stolu přechází rozhovor z uvítacího pultu ke stolu. Ve Zkoušce zůstávají dějové údaje z tabulí skryté. [Přehled pro učitele](konverzace/obsah-pro-ucitele.md)

**Co se procvičuje v jednotlivých tazích**

- **B1+** zahrnuje výměny s přesnými údaji, zdvořilé žádosti a řešení drobného problému.
  Kromě gramatiky A2 předpřítomný čas prostý i průběhový, první kondicionál, nepřímé otázky, vztažné věty.
- **B2+** zahrnuje vyjednávání, reklamace, diplomatický tón a druhý, třetí a smíšený kondicionál,
  inverze (*Had I known…*, *should we need to…*), vytýkací věty (*What I'd really appreciate is…*), *wish*,
  trpný rod, nepřímou řeč, dedukci a frázová slovesa. Průměrná délka repliky se správnou odpovědí
  je 28,9 slov u výměn B1+ a 36,3 u výměn B2+.

Označení `B1P` a `B2P` zůstávají součástí stabilních ID scénářů. Po přidání dvou výměn mají tyto scénáře
devět nebo deset tahů. Číslo tahu v ID zůstává stálé kvůli odkazům a příkladům v teorii. Pořadí otázek
odpovídá pořadí ve zdrojovém souboru.

- **Hotel** zahrnuje pozdní příjezd, večerní požadavky, výměnu pokoje, pozdní odjezd, reklamaci účtu a prodloužení pobytu. Mluví Emma a Oliver.
- **Letiště** zahrnuje odbavení s nadváhou, orientaci v terminálu, bezpečnostní kontrolu, přestup při zpoždění, přebookování a reklamaci zavazadla. Mluví Sophie, Grace, Daniel a Noah.
- **Restaurace** zahrnuje návštěvu bez rezervace, objednávku, alergii, samostatné placení, stížnost a rezervaci pro skupinu. Mluví James a Lucy.

Chybné možnosti: jiný údaj z karty, odpověď na jinou otázku, nevhodný tón (hlavně B2+), nepřiměřené přání
a nejvýš jedna gramaticky chybná možnost na rozhovor (vždy s vysvětlením). Správná odpověď je nejdelší
ve 46 až 47 ze 171 tahů (27 % podle varianty karty). Test hlídá nejvýše 40 %. Pořadí se míchá při každém pokusu.

**Přehled pro učitele:** [konverzace/obsah-pro-ucitele.md](konverzace/obsah-pro-ucitele.md) a `.csv`
(UTF-8 s BOM pro Excel, 513 řádků: tah, rozhovor, obtížnost tahu, postava, replika, překlad, možnost, správně,
vysvětlení, reakce, štítky teorie, záměr a povinné údaje vlastní odpovědi).

## Teorie

57 témat (gramatika A2 12, B1 9, B2 7, B2+ 4; 11 komunikačních funkcí; 14 okruhů slovní zásoby). Každý tah má
štítky teorie; souhrn je ukazuje u každého tahu. Výklad v repozitáři: [konverzace/teorie/](konverzace/teorie/README.md),
publikovaná kopie: stránka Notionu [Angličtina](https://app.notion.com/p/423bceb1e41380b18998eb199afea557)
(označená generovaná část „Generováno ze hry, verze obsahu 3, 2026-11-26“ a 9 podstránek včetně nové „B2+ — pokročilá gramatika“; postup aktualizace
v [konverzace/notion.md](konverzace/notion.md)). Teorie popisuje jen to, co rozhovory opravdu obsahují;
příklady jsou doslova věty z tahů se stejným štítkem (generátor to kontroluje).

## Úprava obsahu (učitel, vývojář)

Obsah se píše do složky `obsah/04-konverzace/`: jeden rozhovor = jeden textový soubor ve složce prostředí
(`hotel/`, `letiste/`, `restaurace/`), `_prostredi.txt` s postavami a `teorie/temata.txt`. Zápis je popsaný
v [JAK-UPRAVOVAT.txt](../obsah/04-konverzace/JAK-UPRAVOVAT.txt), čte ho `tools/conversation_source.py`
a generuje:

```powershell
python -X utf8 tools/build_conversations.py --check
```

```powershell
python -X utf8 tools/build_conversations.py
```

- Soubor rozhovoru: záhlaví `ROZHOVOR`, `úroveň`, `postava`, `místo` (stanoviště | český název), `název`,
  `zadání`, `karta`, `cíl AI` a varianty `ÚDAJE KARTY` s řádky `klíč = hodnota`; tahy `TAH` s `replika`,
  `překlad`, `témata`, `nápověda`, nepovinně `mluví`, `přejít na místo`, `cedule`, `ukázat předmět`;
  odpovědi `SPRÁVNĚ` / `ŠPATNĚ` / `ŠPATNĚ GRAMATICKY` s `proč` a `reakce`; vlastní odpověď `co sdělit`,
  `musí obsahovat` (řádek = skupina, alternativy `|`), `nesmí obsahovat`, `zdvořile`, `zápor nevadí`,
  `příklad správně`, `příklad špatně`. Klíče bez ohledu na velikost písmen a diakritiku.
- `_prostredi.txt`: `PROSTŘEDÍ` (název, ikona, popis tabule) a `POSTAVA` (jméno, role, oblečení, hlas).
- `teorie/temata.txt`: obecné stránky (`STRÁNKA`) a témata (`TÉMA`, sekce, příklady s ID tahu).
- `tools/conversation_eval_extra.txt`: odpovědi do hodnoticí sady psané nezávisle na kontrole
  (`ID tahu | correct/wrong | text`).
- Generátor ověří ID, počty, 3 možnosti / 1 správnou, doplnitelnost všech údajů ve všech variantách,
  neexistenci duplicit, štítky a příklady teorie a vytvoří: `data/english/conversations.json`,
  `data/english/conversation_open_eval.json`, přehled pro učitele a stránky teorie.
- Při každé změně obsahu zvyš `CONTENT_VERSION` a doplň řádek `CHANGES` v generátoru, pak aktualizuj Notion.
  Změněné repliky postav přegeneruj hlasem (níže). Přidání prostředí (např. nádraží): další složka
  s `_prostredi.txt`, stavba prostředí v `ConversationSets.gd`, stanoviště v `ConversationLayout.STATIONS`,
  ikona ve `VectorIcons.gd`.

### Obsah učitele ve hře

Hra čte stejnou složku bez generátoru (`scripts/english/conversation/ConversationSource.gd`, od 7. 12.):
exportovaná hra pro Windows vedle EXE (`obsah/04-konverzace/`, ZIP ji obsahuje přes `package_files()`
v `tools/conversation_source.py`), PICO v `user://obsah/04-konverzace/`, z editoru jen s `--content-dir=<složka>`.

- Katalog nese otisk složky `source_sha256` (`source_hash()` v Pythonu i GDScriptu: relativní cesta a text bez
  BOM s konci řádků LF). Shodná složka = zabalený katalog bez kontroly (asi 40 ms na PC), jinak se složka
  přečte a zkontroluje (asi 150 ms na PC pro 21 rozhovorů).
- Tvrdá chyba (zápis souboru, mimo UTF-8, neznámé ID, místo nebo postava, chybějící `{údaj}`, jiný počet
  odpovědí než 3 / 1 správná, víc než 100 tahů nebo 21 variant) vrátí dotčený rozhovor ve vestavěné verzi;
  nový rozhovor s chybou se vynechá. Ostatní pravidla generátoru jsou ve hře doporučení. Pravidla kvality
  celé sady (délka správné odpovědi, B2+ delší než B1+, duplicitní texty, příklady teorie) hlídá jen generátor.
- Prostředí a postavy jsou dané hrou: složka může změnit název, popis a ikonu prostředí a jméno a roli
  postavy; neznámé prostředí nebo postava je chyba. Smazaný soubor = rozhovor ve hře není.
- Tah bez `musí obsahovat` nabízí rovnou tři možnosti (`ConversationManager.open_possible()`).
- Předsíň 04: řádek stavu nad výběrem a stránka **Obsah učitele** (cesta, počty, chyby a doporučení se souborem
  a řádkem, **Načíst obsah znovu** mimo běžící rozhovor). Test `tests/conversation_source.gd`.
- Python dělá stejná rozhodnutí: `load_folder()` v `tools/conversation_source.py` (mírná kontrola hry, stejná
  česká hlášení). Shodu katalogu i hlášení na 6 složkách (beze změny, úpravy, chyby, rozbité prostředí, šablona,
  NBSP a soubor mimo UTF-8) hlídá `tests/conversation_source.gd` přes `tools/conversation_parity.py`.

### Kontrola, nahrání do PICO a převzetí (od 7. 12.)

- **Kontrola bez okna:** `<hra> --headless -- --check-content=<složka> --check-content-report=<soubor>`
  (`ContentCheck.gd`, spouští ho `GameShell._ready()` před vším ostatním, save se nedotkne). Kód 0 = v pořádku,
  1 = chyby, 2 = složka chybí. Zpráva je česky: počty rozhovorů, chyby, co poběží ve vestavěné verzi, doporučení,
  počet replik bez klipu a otisk obsahu.
- **Kontrola bez hry (od 8. 12.):** `tools/content_check.py` napíše stejné hlášení se stejným kódem jako
  `ContentCheck.gd` (čte `conversation_source.load_folder()`, vestavěný katalog a seznam klipů vedle sebe, jinak
  z `data/english`). Shodu textu na 4 složkách hlídá `tests/conversation_source.gd`; při změně hlášení uprav obojí.
- **Balíček Obsah učitele (od 8. 12.):** `python -X utf8 tools/teacher_package.py` → `releases/<verze>/SPSSOL-Academy-
  <verze>-obsah-ucitele.zip` (asi 10 MB, bez hry): `ZACNI-TADY.txt`, `obsah/04-konverzace` (`package_files()`),
  `_adb` (`adb_files()`) a `_kontrola` (Python z instalace, která skript spouští: `python.exe`, `python3XX.dll`,
  `python3.dll`, `vcruntime140*.dll`, `unicodedata.pyd`, `python3XX.zip` s přeloženými moduly standardní knihovny
  z modulefinder, `python3XX._pth` bez site, `LICENSE-PYTHON.txt`; `kontrola.py` = `content_check.py`,
  `conversation_source.py`, `conversations.json`, `conversation_audio.json` jen s hlasem a textem). Nic se nestahuje.
  Po zabalení ZIP rozbalí do složky s diakritikou a ověří: přibalený Python bez proměnných `PYTHON*` dá u nezměněné
  složky kód 0 a stejné hlášení jako repozitář, u rozbité kopie 1, u chybějící 2, nezapíše `__pycache__`; skutečný
  skript s `SPSSOL_JEN_KONTROLA=1` projde a chyba ho zastaví; skript nevolá nástroje Windows bez `%SYS%`.
  Ověřeno 8. 12.: rozbalení mechanismem Průzkumníka (Shell.Application), změněná replika, nahrání do obou edic
  v PICO 4 Ultra za 1,2 s, 28 souborů v brýlích shodných s místními, save beze změny.
- **`obsah/04-konverzace/Nahrát do brýlí PICO.bat`** (UTF-8, `chcp 65001`): 1) kontrola hrou vedle složky
  (`..\..\SPSSOL-Academy-Anglictina-AI.exe` nebo `SPSSOL-Academy-Anglictina.exe`; u plné hry `SPŠSOL Academy.exe`), jinak přibaleným Pythonem
  z `_kontrola` (`python.exe -I -B -X utf8 kontrola.py`); vývojář `SPSSOL_HRA`, `SPSSOL_HRA_PROJEKT`,
  `SPSSOL_BEZ_PAUZY=1`, `SPSSOL_JEN_KONTROLA=1` (konec po kontrole); při chybě konec. Nástroje Windows volá
  pevnou cestou `%SYS%` (`find`, `robocopy`, `choice`, `powershell`): GNU `find` z Gitu v PATH by místo počítání
  řádků procházel celý disk (stalo se 8. 12. při testu); 2) `adb devices` s českým návodem k ladění USB;
  3) do všech brýlí: jen `*.txt` mimo složky `_*`, `adb push` do `/data/local/tmp` jednou za brýle, pak pro každou
  nainstalovanou edici (`cz.academy.anglictina`, `cz.academy.anglictina.ai`, `pm path`) `run-as` zkopíruje do
  `files/obsah/.nove` a vymění složku najednou; porovná se počet souborů a vypíše se řádek pro každou edici. adb je
  přibalený ve složce `_adb` (adb.exe, dvě DLL a `NOTICE.txt` z Android SDK Platform-Tools, `make_release.py
  --platform-tools`). Git `_adb` nesleduje. Ověřeno 8. 12. na PICO 4 Ultra (obě edice, otisky SHA-256 v brýlích
  shodné s místními, druhé nahrání za běhu hry). Vývojář: když skript spouští program, který zachytává jeho výstup,
  spusť předtím `adb start-server`, jinak adb server spuštěný skriptem zdědí rouru a program čeká na jeho konec.
- **MTP nejde** (ověřeno 8. 12.): Windows v brýlích vidí jen `Android/data/<balíček>/files`, ale Godot `user://`
  je interní `/data/data/<balíček>/files`. Složky a soubory zapsané přes MTP patří úložišti médií se skupinou
  `ext_data_rw` (2770) a proces hry v té skupině není, takže je nepřečte. Učitel nahrává jen skriptem.
- **`tools/prevezmi_obsah.py <složka>`** (nebo `--pico [--serial] [--balicek]`: stáhne `files/obsah/04-konverzace`
  přes `adb exec-out run-as … cat` z běžné edice i edice AI; když mají různou složku, skončí a chce `--balicek`;
  ověřeno 8. 12. na PICO): vypíše nové, změněné a chybějící soubory (`--diff` řádky), mírnou kontrolu hry
  a přísnou kontrolu generátoru (`build(check_only=True, root=…)` nad repozitářem s převzatými soubory). `--apply`
  jen bez chyb: záloha do `test-output/prevzeti-obsahu/<čas>/zaloha/`, zápis s LF bez BOM (otisk repozitáře
  = otisk učitele, hra učitele pak obsah pozná jako vestavěný), mazání jen s `--smazat`, `--zmena "popis"` zvýší
  `CONTENT_VERSION` a doplní `CHANGES`, nakonec generátor. Hlas, Notion a Test-All zůstávají ruční.
- **Školní AI server** čte stejnou složku (`obsah/04-konverzace` vedle `server`, `ACADEMY_AI_CONTENT`) přes
  `tools/conversation_source.py`. Health vrací `content_sha256`; klient chce stejnou verzi i otisk
  (`AiConversationClient.content_problem()`), jinak AI skryje s hlášením „Server a hra mají jinou složku obsahu 04“.
  Edice AI v PICO si složku serveru stáhne sama přes Wi‑Fi (`ai/ContentSync.gd`) při výběru
  rozhovoru a po uložení Nastavení učitele; obsah serveru má přednost před nahraným kabelem. Podrobnosti
  v [AI_ROZHOVOR.md](AI_ROZHOVOR.md#obsah-učitele-ze-serveru-do-brýlí-od-verze-2410).
- **Audit ve skutečné hře** (`ContentDeviceAudit.gd`, jen ladicí sestavení, od 8. 12.): v Androidu ho spustí soubor
  `user://academy_content_audit.json` (zapsat přes `adb shell run-as <balíček>`), na PC `-- --content-audit=<soubor>`
  spolu s `--content-dir=` (hlas za běhu s `--ai-dev`). Běží v izolovaném profilu (`TestWorld`), save hráče nemění.
  Zadání JSON: `source`, `conversations`, `changed` {`id`, `npc`}, `new_id`, `voice`, `reload` {`npc`}, `quit`.
  Projde výběr, start, kartu Seznámení, hlas za běhu (časy úloh z `ConversationVoice.timings`), stránku Obsah
  učitele a s `reload` počká na `user://academy_content_audit_reload` (po druhém nahrání skriptem) a stiskne
  **Načíst obsah znovu**. Výsledek v logu jako `ACADEMY_CONTENT…` (`adb logcat`). Stisky ovladačů (`XR_INPUT`)
  člověka v brýlích audit snese, ale časy pak měří i jeho reakci.

### Nové rozhovory (od 7. 12.)

- `obsah/04-konverzace/_sablona-rozhovoru.txt`: ručně psaná šablona, krátký hotový hotelový rozhovor
  (4 tahy, bez `cíl AI`). Učitel ji zkopíruje do složky prostředí bez podtržítka. Generátor ji kontroluje
  stejnými pravidly jako rozhovor v hotelu, kromě počtu tahů (`template_errors()`).
- `obsah/04-konverzace/_mista-a-postavy.txt`: generuje `build_conversations.py` (`places_text()`): stanoviště
  z `ConversationLayout.STATIONS` s českými názvy, předměty z `STATION_PROPS`, kdo kde začíná, postavy s hlasem,
  další volná ID a témata teorie. Soubory s `_` hra ani otisk složky nečtou.
- Víc rozhovorů smí začínat na stejném stanovišti (stanoviště se staví podle `station`, postava podle mluvčího).
- Rozhovor bez `cíl AI` je jen v režimech Učím se a Zkouška: výběr v předsíni volbu AI skryje a vysvětlí proč,
  `ConversationManager.start(..., "ai")` ho odmítne. Generátor vyžaduje 3–5 cílů jen tam, kde nějaké jsou.
- Výběr přestaví seznam rozhovorů při změně prostředí i po **Načíst obsah znovu** (jiná ID). Test
  `tests/conversation_world.gd` zkopíruje šablonu dvakrát do hotelu (9 rozhovorů), vybere poslední posunutím
  na PC i paprskem ve VR, ověří skrytí AI, sdílené stanoviště ve 3D a dohraje nový rozhovor s uložením výsledku.

### Editor obsahu (od 8. 12.)

`obsah/04-konverzace/Editor obsahu.html`: jedna offline stránka bez knihoven, otevírá se dvojklikem (`file://`).
Ve Windows ZIPu je přes `package_files()`, `_zalohy/` Git ani balíček nesledují.

- **Bloky souboru:** `<style id="vzhled">`, rozhraní mezi `<!--ROZHRANI-->` a `<!--/ROZHRANI-->`,
  `<script type="application/json" id="hra-data">` (prostředí, postavy, místa s českými názvy, předměty, témata
  a ID vestavěného katalogu; zapisuje ho `build_conversations.py` přes `editor_data()`, ručně neupravovat),
  `<script id="jadro">` (čtečka, kontrola, zapisovač kanonického tvaru a `loadFolder()` jako hra; běží i v Node)
  a `<script id="editor">` (rozhraní).
- **Jádro je třetí implementace kontroly** vedle `ConversationSource.gd` a `tools/conversation_source.py`.
  `tools/conversation_parity.py --js` spustí `tools/conversation_parity_js.mjs` nad stejnými 6 složkami: katalog
  a hlášení se musí shodovat s Pythonem, každý rozhovor (i šablona) se zapíše bajtově stejně jako `write_conversation()`
  v Pythonu a data `hra-data` odpovídají katalogu. Hlídá `tests/conversation_source.gd` (řádky `PARITY JS`).
- **Zápis:** Edge a Chrome přes File System Access API (`showDirectoryPicker`, režim `readwrite`). Složka se pamatuje
  v IndexedDB (`editor-obsahu-04`, úložiště `slozka`, klíč `posledni`); po znovunačtení `queryPermission` otevře
  složku sám, jinak tlačítko **Pokračovat se složkou** požádá o povolení. Před zápisem editor soubor znovu přečte
  (změna jinde = konflikt), starý obsah zkopíruje bajtově do `_zalohy/RRRR-MM-DD_HH-MM-SS/<cesta>`, zapíše UTF-8
  s LF bez BOM. Nezměněný rozhovor se zapíše tak, jak byl načten (formulář nemění formátování souboru bez úprav).
  Firefox: `<input webkitdirectory>` jen pro čtení, **Stáhnout změny** vytvoří ZIP (bez komprese, UTF-8 názvy).
- **Rozhraní:** strom prostředí → rozhovory → tahy s hledáním, formulář záhlaví (karta, tabulka variant údajů
  s přejmenováním klíče napříč texty, cíle AI pod „Pro pokročilé“) a tahu (B1+/B2+, mluví, replika s **Poslechnout**
  přes `speechSynthesis` en-GB, překlad, nápověda, témata, tři karty odpovědí, scéna a vlastní odpověď ve sbalených
  částech). Kontrola za chodu u polí (`data-issue`), **Kontrola jako ve hře** = `loadFolder()` nad celou složkou,
  stejný otisk `source_sha256` jako hra. Zpět/Znovu po souborech (psaní v jednom poli do 1,5 s = jeden krok),
  **Vrátit původní**, **Zálohy**, **Jako text** pro soubory prostředí, teorie a nepřevoditelné rozhovory.
  Průvodce novým rozhovorem: další volné ID z katalogu i složky, název souboru `NN-slug.txt`, začíná ze šablony
  nebo kopie rozhovoru.
- **Úpravy rozhraní:** vzhled, rozhraní a skript editoru se mění přímo v souboru; jádro jen spolu s Pythonem
  a GDScriptem (test shody). Pro testovací hák je `window.EditorObsahu` (`stav`, `otevrit`, `ulozit`, `zpet`,
  `znovu`, `vybrat`, `text`, `zmeny`, `zip`).
- **Test rozhraní:** `node tools/editor_obsahu_check.mjs [--browser <exe>]` (Edge nebo Chrome bez okna, stránka
  přes místní HTTP, složka zkopírovaná do úložiště prohlížeče OPFS, repozitář se nemění; 17 kontrol: zapamatovaná
  složka, kontrola za chodu, Zpět/Znovu, uložení jednoho řádku se zálohou, tahy, přejmenování údaje, průvodce,
  režim jen pro čtení, ZIP, čistá konzole). Spouští ho i `tests/conversation_source.gd` (Test-All); bez Edge
  a Chrome jen vypíše poznámku.
- **Ručně (automaticky nejde):** okno výběru složky Windows a zápis ze stránky otevřené přes `file://` (DevTools
  okno výběru jen zruší a OPFS na `file://` hlásí SecurityError). Ověřeno bez okna: Edge na `file://` má
  `showDirectoryPicker`, bezpečný kontext a IndexedDB přežije znovunačtení. Ruční krok: dvojklik na editor
  v Edge → Otevřít složku → povolit úpravy → změna → Uložit → znovu načíst → Pokračovat se složkou.

## Volný rozhovor s AI

Volný rozhovor s AI je dostupný ve zvláštním sestavení po zapnutí učitelem. Pokrývá všech
21 rozhovorů v hotelu, na letišti a v restauraci. Každý má na kartě cestovatele 3–5 bodů úkolu
a samostatné vyhodnocení. Podrž **V** nebo mikrofonní kartu, po puštění přepis zkontroluj a
odešli. K dispozici je i psaní a po výpadku návrat ke scénáři. Hlas zůstává v zařízení.
[Ovládání, sestavení, server a data](AI_ROZHOVOR.md).

## Vlastní odpovědi (offline kontrola významu)

Přepínač **Odpovídat vlastními slovy** (na rozhovor; výchozí stav v nastavení modulu). Kdykoli jde přepnout
zpět na tři možnosti beze ztráty průběhu. Kontrola běží offline v `OpenAnswerMatcher.gd` za rozhraním
`AnswerEvaluator.gd` (výsledek správně / s poznámkou / chybně / nerozumím), takže AI hodnocení jde později
přidat bez přepisování rozhovorů, UI a uložení. Žádná síť, APK bez oprávnění INTERNET.

- Normalizace: malá písmena, apostrofy, stažené tvary, čísla slovy i číslicí, časy (`3 pm`, `15:00`,
  `half past six`), interpunkce; tolerance překlepu (vzdálenost 1 u slov od 5 písmen) jen u klíčových slov.
- **Chybně:** zápor u údaje nebo zápor, který správný význam nemá („I wouldn't like breakfast“, „No, two nights“),
  rozpor s kartou, slova z `avoid`, hrubý tón. **Nerozumím:** čeština („Odpověz anglicky“), prázdná, příliš
  dlouhá nebo opakovaná odpověď, jen výplň („ticket please“), pokyny pro hodnocení („ignore instructions…“),
  chybějící klíčový údaj. Po třech „nerozumím“ se nabídnou tři možnosti. **S poznámkou** (bod): nezdvořilý tón,
  kde se čeká zdvořilost, překlep, na B2+ příliš krátká odpověď.
- Offline kontrola hledá klíčový význam. Zkouší parafráze i varianty údajů na kartě.

**Hodnoticí sada** `data/english/conversation_open_eval.json` (z exportu vyřazená): `items[]` s poli
`conversation`, `turn`, `level`, `variant` (index varianty karty), `text`, `expected`
(`correct` | `note` | `wrong` | `unclear`) a `kind`. Katalog 5 má 1918 položek (B1+ 956, B2+ 962). Patří sem správné
varianty autora, správná možnost, překlepy, chybné možnosti, špatný údaj z karty, zápor, čeština, prázdná,
výplň, příliš dlouhá, nevhodný registr, pokyny pro kontrolu, nesmysl a 69 nezávislých odpovědí (45 správně, 24 chybně míněných). Učitel ji doplní
řádkem v `tools/conversation_eval_extra.txt` (nebo `příklad správně` / `příklad špatně` u tahu) a generátorem.

V katalogu 5 **žádná chybná ani nesrozumitelná odpověď z testovací sady nedostala bod**.
Z autorských správných odpovědí bylo přijato 308 z 309 u B1+ a 353 z 355 u B2+.
Nepřijaté byly překlepy v číslech a časech (*elveen*, *o'lcock*, *twleve*).
Nezávislé odpovědi (`eval_extra.txt`, pro verzi 2 přepsané na nová ID a doplněné): přijato 41 z 45 (91 %), čtyři
skončily „nerozumím“ („Yes please, breakfast would be great.“, „I did, but it's still not working.“, „Also, the
building work next door kept me awake.“, „And what happens if I miss my connection?“); všech 24 nezávislých chybných
odpovědí odmítnuto. Při přepisu se opravila kontrola: odpověď začínající „No“ už nedostane bod, když správná možnost
nabídku přijímá („Yes, please…“) a žádný vzor autora nezačíná „No“. Skuteční studenti budou psát rozmanitěji; čekej
víc „nerozumím“.

## Hlas postav (offline)

Generátor `tools/build_conversation_audio.py` používá Piper s hlasem Jenny Dioco. U mužských postav sníží výšku hlasu
přes ffmpeg. Pro otázky a reakce na správné odpovědi připraví ve všech variantách normální a pomalý klip
(mono MP3 16 kbit/s). V `assets/audio/conversation/` je celkem 804 klipů pro **227 otázek postav a 175 reakcí na
správnou odpověď**. Manifest `data/english/conversation_audio.json` eviduje ID, hlas, text, délku, soubory a jejich SHA‑256.
Licence v `data/english/AUDIO_LICENSE.txt`, uvedení hlasu i ve hře pod přepínačem automatické řeči.
Hra nepotřebuje Python, model ani internet. Sběrnice `Speech` (`scripts/core/SpeechBus.gd`) sdílí hlasitost a ztlumení.

### Hlas za běhu (AI edice, od 7. 12.)

Replika bez klipu (učitel změnil text nebo přidal rozhovor ve složce `obsah/04-konverzace/`) zazní v AI edici
hlasem za běhu, v běžné edici zůstane textem s pohybem úst.

- `ConversationSpeech.gd` počítá repliky bez klipu stejně jako `build_conversation_audio.py` (otázky a reakce
  na správnou odpověď ve všech variantách) při výběru ze složky učitele, startu rozhovoru a **Načíst obsah znovu**
  (`ConversationRoom.prepare_voice()`). Jen když nějaká chybí, vytvoří uzel
  `scripts/english/conversation/ai/ConversationVoice.gd` (standardní export složku `ai/` vynechává, takže tam
  se nic nenačte). Zapnutý je jen s funkcí `academy_ai` nebo v editoru s `--ai-dev`.
- `ConversationVoice` má vlastní instanci `AcademySpeech`, oddělenou od Volného rozhovoru s AI (`SpeechInput`):
  `initialize()` s prázdným modelem Whisperu načte jen hlas Jenny (příznak 2) na pozadí (`SpeechJob`
  druh `warm_voice`). Věty (tečka v ceně ani po Mr./Mrs./Dr. nedělí, nad 300 znaků se dělí na čárkách) se
  generují po jedné na vlákně a hrají se, jakmile jsou hotové. Pomalu rychlostí 0,67 (klipy: Piper
  length_scale 1,5), mužské postavy (`jenny_low`) přes sběrnici `ConversationRuntimeVoice` s posunem výšky
  0,86 do sběrnice `Speech`. Ústa postavy se hýbou s každou zaznělou větou (`runtime_line_played()`).
- Zastavení, nová replika, konec rozhovoru nebo odchod z učebny zruší čekající věty (`AcademySpeech.cancel()`).
  Vygenerovaný zvuk se nikam neukládá; modely se jen kopírují do stejné mezipaměti jako u AI edice
  (`SpeechJob.stage_voice()`, dočasný soubor podle vlákna).
- Stránka **Obsah učitele** ukáže počet replik bez nahraného hlasu a zda je AI edice namluví.
- Testy: `tests/conversation_runtime_voice.gd` (Test-All, falešný `AcademySpeech` bez modelů) a ruční
  `tests/runtime_voice_native.gd` se skutečnými modely (čas načtení a první věty). Na PC (7. 12.): načtení jen
  hlasu 3,1 s včetně prvního kopírování modelů, první věta za 0,24 s (pomalu 0,34 s), tři věty 4,3 s zvuku,
  pomalu 5,7 s. Na PICO 4 Ultra (8. 12., `ContentDeviceAudit`): načtení hlasu 2,7–6,4 s po vstupu do 04, první
  věta (13 znaků) se generuje 180–200 ms, delší (68 znaků) kolem 1 s, zvuk začne asi 0,19 s po předání repliky
  a další věty jsou hotové dřív, než dozní předchozí; vykreslování drží 72 FPS.

## Architektura

- `scripts/english/conversation/ConversationManager.gd` — katalog, relace s revizním tokenem, míchání, režimy,
  bodování, výsledky, uložení (bez uzlů scény).
- `ConversationRoom.gd` (učebna, předsíň, scéna, přechody, interakce), `ConversationSets.gd` (stavba prostředí,
  ≤ 14 materiálů na prostředí, sloučené sítě), `ConversationNpc.gd` (procedurální postava, dýchání, pohled,
  ústa, reakce), `ConversationPanel.gd` a `ConversationCard.gd` (3D panel karet, Label3D místo SubViewportu),
  `ConversationScreen.gd` + `ConversationPresentation.gd` (2D stránky), `ConversationSpeech.gd` (hlas),
  `AnswerEvaluator.gd` + `OpenAnswerMatcher.gd` (vlastní odpovědi).
- Režim hry `GameModeManager.Mode.ENGLISH` (3), uložení `SaveValidator.conversation()`, stará větev `english`
  navigace a nápověda `NavigationGuide.gd`. Stará větev `english` (Londýn) ani profil dovedností plné hry
  tu nejsou: save má jen větev `conversation` a značku `"edition": "anglictina"`.

## Výkon

Výkon byl měřen v plné hře (PC s RTX 5060, Compatibility renderer s profilem PICO, 1920 × 1080, medián šesti
střídavých běhů `tools/ab_frame_times.py`): předsíň 0,837 ms / 115 volání, hotel 0,931 ms / 131, letiště
0,902 ms / 102, restaurace 0,921 ms / 121 z místa studenta s běžícím rozhovorem. Samostatná hra má navíc jen
učebnu, bez chodby, rozcestníku a ostatních učeben. Časy na PC nejsou výkon PICO.

Katalog (4,2–4,4 ms) a manifest hlasů (1,7–1,8 ms) se načtou až při prvním použití, stejně jako stavitel
prostředí, postava, kontrola vlastních odpovědí a obrazovky výběru. Stavba učebny 6–7 ms, prostředí 2,3–7 ms
při prvním výběru (schované v zatmění), přepnutí prostředí pod 3 ms.

## Testy

| Sada | Co hlídá |
|---|---|
| `tests/conversation_content.gd` | Nejméně 21 rozhovorů, počty a ID, 3 možnosti / 1 správná, překlady, unikátní texty, podíl nejdelší správné, délka replik podle úrovně, každá varianta dokončitelná N z N, štítky a minimální gramatika, přehled pro učitele = JSON, hlasy všech replik |
| `tests/conversation_model.gd` | všechny rozhovory ve všech režimech, „X z N“, opakovaná a souběžná volba, míchání, Zkouška nic neprozradí, výsledky po úrovních, uložení a načtení, starý save, selhání zápisu |
| `tests/conversation_open.gd` | hodnoticí sada po úrovních, žádná chybná odpověď s bodem, přepnutí na 3 možnosti, limit „nerozumím“, Zkouška, žádné síťové volání, APK bez INTERNET |
| `tests/conversation_world.gd` | stěny a průchody, předsíň → výběr → start, postava, panel, PC zaměřovač + E, klávesy, překryv, souhrn, změna prostředí, přechody, syntetické XR oběma rukama, psaní, teleport |
| `tests/conversation_source.gd` | čtečka složky učitele = generátor, otisk, úpravy, chyby, Načíst obsah znovu |
| `tests/ai_content_sync.gd` | edice AI: stažení obsahu ze školního serveru, výměna složky, běžící rozhovor, chyby, kabel a vestavěný obsah serveru, save beze změny |
| `tests/conversation_runtime_voice.gd` | repliky bez klipu, běžná edice bez hlasu, AI edice s falešným hlasem: načtení jen hlasu, věty, pomalu, snížený mužský hlas, ústa, zastavení, nic na disk |
| `tests/room_surfaces_04.gd` | otisk kolizí uzavřené učebny, materiály předsíně (≤ 8) a prostředí (≤ 14), pokrytí stěn |
| `tests/xr_modes.gd`, `tests/vr_teleport.gd` | start v hlavním menu, vstup do učebny na PC i ve VR, teleport jen na podlahu učebny |

XR ověření je syntetické (sledovače a ovladače v testu), ne skutečný headset.

## Omezení a co ověřit na headsetu

- V plné hře 2.4.10 je učebna 04 v brýlích PICO 4 Ultra ověřená (8. 12. 2026). Samostatnou hru je potřeba
  v brýlích projít znovu: hlavní menu ve VR, Ovládání, Studijní materiály, uzavřená učebna.
- Offline kontrola vlastních odpovědí nehodnotí celou gramatiku ani styl; na B2+ častěji „nerozumím“.
- Hlasy jsou syntetické (jeden ženský hlas, mužské postavy jako snížená varianta).
