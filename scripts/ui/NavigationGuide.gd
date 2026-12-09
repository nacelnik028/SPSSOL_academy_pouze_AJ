extends RefCounted

# Shared player vocabulary of SPŠSOL Academy – Angličtina (one classroom).
const AREA := "04 / Konverzace v angličtině"
const MODES = "Učím se: přepis, překlad a nápověda u každé repliky. Zkouška: repliky jen k poslechu, hodnocení až v souhrnu. Volný rozhovor s AI (edice AI): mluvíš vlastními slovy s postavou podle karty cestovatele."
const HELP = {
	"conversation":"1. V předsíni vyber tabuli Hotel, Letiště nebo Restaurace (nebo prostředí rovnou v hlavním menu).\n2. Zvol rozhovor, režim a způsob odpovědi. Učím se zobrazuje přepis, překlad a nápovědu. Ve Zkoušce jsou repliky jen k poslechu a hodnocení je v souhrnu.\n3. Odpověz myší, klávesami 1–3 nebo zaměřením a E. Ve VR použij paprsek a spoušť. Vlastními slovy můžeš odpovědět na klávesnici.\n4. Karta cestovatele říká, co máš sdělit. Na konci uvidíš skóre, rozbor a teorii.\n\nEsc zavře panel, Tab ho otevře. Zpět do předsíně tě vrátí karta na scéně.",
	"materials":"Studijní materiály jsou stránky z Notionu Angličtina (gramatika A2–B2+, komunikační funkce, slovní zásoba). Vyber stránku a téma. Vyhledávání prochází názvy i text zápisů. Materiály jsou dostupné bez internetu.\n\nTab vybírá ovládací prvky, Enter je otevře. Ve VR vybírej paprskem a posouvej palcem na joysticku. Ze studijních materiálů se vrať tlačítkem Zpět, klávesou Esc nebo ovladačem B/Y."
}

static func area(_game = null) -> String:
	return AREA

static func help_button(ui, parent: Node, topic: String):
	var b=ui.button("Jak se tu pracuje?",func():
		if topic=="materials":
			ui.show_message("Jak číst studijní materiály",HELP.materials)
			return
		ui.show_message("Ovládání / "+AREA,HELP.conversation+"\n\n"+MODES+"\n\nTab / Shift+Tab: výběr prvku · Enter / mezerník: aktivace. Esc: zavřít nejvyšší dialog, potom návrat do učebny. Ve 3D otevře Esc pauzu, F1 ovládání. Výsledky se ukládají po každém dokončeném rozhovoru."))
	b.set_meta("orientation_help",topic)
	parent.add_child(b)
	return b
