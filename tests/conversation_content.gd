extends SceneTree

# 04 / Konverzace v angličtině — content of data/english/conversations.json:
# At least 21 conversations (7 per environment, 3 per level B1+ / B2+), minimum turns per level,
# exactly 3 options with 1 correct, translations, explanations and reactions,
# unique IDs and texts, the correct answer is not systematically the longest,
# every card variant is solvable, the teacher overview (.csv/.md) matches the
# JSON and the theory (docs/konverzace/teorie) covers every tag and the minimum
# grammar of section 8 of the specification.

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Manager=preload("res://scripts/english/conversation/ConversationManager.gd")
const Reader=preload("res://scripts/core/ContentReader.gd")
const CATALOG="res://data/english/conversations.json"
const TEACHER_DOCS="docs/konverzace"
const ENVIRONMENTS=["hotel","airport","restaurant"]
const LEVELS=["B1+","B2+"]
const MIN_TURNS={"B1+":9,"B2+":10}
const VOICES=["jenny","jenny_low"]
# Minimum coverage from section 8 (grammar per level, communicative functions).
const REQUIRED={
	"A2":["GR-A2-PRESENT-SIMPLE","GR-A2-PRESENT-CONTINUOUS","GR-A2-PAST-SIMPLE","GR-A2-GOING-TO","GR-A2-CAN-COULD","GR-A2-WOULD-LIKE","GR-A2-SOME-ANY","GR-A2-QUANTIFIERS","GR-A2-COUNTABLE","GR-A2-COMPARATIVES","GR-A2-PREPOSITIONS","GR-A2-QUESTIONS"],
	"B1":["GR-B1-PRESENT-PERFECT","GR-B1-WILL-GOING-TO","GR-B1-FIRST-CONDITIONAL","GR-B1-MODALS","GR-B1-POLITE-REQUESTS","GR-B1-INDIRECT-QUESTIONS","GR-B1-RELATIVE-CLAUSES","GR-B1-TOO-ENOUGH","GR-B1-PRESENT-PERFECT-CONTINUOUS"],
	"B2":["GR-B2-SECOND-CONDITIONAL","GR-B2-THIRD-CONDITIONAL","GR-B2-DIPLOMATIC","GR-B2-PASSIVE","GR-B2-REPORTED-SPEECH","GR-B2-MODALS-DEDUCTION","GR-B2-PHRASAL-COLLOCATIONS"],
	"B2+":["GR-B2P-INVERSION","GR-B2P-CLEFT","GR-B2P-WISH","GR-B2P-MIXED-CONDITIONAL"],
}
const REQUIRED_FUNCTIONS=["FN-POLITE-REQUEST","FN-OFFER","FN-AGREE-DECLINE","FN-APOLOGY","FN-COMPLAINT","FN-NEGOTIATION","FN-CLARIFY","FN-REGISTER"]
const LONGEST_LIMIT=0.40
var checks=0
var failures=0
var placeholder=RegEx.create_from_string("\\{(\\w+)\\}")

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_conversation_content_%s.json" % tag
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func fill(text: String, facts: Dictionary) -> String:
	var out := text
	for found in placeholder.search_all(text):
		var key: String=found.get_string(1)
		if facts.has(key): out=out.replace("{"+key+"}",str(facts[key]))
	return out

func unresolved(text: String, facts: Dictionary) -> Array:
	var missing := []
	for found in placeholder.search_all(text):
		if not facts.has(found.get_string(1)): missing.append(found.get_string(1))
	return missing

func turn_texts(turn: Dictionary) -> Array:
	var texts := [turn.npc,turn.npc_cs,turn.hint]
	for o in turn.options: texts.append_array([o.text,o.explanation,o.reaction])
	var open: Dictionary=turn.get("open",{})
	for key in ["ok","bad"]:
		for t in open.get(key,[]): texts.append(t)
	for group in open.get("need",[]):
		for t in group: texts.append(t)
	return texts

func words(text: String) -> int:
	return text.split(" ",false).size()

func read_text(path: String) -> String:
	var file := FileAccess.open(path,FileAccess.READ)
	return file.get_as_text() if file else ""

func run():
	var reference := "res://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--reference="): reference=arg.trim_prefix("--reference=")
	var teacher_docs := reference.path_join(TEACHER_DOCS)
	var theory_folder := teacher_docs.path_join("teorie")
	var raw := Reader.text(CATALOG)
	var data = JSON.parse_string(raw)
	check(data is Dictionary,"Katalog je platný JSON")
	if not data is Dictionary: finish(); return
	var conversations: Array=data.conversations
	var topics: Dictionary=data.topics
	var characters: Dictionary=data.characters
	var version: int=int(data.content_version)
	check(version>=1 and str(data.get("content_date","")).length()==10,"Verze a datum obsahu")
	check(conversations.size()>=21,"Aspoň 21 rozhovorů (%d)" % conversations.size())
	# --- Structure, counts, IDs ---------------------------------------------
	var ids := {}
	var turn_ids := {}
	var option_texts := {}
	var npc_lines := {}
	var per_env := {}
	var per_env_level := {}
	var total_turns := 0
	var used_topics := {}
	var level_words := {"B1+":[],"B2+":[]}
	var longest := [0,0,0]
	var please_only_correct := 0
	for c in conversations:
		var cid: String=c.id
		check(not ids.has(cid),"Unikátní ID "+cid); ids[cid]=true
		check(c.environment in ENVIRONMENTS and c.level in LEVELS,"Prostředí a úroveň "+cid)
		check(cid=="CONV-%s-%s-%s" % [str(c.environment).to_upper(),str(c.level).replace("+","P"),cid.right(2)],"ID odpovídá prostředí a úrovni "+cid)
		per_env[c.environment]=per_env.get(c.environment,0)+1
		var key: String=c.environment+"|"+c.level
		per_env_level[key]=per_env_level.get(key,0)+1
		check(str(c.title)!="" and str(c.goal)!="" and str(c.card)!="","Název, cíl a karta cestovatele "+cid)
		check(characters.has(c.character) and characters[c.character].environment==c.environment,"Postava rozhovoru patří do prostředí "+cid)
		check(c.variants.size()>=2,"Aspoň dvě varianty karty "+cid)
		check(c.turns.size()>=MIN_TURNS[c.level],"Minimální počet tahů %s (%d)" % [cid,c.turns.size()])
		for level in LEVELS:
			check(c.turns.filter(func(t): return t.level==level).size()>=2,"Dva tahy obtížnosti %s v %s" % [level,cid])
		total_turns+=c.turns.size()
		var grammar_errors := 0
		for i in c.turns.size():
			var turn: Dictionary=c.turns[i]
			var tid: String=turn.id
			check(not turn_ids.has(tid),"Jedinečné ID tahu "+tid); turn_ids[tid]=true
			check(turn.level in LEVELS,"Obtížnost tahu "+tid)
			check(characters.has(turn.speaker) and characters[turn.speaker].environment==c.environment,"Mluvčí tahu "+tid)
			check(str(turn.npc)!="" and str(turn.npc_cs)!="" and str(turn.hint)!="","Replika, překlad a nápověda "+tid)
			check(not npc_lines.has(turn.npc),"Unikátní replika "+tid); npc_lines[turn.npc]=true
			check(turn.options.size()==3,"Přesně 3 možnosti "+tid)
			var correct: Array=turn.options.filter(func(o): return o.correct)
			check(correct.size()==1,"Přesně 1 správná "+tid)
			var option_ids := {}
			for o in turn.options:
				check(not option_ids.has(o.id),"Unikátní ID možnosti "+tid); option_ids[o.id]=true
				check(str(o.text)!="" and str(o.explanation)!="" and str(o.reaction)!="","Text, vysvětlení a reakce "+tid)
				check(not option_texts.has(o.text),"Unikátní text možnosti "+tid+": "+o.text); option_texts[o.text]=true
				if o.get("grammar_error",false):
					grammar_errors+=1
					check(not o.correct and "gramat" in str(o.explanation).to_lower(),"Gramatická chyba je chybná možnost s vysvětlením "+tid)
			# Theory tags.
			check(not turn.topics.is_empty(),"Tah má štítek teorie "+tid)
			for t in turn.topics:
				check(topics.has(t),"Štítek %s v tahu %s má téma" % [t,tid])
				used_topics[t]=used_topics.get(t,0)+1
			# Length statistics in every traveller card variant.
			if correct.size()==1:
				for vi in longest.size():
					var facts: Dictionary=c.variants[mini(vi,c.variants.size()-1)]
					var lengths: Array=turn.options.map(func(o): return fill(o.text,facts).length())
					var best: int=lengths.max()
					var at_best: Array=[]
					for k in 3:
						if lengths[k]==best: at_best.append(turn.options[k].correct)
					if at_best==[true]: longest[vi]+=1
				var with_please: Array=turn.options.filter(func(o): return "please" in str(o.text).to_lower())
				if with_please.size()==1 and with_please[0].correct: please_only_correct+=1
				level_words[turn.level].append(words(turn.npc)+words(correct[0].text))
		check(grammar_errors<=1,"Nejvýš jedna gramaticky chybná možnost "+cid)
		for i in c.turns.size(): check(turn_ids.has(cid+"-T%d" % (i+1)),"Stálé ID tahu %d v %s" % [i+1,cid])
		# Every card variant: every placeholder resolvable, correct text differs.
		for vi in c.variants.size():
			var facts: Dictionary=c.variants[vi]
			var missing := unresolved(c.card,facts)+unresolved(c.goal,facts)
			for turn in c.turns:
				for text in turn_texts(turn): missing.append_array(unresolved(text,facts))
				var filled: Array=turn.options.map(func(o): return fill(o.text,facts))
				var correct_text := ""
				for k in 3:
					if turn.options[k].correct: correct_text=filled[k]
				check(filled.count(correct_text)==1,"Varianta %d: správná odpověď se liší od chybných %s" % [vi,turn.id])
			check(missing.is_empty(),"Varianta %d %s: všechny údaje doplnitelné %s" % [vi,cid,str(missing)])
	for env in ENVIRONMENTS:
		check(per_env.get(env,0)>=7,"Aspoň 7 rozhovorů v prostředí "+env)
		for level in LEVELS: check(per_env_level.get(env+"|"+level,0)>=3,"Aspoň 3 rozhovory %s %s" % [env,level])
	check(total_turns>=198 and option_texts.size()>=594,"Aspoň 198 tahů a 594 možností (%d / %d)" % [total_turns,option_texts.size()])
	for vi in longest.size():
		var share: float=float(longest[vi])/maxf(total_turns,1)
		check(share<=LONGEST_LIMIT,"Správná je nejdelší nejvýš ve %d %% tahů (varianta %d: %.0f %%)" % [int(LONGEST_LIMIT*100),vi,share*100])
	check(float(please_only_correct)/total_turns<=0.25,"Jen správná se slovem please nejvýš ve 25 %% tahů (%d)" % please_only_correct)
	var avg := {}
	for level in LEVELS:
		var values: Array=level_words[level]
		avg[level]=float(values.reduce(func(a,b): return a+b,0))/maxf(values.size(),1)
	check(avg["B1+"]>=22.0 and avg["B1+"]<avg["B2+"],"Délka replik odpovídá úrovni: B1+ aspoň 22 slov na tah a méně než B2+ (%.1f / %.1f slov)" % [avg["B1+"],avg["B2+"]])
	print("CONVERSATION CONTENT %d rozhovorů, %d tahů; nejdelší správná %s z %d; slov B1+ %.1f B2+ %.1f" % [conversations.size(),total_turns,str(longest),total_turns,avg["B1+"],avg["B2+"]])
	# --- Every variant can be finished with N z N through the manager -------
	var m=Manager.new()
	for c in conversations:
		for vi in c.variants.size():
			if not m.start(c.id,"exam",vi,7,false): check(false,"Start %s varianta %d" % [c.id,vi]); continue
			var guard := 0
			while m.active() and not m.session.completed and guard<40:
				guard+=1
				var right: Dictionary=m.correct_option()
				check(not "{" in m.npc_text() and not "{" in m.fill(right.text) and not "{" in m.card_text(),"Bez nedoplněných údajů %s v%d" % [m.current_turn().id,vi])
				m.act(right.id,m.revision)
			var summary: Dictionary=m.summary()
			check(m.session.completed and summary.score==summary.total and summary.total==c.turns.size(),"Varianta %d %s jde dokončit N z N" % [vi,c.id])
	m.cancel()
	# --- Theory ---------------------------------------------------------------
	var theory := ""
	var pages := DirAccess.get_files_at(theory_folder)
	for file_name in pages:
		if file_name.ends_with(".md"):
			var text := read_text(theory_folder.path_join(file_name))
			theory+=text+"\n"
			check(("verze obsahu %d" % version) in text,"Stránka teorie %s má verzi obsahu %d" % [file_name,version])
	for t in topics:
		var item: Dictionary=topics[t]
		check(("`%s`" % t) in theory and ("## "+str(item.title)) in theory,"Téma %s má výklad v docs/konverzace/teorie" % t)
		check(used_topics.get(t,0)>=1,"Téma %s je použité v tahu" % t)
		if item.kind=="grammar": check(used_topics.get(t,0)>=2,"Gramatické téma %s se procvičuje vícekrát" % t)
	for level in REQUIRED:
		for t in REQUIRED[level]:
			check(topics.has(t) and topics[t].level==level and topics[t].kind=="grammar" and used_topics.get(t,0)>=1,"Minimální gramatika %s: %s" % [level,t])
	for t in REQUIRED_FUNCTIONS:
		check(topics.has(t) and topics[t].kind=="function" and used_topics.get(t,0)>=1,"Komunikační funkce "+t)
	var readme := read_text(theory_folder.path_join("README.md"))
	for c in conversations: check(("| %s |" % c.id) in readme,"Přehled rozhovorů v teorii obsahuje "+c.id)
	# --- Offline voices: questions and correct reactions in both speeds ---------
	var audio = JSON.parse_string(Reader.text("res://data/english/conversation_audio.json"))
	check(audio is Dictionary and int(audio.get("content_version",0))==version,"Manifest hlasů odpovídá verzi obsahu")
	if audio is Dictionary:
		var clips := {}
		for line in audio.lines: clips[str(line.voice)+"|"+str(line.text)]=line
		var missing_audio := []
		for c in conversations:
			for facts in c.variants:
				for turn in c.turns:
					var voice: String=characters[turn.speaker].voice
					check(voice in VOICES,"Hlas postavy %s má licenci" % turn.speaker)
					var reaction: String=m.correct_option(turn).get("reaction","")
					for text in [turn.npc,reaction]:
						var line: Dictionary=clips.get(voice+"|"+fill(text,facts),{})
						if line.is_empty() or not ResourceLoader.exists(line.normal) or not ResourceLoader.exists(line.slow):
							missing_audio.append("%s / %s" % [turn.id,text])
		check(missing_audio.is_empty(),"Otázky a správné reakce mají v každé variantě normální i pomalý klip %s" % str(missing_audio.slice(0,5)))
		# Keep the catalogue 4 byte budget per line, including both speeds.
		check(int(audio.total_bytes)*194<=5500000*audio.lines.size(),"Průměrná velikost repliky do 28,35 kB (celkem %.2f MB)" % (int(audio.total_bytes)/1e6))
		var license := read_text("res://data/english/AUDIO_LICENSE.txt")
		check("Jenny" in license and "jenny_low" in license,"Licence obou hlasů v AUDIO_LICENSE.txt")
		print("CONVERSATION AUDIO %d replik, %d klipů, %.2f MB" % [audio.lines.size(),audio.lines.size()*2,int(audio.total_bytes)/1e6])
	# --- Teacher overview matches the JSON -------------------------------------
	var md := read_text(teacher_docs.path_join("obsah-pro-ucitele.md"))
	check(("Verze obsahu %d" % version) in md,"Přehled pro učitele má verzi obsahu")
	for tid in turn_ids: check(tid in md,"Přehled pro učitele (md) obsahuje "+tid)
	var csv_path := teacher_docs.path_join("obsah-pro-ucitele.csv")
	var raw_csv := FileAccess.get_file_as_bytes(csv_path)
	check(raw_csv.size()>3 and raw_csv[0]==0xEF and raw_csv[1]==0xBB and raw_csv[2]==0xBF,"CSV pro Excel je UTF-8 s BOM")
	var by_turn := {}
	for c in conversations:
		for turn in c.turns: by_turn[turn.id]={"conversation":c,"turn":turn}
	var csv := FileAccess.open(csv_path,FileAccess.READ)
	if csv==null: finish(); return
	var header: PackedStringArray=csv.get_csv_line(";")
	check(header.size()>=11 and header[0].strip_edges().trim_prefix("﻿")=="ID tahu","Hlavička CSV")
	var rows := 0
	var matched := 0
	while not csv.eof_reached():
		var row: PackedStringArray=csv.get_csv_line(";")
		if row.size()<11: continue
		rows+=1
		var entry: Dictionary=by_turn.get(row[0],{})
		if entry.is_empty(): check(false,"CSV: neznámý tah "+row[0]); continue
		var turn: Dictionary=entry.turn
		var option: Dictionary={}
		for o in turn.options:
			if o.text==row[7]: option=o
		var ok: bool=not option.is_empty() and row[3]==turn.level and row[5]==turn.npc and row[6]==turn.npc_cs and row[9]==option.explanation and row[10]==option.reaction and row[8]==("ano" if option.correct else "ne")
		if ok: matched+=1
		else: check(false,"CSV řádek odpovídá JSON: %s / %s" % [row[0],row[7]])
	check(rows==total_turns*3 and matched==rows,"CSV pro učitele: %d řádků = všechny možnosti, %d shodných s JSON" % [rows,matched])
	finish()

func finish():
	print("CONVERSATION CONTENT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
