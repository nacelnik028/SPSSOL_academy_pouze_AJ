extends Node3D

# Answer panel in the world (04): three answer cards at chest height between
# the student and the character, a row of aids and the traveller's card to the
# left. Label3D text on collision cards (ConversationCard) instead of a
# SubViewport: nothing is re-rendered when the content changes (a VRMonitor
# page redraw costs 6-13 ms on the PC, several times more on the PICO), Czech
# diacritics and long B2 sentences wrap natively, and the existing PC
# crosshair and both VR rays click the cards. Normal depth test; the pause and
# the menu (VRMonitor) still draw over it.

const Geo = preload("res://scripts/world/Geometry.gd")
const Card = preload("res://scripts/english/conversation/ConversationCard.gd")
const WIDTH := 1.0
const TILT := -0.4
const BACK_SIZE := Vector3(WIDTH+0.06,0.6,0.014)
const BACK_CENTER := Vector3(0,0,-0.02)
const ROWS := [0.165,0.05,-0.065]
const AIDS := [["listen","Poslechnout"],["slow","Pomaleji"],["translate","Překlad"],["open","Vlastní slova"],["more","Více…"]]
var room
var header: Label3D
var options: Array = []
var aids: Dictionary = {}
var feedback_plate: MeshInstance3D
var feedback_label: Label3D
var write_card
var continue_card
var retry_card
var traveller: Node3D
var traveller_label: Label3D
var traveller_plate: MeshInstance3D
var guidance: Node3D
var guidance_label: Label3D
var shown_key := ""

func build(owner_room):
	room = owner_room
	name = "ConversationPanel"
	Geo.bevel(self,BACK_CENTER,BACK_SIZE,Color("0f1b24"),0.0,0.012)
	header = Geo.text(self,"",Vector3(0,0.255,-0.01),28,0.0005,Color("9fe7d8"))
	header.name = "Header"
	for i in 3:
		var card = Card.new(); add_child(card)
		card.setup("CONV-OPTION-%d" % i,"opt:",Vector3(WIDTH-0.02,0.1,0.018),Color("23384a"),28,0.00048)
		card.position = Vector3(0,ROWS[i],0)
		options.append(card)
	write_card = Card.new(); add_child(write_card)
	write_card.setup("CONV-WRITE","write",Vector3(WIDTH-0.02,0.1,0.018),Color("2b3f5a"),28,0.00048)
	write_card.position = Vector3(0,ROWS[1],0)
	feedback_plate = Geo.bevel(self,Vector3(0,(ROWS[1]+ROWS[2])*0.5,-0.004),Vector3(WIDTH-0.02,0.215,0.01),Color("1a2a36"),0.0,0.01)
	feedback_label = Geo.text(self,"",Vector3(0,(ROWS[1]+ROWS[2])*0.5,0.004),26,0.00046,Color("f3e2b0"))
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.width = (WIDTH-0.08)/0.00046
	for i in AIDS.size():
		var card = Card.new(); add_child(card)
		card.setup("CONV-AID-"+AIDS[i][0],AIDS[i][0],Vector3(0.188,0.058,0.014),Color("2a3a44"),24,0.00042)
		card.position = Vector3(-0.4+i*0.2,-0.175,0)
		card.set_text(AIDS[i][1])
		aids[AIDS[i][0]] = card
	continue_card = Card.new(); add_child(continue_card)
	continue_card.setup("CONV-CONTINUE","continue",Vector3(0.46,0.066,0.016),Color("1f5c45"),28,0.00048)
	continue_card.position = Vector3(0.25,-0.252,0)
	continue_card.set_text("Pokračovat  ▸")
	retry_card = Card.new(); add_child(retry_card)
	retry_card.setup("CONV-RETRY","retry",Vector3(0.46,0.066,0.016),Color("5a4a1f"),28,0.00048)
	retry_card.position = Vector3(-0.25,-0.252,0)
	retry_card.set_text("Zkusit znovu")
	traveller = Node3D.new(); traveller.name = "TravellerCard"; add_child(traveller)
	traveller.position = Vector3(-0.82,0.02,0.09); traveller.rotation.y = 0.48
	traveller_plate = Geo.bevel(traveller,Vector3.ZERO,Vector3(0.54,0.43,0.012),Color("2b2617"),0.0,0.012)
	traveller_plate.material_override = Card.flat(Color("2b2617"))
	traveller_label = Geo.text(traveller,"",Vector3(0,0,0.008),34,0.00055,Color("f5e6bf"))
	traveller_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	traveller_label.width = 0.48/0.00055
	guidance = Node3D.new(); guidance.name = "LearningAid"; add_child(guidance)
	guidance.position = Vector3(0.84,0.025,0.09); guidance.rotation.y = -0.48
	var guidance_plate := Geo.bevel(guidance,Vector3.ZERO,Vector3(0.6,0.39,0.014),Color("1a2a36"),0.0,0.012)
	guidance_plate.material_override = Card.flat(Color("1a2a36"))
	guidance_label = Geo.text(guidance,"",Vector3(0,0,0.01),34,0.00054,Color("f3e2b0"))
	guidance_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guidance_label.width = 0.54/0.00054
	guidance.hide()
	rotation.x = TILT

static func bottom_offset() -> float:
	# Tilt places the lower rear edge below the lower front edge.
	return (BACK_CENTER - BACK_SIZE * 0.5).rotated(Vector3.RIGHT,TILT).y

func cards() -> Array:
	var all := options.duplicate()
	all.append_array([write_card,continue_card,retry_card])
	all.append_array(aids.values())
	return all

# Redraw from the manager state; cheap when nothing changed (key compare).
func show_state(m, shown_translation: String, verdict: Dictionary, autoplay_text := ""):
	var key := "%d|%s|%s|%s" % [m.revision,shown_translation,str(verdict),autoplay_text]
	if key == shown_key: return
	shown_key = key
	for card in cards(): card.set_focus(false)
	visible = m.active()
	if not visible:
		for card in cards(): card.set_enabled(false)
		return
	for item in AIDS:
		aids[item[0]].action = item[0]
		aids[item[0]].console = item[0]
	for card in options: card.label.font_size = 28
	traveller_plate.scale.y = 1.0
	feedback_plate.scale.y = 1.0
	feedback_plate.position.y = (ROWS[1]+ROWS[2])*0.5
	var s: Dictionary = m.session
	header.text = "%s · %s" % [m.position_text(),m.MODE_NAMES[s.mode]]
	traveller_label.text = "KARTA CESTOVATELE\n"+m.card_text()
	var feedback: Dictionary = m.feedback()
	var phase: String = s.phase
	var choices: Array = m.choices()
	for i in 3:
		var card = options[i]
		if phase == "question" and i < choices.size():
			card.set_enabled(true); card.set_state("")
			card.action = "opt:"+choices[i].id; card.console = card.action
			card.set_text("%d   %s" % [i+1,choices[i].text])
		elif phase == "feedback" and i == 0:
			card.set_enabled(true)
			card.set_state("correct" if feedback.correct else "wrong")
			card.action = "noop"; card.console = "noop"
			var said: String = feedback.open.get("result","") if feedback.choice == "open" else ""
			var text: String = s.current.last.text if feedback.choice == "open" else m.fill(m.option(feedback.choice).text)
			card.set_text(("✓ Správně: " if feedback.correct else "✗ Chybně: ")+text+(" (vlastní slova)" if said != "" else ""))
		else: card.set_enabled(false)
	var writing: bool = phase == "question" and m.open_active()
	write_card.set_enabled(writing)
	if writing:
		var last: Dictionary = s.current.open_last
		write_card.set_text("✎ Napsat vlastní odpověď…"+("\n"+str(last.message) if not last.is_empty() else ""))
	var lines := []
	if phase == "feedback":
		lines.append(feedback.explanation)
		if feedback.correct_text != "": lines.append("Správně: "+feedback.correct_text)
	feedback_label.text = "\n".join(lines)
	feedback_plate.visible = phase == "feedback"
	feedback_label.visible = feedback_plate.visible
	feedback_label.position.y = feedback_plate.position.y
	header.visible = true
	show_guidance(shown_translation if phase == "question" and m.shows_transcript() else "")
	continue_card.set_enabled(m.can_continue())
	retry_card.set_enabled(phase == "feedback" and s.mode == "learn" and not s.current.solved)
	aids.translate.set_text("Nápověda")
	aids.translate.set_enabled(m.shows_transcript() and phase == "question")
	aids.open.set_text("Tři možnosti" if s.open else "Vlastní slova")
	aids.open.set_enabled(phase == "question" and m.open_possible())
	for id in ["listen","slow","more"]: aids[id].set_enabled(true)
	# Every card answers only for the state it shows (revision token): a held or
	# repeated trigger, or the second hand, cannot answer the next question.
	for card in cards(): card.set_meta("token",m.revision)

func show_guidance(translation: String):
	guidance.visible = not translation.is_empty()
	guidance_label.text = "" if translation.is_empty() else "Překlad: "+translation

func choose_index(m, index: int) -> String:
	var card = options[index] if index >= 0 and index < options.size() else null
	return card.action if card != null and card.visible and card.action.begins_with("opt:") else ""

func show_ai(m, translation: String, status: String, microphone: bool):
	shown_key = ""
	var phase: String = m.session.phase
	for card in cards():
		card.set_enabled(false)
		card.set_focus(false)
		card.set_meta("token",m.revision)
	header.visible = true
	header.text = "%s · %s" % [m.position_text(),m.MODE_NAMES[m.study_mode()]]
	for card in options: card.label.font_size = 34
	traveller_plate.scale.y = 1.42
	traveller_label.text = "KARTA CESTOVATELE\n"+m.card_text()+"\n\nÚKOL\n"+m.ai_checklist()
	var hint: String = m.ai_run.next_hint()
	if not hint.is_empty(): traveller_label.text += "\n"+hint
	var y := 0.04
	match phase:
		"question":
			if microphone: set_action(options[0],"ai:record","🎙  Mluvit · podrž a mluv")
			set_action(options[1],"ai:write","✎  Napsat odpověď")
			y = ROWS[2]
			set_action(aids.listen,"listen","Poslechnout")
			set_action(aids.slow,"slow","Pomaleji")
			if m.shows_transcript(): set_action(aids.translate,"translate","Překlad")
			set_action(aids.open,"ai:finish","Ukončit")
			set_action(aids.more,"ai:full","Více…")
		"ai_review":
			y = ROWS[0]
			if m.ai_run.message != "private_data": set_action(options[1],"ai:send","Odeslat")
			set_action(options[2],"ai:write","Upravit přepis")
			if microphone: set_action(retry_card,"ai:again","Nahrát znovu")
		"ai_error":
			y = ROWS[0]
			set_action(options[1],"ai:fallback","Pokračovat se třemi možnostmi")
			set_action(options[2],"anteroom","Zpět do předsíně")
	show_guidance(translation if phase == "question" and m.shows_transcript() else "")
	feedback_plate.scale.y = 0.45
	feedback_plate.position.y = y
	feedback_label.position.y = y
	feedback_label.text = status
	feedback_plate.visible = not status.is_empty()
	feedback_label.visible = feedback_plate.visible

func set_action(card, action: String, text: String):
	card.action = action
	card.console = action
	card.set_state("")
	card.set_text(text)
	card.set_enabled(true)
