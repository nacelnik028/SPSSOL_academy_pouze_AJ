extends RefCounted

const Design = preload("res://scripts/ui/AcademyTheme.gd")
const Client = preload("res://scripts/english/conversation/ai/AiConversationClient.gd")
const Settings = preload("res://scripts/english/conversation/ai/AiTeacherSettings.gd")
const Run = preload("res://scripts/english/conversation/ai/AiConversationRun.gd")
const THEORY := "https://www.notion.so/423bceb1e41380b18998eb199afea557"

static func talk(s, p, docked: bool):
	var m = s.manager()
	if not m.ai_active():
		p.dock(s) if docked else s.shell.return_to_world()
		return
	var layout: VBoxContainer = p.frame(s,not docked,365.0 if docked else 0.0)
	s.label(layout,"%s · %s" % [m.definition().title,m.position_text()],20,Color("77deca"))
	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation",16)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(main)
	var left: VBoxContainer = p.section(s,main,"Karta cestovatele")
	left.get_parent().custom_minimum_size.x = 365
	s.label(left,m.card_text(),16)
	s.label(left,m.ai_checklist(),16,Color("f5e6bf"))
	var hint: String = m.ai_run.next_hint()
	if hint != "": s.label(left,hint,15,Design.MUTED)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",8)
	main.add_child(right)
	if m.shows_transcript(): s.label(right,"%s: %s" % [m.speaker().get("name",""),m.npc_text()],22)
	var translation: String = s.room().translation_text
	if not translation.is_empty(): s.label(right,"Překlad: "+translation,16,Color("f3d598"))
	var service = s.room().ai_room
	var status: String = service.phase_text()
	if status != "": s.label(right,status,17,Color("f3d598"))
	var actions: HFlowContainer = p.row(right)
	match str(m.session.phase):
		"ai_record":
			var meter := ProgressBar.new()
			meter.show_percentage = false
			meter.custom_minimum_size = Vector2(230,14)
			meter.value = 0
			right.add_child(meter)
			s.ai_meter = meter
			s.label(right,"Pusť tlačítko pro převod na text. Maximum je 15 sekund.",15,Design.MUTED)
		"ai_review":
			if m.ai_run.message != "private_data": s.add_button(actions,"Odeslat [Enter]",func(): s.room().interact("ai:send"),true,true,false,false)
			s.add_button(actions,"Upravit přepis",func(): s.room().interact("ai:write"))
			if service.microphone(): s.add_button(actions,"Nahrát znovu",func(): s.room().interact("ai:again"))
		"ai_error":
			s.add_button(actions,"Pokračovat se třemi možnostmi",func(): s.room().interact("ai:fallback"),true,true)
			s.add_button(actions,"Zpět do předsíně",func(): s.room().interact("anteroom"))
		"question":
			if docked and service.microphone():
				var record: Button = s.add_button(actions,"Mluvit · podrž [V]",func(): pass,true)
				record.icon = preload("res://scripts/ui/VectorIcons.gd").glyph("microphone",Color("d2efe7"),24)
				var revision: int = m.revision
				record.button_down.connect(func(): s.room().ai_press("mouse",revision))
			s.add_button(actions,"Napsat odpověď",func(): s.room().interact("ai:write"),not docked)
			if m.shows_transcript(): s.add_button(actions,"Překlad",func(): s.room().interact("translate"))
			s.add_button(actions,"Poslechnout",func(): s.room().interact("listen"))
			s.add_button(actions,"Ukončit rozhovor",func(): s.room().interact("ai:finish"),false,false,false,false)
	if m.session.phase not in ["ai_record","ai_permission","ai_recognize"]:
		var exit: HFlowContainer = p.row(layout)
		s.add_button(exit,"Zpět k postavě [Esc]",s.shell.return_to_world)

static func write(s, p):
	var m = s.manager()
	if not m.ai_active(): s.shell.return_to_world(); return
	var layout: VBoxContainer = p.frame(s)
	s.label(layout,"Napiš odpověď · "+m.position_text(),22,Color("77deca"))
	if m.shows_transcript(): s.label(layout,m.npc_text(),22)
	s.label(layout,m.ai_checklist(),16,Design.MUTED)
	var field := LineEdit.new()
	field.max_length = 300
	field.placeholder_text = "Anglicky, údaje z karty cestovatele…"
	field.text = m.ai_run.transcript
	field.caret_column = field.text.length()
	field.custom_minimum_size.y = 48
	layout.add_child(field)
	s.answer_field = field
	s.buttons.append(field)
	var actions: HFlowContainer = p.row(layout)
	s.add_button(actions,"Poslechnout",func(): s.room().interact("listen"))
	var send := func():
		if field.text.strip_edges().is_empty(): return
		var value := field.text
		if s.shell.vr_active: s.shell.return_to_world()
		else: s.page = "dock"
		s.room().ai_room.submit(value)
	field.text_submitted.connect(func(_text): send.call())
	s.add_button(actions,"Odeslat [Enter]",send,true,false,false,false)
	s.add_button(actions,"Zpět k postavě",func():
		if s.shell.vr_active: s.shell.return_to_world()
		else: s.page = "dock"; s.draw())

static func review(s, p, destination: VBoxContainer, summary: Dictionary):
	var result := str(Run.OUTCOME[summary.outcome])
	if summary.outcome == "částečně": result += " (%d z %d bodů)" % [summary.goal_state.filter(func(g): return g.has("turn")).size(),summary.goal_state.size()]
	var section: VBoxContainer = p.section(s,destination,"")
	s.label(section,result,29,Color("f3c7b8"))
	if summary.get("turn_limit_reached",false):
		s.label(section,"Dosaženo limitu %d tahů. Některé povinné cíle zůstaly nesplněné." % Run.MAX_TURNS,16,Design.MUTED)
	if summary.fallback:
		s.label(section,"Úkol byl hodnocen v části s AI. Následující tahy pokračovaly scénářem.",15,Design.MUTED)
	for goal in summary.goal_state:
		var done: bool = goal.has("turn")
		s.label(section,("✓ " if done else "✗ ")+goal.label+(" (navíc)" if not goal.required else ""),17,Color("9be0b4") if done else Color("f3b3a6"))
		if done: s.label(section,"Tah %d · „%s“" % [goal.turn,goal.evidence],16)
		else:
			var advice: Dictionary = summary.review.get("suggestions",{}).get(goal.id,{})
			if not advice.is_empty():
				s.label(section,advice.advice_cs+" · „"+advice.example_en+"“",16)
	var words: String = summary.review.get("summary_cs","")
	if words != "": s.label(section,words,17)
	topics(s,section,summary.topics)
	s.label(destination,"%d z %d tahů správně · %d %%" % [summary.score,summary.total,summary.percent],26,Color("f3c7b8"))

static func topics(s, destination: Node, list: Array):
	if list.is_empty(): return
	var titles: Array = list.map(func(topic): return "%s (%s)" % [topic.title,topic.id])
	s.label(destination,"Teorie · "+", ".join(titles),14,Design.MUTED)
	var link := LinkButton.new()
	link.text = "Otevřít teorii Angličtina"
	link.uri = THEORY
	destination.add_child(link)

static func notice(s, p):
	var layout: VBoxContainer = p.frame(s)
	s.label(layout,"Volný rozhovor s AI",24,Color("f3c7b8"))
	s.label(layout,Client.PRIVACY,20)
	s.label(layout,"Na dokončení povinných cílů máš %d tahů." % Run.MAX_TURNS,17,Design.MUTED)
	s.label(layout,"Rozpoznaný text si před odesláním přečteš a případně opravíš. Odpověď můžeš také napsat.",17,Design.MUTED)
	if s.room().ai_room.client.provider == "fake": s.label(layout,"Server běží ve zkušebním režimu.",17,Color("f3d598"))
	var bar: HFlowContainer = p.row(layout)
	s.add_button(bar,"Rozumím, začít",s.confirm_ai_notice,true,true)
	s.add_button(bar,"Zpět k výběru",func(): s.page = "select"; s.draw())

static func field(s, parent: Node, caption: String, value := "", secret := false, cap := 200) -> LineEdit:
	s.label(parent,caption,16,Design.MUTED)
	var input := LineEdit.new()
	input.text = value
	input.secret = secret
	input.max_length = cap
	input.custom_minimum_size.y = 44
	parent.add_child(input)
	s.buttons.append(input)
	return input

static func teacher(s, p):
	var relay = s.room().ai_service().client
	var config = relay.settings
	var layout: VBoxContainer = p.frame(s)
	s.label(layout,"Nastavení učitele · Volný rozhovor s AI",24,Color("f3c7b8"))
	var body: VBoxContainer = p.scroll(layout)
	var pane: VBoxContainer = p.section(s,body,"Přístup učitele")
	var status: Label
	if not s.teacher_access and not config.pin_hash.is_empty():
		var pin := field(s,pane,"PIN učitele","",true,12)
		status = s.label(pane,"",16,Color("f3d598"))
		s.add_button(pane,"Odemknout",func():
			var now := Time.get_ticks_msec()
			if now<s.teacher_next_pin: return
			s.teacher_next_pin = now+1000
			if config.check_pin(pin.text): s.teacher_access = true; s.draw()
			else: status.text = "PIN nesouhlasí."; pin.clear(),true)
	else:
		var initial: bool = config.pin_hash.is_empty()
		var new_pin: LineEdit
		if initial: new_pin = field(s,pane,"Nový PIN učitele (6–12 číslic)","",true,12)
		var active := CheckButton.new()
		active.text = "Nabízet Volný rozhovor s AI"
		active.button_pressed = config.enabled
		pane.add_child(active)
		s.buttons.append(active)
		var url := field(s,pane,"Adresa školního serveru (HTTPS)",config.server)
		var code := field(s,pane,"Kód třídy",config.class_code,true,80)
		var teacher_token := field(s,pane,"Token učitele pro statistiky","",true,80)
		status = s.label(pane,"",16,Color("f3d598"))
		var actions: HFlowContainer = p.row(pane)
		s.add_button(actions,"Ověřit spojení",func(): s.teacher_request("probe",active,url,code,teacher_token,new_pin,status))
		s.add_button(actions,"Denní spotřeba",func(): s.teacher_request("usage",active,url,code,teacher_token,new_pin,status))
		s.add_button(actions,"Uložit",func(): s.teacher_request("save",active,url,code,teacher_token,new_pin,status),true)
	var bar: HFlowContainer = p.row(layout)
	s.add_button(bar,"Zpět k výběru",func(): s.teacher_access = false; s.page = "select"; s.draw())
