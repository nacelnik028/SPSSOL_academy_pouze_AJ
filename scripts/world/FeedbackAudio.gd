extends AudioStreamPlayer

const PRIORITY := {"vr_hover":-2,"vr_key":-1,"ok":3,"retry":3,"submitted":3,"task_done":4,"finished":5}
const COOLDOWN_MS := {"vr_hover":140,"vr_key":65,"ok":180,"retry":180,"submitted":120,"task_done":450,"finished":750}

var shell
var streams := {}
var played := {}
var last_started := {}
var pending := ""
var pending_frame := -1
var pending_task_hand: XRController3D
var playing_kind := ""
var line_after_cue := Callable()

func _ready():
	bus = "Effects"
	volume_db = -6.0
	set_process(false)
	var game = shell.ui.game
	for source in [game,game.conversation]:
		source.feedback_event.connect(enqueue)

func _notification(what: int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED: silence()

func eligible(kind: String) -> bool:
	var settings = shell.ui.display_settings
	return not settings.muted and settings.volume>0 and settings.effects_volume>0 and (settings.answer_sounds or (kind!="ok" and kind!="retry"))

func enqueue(kind: String):
	if not PRIORITY.has(kind) or not shell.service_audio.active(): return
	var vr_results: bool = shell.vr_active and shell.xr_rig.settings.haptics and (kind=="task_done" or kind=="finished")
	if not eligible(kind) and not vr_results: return
	if Time.get_ticks_msec()-int(last_started.get(kind,-10000))<int(COOLDOWN_MS[kind]): return
	if pending!="" and int(PRIORITY[pending])>=int(PRIORITY[kind]): return
	pending = kind
	pending_task_hand = shell.xr_rig.interaction_hand if vr_results and kind=="task_done" else null
	pending_frame = Engine.get_process_frames()
	set_process(true)

func before_speech(line: Callable):
	if pending.begins_with("vr_"): pending = ""
	if playing and playing_kind.begins_with("vr_"): stop()
	if pending=="" and not playing: line.call()
	else: line_after_cue = line

func cancel_line():
	line_after_cue = Callable()

func silence():
	pending = ""
	pending_task_hand = null
	playing_kind = ""
	cancel_line()
	stop()
	set_process(false)

func _process(_delta: float):
	if not shell.service_audio.active():
		silence()
		return
	# Flush once the frame that produced the result has ended. The model and
	# the screen can publish several outcomes in that frame, but get one cue.
	if pending!="" and Engine.get_process_frames()>pending_frame:
		var kind := pending
		pending = ""
		var room = shell.world.conversation_room
		if not room.voice_playing() and not room.voice_recording():
			if kind=="task_done" and shell.vr_active and shell.xr_rig.task_haptic(pending_task_hand):
				last_started[kind] = Time.get_ticks_msec()
			if eligible(kind) and can_interrupt(kind):
				if not streams.has(kind): streams[kind] = load("res://assets/audio/service/"+kind+".wav")
				stop()
				stream = streams[kind]
				playing_kind = kind
				play()
				last_started[kind] = Time.get_ticks_msec()
				played[kind] = int(played.get(kind,0))+1
		pending_task_hand = null
	if pending=="" and not playing:
		var line := line_after_cue
		cancel_line()
		set_process(false)
		if line.is_valid(): line.call()

func can_interrupt(kind: String) -> bool:
	if not kind.begins_with("vr_"): return true
	return not line_after_cue.is_valid() and (not playing or int(PRIORITY.get(playing_kind,0))<=int(PRIORITY[kind]))

func _exit_tree():
	# ServiceAudio drains the mixer after its children leave the tree.
	silence()
	stream = null
	streams.clear()
