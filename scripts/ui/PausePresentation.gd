extends RefCounted

# Pause card of SPŠSOL Academy – Angličtina. There is one classroom, so the card
# has no destinations ("Kam jít") and no practical introduction.

static func add(ui, parent, title: String, callback: Callable, primary: bool = false):
	var button=ui.button(title,callback,primary); button.custom_minimum_size.y=52
	parent.add_child(button); return button

static func compact_card(shell, card_name: String = "CompactPause", animated := false) -> VBoxContainer:
	for child in shell.overlay.get_children(): shell.overlay.remove_child(child); child.queue_free()
	# In VR the compact card uses the transparent area of the monitor.
	var shade=ColorRect.new(); shade.color=Color(0,0,0,0) if shell.vr_active else Color(0.015,0.025,0.045,0.88); shell.overlay.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new(); shell.overlay.add_child(center); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=PanelContainer.new(); panel.name=card_name; panel.custom_minimum_size.x=560; panel.add_theme_stylebox_override("panel",shell.ui.Design.glow(shell.ui.Design.elevated(shell.ui.Design.PANEL,shell.ui.Design.ACCENT.darkened(0.45),16,24),shell.ui.Design.ACCENT,0.14,24)); center.add_child(panel)
	if animated: panel.add_child(preload("res://scripts/ui/AmbientBackdrop.gd").new(0.55))
	var v=VBoxContainer.new(); v.add_theme_constant_override("separation",10); panel.add_child(v)
	if shell.vr_active: shell.xr_rig.monitor.context_card = panel
	return v

static func draw(shell, page: String = "main"):
	shell.set_mode("pause")
	var v := compact_card(shell)
	var ui=shell.ui
	var help_title := "Ovládání VR" if shell.vr_active else "Ovládání a nápověda"
	v.add_child(ui.label({"main":"Pauza","help":help_title}.get(page,"Pauza"),28,ui.CYAN))
	if page=="help":
		if shell.vr_active:
			preload("res://scripts/xr/VRSettingsPanel.gd").draw_controls(shell, v)
		else:
			var text=ui.label(shell.controls_help_text(),17)
			text.custom_minimum_size.x=500; v.add_child(text)
		add(ui,v,"Zpět do nastavení" if shell.utility_to_settings else "Zpět do pauzy",shell.return_from_utility,true)
		preload("res://scripts/ui/NavigationGuide.gd").help_button(ui,v,"conversation")
	else:
		v.add_child(ui.label(preload("res://scripts/ui/NavigationGuide.gd").area(ui.game),16,ui.MUTED))
		var talk = ui.game.conversation
		if talk.active():
			var context=ui.label(str(talk.definition().get("title","")),14,ui.MUTED); context.custom_minimum_size.x=480; v.add_child(context)
		add(ui,v,"Pokračovat",shell.return_to_world,true)
		if ui.game.conversation.active(): add(ui,v,"Zadání aktuální úlohy",shell.open_current_task)
		add(ui,v,"Studijní materiály",shell.open_pause_materials)
		add(ui,v,"Nastavení",func(): shell.settings_from_pause=true; shell.open_app("Nastavení"))
		if shell.vr_active:
			add(ui,v,"Ovládání VR",shell.show_controls_help.bind(false))
			add(ui,v,"Komfort VR",shell.show_vr_settings)
		else:
			add(ui,v,"Ovládání",shell.show_controls_help.bind(false))
		if ui.game.unsaved:
			v.add_child(ui.label(ui.game.save_message,16,ui.ORANGE))
			add(ui,v,"Zkusit uložit znovu",func(): ui.game.save(); shell.pause_menu())
		add(ui,v,"Uložit a hlavní menu",shell.save_and_menu)
	var first=v.find_children("*","Button",true,false)
	if not first.is_empty(): first[0].grab_focus()
