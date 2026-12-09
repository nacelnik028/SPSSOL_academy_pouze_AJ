extends SceneTree

# Graphical check of 04 / Konverzace v angličtině (needs a GPU, run without
# --headless): the anteroom boards and every environment from the student's
# mark with the LONGEST B2 turn on the answer panel, plus the PC dock overlay,
# at 1280×720, 1920×1080 and 3840×2160 (--pico-profile: Compatibility with the
# PICO profile, 1920×1080 only). Checks that every card text fits its card,
# no panel text leaves the screen and no dock button is cut off. Screenshots
# and summary-<variant>.json (label rectangles for tools/measure_sign_contrast.py)
# go to docs/ui-review/<--dir>/<--stage>/.
#   Godot_console.exe --path . --script tests/conversation_captures.gd -- --dir=2026-11-25-konverzace --stage=captures
#   … --rendering-method gl_compatibility --script tests/conversation_captures.gd -- --pico-profile …

const Display=preload("res://scripts/core/DisplaySettings.gd")
const Saves=preload("res://scripts/progression/SaveManager.gd")
const RESOLUTIONS=[Vector2i(1280,720),Vector2i(1920,1080),Vector2i(3840,2160)]
const ENVIRONMENTS=["hotel","airport","restaurant"]
const BOARDS=[Vector3(16.8,1.68,11.5),Vector3(12.2,1.7,11.5)]
var checks=0
var failures=0
var shell
var directory=""
var summary={"labels":{},"label_quads":{},"longest_b2":{},"captures":[]}

func _init():
	var tag=str(OS.get_process_id())
	preload("res://scripts/xr/VRSettings.gd").path_override="user://academy_test_conversation_captures_"+tag+"_vr.cfg"
	Saves.path_override="user://academy_test_conversation_captures_%s.json" % tag
	Display.path_override="user://academy_test_conversation_captures_%s.cfg" % tag
	Saves.save_game({},true)
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count := 6):
	for i in count: await process_frame

func capture(name_value: String):
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	image.save_png(directory+name_value+".png")
	summary.captures.append(name_value)

func hide_hud(hidden: bool):
	for layer in shell.find_children("*","CanvasLayer",true,false): layer.visible=not hidden

func look(eye: Vector3, target: Vector3):
	var p=shell.world.player
	p.position=Vector3(eye.x,0.02,eye.z); p.velocity=Vector3.ZERO; p.rotation=Vector3.ZERO; p.camera.rotation=Vector3.ZERO
	p.camera.position.y = eye.y-p.position.y
	await physics_frame
	p.enabled=false
	p.camera.look_at(target)
	await frames(10)

# The B2 turn of an environment whose longest option (variant 0) is longest.
func longest_b2(env: String) -> Dictionary:
	var talk=shell.ui.game.conversation
	var best={}
	for item in talk.conversations(env,"B2+"):
		for index in item.turns.size():
			var length: int=0
			for option in item.turns[index].options: length=maxi(length,option.text.format(item.variants[0]).length())
			if best.is_empty() or length>best.length: best={"id":item.id,"turn":index,"length":length}
	return best

func reach_turn(id: String, turn: int):
	var talk=shell.ui.game.conversation
	var room=shell.world.conversation_room
	talk.progress.intro_seen=true
	talk.progress.settings.autoplay=false
	room.begin(id,"learn",false,true)
	await frames(4)
	while talk.session.turn<turn:
		talk.act(talk.correct_option().id,talk.revision)
		talk.continue_turn(talk.revision)
	room.refresh(true)
	await frames(6)

func panel_checks(view: String):
	var camera: Camera3D=root.get_viewport().get_camera_3d()
	var size: Vector2=root.get_viewport().get_visible_rect().size
	var panel=shell.world.conversation_room.panel
	var labels := {}
	var quads := {}
	for card in panel.cards():
		if not card.visible: continue
		var box: AABB=card.label.get_aabb()
		check(box.size.y<=card.size.y-0.01 and box.size.x<=card.size.x,"%s: text se vejde na kartu „%s“ (%.3f × %.3f m)" % [view,card.label.text.left(30),box.size.x,box.size.y])
		var rect := Rect2()
		var first := true
		for i in 8:
			var at: Vector2=camera.unproject_position(card.label.global_transform*box.get_endpoint(i))
			if first: rect=Rect2(at,Vector2.ZERO); first=false
			else: rect=rect.expand(at)
		check(Rect2(Vector2.ZERO,size).encloses(rect),"%s: karta „%s“ je celá na obrazovce" % [view,card.label.text.left(30)])
		var key: String=card.label.text.get_slice("\n",0).left(60)
		labels[key]=[int(rect.position.x),int(rect.position.y),int(rect.end.x),int(rect.end.y)]
		var z: float=box.get_center().z
		var plane := []
		for corner in [Vector3(box.position.x,box.position.y,z),Vector3(box.end.x,box.position.y,z),Vector3(box.end.x,box.end.y,z),Vector3(box.position.x,box.end.y,z)]:
			var at: Vector2=camera.unproject_position(card.label.global_transform*corner)
			plane.append([roundi(at.x),roundi(at.y)])
		quads[key]=plane
	summary.labels[view]=labels
	summary.label_quads[view]=quads

func screen_rect(label: VisualInstance3D) -> Rect2:
	var camera: Camera3D=root.get_viewport().get_camera_3d()
	var box: AABB=label.get_aabb()
	var rect := Rect2()
	for i in 8:
		var at: Vector2=camera.unproject_position(label.global_transform*box.get_endpoint(i))
		rect=Rect2(at,Vector2.ZERO) if i==0 else rect.expand(at)
	return rect

# Meshes (decor, the character) between the student's eyes and the given points;
# the panel, its cards and the bubble themselves do not count.
func occluders(eye: Vector3, points: Array) -> Array:
	var room=shell.world.conversation_room
	var own: Array=[room.panel,room.bubble,room.bubble_plate]
	var found := []
	for mesh in room.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree() or own.any(func(node): return node==mesh or node.is_ancestor_of(mesh)): continue
		var box: AABB=mesh.global_transform*mesh.get_aabb()
		for point in points:
			if box.intersects_segment(eye,point): found.append(str(mesh.get_path()).get_file()); break
	return found

func dock_checks(view: String):
	var size: Vector2=root.get_viewport().get_visible_rect().size
	var screen=shell.conversation_screen
	check(is_instance_valid(screen) and screen.page=="dock","%s: překryv na PC je otevřený" % view)
	if not is_instance_valid(screen): return
	var cut := []
	for button in screen.find_children("*","Button",true,false):
		if not button.is_visible_in_tree(): continue
		var rect: Rect2=button.get_global_rect()
		if rect.size.x<20 or not Rect2(Vector2.ZERO,size).grow(1).encloses(rect): cut.append(button.text.left(30))
	check(cut.is_empty(),"%s: žádné tlačítko překryvu není oříznuté %s" % [view,str(cut)])

func run():
	var args=OS.get_cmdline_user_args()
	var review="2026-11-25-konverzace"
	var stage="captures"
	for arg in args:
		if arg.begins_with("--dir="): review=arg.substr(6)
		if arg.begins_with("--stage="): stage=arg.substr(8)
	var pico="--pico-profile" in args
	var variant=RenderingServer.get_current_rendering_method()+("-pico" if pico else "")
	directory="res://docs/ui-review/%s/%s/" % [review,stage]
	DirAccess.make_dir_recursive_absolute(directory)
	var settings=Display.new(); settings.vsync=false; settings.fps_limit=0; settings.save_settings()
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(10)
	shell.ui.game.conversation.progress.intro_seen=true
	shell.enter_world("Konverzace v angličtině"); await frames(10)
	if pico: shell.apply_vr_quality(); await frames(4)
	for particles in shell.world.find_children("*","CPUParticles3D",true,false): particles.emitting=false; particles.hide()
	var resolutions: Array=[Vector2i(1920,1080)] if pico else RESOLUTIONS
	var suffix: String=("pico" if pico else "pc")
	for env in ENVIRONMENTS: summary.longest_b2[env]=longest_b2(env)
	for resolution in resolutions:
		shell.ui.apply_display_settings(resolution,false); await frames(12)
		var res_name: String="%dp" % resolution.y
		check(Vector2i(root.get_texture().get_size())==resolution,"Vykreslovací rozlišení %s" % str(resolution))
		shell.world.conversation_room.back_to_anteroom(); await frames(10)
		if shell.mode!="world": shell.return_to_world(); await frames(3)
		hide_hud(true)
		await look(BOARDS[0],BOARDS[1])
		await capture("04-boards-%s-%s" % [res_name,suffix])
		for env in ENVIRONMENTS:
			var pick: Dictionary=summary.longest_b2[env]
			await reach_turn(pick.id,pick.turn)
			if shell.mode!="world": shell.return_to_world(); await frames(3)
			hide_hud(true)
			var room=shell.world.conversation_room
			var eye: Vector3=room.student_position()+Vector3(0,1.68,0)
			# The student reads the line in the bubble above the counter, then looks down
			# to the answer panel at chest height (one view each; on PC the overlay below
			# shows both at once).
			var bubble_box: AABB=room.bubble.get_aabb()
			var bubble_points: Array=[room.bubble.global_position]
			for corner in [Vector3(bubble_box.position.x,bubble_box.position.y,0),Vector3(bubble_box.end.x,bubble_box.position.y,0),Vector3(bubble_box.position.x,bubble_box.end.y,0),Vector3(bubble_box.end.x,bubble_box.end.y,0)]:
				bubble_points.append(room.bubble.global_transform*corner)
			var card_points: Array=room.panel.cards().filter(func(c): return c.visible).map(func(c): return c.global_position)
			check(occluders(eye,bubble_points).is_empty(),"04-%s: replika v bublině není zakrytá %s" % [env,str(occluders(eye,bubble_points))])
			check(occluders(eye,card_points).is_empty(),"04-%s: karty panelu nejsou zakryté %s" % [env,str(occluders(eye,card_points))])
			await look(eye,room.bubble.global_position+Vector3(0,-0.25,0))
			var line_view="04-%s-line-%s-%s" % [env,res_name,suffix]
			check(Rect2(Vector2.ZERO,root.get_viewport().get_visible_rect().size).encloses(screen_rect(room.bubble)) and room.bubble.text!="","%s: bublina s replikou je celá v záběru" % line_view)
			await capture(line_view)
			await look(eye,room.panel.global_position+Vector3(0,0.05,0))
			var view="04-%s-b2-%s-%s" % [env,res_name,suffix]
			panel_checks(view)
			await capture(view)
			if pico and env=="airport":
				await pico_airport_fixes(room,eye,res_name)
			if pico and env=="restaurant":
				await look(room.stage_to_world(Vector3(2.5,1.68,2.55)),room.stage_to_world(Vector3(0,1.82,-3.25)))
				await capture("04-restaurace-stena-"+res_name)
			# The same turn in the PC dock overlay (2D over the lower screen part).
			if not pico:
				hide_hud(false)
				shell.open_conversation("dock"); await frames(8)
				dock_checks("04-%s-dock-%s" % [env,res_name])
				await capture("04-%s-dock-%s-%s" % [env,res_name,suffix])
				shell.return_to_world(); await frames(3)
			room.cancel(); await frames(3)
		if "--ai" in args: await ai_captures("%s-%s" % [res_name,suffix],pico)
	if "--stations" in args: await station_captures(suffix,pico)
	summary.merge({"stage":stage,"variant":variant,"checks":checks,"failures":failures})
	var file=FileAccess.open(directory+"summary-%s.json" % variant,FileAccess.WRITE)
	file.store_string(JSON.stringify(summary,"\t"))
	file.close()
	print("CONVERSATION CAPTURES %s: %d snímků, %d checks, %d failures" % [variant,summary.captures.size(),checks,failures])
	quit(1 if failures>0 else 0)

func station_captures(tag: String, pico: bool):
	shell.ui.apply_display_settings(Vector2i(1920,1080),false)
	await frames(10)
	var room = shell.world.conversation_room
	var talk = shell.ui.game.conversation
	for item in talk.catalog.conversations:
		var follow := [0]
		for cue in item.cues:
			if cue.station!="": follow.append(item.turns.map(func(turn): return turn.id).find(cue.turn))
		for turn in follow:
			shell.return_to_world()
			hide_hud(true)
			await reach_turn(item.id,turn)
			# A move is queued on the stable turn ID. Wait for the actual fade.
			while room.transition_active: await process_frame
			var eye: Vector3 = room.student_position()+Vector3(0,1.68,0)
			var at: String = room.active_station
			var center: Vector3 = room.npc_position()+Vector3(0,1.50,0)
			await look(eye,center)
			var targets: Array = room.panel.cards().filter(func(card): return card.visible).map(func(card): return card.global_position)
			targets.append(room.bubble.global_position)
			check(occluders(eye,targets).is_empty(),"Stanoviště %s: volný výhled na kartu i repliku %s" % [at,str(occluders(eye,targets))])
			await capture("%s-student-%s" % [at,tag])
			var low_eye: Vector3 = eye-Vector3(0,0.45,0)+room.panel.global_basis.x*0.11
			await look(low_eye,room.panel.global_position+Vector3(0,0.05,0))
			panel_checks("%s-vsede-%s" % [at,tag])
			await capture("%s-vsede-%s" % [at,tag])
			var side_eye: Vector3 = eye+room.panel.global_basis.x*0.47
			await look(side_eye,room.npc_position()+Vector3(0,0.81,0))
			await capture("%s-detail-%s" % [at,tag])
		if not pico:
			shell.open_conversation("dock")
			hide_hud(false)
			await frames(8)
			dock_checks(item.station+"-dock")
		room.cancel()
	shell.return_to_world()

func pico_airport_fixes(room, eye: Vector3, tag: String):
	check(room.interact("translate"),"Letiště: nápověda je dostupná v Učím se")
	await look(eye,room.panel.guidance_label.global_position)
	var guide: Label3D = room.panel.guidance_label
	var guide_rect := screen_rect(guide)
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(guide_rect) and guide.get_aabb().size.y<0.37,"Letiště: nápověda se vejde na samostatnou kartu")
	for option in room.panel.options:
		check(not guide_rect.intersects(screen_rect(option.label)),"Letiště: nápověda nepřekrývá odpověď")
	await capture("04-letiste-napoveda-"+tag)
	await reach_turn("CONV-AIRPORT-B1P-01",0)
	eye = room.student_position()+Vector3(0,1.68,0)
	var departures: Node3D = room.station_root.get_node("DeparturesBoard")
	await look(eye,departures.global_position)
	var departure_labels := departures.find_children("*","Label3D",false,false)
	var bubble_bounds := screen_rect(room.bubble_plate)
	var previous := Rect2()
	for label in departure_labels:
		var bounds := screen_rect(label)
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(bounds),"Letiště: text odletů je celý v záběru")
		check(not previous.intersects(bounds),"Letiště: texty sloupců se nepřekrývají")
		check(not bubble_bounds.intersects(bounds),"Letiště: bublina nezakrývá údaje o odletech")
		previous = bounds
	await capture("04-letiste-odlety-"+tag)
	var check_in: Label3D = room.station_root.get_node("CheckInSign")
	await look(eye,check_in.global_position)
	check(occluders(eye,[check_in.global_position]).is_empty(),"Letiště: cedule CHECK-IN je volná")
	await capture("04-letiste-checkin-"+tag)
	room.interact("anteroom")
	check(shell.mode=="world","Výběr se před zatměním neotevře")
	await create_timer(0.5).timeout
	check(shell.mode=="english" and shell.conversation_screen.page=="select" and shell.world.player.global_position.distance_to(room.ANTEROOM_SPOT)<0.1,"Po návratu se v předsíni otevře výběr")
	shell.return_to_world()

func ai_captures(tag: String, pico: bool):
	var room = shell.world.conversation_room
	var model = shell.ui.game.conversation
	room.ai_test_runtime = true
	var service = room.ai_service()
	var relay = service.client
	var server = preload("res://tests/AiHttpFixture.gd").new()
	root.add_child(server)
	relay.settings.path = Saves.path_override+".ai.cfg"
	relay.settings.server = server.start(model.catalog)
	relay.settings.enabled = true
	relay.settings.class_code = "fixture"
	relay.settings.agreed = true
	relay.allow_loopback = true
	check(await relay.check(model.catalog,true),"AI: grafika používá místní falešný server")
	if service.speech == null:
		var Speech = load("res://scripts/english/conversation/ai/SpeechInput.gd")
		var input = Speech.new()
		input.arena = service
		input.test_mode = true
		input.cache_path = Saves.path_override+".models"
		service.add_child(input)
		input.backend = null
		input.warm_flags = 3
		service.speech = input
	model.progress.settings.autoplay = false
	room.back_to_anteroom(true)
	hide_hud(false)
	shell.open_conversation("select","restaurant")
	await frames(10)
	var ai_buttons: Array = shell.conversation_screen.buttons.filter(func(b): return b.visible and b.get_meta("selection_key","")=="reply:ai")
	check(ai_buttons.size()==1,"AI: režim ve výběru")
	if ai_buttons.size()==1:
		ai_buttons[0].pressed.emit()
		await frames(10)
		var mode_button: Button = shell.conversation_screen.buttons.filter(func(b): return b is Button and "Volný rozhovor s AI" in b.text)[0]
		var scrolls: Array = shell.conversation_screen.find_children("*","ScrollContainer",true,false)
		if not scrolls.is_empty(): scrolls[0].ensure_control_visible(mode_button)
	await frames(6)
	await capture("ai-select-"+tag)

	for env in ENVIRONMENTS:
		var card: Dictionary = model.conversations(env,"B1+")[0]
		if env=="restaurant": card = model.conversation("CONV-RESTAURANT-B1P-02")
		check(room.begin(card.id,"ai",true,true),"AI: start v prostředí "+env)
		shell.return_to_world()
		hide_hud(true)
		var eye: Vector3 = room.student_position()+Vector3(0,1.68,0)
		await look(eye,room.panel.global_position+Vector3(0,0.05,0))
		var idle := "ai-%s-hold-%s" % [env,tag]
		panel_checks(idle)
		check(room.panel.options[0].visible and room.panel.options[0].action=="ai:record","AI: Mluvit na panelu "+env)
		var targets: Array = room.panel.cards().filter(func(c): return c.visible).map(func(c): return c.global_position)
		targets.append(room.bubble.global_position)
		var blockers := occluders(eye,targets)
		check(blockers.is_empty(),"AI: panel a repliku nezakrývá dekor "+env+str(blockers))
		check(not "\\n" in room.panel.traveller_label.text and room.panel.traveller_label.get_aabb().size.y<0.49,"AI: kontrolní seznam se vejde na kartu "+env)
		await capture(idle)
		if env=="restaurant" and pico:
			await look(eye,room.panel.traveller_label.global_position)
			check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(screen_rect(room.panel.traveller_label)),"AI: celá karta cestovatele je v záběru")
			await capture("ai-traveller-"+tag)
			await look(eye,room.panel.global_position+Vector3(0,0.05,0))
		if env!="restaurant":
			room.cancel()
			continue

		if not pico:
			hide_hud(false)
			shell.open_conversation("dock")
			await frames(8)
			dock_checks("ai-pc-hold-"+tag)
			await capture("ai-pc-hold-"+tag)
		model.change_ai_phase("ai_record")
		room.ai_level(0.68)
		await frames(8)
		await capture("ai-record-"+tag)

		model.ai_run.transcript = "I'd like the grilled chicken with a green salad, please."
		model.change_ai_phase("ai_review")
		await frames(8)
		if not pico: dock_checks("ai-review-"+tag)
		else: panel_checks("ai-review-"+tag)
		await capture("ai-review-"+tag)

		server.plan = [{"goals_done":[{"id":"main"},{"id":"side"}],
			"npc_reply":"Certainly. Would you like anything to drink with your meal?",
			"npc_reply_cs":"Jistě. Dáte si k jídlu něco k pití?"}]
		var typed: String = model.ai_run.transcript
		check(await model.answer_ai_async(typed,model.revision,relay),"AI: vyhodnocení grafické repliky")
		await frames(8)
		if pico:
			await look(eye,room.bubble.global_position+Vector3(0,-0.2,0))
			check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(screen_rect(room.bubble)),"AI: replika se vejde do záběru")
		else: dock_checks("ai-feedback-"+tag)
		await capture("ai-feedback-"+tag)

		server.failure = "server_error"
		await model.answer_ai_async("A coffee after my meal, please.",model.revision,relay)
		check(model.session.phase=="ai_error","AI: výpadek zobrazen")
		if pico: await look(eye,room.panel.global_position+Vector3(0,0.05,0))
		else: dock_checks("ai-offline-"+tag)
		await capture("ai-offline-"+tag)
		server.failure = ""
		hide_hud(false)
		await model.finish_ai_async(model.revision,relay)
		await frames(10)
		check(model.summary().outcome=="částečně" and shell.conversation_screen.page=="summary","AI: souhrn s dvěma splněnými cíli")
		await capture("ai-summary-"+tag)
	room.cancel()
	server.queue_free()
	await frames(3)
