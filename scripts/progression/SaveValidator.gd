extends RefCounted

# Save of SPŠSOL Academy – Angličtina: {"schema":2,"edition":"anglictina",
# "conversation":{...},"saved_at":...}. Branches of the full game (a save
# imported from it) are allowed but ignored; present known values must be valid.

func valid(data) -> bool:
	if not data is Dictionary or not integer(data.get("schema"),1,2): return false
	if data.has("edition") and not data.edition is String: return false
	if not conversation(data.get("conversation",{})): return false
	if data.has("saved_at") and (not typeof(data.saved_at) in [TYPE_INT,TYPE_FLOAT] or not is_finite(data.saved_at) or data.saved_at<0): return false
	return true

static func integer(value, minimum: int, maximum: int = 2147483647) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)==floor(float(value)) and value>=minimum and value<=maximum

# 04 / Konverzace v angličtině. Results of conversations that a later content
# version no longer has stay valid (ID pattern), so no save is rejected.
func conversation(data) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	# An in-progress conversation is never stored, even by an older client.
	if data.has("session"): return false
	if not integer(data.get("format"),1,1) or not integer(data.get("content_version",0),0,1000000): return false
	if not data.get("results",{}) is Dictionary or not data.get("attempts",[]) is Array or not data.get("settings",{}) is Dictionary: return false
	if not data.get("intro_seen",false) is bool: return false
	for key in data.get("settings",{}):
		if not key in ["autoplay","open_default"] or not data.settings[key] is bool: return false
	var pattern=RegEx.create_from_string("^CONV-[A-Z]{3,12}-(B1P|B2P|A2|B1|B2)-\\d\\d$")
	if data.get("results",{}).size()>500 or data.get("attempts",[]).size()>100: return false
	for id in data.get("results",{}):
		var r=data.results[id]
		if not id is String or pattern.search(id)==null or not r is Dictionary or not required(r,{"best":0,"total":0,"attempts":0}): return false
		if not integer(r.total,1,100) or not integer(r.best,0,int(r.total)) or not integer(r.attempts,1): return false
		var last_total = r.get("last_total",r.total)
		if not integer(last_total,1,100) or (r.has("last_total") and not r.has("last")): return false
		if r.has("last") and not integer(r.last,0,int(last_total)): return false
		if r.has("level") and str(r.level).replace("+","P")!=id.split("-")[2]: return false
		if r.has("environment") and not r.environment is String: return false
		if r.has("content") and not integer(r.content,0,1000000): return false
	for a in data.get("attempts",[]):
		if not a is Dictionary or not required(a,{"id":"","mode":"","variant":0,"score":0,"total":0}) or pattern.search(a.id)==null: return false
		if not a.mode in ["learn","practice","exam"] or not integer(a.variant,0,20) or not integer(a.total,1,100) or not integer(a.score,0,int(a.total)): return false
		for key in ["translation","hints","open"]:
			if a.has(key) and not integer(a[key],0,int(a.total)): return false
		if a.mode=="exam" and (int(a.get("translation",0))>0 or int(a.get("hints",0))>0): return false
		if a.has("time") and not integer(a.time,0,9007199254740991): return false
		if a.has("content") and not integer(a.content,0,1000000): return false
	return ai_attempts(data.get("ai_attempts",[]),pattern)

func ai_attempts(attempts, pattern: RegEx) -> bool:
	if not attempts is Array or attempts.size()>50: return false
	for record in attempts:
		if not record is Dictionary: return false
		var fields := {"id":"","score":0,"total":0,"outcome":"","goals":[],"topics":[],"content":0,"time":0}
		if not required(record,fields) or record.size()!=fields.size() or pattern.search(record.id)==null: return false
		if not integer(record.total,0,12) or not integer(record.score,0,int(record.total)): return false
		if not integer(record.content,1,1000000) or not integer(record.time,0,9007199254740991): return false
		if record.outcome not in ["splněno","částečně","nesplněno"] or record.goals.size()>5 or record.topics.size()>57: return false
		for id in record.goals:
			if not id is String or RegEx.create_from_string("^[a-z][a-z0-9_]{0,47}$").search(id)==null: return false
		for id in record.topics:
			if not id is String or RegEx.create_from_string("^[A-Z][A-Z0-9-]{1,79}$").search(id)==null: return false
	return true

static func shape(value, template) -> bool:
	if typeof(template) in [TYPE_INT,TYPE_FLOAT]: return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value))
	if typeof(value)!=typeof(template): return false
	if value is Dictionary:
		for key in value:
			if template.has(key):
				if not shape(value[key],template[key]): return false
			elif not json_value(value[key]): return false
	elif value is Array:
		for item in value:
			if not json_value(item): return false
	return true

static func required(value, template) -> bool:
	if not shape(value,template): return false
	if template is Dictionary:
		for key in template:
			if not value.has(key) or not required(value[key],template[key]): return false
	return true

static func json_value(value) -> bool:
	if value is Dictionary:
		for item in value.values():
			if not json_value(item): return false
	elif value is Array:
		for item in value:
			if not json_value(item): return false
	elif typeof(value) in [TYPE_INT,TYPE_FLOAT]: return is_finite(float(value))
	elif not typeof(value) in [TYPE_STRING,TYPE_BOOL]: return false
	return true
