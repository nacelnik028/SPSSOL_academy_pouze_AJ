extends SceneTree

# Runtime voice of lines without a clip (PROMPT_UCEBNA_04_OBSAH.md, etapa 5):
# the built-in content has a clip for every line and loads no model; a line the
# teacher changed stays text in the standard edition; the AI edition (a fake
# AcademySpeech here, no models) loads only the voice in the background (empty
# Whisper model, flag 2), speaks the line sentence by sentence (slowly at 0.67,
# male characters lowered to 0.86), moves the mouth with each sentence, keeps
# clips for unchanged lines, stops with the conversation and writes nothing.

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Settings=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
const Speech=preload("res://scripts/english/conversation/ConversationSpeech.gd")
const Presentation=preload("res://scripts/english/conversation/ConversationPresentation.gd")
const VOICE_SCRIPT="res://scripts/english/conversation/ai/ConversationVoice.gd"
const FOLDER="res://obsah/04-konverzace"
const EMMA_ID="CONV-HOTEL-B1P-01"
const OLIVER_ID="CONV-HOTEL-B2P-02"
const EMMA_LINE="Good evening. A late arrival, Mr. Novák, costs £12.50 tonight. How can I help you?"
const EMMA_SENTENCES=["Good evening.","A late arrival, Mr. Novák, costs £12.50 tonight.","How can I help you?"]
const OLIVER_LINE="Good morning. I'm Oliver, the duty manager. Is there a question about your bill?"

class FakeVoice:
	var generation := 0
	var initialized: Array = []
	var generated := 0
	func cancel() -> int:
		generation += 1
		return generation
	func initialize(model: PackedByteArray, file: String, lexicon: String, tokens: String) -> int:
		initialized.append([model.size(),file,lexicon,tokens])
		OS.delay_msec(30)
		return 2
	func generate(_text: String, _speed: float, job: int) -> Dictionary:
		OS.delay_msec(10)
		if job != generation: return {}
		generated += 1
		var pcm := PackedByteArray()
		pcm.resize(3200)
		for i in 1600: pcm.encode_s16(i*2,roundi(800.0*sin(TAU*220.0*i/16000.0)))
		return {"pcm":pcm,"rate":16000,"seconds":0.1}

var shell
var room
var m
var speech
var tag := ""
var dir := ""
var checks := 0
var failures := 0

func _init():
	tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_runtime_voice_"+tag+".json"
	Settings.path_override="user://academy_test_runtime_voice_"+tag+".cfg"
	Comfort.path_override="user://academy_test_runtime_voice_"+tag+"_vr.cfg"
	dir=OS.get_user_data_dir().path_join("academy_test_runtime_voice_"+tag+"_obsah")
	# Windows reuses process numbers: never take over files of an older run.
	for path in [Saves.path_override,Settings.path_override,Comfort.path_override]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	remove_tree(dir)
	Saves.save_game({},true)
	var settings=Settings.new(); settings.quality="Úsporná"; settings.vsync=false; settings.introduction_seen=true; settings.save_settings()
	Comfort.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count := 3):
	for i in count: await process_frame

func until(condition: Callable, limit_ms := 3000) -> bool:
	var deadline := Time.get_ticks_msec()+limit_ms
	while not condition.call() and Time.get_ticks_msec()<deadline: await process_frame
	return condition.call()

func remove_tree(path: String):
	var folder := DirAccess.open(path)
	if folder == null: return
	for sub in folder.get_directories(): remove_tree(path.path_join(sub))
	for file in folder.get_files(): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)

func copy_tree(from: String, to: String):
	DirAccess.make_dir_recursive_absolute(to)
	var folder := DirAccess.open(from)
	for sub in folder.get_directories(): copy_tree(from.path_join(sub),to.path_join(sub))
	for file in folder.get_files():
		var out := FileAccess.open(to.path_join(file),FileAccess.WRITE)
		out.store_buffer(FileAccess.get_file_as_bytes(from.path_join(file)))
		out.close()

# The first „replika:“ (turn T1) of the conversation file gets a new text.
func change_first_line(file: String, text: String) -> bool:
	var path := dir.path_join("hotel").path_join(file)
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		if lines[i].begins_with("replika:"):
			lines[i] = "replika: "+text
			var out := FileAccess.open(path,FileAccess.WRITE)
			out.store_string("\n".join(lines))
			out.close()
			return true
	return false

func use_folder(on: bool):
	m.content_dir_override = dir if on else ""
	check(m.reload_catalog(),"Načíst obsah znovu")
	room.content_reloaded()

func user_entries() -> Array:
	var found := []
	var folder := DirAccess.open("user://")
	for name in Array(folder.get_files())+Array(folder.get_directories()):
		if not tag in name: found.append(name)
	found.sort()
	return found

func content_page_text() -> String:
	shell.open_conversation("select","hotel"); await frames()
	var screen = shell.conversation_screen
	screen.page = "content"; screen.draw(); await frames()
	var text := "\n".join(screen.find_children("*","Label",true,false).map(func(l): return l.text))
	shell.return_to_world(); await frames()
	return text

func begin(id: String) -> bool:
	m.progress.intro_seen = true
	m.progress.settings.autoplay = true
	var started: bool = room.begin(id,"learn",false,true)
	await frames()
	return started

func run():
	root.size=Vector2i(1280,720)
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(10)
	room=shell.world.conversation_room
	m=shell.ui.game.conversation
	speech=shell.speech
	shell.enter_world("Konverzace v angličtině"); await frames()
	var Voice = load(VOICE_SCRIPT)
	check(not Voice.enabled(),"Testovací běh není AI edice (bez academy_ai a --ai-dev)")
	# --- Sentences for the voice --------------------------------------------
	check(Array(Voice.sentences(EMMA_LINE))==EMMA_SENTENCES,"Věty: tečka v ceně ani po Mr. nedělí (%s)" % [Voice.sentences(EMMA_LINE)])
	var long := "Well, "+", ".join(range(60).map(func(i): return "item %d" % i))+"."
	var parts: PackedStringArray = Voice.sentences(long)
	check(parts.size()>=2 and Array(parts).all(func(p): return p.length()<=Voice.MAX_SENTENCE) and " ".join(parts).replace(" ","")==long.replace(" ",""),
		"Dlouhá věta se rozdělí na čárkách pod limit 300 znaků")
	# --- Built-in content: a clip for every line, no model -------------------
	check(room.prepare_voice()==0 and speech.runtime==null,"Vestavěný obsah má klip u každé repliky, hlas za běhu se nenačítá")
	# --- Teacher folder with two changed first lines --------------------------
	copy_tree(FOLDER,dir)
	check(change_first_line("01-pozdni-prijezd-s-firemni-rezervaci.txt",EMMA_LINE) and change_first_line("05-reklamace-uctu-a-vyjednani-nahrady.txt",OLIVER_LINE),"Upravené první repliky")
	use_folder(true)
	check(m.content_report.errors.is_empty() and m.conversation(EMMA_ID).turns[0].npc==EMMA_LINE,"Složka učitele s upravenou replikou")
	check(room.prepare_voice()==2 and speech.missing.has(Speech.key("jenny",EMMA_LINE)) and speech.missing.has(Speech.key("jenny_low",OLIVER_LINE)),
		"Dvě repliky bez klipu (Emma jenny, Oliver jenny_low): %s" % [speech.missing.keys()])
	check(speech.runtime==null,"Běžná edice hlas za běhu nevytvoří")
	var page := await content_page_text()
	check("Repliky bez nahraného hlasu: 2" in page and Presentation.VOICE_SILENT in page,"Obsah učitele: dvě repliky jen jako text")
	check(await begin(EMMA_ID),"Rozhovor s upravenou replikou")
	check(m.npc_text()==EMMA_LINE and not speech.playing and speech.line_id=="" and room.npc_for("emma").speaking>0.0,
		"Běžná edice: replika bez klipu je text s pohybem úst")
	room.cancel(); await frames()
	# --- AI edition (fake native voice): nothing before a line is missing -----
	use_folder(false)
	var fake := FakeVoice.new()
	var voice = speech.runtime_voice(true)
	voice.test_backend = fake
	check(room.prepare_voice()==0 and voice.backend==null and voice.warm_flags==-1,"AI edice: bez replik bez klipu se hlas nenačte")
	var before := user_entries()
	use_folder(true)
	check(await until(func(): return voice.warm_flags>=0),"Hlas se načte na pozadí po Načíst obsah znovu")
	check(fake.initialized.size()==1 and fake.initialized[0][0]==0 and voice.warm_flags==2,"Jen hlas: prázdný model Whisperu, příznak 2 (%s)" % [fake.initialized])
	page = await content_page_text()
	check("Repliky bez nahraného hlasu: 2" in page and Presentation.VOICE_RUNTIME in page,"Obsah učitele: repliky se namluví za běhu")
	# --- Emma: three sentences, normal speed, mouth with each sentence --------
	voice.requested.clear()
	check(await begin(EMMA_ID),"Rozhovor s upravenou replikou v AI edici")
	check(speech.line_id==Speech.RUNTIME,"Replika bez klipu jde do hlasu za běhu")
	check(await until(func(): return speech.playing),"Hlas za běhu hraje první větu")
	var bus_index := AudioServer.get_bus_index(Speech.RUNTIME_BUS)
	check(speech.bus==Speech.RUNTIME_BUS and bus_index>=0 and not AudioServer.is_bus_effect_enabled(bus_index,0) and AudioServer.get_bus_send(bus_index)=="Speech",
		"Emma bez snížení, zvuk jde přes sběrnici Speech (hlasitost a ztlumení)")
	check(room.npc_for("emma").speaking>0.0,"Postava hýbe ústy s první větou")
	check(voice.requested.map(func(r): return r[0])==EMMA_SENTENCES and voice.requested.all(func(r): return is_equal_approx(r[1],1.0) and not r[2]),
		"Tři věty normální rychlostí: %s" % [voice.requested])
	check(await until(func(): return fake.generated>=3 and not speech.runtime_pending() and not speech.playing),"Všechny tři věty dohrané")
	# --- Slow, then stopping in the middle ------------------------------------
	voice.requested.clear()
	room.interact("slow"); await frames(1)
	check(voice.requested.size()==3 and voice.requested.all(func(r): return is_equal_approx(r[1],Voice.SLOW_SPEED)),"Pomaleji: rychlost 0,67")
	var played_before: int = fake.generated
	speech.stop_speech()
	check(not speech.playing and not speech.runtime_pending() and speech.line_id=="","Zastavení zruší hlas za běhu")
	await frames(20)
	check(not speech.playing and voice.ready_audio.is_empty() and fake.generated<=played_before+1,"Po zastavení žádná další věta nezazní")
	# --- Unchanged line keeps its clip ----------------------------------------
	var clip_text := ""
	for turn in m.definition().turns:
		if turn.id.ends_with("-T2"): clip_text = m.fill(turn.npc)
	var clip: Dictionary = speech.lines.get(Speech.key("jenny",clip_text),{})
	var length: float = speech.say("jenny",clip_text)
	check(not clip.is_empty() and length>0.0 and speech.line_id==clip.id and speech.bus=="Speech" and not speech.runtime_pending(),"Nezměněná replika hraje předem namluvený klip")
	room.cancel(); await frames()
	check(not speech.playing and not speech.runtime_pending(),"Konec rozhovoru zastaví hlas")
	# --- Oliver: lowered like the jenny_low clips -------------------------------
	voice.requested.clear()
	check(await begin(OLIVER_ID),"Rozhovor s Oliverem")
	check(await until(func(): return speech.playing),"Oliver mluví hlasem za běhu")
	check(AudioServer.is_bus_effect_enabled(bus_index,0) and is_equal_approx(speech.pitch.pitch_scale,Speech.LOW_PITCH) and voice.requested.all(func(r): return r[2]),
		"Mužská postava snížená na 0,86")
	check(room.npc_for("oliver").speaking>0.0,"Oliver hýbe ústy")
	# Going to the main menu stops the voice (the conversation waits).
	shell.save_and_menu(); await frames(4)
	check(not speech.playing and not speech.runtime_pending(),"Hlavní menu zastaví hlas za běhu")
	check(user_entries()==before,"Hlas za běhu nic nezapisuje do user:// (%s)" % [user_entries().filter(func(e): return not e in before)])
	# --- Back to the built-in content -----------------------------------------
	room.cancel()
	shell.enter_world("Konverzace v angličtině"); await frames()
	use_folder(false)
	check(room.prepare_voice()==0 and m.conversation(EMMA_ID).turns[0].npc!=EMMA_LINE,"Vestavěný obsah zpět bez replik bez klipu")
	remove_tree(dir)
	shell.queue_free(); await frames()
	print("CONVERSATION RUNTIME VOICE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
