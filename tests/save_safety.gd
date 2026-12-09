extends SceneTree

# Save of SPŠSOL Academy – Angličtina ({"schema":2,"edition":"anglictina",
# "conversation":{...}}): a failed write keeps the last valid file and the
# result in memory and a retry stores it; an invalid save is protected from
# automatic overwriting and archived byte for byte on explicit recovery; a
# schema 1 save gets its exact backup; a save of the full game loads its
# conversation branch. Isolated save and configs (named by process id, stale
# files of an earlier run with the same id are removed first).
const Game=preload("res://scripts/core/GameManager.gd")
const Saves=preload("res://scripts/progression/SaveManager.gd")
var checks=0
var failures=0
var save_name=""

func check(ok, message):
	checks+=1
	if not ok: failures+=1; push_error(message)

func write_raw(text: String):
	var file=FileAccess.open(Saves.save_path(),FileAccess.WRITE)
	file.store_string(text)
	file.close()

func remove_stale():
	var directory=DirAccess.open("user://")
	for filename in directory.get_files():
		if filename.begins_with(save_name): directory.remove(filename)
	if directory.dir_exists(save_name+".tmp"): directory.remove(save_name+".tmp")

# Plays one scripted conversation to the end with the correct answers.
func play(game, id: String) -> bool:
	var talk=game.conversation
	if not talk.start(id,"learn"): return false
	for step in 200:
		if not talk.active() or talk.session.get("completed",false): break
		if talk.session.phase=="question": talk.act(talk.correct_option().id,talk.revision)
		elif talk.can_continue(): talk.continue_turn(talk.revision)
	return talk.session.get("completed",false)

func invalid_fixture(data):
	var raw=JSON.stringify(data)
	write_raw(raw)
	var game=Game.new()
	check(game.conversation.progress.results.is_empty() and game.load_warning!="","Vadný save nezpůsobí chybu při startu a má upozornění: "+raw.left(70))
	game.conversation.progress.intro_seen=true
	check(game.save()!=OK and game.unsaved,"Vadný save je chráněný před automatickým přepsáním: "+raw.left(70))
	check(FileAccess.get_file_as_string(Saves.save_path())==raw,"Vadný soubor zůstal beze změny")

func _init():
	var tag=str(OS.get_process_id())
	save_name="academy_test_save_safety_"+tag+".json"
	preload("res://scripts/xr/VRSettings.gd").path_override="user://academy_test_save_safety_"+tag+"_vr.cfg"
	preload("res://scripts/core/DisplaySettings.gd").path_override="user://academy_test_save_safety_"+tag+".cfg"
	Saves.path_override="user://"+save_name
	remove_stale()
	var game=Game.new()
	check(game.conversation.progress.results.is_empty() and game.load_warning=="","Bez souboru začíná prázdný postup bez upozornění")
	check(game.enter_english() and game.save()==OK,"Čistý izolovaný save")
	var first: String=game.conversation.catalog.conversations[0].id
	var second: String=game.conversation.catalog.conversations[1].id
	check(play(game,first) and game.conversation.session.saved,"Dokončený rozhovor se uloží")
	var original=FileAccess.get_file_as_string(Saves.save_path())
	var stored=JSON.parse_string(original)
	check(stored.edition=="anglictina" and stored.conversation.results.has(first) and not stored.conversation.has("session"),"Save nese jen větev konverzace bez rozehraného rozhovoru")
	# A directory at the temporary filename forces a real filesystem error.
	var temp=ProjectSettings.globalize_path(Saves.save_path()+".tmp")
	check(DirAccess.make_dir_absolute(temp)==OK,"Připravená chyba zápisu v izolované cestě")
	check(play(game,second),"Druhý rozhovor doběhne i při chybě zápisu")
	check(not game.conversation.session.saved and game.conversation.session.save_error!="","Shrnutí rozhovoru hlásí neuložený výsledek")
	check(game.unsaved and game.save_message!="" and game.conversation.progress.results.has(second),"Neuložený výsledek zůstal v paměti")
	check(FileAccess.get_file_as_string(Saves.save_path())==original,"Při chybě zůstal poslední platný soubor")
	check(not game.conversation.retry_save() and game.unsaved,"Opakované selhání je viditelné")
	check(DirAccess.remove_absolute(temp)==OK,"Odstraněna pouze testovací překážka zápisu")
	check(game.conversation.retry_save() and not game.unsaved and game.save_message=="","Zkusit uložit znovu výsledek zapíše")
	var loaded=Game.new()
	check(loaded.conversation.progress.results.has(first) and loaded.conversation.progress.results.has(second),"Opakovaný zápis uchoval oba výsledky")
	check(FileAccess.file_exists(Saves.save_path()+".last-good.bak"),"Předchozí platný postup má zálohu pro selhání nahrazení")
	var result={"best":3,"total":4,"attempts":1,"last":3}
	for fixture in [
		{"schema":"2"},
		{"schema":3},
		{"schema":2,"conversation":[]},
		{"schema":2,"edition":7},
		{"schema":2,"saved_at":-1},
		{"schema":2,"conversation":{"format":1,"session":{"id":first}}},
		{"schema":2,"conversation":{"format":2}},
		{"schema":2,"conversation":{"format":1,"results":{"nonsense":result}}},
		{"schema":2,"conversation":{"format":1,"results":{first:{"best":5,"total":4,"attempts":1}}}},
		{"schema":2,"conversation":{"format":1,"results":{first:{"best":1,"total":4,"attempts":0}}}},
		{"schema":2,"conversation":{"format":1,"settings":{"autoplay":"ano"}}},
		{"schema":2,"conversation":{"format":1,"settings":{"microphone":true}}},
		{"schema":2,"conversation":{"format":1,"attempts":[{"id":first,"mode":"exam","variant":0,"score":1,"total":2,"translation":1}]}},
		{"schema":2,"conversation":{"format":1,"attempts":[{"id":first,"mode":"other","variant":0,"score":1,"total":2}]}},
		# AI attempts carry only score, goals and topics: never a transcript or audio.
		{"schema":2,"conversation":{"format":1,"ai_attempts":[{"id":first,"score":1,"total":2,"outcome":"splněno","goals":[],"topics":[],"content":1,"time":0,"transcript":"hello"}]}},
		{"schema":2,"conversation":{"format":1,"ai_attempts":[{"id":first,"score":1,"total":2,"outcome":"skvělé","goals":[],"topics":[],"content":1,"time":0}]}},
	]: invalid_fixture(fixture)
	write_raw("invalid JSON")
	check(Saves.load_game().is_empty() and Saves.last_message!="","Neplatný JSON hlášen")
	var invalid_raw=FileAccess.get_file_as_string(Saves.save_path())
	game=Game.new()
	check(game.save()!=OK and FileAccess.get_file_as_string(Saves.save_path())==invalid_raw,"Neplatný JSON se automaticky nepřepíše")
	check(game.save(true)==OK,"Výslovná obnova po vytvoření zálohy")
	var found_backup=false
	var directory=DirAccess.open("user://")
	for filename in directory.get_files():
		if filename.begins_with(save_name+".invalid-") and FileAccess.get_file_as_string("user://"+filename)==invalid_raw: found_backup=true
	check(found_backup,"Záloha obsahuje přesné původní poškozené bajty")
	check(not game.unsaved and game.load_warning=="","Upozornění mizí až po úspěšném zápisu")
	# Schema 1 (the oldest saves of the full game) keeps its exact bytes.
	write_raw(JSON.stringify({"schema":1,"progress":{"xp":987,"scores":{"1":91},"last_mission":4}}))
	var legacy_raw=FileAccess.get_file_as_string(Saves.save_path())
	var backup=ProjectSettings.globalize_path(Saves.save_path()+".v1.bak")
	game=Game.new()
	check(game.load_warning=="" and game.conversation.progress.results.is_empty(),"Schema 1 se načte bez upozornění")
	check(game.save()==OK and FileAccess.get_file_as_string(backup)==legacy_raw,"Migrace vytvořila přesnou zálohu schema 1")
	# A save of the full game: its conversation branch is loaded, the other branches are ignored.
	var full={"schema":2,"progress":{"xp":120},"session":{"id":3,"kind":"campaign"},"programming":{"attempts":[]},
		"conversation":{"format":1,"content_version":1,"results":{first:result},"attempts":[],"settings":{"autoplay":false},"intro_seen":true}}
	write_raw(JSON.stringify(full))
	game=Game.new()
	check(game.load_warning=="" and game.conversation.progress.results.has(first) and game.conversation.progress.intro_seen and not game.conversation.setting("autoplay"),"Save plné hry předá výsledky a nastavení konverzace")
	check(game.save()==OK,"Postup z plné hry lze uložit")
	stored=JSON.parse_string(FileAccess.get_file_as_string(Saves.save_path()))
	check(stored.conversation.results.has(first) and not stored.has("progress") and not stored.has("session"),"Edice ukládá jen svou větev")
	# Every conversation of the catalogue stays saveable after it is finished.
	game=Game.new()
	game.enter_english()
	var played=0
	for item in game.conversation.catalog.conversations:
		if play(game,item.id) and game.conversation.session.saved: played+=1
	check(played==game.conversation.catalog.conversations.size(),"Každý rozhovor katalogu se uloží (%d/%d)" % [played,game.conversation.catalog.conversations.size()])
	check(Saves.rules().valid(Saves.load_game()),"Výsledný soubor projde kontrolou")
	remove_stale()
	print("SAVE SAFETY: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
