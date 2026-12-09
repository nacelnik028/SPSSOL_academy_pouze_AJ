extends RefCounted

# Reader of the teacher folder obsah/04-konverzace in the game. Same format as
# tools/conversation_source.py (repository build) and the web editor; the rules
# are in obsah/04-konverzace/JAK-UPRAVOVAT.txt and change in all three readers.
# No scene nodes. load_folder() builds the catalogue: a conversation with a hard
# error runs in its built-in version (or is left out when it is new), and every
# error and warning names the file and line.

const Layout = preload("res://scripts/english/conversation/ConversationLayout.gd")

const THEORY := "teorie/temata.txt"
const ENV_FILE := "_prostredi.txt"
const LEVELS := ["B1+","B2+"]
const MIN_TURNS := {"B1+":9,"B2+":10}
# SaveValidator.conversation(): totals 1–100 and variant indices 0–20.
const MAX_TURNS := 100
const MAX_VARIANTS := 21
const ICONS := ["bell","plane","plate"]
const SEPARATOR := "\u001e"
const FOLD := {"á":"a","ä":"a","č":"c","ď":"d","é":"e","ě":"e","ë":"e","í":"i","ĺ":"l","ľ":"l","ň":"n","ó":"o","ô":"o",
	"ö":"o","ŕ":"r","ř":"r","š":"s","ť":"t","ú":"u","ů":"u","ü":"u","ý":"y","ž":"z"}
const KIND_KEYS := {"grammar":"grammar","gramatika":"grammar","function":"function","funkce":"function",
	"vocabulary":"vocabulary","slovni zasoba":"vocabulary"}
const SECTION_KEYS := ["co","vzorec","kdy","chyby","vhodne","nevhodne","fraze","frazova","brit","vyslovnost"]
const ENV_FIELDS := {"nazev":"title","ikona":"icon","popis":"description"}
const CHARACTER_FIELDS := {"jmeno":"name","role":"role","obleceni":"outfit","hlas":"voice"}
const CONV_SINGLE := {"uroven":"level","postava":"character","nazev":"title","zadani":"goal","karta":"card"}
const TURN_SINGLE := {"replika":"npc","preklad":"npc_cs","napoveda":"hint","mluvi":"speaker","uroven":"level"}
const CUE_KEYS := {"prejit na misto":"station","cedule":"sign","ukazat predmet":"prop"}
const OPTION_KEYS := {"spravne":[true,false],"spatne":[false,false],"spatne gramaticky":[false,true]}
const YES := ["ano","yes","true","1"]
const NO := ["ne","no","false","0"]
const REQUIRED := {"povinny":true,"required":true,"nepovinny":false,"optional":false}

# --- Folder ------------------------------------------------------------------

# Exported Windows: next to the EXE. PICO: the game's own folder, filled by
# „Nahrát do brýlí PICO.bat“. Editor and test runs: none (built-in content).
static func default_dir() -> String:
	if OS.has_feature("android"): return "user://obsah/04-konverzace"
	if OS.has_feature("template"): return OS.get_executable_path().get_base_dir().path_join("obsah/04-konverzace")
	return ""

# Where the folder came from: {"source":"server", "content_sha256", "downloaded"}
# when the edition AI downloaded it from the school AI server (ai/ContentSync.gd
# writes .zdroj.json in its root; the readers ignore root files and the cable
# script does not copy it), else {} (uploaded by cable or edited by hand).
static func origin(dir: String) -> Dictionary:
	var path := dir.path_join(".zdroj.json")
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary and str(data.get("source","")) == "server" else {}

static func by_name(names: PackedStringArray) -> Array:
	var list := Array(names)
	list.sort_custom(func(a, b): return a.to_lower() < b.to_lower())
	return list

# [relative path, absolute path] of every file the reader uses, in the order of
# tools/conversation_source.py source_files().
static func source_files(dir: String) -> Array:
	var files := []
	if FileAccess.file_exists(dir.path_join(THEORY)): files.append([THEORY,dir.path_join(THEORY)])
	var root := DirAccess.open(dir)
	if root == null: return files
	for folder in by_name(root.get_directories()):
		if folder.begins_with("_") or folder.begins_with(".") or folder == "teorie": continue
		var path := dir.path_join(folder)
		if FileAccess.file_exists(path.path_join(ENV_FILE)): files.append([folder+"/"+ENV_FILE,path.path_join(ENV_FILE)])
		var inner := DirAccess.open(path)
		if inner == null: continue
		for file in by_name(inner.get_files()):
			if file.begins_with("_") or file.get_extension().to_lower() != "txt": continue
			files.append([folder+"/"+file,path.path_join(file)])
	return files

# Checked before decoding: Godot reports invalid UTF-8 as an engine error.
# About 10 ms for the whole folder on a PC.
static func utf8_valid(bytes: PackedByteArray) -> bool:
	var need := 0
	for b in bytes:
		if need > 0:
			if b < 0x80 or b > 0xBF: return false
			need -= 1
		elif b >= 0x80:
			if b >= 0xC2 and b <= 0xDF: need = 1
			elif b >= 0xE0 and b <= 0xEF: need = 2
			elif b >= 0xF0 and b <= 0xF4: need = 3
			else: return false
	return need == 0

# {"text"} without BOM, line ends as \n; with "error" when the file is not UTF-8
# (the text is then read byte by byte, enough to find the conversation ID).
static func read_text(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {"text":"","error":"soubor nejde přečíst"}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF: bytes = bytes.slice(3)
	var valid := utf8_valid(bytes)
	var text := bytes.get_string_from_utf8() if valid else bytes.get_string_from_ascii()
	var result := {"text":text.replace("\r\n","\n").replace("\r","\n")}
	if not valid: result.error = "soubor není v kódování UTF-8 (v Poznámkovém bloku ho ulož s kódováním UTF-8)"
	return result

# Same digest as tools/conversation_source.py source_hash(). Equal to the
# built-in catalogue's source_sha256 = the folder is the packaged content.
static func source_hash(texts: Array) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	for item in texts: context.update((str(item[0])+SEPARATOR+str(item[1])+SEPARATOR).to_utf8_buffer())
	return context.finish().hex_encode()

# --- Lines and keys ----------------------------------------------------------

static func norm(key: String) -> String:
	var plain := ""
	for ch in key.to_lower().replace("\t"," "): plain += FOLD.get(ch,ch)
	return " ".join(plain.split(" ",false))

static func source_lines(text: String) -> Array:
	var lines := []
	var number := 0
	for raw in text.split("\n"):
		number += 1
		lines.append([number,raw.rstrip(" \t")])
	if not lines.is_empty() and lines[-1][1] == "" and text.ends_with("\n"): lines.pop_back()
	return lines

static func content_lines(text: String) -> Array:
	var lines := []
	for item in source_lines(text):
		var line: String = item[1].strip_edges()
		if line != "" and not line.begins_with("#"): lines.append([item[0],line])
	return lines

static func fail(message: String) -> Dictionary:
	return {"error":message}

static func split_key(line: String, where: String) -> Dictionary:
	var at := line.find(":")
	if at < 0: return fail("%s: řádek nemá tvar „klíč: text“ (každý text musí být na jednom řádku za klíčem): %s" % [where,line])
	return {"key":norm(line.left(at)),"raw":line.left(at).strip_edges(),"value":line.substr(at+1).strip_edges()}

static func parts(value: String, count: int, where: String, what: String) -> Dictionary:
	var items := []
	for part in value.split("|"): items.append(part.strip_edges())
	if items.size() != count: return fail("%s: %s má %d částí oddělených |, je %d: %s" % [where,what,count,items.size(),value])
	return {"items":items}

static func yes_no(value: String, where: String, what: String) -> Dictionary:
	var plain := norm(value)
	if plain in YES: return {"value":true}
	if plain in NO: return {"value":false}
	return fail("%s: %s má hodnotu ano nebo ne, je „%s“" % [where,what,value])

static func is_upper(text: String) -> bool:
	return text != "" and text == text.to_upper() and text != text.to_lower()

static func turn_label(turn_id: String) -> String:
	return turn_id.substr(turn_id.rfind("-")+1)

# --- Parsing (mirrors tools/conversation_source.py) --------------------------

# {"topics", "pages"} or {"error"}.
static func parse_theory(text: String) -> Dictionary:
	var topics := {}
	var pages := {}
	var page := {}
	var topic := {}
	for item in source_lines(text):
		var where := "%s:%d" % [THEORY,item[0]]
		var line: String = item[1]
		var stripped := line.strip_edges()
		var head := ""
		if ":" in stripped and is_upper(stripped.get_slice(":",0).strip_edges()): head = norm(stripped.get_slice(":",0))
		if head == "stranka" or head == "tema":
			var value := stripped.substr(stripped.find(":")+1).strip_edges()
			if head == "stranka":
				var split := parts(value,2,where,"STRÁNKA")
				if split.has("error"): return split
				if pages.has(split.items[0]): return fail("%s: stránka %s je v souboru dvakrát" % [where,split.items[0]])
				page = {"title":split.items[1],"body":[]}
				pages[split.items[0]] = page
				topic = {}
			else:
				var split := parts(value,4,where,"TÉMA")
				if split.has("error"): return split
				if not KIND_KEYS.has(norm(split.items[2])): return fail("%s: neznámý druh tématu „%s“ (gramatika, funkce, slovní zásoba)" % [where,split.items[2]])
				if topics.has(split.items[0]): return fail("%s: téma %s je v souboru dvakrát" % [where,split.items[0]])
				topic = {"id":split.items[0],"level":split.items[1],"kind":KIND_KEYS[norm(split.items[2])],"title":split.items[3],"sections":[],"examples":[],"summary":""}
				topics[split.items[0]] = topic
				page = {}
			continue
		if page.is_empty() and topic.is_empty():
			if stripped != "" and not stripped.begins_with("#"): return fail("%s: text před první STRÁNKOU nebo TÉMATEM: %s" % [where,stripped])
			continue
		if not page.is_empty():
			page.body.append("" if stripped == "" or stripped.begins_with("#") else line)
			continue
		if stripped == "" or stripped.begins_with("#"): continue
		var field := split_key(stripped,where)
		if field.has("error"): return field
		if field.key == "priklad":
			var split := parts(field.value,3,where,"příklad")
			if split.has("error"): return split
			topic.examples.append({"turn":split.items[0],"en":split.items[1],"cs":split.items[2]})
		elif field.key == "shrnuti": topic.summary = field.value
		elif field.key in SECTION_KEYS: topic.sections.append([field.key,field.value])
		else: return fail("%s: neznámé pole „%s“ v tématu %s" % [where,field.raw,topic.id])
	for each in pages.values():
		while not each.body.is_empty() and each.body[-1] == "": each.body.pop_back()
		each.body = "\n".join(each.body)
	for each in topics.values():
		if each.summary == "": return fail("%s: téma %s nemá shrnutí" % [THEORY,each.id])
	return {"topics":topics,"pages":pages}

# {"env", "characters"} or {"error"}.
static func parse_environment(text: String, rel: String) -> Dictionary:
	var env := {}
	var characters := {}
	var character := {}
	for item in content_lines(text):
		var where := "%s:%d" % [rel,item[0]]
		var field := split_key(item[1],where)
		if field.has("error"): return field
		if field.key == "prostredi":
			if not env.is_empty(): return fail("%s: soubor prostředí má jen jeden řádek PROSTŘEDÍ" % where)
			env = {"id":field.value,"title":"","icon":"","description":""}
		elif field.key == "postava":
			if env.is_empty(): return fail("%s: POSTAVA patří až za PROSTŘEDÍ" % where)
			if characters.has(field.value): return fail("%s: postava %s je v souboru dvakrát" % [where,field.value])
			character = {"id":field.value,"name":"","role":"","outfit":"","voice":"","environment":env.id}
			characters[field.value] = character
		elif env.is_empty(): return fail("%s: soubor musí začínat řádkem PROSTŘEDÍ: …" % where)
		elif character.is_empty() and ENV_FIELDS.has(field.key): env[ENV_FIELDS[field.key]] = field.value
		elif not character.is_empty() and CHARACTER_FIELDS.has(field.key): character[CHARACTER_FIELDS[field.key]] = field.value
		else: return fail("%s: neznámé pole „%s“" % [where,field.raw])
	if env.is_empty(): return fail("%s: chybí řádek PROSTŘEDÍ" % rel)
	return {"env":env,"characters":characters}

static func new_turn(conv: Dictionary, number: int) -> Dictionary:
	return {"id":"%s-T%d" % [conv.id,number],"level":"","npc":"","npc_cs":"","options":[],"topics":[],"hint":"","speaker":"",
		"open":{"intent":"","need":[],"avoid":[],"polite":false,"negation_ok":false,"ok":[],"bad":[]}}

# {"conv"} or {"error"}.
static func parse_conversation(text: String, env_id: String, rel: String) -> Dictionary:
	var variant_line := RegEx.create_from_string("^([a-z][a-z0-9_]*)\\s*=\\s*(.*)$")
	var turn_number := RegEx.create_from_string("^[Tt]?\\s*(\\d+)$")
	var conv := {}
	var turn := {}
	var option := {}
	var variant = null
	var seen := {}
	var cues := {}
	for item in content_lines(text):
		var where := "%s:%d" % [rel,item[0]]
		var line: String = item[1]
		var found := variant_line.search(line)
		if found != null:
			if variant == null: return fail("%s: údaj „%s = …“ patří pod řádek ÚDAJE KARTY" % [where,found.get_string(1)])
			if variant.has(found.get_string(1)): return fail("%s: údaj %s je v této variantě dvakrát" % [where,found.get_string(1)])
			variant[found.get_string(1)] = found.get_string(2).strip_edges()
			continue
		var field := split_key(line,where)
		if field.has("error"): return field
		var key: String = field.key
		var value: String = field.value
		if key == "rozhovor":
			if not conv.is_empty(): return fail("%s: jeden soubor obsahuje jen jeden ROZHOVOR" % where)
			conv = {"id":value,"environment":env_id,"level":"","character":"","title":"","goal":"","card":"","station":"","station_title":"",
				"cues":[],"goals":[],"variants":[],"turns":[],"source":rel}
			continue
		if conv.is_empty(): return fail("%s: soubor musí začínat řádkem ROZHOVOR: …" % where)
		if key == "udaje karty":
			if not turn.is_empty(): return fail("%s: ÚDAJE KARTY patří před první TAH" % where)
			variant = {}
			conv.variants.append(variant)
			continue
		if key == "tah":
			var number := turn_number.search(value)
			if number == null: return fail("%s: TAH má číslo, například TAH: T3" % where)
			turn = new_turn(conv,int(number.get_string(1)))
			conv.turns.append(turn)
			variant = null
			option = {}
			seen = {}
			continue
		if turn.is_empty():
			variant = null
			if CONV_SINGLE.has(key) or key == "misto":
				if seen.has(key): return fail("%s: pole „%s“ je v rozhovoru dvakrát" % [where,field.raw])
				seen[key] = true
				if key == "misto":
					var split := parts(value,2,where,"místo")
					if split.has("error"): return split
					conv.station = split.items[0]
					conv.station_title = split.items[1]
				else: conv[CONV_SINGLE[key]] = value
			elif key == "cil ai":
				var split := parts(value,4,where,"cíl AI")
				if split.has("error"): return split
				if not REQUIRED.has(norm(split.items[1])): return fail("%s: cíl AI je povinný nebo nepovinný, je „%s“" % [where,split.items[1]])
				conv.goals.append({"id":split.items[0],"label":split.items[2],"condition":split.items[3],"required":REQUIRED[norm(split.items[1])]})
			else:
				var hint := " Údaje karty se píšou jako klíč = hodnota." if variant_line.search(field.raw+"=") != null else ""
				return fail("%s: neznámé pole „%s“ v záhlaví rozhovoru.%s" % [where,field.raw,hint])
			continue
		if key == "proc" or key == "reakce":
			if option.is_empty(): return fail("%s: „%s“ patří hned pod SPRÁVNĚ nebo ŠPATNĚ" % [where,field.raw])
			var name := "explanation" if key == "proc" else "reaction"
			if option[name] != "": return fail("%s: odpověď už má pole „%s“" % [where,field.raw])
			option[name] = value
			continue
		option = {}
		if OPTION_KEYS.has(key):
			option = {"text":value,"correct":OPTION_KEYS[key][0],"explanation":"","reaction":"","grammar_error":OPTION_KEYS[key][1]}
			turn.options.append(option)
		elif TURN_SINGLE.has(key) or CUE_KEYS.has(key) or key in ["temata","co sdelit","zdvorile","zapor nevadi"]:
			if seen.has(key): return fail("%s: pole „%s“ je v tahu dvakrát" % [where,field.raw])
			seen[key] = true
			if TURN_SINGLE.has(key): turn[TURN_SINGLE[key]] = value
			elif CUE_KEYS.has(key):
				if not cues.has(turn.id): cues[turn.id] = {"station":"","sign":"","prop":""}
				cues[turn.id][CUE_KEYS[key]] = value
			elif key == "temata":
				var tags := []
				for tag in value.split(","):
					if tag.strip_edges() != "": tags.append(tag.strip_edges())
				turn.topics = tags
			elif key == "co sdelit": turn.open.intent = value
			else:
				var answer := yes_no(value,where,"zdvořile" if key == "zdvorile" else "zápor nevadí")
				if answer.has("error"): return answer
				turn.open["polite" if key == "zdvorile" else "negation_ok"] = answer.value
		elif key == "musi obsahovat":
			var group := []
			for alt in value.split("|"):
				if alt.strip_edges() != "": group.append(alt.strip_edges())
			if not group.is_empty(): turn.open.need.append(group)
		elif key == "nesmi obsahovat":
			var alts := PackedStringArray()
			for alt in value.split("|"):
				if alt.strip_edges() != "": alts.append(alt.strip_edges())
			if not alts.is_empty(): turn.open.avoid.append("|".join(alts))
		elif key == "priklad spravne" or key == "priklad spatne":
			if value != "": turn.open["ok" if key == "priklad spravne" else "bad"].append(value)
		else:
			return fail("%s: neznámé pole „%s“ v tahu %s" % [where,field.raw,turn_label(turn.id)])
	if conv.is_empty(): return fail("%s: chybí řádek ROZHOVOR" % rel)
	for each in conv.turns:
		if each.level == "": each.level = conv.level
		if cues.has(each.id):
			var cue: Dictionary = cues[each.id]
			conv.cues.append({"turn":each.id,"station":cue.station,"sign":str(cue.sign).replace("\\n","\n"),"prop":cue.prop})
	return {"conv":conv}

# --- Catalogue entry (mirrors tools/build_conversations.py build()) ----------

# Stable, content-independent option ids as option_ids() in Python: the SHA-256
# of the turn id as a 256-bit number D; swap order[2] with order[D % 3], then
# order[1] with order[(D // 3) % 2].
static func option_ids(turn_id: String) -> Array:
	var remainder := 0
	var quotient := PackedByteArray()
	for byte in turn_id.sha256_buffer():
		var value := remainder*256+byte
		quotient.append(value/3)
		remainder = value%3
	var order := ["a","b","c"]
	var swaps := [[2,remainder],[1,quotient[-1]%2]]
	for swap in swaps:
		var kept: String = order[swap[0]]
		order[swap[0]] = order[swap[1]]
		order[swap[1]] = kept
	return order

static func catalogue_entry(conv: Dictionary, topics: Dictionary) -> Dictionary:
	var entry := {}
	for key in ["id","environment","level","character","title","goal","card","station","station_title","cues","variants","goals"]:
		entry[key] = conv[key]
	entry.turns = []
	for turn in conv.turns:
		var ids := option_ids(turn.id)
		var options := []
		for i in turn.options.size():
			var o: Dictionary = turn.options[i]
			var item := {"id":ids[i],"text":o.text,"correct":o.correct,"explanation":o.explanation,"reaction":o.reaction}
			if o.grammar_error: item.grammar_error = true
			options.append(item)
		options.sort_custom(func(a, b): return a.id < b.id)
		# The game looks every tag up in the topics; an unknown one is left out.
		var tags: Array = turn.topics.filter(func(t): return topics.has(t))
		entry.turns.append({"id":turn.id,"level":turn.level,"speaker":turn.speaker if turn.speaker != "" else conv.character,"npc":turn.npc,
			"npc_cs":turn.npc_cs,"hint":turn.hint,"topics":tags,"options":options,"open":turn.open})
	return entry

static func topic_entries(topics: Dictionary) -> Dictionary:
	var result := {}
	for id in topics:
		var t: Dictionary = topics[id]
		result[id] = {"title":t.title,"level":t.level,"kind":t.kind,"summary":t.summary}
	return result

# --- Checks ------------------------------------------------------------------

static func note(rel: String, turn: String, text: String) -> String:
	return "%s: %s%s" % [rel,(turn+": ") if turn != "" else "",text]

static func missing_keys(pattern: RegEx, text: String, facts: Dictionary) -> Array:
	var missing := []
	for found in pattern.search_all(text):
		if not facts.has(found.get_string(1)): missing.append(found.get_string(1))
	return missing

# {"errors", "warnings"} for one parsed conversation. Errors make it unplayable
# or would corrupt the save, so it runs in its built-in version. Warnings are
# the authoring rules of the repository build (tools/build_conversations.py).
static func check(conv: Dictionary, characters: Dictionary, topics: Dictionary) -> Dictionary:
	var errors := []
	var warnings := []
	var rel: String = conv.source
	var env: String = conv.environment
	var id: String = conv.id
	var pattern := RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	if RegEx.create_from_string("^CONV-%s-(B1P|B2P)-(0[1-9]|[1-9][0-9])$" % env.to_upper()).search(id) == null:
		errors.append(note(rel,"","ID %s neodpovídá vzoru CONV-%s-B1P-NN nebo CONV-%s-B2P-NN (NN je číslo 01–99)" % [id,env.to_upper(),env.to_upper()]))
	if not conv.level in LEVELS: errors.append(note(rel,"","úroveň rozhovoru je B1+ nebo B2+, je „%s“" % conv.level))
	elif id.get_slice("-",2) != conv.level.replace("+","P"): errors.append(note(rel,"","úroveň %s nesouhlasí s ID %s" % [conv.level,id]))
	if not characters.has(conv.character): errors.append(note(rel,"","neznámá postava „%s“ (postavy jsou v souboru _prostredi.txt)" % conv.character))
	if conv.title == "": errors.append(note(rel,"","chybí název"))
	var stations: Array = Layout.STATIONS.get(env,[])
	if conv.station == "": errors.append(note(rel,"","chybí místo"))
	elif not conv.station in stations: errors.append(note(rel,"","neznámé místo „%s“ (prostředí %s má: %s)" % [conv.station,env,", ".join(stations)]))
	if conv.goal == "": warnings.append(note(rel,"","chybí zadání"))
	if conv.card == "": warnings.append(note(rel,"","chybí karta"))
	if conv.station_title == "": warnings.append(note(rel,"","místo nemá český název (za |)"))
	if conv.variants.is_empty(): errors.append(note(rel,"","chybí ÚDAJE KARTY (aspoň jedna varianta)"))
	elif conv.variants.size() > MAX_VARIANTS: errors.append(note(rel,"","nejvýš %d variant ÚDAJŮ KARTY" % MAX_VARIANTS))
	elif conv.variants.size() < 2: warnings.append(note(rel,"","doporučeny aspoň 2 varianty ÚDAJŮ KARTY (Zkouška losuje)"))
	if conv.turns.is_empty(): errors.append(note(rel,"","rozhovor nemá žádný TAH"))
	elif conv.turns.size() > MAX_TURNS: errors.append(note(rel,"","nejvýš %d tahů" % MAX_TURNS))
	elif conv.turns.size() < int(MIN_TURNS.get(conv.level,0)):
		warnings.append(note(rel,"","%d tahů je méně, než je u úrovně %s obvyklé (%d)" % [conv.turns.size(),conv.level,MIN_TURNS[conv.level]]))
	var numbers := {}
	for turn in conv.turns:
		var number := int(str(turn.id).get_slice("-T",1))
		if numbers.has(number): errors.append(note(rel,turn_label(turn.id),"číslo tahu je v rozhovoru dvakrát"))
		numbers[number] = true
	for number in range(1,conv.turns.size()+1):
		if numbers.size() == conv.turns.size() and not numbers.has(number):
			warnings.append(note(rel,"","čísla tahů nejdou po řadě od T1 (chybí T%d); nový tah dostane další volné číslo" % number))
			break
	for level in LEVELS:
		if conv.turns.filter(func(t): return t.level == level).size() < 2: warnings.append(note(rel,"","doporučeny aspoň dva tahy úrovně %s" % level))
	# Goals only drive the free conversation with AI.
	var goals: Array = conv.goals
	if not goals.is_empty() and (goals.size() < 3 or goals.size() > 5 or goals.filter(func(g): return g.required).size() < 2):
		warnings.append(note(rel,"","Volný rozhovor s AI potřebuje 3–5 cílů AI, aspoň dva povinné"))
	var goal_ids := {}
	for goal in goals:
		if goal_ids.has(goal.id) or RegEx.create_from_string("^[a-z][a-z0-9_]{0,47}$").search(goal.id) == null:
			warnings.append(note(rel,"","neplatné nebo opakované ID cíle AI „%s“" % goal.id))
		goal_ids[goal.id] = true
		for facts in conv.variants:
			if not missing_keys(pattern,goal.label+goal.condition,facts).is_empty():
				warnings.append(note(rel,"","cíl AI %s používá údaj, který v některých ÚDAJÍCH KARTY chybí" % goal.id))
				break
	var cues := {}
	for cue in conv.cues: cues[cue.turn] = cue
	var current: String = conv.station
	var grammar_errors := 0
	for turn in conv.turns:
		var label := turn_label(turn.id)
		if not turn.level in LEVELS: errors.append(note(rel,label,"úroveň tahu je B1+ nebo B2+, je „%s“" % turn.level))
		if turn.speaker != "" and not characters.has(turn.speaker): errors.append(note(rel,label,"neznámá postava „%s“ v poli mluví" % turn.speaker))
		if turn.npc == "": errors.append(note(rel,label,"chybí replika"))
		if turn.options.size() != 3 or turn.options.filter(func(o): return o.correct).size() != 1:
			errors.append(note(rel,label,"tah má přesně 3 odpovědi: jednu SPRÁVNĚ a dvě ŠPATNĚ (nebo ŠPATNĚ GRAMATICKY), má %d" % turn.options.size()))
		if turn.npc_cs == "": warnings.append(note(rel,label,"chybí překlad"))
		if turn.hint == "": warnings.append(note(rel,label,"chybí nápověda"))
		if turn.topics.is_empty(): warnings.append(note(rel,label,"tah nemá témata teorie"))
		for tag in turn.topics:
			if not topics.has(tag): warnings.append(note(rel,label,"téma %s není v teorie/temata.txt, ve hře se nezobrazí" % tag))
		var answer: Dictionary = turn.open
		if answer.need.is_empty(): warnings.append(note(rel,label,"bez řádku „musí obsahovat“ student vlastní odpověď nepíše a hned vybírá ze tří možností"))
		elif answer.intent == "" or answer.ok.size() < 2 or answer.bad.is_empty():
			warnings.append(note(rel,label,"vlastní odpověď: doplň co sdělit, dva příklady správně a jeden příklad špatně (kontrolují se jimi pravidla)"))
		for o in turn.options:
			if o.grammar_error:
				grammar_errors += 1
				if not "gramat" in str(o.explanation).to_lower(): warnings.append(note(rel,label,"u ŠPATNĚ GRAMATICKY má „proč“ vysvětlit gramatiku"))
			if o.explanation == "" or o.reaction == "": warnings.append(note(rel,label,"odpověď „%s“ nemá proč nebo reakci" % str(o.text).left(40)))
		var cue: Dictionary = cues.get(turn.id,{})
		if not cue.is_empty():
			if cue.station != "":
				if cue.station in stations: current = cue.station
				else: errors.append(note(rel,label,"neznámé místo „%s“ v poli přejít na místo" % cue.station))
			if cue.prop != "" and not cue.prop in Layout.STATION_PROPS.get(Layout.scene_key(current),[]):
				warnings.append(note(rel,label,"předmět „%s“ na místě %s není, neukáže se" % [cue.prop,current]))
		var texts: Array = [turn.npc,turn.npc_cs,turn.hint,conv.card,str(cue.get("sign",""))]
		for o in turn.options: texts += [o.text,o.explanation,o.reaction]
		texts += answer.ok + answer.bad
		for group in answer.need: texts += group
		for index in conv.variants.size():
			var facts: Dictionary = conv.variants[index]
			var reported := false
			for text in texts:
				var missing := missing_keys(pattern,text,facts)
				if not missing.is_empty():
					errors.append(note(rel,label,"údaj {%s} není v ÚDAJÍCH KARTY %d: %s" % [missing[0],index+1,str(text).left(60)]))
					reported = true
					break
			if reported: break
			var filled := {}
			for o in turn.options: filled[str(o.text).format(facts).to_lower()] = true
			if filled.size() != turn.options.size(): warnings.append(note(rel,label,"dvě odpovědi mají po dosazení ÚDAJŮ KARTY %d stejný text" % (index+1)))
	if grammar_errors > 1: warnings.append(note(rel,"","ŠPATNĚ GRAMATICKY je v rozhovoru víckrát (doporučeno nejvýš jednou)"))
	return {"errors":errors,"warnings":warnings}

# --- Whole folder ------------------------------------------------------------

# The ID of a conversation file even when the file cannot be parsed.
static func conversation_id(text: String) -> String:
	var found := RegEx.create_from_string("(?mi)^\\s*ROZHOVOR\\s*:\\s*(\\S+)").search(text)
	return found.get_string(1) if found != null else ""

static func builtin_conversation(builtin: Dictionary, id: String) -> Dictionary:
	for item in builtin.get("conversations",[]):
		if item.id == id: return item
	return {}

# {"catalog", "report"}. The report has source (unchanged = the packaged content,
# folder = read from the folder), dir, files, hash, errors, warnings, replaced
# (IDs running in the built-in version) and dropped (new files left out).
static func load_folder(dir: String, builtin: Dictionary) -> Dictionary:
	var report := {"source":"folder","dir":dir,"files":0,"hash":"","errors":[],"warnings":[],"replaced":[],"dropped":[]}
	var texts := []
	var by_path := {}
	var unreadable := {}
	for file in source_files(dir):
		var read := read_text(file[1])
		texts.append([file[0],read.text])
		by_path[file[0]] = read.text
		if read.has("error"): unreadable[file[0]] = read.error
	report.files = texts.size()
	report.hash = source_hash(texts)
	if unreadable.is_empty() and report.hash == str(builtin.get("source_sha256","")):
		report.source = "unchanged"
		return {"catalog":builtin,"report":report}
	for path in unreadable: report.errors.append("%s: %s" % [path,unreadable[path]])
	var topics: Dictionary = builtin.get("topics",{})
	if not by_path.has(THEORY): report.warnings.append("%s: soubor chybí, použije se vestavěná teorie" % THEORY)
	elif not unreadable.has(THEORY):
		var theory := parse_theory(by_path[THEORY])
		if theory.has("error"): report.errors.append(str(theory.error)+" (použije se vestavěná teorie)")
		else: topics = topic_entries(theory.topics)
	var folders := {}
	for item in texts:
		if item[0] == THEORY: continue
		var folder: String = str(item[0]).get_slice("/",0)
		if not folders.has(folder): folders[folder] = []
		folders[folder].append(item[0])
	var builtin_envs := {}
	for env in builtin.get("environments",[]): builtin_envs[env.id] = env
	var characters: Dictionary = builtin.get("characters",{}).duplicate(true)
	var envs := {}
	var parsed := {}
	for folder in folders:
		var env_rel: String = folder+"/"+ENV_FILE
		var files: Array = folders[folder].filter(func(p): return p != env_rel)
		var data := {}
		if not by_path.has(env_rel): report.errors.append("%s: soubor chybí" % env_rel)
		elif not unreadable.has(env_rel):
			data = parse_environment(by_path[env_rel],env_rel)
			if data.has("error"):
				report.errors.append(str(data.error))
				data = {}
		var env_id: String = data.env.id if not data.is_empty() else ""
		if env_id == "":
			# A broken _prostredi.txt: the environment follows from CONV-HOTEL-….
			for path in files:
				var prefix := conversation_id(by_path[path]).get_slice("-",1).to_lower()
				if builtin_envs.has(prefix):
					env_id = prefix
					break
		if not builtin_envs.has(env_id):
			report.errors.append("%s/: prostředí „%s“ hra nezná (zná %s); složka se nepoužije" % [folder,env_id,", ".join(builtin_envs.keys())])
			continue
		if envs.has(env_id):
			report.errors.append("%s/: prostředí %s už je v jiné složce; složka se nepoužije" % [folder,env_id])
			continue
		var env: Dictionary = builtin_envs[env_id].duplicate(true)
		if not data.is_empty():
			for key in ["title","icon","description"]:
				if data.env[key] != "": env[key] = data.env[key]
			if not env.icon in ICONS:
				report.warnings.append("%s: ikona „%s“ není (%s), použije se vestavěná" % [env_rel,env.icon,", ".join(ICONS)])
				env.icon = builtin_envs[env_id].icon
			for char_id in data.characters:
				var person: Dictionary = data.characters[char_id]
				var base: Dictionary = characters.get(char_id,{})
				if base.is_empty():
					report.errors.append("%s: postava %s ve hře není (postavy mají modely a hlasy ve hře); použij jednu z: %s" % [env_rel,char_id,", ".join(characters.keys())])
					continue
				if person.outfit != base.outfit or person.voice != base.voice:
					report.warnings.append("%s: oblečení a hlas postavy %s jsou dané modelem ve hře, zůstanou %s a %s" % [env_rel,char_id,base.outfit,base.voice])
				for key in ["name","role"]:
					if person[key] != "": base[key] = person[key]
		envs[env_id] = env
		parsed[env_id] = []
		for path in files:
			if unreadable.has(path):
				parsed[env_id].append({"failed":conversation_id(by_path[path]),"source":path})
				continue
			var result := parse_conversation(by_path[path],env_id,path)
			if result.has("error"):
				report.errors.append(str(result.error))
				parsed[env_id].append({"failed":conversation_id(by_path[path]),"source":path})
			else: parsed[env_id].append(result.conv)
	var environments := []
	var conversations := []
	var used := {}
	for builtin_env in builtin.get("environments",[]):
		var env_id: String = builtin_env.id
		var own := []
		if not envs.has(env_id):
			report.warnings.append("složka prostředí %s chybí, použije se vestavěný obsah" % env_id)
		else:
			for conv in parsed[env_id]:
				var id: String = conv.get("failed",conv.get("id",""))
				var failed: bool = conv.has("failed")
				if used.has(id):
					report.errors.append("%s: ID %s už má jiný rozhovor; soubor se nepoužije" % [conv.source,id])
					continue
				if not failed:
					var checked := check(conv,characters,topics)
					report.warnings.append_array(checked.warnings)
					report.errors.append_array(checked.errors)
					failed = not checked.errors.is_empty()
				var entry := catalogue_entry(conv,topics) if not failed else builtin_conversation(builtin,id)
				if failed and (entry.is_empty() or entry.environment != env_id):
					report.dropped.append(conv.source)
					continue
				if failed: report.replaced.append(id)
				own.append(entry)
				used[id] = true
			if own.is_empty(): report.errors.append("prostředí %s nemá žádný použitelný rozhovor, použije se vestavěný obsah" % env_id)
			else:
				for item in builtin.get("conversations",[]):
					if item.environment == env_id and not used.has(item.id):
						report.warnings.append("rozhovor %s (%s) ve složce není, ve hře nebude" % [item.id,item.title])
		if own.is_empty():
			own = builtin.get("conversations",[]).filter(func(c): return c.environment == env_id and not used.has(c.id))
			for item in own: used[item.id] = true
			environments.append(builtin_env)
		else: environments.append(envs[env_id])
		conversations.append_array(own)
	var catalog := {"content_version":builtin.get("content_version",0),"content_date":builtin.get("content_date",""),"levels":builtin.get("levels",LEVELS),
		"environments":environments,"characters":characters,"topics":topics,"conversations":conversations,
		"source_sha256":report.hash,"teacher_content":true}
	return {"catalog":catalog,"report":report}
