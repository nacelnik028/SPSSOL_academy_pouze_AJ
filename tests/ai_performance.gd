extends SceneTree

# GPU run in Compatibility and the PICO visual profile. No headset or live API.
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const Saves = preload("res://scripts/progression/SaveManager.gd")
const Probe = preload("res://scripts/english/conversation/ai/SpeechNativeProbe.gd")
const Fixture = preload("res://tests/AiHttpFixture.gd")

var shell
var prefix: String
var clock_ms := 0.0
var reply_at := 0

func _init():
	prefix = "user://academy_test_ai_performance_%s" % OS.get_process_id()
	Saves.path_override = prefix+".json"
	Display.path_override = prefix+".cfg"
	Comfort.path_override = prefix+"_vr.cfg"
	var settings := Display.new()
	settings.vsync = false
	settings.fps_limit = 0
	settings.introduction_seen = true
	settings.save_settings()
	call_deferred("run")

func measure_until(finished: Callable, timeout_ms: float) -> Dictionary:
	var started := Time.get_ticks_usec()
	var previous := started
	var intervals: Array[float] = []
	while not finished.call() and clock_ms < timeout_ms:
		await process_frame
		var frame := Time.get_ticks_usec()
		intervals.append((frame-previous)/1000.0)
		previous = frame
		clock_ms = (frame-started)/1000.0
	var elapsed := clock_ms
	clock_ms = 0.0
	intervals.sort()
	if intervals.is_empty(): return {"elapsed_ms":elapsed,"samples":0}
	return {"elapsed_ms":elapsed,"samples":intervals.size(),"p50_ms":intervals[floori((intervals.size()-1)*0.5)],
		"p95_ms":intervals[floori((intervals.size()-1)*0.95)],"max_ms":intervals[-1],
		"over_13_9":intervals.filter(func(frame): return frame>13.9).size()}

func run():
	if not ClassDB.class_exists("AcademySpeech"):
		printerr("AI performance requires native Windows runtime")
		quit(1)
		return
	var boot := Time.get_ticks_usec()
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await process_frame
	var start_ms := (Time.get_ticks_usec()-boot)/1000.0
	shell.ui.apply_display_settings(Vector2i(1920,1080),false)
	shell.apply_vr_quality()
	shell.enter_world("Konverzace v angličtině")
	var room = shell.world.conversation_room
	var m = shell.ui.game.conversation
	room.ai_test_runtime = true
	var service = room.ai_service()
	var fake := Fixture.new()
	root.add_child(fake)
	service.client.settings.server = fake.start(m.catalog)
	service.client.settings.path = prefix+".ai.cfg"
	service.client.allow_loopback = true
	service.client.settings.enabled = true
	service.client.settings.agreed = true
	service.client.settings.class_code = "fixture"
	await service.client.check(m.catalog,true)
	var Speech = load("res://scripts/english/conversation/ai/SpeechInput.gd")
	var input = Speech.new()
	input.arena = service
	input.cache_path = prefix+".models"
	input.test_mode = true
	service.add_child(input)
	service.speech = input
	m.progress.settings.autoplay = false
	room.begin("CONV-RESTAURANT-B1P-02","ai",false,true)
	shell.return_to_world()
	for i in 6: await process_frame
	var warm := await measure_until(func(): return input.warm_flags>=0,10000)
	if input.warm_flags!=3: quit(2); return
	# The corpus comes from tools/build_speech_eval.py (Piper and ffmpeg) and is not in Git.
	if not FileAccess.file_exists("res://test-output/speech-eval/manifest.json"):
		printerr("AI performance needs test-output/speech-eval (python tools/build_speech_eval.py)")
		quit(5)
		return
	var corpus = JSON.parse_string(FileAccess.get_file_as_string("res://test-output/speech-eval/manifest.json"))
	var item: Dictionary = corpus.items.filter(func(row): return row.seconds>=3.5 and row.seconds<7.5)[0]
	var wave := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path("res://test-output/speech-eval/"+item.file))
	var pcm := Probe.wave_frames(wave.data)
	if not room.ai_press("bench"): quit(3); return
	input.rate = wave.mix_rate
	input.frames = pcm
	room.ai_release("bench")
	var recognition := await measure_until(func(): return m.session.phase=="ai_review",5000)
	if m.session.phase!="ai_review": quit(4); return
	fake.plan = [{"npc_reply":"Certainly. Would you like anything to drink with your meal?",
		"npc_reply_cs":"Jistě. Dáte si něco k pití?"}]
	m.progress.settings.autoplay = true
	m.ai_changed.connect(func():
		if reply_at==0 and not m.ai_run.rows.is_empty(): reply_at = Time.get_ticks_usec())
	var submitted := Time.get_ticks_usec()
	room.interact("ai:send")
	var reply := await measure_until(func(): return input.talking!=null and input.talking.playing,8000)
	var good: bool = input.talking!=null and input.talking.playing
	var report := {"ok":good,"start_ms":start_ms,"warm_after_scene_frames":warm,
		"recognition":recognition,"reply_until_first_voice":reply,"audio_seconds":item.seconds,
		"fixture_round_trip_ms":(reply_at-submitted)/1000.0,
		"after_reply_to_first_voice_ms":(Time.get_ticks_usec()-reply_at)/1000.0}
	var out := FileAccess.open("res://test-output/ai-deps/frame-times-ai.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"\t"))
	out.close()
	print("AI PERFORMANCE ",JSON.stringify(report))
	quit(0 if good else 1)
