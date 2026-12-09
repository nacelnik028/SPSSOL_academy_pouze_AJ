extends SceneTree

const Job = preload("res://scripts/english/conversation/ai/SpeechJob.gd")
const Probe = preload("res://scripts/english/conversation/ai/SpeechNativeProbe.gd")

func _init():
	call_deferred("run")

func run():
	var cache := "user://academy_test_ai_native_%s" % OS.get_process_id()
	if not ClassDB.class_exists("AcademySpeech"):
		print("AI NATIVE FAIL: runtime not installed")
		quit(1)
		return
	var smoke: Dictionary = Probe.work(cache)
	print("AI NATIVE SMOKE ",JSON.stringify(smoke))
	if not smoke.ok:
		quit(1)
		return
	var manifest := "res://test-output/speech-eval/manifest.json"
	if not FileAccess.file_exists(manifest):
		quit()
		return
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	var engine = ClassDB.instantiate("AcademySpeech")
	var assets := Job.stage_voice(cache)
	var flags: int = engine.initialize(FileAccess.get_file_as_bytes(Job.MODELS+"/whisper.bin"),assets[0],assets[1],assets[2])
	if flags!=3: quit(1); return
	var generation: int = engine.cancel()
	var report := []
	for row in src.items:
		var path := manifest.get_base_dir().path_join(row.file)
		var wave := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(path))
		if wave==null or wave.stereo or wave.mix_rate!=16000: quit(1); return
		var frames := Probe.wave_frames(wave.data)
		var samples := Job.downsample(frames,16000)
		var started := Time.get_ticks_usec()
		var response: String = engine.recognize(samples,generation)
		report.append({"file":row.file,"text":response,"ms":(Time.get_ticks_usec()-started)/1000.0})
	var output := FileAccess.open(manifest.get_base_dir().path_join("native-transcripts.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify({"smoke":smoke,"rows":report}))
	output.close()
	print("AI NATIVE CORPUS ",report.size())
	quit()
