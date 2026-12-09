extends Control

# 2D screens of SPŠSOL Academy – Angličtina: the main menu, Nastavení,
# Materiály (the English notes from Notion) and Ovládání. The pages are drawn by
# static scripts (MenuPresentation, SettingsPanel, MaterialsPresentation,
# ControlsPresentation); this controller keeps the state and the shared helpers.

signal world_requested(destination: String)
@warning_ignore("unused_signal") # Emitted by MenuPresentation and consumed by GameShell.
signal play_mode_requested(mode: String)
signal preferences_changed
signal settings_closed
var world_enabled = false
# Set by the VR shell when the hidden page needs a rebuild before it is shown.
var stale = false
var shell_ref

const Game = preload("res://scripts/core/GameManager.gd")
const Dialogs = preload("res://scripts/ui/DialogPresentation.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Icons=preload("res://scripts/ui/VectorIcons.gd")
const Design=preload("res://scripts/ui/AcademyTheme.gd")
const Components=preload("res://scripts/ui/UIComponents.gd")
var display_settings=Display.new()
var manage_display=true
var settings_controls: Dictionary={}
var quitting=false
var game = Game.new()
var page = "menu"
var root_box: Control
var center: VBoxContainer
var notice = ""
var bad_notice = false
var sound_on = true
var academy_category = "Angličtina"
var academy_article = 0
var academy_section = 0
var player: AudioStreamPlayer
var click_sound: AudioStreamWAV
var transition: Tween
var ui_targets: Dictionary={}
var content_box: VBoxContainer
var persistence_box: VBoxContainer
var working_context = preload("res://scripts/ui/WorkingContext.gd").new()
var settings_tab = "Obraz"
var settings_return = "menu"
var display_previous = {}
var display_dialog: ConfirmationDialog
var display_deadline = 0
var binding_dialog: AcceptDialog
var binding_action = ""
var search_queries = {}
var search_status = {}
var backdrop: ColorRect
var ambience: AudioStreamPlayer
var ambience_fade: Tween
# Frames of the seamless 32 s loop at 22 050 Hz (data/ambient_audio.json).
const AMBIENCE_FRAMES = 705600

const CYAN = Design.ACCENT
const MUTED = Design.MUTED
const WHITE = Design.TEXT
const ORANGE = Design.GOLD
const GOLD_SOFT = Color("f3d39c")

func _ready():
	resized.connect(queue_redraw)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Rasterize glyphs and DPITexture icons at their displayed pixel size.
	# Scaling the Control alone otherwise magnifies the original small atlas.
	oversampling_with_scale=CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	# Test suites keep their own window and never read player settings.
	manage_display=Game.Saves.path_override=="" or Display.path_override!=""
	if manage_display:
		display_settings.load_settings()
		display_settings.apply(get_window())
		sync_display_layout()
	get_tree().auto_accept_quit=false
	get_window().close_requested.connect(quit_game)
	display_settings.apply_preferences()
	sound_on=not display_settings.muted
	theme = make_theme()
	backdrop = preload("res://scripts/ui/AmbientBackdrop.gd").new()
	add_child(backdrop)
	move_child(backdrop,0)
	create_sound()
	game.persistence_changed.connect(refresh_persistence_status)
	visibility_changed.connect(sync_ambience)
	draw_ui()
	if "--capture" in OS.get_cmdline_user_args(): capture_later()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Design.BACKGROUND)

func make_theme() -> Theme:
	return Design.build(display_settings.text_scale)

func box(bg: Color, border = Design.BORDER, radius = 8) -> StyleBoxFlat:
	return Design.surface(bg,border,radius)

func label(text: String, size_px = 15, color = WHITE) -> Label:
	var l = Label.new()
	l.text = text
	l.set_meta("base_font_size",size_px)
	l.add_theme_font_size_override("font_size",roundi(size_px*display_settings.text_scale))
	if size_px>=18: l.add_theme_font_override("font",Design.heading_font())
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func button(text: String, action: Callable, primary = false, click := true) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size.y = 40
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if click: b.pressed.connect(func(): play_click(); action.call())
	else: b.pressed.connect(action)
	if primary:
		b.theme_type_variation="PrimaryButton"
	elif text.begins_with("Smazat") or text.begins_with("Restartovat"):
		b.theme_type_variation="DangerButton"
	return b

func vbox(parent: Node, separation = 12) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation",separation)
	parent.add_child(v)
	return v

func hbox(parent: Node, separation = 12) -> HBoxContainer:
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation",separation)
	parent.add_child(h)
	return h

func card(parent: Node, title = "", subtitle = "") -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",Design.elevated(Design.PANEL))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var v = vbox(panel)
	if title != "": v.add_child(label(title,18))
	if subtitle != "": v.add_child(label(subtitle,13,MUTED))
	return v

func scroll(parent: Node) -> VBoxContainer:
	var s = ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	parent.add_child(s)
	var v = vbox(s,16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func clear_ui():
	ui_targets.clear()
	if transition and transition.is_valid(): transition.kill()
	settings_controls.clear()
	if is_instance_valid(root_box):
		remove_child(root_box)
		root_box.queue_free()
	root_box = MarginContainer.new()
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: root_box.add_theme_constant_override("margin_"+side,70 if side=="bottom" and world_enabled else 20)
	add_child(root_box)
	var layout=vbox(root_box,10)
	persistence_box=vbox(layout,0)
	content_box=vbox(layout,0)
	content_box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	refresh_persistence_status()

func refresh_persistence_status():
	if not is_instance_valid(persistence_box): return
	for child in persistence_box.get_children():
		persistence_box.remove_child(child)
		child.queue_free()
	if game.load_warning=="" and not game.unsaved:
		persistence_box.add_child(label(game.persistence_caption(),11,MUTED))
		return
	var panel=card(persistence_box,"Změny čekají na uložení" if game.unsaved else "Uložený postup nebyl načten",game.save_message if game.unsaved else game.load_warning)
	panel.get_parent().add_theme_stylebox_override("panel",box(Color("29231e"),ORANGE,10))
	var row=hbox(panel)
	row.add_child(button("Zkusit uložit znovu",func(): game.save()))
	if game.last_save_error==ERR_FILE_CORRUPT or game.load_warning!="":
		row.add_child(button("Zálohovat vadný soubor a uložit",func(): game.save(true)))

func draw_ui():
	stale = false
	sync_ambience.call_deferred()
	working_context.capture(self)
	clear_ui()
	if is_instance_valid(backdrop): backdrop.intensity = 1.0 if page=="menu" else 0.55
	match page:
		"Nastavení": preload("res://scripts/ui/SettingsPanel.gd").draw(self)
		"Materiály": preload("res://scripts/ui/MaterialsPresentation.gd").draw(self)
		"Ovládání": preload("res://scripts/ui/ControlsPresentation.gd").draw(self)
		_:
			page = "menu"
			preload("res://scripts/ui/MenuPresentation.gd").draw(self)
	working_context.restore(self)

func draw_menu():
	page = "menu"
	draw_ui()

# Page heading with a short accent bar (no extra height).
func page_title(parent: Node, caption: String, tint: Color = CYAN) -> Label:
	var row = hbox(parent,12)
	var accent = ColorRect.new()
	accent.color = tint
	accent.custom_minimum_size = Vector2(5,0)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent)
	var title = label(caption,26)
	title.add_theme_font_override("font",Design.display_font())
	row.add_child(title)
	return title

func sync_display_layout():
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position=Vector2.ZERO
	size=Vector2(Display.DESIGN_SIZE)
	scale=Vector2(display_settings.resolution)/Vector2(Display.DESIGN_SIZE)

func open_settings():
	if page!="Nastavení": settings_return=page
	page="Nastavení"
	notice=""
	draw_ui()

func open_materials():
	academy_category="Angličtina"
	academy_article=0
	academy_section=0
	search_queries.erase("articles")
	navigate("Materiály")

func open_controls():
	navigate("Ovládání")

func close_settings():
	if not display_previous.is_empty(): resolve_display(false)
	page=settings_return
	draw_ui()
	settings_closed.emit()

func save_preference(key: String, value) -> bool:
	var previous=display_settings.get(key)
	display_settings.set(key,value)
	if display_settings.save_settings()!=OK:
		display_settings.set(key,previous)
		notice="Nastavení se nepodařilo uložit. Zkontroluj přístup k uživatelské složce."
		bad_notice=true
		show_message("Nastavení nebylo uloženo",notice)
		return false
	display_settings.apply_preferences()
	sound_on=not display_settings.muted
	theme=make_theme()
	preferences_changed.emit()
	return true

func preview_display(resolution: Vector2i, fullscreen: bool):
	if not display_previous.is_empty(): resolve_display(false)
	display_previous={"resolution":display_settings.resolution,"fullscreen":display_settings.fullscreen}
	apply_display_settings(resolution,fullscreen,false)
	display_deadline=Time.get_ticks_msec()+15000
	display_dialog=ConfirmationDialog.new()
	display_dialog.title="Potvrdit zobrazení"
	display_dialog.ok_button_text="Ponechat zobrazení"
	display_dialog.cancel_button_text="Vrátit původní obraz"
	add_child(display_dialog)
	display_dialog.confirmed.connect(func(): resolve_display(true))
	display_dialog.canceled.connect(func(): resolve_display(false))
	bind_dialog_escape(display_dialog)
	display_dialog.popup_centered(Vector2i(520,180))

func resolve_display(keep: bool):
	if display_previous.is_empty(): return
	var previous=display_previous.duplicate()
	display_previous.clear()
	if keep and display_settings.save_settings()!=OK:
		keep=false
		notice="Zobrazení se nepodařilo uložit; obnoven původní obraz."
		bad_notice=true
	if not keep:
		display_settings.resolution=previous.resolution
		display_settings.fullscreen=previous.fullscreen
		display_settings.apply(get_window())
		sync_display_layout()
	if is_instance_valid(display_dialog): display_dialog.hide(); display_dialog.queue_free()
	draw_ui()

func _process(_delta):
	game.flush_work()
	working_context.process(self)
	if not display_previous.is_empty():
		var remaining=maxi(0,ceili((display_deadline-Time.get_ticks_msec())/1000.0))
		display_dialog.dialog_text="Je obraz čitelný? Potvrď změnu do %d s.\nBez potvrzení se vrátí poslední potvrzené nastavení." % remaining
		if remaining==0: resolve_display(false)

func capture_binding(action: String):
	binding_action=action
	binding_dialog=AcceptDialog.new()
	binding_dialog.title="Změna klávesy"
	binding_dialog.dialog_text="Stiskni novou klávesu pro: "+Display.KEY_LABELS[action]+". Escape změnu zruší."
	binding_dialog.close_requested.connect(func(): binding_action=""; binding_dialog.queue_free())
	binding_dialog.confirmed.connect(func(): binding_action=""; binding_dialog.queue_free())
	binding_dialog.window_input.connect(_input)
	add_child(binding_dialog)
	binding_dialog.popup_centered(Vector2i(520,180))

func _input(event):
	# XR's virtual keyboard and embedded panels dispatch into the root viewport.
	# Native child windows also have window_input; consume exactly one layer here.
	if binding_action=="" and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		var windows=get_children(); windows.reverse()
		for dialog in windows:
			if dialog is AcceptDialog and dialog.visible:
				get_viewport().set_input_as_handled()
				dialog.hide(); dialog.canceled.emit(); return
	if binding_action=="" or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	var key=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	if key==KEY_ESCAPE:
		binding_action=""; binding_dialog.queue_free(); return
	if key in [KEY_F11,KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META] and key!=KEY_SHIFT:
		binding_dialog.dialog_text="Tato klávesa je vyhrazená. Zvol jinou klávesu."; return
	for action in display_settings.bindings:
		if action!=binding_action and display_settings.bindings[action]==key:
			binding_dialog.dialog_text="Klávesu používá "+Display.KEY_LABELS[action]+". Zvol jinou klávesu."; return
	var keys=display_settings.bindings.duplicate(); keys[binding_action]=key
	if save_preference("bindings",keys):
		binding_action=""; binding_dialog.queue_free(); draw_ui()

func apply_display_settings(resolution: Vector2i,fullscreen: bool, persist: bool = true):
	if not resolution in Display.RESOLUTIONS: return
	var previous_resolution=display_settings.resolution
	var previous_fullscreen=display_settings.fullscreen
	display_settings.resolution=resolution
	display_settings.fullscreen=fullscreen
	var error=display_settings.save_settings() if persist else OK
	if error!=OK:
		display_settings.resolution=previous_resolution
		display_settings.fullscreen=previous_fullscreen
		notice="Nastavení se nepodařilo uložit. Zkontroluj přístup k uživatelské složce."
		bad_notice=true
	else:
		display_settings.apply(get_window())
		sync_display_layout()
		notice="Uloženo: %d × %d • %s" % [resolution.x,resolution.y,"celá obrazovka" if fullscreen else "okno"]
		bad_notice=false
	draw_ui()

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		preview_display(display_settings.resolution,not display_settings.fullscreen)
		get_viewport().set_input_as_handled()

func bind_dialog_escape(dialog: AcceptDialog):
	dialog.window_input.connect(func(event):
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			dialog.set_input_as_handled()
			dialog.hide()
			dialog.canceled.emit())

func quit_game():
	if quitting: return
	if game.save()!=OK:
		show_message("Hru se nepodařilo uložit","Před ukončením zkontroluj přístup k uživatelské složce a zkus uložení znovu.")
		return
	quitting=true
	player.stop()
	player.stream=null
	click_sound=null
	# Let the audio thread release the final button sound before shutting down.
	await get_tree().create_timer(0.06).timeout
	preload("res://scripts/progression/SaveManager.gd").wait_for_background()
	get_tree().quit()

func navigate(target: String):
	page=target
	notice=""
	draw_ui()
	if world_enabled and shell_ref!=null and shell_ref.get_ref()!=null and shell_ref.get_ref().mode=="menu" and page!="menu": shell_ref.get_ref().set_mode("app")

func register_target(key: String,control: Control):
	ui_targets[key]=control

func show_message(title: String, text: String):
	Dialogs.show_message(self, title, text)

func confirm_discard(summary: String, action: Callable):
	Dialogs.confirm_discard(self, summary, action)

func create_sound():
	player=AudioStreamPlayer.new()
	add_child(player)
	click_sound=AudioStreamWAV.new()
	click_sound.format=AudioStreamWAV.FORMAT_16_BITS
	click_sound.mix_rate=22050
	var bytes=PackedByteArray()
	bytes.resize(1500)
	for i in 750:
		var sample=int(sin(i*0.23)*2000*(1.0-float(i)/750.0))
		bytes.encode_s16(i*2,sample)
	click_sound.data=bytes
	player.stream=click_sound
	player.volume_db=-18

# Quiet procedural pad under the main menu only. Real player profiles only:
# automated suites always isolate the save path and therefore stay silent.
func sync_ambience():
	if not is_inside_tree() or DisplayServer.get_name()=="headless" or Game.Saves.path_override!="": return
	var wanted: bool = page=="menu" and is_visible_in_tree()
	if wanted and not is_instance_valid(ambience):
		var source = load("res://assets/audio/ambient/menu_ambience.wav")
		if not source is AudioStreamWAV: return
		var stream: AudioStreamWAV = source.duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = AMBIENCE_FRAMES
		ambience = AudioStreamPlayer.new()
		ambience.name = "MenuAmbience"
		ambience.stream = stream
		ambience.volume_db = -60.0
		add_child(ambience)
	if not is_instance_valid(ambience): return
	if wanted:
		if not ambience.playing: ambience.play()
		fade_ambience(linear_to_db(maxf(0.0001,0.35*display_settings.environment_volume)),1.6,false)
	elif ambience.playing:
		fade_ambience(-60.0,0.5,true)

func fade_ambience(target: float, seconds: float, stop_after: bool):
	if ambience_fade and ambience_fade.is_valid(): ambience_fade.kill()
	ambience_fade = create_tween()
	ambience_fade.tween_property(ambience,"volume_db",target,seconds)
	if stop_after: ambience_fade.tween_callback(ambience.stop)

func play_click():
	if sound_on: player.play()

func _exit_tree():
	# Scene replacement must release the sound as explicitly as Quit does.
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	if is_instance_valid(ambience):
		ambience.stop()
		ambience.stream = null
	click_sound = null

func capture_later():
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://test-output/menu.png")
