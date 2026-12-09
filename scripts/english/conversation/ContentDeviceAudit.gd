extends Node

# Debug-only check of the teacher folder of 04 in the real game, mainly on the
# PICO after „Nahrát do brýlí PICO.bat“. Runs in an isolated profile (TestWorld)
# when user://academy_content_audit.json exists (Android debug export, written
# with adb run-as) or with --content-audit=<file> (PC debug run, together with
# --content-dir=). Uses the normal board, selection, start and „Obsah učitele“
# controls, prints ACADEMY_CONTENT_AUDIT lines and never touches the player's save.
#
# Fixture (JSON): {"source":"folder","conversations":22,"changed":{"id":…,"npc":…},
#   "new_id":…,"voice":true,"reload":{"npc":…},"quit":false}
# "voice": a line without a clip must be spoken by the runtime voice (AI edition).
# "reload": after READY_FOR_RELOAD the audit waits for the file
#   user://academy_content_audit_reload, then presses „Načíst obsah znovu“.
const Presentation := preload("res://scripts/english/conversation/ConversationPresentation.gd")
const FIXTURE := "user://academy_content_audit.json"
const RELOAD_MARK := "user://academy_content_audit_reload"
var shell
var fixture_path := ""
var fixture: Dictionary = {}
var failures := 0
var room
var talk

static func requested_path() -> String:
	if not OS.is_debug_build(): return ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--content-audit="): return argument.trim_prefix("--content-audit=")
	if OS.has_feature("android") and FileAccess.file_exists(FIXTURE): return FIXTURE
	return ""

func _ready():
	run.call_deferred()

func check(value: bool, description: String) -> bool:
	if not value: failures += 1
	print("ACADEMY_CONTENT_AUDIT ","PASS " if value else "FAIL ",description)
	return value

func wait_for(condition: Callable, timeout := 10.0) -> bool:
	var end := Time.get_ticks_msec()+int(timeout*1000)
	while Time.get_ticks_msec() < end:
		if condition.call(): return true
		await get_tree().process_frame
	return false

func screen():
	return shell.conversation_screen

func press(key: String) -> bool:
	for button in screen().buttons:
		if button is Button and button.visible and not button.disabled and (button.text == key or button.get_meta("selection_key","") == key):
			button.pressed.emit()
			return true
	return check(false,"ovládací prvek "+key)

func shows(fragment: String) -> bool:
	return is_instance_valid(screen()) and screen().find_children("*","Label",true,false).any(func(label): return fragment in label.text)

func report_line(report: Dictionary) -> String:
	return "source=%s files=%d conversations=%d errors=%d warnings=%d ms=%.1f hash=%s dir=%s" % [report.get("source",""),int(report.get("files",0)),
		int(report.get("conversations",0)),report.get("errors",[]).size(),report.get("warnings",[]).size(),float(report.get("ms",0.0)),
		str(report.get("hash","")).left(12),ProjectSettings.globalize_path(str(report.get("dir","")))]

# What holds a character line back after the press (room, cues, screen), printed on change.
func trace_until_line(asked: int, since: int):
	var last := ""
	var end := Time.get_ticks_msec()+15000
	while Time.get_ticks_msec() < end and speech_requests() <= asked:
		var cue = shell.feedback_audio
		var state := "přechod=%s rozvržení=%s seznámení=%s zvuk=%s/%s čeká=%s replika_po_zvuku=%s režim=%s stránka=%s klíč=%s" % [room.transition_active,
			room.layout_pending,room.intro_pending,cue.playing if is_instance_valid(cue) else "-",cue.playing_kind if is_instance_valid(cue) else "-",
			cue.pending if is_instance_valid(cue) else "-",cue.line_after_cue.is_valid() if is_instance_valid(cue) else "-",shell.mode,
			screen().page if is_instance_valid(screen()) else "-",room.spoken_key]
		if state != last:
			print("ACADEMY_CONTENT stav +%d ms %s" % [Time.get_ticks_msec()-since,state])
			last = state
		await get_tree().process_frame
	print("ACADEMY_CONTENT replika předána hlasu za +%d ms" % (Time.get_ticks_msec()-since))

func speech_requests() -> int:
	return shell.speech.runtime.requested.size() if shell.speech.runtime != null else 0

func run():
	var completed: bool = await run_checks()
	print("ACADEMY_CONTENT_AUDIT DONE failures=",failures," completed=",completed)
	if bool(fixture.get("quit",false)): get_tree().quit(int(not (completed and failures == 0)))

func run_checks() -> bool:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(fixture_path))
	if not check(raw is Dictionary,"zadání auditu načtené ("+fixture_path+")"): return false
	fixture = raw
	room = shell.world.conversation_room
	talk = shell.ui.game.conversation
	if OS.has_feature("android"): check(await wait_for(func(): return shell.vr_active,20.0),"OpenXR běží")
	if not shell.ui.game.game_mode.is_english(): shell.enter_world("Konverzace v angličtině")
	# The catalogue as the game reads it on entering 04.
	talk.reload_catalog()
	var report: Dictionary = talk.content_report
	print("ACADEMY_CONTENT ",report_line(report))
	for line in report.get("errors",[]): print("ACADEMY_CONTENT chyba ",line)
	for line in report.get("warnings",[]): print("ACADEMY_CONTENT doporučení ",line)
	check(str(report.get("source","")) == str(fixture.get("source","folder")),"hra čte složku učitele (%s)" % report.get("source",""))
	check(report.get("errors",[]).is_empty(),"složka bez chyb")
	if fixture.has("conversations"): check(talk.catalog.conversations.size() == int(fixture.conversations),"rozhovorů ve hře %d" % talk.catalog.conversations.size())
	var changed: Dictionary = fixture.get("changed",{})
	if not changed.is_empty():
		var item: Dictionary = talk.conversation(str(changed.id))
		check(not item.is_empty() and item.turns[0].npc == str(changed.npc),"změněná replika v katalogu (%s)" % changed.id)
	if fixture.has("new_id"): check(not talk.conversation(str(fixture.new_id)).is_empty(),"nový rozhovor v nabídce (%s)" % fixture.new_id)
	# Lines without a clip and the runtime voice (loaded in the background).
	var silent: int = room.prepare_voice()
	var speech = shell.speech
	print("ACADEMY_CONTENT repliky_bez_hlasu=%d hlas_za_behu=%s" % [silent,str(speech.runtime_available())])
	var voice := bool(fixture.get("voice",false))
	if voice:
		check(silent > 0 and speech.runtime_available(),"edice AI: hlas za běhu je k dispozici")
		var warm_started := Time.get_ticks_msec()
		var warmed := await wait_for(func(): return speech.runtime != null and speech.runtime.warm_flags >= 0,90.0)
		check(warmed and speech.runtime.warm_flags == 2,"hlas načtený bez Whisperu za %d ms (příznak %d)" % [Time.get_ticks_msec()-warm_started,speech.runtime.warm_flags if speech.runtime != null else -1])
	# The changed conversation through the normal selection.
	if not changed.is_empty():
		talk.set_setting("autoplay",true)
		var environment := str(talk.conversation(str(changed.id)).get("environment","hotel"))
		shell.interact(room.boards[environment])
		await get_tree().process_frame
		if not press("scenario:"+str(changed.id)) or not press("mode:learn") or not press("reply:choices"): return false
		var asked := speech_requests()
		var started := Time.get_ticks_msec()
		if not press("start"): return false
		# Presses are ignored until the fade has finished (transition_active).
		var opened := await wait_for(func(): return talk.active() and room.active_env == environment and not room.transition_active,20.0)
		if not check(opened,"rozhovor %s zahájený výběrem (zatmění skončilo za %d ms)" % [changed.id,Time.get_ticks_msec()-started]): return false
		check(talk.npc_text() == str(changed.npc),"postava říká změněnou repliku")
		# A new profile shows the short introduction first; the line follows its card.
		var line_at := Time.get_ticks_msec()
		# Someone holding the controllers may press too (XR_INPUT in the log); a press
		# during their fade is ignored, so the card is pressed again after it.
		# The student presses the intro card of the 3D panel (trigger in VR, E on the
		# PC). In VR the 2D screen keeps the selection page, whose start button has the
		# same caption and would only start the conversation again.
		var tries := 0
		while room.intro_pending and tries < 3:
			await wait_for(func(): return not room.transition_active,5.0)
			await get_tree().create_timer(0.25).timeout
			var card = room.panel.options[0]
			if room.intro_pending and not check(str(card.console) == "intro","karta Seznámení na panelu"): return false
			if room.intro_pending: shell.interact(card)
			line_at = Time.get_ticks_msec()
			tries += 1
		if tries > 0: check(not room.intro_pending,"seznámení ukončené (%d× karta, %d ms od Začít)" % [tries,line_at-started])
		if voice: await trace_until_line(asked,line_at)
		if voice:
			var spoken := await wait_for(func(): return speech.line_id == speech.RUNTIME and speech.playing,60.0)
			check(spoken,"hlas za běhu začal mluvit za %d ms od repliky (%d ms od Začít)" % [Time.get_ticks_msec()-line_at,Time.get_ticks_msec()-started])
			var finished := await wait_for(func(): return not speech.playing and not speech.runtime_pending(),60.0)
			check(finished,"replika doznela za %d ms od repliky" % (Time.get_ticks_msec()-line_at))
			for t in speech.runtime.timings:
				if t.kind != "speak" or int(t.queued) < started: continue
				print("ACADEMY_CONTENT hlas věta znaků=%d fronta=%d ms start=%d ms generování=%.0f ms hotovo=%d ms platná=%s" % [t.chars,
					int(t.queued)-line_at,int(t.started)-int(t.queued),t.elapsed,int(t.done)-line_at,str(t.kept)])
		room.back_to_anteroom(true)
		await get_tree().process_frame
		check(not talk.active(),"rozhovor ukončený návratem do předsíně")
	# „Obsah učitele“ page.
	shell.interact(room.boards.hotel)
	await get_tree().process_frame
	if not press("content"): return false
	await get_tree().process_frame
	# PICO: „Ze složky nahrané kabelem“ (or „Ze školního serveru“ after a download), PC: „Ze složky učitele“.
	var origin: String = Presentation.folder_origin(talk.content_report,"")
	check(shows(origin) and shows("obsah/04-konverzace"),"stránka Obsah učitele ukazuje původ složky (%s)" % origin.trim_suffix(": "))
	if voice: check(shows("Repliky bez nahraného hlasu:"),"stránka Obsah učitele ukazuje repliky bez hlasu")
	var reload: Dictionary = fixture.get("reload",{})
	if not reload.is_empty():
		print("ACADEMY_CONTENT_AUDIT READY_FOR_RELOAD")
		if not check(await wait_for(func(): return FileAccess.file_exists(RELOAD_MARK),300.0),"druhé nahrání obsahu"): return false
		DirAccess.remove_absolute(RELOAD_MARK)
		var revision: int = talk.revision
		if not press("Načíst obsah znovu"): return false
		await get_tree().process_frame
		print("ACADEMY_CONTENT po_nacteni ",report_line(talk.content_report))
		check(talk.revision > revision and shows("Načteno znovu"),"Načíst obsah znovu načetlo novou složku")
		var item: Dictionary = talk.conversation(str(changed.get("id","")))
		check(not item.is_empty() and item.turns[0].npc == str(reload.npc),"po Načíst obsah znovu platí nová replika")
	press("Zpět na výběr")
	return true
