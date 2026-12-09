extends RefCounted

# 04 / Konverzace v angličtině: catalogue, one live conversation, scoring and
# saved results. No scene nodes: ConversationRoom (3D), the presentations and
# the tests drive it. Every answer carries the revision the UI was drawn with,
# so a repeated trigger, a double click, both hands at once or a repeated UI
# signal never answer twice (same contract as the former EnglishManager.act).
# An unfinished conversation is never saved or restored.

signal ai_changed
signal feedback_event(kind: String)

const CATALOG := "res://data/english/conversations.json"
const MODES := ["learn","exam"]
const MODE_NAMES := {"learn":"Učím se","practice":"Procvičování","exam":"Zkouška","ai":"Volný rozhovor s AI"}
# Level codes in IDs: B1P / B2P (P = plus), e.g. CONV-HOTEL-B2P-01.
const LEVELS := ["B1+","B2+"]
const FORMAT := 1
const MAX_ATTEMPTS := 100
# Unclear own answers before the three choices return for that turn.
const OPEN_TRIES := 3
const NEUTRAL := "Thank you. Let's go on."
const OPEN_WRONG := {"B1+":"Hmm, I'm not sure that's quite right, but let's carry on.","B2+":"I'm afraid that doesn't quite match what we discussed, but let's move on."}
const Evaluator := preload("res://scripts/english/conversation/AnswerEvaluator.gd")

# Loaded on first use (entering 04, Moje znalosti, the selection), not at game start.
var loaded_catalog: Dictionary = {}
var catalog: Dictionary:
	get:
		if loaded_catalog.is_empty(): load_catalog()
		return loaded_catalog
	set(value): loaded_catalog = value
var progress: Dictionary = {}
var session: Dictionary = {}
var revision := 0
var available := Callable()
var persist := Callable()
# Offline check of own answers; created on the first own answer.
var answer_checker = null
var evaluator:
	get:
		if answer_checker == null: answer_checker = load("res://scripts/english/conversation/OpenAnswerMatcher.gd").new()
		return answer_checker
	set(value): answer_checker = value
var rng := RandomNumberGenerator.new()
var run_serial := 0
var load_ms := 0.0
var last_save: Error = OK
var ai_run
# Teacher folder obsah/04-konverzace (ConversationSource.gd): the path used for
# the catalogue and the report of the last reading. Tests set the override.
var content_dir_override := ""
var content_report: Dictionary = {}
# Fingerprint of the packaged content (data/english/conversations.json).
var builtin_sha256 := ""

func _init():
	progress = default_progress()
	rng.randomize()

func load_catalog():
	var started := Time.get_ticks_usec()
	var parsed = JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text(CATALOG))
	loaded_catalog = parsed if parsed is Dictionary and parsed.has("conversations") else {"content_version":0,"conversations":[],"environments":[],"characters":{},"topics":{},"levels":LEVELS}
	builtin_sha256 = str(loaded_catalog.get("source_sha256",""))
	var dir := content_dir()
	content_report = {"source":"builtin","dir":dir,"files":0,"errors":[],"warnings":[],"replaced":[],"dropped":[],"origin":{}}
	# The reader is loaded only when a teacher folder exists (game start stays short).
	if dir != "" and DirAccess.dir_exists_absolute(dir) and not loaded_catalog.conversations.is_empty():
		var source = load("res://scripts/english/conversation/ConversationSource.gd")
		var result: Dictionary = source.load_folder(dir,loaded_catalog)
		loaded_catalog = result.catalog
		content_report = result.report
		# Downloaded from the school AI server (edition AI on PICO) or not.
		content_report.origin = source.origin(dir)
	content_report.conversations = loaded_catalog.conversations.size()
	content_report.ms = (Time.get_ticks_usec()-started)/1000.0
	load_ms = content_report.ms

# --content-dir=<folder> for a run from the editor; otherwise next to the EXE
# (Windows) or in the game's folder (PICO), see ConversationSource.default_dir().
func content_dir() -> String:
	if content_dir_override != "": return content_dir_override
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--content-dir="): return arg.trim_prefix("--content-dir=")
	return load("res://scripts/english/conversation/ConversationSource.gd").default_dir() if OS.has_feature("template") else ""

# „Načíst obsah znovu“: only between conversations (a running one keeps its turns).
func reload_catalog() -> bool:
	if active(): return false
	session = {}
	ai_run = null
	load_catalog()
	revision += 1
	return true

static func level_code(level: String) -> String:
	return level.replace("+","P")

static func level_of(id: String) -> String:
	var parts := id.split("-")
	return parts[2].replace("P","+") if parts.size() >= 4 else ""

static func default_progress() -> Dictionary:
	return {"format":FORMAT,"content_version":0,"results":{},"attempts":[],"ai_attempts":[],"settings":{"autoplay":true,"open_default":false},"intro_seen":false}

# The save validator has checked the known fields. Forward keys are ignored.
func load_progress(data: Dictionary):
	progress = default_progress()
	if data.is_empty(): return
	for key in data:
		if not progress.has(key): continue
		if key == "settings": progress.settings.merge(data.settings.duplicate(true),true)
		elif data[key] is Dictionary or data[key] is Array: progress[key] = data[key].duplicate(true)
		else: progress[key] = data[key]

func allowed() -> bool:
	return not available.is_valid() or available.call()

# --- Catalogue -------------------------------------------------------------

func conversation(id: String) -> Dictionary:
	for item in catalog.conversations:
		if item.id == id: return item
	return {}

func conversations(environment_id := "", level := "") -> Array:
	return catalog.conversations.filter(func(c): return (environment_id=="" or c.environment==environment_id) and (level=="" or c.level==level))

func environment(id: String) -> Dictionary:
	for item in catalog.environments:
		if item.id == id: return item
	return {}

func character(id: String) -> Dictionary:
	return catalog.characters.get(id,{})

func topic(id: String) -> Dictionary:
	return catalog.topics.get(id,{})

# --- Session ---------------------------------------------------------------

func start(id: String, mode: String, variant: int = -1, seed_value: int = 0, open_answers = null) -> bool:
	if not allowed() or not mode in MODES and mode != "ai": return false
	var item := conversation(id)
	if item.is_empty() or mode == "ai" and item.get("goals",[]).is_empty(): return false
	var with_help: bool = mode == "ai" and open_answers == true
	if variant < 0: variant = 0 if mode == "learn" or with_help else rng.randi_range(0,item.variants.size()-1)
	if variant >= item.variants.size(): return false
	run_serial += 1
	session = {"id":id,"mode":mode,"variant":variant,"seed":seed_value if seed_value != 0 else rng.randi(),"turn":0,"phase":"question",
		"answers":[],"current":{},"completed":false,"open":open_answers if open_answers is bool else bool(progress.settings.open_default),
		"run":run_serial,"saved":false,"save_error":"","translation_turns":0,"hint_turns":0,"open_turns":0}
	ai_run = load("res://scripts/english/conversation/ai/AiConversationRun.gd").new(item,variant,with_help) if mode == "ai" else null
	if ai_run != null: session.open = false
	begin_turn()
	revision += 1
	return true

func cancel():
	ai_run = null
	session = {}
	revision += 1

func active() -> bool:
	return not session.is_empty() and not session.completed

func study_mode() -> String:
	var mode: String = session.get("mode","learn")
	if mode == "ai": return "learn" if ai_run.learn else "exam"
	return mode

func shows_transcript() -> bool:
	return study_mode() == "learn"

func definition() -> Dictionary:
	return conversation(session.id) if not session.is_empty() else {}

func facts() -> Dictionary:
	if session.is_empty(): return {}
	return definition().variants[int(session.variant)]

func fill(text: String) -> String:
	return text.format(facts()) if not session.is_empty() else text

func turn_count() -> int:
	return definition().turns.size() if not session.is_empty() else 0

func current_turn() -> Dictionary:
	if session.is_empty() or session.completed: return {}
	return definition().turns[int(session.turn)]

func position_text() -> String:
	if session.is_empty(): return ""
	if ai_active(): return "Tah %d z %d" % [mini(ai_run.rows.size()+1,ai_run.MAX_TURNS),ai_run.MAX_TURNS]
	if session.completed: return "Hotovo · %d z %d" % [score(),turn_count()]
	return "Otázka %d z %d" % [int(session.turn)+1,turn_count()]

func speaker() -> Dictionary:
	var turn := current_turn()
	return character(turn.speaker) if not turn.is_empty() else character(definition().get("character",""))

func speaker_name_for(index: int) -> String:
	var turns: Array = definition().get("turns",[])
	if index < 0 or index >= turns.size(): return ""
	return character(turns[index].speaker).get("name","")

func card_text() -> String:
	return fill(definition().card) if not session.is_empty() else ""

func npc_text() -> String:
	if ai_active(): return ai_run.npc
	var turn := current_turn()
	return fill(turn.npc) if not turn.is_empty() else ""

func begin_turn():
	# A turn without „musí obsahovat“ (teacher content) cannot check an own answer: three choices at once.
	session.current = {"tries":0,"first":"","first_text":"","first_ok":false,"answered":false,"solved":false,"unclear":0,"fallback":not open_possible(),
		"translation":false,"hint":false,"last":{},"order":shuffled_order(),"open_last":{}}
	session.phase = "question"

# Stable for one attempt, different for every new attempt (seed) and turn.
func shuffled_order() -> Array:
	var ids: Array = current_turn().options.map(func(o): return o.id)
	var random := RandomNumberGenerator.new()
	random.seed = hash(str(session.seed)+":"+str(session.turn))
	for i in range(ids.size()-1,0,-1):
		var j := random.randi_range(0,i)
		var swap = ids[i]; ids[i] = ids[j]; ids[j] = swap
	return ids

func option(id: String) -> Dictionary:
	for item in current_turn().get("options",[]):
		if item.id == id: return item
	return {}

func correct_option(turn: Dictionary = {}) -> Dictionary:
	if turn.is_empty(): turn = current_turn()
	for item in turn.get("options",[]):
		if item.correct: return item
	return {}

# Three choices in the attempt's order; never says which one is correct.
func choices() -> Array:
	if not active() or session.phase != "question" or ai_active() or (session.open and not session.current.fallback): return []
	var list := []
	for id in session.current.order:
		list.append({"id":id,"text":fill(option(id).text)})
	return list

# The turn can check an own answer (it has „musí obsahovat“).
func open_possible() -> bool:
	return not current_turn().get("open",{}).get("need",[]).is_empty()

func open_active() -> bool:
	return active() and not ai_active() and session.open and not session.current.fallback

func ready_for_answer(token: int) -> bool:
	return allowed() and active() and token == revision and session.phase == "question"

func act(option_id: String, token: int) -> bool:
	if not ready_for_answer(token) or ai_active() or (session.open and not session.current.fallback): return false
	var chosen := option(option_id)
	if chosen.is_empty(): return false
	revision += 1
	register(bool(chosen.correct),option_id,"",{})
	return true

func answer_open(text: String, token: int) -> Dictionary:
	if not ready_for_answer(token) or not open_active(): return {}
	var turn := current_turn()
	var result: Dictionary = evaluator.evaluate(text,turn,facts(),turn.get("level",definition().level))
	if not result.get("result","") in Evaluator.RESULTS: result = {"result":"unclear","message":"Odpověď nejde vyhodnotit.","checked":Evaluator.CHECKED,"reason":"invalid"}
	revision += 1
	session.current.open_last = result.duplicate()
	match result.result:
		"empty": pass
		"unclear":
			session.current.unclear += 1
			if session.current.unclear >= OPEN_TRIES: session.current.fallback = true
		_: register(Evaluator.gives_point(result.result),"open",text.strip_edges().left(300),result)
	return result

# Back to the three choices at any time without losing the progress.
func set_open_mode(value: bool, token: int) -> bool:
	if not allowed() or not active() or ai_active() or token != revision: return false
	if session.open == value: return true
	session.open = value
	revision += 1
	return true

func register(correct: bool, choice_id: String, text: String, open_result: Dictionary):
	var current: Dictionary = session.current
	current.tries += 1
	if not current.answered:
		current.answered = true
		current.first = choice_id
		current.first_text = text
		current.first_ok = correct
		current.first_open = open_result.duplicate()
	if correct: current.solved = true
	current.last = {"choice":choice_id,"text":text,"correct":correct,"open":open_result.duplicate()}
	if session.mode == "exam":
		feedback_event.emit("submitted")
		advance()
	else:
		session.phase = "feedback"
		feedback_event.emit("ok" if correct else "retry")

func can_continue() -> bool:
	if not active() or session.phase != "feedback": return false
	return session.current.solved or int(session.current.tries) >= 2

func continue_turn(token: int) -> bool:
	if not allowed() or token != revision or not can_continue(): return false
	revision += 1
	advance()
	return true

# Learning mode: answer the same turn again after a mistake (the score keeps the first attempt).
func retry_turn(token: int) -> bool:
	if not allowed() or token != revision or not active() or session.phase != "feedback" or session.mode != "learn" or session.current.solved: return false
	revision += 1
	session.phase = "question"
	session.current.last = {}
	return true

func advance():
	var current: Dictionary = session.current
	var turn := current_turn()
	session.answers.append({"turn":int(session.turn),"id":turn.id,"correct":bool(current.first_ok),"choice":current.first,"text":current.first_text,
		"open":current.get("first_open",{}).get("result",""),"open_message":str(current.get("first_open",{}).get("message","")),"translation":current.translation,"hint":current.hint,"tries":int(current.tries),"fallback":current.fallback})
	if current.translation: session.translation_turns += 1
	if current.hint: session.hint_turns += 1
	if current.first == "open": session.open_turns += 1
	if int(session.turn)+1 >= turn_count():
		finish()
		return
	session.turn += 1
	begin_turn()

func translation(token: int) -> String:
	if not allowed() or not active() or token != revision or session.mode != "learn": return ""
	session.current.translation = true
	return fill(current_turn().npc_cs)

func hint(token: int) -> String:
	if not allowed() or not active() or token != revision or session.mode != "learn": return ""
	session.current.hint = true
	var turn := current_turn()
	var names := []
	for id in turn.topics: names.append(topic(id).get("title",id))
	return fill(turn.hint)+"\nTeorie: "+", ".join(names)

# What the UI may show after an answer. The examination reveals nothing.
func feedback() -> Dictionary:
	if not active() or session.phase != "feedback": return {}
	var last: Dictionary = session.current.last
	var turn := current_turn()
	var chosen := option(last.choice) if last.choice != "open" else {}
	var right := correct_option(turn)
	var result := {"correct":last.correct,"choice":last.choice,"reaction":"","explanation":"","correct_text":"","open":last.open}
	if last.choice == "open":
		result.reaction = fill(right.reaction) if last.correct else OPEN_WRONG.get(turn.get("level",definition().level),OPEN_WRONG["B1+"])
		result.explanation = str(last.open.get("message",""))+("" if last.correct else " Správně by bylo například: "+fill(right.text))
	else:
		result.reaction = fill(chosen.reaction)
		result.explanation = fill(chosen.explanation)
	if not last.correct and int(session.current.tries) >= 2: result.correct_text = fill(right.text)
	return result

# Reaction line for the character: neutral in the examination.
func reaction_text() -> String:
	if session.is_empty(): return ""
	if session.mode == "exam": return NEUTRAL
	return feedback().get("reaction","")

func score() -> int:
	if session.is_empty(): return 0
	return session.answers.filter(func(a): return a.correct).size()

func percent(value: int, total: int) -> int:
	return roundi(100.0*value/maxi(total,1))

func finish():
	if ai_run != null:
		finish_ai(session.mode!="exam")
		return
	session.completed = true
	session.phase = "summary"
	var item := definition()
	var total := turn_count()
	var value := score()
	var record := {"id":item.id,"mode":session.mode,"variant":int(session.variant),"score":value,"total":total,"time":int(Time.get_unix_time_from_system()),
		"translation":int(session.translation_turns),"hints":int(session.hint_turns),"open":int(session.open_turns),"content":int(catalog.content_version)}
	var old := result(item.id)
	# Compare the fractions without rounding. A tie keeps the original best.
	var better := old.is_empty() or value * int(old.total) > int(old.best) * total
	progress.results[item.id] = {"best":value if better else int(old.best),"total":total if better else int(old.total),
		"attempts":int(old.get("attempts",0))+1,"last":value,"last_total":total,
		"level":item.level,"environment":item.environment,"content":int(catalog.content_version)}
	progress.attempts.append(record)
	while progress.attempts.size() > MAX_ATTEMPTS: progress.attempts.pop_front()
	progress.content_version = int(catalog.content_version)
	session.record = record
	last_save = persist.call() if persist.is_valid() else OK
	session.saved = last_save == OK
	session.save_error = "" if session.saved else "Výsledek se nepodařilo uložit (chyba %d). Zkus uložit znovu." % last_save
	# The final exam answer opens the summary in the same transaction.
	if session.mode!="exam": feedback_event.emit("finished")

func retry_save() -> bool:
	if session.is_empty() or not session.completed or session.saved: return session.get("saved",false)
	last_save = persist.call() if persist.is_valid() else OK
	session.saved = last_save == OK
	session.save_error = "" if session.saved else "Výsledek se nepodařilo uložit (chyba %d)." % last_save
	return session.saved

# Full review: chosen and correct sentence, why, theory topics, useful phrases.
func summary() -> Dictionary:
	if session.is_empty() or not session.completed: return {}
	if ai_run != null: return ai_summary()
	var item := definition()
	var rows := []
	var phrases := []
	var topics_seen := []
	for answer in session.answers:
		var turn: Dictionary = item.turns[int(answer.turn)]
		var right := correct_option(turn)
		var chosen := {}
		for o in turn.options:
			if o.id == answer.choice: chosen = o
		var explanation := fill(chosen.explanation) if not chosen.is_empty() else (str(answer.get("open_message",""))+" "+fill(right.explanation)).strip_edges()
		var topic_rows := []
		for id in turn.topics:
			topic_rows.append({"id":id,"title":topic(id).get("title",id)})
			if not id in topics_seen: topics_seen.append(id)
		rows.append({"number":int(answer.turn)+1,"npc":fill(turn.npc),"chosen":answer.text if answer.choice == "open" else fill(chosen.get("text","")),
			"own":answer.choice == "open","correct":answer.correct,"correct_text":fill(right.text),"explanation":explanation,"topics":topic_rows,
			"open":answer.open,"translation":answer.translation,"hint":answer.hint})
		phrases.append(fill(right.text))
	var value := score()
	return {"id":item.id,"title":item.title,"level":item.level,"environment":item.environment,"mode":session.mode,"score":value,"total":turn_count(),
		"percent":percent(value,turn_count()),"rows":rows,"phrases":phrases,"topics":topics_seen.map(func(id): return {"id":id,"title":topic(id).get("title",id)}),
		"saved":session.saved,"save_error":session.save_error}

# --- Results ---------------------------------------------------------------

func result(id: String) -> Dictionary:
	return progress.results.get(id,{})

# Combine the best pair from each completed scenario, including older counts.
func best_for(environment_id: String) -> Dictionary:
	var done := 0
	var best_sum := 0
	var total_sum := 0
	var items := conversations(environment_id)
	for item in items:
		var saved := result(item.id)
		if saved.is_empty(): continue
		done += 1
		best_sum += int(saved.best)
		total_sum += int(saved.total)
	return {"done":done,"count":items.size(),"best":best_sum,"total":total_sum,"percent":percent(best_sum,total_sum) if done > 0 else -1}

func progress_text(environment_id: String) -> String:
	var best := best_for(environment_id)
	var count := "%d z %d rozhovorů" % [best.done,best.count]
	return "%s · %d %%" % [count,best.percent] if best.done > 0 else count

func setting(key: String):
	return progress.settings.get(key,default_progress().settings.get(key))

func set_setting(key: String, value) -> Error:
	if not default_progress().settings.has(key): return ERR_INVALID_PARAMETER
	progress.settings[key] = value
	return persist.call() if persist.is_valid() else OK

# Free AI dialogue ----------------------------------------------------------

func ai_active() -> bool:
	return ai_run != null and active() and not ai_run.fallback

func ai_checklist() -> String:
	return ai_run.checklist() if ai_active() else ""

func change_ai_phase(phase: String):
	session.phase = phase
	revision += 1
	ai_changed.emit()

func answer_ai_async(raw_text: String, token: int, relay) -> bool:
	if not ai_active() or not allowed() or token != revision or session.phase not in ["question","ai_review"]: return false
	if ai_run.ended: return false
	var text := raw_text.strip_edges()
	if text.is_empty() or text.length()>300: return false
	ai_run.transcript = text
	if ai_run.private_text(text):
		ai_run.message = "private_data"
		change_ai_phase("ai_review")
		return false
	ai_run.message = ""
	var payload: Dictionary = ai_run.payload()
	payload.student_text = text
	var responding_run = ai_run
	var expected := revision+1
	change_ai_phase("ai_wait")
	var result: Dictionary = await relay.dialogue("/v1/turn",payload)
	if ai_run != responding_run or revision != expected: return false
	if not result.ok or not ai_run.accept(result.data,text,catalog.topics):
		ai_run.message = result.error if not result.ok else "invalid_response"
		var rejected: bool = ai_run.message in ["private_data","turn_refused","reply_english","reply_politely","turn_busy"]
		change_ai_phase("ai_review" if rejected else "ai_error")
		return false
	feedback_event.emit("submitted")
	if ai_run.ended:
		await finish_ai_async(revision,relay,true)
	else: change_ai_phase("question")
	return true

func finish_ai_async(token: int, relay, after_turn := false):
	if not ai_active() or token != revision or session.phase == "ai_finishing": return
	if session.phase == "ai_wait" and not after_turn: return
	var responding_run = ai_run
	var expected := revision+1
	change_ai_phase("ai_finishing")
	var response: Dictionary = await relay.dialogue("/v1/finish",ai_run.payload())
	if ai_run != responding_run or revision != expected: return
	ai_run.apply_review(response.data if response.ok else {},catalog.topics)
	finish_ai(not after_turn)

func ai_fallback(token: int) -> bool:
	if not ai_active() or token != revision or session.phase != "ai_error": return false
	ai_run.fallback = true
	ai_run.transcript = ""
	session.mode = "learn" if ai_run.learn else "exam"
	session.turn = mini(ai_run.rows.size(),turn_count()-1)
	session.open = false
	begin_turn()
	revision += 1
	ai_changed.emit()
	return true

func finish_ai(with_feedback := true):
	if session.completed: return
	var result: String = ai_run.outcome()
	var goals: Array = ai_run.verified.map(func(goal): return goal.id)
	var topics: Array = []
	for row in ai_run.rows:
		for topic_row in row.topics:
			if topic_row.id not in topics: topics.append(topic_row.id)
	for topic_row in ai_run.review.get("topics",[]):
		if topic_row.id not in topics: topics.append(topic_row.id)
	var record := {"id":session.id,"time":int(Time.get_unix_time_from_system()),"content":int(catalog.content_version),
		"score":ai_run.rows.filter(func(r): return r.correct).size(),"total":ai_run.rows.size(),
		"outcome":result,"goals":goals,"topics":topics}
	if record.total>0 or not ai_run.fallback:
		progress.ai_attempts.append(record)
		while progress.ai_attempts.size()>50: progress.ai_attempts.pop_front()
		progress.content_version = int(catalog.content_version)
	session.record = record
	last_save = persist.call() if persist.is_valid() else OK
	session.saved = last_save == OK
	session.save_error = "" if session.saved else "Výsledek se nepodařilo uložit (chyba %d)." % last_save
	session.completed = true
	if with_feedback: feedback_event.emit("finished")
	change_ai_phase("summary")

func ai_summary() -> Dictionary:
	var item := definition()
	var record: Dictionary = session.record
	var rows: Array = ai_run.rows.duplicate(true)
	for answer in session.answers:
		var turn: Dictionary = item.turns[int(answer.turn)]
		var selected := {}
		for choice in turn.options:
			if choice.id == answer.choice: selected = choice
		rows.append({"number":rows.size()+1,"npc":fill(turn.npc),"chosen":fill(selected.get("text","")),"own":false,
			"correct":answer.correct,"correct_text":fill(correct_option(turn).text),"explanation":fill(selected.get("explanation","")),
			"topics":ai_run.known_topics(turn.topics,catalog.topics,10),"open":"","translation":answer.translation,"hint":answer.hint})
	var correct: int = rows.filter(func(row): return row.correct).size()
	return {"id":item.id,"title":item.title,"level":item.level,"environment":item.environment,"mode":"ai",
		"score":correct,"total":rows.size(),"percent":percent(correct,rows.size()),"rows":rows,"phrases":[],
		"topics":ai_run.review.get("topics",[]),"saved":session.saved,"save_error":session.save_error,
		"outcome":record.outcome,"goal_state":ai_run.goal_state.duplicate(true),"review":ai_run.review,"fallback":ai_run.fallback,
		"ai_score":record.score,"ai_total":record.total,
		"turn_limit_reached":record.total>=ai_run.MAX_TURNS and record.outcome!="splněno"}

func ai_best(id: String) -> String:
	var outcomes := ["nesplněno","částečně","splněno"]
	var best := -1
	for attempt in progress.ai_attempts:
		if attempt.id == id: best = maxi(best,outcomes.find(attempt.outcome))
	return outcomes[best] if best >= 0 else ""
