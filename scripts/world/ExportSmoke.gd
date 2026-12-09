extends RefCounted

# Export smoke check started with --export-smoke --test-world (packaged build
# evidence). `shell` is the GameShell. SPŠSOL Academy – Angličtina: the main
# menu comes first, then room 04, every conversation once in the examination.
static func export_smoke(shell):
	if "--test-world" not in OS.get_cmdline_user_args(): shell.get_tree().quit(2); return
	await shell.get_tree().process_frame
	var targets: Dictionary = shell.ui.ui_targets
	print("EXPORT_SMOKE menu=",shell.mode," page=",shell.ui.page)
	print("EXPORT_SMOKE game_version=",ProjectSettings.get_setting("application/config/version","neurčena"))
	print("EXPORT_SMOKE usability_menu=",targets.has("menu:primary") and targets.has("menu:controls") and targets.has("menu:study") and targets.has("menu:settings") and not targets.has("menu:intro"))
	shell.enter_world("Konverzace v angličtině")
	await shell.get_tree().process_frame
	var room = shell.world.conversation_room
	print("EXPORT_SMOKE world=",shell.mode," english=",shell.ui.game.game_mode.is_english()," inside=",room.contains_player())
	# Sealed room: no floor outside 04 accepts the player.
	var outside := [Vector3(19.6,0.02,5.5),Vector3(23.0,0.02,9.5),Vector3(4.0,0.02,3.0),Vector3(-3.0,0.02,12.0)]
	print("EXPORT_SMOKE sealed=",outside.all(func(point): return not room.walkable_point(point)))
	var ai_build: bool = OS.has_feature("academy_ai")
	var ai_runtime: bool = room.ai_native_available()
	print("EXPORT_SMOKE ai_feature=",ai_build," ai_runtime=",ai_runtime)
	if ai_build and "--ai-speech-smoke" in OS.get_cmdline_user_args():
		var probe = load("res://scripts/english/conversation/ai/SpeechNativeProbe.gd")
		var path := "user://academy_test_ai_export_%s" % OS.get_process_id()
		var measurement := {}
		var task_id := WorkerThreadPool.add_task(func(): measurement.merge(probe.work(path),true))
		while not WorkerThreadPool.is_task_completed(task_id): await shell.get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(task_id)
		print("EXPORT_SMOKE ai_speech=",measurement.get("ok",false)," ",JSON.stringify(measurement))
		if not measurement.get("ok",false):
			shell.get_tree().quit(3)
			return
	var talk=shell.ui.game.conversation
	# Every prerecorded line in both speeds is in the package and plays its full length.
	var clips=0
	for line in shell.speech.lines.values():
		for variant in ["normal","slow"]:
			var stream=load(line[variant])
			if not stream is AudioStreamMP3: continue
			# Short reactions can be under half a second.
			var seconds: float=stream.get_length()
			if seconds>0.0 and absf(seconds-float(line[variant+"_seconds"]))<0.01: clips+=1
	print("EXPORT_SMOKE speech_clips=",clips)
	print("EXPORT_SMOKE content_version=",talk.catalog.content_version)
	talk.progress.intro_seen=true
	var completed=0
	for item in talk.catalog.conversations:
		if not shell.start_conversation(item.id,"exam",false): continue
		for _turn in item.turns:
			# With a window the start and each move to another station fade (0.35 s) and
			# the cards wait for it, as for the player; headless switches at once
			# (tools/test_pico.py runs both).
			while room.transition_active: await shell.get_tree().process_frame
			# The fixture advances by one input interval before each independent click.
			# Spam and held buttons are exercised separately in conversation_world.
			room.last_press = Time.get_ticks_msec() - room.PRESS_GAP_MS
			for option in talk.current_turn().get("options",[]):
				if option.correct: room.interact("opt:"+option.id,talk.revision); break
		if talk.session.completed and talk.summary().score==item.turns.size(): completed+=1
	print("EXPORT_SMOKE conversation=",shell.ui.game.game_mode.is_english()," conversations=",talk.catalog.conversations.size()," completed=",completed)
	room.back_to_anteroom(true)
	shell.save_and_menu()
	await shell.get_tree().process_frame
	print("EXPORT_SMOKE return_menu=",shell.mode=="menu"," saved=",not shell.ui.game.unsaved)
	shell.get_tree().quit()
