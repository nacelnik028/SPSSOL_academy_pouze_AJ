extends "res://tests/conversation_captures.gd"

# Hold the real local HTTP response between a mouse down and mouse up.
# --observe records the baseline without requiring the repaired behavior.
var trace := {}
var observe := false

func run():
	var stage := "menu-po"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage="): stage = arg.substr(8)
	observe = "--observe" in OS.get_cmdline_user_args()
	directory = "res://docs/ui-review/menu-sceny/"+stage+"/"
	DirAccess.make_dir_recursive_absolute(directory)
	var settings = Display.new()
	settings.vsync = false
	settings.fps_limit = 70
	settings.introduction_seen = true
	settings.save_settings()
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames(12)
	shell.ui.apply_display_settings(Vector2i(1280,720),false)
	await frames(12)
	shell.ui.world_requested.emit("Konverzace v angličtině")
	await frames(8)
	var room = shell.world.conversation_room
	room.ai_test_runtime = true
	var relay = room.ai_service().client
	var fixture = preload("res://tests/AiHttpFixture.gd").new()
	root.add_child(fixture)
	relay.allow_loopback = true
	relay.settings.enabled = true
	relay.settings.agreed = true
	relay.settings.class_code = "fixture"
	relay.settings.server = fixture.start(shell.ui.game.conversation.catalog)
	for env in ENVIRONMENTS:
		relay.reset()
		fixture.hold_health = true
		fixture.health_available = true
		var count: int = fixture.requests.size()
		shell.interact(room.boards[env])
		await frames(16)
		var screen = shell.conversation_screen
		var area: ScrollContainer = screen.selection_scroll
		check(fixture.requests.size()==count+1,"Místní server opravdu drží požadavek "+env)
		var items: Array = shell.ui.game.conversation.conversations(env)
		var item: Dictionary = items.back()
		var button: Button = screen.buttons.filter(func(b): return b.get_meta("selection_key","")=="scenario:"+item.id)[0]
		area.ensure_control_visible(button)
		button.grab_focus()
		await frames(4)
		var y: int = area.scroll_vertical
		var point: Vector2 = button.get_global_rect().get_center()
		check(y>0 and area.get_global_rect().has_point(point),"Posunutý scénář je zasažitelný "+env)
		click(point,true)
		await capture(env+"-00-pressed")
		fixture.hold_health = false
		var samples := []
		for i in range(1,10):
			await capture("%s-%02d" % [env,i])
			var drawn: Array = screen.buttons.filter(func(b): return b.is_visible_in_tree() and b.get_global_rect().size.x>30.0)
			samples.append({"available":relay.usable(),"same_container":area==screen.selection_scroll,
				"offset":screen.selection_scroll.scroll_vertical,"laid_out_buttons":drawn.size()})
		click(point,false)
		await frames(6)
		var focus: Control = root.gui_get_focus_owner()
		trace[env] = {"before":y,"selected":screen.conversation_id,"target":item.id,"frames":samples,
			"focus":focus.get_meta("selection_key","") if is_instance_valid(focus) else ""}
		if not observe:
			check(relay.usable(),"Přišla odpověď od AI "+env)
			check(samples.all(func(sample): return sample.same_container and sample.offset==y and sample.laid_out_buttons>0),"Snímky bez ztráty rozložení a posuvu "+env)
			check(screen.conversation_id==item.id and focus==button,"Stisk i fokus přežily odpověď serveru "+env)
			await start_and_return(room,screen,item.id,env,relay,fixture)
		shell.return_to_world()
		await frames(4)
	var report = FileAccess.open(directory+"summary-menu.json",FileAccess.WRITE)
	report.store_string(JSON.stringify(trace,"\t"))
	report.close()
	print("CONVERSATION MENU: %d checks, %d failures, %d frames" % [checks,failures,summary.captures.size()])
	shell.queue_free()
	fixture.queue_free()
	await frames(4)
	quit(1 if failures else 0)

func click(at: Vector2, down: bool):
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event,true)

func start_and_return(room, screen, id: String, env: String, relay, fixture):
	var ai: Button = screen.selection_controls.ai
	screen.selection_scroll.ensure_control_visible(ai)
	await frames(4)
	var at := ai.get_global_rect().get_center()
	click(at,true)
	await frames(2)
	click(at,false)
	await frames(4)
	check(screen.ai_selected and ai.has_focus(),"Myš vybrala volný rozhovor "+env)
	relay.checked_at = -100000
	fixture.health_available = false
	var scroll: int = screen.selection_scroll.scroll_vertical
	await screen.probe_ai()
	await frames(4)
	check(not ai.visible and not screen.ai_selected
		and screen.selection_controls.choices.has_focus()
		and screen.selection_scroll.scroll_vertical==scroll,"Výpadek zachová posuv a obnoví fokus "+env)
	screen.start_selected()
	var model = shell.ui.game.conversation
	var run_id: int = model.session.get("run",-1)
	screen.start_selected()
	check(room.layout_pending and shell.conversation_screen==screen
		and run_id>=0 and model.session.run==run_id,"Jeden výběr spouští jedno zatmění "+env)
	if env=="hotel":
		shell.return_to_world()
		await create_timer(0.42).timeout
		check(model.session.is_empty() and not room.transition_active and shell.mode=="world",
			"Zrušený přechod ponechává předsíň ovladatelnou")
		shell.interact(room.boards[env])
		await frames(8)
		screen = shell.conversation_screen
		check(screen.conversation_id==id,"Návrat obnoví scénář po zrušeném přechodu")
		screen.start_selected()
	await create_timer(0.45).timeout
	check(model.session.id==id and room.active_station==model.definition().station
		and shell.conversation_screen.page=="dock" and not room.transition_active,
		"První otázka je připravená po zatmění "+env)
	room.back_to_anteroom(false,true)
	await create_timer(0.45).timeout
	check(shell.conversation_screen.page=="select" and shell.conversation_screen.conversation_id==id,
		"Návrat obnoví scénář "+env)
