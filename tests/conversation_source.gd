extends SceneTree

# 04 / Konverzace v angličtině — the teacher folder obsah/04-konverzace read by
# the game (ConversationSource.gd): the reader builds the same catalogue as
# tools/build_conversations.py from the repository folder (texts, option ids,
# content hash), an unchanged folder is the packaged catalogue, and edits, new
# conversations and mistakes in a copy of the folder behave as JAK-UPRAVOVAT.txt
# says: a broken conversation runs in its built-in version, a broken new one is
# left out, and every report line names the file (and line where it can).
# Python and the web editor (Editor obsahu.html) read the same folders the same
# way, and the editor's interface works in a headless Edge or Chrome.

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Manager=preload("res://scripts/english/conversation/ConversationManager.gd")
const Source=preload("res://scripts/english/conversation/ConversationSource.gd")
const Reader=preload("res://scripts/core/ContentReader.gd")
const Layout=preload("res://scripts/english/conversation/ConversationLayout.gd")
const ContentCheck=preload("res://scripts/english/conversation/ContentCheck.gd")
const CATALOG="res://data/english/conversations.json"
const PARITY="res://tools/conversation_parity.py"
const FOLDER="res://obsah/04-konverzace"
var checks=0
var failures=0
var work := ""
var builtin: Dictionary = {}

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_conversation_source_%s.json" % tag
	work="user://academy_test_conversation_source_%s" % tag
	# Windows reuses process numbers: never take over files of an older run.
	if FileAccess.file_exists(Saves.path_override): DirAccess.remove_absolute(Saves.path_override)
	remove_tree(work)
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

# --- Files -------------------------------------------------------------------

func remove_tree(path: String):
	var dir := DirAccess.open(path)
	if dir == null: return
	for folder in dir.get_directories(): remove_tree(path.path_join(folder))
	for file in dir.get_files(): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

func copy_tree(from: String, to: String):
	DirAccess.make_dir_recursive_absolute(to)
	var dir := DirAccess.open(from)
	for folder in dir.get_directories(): copy_tree(from.path_join(folder),to.path_join(folder))
	for file in dir.get_files(): write_bytes(to.path_join(file),FileAccess.get_file_as_bytes(from.path_join(file)))

func write_bytes(path: String, data: PackedByteArray):
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(data)
	file.close()

func read(path: String) -> String:
	return FileAccess.get_file_as_string(path).replace("\r\n","\n")

func write(path: String, text: String):
	write_bytes(path,text.to_utf8_buffer())

# A fresh copy of the repository folder; returns its directory.
func fresh(name: String) -> String:
	var dir := work.path_join(name)
	remove_tree(dir)
	copy_tree(FOLDER,dir)
	return dir

func files(dir: String) -> Array:
	var list := Array(DirAccess.get_files_at(dir)).filter(func(f): return not f.begins_with("_") and f.ends_with(".txt"))
	list.sort()
	return list

# Replaces the first line that starts with prefix (after indentation); 0 = not found.
func replace_line(path: String, prefix: String, line: String) -> int:
	var lines := read(path).split("\n")
	for i in lines.size():
		if lines[i].strip_edges().begins_with(prefix):
			lines[i] = line
			write(path,"\n".join(lines))
			return i+1
	return 0

func drop_lines(path: String, prefix: String) -> int:
	var kept := PackedStringArray()
	var dropped := 0
	for line in read(path).split("\n"):
		if line.strip_edges().begins_with(prefix): dropped += 1
		else: kept.append(line)
	write(path,"\n".join(kept))
	return dropped

func has_text(items: Array, text: String) -> bool:
	return items.any(func(item): return text in str(item))

func entry(catalog: Dictionary, id: String) -> Dictionary:
	for item in catalog.conversations:
		if item.id == id: return item
	return {}

func builtin_entry(id: String) -> Dictionary:
	return entry(builtin,id)

func difference(a, b, path := "") -> String:
	if typeof(a) != typeof(b): return "%s: %s ≠ %s" % [path,type_string(typeof(a)),type_string(typeof(b))]
	if a is Dictionary:
		for key in a:
			if not b.has(key): return "%s.%s chybí ve vestavěném katalogu" % [path,key]
		for key in b:
			if not a.has(key): return "%s.%s chybí ve čtení složky" % [path,key]
		for key in a:
			var found := difference(a[key],b[key],"%s.%s" % [path,key])
			if found != "": return found
		return ""
	if a is Array:
		if a.size() != b.size(): return "%s: %d ≠ %d položek" % [path,a.size(),b.size()]
		for i in a.size():
			var found := difference(a[i],b[i],"%s[%d]" % [path,i])
			if found != "": return found
		return ""
	return "" if a == b else "%s: „%s“ ≠ „%s“" % [path,str(a).left(80),str(b).left(80)]

# --- Suites ------------------------------------------------------------------

func run():
	builtin = JSON.parse_string(Reader.text(CATALOG))
	check(builtin is Dictionary and str(builtin.get("source_sha256","")).length() == 64,"Katalog nese otisk složky (source_sha256)")
	check(difference(builtin.get("stations",{}),Layout.STATIONS) == "" and difference(builtin.get("station_props",{}),Layout.STATION_PROPS) == "",
		"Katalog nese stanoviště hry pro školní AI server (= ConversationLayout)")
	reader_basics()
	repository_parity()
	unchanged_folder()
	edited_copy()
	broken_copy()
	missing_and_unknown_environment()
	more_mistakes()
	python_parity([["repozitář (celé čtení)",FOLDER,true],["nezměněná složka",FOLDER,false],["úpravy, nový rozhovor, BOM a CRLF",work.path_join("upravy"),false],
		["chyby v hotelu, teorii a postavě",work.path_join("chyby"),false],["chybějící a neznámé prostředí",work.path_join("prostredi"),false],
		["rozbité prostředí, šablona, dvojí složka",work.path_join("dalsi"),false]])
	content_check()
	editor_ui()
	remove_tree(work)
	if FileAccess.file_exists(Saves.path_override): DirAccess.remove_absolute(Saves.path_override)
	print("CONVERSATION SOURCE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)

func reader_basics():
	check(Source.norm("  SPRÁVNĚ  Gramaticky ") == "spravne gramaticky" and Source.norm("Údaje  karty") == "udaje karty","Klíče bez diakritiky a velikosti písmen")
	check(Source.utf8_valid("Řeřicha ěščřžýáíé".to_utf8_buffer()) and not Source.utf8_valid(PackedByteArray([0x61,0xE8,0x61])) and not Source.utf8_valid(PackedByteArray([0xC4])),"Kontrola UTF-8 bez dekódování")
	var parsed := Source.parse_conversation("ROZHOVOR: CONV-HOTEL-B1P-01\nnázev: x\nreplika: y\n","hotel","a.txt")
	check(parsed.has("error") and "a.txt:3" in parsed.error and "TAH" not in parsed.error,"Pole tahu před TAH je chyba s řádkem")
	var wrapped := Source.parse_conversation("ROZHOVOR: CONV-HOTEL-B1P-01\nTAH: T1\nreplika: Hello\nthere\n","hotel","b.txt")
	check(wrapped.has("error") and "b.txt:4" in wrapped.error and "na jednom řádku" in wrapped.error,"Zalomený řádek: srozumitelná chyba s číslem řádku")
	var fact := Source.parse_conversation("ROZHOVOR: CONV-HOTEL-B1P-01\nÚDAJE KARTY: 1\nguest: Anna\nTAH: 1\n","hotel","c.txt")
	check(fact.has("error") and "klíč = hodnota" in fact.error,"Údaj karty s dvojtečkou: nápověda klíč = hodnota")

func repository_parity():
	var plain: Dictionary = builtin.duplicate(true)
	plain.erase("source_sha256")
	var started := Time.get_ticks_usec()
	var result := Source.load_folder(ProjectSettings.globalize_path(FOLDER),plain)
	var ms := (Time.get_ticks_usec()-started)/1000.0
	var report: Dictionary = result.report
	print("CONVERSATION SOURCE: složka repozitáře přečtená a zkontrolovaná za %.1f ms (%d souborů)" % [ms,report.files])
	check(report.source == "folder" and report.errors.is_empty(),"Složka repozitáře bez chyb: "+str(report.errors.slice(0,3)))
	check(report.warnings.is_empty(),"Složka repozitáře bez doporučení: "+str(report.warnings.slice(0,3)))
	check(report.hash == builtin.source_sha256,"Otisk z GDScriptu = otisk z Pythonu")
	check(report.files == 25,"Čte se teorie, 3 soubory prostředí a 21 rozhovorů (%d)" % report.files)
	var catalog: Dictionary = result.catalog
	for key in ["environments","characters","topics"]:
		var found := difference(catalog[key],builtin[key],key)
		check(found == "","Čtečka hry = generátor: "+key+" "+found)
	check(catalog.conversations.size() == builtin.conversations.size(),"Stejný počet rozhovorů")
	var same := 0
	for item in builtin.conversations:
		var found := difference(entry(catalog,item.id),item,item.id)
		if found == "": same += 1
		else: check(false,"Čtečka hry = generátor: "+found)
	check(same == builtin.conversations.size(),"Všech %d rozhovorů shodných včetně ID možností" % same)
	check(catalog.conversations.map(func(c): return c.id) == builtin.conversations.map(func(c): return c.id),"Stejné pořadí rozhovorů")

func unchanged_folder():
	var result := Source.load_folder(ProjectSettings.globalize_path(FOLDER),builtin)
	check(result.report.source == "unchanged" and is_same(result.catalog,builtin),"Nezměněná složka = zabalený katalog bez kontroly")
	var m = Manager.new()
	m.content_dir_override = ProjectSettings.globalize_path(FOLDER)
	check(m.catalog.conversations.size() == 21 and m.content_report.source == "unchanged","Správce: nezměněná složka")
	check(m.load_ms < 500.0,"Načtení se složkou do 500 ms (%.1f ms)" % m.load_ms)
	print("CONVERSATION SOURCE: nezměněná složka (otisk) %.1f ms" % m.load_ms)
	var plain = Manager.new()
	check(plain.catalog.conversations.size() == 21 and plain.content_report.source == "builtin","Z editoru bez složky: vestavěný obsah")
	var missing = Manager.new()
	missing.content_dir_override = work.path_join("neexistuje")
	check(missing.catalog.conversations.size() == 21 and missing.content_report.source == "builtin","Chybějící složka: vestavěný obsah")

func edited_copy():
	var dir := fresh("upravy")
	var hotel := dir.path_join("hotel")
	var first: String = files(hotel)[0]
	var id := Source.conversation_id(read(hotel.path_join(first)))
	check(replace_line(hotel.path_join(first),"replika:","replika: Good evening, this line was changed by the teacher.") > 0,"Úprava repliky v kopii")
	var m = Manager.new()
	m.content_dir_override = dir
	check(not m.catalog.conversations.is_empty(),"Katalog z upravené složky")
	check(m.content_report.source == "folder" and m.content_report.errors.is_empty() and m.content_report.warnings.is_empty(),"Upravená složka bez chyb: "+str(m.content_report.errors.slice(0,2)))
	check(m.conversation(id).turns[0].npc == "Good evening, this line was changed by the teacher.","Změněná replika je ve hře")
	check(m.conversation(id).turns[0].options == builtin_entry(id).turns[0].options,"Možnosti a jejich ID beze změny")
	check(m.start(id,"learn",0,7,false),"Upravený rozhovor jde zahájit")
	check(not m.reload_catalog(),"Během rozhovoru se obsah znovu nenačte")
	m.cancel()
	replace_line(hotel.path_join(first),"replika:","replika: Good evening, second change.")
	var revision: int = m.revision
	check(m.reload_catalog() and m.revision > revision,"Načíst obsah znovu po ukončení rozhovoru")
	check(m.conversation(id).turns[0].npc == "Good evening, second change.","Po načtení znovu platí nová replika")
	# A new conversation in an existing room, sharing a station.
	var text := read(hotel.path_join(first)).replace("ROZHOVOR: "+id,"ROZHOVOR: CONV-HOTEL-B1P-08")
	write(hotel.path_join("08-novy-rozhovor.txt"),text)
	replace_line(hotel.path_join("08-novy-rozhovor.txt"),"název:","název: Nový rozhovor učitele")
	# The same file with BOM and Windows line ends.
	var crlf := PackedByteArray([0xEF,0xBB,0xBF])
	crlf.append_array(read(hotel.path_join(files(hotel)[1])).replace("\n","\r\n").to_utf8_buffer())
	write_bytes(hotel.path_join(files(hotel)[1]),crlf)
	# A turn without „musí obsahovat“: three choices only.
	var airport := dir.path_join("letiste")
	var airport_first: String = files(airport)[0]
	var airport_id := Source.conversation_id(read(airport.path_join(airport_first)))
	check(drop_lines(airport.path_join(airport_first),"musí obsahovat:") > 0,"Odebrané „musí obsahovat“")
	# Renamed character.
	var env_file := airport.path_join("_prostredi.txt")
	check(replace_line(env_file,"jméno:","jméno: Testovací Jméno") > 0,"Přejmenovaná postava")
	check(m.reload_catalog(),"Načíst znovu s novým rozhovorem")
	var report: Dictionary = m.content_report
	check(report.errors.is_empty(),"Nový rozhovor, BOM a CRLF bez chyb: "+str(report.errors.slice(0,3)))
	check(m.conversations("hotel").size() == 8 and m.conversation("CONV-HOTEL-B1P-08").title == "Nový rozhovor učitele","Nový rozhovor je v nabídce hotelu")
	var second := Source.conversation_id(read(hotel.path_join(files(hotel)[1])))
	check(difference(m.conversation(second),builtin_entry(second)) == "","Soubor s BOM a CRLF se čte stejně")
	check(has_text(report.warnings,"musí obsahovat") and has_text(report.warnings,airport_first),"Tah bez „musí obsahovat“ je doporučení se souborem")
	var renamed: Array = m.catalog.characters.values().filter(func(c): return c.name == "Testovací Jméno")
	check(renamed.size() == 1 and renamed[0].outfit == builtin.characters[renamed[0].id].outfit,"Jméno postavy se změnilo, model a hlas zůstaly")
	# Play the new conversation to the end; its result is saved under the new ID.
	check(m.start("CONV-HOTEL-B1P-08","learn",0,3,false),"Nový rozhovor jde zahájit")
	var answered := 0
	while m.active():
		var correct := ""
		for o in m.current_turn().options:
			if o.correct: correct = o.id
		if not m.act(correct,m.revision) or not m.continue_turn(m.revision): break
		answered += 1
	check(answered == m.conversation("CONV-HOTEL-B1P-08").turns.size() and m.session.completed,"Nový rozhovor dohraný (%d tahů)" % answered)
	var saved: Dictionary = m.result("CONV-HOTEL-B1P-08")
	check(not saved.is_empty() and saved.best == saved.total,"Výsledek nového rozhovoru se uložil")
	check(m.start(airport_id,"learn",0,5,true),"Rozhovor bez „musí obsahovat“ jde zahájit s vlastními slovy")
	check(not m.open_possible() and not m.open_active() and m.choices().size() == 3,"Bez „musí obsahovat“ rovnou tři možnosti")
	m.cancel()

func broken_copy():
	var dir := fresh("chyby")
	var hotel := dir.path_join("hotel")
	var names := files(hotel)
	var ids := names.map(func(f): return Source.conversation_id(read(hotel.path_join(f))))
	# 0: parse error (line without colon), 1: unknown station, 2: missing card fact,
	# 3: not UTF-8, 4: wrong number of answers, 6: deleted; new files with a bad ID and a duplicate ID.
	var parse_line := replace_line(hotel.path_join(names[0]),"proč:","  proč bez dvojtečky")
	replace_line(hotel.path_join(names[1]),"místo:","místo: hotel_nowhere | Nikde")
	replace_line(hotel.path_join(names[2]),"replika:","replika: Hello {nobody_knows}.")
	var latin := FileAccess.get_file_as_bytes(hotel.path_join(names[3]))
	latin.append_array(PackedByteArray([0x23,0x20,0xE8,0x61,0x0A]))
	write_bytes(hotel.path_join(names[3]),latin)
	var lines := read(hotel.path_join(names[4])).split("\n")
	var cut := -1
	for i in lines.size():
		if lines[i].begins_with("ŠPATNĚ: "):
			cut = i
			break
	# The answer line with its „proč“ and „reakce“.
	for i in 3: lines.remove_at(cut)
	write(hotel.path_join(names[4]),"\n".join(lines))
	DirAccess.remove_absolute(hotel.path_join(names[6]))
	write(hotel.path_join("09-spatne-id.txt"),read(hotel.path_join(names[5])).replace("ROZHOVOR: "+ids[5],"ROZHOVOR: CONV-HOTEL-B1P-8"))
	write(hotel.path_join("10-kopie.txt"),read(hotel.path_join(names[5])))
	# Unknown character and broken theory.
	var env_file := dir.path_join("restaurace/_prostredi.txt")
	write(env_file,read(env_file)+"\nPOSTAVA: robot\njméno: Robot\nrole: test\noblečení: robot\nhlas: robot\n")
	var theory := dir.path_join("teorie/temata.txt")
	write(theory,read(theory)+"\nTÉMA: GR-X | B1 | neznámý druh | Pokus\nshrnutí: x\n")
	var result := Source.load_folder(dir,builtin)
	var report: Dictionary = result.report
	var catalog: Dictionary = result.catalog
	var errors: Array = report.errors
	check(has_text(errors,"hotel/%s:%d" % [names[0],parse_line]) and has_text(errors,"klíč: text"),"Chyba zápisu má soubor a řádek: "+str(errors.slice(0,2)))
	check(has_text(errors,"hotel_nowhere"),"Neznámé místo je chyba")
	check(has_text(errors,"{nobody_knows}"),"Chybějící údaj karty je chyba")
	check(has_text(errors,names[3]+": soubor není v kódování UTF-8"),"Soubor mimo UTF-8 je chyba")
	check(has_text(errors,"přesně 3 odpovědi"),"Tah se dvěma odpověďmi je chyba")
	check(has_text(errors,"CONV-HOTEL-B1P-8 neodpovídá"),"Neplatné ID nového rozhovoru je chyba")
	check(has_text(errors,"10-kopie.txt: ID "+ids[5]+" už má jiný rozhovor"),"Opakované ID je chyba")
	check(has_text(errors,"postava robot ve hře není"),"Neznámá postava je chyba")
	check(has_text(errors,"neznámý druh tématu") and has_text(errors,"vestavěná teorie"),"Rozbitá teorie: chyba a vestavěná teorie")
	for i in 5:
		check(ids[i] in report.replaced and difference(entry(catalog,ids[i]),builtin_entry(ids[i])) == "","Rozhovor s chybou běží ve vestavěné verzi: "+ids[i])
	check(report.dropped == ["hotel/09-spatne-id.txt"],"Nový rozhovor s chybou se vynechá: "+str(report.dropped))
	check(entry(catalog,ids[6]).is_empty() and has_text(report.warnings,ids[6]+" ("),"Smazaný soubor: rozhovor ve hře není, hlášení to řekne")
	check(entry(catalog,ids[5]) == builtin_entry(ids[5]),"Nedotčený rozhovor beze změny")
	check(catalog.conversations.size() == 20 and catalog.topics == builtin.topics,"Ostatní obsah zůstal (20 rozhovorů, vestavěná témata)")
	check(not catalog.characters.has("robot") and catalog.characters.size() == builtin.characters.size(),"Neznámá postava se nepřidá")
	check(catalog.environments == builtin.environments,"Prostředí beze změny")

func missing_and_unknown_environment():
	var dir := fresh("prostredi")
	remove_tree(dir.path_join("restaurace"))
	var env_file := dir.path_join("letiste/_prostredi.txt")
	replace_line(env_file,"PROSTŘEDÍ:","PROSTŘEDÍ: space")
	var hotel_file := dir.path_join("hotel/_prostredi.txt")
	replace_line(hotel_file,"název:","název: Hotel učitele")
	var result := Source.load_folder(dir,builtin)
	var report: Dictionary = result.report
	var catalog: Dictionary = result.catalog
	check(has_text(report.warnings,"složka prostředí restaurant chybí"),"Chybějící složka prostředí: vestavěný obsah")
	check(has_text(report.errors,"letiste/: prostředí „space“ hra nezná"),"Neznámé prostředí je chyba se složkou")
	check(catalog.environments.map(func(e): return e.id) == ["hotel","airport","restaurant"],"Pořadí a sada prostředí jako ve hře")
	check(catalog.environments[0].title == "Hotel učitele" and catalog.environments[1] == builtin.environments[1],"Název prostředí ze složky, neznámé zůstalo vestavěné")
	check(catalog.conversations.size() == 21 and catalog.conversations.all(func(c): return c == builtin_entry(c.id)),"Všechny rozhovory jako vestavěné")

# More mistakes for the parity with Python: a broken _prostredi.txt (the room
# follows from the conversation IDs), the template as a new conversation
# without AI goals, an empty station, an unknown speaker, the same room in two
# folders, a missing theory file and a non-breaking space kept in a title.
func more_mistakes():
	var dir := fresh("dalsi")
	var hotel := dir.path_join("hotel")
	check(replace_line(hotel.path_join("_prostredi.txt"),"PROSTŘEDÍ:","PROSTŘEDÍ hotel") > 0,"Rozbitý řádek PROSTŘEDÍ")
	write(hotel.path_join("09-ze-sablony.txt"),read(dir.path_join("_sablona-rozhovoru.txt")).replace("CONV-HOTEL-B1P-05","CONV-HOTEL-B1P-09"))
	var names := files(hotel)
	replace_line(hotel.path_join(names[1]),"název:","název: Název s pevnou mezerou ")
	var airport := dir.path_join("letiste")
	var airport_names := files(airport)
	var airport_ids := airport_names.map(func(f): return Source.conversation_id(read(airport.path_join(f))))
	replace_line(airport.path_join(airport_names[0]),"místo:","místo:  | ")
	replace_line(airport.path_join(airport_names[1]),"replika:","mluví: nikdo")
	copy_tree(dir.path_join("restaurace"),dir.path_join("restaurace-kopie"))
	DirAccess.remove_absolute(dir.path_join("teorie/temata.txt"))
	var result := Source.load_folder(dir,builtin)
	var report: Dictionary = result.report
	var catalog: Dictionary = result.catalog
	check(has_text(report.errors,"hotel/_prostredi.txt:") and catalog.environments[0].id == "hotel","Rozbité _prostredi.txt: chyba, prostředí podle ID rozhovorů")
	var template: Dictionary = entry(catalog,"CONV-HOTEL-B1P-09")
	check(not template.is_empty() and template.goals.is_empty() and not "CONV-HOTEL-B1P-09" in report.replaced,"Šablona jako nový rozhovor bez cílů AI")
	check(has_text(report.warnings,"09-ze-sablony.txt: 4 tahů je méně"),"Krátký nový rozhovor je jen doporučení")
	check(entry(catalog,Source.conversation_id(read(hotel.path_join(names[1])))).title.ends_with(" "),"Pevná mezera na konci textu zůstane (jako strip_edges)")
	check(has_text(report.errors,airport_names[0]+": chybí místo") and airport_ids[0] in report.replaced,"Prázdné místo je chyba, rozhovor běží vestavěný")
	check(has_text(report.errors,"neznámá postava „nikdo“ v poli mluví") and has_text(report.errors,"chybí replika") and airport_ids[1] in report.replaced,
		"Neznámá postava v poli mluví a chybějící replika jsou chyby")
	check(has_text(report.errors,"restaurace-kopie/: prostředí restaurant už je v jiné složce"),"Stejné prostředí ve dvou složkách: druhá se nepoužije")
	check(has_text(report.warnings,"teorie/temata.txt: soubor chybí") and catalog.topics == builtin.topics,"Chybějící teorie: vestavěná")

# „Nahrát do brýlí PICO.bat“ lets the game check the folder first
# (ContentCheck.gd, GameShell with --check-content): 0 = upload, 1 = errors with
# file and line, 2 = no folder. The game is started as the script starts it.
func content_check():
	var repository := ProjectSettings.globalize_path(FOLDER)
	var good := ContentCheck.check(repository)
	check(good.code == 0 and "stejný jako vestavěný obsah" in good.text and "Rozhovorů ve hře: 21 (hotel 7, letiště 7, restaurace 7)" in good.text,
		"Kontrola: nezměněná složka jde nahrát")
	var broken_dir := ProjectSettings.globalize_path(work.path_join("chyby"))
	var broken := ContentCheck.check(broken_dir)
	check(broken.code == 1 and "CHYBY (" in broken.text and "hotel/" in broken.text and "Ve vestavěné verzi by běžely:" in broken.text,
		"Kontrola: chyby se souborem a řádkem, kód 1")
	var edited_dir := ProjectSettings.globalize_path(work.path_join("upravy"))
	var edited := ContentCheck.check(edited_dir)
	check(edited.code == 0 and "DOPORUČENÍ (" in edited.text and "Replik bez nahraného hlasu:" in edited.text,"Kontrola: doporučení a repliky bez hlasu nebrání nahrání")
	var missing_dir := ProjectSettings.globalize_path(work.path_join("neexistuje"))
	var missing := ContentCheck.check(missing_dir)
	check(missing.code == 2,"Kontrola: chybějící složka, kód 2")
	# The small package Obsah učitele has no game: the script runs tools/content_check.py
	# with a bundled Python instead (tools/teacher_package.py). Same code, same report.
	for item in [[repository,good],[broken_dir,broken],[edited_dir,edited],[missing_dir,missing]]:
		var python_report := ProjectSettings.globalize_path(work.path_join("kontrola-python.txt"))
		if FileAccess.file_exists(python_report): DirAccess.remove_absolute(python_report)
		var python_output := []
		var python_code := OS.execute("python",["-X","utf8",ProjectSettings.globalize_path("res://tools/content_check.py"),
			"--check-content="+item[0],"--check-content-report="+python_report],python_output,true)
		var same: bool = FileAccess.file_exists(python_report) and read(python_report) == item[1].text
		check(python_code == item[1].code and same,"Kontrola bez hry (tools/content_check.py): kód %d a stejné hlášení jako hra (%s, kód Pythonu %d)" % [item[1].code,item[0].get_file(),python_code])
	# The started game shares this project's user folder: the player's save must stay untouched.
	var save := "user://academy_save.json"
	var save_time := FileAccess.get_modified_time(save) if FileAccess.file_exists(save) else -1
	for item in [[repository,good],[broken_dir,broken]]:
		var report_file := ProjectSettings.globalize_path(work.path_join("kontrola.txt"))
		if FileAccess.file_exists(report_file): DirAccess.remove_absolute(report_file)
		var started := Time.get_ticks_msec()
		var output := []
		var code := OS.execute(OS.get_executable_path(),["--headless","--audio-driver","Dummy","--path",ProjectSettings.globalize_path("res://"),"--",
			"--check-content="+item[0],"--check-content-report="+report_file],output,true)
		print("CONVERSATION SOURCE: hra s --check-content za %d ms, kód %d" % [Time.get_ticks_msec()-started,code])
		check(code == item[1].code and FileAccess.file_exists(report_file) and read(report_file) == item[1].text,
			"Hra spuštěná jako ze skriptu: kód %d a stejné hlášení v souboru" % item[1].code)
		check(not "SCRIPT ERROR" in "".join(output) and not "ERROR:" in "".join(output),"Kontrola bez chyb skriptu: "+"".join(output).left(300))
	check(save_time == (FileAccess.get_modified_time(save) if FileAccess.file_exists(save) else -1),"Kontrola nezměnila uloženou hru")

# The Python reader (tools/conversation_source.py, used by the school AI server) and the
# core of the web editor (Editor obsahu.html, run in Node) must build the same catalogue
# and report from every folder as the game.
func python_parity(cases: Array):
	var items := []
	var plain: Dictionary = builtin.duplicate(true)
	plain.erase("source_sha256")
	for item in cases:
		var dir := ProjectSettings.globalize_path(item[1])
		var result := Source.load_folder(dir,plain if item[2] else builtin)
		items.append({"name":item[0],"dir":dir,"plain":item[2],"catalog":result.catalog,"report":result.report})
	var path := work.path_join("parity.json")
	write(path,JSON.stringify({"builtin":ProjectSettings.globalize_path(CATALOG),"cases":items}))
	var listing := work.path_join("parity.txt")
	var output := []
	var started := Time.get_ticks_msec()
	var code := OS.execute("python",["-X","utf8",ProjectSettings.globalize_path(PARITY),"--cases",ProjectSettings.globalize_path(path),
		"--out",ProjectSettings.globalize_path(listing),"--js"],output,true)
	# The listing file is UTF-8; the process output only matters when Python fails.
	var lines: String = read(listing) if FileAccess.file_exists(listing) else "".join(output)
	for line in lines.split("\n"):
		if line.strip_edges() != "": print("CONVERSATION SOURCE: "+line.strip_edges())
	print("CONVERSATION SOURCE: Python %d ms" % (Time.get_ticks_msec()-started))
	check(code == 0,"Python (školní AI server) i jádro webového editoru (Node) čtou všech %d složek stejně jako hra (kód %d, -1 = Python chybí)" % [cases.size(),code])
	check(lines.contains("PARITY JS ZÁPIS SHODA") and lines.contains("PARITY JS DATA EDITORU SHODA"),"editor zapisuje rozhovory jako Python a má aktuální data hry")

# The web editor's interface in a headless Edge or Chrome (tools/editor_obsahu_check.mjs):
# the remembered folder, checks next to the fields, undo, saving one changed line with a
# backup, turns, renaming a card fact, the new conversation wizard and the read-only mode
# with a ZIP. The repository folder is never written. Exit code 2 = no browser (a note only).
func editor_ui():
	var output := []
	var started := Time.get_ticks_msec()
	var code := OS.execute("node",[ProjectSettings.globalize_path("res://tools/editor_obsahu_check.mjs")],output,true)
	var text := "".join(output)
	for line in text.split("\n"):
		if line.begins_with("EDITOR"): print("CONVERSATION SOURCE: "+line.strip_edges())
	print("CONVERSATION SOURCE: rozhraní editoru %d ms" % (Time.get_ticks_msec()-started))
	if code == 2:
		print("CONVERSATION SOURCE: rozhraní editoru nevyzkoušeno, chybí Edge nebo Chrome")
		return
	check(code == 0 and "EDITOR OK" in text,"Rozhraní webového editoru v prohlížeči (kód %d, -1 = Node chybí): %s" % [code,text.right(400)])
