# Zvuky hry

Hra má 15 krátkých zvuků z `tools/build_service_audio.py` (soupis `data/service_audio.json`), hlasy replik
z Piperu (`tools/build_conversation_audio.py`) a hudbu menu z `tools/build_menu_ambience.py`
(`data/ambient_audio.json`). Zvuky ostatních učeben plné SPŠSOL Academy jsou odstraněné.

## Zpětná vazba po akci

| Klíč | Kdy zazní | Sběrnice | Špička zdrojového WAV |
|---|---|---|---:|
| `ok` | Správná odpověď v režimu Učím se. | Effects | −13 dBFS |
| `retry` | Chybná vyhodnocená odpověď v režimu Učím se. | Effects | −19 dBFS |
| `submitted` | Odevzdání odpovědi ve Zkoušce a přijatý tah volného rozhovoru s AI. | Effects | −19 dBFS |
| `task_done` | Rezerva v katalogu (učebna ho zatím nepublikuje; pro něj je i vibrace 42 ms). | Effects | −12 dBFS |
| `finished` | Přechod na souhrn rozhovoru v Učím se a konec volného rozhovoru s AI. Nezávisí na skóre. | Effects | −11 dBFS |
| `vr_hover` | Ovladač míří alespoň 80 ms na nový ovládací prvek VR panelu. | Effects | −31 dBFS |
| `vr_key` | Přijatý stisk klávesy na herní VR klávesnici. | Effects | −26 dBFS |

Na PC i ve VR model publikuje stejnou událost a společný `FeedbackAudio.gd` přehraje jeden neprostorový hlas
na −6 dB před nastavením hlasitosti. Při souběhu v jednom snímku platí pořadí `finished`, `task_done`, odpovědi
a odevzdání, `vr_key`, `vr_hover`. Každý klip má krátkou prodlevu. Ztráta fokusu a pauza zvuk zastaví a zahodí
čekající události. Další automatická replika se spustí po odezvě výsledku.

Posuvník **Efekty** ovládá výsledné efekty, **Zvuky odpovědí (správně / zkus znovu)** ovládá `ok` a `retry`.
Obě volby jsou v **Nastavení → Zvuk** i na VR monitoru. **Komfort VR → Vibrace ovladačů** (výchozí zapnuto):
najetí 12 ms, stisk klávesy 18 ms, vždy na ovladači, kterým hráč akci provedl.

## Kroky podle podlahy

| Klíč | Povrch | Špička zdrojového WAV |
|---|---|---:|
| `step_hard` | Dlažba letiště. | −13 dBFS |
| `step_vinyl` | Linoleum předsíně. | −15 dBFS |
| `step_carpet` | Koberec předsíně a hotelu. | −19 dBFS |
| `step_wood` | Hotelové a restaurační parkety. | −14 dBFS |
| `step` | Krok mimo známou podlahu. | −12 dB na PC / −17 dB ve VR |

`FootstepSurfaces.gd` vybírá klip z polohy hráče a aktuálního prostředí. Jeden krok připadá přibližně na 0,8 m
chůze. Kroky používají prostorový přehrávač ze sběrnice `Effects`, základ −12 dB na PC a −17 dB ve VR, výška
i hlasitost kolísají o ±4 %. Ve VR se počítá dráha joysticku, teleport ruší rozehraný krok. Replika i nahrávání
začnou ihned, probíhající krok se zastaví a během řeči se kroky nepřehrávají.

## Ruch prostředí

| Klíč | Událost | Sběrnice | Úroveň přehrávače |
|---|---|---|---:|
| `station_bell` | Krátké cinknutí na hotelové recepci. | Environment | −19 dB |
| `station_tray` | Posunutí vaničky u bezpečnostní kontroly. | Environment | −19 dB |
| `station_crockery` | Odložení nádobí u restauračního stolu. | Environment | −19 dB |

Předsíň je bez zvukového podkladu. Ve vybraných scénách může po klidném intervalu zaznít jeden krátký ruch
(`RoomTone.gd`). Příprava nebo začátek řeči, mikrofon, změna stanoviště, odchod, pauza a ztráta fokusu přehrávač
synchronně zastaví a zruší čekající ruch. Při řeči postavy se sběrnice `Environment` a `Effects` ztlumí na 25 %.

## Přegenerování a ověření

Zvuky jsou původní syntéza CC0, každý klip má vlastní semínko. Generátor zapisuje 16bitové mono WAVy při 16 kHz
a manifest s SHA-256; `--check` ověří shodu bez zápisu.

```powershell
python -X utf8 tools/build_service_audio.py
python -X utf8 tools/build_service_audio.py --check
```

Po změně WAVů proveď import v Godotu. `feedback_audio`, `footsteps` a `service_audio` jsou v Test-All,
`package_content` ověřuje skutečný export.

## Pravidla pro další zvuky

1. Zvuk doplňuje viditelný výsledek. Hra musí zůstat hratelná bez zvuku.
2. Model hlásí výsledek až po přijetí akce. Neplatná revize a opakovaná událost jsou tiché.
3. Ve Zkoušce má každé odevzdání stejný neutrální zvuk. Hodnocení patří do souhrnu.
4. Chybový zvuk je měkký a nejméně o 3 dB tišší než úspěch.
5. Hlas postavy má přednost. Hudba hraje jen v menu.
6. Nová aktiva načítej při použití a vyčísluj jejich velikost v APK. Testy používají vlastní save a konfiguraci.
