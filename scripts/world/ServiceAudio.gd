extends Node3D

# Spatial sounds of the English classroom: footsteps on the floor under the
# player, the short station sounds of the conversation sets and a small pool
# of reusable effect voices. Feedback sounds live in FeedbackAudio.
const FootstepSurfaces := preload("res://scripts/world/FootstepSurfaces.gd")
const STEP_LENGTH := 0.8
const STEP_DB := -12.0
const VR_STEP_DB := -17.0

var shell
var streams := {}
var step_paths := {}
var room_tone := preload("res://scripts/world/RoomTone.gd").new()
var effects: Array = []
var played := {}
var step_distance := 0.0
var last_walk_point := Vector2.INF
var step_voice: AudioStreamPlayer3D
var step_rng := RandomNumberGenerator.new()
var duck := 1.0
var focused := true

func _notification(what: int):
	if what in [MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT,MainLoop.NOTIFICATION_APPLICATION_PAUSED]:
		focused = false
		if not effects.is_empty(): silence()
	elif what in [MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN,MainLoop.NOTIFICATION_APPLICATION_RESUMED]: focused = true

func _ready():
	for name_value in ["Environment","Effects"]:
		if AudioServer.get_bus_index(name_value)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name_value)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	var manifest: Dictionary = JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text("res://data/service_audio.json"))
	for clip in manifest.clips:
		if clip.get("footstep",false): step_paths[clip.id] = clip.path
		elif clip.get("station_sound",false): room_tone.paths[clip.id] = clip.path
		elif not clip.get("feedback",false): streams[clip.id] = load(clip.path)
	step_rng.seed = 42210
	for index in 4: effects.append(voice("Effects"))
	shell.world.player.ground_moved.connect(moved)

func voice(bus_name: String) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.bus = bus_name
	source.max_distance = 16
	source.unit_size = 2
	add_child(source)
	return source

func active() -> bool:
	return focused and shell.mode not in ["menu","pause"] and (not shell.vr_active or shell.xr_rig.focused)

func effect(kind: String, at: Vector3, volume := -12.0, pitch := 1.0, interrupt := true) -> AudioStreamPlayer3D:
	if not active() or not streams.has(kind): return null
	var source: AudioStreamPlayer3D
	for candidate in effects:
		if not candidate.playing:
			source = candidate
			break
	if source == null:
		if not interrupt: return null
		source = effects[0]
	if source == step_voice: step_voice = null
	source.stop()
	source.global_position = at
	source.stream = streams[kind]
	source.volume_db = volume
	source.pitch_scale = pitch
	source.play()
	played[kind] = int(played.get(kind,0))+1
	return source

func moved(distance: float):
	var room = shell.world.conversation_room
	if shell.mode!="world" or not active() or room.voice_playing() or room.voice_recording():
		silence_steps()
		return
	var at: Vector3 = shell.world.player.global_position
	var point := Vector2(at.x,at.z)
	# Poses restored by saves and the room entrance can bypass the movement signal.
	if last_walk_point.distance_to(point) > distance+0.12: step_distance = 0
	last_walk_point = point
	step_distance += distance
	if step_distance < STEP_LENGTH: return
	step_distance = fmod(step_distance,STEP_LENGTH)
	var kind := FootstepSurfaces.clip_at(at,shell.world)
	if not streams.has(kind) and step_paths.has(kind):
		var clip := load(step_paths[kind]) as AudioStreamWAV
		if clip != null: streams[kind] = clip
	if not streams.has(kind): kind = "step"
	var level := (VR_STEP_DB if shell.vr_active else STEP_DB)+linear_to_db(step_rng.randf_range(0.96,1.04))
	var pitch := step_rng.randf_range(0.96,1.04)
	if is_instance_valid(step_voice): step_voice.stop()
	step_voice = effect(kind,at+Vector3(0,0.15,0),level,pitch,false)

func silence_steps():
	if is_instance_valid(step_voice): step_voice.stop()
	step_voice = null
	step_distance = 0
	last_walk_point = Vector2.INF

func silence():
	for source in effects: source.stop()
	room_tone.silence()
	silence_steps()

func _exit_tree():
	# stop() queues a mixer fade-out; dropping the Node alone does not retire
	# its playback. Drain two real mixer boundaries before releasing the
	# scene. This only runs on destruction, never on a menu change.
	for source in effects:
		if is_instance_valid(source):
			source.stop()
			source.stream = null
	room_tone.silence()
	streams.clear()
	var deadline := Time.get_ticks_msec()+100
	var previous := AudioServer.get_time_since_last_mix()
	var boundaries := 0
	while boundaries<2 and Time.get_ticks_msec()<deadline:
		OS.delay_msec(1)
		var current := AudioServer.get_time_since_last_mix()
		if current<previous: boundaries += 1
		previous = current

func _physics_process(delta):
	var enabled := active()
	var room = shell.world.conversation_room
	var speaking: bool = room.voice_playing()
	var recording: bool = room.voice_recording()
	if shell.mode!="world" or speaking or recording: silence_steps()
	duck = move_toward(duck,0.25 if speaking else 1.0,delta*3)
	var tone := ""
	if enabled and not speaking and not recording and shell.ui.game.game_mode.is_english():
		tone = room.audible_room_tone()
	room_tone.update(tone,self,delta)
	for name_value in ["Environment","Effects"]:
		var level: float = shell.ui.display_settings.environment_volume if name_value=="Environment" else shell.ui.display_settings.effects_volume
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(name_value),linear_to_db(maxf(0.0001,level*duck)))
	if not enabled: silence()
