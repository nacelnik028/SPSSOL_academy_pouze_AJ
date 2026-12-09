extends SceneTree

# Real lesson flow against the isolated Uvicorn fixture from test_school_ai.py.
const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const PIN := "098761"
var fixture: Dictionary
var authority := X509Certificate.new()
var shell
var screen
var room
var model
var client
var rig
var trackers: Array = []
var failed := 0
var checks := 0

func _init():
	var folder := OS.get_environment("ACADEMY_SCHOOL_FIXTURE_DIR")
	if folder.is_empty():
		push_error("Spusť test přes tools/test_school_ai.py")
		quit(1)
		return
	fixture = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("classes.json")))
	if authority.load(folder.path_join("ca.pem")) != OK:
		push_error("Chybí certifikát izolovaného testu")
		quit(1)
		return
	Saves.path_override = folder.path_join("save.json")
	Display.path_override = folder.path_join("display.cfg")
	Comfort.path_override = folder.path_join("comfort.cfg")
	var display := Display.new()
	display.introduction_seen = true
	display.save_settings()
	Comfort.new().save_settings()
	call_deferred("run")

func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(description)

func frames(count := 5):
	for i in count: await process_frame

func press(title: String):
	var button: Button
	for candidate in screen.buttons:
		if candidate is Button and candidate.text == title:
			button = candidate
			break
	check(button != null,"Najdi tlačítko "+title)
	if button == null: return
	var scroll = button.get_parent()
	while scroll is Control and not scroll is ScrollContainer: scroll = scroll.get_parent()
	if scroll is ScrollContainer: scroll.ensure_control_visible(button)
	await frames()
	var monitor = rig.monitor
	var uv := button.get_global_rect().get_center() / Vector2(monitor.viewport.size) - Vector2(0.5,0.5)
	var at := Vector3(uv.x*monitor.dimensions.x,-uv.y*monitor.dimensions.y,0)
	var aim := Transform3D(monitor.global_basis,monitor.to_global(at)+monitor.global_basis.z*0.8)
	trackers[1].set_pose("aim",rig.global_transform.affine_inverse()*aim,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await frames()
	rig.pressed(rig.left,"trigger_click")
	rig.released(rig.left,"trigger_click")
	await frames()

func setup_xr():
	rig = load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell = shell
	shell.xr_rig = rig
	shell.world.player.add_child(rig)
	rig.head.position.y = 1.62
	shell.vr_active = true
	rig.activate(false)
	var head := XRPositionalTracker.new()
	head.name = "head"
	head.type = XRServer.TRACKER_HEAD
	head.set_pose("default",Transform3D(Basis(),Vector3.UP*1.62),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head)
	trackers.append(head)
	for name in ["left_hand","right_hand"]:
		var hand := XRControllerTracker.new()
		hand.name = name
		hand.type = XRServer.TRACKER_CONTROLLER
		hand.set_input("primary",Vector2.ZERO)
		var rest := Transform3D(Basis(Vector3.RIGHT,-1.4),Vector3(0.2,1.0,-0.1))
		for pose in ["aim","grip"]: hand.set_pose(pose,rest,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		XRServer.add_tracker(hand)
		trackers.append(hand)

func has_label(value: String) -> bool:
	return screen.find_children("*","Label",true,false).any(func(label): return value in label.text)

func wait() -> bool:
	var until := Time.get_ticks_msec()+10_000
	while Time.get_ticks_msec()<until:
		var current = shell.conversation_screen
		var saving: bool = is_instance_valid(current) and current.page=="ai_teacher" and has_label("Ověřuji…")
		if not saving and model.session.get("phase","") not in ["ai_wait","ai_finishing"]: break
		await process_frame
	await frames()
	return Time.get_ticks_msec()<until

func configure(url: String, class_code: String, teacher_token := ""):
	var fields: Array = screen.buttons.filter(func(button): return button is LineEdit)
	var initial: bool = client.settings.pin_hash.is_empty()
	if initial: fields.pop_front().text = PIN
	var active: CheckButton = screen.buttons.filter(func(button): return button is CheckButton)[0]
	active.button_pressed = true
	fields[0].text = url
	fields[1].text = class_code
	fields[2].text = teacher_token
	await press("Ověřit spojení")
	var connected := await wait() and has_label("Server i kód třídy odpovídají.")
	check(connected,"Ověření adresy, obsahu a kódu · "+screen.find_children("*","Label",true,false)[-1].text)
	await press("Uložit")
	check(await wait() and has_label("Uloženo."),"Pověřený učitel uložil nastavení")
	check(client.settings.server==url and client.settings.class_code==class_code and client.usable(),"Aktivní je jediná adresa a jediný kód")

func teacher_panel():
	screen = shell.conversation_screen
	await press("Nastavení učitele")
	if not client.settings.pin_hash.is_empty():
		screen.buttons.filter(func(button): return button is LineEdit)[0].text = PIN
		await press("Odemknout")
		check(screen.teacher_access,"PIN odemyká nastavení v další hodině")

func start_lesson(environment: String):
	var board = room.boards[environment]
	shell.interact(board)
	await frames()
	screen = shell.conversation_screen
	await press("Volný rozhovor s AI")
	await press("▶  Začít rozhovor")
	if is_instance_valid(screen) and screen.page=="ai_notice": await press("Rozumím, začít")
	await frames()
	check(model.ai_active() and model.definition().environment==environment,"Začátek AI rozhovoru · "+environment)
	return model.ai_active()

func run():
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	setup_xr()
	await frames()
	shell.enter_world("Konverzace v angličtině")
	await frames()
	room = shell.world.conversation_room
	room.ai_test_runtime = true
	model = room.manager()
	model.set_setting("autoplay",false)
	shell.interact(room.boards.hotel)
	await frames()
	client = room.ai_service().client
	# Use the test CA for this client's requests. The hostname check remains
	# active and the Windows certificate store stays untouched.
	node_added.connect(func(node):
		if node is HTTPRequest and node.get_parent()==client:
			node.set_tls_options(TLSOptions.client(authority)))
	var url: String = fixture.first
	var second_server: String = fixture.second
	var first_class: Dictionary = fixture.classes[0]
	var second_class: Dictionary = fixture.classes[1]
	var remote_class: Dictionary = fixture.classes[2]
	await teacher_panel()
	await configure(url,first_class.code,first_class.teacher)
	var saved := FileAccess.get_file_as_string(client.settings.path)
	check(not PIN in saved and not str(first_class.teacher) in saved,"PIN ani token učitele nejsou uloženy jako prostý text")
	await press("Zpět k výběru")
	if await start_lesson("hotel"):
		var line: String = model.fill(model.correct_option(model.current_turn()).text)
		room.ai_service().got_text(line)
		check(model.session.phase=="ai_review" and model.ai_run.transcript==line,"Žák potvrdí simulovaný přepis")
		room.interact("ai:send")
		check(await wait() and model.ai_run.rows.size()==1,"Text z herního klienta prošel přes /v1/turn")
		room.interact("ai:finish")
		check(await wait() and model.summary().saved and model.progress.ai_attempts.size()==1,"Souhrn a uložení první hodiny")
	room.back_to_anteroom(true)
	shell.interact(room.boards.airport)
	await frames()
	await teacher_panel()
	await configure(url,second_class.code)
	await press("Zpět k výběru")
	if await start_lesson("airport"):
		var line: String = model.fill(model.correct_option(model.current_turn()).text)
		check(await model.answer_ai_async(line,model.revision,client),"Odpověď druhé třídy na stejném serveru")
		client.settings.server = fixture.offline
		check(not await model.answer_ai_async("Could you help me?",model.revision,client),"Výpadek po prvním tahu")
		check(model.ai_fallback(model.revision) and model.session.turn==1 and model.choices().size()==3,"Výpadek naváže na druhý scénářový tah")
		while model.active():
			model.act(model.correct_option(model.current_turn()).id,model.revision)
			model.continue_turn(model.revision)
		check(model.summary().fallback and model.summary().total==model.turn_count(),"Scénářový rozhovor lze po výpadku dokončit")
		client.settings.server = url
	room.back_to_anteroom(true)
	shell.interact(room.boards.restaurant)
	await frames()
	await teacher_panel()
	await configure(second_server,remote_class.code)
	await press("Zpět k výběru")
	if await start_lesson("restaurant"):
		var line: String = model.fill(model.correct_option(model.current_turn()).text)
		check(await model.answer_ai_async(line,model.revision,client),"Odpověď po změně adresy i kódu")
	var restarted = client.Settings.new()
	restarted.path = client.settings.path
	restarted.read()
	check(restarted.server==second_server and restarted.class_code==remote_class.code and restarted.check_pin(PIN),"Po načtení platí poslední uložená konfigurace")
	shell.queue_free()
	await frames()
	for tracker in trackers: XRServer.remove_tracker(tracker)
	print("AI SCHOOL: %d checks, %d failures" % [checks, failed])
	quit(1 if failed else 0)
