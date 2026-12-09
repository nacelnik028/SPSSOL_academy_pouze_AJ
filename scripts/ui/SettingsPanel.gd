extends RefCounted

static func draw(ui):
	var shell=ui.shell_ref.get_ref() if ui.shell_ref!=null else null
	var all=ui.vbox(ui.content_box,14)
	all.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var header=ui.hbox(all)
	var identity=ui.vbox(header,0)
	identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.add_child(ui.label("Nastavení",30,ui.CYAN))
	var version_label=ui.label("Verze hry: "+str(ProjectSettings.get_setting("application/config/version","neurčena")),14,ui.MUTED)
	version_label.name="GameVersionLabel"
	version_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	identity.add_child(version_label)
	ui.Components.badge(ui,header,"Změny se ukládají průběžně")
	var back=ui.button("← Zpět",ui.close_settings); back.tooltip_text="Zpět do pauzy" if is_instance_valid(shell) and shell.settings_from_pause else "Zpět na předchozí obrazovku"; header.add_child(back)
	var tabs=ui.hbox(all)
	for title in ["Obraz","Zvuk","Ovládání","Rozhraní","Postup"]:
		var b=ui.Components.selection(ui,title,func(): ui.settings_tab=title; ui.draw_ui(),ui.settings_tab==title)
		tabs.add_child(b)
		ui.register_target("settings:"+title,b)
	var content=ui.scroll(all)
	var settings=ui.display_settings
	match ui.settings_tab:
		"Obraz":
			var columns=ui.hbox(content,20)
			var panel=ui.card(columns,"Režim zobrazení","Nový obraz potvrď do 15 sekund. Bez potvrzení se vrátí původní.")
			var toggle=CheckButton.new(); toggle.text="Celá obrazovka"; toggle.button_pressed=settings.fullscreen; panel.add_child(toggle)
			ui.settings_controls.fullscreen=toggle
			panel.add_child(ui.label("Rozlišení renderování (počet pixelů, 16:9)",14,ui.MUTED))
			var picker=OptionButton.new()
			picker.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			for res in ui.Display.RESOLUTIONS: picker.add_item("%d × %d" % [res.x,res.y])
			picker.select(ui.Display.RESOLUTIONS.find(settings.resolution)); panel.add_child(picker)
			ui.settings_controls.resolution=picker
			var apply=ui.button("Použít nastavení",func(): ui.preview_display(ui.Display.RESOLUTIONS[picker.selected],toggle.button_pressed),true)
			panel.add_child(apply); ui.settings_controls.apply=apply
			panel.add_child(ui.label("Velikost textu se nastavuje zvlášť v Rozhraní. F11 přepíná celou obrazovku.",13,ui.MUTED))
			var rendering=ui.card(columns,"Kvalita a plynulost","Tyto volby se projeví okamžitě.")
			var quality=OptionButton.new()
			quality.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			for name in ["Úsporná","Vyvážená","Vysoká"]: quality.add_item(name)
			quality.select(["Úsporná","Vyvážená","Vysoká"].find(settings.quality))
			rendering.add_child(ui.label("Grafická předvolba",14,ui.MUTED))
			rendering.add_child(quality)
			quality.item_selected.connect(func(i): ui.save_preference("quality",quality.get_item_text(i)))
			var sync=CheckButton.new(); sync.text="VSync / synchronizace obrazu"; sync.button_pressed=settings.vsync; rendering.add_child(sync)
			sync.toggled.connect(func(on): ui.save_preference("vsync",on))
			var fps=OptionButton.new()
			fps.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			for limit in [0,30,60,120,144]: fps.add_item("Bez limitu" if limit==0 else str(limit)+" FPS")
			rendering.add_child(ui.label("Limit snímkové frekvence",14,ui.MUTED))
			fps.select([0,30,60,120,144].find(settings.fps_limit)); rendering.add_child(fps)
			fps.item_selected.connect(func(i): ui.save_preference("fps_limit",[0,30,60,120,144][i]))
			if is_instance_valid(shell):
				var diagnostic=CheckButton.new(); diagnostic.text="Diagnostika výkonu"; diagnostic.button_pressed=shell.diagnostics.visible
				diagnostic.toggled.connect(func(_on): shell.diagnostics.toggle()); rendering.add_child(diagnostic)
		"Zvuk":
			var panel=ui.card(content,"Zvuk","Hlasitost i ztlumení se ukládají pro příští spuštění.")
			var volume=HSlider.new(); volume.min_value=0; volume.max_value=100; volume.step=1; volume.value=settings.volume*100; panel.add_child(ui.label("Celková hlasitost",16)); panel.add_child(volume)
			ui.settings_controls.volume=volume
			volume.drag_ended.connect(func(_changed): ui.save_preference("volume",volume.value/100.0))
			volume.gui_input.connect(func(event):
				if event is InputEventKey and not event.pressed: ui.save_preference("volume",volume.value/100.0))
			for channel in [["environment_volume","Prostředí / racky"],["effects_volume","Efekty / kroky, servis a zpětná vazba"]]:
				panel.add_child(ui.label(channel[1],16))
				var slider=HSlider.new(); slider.min_value=0; slider.max_value=100; slider.step=1; slider.value=settings.get(channel[0])*100; panel.add_child(slider)
				slider.value_changed.connect(func(value): ui.save_preference(channel[0],value/100.0))
			var answers=CheckButton.new()
			answers.text="Zvuky odpovědí (správně / zkus znovu)"
			answers.button_pressed=settings.answer_sounds
			panel.add_child(answers)
			answers.toggled.connect(func(on):
				if not ui.save_preference("answer_sounds",on): answers.set_pressed_no_signal(settings.answer_sounds))
			ui.settings_controls.answer_sounds=answers
			var mute=CheckButton.new(); mute.text="Ztlumit zvuk"; mute.button_pressed=settings.muted; panel.add_child(mute)
			mute.toggled.connect(func(on): ui.save_preference("muted",on)); ui.settings_controls.muted=mute
		"Ovládání":
			var panel=ui.card(content,"Myš a klávesy","Escape a F11 jsou vyhrazené. Stejnou klávesu nelze přiřadit dvěma akcím.")
			panel.add_child(ui.label("Citlivost myši",14))
			var sensitivity=HSlider.new(); sensitivity.min_value=0.0005; sensitivity.max_value=0.005; sensitivity.step=0.0001; sensitivity.value=settings.mouse_sensitivity; panel.add_child(sensitivity)
			sensitivity.value_changed.connect(func(value): ui.save_preference("mouse_sensitivity",value))
			ui.settings_controls.sensitivity=sensitivity
			var grid=GridContainer.new(); grid.columns=2; grid.add_theme_constant_override("h_separation",16); grid.add_theme_constant_override("v_separation",8); panel.add_child(grid)
			for action in settings.bindings:
				var b=ui.button(settings.KEY_LABELS[action]+": "+OS.get_keycode_string(settings.bindings[action]),func(): ui.capture_binding(action))
				b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				grid.add_child(b); ui.register_target("binding:"+action,b)
			panel.add_child(ui.button("Obnovit výchozí klávesy",func(): ui.save_preference("bindings",ui.Display.DEFAULT_KEYS.duplicate()); ui.draw_ui()))
			if is_instance_valid(shell): panel.add_child(ui.button("Ovládání a nápověda",shell.show_controls_help))
			if is_instance_valid(shell) and shell.vr_active: panel.add_child(ui.button("Komfort VR",func(): shell.utility_to_settings=true; shell.show_vr_settings()))
		"Rozhraní":
			var panel=ui.card(content,"Velikost textu","Písmo se rasterizuje v cílovém rozlišení. Zvětšení textu nemění rozlišení renderování.")
			var picker=OptionButton.new()
			picker.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			for size in [100,115,130]: picker.add_item(str(size)+" %")
			picker.select([1.0,1.15,1.3].find(settings.text_scale)); panel.add_child(picker)
			picker.item_selected.connect(func(i): ui.save_preference("text_scale",[1.0,1.15,1.3][i]); ui.draw_ui())
			ui.settings_controls.text_scale=picker
		"Postup":
			var panel=ui.card(content,"Přenos uloženého postupu","Export a import lokálního postupu mezi PC a PICO.")
			if is_instance_valid(shell): panel.add_child(ui.button("Exportovat / importovat postup",func(): shell.show_progress_transfer(true)))
			else: panel.add_child(ui.label("Přenos je dostupný ve 3D učebně.",16))
	if ui.notice!="": content.add_child(ui.label(ui.notice,14,ui.ORANGE if ui.bad_notice else ui.CYAN))
