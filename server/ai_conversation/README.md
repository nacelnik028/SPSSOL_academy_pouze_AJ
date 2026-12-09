# Školní server pro Volný rozhovor s AI

Pro školní server s HTTPS, Claude, automatickým spuštěním a předáním PICO použijte
[postup pro IT správce](../../docs/SKOLNI_AI_SPRAVCE.md). Klienti 2.4.3 potřebují ZIP serveru
s katalogem 5. Klienti 2.4.1 a 2.4.2 používají katalog 4.

Následující blok je izolovaná zkouška na localhostu. Použijte Python 3.11 nebo novější
a otevřete PowerShell ve složce `server`.

```powershell
python -m venv ai_conversation/.venv
$academyPython = "./ai_conversation/.venv/Scripts/python.exe"
& $academyPython -m pip install -r ai_conversation/requirements.txt
$academyFixture = Join-Path ([IO.Path]::GetTempPath()) ("academy-fake-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $academyFixture | Out-Null
$env:ACADEMY_AI_DB = Join-Path $academyFixture 'school-test.sqlite3'
$env:ACADEMY_AI_PROVIDER = 'fake'
Remove-Item Env:ANTHROPIC_API_KEY,Env:ACADEMY_AI_DEBUG_TEXT -ErrorAction SilentlyContinue
& $academyPython -m ai_conversation.admin create-class --name 3.B --daily-limit-czk 300
& $academyPython -m uvicorn ai_conversation.api:create_app --factory --host 127.0.0.1 --port 8765 --no-proxy-headers --no-access-log
```

Výchozí server `fake` je offline. Ověření `GET http://127.0.0.1:8765/v1/health` vrací typ serveru
a verzi obsahu. Správce příkazem dostane kód třídy a zvláštní token učitele pro statistiky.
Příkazy neukládejte s vypsanými hodnotami do školního protokolu. Testy běží bez vnější sítě:

```powershell
Set-Location ..
& ./server/ai_conversation/.venv/Scripts/python.exe -m pip install pytest
& ./server/ai_conversation/.venv/Scripts/python.exe -m pytest -q server/ai_conversation/tests
```

`ACADEMY_AI_CATALOGUE` nastavuje kopii katalogu (obsahuje i témata). Obsah upravený učitelem čte server
ze složky `obsah/04-konverzace` vedle složky `server` (jinou cestu nastaví `ACADEMY_AI_CONTENT`, prázdná hodnota
složku vypne). Potřebuje k tomu `tools/conversation_source.py` ze ZIPu serveru, rozhoduje stejně jako hra
a změnu složky načte nejpozději při dalším health po 5 s. Health vrací `content_version` i otisk složky
`content_sha256`; hra s jiným otiskem AI rozhovor skryje. `GET /v1/content` (token třídy z `/v1/session`,
gzip podle `Accept-Encoding`) vrací `content_version`, `content_sha256` a soubory čtečky `files`
(`path`, `text`, u nečitelného souboru `error`) ze stejného čtení jako otisk; bez složky je seznam prázdný.
Stahuje ho edice AI v brýlích PICO (`ContentSync.gd`), log má jen počet souborů a začátek otisku.
`ACADEMY_AI_PRICING` nastavuje ceník
a kurz. `ACADEMY_AI_DB` mění umístění soukromé SQLite databáze. Kromě otisků kódů a tokenů drží SQLite
jen provozní čítače požadavků a denní spotřeby. Přepínač `ACADEMY_AI_DEBUG_TEXT` má zůstat prázdný (Z5).

Token studenta končí o půlnoci v Europe/Prague. Adresa mimo localhost vyžaduje HTTPS. Pokud TLS ukončuje
školní proxy, Uvicorn přijímá schéma HTTPS od adresy důvěryhodné proxy. Umístění a certifikát schvaluje
škola. V ostrém provozu nastaví obsluha `ACADEMY_AI_PROVIDER=claude` a načte `ANTHROPIC_API_KEY`
ze svého správce tajemství. Třídy musejí po restartu služby používat stejnou trvalou databázi.
