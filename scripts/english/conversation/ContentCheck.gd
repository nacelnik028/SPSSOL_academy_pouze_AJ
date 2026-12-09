extends RefCounted

# Content check for „Nahrát do brýlí PICO.bat“ (obsah/04-konverzace). The script
# starts the game in the ZIP with
#   --headless -- --check-content=<folder> --check-content-report=<file>
# GameShell runs this before building anything: the folder is read exactly as
# the room 04 reads it (ConversationSource.load_folder), the Czech report goes
# to the file (UTF-8) and to the output, and the game quits with
#   0 = the content can be uploaded (recommendations may remain),
#   1 = errors (file and line); those conversations would run in their
#       built-in version or be left out,
#   2 = the folder cannot be read.
# No world, no save and no settings are touched.

const Source = preload("res://scripts/english/conversation/ConversationSource.gd")
const Reader = preload("res://scripts/core/ContentReader.gd")
const Speech = preload("res://scripts/english/conversation/ConversationSpeech.gd")
const CATALOG := "res://data/english/conversations.json"
const FOLDER_ARG := "--check-content"
const REPORT_ARG := "--check-content-report"
const ENV_NAMES := {"hotel":"hotel","airport":"letiště","restaurant":"restaurace"}

static func argument(name: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="): return arg.substr(name.length()+1).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""

static func requested() -> bool:
	return argument(FOLDER_ARG) != ""

# {"code", "text"} of the folder; the same as the page Obsah učitele in 04.
static func check(dir: String) -> Dictionary:
	var lines := PackedStringArray(["Kontrola obsahu učebny 04 (Konverzace v angličtině)","Složka: "+dir,""])
	if not DirAccess.dir_exists_absolute(dir):
		lines.append("CHYBA: složka neexistuje nebo nejde otevřít.")
		return {"code":2,"text":"\n".join(lines)+"\n"}
	var builtin = JSON.parse_string(Reader.text(CATALOG))
	if not builtin is Dictionary:
		lines.append("CHYBA: hra nemá vestavěný katalog rozhovorů.")
		return {"code":2,"text":"\n".join(lines)+"\n"}
	var result := Source.load_folder(dir,builtin)
	var report: Dictionary = result.report
	var catalog: Dictionary = result.catalog
	var counts := PackedStringArray()
	for env in catalog.environments:
		var count: int = catalog.conversations.filter(func(c): return c.environment == env.id).size()
		counts.append("%s %d" % [ENV_NAMES.get(env.id,env.id),count])
	lines.append("Souborů: %d. Rozhovorů ve hře: %d (%s)." % [report.files,catalog.conversations.size(),", ".join(counts)])
	if report.source == "unchanged": lines.append("Obsah je stejný jako vestavěný obsah hry.")
	var speech = Speech.new()
	var silent: int = speech.lines_without_clip(catalog).size()
	speech.free()
	if silent > 0:
		lines.append("Replik bez nahraného hlasu: %d. V běžné edici zůstanou potichu (text a pohyb úst fungují), AI edice je namluví za běhu." % silent)
	if not report.errors.is_empty():
		lines.append("")
		lines.append("CHYBY (%d). Oprav je; do té doby hra tyto rozhovory spustí v původní verzi a nové vynechá:" % report.errors.size())
		for line in report.errors: lines.append("  "+str(line))
	if not report.replaced.is_empty(): lines.append("Ve vestavěné verzi by běžely: "+", ".join(PackedStringArray(report.replaced)))
	if not report.dropped.is_empty(): lines.append("Vynechané nové soubory: "+", ".join(PackedStringArray(report.dropped)))
	if not report.warnings.is_empty():
		lines.append("")
		lines.append("DOPORUČENÍ (%d), hra je přesto použije:" % report.warnings.size())
		for line in report.warnings: lines.append("  "+str(line))
	lines.append("")
	lines.append("Otisk obsahu: %s (stejný ukáže školní AI server, jinak Volný rozhovor s AI nenabídne)." % report.hash)
	return {"code":1 if not report.errors.is_empty() else 0,"text":"\n".join(lines)+"\n"}

static func run(tree: SceneTree):
	var result := check(argument(FOLDER_ARG))
	var path := argument(REPORT_ARG)
	if path != "":
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file != null:
			file.store_string(result.text)
			file.close()
	print(result.text)
	tree.quit(result.code)
