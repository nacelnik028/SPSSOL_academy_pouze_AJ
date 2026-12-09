extends RefCounted

const MAX_TURNS := 12
const MAX_TEXT := 300
const RESULTS := ["correct","note","wrong","unclear"]
const OUTCOME := {"splněno":"Úkol splněn","částečně":"Úkol splněn částečně","nesplněno":"Úkol nesplněn"}

var item: Dictionary
var card_facts: Dictionary
var variant: int
var learn: bool
var history: Array = []
var goal_state: Array = []
var verified: Array = []
var proof := ""
var rows: Array = []
var npc := ""
var translation := ""
var transcript := ""
var message := ""
var fallback := false
var ended := false
var review: Dictionary = {}

func _init(definition: Dictionary, index: int, with_help: bool):
	item = definition
	variant = index
	learn = with_help
	card_facts = item.variants[variant]
	npc = item.turns[0].npc.format(card_facts)
	translation = item.turns[0].npc_cs.format(card_facts)
	for goal in item.get("goals",[]):
		goal_state.append({"id":goal.id,"label":str(goal.label).format(card_facts),"required":goal.required})

func payload() -> Dictionary:
	return {"conversation_id":item.id,"variant":variant,"level":item.level,
		"history":history,"goals_done":verified,"state_proof":proof}

func accept(data: Dictionary, student: String, topics: Dictionary) -> bool:
	if ended or rows.size()>=MAX_TURNS: return false
	var count := rows.size()+1
	if not valid_turn(data,count): return false
	var done: Array = data.goals_done
	if done.size() > goal_state.size(): return false
	var next: Array = verified.duplicate(true)
	var ids: Array = next.map(func(goal): return goal.id)
	for goal in done:
		if not goal is Dictionary or not goal.get("id") is String or goal.id in ids: return false
		if not goal_state.any(func(entry): return entry.id == goal.id): return false
		if not valid_text(goal.get("evidence"),MAX_TEXT) or not numeric_equal(goal.get("turn"),count): return false
		next.append({"id":goal.id,"evidence":goal.evidence,"turn":count})
		ids.append(goal.id)
	var proposed: Array = goal_state.duplicate(true)
	for entry in proposed:
		for goal in next:
			if entry.id == goal.id: entry.merge(goal,true)
	# Rebuild the checklist from the local catalogue and the individually verified IDs.
	goal_state = proposed
	ended = count>=MAX_TURNS or completed()
	verified = next
	proof = data.state_proof
	history.append_array([{"role":"student","text":student},{"role":"npc","text":data.npc_reply}])
	npc = limited_reply(data.npc_reply)
	translation = data.npc_reply_cs
	rows.append({"number":count,"npc":npc,"chosen":student,"own":true,"correct":data.result in ["correct","note"],
		"open":data.result,"explanation":data.feedback_cs,"topics":known_topics(data.topics,topics,5),
		"translation":false,"hint":false,"correct_text":"","ai":true})
	transcript = ""
	message = ""
	return true

func valid_turn(data: Dictionary, count: int) -> bool:
	return numeric_equal(data.get("turn"),count) and data.get("result","") in RESULTS \
		and valid_text(data.get("npc_reply"),MAX_TEXT) and valid_text(data.get("npc_reply_cs"),MAX_TEXT) \
		and valid_text(data.get("feedback_cs"),MAX_TEXT) and data.get("topics") is Array \
		and data.get("goals_done") is Array and data.get("conversation_done") is bool \
		and valid_text(data.get("state_proof"),64)

static func valid_text(value, limit: int) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length() <= limit

static func numeric_equal(value, expected: int) -> bool:
	return (value is int or value is float) and float(value) == float(expected)

func limited_reply(value: String) -> String:
	var limit := 25 if item.level == "B1+" else 35
	var words := value.split(" ",false)
	if words.size() <= limit: return value
	var capped := " ".join(words.slice(0,limit))
	var end := maxi(capped.rfind("."),maxi(capped.rfind("?"),capped.rfind("!")))
	return capped.left(end+1) if end >= 0 else capped+"…"

static func known_topics(values: Array, topics: Dictionary, limit: int) -> Array:
	var matched := []
	for key in values:
		if not key is String or not topics.has(key): continue
		if not matched.any(func(t): return t.id == key): matched.append({"id":key,"title":topics[key].title})
		if matched.size() == limit: break
	return matched

func completed() -> bool:
	return not goal_state.is_empty() and goal_state.all(func(goal): return not goal.required or goal.has("turn"))

func outcome() -> String:
	if completed(): return "splněno"
	return "částečně" if not verified.is_empty() else "nesplněno"

func checklist() -> String:
	var lines := PackedStringArray()
	for goal in goal_state:
		lines.append(("%s " % ("✓" if learn and goal.has("turn") else "□"))+goal.label+(" (navíc)" if not goal.required else ""))
	return "\n".join(lines)

func next_hint() -> String:
	if not learn: return ""
	for goal in goal_state:
		if goal.required and not goal.has("turn"): return "Ještě zkus: "+str(goal.label)
	return ""

func apply_review(response: Dictionary, topics: Dictionary):
	review = {"summary_cs":"","topics":[],"suggestions":{}}
	if response.get("outcome","") != outcome(): return
	var full = response.get("summary_cs")
	if valid_text(full,1000): review.summary_cs = full
	if response.get("topics") is Array: review.topics = known_topics(response.topics,topics,3)
	var proposed = response.get("suggestions")
	if not proposed is Dictionary: return
	for goal in goal_state:
		var row = proposed.get(goal.id)
		if not goal.has("turn") and row is Dictionary and valid_text(row.get("advice_cs"),300) and valid_text(row.get("example_en"),300):
			review.suggestions[goal.id] = row

func private_text(value: String) -> bool:
	var contact := RegEx.create_from_string("(?i)(https?://|www\\.|[\\w.+-]+@[\\w.-]+\\.\\w{2,}|(?<!\\w)(?:\\+?\\d[\\s().-]*){7,}(?!\\w))")
	if contact.search(value) != null: return true
	var personal := RegEx.create_from_string("(?i)\\b(my (?:real |full |legal )?(?:name|address|e-?mail|phone|contact|credit card|passport) (?:is|number)|jmenuji se|skutečné jméno)\\b")
	var matches := personal.search_all(value)
	if matches.is_empty(): return false
	var lower := value.to_lower()
	if matches.size()==1 and lower.begins_with("my name is "):
		var name := lower.trim_prefix("my name is ").strip_edges()
		for key in ["name","surname"]:
			var fictional := str(card_facts.get(key,"")).to_lower()
			if not fictional.is_empty() and (name==fictional or name.begins_with(fictional+" ") or name.begins_with(fictional+",") or name.begins_with(fictional+".")):
				return false
	return true
