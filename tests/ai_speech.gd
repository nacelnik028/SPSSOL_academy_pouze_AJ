extends SceneTree

const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const InputSpeech = preload("res://scripts/english/conversation/ai/SpeechInput.gd")
const Jobs = preload("res://scripts/english/conversation/ai/SpeechJob.gd")
const CID := "CONV-RESTAURANT-B1P-02"

class FakeSpeech:
	var generation := 0
	func cancel() -> int:
		generation += 1
		return generation
	func recognize(_samples: PackedFloat32Array, _job: int) -> String:
		OS.delay_msec(40)
		return "I would like a green salad."
	func generate(_text: String, _speed: float, _job: int) -> Dictionary:
		return {}

var checks := 0
var failures := 0
var shell
var room
var model
var input
var ms := 0

func _init():
	var path := "user://academy_test_ai_speech_%s" % OS.get_process_id()
	Saves.path_override = path+".json"
	Display.path_override = path+".cfg"
	Comfort.path_override = path+"_vr.cfg"
	var display = Display.new()
	display.quality = "Úsporná"
	display.introduction_seen = true
	display.save_settings()
	call_deferred("run")

func check(value: bool, caption: String):
	checks += 1
	if not value:
		failures += 1
		print("FAIL ",caption)

func frames(count := 3):
	for i in count: await process_frame

func key(pressed: bool):
	var event := InputEventKey.new()
	event.keycode = KEY_V
	event.pressed = pressed
	root.push_input(event,true)

func fixture_line():
	input.frames.resize(16320)

func wait_phase(expected: String):
	var deadline := Time.get_ticks_msec()+1600
	while model.session.get("phase","")!=expected and Time.get_ticks_msec()<deadline: await process_frame

func run():
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.enter_world("Konverzace v angličtině")
	await frames()
	room = shell.world.conversation_room
	model = shell.ui.game.conversation
	shell.interact(room.boards.restaurant)
	await frames()
	check(not room.ai_native_available(),"Default build omits AI without runtime feature")
	check(not shell.conversation_screen.buttons.any(func(b): return b is Button and "Volný rozhovor s AI" in b.text),"Default mode list is offline")
	room.ai_test_runtime = true
	var service = room.ai_service()
	service.client.settings.path = Saves.path_override+".ai.cfg"
	service.client.settings.enabled = true
	service.client.settings.agreed = true
	service.client.settings.class_code = "fixture"
	service.client.ready_for_ai = true
	input = InputSpeech.new()
	input.arena = service
	input.test_mode = true
	input.time_fn = func(): return ms
	input.cache_path = Saves.path_override+".models"
	service.add_child(input)
	input.backend = FakeSpeech.new()
	input.warm_flags = 3
	service.speech = input
	model.progress.settings.autoplay = false
	check(room.begin(CID,"ai",true,true),"Real room starts AI")
	shell.open_conversation("dock")
	await frames()
	check(room.panel.options[0].action=="ai:record" and room.panel.options[0].visible,"3D push-to-talk")
	check(shell.conversation_screen.buttons.any(func(b): return b is Button and "Mluvit" in b.text),"PC push-to-talk")

	shell.return_to_world()
	var audio = shell.service_audio
	for tick in 3: await physics_frame
	audio._physics_process(audio.room_tone.FIRST_GAP+1.0)
	var room_tone := audio.room_tone.player as AudioStreamPlayer
	check(is_instance_valid(room_tone) and room_tone.playing and audio.room_tone.current=="station_crockery","The AI station uses the same quiet event")
	audio.moved(0.81)
	var step: AudioStreamPlayer3D = audio.step_voice
	check(is_instance_valid(step) and step.playing,"A world footstep is playing before the AI reply")
	var pcm := PackedByteArray()
	pcm.resize(8000)
	for i in 4000: pcm.encode_s16(i*2,roundi(500.0*sin(TAU*440.0*i/16000.0)))
	shell.feedback_audio.enqueue("vr_hover")
	input.ready_audio.append({"rate":16000,"pcm":pcm,"low":false,"seconds":0.25})
	input.play_next()
	check(room.voice_playing() and is_instance_valid(step) and not step.playing,"Starting the generated voice stops the footstep immediately")
	check(shell.feedback_audio.pending=="" and not shell.feedback_audio.playing,"Starting the generated voice clears any queued monitor tick")
	check(not room_tone.playing and room_tone.stream==null,"AI voice stops the event immediately")
	audio._physics_process(audio.room_tone.FIRST_GAP+1.0)
	check(not room_tone.playing,"No event during AI voice")
	var played: Dictionary = audio.played.duplicate()
	audio.moved(0.81)
	check(audio.played==played,"Movement while the AI voice is audible produces no step")
	input.interrupt()
	audio._physics_process(audio.room_tone.FIRST_GAP+1.0)
	check(room_tone.playing,"An event is running before push-to-talk")
	audio.moved(0.81)
	step = audio.step_voice
	shell.feedback_audio.enqueue("vr_key")
	key(true)
	check(model.session.phase=="ai_record","Key V starts")
	check(room.voice_recording() and is_instance_valid(step) and not step.playing,"Starting microphone capture stops the footstep immediately")
	check(not room_tone.playing and room_tone.stream==null,"Microphone capture immediately releases the room-tone stream")
	check(shell.feedback_audio.pending=="" and not shell.feedback_audio.playing,"Microphone capture immediately clears pending monitor audio")
	audio._physics_process(audio.room_tone.FIRST_GAP+1.0)
	check(not room_tone.playing,"Room tone stays silent throughout capture")
	played = audio.played.duplicate()
	audio.moved(0.81)
	check(audio.played==played,"Movement while recording produces no step")
	shell.open_conversation("dock")
	var revision: int = model.revision
	check(not room.ai_press("mouse",revision),"One owner while held")
	check(not room.ai_release("mouse"),"Other owner cannot release")
	fixture_line()
	key(false)
	check(model.session.phase=="ai_recognize","Release starts worker")
	await wait_phase("ai_review")
	check(model.ai_run.transcript=="I would like a green salad.","Transcript is reviewed before upload")
	check(service.client.request_count==0,"No network before confirmation")
	var original_turn: int = model.session.turn
	for attempt in 6:
		check(room.panel.retry_card.visible and room.panel.retry_card.action == "ai:again", "VR offers another recording")
		check(shell.conversation_screen.buttons.any(func(b): return b is Button and b.text == "Nahrát znovu"), "PC offers another recording")
		check(room.interact("ai:again") and model.ai_run.transcript == "", "Discard the previous transcript")
		check(room.ai_press("xr:1"), "Record the same turn again")
		fixture_line()
		check(room.ai_release("xr:1"), "Release the new recording")
		await wait_phase("ai_review")
		check(model.session.phase == "ai_review" and model.session.turn == original_turn and model.ai_run.rows.is_empty(), "Repeat %d stays on the same turn" % (attempt+1))
	check(service.client.request_count==0,"Repeated recording sends nothing before confirmation")
	room.interact("ai:write")
	await frames()
	check(shell.conversation_screen.answer_field.text==model.ai_run.transcript,"Editable transcript prefilled")
	model.change_ai_phase("question")
	shell.open_conversation("dock")
	var media_generation: int = input.generation
	check(room.interact("translate") and input.generation == media_generation,"Translation keeps character audio running")
	check(room.interact("ai:full") and input.generation == media_generation,"Opening the panel keeps character audio running")
	shell.open_conversation("dock")

	check(room.ai_press("mouse"),"Pointer press")
	fixture_line()
	ms += 15000
	await wait_phase("ai_review")
	check(input.press_source=="" and model.session.phase=="ai_review","15-second hard limit")
	model.change_ai_phase("question")
	room.ai_press("mouse")
	fixture_line()
	shell.set_mode("pause")
	check(model.session.phase=="question" and input.frames.is_empty() and input.press_source=="","Pause clears recording")
	shell.open_conversation("dock")
	room.ai_press("mouse")
	fixture_line()
	room.ai_release("mouse")
	check(model.session.phase=="ai_recognize","Recognition is in flight")
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await create_timer(0.12).timeout
	check(model.session.phase=="question","Focus loss discards stale recognition result")

	input.denied = true
	room.refresh(true)
	shell.open_conversation("dock")
	check(not room.panel.options[0].visible and room.panel.options[1].visible,"Missing mic leaves writing in the room")
	check(not shell.conversation_screen.buttons.any(func(b): return b is Button and "Mluvit" in b.text),"Missing mic hides PC action")
	input.denied = false
	input.test_requires_permission = true
	check(room.ai_press("xr:1") and model.session.phase=="ai_permission","Permission asked on first hold")
	input.permission_result(InputSpeech.PERMISSION,false)
	check(not input.available() and model.session.phase=="question","Refused microphone stays hidden")
	input.denied = false
	input.test_requires_permission = false
	room.ai_press("xr:1")
	fixture_line()
	check(not room.ai_release("xr:2"),"Other XR hand cannot release")
	var rig = load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell = shell
	shell.xr_rig = rig
	shell.world.player.add_child(rig)
	rig.teleport_to(room.student_position())
	check(input.press_source=="" and model.session.phase=="question","Teleport cancels the recording")
	room.ai_press("xr:1")
	fixture_line()
	room.cancel()
	check(input.frames.is_empty() and not model.active(),"Leaving cancels and discards samples")
	var wave := PackedVector2Array()
	for i in 480: wave.append(Vector2(0.4,0.2))
	var down := Jobs.downsample(wave,48000)
	check(down.size()==160 and is_equal_approx(down[80],0.3),"Downsample stereo 48kHz to mono 16kHz")
	check(not FileAccess.file_exists(input.cache_path) and not DirAccess.dir_exists_absolute(input.cache_path),"Recorder wrote no files")
	print("AI SPEECH: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
