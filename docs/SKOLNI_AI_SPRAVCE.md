# SPŠSOL Academy – Angličtina · volný rozhovor s AI · postup pro IT správce

## 1. Vyberte společný hostitel a shodné balíčky

**Správce** vybere školní server nebo vyhrazený Windows počítač, který zůstane vzhůru během všech hodin. Učitelská PC i žákovské headsety jsou klienti na školní síti. Použijete-li jedno učitelské PC jako hostitele, služba je dostupná pouze při jeho běhu. USB kabel slouží k instalaci a záloze PICO. Pro rozhovory stačí Wi‑Fi.

- **Vydání 1.0.0, katalog 5.** Použijte `SPSSOL-Academy-Anglictina-1.0.0-AI-PICO4.apk`, volitelný `SPSSOL-Academy-Anglictina-1.0.0-AI-Windows-x64.zip` a `SPSSOL-Academy-Anglictina-1.0.0-AI-server.zip`. Běžné balíčky mají scénářové rozhovory. [Vydání a kontrolní součty](https://github.com/nacelnik028/SPSSOL_academy_pouze_AJ/releases/tag/v1.0.0)
- Server je stejný jako u plné hry SPŠSOL Academy 2.4.10 (katalog 5). Jeden školní server tak může obsluhovat obě hry, pokud mají stejnou složku obsahu učebny.
- Správce může učiteli předat odkaz na Release, nebo přenést návod, shodné balíčky a jejich SHA‑256 do schváleného školního úložiště. Zdroj serveru potřebuje jeho správce. Žák dostane připravené PICO. Pro ověření staženého souboru použijte `Get-FileHash -Algorithm SHA256 -LiteralPath 'C:/Staženo/název-balíčku.zip'` a porovnejte s odpovídajícím řádkem `SHA256SUMS.txt`.

**Hotovo, když** máte ke konkrétní verzi všechny potřebné soubory a souhlasí kontrolní součty.

## 2. Připravte dostupnost z Wi‑Fi a HTTPS

**Správce sítě** rezervuje IPv4 hostitele v DHCP, zvolí jméno ve veřejně registrované školní doméně a vytvoří interní DNS záznam pro headsety i klientská PC. Například `ai.vase-skola.cz` může ve školní síti ukazovat na `10.42.0.15`. Jméno, IP a rozsah Wi‑Fi v tomto návodu jsou příklady. Povolte TCP 443 z žákovské Wi‑Fi i příslušné sítě učitelů k cíli. Na hostiteli povolte odchozí HTTPS k `api.anthropic.com`. Ověřte, že izolace klientů Wi‑Fi směrování k hostiteli neblokuje.

Pověřený učitel může použít tuto zprávu pro správce sítě.

> Prosím o společnou HTTPS adresu pro školní AI server SPŠSOL Academy. Potřebujeme rezervovanou vnitřní IPv4 hostitele a školní DNS jméno dostupné z Wi‑Fi pro PICO i z učitelské sítě. Prosím povolte TCP 443 z těchto sítí k hostiteli nebo školní proxy a odchozí HTTPS z hostitele k api.anthropic.com. Připravte certifikát pro zvolené jméno, jehož řetězci důvěřuje PICO, a určete, kdo jej obnovuje. Prosím pošlete základní HTTPS adresu a vnitřní IPv4 hostitele.

### Varianta A · přímé HTTPS v Uvicornu

1. **Správce DNS** vytvoří certifikát s přesným DNS jménem služby v SAN. Následující příklad používá Certbot na správcovském Linuxu a přístup k veřejné DNS zóně školy.

   ```sh
   academy_fqdn=ai.vase-skola.cz
   sudo certbot certonly --manual --preferred-challenges dns --cert-name "$academy_fqdn" -d "$academy_fqdn"
   ```

   Záznam TXT pojmenovaný `_acme-challenge.ai.vase-skola.cz` má hodnotu, kterou vypíše Certbot. Před potvrzením zkontrolujte, že hodnotu vrací veřejný autoritativní DNS server. DNS‑01 ověří správu zóny a umožní ponechat port 443 dostupný pouze ze školní sítě. Pro automatickou obnovu použijte plugin DNS svého poskytovatele s oprávněním jen k zóně výzvy. [DNS‑01 od Let's Encrypt](https://letsencrypt.org/docs/challenge-types/#dns-01-challenge) · [Certbot a obnova](https://eff-certbot.readthedocs.io/en/stable/using.html#renewing-certificates)

2. **Správce serveru** bezpečně přenese `/etc/letsencrypt/live/<skutečné-jméno>/fullchain.pem` a `privkey.pem` na hostitele. V příkladu jsou cesty `C:/ProgramData/SPSSOL-AI/https/fullchain.pem` a `C:/ProgramData/SPSSOL-AI/https/privkey.pem`. První soubor obsahuje serverový a mezilehlé certifikáty ve formátu PEM. Druhý obsahuje odpovídající soukromý klíč ve formátu PEM, který Uvicorn načte bez výzvy a k němuž má přístup jen správce a účet služby. Certifikát i klíč dostanete od školy. [Nastavení HTTPS v Uvicornu](https://github.com/Kludex/uvicorn/blob/0.35.0/docs/settings.md#https)
3. **Správce serveru** po obnově nasadí spolu nové soubory, zkontroluje oprávnění a v domluveném okně restartuje Uvicorn. Ověří datum konce platnosti a jméno nového certifikátu i health z Windows a PICO. DNS jméno, databázi a kódy tříd použije původní. U ruční DNS‑01 naplánuje opakování před expirací. Při automatické obnově použije akci po úspěšném vydání certifikátu.

### Varianta B · školní HTTPS proxy

**Správce sítě** může ukončit TLS na školní proxy. Tento příklad předpokládá Caddy na stejném hostiteli jako Uvicorn a již připravené PEM soubory. DNS jméno míří na proxy. Příchozí TCP 443 se povolí na proxy a port 8765 zůstane na loopbacku. Uvicorn dostane schéma HTTPS od jediného místního důvěryhodného spoje.

```caddyfile
https://ai.vase-skola.cz {
    tls C:/ProgramData/SPSSOL-AI/https/fullchain.pem C:/ProgramData/SPSSOL-AI/https/privkey.pem
    reverse_proxy 127.0.0.1:8765 {
        header_up X-Forwarded-Proto https
    }
}
```

Zkontrolujte konfiguraci příkazem `caddy validate --config C:/ProgramData/SPSSOL-AI/Caddyfile --adapter caddyfile`. Uvicornu předejte `--host 127.0.0.1 --port 8765 --proxy-headers --forwarded-allow-ips 127.0.0.1 --no-access-log`. Do hry patří HTTPS adresa proxy. Po obnově PEM načte nové soubory proxy při restartu služby. [Caddy reverse_proxy](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy) · [Nastavení Uvicornu](https://github.com/Kludex/uvicorn/blob/0.35.0/docs/settings.md)

**Hotovo, když** skutečné jméno vrací z klientské sítě správnou IP a certifikát v prohlížeči odpovídá tomuto jménu. Ověření zopakujte přímo v PICO a potom ve hře, která ověřuje i shodu katalogu a kód třídy. [Ověřování certifikátů v Godotu](https://docs.godotengine.org/en/stable/tutorials/networking/ssl_certificates.html)

## 3. Připravte Python, třídy a účet Claude

**Správce serveru nebo určený obsluhující učitel** použije systémovou instalaci Pythonu pro Windows verze 3.11 nebo novější. Instalace Pythonu, zdroje, prostředí Pythonu, certifikáty a databáze jsou na místním disku mimo cestovní profily. Rozbalte obsah ZIPu serveru tak, aby složky `server`, `data`, `tools` a `obsah` ležely přímo v `C:/ProgramData/SPSSOL-AI/app-anglictina-1.0.0`. V Průzkumníku otevřete `server` a do adresního řádku napište `powershell`, nebo použijte cestu v bloku níže. [Python pro Windows](https://www.python.org/downloads/windows/)

**Obsah upravený učitelem.** ZIP serveru obsahuje navíc složky `tools` (čtečka obsahu) a `obsah/04-konverzace`. Když učitel upraví rozhovory, zkopírujte jeho složku `obsah/04-konverzace` přes stejnojmennou složku vedle `server` (stejná složka patří do hry a do brýlí). Server ji do 5 s načte sám, restart není potřeba. Health pak ukáže `content_sha256` stejný jako řádek „Otisk obsahu“ v kontrole skriptu `Nahrát do brýlí PICO.bat`. Jinou cestu nastaví `ACADEMY_AI_CONTENT`.

**Obsah do brýlí přes Wi‑Fi.** Edice AI v brýlích PICO si složku ze serveru stáhne sama, kabel ani skript nejsou potřeba. Stahuje při výběru rozhovoru v předsíni a po uložení **Nastavení učitele**, a to jen když se otisk serveru liší od otisku ve hře. Použije k tomu `GET /v1/content` s tokenem třídy (posílá se jen kód třídy a anonymní `device_id`, gzip asi 120 kB). Brýle staženou složku zkontrolují proti otisku serveru a vymění ji najednou. Běžící rozhovor se nezmění, nová verze platí od dalšího výběru. Obsah ze serveru má přednost před nahraným kabelem. Když server hraje vestavěný obsah (bez složky nebo s prázdnou `ACADEMY_AI_CONTENT`), brýle smažou jen složku staženou ze serveru. Složku nahranou kabelem nechají a Volný rozhovor s AI skryjí, dokud stejná složka nebude i na serveru. Hra pro Windows nic nestahuje, učitel upravuje složku vedle EXE. Běžná edice (bez AI) zůstává bez sítě, do ní se obsah dál nahrává skriptem.

```powershell
$academyRoot = 'C:/ProgramData/SPSSOL-AI'
$academyApp = Join-Path $academyRoot 'app-anglictina-1.0.0'
$academyState = Join-Path $academyRoot 'state'
Set-Location -LiteralPath (Join-Path $academyApp 'server')
New-Item -ItemType Directory -Force -Path $academyState | Out-Null
$env:ACADEMY_AI_DB = Join-Path $academyState 'academy.sqlite3'
python --version
python -m venv ai_conversation/.venv
$academyPython = (Resolve-Path -LiteralPath './ai_conversation/.venv/Scripts/python.exe').Path
& $academyPython -m pip install -r ai_conversation/requirements.txt
& $academyPython -m ai_conversation.admin create-class --name '3.B' --daily-limit-czk 300
& $academyPython -m ai_conversation.admin create-class --name '4.A' --daily-limit-czk 300
```

Pro každou třídu příkaz vypíše **Kód třídy** a **Token učitele (pro nastavení a statistiky)**. Vytvořte je jednou a uložte je odděleně do školního správce hesel. Token dejte pověřenému učiteli pro první nastavení a kontrolu denní spotřeby. Kód se ukládá na zařízení a určuje, komu se započítají další tahy. Přístup k databázi má obsluha serveru. Zálohujte ji při zastaveném serveru v servisním okně nebo použijte online zálohu SQLite. Stejnou databázi předejte službě při změně verze aplikace.

**Správce účtování školy** ve školním účtu Claude Console připraví pracovní prostor s aktivním účtováním a odsouhlaseným rozpočtem. Ověří dostupnost modelu z `server/ai_conversation/pricing.json` v tomto prostoru. Vytvoří vyhrazený API klíč pro službu a předá jej do správce tajemství obsluhy hostitele. Klíč se načítá jako `ANTHROPIC_API_KEY` jen v procesu serveru. Limit třídy nastavený příkazem výše je odhad v Kč na školní den, nikoli limit účtu Claude. Učitel sleduje svou třídu přes **Denní spotřeba** a správce účtu kontroluje skutečné účtování. [Klíč Claude API](https://platform.claude.com/docs/en/get-api-key) · [Účtování](https://platform.claude.com/settings/billing)

## 4. Spusťte server na hostiteli

### Ruční spuštění ve Windows

**Správce serveru nebo pověřený učitel** otevře PowerShell ve složce `server` a použije stejný trvalý soubor SQLite, ve kterém vytvořil třídy. Tento blok spouští přímé HTTPS v Uvicornu.

```powershell
$academyRoot = 'C:/ProgramData/SPSSOL-AI'
Set-Location -LiteralPath (Join-Path $academyRoot 'app-anglictina-1.0.0/server')
$academyPython = (Resolve-Path -LiteralPath './ai_conversation/.venv/Scripts/python.exe').Path
$env:ACADEMY_AI_DB = Join-Path $academyRoot 'state/academy.sqlite3'
$academyBindIp = Read-Host 'Vnitřní IPv4 hostitele od správce'
$academyCert = Join-Path $academyRoot 'https/fullchain.pem'
$academyKey = Join-Path $academyRoot 'https/privkey.pem'
$academyClaude = Read-Host 'Klíč Claude API' -AsSecureString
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
} finally {
    Remove-Item Env:ANTHROPIC_API_KEY -ErrorAction SilentlyContinue
}
```

Při využití proxy ponechte první čtyři položky pole `$academyUvicorn` a zbývající nahraďte argumenty z varianty B. Obsluha nechá okno otevřené a počítač vzhůru. Ctrl+C službu ukončí. Odhlášení z cestovního účtu ukončí ručně spuštěnou relaci. Příště pověřený pracovník spustí stejný blok, zadá pověření a použije stejnou databázi.

### Automatický provoz bez přihlášeného učitele

**Správce serveru** použije vyhrazený technický účet spravovaný IT. Udělí mu přihlášení jako dávková úloha, čtení aplikace a certifikátů a zápis do stavové složky SQLite a určené složky provozních logů. Učitelé používají server jako klienti. V Plánovači úloh Windows vytvořte úlohu se spouštěčem **Při spuštění počítače**, s tímto účtem a volbou **Spustit bez ohledu na přihlášení uživatele**. Povolte opakování po selhání a nastavte spuštění jen jedné instance. Pro trvalý běh odstraňte časový limit úlohy. Zadejte pověření účtu v Plánovači tak, aby mohl načíst svůj profil a DPAPI tajemství. [Windows Plánovač úloh](https://learn.microsoft.com/en-us/powershell/module/scheduledtasks/register-scheduledtask)

Pro načítání klíče použijte školní správce tajemství, případně tento příklad s Windows DPAPI. **Ve Windows pod stejným technickým účtem na stejném hostiteli** připravte `C:/ProgramData/SPSSOL-AI/secrets` s omezenými právy a spusťte:

```powershell
Read-Host 'Klíč Claude API' -AsSecureString |
    Export-Clixml -LiteralPath 'C:/ProgramData/SPSSOL-AI/secrets/claude-key.clixml'
```

Uložte předchozí blok jako `C:/ProgramData/SPSSOL-AI/Start-SchoolAi.ps1`. V něm nastavte skutečnou IPv4 bez výzvy `Read-Host`. Místo výzvy pro Claude načtěte tajemství takto:

```powershell
$academyClaude = Import-Clixml -LiteralPath (Join-Path $academyRoot 'secrets/claude-key.clixml')
if ($academyClaude -isnot [Security.SecureString] -or $academyClaude.Length -eq 0) {
    throw 'Chybí tajemství účtu serveru.'
}
```

Převod do proměnné procesu a blok `try/finally` zůstanou podle ručního spuštění. Jako akci úlohy nastavte `powershell.exe` a argumenty `-NoProfile -NonInteractive -File "C:/ProgramData/SPSSOL-AI/Start-SchoolAi.ps1"`. Školní pravidla spouštění skriptů dodržte u skriptu i akce úlohy. Při výměně hostitele nebo účtu vytvořte nový soubor DPAPI pod novou identitou. V Plánovači spusťte úlohu ručně a zkontrolujte HTTPS. Při provozní zkoušce poté ověřte stav po odhlášení cestovního účtu a po řízeném restartu hostitele. [Použití DPAPI v Export-Clixml](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/export-clixml)

### Kontrola služby před výukou

**Správce nebo učitel** spustí na učitelském PC následující příkazy se skutečnou adresou od správce:

```powershell
$academyUrl = 'https://ai.vase-skola.cz'
Resolve-DnsName ([uri]$academyUrl).Host -Type A
Test-NetConnection ([uri]$academyUrl).Host -Port 443
Invoke-RestMethod -Uri "$academyUrl/v1/health"
```

Úspěch znamená správnou IP, `TcpTestSucceeded: True`, `ok: true`, `protocol: 1`, správný `content_version` (5) a `provider: "claude"`. Health ověří službu a katalog. Přístup ke Claude, školní účtování a skutečná odezva se prověří prvním schváleným placeným tahem. Po restartu použijte ve hře původní adresu a kód a ověřte i denní spotřebu původním tokenem.

## 5. Připravte žákovské PICO

**Správce nebo pověřený učitel** rozbalí [Android SDK Platform‑Tools](https://developer.android.com/tools/releases/platform-tools). Na PICO zapne vývojářský režim a ladění USB podle nabídky daného PICO OS. Připojí datovým kabelem a v headsetu schválí USB ladění. Přesné položky a kontrola režimu jsou v PICO návodu. [Instalace PICO](../NAVOD_PICO4.md) · [Výběr zařízení v ADB](https://developer.android.com/tools/adb)

```powershell
$academyAdb = 'C:/Android/platform-tools/adb.exe'
& $academyAdb devices -l
$academySerial = Read-Host 'Sériové číslo správného PICO ve stavu device'
$academyPackage = 'cz.academy.anglictina.ai'
& $academyAdb -s $academySerial shell pm path $academyPackage
```

Pro AI je ID `cz.academy.anglictina.ai`, pro běžnou edici `cz.academy.anglictina`. Pokud `pm path` vrátí cestu a na zařízení se už hrálo, uložte herní postup do správcovské složky. Python zachová původní bajty i v PowerShellu 5.1. U první instalace bez existujícího balíčku zálohu přeskočte.

```powershell
$academyBackup = Join-Path 'C:/ProgramData/SPSSOL-AI/state' ("pico-$academySerial-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
python -c "from pathlib import Path; import json,subprocess,sys; data=subprocess.check_output([sys.argv[1],'-s',sys.argv[2],'exec-out','run-as',sys.argv[3],'cat','files/academy_save.json']); assert isinstance(json.loads(data),dict); Path(sys.argv[4]).write_bytes(data)" $academyAdb $academySerial $academyPackage $academyBackup
Get-FileHash -Algorithm SHA256 -LiteralPath $academyBackup
```

Je-li předchozí postup očekávaný a záloha selže, zkontrolujte edici, ID a přístup ADB. Pokračujte s ověřenou zálohou. Ověřenou kopii schváleného APK pak nainstalujte z umístění, kde jste ji uložili:

```powershell
$academyApk = 'C:/Staženo/SPSSOL-Academy-Anglictina-1.0.0-AI-PICO4.apk'
& $academyAdb -s $academySerial install -r $academyApk
```

Úspěch je `Success` a viditelná hra **SPŠSOL Academy – Angličtina AI** v knihovně PICO. Aktualizace vyžaduje stejnou edici a podepisovací klíč. Odinstalace by smazala místní postup.

Připojte PICO ke školní Wi‑Fi a v jeho prohlížeči otevřete `https://ai.vase-skola.cz/v1/health` se skutečným jménem služby. Potvrďte stejný výsledek jako na PC a důvěru certifikátu. Ve hře zvolte **Vstoupit do učebny**, otevřete tabuli prostředí a **Nastavení učitele**, které je dole ve výběru. Zadejte **Nový PIN učitele (6–12 číslic)**, zapněte **Nabízet Volný rozhovor s AI**, vyplňte **Adresa školního serveru (HTTPS)** samotnou základní adresou a doplňte **Kód třídy** a **Token učitele pro statistiky**. Zvolte **Ověřit spojení**. Až hra oznámí **Server i kód třídy odpovídají**, zvolte **Uložit** a vyčkejte na **Uloženo.**

Při předání v další hodině otevřete **Nastavení učitele → Odemknout** s PINem tohoto zařízení. Při stejné adrese vyměňte kód za kód nové třídy. Při přesunu na druhý server vyplňte jeho adresu a odpovídající kód. Pak zvolte **Ověřit spojení** a **Uložit**. Token je při dalších změnách potřeba pro zobrazení **Denní spotřeba**. Pro výuku připravená sada PICO má v každém headsetu aktivní adresu a kód pro aktuální hodinu.

## 6. Výuka a předání

Učitel na svém PC může nejprve zkontrolovat health a případně spustit stejnou edici hry ze složky rozbaleného ZIPu. PICO ani server ke své práci Windows hru nepotřebují. Žák podle checklistu přejde do prostředí, zapne **Volný rozhovor s AI**, povolí mikrofon na systémovou výzvu, potvrdí přepis a dokončí souhrn. Na konci hodiny učitel vrátí hry do předsíně, předá nabité a ošetřené headsety a nastaví následující třídu. Společnou službu vypínejte jen po domluvě a mimo používání dalších tříd. [Checklist učitele](SKOLNI_AI_UCITEL.md)

## Když se spojení nedaří

- **Aplikace chybí nebo není AI.** Správce spustí `adb devices -l`, ověří správné sériové číslo a `pm path cz.academy.anglictina.ai`. Ověří SHA‑256 staženého APK proti správné edici. Při neúspěšné aktualizaci prověří podpis a versionCode, případně zastaví instalaci a chrání původní save.
- **Health z PICO nefunguje.** Učitel ověří správnou Wi‑Fi. Pokud health na PC funguje, IT zkontroluje DNS a směrování z Wi‑Fi PICO, dostupnost TCP 443, výjimku pro danou školní síť a izolaci klientů.
- **Prohlížeč hlásí certifikát, hra hlásí přerušené spojení.** IT prověří jméno v SAN, platnost, čas headsetu, mezilehlé certifikáty a důvěru řetězce přímo na PICO. Ve hře zadejte HTTPS adresu beze zbytku cesty.
- **Jiná složka obsahu.** Hra hlásí „Server a hra mají jinou složku obsahu 04“, když se `content_sha256` z health liší od otisku ve hře (stránka Obsah učitele v předsíni). Zkopírujte na server stejnou složku `obsah/04-konverzace`, jakou má hra. Edice AI v PICO si složku serveru stáhne sama při dalším výběru rozhovoru. Když hlásí, že má obsah nahraný kabelem a server hraje vestavěný obsah, dejte na server složku učitele. Hlášení „Stažený obsah učitele nesouhlasí s otiskem serveru“ znamená, že se složka na serveru změnila během stahování; hra to zkusí znovu.
- **Jiná verze obsahu.** Porovnejte `content_version` z health s katalogem klienta. SPŠSOL Academy – Angličtina 1.0.0 potřebuje server s katalogem 5 (ZIP serveru ze stejného vydání nebo server plné hry 2.4.10).
- **Kód nebo token neplatí.** Vyberte správný server a kód právě používané třídy. Token pro spotřebu vezměte ze stejné třídy. Po změně proveďte **Ověřit spojení → Uložit**.
- **Mikrofon nereaguje.** Učitel v nastavení aplikace PICO ověří, že je mikrofon povolen pro AI edici. Po povolení je třeba znovu podržet trigger na **Mluvit**. Do té doby lze použít **Napsat odpověď**.
- **První tah selže nebo třída vyčerpala limit.** Učitel zkontroluje **Denní spotřeba**. Pokud limit zbývá, správce zkontroluje stav úlohy, přístup k `api.anthropic.com`, klíč, model a účtování v Claude Console. Pro výuku použijte scénář **Tři možnosti**. Po selhání během rozhovoru může student pokračovat ve scénářové části.

[Přehled AI rozhovoru](AI_ROZHOVOR.md)
