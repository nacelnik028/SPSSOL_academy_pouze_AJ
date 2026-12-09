extends Node

const Job = preload("res://scripts/english/conversation/ai/SpeechJob.gd")
const SpeechBus = preload("res://scripts/core/SpeechBus.gd")
const PERMISSION := "android.permission.RECORD_AUDIO"
const MIC_BUS := "ConversationMic"
const VOICE_BUS := "ConversationAiVoice"
const MAX_MS := 15000
const MIN_MS := 200

var arena
var backend
var warm_flags := -1
var work: RefCounted
var descriptor: Dictionary = {}
var current_id := -1
var waiting: Array = []
var generation := 0
var press_source := ""
var begin_ms := 0
var rate := 0
var frames := PackedVector2Array()
var denied := false
var permission_pending := false
var capture: AudioEffectCapture
var recording: AudioStreamPlayer
var talking: AudioStreamPlayer
var pitch: AudioEffectPitchShift
var ready_audio: Array = []
var last_meter := 0
var time_fn := Time.get_ticks_msec
var cache_path := Job.CACHE
var test_mode := false
var test_requires_permission := false

func _ready():
	if ClassDB.class_exists("AcademySpeech"): backend = ClassDB.instantiate("AcademySpeech")
	get_tree().on_request_permissions_result.connect(permission_result)
	set_process(false)

func available() -> bool:
	if denied or warm_flags>=0 and not (warm_flags&1): return false
	if test_mode: return true
	if backend == null: return false
	if OS.has_feature("android"): return true
	for device in AudioServer.get_input_device_list():
		if device != "Default": return true
	return false

func warm():
	if backend == null or warm_flags>=0 or descriptor.get("kind","")=="warm": return
	queue({"kind":"warm","cache":cache_path})

func queue(job: Dictionary):
	waiting.append(job)
	pump()

func pump():
	if current_id>=0 or waiting.is_empty(): return
	descriptor = waiting.pop_front()
	work = Job.new()
	work.backend = backend
	current_id = WorkerThreadPool.add_task(work.execute.bind(descriptor),false,"Conversation "+descriptor.kind)
	set_process(true)

func prepare_capture():
	if capture != null: return
	AudioServer.add_bus()
	var index := AudioServer.bus_count-1
	AudioServer.set_bus_name(index,MIC_BUS)
	AudioServer.set_bus_volume_db(index,-80.0)
	capture = AudioEffectCapture.new()
	capture.buffer_length = 0.7
	AudioServer.add_bus_effect(index,capture)
	recording = AudioStreamPlayer.new()
	recording.stream = AudioStreamMicrophone.new()
	recording.bus = MIC_BUS
	add_child(recording)

func press(source: String) -> bool:
	if not press_source.is_empty() or permission_pending or not available(): return false
	if test_requires_permission or OS.has_feature("android") and not PERMISSION in OS.get_granted_permissions():
		permission_pending = true
		arena.speech_phase("ai_permission")
		if not test_mode and OS.request_permissions(): permission_result(PERMISSION,true)
		return true
	interrupt()
	arena.room.silence_footsteps()
	arena.room.silence_room_tone()
	arena.room.stop_feedback()
	press_source = source
	begin_ms = time_fn.call()
	last_meter = begin_ms-100
	rate = int(AudioServer.get_mix_rate()) if not test_mode else 48000
	if not test_mode:
		prepare_capture()
		capture.clear_buffer()
		recording.play()
	set_process(true)
	arena.speech_phase("ai_record")
	return true

func read_capture():
	if capture == null: return
	var count := mini(capture.get_frames_available(),rate*15-frames.size())
	if count <= 0: return
	var buffer := capture.get_buffer(count)
	frames.append_array(buffer)
	if time_fn.call()-last_meter>=100:
		last_meter = time_fn.call()
		var sum := 0.0
		for sample in buffer: sum += sample.length_squared()*0.5
		arena.room.ai_level(clampf(sqrt(sum/maxi(buffer.size(),1))*6.0,0.0,1.0))

func release(source: String) -> bool:
	if press_source.is_empty() or source != press_source: return false
	read_capture()
	var missing := not test_mode and frames.is_empty() and int(time_fn.call())-begin_ms>=900
	stop_capture()
	if missing: denied = true
	if frames.size()<int(rate*MIN_MS/1000.0):
		frames.clear()
		arena.got_text("")
		return true
	var recording_frames := frames
	frames = PackedVector2Array()
	arena.speech_phase("ai_recognize")
	queue({"kind":"recognize","rate":rate,"frames":recording_frames,"generation":generation})
	return true

func stop_capture():
	press_source = ""
	if recording != null:
		recording.stop()
		capture.clear_buffer()

func permission_result(name: String, granted: bool):
	if name!=PERMISSION: return
	permission_pending = false
	denied = not granted
	if granted: test_requires_permission = false
	if arena.room.manager().ai_active() and arena.room.manager().session.phase=="ai_permission": arena.speech_phase("question")
	else: arena.changed()

func say(text: String, low: bool, slow: bool):
	arena.room.silence_room_tone()
	if backend == null or warm_flags>=0 and not (warm_flags&2):
		arena.unavailable_voice()
		return
	var segments := RegEx.create_from_string("[^.!?]+[.!?]*").search_all(text)
	for sentence in segments:
		var line := sentence.get_string().strip_edges()
		if not line.is_empty():
			queue({"kind":"speak","text":line,"low":low,"speed":0.67 if slow else 1.0,"generation":generation})

func voice_pending() -> bool:
	return not ready_audio.is_empty() or (descriptor.get("kind","")=="speak" and descriptor.get("generation",-1)==generation) or waiting.any(func(job): return job.kind=="speak")

func play_next():
	if ready_audio.is_empty() or talking!=null and talking.playing: return
	if not SpeechBus.audible():
		ready_audio.clear()
		return
	if talking == null:
		SpeechBus.ensure()
		AudioServer.add_bus()
		var index := AudioServer.bus_count-1
		AudioServer.set_bus_name(index,VOICE_BUS)
		AudioServer.set_bus_send(index,SpeechBus.NAME)
		pitch = AudioEffectPitchShift.new()
		AudioServer.add_bus_effect(index,pitch)
		talking = AudioStreamPlayer.new()
		talking.bus = VOICE_BUS
		talking.finished.connect(play_next)
		add_child(talking)
	var sentence: Dictionary = ready_audio.pop_front()
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sentence.rate
	stream.data = sentence.pcm
	pitch.pitch_scale = 0.86 if sentence.low else 1.0
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(VOICE_BUS),0,sentence.low)
	talking.stream = stream
	arena.room.silence_footsteps()
	arena.room.silence_room_tone()
	arena.room.stop_feedback()
	talking.play()
	arena.played(float(sentence.seconds))

func interrupt():
	var was_input: bool = not press_source.is_empty() or descriptor.get("kind","")=="recognize" or permission_pending
	stop_capture()
	frames.clear()
	waiting.clear()
	ready_audio.clear()
	if talking != null:
		talking.stop()
		talking.stream = null
	if backend != null: generation = backend.cancel()
	if was_input and arena.room.manager().ai_active() and arena.room.manager().session.phase in ["ai_record","ai_recognize","ai_permission"]:
		arena.speech_phase("question")

func _process(_delta):
	if not press_source.is_empty():
		read_capture()
		if time_fn.call()-begin_ms >= MAX_MS or frames.size() >= rate*15: release(press_source)
	if current_id>=0 and WorkerThreadPool.is_task_completed(current_id):
		WorkerThreadPool.wait_for_task_completion(current_id)
		var response: Dictionary = work.result
		var job := descriptor
		descriptor = {}
		work = null
		current_id = -1
		if job.kind=="warm":
			warm_flags = response.get("flags",0)
			arena.changed()
		elif job.generation==generation:
			if job.kind=="recognize": arena.got_text(str(response.get("text","")))
			elif response.has("pcm"):
				response.low = job.low
				ready_audio.append(response)
				play_next()
			else: arena.unavailable_voice()
		pump()
	if current_id<0 and press_source.is_empty(): set_process(false)

func _exit_tree():
	if backend != null: backend.cancel()
	if current_id>=0:
		WorkerThreadPool.wait_for_task_completion(current_id)
		current_id = -1
	for name in [VOICE_BUS,MIC_BUS]:
		var index := AudioServer.get_bus_index(name)
		if index>=0: AudioServer.remove_bus(index)
