extends SceneTree

# Manual check of the runtime voice with the real AcademySpeech (AI edition
# runtime in ai_runtime/, not part of Test-All): only the voice is loaded
# (flag 2, no Whisper), sentences are generated at normal and slow speed and
# the time to the first sentence is printed. Models are staged into a test
# folder that is removed at the end.
#   <console exe> --headless --path . --script tests/runtime_voice_native.gd

const VOICE_SCRIPT := "res://scripts/english/conversation/ai/ConversationVoice.gd"
const LINE := "Good evening. A late arrival, Mr. Novák, costs £12.50 tonight. How can I help you?"

class Player:
	var started := 0
	var first_ms := -1
	var sentences: Array = []
	var voice
	func play_ready():
		while not voice.ready_audio.is_empty():
			var item: Dictionary = voice.ready_audio.pop_front()
			if first_ms < 0: first_ms = Time.get_ticks_msec()-started
			sentences.append(item)

var failures := 0

func check(ok: bool, caption: String):
	print(("OK   " if ok else "FAIL ")+caption)
	if not ok: failures += 1

func run_line(voice, player: Player, slow: bool) -> float:
	player.sentences.clear()
	player.first_ms = -1
	player.started = Time.get_ticks_msec()
	voice.speak("jenny",LINE,slow)
	var deadline := Time.get_ticks_msec()+60000
	while (voice.pending() or player.sentences.size() < 3) and Time.get_ticks_msec()<deadline:
		await process_frame
	var seconds := 0.0
	for item in player.sentences: seconds += float(item.seconds)
	return seconds

func _init():
	call_deferred("run")

func run():
	var Voice = load(VOICE_SCRIPT)
	if not Voice.native_present():
		print("RUNTIME VOICE NATIVE: AcademySpeech nebo modely chybí, test přeskočen")
		quit(0)
		return
	var cache := "user://academy_runtime_voice_native_%d" % OS.get_process_id()
	var voice = Voice.new()
	var player := Player.new()
	player.voice = voice
	voice.speech = player
	voice.cache_path = cache
	root.add_child(voice)
	var started := Time.get_ticks_msec()
	voice.warm()
	while voice.warm_flags < 0 and Time.get_ticks_msec()-started < 60000: await process_frame
	var warm_ms := Time.get_ticks_msec()-started
	check(voice.warm_flags == 2,"Jen hlas bez Whisperu: příznak %d, načtení %d ms" % [voice.warm_flags,warm_ms])
	var normal: float = await run_line(voice,player,false)
	check(player.sentences.size() == 3 and normal > 2.0,"Tři věty normálně: %.2f s zvuku, první věta za %d ms" % [normal,player.first_ms])
	var slow: float = await run_line(voice,player,true)
	check(player.sentences.size() == 3 and slow > normal*1.2,"Tři věty pomalu: %.2f s zvuku (%.2f×), první věta za %d ms" % [slow,slow/maxf(normal,0.01),player.first_ms])
	voice.queue_free()
	await process_frame
	var folder := DirAccess.open(cache)
	if folder != null:
		for file in folder.get_files(): DirAccess.remove_absolute(cache.path_join(file))
		DirAccess.remove_absolute(cache)
	print("RUNTIME VOICE NATIVE: %d failures" % failures)
	quit(1 if failures else 0)
