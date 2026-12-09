extends AudioStreamPlayer

# Pre-generated offline voices of the conversation characters
# (tools/build_conversation_audio.py → data/english/conversation_audio.json,
# assets/audio/conversation/*.mp3). Looked up by voice and exact text; the text
# works without sound. A pause, lost focus, leaving the room and a new line all
# stop the speech (GameShell, ConversationRoom).
# A line without a clip (changed by the teacher in obsah/04-konverzace) is
# spoken at runtime in the AI edition (ai/ConversationVoice.gd, sentence by
# sentence); elsewhere it stays text and mouth movement only.

const MAPPING := "res://data/english/conversation_audio.json"
const SpeechBus = preload("res://scripts/core/SpeechBus.gd")
const RUNTIME_SCRIPT := "res://scripts/english/conversation/ai/ConversationVoice.gd"
const RUNTIME := "runtime"
const RUNTIME_BUS := "ConversationRuntimeVoice"
const LOW_PITCH := 0.86
var shell
# Manifest parsed on first use (first line in 04), not at game start.
var loaded_lines: Dictionary = {}
var manifest_read := false
var lines: Dictionary:
	get:
		if not manifest_read: read_manifest()
		return loaded_lines
var line_id := ""
var generation := 0
var load_ms := 0.0
# Lines of the current catalogue without a clip (voice|text → true).
var missing: Dictionary = {}
var missing_catalog = null
var runtime = null
var pitch: AudioEffectPitchShift

func _ready():
	bus = SpeechBus.ensure()
	volume_db = -2.0
	finished.connect(play_ready)

func read_manifest():
	manifest_read = true
	var started := Time.get_ticks_usec()
	var parsed = JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text(MAPPING)) if FileAccess.file_exists(MAPPING) else null
	if parsed is Dictionary:
		for line in parsed.get("lines",[]): loaded_lines[key(str(line.voice),str(line.text))] = line
	load_ms = (Time.get_ticks_usec()-started)/1000.0

static func key(voice: String, text: String) -> String:
	return voice+"|"+text

func has_line(voice: String, text: String) -> bool:
	return lines.has(key(voice,text))

# Every question and reaction to a correct answer in every card variant, as
# tools/build_conversation_audio.py voices them, that has no clip.
func lines_without_clip(catalog: Dictionary) -> Dictionary:
	var found := {}
	var characters: Dictionary = catalog.get("characters",{})
	for conv in catalog.get("conversations",[]):
		for variant in conv.get("variants",[]):
			for turn in conv.get("turns",[]):
				var voice := str(characters.get(str(turn.get("speaker",conv.character)),{}).get("voice","jenny"))
				var reaction := ""
				for option in turn.get("options",[]):
					if option.get("correct",false): reaction = str(option.get("reaction",""))
				for text in [str(turn.get("npc","")).format(variant),reaction.format(variant)]:
					if not text.is_empty() and not has_line(voice,text): found[key(voice,text)] = true
	return found

# Before a conversation (selection, start, „Načíst obsah znovu“): counts the
# lines without a clip and, only when there are some, loads the runtime voice
# in the background. Returns their number.
func prepare_runtime(catalog: Dictionary) -> int:
	if not is_same(catalog,missing_catalog):
		missing_catalog = catalog
		missing = lines_without_clip(catalog)
	if missing.is_empty(): return 0
	var voice = runtime_voice()
	if voice != null: voice.warm()
	return missing.size()

# The runtime voice node, only in the AI edition (force = tests with a fake backend).
func runtime_voice(force := false):
	if runtime == null and ResourceLoader.exists(RUNTIME_SCRIPT):
		var script = load(RUNTIME_SCRIPT)
		if force or script.enabled():
			runtime = script.new()
			runtime.speech = self
			add_child(runtime)
	return runtime

func runtime_available() -> bool:
	var voice = runtime_voice()
	return voice != null and voice.available()

func runtime_pending() -> bool:
	return runtime != null and runtime.pending()

# Plays the line; returns its length in seconds (0 = no recording; with the
# runtime voice line_id is RUNTIME and the sentences follow when ready).
func say(voice: String, text: String, slow := false) -> float:
	if is_instance_valid(shell) and is_instance_valid(shell.world): shell.world.conversation_room.silence_room_tone()
	stop_speech()
	var line: Dictionary = lines.get(key(voice,text),{})
	if line.is_empty():
		var runtime_voice_node = runtime_voice()
		if runtime_voice_node != null and runtime_voice_node.speak(voice,text,slow): line_id = RUNTIME
		return 0.0
	var clip = load(line.slow if slow else line.normal)
	if clip == null: return 0.0
	bus = SpeechBus.ensure()
	stream = clip
	line_id = line.id
	play()
	return clip.get_length()

# Next generated sentence of the runtime voice (also after the previous one).
func play_ready():
	if runtime == null or runtime.ready_audio.is_empty() or playing or line_id != RUNTIME: return
	if not SpeechBus.audible():
		runtime.ready_audio.clear()
		return
	var sentence: Dictionary = runtime.ready_audio.pop_front()
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = int(sentence.rate)
	wave.data = sentence.pcm
	bus = runtime_bus(bool(sentence.get("low",false)))
	stream = wave
	play()
	if is_instance_valid(shell) and is_instance_valid(shell.world): shell.world.conversation_room.runtime_line_played(float(sentence.get("seconds",0.0)))

# Male characters (jenny_low) are lowered like their clips, the tempo stays.
func runtime_bus(low: bool) -> String:
	var index := AudioServer.get_bus_index(RUNTIME_BUS)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count-1
		AudioServer.set_bus_name(index,RUNTIME_BUS)
		AudioServer.set_bus_send(index,SpeechBus.ensure())
		pitch = AudioEffectPitchShift.new()
		pitch.pitch_scale = LOW_PITCH
		AudioServer.add_bus_effect(index,pitch)
	AudioServer.set_bus_effect_enabled(index,0,low)
	return RUNTIME_BUS

func stop_speech():
	generation += 1
	line_id = ""
	if runtime != null: runtime.stop()
	if playing: stop()

func _process(_delta):
	if (playing or runtime_pending()) and (shell == null or not shell.ui.game.game_mode.is_english() or not shell.ui.game.conversation.active()): stop_speech()

func _exit_tree():
	var index := AudioServer.get_bus_index(RUNTIME_BUS)
	if index >= 0: AudioServer.remove_bus(index)
