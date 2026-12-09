extends Node3D

# 04 / KONVERZACE V ANGLIČTINĚ — the whole world of SPŠSOL Academy – Angličtina.
# Anteroom (x 12…21) with three boards (Hotel / Letiště / Restaurace) on the
# partition; stage (x -1…12) where only one environment exists at a time
# (ConversationSets). The ceiling is at 4 m. The room is closed on all sides:
# north (z 7), east (x 21), south (z 19) and west (x -1) walls are solid and
# have no portal, so nobody can walk or teleport out of the classroom.

const Geo = preload("res://scripts/world/Geometry.gd")
const Surfaces = preload("res://scripts/world/RoomSurfaces.gd")
const Layout = preload("res://scripts/english/conversation/ConversationLayout.gd")
# The environment builder is loaded with the first chosen environment (game start stays short).
const SETS_SCRIPT := "res://scripts/english/conversation/ConversationSets.gd"
const STATIONS_SCRIPT := "res://scripts/english/conversation/ConversationStations.gd"
const Panel3D = preload("res://scripts/english/conversation/ConversationPanel.gd")
const Card = preload("res://scripts/english/conversation/ConversationCard.gd")
const ACCENT := Color("e9a18b")
const TITLE := "04 / KONVERZACE V ANGLIČTINĚ"
const SUBTITLE := "Hotel · letiště · restaurace"
const PARTITION_X := 12.0
const DOOR_Z := [15.75,18.875]
const STAGE_ORIGIN := Vector3(5.2,0,13.0)
const STAGE_YAW := PI/2
const ENTRANCE := Vector3(19.6,0.02,9.5)
const ANTEROOM_SPOT := Vector3(16.2,0.02,11.5)
const FACING_WEST := PI/2
const BOARDS := {"hotel":11.5-2.65,"airport":11.5,"restaurant":11.5+2.65}
const WALL := Color("6b7b84")
const EAST_WALL := Color("365366")
const NORTH_WALL := Color("293844")
const PLASTER := Color("c9c4b8")
const FLOOR_ANTEROOM := Color("4a5a6a")
const FLOOR_STAGE := Color("8e959a")
const FADE_IN := 0.15
const FADE_OUT := 0.2
# A held, repeated or second-hand trigger right after an answer must not answer
# the next question, which in the examination appears at once (same revision
# check as the cards, plus this short gap).
const PRESS_GAP_MS := 250
var world
var shell
var stage: Node3D
var sets: Dictionary = {}
var npcs: Dictionary = {}
var active_env := ""
var active_station := ""
var station_root: Node3D
var station_dressing: Dictionary = {}
var student_mark: MeshInstance3D
var panel
var bubble: Label3D
var bubble_plate: MeshInstance3D
var boards: Dictionary = {}
var board_key := ""
var exit_card
var fade_mesh: MeshInstance3D
var fade_tween: Tween
var transition_active := false
var layout_pending := false
var build_ms: Dictionary = {}
var switch_ms := 0.0
var translation_text := ""
var translation_revision := -1
var spoken_key := ""
var reacted_key := ""
var intro_pending := false
var ai_room
var ai_test_runtime := false
var panel_moved := false
var last_refresh := ""
var last_press := -100000

func manager():
	return world.game.conversation if world != null and world.game != null else null

func contains_point(point: Vector3) -> bool:
	var seam := 0.15 if world.game != null and world.game.game_mode.is_english() else -0.15
	return AABB(Vector3(-0.85,-0.4,7-seam),Vector3(21.7,4.5,11.85+seam)).has_point(point)

# In 04 (the whole world of this edition).
func near_player() -> bool:
	if world == null or world.player == null: return false
	return contains_point(world.player.global_position)

func contains_player() -> bool:
	return is_instance_valid(world.player) and contains_point(world.player.global_position)

func walkable_point(point: Vector3) -> bool:
	return contains_point(point)

func on_stage(point: Vector3) -> bool:
	return contains_point(point) and point.x < PARTITION_X-0.2

func entrance_position() -> Vector3:
	return ENTRANCE

func stage_to_world(local: Vector3) -> Vector3:
	return STAGE_ORIGIN+local.rotated(Vector3.UP,STAGE_YAW)

func student_position() -> Vector3:
	return stage_to_world(Layout.pose(active_station)[0])

func npc_position() -> Vector3:
	return stage_to_world(Layout.pose(active_station)[1])

func build(owner_world):
	world = owner_world
	name = "ConversationRoom"
	var started := Time.get_ticks_usec()
	# Floor slabs (anteroom and stage) and the ceiling at 4 m.
	Surfaces.apply(Geo.solid(self,Vector3(16.5,-0.16,13),Vector3(9.0,0.3,12.25),Color("4a5a6a")),"carpet",FLOOR_ANTEROOM)
	Surfaces.apply(Geo.solid(self,Vector3(5.5,-0.16,13),Vector3(13.0,0.3,12.25),Color("8e959a")),"linoleum",FLOOR_STAGE)
	Surfaces.apply(Geo.box(self,Vector3(10,4,13),Vector3(22.25,0.15,12.25),Color("3b4955")),"ceiling_tile",Color("aab3b6"))
	# Walls owned by this room: plaster directly. West and south close the
	# footprint; the unused former pavilion beyond z 19 is outside.
	Surfaces.apply(Geo.solid(self,Vector3(-1,2,13),Vector3(0.25,4,12.25),WALL),"plaster",PLASTER)
	Surfaces.apply(Geo.solid(self,Vector3(10,2,19),Vector3(22.25,4,0.25),WALL),"plaster",PLASTER)
	# North wall (z 7) and east wall (x 21): solid, without any opening. Each has
	# its own plaster skin on the room side (12 mm and 17 mm in front of it).
	Geo.solid(self,Vector3(10,2,7),Vector3(22.25,4,0.25),NORTH_WALL)
	Geo.solid(self,Vector3(21,2,13),Vector3(0.25,4,12.25),EAST_WALL)
	Surfaces.apply(Geo.box(self,Vector3(20.875-0.017,1.9625,13.0),Vector3(0.01,3.925,11.75),Color.WHITE),"plaster",PLASTER)
	Surfaces.apply(Geo.box(self,Vector3(10,1.9625,7.125+0.012+0.005),Vector3(21.7,3.925,0.01),Color.WHITE),"plaster",PLASTER)
	# Partition between anteroom and stage with a 3.1 m opening at the south end.
	var length := DOOR_Z[0]-7.125
	Surfaces.apply(Geo.solid(self,Vector3(PARTITION_X,2,7.125+length*0.5),Vector3(0.25,4,length),WALL),"plaster",Color("d8d1c2"))
	Surfaces.apply(Geo.solid(self,Vector3(PARTITION_X,3.5,(DOOR_Z[0]+DOOR_Z[1])*0.5),Vector3(0.25,1,DOOR_Z[1]-DOOR_Z[0]),WALL),"plaster",Color("d8d1c2"))
	for at in [Vector3(16.5,3.1,12.5),Vector3(3.5,3.1,11),Vector3(7.5,3.1,15.5)]:
		var light := OmniLight3D.new(); light.position = at; light.omni_range = 9.0; light.light_energy = 1.6; light.light_color = Color("fff1e0"); add_child(light)
		Geo.box(self,at+Vector3(0,0.8,0),Vector3(1.2,0.05,0.4),Color("f1ead8"),0,0.5)
	build_anteroom()
	stage = Node3D.new(); stage.name = "Stage"; stage.position = STAGE_ORIGIN; stage.rotation.y = STAGE_YAW; add_child(stage)
	var hint := Geo.text(stage,"SCÉNA\nVyber prostředí na tabuli v předsíni",Vector3(0,1.8,-2.6),44,0.004,Color("e6efeb"))
	hint.name = "EmptyStageHint"
	bubble_plate = Geo.bevel(stage,Layout.BUBBLE+Vector3(0,0,-0.02),Vector3(1.74,0.52,0.02),Color("13202b"),0.0,0.02)
	bubble = Geo.text(stage,"",Layout.BUBBLE,40,0.0012,Color("f4f7f8"))
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.width = 1.66/0.0012
	bubble.name = "SpeechBubble"
	bubble_plate.visible = false; bubble.visible = false
	panel = Panel3D.new(); add_child(panel); panel.build(self)
	panel.visible = false
	for card in panel.cards(): card.set_enabled(false)
	# Parked on the stage (hidden, no ray layer) until the first environment,
	# never at the world origin inside 01.
	panel.position = stage_to_world(Vector3(0,1.23,-1.42))
	panel.rotation = Vector3(Panel3D.TILT,STAGE_YAW,0)
	build_ms["room"] = float(Time.get_ticks_usec()-started)/1000.0

func build_anteroom():
	var face := PARTITION_X+0.125
	var title := Geo.text(self,TITLE+"\n"+SUBTITLE,Vector3(face+0.02,3.35,11.5),44,0.0045,Color("f3c7b8"))
	title.rotation.y = PI/2
	for env in BOARDS:
		var card = Card.new(); add_child(card)
		card.setup("CONV-BOARD-"+env,"board:"+env,Vector3(2.3,1.75,0.06),Color("1c2b36"),40,0.0016,2.1)
		card.position = Vector3(face+0.05,1.6,BOARDS[env]); card.rotation.y = PI/2
		Geo.box(card,Vector3(0,0.82,0.035),Vector3(2.3,0.05,0.012),ACCENT,0,0.4)
		board_icon(card,Layout.FALLBACK[env].icon)
		card.set_text("%s
%s

[ VYBRAT ]" % [str(Layout.FALLBACK[env].title).to_upper(),Layout.FALLBACK[env].description])
		boards[env] = card
	# Floor arrow and sign towards the stage opening.
	var arrow := Geo.text(self,"SCÉNA  ←",Vector3(14.0,0.02,17.3),40,0.004,Color("e9a18b"))
	arrow.rotation_degrees = Vector3(-90,90,0)
	var back := Geo.text(self,"PŘEDSÍŇ  →\nvýběr prostředí",Vector3(PARTITION_X-0.13,3.3,17.3),36,0.0035,Color("e6efeb"))
	back.rotation.y = -PI/2
	exit_card = Card.new(); add_child(exit_card)
	exit_card.setup("CONV-EXIT","anteroom",Vector3(0.9,0.32,0.04),Color("2a3a44"),36,0.0012)
	exit_card.position = Vector3(PARTITION_X-0.16,1.5,15.2); exit_card.rotation.y = -PI/2
	exit_card.set_text("Zpět do předsíně\n(změnit prostředí)")

# Simple 3D pictograms in the upper corner of each board (no font emoji on PICO).
func board_icon(card: Node3D, kind: String):
	var at := Vector3(0.88,0.55,0.05)
	var ink := Color("f3c7b8")
	match kind:
		"bell":
			Geo.cylinder(card,at+Vector3(0,-0.1,0),0.15,0.03,ink,0.3,20).rotation.x = PI/2
			var dome := Geo.cylinder(card,at+Vector3(0,0,0),0.1,0.03,ink,0.3,20); dome.rotation.x = PI/2; dome.scale = Vector3(1,1,1)
			Geo.box(card,at+Vector3(0,0.13,0),Vector3(0.03,0.06,0.03),ink)
		"plane":
			Geo.box(card,at,Vector3(0.36,0.05,0.03),ink)
			Geo.box(card,at+Vector3(0.02,0,0),Vector3(0.07,0.32,0.03),ink)
			Geo.box(card,at+Vector3(-0.15,0,0),Vector3(0.04,0.14,0.03),ink)
		_:
			Geo.cylinder(card,at,0.13,0.02,ink,0.0,24).rotation.x = PI/2
			for dx in [-0.22,0.22]: Geo.box(card,at+Vector3(dx,0,0),Vector3(0.03,0.28,0.02),ink)

func board_text(env: Dictionary, m) -> String:
	var lines := [str(env.title).to_upper(),str(env.description),""]
	if m.conversations(env.id).is_empty(): return "\n".join(lines+["Rozhovory se připravují."])
	lines.append(m.progress_text(env.id))
	var ai_total := 0
	var finished := 0
	for item in m.conversations(env.id):
		var outcome: String = m.ai_best(item.id)
		if outcome != "": ai_total += 1
		if outcome == "splněno": finished += 1
	if ai_total > 0: lines.append("AI · splněno %d z %d zkoušených úkolů" % [finished,ai_total])
	lines.append("\n[ VYBRAT ]")
	return "\n".join(lines)

# Called every 0.25 s by GameShell.
func sync():
	var m = manager()
	if m == null: return
	var key := str(m.progress.results.hash())+":"+str(m.progress.ai_attempts.hash())
	# Board texts need the catalogue; read it when the player comes to 04, not at game start.
	if board_key == "" and m.loaded_catalog.is_empty() and not near_player(): key = ""
	if key != board_key:
		board_key = key
		for env in boards:
			var info: Dictionary = m.environment(env)
			boards[env].set_text(board_text(info if not info.is_empty() else Layout.FALLBACK[env],m))
	refresh()

# After „Načíst obsah znovu“: board texts and name tags of the built characters.
func content_reloaded():
	board_key = "#reload"
	var m = manager()
	if m == null: return
	prepare_voice()
	# The AI server must have the content of the reloaded catalogue (its
	# fingerprint); the next selection checks it again.
	if ai_room != null: ai_room.client.reset()
	for id in npcs:
		var info: Dictionary = m.catalog.characters.get(id,{})
		if not info.is_empty() and is_instance_valid(npcs[id].name_tag): npcs[id].name_tag.text = str(info.get("name",""))+"\n"+str(info.get("role",""))

# --- Environments ----------------------------------------------------------

func ensure_set(env_id: String) -> Node3D:
	if sets.has(env_id): return sets[env_id]
	var started := Time.get_ticks_usec()
	var root := Node3D.new(); root.name = "Set_"+env_id
	root.set_meta("bake_area",env_id)
	load(SETS_SCRIPT).build(env_id,root)
	stage.add_child(root)
	var m = manager()
	if m != null:
		for id in m.catalog.characters:
			if m.catalog.characters[id].environment == env_id:
				var npc = load("res://scripts/english/conversation/ConversationNpc.gd").new(); root.add_child(npc); npc.build(m.catalog.characters[id])
				npc.position = Layout.NPC
				npc.visible = false
				npc.set_meta("dynamic",true)
				npcs[id] = npc
	preload("res://scripts/world/Trim.gd").dress(root,self)
	preload("res://scripts/world/Grime.gd").dress(root,env_id,self)
	# Baked light of this set (assets/lightmaps/<env>.lmbake); props of the
	# stations are added later and stay lit in real time.
	preload("res://scripts/world/BakedLighting.gd").apply(env_id,root)
	sets[env_id] = root
	build_ms[env_id] = float(Time.get_ticks_usec()-started)/1000.0
	return root

func show_environment(env_id: String):
	show_station(env_id,Layout.DEFAULT_STATIONS.get(env_id,""))

func show_station(env_id: String, station_id: String):
	var started := Time.get_ticks_usec()
	var previous_key := Layout.scene_key(active_station)
	var next_key := Layout.scene_key(station_id)
	if previous_key != next_key:
		if is_instance_valid(station_root):
			station_root.get_parent().remove_child(station_root)
			station_root.queue_free()
			station_root = null
		station_dressing.clear()
		if not station_id.is_empty():
			station_root = Node3D.new()
			station_root.name = next_key
			station_dressing = load(STATIONS_SCRIPT).build(next_key,station_root)
			ensure_set(env_id).add_child(station_root)
			build_ms[next_key] = float(Time.get_ticks_usec()-started)/1000.0
	for id in sets:
		var on: bool = id == env_id
		sets[id].visible = on
		sets[id].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	active_env = env_id
	active_station = station_id
	silence_room_tone()
	stage.get_node("EmptyStageHint").visible = env_id == ""
	if not station_id.is_empty():
		var pose: Array = Layout.pose(station_id)
		if student_mark == null: student_mark = load(SETS_SCRIPT).mark(stage)
		student_mark.position = pose[0]
		student_mark.rotation.y = pose[2]
		for child in npcs.values():
			child.position = pose[1]
		var yaw: float = pose[2]
		var speech_at: Vector3 = pose[1]+Vector3(0,Layout.BUBBLE.y,0.05).rotated(Vector3.UP,yaw)
		bubble.position = speech_at
		bubble.rotation.y = yaw
		bubble_plate.position = speech_at+Vector3(0,0,-0.02).rotated(Vector3.UP,yaw)
		bubble_plate.rotation.y = yaw
	if student_mark != null: student_mark.visible = not station_id.is_empty()
	switch_ms = float(Time.get_ticks_usec()-started)/1000.0
	place_panel()

func npc_for(id: String):
	return npcs.get(id,null)

# --- Fade (0.15 s in, switch, 0.2 s out); cheap: one unshaded quad at the camera.

func fade(middle: Callable, instant := false):
	reset_transition()
	silence_room_tone()
	transition_active = true
	layout_pending = true
	var change := func():
		layout_pending = false
		middle.call()
	if instant or not is_inside_tree() or DisplayServer.get_name() == "headless":
		change.call()
		transition_active = false
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		change.call()
		transition_active = false
		return
	if not is_instance_valid(fade_mesh):
		fade_mesh = MeshInstance3D.new(); fade_mesh.name = "ConversationFade"
		var quad := QuadMesh.new(); quad.size = Vector2(1.2,1.2); fade_mesh.mesh = quad
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		material.render_priority = 120
		material.albedo_color = Color(0,0,0,0)
		fade_mesh.material_override = material
		fade_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fade_mesh.get_parent() != camera:
		if fade_mesh.get_parent() != null: fade_mesh.get_parent().remove_child(fade_mesh)
		camera.add_child(fade_mesh)
	fade_mesh.position = Vector3(0,0,-0.12)
	fade_mesh.visible = true
	var material: StandardMaterial3D = fade_mesh.material_override
	fade_tween = create_tween()
	fade_tween.tween_property(material,"albedo_color:a",1.0,FADE_IN)
	fade_tween.tween_callback(change)
	fade_tween.tween_property(material,"albedo_color:a",0.0,FADE_OUT)
	fade_tween.tween_callback(func():
		transition_active = false
		if is_instance_valid(fade_mesh): fade_mesh.hide())

func reset_transition():
	if fade_tween != null and fade_tween.is_valid(): fade_tween.kill()
	if is_instance_valid(fade_mesh):
		fade_mesh.hide()
		fade_mesh.material_override.albedo_color.a = 0.0
	transition_active = false
	layout_pending = false

# --- Player placement --------------------------------------------------------

func head_height() -> float:
	if shell != null and shell.vr_active and is_instance_valid(shell.xr_rig): return clampf(shell.xr_rig.head.global_position.y,1.0,2.0)
	return 1.68

func place_player(at: Vector3, yaw: float):
	var player = world.player
	silence_footsteps()
	player.velocity = Vector3.ZERO
	player.global_position = at+Vector3(0,0.02,0)
	if shell != null and shell.vr_active and is_instance_valid(shell.xr_rig):
		var rig = shell.xr_rig
		rig.position.x = -rig.head.position.x
		rig.position.z = -rig.head.position.z
		var forward: Vector3 = -rig.head.global_basis.z
		rig.turn_by(wrapf(yaw-atan2(-forward.x,-forward.z),-PI,PI))
	else:
		player.rotation.y = yaw
		player.camera.rotation.x = -0.2
	if world.game != null: world.game.reconcile_room()

func place_panel():
	if active_env == "" or panel_moved: return
	var pose: Array = Layout.pose(active_station)
	var yaw: float = pose[2]
	var height := clampf(head_height()-0.45,0.85,1.6)
	var offset := Vector3(0,height_above_table(height),-0.62).rotated(Vector3.UP,yaw)
	panel.global_position = stage_to_world(pose[0]+offset)
	panel.rotation = Vector3(Panel3D.TILT,STAGE_YAW+yaw,0)

func height_above_table(height: float) -> float:
	if active_station not in ["restaurant_corner","restaurant_order","restaurant_allergy","restaurant_payment","restaurant_complaint"]: return height
	return maxf(height, Layout.RESTAURANT_TABLE_DRESSING_TOP + Layout.RESTAURANT_PANEL_GAP - Panel3D.bottom_offset())

# "Přesunout panel před sebe": 0.6 m in front of the head, below eye level.
func move_panel_in_front():
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null: return
	var forward := -camera.global_basis.z; forward.y = 0
	if forward.length() < 0.01: return
	forward = forward.normalized()
	var target := camera.global_position+forward*0.6+Vector3(0,-0.45,0)
	target.y = STAGE_ORIGIN.y + height_above_table(target.y - STAGE_ORIGIN.y)
	panel.global_position = target
	panel.rotation = Vector3(Panel3D.TILT,atan2(-forward.x,-forward.z),0)
	panel_moved = true

# --- Conversation flow -------------------------------------------------------

# Start a conversation (anteroom board, menu or pause shortcut): fade, the
# environment is built or shown, the student stands on the mark facing the character.
func begin(id: String, mode: String, open_answers: bool, instant := false, ready := Callable()) -> bool:
	var m = manager()
	if transition_active and not instant: return false
	if m == null or (mode not in m.MODES and mode != "ai"): return false
	var item: Dictionary = m.conversation(id)
	if item.is_empty(): return false
	if world.game != null and not world.game.game_mode.is_english(): return false
	if mode == "ai" and (not ai_native_available() or ai_room == null or not ai_room.available() or not ai_room.client.settings.agreed): return false
	stop_speech()
	m.cancel()
	if ai_room != null: ai_room.cancel()
	if not m.start(id,mode,-1,0,open_answers): return false
	if mode != "ai": prepare_voice()
	last_press = -100000
	intro_pending = mode != "ai" and not bool(m.progress.get("intro_seen",false))
	translation_text = ""; spoken_key = ""; reacted_key = ""; panel_moved = false
	fade(func():
		place_station(item.environment,item.station)
		if mode == "ai": ai_room.begin()
		refresh(true)
		if ready.is_valid(): ready.call(),instant)
	return true

func place_station(env_id: String, station: String):
	panel_moved = false
	show_station(env_id,station)
	place_player(student_position(),STAGE_YAW+float(Layout.pose(station)[2]))
	place_panel()

# The authored turn ID determines changes even when a new turn is inserted.
# Free speech always keeps the scenario's initial station.
func scene_state(m) -> Dictionary:
	var item: Dictionary = m.definition()
	var result := {"station":item.get("station",active_station),"sign":"","props":[]}
	if m.ai_active() or item.is_empty(): return result
	var cues: Array = item.get("cues",[])
	for i in mini(int(m.session.turn)+1,item.turns.size()):
		var turn_id: String = item.turns[i].id
		for cue in cues:
			if cue.turn != turn_id: continue
			if not str(cue.station).is_empty():
				result.station = cue.station
				result.sign = ""
				result.props.clear()
			if not str(cue.sign).is_empty() and m.study_mode() == "learn": result.sign = m.fill(cue.sign)
			if not str(cue.prop).is_empty(): result.props.append(cue.prop)
	return result

func update_dressing(scene: Dictionary):
	if station_dressing.is_empty(): return
	station_dressing.label.text = scene.sign
	station_dressing.status.visible = not str(scene.sign).is_empty()
	for prop in station_dressing.reveals:
		var variants: Array = station_dressing.reveals[prop]
		var revealed: bool = prop in scene.props
		if variants[0] != null: variants[0].visible = not revealed
		variants[1].visible = revealed

func back_to_anteroom(instant := false, open_selection := false):
	if transition_active and not instant: return
	var environment := active_env
	var m = manager()
	if m != null: m.cancel()
	if ai_room != null: ai_room.cancel()
	stop_speech()
	refresh(true)
	fade(func():
		show_environment("")
		place_player(ANTEROOM_SPOT,FACING_WEST)
		if is_instance_valid(shell):
			if open_selection: shell.open_conversation("select",environment)
			else: shell.return_to_world(),instant)

# Leaving the room (walking, teleport, menu, pause → Kam jít) cancels the conversation.
func cancel():
	reset_transition()
	var m = manager()
	if m != null and not m.session.is_empty(): m.cancel()
	if ai_room != null: ai_room.cancel()
	stop_speech()
	translation_text = ""
	show_environment("")
	refresh(true)

func stop_speech():
	if shell != null and is_instance_valid(shell.speech): shell.speech.stop_speech()
	if shell != null and is_instance_valid(shell.feedback_audio): shell.feedback_audio.cancel_line()
	for npc in npcs.values(): npc.stop_speaking()

func voice_playing() -> bool:
	return (shell != null and is_instance_valid(shell.speech) and shell.speech.playing) or (ai_room != null and ai_room.voice_playing())

func voice_recording() -> bool:
	return ai_room != null and ai_room.voice_recording()

func audible_room_tone() -> String:
	var m = manager()
	if active_station.is_empty() or transition_active or intro_pending or not on_stage(world.player.global_position): return ""
	if m == null or not m.active(): return ""
	if shell.mode!="world" and (shell.mode!="english" or not is_instance_valid(shell.conversation_screen) or shell.conversation_screen.page!="dock"): return ""
	if is_instance_valid(shell.feedback_audio) and shell.feedback_audio.line_after_cue.is_valid(): return ""
	if ai_room != null and (ai_room.voice_pending() or m.session.phase in ["ai_permission","ai_wait","ai_recognize","ai_finishing"]): return ""
	match active_station:
		"hotel_reception": return "station_bell"
		"airport_security", "airport_security_pickup": return "station_tray"
		"restaurant_order", "restaurant_corner": return "station_crockery"
	return ""

func silence_footsteps():
	if shell != null and is_instance_valid(shell.service_audio): shell.service_audio.silence_steps()

func silence_room_tone():
	if shell != null and is_instance_valid(shell.service_audio): shell.service_audio.room_tone.silence()

func autoplay_line(line: Callable):
	silence_room_tone()
	if shell != null and is_instance_valid(shell.feedback_audio): shell.feedback_audio.before_speech(line)
	else: line.call()

func stop_feedback():
	if shell != null and is_instance_valid(shell.feedback_audio): shell.feedback_audio.silence()

func speak(slow := false, manual := true):
	var m = manager()
	if m == null or not m.active(): return
	if manual: stop_feedback()
	var who: Dictionary = m.speaker()
	var feedback: Dictionary = m.feedback()
	var text: String = feedback.reaction if feedback.get("correct",false) else m.npc_text()
	var npc = npc_for(str(who.get("id","")))
	var seconds := 0.6+text.length()*0.06*(1.6 if slow else 1.0)
	if shell != null and is_instance_valid(shell.speech):
		silence_footsteps()
		var played: float = shell.speech.say(str(who.get("voice","jenny")),text,slow)
		if played > 0.0: seconds = played
		# The runtime voice moves the mouth when each generated sentence starts.
		elif shell.speech.line_id == shell.speech.RUNTIME: return
	if npc != null: npc.say(seconds)

# A line without a clip: count it and, in the AI edition, load the runtime
# voice in the background (ConversationSpeech.prepare_runtime).
func prepare_voice() -> int:
	var m = manager()
	if m == null or shell == null or not is_instance_valid(shell.speech): return 0
	return shell.speech.prepare_runtime(m.catalog)

func runtime_line_played(seconds: float):
	silence_footsteps()
	silence_room_tone()
	var m = manager()
	if m == null or not m.active() or m.ai_active(): return
	var npc = npc_for(str(m.speaker().get("id","")))
	if npc != null: npc.say(seconds)

# Refresh the bubble, character and panel from the manager state.
func refresh(force := false):
	if layout_pending: return
	var m = manager()
	if m != null and not m.session.is_empty() and active_station != "":
		var current := scene_state(m)
		if current.station != active_station and not transition_active:
			stop_speech()
			fade(func():
				place_station(active_env,current.station)
				refresh(true)
				if is_instance_valid(shell): shell.conversation_changed())
			return
		update_dressing(current)
	if not redraw(force): return
	if shell != null and shell.vr_active and shell.mode == "pause": panel.hide()
	keep_pointer_focus()

# Redrawing clears the card outlines, but the controller keeps its target
# while the ray stays on the same card (e.g. option 1 again in the next
# question). Re-show the outline, or drop a target that was just hidden.
func keep_pointer_focus():
	var player = world.player if world != null else null
	if player == null or not "target" in player: return
	var target = player.target
	if not is_instance_valid(target) or not target in panel.cards(): return
	if target.is_visible_in_tree() and target.collision_layer != 0: target.set_focus(true)
	else: player.update_focus(null)

func redraw(force: bool) -> bool:
	var m = manager()
	if m == null or panel == null: return false
	if translation_revision != m.revision and translation_revision >= 0: translation_text = ""; translation_revision = -1
	var key := "%d|%s|%s|%s|%s" % [m.revision,str(m.session.get("run",-1)),translation_text,str(intro_pending),active_env]
	if key == last_refresh and not force: return false
	last_refresh = key
	var live: bool = not m.session.is_empty() and active_env != ""
	var transcript: bool = live and m.shows_transcript()
	bubble.visible = transcript; bubble_plate.visible = transcript
	if not transcript: bubble.text = ""
	for id in npcs: npcs[id].visible = false
	if not live:
		# The first question can exist during the fade before its set is ready.
		# A hidden panel must redraw its cards when the set becomes visible.
		panel.shown_key = ""
		panel.visible = false
		for card in panel.cards(): card.set_enabled(false)
		return true
	var who: Dictionary = m.speaker()
	var npc = npc_for(str(who.get("id","")))
	if npc != null:
		npc.visible = true
		npc.look_at_point(world.player.global_position+Vector3(0,head_height(),0))
	var heading := "%s — %s\n" % [who.get("name",""),who.get("role","")]
	if m.session.completed:
		var summary: Dictionary = m.summary()
		if transcript: bubble.text = heading+"Thank you! That's all for today.\n%d z %d správně · %d %%" % [summary.score,summary.total,summary.percent]
		panel.visible = false
		for card in panel.cards(): card.set_enabled(false)
		return true
	if intro_pending:
		if transcript: bubble.text = heading+"Hello! Ready to practise? / Připraven/a? Vyber odpověď paprskem nebo myší, na PC i klávesami 1–3."
		panel.visible = true
		for card in panel.cards(): card.set_enabled(false)
		var first = panel.options[0]
		first.set_enabled(true); first.set_state(""); first.action = "intro"; first.console = "intro"
		first.set_text("▶  Začít rozhovor (krátké seznámení přeskočíš tímto tlačítkem)")
		panel.header.text = "Seznámení · "+m.MODE_NAMES[m.session.mode]
		panel.show_guidance("")
		panel.traveller_label.text = "KARTA CESTOVATELE\n"+m.card_text()
		panel.shown_key = ""
		return true
	var phase: String = m.session.phase
	if m.ai_active() and ai_room != null:
		if transcript: bubble.text = heading+m.npc_text()
		panel.visible = true
		panel.show_ai(m,translation_text,ai_room.phase_text(),ai_room.microphone())
		ai_room.prepare_line()
		return true
	if phase == "feedback":
		if transcript: bubble.text = heading+m.reaction_text()
		var reaction_key := str(m.session.run)+":"+str(m.session.turn)+":"+str(m.session.current.tries)
		if reaction_key != reacted_key:
			reacted_key = reaction_key
			var correct: bool = m.feedback().correct
			if npc != null:
				npc.react("neutral" if m.session.mode == "exam" else ("correct" if correct else "wrong"))
			if transcript and correct and bool(m.setting("autoplay")):
				autoplay_line(speak.bind(false,false))
	else:
		if transcript: bubble.text = heading+m.npc_text()
		var line_key := str(m.session.run)+":"+str(m.session.turn)
		if line_key != spoken_key:
			spoken_key = line_key
			if bool(m.setting("autoplay")): autoplay_line(speak.bind(false,false))
	panel.visible = true
	panel.show_state(m,translation_text,{})
	return true

# Actions from cards (VR trigger, PC E / click), keys 1–3 and the 2D screens.
func interact(action: String, drawn_token := -1) -> bool:
	var m = manager()
	if m == null or transition_active: return false
	if action.begins_with("board:"):
		if shell != null: shell.open_conversation("select",action.substr(6))
		return true
	if action == "anteroom":
		back_to_anteroom(false,true)
		return true
	if action == "intro":
		intro_pending = false
		m.progress.intro_seen = true
		if world.game != null: world.game.save()
		refresh(true)
		return true
	if not m.active() or intro_pending: return false
	var token: int = drawn_token if drawn_token >= 0 else m.revision
	if m.ai_active() and ai_room != null: return ai_room.act(action,token)
	var pressing: bool = action.begins_with("opt:") or action in ["continue","retry"]
	if pressing and Time.get_ticks_msec()-last_press < PRESS_GAP_MS: return false
	var done := false
	if action.begins_with("opt:"): done = m.act(action.substr(4),token)
	else:
		match action:
			"continue": done = m.continue_turn(token)
			"retry": done = m.retry_turn(token)
			"listen": speak(); return true
			"slow": speak(true); return true
			"stop": stop_speech(); return true
			"translate":
				var text: String = m.translation(token)
				if m.session.mode == "learn" and text != "": text += "\n"+m.hint(token)
				translation_text = text.strip_edges(); translation_revision = m.revision
				refresh(true)
				return translation_text != ""
			"open":
				done = m.set_open_mode(not m.session.open,token)
				if done and m.session.open and shell != null: shell.open_conversation("write")
			"write":
				if shell != null: shell.open_conversation("write")
				return true
			"more":
				if shell != null: shell.open_conversation("more")
				return true
			"move": move_panel_in_front(); return true
	if done:
		if pressing: last_press = Time.get_ticks_msec()
		stop_speech()
		refresh(true)
		if m.session.completed and shell != null: shell.open_conversation("summary")
		elif shell != null: shell.conversation_changed()
	return done

func choose_index(index: int) -> bool:
	var m = manager()
	if m == null or not m.active() or intro_pending: return false
	var choices: Array = m.choices()
	if index < 0 or index >= choices.size(): return false
	return interact("opt:"+choices[index].id)

func cards() -> Array:
	var all: Array = panel.cards() if panel != null else []
	all.append_array(boards.values())
	if exit_card != null: all.append(exit_card)
	return all

func ai_build() -> bool:
	return ai_test_runtime or OS.has_feature("academy_ai") or (OS.has_feature("editor") and "--ai-dev" in OS.get_cmdline_user_args())

func ai_native_available() -> bool:
	return ai_test_runtime or (ai_build() and ClassDB.class_exists("AcademySpeech") and FileAccess.file_exists("res://ai_runtime/models/whisper.bin") and FileAccess.file_exists("res://ai_runtime/models/jenny.onnx") and FileAccess.file_exists("res://ai_runtime/models/lexicon.txt") and FileAccess.file_exists("res://ai_runtime/models/tokens.txt"))

func ai_service():
	if not ai_build(): return null
	if ai_room == null:
		ai_room = load("res://scripts/english/conversation/ai/AiConversationRoom.gd").new()
		ai_room.room = self
		add_child(ai_room)
	return ai_room

func ai_press(source: String, token := -1) -> bool:
	return ai_room != null and ai_room.press(source,manager().revision if token < 0 else token)

func ai_release(source: String) -> bool:
	return ai_room != null and ai_room.release(source)

func ai_suspend():
	if ai_room != null: ai_room.interrupt_media()

func ai_level(level: float):
	if panel != null and manager().ai_active() and manager().session.phase == "ai_record":
		var bars := clampi(ceili(level*10),0,10)
		panel.feedback_label.text = "Poslouchám…   "+"▰".repeat(bars)+"▱".repeat(10-bars)
	if is_instance_valid(shell) and is_instance_valid(shell.conversation_screen):
		var meter = shell.conversation_screen.ai_meter
		if is_instance_valid(meter): meter.value = level*100
