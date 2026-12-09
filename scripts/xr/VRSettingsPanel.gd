extends RefCounted

# Komfort VR panel (movement, turning, panel size and distance, height). Moved out of
# GameShell (22. 11. 2026); the shell keeps thin methods with the same names, `shell` is
# the GameShell.
static func vr_option(shell, v: VBoxContainer, caption: String, items: Array, values: Array, current, changed: Callable) -> OptionButton:
	v.add_child(shell.ui.label(caption,18))
	var option=OptionButton.new()
	option.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	option.custom_minimum_size.y=48
	for item in items: option.add_item(item)
	option.select(maxi(0,values.find(current)))
	option.item_selected.connect(func(i): changed.call(values[i]))
	v.add_child(option)
	return option

static func show_vr_settings(shell):
	shell.pause_page="vr"
	shell.set_mode("pause")
	var settings=shell.xr_rig.settings
	var v=shell.panel("Komfort VR","Nastav si pohyb, otáčení a vzdálenost herního monitoru.",true)
	shell.vr_option(v,"Pohyb",["Chůze joystickem + teleport kliknutím (výchozí)","Jen teleport (nejšetrnější k žaludku)"],["smooth","teleport"],settings.locomotion,func(value): settings.locomotion=value)
	shell.vr_option(v,"Směr chůze",["Kam se dívám (hlava)","Kam míří ovladač"],["head","hand"],settings.move_direction,func(value): settings.move_direction=value)
	shell.vr_option(v,"Ruka pro chůzi",["Levý joystick chodí, pravý otáčí","Pravý joystick chodí, levý otáčí (leváci)"],["left","right"],settings.move_hand,func(value): settings.move_hand=value)
	shell.vr_option(v,"Otáčení",["Po krocích (snap turn)","Plynulé otáčení"],["snap","smooth"],settings.turn_mode,func(value): settings.turn_mode=value)
	shell.vr_option(v,"Krok otáčení",["15°","30°","45°"],[15,30,45],settings.snap_degrees,func(value): settings.snap_degrees=value)
	shell.vr_option(v,"Rychlost plynulého otáčení",["60°/s","90°/s","120°/s","180°/s"],[60,90,120,180],settings.turn_speed,func(value): settings.turn_speed=value)
	shell.vr_option(v,"Tunelové ztmavení okrajů při pohybu (proti nevolnosti)",["Vypnuto","Mírné","Silné"],["off","mild","strong"],settings.vignette,func(value): settings.vignette=value)
	var speed_label=shell.ui.label("Rychlost chůze: %.1f m/s (0,8–2,5)" % settings.speed,18)
	v.add_child(speed_label)
	var speed=HSlider.new()
	speed.min_value=0.8; speed.max_value=2.5; speed.step=0.1; speed.value=settings.speed
	speed.custom_minimum_size.y=44
	v.add_child(speed)
	speed.value_changed.connect(func(value): settings.speed=value; speed_label.text="Rychlost chůze: %.1f m/s (0,8–2,5)" % value)
	shell.vr_option(v,"Obnovovací frekvence (projeví se hned)",["72 Hz — výchozí, nejvíc výkonu","90 Hz — plynulejší, náročnější"],[72,90],settings.refresh_rate,func(value): settings.refresh_rate=value; shell.xr_rig.configure_refresh())
	var seated=CheckButton.new()
	seated.text="Hraní vsedě — dorovnat výšku očí"
	seated.button_pressed=settings.seated
	seated.toggled.connect(func(value): settings.seated=value; shell.xr_rig.calibrate_height())
	v.add_child(seated)
	var haptics := CheckButton.new()
	haptics.text = "Vibrace ovladačů"
	haptics.button_pressed = settings.haptics
	haptics.toggled.connect(func(value): settings.haptics = value)
	v.add_child(haptics)
	var height_label=shell.ui.label("Výška postavy: %+.2f m (k výšce tvých očí)" % settings.height_offset,18)
	v.add_child(height_label)
	var height=HSlider.new()
	height.min_value=-0.3; height.max_value=0.5; height.step=0.02; height.value=settings.height_offset
	height.custom_minimum_size.y=44
	v.add_child(height)
	shell.apply_after_drag(height,shell.xr_rig.calibrate_height)
	height.value_changed.connect(func(value): settings.height_offset=value; height_label.text="Výška postavy: %+.2f m (k výšce tvých očí)" % value; shell.apply_unless_dragging(height,shell.xr_rig.calibrate_height))
	v.add_child(shell.ui.button("Znovu nastavit výšku",shell.xr_rig.calibrate_height))
	for item in [["panel_scale","Velikost panelu (násobek)",0.8,1.4,0.05],["panel_distance","Vzdálenost panelu (m)",0.9,2.0,0.05]]:
		var slider=HSlider.new()
		slider.min_value=item[2]; slider.max_value=item[3]; slider.step=item[4]; slider.value=settings.get(item[0])
		slider.custom_minimum_size.y=44
		var value_label=shell.ui.label(item[1]+": %.2f" % slider.value,18)
		v.add_child(value_label); v.add_child(slider)
		var resize_panel = func(): shell.xr_rig.monitor.configure(settings); shell.xr_rig.monitor.place_in_front(shell.xr_rig.head)
		shell.apply_after_drag(slider,resize_panel)
		slider.value_changed.connect(func(value):
			settings.set(item[0],value); value_label.text=item[1]+": %.2f" % value
			shell.apply_unless_dragging(slider,resize_panel))
	v.add_child(shell.ui.label("Ve větší vzdálenosti se malý panel sám zvětší, aby text zůstal čitelný.",15,shell.ui.MUTED))
	v.add_child(shell.ui.button("Výchozí velikost a vzdálenost panelu",func():
		settings.panel_scale=1.0; settings.panel_distance=1.25; shell.xr_rig.monitor.configure(settings); shell.show_vr_settings()))
	v.add_child(shell.ui.button("Výchozí pohyb a otáčení",func(): settings.reset_comfort(); shell.show_vr_settings()))
	v.add_child(shell.ui.button("Uložit komfort a pokračovat",func():
		if settings.save_settings()==OK: shell.return_to_world()
		else: v.add_child(shell.ui.label("Nastavení se nepodařilo uložit.",18))))

# Controller help (pause card "Ovládání VR" and the main menu page "Ovládání").
# Without an active VR rig (PC) it shows the same text with the saved comfort
# settings and without the controller pictures.
static func draw_controls(shell, parent: VBoxContainer):
	var rig = shell.xr_rig if is_instance_valid(shell.xr_rig) else null
	var settings = rig.settings if rig != null else preload("res://scripts/xr/VRSettings.gd").new()
	if rig == null: settings.load_settings()
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	parent.add_child(columns)
	for side in ["left", "right"]:
		var left_side: bool = side == "left"
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.custom_minimum_size.x = 355
		columns.add_child(column)
		column.add_child(shell.ui.label("Levý ovladač" if left_side else "Pravý ovladač", 23, shell.ui.CYAN))
		if rig != null and rig.visuals[rig.left if left_side else rig.right].has_replica:
			var preview := TextureRect.new()
			var path := "res://assets/models/xr/pico_ultra_left_preview.png" if left_side else "res://assets/models/xr/pico_ultra_right_preview.png"
			preview.texture = load(path)
			preview.custom_minimum_size.y = 122
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.add_child(preview)
		var instruction := "Vychyl joystick do strany pro otočení."
		if side == settings.move_hand:
			instruction = "Vychyl joystick pro chůzi.\nPro teleport jej stiskni a drž."
			if settings.locomotion == "teleport":
				instruction = "Pro teleport vychyl joystick vpřed\nnebo jej stiskni a drž."
			instruction += "\nZamiř na volnou podlahu a uvolni."
		column.add_child(shell.ui.label(instruction, 17))
		column.add_child(shell.ui.label("X  Zadání · přemístit monitor\nY  Pauza · zpět" if left_side else "A  Zadání · přemístit monitor\nB  Pauza · zpět", 17))
	parent.add_child(shell.ui.label("Obě ruce", 21, shell.ui.CYAN))
	parent.add_child(shell.ui.label("Spoušť   Zamiř a stiskni. V seznamu spoušť přidrž a táhni.\nJoystick   Na monitoru vychyl nahoru nebo dolů pro posuv.", 17))
