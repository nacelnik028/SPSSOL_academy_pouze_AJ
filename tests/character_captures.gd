extends SceneTree

# Graphical captures of the characters of 04 / Konverzace v angličtině (needs a
# GPU, run without --headless): for every character its station seen from the
# student's eyes, a close-up of the face and the same close-up while speaking
# (jaw open) and blinking. Run once with --procedural-characters for the look
# before the models. Screenshots go to docs/ui-review/<--dir>/<--stage>/.
#   Godot_console.exe --path . --script tests/character_captures.gd -- --dir=2026-12-04-postavy --stage=po
#   … --rendering-method gl_compatibility --script tests/character_captures.gd -- --pico-profile …
#   … --script tests/character_captures.gd -- --stage=pred --procedural-characters

const Display=preload("res://scripts/core/DisplaySettings.gd")
const Saves=preload("res://scripts/progression/SaveManager.gd")
# One conversation per character (its first station).
const VIEWS={"emma":"CONV-HOTEL-B1P-01","oliver":"CONV-HOTEL-B2P-02","sophie":"CONV-AIRPORT-B1P-01","grace":"CONV-AIRPORT-B1P-02",
	"daniel":"CONV-AIRPORT-B1P-03","noah":"CONV-AIRPORT-B2P-03","james":"CONV-RESTAURANT-B1P-01","lucy":"CONV-RESTAURANT-B2P-02"}
var shell
var directory=""
var checks=0
var failures=0

func _init():
	var tag=str(OS.get_process_id())
	preload("res://scripts/xr/VRSettings.gd").path_override="user://academy_test_character_captures_"+tag+"_vr.cfg"
	Saves.path_override="user://academy_test_character_captures_%s.json" % tag
	Display.path_override="user://academy_test_character_captures_%s.cfg" % tag
	Saves.save_game({},true)
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count := 6):
	for i in count: await process_frame

func capture(name_value: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(directory+name_value+".png")

func look(eye: Vector3, target: Vector3, fov := 75.0):
	var p=shell.world.player
	p.position=Vector3(eye.x,0.02,eye.z); p.velocity=Vector3.ZERO; p.rotation=Vector3.ZERO; p.camera.rotation=Vector3.ZERO
	p.camera.position.y = eye.y-p.position.y
	p.camera.fov = fov
	await physics_frame
	p.enabled=false
	p.camera.look_at(target)
	await frames(8)

func run():
	var args=OS.get_cmdline_user_args()
	var review="2026-12-04-postavy"
	var stage="po"
	for arg in args:
		if arg.begins_with("--dir="): review=arg.substr(6)
		if arg.begins_with("--stage="): stage=arg.substr(8)
	var pico="--pico-profile" in args
	var suffix: String="pico" if pico else "pc"
	directory="res://docs/ui-review/%s/%s/" % [review,stage]
	DirAccess.make_dir_recursive_absolute(directory)
	var settings=Display.new(); settings.vsync=false; settings.fps_limit=0; settings.save_settings()
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(10)
	var talk=shell.ui.game.conversation
	talk.progress.intro_seen=true
	talk.progress.settings.autoplay=false
	shell.enter_world("Konverzace v angličtině"); await frames(10)
	if pico: shell.apply_vr_quality(); await frames(4)
	for particles in shell.world.find_children("*","CPUParticles3D",true,false): particles.emitting=false; particles.hide()
	shell.ui.apply_display_settings(Vector2i(1920,1080),false); await frames(12)
	var room=shell.world.conversation_room
	for id in VIEWS:
		room.begin(VIEWS[id],"learn",false,true)
		await frames(6)
		while room.transition_active: await process_frame
		if shell.mode!="world": shell.return_to_world(); await frames(3)
		for layer in shell.find_children("*","CanvasLayer",true,false): layer.visible=false
		var npc=room.npc_for(id)
		check(npc!=null and npc.visible,"%s: postava je vidět" % id)
		if npc==null: continue
		var head: float=npc.head_height if "head_height" in npc else 1.62
		var face: Vector3=npc.global_position+Vector3(0,head-0.06,0)
		# The student's view (eyes 1.68 m) towards the character.
		var eye: Vector3=room.student_position()+Vector3(0,1.68,0)
		await look(eye,npc.global_position+Vector3(0,head-0.25,0))
		await capture("%s-student-%s" % [id,suffix])
		# Close-up from the front, slightly to the side (the answer panel and the
		# bubble stand between; hidden for the close-ups only).
		room.panel.visible=false; room.bubble.visible=false
		if room.bubble_plate!=null: room.bubble_plate.visible=false
		var front: Vector3=npc.global_basis.z.normalized()
		var side: Vector3=npc.global_basis.x.normalized()
		npc.look_at_point(face+front*0.9+side*0.12)
		await look(face+front*0.9+side*0.12,face,40.0)
		await frames(30)
		await capture("%s-face-%s" % [id,suffix])
		# Speaking: wait for an open jaw (model) or a tall mouth (procedural).
		npc.say(3.0)
		var waited=0
		while waited<90:
			await process_frame; waited+=1
			if npc.skeleton!=null and npc.jaw>0.11: break
			if npc.skeleton==null and npc.mouth.scale.y>3.0: break
		await capture("%s-speaking-%s" % [id,suffix])
		npc.stop_speaking()
		# Blink: force the next blink and capture the closed lids.
		if npc.skeleton!=null:
			await frames(20)
			npc.blink_at=npc.clock
			for i in 4: await process_frame
			var waited_blink=0
			while npc.blink_time<0.06 and waited_blink<30: await process_frame; waited_blink+=1
			await capture("%s-blink-%s" % [id,suffix])
		# Profile from the character's left (the badge side).
		await look(face+side*0.9+front*0.25+Vector3(0,-0.25,0),face+Vector3(0,-0.25,0),45.0)
		await capture("%s-side-%s" % [id,suffix])
		room.panel.visible=true; room.bubble.visible=true
		if room.bubble_plate!=null: room.bubble_plate.visible=true
	print("CHARACTER CAPTURES: %d checks, %d failures -> %s" % [checks,failures,directory])
	shell.queue_free()
	await create_timer(0.25).timeout
	quit(1 if failures else 0)
