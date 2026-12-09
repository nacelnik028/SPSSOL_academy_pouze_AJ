extends SceneTree

# 04 / Konverzace v angličtině — logic without the 3D room: every conversation
# in all three modes, "X z N" scoring, one answer per revision (repeated and
# concurrent choices), shuffling keeps the meaning, the examination reveals
# nothing, results by environment, saving and loading, an old save without the
# branch, truthful report of a failed write, own answers (offline check).

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Game=preload("res://scripts/core/GameManager.gd")
const Manager=preload("res://scripts/english/conversation/ConversationManager.gd")
const Validator=preload("res://scripts/progression/SaveValidator.gd")
var checks=0
var failures=0
var tag=""

func _init():
	tag=str(OS.get_process_id())
	preload("res://scripts/xr/VRSettings.gd").path_override="user://academy_test_conversation_model_"+tag+"_vr.cfg"
	Saves.path_override="user://academy_test_conversation_model_%s.json" % tag
	Display.path_override="user://academy_test_conversation_model_%s.cfg" % tag
	Saves.save_game({},true)
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func correct_id(m) -> String:
	for o in m.current_turn().options:
		if o.correct: return o.id
	return ""

func wrong_id(m) -> String:
	for o in m.current_turn().options:
		if not o.correct: return o.id
	return ""

# Plays one conversation: pattern[i] true = answer turn i correctly at first.
func play(m, id: String, mode: String, pattern: Array, seed_value: int = 0) -> Dictionary:
	check(m.start(id,mode,-1,seed_value,false),"Start "+id+" "+mode)
	var n: int=m.turn_count()
	for i in n:
		check(m.position_text()=="Otázka %d z %d" % [i+1,n],"Průběh otázky %d %s" % [i+1,id])
		var good: bool=pattern[i%pattern.size()]
		var turn_id: String=m.current_turn().id
		check(m.choices().size()==3,"Tři možnosti "+turn_id)
		check(m.act(correct_id(m) if good else wrong_id(m),m.revision),"Odpověď "+turn_id)
		if mode=="exam": continue
		var fb: Dictionary=m.feedback()
		check(fb.correct==good and fb.explanation!="" and fb.reaction!="","Vyhodnocení a reakce "+id)
		if mode=="learn" and not good:
			check(not m.continue_turn(m.revision) or false,"Učím se: po první chybě nejde přeskočit")
			check(m.retry_turn(m.revision),"Učím se: Zkusit znovu")
			check(m.act(correct_id(m),m.revision),"Učím se: oprava")
		check(m.continue_turn(m.revision),"Pokračovat "+id)
	check(m.session.completed,"Dokončeno "+id+" "+mode)
	return m.summary()

func check_mixed_counts(save: Dictionary):
	var id := "CONV-HOTEL-B1P-01"
	var fixture := save.duplicate(true)
	fixture.conversation = Manager.default_progress()
	fixture.conversation.content_version = 3
	fixture.conversation.results[id] = {"best":7,"total":7,"attempts":1,"last":7,"level":"B1+","environment":"hotel","content":3}
	fixture.conversation.attempts = [{"id":id,"mode":"practice","variant":0,"score":7,"total":7,"content":3}]
	check(Validator.new().valid(fixture) and Saves.save_game(fixture,true)==OK,"Izolovaný save ve formátu vydané verze 2.4.0")
	var game := Game.new()
	check(game.conversation.result(id).total==7 and game.conversation.progress.attempts[0].mode=="practice","Starý výsledek se načetl s původním jmenovatelem")
	game.enter_english()
	var pattern := [true,true,true,true,true,true,true,true,false]
	var summary := play(game.conversation,id,"exam",pattern)
	check(summary.saved and summary.score==8 and summary.total==9,"Nový pokus má 8 z 9 a lze ho uložit")
	var loaded := Game.new()
	var result: Dictionary = loaded.conversation.result(id)
	check(result.best==7 and result.total==7 and result.last==8 and result.last_total==9,"Po načtení jsou nejlepší 7 z 7 a poslední 8 z 9")
	var attempts: Array = loaded.conversation.progress.attempts
	check(attempts.size()==2 and attempts[0].score==7 and attempts[0].total==7 and attempts[1].score==8 and attempts[1].total==9,"Historie zachová obě dvojice")
	var combined: Dictionary = loaded.conversation.best_for("hotel")
	check(combined.best==7 and combined.total==7 and combined.percent==100,"Souhrn vychází z nejlepšího pokusu")
	loaded.enter_english()
	play(loaded.conversation,id,"exam",[true])
	check(loaded.conversation.result(id).total==7 and loaded.conversation.result(id).last_total==9,"Při shodném podílu zůstane dřívější nejlepší výsledek")

func run():
	var m=Manager.new()
	check(m.catalog.content_version>=1 and not m.catalog.conversations.is_empty(),"Katalog rozhovorů načtený")
	check(m.load_ms<500.0,"Načtení katalogu do 500 ms (%.1f ms)" % m.load_ms)
	print("CONVERSATION LOAD %.2f ms, %d rozhovorů" % [m.load_ms,m.catalog.conversations.size()])
	var states={}
	# Every conversation in both modes: all correct = N z N, all wrong = 0 z N.
	for item in m.catalog.conversations:
		for mode in m.MODES:
			var all_good=play(m,item.id,mode,[true])
			check(all_good.score==all_good.total and all_good.total==item.turns.size() and all_good.percent==100,"Vše správně = N z N "+item.id+" "+mode)
			check(all_good.rows.size()==item.turns.size() and all_good.rows.all(func(r): return r.correct and r.correct_text!="" and r.explanation!="" and not r.topics.is_empty()),"Rozbor tahů "+item.id)
			var all_bad=play(m,item.id,mode,[false])
			check(all_bad.score==0 and all_bad.rows.all(func(r): return not r.correct and r.chosen!=r.correct_text),"Vše chybně = 0 z N "+item.id+" "+mode)
		var mixed=play(m,item.id,"exam",[true,false,true])
		var expected=0
		for i in item.turns.size(): expected+=1 if [true,false,true][i%3] else 0
		check(mixed.score==expected and mixed.percent==roundi(100.0*expected/item.turns.size()),"Smíšené skóre %d z %d" % [mixed.score,mixed.total])
		states[item.id]=mixed
	var first_id: String=m.catalog.conversations[0].id
	# Learning mode counts the first attempt even after a correct retry.
	check(m.start(first_id,"learn",0,7,false),"Učím se start")
	m.act(wrong_id(m),m.revision); m.retry_turn(m.revision); m.act(correct_id(m),m.revision)
	check(m.can_continue() and m.session.current.first_ok==false,"Učím se: první pokus se počítá")
	# One answer per revision: repeated trigger, double click, both hands at once.
	check(m.start(first_id,"learn",0,11,false),"Start pro revize")
	var token: int=m.revision
	var answer=correct_id(m)
	check(m.act(answer,token),"První stisk")
	check(not m.act(answer,token),"Opakovaný stisk se starou revizí nic nedělá")
	check(not m.act(wrong_id(m),token),"Druhá ruka se stejnou revizí nic nedělá")
	check(m.session.current.tries==1,"Jen jedna odpověď v tahu")
	var next_token: int=m.revision
	check(m.continue_turn(next_token) and not m.continue_turn(next_token),"Pokračovat jen jednou")
	check(m.session.turn==1 and m.session.answers.size()==1,"Jeden zaznamenaný tah")
	check(not m.act(correct_id(m),token),"Stará revize ani v dalším tahu")
	# Shuffling: order differs between attempts, meaning (id → text, correctness) stays.
	var orders={}
	var texts={}
	for s in range(1,25):
		m.start(first_id,"exam",0,s,false)
		var ids=m.choices().map(func(c): return c.id)
		orders[str(ids)]=true
		for c in m.choices(): texts[c.id]=texts.get(c.id,c.text)
		check(m.choices().all(func(c): return texts[c.id]==c.text and not c.has("correct")),"Míchání nemění text ani neprozrazuje správnost")
		m.start(first_id,"exam",0,s,false)
		check(str(m.choices().map(func(c): return c.id))==str(ids),"Stejné pořadí v rámci pokusu (stejné semínko)")
	check(orders.size()>=4,"Pořadí se mezi pokusy mění (%d různých)" % orders.size())
	var first_positions={}
	for s in range(1,61):
		m.start(first_id,"exam",0,s,false)
		var pos=m.choices().map(func(c): return c.id).find(correct_id(m))
		first_positions[pos]=first_positions.get(pos,0)+1
	check(first_positions.size()==3 and first_positions.values().all(func(v): return v>=8),"Správná možnost na všech pozicích "+str(first_positions))
	# Examination: no translation, hint, verdict or reaction until the summary.
	check(m.start(first_id,"exam",-1,5,false),"Zkouška start")
	check(m.translation(m.revision)=="" and m.hint(m.revision)=="","Zkouška bez překladu a nápovědy")
	m.act(wrong_id(m),m.revision)
	check(m.feedback().is_empty() and m.session.phase=="question" and m.session.turn==1,"Zkouška nic neprozradí a pokračuje")
	check(m.reaction_text()==m.NEUTRAL,"Zkouška: neutrální reakce postavy")
	check(m.summary().is_empty(),"Souhrn až po dokončení")
	check(m.MODES==["learn","exam"] and not m.start(first_id,"practice",0,3,false),"Procvičování nelze zahájit")
	check(not m.shows_transcript(),"Zkouška bez přepisu")
	check(m.start(first_id,"learn",0,3,false) and m.shows_transcript() and "Teorie:" in m.hint(m.revision),"Učím se: přepis a nápověda s tématem teorie")
	check(m.translation(m.revision)!="" and m.session.current.translation,"Učím se: použitý překlad zaznamenán")
	# Variants: learning starts with 0; the examination draws a card.
	var drawn={}
	for s in 30:
		m.start(first_id,"exam",-1,0,false); drawn[m.session.variant]=true
	check(drawn.size()>=2,"Zkouška losuje varianty karty")
	check(m.start(first_id,"learn",-1,0,false) and m.session.variant==0,"Učím se začíná variantou 0")
	check(m.card_text()!="" and not "{" in m.card_text(),"Karta cestovatele vyplněná")
	# Own answers: switch both ways without losing progress; unclear → three choices after 3 tries.
	check(m.start(first_id,"learn",0,9,true),"Start s vlastními slovy")
	check(m.choices().is_empty() and m.open_active(),"Vlastní slova: karty skryté")
	var t0: int=m.session.turn
	check(m.set_open_mode(false,m.revision) and m.choices().size()==3 and m.session.turn==t0,"Přepnutí na tři možnosti beze ztráty průběhu")
	check(m.set_open_mode(true,m.revision) and m.open_active(),"Zpět na vlastní slova")
	var ok_text: String=m.fill(m.current_turn().open.ok[0])
	var verdict: Dictionary=m.answer_open(ok_text,m.revision)
	check(verdict.get("result","") in ["correct","note"] and m.session.phase=="feedback","Vlastní správná odpověď: "+ok_text+" → "+str(verdict))
	check(m.continue_turn(m.revision),"Pokračovat po vlastní odpovědi")
	for i in 3:
		var u: Dictionary=m.answer_open("asdf qwer",m.revision)
		check(u.result=="unclear","Nerozumím "+str(i))
	check(m.session.current.fallback and m.choices().size()==3,"Po třech nerozumím se nabídnou tři možnosti")
	check(m.answer_open("x",m.revision).is_empty(),"V záložních možnostech se vlastní odpověď neposílá")
	check(m.act(correct_id(m),m.revision) and m.session.current.first_ok,"Po nerozumím se počítá první skutečná odpověď")
	check(m.start(first_id,"exam",0,9,true),"Zkouška s vlastními slovy")
	var exam_open: Dictionary=m.answer_open(m.fill(m.current_turn().open.bad[0]),m.revision)
	check(exam_open.result=="wrong" and m.feedback().is_empty() and m.session.turn==1,"Zkouška: vlastní odpověď bez průběžného hodnocení")
	# Saving and loading through the game; unfinished conversations are not saved.
	var game=Game.new()
	game.enter_english()
	var c=game.conversation
	check(c.allowed(),"Konverzace dostupná v režimu 3")
	var summary=play(c,first_id,"learn",[true,true,false])
	check(summary.saved and c.session.saved,"Výsledek uložen")
	var level: String=c.conversation(first_id).level
	check(c.result(first_id).best==summary.score and c.result(first_id).level==level,"Výsledek s úrovní")
	var progress: Dictionary = c.best_for(c.conversation(first_id).environment)
	check(progress.done==1 and progress.count==c.conversations("hotel").size() and progress.best==summary.score and progress.total==summary.total,"Společný souhrn prostředí")
	play(c,first_id,"exam",[true])
	c.start(first_id,"learn",0,1,false); c.act(correct_id(c),c.revision)
	check(game.save()==OK,"Uložení s rozpracovaným rozhovorem")
	var file=JSON.parse_string(FileAccess.get_file_as_string(Saves.save_path()))
	check(file.has("conversation") and not file.conversation.has("session") and file.conversation.attempts.size()==2,"Rozpracovaný rozhovor se neukládá")
	check(Validator.new().valid(file),"Uložený soubor projde validací")
	var old_practice: Dictionary = file.duplicate(true)
	old_practice.conversation.attempts[0].mode="practice"
	check(Validator.new().valid(old_practice),"Dřívější výsledek z Procvičování zůstává podporovaný")
	var reloaded=Game.new()
	check(reloaded.conversation.result(first_id).best==maxi(summary.score,c.result(first_id).best) and reloaded.conversation.result(first_id).attempts==2,"Načtení výsledků")
	check(reloaded.conversation.session.is_empty(),"Rozpracovaný rozhovor se neobnoví")
	check_mixed_counts(file)
	# Limit of 100 attempts.
	for i in 105: c.progress.attempts.append(c.progress.attempts[0].duplicate())
	play(c,first_id,"learn",[true])
	check(c.progress.attempts.size()==c.MAX_ATTEMPTS,"Nejvýš 100 pokusů")
	check(Validator.new().conversation(c.progress),"Plný seznam pokusů je platný")
	# A failed write is reported truthfully and can be retried.
	c.persist=func(): return ERR_FILE_CANT_WRITE
	var failed=play(c,first_id,"learn",[true])
	check(not failed.saved and "nepodařilo" in failed.save_error,"Selhání zápisu pravdivě")
	c.persist=func(): return OK
	check(c.retry_save() and c.summary().saved,"Opakované uložení")
	# An old save without the branch loads with defaults.
	var old=JSON.parse_string(FileAccess.get_file_as_string(Saves.save_path()))
	old.erase("conversation")
	check(Validator.new().valid(old),"Starý save bez větve je platný")
	Saves.save_game(old,true)
	var legacy=Game.new()
	check(legacy.conversation.progress.results.is_empty() and legacy.conversation.progress.settings.autoplay==true,"Starý save: výchozí větev")
	# Invalid branches are rejected.
	var v=Validator.new()
	var bad_cases=[{"format":2},{"format":1,"results":{"LON01":{"best":1,"total":6,"attempts":1}}},{"format":1,"results":{"CONV-HOTEL-B1P-01":{"best":9,"total":6,"attempts":1}}},
		{"format":1,"attempts":[{"id":"CONV-HOTEL-B1P-01","mode":"exam","variant":0,"score":1,"total":6,"translation":1}]},{"format":1,"settings":{"autoplay":"yes"}},{"format":1,"session":{}},
		{"format":1,"results":{"CONV-HOTEL-B1P-01":{"best":1,"total":7,"attempts":1,"level":"B2+"}}}]
	for case in bad_cases: check(not v.conversation(case),"Neplatná větev odmítnuta "+str(case))
	check(v.conversation({}) and v.conversation({"format":1,"results":{"CONV-STATION-B1P-02":{"best":3,"total":7,"attempts":2}}}),"Výsledek budoucího prostředí zůstává platný")
	game=null; reloaded=null; legacy=null
	print("CONVERSATION MODEL: %d checks, %d failures" % [checks,failures])
	for suffix in [".json",".json.bak",".cfg","_vr.cfg"]:
		var path="user://academy_test_conversation_model_"+tag+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures else 0)
