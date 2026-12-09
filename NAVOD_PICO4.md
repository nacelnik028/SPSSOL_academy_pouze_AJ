# SPŠSOL Academy – Angličtina v brýlích PICO 4

Hra obsahuje jen učebnu Konverzace v angličtině. Edice AI (`cz.academy.anglictina.ai`) se stahuje
z GitHub Release jako `SPSSOL-Academy-Anglictina-<verze>-AI-PICO4.apk`, běžná edice bez sítě
(`cz.academy.anglictina`) je v místní složce `releases/<verze>/bezna-edice/`. Obě mají vlastní ID,
takže se nepřepíšou s plnou hrou SPŠSOL Academy ani mezi sebou.
[GitHub Releases](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/releases)

**Aktualizuj vždy přes `adb install -r`.** Odinstalace smaže uložený postup. Ověř SHA‑256 staženého APK
podle přílohy `SHA256SUMS.txt`.

## 1. Co tě čeká po spuštění

Hra začne v **hlavním menu** (i ve VR). **Vstoupit do učebny** tě postaví do předsíně s tabulemi Hotel,
Letiště a Restaurace. Na tabuli vybereš rozhovor a režim **Učím se** nebo **Zkouška**. Z učebny se nikam
jinam nedostaneš: stěny jsou plné a teleport i chůze končí uvnitř. **Ovládání** a **Studijní materiály**
(zápisy z angličtiny) najdeš v hlavním menu i v pauze.

## 2. Zapni vývojářský režim v headsetu

1. Otevři **Nastavení / Settings**.
2. Přejdi na **Obecné / General → Informace / About**.
3. Opakovaně klikni na **Verze softwaru / Software Version**, dokud se neobjeví **Vývojář / Developer**.
4. Otevři **Developer** a zapni **USB Debug / USB debugging**.

Názvy se můžou lišit podle jazyka a verze PICO OS
([oficiální návod PICO](https://developer.picoxr.com/document/unreal/test-and-build/)).

## 3. Připoj PICO k počítači

1. Připoj headset datovým USB kabelem.
2. Nasaď si headset a potvrď **Povolit ladění USB / Allow USB debugging**
   (můžeš označit **Vždy povolit z tohoto počítače**).
3. Nabídne-li se režim USB, zvol **Přenos souborů / File Transfer**.

## 4. Otevři PowerShell ve složce s APK

V Průzkumníku otevři složku s APK, do adresního řádku napiš `powershell` a stiskni Enter.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb version
```

Nemáš-li Android SDK, stáhni **SDK Platform-Tools for Windows**
z [oficiální stránky](https://developer.android.com/tools/releases/platform-tools), rozbal ho do
`C:\Android\platform-tools` a použij `$adb = 'C:\Android\platform-tools\adb.exe'`.
Další příkazy spouštěj ve stejném okně.

## 5. Zazálohuj postup a nainstaluj hru

```powershell
& $adb devices -l
$academySerial = Read-Host 'Sériové číslo správného PICO ve stavu device'
$academyPackage = 'cz.academy.anglictina.ai'   # běžná edice: 'cz.academy.anglictina'
& $adb -s $academySerial shell pm path $academyPackage
```

Vrátí-li `pm path` cestu, hra už je nainstalovaná: ukonči ji a zazálohuj postup (uloží původní bajty souborů
a vypíše jejich SHA‑256; potřebuje Python 3.11+):

```powershell
$academyFiles = @(& $adb -s $academySerial shell run-as $academyPackage ls files)
$academyBackup = Join-Path $env:LOCALAPPDATA ('SPSSOL-Anglictina-PICO-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $academyBackup -ErrorAction Stop | Out-Null
foreach ($academyName in @('academy_save.json', 'academy_save.json.last-good.bak')) {
    if ($academyName -notin $academyFiles) { continue }
    $academyTarget = Join-Path $academyBackup $academyName
    @'
from pathlib import Path
import subprocess, sys
adb, serial, package, name, destination = sys.argv[1:]
Path(destination).write_bytes(subprocess.check_output([adb, '-s', serial, 'exec-out', 'run-as', package, 'cat', f'files/{name}']))
'@ | python - $adb $academySerial $academyPackage $academyName $academyTarget
    Get-FileHash -Algorithm SHA256 -LiteralPath $academyTarget
}
```

Potom nainstaluj APK (u běžné edice vynech `-AI`):

```powershell
& $adb -s $academySerial install -r '.\SPSSOL-Academy-Anglictina-1.0.0-AI-PICO4.apk'
```

Počkej na **`Success`**. Při `INSTALL_FAILED_UPDATE_INCOMPATIBLE` nesouhlasí podpis: instalaci zastav
a hru **neodinstalovávej**.

## 6. Spusť hru

V knihovně aplikací najdi **SPŠSOL Academy – Angličtina** nebo **SPŠSOL Academy – Angličtina AI**
(případně v sekci neznámých aplikací). Z PowerShellu:

```powershell
& $adb -s $academySerial shell am start -n "$academyPackage/com.godot.game.GodotAppLauncher"
```

APK spouští VR přímo. Pro hraní už počítač ani kabel nepotřebuješ.

## 7. Ovládání

| Ovládání | Co dělá |
|---|---|
| Levý joystick | Chůze (kam se díváš) |
| Klik levého joysticku: drž, zamiř na podlahu, uvolni | Teleport (jen v učebně) |
| Pravý joystick do strany | Otáčení po krocích nebo plynule |
| Spoušť (trigger) | Výběr tabule, karty s odpovědí a tlačítek panelu |
| Spoušť podržet a táhnout po panelu | Posun seznamu (tlačítko se přitom nestiskne) |
| Spoušť držet na kartě **Mluvit** | Mluvení v AI rozhovoru |
| A / X | Zadání, přemístění panelu před pohled |
| B / Y | Pauza a zpět |

V pauze je **Komfort VR**: chůze nebo jen teleport, směr chůze, ruka pro chůzi, otáčení, tunelové
ztmavení, výška postavy, rychlost chůze, 72/90 Hz, hraní vsedě a velikost a vzdálenost panelu.
Do textových polí se píše herní klávesnicí ve spodní části panelu („ěšč“ přepne diakritiku).

## 8. Volný rozhovor s AI

Potřebuje edici AI a školní HTTPS server. Učitel v předsíni otevře tabuli, dole **Nastavení učitele →
Odemknout**, zadá PIN, adresu serveru a kód třídy a zvolí **Ověřit spojení → Uložit**. Žák v rozhovoru
podrží spoušť na kartě **Mluvit**; při prvním stisku povolí mikrofon. Přepis jde opravit klávesnicí, nahrát
znovu nebo odeslat. Řeč se rozpoznává v brýlích a nikam se neposílá. Edice AI si upravený obsah učitele stáhne
ze serveru přes Wi‑Fi při výběru rozhovoru.
[Checklist učitele](docs/SKOLNI_AI_UCITEL.md) · [Nastavení serveru](docs/SKOLNI_AI_SPRAVCE.md)

## 9. Obsah učitele bez hry pro Windows

APK složku obsahu nemá. Učitel rozbalí balíček `SPSSOL-Academy-Anglictina-<verze>-obsah-ucitele.zip`, upraví
rozhovory v `Editor obsahu.html` a s připojenými brýlemi spustí `Nahrát do brýlí PICO.bat`. Skript obsah
zkontroluje a nahraje do obou edic. V brýlích pak v předsíni stiskne **Obsah učitele → Načíst obsah znovu**.

## Když se něco nedaří

| Problém | Co udělat |
|---|---|
| `unauthorized` | Nasaď headset, potvrď ladění USB a zopakuj `& $adb devices -l`. |
| Žádné zařízení | Zkontroluj USB debugging, jiný port a datový kabel (nabíjecí nestačí). |
| `offline` | Odpoj a znovu připoj USB, probuď headset. |
| `more than one device/emulator` | Použij `-s $academySerial` jako v příkladech. |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Jiný podpis. Neodinstalovávej, ověř edici a zdroj APK. |
| Hru nevidíš v knihovně | Spusť ji příkazem z kroku 6. |
| Černý obraz nebo nefunguje sledování | Poznamenej verzi PICO OS a popis, je potřeba ověřit na konkrétním headsetu. |
