extends "res://tests/test_helpers.gd"

# Spatial sound of SPŠSOL Academy – Angličtina (ServiceAudio): every clip in
# data/service_audio.json decodes to real PCM, footsteps come only from actual
# grounded walking in room 04 (not from teleports, standing, open UI or
# speech), the quiet station sounds of the conversation sets wait for silence
# and give way to dialogue at once, pause / focus loss / menu silence every
# source and destroying the scene releases all players.

func run():
	capture_directory = "res://docs/ui-review/zvuky/"
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	var audio = shell.service_audio
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/service_audio.json"))
	var ids: Array = manifest.clips.map(func(clip): return clip.id)
	check(ids.size()==15 and not ids.any(func(id): return id in ["rack","door","cable_on","disk","tester","switch_fan","power_on","ticket","code_run","step_raised"]),"Jen zvuky učebny 04 a VR panelu %s" % [ids])
	for clip in manifest.clips:
		var stream = load(clip.path)
		check(stream is AudioStreamWAV and stream.get_length()>=0.015,"Loaded actual sound "+clip.id)
		var playback = stream.instantiate_playback()
		playback.start()
		var nonzero := false
		for sample in playback.mix_audio(1.0,2048):
			if absf(sample.x)>0.0001: nonzero = true
		check(nonzero,"Decoded nonzero PCM "+clip.id)
		playback.stop()
	check(audio.effects.size()==4 and audio.streams.keys()==["step"],"Bounded shared spatial sources, other steps load lazily")
	check(audio.room_tone.player==null and audio.room_tone.streams.is_empty(),"No room-tone player or preload at startup")
	check(not audio.active(),"The main menu is silent")
	shell.enter_world("Konverzace v angličtině")
	await ticks(4)
	var player = shell.world.player
	var start_count := int(audio.played.get("step_carpet",0))
	player.position = Vector3(18.5,0.02,10.5)
	await walk_to(Vector3(15,0.02,10.5))
	check(int(audio.played.get("step_carpet",0))>start_count,"Actual grounded walking in the anteroom uses the carpet")
	check(audio.streams.has("step_carpet"),"The used step variant loaded on first use")
	start_count = int(audio.played.get("step_carpet",0))
	player.position = Vector3(18,0.02,12)
	await ticks(10)
	check(int(audio.played.get("step_carpet",0))==start_count,"Teleport and standing produce no steps")
	shell.pause_menu()
	Input.action_press("walk_forward")
	await ticks(20)
	Input.action_release("walk_forward")
	check(int(audio.played.get("step_carpet",0))==start_count,"Open UI produces no steps")
	check(audio.effects.all(func(source): return not source.playing),"Pause silences sources")
	shell.return_to_world()
	await ticks(2)
	shell.ui.save_preference("environment_volume",0.2)
	shell.ui.save_preference("effects_volume",0.4)
	await ticks(3)
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Environment"))),0.2),"Environment level")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))),0.4),"Effects level")
	shell.ui.save_preference("muted",true)
	check(AudioServer.is_bus_mute(0),"Master mute preserved")
	shell.ui.save_preference("muted",false)
	shell.ui.save_preference("environment_volume",1.0)
	shell.ui.save_preference("effects_volume",1.0)
	var talk = shell.ui.game.conversation
	talk.progress.intro_seen = true
	talk.progress.settings.autoplay = false
	var room = shell.world.conversation_room
	check(room.begin(talk.catalog.conversations[0].id,"learn",false,true),"Start an actual hotel scenario")
	await ticks(3)
	var tone = audio.room_tone
	check(tone.player==null and tone.current=="station_bell","A new station begins with silence")
	audio._physics_process(tone.FIRST_GAP)
	var shared: AudioStreamPlayer = tone.player
	check(is_instance_valid(shared) and shared.playing and shared.bus=="Environment","A quiet one-shot uses Environment")
	check(tone.streams.keys()==["station_bell"] and shared.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED,"Only the selected sound is imported and it does not loop")
	room.speak()
	check(shell.speech.playing and not shared.playing and shared.stream==null,"Manual dialogue immediately cancels the environment")
	audio._physics_process(tone.FIRST_GAP+1.0)
	check(not shared.playing and tone.current=="","Speech blocks even a due station event at maximum volume")
	for slow in [true,false]:
		shell.speech.stop_speech()
		audio._physics_process(tone.FIRST_GAP+1.0)
		check(shared.playing,"An event waits until quiet space after speech")
		room.speak(slow)
		check(shell.speech.playing and not shared.playing,"Slow or replayed dialogue has immediate priority")
	shell.speech.stop_speech()
	audio._physics_process(tone.FIRST_GAP+1.0)
	shell.feedback_audio.enqueue("ok")
	room.autoplay_line(room.speak.bind(false,false))
	check(not shared.playing and shell.feedback_audio.line_after_cue.is_valid(),"Prepared autoplay cancels the current event")
	audio._physics_process(tone.FIRST_GAP+1.0)
	check(not shared.playing,"No event while autoplay waits for feedback")
	shell.feedback_audio.silence()
	check(room.begin("CONV-AIRPORT-B1P-03","learn",false,true),"Select the security station")
	await ticks(3)
	audio._physics_process(tone.FIRST_GAP+1.0)
	check(shared==tone.player and shared.playing and tone.current=="station_tray","Security reuses one player for a different event")
	check(room.sets.hotel.process_mode==Node.PROCESS_MODE_DISABLED,"Hidden environment is disabled")
	shell.pause_menu()
	await ticks(3)
	check(not shared.playing and shared.stream==null,"Pause clears environment audio")
	shell.return_to_world()
	await ticks(3)
	check(not shared.playing and tone.remaining>0.0,"Returning from pause starts a new quiet gap")
	audio._physics_process(tone.FIRST_GAP+1.0)
	audio._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not audio.active() and not shared.playing,"Focus loss immediately cancels the event")
	audio._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	room.back_to_anteroom(true)
	audio._physics_process(tone.FIRST_GAP+1.0)
	check(not shared.playing and shared.stream==null,"Anteroom and the stage behind it stay silent")
	check(audio.get_children().filter(func(c): return c is AudioStreamPlayer3D).size()==4 and audio.get_children().filter(func(c): return c is AudioStreamPlayer).size()==2 and shared.max_polyphony==1,"Four effect voices, one shared station player and the feedback player %s" % [audio.get_children().map(func(c): return c.name)])
	audio.effect("step",player.global_position)
	check(audio.effects.any(func(source): return source.playing),"Actual spatial voice playing")
	shell.save_and_menu()
	await ticks(3)
	check(audio.effects.all(func(source): return not source.playing),"Menu has no lingering sound")
	var weak_audio: WeakRef = weakref(audio)
	shell.queue_free()
	await frames()
	check(weak_audio.get_ref()==null,"Scene cleanup releases all sources")
	print("SERVICE AUDIO: %d checks, %d failures; nonzero PCM and actual players, no claimed human listening" % [checks,failures])
	quit(1 if failures else 0)
