extends Node

const Saves := preload("res://scripts/progression/SaveManager.gd")
const Client := preload("res://scripts/english/conversation/ai/AiConversationClient.gd")
const SPEECH := "res://scripts/english/conversation/ai/SpeechInput.gd"
const Sync := preload("res://scripts/english/conversation/ai/ContentSync.gd")

var room
var client
# The teacher folder from the school AI server (edition AI on PICO).
var content_sync = Sync.new()
var speech
var voice_unavailable := false
var last_spoken := ""
var media_suspended := false

func _ready():
	client = Client.new()
	if not Saves.path_override.is_empty(): client.settings.path = Saves.path_override+".ai.cfg"
	add_child(client)
	room.manager().ai_changed.connect(changed)

func _exit_tree():
	if is_instance_valid(client): client.cancel()

func available() -> bool:
	return client.usable()

# PICO: the game takes the server's folder (ContentSync); Windows only reports it.
func can_download() -> bool:
	return Sync.enabled(room.manager())

# After a health check: downloads the server's folder when it differs. True =
# the catalogue was reloaded (the caller redraws the selection).
func sync_content() -> bool:
	return await content_sync.run(client,room.manager(),room)

func begin():
	last_spoken = ""
	media_suspended = false
	voice_unavailable = false
	if speech == null and ResourceLoader.exists(SPEECH):
		var input = load(SPEECH).new()
		input.arena = self
		add_child(input)
		speech = input
	if speech != null: speech.warm()

func changed():
	var m = room.manager()
	if room.active_env == "": return
	room.refresh(true)
	var shell = room.shell
	if not is_instance_valid(shell): return
	if m.session.get("completed",false) and shell.mode in ["english","world"]:
		shell.open_conversation("summary")
	elif m.session.get("phase","") == "ai_error" and shell.vr_active and shell.mode == "world":
		shell.open_conversation("ai_full")
	else:
		shell.conversation_changed()

func prepare_line():
	var m = room.manager()
	var npc = room.npc_for(str(m.speaker().get("id","")))
	var key := "%s:%d" % [str(m.session.run),m.ai_run.rows.size()]
	if m.session.phase == "ai_wait" and npc != null:
		npc.react("neutral")
	if key == last_spoken or m.session.phase not in ["question","ai_finishing"] or media_suspended: return
	last_spoken = key
	if bool(m.setting("autoplay")): room.autoplay_line(speak.bind(false,false))

func speak(slow := false, manual := true):
	var m = room.manager()
	if not m.ai_active() or media_suspended: return
	if manual: room.stop_feedback()
	if m.ai_run.rows.is_empty():
		room.speak(slow,false)
		return
	if speech != null:
		voice_unavailable = false
		speech.say(m.npc_text(), str(m.speaker().get("voice","jenny")) == "jenny_low",slow)
	elif not voice_unavailable:
		voice_unavailable = true
		changed()

func voice_playing() -> bool:
	return speech != null and is_instance_valid(speech.talking) and speech.talking.playing

func voice_pending() -> bool:
	return speech != null and speech.voice_pending()

func voice_recording() -> bool:
	return speech != null and not speech.press_source.is_empty()

func played(seconds: float):
	var m = room.manager()
	if not m.ai_active(): return
	var npc = room.npc_for(str(m.speaker().get("id","")))
	if npc != null: npc.say(seconds)

func unavailable_voice():
	voice_unavailable = true
	changed()

func microphone() -> bool:
	return speech != null and speech.available()

func press(source: String, token: int) -> bool:
	var m = room.manager()
	if not m.ai_active() or token != m.revision or m.session.phase != "question" or not microphone(): return false
	media_suspended = false
	room.silence_room_tone()
	room.stop_speech()
	room.stop_feedback()
	return speech.press(source)

func release(source: String) -> bool:
	return speech != null and speech.release(source)

func interrupt_media():
	media_suspended = true
	if speech != null: speech.interrupt()

func cancel():
	if is_instance_valid(client): client.cancel()
	interrupt_media()
	last_spoken = ""

func speech_phase(phase: String):
	var m = room.manager()
	if m.ai_active(): m.change_ai_phase(phase)

func got_text(text: String):
	var m = room.manager()
	if not m.ai_active(): return
	m.ai_run.transcript = text.strip_edges().left(300)
	m.ai_run.message = "speech_unclear" if m.ai_run.transcript.is_empty() else ""
	m.change_ai_phase("question" if m.ai_run.transcript.is_empty() else "ai_review")

func submit(text: String):
	var m = room.manager()
	if room.transition_active or not m.ai_active() or m.session.phase not in ["question","ai_review"] or text.strip_edges().is_empty(): return
	room.stop_speech()
	if speech != null: speech.interrupt()
	media_suspended = false
	m.answer_ai_async(text,m.revision,client)

func act(action: String, token: int) -> bool:
	var m = room.manager()
	if not m.ai_active() or token != m.revision: return false
	var phase: String = m.session.phase
	if action == "ai:record": return false
	if speech != null and action not in ["ai:full","translate"]: speech.interrupt()
	match action:
		"ai:write":
			if phase not in ["question","ai_review","ai_record","ai_recognize"]: return false
			room.shell.open_conversation("ai_write")
		"ai:send":
			if phase != "ai_review": return false
			submit(m.ai_run.transcript)
		"ai:again":
			if phase != "ai_review" or not microphone(): return false
			m.ai_run.transcript = ""
			m.ai_run.message = ""
			m.change_ai_phase("question")
			if room.shell.vr_active and room.shell.mode != "world": room.shell.return_to_world()
		"ai:fallback":
			if not m.ai_fallback(token): return false
			if room.shell.vr_active: room.shell.return_to_world()
			else: room.shell.open_conversation("dock")
		"ai:finish":
			if phase not in ["question","ai_review","ai_error"]: return false
			room.stop_speech()
			m.finish_ai_async(m.revision,client)
		"ai:full":
			room.shell.open_conversation("ai_full")
		"translate":
			if not m.shows_transcript(): return false
			room.translation_text = m.ai_run.translation
			room.translation_revision = m.revision
			changed()
		"listen","slow":
			media_suspended = false
			speak(action == "slow")
		"stop":
			room.stop_speech()
		_: return false
	return true

func phase_text() -> String:
	var m = room.manager()
	match m.session.get("phase",""):
		"ai_record": return "Poslouchám…"
		"ai_permission": return "Povol mikrofon a podrž Mluvit znovu."
		"ai_recognize": return "Převádím řeč na text…"
		"ai_review":
			if m.ai_run.message != "": return Client.explanation(m.ai_run.message)
			return "Slyšel jsem: "+str(m.ai_run.transcript)
		"ai_wait": return "Postava zvažuje odpověď…"
		"ai_finishing": return "Připravuji vyhodnocení úkolu…"
		"ai_error": return Client.explanation(m.ai_run.message)
		_:
			if m.ai_run.message == "speech_unclear": return "Řeči jsem nerozuměl. Zkus mluvit znovu nebo odpověď napiš."
			if voice_unavailable: return "Hlas je teď nedostupný."
			if not m.ai_run.learn: return ""
			var rows: Array = m.ai_run.rows
			if not rows.is_empty():
				var last: Dictionary = rows[-1]
				var marks := {"correct":"✓", "note":"✓ Poznámka", "wrong":"✗", "unclear":"?"}
				return "%s  %s" % [marks[last.open],last.explanation]
			return ""
