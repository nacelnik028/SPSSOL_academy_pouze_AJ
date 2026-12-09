extends "res://tests/test_helpers.gd"

# Answer feedback sounds of room 04 (FeedbackAudio): one non-spatial player,
# clips load on first use, one sound per accepted answer (PC panel, own
# answers, the exam's neutral confirmation), the reaction line waits for the
# cue, the VR monitor toggle and haptics, muting, priorities, pause and focus.

var audio

func expect(before: Dictionary, kind: String, description: String, allow_hover := false):
	await frames(4)
	var expected := before.duplicate()
	if kind!="": expected[kind] = int(expected.get(kind,0))+1
	if allow_hover and audio.played.has("vr_hover"): expected.vr_hover = audio.played.vr_hover
	check(audio.played==expected,description+" / očekáváno "+str(expected)+", skutečnost "+str(audio.played))

func reply(correct: bool) -> Button:
	var talk = shell.ui.game.conversation
	for choice in talk.choices():
		if bool(talk.option(choice.id).correct)!=correct: continue
		for candidate in shell.conversation_screen.buttons:
			if candidate is Button and candidate.theme_type_variation=="ReplyButton" and candidate.text.ends_with(choice.text): return candidate
	check(false,"Skutečné tlačítko odpovědi na PC panelu")
	return null

func clips():
	check(audio is AudioStreamPlayer and audio.bus=="Effects","Jeden neprostorový přehrávač na sběrnici efektů")
	check(shell.service_audio.get_children().filter(func(c): return c is AudioStreamPlayer3D).size()==4 and audio.get_parent()==shell.service_audio and audio.max_polyphony==1,"Rozpočet zdrojů: 4 prostorové a 1 neprostorový %s" % [shell.service_audio.get_children().map(func(c): return c.name)])
	check(audio.streams.is_empty() and not audio.is_processing(),"Klipy se nenačítají ani neobsluhují při startu")
	var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://data/service_audio.json"))
	var missing: Array = audio.PRIORITY.keys()
	for clip in manifest.clips:
		if not clip.has("seed"): continue
		missing.erase(clip.id)
		var cue := load(clip.path) as AudioStreamWAV
		check(cue!=null and not cue.stereo and cue.mix_rate==16000,"Importovaný WAV / "+clip.id)
		if cue==null: continue
		var playback = cue.instantiate_playback()
		playback.start()
		var nonzero := false
		for sample in playback.mix_audio(1,8192):
			if absf(sample.x)>0.001:
				nonzero = true
				break
		playback.stop()
		check(nonzero,"Dekódované nenulové PCM / "+clip.id)
	check(missing.is_empty(),"Manifest obsahuje všechny klíče zpětné vazby")

func conversations():
	var talk = shell.ui.game.conversation
	var room = shell.world.conversation_room
	var id: String = talk.catalog.conversations[0].id
	talk.progress.intro_seen = true
	talk.progress.settings.autoplay = false
	check(shell.start_conversation(id,"learn",false),"Učím se na PC panelu")
	var old_revision: int = talk.revision
	var correct_id: String = talk.correct_option().id
	var before: Dictionary = audio.played.duplicate()
	await click(reply(false))
	await expect(before,"retry","Chybná volba na PC zazní jednou")
	check(not talk.feedback().correct,"Chybná odpověď má viditelný výsledek")
	before = audio.played.duplicate()
	check(not room.interact("opt:"+correct_id,old_revision),"Stará revize se odmítne")
	await expect(before,"","Stará revize je potichu")
	await create_timer(0.24).timeout
	check(room.interact("retry"),"Zopakování stejného tahu")
	await create_timer(0.24).timeout
	before = audio.played.duplicate()
	await click(reply(true))
	await expect(before,"ok","Správná volba na PC zazní jednou")
	check(talk.feedback().correct,"Správná odpověď má viditelný výsledek")
	check(not shell.speech.playing and not audio.line_after_cue.is_valid(),"Vypnuté automatické čtení nepřehraje reakci")
	await create_timer(0.25).timeout
	talk.progress.settings.autoplay = true
	check(shell.start_conversation(id,"learn",false),"Učím se se zapnutým hlasem")
	var speech = shell.speech
	check(speech.playing,"Postava přehraje úvodní repliku")
	before = audio.played.duplicate()
	await click(reply(true))
	await expect(before,"ok","Potvrzení zazní jednou i se zapnutým hlasem")
	var reaction: String = talk.reaction_text()
	var clip: Dictionary = speech.lines.get(speech.key(talk.speaker().voice,reaction),{})
	check(not reaction.is_empty() and reaction in room.bubble.text,"Bublina zobrazuje reakci na správnou volbu")
	await create_timer(0.35).timeout
	check(talk.session.phase=="feedback" and speech.playing and not audio.playing and speech.line_id==clip.get("id",""),
		"Přesný text reakce zazní po potvrzení ještě před Pokračovat")
	var generation: int = speech.generation
	room.refresh(true)
	check(speech.generation==generation and not audio.line_after_cue.is_valid(),"Překreslení reakci znovu nepřehraje")
	check(room.interact("slow") and speech.playing and speech.stream.resource_path==clip.get("slow",""),
		"Pomaleji přehraje aktuální reakci")
	check(room.interact("continue"),"Pokračovat přejde na další otázku")
	var next_clip: Dictionary = speech.lines.get(speech.key(talk.speaker().voice,talk.npc_text()),{})
	check(talk.session.phase=="question" and speech.playing and speech.line_id==next_clip.get("id",""),
		"Další otázka spustí vlastní repliku")
	talk.progress.settings.autoplay = false
	check(shell.start_conversation(id,"learn",true),"Vlastní odpovědi")
	var initial: Dictionary = talk.current_turn().open
	before = audio.played.duplicate()
	check(talk.answer_open("",talk.revision).result=="empty","Prázdný text zůstává v otázce")
	check(talk.answer_open("Hello there.",talk.revision).result=="unclear","Nejasná odpověď zůstává v otázce")
	await expect(before,"","Prázdná a nejasná odpověď jsou bez zvuku")
	check(talk.answer_open(talk.fill(initial.bad[0]),talk.revision).result=="wrong","Chybnou vlastní odpověď odmítne offline hodnotitel")
	await expect(before,"retry","Chybná vlastní odpověď nezní jako úspěch")
	check(shell.start_conversation(id,"exam",false),"Zkouška na PC panelu")
	talk.progress.settings.autoplay = true
	before = audio.played.duplicate()
	await click(reply(false))
	await expect(before,"submitted","Zkouška / chybná odpověď")
	check(int(talk.session.turn)==1 and audio.playing and not shell.speech.playing,"Další tah je dostupný okamžitě a hlas čeká na zvuk")
	await create_timer(0.32).timeout
	check(shell.speech.playing and not audio.playing,"Po zvuku se přehraje další replika bez souběhu")
	before = audio.played.duplicate()
	await click(reply(true))
	await expect(before,"submitted","Zkouška / správná odpověď")
	talk.progress.settings.autoplay = false
	room.stop_speech()
	for index in range(int(talk.session.turn),talk.turn_count()-1):
		check(talk.act(talk.correct_option().id,talk.revision),"Přijat další tah Zkoušky")
	await create_timer(0.24).timeout
	before = audio.played.duplicate()
	check(talk.act(talk.correct_option().id,talk.revision) and talk.session.completed,"Poslední odpověď otevře souhrn")
	await expect(before,"submitted","Závěrečný tah má stejné potvrzení")

func xr_monitor():
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell=shell
	shell.xr_rig=rig
	shell.world.player.add_child(rig)
	var head := XRPositionalTracker.new()
	head.name="head"
	head.type=XRServer.TRACKER_HEAD
	head.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head)
	trackers.append(head)
	for hand in ["left_hand","right_hand"]:
		var tracker := XRControllerTracker.new()
		tracker.name=hand
		tracker.type=XRServer.TRACKER_CONTROLLER
		tracker.set_input("primary",Vector2.ZERO)
		tracker.set_input("trigger_click",false)
		tracker.set_pose("aim",Transform3D(Basis(),Vector3(0,1.3,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		XRServer.add_tracker(tracker)
		trackers.append(tracker)
	shell.vr_active=true
	rig.activate(false)
	var pulses := []
	rig.haptic_requested.connect(func(hand, kind):
		if kind=="task_done": pulses.append(hand))
	await frames()
	shell.enter_world("Konverzace v angličtině")
	await frames()
	# Splněná úloha zavibruje v ruce, která ji odevzdala (FeedbackAudio.pending_task_hand).
	rig.interaction_hand = rig.left
	var before: Dictionary = audio.played.duplicate()
	audio.enqueue("task_done")
	rig.interaction_hand = null
	await expect(before,"task_done","VR / splněná úloha má jedinou odezvu",true)
	check(pulses==[rig.left],"Splnění zavibruje jen v levé ruce, která úlohu odevzdala")
	await create_timer(0.49).timeout
	before = audio.played.duplicate()
	shell.ui.save_preference("muted",true)
	rig.interaction_hand = rig.left
	audio.enqueue("task_done")
	rig.interaction_hand = null
	await expect(before,"","Ztlumený zvuk je tichý i ve VR",true)
	check(pulses.size()==2,"Vibrace fungují i při vypnutém zvuku")
	shell.ui.save_preference("muted",false)
	shell.ui.settings_tab = "Zvuk"
	shell.open_app("Nastavení")
	await frames()
	await click(shell.ui.settings_controls.answer_sounds,1)
	check(not shell.ui.display_settings.answer_sounds,"Přepínač lze vypnout paprskem na VR monitoru")
	var loaded = Display.new()
	loaded.load_settings()
	check(not loaded.answer_sounds,"Vypnutý přepínač je v izolované konfiguraci")
	await create_timer(0.49).timeout
	before = audio.played.duplicate()
	audio.enqueue("task_done")
	await expect(before,"task_done","S přepínačem vypnutým zůstává potvrzení splněné úlohy",true)
	rig.lose_focus()
	await frames(4)
	check(not audio.playing and not rig.focused,"Ztráta fokusu headsetu umlčí zvuk i na monitoru")
	rig.deactivate()
	shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.return_to_world()

func mixer():
	var before: Dictionary = audio.played.duplicate()
	for kind in ["ok","retry"]: audio.enqueue(kind)
	await expect(before,"","Vypnutá odezva potlačí oba typy odpovědí")
	check(shell.ui.save_preference("answer_sounds",true),"Obnovení zvuku v izolovaném nastavení")
	for kind in ["ok","submitted","retry","task_done","finished","submitted","finished"]: audio.enqueue(kind)
	await expect(before,"finished","Souběh vybere právě jeden zvuk s nejvyšší prioritou")
	check(audio.playing,"Zvuk skutečně běží ve sdíleném přehrávači")
	before = audio.played.duplicate()
	audio.enqueue("finished")
	await expect(before,"","Krátká prodleva zastaví opakování stejného zvuku")
	shell.pause_menu()
	check(not audio.playing and audio.pending=="","Pauza okamžitě zastaví zvuk")
	audio.enqueue("ok")
	await expect(before,"","V pauze se žádný nový zvuk nespustí")
	shell.return_to_world()
	audio.enqueue("submitted")
	await expect(before,"submitted","Odezva funguje po návratu z pauzy")
	before = audio.played.duplicate()
	audio._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	shell.service_audio._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not audio.playing,"Ztráta fokusu zastaví neprostorový zdroj")
	audio.enqueue("ok")
	await expect(before,"","Bez fokusu se zvuk nespustí")
	shell.service_audio._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await expect(before,"","Po návratu se nepřehrává zahozený zvuk")

func run():
	var old := ConfigFile.new()
	old.set_value("interface","introduction_seen",true)
	check(old.save(Display.settings_path())==OK,"Konfigurace z verze před přepínačem")
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	audio = shell.feedback_audio
	check(shell.ui.display_settings.answer_sounds,"Staré nastavení má po načtení zvuk odpovědí zapnutý")
	clips()
	shell.enter_world("Konverzace v angličtině")
	await frames()
	await conversations()
	shell.ui.game.conversation.cancel()
	shell.world.conversation_room.cancel()
	await xr_monitor()
	await mixer()
	shell.queue_free()
	await frames()
	print("FEEDBACK AUDIO: %d kontrol, %d chyb" % [checks,failures])
	quit(1 if failures else 0)
