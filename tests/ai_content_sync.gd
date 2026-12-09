extends SceneTree

# Obsah 04 přes Wi‑Fi (PROMPT_OBSAH_PRES_WIFI.md, etapa 3): the edition AI on
# PICO takes the teacher folder of the school AI server (ai/ContentSync.gd).
# The folder is a pid-named copy in user://; the real obsah/04-konverzace,
# the player's save and the server are never touched (fake HTTP server).

const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const Fixture = preload("res://tests/AiHttpFixture.gd")
const Source = preload("res://scripts/english/conversation/ConversationSource.gd")
const Sync = preload("res://scripts/english/conversation/ai/ContentSync.gd")
const Relay = preload("res://scripts/english/conversation/ai/AiConversationClient.gd")
const Presentation = preload("res://scripts/english/conversation/ConversationPresentation.gd")
const PIN := "582904"

var checks := 0
var failures := 0
var shell
var room
var m
var fake
var client
var service
var url := ""
var base := ""
var dir := ""

func _init():
	base = "user://academy_test_content_sync_%s" % OS.get_process_id()
	# Windows reuses process numbers: remove what an older run left behind.
	clean()
	dir = base+"/obsah/04-konverzace"
	Saves.path_override = base+".json"
	Display.path_override = base+".cfg"
	Comfort.path_override = base+"_vr.cfg"
	var display = Display.new()
	display.quality = "Úsporná"
	display.introduction_seen = true
	display.save_settings()
	call_deferred("run")

func clean():
	Sync.remove_tree(base)
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(base.get_file()+".") or file.begins_with(base.get_file()+"_"): DirAccess.remove_absolute("user://"+file)

func check(value: bool, caption: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		print("FAIL ",caption)
	return value

func frames(count := 3):
	for i in count: await process_frame

func wait_for(condition: Callable, seconds := 10.0) -> bool:
	var until := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec() < until:
		if condition.call(): return true
		await process_frame
	return condition.call()

func screen():
	return shell.conversation_screen

func labels() -> String:
	if not is_instance_valid(screen()): return ""
	return "\n".join(screen().find_children("*","Label",true,false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text))

func press(caption: String) -> bool:
	for button in screen().buttons:
		if button is Button and not button.disabled and button.is_visible_in_tree() and (button.text == caption or button.get_meta("selection_key","") == caption):
			button.pressed.emit()
			return true
	return check(false,"control "+caption)

static func packaged_files() -> Array:
	var files := []
	for item in Source.source_files("res://obsah/04-konverzace"):
		files.append({"path":item[0],"text":Source.read_text(item[1]).text})
	return files

static func texts(files: Array) -> Array:
	return files.map(func(item): return [item.path,item.text])

static func digest(files: Array) -> String:
	return Source.source_hash(texts(files))

# The folder on disk as the game reads it.
func folder_hash(path := "") -> String:
	var where := dir if path == "" else path
	var read := []
	for item in Source.source_files(where): read.append([item[0],Source.read_text(item[1]).text])
	return Source.source_hash(read)

static func index_of(files: Array, id: String) -> int:
	for i in files.size():
		if ("ROZHOVOR: %s\n" % id) in str(files[i].text): return i
	return -1

static func with_line(files: Array, index: int, line: String) -> Array:
	var copy := files.duplicate(true)
	var old: String = Array(copy[index].text.split("\n")).filter(func(row): return row.begins_with("replika: "))[0]
	copy[index].text = copy[index].text.replace(old,"replika: "+line)
	return copy

# The server plays these files: health reports their fingerprint, /v1/content sends them.
func serve(files: Array):
	fake.content_files = files
	fake.content_files_sha256 = null
	fake.content_sha256 = digest(files) if not files.is_empty() else m.builtin_sha256

# Health, download and (after a swap) health again, like saving the teacher's settings.
func sync_now() -> bool:
	await client.check(m.catalog,true)
	var changed: bool = await service.sync_content()
	if changed: await client.check(m.catalog,true)
	return changed

func content_requests() -> int:
	return fake.requests.filter(func(item): return item.path == "/v1/content").size()

func write_cable_folder(files: Array):
	Sync.remove_tree(dir)
	for item in files:
		DirAccess.make_dir_recursive_absolute(dir.path_join(item.path).get_base_dir())
		var file := FileAccess.open(dir.path_join(item.path),FileAccess.WRITE)
		file.store_string(item.text)
		file.close()

func run():
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.enter_world("Konverzace v angličtině")
	await frames()
	room = shell.world.conversation_room
	m = shell.ui.game.conversation
	room.ai_test_runtime = true
	m.content_dir_override = dir
	m.reload_catalog()
	check(m.content_report.source == "builtin" and m.builtin_sha256.length() == 64,"Start: built-in content, no folder in the test profile")
	fake = Fixture.new()
	root.add_child(fake)
	url = fake.start(m.catalog)
	service = room.ai_service()
	client = service.client
	client.allow_loopback = true
	client.settings.path = base+".ai.cfg"
	client.settings.enabled = true
	client.settings.class_code = "fixture"
	client.settings.server = url
	client.settings.agreed = true
	check(service.can_download() and Sync.enabled(m),"Folder in user:// (PICO): the edition AI downloads")
	exports()
	await first_download()
	await running_conversation()
	await errors_keep_the_folder()
	await unreadable_file()
	await built_in_server()
	await windows_only_reports()
	await teacher_settings()
	fake.content_hold = false
	client.cancel()
	await frames()
	shell.queue_free()
	await frames()
	clean()
	print("AI CONTENT SYNC: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

# Download code only in the edition AI: the standard exports leave out ai/.
func exports():
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK,"Export presets")
	for section in presets.get_sections():
		if not section.begins_with("preset.") or section.ends_with(".options"): continue
		var name := str(presets.get_value(section,"name",""))
		var leaves_out := "scripts/english/conversation/ai/*" in str(presets.get_value(section,"exclude_filter",""))
		check(leaves_out != ("AI" in name),"Export %s: ai/ (download, ContentSync) only in the edition AI" % name)
	var found := []
	var pending := ["res://scripts"]
	while not pending.is_empty():
		var folder: String = pending.pop_back()
		for sub in DirAccess.get_directories_at(folder): pending.append(folder.path_join(sub))
		for file in DirAccess.get_files_at(folder):
			var path := folder.path_join(file)
			if not file.ends_with(".gd") or path.begins_with("res://scripts/english/conversation/ai/"): continue
			var text := FileAccess.get_file_as_string(path)
			if "/v1/content" in text or "fetch_content" in text or "write_folder" in text: found.append(path)
	check(found.is_empty(),"No download code outside ai/: %s" % ", ".join(found))
	for file in DirAccess.get_files_at("res://scripts/english/conversation/ai"):
		if file.ends_with(".gd"):
			check(RegEx.create_from_string("(?m)^static var ").search(FileAccess.get_file_as_string("res://scripts/english/conversation/ai/"+file)) == null,"No static variables in ai/"+file)

func first_download():
	var save_error: Error = shell.ui.game.save()
	var gone: Dictionary = m.conversations("airport")[-1]
	m.progress.results[gone.id] = {"best":7,"total":9,"attempts":1,"last":7,"last_total":9,"level":gone.level,"environment":"airport","content":int(m.catalog.content_version)}
	check(save_error == OK and shell.ui.game.save() == OK,"Saved a result of a conversation the server leaves out")
	var saved := FileAccess.get_sha256(Saves.path_override)
	var files := packaged_files()
	var hotel := index_of(files,m.conversations("hotel")[0].id)
	files = with_line(files,hotel,"Good evening, this line comes from the school server.")
	files.remove_at(index_of(files,gone.id))
	serve(files)
	fake.content_failure = "hold"
	fake.content_hold = true
	shell.interact(room.boards.hotel)
	await frames()
	check(screen().page == "select","Board opens the selection")
	check(await wait_for(func(): return service.content_sync.state == "downloading"),"Selection: health with another folder starts the download")
	await frames()
	check("Stahuji obsah učitele ze školního serveru…" in labels(),"Selection says the content is downloading")
	check(not DirAccess.dir_exists_absolute(dir) and not service.available(),"Nothing written and no AI while downloading")
	check(await wait_for(func(): return content_requests() > 0),"Class token, then the download request")
	var asked: Dictionary = fake.requests.filter(func(item): return item.path == "/v1/content").back()
	check(asked.get("authorization","") == "Bearer fixture-token" and asked.get("method","") == "GET","Download with the class token")
	fake.content_hold = false
	check(await wait_for(func(): return service.content_sync.state == "updated"),"Download written and swapped")
	check(await wait_for(func(): return service.available()),"AI offered again: the game has the server's folder")
	await frames(4)
	fake.content_failure = ""
	check(folder_hash() == digest(files) and m.catalog.source_sha256 == digest(files),"Folder and catalogue have the server's fingerprint")
	check(str(Source.origin(dir).get("source","")) == "server" and str(m.content_report.origin.get("content_sha256","")) == digest(files),"Marker .zdroj.json: from the server, its fingerprint")
	check(m.content_report.source == "folder" and m.content_report.errors.is_empty(),"Folder read without errors")
	check(m.conversation(gone.id).is_empty() and "this line comes from the school server" in str(m.conversations("hotel")[0].turns[0].npc),"Catalogue: changed line, removed conversation")
	check(not DirAccess.dir_exists_absolute(base+"/obsah/.nove") and not DirAccess.dir_exists_absolute(base+"/obsah/.stare"),"No .nove or .stare left")
	var text := labels()
	check("Obsah aktualizován ze školního serveru" in text and "Rozhovory ze školního serveru" in text,"Selection: updated from the school server")
	check(is_instance_valid(screen().selection_controls.get("ai")) and screen().selection_controls.ai.visible,"Volný rozhovor s AI offered in the selection")
	check(is_same(shell.speech.missing_catalog,m.catalog) and room.prepare_voice() >= 1,"Runtime voice prepared for the new catalogue (line without a clip)")
	check(FileAccess.get_sha256(Saves.path_override) == saved and m.progress.results.has(gone.id),"Save unchanged, result of the removed conversation kept")
	var reads := content_requests()
	screen().draw()
	await frames(4)
	check(content_requests() == reads,"Same folder: no second download")
	press("content")
	await frames()
	text = labels()
	check(screen().page == "content" and "Ze školního serveru (staženo " in text and Presentation.CONTENT_SERVER in text,"Obsah učitele: the folder came from the school server")
	press("Zpět na výběr")
	await frames()

func running_conversation():
	var first: String = m.catalog.source_sha256
	var hotel_id: String = m.conversations("hotel")[0].id
	var files := with_line(packaged_files(),index_of(packaged_files(),hotel_id),"Good evening, the second version from the school server.")
	serve(files)
	check(shell.start_conversation(hotel_id,"learn",false),"Start a scripted conversation")
	check(await wait_for(func(): return m.active() and not room.transition_active),"Conversation running")
	var before: Dictionary = m.definition().duplicate(true)
	var line: String = m.npc_text()
	check(not await sync_now() and service.content_sync.state == "waiting","Downloaded during the conversation: waits")
	check(m.active() and m.definition() == before and m.npc_text() == line,"Running conversation keeps its turns")
	check(folder_hash() == first and m.catalog.source_sha256 == first,"Folder and catalogue unchanged while it runs")
	room.back_to_anteroom(true,true)
	check(await wait_for(func(): return service.content_sync.state == "updated" and folder_hash() == digest(files)),"After the conversation the next selection swaps the folder")
	check(await wait_for(func(): return service.available() and m.catalog.source_sha256 == digest(files)),"New catalogue and AI after the conversation")
	await frames(4)

func errors_keep_the_folder():
	var current: String = m.catalog.source_sha256
	var hotel := index_of(packaged_files(),m.conversations("hotel")[1].id)
	var files := with_line(packaged_files(),hotel,"Hello, a third version that never arrives.")
	serve(files)
	fake.content_files_sha256 = "a".repeat(64)
	check(not await sync_now() and service.content_sync.error == "content_hash","Wrong fingerprint refused")
	check(folder_hash() == current and m.catalog.source_sha256 == current and not service.available(),"Old folder stays, AI hidden")
	screen().refresh_ai_offer()
	await frames()
	check(Relay.explanation("content_hash") in labels(),"Selection explains the failed download")
	fake.content_files_sha256 = null
	service.content_sync.fail_write_after = 3
	check(not await sync_now() and service.content_sync.error == "content_write","Writing fails after 3 files")
	check(folder_hash() == current and not DirAccess.dir_exists_absolute(base+"/obsah/.nove"),"Old folder stays, partial .nove removed")
	service.content_sync.fail_write_after = -1
	fake.content_failure = "drop"
	check(not await sync_now() and service.content_sync.error == "offline" and folder_hash() == current,"Interrupted download: old folder stays")
	fake.content_failure = ""
	check(await sync_now() and folder_hash() == digest(files),"Next check downloads it")
	await frames(4)

func unreadable_file():
	# A file saved as ANSI on the server: sent as read (latin-1) with its error,
	# written back byte by byte; the game reports the same error as the server.
	var files := packaged_files()
	var index := index_of(files,m.conversations("restaurant")[0].id)
	# The teacher added a comment in ANSI (é = 0xE9): the server reads the bytes as latin-1.
	var bytes: PackedByteArray = str(files[index].text).to_utf8_buffer()
	bytes.append_array("# pozn".to_utf8_buffer()+PackedByteArray([0xE9,0x6D,0x6B,0x61,0x0A]))
	files[index].text = bytes.get_string_from_ascii()
	files[index].error = "soubor není v kódování UTF-8"
	check(files[index].text != packaged_files()[index].text,"Test file has bytes over 127")
	serve(files)
	check(await sync_now(),"Folder with an unreadable file downloaded")
	var path := dir.path_join(files[index].path)
	check(Source.read_text(path).has("error") and folder_hash() == digest(files),"Unreadable file written back with its error and fingerprint")
	check(m.content_report.errors.any(func(e): return str(files[index].path) in str(e) and "UTF-8" in str(e)) and m.conversations("restaurant")[0].id in m.content_report.replaced,
		"The game reports it and plays the built-in version, like the server")
	await frames(4)

func built_in_server():
	serve([])
	# The selection stays open; the student presses the board again later (the
	# client asks the server at most every 20 s), as on the PICO on 8. 12.
	if screen().page != "select":
		shell.interact(room.boards.hotel)
		await frames()
	await wait_for(func(): return not service.content_sync.busy() and not is_instance_valid(client.http))
	var reads := content_requests()
	client.checked_at = Time.get_ticks_msec()-21000
	shell.interact(room.boards.hotel)
	check(await wait_for(func(): return m.content_report.source == "builtin" and not DirAccess.dir_exists_absolute(dir)) and content_requests() == reads+1,
		"Board pressed again on the open selection: built-in server, the downloaded folder is removed")
	check(await wait_for(func(): return service.available()),"AI offered with the built-in content")
	var cable := with_line(packaged_files(),3,"Good morning, uploaded by cable.")
	write_cable_folder(cable)
	m.reload_catalog()
	check(m.content_report.origin.is_empty() and m.content_report.source == "folder","Folder uploaded by cable has no marker")
	check(not await sync_now() and service.content_sync.error == "content_cable","Server with built-in content: a cable folder stays")
	check(folder_hash() == digest(cable) and not service.available(),"Cable folder kept, AI hidden")
	screen().refresh_ai_offer()
	await frames()
	check(Relay.explanation("content_cable") in labels(),"Selection explains the cable folder")
	press("content")
	await frames()
	check("Ze složky nahrané kabelem: " in labels(),"Obsah učitele: uploaded by cable")
	press("Zpět na výběr")
	await frames()
	# Decision 2: the server's own folder takes priority over the cable folder.
	var files := with_line(packaged_files(),3,"Good morning, the server wins.")
	serve(files)
	check(await sync_now() and folder_hash() == digest(files) and str(Source.origin(dir).get("source","")) == "server","Server folder replaces the cable folder")
	await frames(4)

func windows_only_reports():
	var keep: String = m.content_dir_override
	m.content_dir_override = ProjectSettings.globalize_path(base+"/vedle-exe/obsah/04-konverzace")
	m.reload_catalog()
	serve(with_line(packaged_files(),2,"Hello from a server the Windows edition does not download."))
	var reads := content_requests()
	check(not service.can_download() and not await sync_now() and content_requests() == reads,"Folder next to the EXE (Windows): no download")
	check(not DirAccess.dir_exists_absolute(m.content_dir_override) and not service.available(),"Windows only reports the difference")
	var refused: Dictionary = await client.test_connection(url,"fixture",m.catalog,service.can_download())
	check(not refused.ok and refused.error == "content_folder","Teacher's test on Windows names the different folder")
	m.content_dir_override = keep
	m.reload_catalog()

func teacher_settings():
	var files := with_line(packaged_files(),4,"Good evening, saved by the teacher.")
	serve(files)
	client.settings.pin_hash = ""
	screen().page = "ai_teacher"
	screen().draw()
	await frames()
	var fields: Array = screen().buttons.filter(func(control): return control is LineEdit)
	check(fields.size() == 4,"Teacher form with a new PIN")
	if fields.size() != 4: return
	fields[0].text = PIN
	fields[1].text = url
	fields[2].text = "fixture"
	fields[3].text = "fixture-teacher"
	for control in screen().buttons:
		if control is CheckButton: control.button_pressed = true
	press("Ověřit spojení")
	check(await wait_for(func(): return not screen().teacher_busy and "Server i kód třídy odpovídají." in labels()),"Teacher test passes on PICO with another folder")
	check("Obsah učitele se po uložení stáhne ze školního serveru." in labels(),"Teacher test says the folder will be downloaded")
	press("Uložit")
	check(await wait_for(func(): return not screen().teacher_busy and "Uloženo." in labels()),"Teacher settings saved")
	check("Obsah aktualizován ze školního serveru" in labels() and folder_hash() == digest(files) and m.catalog.source_sha256 == digest(files),"Saving downloads the server's folder")
	check(service.available(),"AI available after saving")
