extends RefCounted

const Job = preload("res://scripts/english/conversation/ai/SpeechJob.gd")
const CHECK_LINE := "I would like a coffee please."

static func work(cache: String) -> Dictionary:
	var engine = ClassDB.instantiate("AcademySpeech") if ClassDB.class_exists("AcademySpeech") else null
	if engine == null: return {"ok":false,"error":"library_missing"}
	var start := Time.get_ticks_usec()
	var files := Job.stage_voice(cache)
	var flags: int = engine.initialize(FileAccess.get_file_as_bytes(Job.MODELS+"/whisper.bin"),files[0],files[1],files[2])
	var load_ms := (Time.get_ticks_usec()-start)/1000.0
	if flags != 3: return {"ok":false,"error":"model_missing","flags":flags}
	var generation: int = engine.cancel()
	start = Time.get_ticks_usec()
	var voice: Dictionary = engine.generate(CHECK_LINE,1.0,generation)
	var synth_ms := (Time.get_ticks_usec()-start)/1000.0
	if not voice.has("pcm"): return {"ok":false,"error":"synthesis_failed"}
	var frames := wave_frames(voice.pcm)
	start = Time.get_ticks_usec()
	var text: String = engine.recognize(Job.downsample(frames,int(voice.rate)),generation)
	return {"ok":"coffee" in text.to_lower(),"samples":frames.size(),"load_ms":load_ms,"synthesis_ms":synth_ms,
		"recognition_ms":(Time.get_ticks_usec()-start)/1000.0}

static func wave_frames(pcm: PackedByteArray) -> PackedVector2Array:
	var frames := PackedVector2Array()
	frames.resize(floori(pcm.size()*0.5))
	for i in frames.size():
		var value := float(pcm.decode_s16(i*2))/32768.0
		frames[i] = Vector2(value,value)
	return frames
