extends Node

# Runs only in an isolated debug profile. Uses the normal teacher and student
# controls, with an explicit test CA on this client's requests.
var shell
var fixture_path := ""
var fixture: Dictionary
var room
var talk
var client
var authority := X509Certificate.new()
var failures := 0
var sync

func _ready():
	run.call_deferred()

func check(value: bool, description: String) -> bool:
	if not value: failures += 1
	print("ACADEMY_AI_AUDIT ","PASS " if value else "FAIL ",description)
	return value

func wait_for(condition: Callable, timeout := 10.0) -> bool:
	var end := Time.get_ticks_msec()+int(timeout*1000)
	while Time.get_ticks_msec() < end:
		if condition.call(): return true
		await get_tree().process_frame
	return false

func screen():
	return shell.conversation_screen

func press(caption: String) -> bool:
	for button in screen().buttons:
		if button is Button and not button.disabled and (button.text == caption or button.get_meta("selection_key","") == caption):
			button.pressed.emit()
			return true
	return check(false,"control "+caption)

func shows(fragment: String) -> bool:
	return is_instance_valid(screen()) and screen().find_children("*","Label",true,false).any(func(label): return fragment in label.text)

func setup_teacher() -> bool:
	shell.interact(room.boards.hotel)
	if not press("Nastavení učitele"): return false
	var line_edits: Array = screen().buttons.filter(func(control): return control is LineEdit)
	if not client.settings.pin_hash.is_empty():
		line_edits[0].text = str(fixture.pin)
		if not press("Odemknout"): return false
		line_edits = screen().buttons.filter(func(control): return control is LineEdit)
	else: line_edits.pop_front().text = str(fixture.pin)
	if not check(line_edits.size() == 3,"teacher form"): return false
	line_edits[0].text = fixture.url
	line_edits[1].text = fixture.code
	line_edits[2].text = fixture.teacher
	for control in screen().buttons:
		if control is CheckButton: control.button_pressed = true
	if not press("Ověřit spojení"): return false
	if not check(await wait_for(func(): return not screen().teacher_busy) and shows("Server i kód třídy odpovídají."),"teacher verified TLS, catalogue and class code"): return false
	if not press("Uložit"): return false
	return check(await wait_for(func(): return shows("Uloženo.")) and client.provider == "fake","teacher saved fake server")

func begin(environment: String, study_mode: String, level: String) -> bool:
	shell.interact(room.boards[environment])
	var scenario: Dictionary = talk.conversations(environment,level)[0]
	if not press("scenario:"+scenario.id) or not press("mode:"+study_mode) or not press("reply:ai") or not press("start"): return false
	if screen().page == "ai_notice" and not press("Rozumím, začít"): return false
	return check(await wait_for(func(): return talk.ai_active() and room.active_env == environment and (not is_instance_valid(room.fade_mesh) or not room.fade_mesh.visible)),
		"entered %s %s %s" % [environment,study_mode,level])

func write_reply(expect_reply := true) -> bool:
	shell.open_conversation("ai_full" if shell.vr_active else "dock")
	if not press("Napsat odpověď"): return false
	screen().answer_field.text = "Could you help me with the request on my card, please?"
	var started := Time.get_ticks_msec()
	if not press("Odeslat [Enter]"): return false
	var accepted := await wait_for(func(): return talk.session.phase != "ai_wait")
	if not expect_reply: return check(accepted and talk.session.phase == "ai_error","in-game outage reported")
	var row_count: int = talk.ai_run.rows.size()
	var lat := Time.get_ticks_msec()-started
	return check(accepted and row_count > 0 and "Is there anything else" in talk.npc_text(),
		"server reply received %s in %d ms" % [talk.definition().environment,lat])

func record_image(name: String):
	if DisplayServer.get_name() == "headless" or not fixture.has("images"): return
	var viewport: Viewport = shell.xr_rig.monitor.viewport if shell.vr_active else get_viewport()
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	if image != null and not image.is_empty(): image.save_png(str(fixture.images).path_join(name+".png"))

func response_and_voice(index: int):
	var study_mode: String = talk.study_mode()
	shell.open_conversation("ai_full" if shell.vr_active else "dock")
	var visible_reply: bool = shows("Is there anything else")
	check(visible_reply == (study_mode == "learn"),"reply text visibility %s %s" % [talk.definition().environment,study_mode])
	if visible_reply: await record_image("reply-%d" % index)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 0.6
	var effect := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,capture)
	var started := Time.get_ticks_msec()
	var listen := press("Poslechnout")
	if index == 4 and shell.vr_active: shell.return_to_world()
	if listen:
		var audio = room.ai_room.speech
		var playing := await wait_for(func(): return is_instance_valid(audio.talking) and audio.talking.playing,22.0)
		check(playing,"native voice began playback in %d ms" % (Time.get_ticks_msec()-started))
		if playing:
			capture.clear_buffer()
			var signal_peak := [0.0]
			await wait_for(func():
				for frame in capture.get_buffer(capture.get_frames_available()):
					signal_peak[0] = maxf(signal_peak[0],maxf(absf(frame.x),absf(frame.y)))
				return not audio.talking.playing and audio.current_id < 0 and audio.waiting.is_empty() and audio.ready_audio.is_empty(),15.0)
			check(signal_peak[0] > 0.003,"voice present on Master bus, peak %.1f dBFS" % linear_to_db(maxf(signal_peak[0],0.0001)))
	AudioServer.remove_bus_effect(0,effect)

func finish_dialogue() -> bool:
	shell.open_conversation("ai_full" if shell.vr_active else "dock")
	if not press("Ukončit rozhovor"): return false
	var finished := await wait_for(func(): return talk.session.completed)
	return check(finished and talk.session.saved and screen().page == "summary","summary displayed and saved")

func physical_mic():
	# Leave the character and Mluvit card visible for the operator. No audio is
	# recorded or written by the audit harness itself.
	var previous: int = talk.ai_run.rows.size()
	var mic := {"phase":"","recordings":0,"reviewed":false}
	shell.return_to_world()
	print("ACADEMY_AI_AUDIT READY_FOR_MIC")
	var accepted := await wait_for(func():
		if not talk.ai_active(): return false
		var phase: String = talk.session.phase
		if phase == "ai_record" and mic.phase != phase and not room.ai_room.speech.test_mode: mic.recordings += 1
		if phase == "ai_review" and mic.recordings > 0 and not talk.ai_run.transcript.is_empty(): mic.reviewed = true
		mic.phase = phase
		return talk.ai_run.rows.size() > previous,120.0)
	check(accepted and mic.recordings > 0 and mic.reviewed,"physical microphone, local transcript reviewed and sent (%d recordings)" % mic.recordings)
	if accepted: await response_and_voice(4)

func outage() -> bool:
	if not await begin("hotel","learn","B2+") or not await write_reply(): return false
	var base := fixture_path.get_base_dir()
	print("ACADEMY_AI_AUDIT READY_FOR_SERVER_STOP")
	if not check(await wait_for(func(): return FileAccess.file_exists(base.path_join("academy_audit_offline")),60.0),"server was stopped"): return false
	if not await write_reply(false): return false
	shell.open_conversation("ai_full" if shell.vr_active else "dock")
	if not press("Pokračovat se třemi možnostmi"): return false
	if not check(talk.session.turn == 1 and talk.choices().size() == 3,"outage continues at the next scripted turn"): return false
	while talk.active():
		await get_tree().create_timer(0.27).timeout
		if talk.can_continue():
			if not room.interact("continue"): return check(false,"continue fallback dialogue")
		else:
			var option: Dictionary = talk.correct_option()
			if not room.interact("opt:"+option.id): return check(false,"answer fallback dialogue")
	if not check(talk.summary().get("fallback",false) and talk.session.saved,"fallback summary with accepted turn saved"): return false
	room.back_to_anteroom(true)
	print("ACADEMY_AI_AUDIT READY_FOR_SERVER_RESTART")
	if not check(await wait_for(func(): return FileAccess.file_exists(base.path_join("academy_audit_restarted")),60.0),"server restarted"): return false
	if not check(await client.check(talk.catalog,true),"health after server restart"): return false
	return await begin("hotel","exam","B1+") and await write_reply() and await finish_dialogue()

# Teacher folder from the school server over Wi-Fi (PROMPT_OBSAH_PRES_WIFI.md,
# stage 4). Fixture "content": {"id","original","npc","second"}: saving the
# teacher's settings has downloaded the server's folder (setup_teacher), the
# changed line is spoken by the runtime voice, a change on the server during the
# conversation waits for its end and arrives at the next selection, and a server
# with its built-in content removes the downloaded folder. The host answers
# READY_FOR_<STEP> with the file user://academy_audit_<step>.
func origin() -> String:
	return str(talk.content_report.get("origin",{}).get("source",""))

func content_line() -> String:
	var report: Dictionary = talk.content_report
	return "source=%s origin=%s conversations=%d errors=%d hash=%s sync=%s/%s health=%d/%s ready=%s requests=%d checked=-%d ms page=%s dir=%s" % [
		report.get("source",""),origin(),talk.catalog.conversations.size(),report.get("errors",[]).size(),
		str(talk.catalog.get("source_sha256","")).left(12),sync.state,sync.error,client.health_serial,
		str(client.last_health.get("content_sha256","-")).left(12),client.ready_for_ai,client.request_count,
		Time.get_ticks_msec()-client.checked_at,screen().page if is_instance_valid(screen()) else "-",ProjectSettings.globalize_path(talk.content_dir())]

func host_step(step: String, timeout: float) -> bool:
	print("ACADEMY_AI_AUDIT READY_FOR_"+step.to_upper())
	var path := fixture_path.get_base_dir().path_join("academy_audit_"+step)
	var done := await wait_for(func(): return FileAccess.file_exists(path),timeout)
	if done: DirAccess.remove_absolute(path)
	return check(done,"host finished "+step)

func line_of(id: String) -> String:
	var item: Dictionary = talk.conversation(id)
	return "" if item.is_empty() else str(item.turns[0].npc)

func content_checks() -> bool:
	var spec: Dictionary = fixture.content
	var service = room.ai_service()
	sync = service.content_sync
	var id := str(spec.id)
	var dir: String = talk.content_dir()
	print("ACADEMY_AI_AUDIT content ",content_line())
	check(sync.state == "updated" and origin() == "server" and dir.begins_with("user://"),"saving the teacher's settings downloaded the server's folder")
	check(talk.content_report.get("errors",[]).is_empty() and talk.catalog.source_sha256 == str(client.last_health.get("content_sha256","")),
		"folder without errors, fingerprint of the server")
	check(line_of(id) == str(spec.npc),"changed line in the catalogue")
	shell.interact(room.boards.hotel)
	await get_tree().process_frame
	check(await wait_for(func(): return service.available(),20.0) and shows("Obsah aktualizován ze školního serveru"),"selection: updated from the school server, AI offered")
	if not press("content"): return false
	await get_tree().process_frame
	check(shows("Ze školního serveru (staženo ") and shows("Edice AI s připojeným školním serverem"),"Obsah učitele: folder from the school server")
	if not press("Zpět na výběr"): return false
	# The changed line through the normal selection, spoken by the runtime voice.
	var speech = shell.speech
	talk.set_setting("autoplay",true)
	if not press("scenario:"+id) or not press("mode:learn") or not press("reply:choices") or not press("start"): return false
	var started := Time.get_ticks_msec()
	if not check(await wait_for(func(): return talk.active() and room.active_env == "hotel" and not room.transition_active,20.0),"conversation started from the selection"): return false
	check(talk.npc_text() == str(spec.npc),"character says the downloaded line")
	var tries := 0
	while room.intro_pending and tries < 3:
		await wait_for(func(): return not room.transition_active,5.0)
		await get_tree().create_timer(0.25).timeout
		# The student presses the intro card of the 3D panel (trigger in VR). In VR the
		# 2D screen keeps the selection page, whose start button has the same caption
		# and would only start the conversation again (and show the intro again).
		var card = room.panel.options[0]
		if room.intro_pending and not check(str(card.console) == "intro","intro card on the panel"): return false
		if room.intro_pending: shell.interact(card)
		tries += 1
	if tries > 0: check(not room.intro_pending,"intro closed by its card (%d×)" % tries)
	var spoken :=await wait_for(func(): return speech.line_id == speech.RUNTIME and speech.playing,90.0)
	if not spoken:
		print("ACADEMY_AI_AUDIT voice runtime_available=%s warm=%s requested=%d line=%s playing=%s pending=%s intro=%s transition=%s autoplay=%s npc=%s" % [
			speech.runtime_available(),speech.runtime.warm_flags if speech.runtime != null else -9,
			speech.runtime.requested.size() if speech.runtime != null else -1,str(speech.line_id),speech.playing,
			speech.runtime_pending(),room.intro_pending,room.transition_active,talk.setting("autoplay"),talk.npc_text().left(40)])
	check(spoken,"runtime voice speaks the downloaded line (%d ms from start)" % (Time.get_ticks_msec()-started))
	await wait_for(func(): return not speech.playing and not speech.runtime_pending(),60.0)
	# The teacher changes the folder on the server while the conversation runs.
	var first: String = talk.catalog.source_sha256
	if not await host_step("content_change",180.0): return false
	await client.check(talk.catalog,true)
	await service.sync_content()
	check(sync.state == "waiting" and talk.active() and talk.npc_text() == str(spec.npc) and talk.catalog.source_sha256 == first,
		"second download waits: the running conversation keeps its turns")
	room.back_to_anteroom(true)
	await wait_for(func(): return not talk.active() and not room.transition_active,20.0)
	shell.interact(room.boards.hotel)
	await get_tree().process_frame
	check(await wait_for(func(): return sync.state == "updated" and line_of(id) == str(spec.second),30.0),"next selection: second folder swapped in")
	check(origin() == "server" and await wait_for(func(): return service.available(),20.0),"second folder from the server, AI offered")
	print("ACADEMY_AI_AUDIT content ",content_line())
	# A server with its built-in content: the downloaded folder is removed. The
	# selection asks the server again after 20 s (a later visit of the board).
	if not await host_step("builtin_server",180.0): return false
	await wait_for(func(): return Time.get_ticks_msec()-client.checked_at > 21000,25.0)
	var serial: int = client.health_serial
	print("ACADEMY_AI_AUDIT content before the board ",content_line())
	shell.interact(room.boards.hotel)
	await get_tree().process_frame
	await wait_for(func(): return client.health_serial > serial,15.0)
	print("ACADEMY_AI_AUDIT content after health ",content_line())
	check(await wait_for(func(): return str(talk.content_report.get("source","")) == "builtin" and not DirAccess.dir_exists_absolute(dir),30.0),
		"built-in server: downloaded folder removed")
	check(line_of(id) == str(spec.original) and await wait_for(func(): return service.available(),20.0),"built-in content played, AI offered")
	print("ACADEMY_AI_AUDIT content ",content_line())
	return true

func run():
	var completed := await run_checks()
	var passed := completed and failures == 0
	print("ACADEMY_AI_AUDIT DONE failures=",failures," completed=",completed)
	if bool(fixture.get("quit",false)): get_tree().quit(int(not passed))

func run_checks() -> bool:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(fixture_path))
	if not check(raw is Dictionary,"fixture loaded"): return false
	fixture = raw
	if not check(authority.load(fixture_path.get_base_dir().path_join("academy_test_world_ca.pem")) == OK,"temporary CA loaded"): return false
	room = shell.world.conversation_room
	talk = shell.ui.game.conversation
	if OS.has_feature("android") and not check(await wait_for(func(): return shell.vr_active),"Android OpenXR ready"): return false
	if not check(room.ai_native_available(),"native AI runtime and packaged models"): return false
	if not shell.ui.game.game_mode.is_english(): shell.enter_world("Konverzace v angličtině")
	client = room.ai_service().client
	client.audit_authority = authority
	if not await setup_teacher(): return false
	if fixture.has("content"): return await content_checks()
	talk.set_setting("autoplay",false)
	var runs := [["hotel","learn","B1+"],["airport","exam","B2+"],["restaurant","learn","B2+"]]
	for index in runs.size():
		var item: Array = runs[index]
		if not await begin(item[0],item[1],item[2]): return false
		if not await write_reply(): return false
		await response_and_voice(index+1)
		if index == 0 and bool(fixture.get("physical_mic",false)): await physical_mic()
		if not await finish_dialogue(): return false
		room.back_to_anteroom(true)
	if bool(fixture.get("outage",false)) and not await outage(): return false
	shell.open_conversation("results")
	return check(shows("Poslední volné rozhovory s AI"),"AI attempts in classroom results")
