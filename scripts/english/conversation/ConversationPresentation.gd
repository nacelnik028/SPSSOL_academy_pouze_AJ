extends RefCounted

# 2D pages of 04 / Konverzace v angličtině, drawn by ConversationScreen (s).
# Czech interface, English lines of the characters and the student.

const VOICE_CREDIT := "Hlasy postav: Jenny (Dioco), Piper, předem vygenerované; mužské postavy se sníženou výškou. Bez internetu."
const Design = preload("res://scripts/ui/AcademyTheme.gd")
const Guide = preload("res://scripts/ui/NavigationGuide.gd")
const Evaluator = preload("res://scripts/english/conversation/AnswerEvaluator.gd")
const MODE_NOTES := {"learn":"hlas i text repliky, překlad a nápověda","exam":"repliky jen k poslechu, hodnocení v souhrnu"}
const OPEN_NOTE := "Offline kontrola hledá klíčový význam odpovědi."
const NO_AI_NOTE := "Tento rozhovor nemá úkol pro AI, proto ho jde hrát jen se třemi možnostmi nebo vlastními slovy."

static func frame(s, full := true, top := 0.0) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color("101e2b") if full or s.shell.vr_active else Color(0.03,0.06,0.09,0.94)
	s.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_top = top
	var margin := MarginContainer.new(); s.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = top
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,70 if full else 40)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,26 if full else 14)
	var layout := VBoxContainer.new(); layout.add_theme_constant_override("separation",10); margin.add_child(layout)
	return layout

static func scroll(layout: VBoxContainer) -> VBoxContainer:
	var area := ScrollContainer.new(); area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; area.follow_focus = true
	layout.add_child(area)
	var box := VBoxContainer.new(); box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.add_theme_constant_override("separation",10)
	area.add_child(box)
	return box

static func row(parent: Node, separation := 10) -> HFlowContainer:
	var flow := HFlowContainer.new(); flow.add_theme_constant_override("h_separation",separation); flow.add_theme_constant_override("v_separation",8)
	parent.add_child(flow)
	return flow

static func section(s, parent: Node, title: String) -> VBoxContainer:
	var panel := PanelContainer.new(); parent.add_child(panel)
	panel.add_theme_stylebox_override("panel",Design.surface())
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation",8); panel.add_child(box)
	if title != "": s.label(box,title,18,Color("77deca"))
	return box

static func footer(s, layout: VBoxContainer, extra := []):
	var bar := row(layout,12)
	var help: Button = Guide.help_button(s.shell.ui,bar,"conversation")
	s.buttons.append(help)
	for item in extra: s.add_button(bar,item[0],item[1])
	s.add_button(bar,"Zpět do učebny [Esc]",s.shell.return_to_world)

# --- Selection: environment, conversation, mode, response type -----------

static func select(s):
	var m = s.manager()
	var native: bool = s.room().ai_native_available()
	var layout := frame(s)
	s.label(layout,"04 / KONVERZACE V ANGLIČTINĚ · výběr rozhovoru",22,Color("f3c7b8"))
	var status := content_status(m)
	if status != "": s.label(layout,status,15,Design.ERROR if not m.content_report.get("errors",[]).is_empty() else Design.MUTED)
	# A teacher's line without a clip: the AI edition loads its voice in the background now.
	if status != "": s.room().prepare_voice()
	# Edition AI: the teacher folder from the school server (ai/ContentSync.gd), filled by update_reply_choices.
	var sync: Label = s.label(layout,"",15,Design.MUTED) if native else null
	if sync != null: sync.visible = false
	var body := scroll(layout)
	s.selection_scroll = body.get_parent()
	s.selection_scroll.follow_focus = false
	var envs := section(s,body,"Prostředí")
	var env_row := row(envs)
	var environment_buttons := {}
	for item in m.catalog.environments:
		var button: Button = s.add_button(env_row,"",func(): s.env = item.id; s.draw(),false,s.env == item.id)
		button.set_meta("selection_key","env:"+item.id)
		button.custom_minimum_size = Vector2(300,74)
		button.icon = preload("res://scripts/ui/VectorIcons.gd").glyph(str(item.icon),Color("f3c7b8"),30)
		button.tooltip_text = item.description
		environment_buttons[item.id] = button
	var description: Label = s.label(envs,"",16,Design.MUTED)
	var list := section(s,body,"Rozhovor")
	var scenarios := VBoxContainer.new()
	scenarios.add_theme_constant_override("separation",8)
	list.add_child(scenarios)
	var modes := section(s,body,"Režim")
	var mode_row := row(modes)
	var mode_buttons := {}
	for study_mode in m.MODES:
		var button: Button = s.add_button(mode_row,"",func(): s.mode = study_mode; s.draw())
		button.custom_minimum_size.x = 180
		button.set_meta("selection_key","mode:"+study_mode)
		mode_buttons[study_mode] = button
	var mode_note: Label = s.label(modes,"",16,Design.MUTED)
	var replies := section(s,body,"Odpovědi")
	var reply_row := row(replies)
	var choices: Button = s.add_button(reply_row,"Tři možnosti",func(): s.ai_selected = false; s.open_answers = false; s.draw())
	choices.set_meta("selection_key","reply:choices")
	var open: Button = s.add_button(reply_row,"Vlastní slova",func(): s.ai_selected = false; s.open_answers = true; s.draw())
	open.set_meta("selection_key","reply:open")
	var ai: Button
	if native:
		ai = s.add_button(reply_row,m.MODE_NAMES.ai,func(): s.ai_selected = true; s.draw())
		ai.set_meta("selection_key","reply:ai")
	var reply_note: Label = s.label(replies,"",16,Design.MUTED)
	reply_note.custom_minimum_size.y = 36
	var voice := CheckButton.new()
	voice.text = "Postava repliku automaticky řekne nahlas"
	voice.button_pressed = bool(m.setting("autoplay"))
	voice.toggled.connect(func(value): m.set_setting("autoplay",value))
	voice.tooltip_text = VOICE_CREDIT
	voice.set_meta("selection_key","voice")
	replies.add_child(voice)
	s.buttons.append(voice)
	s.label(replies,VOICE_CREDIT,13,Design.MUTED)
	var actions := row(body,14)
	var start: Button = s.add_button(actions,"▶  Začít rozhovor",s.start_selected,true)
	start.set_meta("selection_key","start")
	s.add_button(actions,"Moje výsledky",func(): s.remember_selection(); s.page = "results"; s.draw()).set_meta("selection_key","results")
	if native:
		s.add_button(actions,"Nastavení učitele",func(): s.remember_selection(); s.page = "ai_teacher"; s.draw()).set_meta("selection_key","teacher")
	s.add_button(actions,"Obsah učitele",func(): s.remember_selection(); s.content_notice = ""; s.page = "content"; s.draw()).set_meta("selection_key","content")
	footer(s,layout)
	s.selection_controls = {"environments":environment_buttons,"description":description,"scenarios":scenarios,
		"scenario_buttons":{},"list_key":"","modes":mode_buttons,"mode_note":mode_note,
		"choices":choices,"open":open,"ai":ai,"reply_note":reply_note,"start":start,"sync":sync}
	update_selection(s)

static func update_selection(s):
	var controls: Dictionary = s.selection_controls
	var m = s.manager()
	if m.environment(s.env).is_empty(): s.env = "hotel"
	var items: Array = m.conversations(s.env)
	if not items.any(func(item): return item.id==s.conversation_id):
		s.conversation_id = str(items[0].id) if not items.is_empty() else ""
	# The list is rebuilt for another environment and after „Načíst obsah znovu“ (other IDs).
	var list_key: String = s.env+"|"+",".join(items.map(func(item): return str(item.id)))
	if controls.list_key!=list_key:
		for previous in controls.scenarios.get_children():
			s.buttons.erase(previous)
			controls.scenarios.remove_child(previous)
			previous.queue_free()
		controls.scenario_buttons.clear()
		for i in items.size():
			var id: String = items[i].id
			var button: Button = s.add_button(controls.scenarios,"",func(): s.conversation_id = id; s.draw(),false,false,true)
			button.set_meta("selection_key","scenario:"+id)
			controls.scenario_buttons[id] = button
			s.buttons.pop_back()
			s.buttons.insert(controls.environments.size()+i,button)
		controls.list_key = list_key
	for item in m.catalog.environments:
		var button: Button = controls.environments[item.id]
		button.text = ("✓ " if s.env==item.id else "")+"%s\n%s" % [item.title,m.progress_text(item.id)]
	controls.description.text = m.environment(s.env).get("description","")
	for item in items:
		var saved: Dictionary = m.result(item.id)
		var result := ("nejlepší %d z %d · pokusů %d" % [saved.best,saved.total,saved.attempts]) if not saved.is_empty() else "zatím nezkoušeno"
		var caption := "%s  ·  %d otázek\n%s\n%s" % [item.title,item.turns.size(),item.goal,result]
		var ai_result: String = m.ai_best(item.id)
		if ai_result != "": caption += "\nAI · Úkol "+ai_result
		controls.scenario_buttons[item.id].text = ("✓ " if s.conversation_id==item.id else "")+caption
	for study_mode in controls.modes:
		controls.modes[study_mode].text = ("✓ " if s.mode==study_mode else "")+m.MODE_NAMES[study_mode]
	controls.mode_note.text = MODE_NOTES[s.mode]
	controls.start.disabled = s.conversation_id.is_empty()
	update_reply_choices(s)

static func update_reply_choices(s):
	var controls: Dictionary = s.selection_controls
	var ai: Button = controls.ai
	var service = s.room().ai_service() if ai!=null else null
	var ai_ready: bool = service!=null and service.available()
	var sync: Label = controls.get("sync")
	if sync != null and service != null:
		var sync_state: String = service.content_sync.state
		sync.text = service.content_sync.status_text()
		sync.visible = sync.text != ""
		sync.add_theme_color_override("font_color",Design.ERROR if sync_state == "error" else (Design.SUCCESS if sync_state == "updated" else Design.MUTED))
	# Rozhovor bez řádků „cíl AI“ (nový rozhovor učitele) je jen ve scénářových režimech.
	var without_goals: bool = s.manager().conversation(s.conversation_id).get("goals",[]).is_empty()
	s.ai_offer_visible = ai_ready and not without_goals
	if not s.ai_offer_visible: s.ai_selected = false
	var choices: Button = controls.choices
	if ai!=null:
		var recover_focus: bool = ai.has_focus() and not s.ai_offer_visible
		ai.visible = s.ai_offer_visible
		ai.text = ("✓ " if s.ai_selected else "")+s.manager().MODE_NAMES.ai
		if recover_focus:
			var follow: bool = s.selection_scroll.follow_focus
			s.selection_scroll.follow_focus = false
			(controls.open if s.open_answers else choices).grab_focus()
			s.selection_scroll.follow_focus = follow
	choices.text = ("✓ " if not s.ai_selected and not s.open_answers else "")+"Tři možnosti"
	controls.open.text = ("✓ " if not s.ai_selected and s.open_answers else "")+"Vlastní slova"
	var note: Label = controls.reply_note
	note.text = ""
	if s.ai_selected: note.text = "Odesílá potvrzený text školnímu serveru. Hlas zůstává v zařízení."
	elif s.open_answers: note.text = OPEN_NOTE+" Kdykoli jde přepnout na tři možnosti."
	if ai_ready and without_goals: note.text = (note.text+" " if note.text!="" else "")+NO_AI_NOTE
	s.link_focus()

# --- PC conversation dock ------------------------------------------------------

static func dock(s):
	var m = s.manager()
	if not m.active():
		if not m.session.is_empty() and m.session.completed: s.page = "summary"; summary(s); return
		s.page = "select"; select(s); return
	var layout := frame(s,false,380)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation",18); layout.add_child(head)
	var title: Label = s.label(head,"%s · %s · %s" % [m.definition().title,m.position_text(),m.MODE_NAMES[m.session.mode]],18,Color("77deca"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var main := HBoxContainer.new(); main.add_theme_constant_override("separation",16); main.size_flags_vertical = Control.SIZE_EXPAND_FILL; layout.add_child(main)
	var card := section(s,main,"Karta cestovatele")
	card.get_parent().custom_minimum_size.x = 330
	s.label(card,m.card_text(),16)
	var talk := VBoxContainer.new(); talk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; talk.add_theme_constant_override("separation",8); main.add_child(talk)
	var room = s.room()
	var who: Dictionary = m.speaker()
	if room.intro_pending:
		s.label(talk,"Poslechni si repliku. Vyber odpověď myší, klávesami 1–3 nebo zaměřením a E. Esc zavře panel, Tab ho znovu otevře.",17)
		s.add_button(talk,"▶  Začít rozhovor",func(): s.act("intro"),true,true)
		return
	var phase: String = m.session.phase
	var revision: int = m.revision
	if m.shows_transcript():
		var line: String = m.reaction_text() if phase == "feedback" else m.npc_text()
		s.label(talk,"%s: %s" % [who.get("name",""),line],22)
	if room.translation_text != "": s.label(talk,room.translation_text,16,Color("f3d598"))
	if phase == "feedback":
		var fb: Dictionary = m.feedback()
		s.label(talk,("✓ " if fb.correct else "✗ ")+fb.explanation,17,Color("9be0b4") if fb.correct else Color("f3b3a6"))
		if fb.correct_text != "": s.label(talk,"Správně: "+fb.correct_text,17,Color("f3d598"))
		var next := row(talk)
		if m.can_continue(): s.add_button(next,"Pokračovat  ▸  [Enter]",func(): s.act("continue",revision),true,true,false,false)
		if m.session.mode == "learn" and not m.session.current.solved: s.add_button(next,"Zkusit znovu",func(): s.act("retry",revision),not m.can_continue(),not m.can_continue(),false,false)
	elif m.open_active():
		own_answer(s,talk)
	else:
		var choices: Array = m.choices()
		for i in choices.size():
			var b = s.add_button(talk,"%d   %s" % [i+1,choices[i].text],func(): s.act("opt:"+choices[i].id,revision),false,i == 0,true,false)
			b.theme_type_variation = "ReplyButton"
	var aids := row(layout,10)
	s.add_button(aids,"Poslechnout",func(): s.act("listen"))
	s.add_button(aids,"Pomaleji",func(): s.act("slow"))
	s.add_button(aids,"Zastavit",func(): s.act("stop"))
	if m.shows_transcript() and phase == "question": s.add_button(aids,"Překlad a nápověda",func(): s.act("translate"))
	if phase == "question" and m.open_possible(): s.add_button(aids,"Tři možnosti" if m.session.open else "Vlastní slova",func(): s.act("open"))
	s.add_button(aids,"Změnit prostředí",func(): s.room().interact("anteroom"))
	var help: Button = Guide.help_button(s.shell.ui,aids,"conversation"); s.buttons.append(help)
	s.add_button(aids,"Zavřít panel [Esc]",s.shell.return_to_world)

static func own_answer(s, parent: VBoxContainer):
	var m = s.manager()
	var revision: int = m.revision
	var turn: Dictionary = m.current_turn()
	if m.session.mode != "exam": s.label(parent,"Úkol: "+m.fill(turn.open.intent),16,Design.MUTED)
	var last: Dictionary = m.session.current.open_last
	if not last.is_empty() and m.session.phase == "question":
		s.label(parent,last.message+" ("+str(m.session.current.unclear)+"/"+str(m.OPEN_TRIES)+")" if last.result == "unclear" else last.message,16,Color("f3d598"))
	var line := HBoxContainer.new(); line.add_theme_constant_override("separation",10); parent.add_child(line)
	var field := LineEdit.new(); field.placeholder_text = "Napiš odpověď anglicky…"; field.max_length = 300
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL; field.custom_minimum_size.y = 48
	line.add_child(field); s.answer_field = field; s.buttons.append(field)
	var send := func():
		if s.room().transition_active or Time.get_ticks_msec()-s.last_dispatch < 220: return
		s.last_dispatch = Time.get_ticks_msec()
		var result: Dictionary = m.answer_open(field.text,revision)
		if not result.is_empty():
			s.room().stop_speech(); s.room().refresh(true)
			if m.session.completed: s.shell.open_conversation("summary"); return
		s.draw()
	field.text_submitted.connect(func(_t): send.call())
	s.add_button(line,"Odeslat",send,true,false,false,false)
	s.label(parent,OPEN_NOTE,14,Design.MUTED)

# --- VR: own answer on the VR panel with the game keyboard ----------------------

static func write(s):
	var m = s.manager()
	if not m.active() or m.session.phase != "question" or not m.open_active():
		s.shell.return_to_world(); return
	var layout := frame(s)
	s.label(layout,"Vlastní odpověď · "+m.position_text(),22,Color("77deca"))
	if m.shows_transcript(): s.label(layout,"%s: %s" % [m.speaker().get("name",""),m.npc_text()],22)
	s.label(layout,"Karta: "+m.card_text(),16,Design.MUTED)
	own_answer(s,layout)
	var bar := row(layout)
	s.add_button(bar,"Poslechnout",func(): s.act("listen"))
	s.add_button(bar,"Přepnout na tři možnosti",func(): s.room().interact("open"); s.shell.return_to_world())
	s.add_button(bar,"Zpět k postavě",s.shell.return_to_world)

# --- Summary "X z N správně" ----------------------------------------------------

static func summary(s):
	var m = s.manager()
	var data: Dictionary = m.summary()
	if data.is_empty(): s.page = "select"; select(s); return
	var layout := frame(s)
	s.label(layout,"%s · %s" % [data.title,m.MODE_NAMES[data.mode]],18,Color("77deca"))
	if not data.has("outcome"): s.label(layout,"%d z %d správně  ·  %d %%" % [data.score,data.total,data.percent],34,Color("f3c7b8"))
	if not data.saved:
		s.label(layout,"NEULOŽENO — "+data.save_error,17,Color("f3b3a6"))
		s.add_button(layout,"Zkusit uložit znovu",func(): m.retry_save(); s.draw(),true)
	var actions := row(layout,12)
	var own: bool = m.ai_run.learn if data.has("outcome") else bool(m.session.open)
	s.add_button(actions,"Zkusit znovu",func(): s.shell.start_conversation(data.id,data.mode,own),true,true)
	var next: String = next_conversation(m,data.id)
	if next != "": s.add_button(actions,"Další rozhovor",func(): s.shell.start_conversation(next,data.mode,own))
	s.add_button(actions,"Změnit prostředí",func(): s.room().interact("anteroom"))
	s.add_button(actions,"Zpět do předsíně",s.room().back_to_anteroom)
	var body := scroll(layout)
	var ai_pages = load(s.AI_PAGES) if data.has("outcome") else null
	if ai_pages != null: ai_pages.review(s,s.Presentation,body,data)
	for r in data.rows:
		var ai: bool = r.get("ai",false)
		var box := section(s,body,"%s  %s %d" % ["✓" if r.correct else "✗","Tah" if data.has("outcome") else "Otázka",r.number])
		if m.shows_transcript(): s.label(box,(m.speaker().get("name","") if ai else m.speaker_name_for(r.number-1))+": "+r.npc,17)
		s.label(box,("Tvoje odpověď (vlastní slova): " if r.own else "Tvoje odpověď: ")+r.chosen,16,Color("9be0b4") if r.correct else Color("f3b3a6"))
		if not r.correct and not ai: s.label(box,"Správně: "+r.correct_text,16,Color("f3d598"))
		s.label(box,"Proč: "+r.explanation,15)
		if ai: ai_pages.topics(s,box,r.topics)
		else: s.label(box,"Teorie: "+", ".join(r.topics.map(func(t): return t.title))+(" · použit překlad" if r.translation else "")+(" · nápověda" if r.hint else ""),14,Design.MUTED)
	if not data.phrases.is_empty():
		var phrases := section(s,body,"Užitečné fráze")
		s.label(phrases,"\n".join(data.phrases),16)
	if ai_pages == null:
		var theory := section(s,body,"Procvičená teorie (Notion: Angličtina)")
		s.label(theory,", ".join(data.topics.map(func(t): return t.title)),16)
	footer(s,layout)

static func next_conversation(m, id: String) -> String:
	var all: Array = m.catalog.conversations
	for i in all.size():
		if all[i].id == id: return all[(i+1)%all.size()].id if all.size() > 1 else ""
	return ""

# --- VR "Více…": card, translation, settings, panel, change environment ---------

static func more(s):
	var m = s.manager()
	var layout := frame(s)
	s.label(layout,"Konverzace · "+(m.position_text() if m.active() else "bez rozhovoru"),22,Color("77deca"))
	if m.active():
		s.label(layout,"Karta cestovatele: "+m.card_text(),17)
		if m.shows_transcript() and m.session.phase == "question":
			s.add_button(layout,"Překlad a nápověda",func(): s.room().interact("translate"); s.shell.return_to_world())
	var bar := row(layout)
	s.add_button(bar,"Přesunout panel před sebe",func(): s.shell.return_to_world(); s.room().move_panel_in_front(),true,true)
	s.add_button(bar,"Zastavit řeč",func(): s.room().stop_speech())
	var voice := CheckButton.new(); voice.text = "Automaticky přehrát repliku"; voice.tooltip_text = VOICE_CREDIT; voice.button_pressed = bool(m.setting("autoplay"))
	voice.toggled.connect(func(value): m.set_setting("autoplay",value)); layout.add_child(voice); s.buttons.append(voice)
	var own := CheckButton.new(); own.text = "Nové rozhovory začínat s vlastními slovy"; own.button_pressed = bool(m.setting("open_default"))
	own.toggled.connect(func(value): m.set_setting("open_default",value)); layout.add_child(own); s.buttons.append(own)
	var places := row(layout)
	s.add_button(places,"Změnit prostředí",func(): s.room().interact("anteroom"))
	s.add_button(places,"Moje výsledky",func(): s.page = "results"; s.draw())
	footer(s,layout)

# --- Teacher content (obsah/04-konverzace, ConversationSource.gd) --------

const CONTENT_LIMIT := 40
const VOICE_RUNTIME := "Postava je namluví za běhu stejným hlasem (AI edice, v zařízení, bez internetu)."
const VOICE_SILENT := "Zazní jen jako text s pohybem úst; hlas přibude v dalším vydání nebo v AI edici."
const CONTENT_HOW := {
	"pc":"Texty rozhovorů se upravují v souborech složky obsah/04-konverzace vedle hry (návod JAK-UPRAVOVAT.txt v téže složce). Po uložení stiskni Načíst obsah znovu.",
	"pico":"Rozhovory se upravují na počítači v balíčku Obsah učitele (malý ZIP u vydání hry). Do brýlí je nahraje kabelem skript Nahrát do brýlí PICO.bat (postup v JAK-UPRAVOVAT.txt). Pak stiskni Načíst obsah znovu.",
	"editor":"Ze spuštění v editoru Godotu se složka nečte (rozhovory jsou z data/english/conversations.json); pro zkoušku spusť hru s --content-dir=<složka>.",
}

const CONTENT_SERVER := "Edice AI s připojeným školním serverem si obsah stáhne ze serveru sama při výběru rozhovoru a po uložení Nastavení učitele. Obsah ze serveru má přednost před nahraným kabelem."

# Where the folder came from: downloaded from the school AI server (marker
# .zdroj.json, ai/ContentSync.gd), uploaded by cable (PICO) or next to the EXE.
static func folder_origin(report: Dictionary, shown: String) -> String:
	var origin: Dictionary = report.get("origin",{})
	if str(origin.get("source","")) == "server":
		return "Ze školního serveru (staženo %s): %s" % [downloaded_text(str(origin.get("downloaded",""))),shown]
	if str(report.get("dir","")).begins_with("user://"): return "Ze složky nahrané kabelem: %s" % shown
	return "Ze složky učitele: %s" % shown

# "2026-12-08 10:32:00" → "8. 12. v 10:32".
static func downloaded_text(stamp: String) -> String:
	var parts := stamp.split(" ")
	var date := parts[0].split("-")
	if parts.size() < 2 or date.size() != 3: return "dříve"
	return "%d. %d. v %s" % [int(date[2]),int(date[1]),parts[1].left(5)]

# One line for the selection page; empty for the built-in content.
static func content_status(m) -> String:
	if m.catalog.is_empty(): return ""
	var report: Dictionary = m.content_report
	var where := "ze školního serveru" if str(report.get("origin",{}).get("source","")) == "server" else "ze složky učitele"
	match str(report.get("source","builtin")):
		"folder":
			var errors: int = report.errors.size()
			return "Rozhovory "+where+(" · %d %s, podrobnosti v Obsahu učitele" % [errors,"chyba" if errors == 1 else ("chyby" if errors < 5 else "chyb")] if errors > 0 else "")
		"unchanged": return "Rozhovory "+where+" (beze změn)"
	return ""

static func content_list(s, box: VBoxContainer, items: Array, color: Color):
	for text in items.slice(0,CONTENT_LIMIT): s.label(box,"• "+str(text),15,color)
	if items.size() > CONTENT_LIMIT: s.label(box,"… a dalších %d" % (items.size()-CONTENT_LIMIT),15,Design.MUTED)

static func content(s):
	var m = s.manager()
	var catalog: Dictionary = m.catalog
	var report: Dictionary = m.content_report
	var layout := frame(s)
	s.label(layout,"Obsah učitele · Konverzace v angličtině",22,Color("77deca"))
	var body := scroll(layout)
	var where := section(s,body,"Odkud hra bere rozhovory")
	var dir: String = report.get("dir","")
	var shown := ProjectSettings.globalize_path(dir) if dir != "" else ""
	var source := str(report.get("source","builtin"))
	if source in ["folder","unchanged"]: s.label(where,folder_origin(report,shown),16)
	match source:
		"folder":
			s.label(where,"Načteno %d souborů, ve hře je %d rozhovorů (%.0f ms)." % [int(report.files),int(report.conversations),float(report.get("ms",0.0))],16)
		"unchanged":
			s.label(where,"Složka je stejná jako vestavěný obsah (verze obsahu %d, %d rozhovorů)." % [int(catalog.content_version),int(report.conversations)],16)
		_:
			s.label(where,"Vestavěný obsah hry (verze obsahu %d, %d rozhovorů)." % [int(catalog.content_version),catalog.conversations.size()],16)
			if shown != "": s.label(where,"Složka pro úpravy zatím není: %s" % shown,15,Design.MUTED)
	var pico: bool = OS.has_feature("android") or dir.begins_with("user://")
	s.label(where,CONTENT_HOW["pico" if pico else ("pc" if OS.has_feature("template") or shown != "" else "editor")],15,Design.MUTED)
	var service = s.room().ai_service() if pico else null
	if service != null:
		s.label(where,CONTENT_SERVER,15,Design.MUTED)
		var sync: String = service.content_sync.status_text()
		if sync != "": s.label(where,sync,15,Design.ERROR if service.content_sync.state == "error" else Design.MUTED)
	if s.content_notice != "": s.label(where,s.content_notice,15,Design.SUCCESS)
	var silent: int = s.room().prepare_voice()
	if silent > 0:
		var speech = s.shell.speech
		s.label(where,("Repliky bez nahraného hlasu: %d. " % silent)+(VOICE_RUNTIME if speech.runtime_available() else VOICE_SILENT),15,Design.MUTED)
	var errors: Array = report.get("errors",[])
	if not errors.is_empty():
		var box := section(s,body,"Chyby (%d) · rozhovor s chybou běží ve vestavěné verzi" % errors.size())
		content_list(s,box,errors,Design.ERROR)
		if not report.replaced.is_empty(): s.label(box,"Ve vestavěné verzi: "+", ".join(report.replaced),15,Design.MUTED)
		if not report.dropped.is_empty(): s.label(box,"Vynechané nové soubory: "+", ".join(report.dropped),15,Design.MUTED)
	var warnings: Array = report.get("warnings",[])
	if not warnings.is_empty():
		var box := section(s,body,"Doporučení (%d) · rozhovory se hrají, opravit je dobré" % warnings.size())
		content_list(s,box,warnings,Design.GOLD)
	if errors.is_empty() and warnings.is_empty() and report.get("source","builtin") != "builtin":
		s.label(section(s,body,"Kontrola"),"Bez chyb a bez doporučení.",16,Design.SUCCESS)
	var bar := row(layout)
	var reload_now := func():
		if m.reload_catalog():
			s.room().content_reloaded()
			s.content_notice = "Načteno znovu v %s." % Time.get_time_string_from_system()
		s.draw()
	var reload: Button = s.add_button(bar,"Načíst obsah znovu",reload_now,true,true)
	if m.active():
		reload.disabled = true
		s.label(layout,"Načíst znovu jde až po dokončení nebo ukončení rozhovoru.",15,Design.MUTED)
	s.add_button(bar,"Zpět na výběr",func(): s.page = "select"; s.draw())
	footer(s,layout)

# --- Results by environment ---------------------------------------------

static func results(s):
	var m = s.manager()
	var layout := frame(s)
	s.label(layout,"Moje výsledky · Konverzace v angličtině",22,Color("77deca"))
	var body := scroll(layout)
	for env in m.catalog.environments:
		var box := section(s,body,env.title)
		s.label(box,m.progress_text(env.id),16,Design.MUTED)
		for item in m.conversations(env.id):
			var saved: Dictionary = m.result(item.id)
			var marks := "zatím nezkoušeno"
			if not saved.is_empty():
				marks = "nejlepší %d z %d" % [saved.best,saved.total]
				if saved.has("last"):
					marks += " · poslední %d z %d" % [saved.last,saved.get("last_total",saved.total)]
				marks += " · pokusů %d" % saved.attempts
			s.label(box,"%s · %s" % [item.title,marks],16)
	var recent := section(s,body,"Posledních 10 pokusů")
	for record in m.progress.attempts.slice(maxi(0,m.progress.attempts.size()-10)):
		var item: Dictionary = m.conversation(record.id)
		s.label(recent,"%s · %s · %d z %d" % [item.get("title",record.id),m.MODE_NAMES.get(record.mode,record.mode),int(record.score),int(record.total)],15)
	if not m.progress.ai_attempts.is_empty():
		var ai := section(s,body,"Poslední volné rozhovory s AI")
		for record in m.progress.ai_attempts.slice(maxi(0,m.progress.ai_attempts.size()-10)):
			var item: Dictionary = m.conversation(record.id)
			s.label(ai,"%s · %s · %d z %d tahů správně" % [item.get("title",record.id),record.outcome,int(record.score),int(record.total)],15)
	var bar := row(layout)
	s.add_button(bar,"Zpět na výběr",func(): s.page = "select"; s.draw(),true,true)
	footer(s,layout)
