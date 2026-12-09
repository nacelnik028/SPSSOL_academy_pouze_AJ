extends Node

# Runtime voice of the AI edition for character lines without a pre-generated
# clip: a line the teacher changed or a new conversation (obsah/04-konverzace).
# ConversationSpeech creates this node only when the catalogue has such a line.
# The native AcademySpeech is loaded in the background with the voice only (an
# empty Whisper model, initialize() flag 2) in its own instance, apart from the
# AI conversation (SpeechInput). Sentences are synthesised one by one on a
# worker thread and ConversationSpeech plays them. The generated sound is never
# written anywhere; only the model files are staged like in the AI edition
# (SpeechJob.stage_voice). The standard export leaves this folder out.

const Job = preload("res://scripts/english/conversation/ai/SpeechJob.gd")
const SLOW_SPEED := 0.67          # clips: Piper length_scale 1.5
const LOW_VOICE := "jenny_low"    # male characters, pitch 0.86 (ConversationSpeech)
const MAX_SENTENCE := 300         # AcademySpeech.generate() limit

var speech                        # ConversationSpeech
var backend
var test_backend = null           # tests: a fake AcademySpeech (no models, no staging)
var warm_flags := -1              # -1 = not loaded; else AcademySpeech.initialize() flags
var cache_path := Job.CACHE
var waiting: Array = []
var descriptor: Dictionary = {}
var work: RefCounted
var current_id := -1
var ready_audio: Array = []
var generation := 0
var requested: Array = []         # tests: [text, speed, low] of every sentence job
var timings: Array = []           # last jobs: queued/started/done ticks (ContentDeviceAudit)

static func enabled() -> bool:
	return OS.has_feature("academy_ai") or (OS.has_feature("editor") and "--ai-dev" in OS.get_cmdline_user_args())

static func native_present() -> bool:
	if not ClassDB.class_exists("AcademySpeech"): return false
	for file in Job.TTS_FILES:
		if not FileAccess.file_exists(Job.MODELS.path_join(file)): return false
	return true

func _ready():
	set_process(false)

func available() -> bool:
	if warm_flags >= 0 and not (warm_flags & 2): return false
	return test_backend != null or native_present()

func loaded() -> bool:
	return warm_flags >= 0 and bool(warm_flags & 2)

# Loads the voice in the background (once).
func warm():
	if warm_flags >= 0 or not available(): return
	if descriptor.get("kind","") == "warm_voice" or waiting.any(func(job): return job.kind == "warm_voice"): return
	ensure_backend()
	waiting.push_front({"kind":"warm_voice","cache":cache_path,"stage":test_backend == null,"queued_ms":Time.get_ticks_msec()})
	pump()

func ensure_backend():
	if backend != null: return
	backend = test_backend if test_backend != null else ClassDB.instantiate("AcademySpeech")
	# The native job counter starts at 0; keep this one in step with it.
	generation = backend.cancel()

# Queues the line sentence by sentence; false = no runtime voice.
func speak(voice: String, text: String, slow: bool) -> bool:
	if not available() or text.strip_edges().is_empty(): return false
	warm()
	var low := voice == LOW_VOICE
	for sentence in sentences(text):
		var job := {"kind":"speak","text":sentence,"low":low,"speed":SLOW_SPEED if slow else 1.0,"generation":generation,
			"queued_ms":Time.get_ticks_msec()}
		requested.append([sentence,job.speed,low])
		waiting.append(job)
	pump()
	return true

func pending() -> bool:
	# A cancelled sentence may still finish on the worker thread; it is dropped.
	var running: bool = descriptor.get("kind","") == "speak" and descriptor.get("generation",-1) == generation
	return not ready_audio.is_empty() or running or waiting.any(func(job): return job.kind == "speak")

func stop():
	ready_audio.clear()
	waiting = waiting.filter(func(job): return job.kind != "speak")
	if backend != null: generation = backend.cancel()
	else: generation += 1

# Sentences for the voice: a full stop inside a number (£12.50) or after
# Mr/Mrs/Dr does not split; a sentence over the native limit is split at commas.
static func sentences(text: String) -> PackedStringArray:
	var pieces := PackedStringArray()
	var boundary := RegEx.create_from_string("[.!?]+[\"'’”)]*(?:\\s+|$)")
	var abbreviation := RegEx.create_from_string("(?i)(?:^|\\s)(?:mr|mrs|ms|dr|st|no|approx)\\.$")
	var start := 0
	for found in boundary.search_all(text):
		var piece := text.substr(start,found.get_end()-start).strip_edges()
		start = found.get_end()
		if piece.is_empty(): continue
		var last := pieces.size()-1
		if last >= 0 and abbreviation.search(pieces[last]) != null: pieces.set(last,pieces[last]+" "+piece)
		else: pieces.append(piece)
	var rest := text.substr(start).strip_edges()
	if not rest.is_empty(): pieces.append(rest)
	var out := PackedStringArray()
	for piece in pieces:
		var left := piece
		while left.length() > MAX_SENTENCE:
			var cut := left.rfind(", ",MAX_SENTENCE-1)
			if cut <= 0: cut = left.rfind(" ",MAX_SENTENCE-1)
			if cut <= 0: cut = MAX_SENTENCE-1
			out.append(left.substr(0,cut+1).strip_edges())
			left = left.substr(cut+1).strip_edges()
		if not left.is_empty(): out.append(left)
	return out

func pump():
	if current_id >= 0 or waiting.is_empty(): return
	descriptor = waiting.pop_front()
	work = Job.new()
	work.backend = backend
	current_id = WorkerThreadPool.add_task(work.execute.bind(descriptor),false,"Conversation voice "+descriptor.kind)
	set_process(true)

func _process(_delta):
	if current_id >= 0 and WorkerThreadPool.is_task_completed(current_id):
		WorkerThreadPool.wait_for_task_completion(current_id)
		var response: Dictionary = work.result
		var job := descriptor
		descriptor = {}
		work = null
		current_id = -1
		timings.append({"kind":job.kind,"chars":str(job.get("text","")).length(),"queued":int(job.get("queued_ms",-1)),
			"started":float(response.get("started_ms",-1.0)),"elapsed":float(response.get("elapsed_ms",-1.0)),"done":Time.get_ticks_msec(),
			"kept":job.kind != "speak" or job.generation == generation})
		if timings.size() > 32: timings.pop_front()
		if job.kind == "warm_voice":
			warm_flags = int(response.get("flags",0))
			if not loaded(): waiting.clear()
		elif job.generation == generation and response.has("pcm"):
			response.low = job.low
			ready_audio.append(response)
			if is_instance_valid(speech): speech.play_ready()
		pump()
	if current_id < 0: set_process(false)

func _exit_tree():
	if backend != null: backend.cancel()
	if current_id >= 0:
		WorkerThreadPool.wait_for_task_completion(current_id)
		current_id = -1
