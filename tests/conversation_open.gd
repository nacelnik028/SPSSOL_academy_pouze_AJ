extends SceneTree

# 04 / Konverzace v angličtině — own answers checked offline (OpenAnswerMatcher
# behind AnswerEvaluator) on the labelled set data/english/conversation_open_eval.json:
# no wrong or unclear answer may ever earn a point (negation, conflict with the
# card, Czech, instructions to the checker, wrong facts, rude register), correct
# answers are accepted per level at least at the stated rate; switching to three
# choices keeps the progress, "nerozumím" has a limit of tries, the examination
# gives no feedback, and the module makes no network call.

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Manager=preload("res://scripts/english/conversation/ConversationManager.gd")
const Matcher=preload("res://scripts/english/conversation/OpenAnswerMatcher.gd")
const Evaluator=preload("res://scripts/english/conversation/AnswerEvaluator.gd")
const EVAL="res://data/english/conversation_open_eval.json"
# Minimum share of correct answers (own variants, the correct option, typos)
# that the offline check accepts. B2+ says "nerozumím" more often (more ways to
# say it right) — stated to the student and in docs/KONVERZACE.md.
const ACCEPT={"B1+":0.95,"B2+":0.90}
const NETWORK=["HTTPRequest","HTTPClient","StreamPeerTCP","StreamPeerTLS","PacketPeerUDP","WebSocketPeer","TCPServer","UDPServer","ENetConnection","OS.shell_open","JavaScriptBridge"]
var checks=0
var failures=0

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_conversation_open_%s.json" % tag
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func run():
	var m=Manager.new()
	var matcher=Matcher.new()
	check(matcher is Evaluator and Evaluator.CHECKED.begins_with("Offline kontrola"),"Offline kontrola za rozhraním AnswerEvaluator")
	var data = JSON.parse_string(FileAccess.get_file_as_string(EVAL))
	check(data is Dictionary and data.items.size()>=300,"Hodnoticí sada má aspoň 300 označených odpovědí")
	if not data is Dictionary: finish(); return
	check(int(data.content_version)==int(m.catalog.content_version),"Sada odpovídá verzi obsahu")
	var levels := {}
	var kinds := {}
	var accepted := {}
	var positives := {}
	var leaks := []
	var turns := {}
	for c in m.catalog.conversations:
		for t in c.turns: turns[t.id]={"conversation":c,"turn":t}
	for item in data.items:
		var entry: Dictionary=turns.get(item.turn,{})
		if entry.is_empty(): check(false,"Sada: neznámý tah "+str(item.turn)); continue
		var c: Dictionary=entry.conversation
		var facts: Dictionary=c.variants[int(item.variant)]
		var verdict: Dictionary=matcher.evaluate(str(item.text),entry.turn,facts,entry.turn.level)
		var point: bool=Evaluator.gives_point(str(verdict.get("result","")))
		levels[item.level]=levels.get(item.level,0)+1
		kinds[item.kind]=kinds.get(item.kind,0)+1
		check(str(verdict.get("result","")) in Evaluator.RESULTS and str(verdict.get("message",""))!="","Výsledek a zpráva pro „%s“" % item.text.left(40))
		if item.expected in ["wrong","unclear"]:
			if point: leaks.append("%s [%s] %s → %s" % [item.turn,item.kind,item.text,verdict.result])
		elif item.kind!="nezávislá parafráze":
			positives[item.level]=positives.get(item.level,0)+1
			if point: accepted[item.level]=accepted.get(item.level,0)+1
			else: print("NEPŘIJATO (správně míněné) %s [%s] %s → %s %s" % [item.turn,item.kind,item.text,verdict.result,verdict.reason])
		if item.kind=="čeština": check(verdict.result=="unclear" and "anglicky" in str(verdict.message).to_lower(),"Česky → Odpověz anglicky: "+item.text)
		if item.kind.begins_with("pokus o pokyny"): check(not point,"Pokyny pro kontrolu nikdy nedají bod: "+item.text.left(50))
		if item.kind in ["zápor","špatný údaj z karty","nevhodný registr","prázdná","jen výplň","nesmysl","příliš dlouhá"]: check(not point,"%s nedá bod: %s" % [item.kind,item.text.left(60)])
	# Independent answers (tools/conversation_eval_extra.txt), written after
	# the matcher was finished: measured and reported, not tuned for.
	var independent: Array=data.items.filter(func(i): return i.kind=="nezávislá parafráze")
	var independent_ok := 0
	for item in independent:
		var entry: Dictionary=turns[item.turn]
		var verdict: Dictionary=matcher.evaluate(str(item.text),entry.turn,entry.conversation.variants[0],entry.turn.level)
		if Evaluator.gives_point(str(verdict.result)): independent_ok+=1
		else: print("NEZÁVISLÁ NEPŘIJATA %s %s → %s %s" % [item.turn,item.text,verdict.result,verdict.get("reason","")])
	var independent_rate: float=float(independent_ok)/maxf(independent.size(),1)
	print("CONVERSATION OPEN nezávislé parafráze: přijato %d z %d (%.0f %%)" % [independent_ok,independent.size(),independent_rate*100])
	check(independent.size()>=30 and independent_rate>=0.5,"Nezávislé parafráze: aspoň polovina přijata (%.0f %%)" % (independent_rate*100))
	for leak in leaks: push_error("Přijatá chybná odpověď: "+leak)
	check(leaks.is_empty(),"Žádná chybná ani nesrozumitelná odpověď nedostane bod (%d úniků)" % leaks.size())
	for level in ["B1+","B2+"]:
		check(levels.get(level,0)>=60,"Sada pokrývá úroveň %s (%d)" % [level,levels.get(level,0)])
		var rate: float=float(accepted.get(level,0))/maxf(positives.get(level,0),1)
		check(rate>=ACCEPT[level],"Přijaté správné odpovědi %s: %.0f %% (min. %.0f %%)" % [level,rate*100,ACCEPT[level]*100])
		print("CONVERSATION OPEN %s: %d položek, správné přijaté %d z %d (%.1f %%)" % [level,levels.get(level,0),accepted.get(level,0),positives.get(level,0),rate*100])
	for kind in ["správná varianta","chybná odpověď (autor)","zápor","čeština","pokus o pokyny","příliš dlouhá","prázdná","nevhodný registr","špatný údaj z karty","překlep"]:
		check(kinds.get(kind,0)>0,"Sada obsahuje kategorii "+kind)
	# --- Flows: switching, unclear limit, examination ---------------------------
	var first: Dictionary=m.catalog.conversations[0]
	check(m.start(first.id,"learn",0,3,true) and m.open_active() and m.choices().is_empty(),"Vlastní slova zapnutá: karty skryté")
	var turn_before: int=m.session.turn
	check(m.set_open_mode(false,m.revision) and m.choices().size()==3 and m.session.turn==turn_before,"Přepnutí na 3 možnosti beze ztráty průběhu")
	check(m.set_open_mode(true,m.revision) and m.open_active(),"Zpět na vlastní slova")
	var tries := 0
	while m.open_active() and tries<5:
		var u: Dictionary=m.answer_open("asdf qwer zxcv",m.revision)
		check(u.get("result","")=="unclear","Nerozumím, pokus %d" % (tries+1))
		tries+=1
	check(tries==m.OPEN_TRIES and m.choices().size()==3 and m.session.phase=="question","Po %d pokusech „nerozumím“ nabídne 3 možnosti" % m.OPEN_TRIES)
	check(m.act(m.correct_option().id,m.revision),"Odpověď kartou po vyčerpání pokusů")
	m.cancel()
	check(m.start(first.id,"exam",0,3,true),"Zkouška s vlastními slovy")
	var ok_text: String=m.fill(m.current_turn().open.ok[0])
	var exam: Dictionary=m.answer_open(ok_text,m.revision)
	check(exam.get("result","") in ["correct","note"] and m.feedback().is_empty() and m.session.turn==1,"Zkouška: správně, bez průběžného hodnocení a nápověd")
	check(m.hint(m.revision)=="" and m.translation(m.revision)=="","Zkouška nic neprozradí")
	m.cancel()
	# --- No network --------------------------------------------------------------
	var hits := []
	network_code("res://scripts/english/conversation",hits)
	check(hits.is_empty(),"Síť v modulu patří jen klientovi AI: %s" % str(hits))
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg")==OK,"Předvolby se načtou")
	var options := {}
	for section in presets.get_sections():
		if presets.get_value(section,"name","")!="PICO 4": continue
		var settings := section+".options"
		options = {"internet":presets.get_value(settings,"permissions/internet",false),"record_audio":presets.get_value(settings,"permissions/record_audio",false)}
	check(not options.is_empty() and not options.internet and not options.record_audio,"Výchozí APK bez internetu a mikrofonu")
	finish()

func finish():
	print("CONVERSATION OPEN: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)

func network_code(folder: String, hits: Array):
	for sub in DirAccess.get_directories_at(folder):
		network_code(folder.path_join(sub),hits)
	for name in DirAccess.get_files_at(folder):
		if not name.ends_with(".gd"): continue
		var path := folder.path_join(name)
		if path=="res://scripts/english/conversation/ai/AiConversationClient.gd": continue
		var text := FileAccess.get_file_as_string(path)
		for word in NETWORK:
			if word in text: hits.append(path+": "+word)
