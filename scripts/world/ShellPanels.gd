extends RefCounted

# Progress transfer (export / import) panel; `shell` is the GameShell.
static func show_progress_transfer(shell, from_settings: bool = false):
	shell.pause_page="transfer"; shell.utility_to_settings=from_settings
	shell.set_mode("pause")
	var v=shell.panel("Přenos uloženého postupu","Výsledky rozhovorů přenese soubor user://academy-transfer.json. Na PICO jej zkopíruj pomocí ADB; návod je v README. Import vytvoří zálohu a vrátí tě do menu.")
	v.add_child(shell.ui.button("Exportovat postup",func():
		if shell.ui.game.save()==OK:
			var error=shell.ui.game.Saves.export_progress("user://academy-transfer.json")
			v.add_child(shell.ui.label("Export: "+error_string(error)+"\n"+ProjectSettings.globalize_path("user://academy-transfer.json"),16))))
	v.add_child(shell.ui.button("Importovat postup",func():
		var error=shell.ui.game.Saves.import_progress("user://academy-transfer.json")
		if error==OK: shell.get_tree().reload_current_scene()
		else: v.add_child(shell.ui.label("Import: "+error_string(error),18))))
	v.add_child(shell.ui.button("Zpět do nastavení" if shell.utility_to_settings else "Zpět do pauzy",shell.return_from_utility))
