# Konverzace v angličtině — přehled obsahu pro učitele

Verze obsahu 5 (2026-11-28). Generováno ze složky `obsah/04-konverzace/` nástrojem `tools/build_conversations.py`; neupravovat ručně (opravy patří do textových souborů ve složce obsahu, pak znovu spustit nástroj). Tabulka pro Excel: `obsah-pro-ucitele.csv`.

Ceny, lety, jména a podniky jsou fiktivní a cvičné. Ve hře se pořadí tří možností míchá při každém pokusu.

| ID | Prostředí | Rozhovor | Stanoviště | Tahů | Úkol pro AI |
|---|---|---|---|---|---|
| CONV-HOTEL-B1P-01 | Hotel | Pozdní příjezd s firemní rezervací | Noční recepce | 9 | Uveď firemní rezervaci a příjmení {surname}.; Potvrď počet nocí ({nights_cs}).; Požádej o tišší pokoj dál od výtahu.; Domluv snídani před schůzkou v {meeting_cs}.; Zeptej se na připojení k Wi-Fi. (navíc) |
| CONV-HOTEL-B1P-02 | Hotel | Večerní požadavky: ručníky, posilovna a buzení | Služby hostům | 9 | Připomeň, kolik ručníků navíc nedorazilo ({towels_cs}).; Zeptej se, kdy zavírá posilovna.; Požádej o půjčení zapomenuté věci ({items_cs}).; Požádej o buzení v {wake_cs}.; Poděkuj a rozluč se. (navíc) |
| CONV-HOTEL-B1P-03 | Hotel | Problém na pokoji a výměna pokoje | Výměna pokoje | 9 | Nahlas závadu v pokoji {room_no}.; Požádej o výměnu za tichý pokoj.; Vyber pokoj do zahrady.; Domluv se na pomoci s těžkým kufrem. (navíc) |
| CONV-HOTEL-B2P-01 | Hotel | Pozdní odjezd, odpuštění poplatku a úschova zavazadel | Odjezd a úschova | 10 | Domluv pozdní odjezd do {late_cs}.; Požádej o odpuštění poplatku při třetím pobytu.; Požádej o úschovu zavazadel do {pickup_cs}.; Odmítni taxi a řekni, že půjdeš pěšky. (navíc) |
| CONV-HOTEL-B2P-02 | Hotel | Reklamace účtu a vyjednání náhrady | Stolek vedoucího směny | 10 | Reklamuj položku na účtu ({charge_cs}).; Vysvětli, že jsi byl/a v úterý večer na koncertě.; Popiš druhý problém ({issue_cs}).; Navrhni náhradu podle karty ({wish_cs}).; Poděkuj za řešení reklamace. (navíc) |
| CONV-HOTEL-B2P-03 | Hotel | Změna rezervace kvůli zrušenému letu | Rezervace a prodloužení pobytu | 10 | Kvůli zrušenému letu požádej o prodloužení o {extra_cs}.; Zeptej se na sazbu se stornem zdarma.; Potvrď {extra_cs} v pružné sazbě.; Uveď, kdy se má aerolinka ozvat. (navíc) |
| CONV-HOTEL-B1P-04 | Hotel | Zapomenutá věc po odjezdu | Ztráty a nálezy | 9 | Nahlas zapomenutou věc a číslo pokoje.; Popiš barvu a místo podle karty.; Domluv se na vyzvednutí v {time}.; Ověř číslo nálezu, které ti obsluha sdělí. (navíc) |
| CONV-AIRPORT-B1P-01 | Letiště | Check-in s nadváhou zavazadla | Odbavení a váha | 9 | Uveď cíl ({city_cs}) a počet odbavených zavazadel.; Navrhni přesun věcí do příručního zavazadla.; Požádej o místo podle karty ({seat_cs}).; Zeptej se na nabíjení telefonu u brány.; Ověř číslo brány nebo čas nástupu. (navíc) |
| CONV-AIRPORT-B1P-02 | Letiště | Orientace v terminálu: brána, lékárna a toalety | Informace a mapa terminálů | 9 | Zeptej se na cestu k bráně {gate}.; Zeptej se na nejbližší lékárnu kvůli bolesti hlavy.; Řekni, že půjdeš nejdřív do lékárny, pak rovnou k bráně.; Zeptej se, kde jsou toalety. (navíc) |
| CONV-AIRPORT-B1P-03 | Letiště | Bezpečnostní kontrola | Příprava u bezpečnostní kontroly | 9 | Nahlas tekutinu z karty ({liquid_cs}).; Domluv se, že tekutinu necháš u kontroly.; Zeptej se, jestli vyndat notebook.; Nahlas věc v přihrádce ({forgotten_cs}).; Popiš zapomenutou věc podle karty. (navíc) |
| CONV-AIRPORT-B2P-01 | Letiště | Zpoždění, změna brány a přestup | Přestupní přepážka | 10 | Zeptej se, zda stihneš přestup ({hub_cs}).; Uveď čas na přestup ({connection_cs} minut).; Zeptej se na náhradní let, kdybys přestup zmeškal/a.; Zeptej se na cestu k nové bráně. (navíc) |
| CONV-AIRPORT-B2P-02 | Letiště | Zrušený let a přebookování | Přebookování u aerolinky | 10 | Požádej o nejbližší možný let, klidně s jinou společností.; Zeptej se na hotel, pokud poletíš až zítra.; Zeptej se na nárok na finanční kompenzaci.; Zdvořile odmítni poukázku místo peněz.; Uveď zrušený let AA {flight} do města {city_cs}. (navíc) |
| CONV-AIRPORT-B2P-03 | Letiště | Ztracené zavazadlo a hlášení škody | Výdej zavazadel a reklamace | 10 | Nahlas ztrátu zavazadla z letu AA {flight}.; Popiš zavazadlo podle karty ({bag_cs}).; Domluv doručení do hotelu Academy na River Street.; Nahlas poškození druhého zavazadla ({damage_cs}).; Zeptej se na dobu vyřízení. (navíc) |
| CONV-AIRPORT-B1P-04 | Letiště | Nástup u odletové brány | Čekací zóna u odletové brány | 9 | Ověř bránu a uveď cíl letu.; Ověř, kdy nastupuje tvoje skupina {group}.; Zeptej se na předání příručního zavazadla s visačkou.; Ověř, že si můžeš vzít do kabiny {carry_cs}. (navíc) |
| CONV-RESTAURANT-B1P-01 | Restaurace | Stůl bez rezervace a dnešní nabídka | Uvítací pult a čekací zóna | 9 | Požádej o stůl pro {people_cs} bez rezervace.; Požádej o klidný stůl v rohu.; Objednej pití z karty ({drink_cs}) bez ledu.; Požádej o vodu z kohoutku pro stůl.; Zeptej se na dnešní speciality. (navíc) |
| CONV-RESTAURANT-B1P-02 | Restaurace | Objednávka z lístku | Stůl pro objednávání | 9 | Objednej hlavní jídlo z karty ({main_cs}).; Vyber přílohu z karty ({side_cs}).; Požádej o omáčku podle karty ({sauce_cs}). (navíc); Odmítni dezert.; Objednej kávu až po jídle. |
| CONV-RESTAURANT-B1P-03 | Restaurace | Objednávka s alergií a úprava jídla | Stůl s ověřením složení | 9 | Upozorni na alergii ({allergen_cs}).; Objednej jídlo z karty a zeptej se na alergen.; Požádej o přípravu bez alergenu.; Zeptej se na riziko stop alergenu ze společné kuchyně. (navíc); Objednej velký salát na rozdělení. |
| CONV-RESTAURANT-B2P-01 | Restaurace | Chyba na účtu, rozdělení a spropitné | Stůl s účtem a terminálem | 10 | Požádej o opravu účtu kvůli neobjednanému vínu.; Domluv placení zvlášť pro {people_cs}.; Zeptej se, zda je v účtu obsluha.; Nabídni 10 % spropitného a platbu kartou.; Ověř svou částku po opravě ({share_cs} £). (navíc) |
| CONV-RESTAURANT-B2P-02 | Restaurace | Diplomatická stížnost na jídlo a obsluhu | Stůl u vedoucí směny | 10 | Slušně vysvětli čekání podle karty ({wait_cs} minut).; Popiš, co bylo s jídlem špatně ({problem_cs}).; Sděl, jakou nápravu si přeješ ({wish_cs}).; Poděkuj za vyřešení. (navíc) |
| CONV-RESTAURANT-B2P-03 | Restaurace | Rezervace pro skupinu s podmínkami | Telefon a plán sálu | 10 | Uveď počet hostů, den a čas podle karty.; Upozorni na stravovací potřeby z karty.; Ověř přístup pro hosta na vozíku.; Ověř, že je záloha při zrušení vratná.; Uveď příjmení {surname} pro rezervaci. (navíc) |
| CONV-RESTAURANT-B1P-04 | Restaurace | Objednávka a vyzvednutí jídla s sebou | Pult pro jídlo s sebou | 9 | Objednej jídlo z karty s sebou.; Požádej o verzi bez přísady z karty.; Domluv vyzvednutí v {time}.; Ověř číslo objednávky oznámené obsluhou. (navíc) |

## CONV-HOTEL-B1P-01 — Pozdní příjezd s firemní rezervací (Hotel)

**Cíl:** Ubytuj se na rezervaci od firmy, potvrď počet nocí, vyjednej tišší pokoj, domluv snídani před schůzkou a zjisti, jak se připojit k Wi-Fi.  
**Karta cestovatele:** Jsi {name}. Přijíždíš pozdě večer; pokoj ti zarezervovala firma na jméno {surname}, {nights_cs} noci, {room_cs}. Špatně spíš, takže chceš pokoj dál od výtahu. Ráno máš schůzku v {meeting_cs} a chceš před ní snídat. Večer potřebuješ pracovat na Wi-Fi.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Noční recepce (`hotel_reception`)

**Úkol pro AI**

- Uveď firemní rezervaci a příjmení {surname}. (povinné). Podmínka: Give the company reservation and the surname {surname}.
- Potvrď počet nocí ({nights_cs}). (povinné). Podmínka: Confirm the stay for {nights} nights.
- Požádej o tišší pokoj dál od výtahu. (povinné). Podmínka: Ask for a quieter room away from the lift.
- Domluv snídani před schůzkou v {meeting_cs}. (povinné). Podmínka: Arrange breakfast before the meeting, stating that it is at {meeting}.
- Zeptej se na připojení k Wi-Fi. (navíc). Podmínka: Ask how to connect to the hotel Wi-Fi or get the password.

**Varianty údajů**

| # | name | surname | nights | nights_cs | nights_wrong | room | room_cs | meeting | meeting_cs |
|---|---|---|---|---|---|---|---|---|---|
| 0 | Petr Novák | Novák | two | 2 | three | double | dvoulůžkový pokoj (double) | half past eight | 8:30 |
| 1 | Jana Dvořáková | Dvořáková | three | 3 | two | single | jednolůžkový pokoj (single) | nine o'clock | 9:00 |
| 2 | Tomáš Svoboda | Svoboda | four | 4 | five | twin | pokoj se dvěma postelemi (twin) | quarter past eight | 8:15 |

### Otázka 1 · B1+ · CONV-HOTEL-B1P-01-T1

**Emma:** Good evening, and welcome to the Academy Hotel. I'm afraid you've just missed the restaurant — it closed at ten. How can I help you?  
*Dobrý večer a vítejte v hotelu Academy. Bohužel jste o chvilku propásl/a restauraci — zavřela v deset. Jak vám mohu pomoci?*

- ✓ **Good evening. My company has booked a room for me — it should be under the name {surname}.** — Předpřítomný čas (has booked) pro hotovou rezervaci a should be pro očekávání; jméno odpovídá kartě. *Reakce:* Let me have a look… Yes, here it is.
- ✗ **Good evening. I've booked a room for next week under the name {surname}, but I've come early.** — Přijíždíš na dnešní rezervaci, ne na příští týden. *Reakce:* Next week? I can see a booking for tonight under {surname}.
- ✗ **Good evening. In that case, could I book a table in the restaurant for later tonight?** — Restaurace už je zavřená a ty ses přišel/přišla ubytovat. *Reakce:* I'm afraid it won't open again until breakfast. Are you checking in?

Teorie: Pozdrav, zahájení a rozloučení (`FN-GREETING`), Sdělení údajů o sobě (`FN-GIVING-INFO`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`), Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`)  
Nápověda: Předpřítomný čas pro výsledek teď: My company has booked a room (rezervace je hotová). Should be = mělo by být.  
Vlastní odpověď: Řekni, že ti pokoj zarezervovala firma a na jaké jméno. Povinné údaje: book / booked / booking / reservation / reserved ; {surname}; nesmí obsahovat: table|next week

### Otázka 2 · B1+ · CONV-HOTEL-B1P-01-T2

**Emma:** Let me see… Yes, here it is — a {room} room. Could you just confirm how long you'll be staying with us?  
*Podívám se… Ano, tady je — {room_cs}. Můžete mi jen potvrdit, jak dlouho u nás zůstanete?*

- ✓ **Certainly — I'm staying for {nights} nights, as it says on the booking.** — Present continuous pro domluvený plán a potvrzení podle rezervace; počet nocí odpovídá kartě. *Reakce:* Perfect, {nights} nights. That matches what we have.
- ✗ **I'm staying for {nights_wrong} nights, although I might have to leave a little earlier.** — Počet nocí nesouhlasí s kartou cestovatele. *Reakce:* Hmm, the booking says {nights} nights. Shall we keep it like that?
- ✗ **I stayed here for a week last summer and enjoyed it very much.** — Mluvíš o loňském pobytu; recepční se ptá, jak dlouho zůstaneš teď. *Reakce:* How nice to have you back! And how long are you staying this time?

Teorie: Přítomný průběhový čas a domluvené plány (`GR-A2-PRESENT-CONTINUOUS`), Čísla, časy a data (`VOC-NUMBERS-TIMES`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Domluvený plán = přítomný průběhový čas: I'm staying for … nights. Počet nocí najdeš na kartě.  
Vlastní odpověď: Řekni, kolik nocí zůstaneš. Povinné údaje: {nights} ; night / nights

### Otázka 3 · B1+ · CONV-HOTEL-B1P-01-T3

**Emma:** Thank you. Your room is on the third floor, right next to the lift. Is that all right for you?  
*Děkuji. Váš pokoj je ve třetím patře hned vedle výtahu. Vyhovuje vám to?*

- ✓ **Actually, would it be possible to have a quieter room, further away from the lift? I'm a very light sleeper.** — Zdvořilá žádost (Would it be possible…?) se stupňováním quieter / further a důvodem podle karty. *Reakce:* Let me see what I can do.
- ✗ **Actually, I'd love a room with a balcony and a view of the sea, if you have one.** — Výhled na moře na kartě není; chceš hlavně tichý pokoj dál od výtahu. *Reakce:* I'm afraid we're in the city centre — no sea views, sorry. Is the room by the lift a problem?
- ✗ (gramatická chyba) **Actually, would it be possible to have a more quieter room, further away from the lift? I'm a very light sleeper.** — Gramatická chyba: quiet → quieter, ne more quieter (dvojí stupňování). *Reakce:* A quieter room? Let me check.

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Stupňování přídavných jmen (`GR-A2-COMPARATIVES`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Zdvořilá žádost: Would it be possible to …? Stupňování: quiet → quieter, far → further.  
Vlastní odpověď: Zdvořile požádej o tišší pokoj dál od výtahu. Povinné údaje: quiet / quieter / away / further / farther / noise / noisy / sleep / sleeper; nesmí obsahovat: sea|balcony; zdvořilý tón

### Otázka 4 · B2+ · CONV-HOTEL-B1P-01-T9

**Emma:** I can check the rooms at the far end. You may lose a little space if I move you, so what matters most to you tonight?  
*Mohu se podívat na pokoje na konci chodby. Při přesunu můžete přijít o trochu prostoru. Na čem vám dnes večer záleží nejvíc?*

- ✓ **What matters most is getting some sleep. I'd be happy with a smaller, quieter room.** — Vytýkací věta zdůrazní klidný spánek jako prioritu. *Reakce:* I think I've got something suitable.
- ✗ **I'd like the largest room available, even if it's right beside the lift on the busiest floor.** — Na kartě je prioritou klid a vzdálenost od výtahu. *Reakce:* The rooms by the lift are quite noisy.
- ✗ **Please keep me by the lift so that I can get downstairs more quickly in the morning.** — Ponechal/a by sis pokoj, kvůli kterému hrozí špatný spánek. *Reakce:* The rooms further away would be quieter.

Teorie: Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Vyjednávání (`FN-NEGOTIATION`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Prioritu zdůrazníš pomocí What matters most is… Na kartě cestovatele rozhoduje klid.  
Vlastní odpověď: Řekni, že dáš přednost klidnému pokoji i za cenu menšího prostoru. Povinné údaje: quiet / quieter / peace / quietness / sleep ; smaller / size / less space / little space; nesmí obsahovat: keep me by|largest room

### Otázka 5 · B2+ · CONV-HOTEL-B1P-01-T4

**Emma:** Of course — room 512 at the end of the corridor is much quieter. Breakfast is served from seven. Will you be joining us?  
*Samozřejmě — pokoj 512 na konci chodby je mnohem tišší. Snídaně se podává od sedmi. Přijdete?*

- ✓ **Yes, please. If breakfast starts at seven, I'll have plenty of time before my meeting at {meeting}.** — První kondicionál (If + přítomný čas, I'll…) a schůzka v čase z karty. *Reakce:* Wonderful. I'll make a note of it.
- ✗ **No, thank you. I never have time for breakfast when I'm travelling for work.** — Na kartě před schůzkou snídat chceš. *Reakce:* All right. You can always change your mind in the morning.
- ✗ **Yes, please. Could someone bring it up to my room at six, before the kitchen opens?** — Kuchyně otevírá v sedm a na kartě chceš snídat v restauraci před schůzkou. *Reakce:* I'm afraid room service doesn't start until seven either.

Teorie: První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: První kondicionál: If + přítomný čas, will … (If breakfast starts at seven, I'll have enough time). Po if není will.  
Vlastní odpověď: Řekni, že budeš snídat, a zmiň schůzku. Povinné údaje: yes / breakfast / join / please ; {meeting} / meeting; nesmí obsahovat: six|room service|my room

### Otázka 6 · B1+ · CONV-HOTEL-B1P-01-T8

**Emma:** A quick update for tomorrow: breakfast will start at quarter past seven. Does that still leave you enough time before your meeting?  
*Změna na zítřek: snídaně začne v 7:15. Zbude vám ještě dost času před schůzkou?*

- ✓ **Yes, seven fifteen still gives me time to eat before my meeting.** — Potvrdíš nový čas a že schůzku stihneš. *Reakce:* Excellent, I'll leave you on the breakfast list.
- ✗ **I won't make breakfast if it doesn't open until quarter past nine.** — Recepční řekla 7:15, tedy před tvou schůzkou. *Reakce:* I said quarter past seven, so you'll be fine.
- ✗ **Yes, I'll be there at seven sharp, as you originally suggested a moment ago.** — V sedm se zítra ještě nepodává. *Reakce:* Tomorrow is a quarter of an hour later.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Potvrď posunutý čas. V angličtině 7:15 vyjádříš jako seven fifteen nebo quarter past seven.  
Vlastní odpověď: Potvrď, že v 7:15 stihneš snídani před schůzkou. Povinné údaje: seven fifteen / quarter past seven / 7:15 ; before / time / works / fine / early; nesmí obsahovat: seven sharp|nine|won't

### Otázka 7 · B1+ · CONV-HOTEL-B1P-01-T5

**Emma:** Perfect. Here's your key card for room 512. Is there anything else you need tonight?  
*Výborně. Tady je karta od pokoje 512. Potřebujete dnes večer ještě něco?*

- ✓ **Yes — could you tell me how I connect to the Wi-Fi? I need to finish some work tonight.** — Nepřímá otázka se správným slovosledem (how I connect) a důvod z karty. *Reakce:* Of course.
- ✗ **Yes — could you tell me what time the restaurant opens again this evening? I'm absolutely starving.** — Restaurace už dnes neotevře a na kartě potřebuješ Wi-Fi na práci. *Reakce:* I'm afraid it's closed until breakfast. Anything else?
- ✗ **Yes — could you wake me up at five tomorrow, just to be on the safe side?** — Buzení v pět na kartě nemáš; potřebuješ Wi-Fi na práci. *Reakce:* At five? Of course, if you're sure… but is that what you meant?

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Can a could – schopnost a prosba (`GR-A2-CAN-COULD`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Nepřímá otázka: Could you tell me how I connect …? — uvnitř je slovosled oznamovací věty (how I connect, ne how do I connect).  
Vlastní odpověď: Zeptej se, jak se připojit k Wi-Fi. Povinné údaje: wifi / internet / network ; connect / password / code / log in / access; nesmí obsahovat: restaurant|five; zdvořilý tón

### Otázka 8 · B1+ · CONV-HOTEL-B1P-01-T6

**Emma:** The network is called "Academy Guest", and the password is printed on your key card holder. It's free for all guests.  
*Síť se jmenuje „Academy Guest“ a heslo je vytištěné na obalu karty od pokoje. Pro všechny hosty je zdarma.*

- ✓ **So the password is on the key card holder, and it's free. That's great, thanks.** — Zopakuješ, kde je heslo a že je připojení zdarma — ověříš, že rozumíš. *Reakce:* That's right.
- ✗ **So the password is written on the back of my passport?** — Heslo je na obalu karty od pokoje, ne v pasu. *Reakce:* Not your passport — the key card holder!
- ✗ **So I'll have to pay extra if I use the Wi-Fi for work?** — Recepční řekla, že je zdarma pro všechny hosty. *Reakce:* No, it's free for all guests.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Ověření porozumění: zopakuj podstatné údaje (So it's …, right?).  
Vlastní odpověď: Zopakuj, kde je heslo. Povinné údaje: card / holder / key; nesmí obsahovat: pay|passport

### Otázka 9 · B1+ · CONV-HOTEL-B1P-01-T7

**Emma:** That's right. Breakfast is in the restaurant on the ground floor. Sleep well!  
*Přesně tak. Snídaně je v restauraci v přízemí. Dobře se vyspěte!*

- ✓ **Thank you very much for all your help. Good night!** — Poděkuješ a rozloučíš se pozdravem na večer. *Reakce:* Good night!
- ✗ **Good morning! See you at lunch on the second floor.** — Je večer, loučí se Good night; snídaně je v přízemí. *Reakce:* Good night, I think you mean!
- ✗ **You're welcome. Sleep well too, and don't work too hard!** — You're welcome odpovídá ten, komu se děkuje; tady děkuješ ty. *Reakce:* Ha ha, thank you! Good night.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`), Předložky času a místa (`GR-A2-PREPOSITIONS`)  
Nápověda: Na konci poděkuj a rozluč se pozdravem na večer: Thank you for your help. Good night!  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / night / grateful; nesmí obsahovat: morning|lunch

## CONV-HOTEL-B1P-02 — Večerní požadavky: ručníky, posilovna a buzení (Hotel)

**Cíl:** Zdvořile připomeň ručníky, které nedorazily, zjisti, do kolika je otevřená posilovna, půjč si věc, kterou jsi zapomněl/a, a objednej buzení.  
**Karta cestovatele:** Jsi host v pokoji {room_no}. Před hodinou jsi volal/a kvůli {towels_cs} ručníkům navíc, ale nepřinesli je. Chceš vědět, do kolika je otevřená posilovna, zapomněl/a jsi {items_cs} a chceš buzení v {wake_cs}.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Služby hostům (`hotel_guest_services`)

**Úkol pro AI**

- Připomeň, kolik ručníků navíc nedorazilo ({towels_cs}). (povinné). Podmínka: Say that the requested {towels} extra towels have not arrived.
- Zeptej se, kdy zavírá posilovna. (povinné). Podmínka: Ask what time the gym closes.
- Požádej o půjčení zapomenuté věci ({items_cs}). (povinné). Podmínka: Ask to borrow the item {items_word}.
- Požádej o buzení v {wake_cs}. (povinné). Podmínka: Arrange a wake-up call at {wake}.
- Poděkuj a rozluč se. (navíc). Podmínka: Thank the receptionist and close politely.

**Varianty údajů**

| # | room_no | towels | towels_cs | items | items_word | items_cs | wake | wake_cs | wake_wrong |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 214 | two | dvěma | a European plug adapter | adapter | adaptér do evropské zásuvky | seven o'clock | 7:00 | eight o'clock |
| 1 | 305 | two | dvěma | an iron | iron | žehličku | half past six | 6:30 | half past eight |
| 2 | 118 | three | třem | a phone charger | charger | nabíječku na telefon | eight o'clock | 8:00 | nine o'clock |

### Otázka 1 · B2+ · CONV-HOTEL-B1P-02-T1

**Emma:** Good evening. Is everything all right with your room?  
*Dobrý večer. Je s vaším pokojem všechno v pořádku?*

- ✓ **Not quite, I'm afraid. I called an hour ago to ask for {towels} extra towels, but they still haven't arrived.** — Minulý čas pro konkrétní čas (called an hour ago) a předpřítomný pro stav teď (haven't arrived); počet ručníků odpovídá kartě. *Reakce:* Oh dear, I'm so sorry.
- ✗ **Yes, everything's perfect, thank you. I just came down to say good night.** — Na kartě máš problém: ručníky nedorazily. *Reakce:* That's very kind of you! Good night, then.
- ✗ (gramatická chyba) **Not quite, I'm afraid. I've called an hour ago to ask for {towels} extra towels, but they still haven't arrived.** — Gramatická chyba: s určitým časem v minulosti (an hour ago) se používá minulý čas prostý — I called, ne I've called. *Reakce:* An hour ago? I'm so sorry.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Stížnost (`FN-COMPLAINT`), Počitatelná a nepočitatelná podstatná jména (`GR-A2-COUNTABLE`)  
Nápověda: Minulý čas pro konkrétní okamžik (I called an hour ago), předpřítomný pro výsledek teď (they haven't arrived). Towel je počitatelné: towels.  
Vlastní odpověď: Řekni, že ručníky, o které jsi žádal/a, nedorazily. Povinné údaje: towel / towels ; arrived / come / came / brought / delivered / yet / still / waiting; nesmí obsahovat: perfect

### Otázka 2 · B1+ · CONV-HOTEL-B1P-02-T2

**Emma:** I'm so sorry about that — I'll send them up straight away. Is there anything else I can help you with?  
*To se moc omlouvám — hned je pošlu nahoru. Mohu vám ještě s něčím pomoci?*

- ✓ **Yes, actually. Could you tell me what time the gym closes tonight?** — Nepřímá otázka se slovosledem oznamovací věty (what time the gym closes); posilovna je na kartě. *Reakce:* Of course.
- ✗ **Yes, actually. Could you tell me where the nearest cinema is? I fancy seeing a late film.** — Kino na kartě nemáš; zajímá tě posilovna. *Reakce:* There's one on Park Street. Anything about the hotel?
- ✗ **No, thanks. I'm exhausted, so I'm going straight to bed.** — Na kartě máš ještě otázky: posilovnu, zapomenutou věc a buzení. *Reakce:* All right. Good night, then!

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Přítomný čas prostý (present simple) (`GR-A2-PRESENT-SIMPLE`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Nepřímá otázka: Could you tell me what time the gym closes? (bez does, slovosled oznamovací věty).  
Vlastní odpověď: Zeptej se, do kolika je otevřená posilovna. Povinné údaje: gym / fitness ; close / closes / open / time / until / late; nesmí obsahovat: cinema

### Otázka 3 · B1+ · CONV-HOTEL-B1P-02-T8

**Emma:** Before I send the towels up, could you confirm your room number for me?  
*Než pošlu ručníky, můžete mi potvrdit číslo pokoje?*

- ✓ **Yes, it's room {room_no}. Thank you for checking.** — Číslo odpovídá kartě cestovatele. *Reakce:* Got it. I'll put that on the request.
- ✗ **It's room 710 on the seventh floor, the one immediately opposite the lift.** — Pokoj 710 neodpovídá kartě. *Reakce:* Could you check the number on your card?
- ✗ **Could you leave them in the gym for me? I'm sure I'll be able to find them there.** — Recepční potřebuje číslo pokoje, aby doručila ručníky. *Reakce:* We're sending them to your room. What number is it?

Teorie: Tvoření otázek (`GR-A2-QUESTIONS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Číslo najdeš na kartě. Potvrdit ho můžeš větou My room number is…  
Vlastní odpověď: Potvrď své číslo pokoje. Povinné údaje: {room_no}

### Otázka 4 · B1+ · CONV-HOTEL-B1P-02-T3

**Emma:** The gym is open until eleven. It's on the lower ground floor, next to the spa.  
*Posilovna je otevřená do jedenácti. Je v suterénu vedle wellness.*

- ✓ **So it's open until eleven, on the lower ground floor. I might go after I've unpacked, then.** — Zopakuješ čas i místo a přidáš plán s might (možná). *Reakce:* Good idea.
- ✗ **So it closes at nine, and it's on the top floor next to the bar?** — Posilovna je otevřená do jedenácti a je v suterénu. *Reakce:* No — until eleven, on the lower ground floor.
- ✗ **So I can use the spa for free all night if I want to?** — Recepční mluvila o posilovně do jedenácti, ne o wellness zdarma celou noc. *Reakce:* I'm afraid the spa closes at nine.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Předložky času a místa (`GR-A2-PREPOSITIONS`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`)  
Nápověda: Ověř porozumění: zopakuj čas a místo (until eleven = do jedenácti, on the lower ground floor = v suterénu). Might = možná.  
Vlastní odpověď: Zopakuj, do kolika a kde je posilovna otevřená. Povinné údaje: eleven; nesmí obsahovat: nine|spa|top floor

### Otázka 5 · B1+ · CONV-HOTEL-B1P-02-T4

**Emma:** Exactly. Is there anything else you need in your room?  
*Přesně tak. Potřebujete ještě něco do pokoje?*

- ✓ **Yes, actually. I've forgotten to pack {items} — would it be possible to borrow one?** — Předpřítomný čas pro to, co ti chybí, a zdvořilá žádost o půjčení podle karty. *Reakce:* Of course, we keep a few at reception.
- ✗ **Yes, actually. Could you sell me a new suitcase? Mine is falling apart.** — Kufr nepotřebuješ; na kartě ti chybí {items_cs}. *Reakce:* I'm afraid we don't sell suitcases. Anything else?
- ✗ **No, everything I need is already in the room, thank you.** — Na kartě jsi zapomněl/a {items_cs}. *Reakce:* Great, then you're all set.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Předpřítomný čas pro to, co ti teď chybí (I've forgotten…). Zdvořilá žádost: Would it be possible to borrow …?  
Vlastní odpověď: Požádej o půjčení věci, kterou jsi zapomněl/a. Povinné údaje: {items_word} ; borrow / have / lend / get / need / could / possible / forgot / forgotten; nesmí obsahovat: suitcase; zdvořilý tón

### Otázka 6 · B1+ · CONV-HOTEL-B1P-02-T5

**Emma:** Of course — I'll bring it up with your towels. And would you like a wake-up call tomorrow?  
*Samozřejmě — přinesu vám to spolu s ručníky. A chcete zítra buzení?*

- ✓ **Yes, please. Could you make it {wake}? I'd rather not be late for my train.** — Přijmeš nabídku zdvořilou otázkou s could a čas odpovídá kartě. *Reakce:* No problem at all.
- ✗ **Yes, please. Could you make it {wake_wrong}? I'd like to sleep in a bit.** — Čas buzení nesouhlasí s kartou. *Reakce:* {wake_wrong}? Your card says {wake}, doesn't it?
- ✗ **No, thanks. My phone always wakes me up in the morning — unless the battery dies overnight, of course.** — Na kartě buzení chceš. *Reakce:* Are you sure? It's no trouble.

Teorie: Can a could – schopnost a prosba (`GR-A2-CAN-COULD`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Přijmi nabídku a řekni čas podle karty. I'd rather not … = raději ne…  
Vlastní odpověď: Řekni, v kolik chceš buzení. Povinné údaje: {wake}; nesmí obsahovat: battery

### Otázka 7 · B2+ · CONV-HOTEL-B1P-02-T9

**Emma:** I can put in the call at {wake}. Would you like me to set a second call in case you go back to sleep, or is one call enough?  
*Mohu nastavit buzení na {wake_cs}. Chcete pro případ, že znovu usnete, ještě druhý telefonát, nebo jeden stačí?*

- ✓ **One call at {wake} is enough. Should I need another, I'll let you know.** — Potvrdíš jeden telefonát a podmínku vyjádříš slovosledem Should I need… *Reakce:* Certainly, I'll enter just the one call.
- ✗ **Actually, could you cancel the wake-up call and leave the phone on silent until I've checked out?** — Buzení potřebuješ kvůli vlaku. *Reakce:* I can cancel it if you prefer, but you mentioned a train.
- ✗ **Please set two calls for me, the first at {wake_wrong} and a second one fifteen minutes after that.** — První buzení je v jiném čase, než potřebuješ podle karty. *Reakce:* The first call was meant to be at {wake}.

Teorie: Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Pro případ potřeby lze říct Should I need something… Potvrď jeden telefonát v domluveném čase.  
Vlastní odpověď: Potvrď, že stačí jeden telefonát v čase podle karty. Povinné údaje: one / single / once / just ; {wake}; nesmí obsahovat: {wake_wrong}|cancel

### Otázka 8 · B1+ · CONV-HOTEL-B1P-02-T6

**Emma:** All set — a wake-up call at {wake}. Is there anything else I can do for you this evening?  
*Hotovo — buzení v {wake_cs}. Mohu pro vás dnes večer udělat ještě něco?*

- ✓ **No, that's everything, thank you. I'm sorry for bothering you so late in the evening.** — Zdvořile ukončíš požadavky a omluvíš se za pozdní hodinu — přiměřený tón. *Reakce:* Not at all.
- ✗ **Yes — and next time, please don't forget about my towels!** — Příliš ostrý tón; recepční se už omluvila a ručníky posílá. *Reakce:* Of course. Again, I'm very sorry.
- ✗ **Yes — could you pop out and get me a large pizza from the little place across the street, please?** — Nepřiměřená žádost; recepční nemůže odejít a na kartě nic dalšího nepotřebuješ. *Reakce:* I'm afraid I can't leave reception, sorry.

Teorie: Omluva a její přijetí (`FN-APOLOGY`), Formální a neformální registr, tón (`FN-REGISTER`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Zdvořilé ukončení: That's all, thank you. Omluva za pozdní hodinu: Sorry to bother you so late.  
Vlastní odpověď: Řekni, že už nic nepotřebuješ, a omluv se za pozdní hodinu. Povinné údaje: all / everything / else / fine / thank / thanks; nesmí obsahovat: pizza|next time

### Otázka 9 · B1+ · CONV-HOTEL-B1P-02-T7

**Emma:** Not at all — that's what we're here for. Good night, and sleep well!  
*Vůbec ne — od toho tu jsme. Dobrou noc a dobře se vyspěte!*

- ✓ **Thank you, that's very kind of you. Good night!** — Poděkuješ a rozloučíš se pozdravem na večer. *Reakce:* Good night!
- ✗ **Good morning! See you at breakfast, then.** — Good morning se říká ráno; teď je večer. *Reakce:* Good night, I think you mean!
- ✗ **Thanks. Shall I pay for the extra towels now or when I check out?** — Ručníky navíc se neplatí. *Reakce:* Oh, there's no charge for towels. Good night!

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Na pozdrav na noc odpověz poděkováním a Good night (ne Good morning).  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / night / kind; nesmí obsahovat: morning|pay

## CONV-HOTEL-B1P-03 — Problém na pokoji a výměna pokoje (Hotel)

**Cíl:** Zdvořile nahlas problém na pokoji, požádej o jiný pokoj, vyber vhodný podle karty a domluv pomoc se zavazadlem.  
**Karta cestovatele:** Bydlíš v pokoji {room_no}: {problem_cs}. Půl hodiny se to snažíš opravit. Zítra ráno máš důležitou schůzku, takže chceš jiný pokoj, a to tichý do zahrady. Máš těžký kufr.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Výměna pokoje (`hotel_room_move`)

**Úkol pro AI**

- Nahlas závadu v pokoji {room_no}. (povinné). Podmínka: Report that the {problem_key} is not working in room {room_no}.
- Požádej o výměnu za tichý pokoj. (povinné). Podmínka: Ask to move rooms and say that you need a quiet room.
- Vyber pokoj do zahrady. (povinné). Podmínka: Ask for or choose a room facing the garden.
- Domluv se na pomoci s těžkým kufrem. (navíc). Podmínka: Request or accept help with the heavy suitcase.

**Varianty údajů**

| # | room_no | problem | problem_key | problem_cs |
|---|---|---|---|---|
| 0 | 205 | the air conditioning has stopped working | air conditioning | přestala fungovat klimatizace |
| 1 | 318 | the shower has stopped working | shower | přestala fungovat sprcha |
| 2 | 127 | the heating has broken down | heating | porouchalo se topení |

### Otázka 1 · B2+ · CONV-HOTEL-B1P-03-T1

**Emma:** Good evening. You look a little stressed — how can I help?  
*Dobrý večer. Vypadáte trochu nervózně — jak vám mohu pomoci?*

- ✓ **Good evening. I'm afraid {problem} in room {room_no}, and I've been trying to fix it for half an hour.** — Zdvořilý začátek, problém v předpřítomném čase a předpřítomný průběhový čas pro snahu, která trvá dosud. *Reakce:* Oh dear, I'm sorry to hear that.
- ✗ **Good evening. I'd like to check out early, please — tonight, if possible.** — Neodjíždíš, chceš vyřešit problém a jiný pokoj. *Reakce:* Check out tonight? Is something wrong with the room?
- ✗ **Good evening. I'm afraid I've lost my key card — I think I left it somewhere in the restaurant downstairs.** — Na kartě nemáš ztracenou kartu, ale porouchaný pokoj. *Reakce:* Don't worry, I can make you a new one. Is everything else all right?

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Předpřítomný čas průběhový (present perfect continuous) (`GR-B1-PRESENT-PERFECT-CONTINUOUS`), Stížnost (`FN-COMPLAINT`), Hotel: problémy na pokoji (`VOC-HOTEL-PROBLEMS`)  
Nápověda: Problém, který trvá, se popisuje předpřítomným časem (has stopped working); činnost, která trvá dosud, předpřítomným průběhovým (I've been trying for half an hour).  
Vlastní odpověď: Zdvořile popiš problém na pokoji. Povinné údaje: {problem_key} ; problem / broken / working / work / stopped / cold / fix; nesmí obsahovat: key card|check out

### Otázka 2 · B1+ · CONV-HOTEL-B1P-03-T8

**Emma:** Before I look up the booking, which room are you staying in at the moment?  
*Než vyhledám vaši rezervaci, v kterém pokoji právě bydlíte?*

- ✓ **I'm staying in room {room_no} at the moment.** — Uvedeš číslo stávajícího pokoje z karty. *Reakce:* Thank you, I've got your booking here.
- ✗ **I'm waiting for room 612 to be cleaned. I haven't checked in yet this evening.** — Už bydlíš v pokoji s problémem. Číslo 612 přijde na řadu až při přesunu. *Reakce:* I meant the room you're in now.
- ✗ **I'm only here to meet someone, so I don't have a room number to give you.** — Recepční řeší závadu v tvém stávajícím pokoji. *Reakce:* I need the number of the room with the fault.

Teorie: Přítomný průběhový čas a domluvené plány (`GR-A2-PRESENT-CONTINUOUS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Pro současný dočasný pobyt použij I'm staying in room… a číslo z karty.  
Vlastní odpověď: Uveď stávající číslo pokoje. Povinné údaje: {room_no}

### Otázka 3 · B1+ · CONV-HOTEL-B1P-03-T2

**Emma:** Oh dear, I'm sorry about that. Have you tried switching it off and on again?  
*To je mi líto. Zkoušel/a jste to vypnout a znovu zapnout?*

- ✓ **Yes, I have, but it still doesn't work.** — Krátká odpověď v předpřítomném čase (Yes, I have) a doplnění, že problém trvá. *Reakce:* I see.
- ✗ (gramatická chyba) **Yes, I tried it tomorrow, but it still doesn't work.** — Gramatická chyba: tomorrow (zítra) nejde s minulým časem; správně Yes, I have / I tried it an hour ago. *Reakce:* Tomorrow? You mean you've already tried it?
- ✗ **No, I'd prefer to try it again tomorrow morning, when I'm less tired.** — Zítra ráno máš schůzku, problém chceš vyřešit hned. *Reakce:* Are you sure? It might be a long night.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Hotel: problémy na pokoji (`VOC-HOTEL-PROBLEMS`)  
Nápověda: Na otázku Have you tried…? se krátce odpoví Yes, I have / No, I haven't.  
Vlastní odpověď: Řekni, že jsi to už zkusil/a a stále to nefunguje. Povinné údaje: yes / tried / already / have; nesmí obsahovat: tomorrow

### Otázka 4 · B1+ · CONV-HOTEL-B1P-03-T3

**Emma:** I'm really sorry. I can send someone from maintenance, but it might take an hour or so.  
*Moc se omlouvám. Mohu poslat někoho z údržby, ale může to trvat zhruba hodinu.*

- ✓ **Would it be possible to move to another room instead? I've got an early meeting tomorrow.** — Zdvořilá žádost (Would it be possible…?) a důvod podle karty. *Reakce:* Of course, let me check.
- ✗ **Can you send someone next week, please? I'm too busy at the moment.** — Příští týden už v hotelu nebudeš; problém chceš vyřešit dnes. *Reakce:* Next week? I'm not sure that would help you.
- ✗ **That's fine, I'll just wait in my room for the technician. There's no hurry, I'm not tired at all.** — Na kartě chceš jiný pokoj, protože ráno máš schůzku. *Reakce:* All right, I'll call maintenance.

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Prosby a žádosti (`FN-POLITE-REQUEST`)  
Nápověda: Zdvořilá žádost: Would it be possible to …? / Could I …? Might = možná, může se stát.  
Vlastní odpověď: Zdvořile požádej o jiný pokoj. Povinné údaje: another / different / change / move / new / other ; room / rooms; nesmí obsahovat: wait|next week; zdvořilý tón

### Otázka 5 · B1+ · CONV-HOTEL-B1P-03-T4

**Emma:** Let me check… I've got two rooms available. One is on the second floor, facing the street. The other one is on the sixth floor and faces the garden.  
*Podívám se… Mám dva volné pokoje. Jeden ve druhém patře do ulice, druhý v šestém patře do zahrady.*

- ✓ **I'd prefer the one that faces the garden — it should be quieter.** — Vztažná věta (the one that…) a stupňování quieter; tichý pokoj do zahrady odpovídá kartě. *Reakce:* Good idea.
- ✗ **I'd prefer the one that faces the street, so I can hear what's going on.** — Pokoj do ulice bude hlučný; na kartě chceš tichý do zahrady. *Reakce:* Are you sure? It can be noisy there.
- ✗ **Could I have both rooms for the same price, so that my friends can stay too?** — Potřebuješ jeden pokoj; dva za stejnou cenu je nepřiměřená žádost. *Reakce:* I'm afraid that's not possible.

Teorie: Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`), Stupňování přídavných jmen (`GR-A2-COMPARATIVES`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`)  
Nápověda: Vztažná věta: the one that faces the garden (ten, který vede do zahrady). Quieter = tišší (2. stupeň).  
Vlastní odpověď: Vyber pokoj podle karty a řekni proč. Povinné údaje: garden / sixth / 6; nesmí obsahovat: street|both rooms

### Otázka 6 · B2+ · CONV-HOTEL-B1P-03-T9

**Emma:** The garden room is ready. Once I switch the booking, your old key will stop working. Do you need to collect anything first?  
*Pokoj do zahrady je připravený. Jakmile změním rezervaci, stará karta přestane fungovat. Potřebujete si napřed pro něco dojít?*

- ✓ **What I'd appreciate is a few minutes to collect my suitcase before the old card is deactivated.** — Nejprve si vyzvedneš kufr, než se deaktivuje karta. *Reakce:* Of course. I'll wait before switching the room.
- ✗ **Please cancel the move altogether and leave the suitcase by the street-side window until tomorrow morning.** — Chceš se přesunout do tichého pokoje a vzít si kufr. *Reakce:* The garden room is still available if you want it.
- ✗ **Please deactivate the card first. I'll take the lift straight upstairs and collect the suitcase without it.** — Po deaktivaci se do současného pokoje nedostaneš. *Reakce:* You'd be locked out of the old room.

Teorie: Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Trpný rod (passive) (`GR-B2-PASSIVE`), Prosby a žádosti (`FN-POLITE-REQUEST`), Hotel: pokoj a služby (`VOC-HOTEL-ROOM`)  
Nápověda: Řekni, co potřebuješ udělat před vypnutím karty. What I'd appreciate is… zdůrazní prosbu.  
Vlastní odpověď: Požádej o vyzvednutí kufru před vypnutím staré karty. Povinné údaje: collect / get / take / fetch ; suitcase / luggage / bag ; before / first / keep; nesmí obsahovat: deactivate the card first|cancel the move

### Otázka 7 · B1+ · CONV-HOTEL-B1P-03-T5

**Emma:** Good choice. Do you need any help with your luggage?  
*Dobrá volba. Potřebujete pomoct se zavazadly?*

- ✓ **Yes, please. My suitcase is too heavy to carry upstairs.** — Přijmeš nabídku a použiješ too + přídavné jméno; na kartě máš těžký kufr. *Reakce:* No problem.
- ✗ **No, thanks. My suitcase isn't heavy enough to need any help.** — Na kartě máš těžký kufr, pomoc se hodí. *Reakce:* All right, as you like.
- ✗ **Yes, please. Can you carry my suitcase all the way to the airport?** — Kufr potřebuješ do nového pokoje, ne na letiště. *Reakce:* To the airport? I only meant to your new room.

Teorie: Too a enough (`GR-B1-TOO-ENOUGH`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Nabídky a reakce na ně (`FN-OFFER`)  
Nápověda: Too + přídavné jméno = příliš: too heavy to carry (příliš těžký na nošení).  
Vlastní odpověď: Přijmi pomoc s kufrem a řekni proč. Povinné údaje: yes / please / help / great / thank / thanks ; suitcase / luggage / bag / bags / case; nesmí obsahovat: airport

### Otázka 8 · B1+ · CONV-HOTEL-B1P-03-T6

**Emma:** No problem. Here's your new key card for room 612. Shall I cancel the maintenance request?  
*Žádný problém. Tady je nová karta od pokoje 612. Mám zrušit požadavek na údržbu?*

- ✓ **Yes, please cancel it — I won't need it now.** — Souhlasíš a zdůvodníš (won't need); opravu už nepotřebuješ. *Reakce:* Done.
- ✗ **No, please send them to room 612 as well, just in case.** — V novém pokoji je vše v pořádku, údržba tam nemá co dělat. *Reakce:* Room 612 is fine, though. Are you sure?
- ✗ **Yes, and please cancel my whole booking for tomorrow night too.** — Rezervaci rušit nechceš, jen požadavek na opravu. *Reakce:* Your booking? You mean just the maintenance, I hope!

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Rozhodnutí v okamžiku mluvení: I'll …; zápor won't need = nebudu potřebovat.  
Vlastní odpověď: Řekni, ať požadavek zruší. Povinné údaje: yes / cancel; nesmí obsahovat: booking|reservation|send them

### Otázka 9 · B1+ · CONV-HOTEL-B1P-03-T7

**Emma:** Done. Again, I'm very sorry for the trouble. Is there anything else I can do for you?  
*Hotovo. Ještě jednou se omlouvám za potíže. Mohu pro vás udělat ještě něco?*

- ✓ **No, that's all. Thank you for sorting it out so quickly.** — Přijmeš omluvu a poděkuješ; přiměřený zdvořilý tón. *Reakce:* You're welcome. Sleep well!
- ✗ **Yes, I'd like a refund for the whole stay, to be honest.** — Přehnaný požadavek — problém byl vyřešen hned. *Reakce:* I'm afraid I can't do that, but I can ask the manager tomorrow.
- ✗ **No. And next time, please check the rooms before guests arrive!** — Příliš ostrý tón; problém už je vyřešený. *Reakce:* I understand. I'm sorry again.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Omluva a její přijetí (`FN-APOLOGY`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Přijmi omluvu klidně a poděkuj. Příliš ostrá věta nebo přehnaný požadavek se v hotelu nehodí.  
Vlastní odpověď: Poděkuj a ukonči rozhovor. Povinné údaje: thank / thanks / all / fine; nesmí obsahovat: refund|next time

## CONV-HOTEL-B2P-01 — Pozdní odjezd, odpuštění poplatku a úschova zavazadel (Hotel)

**Cíl:** Diplomaticky požádej o pozdní odjezd, vyjednej odpuštění poplatku jako pravidelný host, nech si uschovat zavazadla a zdvořile odmítni taxi.  
**Karta cestovatele:** Dnes odjíždíš, vlak jede v {train_cs}. Chceš pozdní odjezd do {late_cs}. Jsi tu letos už potřetí, tak zkusíš požádat o odpuštění poplatku 20 £. Pak chceš nechat zavazadla v úschovně do {pickup_cs}. Na nádraží půjdeš pěšky.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Odjezd a úschova (`hotel_checkout`)

**Úkol pro AI**

- Domluv pozdní odjezd do {late_cs}. (povinné). Podmínka: Request late checkout at {late}, not an earlier or later time.
- Požádej o odpuštění poplatku při třetím pobytu. (povinné). Podmínka: Politely request a fee waiver and give the third stay this year as the reason.
- Požádej o úschovu zavazadel do {pickup_cs}. (povinné). Podmínka: Request hotel luggage storage until {pickup}.
- Odmítni taxi a řekni, že půjdeš pěšky. (navíc). Podmínka: Decline a taxi politely and say that you will walk to the station.

**Varianty údajů**

| # | late | late_cs | late_wrong | pickup | pickup_cs | train | train_cs |
|---|---|---|---|---|---|---|---|
| 0 | one o'clock | 13:00 | four o'clock | four o'clock | 16:00 | five o'clock | 17:00 |
| 1 | half past twelve | 12:30 | three o'clock | five o'clock | 17:00 | six o'clock | 18:00 |
| 2 | two o'clock | 14:00 | five o'clock | half past three | 15:30 | half past four | 16:30 |

### Otázka 1 · B2+ · CONV-HOTEL-B2P-01-T1

**Emma:** Good morning! Are you checking out, or is there anything I can help you with first?  
*Dobré ráno! Odhlašujete se, nebo vám mohu nejdřív s něčím pomoci?*

- ✓ **Good morning. Not quite yet — I was wondering whether it might be possible to have a late check-out today.** — Diplomatická žádost (I was wondering whether…) o pozdní odjezd podle karty. *Reakce:* Let me see what I can do.
- ✗ **Good morning. Yes, here's my key card — I'm leaving right now, so I won't need the room.** — Odejít hned nechceš; chceš pozdní odjezd. *Reakce:* Oh, already? All right.
- ✗ **Good morning. I'd like to stay three more nights, if there's a room available.** — Další noci nechceš, dnes odjíždíš. *Reakce:* Three more nights? Let me check.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Diplomatická žádost minulým časem: I was wondering whether it might be possible to … (Zajímalo by mě, jestli by bylo možné…).  
Vlastní odpověď: Diplomaticky požádej o pozdní odjezd. Povinné údaje: late / later ; check out / checkout / leave / stay; nesmí obsahovat: nights|leaving now

### Otázka 2 · B1+ · CONV-HOTEL-B2P-01-T9

**Emma:** Let me find your booking. Are you leaving today or tomorrow?  
*Vyhledám vaši rezervaci. Odjíždíte dnes, nebo zítra?*

- ✓ **I'm leaving today. I'd just like a little more time.** — Potvrdíš dnešní odjezd a potřebu pozdního odhlášení. *Reakce:* All right. Let's see what we can do.
- ✗ **I'm checking in today and staying until the end of the week, if you still have space.** — Už v hotelu bydlíš a řešíš odjezd. *Reakce:* We've already checked you in. It's your departure I need.
- ✗ **I'm leaving tomorrow afternoon, so there's no need to do anything about my room this morning.** — Karta uvádí odjezd dnes. *Reakce:* Your booking shows a departure today.

Teorie: Přítomný průběhový čas a domluvené plány (`GR-A2-PRESENT-CONTINUOUS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Dnešní domluvený odjezd můžeš vyjádřit jako I'm leaving today.  
Vlastní odpověď: Potvrď, že odjíždíš dnes. Povinné údaje: today / this afternoon / this evening; nesmí obsahovat: tomorrow|checking in|next week

### Otázka 3 · B2+ · CONV-HOTEL-B2P-01-T2

**Emma:** Check-out is normally at eleven, but we can sometimes be a little flexible if the room isn't needed straight away. What time did you have in mind?  
*Odjezd je běžně v jedenáct, ale někdy můžeme být trochu flexibilní, pokud pokoj hned nepotřebujeme. Na kolik jste myslel/a?*

- ✓ **Would {late} be at all possible? My train doesn't leave until {train}, so I'd rather not wait at the station for hours.** — Navrhneš čas z karty a přesvědčivě ho zdůvodníš (doesn't leave until, I'd rather not). *Reakce:* Let me check the bookings.
- ✗ **Would {late_wrong} be all right? I don't really mind missing the next train.** — Čas nesouhlasí s kartou. *Reakce:* {late_wrong}? That's very late. Your card says {late}, doesn't it?
- ✗ **I'm thinking of eleven o'clock in the morning, the normal check-out time.** — Jedenáct je běžný odjezd; chceš později. *Reakce:* That's the normal time, so no problem.

Teorie: Čísla, časy a data (`VOC-NUMBERS-TIMES`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Navrhni čas a zdůvodni ho: Would one o'clock be at all possible? My train doesn't leave until … (vlak jede až v…).  
Vlastní odpověď: Navrhni čas pozdního odjezdu a zdůvodni ho. Povinné údaje: {late}; nesmí obsahovat: eleven

### Otázka 4 · B2+ · CONV-HOTEL-B2P-01-T3

**Emma:** That's possible, although late check-out until {late} normally costs twenty pounds.  
*To je možné, i když pozdní odjezd do {late_cs} běžně stojí dvacet liber.*

- ✓ **I see. Given that this is my third stay with you this year, would you be willing to waive the fee?** — Zdvořilé vyjednávání s důvodem z karty (Given that…, would you be willing to…). *Reakce:* That's a fair point.
- ✗ **Fine, but I'll only pay it next month, when my salary comes in.** — Platí se při odjezdu, ne příští měsíc. *Reakce:* I'm afraid it has to be paid today.
- ✗ **Twenty pounds? That's daylight robbery — I'm not paying a penny.** — Útočný tón; vyjednává se zdvořile. *Reakce:* I understand, but that's our standard fee.

Teorie: Vyjednávání (`FN-NEGOTIATION`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Hotel: účet, poplatky a storno (`VOC-HOTEL-BILL`)  
Nápověda: Vyjednávání: připomeň důvod a zdvořile požádej: Given that …, would you be willing to waive the fee? (Vzhledem k tomu, že…, odpustil/a byste poplatek?)  
Vlastní odpověď: Zdvořile požádej o odpuštění poplatku a zdůvodni to. Povinné údaje: waive / free / charge / fee / discount / pay ; stay / stayed / regular / third / loyal / times / guest; nesmí obsahovat: robbery|penny|next month; zdvořilý tón

### Otázka 5 · B2+ · CONV-HOTEL-B2P-01-T4

**Emma:** Since you're one of our regular guests, I'm happy to waive it this time.  
*Protože jste náš pravidelný host, tentokrát vám ho ráda odpustím.*

- ✓ **Thank you — what I really appreciate is how flexible you've always been with me.** — Vytýkací věta (What I really appreciate is…) zdůrazní poděkování; přiměřený tón. *Reakce:* It's our pleasure.
- ✗ **Great. Could you waive the price of last night's room as well, while you're at it?** — Přehnaný požadavek nad rámec karty. *Reakce:* I'm afraid that's not something I can do.
- ✗ **About time. You should have offered it before I had to ask.** — Nevděčný tón poté, co ti hotel vyšel vstříc. *Reakce:* I see. Well, it's done now.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Vytýkací věta zdůrazní, za co děkuješ: What I really appreciate is … (Čeho si opravdu vážím, je…).  
Vlastní odpověď: Poděkuj za vstřícnost. Povinné údaje: thank / thanks / appreciate / grateful / kind / generous; nesmí obsahovat: about time|last night

### Otázka 6 · B2+ · CONV-HOTEL-B2P-01-T5

**Emma:** You're welcome — it's the least we can do for a regular guest. Is there anything else I can help you with before you go?  
*Není zač — pro pravidelného hosta je to to nejmenší. Mohu vám ještě s něčím pomoci, než odejdete?*

- ✓ **Just one more thing: should I need to leave my luggage here until {pickup}, would that be a problem?** — Inverze se should (= kdybych…) a úschova zavazadel do času z karty. *Reakce:* Not at all.
- ✗ **Just one more thing: could you have my luggage sent to the station instead?** — Zavazadla chceš nechat v hotelu a vyzvednout si je sám/sama. *Reakce:* I'm afraid we don't offer that.
- ✗ (gramatická chyba) **Just one more thing: should I needed to leave my luggage here until {pickup}, would that be a problem?** — Gramatická chyba: po should v inverzi stojí základní tvar — should I need, ne should I needed. *Reakce:* Your luggage until {pickup}? Not at all.

Teorie: Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Zdvořilá podmínka s inverzí: Should I need to … , would that be a problem? (Kdybych potřeboval/a…). Po should stojí základní tvar.  
Vlastní odpověď: Zeptej se, jestli můžeš nechat zavazadla v hotelu do odpoledne. Povinné údaje: luggage / bags / suitcase / suitcases / cases / bag ; leave / store / keep; nesmí obsahovat: station

### Otázka 7 · B2+ · CONV-HOTEL-B2P-01-T6

**Emma:** Not at all. We have a luggage room next to reception, and it's free for guests.  
*Vůbec ne. Úschovnu máme vedle recepce a pro hosty je zdarma.*

- ✓ **Wonderful. Do you happen to know whether there'll be someone at reception at {pickup}?** — Nepřímá otázka (Do you happen to know whether…) se správným slovosledem; zavazadla si vyzvedneš. *Reakce:* Yes, don't worry.
- ✗ **Great. And how much does it cost per bag, roughly?** — Recepční právě řekla, že je to zdarma. *Reakce:* As I said, it's free for guests.
- ✗ **Great. Do you know if the railway station is anywhere near the airport?** — Na letiště nejedeš; jdeš pěšky na nádraží. *Reakce:* I'm not sure. Do you need anything else?

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Will a going to (`GR-B1-WILL-GOING-TO`)  
Nápověda: Nepřímá otázka: Do you happen to know whether …? (Nevíte náhodou, jestli…?) — slovosled jako v oznamovací větě.  
Vlastní odpověď: Zeptej se nepřímo, jestli tam někdo bude, až si přijdeš pro zavazadla. Povinné údaje: someone / anyone / somebody / reception / open / staff ; {pickup}; nesmí obsahovat: cost|airport

### Otázka 8 · B2+ · CONV-HOTEL-B2P-01-T10

**Emma:** I'll give you a claim ticket when you leave your bags. Suppose the train time changed again. How would you arrange an earlier collection?  
*Až necháte zavazadla v úschovně, dostanete lístek. Představte si, že se čas vlaku znovu změní. Jak si domluvíte dřívější vyzvednutí?*

- ✓ **If my train were brought forward, could I collect my bags earlier by showing the ticket at reception?** — Druhý kondicionál popisuje možný plán. U recepce předložíš lístek. *Reakce:* Certainly, just come back to the desk with it.
- ✗ **I'd leave the ticket in the room and go straight into the luggage store on my own, without telling anyone.** — Lístek budeš potřebovat při vyzvednutí. *Reakce:* Please keep it with you and come to reception.
- ✗ **If the train time changed, I'd give the ticket to the taxi driver and ask them to collect my bags without coming to reception myself.** — Karta uvádí cestu pěšky a lístek máš předložit u recepce. *Reakce:* The quickest way is to show us the ticket yourself.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Hypotetická změna času: If my train were brought forward, could I…? Zmiň lístek u recepce.  
Vlastní odpověď: Zeptej se na dřívější vyzvednutí zavazadel s lístkem u recepce. Povinné údaje: earlier / early / sooner ; ticket / receipt ; reception / desk; nesmí obsahovat: taxi driver|on my own|leave the ticket

### Otázka 9 · B2+ · CONV-HOTEL-B2P-01-T7

**Emma:** Yes, reception is staffed around the clock. Just show this ticket when you come back.  
*Ano, recepce funguje nonstop. Až se vrátíte, ukažte tento lístek.*

- ✓ **Perfect. I'll keep the ticket in my wallet so that I don't lose it.** — Rozhodnutí s will a důvod; lístek budeš potřebovat. *Reakce:* Good idea.
- ✗ **I don't need a ticket — I'm sure I'll recognise my bags.** — Bez lístku zavazadla nevydají. *Reakce:* I'm afraid you'll need it.
- ✗ **Perfect. I'll give the ticket back to you now, so you can keep it safe for me.** — Lístek potřebuješ při vyzvednutí. *Reakce:* Oh no, keep it, please — you'll need it later.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: I'll … = rozhodnutí teď (I'll keep the ticket). So that I don't lose it = abych ho neztratil/a.  
Vlastní odpověď: Řekni, že si lístek schováš. Povinné údaje: ticket ; keep / take / have / put; nesmí obsahovat: give|don't need

### Otázka 10 · B1+ · CONV-HOTEL-B2P-01-T8

**Emma:** Would you like me to call a taxi for you later, or will you be making your own way to the station?  
*Mám vám později zavolat taxi, nebo se na nádraží dostanete sám/sama?*

- ✓ **That's kind of you, but I'm going to walk — the station isn't far, and I could do with some fresh air.** — Zdvořile odmítneš, řekneš předem rozhodnutý plán (going to) a použiješ ustálené spojení could do with; na nádraží jdeš pěšky. *Reakce:* Of course. Have a good journey!
- ✗ **No, thank you. I'm going to drive my own car to the station.** — Auto na kartě nemáš; jdeš pěšky. *Reakce:* Oh, I didn't know you had a car.
- ✗ **Yes, please. Call a taxi to the airport for {pickup}, and make it a big one.** — Na letiště nejedeš a taxi nepotřebuješ. *Reakce:* To the airport? Your card says the station.

Teorie: Going to – záměr a plán (`GR-A2-GOING-TO`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Nabídky a reakce na ně (`FN-OFFER`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`)  
Nápověda: Zdvořile odmítni a řekni svůj plán s going to (už rozhodnuto): That's kind of you, but I'm going to walk. I could do with some fresh air = přišel by mi vhod čerstvý vzduch.  
Vlastní odpověď: Odmítni taxi a řekni, jak se dostaneš na nádraží. Povinné údaje: walk / walking / foot; nesmí obsahovat: taxi to|airport|car|drive

## CONV-HOTEL-B2P-02 — Reklamace účtu a vyjednání náhrady (Hotel)

**Cíl:** Diplomaticky reklamuj neoprávněnou položku na účtu a vyjednej přiměřenou náhradu za potíže během pobytu.  
**Karta cestovatele:** Na účtu je položka „{charge_cs}“ ({amount_cs}), kterou jsi nečerpal/a — v úterý večer jsi byl/a na koncertě. Během pobytu jsi měl/a problém: {issue_cs}; hned první den jsi to nahlásil/a a ujistili tě, že to do rána vyřeší. Chceš položku odečíst a jako náhradu {wish_cs}.  
**Postava:** Oliver — Duty Manager  
**Výchozí stanoviště:** Stolek vedoucího směny (`hotel_billing`)

**Úkol pro AI**

- Reklamuj položku na účtu ({charge_cs}). (povinné). Podmínka: Dispute the charge for {charge_key} as something you did not order or use.
- Vysvětli, že jsi byl/a v úterý večer na koncertě. (povinné). Podmínka: Explain why the disputed charge cannot be yours: you were at a concert on Tuesday evening.
- Popiš druhý problém ({issue_cs}). (povinné). Podmínka: Report the second complaint involving {issue_key}.
- Navrhni náhradu podle karty ({wish_cs}). (povinné). Podmínka: Diplomatically ask for the specific remedy indicated by {wish_key}.
- Poděkuj za řešení reklamace. (navíc). Podmínka: Thank the receptionist for dealing with the complaint.

**Varianty údajů**

| # | charge | charge_key | charge_cs | amount_cs | issue | issue_key | issue_cs | wish | wish_key | wish_cs |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | two dinners in the restaurant | dinner|dinners | dvě večeře v restauraci | 60 £ | the noisy building work next door | building|noise|noisy | hlučná stavba vedle hotelu | a discount on last night's room | discount | slevu na poslední noc |
| 1 | a minibar bill | minibar | účet za minibar | 45 £ | the broken lift | lift|elevator | porouchaný výtah | free breakfast for the whole stay | breakfast | snídani zdarma za celý pobyt |
| 2 | a spa treatment | spa|treatment | procedura ve spa | 70 £ | the lack of hot water | hot water|water | chybějící teplá voda | a partial refund | refund | částečné vrácení peněz |

### Otázka 1 · B2+ · CONV-HOTEL-B2P-02-T1

**Oliver:** Good morning. I'm Oliver, the duty manager. I understand there's a problem with your bill?  
*Dobré ráno. Jsem Oliver, službu konající manažer. Prý je problém s vaším účtem?*

- ✓ **Good morning. Yes — I'm afraid there seems to be a charge for {charge} that I don't recognise.** — Diplomatická formulace (I'm afraid, there seems to be) a přesná položka z karty. *Reakce:* I see. Let me have a look.
- ✗ **Yes. Your hotel has stolen money from my card, and I want it back.** — Obviňující a nepřiměřený tón; jde o chybu v účtu, ne o krádež. *Reakce:* That's a serious accusation. Let's look at the bill calmly.
- ✗ **Yes, the bill is fine — I just wanted to say hello.** — Na kartě máš na účtu chybnou položku. *Reakce:* Oh! Well, hello. So there's no problem?

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Stížnost (`FN-COMPLAINT`), Hotel: účet, poplatky a storno (`VOC-HOTEL-BILL`)  
Nápověda: Diplomatická stížnost: I'm afraid there seems to be … (zdá se, že…). Neobviňuj, popiš fakta.  
Vlastní odpověď: Diplomaticky řekni, jaká položka na účtu nesouhlasí. Povinné údaje: charge / charged / bill / item / payment ; {charge_key}; nesmí obsahovat: stolen|steal|thief; zdvořilý tón

### Otázka 2 · B2+ · CONV-HOTEL-B2P-02-T2

**Oliver:** I see. I'd like to get to the bottom of this — could you tell me when the charge was made, according to the bill?  
*Rozumím. Chci se tomu dostat na kloub — můžete mi říct, kdy byla položka podle účtu zaúčtována?*

- ✓ **According to the bill, it was added on Tuesday evening — which is odd, because I was at a concert all night.** — Trpný rod (was added) a fakt z karty, který položku vyvrací. *Reakce:* That's useful, thank you.
- ✗ **I don't remember, and frankly I don't see why that should matter — just take it off my bill and let's move on, please.** — Nepomůžeš vyřešit problém a tón je neochotný. *Reakce:* I understand you're frustrated, but the date would really help.
- ✗ (gramatická chyba) **According to the bill, it was add on Tuesday evening — which is odd, because I was at a concert all night.** — Gramatická chyba: trpný rod potřebuje příčestí minulé — was added, ne was add. *Reakce:* On Tuesday evening, I see.

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Hotel: účet, poplatky a storno (`VOC-HOTEL-BILL`)  
Nápověda: Trpný rod: it was added (byla připsána) = be + příčestí minulé (3. tvar slovesa).  
Vlastní odpověď: Řekni, kdy byla položka připsána a proč nemohla být tvoje. Povinné údaje: tuesday; nesmí obsahovat: matter|friday

### Otázka 3 · B1+ · CONV-HOTEL-B2P-02-T9

**Oliver:** Shall I look for that one item from Tuesday or go through the whole week's bill first?  
*Mám vyhledat tu jednu úterní položku, nebo nejprve projít účet za celý týden?*

- ✓ **The Tuesday item for {charge}, please. That's the one I queried.** — Určíš položku, u níž nesedí platba. *Reakce:* All right, I'll look up the original entry.
- ✗ **I'd like you to review the cost of every night first. We can talk about Tuesday when that's finished.** — Potřebuješ prověřit konkrétní položku za službu. *Reakce:* Let's start with the charge you've pointed out.
- ✗ **Please check Monday's room rate instead. I think that rate changed when I arrived in the evening.** — Nesrovnalost se týká úterní služby, ne pondělní ceny pokoje. *Reakce:* The item you showed me was from Tuesday.

Teorie: Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Zopakuj položku z karty a den, kdy byla podle účtu připsaná.  
Vlastní odpověď: Urči, že se má prověřit úterní položka podle karty. Povinné údaje: tuesday ; {charge_key}; nesmí obsahovat: monday|whole bill|every night

### Otázka 4 · B2+ · CONV-HOTEL-B2P-02-T3

**Oliver:** Thank you. It may have been entered under the wrong room number. Let me look into it.  
*Děkuji. Možná byla zapsána pod špatné číslo pokoje. Prověřím to.*

- ✓ **That would make sense — it must have been somebody else's order.** — Modální sloveso dedukce (must have been) a souhlas s vysvětlením. *Reakce:* Quite possibly.
- ✗ **That can't be right — somebody at your hotel must have done it on purpose to me.** — Obviňování bez důkazu; manažer chybu prověřuje. *Reakce:* I assure you it wasn't on purpose.
- ✗ **So I have to pay it anyway, even if it isn't mine?** — Manažer naznačil chybu v čísle pokoje, platit nemusíš. *Reakce:* Not if it isn't yours, no.

Teorie: Modální slovesa dedukce (must have, can't have) (`GR-B2-MODALS-DEDUCTION`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Dedukce o minulosti: must have + příčestí (určitě…), can't have + příčestí (nemohl/a…).  
Vlastní odpověď: Souhlas s vysvětlením chyby. Povinné údaje: must / mistake / wrong / someone / somebody / another / other / sense; nesmí obsahovat: purpose|pay it anyway

### Otázka 5 · B2+ · CONV-HOTEL-B2P-02-T4

**Oliver:** You're right — it belongs to another room. I've removed it from your bill. My apologies.  
*Máte pravdu, patří jinému pokoji. Odebral jsem ji z vašeho účtu. Omlouvám se.*

- ✓ **Thank you. While we're talking, I should mention that {issue} made it quite hard to sleep.** — Věcně a zdvořile připojíš druhý problém z karty. *Reakce:* I'm sorry to hear that.
- ✗ **Fine. Then I'll just pay and go, and that will be the end of it.** — Na kartě chceš kvůli potížím náhradu, nenecháš to být. *Reakce:* Of course. Have a safe journey.
- ✗ **Thank you. Also, everything else was absolutely perfect.** — Na kartě máš ještě problém během pobytu. *Reakce:* I'm glad to hear it!

Teorie: Stížnost (`FN-COMPLAINT`), Formální a neformální registr, tón (`FN-REGISTER`), Hotel: problémy na pokoji (`VOC-HOTEL-PROBLEMS`)  
Nápověda: Druhou stížnost uveď věcně a zdvořile: While we're talking, I should mention that…  
Vlastní odpověď: Zmiň druhý problém během pobytu. Povinné údaje: {issue_key} ; sleep / hard / difficult / problem / disturb / disturbed / annoying; nesmí obsahovat: absolutely perfect|pay and go

### Otázka 6 · B2+ · CONV-HOTEL-B2P-02-T5

**Oliver:** I'm sorry to hear that — that's certainly not the experience we want our guests to have. Did you report it during your stay?  
*To mě mrzí — takovou zkušenost u nás hosté rozhodně mít nemají. Nahlásil/a jste to během pobytu?*

- ✓ **Yes — I mentioned it to the receptionist on my first day, and I was assured it would be sorted out by the following morning.** — Nepřímá řeč s trpným rodem (I was assured it would be…) a fakt z karty. *Reakce:* I see. That really shouldn't have happened.
- ✗ **No, I didn't report it to anyone — I didn't think it was worth it.** — Na kartě jsi to nahlásil/a hned první den. *Reakce:* Then we couldn't have known, I'm afraid.
- ✗ **Yes, and I told her that I would never come back to such a terrible hotel.** — Nepřiměřené a nepravdivé; na kartě jsi jen problém nahlásil/a. *Reakce:* I'm sorry you felt that way.

Teorie: Nepřímá řeč (reported speech) (`GR-B2-REPORTED-SPEECH`), Trpný rod (passive) (`GR-B2-PASSIVE`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Nepřímá řeč s trpným rodem: I was assured (that) it would be sorted out (ujistili mě, že to vyřeší; will → would).  
Vlastní odpověď: Řekni, že jsi to nahlásil/a a co ti slíbili. Povinné údaje: yes / reported / mentioned / told / said / assured; nesmí obsahovat: never come back|didn't report|anyone

### Otázka 7 · B2+ · CONV-HOTEL-B2P-02-T6

**Oliver:** In that case, and by way of an apology, I'd like to offer you a free dinner in our restaurant on your next visit.  
*V tom případě vám jako omluvu chci nabídnout večeři zdarma v naší restauraci při příští návštěvě.*

- ✓ **That's kind of you, but since I don't live nearby, would you consider {wish} instead?** — Zdvořile odmítneš a navrhneš náhradu z karty (would you consider…). *Reakce:* Let me see what I can do.
- ✗ **That's not enough. I want my money back right now!** — Útočný tón; vyjednává se zdvořile. *Reakce:* I'm trying to help.
- ✗ **Thank you — a free dinner next time is perfect.** — Na kartě chceš jinou náhradu; přijetí první nabídky neodpovídá. *Reakce:* Wonderful. I'll make a note of it.

Teorie: Vyjednávání (`FN-NEGOTIATION`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`)  
Nápověda: Vyjednávání: poděkuj za nabídku a navrhni jinou: That's kind of you, but would you consider … instead?  
Vlastní odpověď: Zdvořile navrhni jinou náhradu. Povinné údaje: {wish_key} ; instead / rather / possible / consider / could / would / prefer; nesmí obsahovat: money back right now|perfect

### Otázka 8 · B2+ · CONV-HOTEL-B2P-02-T10

**Oliver:** Before I make that change, would you like me to apply it to today's bill or make a note for a future visit?  
*Než změnu provedu, chcete ji promítnout do dnešního účtu, nebo ji poznamenat pro budoucí návštěvu?*

- ✓ **What would suit me best is {wish} on today's bill, as I don't know when I'll be back.** — Zopakuješ, jakou náhradu chceš, a požádáš o její promítnutí hned. *Reakce:* I understand. Let's deal with it while you're here.
- ✗ **Please make a note for my next visit. There's no need to make any allowance on today's bill.** — Nemáš jistotu, že se brzy vrátíš. Náhradu chceš za tento pobyt. *Reakce:* I can make the adjustment today if that helps.
- ✗ **Please put the original charge for {charge} back on the bill. I'd rather pay it now and accept a free dinner later.** — Chybná položka už byla odečtena a nabídka večeře pro tebe není vhodná. *Reakce:* That item belongs to another room, so it stays off.

Teorie: Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Vyjednávání (`FN-NEGOTIATION`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`)  
Nápověda: Vyslov prioritu pomocí What would suit me best is… Karta říká, jaká má být náhrada.  
Vlastní odpověď: Požádej o domluvenou náhradu na dnešním účtu. Povinné údaje: {wish_key} ; today / current / now / this bill; nesmí obsahovat: next visit|free dinner|put the original

### Otázka 9 · B2+ · CONV-HOTEL-B2P-02-T7

**Oliver:** I understand. If I could offer you {wish}, would that settle the matter?  
*Rozumím. Kdybych vám nabídl {wish_cs}, byla by tím věc vyřízená?*

- ✓ **It would, yes. Had it been fixed when I first reported it, I wouldn't even have mentioned it.** — Souhlas a inverze ve třetím kondicionálu (Had it been fixed…, I wouldn't have…) — formální, ale zdvořilé. *Reakce:* That's fair. I'm glad we could resolve it.
- ✗ **Only if you also gave me two free nights and an upgrade next time.** — Přehnaný požadavek nad rámec karty. *Reakce:* I'm afraid that's not possible.
- ✗ **No, I'd still like to complain to a newspaper and to the hotel's owner.** — Náhradu z karty dostáváš, není důvod eskalovat. *Reakce:* That's your choice, of course.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Třetí kondicionál (nesplněná minulost) (`GR-B2-THIRD-CONDITIONAL`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Inverze ve třetím kondicionálu: Had it been fixed …, I wouldn't have … (Kdyby to bylo opraveno…, nemusel/a bych…) — formálnější než If it had been fixed.  
Vlastní odpověď: Přijmi náhradu. Povinné údaje: yes / satisfied / happy / fine / deal / great / perfect / would / settle; nesmí obsahovat: newspaper|two free nights

### Otázka 10 · B1+ · CONV-HOTEL-B2P-02-T8

**Oliver:** Then that's settled. I've applied it, and here's your corrected bill. Is there anything else?  
*Tím je to vyřízené. Uplatnil jsem to a tady je opravený účet. Ještě něco?*

- ✓ **No, that's everything. I really appreciate how promptly you've dealt with it.** — Frázové sloveso deal with a zdvořilé poděkování na konci. *Reakce:* My pleasure. Have a good trip.
- ✗ **No. It's about time somebody got something right here.** — Sarkastický tón po vyřešené stížnosti. *Reakce:* I'm sorry it took so long.
- ✗ **Yes — could you also take the whole room price off the bill, just to be fair?** — Nepřiměřený požadavek; dohoda už platí. *Reakce:* I'm afraid we agreed on the compensation already.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Frázové sloveso deal with = vyřídit. Poděkování na úrovni B2+: I really appreciate how promptly you've dealt with it.  
Vlastní odpověď: Poděkuj a ukonči rozhovor. Povinné údaje: thank / thanks / appreciate / grateful / everything; nesmí obsahovat: about time|room price

## CONV-HOTEL-B2P-03 — Změna rezervace kvůli zrušenému letu (Hotel)

**Cíl:** Prodluž pobyt kvůli zrušenému letu, zjisti podmínky storna a vyber pružnou sazbu, aby šla noc zrušit zdarma.  
**Karta cestovatele:** Tvůj let domů byl zrušen. Potřebuješ prodloužit pobyt o {extra_cs}. Tvoje rezervace je bez možnosti storna. Kdyby ti aerolinka zítra našla dřívější let, chceš noc zrušit zdarma. Aerolinka slíbila, že se ozve do večera.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Rezervace a prodloužení pobytu (`hotel_reservations`)

**Úkol pro AI**

- Kvůli zrušenému letu požádej o prodloužení o {extra_cs}. (povinné). Podmínka: Explain the cancelled flight and ask to extend the stay by {extra_nights}.
- Zeptej se na sazbu se stornem zdarma. (povinné). Podmínka: Ask how to cancel without a fee if the airline finds an earlier flight.
- Potvrď {extra_cs} v pružné sazbě. (povinné). Podmínka: Confirm {extra_nights} on the flexible rate.
- Uveď, kdy se má aerolinka ozvat. (navíc). Podmínka: Say the airline promised to call back by this evening.

**Varianty údajů**

| # | extra | extra_nights | extra_cs | wrong_nights |
|---|---|---|---|---|
| 0 | one | one more night | jednu noc | two more nights |
| 1 | two | two more nights | dvě noci | three more nights |
| 2 | one | one more night | jednu noc | two more nights |

### Otázka 1 · B2+ · CONV-HOTEL-B2P-03-T1

**Emma:** Good afternoon. You look a little worried — is everything all right, or has something gone wrong with your travel plans?  
*Dobré odpoledne. Vypadáte trochu ustaraně — je všechno v pořádku, nebo se vám něco pokazilo v cestovních plánech?*

- ✓ **Not really. My flight home has been cancelled, so I'd like to extend my stay by {extra_nights}.** — Trpný rod (has been cancelled) a jasná žádost o prodloužení podle karty. *Reakce:* Oh no, I'm sorry to hear that.
- ✗ (gramatická chyba) **Not really. My flight home has cancelled, so I'd like to extend my stay by {extra_nights}.** — Gramatická chyba: let nezrušil sám sebe — trpný rod has been cancelled. *Reakce:* I'm sorry — your flight has been cancelled?
- ✗ **Yes, everything's fine, thanks. I'm checking out now and heading straight to the airport for my flight home.** — Odjet nemůžeš, let byl zrušen. *Reakce:* Oh, all right. Have a safe trip!

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Trpný rod: My flight has been cancelled (let byl zrušen). Extend my stay = prodloužit pobyt.  
Vlastní odpověď: Řekni, že let byl zrušen a chceš prodloužit pobyt. Povinné údaje: cancelled / canceled / cancel ; extend / stay / longer / extra / another / more; nesmí obsahovat: checking out

### Otázka 2 · B1+ · CONV-HOTEL-B2P-03-T9

**Emma:** Are you still using your room, or have you already checked out?  
*Ještě máte svůj pokoj, nebo už jste se odhlásil/a?*

- ✓ **I'm still in my room. Could I keep it a little longer?** — Potvrdíš, že pokoj pořád máš a chceš ho na delší dobu. *Reakce:* I'll see whether it's available.
- ✗ **I haven't booked a room at this hotel yet. I'd just like the number for the airline desk before I go.** — Rezervaci už máš. Potřebuješ domluvit její prodloužení. *Reakce:* Let's see if you can stay where you are.
- ✗ **I checked out this morning and collected my bags. I'm here to ask where to find the bus stop.** — Podle situace se ještě vracíš do pokoje a chceš prodloužení. *Reakce:* I thought you wanted to extend your stay.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Přítomný průběhový čas popíše, že dočasně stále bydlíš na pokoji. Použij still.  
Vlastní odpověď: Potvrď, že stávající pokoj ještě využíváš. Povinné údaje: still / keep / using / staying ; room; nesmí obsahovat: checked out|bus stop|haven't booked

### Otázka 3 · B2+ · CONV-HOTEL-B2P-03-T2

**Emma:** I'm sorry to hear that. Let me see… Yes, your room is available. However, your booking is non-refundable.  
*To mě mrzí. Podívám se… Ano, váš pokoj je volný. Vaše rezervace je ale nevratná.*

- ✓ **I see. Does that mean the extra night would be non-refundable as well?** — Ověříš, jestli podmínky platí i pro novou noc — přesně to potřebuješ vědět. *Reakce:* Not necessarily.
- ✗ **I see. In that case I'll sleep at the airport tonight instead of paying for a room.** — Pokoj je volný a prodloužit chceš. *Reakce:* There's no need for that!
- ✗ **Great, so I can cancel everything for free.** — Opak: nevratná znamená bez vrácení peněz. *Reakce:* I'm afraid not — it's non-refundable.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: účet, poplatky a storno (`VOC-HOTEL-BILL`)  
Nápověda: Ověř podmínky: Does that mean …? (Znamená to, že …?) Non-refundable = nevratná, bez storna.  
Vlastní odpověď: Ověř, jestli i nová noc bude nevratná. Povinné údaje: refundable / nonrefundable / refund / cancel / money back ; extra / new / additional / night / nights; nesmí obsahovat: free|airport

### Otázka 4 · B2+ · CONV-HOTEL-B2P-03-T3

**Emma:** Not necessarily. For extensions we can offer our flexible rate, which is ten pounds more per night.  
*Ne nutně. Pro prodloužení vám můžeme nabídnout pružnou sazbu, která je o deset liber dražší za noc.*

- ✓ **If I chose the flexible rate, would I be able to cancel without a fee?** — Druhý kondicionál (If I chose…, would I…) a ověření storna, které potřebuješ. *Reakce:* Yes, you would.
- ✗ **Ten pounds more? Forget it, that's ridiculous.** — Hrubý tón; pružná sazba je to, co podle karty chceš. *Reakce:* It's our standard flexible rate, I'm afraid.
- ✗ **If I chose the flexible rate, would breakfast be served in bed every morning?** — Snídaně do postele na kartě není; jde o storno. *Reakce:* I'm afraid not. Anything about the cancellation terms?

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Druhý kondicionál o hypotetické situaci: If I chose …, would I be able to …?  
Vlastní odpověď: Zeptej se, jestli by šlo s pružnou sazbou zrušit zdarma. Povinné údaje: flexible / that rate / it ; cancel / cancellation / cancelling / canceling / refund / fee / free of charge; nesmí obsahovat: ridiculous|forget it|breakfast

### Otázka 5 · B2+ · CONV-HOTEL-B2P-03-T4

**Emma:** Yes, you could cancel free of charge until six p.m. on the day of arrival.  
*Ano, mohl/a byste zrušit bez poplatku do šesti večer v den příjezdu.*

- ✓ **That sounds reasonable. The airline said they would call me back by this evening.** — Nepřímá řeč (said they would call) a fakt z karty, proč se storno hodí. *Reakce:* Then the flexible rate is ideal.
- ✗ **That sounds reasonable. The airline says they already called me back yesterday, but I missed the call.** — Časově nesmyslné: aerolinka se teprve ozve dnes večer. *Reakce:* Yesterday? I'm not sure I follow.
- ✗ **That's no good. I need to be able to cancel at midnight.** — Půlnoc není potřeba; do večera se dozvíš, jestli letíš. *Reakce:* I'm afraid six p.m. is our deadline.

Teorie: Nepřímá řeč (reported speech) (`GR-B2-REPORTED-SPEECH`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Nepřímá řeč o slibu: The airline said they would call me back (řekli, že zavolají).  
Vlastní odpověď: Řekni, co ti slíbila aerolinka. Povinné údaje: airline / they ; call / phone / contact / tell / let me know / email; nesmí obsahovat: yesterday|midnight

### Otázka 6 · B2+ · CONV-HOTEL-B2P-03-T10

**Emma:** Let's say the airline calls you at half past five with an earlier flight. What would you need to do before six?  
*Řekněme, že vám aerolinka v 17:30 nabídne dřívější let. Co musíte udělat do šesti?*

- ✓ **Should they offer an earlier flight, I'd call to cancel the extension before six.** — Podmínka s inverzí vyjadřuje možnost dřívějšího letu a správnou lhůtu pro zrušení. *Reakce:* Exactly. If you call before then, there's no charge.
- ✗ **I'd cancel the entire original booking as soon as the airline phoned, including the nights I've already spent here.** — Ruší se jen prodloužení pobytu, pokud je dřívější let. *Reakce:* You only need to cancel the extension.
- ✗ **I'd wait until after six and then call the reception desk to cancel at the same rate, once I'd checked my email properly.** — Po šesté už skončí lhůta pro bezplatné zrušení. *Reakce:* Please call us sooner if the flight works for you.

Teorie: Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Použij podmínku Should they offer… a potvrď, kdy musíš zrušit prodloužení.  
Vlastní odpověď: Řekni, že do šesti zrušíš prodloužení, pokud dostaneš dřívější let. Povinné údaje: cancel ; extension / extra night / extra nights ; before six / by six / before 6 / by 6 / 18:00; nesmí obsahovat: after six|after 6|entire original

### Otázka 7 · B2+ · CONV-HOTEL-B2P-03-T5

**Emma:** Of course. Given the uncertainty with your flight, shall I put the extension on the flexible rate, then?  
*Samozřejmě. Vzhledem k nejistotě s vaším letem mám tedy prodloužení zadat v pružné sazbě?*

- ✓ **Yes, please. If I'd booked the flexible rate in the first place, I wouldn't be worrying about this now — so {extra_nights} on the flexible rate, please.** — Smíšený kondicionál (minulá příčina, přítomný následek) a potvrzení počtu nocí a sazby z karty. *Reakce:* Done.
- ✗ **Yes, please book {wrong_nights} on the flexible rate, just to be safe.** — Počet nocí nesouhlasí s kartou. *Reakce:* {wrong_nights}? Your card says {extra_nights}.
- ✗ **No, put it on the non-refundable rate instead — it's cheaper, and I'll take the risk.** — Nevratná sazba by ti znemožnila zrušit noc, kdyby aerolinka našla let. *Reakce:* Are you sure? You wouldn't be able to cancel.

Teorie: Smíšený kondicionál (minulá příčina, přítomný následek) (`GR-B2P-MIXED-CONDITIONAL`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Smíšený kondicionál: If I'd booked … (minulost), I wouldn't be … now (přítomnost) — Kdybych tehdy…, teď bych nemusel/a… Potvrď počet nocí a sazbu.  
Vlastní odpověď: Potvrď prodloužení v pružné sazbě. Povinné údaje: flexible ; {extra}; nesmí obsahovat: nonrefundable

### Otázka 8 · B2+ · CONV-HOTEL-B2P-03-T6

**Emma:** Done. By the way, if your flight had been cancelled a day earlier, you could have used the airline's hotel.  
*Hotovo. Mimochodem, kdyby váš let zrušili o den dřív, mohl/a jste využít hotel aerolinky.*

- ✓ **Really? I wish I'd known that — I would have contacted the airline straight away.** — Wish + předminulý čas (I wish I'd known) pro lítost a would have pro nesplněný důsledek. *Reakce:* It's worth asking them anyway.
- ✗ **Really? So the airline will pay for my room tonight, then.** — Recepční mluvila o hypotetické minulé situaci, ne o dnešku. *Reakce:* Not automatically, I'm afraid.
- ✗ **Really? Then I'll ask the airline to pay for my whole holiday last week as well, just to be fair.** — Minulý týden s tím nesouvisí. *Reakce:* I'm not sure that would work.

Teorie: Wish a lítost nad minulostí (I wish I'd known) (`GR-B2P-WISH`), Třetí kondicionál (nesplněná minulost) (`GR-B2-THIRD-CONDITIONAL`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Lítost nad minulostí: I wish I'd known (Kéž bych to byl/a věděl/a) + třetí kondicionál I would have …  
Vlastní odpověď: Reaguj lítostí — co bys udělal/a, kdybys to věděl/a. Povinné údaje: known / knew / realised / realized / wish; nesmí obsahovat: last week|tonight

### Otázka 9 · B2+ · CONV-HOTEL-B2P-03-T7

**Emma:** It might still be worth asking them to cover some of the cost. Do you have their booking reference?  
*Možná by stálo za to požádat je o úhradu části nákladů. Máte jejich číslo rezervace?*

- ✓ **I'm not entirely sure — I must have left the email upstairs. I'll go and check, and come straight back.** — Dedukce (must have left) a rozumný další krok. *Reakce:* Good idea.
- ✗ **Yes, it must already be in your system somewhere — the airline always sends everything to the hotels themselves.** — Hotel číslo rezervace aerolinky nemá. *Reakce:* I'm afraid we don't have it.
- ✗ **No, and I honestly can't be bothered to look for it.** — Neochotný tón; náhrada nákladů je ve tvém zájmu. *Reakce:* As you wish.

Teorie: Modální slovesa dedukce (must have, can't have) (`GR-B2-MODALS-DEDUCTION`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`)  
Nápověda: Must have + příčestí = určitě jsem…: I must have left it in my room. Come back = vrátit se.  
Vlastní odpověď: Řekni, kde asi číslo rezervace je a co uděláš. Povinné údaje: room / email / check / look / phone / upstairs; nesmí obsahovat: bothered|your system

### Otázka 10 · B1+ · CONV-HOTEL-B2P-03-T8

**Emma:** No problem at all — these things happen. Just let us know as soon as possible if your plans change again.  
*Vůbec žádný problém — takové věci se stávají. Dejte nám co nejdřív vědět, kdyby se vaše plány znovu změnily.*

- ✓ **I will. Thank you for going out of your way to sort this out.** — Potvrdíš a poděkuješ ustáleným spojením go out of your way a frázovým slovesem sort out. *Reakce:* You're welcome.
- ✗ **Fine. I just hope you'll be a bit more flexible with me next time, though.** — Pasivně agresivní; recepce ti vyšla vstříc. *Reakce:* We did our best.
- ✗ **OK. I'll check out tomorrow at six a.m. then.** — Pobyt jsi právě prodloužil/a. *Reakce:* But you've just extended your stay…

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`)  
Nápověda: Go out of your way = udělat něco navíc; sort out = vyřešit. Poděkuj a krátce potvrď: I will.  
Vlastní odpověď: Poděkuj za pomoc. Povinné údaje: thank / thanks / grateful / appreciate; nesmí obsahovat: next time|check out

## CONV-HOTEL-B1P-04 — Zapomenutá věc po odjezdu (Hotel)

**Cíl:** Popiš zapomenutou věc a domluv její vyzvednutí.  
**Karta cestovatele:** Po odjezdu sis všiml/a, že ti chybí {item_cs}. Zůstala v pokoji {room}, {place_cs}. Popis: {color_cs}. Odjíždíš až večer a můžeš se vrátit v {time}. Zapiš si číslo nálezu.  
**Postava:** Emma — Reception  
**Výchozí stanoviště:** Ztráty a nálezy (`hotel_lost_property`)

**Úkol pro AI**

- Nahlas zapomenutou věc a číslo pokoje. (povinné). Podmínka: Report leaving the {item} in room {room}.
- Popiš barvu a místo podle karty. (povinné). Podmínka: Describe the {color} item and say it was {place}.
- Domluv se na vyzvednutí v {time}. (povinné). Podmínka: Arrange to collect it in person at {time}.
- Ověř číslo nálezu, které ti obsluha sdělí. (navíc). Podmínka: Confirm claim reference {ref} after the receptionist gives it.

**Varianty údajů**

| # | item | item_cs | color | color_cs | room | place | place_cs | time | ref |
|---|---|---|---|---|---|---|---|---|---|
| 0 | umbrella | deštník | navy | tmavě modrý | 407 | behind the door | za dveřmi | 16:00 | LF42 |
| 1 | notebook | zápisník | green | zelený | 305 | on the desk | na psacím stole | 17:00 | LF58 |
| 2 | scarf | šála | red | červená | 218 | on the chair | na židli | 15:00 | LF63 |

### Otázka 1 · B1+ · CONV-HOTEL-B1P-04-T1

**Emma:** Good afternoon, this is lost property. Were you staying with us, or did you leave something in one of the public areas?  
*Dobré odpoledne, tady ztráty a nálezy. Bydlel/a jste u nás, nebo jste něco nechal/a ve společných prostorách?*

- ✓ **I left my {item} in room {room}.** — Recepce ví, co má hledat a ve kterém pokoji. *Reakce:* I'll check the list from housekeeping.
- ✗ **I found somebody else's coat in my luggage on the way home.** — Hlásíš cizí věc, přitom hledáš svou. *Reakce:* Do you remember where you found it?
- ✗ **I think my passport fell out of my coat near the hotel entrance.** — Karta popisuje jinou věc i místo. *Reakce:* I'll check the entrance later.

Teorie: Sdělení údajů o sobě (`FN-GIVING-INFO`), Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`)  
Nápověda: Nahlas věc a číslo pokoje.  
Vlastní odpověď: report Povinné údaje: {item} ; {room}

### Otázka 2 · B1+ · CONV-HOTEL-B1P-04-T2

**Emma:** Housekeeping collected a few things this morning. What colour is yours, and where in the room should we look for it?  
*Pokojské dnes ráno sesbíraly několik věcí. Jakou má ta vaše barvu a kde v pokoji ji máme hledat?*

- ✓ **It's {color}. I left it {place}.** — Barva i místo odpovídají kartě. *Reakce:* Thanks, that narrows it down.
- ✗ **It was black, and I'm fairly sure I left it in the breakfast room.** — Karta popisuje jinou barvu a pokoj. *Reakce:* I'll check with the restaurant.
- ✗ **It was a bright yellow one that I left by the lift on the ground floor.** — Barva a místo jsou jiné. *Reakce:* Let me check what came from the lobby.

Teorie: Předložky času a místa (`GR-A2-PREPOSITIONS`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Spoj barvu a přesné místo z karty.  
Vlastní odpověď: describe Povinné údaje: {color} ; {place}

### Otázka 3 · B1+ · CONV-HOTEL-B1P-04-T3

**Emma:** I can see an entry for both the room and the description. Could you tell me whether you have already checked out?  
*Vidím záznam se stejným pokojem i popisem. Můžete mi říct, jestli už jste se odhlásil/a?*

- ✓ **Yes, I've already checked out.** — Potvrzuješ dokončený odjezd. *Reakce:* Then we'll keep it at reception.
- ✗ **I'll be keeping the room until tomorrow so you can leave it inside.** — Karta říká, že pokoj už nepoužíváš. *Reakce:* We'd need permission to enter.
- ✗ **No, my booking begins tonight and my room isn't ready yet.** — Karta říká, že pobyt už skončil. *Reakce:* Then check with the front desk first.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Odhlášení už proběhlo.  
Vlastní odpověď: departed Povinné údaje: checked out / left the hotel / already left

### Otázka 4 · B2+ · CONV-HOTEL-B1P-04-T4

**Emma:** We can keep it here or arrange a delivery at your expense. If you were still close enough to come back, which option would suit you better?  
*Můžeme věc nechat tady nebo zajistit doručení na vaše náklady. Pokud jste ještě poblíž, která možnost vám vyhovuje víc?*

- ✓ **I'd prefer to collect it in person.** — Vyzvednutí jde stihnout před odjezdem. *Reakce:* I'll reserve it for you.
- ✗ **Please send it to my office by express courier even if there's an extra charge.** — Zbytečně volíš doručení, přestože se můžeš vrátit. *Reakce:* I'll need a delivery address.
- ✗ **I'd rather have it delivered to the station locker while I'm on the train.** — Vyzvednutí osobně odpovídá zadání. *Reakce:* We can't deliver to a locker.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Před odjezdem se můžeš vrátit osobně.  
Vlastní odpověď: collect Povinné údaje: collect / pick up / come back; nesmí obsahovat: delivery, send it, ship it

### Otázka 5 · B1+ · CONV-HOTEL-B1P-04-T5

**Emma:** We'll be at the desk all afternoon. What time would you be able to get here?  
*Celé odpoledne budeme na recepci. Kdy sem můžete přijít?*

- ✓ **I can be there at {time}.** — Uvádíš smluvený čas podle karty. *Reakce:* That works for us.
- ✗ **Someone from my office will come in at ten tomorrow morning.** — Máš přijít osobně dnes odpoledne. *Reakce:* We need to know whom to expect.
- ✗ **I'll arrive at midnight, long after my train has already left.** — Čas nesedí a cesta už bude za tebou. *Reakce:* Can you make it earlier than that?

Teorie: Čísla, časy a data (`VOC-NUMBERS-TIMES`), Předložky času a místa (`GR-A2-PREPOSITIONS`)  
Nápověda: Uveď čas, kdy můžeš podle karty přijít.  
Vlastní odpověď: pickup_time Povinné údaje: {time}

### Otázka 6 · B1+ · CONV-HOTEL-B1P-04-T6

**Emma:** Please bring some photo ID so we can match the claim to the right guest. What can you show us?  
*Přineste prosím průkaz s fotografií, ať můžeme ověřit, komu věc patří. Co nám můžete ukázat?*

- ✓ **I can show my passport.** — Pas umožní ověřit totožnost. *Reakce:* A passport is fine.
- ✗ **I'll give you the business card of the person who made the hotel booking.** — Cizí vizitka nepotvrdí tvou totožnost. *Reakce:* We need to match the name to you.
- ✗ **I have a train ticket showing the destination and the time I need to leave.** — Jízdenka obvykle nemá fotografii držitele. *Reakce:* Is there a photo ID you can bring?

Teorie: Sdělení údajů o sobě (`FN-GIVING-INFO`), Can a could – schopnost a prosba (`GR-A2-CAN-COULD`)  
Nápověda: Nabídni průkaz s fotografií, například pas nebo občanský průkaz.  
Vlastní odpověď: id Povinné údaje: passport / photo id / identity card / driving licence

### Otázka 7 · B2+ · CONV-HOTEL-B1P-04-T7

**Emma:** I've entered your claim under reference {ref}. To avoid any confusion when my colleague takes over the desk, could you read that back to me?  
*Uložila jsem váš požadavek pod číslem {ref}. Můžete ho zopakovat, aby nedošlo k záměně, až mě vystřídá kolega?*

- ✓ **That's reference {ref}, right?** — Potvrzuješ číslo, které obsluha právě řekla. *Reakce:* Yes, I've added it to the duty log.
- ✗ **I'll use the reservation reference from my very first visit, then.** — Rezervace a nález mají jiný identifikátor. *Reakce:* You'll need the lost property reference.
- ✗ **The only number I'll need is the number on my old room key.** — Číslo pokoje nenahrazuje číslo nálezu. *Reakce:* I'll repeat the claim number.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`)  
Nápověda: Zopakuj číslo nálezu z repliky.  
Vlastní odpověď: reference Povinné údaje: {ref}

### Otázka 8 · B1+ · CONV-HOTEL-B1P-04-T8

**Emma:** That's right. The item will be behind the main reception desk. Where will you go when you arrive?  
*Správně. Věc bude za hlavním recepčním pultem. Kam půjdete, až dorazíte?*

- ✓ **I'll go straight to reception.** — Obsluha ví, kde tě čekat. *Reakce:* I'll leave a note for the receptionist.
- ✗ **I'll wait by the breakfast tables so someone can carry it out to me.** — Věc je za recepčním pultem. *Reakce:* Reception is where we keep it.
- ✗ **I'll head upstairs and knock on the door of the room where I stayed last night.** — Do pokoje po odhlášení nechoď. *Reakce:* Bring the reference to reception.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Potvrď místo vyzvednutí.  
Vlastní odpověď: desk Povinné údaje: reception / front desk

### Otázka 9 · B1+ · CONV-HOTEL-B1P-04-T9

**Emma:** We have everything we need. I'll make sure it's ready before you arrive. Is there anything else I can do for you today?  
*Máme vše potřebné. Věc připravím před vaším příjezdem. Mohu pro vás ještě něco udělat?*

- ✓ **Thanks very much. See you later.** — Zdvořile končíš se zachováním domluvy. *Reakce:* See you this afternoon.
- ✗ **Yes, I'd like to start the report again with a completely different room number.** — Už víš, kde i kdy věc dostaneš. *Reakce:* Can you tell me what's changed?
- ✗ **I'd like to cancel the claim and ask you to send it to a different hotel.** — Rušíš domluvené vyzvednutí. *Reakce:* Shall I take it off the collection list?

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Poděkuj a uzavři domluvu.  
Vlastní odpověď: close Povinné údaje: thank you / thanks

## CONV-AIRPORT-B1P-01 — Check-in s nadváhou zavazadla (Letiště)

**Cíl:** Odbav se na let, vyřeš nadváhu zavazadla bez poplatku, vyber místo s důvodem, ověř nástup a zjisti, kde u brány nabiješ telefon.  
**Karta cestovatele:** Jsi {name}. Letíš do města {city_cs} a odbavuješ {bags_text_cs}. Zavazadlo má nadváhu: radši věci přendáš do příručního zavazadla, než bys platil/a poplatek. Chceš {seat_cs}. Telefon máš skoro vybitý (celé ráno na něm čteš zprávy) a chceš ho u brány nabít.  
**Postava:** Sophie — Check-in  
**Výchozí stanoviště:** Odbavení a váha (`airport_checkin`)

**Úkol pro AI**

- Uveď cíl ({city_cs}) a počet odbavených zavazadel. (povinné). Podmínka: Check in for {city} with {bags_text}.
- Navrhni přesun věcí do příručního zavazadla. (povinné). Podmínka: Propose moving items to hand luggage instead of paying the excess fee.
- Požádej o místo podle karty ({seat_cs}). (povinné). Podmínka: Request a {seat} seat.
- Zeptej se na nabíjení telefonu u brány. (povinné). Podmínka: Ask where to charge a phone near the gate.
- Ověř číslo brány nebo čas nástupu. (navíc). Podmínka: Confirm the boarding gate or time that the agent has communicated.

**Varianty údajů**

| # | name | city | city_cs | city_wrong | bags | bags_text | bags_text_cs | heavy_phrase | seat | seat_phrase | seat_wrong_phrase | seat_cs | seat_reason | board |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | Petr Novák | Edinburgh | Edinburgh | Dublin | one | one bag | jedno zavazadlo | your bag is | window | a window seat | an aisle seat | místo u okna | watch the take-off | 9:40 |
| 1 | Jana Dvořáková | Dublin | Dublin | Lisbon | two | two bags | dvě zavazadla | one of your bags is | aisle | an aisle seat | a window seat | místo do uličky | stretch my legs | 9:40 |
| 2 | Tomáš Svoboda | Lisbon | Lisabon | Edinburgh | one | one bag | jedno zavazadlo | your bag is | window | a window seat | an aisle seat | místo u okna | watch the take-off | 9:40 |

### Otázka 1 · B1+ · CONV-AIRPORT-B1P-01-T1

**Sophie:** Good morning! Could I see your passport, please — and where are you flying to today?  
*Dobré ráno! Mohu vidět váš pas — a kam dnes letíte?*

- ✓ **Good morning. Here you are — I'm flying to {city}, and I'm checking in {bags_text}.** — Podáš pas (Here you are) a přítomným průběhovým časem řekneš cíl a počet zavazadel z karty. *Reakce:* Lovely, thank you.
- ✗ **Good morning. Here's my passport — I flew in from {city_wrong} late last night, actually.** — Odpovídáš, odkud jsi přiletěl/a, a město nesouhlasí s kartou. *Reakce:* Welcome! But where are you flying to today?
- ✗ (gramatická chyba) **Good morning. Here are you — I'm flying to {city}, and I'm checking in {bags_text}.** — Gramatická chyba: správný slovosled je Here you are. *Reakce:* Thank you — here you are, yes.

Teorie: Přítomný průběhový čas a domluvené plány (`GR-A2-PRESENT-CONTINUOUS`), Letiště: check-in (`VOC-AIRPORT-CHECKIN`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Domluvený plán = přítomný průběhový čas: I'm flying to …, I'm checking in … Když něco podáváš: Here you are.  
Vlastní odpověď: Podej pas a řekni, kam letíš. Povinné údaje: {city}; nesmí obsahovat: {city_wrong}|last night

### Otázka 2 · B1+ · CONV-AIRPORT-B1P-01-T8

**Sophie:** Before I print the baggage tags, could you confirm which city the bags are going to?  
*Než vytisknu štítky na zavazadla, můžete potvrdit, do kterého města mají letět?*

- ✓ **They're going to {city}, the same as me. Thanks for checking.** — Potvrdíš cíl uvedený na kartě. *Reakce:* Good, I'll print the tags for {city}.
- ✗ **They're going to {city_wrong} with the rest of the luggage on that flight, I think.** — To je jiné město, než kam letíš. *Reakce:* That doesn't match your booking.
- ✗ **Could you send them to Manchester instead? I'll pick them up there when I have a chance.** — Zavazadla mají letět s tebou do cíle na kartě. *Reakce:* They should travel to the destination on your booking.

Teorie: Předložky času a místa (`GR-A2-PREPOSITIONS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: check-in (`VOC-AIRPORT-CHECKIN`)  
Nápověda: Cílové město uveď s předložkou to. Najdeš ho na kartě.  
Vlastní odpověď: Potvrď, kam mají letět zavazadla. Povinné údaje: {city}; nesmí obsahovat: {city_wrong}|manchester

### Otázka 3 · B2+ · CONV-AIRPORT-B1P-01-T2

**Sophie:** Thank you. Please put your luggage on the belt… Hmm, I'm afraid {heavy_phrase} three kilos over the limit. That would be a forty-five-pound fee.  
*Děkuji. Položte prosím zavazadla na pás… Hm, bohužel {heavy_phrase} o tři kila přes limit. Poplatek by byl čtyřicet pět liber.*

- ✓ **Oh dear. Would it be all right if I moved a few things into my hand luggage instead?** — Zdvořilý návrh (Would it be all right if I moved…) a řešení podle karty. *Reakce:* Of course — there's a table just over there.
- ✗ **That's fine, I'll just pay the fee by card — money isn't really a problem for me these days.** — Na kartě poplatek platit nechceš, radši věci přendáš. *Reakce:* All right, if you're sure.
- ✗ **Forty-five pounds? That's ridiculous — your scales must be broken.** — Obviňuješ váhu a tón je útočný; zdvořile navrhni řešení. *Reakce:* The scales are checked every morning, I'm afraid.

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Letiště: check-in (`VOC-AIRPORT-CHECKIN`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Zdvořilý návrh minulým časem: Would it be all right if I moved … (Vadilo by, kdybych přendal/a…?). Hand luggage = příruční zavazadlo.  
Vlastní odpověď: Navrhni, že věci přendáš do příručního zavazadla. Povinné údaje: move / put / take / repack / transfer / carry ; hand luggage / hand baggage / carry-on / cabin / backpack / small bag / rucksack; nesmí obsahovat: scales|pay the fee|ridiculous; zdvořilý tón

### Otázka 4 · B1+ · CONV-AIRPORT-B1P-01-T3

**Sophie:** Of course — you can use the table over there. … That's better: twenty-two kilos. Now, would you like a window seat or an aisle seat?  
*Samozřejmě — můžete použít támhle ten stolek. … To je lepší: dvacet dva kil. A chcete místo u okna, nebo do uličky?*

- ✓ **I'd prefer {seat_phrase}, if there's still one left — I like to {seat_reason}.** — Přání (I'd prefer) s důvodem; druh místa odpovídá kartě. *Reakce:* Let me see… yes, there is.
- ✗ **I'd prefer {seat_wrong_phrase}, if there's still one left.** — Druh místa nesouhlasí s kartou. *Reakce:* Are you sure? I thought you wanted {seat_phrase}.
- ✗ **I'd like a seat in first class for free, please, since I've been so patient with the queue.** — Nepřiměřený požadavek, na kartě není. *Reakce:* I'm afraid I can't do that.

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Letiště: check-in (`VOC-AIRPORT-CHECKIN`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: I'd prefer … (dal/a bych přednost) + důvod: I like to … Aisle = ulička (čte se [ajl]).  
Vlastní odpověď: Vyber místo podle karty a řekni proč. Povinné údaje: {seat}; nesmí obsahovat: first class

### Otázka 5 · B1+ · CONV-AIRPORT-B1P-01-T4

**Sophie:** Here's your boarding pass. Boarding starts at twenty to ten at gate B12, and the gate closes fifteen minutes before departure.  
*Tady je palubní lístek. Nástup začíná ve tři čtvrtě na deset u brány B12 a brána se zavírá patnáct minut před odletem.*

- ✓ **Just to make sure I've got it right — boarding starts at twenty to ten, at gate B12?** — Ověříš bránu a čas nástupu. *Reakce:* Yes, that's right.
- ✗ **Just to make sure I've understood you — boarding starts at twenty past ten, at gate C12, doesn't it?** — Brána i čas jsou jinak, než řekla. *Reakce:* No — B12, at twenty to ten.
- ✗ **So I can turn up at the gate whenever I like, then?** — Brána se zavírá patnáct minut před odletem. *Reakce:* Not quite — the gate closes fifteen minutes before departure.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`), Tvoření otázek (`GR-A2-QUESTIONS`)  
Nápověda: Ověř údaje: Just to make sure I've got it right — …? Twenty to ten = 9:40.  
Vlastní odpověď: Ověř bránu a čas nástupu. Povinné údaje: b12 / b 12 ; {board}; nesmí obsahovat: c12|c 12|whenever

### Otázka 6 · B2+ · CONV-AIRPORT-B1P-01-T9

**Sophie:** I've just had an update. The flight will now board at gate C4, still at twenty to ten. What will you do if your printed pass still says B12?  
*Právě přišla změna. Nástup bude u brány C4, pořád v 9:40. Co uděláte, když na vytištěné kartě pořád stojí B12?*

- ✓ **Could you confirm that I should go to C4 for boarding at twenty to ten, even if my pass shows the old gate?** — Nepřímá otázka potvrdí novou bránu i zachovaný čas. *Reakce:* Exactly. The screens will show C4 as well.
- ✗ **I'll go to B12 for boarding at twenty past ten, because the printed pass is the one I'll need to show anyway.** — Použil/a bys starou bránu a o čtyřicet minut pozdější čas. *Reakce:* Please use C4 and be there by twenty to ten.
- ✗ **I'll go straight to C4, but I'll plan for ten forty so I can sit down for a while before boarding.** — Brána sedí, ale nástup v 10:40 bys zmeškal/a. *Reakce:* C4 is right. Boarding is an hour earlier than that.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Ověř oba údaje nepřímou otázkou Could you confirm that…? Ve změně se liší brána, čas zůstává.  
Vlastní odpověď: Potvrď novou bránu C4 a nástup v 9:40. Povinné údaje: c4 / c 4 ; twenty to ten / nine forty / 9:40; nesmí obsahovat: twenty past ten|ten forty|10:40

### Otázka 7 · B1+ · CONV-AIRPORT-B1P-01-T5

**Sophie:** That's right. Is there anything else I can help you with?  
*Přesně tak. Mohu vám ještě s něčím pomoci?*

- ✓ **Yes — could you tell me whether there's somewhere near the gate where I can charge my phone?** — Nepřímá otázka se správným slovosledem a potřeba z karty. *Reakce:* Good question.
- ✗ **Yes — could you tell me whether the duty-free shop sells cheaper flights?** — Nesmysl; potřebuješ nabít telefon. *Reakce:* Er… I don't think so!
- ✗ **Yes — could you look after my phone for me while I go shopping?** — Nesmyslná žádost; telefon chceš nabít. *Reakce:* I'm afraid I can't do that.

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Nepřímá otázka: Could you tell me whether there's …? — po whether slovosled oznamovací věty.  
Vlastní odpověď: Zeptej se, kde u brány nabiješ telefon. Povinné údaje: charge / charging / charger / socket / plug / power; nesmí obsahovat: look after|cheaper flights

### Otázka 8 · B1+ · CONV-AIRPORT-B1P-01-T6

**Sophie:** Yes, there are charging points under the seats at every gate. Is your phone low on battery?  
*Ano, nabíjecí místa jsou pod sedadly u každé brány. Máte telefon skoro vybitý?*

- ✓ **It is — I've been using it to read the news all morning, so it's almost dead.** — Předpřítomný průběhový čas pro činnost, která trvá dosud, a důvod z karty. *Reakce:* Then those charging points will come in handy.
- ✗ **No, it's fully charged — I just like asking questions.** — Na kartě máš telefon skoro vybitý. *Reakce:* Ha ha, fair enough!
- ✗ **It is — but I'd rather you charged it for me here at the desk while I go and get a coffee.** — Nabíjecí místa jsou u brány; přepážka telefony nenabíjí. *Reakce:* I'm afraid we can't do that here.

Teorie: Předpřítomný čas průběhový (present perfect continuous) (`GR-B1-PRESENT-PERFECT-CONTINUOUS`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Činnost, která trvá dosud: I've been using it all morning (celé ráno ho používám) — předpřítomný průběhový čas.  
Vlastní odpověď: Řekni, že máš telefon skoro vybitý a proč. Povinné údaje: battery / dead / low / charge / flat / empty / using / used; nesmí obsahovat: fully charged|for me

### Otázka 9 · B1+ · CONV-AIRPORT-B1P-01-T7

**Sophie:** Then you'll be fine. Have a good flight!  
*Pak budete v pohodě. Šťastný let!*

- ✓ **Thank you very much for your help. Have a nice day!** — Poděkuješ a popřeješ hezký den. *Reakce:* You too!
- ✗ **You're welcome! It was a pleasure.** — Tak odpovídá ten, komu se děkuje. *Reakce:* Bye!
- ✗ **Thanks, you too! Have a good flight to wherever you're going!** — Sophie neletí, přání jí nesedí. *Reakce:* Ha ha, I'm staying here, but thank you!

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Na přání odpověz poděkováním. „You too“ by nedávalo smysl — Sophie neletí.  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / cheers; nesmí obsahovat: good flight|welcome

## CONV-AIRPORT-B1P-02 — Orientace v terminálu: brána, lékárna a toalety (Letiště)

**Cíl:** Zeptej se na cestu k bráně v jiném terminálu, ověř si spojení, najdi lékárnu po cestě, vyber tu výhodnější a ujisti se, kde jsou toalety.  
**Karta cestovatele:** Tvůj let odlétá z brány {gate} za padesát minut. Trochu ses ztratil/a. Od rána tě bolí hlava, takže potřebuješ lékárnu, a pak chceš co nejrychleji k bráně.  
**Postava:** Grace — Information  
**Výchozí stanoviště:** Informace a mapa terminálů (`airport_information`)

**Úkol pro AI**

- Zeptej se na cestu k bráně {gate}. (povinné). Podmínka: Ask directions to gate {gate}.
- Zeptej se na nejbližší lékárnu kvůli bolesti hlavy. (povinné). Podmínka: Ask for a pharmacy and mention the headache.
- Řekni, že půjdeš nejdřív do lékárny, pak rovnou k bráně. (povinné). Podmínka: State the plan to visit the pharmacy first and go straight to the gate afterwards.
- Zeptej se, kde jsou toalety. (navíc). Podmínka: Ask or check where the toilets are.

**Varianty údajů**

| # | gate | gate_wrong |
|---|---|---|
| 0 | B12 | B21 |
| 1 | A4 | A14 |
| 2 | C7 | C17 |

### Otázka 1 · B1+ · CONV-AIRPORT-B1P-02-T1

**Grace:** Hello! You look a bit lost — can I help you find something?  
*Dobrý den! Vypadáte trochu ztraceně — můžu vám pomoci něco najít?*

- ✓ **Yes, please. Could you tell me how I get to gate {gate}? I'm afraid I've got a bit lost.** — Nepřímá otázka na cestu, předpřítomný čas (I've got lost) a brána podle karty. *Reakce:* Of course, let me show you.
- ✗ **Yes, please. Could you tell me how I get to the train to the city centre from this terminal?** — Do města nejedeš; hledáš bránu. *Reakce:* The trains are downstairs. But aren't you flying today?
- ✗ **Yes, please. I'm looking for gate {gate_wrong}, and I'm running a bit late.** — Brána nesouhlasí s kartou. *Reakce:* {gate_wrong}? Let me check… are you sure?

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Nepřímá otázka na cestu: Could you tell me how I get to …? (slovosled oznamovací věty). I've got lost = ztratil/a jsem se.  
Vlastní odpověď: Zeptej se, jak se dostaneš ke své bráně. Povinné údaje: gate ; {gate}; nesmí obsahovat: {gate_wrong}|train

### Otázka 2 · B1+ · CONV-AIRPORT-B1P-02-T2

**Grace:** Gate {gate} is in the other terminal. The quickest way is the shuttle train — it leaves every five minutes from the end of this corridor.  
*Brána {gate} je v druhém terminálu. Nejrychlejší cesta je kyvadlový vlak — jezdí každých pět minut z konce této chodby.*

- ✓ **So I take the shuttle train from the end of this corridor. How long does the journey take?** — Zopakuješ cestu a zeptáš se v přítomném čase prostém (does … take). *Reakce:* Only about three minutes.
- ✗ **So I walk through the car park to the other terminal?** — Grace řekla kyvadlový vlak, ne pěšky přes parkoviště. *Reakce:* No — take the shuttle train, it's much quicker.
- ✗ **So the shuttle train leaves once an hour from downstairs?** — Jezdí každých pět minut z konce chodby. *Reakce:* Every five minutes, from the end of this corridor.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Tvoření otázek (`GR-A2-QUESTIONS`), Přítomný čas prostý (present simple) (`GR-A2-PRESENT-SIMPLE`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Zopakuj, co jsi pochopil/a, a zeptej se v přítomném čase prostém: How long does the journey take?  
Vlastní odpověď: Zopakuj, jak se k bráně dostaneš. Povinné údaje: shuttle / train; nesmí obsahovat: car park|once an hour

### Otázka 3 · B1+ · CONV-AIRPORT-B1P-02-T8

**Grace:** While we're looking at the route, how much time do you have before departure?  
*Když už řešíme cestu, kolik času vám zbývá do odletu?*

- ✓ **I've got fifty minutes before my flight leaves.** — Uvádíš čas do odletu, který máš na kartě. *Reakce:* In that case you have time for the shuttle.
- ✗ **It leaves in three minutes, so I'm afraid it's already too late to take the shuttle there.** — Tři minuty trvá jízda vlakem. Do odletu zbývá padesát minut. *Reakce:* Three minutes is the journey time, not your time until departure.
- ✗ **I should have at least five hours, so I'm in no hurry to get to the other terminal today.** — Do odletu zbývá padesát minut. *Reakce:* Do check the time on your boarding pass.

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Uveď čas zbývající do odletu, tedy fifty minutes podle karty. Cesta vlakem trvá jinak dlouho.  
Vlastní odpověď: Řekni, že ti do odletu zbývá padesát minut. Povinné údaje: fifty / 50 ; minutes / minute; nesmí obsahovat: five hours|three minutes

### Otázka 4 · B1+ · CONV-AIRPORT-B1P-02-T3

**Grace:** Only about three minutes, and then the gates are straight ahead. Is there anything else you need?  
*Jen asi tři minuty a pak jsou brány rovně před vámi. Potřebujete ještě něco?*

- ✓ **Actually, yes — is there a pharmacy anywhere on the way? I've had a headache since I woke up.** — Otázka na lékárnu a předpřítomný čas se since pro potíž, která trvá. *Reakce:* Yes, there are two.
- ✗ **Actually, yes — is there a cinema anywhere in the terminal? I'd like to watch a whole film before my flight.** — Kino na kartě nemáš; potřebuješ lékárnu. *Reakce:* I'm afraid not.
- ✗ **Actually, yes — are there any cheap hotels in the city centre?** — Do města nejedeš a hotel nepotřebuješ. *Reakce:* Probably, but that's a long way from here.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Some a any (`GR-A2-SOME-ANY`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Předpřítomný čas se since: I've had a headache since I woke up (bolí mě hlava od té doby, co jsem se probudil/a). Anywhere = někde.  
Vlastní odpověď: Zeptej se na lékárnu a řekni proč. Povinné údaje: pharmacy / chemist / medicine / painkiller / painkillers / tablets / headache; nesmí obsahovat: cinema|hotel

### Otázka 5 · B2+ · CONV-AIRPORT-B1P-02-T4

**Grace:** There are two. One is right here, next to the information desk, and the other is in the other terminal, near your gate. The one here is bigger, but the one near the gate is more convenient.  
*Jsou dvě. Jedna je přímo tady u informací, druhá v druhém terminálu u vaší brány. Ta tady je větší, ale ta u brány je výhodnější.*

- ✓ **I'll go to the one near the gate, then — it's more convenient, and I'd rather not waste any time.** — Stupňování (more convenient) a volba podle karty. *Reakce:* Good idea.
- ✗ (gramatická chyba) **I'll go to the one near the gate, then — it's more convenienter, and I'd rather not waste any time.** — Gramatická chyba: dlouhé přídavné jméno se stupňuje jen s more — more convenient, ne more convenienter. *Reakce:* More convenient, yes. Good idea.
- ✗ **The bigger one here, please — I don't mind if I miss my flight.** — Na kartě chceš co nejrychleji k bráně; let zmeškat nechceš. *Reakce:* Are you sure? Your flight leaves quite soon.

Teorie: Stupňování přídavných jmen (`GR-A2-COMPARATIVES`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Dlouhá přídavná jména se stupňují s more: more convenient (výhodnější). Na kartě chceš rychle k bráně.  
Vlastní odpověď: Vyber lékárnu a řekni proč. Povinné údaje: gate / near / convenient / closer / nearer / other terminal; nesmí obsahovat: miss my flight|bigger

### Otázka 6 · B2+ · CONV-AIRPORT-B1P-02-T9

**Grace:** The main escalator is out of service, but the lifts by the shuttle are still working. If you wanted to avoid going back on yourself, what would you do?  
*Hlavní eskalátor je mimo provoz, ale výtahy u kyvadlového vlaku fungují. Co uděláte, pokud se nechcete vracet stejnou cestou?*

- ✓ **I'd take the lift to the shuttle and use the pharmacy near my gate. That way, I wouldn't have to double back.** — Výtah a lékárna u brány ušetří vracení přes terminál. *Reakce:* That's the most direct route with the escalator closed.
- ✗ **I'd take the shuttle to check where the gate is, then come back here for the pharmacy beside this desk.** — Vracel/a by ses, ačkoliv je lékárna i u cílové brány. *Reakce:* There is a pharmacy near the gate, so you can avoid the return trip.
- ✗ **I'd try the closed escalator anyway, since I've already walked this far and the stairs always seem to be quicker.** — Eskalátor je mimo provoz. Funkční je výtah. *Reakce:* The escalator is cordoned off. Please use the lift.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`)  
Nápověda: Druhý kondicionál If I wanted to… I'd… umožní vysvětlit, proč zvolíš výtah a lékárnu u brány.  
Vlastní odpověď: Popiš, jak použiješ výtah a půjdeš do lékárny u brány. Povinné údaje: lift / elevator ; pharmacy ; near / by ; gate; nesmí obsahovat: closed escalator|come back here|return here

### Otázka 7 · B1+ · CONV-AIRPORT-B1P-02-T5

**Grace:** Good idea. You've got about fifty minutes, so there's still plenty of time.  
*Dobrý nápad. Máte asi padesát minut, takže času je pořád dost.*

- ✓ **Great. In that case, I'm going to buy some painkillers first and then head straight to the gate.** — Plán s going to a frázové spojení head straight to; postup podle karty. *Reakce:* Sensible.
- ✗ **Great. I'm going to have a nap on one of these benches first.** — Na kartě chceš rychle k bráně, ne spát. *Reakce:* Hmm, I'm not sure that's a good idea!
- ✗ **Great. Then I'm going to visit the city centre first and come back later.** — Na výlet do města padesát minut nestačí. *Reakce:* Hmm, I'm afraid that's not enough time for that.

Teorie: Going to – záměr a plán (`GR-A2-GOING-TO`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Plán: I'm going to … (chystám se…); head straight to = zamířit rovnou k…  
Vlastní odpověď: Řekni, co teď uděláš. Povinné údaje: painkiller / painkillers / pharmacy / medicine / tablets / gate; nesmí obsahovat: city centre|nap|sleep

### Otázka 8 · B1+ · CONV-AIRPORT-B1P-02-T6

**Grace:** Sensible. And if you need the toilets, they're just behind you, opposite the lifts.  
*Rozumné. A kdybyste potřeboval/a toalety, jsou hned za vámi, naproti výtahům.*

- ✓ **Thanks, that's good to know — so they're opposite the lifts, just behind me?** — Ověříš místo předložkami opposite a behind. *Reakce:* Exactly.
- ✗ **Thanks. So I need to ask at the information desk for a key?** — O klíči nic neříkala. *Reakce:* No key needed!
- ✗ **Thanks. So they're behind the lifts, right in front of me?** — Grace řekla za tebou, naproti výtahům. *Reakce:* No — behind you, opposite the lifts.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Předložky času a místa (`GR-A2-PREPOSITIONS`)  
Nápověda: Opposite = naproti, behind = za. Ověř: So they're opposite the lifts, just behind me?  
Vlastní odpověď: Ověř, kde jsou toalety. Povinné údaje: opposite ; lift / lifts / elevator / elevators; nesmí obsahovat: front|key

### Otázka 9 · B1+ · CONV-AIRPORT-B1P-02-T7

**Grace:** Exactly. Have a good flight, and I hope your headache gets better soon!  
*Přesně tak. Šťastný let a ať vás hlava brzy přestane bolet!*

- ✓ **Thank you so much — you've been really helpful. Bye!** — Poděkuješ a oceníš pomoc. *Reakce:* Bye!
- ✗ **Thanks, enjoy your flight too — I hope it isn't delayed!** — Grace neletí. *Reakce:* Ha ha, thank you, but I'm working here all day!
- ✗ **Thanks. Do you happen to have any painkillers on you, by the way?** — Lékárnu jsi právě našel/našla; žádat léky na informacích se nehodí. *Reakce:* I'm afraid not — but the pharmacy will!

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Poděkuj a ocen pomoc: You've been really helpful.  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / helpful / bye; nesmí obsahovat: flight too|painkillers on you

## CONV-AIRPORT-B1P-03 — Bezpečnostní kontrola (Letiště)

**Cíl:** Projdi bezpečnostní kontrolou: přiznej tekutinu, vyřeš ji, vyndej notebook a nahlas věc zapomenutou v přihrádce.  
**Karta cestovatele:** V příručním zavazadle máš {liquid_cs} (víc než 100 ml) a notebook. Kufr už je odbavený. V přihrádce jsi zapomněl/a {forgotten_cs}: {desc_cs}.  
**Postava:** Daniel — Security  
**Výchozí stanoviště:** Příprava u bezpečnostní kontroly (`airport_security`)

Přesun při `CONV-AIRPORT-B1P-03-T5` na `airport_security_pickup`.

**Úkol pro AI**

- Nahlas tekutinu z karty ({liquid_cs}). (povinné). Podmínka: Disclose the liquid {liquid_word} above 100 ml in hand luggage.
- Domluv se, že tekutinu necháš u kontroly. (povinné). Podmínka: Offer or agree to leave the liquid at security.
- Zeptej se, jestli vyndat notebook. (povinné). Podmínka: Ask whether the laptop needs to come out of the bag.
- Nahlas věc v přihrádce ({forgotten_cs}). (povinné). Podmínka: Report that you left your {forgotten_word} in the tray.
- Popiš zapomenutou věc podle karty. (navíc). Podmínka: Describe the forgotten item with the matching visible features {desc_key}.

**Varianty údajů**

| # | liquid | liquid_word | liquid_cs | forgotten | forgotten_word | forgotten_cs | desc | desc_key | desc_wrong | desc_wrong_key | desc_cs |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | a bottle of water | water | láhev vody | my phone | phone | telefon | a black phone in a blue case | black|blue | a white phone | white | černý v modrém obalu |
| 1 | a large bottle of shampoo | shampoo | velký šampon | my watch | watch | hodinky | a silver watch with a leather strap | silver|leather | a gold watch | gold | stříbrné s koženým řemínkem |
| 2 | a jar of honey | honey | sklenici medu | my belt | belt | pásek | a brown leather belt | brown | a black belt | black | hnědý kožený |

### Otázka 1 · B1+ · CONV-AIRPORT-B1P-03-T1

**Daniel:** Good morning. Before you put your bag on the belt — have you got any liquids in it?  
*Dobré ráno. Než položíte tašku na pás — máte v ní nějaké tekutiny?*

- ✓ **Yes — I've just remembered that I've got {liquid} in there, and I think it's more than a hundred millilitres.** — Pravdivě přiznáš tekutinu z karty i její množství (předpřítomný čas pro čerstvou událost). *Reakce:* Thank you for telling me.
- ✗ **Yes, I've got a laptop, but it's switched off.** — Notebook není tekutina; ptá se na tekutiny. *Reakce:* That's not a liquid, but please take it out later.
- ✗ **No, I haven't got any liquids or anything like that in my bag — only clothes and books.** — Na kartě tekutinu máš. *Reakce:* Are you sure? The scanner says otherwise.

Teorie: Letiště: bezpečnostní kontrola (`VOC-AIRPORT-SECURITY`), Sdělení údajů o sobě (`FN-GIVING-INFO`), Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`)  
Nápověda: Odpověz pravdivě podle karty. I've just remembered = právě jsem si vzpomněl/a; more than a hundred millilitres = víc než 100 ml.  
Vlastní odpověď: Přiznej tekutinu z karty. Povinné údaje: yes / got / have ; {liquid_word}; nesmí obsahovat: laptop

### Otázka 2 · B1+ · CONV-AIRPORT-B1P-03-T8

**Daniel:** Is the container itself over a hundred millilitres? We check the size of the container even if it isn't full.  
*Má samotná nádoba přes sto mililitrů? Kontrolujeme její objem, i když není plná.*

- ✓ **Yes, the container holds more than a hundred millilitres.** — Údaj o objemu odpovídá kartě. *Reakce:* Thanks for confirming. I'll explain the options.
- ✗ **I'm sure it's under the limit because the bottle is only half full and looks quite small from here.** — Rozhoduje celý objem nádoby. *Reakce:* Even half full, the same container size applies.
- ✗ **No, it only holds fifty millilitres and has the size printed on the bottom if you'd like to check.** — Podle karty jde o nádobu nad sto mililitrů. *Reakce:* Let's check the size on the container.

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Potvrď objem slovy more than a hundred millilitres nebo over 100 ml.  
Vlastní odpověď: Potvrď, že se do nádoby vejde víc než sto mililitrů. Povinné údaje: over / more than / above ; hundred / 100; nesmí obsahovat: under|less than

### Otázka 3 · B1+ · CONV-AIRPORT-B1P-03-T2

**Daniel:** I'm afraid you can't take liquids over a hundred millilitres through security. You'll have to leave it here or put it in your checked bag.  
*Bohužel tekutiny nad 100 ml nesmíte vzít přes kontrolu. Musíte ji tu nechat, nebo dát do odbaveného zavazadla.*

- ✓ **I see. My suitcase is already checked in, so I'll leave it here.** — Rozumné rozhodnutí (I'll leave it) podle karty — kufr je odbavený. *Reakce:* Thank you. I'll take it.
- ✗ (gramatická chyba) **I see. Then I must to put it in my pocket.** — Gramatická chyba: po must nestojí to (správně I must put); a do kapsy to stejně nejde. *Reakce:* I'm afraid that won't work either.
- ✗ **That's fine, I'll just keep it and drink it all on the plane later.** — Tekutinu přes kontrolu vzít nesmíš. *Reakce:* I'm afraid it can't go through at all.

Teorie: Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Will a going to (`GR-B1-WILL-GOING-TO`), Letiště: bezpečnostní kontrola (`VOC-AIRPORT-SECURITY`)  
Nápověda: Have to = musím (z vnějšího důvodu). Kufr už je odbavený, takže zbývá nechat věc tady: I'll leave it here.  
Vlastní odpověď: Rozhodni, co s tekutinou uděláš. Povinné údaje: leave / throw / bin / give / keep it / checked in; nesmí obsahovat: pocket|plane

### Otázka 4 · B1+ · CONV-AIRPORT-B1P-03-T3

**Daniel:** Thank you. Do you have a laptop or a tablet in your bag?  
*Děkuji. Máte v tašce notebook nebo tablet?*

- ✓ **Yes, I've got a laptop. Should I take it out of the bag?** — Odpovíš podle karty a zeptáš se na postup (should). *Reakce:* Yes, please.
- ✗ **No, I've only got a book and a few magazines.** — Na kartě notebook máš. *Reakce:* Are you sure? Something looks like a laptop.
- ✗ **Yes, but I'd rather not show it to anyone — it's got private files on it.** — Při kontrole musíš notebook ukázat. *Reakce:* I'm afraid it has to be scanned separately.

Teorie: Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Letiště: bezpečnostní kontrola (`VOC-AIRPORT-SECURITY`)  
Nápověda: Should I …? = Mám …? (zdvořilá otázka na postup).  
Vlastní odpověď: Řekni, že máš notebook, a zeptej se, co s ním. Povinné údaje: laptop / computer / notebook; nesmí obsahovat: book|rather not

### Otázka 5 · B1+ · CONV-AIRPORT-B1P-03-T4

**Daniel:** Yes, please put it in a separate tray. Could you also take off your jacket and belt?  
*Ano, dejte ho prosím do zvláštní přihrádky. Mohl/a byste si také sundat bundu a pásek?*

- ✓ **Of course. Do I need to take off my shoes as well?** — Souhlasíš a zeptáš se na další krok (need to, take off). *Reakce:* No, shoes are fine.
- ✗ **Of course not. I never take off my jacket, whatever the rules say.** — Odmítnutí při kontrole nepomůže. *Reakce:* I'm afraid it's required, sir.
- ✗ **Of course. But can I keep my jacket on? I'm really cold this morning.** — Bundu máš podle pokynu sundat. *Reakce:* I'm afraid it has to go in the tray.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`)  
Nápověda: Frázové sloveso take off = sundat (oblečení). Need to = muset (Do I need to …?).  
Vlastní odpověď: Souhlas a zeptej se, jestli máš sundat i boty. Povinné údaje: course / sure / yes / okay / ok / fine; nesmí obsahovat: never|keep my jacket

### Otázka 6 · B1+ · CONV-AIRPORT-B1P-03-T5

**Daniel:** Thank you. You can collect your things at the end of the belt.  
*Děkuji. Věci si vyzvedněte na konci pásu.*

- ✓ **Great, thanks. Excuse me — I think I've left {forgotten} in one of the trays.** — Předpřítomný čas (I've left) pro čerstvý problém podle karty. *Reakce:* No problem, let's have a look.
- ✗ **Great, thanks. Where can I buy a new {forgotten_word} around here?** — Nehledáš novou věc, tu svou máš v přihrádce. *Reakce:* There are shops upstairs. Have you lost yours?
- ✗ **Great, thanks. I think I left {forgotten} on the plane yesterday, somewhere under my seat.** — Věc jsi nechal/a v přihrádce u kontroly, ne v letadle. *Reakce:* I'm afraid you'd need to call the airline about that.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Letiště: bezpečnostní kontrola (`VOC-AIRPORT-SECURITY`)  
Nápověda: Čerstvá událost s následkem teď: I've left … (nechal/a jsem tam …) — předpřítomný čas.  
Vlastní odpověď: Řekni, že jsi v přihrádce nechal/a věc z karty. Povinné údaje: {forgotten_word} ; left / forgot / forgotten / lost; nesmí obsahovat: plane|buy

### Otázka 7 · B2+ · CONV-AIRPORT-B1P-03-T9

**Daniel:** There were several trays on the belt. Can you narrow down where you last saw it so I can ask the right colleague to look?  
*Na pásu bylo několik přihrádek. Můžete upřesnit, kde jste věc naposledy viděl/a, abych požádal o pomoc správného kolegu?*

- ✓ **I must have left it in the second tray, the one I put my loose things in before the scanner.** — Důvodná domněnka pomocí must have a správná přihrádka. *Reakce:* Right, I'll ask the colleague collecting those trays.
- ✗ **It must be somewhere at the first check-in desk. I didn't put anything loose into one of your trays.** — Podle scénáře jsi věc do přihrádky uložil/a. *Reakce:* The second tray is the most likely place to look.
- ✗ **I must have packed it in my checked suitcase earlier, so there's probably nothing for you to find beside the conveyor belt.** — Věc zůstala v přihrádce u bezpečnostní kontroly. *Reakce:* You said you left it in one of the trays here.

Teorie: Modální slovesa dedukce (must have, can't have) (`GR-B2-MODALS-DEDUCTION`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: bezpečnostní kontrola (`VOC-AIRPORT-SECURITY`)  
Nápověda: Pomocí must have left… vyvoď, kde věc nejspíš zůstala. V příběhu jde o druhou přihrádku.  
Vlastní odpověď: Řekni, že věc nejspíš zůstala ve druhé přihrádce. Povinné údaje: second / 2 / number two ; tray / bin; nesmí obsahovat: checked suitcase|first tray|check-in desk

### Otázka 8 · B1+ · CONV-AIRPORT-B1P-03-T6

**Daniel:** No problem. What does it look like?  
*To nevadí. Jak vypadá?*

- ✓ **It's {desc}, which I put in the second tray.** — Přesný popis z karty a vztažná věta which. *Reakce:* Ah yes, I can see it.
- ✗ **It's {desc_wrong}, and I'm absolutely sure I put it in the very last tray.** — Popis nesouhlasí s kartou. *Reakce:* Hmm, I can't see one like that.
- ✗ **It looks like a normal one, I don't know.** — Bez popisu ji nenajde. *Reakce:* Could you be a bit more specific?

Teorie: Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Vztažná věta doplní podrobnost: …, which I put in the second tray (kterou jsem dal/a…).  
Vlastní odpověď: Popiš svou věc. Povinné údaje: {desc_key}; nesmí obsahovat: {desc_wrong_key}|normal one

### Otázka 9 · B2+ · CONV-AIRPORT-B1P-03-T7

**Daniel:** Here it is. You should check the trays before you leave next time.  
*Tady je. Příště byste měl/a přihrádky zkontrolovat, než odejdete.*

- ✓ **You're right — I should have double-checked. Thank you so much for finding it.** — Přiznáš chybu (should have double-checked) a poděkuješ. *Reakce:* You're welcome. Have a good flight.
- ✗ **Next time I'll simply bring two of everything.** — Nesmyslná odpověď místo poděkování. *Reakce:* Er… have a good flight.
- ✗ **It's not my fault — your trays are far too small for all my things, and the queue was so long.** — Vymlouvání; věc jsi zapomněl/a ty. *Reakce:* I'm sure they're big enough.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Too a enough (`GR-B1-TOO-ENOUGH`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`)  
Nápověda: Should have + příčestí = měl/a jsem…: I should have double-checked. Přiznej chybu a poděkuj; vymlouvat se (too small) nepůsobí dobře.  
Vlastní odpověď: Poděkuj a přiznej chybu. Povinné údaje: thank / thanks / grateful / appreciate; nesmí obsahovat: fault|too small

## CONV-AIRPORT-B2P-01 — Zpoždění, změna brány a přestup (Letiště)

**Cíl:** Diplomaticky zjisti zpoždění a novou bránu, zeptej se, jestli stihneš přestup a co když ne, ujasni si nárok na občerstvení a ověř si cestu.  
**Karta cestovatele:** Letíš s přestupem {hub_cs} do města {city_cs}. Na přestup máš jen {connection_cs} minut. Tvůj let má zpoždění.  
**Postava:** Grace — Information  
**Výchozí stanoviště:** Přestupní přepážka (`airport_transfer`)

**Úkol pro AI**

- Zeptej se, zda stihneš přestup ({hub_cs}). (povinné). Podmínka: Ask whether the delay leaves enough time to make the connection at {hub}.
- Uveď čas na přestup ({connection_cs} minut). (povinné). Podmínka: State that the connection window is {connection_n} minutes.
- Zeptej se na náhradní let, kdybys přestup zmeškal/a. (povinné). Podmínka: Ask what happens to the booking and whether you can take the next available flight if you miss the connection.
- Zeptej se na cestu k nové bráně. (navíc). Podmínka: Ask for directions to the new gate.

**Varianty údajů**

| # | hub | hub_cs | city | city_cs | connection_n | connection_cs | connection_wrong |
|---|---|---|---|---|---|---|---|
| 0 | Amsterdam | v Amsterdamu | Oslo | Oslo | fifty | 50 | ninety |
| 1 | Frankfurt | ve Frankfurtu | Lisbon | Lisabon | forty | 40 | eighty |
| 2 | Paris | v Paříži | Dublin | Dublin | thirty | 30 | seventy |

### Otázka 1 · B2+ · CONV-AIRPORT-B2P-01-T1

**Grace:** Hello, and welcome to the transfer desk. It's been quite a busy morning, I'm afraid — how can I help?  
*Dobrý den, vítejte u přestupní přepážky. Dnešní ráno je bohužel dost hektické — jak vám mohu pomoci?*

- ✓ **Hello. I was wondering if you could tell me whether flight AA 302 is still on schedule.** — Diplomatická nepřímá otázka se správným slovosledem; potřebuješ vědět, jestli let nemá zpoždění. *Reakce:* Let me check.
- ✗ (gramatická chyba) **Hello. I was wondering if you could tell me where is flight AA 302 now.** — Gramatická chyba: v nepřímé otázce je slovosled where flight AA 302 is; navíc ptáš se na čas. *Reakce:* Flight AA 302? Let me check the screen.
- ✗ **Hello. I'd like to buy a return ticket to New York for next weekend, please — the cheapest you've got.** — Letenku do New Yorku nepotřebuješ. *Reakce:* You'll need the airline desk for that.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Velmi zdvořilá nepřímá otázka: I was wondering if you could tell me whether … — po whether slovosled oznamovací věty.  
Vlastní odpověď: Zeptej se diplomaticky, jestli tvůj let letí včas. Povinné údaje: flight / 302 / aa ; time / delayed / delay / late / departure / leave / leaving / schedule; nesmí obsahovat: new york|buy a ticket

### Otázka 2 · B2+ · CONV-AIRPORT-B2P-01-T2

**Grace:** I'm afraid it's delayed by forty minutes, and the gate has changed from B4 to C9.  
*Bohužel má zpoždění čtyřicet minut a brána se změnila z B4 na C9.*

- ✓ **Oh no. If it leaves forty minutes late, is there any chance I'll still make my connection in {hub}?** — První kondicionál a obava o přestup podle karty. *Reakce:* How long is your connection?
- ✗ **Oh no. So the gate has changed from C9 to B4, has it?** — Obráceně: z B4 na C9. *Reakce:* No, from B4 to C9.
- ✗ **Oh good. Then I've got more time for shopping in the duty-free.** — Ignoruješ hrozbu zmeškaného přestupu. *Reakce:* Well… how long is your connection?

Teorie: První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: První kondicionál o reálné možnosti: If it leaves forty minutes late, is there any chance I'll …? (po if přítomný čas).  
Vlastní odpověď: Zeptej se, jestli stihneš přestup. Povinné údaje: connection / connecting / transfer / next flight / catch / make it; nesmí obsahovat: shopping

### Otázka 3 · B1+ · CONV-AIRPORT-B2P-01-T9

**Grace:** Let me mark the new gate on your pass. Which gate did I just say?  
*Poznamenám vám na kartu novou bránu. Kterou bránu jsem právě řekl/a?*

- ✓ **You said gate C9. Could you mark that for me?** — C9 je nová brána. *Reakce:* Certainly. I've marked C9 here.
- ✗ **You said I should stay at B4, so could you circle the old number that's already printed there?** — B4 byla brána před změnou. *Reakce:* It's moved from B4 to C9.
- ✗ **I think you said gate C19, near the end of the concourse after the passport checks.** — Nová brána je C9. *Reakce:* C9, just one digit.

Teorie: Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Potvrď novou bránu číslem a písmenem. Původní brána byla B4.  
Vlastní odpověď: Uveď novou bránu C9. Povinné údaje: c9 / c 9; nesmí obsahovat: b4|c19

### Otázka 4 · B1+ · CONV-AIRPORT-B2P-01-T3

**Grace:** That does make things a little tighter, I'm afraid. How long is your connection?  
*To situaci bohužel trochu komplikuje. Jak dlouhý máte přestup?*

- ✓ **Only {connection_n} minutes, which was tight enough even before the delay.** — Přesný údaj z karty a vztažná věta which, která komentuje celou situaci. *Reakce:* Hmm, that is tight.
- ✗ **My connection is in {city}, if that helps.** — Ptá se na délku přestupu, ne na místo. *Reakce:* I mean how long you have between flights.
- ✗ **I've got {connection_wrong} minutes between the two flights, so there's really no rush at all.** — Délka přestupu nesouhlasí s kartou. *Reakce:* Then you should be fine. Are you sure?

Teorie: Čísla, časy a data (`VOC-NUMBERS-TIMES`), Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`)  
Nápověda: Řekni přesný čas z karty a doplň vztažnou větou: …, which was tight enough even before the delay (což bylo málo už před zpožděním).  
Vlastní odpověď: Řekni, jak dlouhý máš přestup. Povinné údaje: {connection_n} ; minute / minutes / connection

### Otázka 5 · B2+ · CONV-AIRPORT-B2P-01-T4

**Grace:** Then you might be lucky. The airline usually holds the connecting flight if several passengers are transferring.  
*Pak možná budete mít štěstí. Aerolinka obvykle na navazující let počká, když přestupuje víc cestujících.*

- ✓ **I see. And supposing I did miss it — would the airline put me on the next available flight?** — Hypotetická otázka (supposing…, would…) na náhradní řešení. *Reakce:* Yes, it would.
- ✗ **I see. And if I miss it, I'll simply walk to {city}.** — Nesmyslné řešení. *Reakce:* That's a very long walk!
- ✗ **Great, so the connecting flight will definitely wait for me, then.** — Might znamená možná, ne určitě. *Reakce:* I said you might be lucky — it isn't guaranteed.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Hypotéza: Supposing I did miss it, would the airline …? (Dejme tomu, že bych ho zmeškal/a, …by…?)  
Vlastní odpověď: Zeptej se, co když přestup zmeškáš. Povinné údaje: miss / missed ; next / another / later / rebook / new; nesmí obsahovat: definitely|walk

### Otázka 6 · B2+ · CONV-AIRPORT-B2P-01-T5

**Grace:** Yes — you'd be rebooked automatically. Had the delay been over two hours, you'd also have been given a meal voucher.  
*Ano — automaticky by vám změnili rezervaci. Kdyby zpoždění bylo přes dvě hodiny, dostal/a byste i poukaz na jídlo.*

- ✓ **I see — so with a forty-minute delay I'm not entitled to a meal voucher, is that right?** — Ověříš, co z inverze (Had the delay been…) plyne pro tebe. *Reakce:* That's right, I'm afraid.
- ✗ **Great, so I'll get a free meal anyway — where exactly do I pick up the voucher, and how much is it worth?** — Poukaz by byl až při zpoždění přes dvě hodiny. *Reakce:* I'm afraid not — only if the delay were over two hours.
- ✗ **So the delay is going to be over two hours now?** — Grace mluvila hypoteticky; zpoždění je čtyřicet minut. *Reakce:* No, it's forty minutes — I was just explaining the rules.

Teorie: Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Grace mluví inverzí: Had the delay been… = If the delay had been… Ověř, co z toho plyne: So …, is that right?  
Vlastní odpověď: Ověř, jestli máš nárok na poukaz na jídlo. Povinné údaje: voucher / meal / food / entitled / free; nesmí obsahovat: pick up|anyway|how much is it worth

### Otázka 7 · B2+ · CONV-AIRPORT-B2P-01-T10

**Grace:** I can send a note to our connecting-flight team. What would you like me to tell them about your transfer before you leave for the gate?  
*Mohu poslat zprávu týmu, který má na starosti přestupy. Co jim mám o vašem přestupu říct, než půjdete k bráně?*

- ✓ **Could you let them know that I originally had {connection_n} minutes to change planes in {hub} and may now miss the connection?** — Předáš místo přestupu a původní čas podle karty. *Reakce:* I'll pass both details on.
- ✗ **Please tell them I've decided to stay at the airport until tomorrow instead of going on to {city} this morning.** — Tvým cílem je přestup stihnout, nebo se nechat přebookovat. *Reakce:* You may still be able to connect today.
- ✗ **Could you tell them I had {connection_wrong} minutes to transfer in {hub}, so there's no need to check whether I'll make it?** — Čas přestupu nesouhlasí s kartou a zpoždění ho ohrožuje. *Reakce:* I'll need the original time from your booking.

Teorie: Nepřímá řeč (reported speech) (`GR-B2-REPORTED-SPEECH`), Vyjednávání (`FN-NEGOTIATION`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Předej větu zdvořile pomocí Could you let them know that…? Uveď místo i délku původního přestupu.  
Vlastní odpověď: Uveď místo přestupu a kolik minut na něj původně bylo. Povinné údaje: {hub} ; {connection_n} ; minutes / minute; nesmí obsahovat: {connection_wrong}|until tomorrow

### Otázka 8 · B2+ · CONV-AIRPORT-B2P-01-T6

**Grace:** That's right, I'm afraid — the meal vouchers only apply to longer delays. Is there anything else I can help you with?  
*Přesně tak, bohužel — poukazy na jídlo platí jen při delším zpoždění. Mohu vám ještě s něčím pomoci?*

- ✓ **Fair enough. In that case, could you point me in the direction of gate C9?** — Zdvořilá prosba s ustáleným spojením point me in the direction of; nová brána je C9. *Reakce:* Of course.
- ✗ **That's good. Could you phone my family for me and tell them I'll probably be a bit late?** — Nepřiměřená žádost. *Reakce:* I'm afraid I can't do that.
- ✗ **Fair enough. Could you point me in the direction of gate B4, then?** — B4 je stará brána; nová je C9. *Reakce:* Your gate is C9 now, not B4.

Teorie: Prosby a žádosti (`FN-POLITE-REQUEST`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Zdvořilá prosba o cestu: Could you point me in the direction of …? (Mohl/a byste mi ukázat směr k…?)  
Vlastní odpověď: Zeptej se na cestu k nové bráně. Povinné údaje: c9 / c 9 ; where / way / find / get / direction / point; nesmí obsahovat: b4|b 4|phone my family

### Otázka 9 · B2+ · CONV-AIRPORT-B2P-01-T7

**Grace:** Go through passport control, then follow the signs for gates C1 to C20. It's about ten minutes on foot.  
*Projděte pasovou kontrolou a pak sledujte značení k branám C1 až C20. Pěšky je to asi deset minut.*

- ✓ **So, once I'm through passport control, I just follow the signs for the C gates. Thanks!** — Shrneš cestu a ověříš ji. *Reakce:* Exactly.
- ✗ **So I don't actually need to go through passport control at all to get to the C gates, then?** — Grace řekla, že pasovou kontrolou projít musíš. *Reakce:* You do — it's on the way.
- ✗ **So it's a ten-minute bus ride from here, then?** — Je to deset minut pěšky. *Reakce:* No, it's on foot.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Ověř porozumění shrnutím: So, once I'm through passport control, I just follow the signs…  
Vlastní odpověď: Shrň cestu k bráně. Povinné údaje: passport ; sign / signs / c gates / follow; nesmí obsahovat: bus|don't need to go

### Otázka 10 · B2+ · CONV-AIRPORT-B2P-01-T8

**Grace:** Exactly — and keep an eye on the departure boards, in case the gate changes again. Anything else I can help you with?  
*Přesně tak — a sledujte odletové tabule, kdyby se brána znovu změnila. Mohu vám ještě s něčím pomoci?*

- ✓ **No, that's all. I'll head straight to the gate now, just in case.** — Rozhodnutí s will — s krátkým přestupem jdeš hned. *Reakce:* Good luck!
- ✗ **No, that's all. I think I'm going to sleep here on the bench until tomorrow morning.** — Odlétáš dnes, spát tu nebudeš. *Reakce:* Er… your flight leaves today!
- ✗ **Yes, can you make the plane wait for me, please?** — To nemůže zařídit. *Reakce:* I'm afraid I can't do that.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Rozhodnutí teď: I'll head straight to the gate (zamířím rovnou k bráně); just in case = pro jistotu.  
Vlastní odpověď: Ukonči rozhovor a řekni, co teď uděláš. Povinné údaje: gate ; go / straight / now / head / way; nesmí obsahovat: sleep|tomorrow|wait for me

## CONV-AIRPORT-B2P-02 — Zrušený let a přebookování (Letiště)

**Cíl:** Diplomaticky vyjednej co nejdřívější náhradní let, ubytování, informaci o kompenzaci a odmítni poukázku místo peněz.  
**Karta cestovatele:** Tvůj let AA {flight} do města {city_cs} byl zrušen. Chceš nejbližší možný let (i s jinou společností); když poletíš až zítra, potřebuješ hotel. Chceš vědět, jestli máš nárok na kompenzaci, a poukázku místo peněz nechceš. Zítra v devět máš být v práci.  
**Postava:** Sophie — Check-in  
**Výchozí stanoviště:** Přebookování u aerolinky (`airport_rebooking`)

**Úkol pro AI**

- Požádej o nejbližší možný let, klidně s jinou společností. (povinné). Podmínka: Ask for the earliest rebooking and say you are willing to fly on another airline.
- Zeptej se na hotel, pokud poletíš až zítra. (povinné). Podmínka: Ask for overnight accommodation if there is no flight before tomorrow.
- Zeptej se na nárok na finanční kompenzaci. (povinné). Podmínka: Ask whether you are entitled to monetary compensation.
- Zdvořile odmítni poukázku místo peněz. (povinné). Podmínka: Decline a voucher and say you would prefer monetary compensation.
- Uveď zrušený let AA {flight} do města {city_cs}. (navíc). Podmínka: Identify the cancelled flight as AA {flight} to {city}.

**Varianty údajů**

| # | flight | city | city_cs |
|---|---|---|---|
| 0 | 214 | Edinburgh | Edinburgh |
| 1 | 302 | Dublin | Dublin |
| 2 | 118 | Lisbon | Lisabon |

### Otázka 1 · B2+ · CONV-AIRPORT-B2P-02-T1

**Sophie:** Good evening. I'm afraid flight AA {flight} has been cancelled due to a technical problem.  
*Dobrý večer. Bohužel let AA {flight} byl kvůli technické závadě zrušen.*

- ✓ **That's really unfortunate. Could you tell me what options are available?** — Klidná diplomatická reakce a nepřímá otázka na možnosti. *Reakce:* Of course.
- ✗ **Oh well, I'll just stay at the airport forever.** — Nepomáhá k řešení. *Reakce:* Let's find you a solution instead.
- ✗ **Unbelievable! You people can't organise anything.** — Útočný tón; pracovnice za zrušení nemůže. *Reakce:* I understand you're upset.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Zachovej klid a zeptej se diplomaticky: Could you tell me what options are available?  
Vlastní odpověď: Zeptej se diplomaticky na možnosti. Povinné údaje: options / alternatives / what can / next flight / rebook / available; nesmí obsahovat: unbelievable|you people|forever; zdvořilý tón

### Otázka 2 · B2+ · CONV-AIRPORT-B2P-02-T2

**Sophie:** I'm very sorry for the disruption. The next available flight with us leaves tomorrow at seven fifteen in the morning.  
*Velmi se omlouváme za komplikace. Nejbližší volný let s námi odlétá zítra v sedm patnáct ráno.*

- ✓ **I was wondering whether I could be booked on a partner airline tonight instead.** — Diplomatická formulace (I was wondering whether) s trpným rodem; chceš nejbližší let. *Reakce:* Let me check.
- ✗ **Tomorrow at seven fifteen is absolutely perfect for me, there's no hurry at all.** — Na kartě chceš co nejdřívější let. *Reakce:* All right, I'll book that.
- ✗ **Could you book me on a flight that has already left?** — Nesmyslná žádost. *Reakce:* I'm afraid that's impossible.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Trpný rod (passive) (`GR-B2-PASSIVE`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Velmi zdvořilý dotaz: I was wondering whether I could be booked on … (trpný rod: být zarezervován).  
Vlastní odpověď: Zdvořile se zeptej na dřívější let s jinou společností. Povinné údaje: tonight / today / earlier / partner / another airline / other airline / sooner; nesmí obsahovat: no hurry|already left

### Otázka 3 · B2+ · CONV-AIRPORT-B2P-02-T3

**Sophie:** Let me check with our partners… I'm afraid all partner flights tonight are fully booked, mainly because of the cancellation.  
*Ověřím to u partnerů… Bohužel všechny lety partnerů dnes večer jsou plně obsazené, hlavně kvůli zrušenému letu.*

- ✓ **I see. In that case, I take it accommodation will be provided for tonight?** — Zdvořile připomeneš nárok na ubytování (I take it…) s trpným rodem will be provided. *Reakce:* Yes, of course.
- ✗ **Then please book me on one of them anyway, full or not.** — Plné lety rezervovat nejde. *Reakce:* I'm afraid there are no seats left.
- ✗ **I see. In that case I'll just sleep on these chairs here until the morning.** — Na kartě potřebuješ hotel. *Reakce:* There's no need for that!

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Vyjednávání (`FN-NEGOTIATION`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Předpokládaný nárok vyjádři zdvořile: I take it accommodation will be provided (předpokládám, že…; trpný rod).  
Vlastní odpověď: Ujisti se, že dostaneš ubytování. Povinné údaje: hotel / accommodation / room / stay / sleep; nesmí obsahovat: chairs|anyway

### Otázka 4 · B2+ · CONV-AIRPORT-B2P-02-T4

**Sophie:** Yes, of course — that goes without saying. We'll give you a hotel voucher and a meal voucher for dinner.  
*Ano, to se rozumí samo sebou. Dostanete poukaz na hotel a na večeři.*

- ✓ **Thank you. Could you also tell me whether I'm entitled to any compensation?** — Nepřímá otázka na kompenzaci se správným slovosledem. *Reakce:* Good question.
- ✗ (gramatická chyba) **Thank you. Could you also tell me whether am I entitled to any compensation?** — Gramatická chyba: v nepřímé otázce není inverze — whether I am entitled. *Reakce:* You're asking about compensation? Let me explain.
- ✗ **Thanks, that's all I need for now.** — Na kartě se chceš zeptat na kompenzaci. *Reakce:* All right. Have a good evening.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Letiště: zpoždění, změny a zrušené lety (`VOC-AIRPORT-DISRUPTION`)  
Nápověda: Nepřímá otázka: Could you tell me whether I'm entitled to …? (po whether slovosled oznamovací věty).  
Vlastní odpověď: Zeptej se na nárok na kompenzaci. Povinné údaje: compensation / money / entitled / claim / refund; nesmí obsahovat: that's all

### Otázka 5 · B1+ · CONV-AIRPORT-B2P-02-T9

**Sophie:** For the hotel voucher, will you be staying one night or two?  
*Kvůli poukázce na hotel potřebuji vědět, jestli zůstanete jednu noc, nebo dvě.*

- ✓ **Just one night, thanks. My new flight is tomorrow morning.** — Čekáš na zítřejší ranní let, takže stačí jedna noc. *Reakce:* I'll prepare a voucher for one night.
- ✗ **Two nights, please. I'd like to take a day off before I go back to work later in the week.** — Podle karty máš být zítra v práci. *Reakce:* The flight we can offer is already tomorrow morning.
- ✗ **Could you book a room for next weekend instead? I can manage without a bed this evening if necessary.** — Hotel potřebuješ dnes kvůli zrušenému letu. *Reakce:* The voucher covers accommodation tonight.

Teorie: Počitatelná a nepočitatelná podstatná jména (`GR-A2-COUNTABLE`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Hotel: příjezd, rezervace a odjezd (`VOC-HOTEL-CHECKIN`)  
Nápověda: Potvrď jednu noc. Náhradní let odlétá zítra ráno.  
Vlastní odpověď: Potvrď, že v hotelu potřebuješ jednu noc. Povinné údaje: one / 1 / a single / just tonight ; night / tonight; nesmí obsahovat: two nights|next weekend

### Otázka 6 · B2+ · CONV-AIRPORT-B2P-02-T5

**Sophie:** Passengers on cancelled flights are usually entitled to compensation, but you'd need to apply online. Alternatively, we can offer you a travel voucher worth two hundred pounds today.  
*Cestující ze zrušených letů mají obvykle nárok na kompenzaci, ale museli byste požádat online. Případně vám dnes můžeme nabídnout cestovní poukázku v hodnotě dvě stě liber.*

- ✓ **Thank you, but what I'd really prefer is to apply for the compensation, if you don't mind.** — Zdvořile odmítneš poukázku a vytýkací větou (What I'd really prefer is…) zvolíš peníze podle karty. *Reakce:* Of course, that's absolutely fine.
- ✗ **A voucher sounds great — I'll take it right away.** — Na kartě poukázku nechceš. *Reakce:* Wonderful, here it is.
- ✗ **I'd rather have both, to be honest — and a free upgrade to business class for my next two trips as well.** — Přehnaný požadavek. *Reakce:* I'm afraid it's one or the other.

Teorie: Vyjednávání (`FN-NEGOTIATION`), Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Vytýkací věta: What I'd really prefer is to … (Čemu bych opravdu dal/a přednost, je…). Zdvořile: if you don't mind.  
Vlastní odpověď: Zdvořile odmítni poukázku a zvol kompenzaci. Povinné údaje: compensation / apply / online / money / cash / claim; nesmí obsahovat: voucher sounds|take it|both|upgrade

### Otázka 7 · B2+ · CONV-AIRPORT-B2P-02-T6

**Sophie:** That's absolutely fine. My colleague said you had to be somewhere early tomorrow?  
*To je v pořádku. Kolega říkal, že zítra brzy musíte někde být?*

- ✓ **Yes, I told him that I had to be at work by nine tomorrow.** — Nepřímá řeč s posunem času (had to) a fakt z karty. *Reakce:* Then let's make sure you get there.
- ✗ **No, I've got nothing to do tomorrow, so it doesn't matter.** — Na kartě máš zítra práci. *Reakce:* I see. Then the morning flight is fine.
- ✗ **Yes, I told him that I could easily start work next week instead, no problem.** — Nesouhlasí s kartou — zítra v devět máš být v práci. *Reakce:* Oh, so there's no rush then?

Teorie: Nepřímá řeč (reported speech) (`GR-B2-REPORTED-SPEECH`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Nepřímá řeč: I told him (that) I had to be at work by nine (have to → had to).  
Vlastní odpověď: Řekni, co jsi kolegovi řekl/a o zítřku. Povinné údaje: work / job / office / meeting ; nine / 9; nesmí obsahovat: next week|nothing to do

### Otázka 8 · B2+ · CONV-AIRPORT-B2P-02-T10

**Sophie:** I can hold the seven fifteen flight while I check one last time with our partners. If a seat tonight did become available, would you want us to call you?  
*Mohu podržet místo na letu v 7:15, než se ještě jednou zeptám partnerských linek. Kdyby se uvolnilo místo na dnešek, chcete, abychom vám zavolali?*

- ✓ **Should a seat become available tonight, I'd appreciate a call so I can take the earlier flight.** — Pokud se uvolní dnešní let, chceš se o něm dozvědět a využít ho. *Reakce:* Of course. I'll leave the earlier option open.
- ✗ **Please cancel the morning booking and wait for a seat later tomorrow, preferably well after lunch.** — Odpolední let ti nepomůže dostat se ráno do práce. *Reakce:* Let's keep the fastest option available to you.
- ✗ **Please confirm tomorrow's flight straight away. I don't want to hear about seats that might become available tonight after all.** — Podle karty potřebuješ nejbližší let. *Reakce:* I can keep tomorrow's seat while we check tonight's flights.

Teorie: Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Podmínku můžeš formulovat jako Should a seat become available… Požádej o kontakt kvůli dřívějšímu letu.  
Vlastní odpověď: Požádej, aby tě kontaktovali v případě uvolnění místa na dřívějším letu. Povinné údaje: call / ring / contact / phone / let me know ; earlier / tonight ; seat / flight / place; nesmí obsahovat: don't want to hear|after lunch|later tomorrow

### Otázka 9 · B2+ · CONV-AIRPORT-B2P-02-T7

**Sophie:** In that case, the seven fifteen flight should get you there in time. If it had left earlier, it would have been even safer, but this is the best option.  
*V tom případě by vás let v sedm patnáct měl dostat včas. Kdyby odlétal dřív, bylo by to ještě jistější, ale tohle je nejlepší možnost.*

- ✓ **I understand. Had I known about the cancellation sooner, I would have tried another route myself.** — Třetí kondicionál s inverzí (Had I known…) a pochopení situace. *Reakce:* I'm sorry we couldn't tell you sooner.
- ✗ **So the flight leaves at seven fifteen this evening, then?** — Let je zítra ráno, ne dnes večer. *Reakce:* No — tomorrow morning at seven fifteen.
- ✗ **Then I want the plane to leave right now, technical problem or not.** — Nemožný požadavek. *Reakce:* I'm afraid that's not possible.

Teorie: Třetí kondicionál (nesplněná minulost) (`GR-B2-THIRD-CONDITIONAL`), Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Třetí kondicionál s inverzí: Had I known …, I would have … (= If I had known…) — formálnější a stručnější.  
Vlastní odpověď: Reaguj třetím kondicionálem. Povinné údaje: known / knew / realised / realized / told; nesmí obsahovat: this evening|right now

### Otázka 10 · B1+ · CONV-AIRPORT-B2P-02-T8

**Sophie:** Here are your vouchers and your new boarding pass. I'm sorry again for the inconvenience.  
*Tady jsou vaše poukazy a nový palubní lístek. Ještě jednou se omlouváme za nepříjemnosti.*

- ✓ **Thank you for sorting everything out so efficiently.** — Zdvořilé poděkování s frázovým slovesem sort out. *Reakce:* You're welcome. Have a good rest.
- ✗ **Whatever. Just make sure it never happens to me or anyone else again.** — Nezdvořilé; pracovnice ti pomohla. *Reakce:* I'll pass that on.
- ✗ **Thanks. And where can I buy a ticket for a flight tonight?** — Lety dnes večer jsou plné. *Reakce:* I'm afraid there's nothing tonight.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Sort out = vyřešit, zařídit. Poděkuj klidně i po nepříjemné situaci.  
Vlastní odpověď: Poděkuj za vyřízení. Povinné údaje: thank / thanks / appreciate / grateful; nesmí obsahovat: whatever|tonight

## CONV-AIRPORT-B2P-03 — Ztracené zavazadlo a hlášení škody (Letiště)

**Cíl:** Nahlas ztracené zavazadlo, popiš ho, domluv doručení do hotelu, nahlas poškozené zavazadlo a diplomaticky vyjednej opravu.  
**Karta cestovatele:** Přiletěl/a jsi letem AA {flight} z města {city_cs}. Tvoje zavazadlo ({bag_cs}) nedorazilo. Druhé zavazadlo je poškozené: {damage_cs} (lituješ, že sis nevzal/a pevnější kufr). Bydlíš v hotelu Academy na River Street a zavazadlo potřebuješ doručit tam.  
**Postava:** Noah — Baggage Services  
**Výchozí stanoviště:** Výdej zavazadel a reklamace (`airport_baggage`)

**Úkol pro AI**

- Nahlas ztrátu zavazadla z letu AA {flight}. (povinné). Podmínka: Report that luggage did not arrive and give flight AA {flight}.
- Popiš zavazadlo podle karty ({bag_cs}). (povinné). Podmínka: Describe the missing bag with the matching identifying feature {bag_key}.
- Domluv doručení do hotelu Academy na River Street. (povinné). Podmínka: Ask for or agree to delivery at the fictional Academy Hotel on River Street.
- Nahlas poškození druhého zavazadla ({damage_cs}). (povinné). Podmínka: Report damage to the other bag involving {damage_key}.
- Zeptej se na dobu vyřízení. (navíc). Podmínka: Ask how long the claim will take to process or when the luggage will arrive.

**Varianty údajů**

| # | flight | city | city_cs | bag | bag_key | bag_wrong | bag_wrong_key | bag_cs | damage | damage_key | damage_cs |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 214 | Edinburgh | Edinburgh | a large red suitcase with a black handle | red | a small green bag | green | velký červený kufr s černým držadlem | the handle has been broken off | handle | ulomené držadlo |
| 1 | 302 | Dublin | Dublin | a dark blue rucksack | blue|rucksack | a brown leather bag | brown | tmavě modrý batoh | one of the wheels is missing | wheel|wheels | chybí kolečko |
| 2 | 118 | Lisbon | Lisabon | a grey hard-shell suitcase | grey|gray | a black sports bag | black | šedý skořepinový kufr | the zip is torn | zip|zipper | roztržený zip |

### Otázka 1 · B2+ · CONV-AIRPORT-B2P-03-T1

**Noah:** Good afternoon. Baggage services. What seems to be the problem?  
*Dobré odpoledne. Služby pro zavazadla. O jaký problém jde?*

- ✓ **Good afternoon. I'm afraid my luggage hasn't arrived — I was on flight AA {flight} from {city}.** — Zdvořilý začátek, předpřítomný čas a údaje o letu z karty. *Reakce:* I'm sorry to hear that.
- ✗ **Good afternoon. I'd like to send a parcel to {city}, please.** — Balík neposíláš, hledáš zavazadlo. *Reakce:* I'm afraid we don't send parcels.
- ✗ **Good afternoon. My suitcase arrived on time, but I don't like the colour, so I'd like a new one.** — Nesmysl; zavazadlo nedorazilo. *Reakce:* Er… I can't help you with that.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`)  
Nápověda: I'm afraid my suitcase hasn't arrived (předpřítomný čas: stále nedorazil).  
Vlastní odpověď: Nahlas, že zavazadlo nedorazilo. Povinné údaje: suitcase / bag / luggage / rucksack / case ; lost / missing / not arrive / not arrived / not come / never arrived / not here / turned up; nesmí obsahovat: parcel|colour

### Otázka 2 · B2+ · CONV-AIRPORT-B2P-03-T2

**Noah:** I'm sorry to hear that; let's see if we can track it down. Can you describe it for me, including any labels?  
*To mě mrzí, zkusíme ho dohledat. Můžete ho popsat, včetně případných visaček?*

- ✓ **It's {bag}, which has my name on a luggage tag.** — Přesný popis z karty a vztažná věta which. *Reakce:* Thank you, that helps.
- ✗ **It's {bag_wrong}, and it's got a few stickers on it.** — Popis nesouhlasí s kartou. *Reakce:* Are you sure? That doesn't match the tag number.
- ✗ **It's a normal suitcase, like all the others.** — Bez popisu se zavazadlo hledá špatně. *Reakce:* Could you be more specific?

Teorie: Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`), Sdělení údajů o sobě (`FN-GIVING-INFO`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`)  
Nápověda: Popiš přesně podle karty a připoj vztažnou větu: …, which has my name on a luggage tag.  
Vlastní odpověď: Popiš zavazadlo. Povinné údaje: {bag_key}; nesmí obsahovat: {bag_wrong_key}|normal suitcase

### Otázka 3 · B1+ · CONV-AIRPORT-B2P-03-T9

**Noah:** And was this bag checked in, or did you take it into the cabin with you?  
*A tohle zavazadlo jste odbavil/a, nebo jste si ho vzal/a s sebou na palubu?*

- ✓ **It was checked in. It never came out on the carousel.** — Jde o odbavené zavazadlo, které nedorazilo k pásu. *Reakce:* Thanks. I'll check the baggage system.
- ✗ **I left it with a friend before the flight, so it probably hasn't been anywhere near the airport today.** — Karta uvádí ztrátu zavazadla při přepravě. *Reakce:* If you checked it in, it should have a tracking record.
- ✗ **I took it into the cabin myself and left it in the overhead locker just before getting off the plane.** — Řešíš zavazadlo, které nedorazilo z přepravy. *Reakce:* In that case we'd be looking at the cabin rather than the baggage system.

Teorie: Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`)  
Nápověda: Popiš dokončené odbavení v minulém čase. I checked it in znamená, že šlo do nákladového prostoru.  
Vlastní odpověď: Potvrď, že šlo o odbavené zavazadlo. Povinné údaje: checked in / checked it in / checked bag / hold luggage; nesmí obsahovat: overhead locker|left it with a friend

### Otázka 4 · B2+ · CONV-AIRPORT-B2P-03-T3

**Noah:** Thank you. I've checked the system — it seems your bag was loaded onto a flight to Manchester by mistake.  
*Děkuji. Podíval jsem se do systému — zdá se, že vaše zavazadlo omylem naložili na let do Manchesteru.*

- ✓ **So it must have been sent to Manchester instead. When will it get here?** — Dedukce s trpným rodem a praktická otázka na doručení. *Reakce:* Let me check.
- ✗ **So it can't have left {city} at all, then.** — Odporuje tomu, co právě řekl. *Reakce:* Actually, it did — it went to Manchester.
- ✗ **So you lost it on purpose? I'm quite sure somebody here wanted to keep my suitcase.** — Obviňování bez důvodu. *Reakce:* Certainly not — it was a mistake.

Teorie: Modální slovesa dedukce (must have, can't have) (`GR-B2-MODALS-DEDUCTION`), Trpný rod (passive) (`GR-B2-PASSIVE`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`)  
Nápověda: Dedukce + trpný rod: it must have been sent to … (muselo být posláno). Pak se zeptej, kdy dorazí.  
Vlastní odpověď: Shrň, co se stalo, a zeptej se, kdy zavazadlo dorazí. Povinné údaje: manchester / it ; when / how long / arrive / get here / back / deliver; nesmí obsahovat: purpose

### Otázka 5 · B1+ · CONV-AIRPORT-B2P-03-T4

**Noah:** It should arrive on the first flight tomorrow morning. Would you like us to deliver it to your hotel?  
*Mělo by dorazit prvním letem zítra ráno. Máme vám ho doručit do hotelu?*

- ✓ **Yes, please. I'm staying at the Academy Hotel on River Street.** — Přijmeš doručení a řekneš adresu z karty. *Reakce:* Perfect.
- ✗ **No, I'll come back to the airport at midnight to collect it myself.** — Na kartě chceš doručení do hotelu. *Reakce:* Are you sure? Delivery is free.
- ✗ **Yes, please deliver it to my flat in Prague.** — Bydlíš v hotelu, ne v Praze. *Reakce:* I'm afraid we can only deliver locally.

Teorie: Sdělení údajů o sobě (`FN-GIVING-INFO`), Přítomný průběhový čas a domluvené plány (`GR-A2-PRESENT-CONTINUOUS`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`), Nabídky a reakce na ně (`FN-OFFER`)  
Nápověda: Kde bydlíš: I'm staying at … (přítomný průběhový čas pro dočasný pobyt).  
Vlastní odpověď: Domluv doručení do hotelu. Povinné údaje: hotel / academy / river street; nesmí obsahovat: prague|collect|midnight

### Otázka 6 · B2+ · CONV-AIRPORT-B2P-03-T10

**Noah:** If the hotel couldn't accept bags while you were out, would you prefer the driver to make another attempt later or bring yours back here for collection?  
*Kdyby hotel nemohl převzít zavazadlo, když budete pryč, má řidič zkusit doručit ho později, nebo ho vrátit sem k vyzvednutí?*

- ✓ **If reception couldn't accept it straight away, could the driver try the hotel again later, please?** — Dáváš přednost dalšímu pokusu o doručení do hotelu. *Reakce:* I'll add a note to try the hotel again if necessary.
- ✗ **Please ask the driver to leave the bag on the pavement by the hotel entrance if reception is closed for the day.** — Potřebuješ předání zavazadla v hotelu, kde ho někdo převezme. *Reakce:* We need to hand it over to someone.
- ✗ **In that case, please ask the driver to bring it back to the airport. I can collect it myself at the weekend.** — Karta říká, že ho potřebuješ doručit do hotelu. *Reakce:* We can try the hotel later so you won't need to come back.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Prosby a žádosti (`FN-POLITE-REQUEST`)  
Nápověda: Upřednostni doručení do hotelu. Pro hypotetickou prosbu použij If reception couldn't… could the driver…?  
Vlastní odpověď: Požádej o další pokus o doručení do hotelu. Povinné údaje: hotel / reception ; later / again / second attempt / another attempt; nesmí obsahovat: back to the airport|pavement

### Otázka 7 · B2+ · CONV-AIRPORT-B2P-03-T5

**Noah:** Perfect, I've added that to the report. While we're at it, was anything else damaged during the flight?  
*Výborně, doplnil jsem to do hlášení. Když už jsme u toho, poškodilo se během letu ještě něco?*

- ✓ **Actually, yes — my other bag was damaged: {damage}. I wish I'd brought a sturdier one.** — Trpný rod, přesný popis škody z karty a wish + předminulý čas pro lítost. *Reakce:* I'm sorry.
- ✗ **No, everything else is fine, thank you.** — Na kartě máš poškozené zavazadlo. *Reakce:* Good to hear.
- ✗ **Actually, yes. I damaged my other bag myself when I dropped it.** — Škodu jsi nezpůsobil/a ty. *Reakce:* Then I'm afraid we can't help with that.

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Wish a lítost nad minulostí (I wish I'd known) (`GR-B2P-WISH`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`), Stížnost (`FN-COMPLAINT`)  
Nápověda: Trpný rod pro škodu (my other bag was damaged) a lítost: I wish I'd brought … (Kéž bych si byl/a vzal/a…).  
Vlastní odpověď: Nahlas poškození druhého zavazadla. Povinné údaje: {damage_key} ; damaged / broken / torn / missing / ripped; nesmí obsahovat: myself|everything else is fine

### Otázka 8 · B2+ · CONV-AIRPORT-B2P-03-T6

**Noah:** I'm sorry. You'll need to fill in this damage report. If the bag had been packed in a protective cover, it might not have happened, I'm afraid.  
*Je mi líto. Budete muset vyplnit tento protokol o škodě. Kdyby bylo zavazadlo zabalené v ochranném obalu, možná by se to nestalo.*

- ✓ **I see your point, but if it had been handled more carefully, it wouldn't be in this state now.** — Zdvořilý nesouhlas a smíšený kondicionál: minulá příčina, přítomný následek. *Reakce:* That's fair.
- ✗ **You're right, it's completely my fault — forget about it.** — Na kartě chceš škodu nahlásit; vzdát se nemusíš. *Reakce:* Are you sure you don't want to report it?
- ✗ **That's rubbish, you broke it and you know it!** — Hrubý tón. *Reakce:* Please, let's keep this calm.

Teorie: Smíšený kondicionál (minulá příčina, přítomný následek) (`GR-B2P-MIXED-CONDITIONAL`), Vyjednávání (`FN-NEGOTIATION`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Diplomatický nesouhlas smíšeným kondicionálem: if it had been handled more carefully (minulost), it wouldn't be in this state now (přítomnost).  
Vlastní odpověď: Zdvořile nesouhlas a řekni, co by pomohlo. Povinné údaje: handled / carefully / careful / treated / thrown / staff / airline; nesmí obsahovat: rubbish|my fault|forget

### Otázka 9 · B2+ · CONV-AIRPORT-B2P-03-T7

**Noah:** That's fair. Once you've filled in the form, we'll arrange a repair or a refund.  
*To je fér. Jakmile formulář vyplníte, zařídíme opravu nebo náhradu.*

- ✓ **Great. I'll fill it in right now. How long does it usually take to process?** — Frázové sloveso se zájmenem uprostřed a praktická otázka. *Reakce:* Usually about two weeks.
- ✗ (gramatická chyba) **Great. I'll fill in it right now. How long does it usually take to process it?** — Gramatická chyba: u frázového slovesa jde zájmeno doprostřed — fill it in. *Reakce:* Thank you — here's a pen.
- ✗ **I'd rather not fill anything in, to be honest.** — Bez protokolu náhradu nedostaneš. *Reakce:* Then I'm afraid we can't process a claim.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Letiště: ztracené a poškozené zavazadlo (`VOC-AIRPORT-BAGGAGE`)  
Nápověda: Frázové sloveso fill in (vyplnit): zájmeno jde doprostřed — fill it in.  
Vlastní odpověď: Řekni, že formulář vyplníš, a zeptej se, jak dlouho to trvá. Povinné údaje: fill / complete / form / now; nesmí obsahovat: rather not

### Otázka 10 · B2+ · CONV-AIRPORT-B2P-03-T8

**Noah:** Usually about two weeks, although it can take longer in busy periods. Here's your reference number. Please keep it safe.  
*Obvykle asi dva týdny, i když v rušných obdobích to může trvat déle. Tady je vaše referenční číslo. Dobře si ho schovejte.*

- ✓ **Thank you — I'll keep the reference handy in case I need to chase it up.** — Poděkování a frázové sloveso chase up. *Reakce:* Good idea.
- ✗ **Thanks. So my suitcase won't arrive for another two weeks, then?** — Kufr přijde zítra; dva týdny trvá vyřízení škody. *Reakce:* No, the suitcase comes tomorrow — two weeks is for the repair.
- ✗ **Two weeks? That's absurd. I demand all my money back today, in cash, right here!** — Útočný tón po vyřízené záležitosti. *Reakce:* I'm afraid that's the procedure.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`)  
Nápověda: Chase up = urgovat, připomenout se. Poděkuj a potvrď, že číslo schováš.  
Vlastní odpověď: Poděkuj a potvrď, že si číslo schováš. Povinné údaje: thank / thanks / reference / number / keep; nesmí obsahovat: absurd|demand|two weeks

## CONV-AIRPORT-B1P-04 — Nástup u odletové brány (Letiště)

**Cíl:** Ověř pokyny k nástupu a domluv postup s označeným příručním zavazadlem.  
**Karta cestovatele:** Letíš do {city_cs}, na kartě máš bránu {gate} a skupinu {group}. Pro nástup si ověř čas i správnou řadu. Příruční zavazadlo dostalo visačku u přepážky. V oddělené tašce chceš mít {carry_cs}.  
**Postava:** Sophie — Check-in  
**Výchozí stanoviště:** Čekací zóna u odletové brány (`airport_gate`)

**Úkol pro AI**

- Ověř bránu a uveď cíl letu. (povinné). Podmínka: Ask whether this is gate {gate} for the flight to {city}.
- Ověř, kdy nastupuje tvoje skupina {group}. (povinné). Podmínka: Ask or confirm when boarding starts for group {group}.
- Zeptej se na předání příručního zavazadla s visačkou. (povinné). Podmínka: Ask where to hand over a tagged cabin bag at the gate.
- Ověř, že si můžeš vzít do kabiny {carry_cs}. (navíc). Podmínka: Ask to keep the {carry} with you in the cabin.

**Varianty údajů**

| # | city | city_cs | gate | group | time | carry | carry_cs |
|---|---|---|---|---|---|---|---|
| 0 | Dublin | Dublinu | C4 | 2 | 09:40 | tablet | tablet |
| 1 | Oslo | Osla | A6 | 3 | 13:15 | book | knihu |
| 2 | Lisbon | Lisabonu | B8 | 4 | 17:25 | headphones | sluchátka |

### Otázka 1 · B1+ · CONV-AIRPORT-B1P-04-T1

**Sophie:** Hello there. Are you here to board a flight, or are you looking for a different part of the terminal?  
*Dobrý den. Chcete nastoupit do letadla, nebo hledáte jinou část terminálu?*

- ✓ **Is this gate {gate} for the flight to {city}?** — Ověřuješ obě informace z karty. *Reakce:* Yes, you're at the right gate.
- ✗ **Could you tell me which train runs from the terminal to the city centre today?** — Hledáš odletovou bránu pro svůj let. *Reakce:* Airport trains are downstairs.
- ✗ **Is this the counter for collecting a suitcase I left on yesterday's flight?** — U brány potřebuješ ověřit nástup. *Reakce:* You need baggage services for that.

Teorie: Tvoření otázek (`GR-A2-QUESTIONS`), Letiště: orientace (`VOC-AIRPORT-ORIENTATION`)  
Nápověda: Ověř bránu i město uvedené na kartě.  
Vlastní odpověď: gate Povinné údaje: {gate} ; {city}

### Otázka 2 · B1+ · CONV-AIRPORT-B1P-04-T2

**Sophie:** You're at the right gate. Boarding begins at {time}, but groups are called in order. Which group is printed on your pass?  
*Jste u správné brány. Nástup začíná v {time}, ale skupiny voláme postupně. Kterou skupinu máte uvedenou na kartě?*

- ✓ **When does group {group} board?** — Zjišťuješ pokyn pro svou skupinu. *Reakce:* Wait until that group is called.
- ✗ **I am in group nine and would like to board with the very first passengers.** — Číslo skupiny neodpovídá kartě. *Reakce:* Can I see your boarding pass?
- ✗ **I don't know my group, but I'll just queue with the priority passengers anyway.** — Skupinu máš na kartě, přednostní nástup uvedený není. *Reakce:* Please check the number on your pass.

Teorie: Čísla, časy a data (`VOC-NUMBERS-TIMES`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Uveď číslo své skupiny a zeptej se, kdy přijde na řadu.  
Vlastní odpověď: group Povinné údaje: group ; {group}

### Otázka 3 · B1+ · CONV-AIRPORT-B1P-04-T3

**Sophie:** When the screen shows your group, go to the reader beside this desk. What time did I say we'd start boarding?  
*Až se na obrazovce objeví vaše skupina, jděte ke čtečce vedle pultu. V kolik jsem říkala, že se začne nastupovat?*

- ✓ **You said boarding begins at {time}.** — Potvrzuješ oznámený čas. *Reakce:* That's right.
- ✗ **We should all go to the reader now and wait there for as long as it takes.** — Máš počkat v čekací zóně na vyvolání skupiny. *Reakce:* The reader isn't open yet.
- ✗ **I think boarding starts at midnight, so I'll come back after dinner.** — Čas se liší od oznámení. *Reakce:* Please listen for updates here.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Zopakuj oznámený čas začátku nástupu.  
Vlastní odpověď: time Povinné údaje: {time}

### Otázka 4 · B2+ · CONV-AIRPORT-B1P-04-T4

**Sophie:** I see there's a tag on your cabin bag. If it was put on at check-in, could you ask where the ground staff need you to leave the bag?  
*Vidím visačku na vašem příručním zavazadle. Pokud jste ji dostal/a při odbavení, zeptáte se, kde ho máte předat pozemnímu personálu?*

- ✓ **Could you tell me where to leave the tagged bag?** — Ověřuješ místo předání. *Reakce:* Keep it with you until you reach the aircraft door.
- ✗ **I'll send my passport down to the hold along with the tagged baggage just in case.** — Pas si ponech u sebe. *Reakce:* Please keep your travel documents handy.
- ✗ **I'd rather take the tag off and put the bag on the floor beside this chair.** — Bez pokynu tašku nenechávej bez dozoru. *Reakce:* Please keep the bag with you.

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Letiště: check-in (`VOC-AIRPORT-CHECKIN`)  
Nápověda: Nepřímou otázkou požádej o pokyn k označené tašce.  
Vlastní odpověď: drop Povinné údaje: bag ; where / which

### Otázka 5 · B1+ · CONV-AIRPORT-B1P-04-T5

**Sophie:** Give the bag to our colleague at the aircraft door. Do you have anything inside that you'll need during the flight?  
*Tašku předejte kolegovi u dveří letadla. Máte v ní něco, co budete potřebovat za letu?*

- ✓ **Can I keep my {carry} with me?** — Upřesňuješ, co chceš mít v kabině. *Reakce:* Yes, keep it in your small personal bag.
- ✗ **No, the things I need during the flight can all stay in the labelled bag in the hold.** — Věc uvedenou na kartě chceš mít u sebe. *Reakce:* You won't be able to reach that bag on board.
- ✗ **I need you to find me a spare suitcase at the last moment so I can check in two more bags.** — Potřebuješ jen oddělit jednu věc. *Reakce:* That would have to go through check-in.

Teorie: Some a any (`GR-A2-SOME-ANY`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Zeptej se, zda věc z karty smíš mít u sebe.  
Vlastní odpověď: carry Povinné údaje: {carry} ; keep / take / cabin / with me

### Otázka 6 · B2+ · CONV-AIRPORT-B1P-04-T6

**Sophie:** The scanner can read the pass on your phone. If the battery were to run out before you reached the reader, what would you do?  
*Čtečka přečte kartu z telefonu. Kdyby se vám telefon vybil dřív, než k ní dojdete, co byste udělal/a?*

- ✓ **I'd ask for a printed boarding pass.** — Navrhuješ platný náhradní postup. *Reakce:* We can print one here.
- ✗ **I'd try going through the reader behind the next passenger without showing a boarding pass.** — Každý ukazuje vlastní palubní kartu. *Reakce:* You'd need a valid pass first.
- ✗ **I'd leave the terminal and come back tomorrow if the phone had charged by then.** — Personál může řešit výpadek telefonu přímo u brány. *Reakce:* Ask us before leaving the gate.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`)  
Nápověda: Požádej personál o pomoc s vytištěním karty.  
Vlastní odpověď: fallback Povinné údaje: print / printed / paper ; pass / boarding

### Otázka 7 · B1+ · CONV-AIRPORT-B1P-04-T7

**Sophie:** The first group is lining up now. The screen will show yours next. Where should you wait until that happens?  
*První skupina se právě řadí. Pak se na obrazovce objeví ta vaše. Kde do té doby počkáte?*

- ✓ **I'll wait in the seating area.** — Uvidíš tabuli a uslyšíš vyvolání. *Reakce:* Keep the pass handy.
- ✗ **I'll queue in front of the reader with the first group, then step out later if needed.** — U čtečky nech prostor vyvolané skupině. *Reakce:* Come back when we call yours.
- ✗ **I'll wait outside the terminal by the taxi rank until my group number appears.** — Odtamtud na tabuli neuvidíš. *Reakce:* Please stay near the gate.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Zůstaň v čekací zóně a sleduj tabuli.  
Vlastní odpověď: wait Povinné údaje: wait / stay ; seats / seating / waiting area / gate

### Otázka 8 · B1+ · CONV-AIRPORT-B1P-04-T8

**Sophie:** That's your group on the screen now. What will you show at the reader?  
*Na tabuli je teď vaše skupina. Co ukážete u čtečky?*

- ✓ **I'll show my boarding pass.** — Karta patří ke čtečce. *Reakce:* Right, you can board now.
- ✗ **I'll scan my hotel key and give the boarding pass to another passenger in my group.** — Čtečka ověřuje tvoji vlastní palubní kartu. *Reakce:* Please show the pass with your name.
- ✗ **I'll scan the baggage tag and leave my boarding pass in my pocket.** — Visačka ke čtečce palubních karet nepatří. *Reakce:* Have your boarding pass ready.

Teorie: Letiště: check-in (`VOC-AIRPORT-CHECKIN`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: U čtečky budeš potřebovat palubní kartu.  
Vlastní odpověď: pass Povinné údaje: boarding pass / pass on my phone; nesmí obsahovat: baggage tag, luggage tag, hotel key, leave my boarding pass, give the boarding pass

### Otázka 9 · B1+ · CONV-AIRPORT-B1P-04-T9

**Sophie:** That scan went through. Keep your tagged bag until the aircraft door, and enjoy your flight.  
*Čtečka kartu přijala. Označenou tašku si nechte až ke dveřím letadla. Příjemný let.*

- ✓ **Thanks for your help.** — Zdvořile ukončuješ rozhovor u brány. *Reakce:* Have a good flight.
- ✗ **I'll leave the tagged bag beside the reader on my way out of the boarding area.** — Tašku předáš až u dveří letadla. *Reakce:* Take it with you, please.
- ✗ **I'll go all the way back to check-in and try to get a boarding pass for another flight.** — Nástup byl ověřen pro tvůj let. *Reakce:* This is the right flight.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Poděkuj a pokračuj k letadlu s taškou.  
Vlastní odpověď: thanks Povinné údaje: thank you / thanks

## CONV-RESTAURANT-B1P-01 — Stůl bez rezervace a dnešní nabídka (Restaurace)

**Cíl:** Bez rezervace domluv stůl a krátké čekání, vyber klidné místo, objednej pití podle svého přání a vodu na stůl a zeptej se na speciality dne.  
**Karta cestovatele:** Jste {people_cs} a nemáte rezervaci. Klidně počkáte, pokud to bude do čtvrt hodiny. Chcete stůl v klidném rohu, ne u dveří. K pití chceš {drink_cs} bez ledu a pro stůl vodu z kohoutku. Zajímají tě dnešní speciality.  
**Postava:** James — Waiter  
**Výchozí stanoviště:** Uvítací pult a čekací zóna (`restaurant_host`)

Přesun při `CONV-RESTAURANT-B1P-01-T4` na `restaurant_corner`.

**Úkol pro AI**

- Požádej o stůl pro {people_cs} bez rezervace. (povinné). Podmínka: Ask for a walk-in table for {people} people and say that you can wait briefly.
- Požádej o klidný stůl v rohu. (povinné). Podmínka: Ask for or choose a quiet table in the corner, away from the door.
- Objednej pití z karty ({drink_cs}) bez ledu. (povinné). Podmínka: Order {drink_key} as specified in the card and say you want it without ice.
- Požádej o vodu z kohoutku pro stůl. (povinné). Podmínka: Ask for tap water for the table.
- Zeptej se na dnešní speciality. (navíc). Podmínka: Ask about today's specials.

**Varianty údajů**

| # | people | people_cs | people_wrong | drink | drink_key | drink_wrong | drink_wrong_key | drink_cs |
|---|---|---|---|---|---|---|---|---|
| 0 | two | dva | ten | a glass of orange juice | juice|orange | a glass of red wine | wine | sklenici pomerančového džusu |
| 1 | three | tři | eight | a bottle of sparkling water | sparkling | a bottle of still water | still | láhev perlivé vody |
| 2 | four | čtyři | twelve | a glass of homemade lemonade | lemonade | a glass of cola | cola | sklenici domácí limonády |

### Otázka 1 · B2+ · CONV-RESTAURANT-B1P-01-T1

**James:** Good evening! Welcome to the Academy Kitchen. I'm afraid we're rather busy tonight — have you got a reservation?  
*Dobrý večer! Vítejte v Academy Kitchen. Dnes večer máme bohužel dost plno — máte rezervaci?*

- ✓ **Good evening. I'm afraid we haven't, but we'd be happy to wait if a table for {people} becomes free soon.** — Krátká odpověď a ochota počkat; počet lidí odpovídá kartě. *Reakce:* That's kind of you. Let me check.
- ✗ **Good evening. No, but we'd like you to order a taxi to the station for us first.** — Taxi neobjednáváte, chcete stůl. *Reakce:* Er… would you like a table, or a taxi?
- ✗ **Good evening. Yes, we booked a table for {people_wrong} under the name Smith last week.** — Rezervaci nemáte a počet lidí nesouhlasí. *Reakce:* Hmm, I can't find a booking for {people_wrong} under Smith.

Teorie: Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`), Sdělení údajů o sobě (`FN-GIVING-INFO`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Krátká odpověď (I'm afraid we haven't) a nabídka, že počkáte: we'd be happy to wait if a table becomes free (rádi počkáme, jestli se uvolní stůl).  
Vlastní odpověď: Řekni, že nemáte rezervaci, a že na stůl počkáte. Povinné údaje: table / wait / seat ; {people}; nesmí obsahovat: taxi|smith|{people_wrong}

### Otázka 2 · B1+ · CONV-RESTAURANT-B1P-01-T2

**James:** A table should be free in about ten minutes. Would you like to wait at the bar, or would you rather come back later?  
*Stůl by měl být volný asi za deset minut. Chcete počkat u baru, nebo byste radši přišli později?*

- ✓ **We'll wait at the bar, thanks — ten minutes is no problem at all.** — Rozhodnutí s will a souhlas; čekání odpovídá kartě. *Reakce:* Lovely. I'll come and get you.
- ✗ **Ten minutes? That's far too long — can't you ask someone to leave?** — Nezdvořilé a nepřiměřené; deset minut je podle karty v pořádku. *Reakce:* I'm afraid I can't do that.
- ✗ **We'll come back tomorrow evening instead, if that's all right.** — Na kartě klidně počkáte čtvrt hodiny. *Reakce:* Of course. Would you like to book for tomorrow?

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Rozhodnutí v okamžiku mluvení: We'll wait at the bar (počkáme u baru). Na kartě čtvrt hodiny nevadí.  
Vlastní odpověď: Řekni, že počkáte u baru. Povinné údaje: bar / wait / fine / problem / ok / okay; nesmí obsahovat: tomorrow|leave|too long

### Otázka 3 · B1+ · CONV-RESTAURANT-B1P-01-T8

**James:** I'll tell the bar staff you're waiting for a table. How many people shall I put on the list?  
*Řeknu obsluze u baru, že čekáte na stůl. Kolik lidí mám zapsat na seznam?*

- ✓ **There are {people} of us. We'll wait by the bar.** — Počet odpovídá kartě a potvrzuješ místo čekání. *Reakce:* Lovely, I've got you on the list.
- ✗ **Please put us down for {people_wrong}. They should all arrive in the next few minutes, if the traffic's clear.** — Uvádíš jiný počet hostů, než máš na kartě. *Reakce:* How many places do you actually need tonight?
- ✗ **We're just here for a drink and won't need a table at all unless someone else turns up.** — Chcete počkat na stůl k jídlu. *Reakce:* I can keep you on the waiting list if you're eating.

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Potvrď počet hostů podle karty. There are … of us znamená „je nás …“.  
Vlastní odpověď: Potvrď počet hostů z karty. Povinné údaje: {people} ; us / people / table / guests; nesmí obsahovat: {people_wrong}|won't need

### Otázka 4 · B1+ · CONV-RESTAURANT-B1P-01-T3

**James:** Your table's ready now. Would you like the one by the door, or the one in the corner?  
*Váš stůl je připravený. Chcete ten u dveří, nebo ten v rohu?*

- ✓ **The one in the corner, please — it looks quieter, and it's further from the door.** — Volba podle karty a správné stupňování quieter / further. *Reakce:* Of course. Follow me.
- ✗ **The one by the door, please — we like watching people come and go.** — Na kartě chcete klidný roh, ne u dveří. *Reakce:* Of course, this way.
- ✗ (gramatická chyba) **The one in the corner, please — it looks quieter, and it's more further from the door.** — Gramatická chyba: further už je 2. stupeň, more further je dvojí stupňování. *Reakce:* Further from the door, yes. Follow me.

Teorie: Stupňování přídavných jmen (`GR-A2-COMPARATIVES`), Předložky času a místa (`GR-A2-PREPOSITIONS`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Stupňování: quiet → quieter, far → further (further už je 2. stupeň). Předložky: by the door, in the corner.  
Vlastní odpověď: Vyber stůl v rohu a řekni proč. Povinné údaje: corner / quiet / quieter; nesmí obsahovat: by the door|near the door|next to the door

### Otázka 5 · B1+ · CONV-RESTAURANT-B1P-01-T4

**James:** Here you are. Can I get you anything to drink while you look at the menu?  
*Prosím. Mohu vám přinést něco k pití, zatímco se podíváte do lístku?*

- ✓ **Yes, I'd like {drink}, please, but without ice, if that's possible.** — Objednávka s I'd like a nápoj podle karty (a glass / bottle of …) s přáním bez ledu. *Reakce:* Certainly.
- ✗ **Yes, I'd like {drink_wrong}, please, with plenty of ice.** — Nápoj nesouhlasí s kartou a led nechceš. *Reakce:* {drink_wrong}? Are you sure?
- ✗ **Yes, could you bring us the bill straight away, please?** — Účet na začátku nedává smysl. *Reakce:* The bill? But you haven't ordered yet!

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Počitatelná a nepočitatelná podstatná jména (`GR-A2-COUNTABLE`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Objednávka: I'd like … (chtěl/a bych). Nepočitatelné nápoje počítáme: a glass of, a bottle of. Bez ledu = without ice.  
Vlastní odpověď: Objednej si pití podle karty. Povinné údaje: {drink_key}; nesmí obsahovat: {drink_wrong_key}|bill

### Otázka 6 · B2+ · CONV-RESTAURANT-B1P-01-T9

**James:** I can serve your drink chilled without ice or bring some ice in a separate glass. Which would suit you better?  
*Nápoj mohu podat vychlazený bez ledu nebo přinést led zvlášť ve sklenici. Která možnost vám vyhovuje víc?*

- ✓ **What I'd prefer is the drink chilled, with no ice at all, please.** — Vytýkací věta zdůrazní zdvořilé přání a odpovídá kartě. *Reakce:* Certainly. I'll bring it chilled on its own.
- ✗ **I'd like several ice cubes in the drink and another glass of ice for the table, if that's not too much trouble.** — Karta říká, že má být bez ledu. *Reakce:* You asked for no ice a moment ago.
- ✗ **I'd prefer it hot, if you can warm it up. Please bring a full glass of ice for the drink as well.** — Chladný nápoj bez ledu je dohodnutá kombinace. *Reakce:* I can serve it chilled without adding anything.

Teorie: Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Formální a neformální registr, tón (`FN-REGISTER`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Přání zdůrazni pomocí What I'd prefer is… Podle karty stačí vychlazený nápoj bez ledu.  
Vlastní odpověď: Potvrď, že chceš nápoj vychlazený bez ledu. Povinné údaje: chilled / cold / cool ; no ice / without ice / hold the ice; nesmí obsahovat: extra ice|several ice cubes|prefer it hot

### Otázka 7 · B1+ · CONV-RESTAURANT-B1P-01-T5

**James:** Certainly. And would you like some water for the table as well?  
*Jistě. A chcete i vodu na stůl?*

- ✓ **Yes, please — could we have some tap water, and a few extra glasses?** — Some v prosbě, a few s počitatelným glasses a voda z kohoutku podle karty. *Reakce:* Of course.
- ✗ **Yes, please. And a bottle of your best champagne for everyone at the table, on the house.** — Šampaňské na kartě nemáte a zdarma ho nedostanete. *Reakce:* On the house? I'm afraid not!
- ✗ **No, thank you. We never drink water with our meals.** — Na kartě vodu na stůl chcete. *Reakce:* As you like.

Teorie: Some a any (`GR-A2-SOME-ANY`), Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: V prosbě se používá some: Could we have some tap water? A few extra glasses = pár skleniček navíc.  
Vlastní odpověď: Požádej o vodu z kohoutku. Povinné údaje: water / tap; nesmí obsahovat: champagne|never

### Otázka 8 · B1+ · CONV-RESTAURANT-B1P-01-T6

**James:** Here's the menu. Tonight we also have a couple of specials that aren't on it.  
*Tady je jídelní lístek. Dnes večer máme také pár specialit, které v něm nejsou.*

- ✓ **Lovely. Could you tell us what the specials are tonight?** — Nepřímá otázka se správným slovosledem; speciality tě podle karty zajímají. *Reakce:* Of course.
- ✗ **Lovely. Could you tell us where the nearest supermarket is?** — Supermarket na kartě nemáš; zajímají tě speciality. *Reakce:* There's one round the corner. But what about the specials?
- ✗ **We don't need the specials — just bring us whatever is cheapest.** — Na kartě tě speciality zajímají. *Reakce:* Er… all right, let me know when you're ready.

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Nepřímá otázka: Could you tell us what the specials are? — slovosled oznamovací věty (what the specials are).  
Vlastní odpověď: Zeptej se na dnešní speciality. Povinné údaje: special / specials / today / tonight; nesmí obsahovat: supermarket|cheapest

### Otázka 9 · B1+ · CONV-RESTAURANT-B1P-01-T7

**James:** Tonight it's roast lamb with rosemary, or a vegetarian mushroom pie. I'll give you a few minutes.  
*Dnes je pečené jehněčí s rozmarýnem, nebo vegetariánský houbový koláč. Nechám vám pár minut.*

- ✓ **That sounds delicious. Yes, a few more minutes would be great — we haven't quite decided yet.** — Poděkuješ, požádáš o chvilku (a few more minutes) a předpřítomný čas pro to, že ještě nejste rozhodnutí. *Reakce:* No problem, take your time.
- ✗ **Mushroom pie? Then I'd like the bill now, please. We're leaving.** — Účet hned na začátku nedává smysl. *Reakce:* The bill? But you haven't eaten yet!
- ✗ **Thanks, but we decided everything yesterday, on your website.** — Nesmysl: speciality jsou dnešní, právě jste je slyšeli. *Reakce:* Oh! Then what would you like?

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Poděkování a odpověď na něj (`FN-THANKS`)  
Nápověda: A few more minutes = ještě pár minut. We haven't quite decided yet = ještě jsme se úplně nerozhodli.  
Vlastní odpověď: Poděkuj a řekni, že potřebujete chvilku. Povinné údaje: minute / minutes / time / moment / decide / decided / later; nesmí obsahovat: bill|yesterday

## CONV-RESTAURANT-B1P-02 — Objednávka z lístku (Restaurace)

**Cíl:** Objednej hlavní jídlo a přílohu podle karty, vyber omáčku, řekni, kolik chleba chceš, odmítni dezert, potvrď objednávku a domluv kávu po jídle.  
**Karta cestovatele:** Hlavní jídlo: {main_cs}; příloha: {side_cs}; omáčka: {sauce_cs}. Houby nemáš rád/a. Chleba chceš jen trochu. Dezert nechceš, jen kávu — a tu až po jídle.  
**Postava:** James — Waiter  
**Výchozí stanoviště:** Stůl pro objednávání (`restaurant_order`)

**Úkol pro AI**

- Objednej hlavní jídlo z karty ({main_cs}). (povinné). Podmínka: Order the main dish matching {main_key} and no conflicting main dish.
- Vyber přílohu z karty ({side_cs}). (povinné). Podmínka: Order the side specified by {side_key} and no conflicting side.
- Požádej o omáčku podle karty ({sauce_cs}). (navíc). Podmínka: Ask for the {sauce} sauce.
- Odmítni dezert. (povinné). Podmínka: Politely decline dessert, including without prompting when the meal is already being ordered.
- Objednej kávu až po jídle. (povinné). Podmínka: Request coffee and specify that it is to be served after the meal.

**Varianty údajů**

| # | main | main_cs | main_key | main_wrong | side | side_key | side_wrong | side_wrong_key | side_cs | sauce | sauce_wrong | sauce_cs |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | the grilled chicken | grilované kuře | chicken | the fish and chips | a green salad | salad | some chips | chips | zeleninový salát | garlic | pepper | česneková |
| 1 | the fish and chips | ryba s hranolky | fish | the grilled chicken | some peas | peas | a green salad | salad | hrášek | pepper | garlic | pepřová |
| 2 | the grilled chicken | grilované kuře | chicken | the tomato soup | some roast potatoes | potatoes|potato | some peas | peas | pečené brambory | garlic | pepper | česneková |

### Otázka 1 · B1+ · CONV-RESTAURANT-B1P-02-T1

**James:** Are you ready to order, or would you like me to recommend something?  
*Můžete si objednat, nebo vám mám něco doporučit?*

- ✓ **I think we're ready, thanks. I'd like {main}, please — I've heard it's very good here.** — Objednávka s I'd like, jídlo podle karty a předpřítomný čas (I've heard). *Reakce:* Excellent choice.
- ✗ **I think we're ready. I'd like the wild mushroom risotto with parmesan, please — I've heard it's very good here.** — Houby nemáš rád/a. *Reakce:* The risotto has a lot of mushrooms — is that all right?
- ✗ **Not yet. Could you come back in about an hour?** — Hodina je příliš; podle karty jsi připraven/a. *Reakce:* An hour? Er… of course.

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Objednávka: I'd like the … , please. I've heard it's very good = slyšel/a jsem, že je výborné (předpřítomný čas). Houby na kartě nechceš.  
Vlastní odpověď: Objednej si hlavní jídlo. Povinné údaje: {main_key}; nesmí obsahovat: mushroom|risotto|hour

### Otázka 2 · B1+ · CONV-RESTAURANT-B1P-02-T2

**James:** Excellent choice. Would you like a side dish with that?  
*Výborná volba. Dáte si k tomu přílohu?*

- ✓ **Yes, could I have {side} with it, please? That would be perfect.** — Zdvořilá prosba (could) a příloha z karty. *Reakce:* Of course.
- ✗ **No, thanks. Just the main course for me — I'm honestly not very hungry tonight.** — Na kartě přílohu chceš. *Reakce:* All right.
- ✗ **Yes, could I have {side_wrong} with it, please?** — Příloha nesouhlasí s kartou. *Reakce:* {side_wrong}? Are you sure?

Teorie: Some a any (`GR-A2-SOME-ANY`), Can a could – schopnost a prosba (`GR-A2-CAN-COULD`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Could I have …? = Mohl/a bych dostat …? Přílohu vyber podle karty.  
Vlastní odpověď: Řekni, jakou přílohu chceš. Povinné údaje: {side_key}; nesmí obsahovat: {side_wrong_key}

### Otázka 3 · B1+ · CONV-RESTAURANT-B1P-02-T8

**James:** The side dish comes plain. We can add mushrooms if you like. Which version would you prefer?  
*Příloha se podává bez přísad. Můžeme do ní přidat houby. Kterou variantu si dáte?*

- ✓ **I'd prefer it plain, without any mushrooms, please.** — Bez hub odpovídá kartě. *Reakce:* Certainly, I'll leave the side as it comes.
- ✗ **Could you skip the side dish completely and bring a second portion of the sauce instead?** — Přílohu chceš, jen do ní nechceš přidat houby. *Reakce:* We can still serve the side dish plain.
- ✗ **I'd like mushrooms added, please. I enjoy them with almost every meal and don't mind paying a little extra.** — Houby podle karty nemáš rád/a. *Reakce:* I can leave the mushrooms off if you prefer.

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: S pomocí I'd like… nebo I'd prefer… požádej o základní variantu bez hub.  
Vlastní odpověď: Řekni, že chceš přílohu bez hub. Povinné údaje: plain / no mushrooms / without mushrooms / without any mushrooms / skip the mushrooms / leave the mushrooms out; nesmí obsahovat: mushrooms added|extra mushrooms|skip the side

### Otázka 4 · B1+ · CONV-RESTAURANT-B1P-02-T3

**James:** Would you like garlic sauce or pepper sauce with it? The pepper sauce is a bit spicier.  
*Chcete k tomu česnekovou, nebo pepřovou omáčku? Pepřová je trochu pálivější.*

- ✓ **The {sauce} sauce, please. How spicy is it compared to the other one?** — Omáčka podle karty a otázka na srovnání. *Reakce:* Neither of them is very hot.
- ✗ (gramatická chyba) **The {sauce} sauce, please. Is it more spicier than the other one?** — Gramatická chyba: spicier už je 2. stupeň, more spicier je dvojí stupňování. *Reakce:* Spicier? Neither is very hot.
- ✗ **The {sauce_wrong} sauce, please — the spicier the better, as far as I'm concerned.** — Omáčka nesouhlasí s kartou. *Reakce:* {sauce_wrong}? All right.

Teorie: Stupňování přídavných jmen (`GR-A2-COMPARATIVES`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Krátká přídavná jména se stupňují -er (spicy → spicier), ne more spicier. Compared to = ve srovnání s.  
Vlastní odpověď: Vyber omáčku. Povinné údaje: {sauce}; nesmí obsahovat: {sauce_wrong}

### Otázka 5 · B1+ · CONV-RESTAURANT-B1P-02-T4

**James:** Neither of them is very hot, don't worry. How much bread would you like with your meal?  
*Ani jedna není moc pálivá, nebojte. Kolik chleba chcete k jídlu?*

- ✓ **Just a little, please — not too much, or I won't have room for the main course.** — Nepočitatelné bread s a little a not too much — přesně podle karty. *Reakce:* Of course.
- ✗ **Bread? No, thanks — I'm not hungry at all.** — Objednáváš jídlo, takže hlad máš. *Reakce:* Oh, I see. No bread, then.
- ✗ **I'd like two kilos of bread to take home, please.** — Přehnané množství, chceš jen trochu. *Reakce:* Two kilos? That's a lot of bread!

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Počitatelná a nepočitatelná podstatná jména (`GR-A2-COUNTABLE`)  
Nápověda: Bread je nepočitatelné: how much bread, a little (trochu), not too much (ne moc).  
Vlastní odpověď: Řekni, kolik chleba chceš. Povinné údaje: little / bit / small / slice / piece / one; nesmí obsahovat: kilo|kilos|not hungry

### Otázka 6 · B1+ · CONV-RESTAURANT-B1P-02-T5

**James:** Perfect. And would you like a dessert? The apple pie is homemade.  
*Výborně. A dáte si dezert? Jablečný koláč je domácí.*

- ✓ **It sounds tempting, but I'll skip dessert, thanks. I'd love a coffee, though.** — Zdvořile odmítneš dezert a objednáš kávu podle karty. *Reakce:* Lovely.
- ✗ **Yes, I'd like the apple pie with cream and a big coffee.** — Dezert nechceš. *Reakce:* Great, the apple pie it is.
- ✗ **No, thanks. And no coffee either — it keeps me awake.** — Kávu chceš. *Reakce:* All right, nothing else.

Teorie: Přijetí a odmítnutí (`FN-AGREE-DECLINE`), Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`)  
Nápověda: Zdvořile odmítni a řekni, co chceš: It sounds tempting, but I'll skip dessert. I'd love a coffee, though.  
Vlastní odpověď: Odmítni dezert a objednej kávu. Povinné údaje: coffee; nesmí obsahovat: apple pie|pie|no coffee

### Otázka 7 · B2+ · CONV-RESTAURANT-B1P-02-T9

**James:** Supposing the coffee were ready before your main course came out, would you still want us to bring it straight away?  
*Kdyby káva byla hotová ještě před hlavním chodem, chcete ji i tak přinést hned?*

- ✓ **I'd appreciate it if you could keep the coffee until after the meal, thanks.** — Zdvořile vysvětlíš, že ani hotovou kávu nechceš k hlavnímu chodu. *Reakce:* I'll ask for it to be made after you've eaten.
- ✗ **Please cancel the coffee entirely and bring the apple pie with the main course instead, so it all comes out together.** — Chceš kávu a dezert jsi odmítl/a. *Reakce:* We can keep the coffee on the order.
- ✗ **Bring the coffee as soon as it's made, please. I'd like it on the table before the kitchen sends the main course out.** — Na kartě je káva až po jídle. *Reakce:* I can bring it after the meal, if that suits you better.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Na hypotetickou nabídku odpověz pomocí I'd appreciate it if you… a uveď, že kávu chceš až po jídle.  
Vlastní odpověď: Požádej, aby kávu podali až po jídle. Povinné údaje: coffee / it ; after / later ; meal / food / main / eaten / finished; nesmí obsahovat: cancel the coffee|apple pie|before the kitchen

### Otázka 8 · B2+ · CONV-RESTAURANT-B1P-02-T6

**James:** Lovely. So that's {main} with {side} and the {sauce} sauce, followed by a coffee.  
*Dobře. Takže {main_cs} s přílohou a omáčkou a potom káva.*

- ✓ **Yes, that's right. Could I have the coffee after the meal, rather than with it?** — Potvrdíš objednávku a zdvořile upřesníš kávu podle karty. *Reakce:* Of course.
- ✗ **No, I ordered the mushroom risotto, didn't I?** — Objednal/a sis něco jiného. *Reakce:* Are you sure? You said {main}.
- ✗ **Yes, and the apple pie too, please — I've changed my mind.** — Dezert nechceš. *Reakce:* Oh, so you'd like the pie after all?

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Prosby a žádosti (`FN-POLITE-REQUEST`)  
Nápověda: Potvrď objednávku a zdvořile uprav detail: Could I have the coffee after the meal rather than with it?  
Vlastní odpověď: Potvrď objednávku a řekni, kdy chceš kávu. Povinné údaje: yes / right / correct / perfect / exactly ; after / later / end; nesmí obsahovat: risotto|pie

### Otázka 9 · B1+ · CONV-RESTAURANT-B1P-02-T7

**James:** Of course — I'll bring it after your meal. Is there anything else I can get you?  
*Samozřejmě — přinesu ji po jídle. Mohu vám ještě něco přinést?*

- ✓ **No, that's everything for now. Thank you, you've been very helpful.** — Zdvořile ukončíš objednávku a oceníš obsluhu. *Reakce:* My pleasure.
- ✗ **Yes — could you make the kitchen hurry up? We haven't got all night.** — Na kartě nespěcháš; pohánět kuchyni je nezdvořilé. *Reakce:* I'll see what I can do.
- ✗ **No. And I hope the food is better than it was last time.** — Zbytečně kousavé; na kartě nic takového není. *Reakce:* I'm sorry to hear that. I'll make sure it's perfect.

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Zdvořilé ukončení objednávky: That's everything for now. Ocenění: You've been very helpful.  
Vlastní odpověď: Řekni, že je to vše, a poděkuj. Povinné údaje: everything / all / thank / thanks / helpful; nesmí obsahovat: hurry|last time

## CONV-RESTAURANT-B1P-03 — Objednávka s alergií a úprava jídla (Restaurace)

**Cíl:** Nahlas alergii, ověř složení, požádej o úpravu jídla, zeptej se na riziko z kuchyně a objednej salát pro dva.  
**Karta cestovatele:** Máš alergii na {allergen_cs}. Chceš {dish_cs}, ale bez toho, co alergii vyvolá. Jsi tu s kamarádem/kamarádkou a chceš velký salát na rozdělenou.  
**Postava:** James — Waiter  
**Výchozí stanoviště:** Stůl s ověřením složení (`restaurant_allergy`)

**Úkol pro AI**

- Upozorni na alergii ({allergen_cs}). (povinné). Podmínka: Say explicitly that you have an allergy to {allergen_key}.
- Objednej jídlo z karty a zeptej se na alergen. (povinné). Podmínka: Ask for the dish matching {dish_key} and ask whether it contains {allergen_key}.
- Požádej o přípravu bez alergenu. (povinné). Podmínka: Ask for the food to be made without {allergen_item_key}.
- Zeptej se na riziko stop alergenu ze společné kuchyně. (navíc). Podmínka: Ask whether traces could transfer during preparation in the same kitchen.
- Objednej velký salát na rozdělení. (povinné). Podmínka: Ask for a large salad to share or explicitly accept a large salad to share.

**Varianty údajů**

| # | allergen | allergen_key | allergen_cs | allergen_wrong | dish | dish_cs | dish_key | allergen_item | allergen_item_short | allergen_item_cs | allergen_with_cs | allergen_item_key |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | nuts | nuts|nut | ořechy | fish | the chicken salad | kuřecí salát | chicken | walnuts on top | the walnuts | vlašské ořechy | s vlašskými ořechy | walnut|walnuts|nuts |
| 1 | dairy products | dairy|milk|cheese | mléčné výrobky | eggs | the mushroom risotto | houbové rizoto | risotto | a creamy cheese sauce | the cheese sauce | sýrovou omáčku | se sýrovou omáčkou | cheese|cream|dairy|sauce |
| 2 | gluten | gluten|wheat|flour | lepek | nuts | the grilled fish | grilovanou rybu | fish | breadcrumbs | the breadcrumbs | strouhanku | se strouhankou | breadcrumbs|bread|crumbs|gluten |

### Otázka 1 · B1+ · CONV-RESTAURANT-B1P-03-T1

**James:** Good evening. Are you ready to order, or do you need a few more minutes?  
*Dobrý večer. Můžete si objednat, nebo potřebujete ještě pár minut?*

- ✓ **I'm ready, but first I should mention that I'm allergic to {allergen}.** — Modální sloveso should a alergie z karty — důležitá informace hned na začátku. *Reakce:* Thank you for telling me.
- ✗ **I'm ready. And don't worry — I can eat absolutely everything.** — Na kartě máš alergii. *Reakce:* Wonderful, that makes it easy.
- ✗ **I'm ready, but first I should mention that I'm allergic to {allergen_wrong}.** — Alergen nesouhlasí s kartou. *Reakce:* Thank you. Is that your only allergy?

Teorie: Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Restaurace: alergie a dieta (`VOC-REST-DIET`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Should = měl/a bych: First I should mention that I'm allergic to … (alergie na…).  
Vlastní odpověď: Řekni, na co máš alergii. Povinné údaje: allergic / allergy / intolerant / eat ; {allergen_key}; nesmí obsahovat: {allergen_wrong}|everything|not allergic

### Otázka 2 · B1+ · CONV-RESTAURANT-B1P-03-T2

**James:** Thank you for telling me. Which dish were you thinking of?  
*Děkuji, že jste mi to řekl/a. Na jaké jídlo jste myslel/a?*

- ✓ **I'd like {dish}. Does it contain any {allergen}?** — Jídlo z karty a správně tvořená otázka na složení. *Reakce:* I'm afraid it does.
- ✗ **I'd like {dish}. Does it contain any salt, by any chance?** — Sůl s alergií nesouvisí. *Reakce:* A little. Anything else you'd like to know?
- ✗ (gramatická chyba) **I'd like {dish}. Does it contains any {allergen}?** — Gramatická chyba: po does je základní tvar — does it contain, ne contains. *Reakce:* Let me check… yes, I'm afraid it does.

Teorie: Tvoření otázek (`GR-A2-QUESTIONS`), Some a any (`GR-A2-SOME-ANY`), Restaurace: alergie a dieta (`VOC-REST-DIET`)  
Nápověda: Otázka s does: Does it contain any …? (Obsahuje to nějaké …?) — po does je základní tvar slovesa.  
Vlastní odpověď: Řekni, co chceš, a zeptej se na alergen. Povinné údaje: {dish_key} ; contain / contains / ingredients / in it / {allergen_key}; nesmí obsahovat: salt

### Otázka 3 · B1+ · CONV-RESTAURANT-B1P-03-T3

**James:** I'm afraid it does — it comes with {allergen_item}.  
*Bohužel ano — podává se {allergen_with_cs}.*

- ✓ **In that case, would you mind making it without {allergen_item_short}?** — Zdvořilá žádost would you mind + -ing a úprava jídla podle karty. *Reakce:* Of course not.
- ✗ **In that case, I'll just eat it as it is and hope for the best, I suppose.** — Při alergii nebezpečné. *Reakce:* Please don't — let me ask the chef.
- ✗ **In that case, could you add some extra {allergen_item_short}?** — Přesný opak toho, co potřebuješ. *Reakce:* Extra? But you're allergic!

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Restaurace: alergie a dieta (`VOC-REST-DIET`)  
Nápověda: Would you mind + -ing? = Vadilo by vám …? (Would you mind making it without …?)  
Vlastní odpověď: Zdvořile požádej o jídlo bez alergenu. Povinné údaje: without / leave out / leaving out / leave it out / no / remove / take off ; {allergen_item_key}; nesmí obsahovat: extra|add|hope for the best; zdvořilý tón

### Otázka 4 · B2+ · CONV-RESTAURANT-B1P-03-T9

**James:** I can also check the garnish. If we couldn't verify what went into it, what would you like us to do with it?  
*Mohu prověřit i oblohu. Co s ní máme udělat, kdybychom nemohli ověřit její složení?*

- ✓ **If you couldn't check the ingredients, I'd rather have the dish without the garnish, please.** — Hypotetická podmínka vede k jasnému požadavku na vynechání oblohy. *Reakce:* I'll check with the chef before we serve anything.
- ✗ **The garnish can stay on the plate as long as you also bring me some water and leave off the extra salt.** — Voda ani množství soli neřeší neověřené složení oblohy. *Reakce:* I'll ask the chef about the ingredients.
- ✗ **Please add plenty of the garnish anyway. I can always pick out anything I recognise once the plate arrives at the table.** — Podle karty nesmí jídlo obsahovat problematickou složku. *Reakce:* Please let the kitchen check before you try any of it.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Restaurace: alergie a dieta (`VOC-REST-DIET`)  
Nápověda: Bez jistoty oblohu vynech. Pro podmínku použij If you couldn't check… I'd prefer…  
Vlastní odpověď: Požádej, aby při nejasném složení oblohu vynechali. Povinné údaje: without the garnish / without garnish / without any garnish / leave out the garnish / leave the garnish out / omit the garnish / skip the garnish; nesmí obsahovat: garnish can stay|add plenty

### Otázka 5 · B2+ · CONV-RESTAURANT-B1P-03-T4

**James:** Of course. If the chef leaves out {allergen_item_short}, it'll be completely safe for you.  
*Samozřejmě. Když kuchař {allergen_item_cs} vynechá, bude to pro vás úplně bezpečné.*

- ✓ **Great. And if it's prepared in the same kitchen, will there be any risk of traces getting in?** — První kondicionál a rozumná kontrolní otázka na stopy alergenu z kuchyně. *Reakce:* Good question.
- ✗ **Great. If it's safe, I'll have three desserts as well.** — Nesouvisí s alergií. *Reakce:* Er… one thing at a time!
- ✗ **Great. Then could you serve {allergen_item_short} on the side?** — Alergen nechceš ani na talíři. *Reakce:* On the side? But you're allergic to it!

Teorie: První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Restaurace: alergie a dieta (`VOC-REST-DIET`)  
Nápověda: První kondicionál: If it's prepared in the same kitchen, will there be any risk? (po if přítomný čas).  
Vlastní odpověď: Zeptej se na riziko z kuchyně. Povinné údaje: same kitchen / risk / traces / contamination / safe / careful / equipment; nesmí obsahovat: desserts|on the side

### Otázka 6 · B1+ · CONV-RESTAURANT-B1P-03-T5

**James:** Good question. The chef uses separate equipment, so there shouldn't be any problem. Would you like anything else?  
*Dobrá otázka. Kuchař používá oddělené náčiní, takže by neměl být problém. Dáte si ještě něco?*

- ✓ **Yes, I'd also like a large side salad, if that's possible.** — Zdvořilá objednávka salátu podle karty. *Reakce:* Of course.
- ✗ **Yes, I'd like a side of {allergen_item_short}, please.** — Alergen si objednávat nebudeš. *Reakce:* I'm sure you don't mean that!
- ✗ **No, thanks, that's enough food for a whole week, to be honest.** — Na kartě chceš ještě salát. *Reakce:* Ha ha. All right.

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Zdvořile: I'd also like …, if that's possible.  
Vlastní odpověď: Objednej salát. Povinné údaje: salad; nesmí obsahovat: {allergen_item_key}|for a week

### Otázka 7 · B1+ · CONV-RESTAURANT-B1P-03-T8

**James:** Shall I bring a second plate so you can share the salad?  
*Mám přinést druhý talíř, abyste se mohli o salát podělit?*

- ✓ **Yes, two plates, please. We're sharing the salad.** — Druhý talíř se hodí, protože se dělíte o jeden salát. *Reakce:* Of course, I'll bring them with it.
- ✗ **Please bring a salad for each of us instead. We won't need any extra plates once you've done that.** — Na kartě chcete jeden společný salát. *Reakce:* The big salad is meant for sharing.
- ✗ **One plate is enough because I'm going to eat the whole salad myself. My friend has already eaten anyway.** — Podle karty se chceš podělit. *Reakce:* I can bring an extra plate if you change your mind.

Teorie: Počitatelná a nepočitatelná podstatná jména (`GR-A2-COUNTABLE`), Nabídky a reakce na ně (`FN-OFFER`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Potvrď druhý talíř nebo řekni two plates. Vysvětli, že si salát rozdělíte.  
Vlastní odpověď: Potvrď druhý talíř k salátu, o který se dělíte. Povinné údaje: two / 2 / second / extra / another ; plate / plates; nesmí obsahovat: one plate is enough|salad for each

### Otázka 8 · B1+ · CONV-RESTAURANT-B1P-03-T6

**James:** Certainly. The large salad is big enough for two people, though. Is that OK?  
*Jistě. Velký salát je ale dost velký pro dva lidi. Je to v pořádku?*

- ✓ **That's fine — my friend can share it with me.** — Souhlasíš a zdůvodníš; na kartě salát sdílíte. *Reakce:* Perfect.
- ✗ **Then I'd like two large salads, please, one for each of us.** — Zbytečné; o salát se dělíš. *Reakce:* Are you sure? That's a lot of salad.
- ✗ **Then it's too small for me, I'm afraid.** — Je dost velký pro dva, ne malý. *Reakce:* Too small? It's quite big!

Teorie: Too a enough (`GR-B1-TOO-ENOUGH`), Přijetí a odmítnutí (`FN-AGREE-DECLINE`)  
Nápověda: Big enough for two = dost velký pro dva. Na kartě se o salát dělíš.  
Vlastní odpověď: Souhlas s velkým salátem a řekni proč. Povinné údaje: share / friend / both / fine / ok / okay / good; nesmí obsahovat: too small|two large

### Otázka 9 · B1+ · CONV-RESTAURANT-B1P-03-T7

**James:** Perfect. I'll make sure the kitchen knows about your allergy.  
*Výborně. Postarám se, aby kuchyně o vaší alergii věděla.*

- ✓ **Thank you, I really appreciate you taking it so seriously.** — Zdvořilé poděkování, které ocení přístup obsluhy. *Reakce:* You're welcome.
- ✗ **Don't bother, I'll just check the food very carefully myself when it comes.** — Upozornit kuchyni je při alergii důležité. *Reakce:* I'd rather tell them anyway.
- ✗ **Thanks. And please bring {allergen_item_short} separately.** — Alergen nechceš vůbec. *Reakce:* I don't think that's a good idea!

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Will a going to (`GR-B1-WILL-GOING-TO`)  
Nápověda: Poděkuj: Thank you, I really appreciate you taking it so seriously (vážím si, že to berete tak vážně).  
Vlastní odpověď: Poděkuj. Povinné údaje: thank / thanks / appreciate / grateful; nesmí obsahovat: bother|separately

## CONV-RESTAURANT-B2P-01 — Chyba na účtu, rozdělení a spropitné (Restaurace)

**Cíl:** Požádej o účet, diplomaticky upozorni na položku navíc, rozdělte účet, zjisti, jestli je v něm obsluha, přidej spropitné, zaplať kartou a poděkuj.  
**Karta cestovatele:** Jste {people_cs} a každý platí za sebe. Jídlo bylo výborné. Na účtu je ale láhev vína, kterou jste neobjednali. Tvůj díl po opravě je {share_cs} liber. Chceš zjistit, jestli je v účtu obsluha (service), a přidat deset procent. Platíš kartou.  
**Postava:** James — Waiter  
**Výchozí stanoviště:** Stůl s účtem a terminálem (`restaurant_payment`)

**Úkol pro AI**

- Požádej o opravu účtu kvůli neobjednanému vínu. (povinné). Podmínka: Politely identify and dispute the bottle of wine on the bill.
- Domluv placení zvlášť pro {people_cs}. (povinné). Podmínka: Ask for the check to be split among {people}, each paying their own share.
- Zeptej se, zda je v účtu obsluha. (povinné). Podmínka: Ask whether service is included.
- Nabídni 10 % spropitného a platbu kartou. (povinné). Podmínka: State a ten per cent tip and ask to pay by card.
- Ověř svou částku po opravě ({share_cs} £). (navíc). Podmínka: Confirm your corrected portion is {share_n} pounds.

**Varianty údajů**

| # | people | people_cs | share_n | share_cs | share_wrong |
|---|---|---|---|---|---|
| 0 | two | dva | twenty | 20 | thirty |
| 1 | three | tři | sixteen | 16 | sixty |
| 2 | four | čtyři | fifteen | 15 | fifty |

### Otázka 1 · B2+ · CONV-RESTAURANT-B2P-01-T1

**James:** Was everything all right with your meal this evening? I hope the kitchen looked after you well.  
*Bylo dnes večer jídlo v pořádku? Doufám, že se o vás kuchyně dobře postarala.*

- ✓ **It was delicious, thank you. Could we have the bill when you have a moment?** — Minulý čas (was) a zdvořilá prosba o účet (bill = britská angličtina). *Reakce:* Of course.
- ✗ **Yes, it was delicious. Could we have the menu again? We'd like to order more.** — Chcete platit, ne objednávat. *Reakce:* The menu? Would you like something else?
- ✗ **No, it was awful, and the portions were tiny.** — Na kartě bylo jídlo výborné. *Reakce:* Oh! I'm very sorry. What was wrong?

Teorie: Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Prosby a žádosti (`FN-POLITE-REQUEST`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Minulý čas: It was delicious. Zdvořile požádej o účet: Could we have the bill when you have a moment?  
Vlastní odpověď: Pochval jídlo a požádej o účet. Povinné údaje: bill / check / pay; nesmí obsahovat: menu|awful

### Otázka 2 · B2+ · CONV-RESTAURANT-B2P-01-T2

**James:** Here you are. Take your time, and do let me know if anything looks unclear.  
*Prosím. Nespěchejte, a kdyby vám něco nebylo jasné, dejte mi vědět.*

- ✓ **Thank you. Sorry, I think there might be a mistake — there's a bottle of wine on here that we didn't order.** — Diplomatické upozornění (there might be a mistake) a fakt z karty. *Reakce:* Oh, let me have a look.
- ✗ **This bill is a joke — are you trying to cheat us?** — Obviňování; jde nejspíš o chybu. *Reakce:* Certainly not. Let me have a look.
- ✗ **Thank you. Everything looks perfect, including the wine.** — Víno jste neobjednali. *Reakce:* Lovely. How would you like to pay?

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Stížnost (`FN-COMPLAINT`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Diplomatické upozornění: Sorry, I think there might be a mistake — there's … on here that we didn't order (zdá se, že je tu chyba).  
Vlastní odpověď: Upozorni na položku, kterou jste neobjednali. Povinné údaje: wine / bottle / mistake / wrong / order / ordered; nesmí obsahovat: joke|cheat|perfect|no mistake|not a mistake|is correct|looks right|looks fine

### Otázka 3 · B2+ · CONV-RESTAURANT-B2P-01-T3

**James:** I do apologise — that belongs to another table. I've taken it off. Would you like to pay together or separately?  
*Moc se omlouvám — patří k jinému stolu. Odebral jsem ji. Chcete platit dohromady, nebo zvlášť?*

- ✓ **Thank you. Separately, please — would it be possible to split the bill between the {people} of us?** — Zdvořilá žádost a placení zvlášť podle karty. *Reakce:* No problem at all.
- ✗ **Together, please. One bill for all of us is easier.** — Na kartě platí každý za sebe. *Reakce:* All right, one bill.
- ✗ **Separately, please. My friend will pay for everything, though.** — Rozpor: zvlášť, ale za všechny platí kamarád. *Reakce:* So… together, then?

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Split the bill = rozdělit účet. Would it be possible to …? = Šlo by …?  
Vlastní odpověď: Řekni, že platíte zvlášť. Povinné údaje: separately / split / each / separate; nesmí obsahovat: together|one bill|pay for everything

### Otázka 4 · B2+ · CONV-RESTAURANT-B2P-01-T4

**James:** Of course, that's no trouble at all. Have you decided how you'd like to divide it between you?  
*Samozřejmě, to vůbec nevadí. Už jste se rozhodli, jak si ho chcete rozdělit?*

- ✓ **Yes — we've agreed that each of us will pay for what we had, which seems fairest.** — Předpřítomný čas (we've agreed), jasné pravidlo rozdělení a vztažná věta which. *Reakce:* That's easy.
- ✗ **Yes, my friend has already paid for everyone at the bar.** — Rozpor s kartou — každý platí za sebe. *Reakce:* Oh? I don't see a payment.
- ✗ **Yes, we've decided to come back and pay tomorrow, if that's all right with you and the manager.** — Platí se dnes. *Reakce:* I'm afraid we need payment today.

Teorie: Předpřítomný čas a minulý čas prostý (`GR-B1-PRESENT-PERFECT`), Vztažné věty (who, which, that) (`GR-B1-RELATIVE-CLAUSES`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Předpřítomný čas pro dohodu s výsledkem teď (we've agreed) a vztažná věta which komentující celou větu (což…).  
Vlastní odpověď: Řekni, jak účet rozdělíte. Povinné údaje: each / own / ate / had / ordered; nesmí obsahovat: tomorrow|for everyone

### Otázka 5 · B1+ · CONV-RESTAURANT-B2P-01-T9

**James:** I'll get the card machine. Do you want each person to pay at the table or one person to settle it all at the till?  
*Přinesu terminál. Zaplatí každý u stolu, nebo jeden člověk vyrovná celý účet u pokladny?*

- ✓ **We'll each pay separately here at the table, please.** — Potvrdíš samostatnou platbu u stolu. *Reakce:* Certainly. I'll start with your share.
- ✗ **Please charge the whole amount to the last person who leaves. The rest of us won't need any receipts this evening.** — Převádíš celý účet na jednoho hosta. *Reakce:* I thought you wanted to pay individually.
- ✗ **I'll settle the whole bill at the till for everyone, as long as you can give me just one receipt for the table.** — Na kartě platí každý za sebe. *Reakce:* I can take separate payments here.

Teorie: Much, many, a few, a little a jiné výrazy množství (`GR-A2-QUANTIFIERS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Each person can pay separately vyjadřuje, že platí každý zvlášť.  
Vlastní odpověď: Potvrď, že každý zaplatí za sebe. Povinné údaje: separately / individually / each will pay / each pay / pay for our own / each of us will pay / everyone pays; nesmí obsahovat: settle the whole|charge the whole

### Otázka 6 · B2+ · CONV-RESTAURANT-B2P-01-T5

**James:** Lovely. Your part comes to {share_n} pounds.  
*Výborně. Váš díl dělá {share_cs} liber.*

- ✓ **Thank you. Could you tell me whether service is included, or whether it's left to the customer?** — Nepřímé otázky se správným slovosledem; na kartě chceš zjistit obsluhu. *Reakce:* Good question.
- ✗ **Thank you. Is service already included in the {share_wrong} pounds each?** — Částka nesouhlasí — tvůj díl je {share_cs} liber. *Reakce:* {share_wrong}? Your part is {share_n} pounds.
- ✗ **That's too much. I'll pay ten pounds and not a penny more.** — Smlouvání o účtu je nezdvořilé. *Reakce:* I'm afraid the bill is {share_n} pounds.

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Nepřímá otázka: Could you tell me whether service is included? (po whether oznamovací slovosled).  
Vlastní odpověď: Zeptej se nepřímo, jestli je v účtu obsluha. Povinné údaje: service / tip / tips / gratuity ; included / include / add / charge / left; nesmí obsahovat: {share_wrong}|too much

### Otázka 7 · B2+ · CONV-RESTAURANT-B2P-01-T6

**James:** Service isn't included, I'm afraid, so whether you leave a tip is entirely up to you.  
*Obsluha v ceně bohužel není, takže jestli necháte spropitné, je čistě na vás.*

- ✓ **In that case, I'd like to add ten per cent — would that be possible by card?** — Spropitné a placení kartou podle karty, zdvořile formulované. *Reakce:* Yes, of course.
- ✗ **OK. Then I won't leave anything, because the food was cold.** — Jídlo bylo výborné. *Reakce:* I'm sorry you feel that way.
- ✗ **OK. Can I pay in euros, in cash, at a good exchange rate?** — Platíš kartou. *Reakce:* I'm afraid we only take pounds.

Teorie: Restaurace: placení (`VOC-REST-PAYING`), Can a could – schopnost a prosba (`GR-A2-CAN-COULD`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Spropitné = tip; ten per cent = deset procent. Would that be possible by card? = Šlo by to kartou?  
Vlastní odpověď: Zeptej se, jestli můžeš přidat spropitné na kartu. Povinné údaje: card ; tip / add / ten / 10 / percent / cent / service; nesmí obsahovat: cash|euros|cold

### Otázka 8 · B2+ · CONV-RESTAURANT-B2P-01-T10

**James:** If you prefer, I can type the tip in myself before you pay. Would you like me to enter a fixed amount or would you rather check the percentage on the machine?  
*Pokud chcete, mohu spropitné zadat před placením. Mám zadat pevnou částku, nebo si raději vyberete procento na terminálu?*

- ✓ **I'd prefer to select ten per cent myself on the machine, if that's possible, so I can check the total before I tap.** — Potvrdíš spropitné 10 % a chceš vidět výsledek před platbou. *Reakce:* Certainly. You'll see the amount before you tap.
- ✗ **Please charge me the meal only and remove the option to tip. I'll ask the others to leave something later if they feel like it.** — Podle karty chceš přidat spropitné kartou. *Reakce:* The machine will let you add a tip yourself.
- ✗ **Please add twenty per cent to the payment now and skip the tip screen so we can finish the transaction more quickly.** — Plánuješ přidat deset procent. *Reakce:* We can leave the choice up to you.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Zdvořile požádej o možnost zadat deset procent na terminálu. Můžeš použít I'd prefer to… if that's possible.  
Vlastní odpověď: Řekni, že na terminálu chceš sám/sama zvolit desetiprocentní spropitné. Povinné údaje: ten / 10 ; per cent / percent / percentage / 10 pct ; machine / terminal / screen / myself; nesmí obsahovat: twenty|meal only|remove the option

### Otázka 9 · B1+ · CONV-RESTAURANT-B2P-01-T7

**James:** Yes, the card machine will ask you. Here you are — please insert or tap your card.  
*Ano, terminál se vás zeptá. Prosím — vložte nebo přiložte kartu.*

- ✓ **Thanks. Do I need to enter my PIN, or can I pay contactless?** — Modální need to a praktická otázka k platbě kartou. *Reakce:* Contactless is fine.
- ✗ **Thanks. Can I just write my card number and PIN on a napkin for you?** — Nesmyslné a nebezpečné. *Reakce:* There's no need for that!
- ✗ **Thanks. I'll just tell you my PIN out loud, shall I?** — PIN nikdy neříkej nahlas. *Reakce:* Please don't — just enter it yourself.

Teorie: Modální slovesa must, have to, should, might, need to (`GR-B1-MODALS`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Need to = muset: Do I need to enter my PIN? Contactless = bezkontaktně.  
Vlastní odpověď: Zeptej se, jak zaplatíš kartou. Povinné údaje: pin / contactless / tap / code; nesmí obsahovat: out loud|napkin

### Otázka 10 · B2+ · CONV-RESTAURANT-B2P-01-T8

**James:** Contactless is fine. … Thank you, the payment has gone through.  
*Bezkontaktně je v pořádku. … Děkuji, platba prošla.*

- ✓ **Wonderful. Thank you for a lovely evening — and for sorting out the bill so quickly. We'll definitely be back.** — Poděkování s frázovým slovesem sort out a slib s will. *Reakce:* We'd love to see you again.
- ✗ **Great. Shall we pay again, just to be on the safe side?** — Platba prošla, podruhé se neplatí. *Reakce:* No need — it's all paid.
- ✗ **Great. Now we're going to complain to the manager about the wine.** — Chyba byla hned opravená, není důvod si stěžovat. *Reakce:* Oh? I thought we'd sorted that out.

Teorie: Will a going to (`GR-B1-WILL-GOING-TO`), Poděkování a odpověď na něj (`FN-THANKS`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`)  
Nápověda: Will pro slib (We'll definitely be back), sort out = vyřešit.  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / lovely / great / wonderful / come back / be back; nesmí obsahovat: pay again|complain

## CONV-RESTAURANT-B2P-02 — Diplomatická stížnost na jídlo a obsluhu (Restaurace)

**Cíl:** Diplomaticky si stěžuj na dlouhé čekání a problém s jídlem, vyjednej přiměřené řešení a přijmi omluvu.  
**Karta cestovatele:** Na jídlo čekáte už {wait_cs} minut, i když vám slíbili dvacet. Když konečně přišlo, {problem_cs}. Chceš problém vyřešit zdvořile a jako řešení stačí {wish_cs}.  
**Postava:** Lucy — Restaurant Manager  
**Výchozí stanoviště:** Stůl u vedoucí směny (`restaurant_complaint`)

**Úkol pro AI**

- Slušně vysvětli čekání podle karty ({wait_cs} minut). (povinné). Podmínka: Politely tell the manager that the wait was {wait_n} minutes despite a shorter promise.
- Popiš, co bylo s jídlem špatně ({problem_cs}). (povinné). Podmínka: Describe the card's defect involving {problem_key}.
- Sděl, jakou nápravu si přeješ ({wish_cs}). (povinné). Podmínka: Ask politely for the card's remedy involving {wish_key}.
- Poděkuj za vyřešení. (navíc). Podmínka: Thank the manager or waiter for helping to resolve the complaint.

**Varianty údajů**

| # | wait_n | wait_cs | wait_wrong | problem | problem_key | problem_cs | wish | wish_key | wish_cs |
|---|---|---|---|---|---|---|---|---|---|
| 0 | fifty | 50 | five | my steak was cold | cold | steak byl studený | a freshly cooked steak | fresh|freshly|new | nově připravený steak |
| 1 | forty | 40 | ten | I was served the wrong dish | wrong | dostal/a jsi špatné jídlo | the dish I actually ordered | ordered|right|correct | jídlo, které sis opravdu objednal/a |
| 2 | sixty | 60 | fifteen | the pasta was far too salty | salty|salt | těstoviny byly přesolené | a different dish instead | different|another|replacement | jiné jídlo místo toho |

### Otázka 1 · B2+ · CONV-RESTAURANT-B2P-02-T1

**Lucy:** Good evening, I'm Lucy, the restaurant manager. I understand you wanted to speak to me?  
*Dobrý večer, jsem Lucy, vedoucí restaurace. Prý jste se mnou chtěl/a mluvit?*

- ✓ **Yes, thank you for coming over. I hate to complain, but there seems to have been a problem with our order.** — Poděkování a diplomatická formulace stížnosti (there seems to have been). *Reakce:* I'm sorry to hear that.
- ✗ **Yes. Your restaurant is a complete disaster, frankly.** — Útočný tón; vedoucí ti chce pomoct. *Reakce:* I'm sorry you feel that way.
- ✗ **Yes, I just wanted to say the music is lovely.** — Na kartě máš stížnost. *Reakce:* Oh, thank you! Is everything else all right?

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Stížnost (`FN-COMPLAINT`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Diplomatický začátek stížnosti: I hate to complain, but there seems to have been a problem…  
Vlastní odpověď: Diplomaticky začni stížnost. Povinné údaje: problem / issue / complain / complaint / order / wrong; nesmí obsahovat: disaster|music; zdvořilý tón

### Otázka 2 · B2+ · CONV-RESTAURANT-B2P-02-T2

**Lucy:** I'm sorry to hear that, and thank you for raising it with me directly. What exactly happened?  
*To mě mrzí a děkuji, že jste to řekl/a přímo mně. Co přesně se stalo?*

- ✓ **We were told the food would be ready in twenty minutes, but we've been waiting for {wait_n} minutes now.** — Trpný rod, nepřímá řeč, předpřítomný průběhový čas a přesný údaj z karty. *Reakce:* That's far too long.
- ✗ **We were told the food would be ready in twenty minutes, and it took only {wait_wrong}.** — Údaj nesouhlasí s kartou a stížnost by nedávala smysl. *Reakce:* Then I'm not sure what the problem is.
- ✗ **We waited a little, but honestly it's fine, these things happen.** — Zlehčuješ problém, který chceš řešit. *Reakce:* Oh, I see. So there's no problem?

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Nepřímá řeč (reported speech) (`GR-B2-REPORTED-SPEECH`), Předpřítomný čas průběhový (present perfect continuous) (`GR-B1-PRESENT-PERFECT-CONTINUOUS`), Restaurace: stížnost na jídlo a obsluhu (`VOC-REST-COMPLAINT`)  
Nápověda: Trpný rod a nepřímá řeč (We were told the food would be ready…) a předpřítomný průběhový čas pro čekání, které trvá dosud (we've been waiting).  
Vlastní odpověď: Popiš, jak dlouho čekáte a co vám slíbili. Povinné údaje: wait / waiting / waited / long ; {wait_n}; nesmí obsahovat: it's fine|{wait_wrong}

### Otázka 3 · B1+ · CONV-RESTAURANT-B2P-02-T9

**Lucy:** Just so I can tell the kitchen, how long did you actually wait?  
*Jak dlouho jste opravdu čekali? Ať to mohu říct v kuchyni.*

- ✓ **We waited {wait_n} minutes in the end.** — Řekneš skutečnou dobu čekání podle karty. *Reakce:* Thank you. I'll pass that on to the kitchen.
- ✗ **We waited twenty minutes, exactly as the waiter had said when we were shown to our table earlier.** — Dvacet minut byl slibovaný čas. *Reakce:* And how long did you actually wait?
- ✗ **We only waited {wait_wrong} minutes, so the meal arrived before we expected it, as far as I can remember.** — Skutečná doba podle karty byla delší. *Reakce:* Let's use the time you had to wait in total.

Teorie: Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Uveď skutečné čekání podle karty, ne slibovaných dvacet minut. Začni We waited…  
Vlastní odpověď: Řekni, jak dlouho jste skutečně čekali. Povinné údaje: {wait_n} ; minute / minutes; nesmí obsahovat: {wait_wrong} minutes

### Otázka 4 · B2+ · CONV-RESTAURANT-B2P-02-T3

**Lucy:** I do apologise. We're very busy tonight, and one of our chefs is off sick.  
*Velmi se omlouvám. Dnes večer máme hodně práce a jeden z kuchařů je nemocný.*

- ✓ **I appreciate that, but when the food finally arrived, {problem}.** — Uznáš vysvětlení a věcně doplníš problém z karty. *Reakce:* Oh no.
- ✗ **Oh, that explains everything, so there's no problem at all — don't worry about it.** — Na kartě je s jídlem ještě problém. *Reakce:* I'm glad you understand.
- ✗ **Then you should have closed the restaurant for the evening.** — Nepřiměřeně ostré. *Reakce:* I understand you're frustrated.

Teorie: Stížnost (`FN-COMPLAINT`), Restaurace: stížnost na jídlo a obsluhu (`VOC-REST-COMPLAINT`), Minulý čas prostý (past simple) (`GR-A2-PAST-SIMPLE`)  
Nápověda: Uznej omluvu, ale doplň druhý problém: I appreciate that, but when the food finally arrived, …  
Vlastní odpověď: Popiš problém s jídlem. Povinné údaje: {problem_key}; nesmí obsahovat: no problem at all|closed

### Otázka 5 · B2+ · CONV-RESTAURANT-B2P-02-T4

**Lucy:** That's really not acceptable. Something must have gone wrong in the kitchen.  
*To opravdu není přijatelné. V kuchyni se muselo něco pokazit.*

- ✓ **That's what I thought — the kitchen must have been under a lot of pressure.** — Dedukce must have been a pochopení. *Reakce:* Exactly, but that's no excuse.
- ✗ **Something must go wrong every day here, judging by tonight.** — Sarkastické a nepřiměřené. *Reakce:* I hope not!
- ✗ **That can't be right — I must have ordered it like that myself without noticing.** — Chyba nebyla tvoje. *Reakce:* Oh, no, I'm sure you didn't.

Teorie: Modální slovesa dedukce (must have, can't have) (`GR-B2-MODALS-DEDUCTION`)  
Nápověda: Dedukce o minulosti: must have been … (muselo být …).  
Vlastní odpověď: Reaguj odhadem, co se stalo. Povinné údaje: must / kitchen / pressure / busy / mistake; nesmí obsahovat: myself|every day

### Otázka 6 · B2+ · CONV-RESTAURANT-B2P-02-T5

**Lucy:** Please accept my apologies on behalf of the whole team. What would you like us to do to put this right?  
*Přijměte prosím omluvu za celý tým. Co bychom pro vás mohli udělat, abychom to napravili?*

- ✓ **What I'd really appreciate is {wish}, if that's at all possible.** — Vytýkací věta (What I'd really appreciate is…) a přiměřený požadavek z karty. *Reakce:* Of course.
- ✗ **Ideally, I'd like everything here for free for the rest of the year, if that's possible.** — Přehnaný požadavek. *Reakce:* I'm afraid that's not possible.
- ✗ **Nothing, really. Forget it — it's not worth the trouble.** — Na kartě chceš problém vyřešit. *Reakce:* Are you sure?

Teorie: Vyjednávání (`FN-NEGOTIATION`), Vytýkací věty (What I'd really appreciate is…) (`GR-B2P-CLEFT`), Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`)  
Nápověda: Vytýkací věta zdůrazní, co chceš: What I'd really appreciate is … (Co bych opravdu ocenil/a, je…).  
Vlastní odpověď: Řekni, jaké řešení chceš. Povinné údaje: {wish_key}; nesmí obsahovat: free for|next year|forget it

### Otázka 7 · B2+ · CONV-RESTAURANT-B2P-02-T10

**Lucy:** The chef will need a few minutes. Would you be happy to wait at the table if we deal with your request straight away?  
*Kuchař bude potřebovat pár minut. Počkáte u stolu, pokud začneme váš požadavek hned řešit?*

- ✓ **I'm happy to wait a little longer, provided that you can bring me {wish}.** — Souhlasíš s čekáním pod podmínkou, že dostaneš řešení z karty. *Reakce:* That's fair. I'll speak to the chef now.
- ✗ **Please bring me another plate of exactly the same food from the same batch. There's no need to check with the chef first.** — Chceš řešení původního problému, ne jídlo ze stejné várky. *Reakce:* I'll ask the chef to deal with the problem before we bring anything.
- ✗ **I don't want the kitchen to do anything about the food. I'll keep this dish and just ask for the bill when everyone is ready.** — Karta uvádí, jak má kuchyň problém napravit. *Reakce:* We can still put this right for you.

Teorie: Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), První kondicionál (reálná podmínka) (`GR-B1-FIRST-CONDITIONAL`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Souhlas s podmínkou vyjádříš pomocí as long as nebo provided that. Zopakuj řešení z karty.  
Vlastní odpověď: Souhlas s krátkým čekáním na požadované řešení z karty. Povinné údaje: wait / waiting / wait a little / a few minutes ; {wish_key}; nesmí obsahovat: same batch|keep this dish|just ask for the bill

### Otázka 8 · B2+ · CONV-RESTAURANT-B2P-02-T6

**Lucy:** Of course. I'll ask the chef to prepare it straight away, and your dessert will be on the house.  
*Samozřejmě. Požádám kuchaře, aby to hned připravil, a dezert máte na účet podniku.*

- ✓ **That's very generous of you. If we'd been told about the delay earlier, we wouldn't have minded waiting.** — Poděkování a třetí kondicionál o minulosti. *Reakce:* You're right, we should have told you.
- ✗ **On the house? I'd rather you paid for my taxi home.** — Nepřiměřené. *Reakce:* I'm afraid I can't do that.
- ✗ **Dessert? We don't eat dessert, so that's completely useless.** — Nezdvořilé odmítnutí gesta. *Reakce:* I'm sorry, I only meant to help.

Teorie: Třetí kondicionál (nesplněná minulost) (`GR-B2-THIRD-CONDITIONAL`), Poděkování a odpověď na něj (`FN-THANKS`)  
Nápověda: Třetí kondicionál: If we had been told about the delay earlier, we wouldn't have minded waiting.  
Vlastní odpověď: Poděkuj a řekni, co by pomohlo dřív. Povinné údaje: generous / kind / thank / thanks / appreciate; nesmí obsahovat: useless|taxi

### Otázka 9 · B2+ · CONV-RESTAURANT-B2P-02-T7

**Lucy:** You're absolutely right — we should have told you about the delay. I'll make sure the staff do that in future.  
*Máte naprostou pravdu — měli jsme vám o zpoždění říct. Postarám se, aby to personál příště dělal.*

- ✓ **Thank you. I'm sure it was just an unlucky evening.** — Velkoryse přijmeš omluvu. *Reakce:* That's very kind of you.
- ✗ **Thank you, but you should fire the chef first thing tomorrow.** — Nepřiměřené. *Reakce:* I don't think that's necessary.
- ✗ **I doubt it. I'll be writing a very bad review about this place tonight.** — Eskalace po vyřešené stížnosti. *Reakce:* I'm sorry to hear that.

Teorie: Omluva a její přijetí (`FN-APOLOGY`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Přijmi omluvu velkoryse: Thank you. I'm sure it was just an unlucky evening.  
Vlastní odpověď: Přijmi omluvu. Povinné údaje: thank / thanks / sure / understand / appreciate / fine; nesmí obsahovat: review|fire

### Otázka 10 · B1+ · CONV-RESTAURANT-B2P-02-T8

**Lucy:** Here's your fresh meal. Please enjoy it, and do let me know if there's anything else.  
*Tady je vaše čerstvé jídlo. Dobrou chuť a dejte mi vědět, kdybyste ještě něco potřebovali.*

- ✓ **It looks wonderful. Thank you for dealing with it so professionally.** — Poděkování s frázovým slovesem deal with. *Reakce:* My pleasure. Enjoy!
- ✗ **Thanks. Can I have the first dish back as well, so we can compare them?** — Nesmyslný požadavek. *Reakce:* Er… I don't think you'd want it!
- ✗ **Finally. It took you long enough, didn't it?** — Sarkastické. *Reakce:* Enjoy your meal.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`)  
Nápověda: Deal with = vyřídit. Thank you for dealing with it so professionally.  
Vlastní odpověď: Poděkuj za vyřízení. Povinné údaje: thank / thanks / appreciate / wonderful / lovely / great; nesmí obsahovat: finally|long enough|first dish|compare

## CONV-RESTAURANT-B2P-03 — Rezervace pro skupinu s podmínkami (Restaurace)

**Cíl:** Zarezervuj stůl pro skupinu, domluv úpravu menu kvůli dietě, bezbariérový přístup a podmínky vratné zálohy.  
**Karta cestovatele:** Chceš rezervovat stůl pro {group_cs} lidí na {day_cs} v {time_cs}. {diet_cs} Jeden host jezdí na vozíku. Restaurace chce zálohu — chceš, aby byla vratná, kdyby se akce zrušila. Rezervace bude na jméno {surname}. Lituješ, že jsi nevolal/a dřív.  
**Postava:** Lucy — Restaurant Manager  
**Výchozí stanoviště:** Telefon a plán sálu (`restaurant_booking`)

**Úkol pro AI**

- Uveď počet hostů, den a čas podle karty. (povinné). Podmínka: Request a reservation for {group} people on {day} at {time}.
- Upozorni na stravovací potřeby z karty. (povinné). Podmínka: Ask for the group menu to accommodate the guests who are {diet_key}.
- Ověř přístup pro hosta na vozíku. (povinné). Podmínka: Ask whether the venue is accessible to a wheelchair user.
- Ověř, že je záloha při zrušení vratná. (povinné). Podmínka: Ask whether the deposit would be returned if the event were cancelled.
- Uveď příjmení {surname} pro rezervaci. (navíc). Podmínka: Give the fictional surname {surname} for the booking.

**Varianty údajů**

| # | group | group_cs | group_wrong | day | day_cs | time | time_cs | diet | diet_key | diet_cs | cancel_day | surname | surname_wrong |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | twelve | 12 | twenty | Friday | pátek | seven o'clock | 19:00 | two of our guests are vegan | vegan|vegans | Dva hosté jsou vegani. | Tuesday | Novák | Smith |
| 1 | fifteen | 15 | fifty | Saturday | sobotu | half past seven | 19:30 | three of our guests are vegetarian | vegetarian|vegetarians | Tři hosté jsou vegetariáni. | Wednesday | Dvořáková | Brown |
| 2 | ten | 10 | thirty | Thursday | čtvrtek | eight o'clock | 20:00 | one of our guests needs gluten-free food | gluten|glutenfree|coeliac | Jeden host potřebuje jídlo bez lepku. | Monday | Svoboda | Jones |

### Otázka 1 · B2+ · CONV-RESTAURANT-B2P-03-T1

**Lucy:** Good afternoon, the Academy Kitchen, Lucy speaking. How can I help?  
*Dobré odpoledne, Academy Kitchen, u telefonu Lucy. Jak vám mohu pomoci?*

- ✓ **Good afternoon. I'd like to book a table for {group} people on {day} at {time}.** — Jasná rezervace se všemi údaji z karty. *Reakce:* Let me check.
- ✗ **Good afternoon. Could you tell me the quickest way to the station from your restaurant, please?** — Voláš kvůli rezervaci. *Reakce:* I'm afraid I'm not the best person to ask!
- ✗ **Good afternoon. I'd like to book a table for {group_wrong} people on {day}, if possible.** — Počet lidí nesouhlasí s kartou. *Reakce:* {group_wrong}? That's a big group!

Teorie: Čísla, časy a data (`VOC-NUMBERS-TIMES`), Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Prosby a žádosti (`FN-POLITE-REQUEST`)  
Nápověda: Rezervace: I'd like to book a table for … people on … at …  
Vlastní odpověď: Zarezervuj stůl se všemi údaji. Povinné údaje: {group} ; table / book / booking / reservation / reserve; nesmí obsahovat: {group_wrong}|station

### Otázka 2 · B1+ · CONV-RESTAURANT-B2P-03-T9

**Lucy:** That week is busy for us. Could you confirm which day you want the table?  
*Ten týden máme plno. Můžete potvrdit, na který den chcete stůl?*

- ✓ **It's for {day} evening, please. Thanks for checking.** — Potvrzuješ den uvedený na kartě. *Reakce:* I'll check the bookings for that evening.
- ✗ **Please put it down for Sunday afternoon, if possible. We'd rather have lunch with the group this weekend.** — Na kartě máš jiný den a večerní čas. *Reakce:* Could you check the day and time for me?
- ✗ **Any evening next month would be fine. We haven't actually fixed a date with the rest of the group yet.** — Skupina má na kartě určený konkrétní den. *Reakce:* I'll need the date to check whether we have room.

Teorie: Předložky času a místa (`GR-A2-PREPOSITIONS`), Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: U dne v týdnu použij on. Správný den najdeš na kartě.  
Vlastní odpověď: Potvrď den rezervace podle karty. Povinné údaje: {day}; nesmí obsahovat: sunday|next month

### Otázka 3 · B2+ · CONV-RESTAURANT-B2P-03-T2

**Lucy:** Let me check… Yes, that's possible. For a group that size we'd normally offer our set menu.  
*Podívám se… Ano, to jde. Pro takhle velkou skupinu obvykle nabízíme pevné menu.*

- ✓ **That sounds good, as long as the set menu can be adapted — {diet}.** — Podmínka as long as, trpný rod a dieta z karty. *Reakce:* That's no problem at all.
- ✗ **That sounds good. Everyone eats everything, so no changes are needed.** — Na kartě má někdo dietu. *Reakce:* Wonderful, that's easy then.
- ✗ **No set menu, please. We'd like to bring our own food.** — Vlastní jídlo do restaurace nenosíte. *Reakce:* I'm afraid that's not possible.

Teorie: Trpný rod (passive) (`GR-B2-PASSIVE`), Restaurace: alergie a dieta (`VOC-REST-DIET`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Trpný rod: as long as the set menu can be adapted (pokud se menu dá upravit).  
Vlastní odpověď: Řekni, že menu musí zohlednit dietu. Povinné údaje: {diet_key} ; adapt / adapted / change / option / options / version / alternative / menu; nesmí obsahovat: everyone eats|own food

### Otázka 4 · B2+ · CONV-RESTAURANT-B2P-03-T3

**Lucy:** That's no problem at all; the chef can prepare a separate main course.  
*To vůbec není problém, kuchař může připravit samostatný hlavní chod.*

- ✓ **Wonderful. One of our guests uses a wheelchair — is the restaurant fully accessible?** — Důležitá informace a otázka na bezbariérovost z karty. *Reakce:* Yes, it is.
- ✗ **Wonderful. Do you have a parking space for a helicopter?** — Nesmysl. *Reakce:* I'm afraid not!
- ✗ **Wonderful. One of our guests uses a wheelchair, but he can climb the stairs easily on his own.** — Odporuje to vozíku. *Reakce:* Oh… so access isn't a problem?

Teorie: Sdělení údajů o sobě (`FN-GIVING-INFO`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Wheelchair = vozík; fully accessible = plně bezbariérový.  
Vlastní odpověď: Zeptej se na bezbariérový přístup. Povinné údaje: wheelchair / accessible / access / step free / ramp / lift; nesmí obsahovat: climb|helicopter

### Otázka 5 · B2+ · CONV-RESTAURANT-B2P-03-T4

**Lucy:** Yes, there's a ramp at the entrance and an accessible toilet. We'd also need a deposit of one hundred pounds to confirm the booking.  
*Ano, u vchodu je rampa a bezbariérová toaleta. Na potvrzení rezervace bychom ještě potřebovali zálohu sto liber.*

- ✓ **That's fine. Would the deposit be refunded if the event were cancelled?** — Druhý kondicionál a trpný rod; na kartě chceš vratnou zálohu. *Reakce:* Good question.
- ✗ **That's fine. And could you refund it even if we all come?** — Nesmyslné — záloha se započte. *Reakce:* If you come, it goes towards the bill.
- ✗ **A deposit? That's outrageous — I'm not paying anything in advance for a simple dinner.** — Útočný tón; záloha je běžná. *Reakce:* I'm afraid it's our policy.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Trpný rod (passive) (`GR-B2-PASSIVE`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Druhý kondicionál s trpným rodem: Would the deposit be refunded if the event were cancelled?  
Vlastní odpověď: Zeptej se, jestli by záloha byla vratná. Povinné údaje: deposit / money / it ; refund / refunded / back / returned / refundable; nesmí obsahovat: outrageous|all come|even if

### Otázka 6 · B2+ · CONV-RESTAURANT-B2P-03-T5

**Lucy:** If you cancelled at least seventy-two hours before, we would refund it in full.  
*Kdybyste zrušili alespoň sedmdesát dva hodin předem, vrátili bychom ji celou.*

- ✓ **That seems fair. So, should we need to cancel, we'd just have to let you know by {cancel_day}?** — Ověření lhůty a inverze se should (= kdyby). *Reakce:* Exactly.
- ✗ **So I can cancel an hour before and still get it all back?** — Opět špatně pochopená lhůta. *Reakce:* I'm afraid not.
- ✗ **So if I cancel on the day itself, I'll still get everything back?** — Lhůta je tři dny předem. *Reakce:* No — at least seventy-two hours before.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Inverze v podmínce (Had I known…, Should we need…) (`GR-B2P-INVERSION`)  
Nápověda: Ověř podmínky inverzí se should: So, should we need to cancel, we'd just have to let you know by …? (Kdybychom museli zrušit…)  
Vlastní odpověď: Ověř si lhůtu pro vrácení zálohy. Povinné údaje: {cancel_day}; nesmí obsahovat: hour before|on the day

### Otázka 7 · B2+ · CONV-RESTAURANT-B2P-03-T10

**Lucy:** And if you moved the event to another evening instead of cancelling it altogether, what would you want us to do with the deposit?  
*Kdybyste akci přesunuli na jiný večer a úplně ji nezrušili, jak máme naložit se zálohou?*

- ✓ **If we moved it, could you transfer the deposit to the new date? We'd only ask for a refund if we cancelled it.** — Při přesunu žádáš převod zálohy. Vrácení řešíš, pokud akci zrušíš. *Reakce:* That's fine. We'd carry it over to the new date.
- ✗ **Please keep the original deposit and ask me for a second one whenever we move the booking, even if there's plenty of notice.** — Není důvod přijít o původní zálohu při změně termínu. *Reakce:* We can usually move the deposit to the new date.
- ✗ **I'd ask for a refund immediately and just turn up on the new evening without a confirmed reservation or another deposit.** — Nový termín potřebuje potvrzenou rezervaci. Zálohu lze přenést. *Reakce:* We'd need to confirm the new date with you first.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Diplomatické formulace a nepřímé otázky (`GR-B2-DIPLOMATIC`), Vyjednávání (`FN-NEGOTIATION`)  
Nápověda: Rozliš přesun zálohy na nový termín od vrácení při zrušení. Začni If we moved it, could you…?  
Vlastní odpověď: Požádej o přesun zálohy na nový termín, pokud se akce koná jindy. Povinné údaje: transfer / move / carry / apply ; deposit ; new date / new evening / another date / new booking / different evening; nesmí obsahovat: second one|refund immediately

### Otázka 8 · B2+ · CONV-RESTAURANT-B2P-03-T6

**Lucy:** Exactly. And if you'd booked a week earlier, we could have given you our private room, but it's already taken.  
*Přesně tak. A kdybyste rezervovali o týden dřív, mohli jsme vám dát salonek, ale ten už je obsazený.*

- ✓ **What a pity — I wish I'd called you sooner. If I'd booked last week, we'd have the private room now.** — Wish + předminulý čas pro lítost a smíšený kondicionál (minulá příčina, přítomný následek). *Reakce:* Next time!
- ✗ (gramatická chyba) **What a pity — I wish I called you sooner. If I'd booked last week, we'd have the private room now.** — Gramatická chyba: lítost nad minulostí se vyjadřuje wish + předminulý čas — I wish I'd called, ne I wish I called. *Reakce:* Next time, then!
- ✗ **Then please give us the private room anyway, even if it's already booked by another group — we were here first.** — Salonek je obsazený. *Reakce:* I'm afraid it's booked by another group.

Teorie: Wish a lítost nad minulostí (I wish I'd known) (`GR-B2P-WISH`), Smíšený kondicionál (minulá příčina, přítomný následek) (`GR-B2P-MIXED-CONDITIONAL`), Třetí kondicionál (nesplněná minulost) (`GR-B2-THIRD-CONDITIONAL`)  
Nápověda: Lítost: I wish I'd called sooner (wish + předminulý čas). Smíšený kondicionál: If I'd booked last week (minulost), we'd have the room now (přítomnost).  
Vlastní odpověď: Vyjádři lítost, že jsi nevolal/a dřív. Povinné údaje: known / knew / realised / realized / sooner / earlier / wish / booked; nesmí obsahovat: anyway

### Otázka 9 · B1+ · CONV-RESTAURANT-B2P-03-T7

**Lucy:** Wonderful, that's everything I need for now. Shall I put the booking under your name?  
*Výborně, to je zatím všechno, co potřebuji. Mám rezervaci zapsat na vaše jméno?*

- ✓ **Yes, please put it under {surname}, and I'll send the deposit today.** — Jméno z karty a slib zálohy. *Reakce:* Perfect.
- ✗ **No, just put it under 'the group' — I'd rather not give you my name at all.** — Bez jména rezervaci nepotvrdí. *Reakce:* I'm afraid I need a name.
- ✗ **Yes, put it under {surname_wrong}, please.** — Jméno nesouhlasí s kartou. *Reakce:* {surname_wrong}? I thought you said {surname}.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Sdělení údajů o sobě (`FN-GIVING-INFO`)  
Nápověda: Put a booking under a name = zapsat rezervaci na jméno. Řekni jméno z karty.  
Vlastní odpověď: Řekni, na jaké jméno má rezervace být. Povinné údaje: {surname}; nesmí obsahovat: {surname_wrong}|rather not

### Otázka 10 · B2+ · CONV-RESTAURANT-B2P-03-T8

**Lucy:** Perfect. I'll email you the confirmation, the menu and the deposit details this afternoon.  
*Výborně. Potvrzení, menu a údaje k záloze vám pošlu e-mailem dnes odpoledne.*

- ✓ **Thank you, I look forward to receiving it.** — Look forward to + -ing a zdvořilé poděkování. *Reakce:* Thank you. See you on {day}!
- ✗ **Thanks, but I don't use email, so don't bother sending it.** — Potvrzení potřebuješ. *Reakce:* Then I'll post it instead.
- ✗ **No need — we'll just turn up on the day and see what happens.** — Ignoruješ dohodnuté podmínky. *Reakce:* I'd still like to send you the confirmation.

Teorie: Frázová slovesa a ustálená spojení (`GR-B2-PHRASAL-COLLOCATIONS`), Poděkování a odpověď na něj (`FN-THANKS`), Formální a neformální registr, tón (`FN-REGISTER`)  
Nápověda: Look forward to + -ing: I look forward to receiving it.  
Vlastní odpověď: Poděkuj a rozluč se. Povinné údaje: thank / thanks / look forward / great / perfect; nesmí obsahovat: bother|turn up

## CONV-RESTAURANT-B1P-04 — Objednávka a vyzvednutí jídla s sebou (Restaurace)

**Cíl:** Domluv vyzvednutí, upřesni úpravu jídla a ověř předání objednávky.  
**Karta cestovatele:** Chceš si odnést {dish_cs}, ale bez {omit_cs}. Vyzvedneš si to v {time}. Přílohu chceš zabalit zvlášť. Při výdeji ověř číslo objednávky a komu je balíček určený.  
**Postava:** James — Waiter  
**Výchozí stanoviště:** Pult pro jídlo s sebou (`restaurant_takeaway`)

**Úkol pro AI**

- Objednej jídlo z karty s sebou. (povinné). Podmínka: Order the {dish} for takeaway.
- Požádej o verzi bez přísady z karty. (povinné). Podmínka: Ask for the order without {omit}.
- Domluv vyzvednutí v {time}. (povinné). Podmínka: Agree to collect the order at {time}.
- Ověř číslo objednávky oznámené obsluhou. (navíc). Podmínka: Read back or confirm the order number {ref} given by the waiter.

**Varianty údajů**

| # | dish | dish_cs | omit | omit_cs | time | ref |
|---|---|---|---|---|---|---|
| 0 | chicken wrap | kuřecí wrap | onions | cibule | 12:45 | TK24 |
| 1 | veggie burger | zeleninový burger | mayonnaise | majonézy | 13:30 | TK31 |
| 2 | mushroom sandwich | houbový sendvič | mustard | hořčice | 18:15 | TK56 |

### Otázka 1 · B1+ · CONV-RESTAURANT-B1P-04-T1

**James:** Welcome to the takeaway counter. Have you ordered already, or would you like us to prepare something for you?  
*Vítejte u výdejního pultu. Už máte objednáno, nebo byste chtěl/a něco připravit?*

- ✓ **I'd like a {dish} to take away.** — Jídlo i způsob podání sedí. *Reakce:* Certainly, I'll start an order.
- ✗ **I ordered three desserts last night and I'd like to collect them this morning.** — Karta nepopisuje starší objednávku ani dezert. *Reakce:* Do you have an order number?
- ✗ **I'd like a table for four and soup for everyone to eat in the restaurant.** — Chceš výdej u pultu, nesedáš ke stolu. *Reakce:* My colleague can help with a table.

Teorie: Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`), Restaurace: stůl, objednávka a rezervace (`VOC-REST-ORDERING`)  
Nápověda: Objednej přesně jídlo z karty a řekni, že je s sebou.  
Vlastní odpověď: order Povinné údaje: {dish} ; takeaway / take away / to go

### Otázka 2 · B1+ · CONV-RESTAURANT-B1P-04-T2

**James:** Our kitchen can change the usual ingredients while the order is being made. Is there anything you'd like us to leave out?  
*Kuchyně může při přípravě upravit běžné přísady. Chcete, abychom nějakou vynechali?*

- ✓ **Could you make it without {omit}?** — Jasně říkáš, kterou přísadu vynechat. *Reakce:* I'll write that on the kitchen ticket.
- ✗ **I'd like extra {omit} in the filling, as well as another generous helping on the side.** — Tuto přísadu má kuchyně vynechat. *Reakce:* That will add more to the order.
- ✗ **Could you swap the entire order for a dessert and add some sauce to the box?** — Měníš jídlo a neřešíš přísadu. *Reakce:* Which dessert would you like instead?

Teorie: Zdvořilé žádosti: Would it be possible…? Would you mind…? Would it be all right if…? (`GR-B1-POLITE-REQUESTS`), Restaurace: alergie a dieta (`VOC-REST-DIET`)  
Nápověda: Použij without nebo leave out a přísadu z karty.  
Vlastní odpověď: adjust Povinné údaje: without / leave out / no ; {omit}

### Otázka 3 · B1+ · CONV-RESTAURANT-B1P-04-T3

**James:** The cook can pack the side separately if you are taking the meal away. Would that be helpful?  
*Kuchař může přílohu zabalit samostatně, když si jídlo odnášíte. Hodilo by se vám to?*

- ✓ **Could you pack the side separately?** — Příloha zůstane v samostatném obalu. *Reakce:* Yes, we'll use a second container.
- ✗ **Please pack the side and main together in one box and close it as tightly as possible.** — Karta žádá balit přílohu zvlášť. *Reakce:* Then they'll go in together.
- ✗ **I would rather cancel the side and ask for two extra portions of the main course.** — Přílohu máš dostat samostatně, nemusíš ji rušit. *Reakce:* I can change the order if you want.

Teorie: Nabídky a reakce na ně (`FN-OFFER`), Can a could – schopnost a prosba (`GR-A2-CAN-COULD`)  
Nápověda: Požádej o zvláštní obal na přílohu.  
Vlastní odpověď: separate Povinné údaje: side ; separately / separate / own box

### Otázka 4 · B1+ · CONV-RESTAURANT-B1P-04-T4

**James:** We can make it now, or have it ready so it won't be sitting on the counter. What time works for collection?  
*Můžeme to připravit teď, nebo na určitý čas, aby jídlo nečekalo na pultu. V kolik si ho můžete vyzvednout?*

- ✓ **I'll collect it at {time}.** — Čas odpovídá kartě cestovatele. *Reakce:* I'll put that time on the order.
- ✗ **Please cook it straight away and keep it on this counter until tomorrow morning.** — Má být připravené v jiném čase ještě dnes. *Reakce:* We can't hold a hot order overnight.
- ✗ **Keep the food ready for me at midnight, when I get back from the airport.** — Tento čas v kartě není. *Reakce:* We're closed by then.

Teorie: Předložky času a místa (`GR-A2-PREPOSITIONS`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Uveď čas vyzvednutí z karty.  
Vlastní odpověď: time Povinné údaje: {time}

### Otázka 5 · B2+ · CONV-RESTAURANT-B1P-04-T5

**James:** I've put that down. If the kitchen were running late, would you prefer to wait here or have us tell you when the order is ready?  
*Zapsal jsem to. Kdyby měla kuchyně zpoždění, raději počkáte zde, nebo chcete, abychom vám dali vědět, až bude jídlo připravené?*

- ✓ **I'd rather wait here at the counter.** — Obsluha ví, kde tě při výdeji najde. *Reakce:* That's fine, there are seats just there.
- ✗ **In that case, cancel it and send me the full table menu by post tomorrow.** — Zadání počítá s dokončením objednávky. *Reakce:* Shall I take the order off the list?
- ✗ **I'd leave immediately and ask a friend to pick up a completely different meal.** — Zatím měníš objednávku bez důvodu. *Reakce:* We'd need to confirm the changes first.

Teorie: Druhý kondicionál (hypotetická podmínka) (`GR-B2-SECOND-CONDITIONAL`), Would like, would prefer – zdvořilé přání a objednávka (`GR-A2-WOULD-LIKE`)  
Nápověda: Potvrď, že při krátkém zpoždění počkáš u pultu.  
Vlastní odpověď: wait Povinné údaje: wait ; here / counter

### Otázka 6 · B1+ · CONV-RESTAURANT-B1P-04-T6

**James:** The ticket says {ref}. When you return, could you give us that number so we hand over the right bag?  
*Na lístku je {ref}. Až se vrátíte, můžete nám to číslo říct, abychom vám vydali správný balíček?*

- ✓ **Yes, my order number is {ref}.** — Potvrzuješ správný lístek. *Reakce:* I'll keep the ticket with the bag.
- ✗ **Please look up my table number from dinner last week instead of using the order number.** — Stůl s touto objednávkou nesouvisí. *Reakce:* Use the number I just gave you.
- ✗ **I'll just ask for whichever bag comes out of the kitchen first.** — Obsluha potřebuje rozlišit více objednávek. *Reakce:* We'll check the ticket before handing it over.

Teorie: Ověření porozumění a upřesnění (`FN-CLARIFY`), Čísla, časy a data (`VOC-NUMBERS-TIMES`)  
Nápověda: Zopakuj číslo objednávky z repliky.  
Vlastní odpověď: ref Povinné údaje: {ref}

### Otázka 7 · B2+ · CONV-RESTAURANT-B1P-04-T7

**James:** We've nearly finished your order. Before I put the label on the box, could you repeat what you wanted us to leave out?  
*Objednávka je skoro hotová. Než nalepím štítek na krabičku, můžete zopakovat, co jsme měli vynechat?*

- ✓ **It should be without {omit}.** — Obsluha může porovnat úpravu se štítkem. *Reakce:* That's what the kitchen ticket says.
- ✗ **Please add a portion of {omit} to both boxes in case we want more later.** — V kartě máš opačnou úpravu. *Reakce:* Shall I change the kitchen ticket?
- ✗ **I'd like to replace both boxes with a meal for a different customer.** — Ověřuješ svou úpravu jídla. *Reakce:* Let's check the order first.

Teorie: Nepřímé otázky (`GR-B1-INDIRECT-QUESTIONS`), Ověření porozumění a upřesnění (`FN-CLARIFY`)  
Nápověda: Znovu zmiň vynechanou přísadu, aby ji obsluha ověřila.  
Vlastní odpověď: confirm_adjust Povinné údaje: {omit} ; without / no / leave out

### Otázka 8 · B1+ · CONV-RESTAURANT-B1P-04-T8

**James:** This bag is yours, and the side is in the smaller box. Would you like a receipt to go with it?  
*Tato taška je vaše. Příloha je v menší krabičce. Chcete k tomu účtenku?*

- ✓ **Yes, a receipt would be helpful.** — Přijímáš nabídku účtenky. *Reakce:* Here you are.
- ✗ **I'd like to hand the food back and start a new order for a much later collection.** — Výdej už byl ověřený. *Reakce:* Is anything wrong with this order?
- ✗ **No, but would you print another menu for the people who are coming to dinner tomorrow?** — Zrovna přebíráš objednávku s sebou. *Reakce:* The menus are next to the entrance.

Teorie: Nabídky a reakce na ně (`FN-OFFER`), Restaurace: placení (`VOC-REST-PAYING`)  
Nápověda: Přijmi účtenku k převzaté objednávce.  
Vlastní odpověď: receipt Povinné údaje: receipt ; yes / please / could / like

### Otázka 9 · B1+ · CONV-RESTAURANT-B1P-04-T9

**James:** There you go. Everything is packed and the smaller box is labelled. Do you need anything else before you go?  
*Prosím. Všechno je zabalené a menší krabička je označená. Potřebujete ještě něco?*

- ✓ **Thanks, that's everything I needed.** — Uzavíráš předání a můžeš odejít. *Reakce:* Enjoy your meal.
- ✗ **Could you set this out at a table so we can eat in the restaurant now?** — Jídlo je objednané s sebou. *Reakce:* Please ask the host if you need a table.
- ✗ **Could you cancel this pickup and keep the bag here until somebody else claims it?** — Máš převzít svou hotovou objednávku. *Reakce:* Do you want me to hold it?

Teorie: Poděkování a odpověď na něj (`FN-THANKS`), Pozdrav, zahájení a rozloučení (`FN-GREETING`)  
Nápověda: Poděkuj a uzavři převzetí objednávky.  
Vlastní odpověď: exit Povinné údaje: thank you / thanks
