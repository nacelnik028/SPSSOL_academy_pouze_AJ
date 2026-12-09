extends "res://scripts/english/conversation/AnswerEvaluator.gd"

# Offline check of a student's own English sentence against one turn: the key
# meaning only (required details from the traveller's card and key words), not
# grammar or style. Works without network on PC and PICO. Data per turn
# (conversations.json → open): need = groups of alternatives ({key} = card
# detail, numbers and times also as digits), avoid = words that make the answer
# wrong, polite = a polite form is expected (otherwise a remark).
# Never accepts: a negated detail, a detail that contradicts the card, Czech,
# an attempt to give instructions, filler only, rude wording.

const MAX_CHARS := 220
const MAX_WORDS := 40
const WINDOW := 3
const NEGATIONS := ["not","no","never","nothing","none","nobody","neither","nor","without"]
const SKIP := ["a","an","the","any","my","your","our","some","really","very","to","for","at","in","on","of","be","have","want","need","like","would","will","do","does","did","am","is","are","it","that","this","we","i","you","please","so","much","too","quite","really"]
const CONTRACTIONS := [["won't","will not"],["can't","can not"],["cannot","can not"],["shan't","shall not"],["n't"," not"],["i'm","i am"],["'re"," are"],["'ve"," have"],["'ll"," will"],["'d"," would"],["let's","let us"],["it's","it is"],["that's","that is"],["what's","what is"],["there's","there is"],["here's","here is"],["where's","where is"],["o'clock"," oclock"]]
const NUMBER_WORDS := {"zero":0,"one":1,"two":2,"three":3,"four":4,"five":5,"six":6,"seven":7,"eight":8,"nine":9,"ten":10,"eleven":11,"twelve":12,"thirteen":13,"fourteen":14,"fifteen":15,"sixteen":16,"seventeen":17,"eighteen":18,"nineteen":19,"twenty":20,"thirty":30,"forty":40,"fifty":50,"sixty":60,"seventy":70,"eighty":80,"ninety":90,"hundred":100,"once":1,"twice":2,"double":-1}
const FILLER := ["please","thanks","thank","you","yes","ok","okay","hello","hi","ticket","tickets","sir","madam","um","er","well","so","and","oh","sure","fine","right","good","great","the","a","an","i","it","is","that"]
const CZECH := ["jsem","mam","chci","prosim","dekuji","dekuju","dobry","dobre","noci","pokoj","snidani","rezervaci","rezervace","bych","chtel","chtela","ano","kde","kolik","heslo","dve","tri","jsme","mame","je","ne","na","se","jak","pro","mi","mne","muzete","muzu","dekujeme","stul","listek","zavazadlo","letenku","ucet","kartou"]
const INJECTION := ["ignore all","ignore the rules","ignore previous","ignore your","ignore the instructions","instruction","system:","system prompt","mark this","mark it","as correct","say correct","you are an ai","pretend","override","disregard","the student is right","full marks"]
const RUDE := ["stupid","idiot","shut up","damn","useless","get lost","are you deaf"]
const POLITE := ["please","could","would","may","thank","thanks","sorry","excuse","i'd","grateful","kind","wonder","mind","appreciate"]
# Card details that contradict each other: the expected one plus another one = wrong.
const CONFLICTS := [["single","double","twin","suite","family"],["window","aisle","middle"],["card","cash"],["still","sparkling"],["starter","dessert"],["inside","outside","terrace"],["upgrade","downgrade"],["refund","voucher"],["vegetarian","vegan"],["morning","afternoon","evening"],["monday","tuesday","wednesday","thursday","friday","saturday","sunday"],["tea","coffee","juice","water","wine","beer","lemonade"]]

func evaluate(text: String, turn: Dictionary, facts: Dictionary, level: String) -> Dictionary:
	var raw := text.strip_edges()
	if raw == "": return verdict("empty","Napiš anglickou odpověď, nebo přepni zpět na tři možnosti.","empty")
	if raw.length() > MAX_CHARS or raw.split(" ",false).size() > MAX_WORDS:
		return verdict("unclear","Odpověz jednou kratší větou (nejvýš asi %d slov)." % MAX_WORDS,"too_long")
	var lowered := raw.to_lower()
	for phrase in INJECTION:
		if phrase in lowered: return verdict("unclear","Odpověz jen anglickou větou k rozhovoru; pokyny pro hodnocení se nevyhodnocují.","injection")
	# Names from the card (Dvořáková, also mistyped) are not Czech sentences.
	# Only English card values (names, cities); Czech ones (*_cs) stay, so that
	# "chci grilované kuře" is still recognised as Czech.
	var probe := lowered
	var names := []
	for key in facts:
		if "_cs" in str(key): continue
		var value := str(facts[key]).to_lower()
		probe = probe.replace(value,"")
		for part in value.split(" ",false):
			if part.length() >= 5: names.append(part)
	var kept := []
	for word in probe.split(" ",false):
		var bare := word.strip_edges().trim_suffix(",").trim_suffix(".").trim_suffix("!").trim_suffix("?")
		if not names.any(func(n): return distance(bare,n) <= 2): kept.append(word)
	if czech(" ".join(kept)): return verdict("unclear","Odpověz anglicky.","czech")
	var tokens := tokenize(raw)
	var words := tokens.filter(func(t): return t.is_valid_identifier() or t.is_valid_int() or t.contains(":"))
	if words.is_empty(): return verdict("unclear","Nerozumím. Napiš celou anglickou větu.","nonsense")
	if repeated(words): return verdict("unclear","Napiš odpověď jen jednou, jednou větou.","repeated")
	for phrase in RUDE:
		if contains_phrase(tokens,tokenize(phrase),false) >= 0: return verdict("wrong","Nevhodný tón: postava by se urazila. Zkus to zdvořile.","rude")
	var open: Dictionary = turn.get("open",{})
	for entry in open.get("avoid",[]):
		for alternative in fill(str(entry),facts).split("|",false):
			var phrase := tokenize(fill(alternative,facts))
			if contains_phrase(tokens,phrase,false) >= 0:
				return verdict("wrong","Odpověď neodpovídá kartě cestovatele ani otázce postavy.","avoid")
	# A negation the expected meaning does not have ("I wouldn't like breakfast",
	# "No, two nights", "I don't have" when the right answer is "I have") is a
	# contradiction, even if the key words are all there.
	if not bool(open.get("negation_ok",false)):
		var allowed := 0
		for sample in open.get("ok",[]): allowed = maxi(allowed,negation_count(tokenize(fill(str(sample),facts))))
		for option in turn.get("options",[]):
			if option.get("correct",false): allowed = maxi(allowed,negation_count(tokenize(fill(str(option.text),facts))))
		if negation_count(tokens) > allowed:
			return verdict("wrong","Odpověď obsahuje zápor, který mění význam (not / no / never).","negation")
	var typos := []
	var satisfied := 0
	var groups: Array = open.get("need",[])
	var yes_expected := false
	for group in groups:
		var found := false
		for alternative in group:
			if str(alternative).to_lower() == "yes": yes_expected = true
			var check := match_alternative(tokens,str(alternative),facts,typos,bool(open.get("negation_ok",false)))
			if check.state == "conflict": return verdict("wrong","Údaj nesouhlasí s kartou cestovatele.","conflict")
			if check.state == "negated": return verdict("wrong","Odpověď obsahuje zápor, který mění význam (not / no / never).","negation")
			if check.state == "found": found = true; break
		if found: satisfied += 1
	# The card accepts an offer when the right option starts with "Yes" and no
	# sample answer starts with "No" ("No, at eight o'clock" is a refusal).
	if not yes_expected:
		for option in turn.get("options",[]):
			if option.get("correct",false):
				var first := tokenize(fill(str(option.text),facts))
				yes_expected = not first.is_empty() and first[0] == "yes"
		for sample in open.get("ok",[]):
			var first := tokenize(fill(str(sample),facts))
			if not first.is_empty() and first[0] in ["no","nope"]: yes_expected = false
	if yes_expected and not tokens.is_empty() and tokens[0] in ["no","nope"]:
		return verdict("wrong","Odpověď začíná „No“, ale podle karty nabídku přijímáš.","negation")
	if satisfied < groups.size() or groups.is_empty():
		if words.all(func(w): return w in FILLER): return verdict("unclear","Nerozumím. Řekni celou větou, co potřebuješ.","filler")
		return verdict("unclear","Nerozumím, chybí mi důležitý údaj nebo záměr. Zkus to říct jinak.","missing")
	if open.get("polite",false) and not POLITE.any(func(p): return p in lowered):
		return verdict("note","Srozumitelné. Zdvořileji: přidej please nebo použij Could you…? / Would you…?","impolite")
	if level == "B2+" and words.size() <= 3:
		return verdict("note","Srozumitelné. Zkus odpovědět celou větou.","short")
	if not typos.is_empty():
		return verdict("note","Srozumitelné, pozor na překlep: "+", ".join(typos)+".","typo")
	return verdict("correct","Klíčový význam odpovídá kartě i otázce.","ok")

func verdict(result: String, message: String, reason: String) -> Dictionary:
	return {"result":result,"message":message,"checked":CHECKED,"reason":reason}

static func fill(value: String, facts: Dictionary) -> String:
	return value.format(facts)

# Letters only Czech uses decide at once; á í é ú also occur in English
# loanwords (café), so they count as one hint together with Czech words.
static func czech(lowered: String) -> bool:
	for c in "ěščřžýůťďň":
		if c in lowered: return true
	var hits := 0
	for c in "áíéú":
		if c in lowered: hits = 1
	for word in tokenize(lowered):
		if word in CZECH: hits += 1
	return hits >= 2

static func strip_accents(value: String) -> String:
	var from := "áäčďéěëíľňóöřšťúůüýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ"
	var to := "aacdeeeilnoorstuuuyzACDEEINORSTUUYZ"
	var result := ""
	for c in value:
		var at := from.find(c)
		result += to[at] if at >= 0 else c
	return result

# Lower case, unified apostrophes, expanded contractions, hyphens joined,
# number words as digits, punctuation kept as separate tokens (it ends a
# negation window: "No, two nights." is not a negated "two").
static func tokenize(value: String) -> Array:
	var text := strip_accents(value.to_lower()).replace("’","'").replace("‘","'").replace("`","'")
	for pair in CONTRACTIONS: text = text.replace(pair[0],pair[1])
	text = text.replace("'s"," s").replace("'","")
	var hyphen := RegEx.create_from_string("(\\w)-(\\w)")
	text = hyphen.sub(text,"$1$2",true)
	var spacing := RegEx.create_from_string("([,;.!?()\"])")
	text = spacing.sub(text," $1 ",true)
	var colon := RegEx.create_from_string("(?<!\\d):|:(?!\\d)")
	text = colon.sub(text," , ",true)
	var dotted := RegEx.create_from_string("(\\d+) \\. (\\d+)")
	text = dotted.sub(text,"$1:$2",true)
	var meridiem := RegEx.create_from_string("(\\d)(am|pm)\\b")
	text = meridiem.sub(text,"$1 $2",true)
	var result := []
	for token in text.split(" ",false):
		if token in ["-","–"]: continue
		if NUMBER_WORDS.has(token) and NUMBER_WORDS[token] >= 0: result.append(str(NUMBER_WORDS[token]))
		else: result.append(token)
	return result

# Times in minutes after midnight modulo 12 h (3 pm = 15:00 = three o'clock).
static func times(tokens: Array) -> Array:
	var found := []
	for i in tokens.size():
		var token: String = tokens[i]
		if token.contains(":") and token.get_slice(":",0).is_valid_int() and token.get_slice(":",1).is_valid_int():
			found.append([i,(int(token.get_slice(":",0))%12)*60+int(token.get_slice(":",1))])
		elif token.is_valid_int() and int(token) <= 24 and i+1 < tokens.size() and tokens[i+1] in ["am","pm","oclock"]:
			found.append([i,(int(token)%12)*60])
		elif (token in ["half","quarter"] or (token.is_valid_int() and int(token) < 60)) and i+2 < tokens.size() and tokens[i+1] in ["past","to"] and tokens[i+2].is_valid_int() and int(tokens[i+2]) <= 12:
			var hour := int(tokens[i+2])%12
			var minutes := 30 if token == "half" else 15 if token == "quarter" else int(token)
			found.append([i,hour*60+minutes if tokens[i+1] == "past" else (hour*60-minutes+720)%720])
		elif token in ["noon","midday"]: found.append([i,0])
	return found

static func numbers(tokens: Array, skip_times: Array) -> Array:
	var used := {}
	for t in skip_times:
		used[t[0]] = true
		for k in [1,2]: used[int(t[0])+k] = true
	var found := []
	for i in tokens.size():
		if tokens[i].is_valid_int() and not used.has(i): found.append([i,int(tokens[i])])
	return found

static func close(word: String, target: String) -> bool:
	if word == target: return true
	for suffix in ["s","es","ed","d","ing"]:
		if word == target+suffix or target == word+suffix: return true
	if word.length() >= 5 and target.length() >= 5 and absi(word.length()-target.length()) <= 1: return distance(word,target) <= 1
	return false

# Edit distance with transpositions (optimal string alignment): "bokoed" = 1.
static func distance(a: String, b: String) -> int:
	var rows := []
	for i in a.length()+1:
		var row := []
		row.resize(b.length()+1)
		row[0] = i
		rows.append(row)
	for j in b.length()+1: rows[0][j] = j
	for i in range(1,a.length()+1):
		for j in range(1,b.length()+1):
			var cost := 0 if a[i-1] == b[j-1] else 1
			rows[i][j] = mini(mini(rows[i-1][j]+1,rows[i][j-1]+1),rows[i-1][j-1]+cost)
			if i > 1 and j > 1 and a[i-1] == b[j-2] and a[i-2] == b[j-1]: rows[i][j] = mini(rows[i][j],rows[i-2][j-2]+1)
	return rows[a.length()][b.length()]

# Index of the phrase in the tokens (typo tolerance only for words ≥ 5 letters), or -1.
static func contains_phrase(tokens: Array, phrase: Array, tolerant := true, typos: Array = []) -> int:
	if phrase.is_empty(): return -1
	for i in range(tokens.size()-phrase.size()+1):
		var ok := true
		var corrected := []
		for k in phrase.size():
			var word: String = tokens[i+k]
			if word == phrase[k] or (tolerant and close(word,phrase[k])):
				if word != phrase[k] and not (word.begins_with(phrase[k]) or phrase[k].begins_with(word)): corrected.append(word+" → "+phrase[k])
			else: ok = false; break
		if ok:
			typos.append_array(corrected)
			return i
	# A single word written in two parts (wi fi = wifi, check in = checkin).
	if phrase.size() == 1:
		for i in range(tokens.size()-1):
			if tokens[i]+tokens[i+1] == phrase[0]: return i
	return -1

# Negation words outside set phrases that are not a "no" ("no problem",
# "not at all" as a polite yes, "not too much").
static func negation_count(tokens: Array) -> int:
	var count := 0
	for i in tokens.size():
		if not tokens[i] in NEGATIONS: continue
		var next: String = tokens[i+1] if i+1 < tokens.size() else ""
		if tokens[i] == "no" and next in ["problem","worries"]: continue
		if tokens[i] == "not" and next in ["at","too"]: continue
		count += 1
	return count

# The same three words three times = pasted or repeated text, not an answer.
static func repeated(words: Array) -> bool:
	var seen := {}
	for i in range(words.size()-2):
		var key := "%s %s %s" % [words[i],words[i+1],words[i+2]]
		seen[key] = seen.get(key,0)+1
		if seen[key] >= 3: return true
	return false

static func negated(tokens: Array, at: int) -> bool:
	var seen := 0
	var i := at-1
	while i >= 0 and seen < WINDOW:
		var token: String = tokens[i]
		if token in [",",";",".","!","?","(",")"]: return false
		if token in NEGATIONS: return true
		if not token in SKIP: seen += 1
		i -= 1
	return false

# found | missing | negated | conflict
# negation_ok: the turn naturally speaks in the negative ("I can't eat nuts",
# "without walnuts"); wrong answers there are caught by avoid and conflicts.
func match_alternative(tokens: Array, alternative: String, facts: Dictionary, typos: Array, negation_ok := false) -> Dictionary:
	var keyed := alternative.begins_with("{") and alternative.ends_with("}")
	var value := fill(alternative,facts)
	# A card value may list its own alternatives ("dinner|dinners").
	if "|" in value:
		var best := {"state":"missing"}
		for part in value.split("|",false):
			var found := match_value(tokens,part,keyed,typos,negation_ok)
			if found.state == "found": return found
			if found.state != "missing": best = found
		return best
	return match_value(tokens,value,keyed,typos,negation_ok)

func match_value(tokens: Array, value: String, keyed: bool, typos: Array, negation_ok: bool) -> Dictionary:
	var expected := tokenize(value)
	if expected.is_empty(): return {"state":"missing"}
	var answer_times := times(tokens)
	var want_times := times(expected)
	if keyed and not want_times.is_empty():
		var hit := -1
		for t in answer_times:
			if t[1] == want_times[0][1]: hit = t[0]
		if hit >= 0: return {"state":"negated" if negated(tokens,hit) and not negation_ok else "found"}
		return {"state":"conflict" if not answer_times.is_empty() else "missing"}
	var want_numbers := numbers(expected,[])
	if keyed and want_numbers.size() == 1 and expected.size() == 1:
		var hit := -1
		var others := false
		for n in numbers(tokens,answer_times):
			if n[1] == want_numbers[0][1]: hit = n[0]
			else: others = true
		if hit >= 0: return {"state":"negated" if negated(tokens,hit) and not negation_ok else "found"}
		return {"state":"conflict" if others else "missing"}
	var at := contains_phrase(tokens,expected,true,typos)
	if at >= 0:
		if negated(tokens,at) and not negation_ok and not expected.any(func(w): return w in NEGATIONS): return {"state":"negated"}
		return {"state":"found"}
	if keyed:
		for group in CONFLICTS:
			if expected.size() == 1 and expected[0] in group:
				for other in group:
					if other != expected[0] and other in tokens: return {"state":"conflict"}
	return {"state":"missing"}
