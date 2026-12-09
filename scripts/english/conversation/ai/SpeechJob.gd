extends RefCounted

const RATE := 16000
const MODELS := "res://ai_runtime/models"
const CACHE := "user://ai_speech_models-v2"
const TTS_FILES := {"jenny.onnx":18652766,"lexicon.txt":6242876,"tokens.txt":1008}

var backend
var result: Dictionary = {}

func execute(work: Dictionary):
	var started := Time.get_ticks_usec()
	match work.kind:
		"warm":
			var paths := stage_voice(work.cache)
			result.flags = backend.initialize(FileAccess.get_file_as_bytes(MODELS+"/whisper.bin"),paths[0],paths[1],paths[2])
		"warm_voice":
			# Runtime voice of scenario lines (ConversationVoice): no Whisper model.
			var voice := stage_voice(work.cache) if work.get("stage",true) else PackedStringArray(["","",""])
			result.flags = backend.initialize(PackedByteArray(),voice[0],voice[1],voice[2])
		"recognize":
			var samples := downsample(work.frames,int(work.rate))
			result.text = backend.recognize(samples,int(work.generation)) if not samples.is_empty() else ""
		"speak":
			result = backend.generate(work.text,float(work.speed),int(work.generation))
	result.elapsed_ms = (Time.get_ticks_usec()-started)/1000.0
	result.started_ms = started/1000.0

static func stage_voice(directory: String) -> PackedStringArray:
	var paths := PackedStringArray(["","",""])
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK: return paths
	var i := 0
	for file in TTS_FILES:
		var target := directory.path_join(file)
		var src := FileAccess.open(MODELS.path_join(file),FileAccess.READ)
		if src == null or src.get_length() != TTS_FILES[file]: return PackedStringArray(["","",""])
		var cached := FileAccess.open(target,FileAccess.READ) if FileAccess.file_exists(target) else null
		var existing: bool = cached != null and cached.get_length() == src.get_length()
		if cached != null: cached.close()
		if not existing:
			# Only model assets are materialised for ONNX Runtime. PCM never enters this path.
			# Per thread: the AI conversation and the runtime voice may stage at the same time.
			var part := "%s.%s.%s.tmp" % [target,OS.get_process_id(),OS.get_thread_caller_id()]
			var dst := FileAccess.open(part,FileAccess.WRITE)
			if dst == null: return PackedStringArray(["","",""])
			while src.get_position()<src.get_length():
				dst.store_buffer(src.get_buffer(mini(1<<20,src.get_length()-src.get_position())))
			var error := dst.get_error()
			dst.close()
			if error != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(part),ProjectSettings.globalize_path(target)) != OK:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(part))
				return PackedStringArray(["","",""])
		paths[i] = ProjectSettings.globalize_path(target)
		i += 1
	return paths

static func downsample(frames: PackedVector2Array, rate: int) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	if rate<=0 or frames.is_empty(): return output
	var ratio := float(rate)/RATE
	output.resize(mini(int(frames.size()/ratio),15*RATE))
	for at in output.size():
		var start := at*ratio
		var end := (at+1)*ratio
		var from := floori(start)
		var to := mini(ceili(end),frames.size())
		var sum := 0.0
		for i in range(from,to):
			var frame := frames[i]
			var portion := minf(end,i+1)-maxf(start,i)
			sum += (frame.x+frame.y)*0.5*portion
		output[at] = clampf(sum/ratio,-1.0,1.0)
	return output
