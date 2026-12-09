# SPŠSOL Academy – Angličtina · volný rozhovor s AI · checklist učitele

Žáci pracují na připravených PICO. Jeden společný školní server obsluhuje různé třídy i učitele. Windows hra je volitelná. Správce vám předá HTTPS adresu, kód vaší třídy, PIN pro spravované headsety a podle role token pro sledování spotřeby. [Postup pro IT správce](SKOLNI_AI_SPRAVCE.md)

## Před hodinou

- [ ] Zkontrolujte nabití headsetů a ovladačů a připravte bezpečný prostor. Na PICO má být **SPŠSOL Academy – Angličtina AI** a připojení ke školní Wi‑Fi. V případě chybějící aplikace požádejte správce o instalaci schváleného AI APK.
- [ ] Na jednom PICO otevřete v prohlížeči adresu od správce s koncovkou `/v1/health`. Pro výuku s Claude má odpověď obsahovat `ok: true`, `provider: "claude"` a verzi obsahu 5.
- [ ] V hlavním menu zvolte **Vstoupit do učebny** a v předsíni otevřete libovolnou tabuli. Dole ve výběru zvolte **Nastavení učitele → Odemknout**, zadejte PIN a ověřte adresu a kód pro dnešní třídu. Při změně vyberte **Ověřit spojení**, pak **Uložit**. Na novém PICO se při prvním uložení vytváří PIN a zadává token učitele.
- [ ] Upravili jste rozhovory? Předejte složku `obsah/04-konverzace` správci serveru. Edice AI v brýlích si ji stáhne sama při výběru rozhovoru a po **Uložit** v Nastavení učitele. Ve výběru krátce uvidíte „Stahuji obsah učitele ze školního serveru…“, pak „Obsah aktualizován ze školního serveru“. Stránka **Obsah učitele** ukáže „Ze školního serveru (staženo …)“. Kabel a skript `Nahrát do brýlí PICO.bat` jsou potřeba jen pro běžnou edici bez AI.
- [ ] Je-li potřeba hlídat spotřebu, v **Nastavení učitele** zadejte token své třídy a zvolte **Denní spotřeba**. Volitelně na PC rozbalte celý Windows AI ZIP se stejnou verzí a spusťte `SPSSOL-Academy-Anglictina-AI.exe` vedle přiložených DLL. Na PC použijte stejné školní údaje.

## Při hodině

- [ ] Žák zvolí v hlavním menu **Vstoupit do učebny**, tabuli **Hotel**, **Letiště** nebo **Restaurace** a jeden ze sedmi scénářů. Žák zvolí **Učím se** nebo **Zkouška**, pak **Odpovědi → Volný rozhovor s AI → Začít rozhovor**.
- [ ] Při prvním použití žák přečte informaci o zpracování dat a zvolí **Rozumím, začít**. Používá fiktivní údaje z karty cestovatele. Namiř na **Mluvit**, podrž trigger, řekni odpověď a pusť. Při první výzvě povol mikrofon a podržení zopakuj. Zkontroluj přepis, případně ho oprav, a zvol **Odeslat**. K dispozici je i **Napsat odpověď**.
- [ ] Po splnění cílů hra zobrazí souhrn. Žák může rozhovor dokončit i kartou **Ukončit** v PICO nebo tlačítkem **Ukončit rozhovor** na PC. Při výpadku zvolí **Pokračovat se třemi možnostmi**. Když se AI vůbec nezobrazí, spustí scénář s **Třemi možnostmi** nebo **Vlastními slovy**.

## Po hodině

- [ ] Dokončete prohlédnutí výsledku a vraťte hru do předsíně nebo hlavního menu. Odeberte headsety, očistěte kontaktní části podle školního postupu a připojte je k nabíjení.
- [ ] Pro další třídu na každém PICO odemkněte **Nastavení učitele**. Při stejném serveru změňte kód. Při změně serveru zadejte jeho HTTPS adresu i kód této třídy. Zvolte **Ověřit spojení → Uložit**. Změna ovlivní další spotřebu. Výsledky zůstávají v místním profilu zařízení.
- [ ] Společný školní server nechává běžet správce. Je-li hodina na dočasném hostiteli s ručně spuštěným PowerShellem, zastaví jej pověřený pracovník po domluvě s dalšími učiteli. Při odhlášení cestovního účtu se ručně spuštěný server ukončí.

Podle hlášení vyberte konkrétní kontrolu v části **Když se spojení nedaří**. [Postup pro IT správce](SKOLNI_AI_SPRAVCE.md#když-se-spojení-nedaří)
