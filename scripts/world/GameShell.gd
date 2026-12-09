extends Node
const TestWorld = preload("res://scripts/core/TestWorld.gd")
const Smoke = preload("res://scripts/world/ExportSmoke.gd")
const ShellPanels = preload("res://scripts/world/ShellPanels.gd")
const VRPanel = preload("res://scripts/xr/VRSettingsPanel.gd")
const ROOM := "Konverzace v angličtině"

# SPŠSOL Academy – Angličtina: one sealed classroom, 04 / Konverzace
# v angličtině. Modes: "menu" (the first screen after start, also in VR),
# "world" (walking in the room), "pause", "app" (Nastavení, Studijní
# materiály, Ovládání) and "english" (2D conversation screens).
var ui
var world
var hud: Control
var overlay: Control
var app_bar: Control
var prompt: Label
var mode = "menu"
var update_time = 0.0
var chrome: Control
var backing: ColorRect
var status_label: Label
var save_time = 0.0
var instruction: Label
var direction: Label
var reticle: Control
var context_plate: Panel
var instruction_plate: Panel
var room_notice: Label
var notice_time = 0.0
var leaving_scene = false
var settings_from_pause = false
var materials_return_page := ""
var pause_page="main"
var utility_to_settings=false
var controls_label: Label
var controls_plate: Panel
var ui_layer: CanvasLayer
var xr_rig
var vr_active = false
var pico_profile
var speech
var service_audio
var feedback_audio
var conversation_screen
var conversation_selections: Dictionary = {}
var diagnostics
var entered_once := false

func _notification(what: int):
	# Background saves (PICO) must be on disk before the app may be stopped.
	if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED:
		preload("res://scripts/progression/SaveManager.gd").wait_for_background()
	if what!=MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT: return
	if is_instance_valid(speech): speech.stop_speech()
	if is_instance_valid(world): world.conversation_room.ai_suspend()
	if vr_active: return
	# Keep desktop movement from continuing behind another application. Returning
	# focus never resumes automatically; the player chooses Continue in pause.
	for action in ["walk_left","walk_right","walk_forward","walk_back","walk_fast","interact"]:
		if InputMap.has_action(action): Input.action_release(action)
	if mode=="world" and is_instance_valid(world) and is_instance_valid(ui): pause_menu()

func _ready():
	# „Nahrát do brýlí PICO.bat“: only check the teacher folder and quit.
	var content_check = load("res://scripts/english/conversation/ContentCheck.gd")
	if content_check.requested():
		mode = "content_check"
		for method in ["set_process","set_physics_process","set_process_input","set_process_unhandled_input"]: call(method,false)
		content_check.run(get_tree())
		return
	TestWorld.prepare()
	world = preload("res://scenes/world/Datacenter3D.tscn").instantiate()
	add_child(world)
	var layer = CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	backing = ColorRect.new()
	backing.color = ui_background()
	layer.add_child(backing)
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui = preload("res://scenes/main_menu/Main.tscn").instantiate()
	ui.world_enabled = true
	ui.shell_ref=weakref(self)
	layer.add_child(ui)
	speech=preload("res://scripts/english/conversation/ConversationSpeech.gd").new(); speech.shell=self; add_child(speech)
	world.conversation_room.shell=self
	world.game = ui.game
	service_audio = preload("res://scripts/world/ServiceAudio.gd").new()
	service_audio.shell = self
	world.add_child(service_audio)
	feedback_audio = preload("res://scripts/world/FeedbackAudio.gd").new()
	feedback_audio.shell = self
	service_audio.add_child(feedback_audio)
	ui.display_settings.apply_world(world)
	ui.preferences_changed.connect(apply_ui_preferences)
	ui.settings_closed.connect(func():
		if settings_from_pause: settings_from_pause=false; pause_menu())
	ui.world_requested.connect(enter_world)
	ui.play_mode_requested.connect(request_play_mode)
	world.player.interaction_requested.connect(interact)
	world.player.focus_changed.connect(func(target):
		if is_instance_valid(prompt): prompt.text = interaction_hint(target)
		if is_instance_valid(reticle): reticle.set_focus(is_instance_valid(target))
		if is_instance_valid(context_plate): context_plate.visible = prompt.text!="")
	chrome = Control.new()
	layer.add_child(chrome)
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	chrome.size = Vector2(1600,900)
	diagnostics=preload("res://scripts/world/RuntimeDiagnostics.gd").new()
	chrome.add_child(diagnostics)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.theme = ui.theme
	reticle = preload("res://scripts/world/Reticle.gd").new()
	hud.add_child(reticle)
	var status_plate = hud_plate(Vector2(22,20),Vector2(535,158),Color("e9a18b"))
	status_plate.name = "StatusPlate"
	var brand = ui.label("SPŠSOL ACADEMY  /  ANGLIČTINA",11,ui.CYAN)
	hud.add_child(brand)
	brand.position = Vector2(40,32)
	brand.size = Vector2(490,18)
	context_plate = hud_plate(Vector2(530,753),Vector2(540,78),Color("4bb9b0"))
	context_plate.visible = false
	instruction_plate = hud_plate(Vector2(1055,20),Vector2(522,282),Color("9a8157"))
	instruction_plate.visible = false
	controls_plate=hud_plate(Vector2(22,850),Vector2(1556,35),Color("253f50"))
	prompt = ui.label("",18)
	hud.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	prompt.position = Vector2(550,766)
	prompt.size = Vector2(500,64)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_label = ui.label("",14)
	hud.add_child(controls_label)
	controls_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	controls_label.position = Vector2(38,856)
	controls_label.size = Vector2(1520,28)
	status_label = ui.label("",16,ui.CYAN)
	hud.add_child(status_label)
	status_label.position = Vector2(40,57)
	status_label.size = Vector2(495,115)
	instruction = ui.label("",18)
	hud.add_child(instruction)
	instruction.position = Vector2(1070,24)
	instruction.size = Vector2(500,250)
	direction = ui.label("",20,ui.ORANGE)
	hud.add_child(direction)
	direction.position = Vector2(520,730)
	direction.size = Vector2(560,80)
	direction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app_bar = HBoxContainer.new()
	chrome.add_child(app_bar)
	app_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	app_bar.offset_top = -50
	app_bar.offset_right = -25
	app_bar.alignment = BoxContainer.ALIGNMENT_END
	app_bar.theme = ui.theme
	app_bar.add_child(ui.button("← Zpět do 3D učebny  [Esc]",close_app))
	overlay = Control.new()
	chrome.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.theme = ui.theme
	room_notice = ui.label("",15)
	chrome.add_child(room_notice)
	room_notice.position = Vector2(22,778)
	room_notice.size = Vector2(480,60)
	room_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	room_notice.add_theme_stylebox_override("normal",ui.box(Color(0.02,0.05,0.08,0.95),ui.CYAN,8))
	room_notice.hide()
	# The classroom is the whole world of this edition and it is sealed on all
	# sides: conversations are always available.
	ui.game.english_probe = func(): return true
	ui.game.room_changed.connect(on_room_changed)
	set_mode("menu")
	ui.game.reconcile_room()
	if OS.has_feature("android") or "--vr" in OS.get_cmdline_user_args(): call_deferred("start_vr")
	if "--export-smoke" in OS.get_cmdline_user_args(): call_deferred("export_smoke")
	TestWorld.start_ai_audit(self)
	TestWorld.start_content_audit(self)

func hud_plate(at: Vector2, dimensions: Vector2, border: Color) -> Panel:
	var plate = Panel.new()
	plate.position = at
	plate.size = dimensions
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style=ui.box(Color(0.039,0.063,0.086,0.92),Color(border.r,border.g,border.b,0.5),12)
	style.border_width_left=4
	style.border_color=border
	style.shadow_color=Color(0,0,0,0.35); style.shadow_size=8; style.shadow_offset=Vector2(0,3)
	plate.add_theme_stylebox_override("panel",style)
	hud.add_child(plate)
	return plate

func ui_background() -> Color:
	return preload("res://scripts/ui/AcademyTheme.gd").BACKGROUND

func apply_ui_preferences():
	ui.display_settings.apply_world(world)
	if vr_active: apply_vr_quality()
	hud.theme=ui.theme
	overlay.theme=ui.theme
	app_bar.theme=ui.theme
	for node in chrome.find_children("*","Label",true,false):
		if node.has_meta("base_font_size"): node.add_theme_font_size_override("font_size",roundi(node.get_meta("base_font_size")*ui.display_settings.text_scale))

func _process(delta):
	preload("res://scripts/progression/SaveManager.gd").poll_background()
	keep_inside()
	ui.game.reconcile_room()
	notice_time = maxf(0.0,notice_time-delta)
	room_notice.visible = notice_time>0.0 and mode=="world"
	chrome.scale = Vector2.ONE if vr_active else get_viewport().get_visible_rect().size/Vector2(1600,900)
	if vr_active: ui.scale=Vector2.ONE
	if mode == "app" and ui.page == "menu": set_mode("menu")
	update_time += delta
	save_time += delta
	if update_time > 0.25:
		update_time = 0.0
		world.sync_state()
		world.conversation_room.sync()
		var keys=ui.display_settings.bindings
		if vr_active: controls_label.text="B/Y: pauza a ovládání · A/X: panel rozhovoru"
		else: controls_label.text="%s/%s/%s/%s pohyb · myš pohled · %s interakce · %s rychle · %s panel rozhovoru · Esc pauza%s" % [OS.get_keycode_string(keys.walk_forward),OS.get_keycode_string(keys.walk_left),OS.get_keycode_string(keys.walk_back),OS.get_keycode_string(keys.walk_right),OS.get_keycode_string(keys.interact),OS.get_keycode_string(keys.walk_fast),OS.get_keycode_string(keys.task_list)," · F1 ovládání" if not KEY_F1 in keys.values() else ""]
		controls_label.size.x=630 if vr_active else 1520
		controls_plate.size.x=controls_label.size.x+32
		prompt.text=interaction_hint(world.player.target)
		context_plate.visible=prompt.text!=""
		prompt.size.y=0; prompt.size.y=prompt.get_minimum_size().y
		prompt.position.y=minf(766,819-prompt.size.y)
		context_plate.position.y=prompt.position.y-12; context_plate.size.y=prompt.size.y+24
		var talk=ui.game.conversation
		status_label.text="04 / KONVERZACE V ANGLIČTINĚ\nHotel · letiště · restaurace"
		if talk.active(): status_label.text+="\n"+talk.definition().title+" · "+talk.position_text()+(" · [%s] panel" % OS.get_keycode_string(keys.task_list) if not vr_active else "")
		else: status_label.text+="\nVyber prostředí na tabuli v předsíni."
		if ui.game.unsaved: status_label.text += "\nZMĚNY NEJSOU ULOŽENÉ — Esc → Zkusit uložit znovu"
		update_guidance()
		instruction_plate.visible = instruction.text!=""
		instruction.size.y=0
		instruction.size.y=instruction.get_minimum_size().y
		instruction_plate.size.y=instruction.size.y+20
		status_label.size.y=0
		status_label.size.y=status_label.get_minimum_size().y
		hud.get_node("StatusPlate").size.y=status_label.size.y+52
	if save_time>8.0:
		save_time = 0.0
		ui.game.flush_work()

# The walls are closed on every side; this is only a safety net (a physics
# glitch, an old pose) that returns the player to the room entrance.
func keep_inside():
	if not is_instance_valid(world) or not is_instance_valid(world.player): return
	if world.conversation_room.contains_player(): return
	place_at_entrance()

func place_at_entrance():
	world.player.position=world.conversation_room.entrance_position()
	world.player.velocity=Vector3.ZERO
	world.player.rotation.y=world.conversation_room.FACING_WEST
	world.player.camera.rotation.x=0

func interaction_hint(object) -> String:
	if not is_instance_valid(object) or not "kind" in object or object.kind!="conversation": return ""
	var use="Trigger" if vr_active else OS.get_keycode_string(ui.display_settings.bindings.interact)
	var card_action: String=str(object.console)
	var what={"continue":"Pokračovat","retry":"Zkusit znovu","listen":"Poslechnout repliku","slow":"Poslechnout pomaleji","translate":"Překlad / nápověda","open":"Přepnout vlastní slova / tři možnosti","more":"Více možností","write":"Napsat vlastní odpověď","anteroom":"Zpět do předsíně","intro":"Začít rozhovor","noop":""}.get(card_action,"Vybrat tuto odpověď" if card_action.begins_with("opt:") else "Vybrat prostředí")
	return "" if what=="" else "%s · %s" % [use,what]

func controls_help_text() -> String:
	if vr_active:
		var hint: String = xr_rig.controls_hint() if is_instance_valid(xr_rig) else "Levý joystick: chůze · klik: teleport\nPravý joystick: otáčení · B/Y: pauza"
		return hint.replace(" · B/Y: pauza","")+" / posuv v panelu\nPaprsek + trigger: výběr karty nebo tabule\nB/Y: pauza / zpět\nA/X: panel rozhovoru / přemístění panelu"
	var keys=ui.display_settings.bindings
	return "%s/%s/%s/%s: chůze · myš: pohled\n%s: výběr karty nebo tabule · %s: panel rozhovoru\n1–3: odpověď · Enter: pokračovat · V (držet): mluvit s AI\n%s: rychlá chůze · Esc: pauza / zpět" % [OS.get_keycode_string(keys.walk_forward),OS.get_keycode_string(keys.walk_left),OS.get_keycode_string(keys.walk_back),OS.get_keycode_string(keys.walk_right),OS.get_keycode_string(keys.interact),OS.get_keycode_string(keys.task_list),OS.get_keycode_string(keys.walk_fast)]

func set_mode(value: String):
	var pause_changed: bool = (mode == "pause") != (value == "pause")
	if value in ["pause","menu","app"]:
		if is_instance_valid(speech): speech.stop_speech()
		if is_instance_valid(world): world.conversation_room.ai_suspend()
		if is_instance_valid(feedback_audio):
			if value=="app": feedback_audio.cancel_line()
			else: feedback_audio.silence()
	if value in ["menu","world"]: materials_return_page = ""
	mode = value
	update_time = 1.0
	backing.visible = value in ["menu","app"]
	# VR panel background is transparent: every work screen gets the opaque
	# backing; only the compact pause card floats without it.
	if vr_active: backing.visible = value not in ["pause","world"]
	ui.visible = value in ["menu","app"]
	if ui.visible and ui.stale: ui.draw_ui()
	hud.visible = value == "world"
	app_bar.visible = value == "app"
	if app_bar.visible:
		var destination := "3D učebny"
		if is_materials_app() or ui.page=="Ovládání": destination = "pauzy" if not materials_return_page.is_empty() else "hlavního menu"
		app_bar.get_child(0).text = "← Zpět do %s  [Esc]" % destination
	overlay.visible = value in ["pause","english"]
	if is_instance_valid(conversation_screen): conversation_screen.visible=value=="english"
	if vr_active and pause_changed: world.conversation_room.refresh(true)
	world.player.set_enabled(value == "world")
	if vr_active: xr_rig.mode_changed()

# The only destination: room 04. A running conversation keeps its place in the
# set; otherwise the player starts at the entrance to the anteroom.
func enter_world(_destination: String = ROOM):
	if not ui.game.conversation.active() or not world.conversation_room.contains_player():
		if world.conversation_room.active_env!="" and not ui.game.conversation.active(): world.conversation_room.cancel()
		place_at_entrance()
	ui.game.reconcile_room()
	world.sync_state()
	set_mode("world")
	if not entered_once:
		entered_once = true
		room_notice.text = "04 / Konverzace v angličtině · vyber prostředí na tabuli v předsíni."
		notice_time = 5.0
		room_notice.show()

func return_to_world():
	if mode=="english" and is_instance_valid(conversation_screen):
		conversation_screen.remember_selection()
		if world.conversation_room.layout_pending and conversation_screen.page in ["select","summary","ai_notice"]:
			world.conversation_room.cancel()
	set_mode("world")
	world.sync_state()

# Kept for callers of the full game (VR teleport, audits): this edition stores
# no pose, the room always opens at its entrance.
func store_pose():
	pass

# A failed write keeps the player in the pause, which then shows the error
# and „Zkusit uložit znovu“; the main menu opens only after a real save.
func save_and_menu() -> bool:
	if ui.game.save()!=OK:
		pause_menu()
		return false
	ui.page = "menu"
	ui.draw_ui()
	set_mode("menu")
	return true

func open_app(page: String, _host: String = ""):
	if page=="Nastavení":
		ui.open_settings()
		set_mode("app")
		return
	ui.page = page
	ui.notice = ""
	ui.draw_ui()
	set_mode("app")

func open_pause_materials():
	materials_return_page = "pause"
	settings_from_pause = false
	ui.open_materials()
	set_mode("app")

func is_materials_app() -> bool:
	return ui.page=="Materiály" or (ui.page=="Nastavení" and not settings_from_pause and ui.settings_return=="Materiály")

func close_app():
	if is_materials_app():
		if ui.page=="Nastavení": ui.close_settings()
		if not materials_return_page.is_empty():
			materials_return_page = ""
			ui.page = "menu"
			pause_menu()
			return
		ui.draw_menu()
		set_mode("menu")
		return
	if ui.page=="Ovládání":
		ui.draw_menu()
		set_mode("menu")
		return
	return_to_world()

func panel(title: String, subtitle: String = "", ambient: bool = false) -> VBoxContainer:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	var shade: ColorRect
	if ambient or vr_active:
		# Same animated backdrop and strength as the UIController pages (opaque);
		# the transparent VR panel needs an opaque backdrop.
		shade = preload("res://scripts/ui/AmbientBackdrop.gd").new(0.55)
	else:
		shade = ColorRect.new()
		# PC: translucent shade over the 3D world.
		shade.color = Color(0.015,0.025,0.045,0.88)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,100)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,65)
	var scroll_content = ui.scroll(margin)
	scroll_content.get_parent().follow_focus=true
	var padding=MarginContainer.new(); padding.add_theme_constant_override("margin_bottom",16); scroll_content.add_child(padding)
	var v=ui.vbox(padding,16)
	v.add_child(ui.label(title,32,ui.CYAN))
	if subtitle != "": v.add_child(ui.label(subtitle,17))
	return v

func interact(object):
	if not is_instance_valid(object) or not "kind" in object or object.kind!="conversation": return
	ui.game.reconcile_room()
	if ui.game.game_mode.is_english(): world.conversation_room.interact(str(object.console),int(object.get_meta("token",-1)))

# 2D screens of 04: "select" (environment, conversation, mode), "dock"
# (PC conversation panel), "write" (own answer, VR), "summary", "more" (VR), "results".
func open_conversation(page: String = "select", env: String = ""):
	if not ui.game.game_mode.is_english(): return
	if page=="select" and mode=="english" and is_instance_valid(conversation_screen) and conversation_screen.page=="select":
		if not env.is_empty(): conversation_screen.env=env
		conversation_screen.draw()
		# A board pressed again: ask the AI server again like a new selection (at most
		# every 20 s), so the edition AI also takes a changed teacher folder.
		conversation_screen.probe_ai()
		return
	for child in overlay.get_children(): overlay.remove_child(child); child.queue_free()
	conversation_screen=load("res://scripts/english/conversation/ConversationScreen.gd").new()
	conversation_screen.shell=self
	conversation_screen.page=page
	if env!="": conversation_screen.env=env
	elif world.conversation_room.active_env!="": conversation_screen.env=world.conversation_room.active_env
	var talk=ui.game.conversation
	if not talk.session.is_empty():
		var item: Dictionary=talk.definition()
		if env=="" or env==item.environment:
			conversation_screen.env=item.environment
			conversation_screen.conversation_id=item.id; conversation_screen.mode=talk.study_mode()
			conversation_screen.ai_selected=talk.session.mode=="ai"
	conversation_screen.open_answers=bool(talk.setting("open_default"))
	set_mode("english")
	overlay.add_child(conversation_screen)
	if vr_active: xr_rig.monitor.place_in_front(xr_rig.head)

# Starts a conversation from the selection (anteroom board, menu or pause):
# fade, the chosen environment, the PC dock.
func start_conversation(id: String, study_mode: String, open_answers: bool) -> bool:
	if not world.conversation_room.contains_player(): place_at_entrance()
	ui.game.reconcile_room()
	return world.conversation_room.begin(id,study_mode,open_answers,false,func():
		if vr_active: return_to_world()
		else: open_conversation("dock"))

# The room changed the conversation state (VR card, PC key): redraw the dock.
func conversation_changed():
	if mode=="english" and is_instance_valid(conversation_screen):
		if conversation_screen.page in ["dock","write","ai_full"]: conversation_screen.draw()

func pause_menu():
	pause_page="main"; utility_to_settings=false
	preload("res://scripts/ui/PausePresentation.gd").draw(self)

func show_controls_help(from_settings: bool = true):
	pause_page="help"; utility_to_settings=from_settings
	preload("res://scripts/ui/PausePresentation.gd").draw(self,pause_page)

func return_from_utility():
	if utility_to_settings:
		utility_to_settings=false; pause_page="main"; open_app("Nastavení")
	else: pause_menu()

func open_current_task():
	var talk = ui.game.conversation
	if talk.session.get("completed",false): open_conversation("summary")
	elif talk.ai_active() and vr_active: open_conversation("ai_full")
	else: open_conversation(("more" if vr_active else "dock") if talk.active() else "select")

func request_play_mode(value: String):
	if value == "desktop" and vr_active and not OS.has_feature("android"):
		xr_rig.deactivate()
		vr_active=false
		ui.display_settings.apply_preferences()
		ui.display_settings.apply_world(world)
		return
	if value != "vr": return
	if vr_active: enter_world(); return
	var interface = XRServer.find_interface("OpenXR")
	if interface != null and interface.is_initialized(): start_vr(); return
	if "--vr" in OS.get_cmdline_user_args(): show_vr_error(); return
	# OpenXR graphics integration must be created at engine startup.
	if ui.game.save()!=OK: ui.show_message("Nelze přepnout režim",ui.game.save_message); return
	var arguments=PackedStringArray(["--xr-mode","on","--rendering-method","gl_compatibility"])
	if OS.has_feature("editor"): arguments.append_array(["--path",ProjectSettings.globalize_path("res://")])
	arguments.append("--")
	arguments.append("--vr")
	if "--test-world" in OS.get_cmdline_user_args(): arguments.append("--test-world")
	if OS.create_instance(arguments)<=0: show_vr_error(); return
	get_tree().quit()

func start_vr():
	var interface=XRServer.find_interface("OpenXR")
	if interface == null or not interface.is_initialized(): show_vr_error(); return
	if not is_instance_valid(xr_rig):
		xr_rig=preload("res://scenes/xr/XRPlayer.tscn").instantiate()
		xr_rig.shell=self
		world.player.add_child(xr_rig)
	vr_active=true
	xr_rig.activate()
	apply_vr_quality()
	if OS.has_feature("android") or "--perf-log" in OS.get_cmdline_user_args():
		if world.get_node_or_null("PicoPerfLog")==null:
			var log_node=preload("res://scripts/xr/PerfLog.gd").new()
			log_node.shell=self
			world.add_child(log_node)
		# Developer-only A/B rendering benchmark, enabled by a pushed file.
		if preload("res://scripts/xr/PicoBench.gd").requested() and world.get_node_or_null("PicoBench")==null:
			var bench=preload("res://scripts/xr/PicoBench.gd").new()
			bench.shell=self
			world.add_child(bench)
	# The main menu is the first screen in VR too; the player enters the room
	# from it ("Vstoupit do učebny").
	place_at_entrance()
	ui.draw_menu()
	set_mode("menu")
	print("VR initialized; tracking and device performance require hardware validation.")

func show_vr_error():
	ui.draw_menu()
	set_mode("menu")
	ui.show_message("VR headset není dostupný","OpenXR se nepodařilo inicializovat. Připoj PICO 4 přes kompatibilní PC VR připojení, zapni OpenXR runtime a spusť hru znovu. Můžeš pokračovat v klasickém 3D. Na PICO používej standalone APK.")

func apply_vr_quality():
	world.get_viewport().msaa_3d=Viewport.MSAA_2X
	for env in world.find_children("*","WorldEnvironment",true,false):
		env.environment.ssao_enabled=false
		env.environment.ssil_enabled=false
		env.environment.ssr_enabled=false
	for light in world.find_children("*","Light3D",true,false): light.shadow_enabled=false
	# Standalone PICO: occlusion, detail distances, no glow/dust (rendering only).
	if preload("res://scripts/xr/PicoPerformance.gd").wanted():
		if pico_profile==null: pico_profile=preload("res://scripts/xr/PicoPerformance.gd").new()
		pico_profile.apply(world,world.get_viewport())

func vr_option(v: VBoxContainer, caption: String, items: Array, values: Array, current, changed: Callable) -> OptionButton:
	return VRPanel.vr_option(self, v, caption, items, values, current, changed)

func show_vr_settings():
	VRPanel.show_vr_settings(self)

# Komfort VR sliders that move the panel or the player apply the effect when
# the trigger is released. Applying it on every step moved the slider away
# from the ray (and reset the press), so dragging jumped or stopped.
func apply_after_drag(slider: HSlider, apply: Callable):
	slider.drag_started.connect(func(): slider.set_meta("dragging",true))
	slider.drag_ended.connect(func(_changed):
		slider.set_meta("dragging",false)
		apply.call())

# A click on the track or a key press applies at the end of the frame, unless
# that same press started a drag (then drag_ended applies it).
func apply_unless_dragging(slider: HSlider, apply: Callable):
	(func():
		if is_instance_valid(slider) and not slider.get_meta("dragging",false): apply.call()).call_deferred()

func show_progress_transfer(from_settings: bool = false):
	ShellPanels.show_progress_transfer(self, from_settings)

func export_smoke():
	await Smoke.export_smoke(self)

func _input(event):
	if not vr_active and is_instance_valid(world) and is_instance_valid(ui) and ui.game.conversation.ai_active():
		var talk = ui.game.conversation
		var room = world.conversation_room
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			if room.ai_release("mouse"): get_viewport().set_input_as_handled(); return
		if event is InputEventKey:
			var in_talk: bool = mode=="world" or (mode=="english" and is_instance_valid(conversation_screen) and conversation_screen.page=="dock")
			if event.keycode==KEY_V and not event.echo:
				var accepted: bool = room.ai_release("key") if not event.pressed else (in_talk and room.ai_press("key"))
				if accepted: get_viewport().set_input_as_handled(); return
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.pressed and not event.echo and in_talk and talk.session.phase=="ai_review" and talk.ai_run.message!="private_data":
				room.interact("ai:send")
				get_viewport().set_input_as_handled()
				return
	if not event is InputEventKey or event.keycode!=KEY_ESCAPE or not event.pressed or event.echo: return
	for child in ui.get_children():
		if child is Window and child.visible: return
	_unhandled_key_input(event)

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	if event.keycode==KEY_F1 and mode=="world" and not KEY_F1 in ui.display_settings.bindings.values():
		show_controls_help(false); get_viewport().set_input_as_handled(); return
	if event.keycode == KEY_ESCAPE:
		if mode == "world": pause_menu()
		elif mode=="pause" and pause_page!="main": return_from_utility()
		elif mode=="pause": return_to_world()
		elif mode == "app" and ui.page=="Nastavení": ui.close_settings()
		elif mode == "app": close_app()
		elif mode != "menu": return_to_world()
		get_viewport().set_input_as_handled()
	elif mode=="world" and ui.game.conversation.active():
		var index: int=int(event.keycode)-KEY_1
		if index>=0 and index<3 and world.conversation_room.choose_index(index): get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER] and world.conversation_room.interact("continue"): get_viewport().set_input_as_handled()
		elif event.is_action_pressed("task_list"): open_current_task(); get_viewport().set_input_as_handled()
	elif event.is_action_pressed("task_list") and mode=="world":
		open_current_task()
		get_viewport().set_input_as_handled()

func update_guidance():
	instruction.text = ""
	direction.text = ""
	var talk=ui.game.conversation
	if talk.active() and not vr_active:
		instruction.text = "KARTA CESTOVATELE\n"+talk.card_text()
		if talk.ai_active():
			instruction.text += "\n"+talk.ai_checklist()+"\n%s: panel rozhovoru" % OS.get_keycode_string(ui.display_settings.bindings.task_list)
		else: instruction.text += "\n1–3: odpověď · Enter: pokračovat · %s: panel" % OS.get_keycode_string(ui.display_settings.bindings.task_list)

func on_room_changed(_entered: bool):
	if leaving_scene or not ui.is_inside_tree(): return
	# Only the first reconcile after start enters 04 (the room is sealed);
	# the menu and the pages show nothing that depends on it.
	update_guidance()
	world.sync_state()

func _exit_tree():
	# A background save must finish (and its worker task be waited for) while
	# scripts are still alive; otherwise quitting crashes the engine.
	preload("res://scripts/progression/SaveManager.gd").wait_for_background()
	leaving_scene = true
	if is_instance_valid(ui): ui.game.english_probe = Callable()
