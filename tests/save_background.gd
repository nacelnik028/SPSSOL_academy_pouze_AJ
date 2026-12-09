extends SceneTree

# 2.3.0: automatic saves on PICO run on a worker thread (a synchronous save
# cost a ~100 ms frame on the headset at every room transition, teleport and
# menu). On PC async_writes is off; this test switches it on and checks that
# the background path keeps every guarantee of the synchronous save.
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
const Modes=preload("res://scripts/core/GameModeManager.gd")
var checks=0
var failures=0
var shell
var game
var save_file=""

func _init():
	var tag=str(OS.get_process_id())
	save_file="user://academy_test_background_"+tag+".json"
	Saves.path_override=save_file
	Display.path_override="user://academy_test_background_"+tag+".cfg"
	Comfort.path_override="user://academy_test_background_"+tag+"_vr.cfg"
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 6):
	for i in count: await process_frame

func settle() -> bool:
	for i in 600:
		if not Saves.background_busy(): return true
		await process_frame
	return false

func on_disk() -> Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string(Saves.save_path()))
	return data if data is Dictionary else {}

# A changing value inside the only save branch (conversation.content_version).
func mark(value: int):
	game.conversation.progress.content_version=value

func disk_mark() -> int:
	return int(on_disk().get("conversation",{}).get("content_version",-1))

func run():
	Display.new().save_settings()
	shell=load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.ui.ui_targets["menu:primary"].pressed.emit()
	await frames()
	game=shell.ui.game
	check(not Saves.async_writes,"Na PC je zápis na pozadí ve výchozím stavu vypnutý (Android ho zapíná)")
	game.save()
	Saves.async_writes=true

	# A: returns at once, result arrives later on the main thread.
	var emitted=[0]
	game.persistence_changed.connect(func(): emitted[0]+=1)
	mark(123)
	var start=Time.get_ticks_usec()
	game.save(false,true)
	var call_ms=(Time.get_ticks_usec()-start)/1000.0
	check(Saves.background_busy(),"Uložení na pozadí běží po návratu volání")
	check(await settle(),"Zápis na pozadí doběhne")
	check(disk_mark()==123,"Soubor obsahuje stav z okamžiku uložení")
	check(emitted[0]>=1 and not game.unsaved and game.last_save_error==OK,"Výsledek se předá hře (uloženo, signál)")
	check(Saves.verified_sha256==FileAccess.get_sha256(Saves.save_path()),"Ověřený otisk odpovídá souboru na disku")
	check(FileAccess.file_exists(Saves.save_path()+".last-good.bak"),"Záloha posledního platného stavu zůstává")
	check(not FileAccess.file_exists(Saves.save_path()+".tmp"),"Nezůstal dočasný soubor")
	print("SAVE_BACKGROUND: main-thread call %.2f ms" % call_ms)

	# B: several requests while writing -> the newest state wins, all callbacks run.
	var done=[0]
	for value in [201,202,203,204,205]:
		mark(value)
		Saves.save_game_background(game_payload(),func(_error): done[0]+=1)
	check(await settle(),"Fronta zápisů doběhne")
	check(disk_mark()==205,"Na disku je nejnovější stav (205)")
	check(done[0]==5,"Každé volání dostalo výsledek (%d/5)" % done[0])

	# C: a synchronous save right after a background one wins and waits for it.
	mark(300)
	game.save(false,true)
	mark(301)
	check(game.save()==OK,"Synchronní uložení po zápisu na pozadí uspěje")
	check(not Saves.background_busy(),"Synchronní uložení počkalo na zápis na pozadí")
	check(disk_mark()==301,"Synchronní uložení je poslední (301)")

	# D: load and export wait for a pending write.
	mark(444)
	game.save(false,true)
	check(int(Saves.load_game().get("conversation",{}).get("content_version",-1))==444,"Načtení počká na zápis na pozadí")

	# E: app pause / window close flush the queue before the app may stop.
	mark(555)
	game.save(false,true)
	shell._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not Saves.background_busy() and disk_mark()==555,"Uspání aplikace dopíše uložení na disk")
	mark(556)
	game.save(false,true)
	shell._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(not Saves.background_busy() and disk_mark()==556,"Zavření okna dopíše uložení na disk")

	# F: invalid data is refused on the worker too; the file stays.
	var good_sha=FileAccess.get_sha256(Saves.save_path())
	mark(-5)
	game.save(false,true)
	await settle()
	check(game.unsaved and game.last_save_error==ERR_INVALID_DATA,"Neplatná data na pozadí odmítnuta: "+error_string(game.last_save_error))
	check(FileAccess.get_sha256(Saves.save_path())==good_sha,"Platný soubor zůstal beze změny")
	check(game.save_message!="","Hra hlásí důvod: "+game.save_message.left(60))
	mark(600)
	check(game.save()==OK and not game.unsaved,"Po opravě dat se uloží znovu")

	# G: a damaged file on disk is protected from a background overwrite.
	var bytes=FileAccess.get_file_as_bytes(Saves.save_path())
	var broken=FileAccess.open(Saves.save_path(),FileAccess.WRITE); broken.store_string("{ poškozeno"); broken.close()
	Saves.verified_sha256=""
	mark(700)
	game.save(false,true)
	await settle()
	check(game.last_save_error==ERR_FILE_CORRUPT,"Poškozený soubor se na pozadí nepřepíše: "+error_string(game.last_save_error))
	check(FileAccess.get_file_as_string(Saves.save_path())=="{ poškozeno","Poškozený soubor zůstal pro obnovu")
	var restore=FileAccess.open(Saves.save_path(),FileAccess.WRITE); restore.store_buffer(bytes); restore.close()
	Saves.verified_sha256=""
	check(game.save()==OK,"Po obnově souboru se uloží")

	# H: unwritable folder -> error reported, nothing lost in memory.
	Saves.path_override="user://academy_no_such_folder_%d/save.json" % OS.get_process_id()
	mark(800)
	game.save(false,true)
	await settle()
	check(game.unsaved and game.last_save_error!=OK,"Chyba zápisu na pozadí se nahlásí: "+error_string(game.last_save_error))
	Saves.path_override=save_file
	check(game.save()==OK and disk_mark()==800,"Stav z paměti se uloží po nápravě")

	# I: entering room 04 from the main menu saves in the background.
	game.save()
	var sha_before=FileAccess.get_sha256(Saves.save_path())
	mark(900)
	game.game_mode.switch_to(Modes.Mode.MAIN)
	game.reconcile_room()
	var transition_started=Saves.background_busy() or FileAccess.get_sha256(Saves.save_path())!=sha_before
	check(transition_started,"Vstup do učebny 04 spustil uložení na pozadí")
	check(await settle(),"Uložení po vstupu doběhne")
	check(game.game_mode.is_english() and disk_mark()==900,"Hráč je v učebně 04 a stav je uložený")
	check(not game.unsaved and game.last_save_error==OK,"Vstup uložen bez chyby")
	check(FileAccess.get_sha256(Saves.save_path())==Saves.verified_sha256,"Soubor po vstupu je ověřený")

	# J: frame cost of a background save vs the synchronous one (informative).
	var sync_ms=[]; var async_ms=[]
	for i in 5:
		var t=Time.get_ticks_usec(); game.save(); sync_ms.append((Time.get_ticks_usec()-t)/1000.0)
		await frames(2)
		t=Time.get_ticks_usec(); game.save(false,true); async_ms.append((Time.get_ticks_usec()-t)/1000.0)
		await settle()
	sync_ms.sort(); async_ms.sort()
	print("SAVE_BACKGROUND: synchronous save median %.2f ms, background call median %.2f ms" % [sync_ms[2],async_ms[2]])
	check(async_ms[2]<sync_ms[2],"Volání na pozadí blokuje hlavní vlákno kratší dobu než synchronní uložení")

	Saves.async_writes=false
	print("SAVE_BACKGROUND: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func game_payload() -> Dictionary:
	return {"edition":"anglictina","conversation":game.conversation.progress,"saved_at":Time.get_unix_time_from_system()}
