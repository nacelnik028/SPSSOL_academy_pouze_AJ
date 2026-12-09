extends RefCounted

# Main menu page "Ovládání": the PICO controllers (as on the pause card
# "Ovládání VR") and, on the PC, the keyboard and mouse. `ui` is the UIController.
const Design = preload("res://scripts/ui/AcademyTheme.gd")
const VRPanel = preload("res://scripts/xr/VRSettingsPanel.gd")

static func draw(ui):
	var page = ui.vbox(ui.content_box,12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui.page_title(page,"Ovládání")
	var shell = ui.shell_ref.get_ref() if ui.shell_ref != null else null
	var vr: bool = is_instance_valid(shell) and shell.vr_active
	var v = ui.scroll(page)
	var column = ui.vbox(v,14)
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size.x = clampf(ui.size.x-96,0,900*ui.display_settings.text_scale)
	var back = ui.button("Zpět do hlavního menu",ui.draw_menu,true)
	ui.register_target("controls:back",back)
	if vr or OS.has_feature("android"):
		vr_section(ui,shell,column)
		conversation_section(ui,column,true)
	else:
		keyboard_section(ui,column)
		conversation_section(ui,column,false)
		vr_section(ui,shell,column)
	column.add_child(back)
	preload("res://scripts/ui/NavigationGuide.gd").help_button(ui,column,"conversation")
	back.call_deferred("grab_focus")

static func vr_section(ui, shell, parent: VBoxContainer):
	var card = ui.card(parent,"Ovládání VR (PICO 4)")
	if is_instance_valid(shell):
		VRPanel.draw_controls(shell,card)
	else:
		card.add_child(ui.label("Levý joystick: chůze · stisk a držení: teleport\nPravý joystick: otáčení\nSpoušť: zamiř a stiskni\nA / X: zadání · přemístit monitor\nB / Y: pauza · zpět",17))

static func keyboard_section(ui, parent: VBoxContainer):
	var keys: Dictionary = ui.display_settings.bindings
	var name := func(action: String) -> String: return OS.get_keycode_string(keys[action])
	var card = ui.card(parent,"Klávesnice a myš (PC)")
	card.add_child(ui.label("%s / %s / %s / %s   chůze\nMyš   rozhlížení\n%s   rychlá chůze\n%s   interakce se zaměřenou tabulí nebo kartou\n%s   zadání a panel rozhovoru\nEsc   pauza · zpět\nF1   ovládání (ve 3D)\nF11   celá obrazovka" % [name.call("walk_forward"),name.call("walk_left"),name.call("walk_back"),name.call("walk_right"),name.call("walk_fast"),name.call("interact"),name.call("task_list")],17))
	card.add_child(ui.label("Klávesy změníš v Nastavení → Ovládání.",14,ui.MUTED))

static func conversation_section(ui, parent: VBoxContainer, vr: bool):
	var card = ui.card(parent,"V rozhovoru")
	if vr:
		card.add_child(ui.label("Zamiř paprskem na kartu s odpovědí a stiskni spoušť.\nV předsíni vybereš prostředí na tabuli Hotel, Letiště nebo Restaurace.\nV AI rozhovoru drž spoušť na kartě Mluvit, dokud mluvíš.",17))
	else:
		card.add_child(ui.label("1 / 2 / 3   výběr odpovědi\nEnter   pokračovat\nTab   panel rozhovoru\nV (držet)   mluvit v AI rozhovoru\nMyš nebo zaměření a E   výběr karty a tabule",17))
