# Volný rozhovor s AI (SPŠSOL Academy – Angličtina)

Pro společný školní server, třídy, PICO a předání mezi hodinami použijte [postup pro IT správce](SKOLNI_AI_SPRAVCE.md)
a [checklist učitele](SKOLNI_AI_UCITEL.md). Hra 1.0.0 používá katalog 5 a ZIP školního serveru ze stejného vydání (server je shodný s plnou hrou 2.4.10).

## Volba rozpoznávání a hlasu

Na PC s Intel Core i7-14700KF jsme porovnali stejné repliky hotelu, letiště a restaurace na B1+ a B2+.
Vzorek měl 12 anglických vět s klíčovými údaji, správné i chybné odpovědi, dva odstíny hlasu Jenny a
šum místnosti o 20 dB pod řečí. Při výpočtu WER porovnáváme slova bez rozdílu velkých písmen a interpunkce
a se sjednoceným zápisem čísel a vybraných časů.

- **Whisper.cpp 1.8.4, tiny.en Q5_1**. WER 6,29 %, údaje 11/12 (91,67 %), medián 651 ms včetně
  spuštění procesu a načtení modelu. Model má 32 166 155 B. Zvolený pro nejvyšší zachování údajů a velikost.
- **Whisper.cpp, base.en Q5_1**. WER 6,29 %, údaje 10/12 (83,33 %), medián 1 302 ms včetně načtení.
  Model má 59 721 011 B. [Referenční binárky a modely](https://github.com/ggml-org/whisper.cpp/tree/v1.8.4/models).
- **Vosk 0.3.45, small-en-us 0.15**. WER 12,59 %, údaje 10/12 (83,33 %), převod 732 ms,
  načtení 557 ms a špička 204 MiB v procesu měření. Model v originálním ZIP má 41 205 931 B.
  [Modely Vosk](https://alphacephei.com/vosk/models).
- **sherpa-onnx 2.0.3, anglický Zipformer 20M Int8**. WER 27,27 %, údaje 5/12 (41,67 %),
  převod 73 ms, načtení 444 ms a špička 128 MiB. Soubory modelu mají dohromady 45,2 MB.
  [Modely sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/index.html).
- **Syntéza sherpa-onnx 2.0.3, Piper Jenny (Dioco) medium INT8**. V prototypu měl model 18 681 754 B. Devět krátkých
  replik se spočítalo za 0,48–1,03 s na větu (medián 0,90 s) po načtení za 2,74 s. Proces prototypu
  s načteným Zipformerem i syntézou měl špičku 343 MiB. Lexikon z projektu sherpa-onnx zajišťuje
  výslovnost lokálně. [Integrace Piperu](https://k2-fsa.github.io/sherpa/onnx/faqs/update-v1.x-to-v2.x-espeak-ng.html).

V balíčcích je Jenny (Dioco) odvozená z hlasu Cori Samuel (Hi-Fi TTS, čtenářka 92,
CC BY 4.0). Z této verze hlasu vzniklo i všech 312 předgenerovaných klipů. Kvantizovaný model má
18 652 766 B. Zdroj a autorství jsou v [AUDIO_LICENSE.txt](../data/english/AUDIO_LICENSE.txt) a
[SPEECH_LICENSE.txt](../data/english/SPEECH_LICENSE.txt).

Pro Android vychází přírůstek přibližně 74 MB při běžné kompresi modelů a nekomprimovaných knihovnách
sherpa-onnx. Rozpočet je 80 MB, rozhodne skutečný vývojový export. Výkon na ARM nelze ze samotného
testu na PC odvodit přesně. Pro plán testu počítáme řádově s 2–4× delším výpočtem než na tomto PC,
který na headsetu potřebujeme samostatně ověřit. Syntetická řeč neměří český přízvuk.

## Průchod učebnou 04

V předsíni vyber hotel, letiště nebo restauraci, úroveň B1+ nebo B2+ a jeden ze šesti rozhovorů.
V části **Odpovědi** se objeví **Volný rozhovor s AI**, jakmile odpoví školní server a učitel AI zapne.
V režimu **Učím se** hra zobrazí přepis, překlad a připomínku dalšího nesplněného cíle.
Ve **Zkoušce** jsou repliky k poslechu a k úkolu je k dispozici kontrolní seznam.
Úvodní větu říká postava ze scénáře. Na PC drž **V** nebo myš na **Mluvit**. Ve VR drž na kartě trigger.
Držení má limit 15 sekund. Při prvním použití na PICO povol mikrofon a stisk zopakuj.
Po puštění zkontroluj přepis. **Nahrát znovu** připraví mikrofon na další pokus o stejnou větu. Počet nahrávek před odesláním je neomezený. Můžeš také zvolit **Upravit přepis** nebo **Odeslat**. Enter odesílá v překryvu na PC.
**Napsat odpověď** funguje i při zamítnutém mikrofonu nebo v hluku.

Závěrečný výsledek úkolu rozhoduje server podle povinných bodů. Ukazuje i pořadí a doslovnou citaci.
Při výpadku lze pokračovat od dalšího odpovídajícího tahu třívolbového scénáře. Splněné body a AI tahy
zůstanou v souhrnu. Návrat do předsíně po výpadku uloží dílčí AI výsledek, pokud už hra přijala tah.

Příklad z místního testu v restauraci **Objednávka z lístku** (B1+). Věta „I'd like the grilled chicken
with a green salad, please“ splnila **hlavní jídlo** a **přílohu**. Po ukončení hra ukázala
**Úkol splněn částečně (2 z 5 bodů)** a **1 z 1 tahů správně**. U nesplněného dezertu nabídla například
„No dessert for me, thank you.“ Dalšími cíli jsou omáčka navíc a káva po jídle.

## Jak režim funguje a co se ukládá

Každý rozhovor má až 12 přijatých hráčových tahů. Odmítnutá replika zůstává k úpravě, bez posunu počítadla. Po splnění všech povinných cílů se otevře souhrn. Když povinný cíl chybí po 12. tahu, souhrn uvede dosažený výsledek a označí limit. Ve Zkoušce uvidíš splněné cíle až v souhrnu.

1. Godot nahraje krátkou odpověď do paměti na samostatné audio sběrnici, převzorkuje ji na 16 kHz mono
   a předá lokálnímu Whisper.cpp. Vlákno na pozadí text vrátí k potvrzení.
2. Hra odešle potvrzený text a dosavadní textové tahy školnímu serveru. Přihlášení používá kód třídy
   a krátkodobý token. Školní server načte scénář, variantu karty a témata z vlastní kopie katalogu,
   nebo ze stejné složky učitele `obsah/04-konverzace` jako hra (od 7. 12., `ACADEMY_AI_CONTENT`,
   čtečka `tools/conversation_source.py`). Health vrací `content_version` a otisk složky `content_sha256`;
   hra se jinou verzí nebo jiným otiskem AI rozhovor skryje („Server a hra mají jinou složku obsahu 04“).
   Starší server bez otisku hra přijme jen se zabaleným obsahem. Server složku znovu načte nejvýš jednou
   za 5 s a jen při změně otisku; složka s chybami se rozhodne stejně jako ve hře.
   K předchozím tahům a výsledkům připojuje podpis (s verzí a otiskem obsahu), který ověří při dalším
   požadavku: rozhovor rozjetý nad starším obsahem po změně složky skončí chybou `invalid_state`.
   Edice AI v PICO si jinou složku serveru stáhne (viz níže), takže AI zůstane dostupná.
3. Claude dostává fiktivní kontext a věty dialogu. Server ověří délku, témata, citace z aktuálního
   tahu a shodu požadovaných údajů s kartou. Určí konec po povinných bodech nebo po 12 tazích.
4. Do zařízení se vrátí replika, překlad, výsledek a stav úkolu. Jenny (Dioco) namluví repliku po větách
   na pozadí. Postava ji přehraje se stejnou hlasitostí jako scénářové klipy. Hlas mužských postav je
   posunutý o faktor 0,86 při zachování tempa. Při selhání syntézy zůstává text a stav „Hlas nedostupný“.
5. Uložená hra drží posledních 50 AI výsledků s datem, verzí, skóre, tématy a identifikátory splněných
   bodů. Cituje a ukazuje přepis jen v aktuálním souhrnu v paměti. Karta **Tvoje výsledky** v hlavním menu
   uvádí jejich počet zvlášť od scénářových rozhovorů.

Mikrofonní data zůstávají v paměti zařízení. Školní server ve výchozím nastavení drží
text pouze během požadavku. V SQLite jsou pověření a provozní čítače, v logu čas, třída, náhodné
ID zařízení, scénář, počty tokenů, odhad ceny, délka a výsledek. Do Claude se neposílá kód třídy,
token, identifikátor zařízení ani profil hráče. Klient a server zachytávají běžné kontaktní údaje,
náhodně sdělené osobní údaje ve volné řeči však automatika nedokáže rozpoznat spolehlivě.
Žáci mají používat jen fiktivní údaje z karty. Škola rozhoduje o souhlasu, pravidlech pro nezletilé
a podmínkách zpracování a retence u dodavatele. V nastavení učitele lze režim vypnout.
Změna ukládání textů nebo posílání osobních údajů patří do Z5.

## Obsah učitele ze serveru do brýlí

Rozhodnutí uživatele z 8. 12. 2026 (zadání v plné hře): stahuje jen edice AI v PICO
(hra čte složku v `user://`), obsah serveru má přednost, stahuje se při výběru rozhovoru a po uložení Nastavení
učitele s tokenem třídy z `/v1/session`. Hra pro Windows rozdíl jen ohlásí, učitel upravuje složku vedle EXE.

- Server: `GET /v1/content` vrací `content_version`, `content_sha256` a `files` (`path`, `text`, u souboru mimo
  UTF-8 `error` a text jako latin-1) ze stejného čtení jako otisk v health. Bez složky je seznam prázdný.
  Gzip podle `Accept-Encoding`, skutečná složka 118 kB po síti, 406 kB JSON.
- Klient (`AiConversationClient.fetch_content()`, jediný síťový skript): limit 2 MiB (Godot měří
  `body_size_limit` po rozbalení gzip), 30 s, nejvýš 400 souborů, cesty jen `teorie/temata.txt`
  a `<prostředí>/<soubor>.txt`, otisk přijatých textů musí být `content_sha256`. Health po stažení se volá znovu.
- Hra (`scripts/english/conversation/ai/ContentSync.gd`, jen v edici AI): po health se stejnou verzí a jiným
  otiskem stáhne obsah, zapíše ho do `user://obsah/.nove`, přečte zpět čtečkou hry, porovná otisk a vymění
  složku přes `.stare` (při chybě zůstane dosavadní). Během rozhovoru se stažený obsah podrží a vymění se při
  dalším výběru. Značka `.zdroj.json` (`source: server`, otisk, čas; čtečky soubory v kořeni ignorují, skript
  s kabelem ji nekopíruje) dává stránce Obsah učitele původ „Ze školního serveru (staženo …)“, jinak „Ze složky
  nahrané kabelem“. Server s vestavěným obsahem smaže jen složku se značkou serveru. Po výměně se znovu
  připraví hlas za běhu. Save ani výsledky se nemění.
- Testy: pytest (`test_content_download_*`), `tests/ai_conversation_client.gd` a `tests/ai_content_sync.gd`
  (běžící rozhovor, save beze změny, výsledky smazaného rozhovoru, chyby nechají složku, kabel při vestavěném
  obsahu zůstane, Windows jen hlášení, Nastavení učitele, export filtry). V brýlích `AiLocalAudit.gd` se
  zadáním `content` {`id`, `original`, `npc`, `second`}: stažení po uložení nastavení, hlas za běhu, změna na
  serveru za běhu rozhovoru, server s vestavěným obsahem; hostitel odpovídá souborem `user://academy_audit_<krok>`.

## Místní server a učitelské nastavení

Server potřebuje Python 3.11+. [Instalace do místního virtuálního prostředí, kód třídy a
spuštění na localhostu](../server/ai_conversation/README.md). Výchozí režim `fake` dovoluje
procházet UI a ověřit připojení bez placeného volání.

1. Spusť Windows AI balíček se souvisejícími DLL. Pro lokální zkoušku použij argumenty za dvojitou
   pomlčkou `-- --ai-local`.
2. V učebně 04 otevři tabuli prostředí a dole **Nastavení učitele**. Při prvním nastavení vytvoř PIN
   o 6–12 číslicích a zadej token učitele. Při přepínání tříd otevři **Odemknout** a použij PIN zařízení.
3. Zadej základní HTTPS adresu a kód třídy, zapni režim a zvol **Ověřit spojení → Uložit**.
   Místní vývoj může použít `http://127.0.0.1:8765`. Token učitele umožňuje zobrazit **Denní spotřebu**.
4. Nastavení a solené otisky PINu jsou v místním `user://conversation_ai.cfg`. Token učitele
   se nezapisuje. Pro vypnutí v nastavení odškrtni nabídku režimu a ulož.

HTTPS je povinné mimo explicitní loopback zkoušku. Školní server se nenasadil (Z4).
Přepnutí na Claude vyžaduje schválení, `ACADEMY_AI_PROVIDER=claude` a klíč v serverovém prostředí
`ANTHROPIC_API_KEY` (Z3). Klíč patří do nastavení tajemství serveru.

## Cena a hodnocení modelu

Při cenách Opus 5.5 4 USD za milion vstupních tokenů a 20 USD za milion výstupních tokenů
(5 USD za milion zapsaných a 0,20 USD za milion přečtených tokenů pětiminutové cache) a plánovacím
kurzu 22 Kč/USD vychází osm tahů a souhrn na **1,84 Kč**, dvanáct tahů a souhrn na **2,55 Kč**.
Odhad předpokládá cca 1 100 tokenů stabilní části, její opakované čtení z cache, 650 proměnlivých
tokenů u běžného opakovaného tahu a zhruba 220–400 výstupních tokenů. Delší průchody bez cache
v modelovém odhadu vycházejí na 3,72 Kč a 5,38 Kč. Při 30 žácích a dvou osmikolových rozhovorech
za hodinu je odhad **110 Kč za třídu** (223 Kč ve scénáři bez cache s delšími odpověďmi).
Ceník a kurz jsou v `server/ai_conversation/pricing.json`. Denní limit je standardně 300 Kč na třídu
a rychlostní limit 30 tahů na zařízení za minutu.
[Oficiální ceník Claude Opus 5.5](https://platform.claude.com/docs/en/models/opus-5-5/whats-new-opus-5-5#pricing).

`python -m server.ai_conversation.eval_live` vypíše odhad bez sítě. Připraveno je 72 průchodů
(18 rozhovorů, vždy kompletní, částečný, s chybným údajem a průchod s různými typy odpovědí).
Odhad celého vyhodnocení je zhruba **64–108 Kč** při nejvýš 261 požadavcích včetně souhrnů.
Skutečná cena, živé trefování cílů, role postavy a latence modelu zatím změřené nejsou. Pro živý běh
je po Z3 nutný také výslovný přepínač `--live`.

## Vývojová sestavení

Godot 4.7.2. `python tools/build_ai_speech.py` připraví závislosti s ověřeným SHA256 z oficiálních
zdrojů do ignorované složky `ai_runtime/`. Kvantizace hlasu používá Python s `onnx==1.20.1` a
`onnxruntime==1.30.0`. Nativní sestavení potřebuje CMake 3.22+, Ninja a pro PICO Android
NDK 29.0.14206865. Pro Windows používá stažený přenosný LLVM-MinGW, pro PICO NDK. Cesty lze zadat
pomocí `--cmake`, `--ninja` a `--sdk`. Doprovodné licence jsou v `data/english/SPEECH_LICENSE.txt`
a `data/english/AUDIO_LICENSE.txt`.

`python tools/build_ai_exports.py --godot <konzolový Godot> --comparison` vytvoří vývojové APK
a Windows sestavení do `test-output/ai-exports/`. Pro PICO potřebuje nastavenou existující Gradle
šablonu, Android SDK a JDK 17. AI APK má vlastní ID `cz.academy.anglictina.ai` a dvě oprávnění
INTERNET a RECORD_AUDIO. Windows AI EXE potřebuje DLL ve stejné složce. Běžná edice je offline
a je bez řečových knihoven a modelů. Běžné APK je bez INTERNET a RECORD_AUDIO.

## Ověření rozpoznávání a postup pro učitele

Plná umělá sada má 288 nahrávek ve všech třech prostředích na obou úrovních. Zdroj tvoří správné
i chybné odpovědi, část z `eval_extra.txt`. Každá z 36 vět je ve dvou rychlostech, dvou výškách hlasu
a čistě i s šumem. Pro reprodukci použij `python tools/build_speech_eval.py` (Piper a ffmpeg), potom
`tests/ai_native_speech_eval.gd` s připravenou GDExtension a `python tools/measure_speech_eval.py native`. Výsledky jsou v `test-output/speech-eval/`.
Nahrávky nejsou v balíčcích.

Whisper tiny.en z integrace v Godotu měl WER **8,62 %** a shodu údajů **199 z 256 vět (77,73 %)**.
Splnil cíl WER do 12 %. Cíl 95 % pro jména, časy, čísla a další klíčové údaje zůstává otevřený.
Převod 3–8s vět na PC měl medián **406 ms**, p90 **416 ms**. Při izolované zkoušce Godotu se modely
načetly za **2,15 s**, Piper vygeneroval první krátkou větu za **228 ms**. Záměny a přepis jmen
hledej v místním reportu. Pro další zlepšení změř kontextovou normalizaci zápisu časů a homofonů ve
vyjádřeních typu *table for four* a porovnej silnější model pod rozpočtem Z1. Oprava přepisu je
k dispozici před každým odesláním.

Pro český přízvuk si učitel připraví 20–40 anglických vět z různých situací. Zastoupí obě úrovně,
fiktivní příjmení, časy, počty, názvy jídel i chybné údaje z varianty. Žáci nebo dospělí dobrovolníci
mohou věty se souhlasem školy přečíst v klidu i s běžným hlukem. U každé nahrávky stačí anonymní
číslo, referenční text, ID tahu, varianta a režim hluku. Pro porovnání použij lokální PCM WAV mono
16 kHz a měření WER i údaje. Nahrávky uchovej jen ve schválené místní testovací složce a při
předání výsledků sdílej agregované hodnoty.

V plné hře se AI APK nainstalovalo a spustilo na PICO 4 Ultra. Zbývá měření mikrofonu, syntézy a času snímků
ve skutečném rozhovoru se školním serverem.

## Ověření

Podrobné měření rozpoznávání, latence, snímků a velikosti balíčků proběhlo v plné hře (2.4.0–2.4.10) a je
v její historii. Pro tuto hru platí ověření ze sestavení 1.0.0: Test-All, exportní zkoušky EXE a APK
(`EXPORT_SMOKE ai_feature=true ai_runtime=true`, zkouška řeči `--ai-speech-smoke`) a testy serveru
`tools/test_school_ai.py` s falešným poskytovatelem. Výsledky jsou v [DISTRIBUTION.md](DISTRIBUTION.md)
a v `test-output/ai-exports/verification.json`.
