# Školní AI server pro SPŠSOL Academy – Angličtina {verze}

Jeden počítač hostí službu pro celou třídu. V tomto postupu běží server na učitelském Windows PC a žáci se k němu připojují z PICO přes školní Wi‑Fi. Pokud server už provozuje školní IT, použijte jeho adresu a údaje třídy a přejděte ke kontrole spojení.

## 1. Připravte si údaje a soubory

- Stáhněte `SPSSOL-Academy-Anglictina-{verze}-AI-server.zip` a `SPSSOL-Academy-Anglictina-{verze}-AI-PICO4.apk`. Oba balíčky používají katalog {obsah}. Ve Windows porovnejte výsledek `Get-FileHash -Algorithm SHA256 -LiteralPath 'C:/Staženo/cesta-k-balíčku'` s řádkem daného souboru v `SHA256SUMS.txt`. [GitHub Release v{verze}](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/releases/tag/v{verze})
- Požádejte školní IT o stálou vnitřní IPv4 učitelského PC, školní DNS jméno, základní HTTPS adresu a soubory `fullchain.pem` a `privkey.pem` pro stejné jméno. PICO musí důvěřovat celému řetězci certifikátu. IT povolí TCP 443 z učitelské a studentské sítě k hostiteli a odchozí HTTPS z hostitele k `api.anthropic.com`.
- Pro živou výuku potřebujete školní klíč Claude API, aktivní účtování a povolený model z `server/ai_conversation/pricing.json`. Klíč zadá pověřený pracovník přímo na hostiteli. Kód třídy a token učitele jsou dva různé údaje.

## 2. Na učitelském Windows PC

### Připravte server a třídu

Nainstalujte Python 3.11 nebo novější. Rozbalte SERVER ZIP do `C:/ProgramData/SPSSOL-AI/app-anglictina-{verze}` tak, aby přímo v této složce byly `server`, `data`, `tools` a `obsah`. Složka `obsah/04-konverzace` jsou rozhovory učebny. Když je učitel upraví, zkopírujte jeho složku přes ni (stejná patří do hry i do brýlí). Server ji do 5 s načte sám a `/v1/health` pak vrací `content_sha256` stejný jako řádek „Otisk obsahu“ skriptu `Nahrát do brýlí PICO.bat`. Edice AI {verze} v brýlích PICO si složku ze serveru stáhne přes Wi‑Fi sama (`GET /v1/content` s tokenem třídy, při výběru rozhovoru v předsíni a po uložení **Nastavení učitele**). Běžící rozhovor se nezmění, nová verze platí od dalšího výběru. Kabel a skript jsou potřeba jen pro běžnou edici bez AI. Soubory od IT uložte do `C:/ProgramData/SPSSOL-AI/https`. Účet, který spouští službu, potřebuje číst balíček a certifikáty a zapisovat do složky `state`. [Python pro Windows](https://www.python.org/downloads/windows/)

```powershell
$academyRoot = 'C:/ProgramData/SPSSOL-AI'
$academyState = Join-Path $academyRoot 'state'
Set-Location -LiteralPath (Join-Path $academyRoot 'app-anglictina-{verze}/server') -ErrorAction Stop
New-Item -ItemType Directory -Force -Path $academyState | Out-Null
$env:ACADEMY_AI_DB = Join-Path $academyState 'academy.sqlite3'
$env:ACADEMY_AI_CATALOGUE = (Resolve-Path '../data/english/conversations.json' -ErrorAction Stop).Path
python --version
python -m venv ai_conversation/.venv
if ($LASTEXITCODE -ne 0) { throw 'Virtuální prostředí Pythonu se nevytvořilo.' }
$academyPython = (Resolve-Path './ai_conversation/.venv/Scripts/python.exe').Path
& $academyPython -m pip install -r ai_conversation/requirements.txt
if ($LASTEXITCODE -ne 0) { throw 'Instalace závislostí selhala.' }
```

Pro novou třídu spusťte v témže okně následující příkaz. Příklad `3.B` a částku `300` upravte podle své třídy a jejího schváleného denního limitu v Kč. Příkaz vytvoří nový pár při každém spuštění. Vypíše **kód třídy** a **token učitele**. Přeneste je přímo do školního správce hesel. Při aktualizaci použijte stávající databázi a původní údaje třídy.

```powershell
& $academyPython -m ai_conversation.admin create-class --name '3.B' --daily-limit-czk 300
```

### Spusťte školní HTTPS službu

Tento blok používá přímé HTTPS na učitelském PC. Spusťte jej po prvním nastavení i při každém dalším spuštění serveru. Pro školní proxy nebo automatický start použijte rozšířený postup pro správce. [Pokyny pro IT správce](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/blob/v{verze}/docs/SKOLNI_AI_SPRAVCE.md)

```powershell
$academyRoot = 'C:/ProgramData/SPSSOL-AI'
Set-Location -LiteralPath (Join-Path $academyRoot 'app-anglictina-{verze}/server') -ErrorAction Stop
$academyPython = (Resolve-Path './ai_conversation/.venv/Scripts/python.exe' -ErrorAction Stop).Path
$env:ACADEMY_AI_DB = Join-Path $academyRoot 'state/academy.sqlite3'
$env:ACADEMY_AI_CATALOGUE = (Resolve-Path '../data/english/conversations.json' -ErrorAction Stop).Path
$academyBindIp = Read-Host 'Vnitřní IPv4 tohoto PC od školního IT'
$academyCert = (Resolve-Path (Join-Path $academyRoot 'https/fullchain.pem') -ErrorAction Stop).Path
$academyKey = (Resolve-Path (Join-Path $academyRoot 'https/privkey.pem') -ErrorAction Stop).Path
$academyClaude = Read-Host 'Školní klíč Claude API' -AsSecureString
if ($academyClaude.Length -eq 0) { throw 'Zadejte klíč Claude API.' }
$env:ANTHROPIC_API_KEY = [Net.NetworkCredential]::new('', $academyClaude).Password
Remove-Variable academyClaude
$env:ACADEMY_AI_PROVIDER = 'claude'
Remove-Item Env:ACADEMY_AI_DEBUG_TEXT -ErrorAction SilentlyContinue
$academyUvicorn = @(
    '-m', 'uvicorn', 'ai_conversation.api:create_app', '--factory',
    '--host', $academyBindIp, '--port', '443', '--no-proxy-headers', '--no-access-log',
    '--ssl-certfile', $academyCert, '--ssl-keyfile', $academyKey
)
try {
    & $academyPython @academyUvicorn
    if ($LASTEXITCODE -ne 0) { throw 'Školní služba se ukončila s chybou.' }
} finally {
    Remove-Item Env:ANTHROPIC_API_KEY -ErrorAction SilentlyContinue
}
```

Během hodiny ponechte PowerShell otevřený a počítač vzhůru. `Ctrl+C` nebo odhlášení ukončí ručně spuštěnou službu. Na trvalý provoz může IT nastavit automatický start pod účtem služby. Pro neplacenou zkoušku použijte v oddělené databázi poskytovatele `fake`. PICO používá důvěryhodné HTTPS i při této zkoušce. [Izolovaná zkouška na PC](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/blob/v{verze}/server/ai_conversation/README.md)

### Zkontrolujte spojení

V druhém PowerShellu použijte skutečnou základní HTTPS adresu od IT.

```powershell
$academyUrl = (Read-Host 'Základní HTTPS adresa školní služby').TrimEnd('/')
Invoke-RestMethod -Uri "$academyUrl/v1/health"
```

Úspěšná odpověď má `ok: true`, `protocol: 1`, `content_version: 5` a pro živou výuku `provider: claude`. První schválený pokus ve hře s fiktivní větou ověří také skutečnou odezvu Claude a účtování. Pokud už server provozuje IT, pro kontrolu i následné nastavení PICO použijte jeho adresu.

## 3. Připravte studentské PICO

### Nainstalujte AI edici, pokud je potřeba

Tento krok provádí správce nebo pověřený učitel. Na PC rozbalte Android SDK Platform‑Tools. Na PICO zapněte ladění USB, připojte datový kabel a potvrďte počítač v headsetu. V PowerShellu použijte skutečnou cestu k ADB a k ověřenému APK. [Platform‑Tools](https://developer.android.com/tools/releases/platform-tools) · [Návod k USB na PICO](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/blob/v{verze}/NAVOD_PICO4.md)

```powershell
$academyAdb = 'C:/Android/platform-tools/adb.exe'
& $academyAdb devices -l
$academySerial = Read-Host 'Sériové číslo správného headsetu ve stavu device'
$academyPackage = 'cz.academy.anglictina.ai'
& $academyAdb -s $academySerial shell pm path $academyPackage
```

Při aktualizaci použitého headsetu nejdřív ukončete hru a zazálohujte `academy_save.json` i případný `academy_save.json.last-good.bak`. Pro zálohu musí být na PC dostupný příkaz `python` z Pythonu 3.11 nebo novějšího. Záloha uloží původní bajty a vypíše jejich SHA‑256. Pokud `pm path` nevrátí cestu a jde o první instalaci AI edice, přejděte rovnou k příkazu `install -r`.

```powershell
$academyFiles = @(& $academyAdb -s $academySerial shell run-as $academyPackage ls files)
if ($LASTEXITCODE -ne 0 -or 'academy_save.json' -notin $academyFiles) {
    throw 'Očekávané uložení nebylo nalezeno. Ověřte headset a edici.'
}
$academyBackup = Join-Path $env:LOCALAPPDATA ('SPSSOL-PICO-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $academyBackup -ErrorAction Stop | Out-Null
foreach ($academyName in @('academy_save.json', 'academy_save.json.last-good.bak')) {
    if ($academyName -notin $academyFiles) { continue }
    $academyTarget = Join-Path $academyBackup $academyName
    @'
from pathlib import Path
import json
import subprocess
import sys

adb, serial, package, name, destination = sys.argv[1:]
data = subprocess.check_output([adb, '-s', serial, 'exec-out', 'run-as', package, 'cat', f'files/{name}'])
if not isinstance(json.loads(data), dict):
    raise ValueError('Invalid save format')
Path(destination).write_bytes(data)
'@ | python - $academyAdb $academySerial $academyPackage $academyName $academyTarget
    if ($LASTEXITCODE -ne 0) { throw 'Záloha postupu selhala.' }
    Get-FileHash -Algorithm SHA256 -LiteralPath $academyTarget
}
```

```powershell
$academyApk = 'C:/Staženo/SPSSOL-Academy-Anglictina-{verze}-AI-PICO4.apk'
& $academyAdb -s $academySerial install -r $academyApk
```

Po `Success` spusťte **SPŠSOL Academy – Angličtina AI** z knihovny PICO. Při chybě podpisu zastavte instalaci a ověřte správnou edici. Postup na headsetu zachová aktualizace přes `install -r`. Odinstalace místní postup smaže.

### Nastavení provede učitel

1. Připojte PICO ke školní Wi‑Fi. V prohlížeči PICO otevřete školní adresu s koncovkou `/v1/health` a ověřte stejnou odpověď jako na PC. Při upozornění na certifikát požádejte školní IT o opravu jména, platnosti nebo řetězce důvěry.
2. Ve hře otevřete **Konverzace v angličtině → Hotel, Letiště nebo Restaurace → Nastavení učitele** dole v nabídce. Na novém zařízení zadejte 6–12 číslic do pole **Nový PIN učitele**. Na připraveném zařízení použijte existující PIN a **Odemknout**.
3. Zapněte **Nabízet Volný rozhovor s AI**. Do pole **Adresa školního serveru (HTTPS)** vložte základní adresu bez `/v1/health` a vyplňte **Kód třídy**. K prvnímu uložení vyplňte také **Token učitele pro statistiky** vydaný pro stejnou třídu.
4. Zvolte **Ověřit spojení**. Po hlášce **Server i kód třídy odpovídají.** zvolte **Uložit** a vyčkejte na **Uloženo.** Pro další třídu zopakujte ověření a uložení s jejím kódem. K volbě **Denní spotřeba** učitel zadává token příslušné třídy.

### Co dělá student

1. V předsíni učebny vyberte tabuli prostředí, scénář a režim **Učím se** nebo **Zkouška**. V části **Odpovědi** zvolte **Volný rozhovor s AI → Začít rozhovor**. Po přečtení informace o zpracování dat potvrďte **Rozumím, začít**.
2. Namiřte na **Mluvit · podrž a mluv** a podržte spoušť ovladače. Při první výzvě povolte mikrofon a podržení zopakujte. Po puštění zkontrolujte přepis, případně použijte **Upravit přepis** nebo **Nahrát znovu**, a zvolte **Odeslat**. Můžete také použít **Napsat odpověď**.
3. Pracujte s fiktivními údaji z karty cestovatele. Přepis vzniká přímo v PICO a server dostane potvrzený text. Rozhovor má nejvýše 12 přijatých tahů. Po splnění povinných cílů se zobrazí souhrn. Při výpadku lze zvolit **Pokračovat se třemi možnostmi**.

## 4. Když se nastavení nedaří

- **Health funguje na PC a PICO se nepřipojí.** Ověřte školní Wi‑Fi. IT zkontroluje DNS, směrování, TCP 443 a důvěru certifikátu přímo z PICO.
- **Hra hlásí chybnou verzi nebo kód.** Použijte katalog {obsah} a dvojici HTTPS adresa a kód třídy od stejného serveru. Znovu zvolte **Ověřit spojení → Uložit**.
- **Health funguje a živý tah selže.** Učitel ověří **Denní spotřebu** a správce model, klíč a účtování Claude. Ve výuce lze pokračovat přes volbu **Tři možnosti** nebo **Vlastní slova**.

## Předání instalačnímu asistentovi

Předejte asistentovi tento návod, ověřené balíčky a školní HTTPS adresu. Požádejte ho, aby ověřil verze, provedl příkazy na určeném Windows PC, zkontroloval `/v1/health` a vedl učitele nastavením jednoho PICO až k prvnímu souhrnu. Výběr zařízení a potvrzení v headsetu provede učitel. Klíč Claude, vytvoření třídy a zadání PINu, kódu i tokenu provede pověřený pracovník přímo v místním okně nebo v PICO. Asistentovi stačí oznámit výsledek kontroly a případnou chybovou hlášku bez těchto hodnot.
