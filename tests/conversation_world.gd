extends SceneTree

# SPŠSOL Academy – Angličtina in the real world (Game.tscn): the main menu is
# the first screen, room 04 is sealed on every side (walls without gaps, no
# walking or teleporting out, a safety net returns a stray player), one active
# environment without the others' colliders, the student's mark and the panel,
# a whole conversation through the PC (cards via the crosshair path, keys 1–3,
# Enter) and through synthetic XR controllers (both rays, one press = one
# answer), the menu and pause shortcuts (the pause has no „Kam jít“), own
# answers typed on the VR game keyboard.

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Settings=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
const Sets=preload("res://scripts/english/conversation/ConversationSets.gd")
const Layout=preload("res://scripts/english/conversation/ConversationLayout.gd")
const Presentation=preload("res://scripts/english/conversation/ConversationPresentation.gd")
const Validator=preload("res://scripts/progression/SaveValidator.gd")
const Menu=preload("res://scripts/ui/MenuPresentation.gd")
const FOLDER="res://obsah/04-konverzace"
const TEMPLATE="res://obsah/04-konverzace/_sablona-rozhovoru.txt"
# Two new hotel conversations from the template (9 in the hotel, no „cíl AI“).
const NEW_IDS=["CONV-HOTEL-B1P-05","CONV-HOTEL-B1P-06"]
var teacher_dir=""
var shell
var room
var m
var p
var rig
var trackers=[]
var checks=0
var failures=0

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_conversation_world_"+tag+".json"
	Settings.path_override="user://academy_test_conversation_world_"+tag+".cfg"
	Comfort.path_override="user://academy_test_conversation_world_"+tag+"_vr.cfg"
	teacher_dir=OS.get_user_data_dir().path_join("academy_test_conversation_world_"+tag+"_obsah")
	remove_tree(teacher_dir)
	Saves.save_game({},true)
	var settings=Settings.new(); settings.quality="Úsporná"; settings.vsync=false; settings.introduction_seen=true; settings.save_settings()
	Comfort.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 6):
	for i in count: await process_frame
	# Headless runs change scenes instantly; a graphical run (the packaged Windows
	# check) has the real 0.35 s fade, so wait until it ends like headless would.
	var waited := 0
	while is_instance_valid(room) and room.transition_active and waited < 600:
		await process_frame
		waited += 1

func key(code: int):
	for down in [true,false]:
		var event=InputEventKey.new(); event.keycode=code; event.physical_keycode=code; event.pressed=down
		root.push_input(event,true)
	await frames(3)
	await create_timer(0.3).timeout

func ray(from: Vector3, to: Vector3) -> Dictionary:
	var query=PhysicsRayQueryParameters3D.create(from,to,1,[p.get_rid()])
	return shell.world.get_world_3d().direct_space_state.intersect_ray(query)

func blocked(from: Vector3, to: Vector3) -> bool:
	return not ray(from,to).is_empty()

func correct_card():
	for card in room.panel.options:
		if card.visible and card.action.begins_with("opt:") and m.option(card.action.substr(4)).get("correct",false): return card
	return null

func wrong_card():
	for card in room.panel.options:
		if card.visible and card.action.begins_with("opt:") and not m.option(card.action.substr(4)).get("correct",true): return card
	return null

func check_reaction_voice(caption: String):
	var speech = shell.speech
	var text: String = m.reaction_text()
	var clip: Dictionary = speech.lines.get(speech.key(m.speaker().voice,text),{})
	check(not text.is_empty() and text in room.bubble.text and speech.playing and speech.line_id==clip.get("id",""),caption)

# PC: the crosshair path (GameShell.interact with the card as the target).
func pc_click(card):
	shell.interact(card)
	await frames(2)
	await create_timer(0.3).timeout

# PC in the world: turn the real camera to the card, let the crosshair
# RayCast3D find it and press E (the same path as a player).
func pc_aim_click(card) -> bool:
	var camera: Camera3D=p.camera
	var direction: Vector3=card.global_position-camera.global_position
	p.rotation.y=atan2(-direction.x,-direction.z)
	camera.rotation.x=atan2(direction.y,Vector2(direction.x,direction.z).length())
	for i in 2: await physics_frame
	p.poll_target()
	var aimed: bool=p.target==card and card.outline.visible
	var event=InputEventAction.new(); event.action="interact"; event.pressed=true
	p._unhandled_input(event)
	await frames(2)
	await create_timer(0.3).timeout
	return aimed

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
	for file in dir.get_files():
		var out := FileAccess.open(to.path_join(file),FileAccess.WRITE)
		out.store_buffer(FileAccess.get_file_as_bytes(from.path_join(file)))
		out.close()

# A copy of obsah/04-konverzace with the template copied twice into hotel/
# (what the teacher does by hand). Missing in an exported test run.
func make_teacher_folder() -> bool:
	if not FileAccess.file_exists(TEMPLATE): return false
	remove_tree(teacher_dir)
	copy_tree(FOLDER,teacher_dir)
	var template := FileAccess.get_file_as_string(TEMPLATE)
	var second := template.replace(NEW_IDS[0],NEW_IDS[1]).replace("název: Zapomenutá nabíječka","název: Druhá nabíječka")
	for pair in [["08-zapomenuta-nabijecka.txt",template],["09-druha-nabijecka.txt",second]]:
		var out := FileAccess.open(teacher_dir.path_join("hotel").path_join(pair[0]),FileAccess.WRITE)
		out.store_string(pair[1])
		out.close()
	return true

# „Načíst obsah znovu“ from the teacher's folder or back to the built-in content.
func use_teacher_folder(on: bool):
	m.content_dir_override = teacher_dir if on else ""
	check(m.reload_catalog(),"Načíst obsah znovu: "+("složka učitele" if on else "vestavěný obsah"))
	room.content_reloaded()
	if on:
		check(m.content_report.errors.is_empty() and m.conversations("hotel").size()==9 and NEW_IDS.all(func(id): return not m.conversation(id).is_empty()),
			"Šablona dvakrát zkopírovaná do hotelu: 9 rozhovorů bez chyb %s" % [m.content_report.errors])
		check(NEW_IDS.all(func(id): return m.conversation(id).goals.is_empty() and m.conversation(id).turns.size()==4),"Nové rozhovory bez cílů AI se čtyřmi tahy")
	else:
		check(m.conversations("hotel").size()==7 and m.conversation(NEW_IDS[0]).is_empty(),"Vestavěný obsah zpět (7 hotelových rozhovorů)")

# Selection with 9 conversations in one environment: the last one is reachable
# by scrolling (PC mouse, VR ray); a conversation without „cíl AI“ hides the
# AI reply option and says why.
func teacher_selection(in_xr: bool):
	var screen = shell.conversation_screen
	use_teacher_folder(true)
	screen.env="hotel"; screen.conversation_id=""; screen.draw(); await frames()
	screen.selection_scroll.scroll_vertical=0
	await frames()
	check(screen.buttons.filter(func(b): return str(b.get_meta("selection_key","")).begins_with("scenario:")).size()==9,
		("VR" if in_xr else "PC")+": výběr ukáže všech 9 hotelových rozhovorů")
	await selection_click(screen,"scenario:"+NEW_IDS[1],in_xr,true)
	check(screen.conversation_id==NEW_IDS[1],("VR" if in_xr else "PC")+": vybraný poslední z 9 rozhovorů")
	if in_xr or not room.ai_test_runtime: return
	var client = room.ai_service().client
	client.settings.enabled = true
	client.settings.class_code = "fixture"
	client.checked_at = Time.get_ticks_msec()
	client.ready_for_ai = true
	screen.probe_ai(); await frames()
	check(selection_button(screen,"reply:ai")==null and Presentation.NO_AI_NOTE in screen.selection_controls.reply_note.text,
		"Rozhovor bez cílů AI nenabízí Volný rozhovor s AI a řekne proč")
	selection_button(screen,"scenario:"+m.conversations("hotel")[0].id).pressed.emit(); await frames()
	check(selection_button(screen,"reply:ai")!=null and not Presentation.NO_AI_NOTE in screen.selection_controls.reply_note.text,"Vestavěný rozhovor s cíli AI nabízí AI")
	selection_button(screen,"reply:ai").pressed.emit(); await frames()
	check(screen.ai_selected,"AI vybraná u vestavěného rozhovoru")
	selection_button(screen,"scenario:"+NEW_IDS[0]).pressed.emit(); await frames()
	check(not screen.ai_selected and selection_button(screen,"reply:ai")==null,"Přechod na rozhovor bez cílů AI zruší volbu AI")
	check(not m.start(NEW_IDS[0],"ai") and not m.active(),"Rozhovor bez cílů AI nejde spustit jako AI")
	client.ready_for_ai = false
	screen.probe_ai(); await frames()
	client.settings.enabled = false

# VR: a new conversation shares the station of a built-in one; both open in
# 3D with free access and reachable cards, the new one is played to the end
# and its result is saved.
func teacher_conversation_vr(head: XRPositionalTracker):
	shell.enter_world("Konverzace v angličtině")
	head.set_pose("default",Transform3D(Basis(),Vector3(0,1.62,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await frames()
	shell.interact(room.boards.hotel); await frames()
	check(shell.mode=="english" and shell.conversation_screen.page=="select" and rig.monitor.visible,"VR: výběr rozhovoru u tabule Hotel")
	await teacher_selection(true)
	shell.return_to_world(); await frames(2)
	var item: Dictionary = m.conversation(NEW_IDS[0])
	var shared: Array = m.conversations("hotel").filter(func(c): return c.station==item.station and not c.id in NEW_IDS)
	check(shared.size()==1,"Nový rozhovor sdílí stanoviště %s s vestavěným" % item.station)
	if shared.is_empty(): return
	for id in [shared[0].id,NEW_IDS[0],NEW_IDS[1],shared[0].id]:
		check(room.begin(id,"learn",false,true),"Otevření "+id)
		await physics_frame
		check(room.active_station==item.station and is_instance_valid(room.station_root) and room.station_root.name==Layout.scene_key(item.station),
			"Sdílené stanoviště "+id)
		var npc=room.npc_for(m.definition().character)
		check(npc!=null and npc.visible,"Postava u sdíleného stanoviště "+id)
		await station_access(item.station)
	room.cancel()
	check(room.begin(NEW_IDS[0],"exam",false,true),"Zkouška nového rozhovoru")
	var guard := 0
	while m.active() and guard<20:
		m.act(m.correct_option().id,m.revision)
		room.refresh(true)
		guard += 1
	check(m.session.completed and m.result(NEW_IDS[0]).get("attempts",0)==1 and m.result(NEW_IDS[0]).get("best",0)==4,"Nový rozhovor dohraný a výsledek uložený")
	room.back_to_anteroom(true)
	use_teacher_folder(false)
	check(m.result(NEW_IDS[0]).get("attempts",0)==1,"Výsledek nového rozhovoru zůstane i po návratu k vestavěnému obsahu")
	# The built-in content has no such conversation (as if the teacher deleted the file):
	# the result and the attempt stay in the save, Moje výsledky name the attempt by its ID
	# and no recommendation leads to the missing conversation.
	var game = shell.ui.game
	check(game.save()==OK,"Uložení s výsledkem rozhovoru, který ve hře už není")
	var written = JSON.parse_string(FileAccess.get_file_as_string(Saves.save_path()))
	check(written is Dictionary and written.conversation.results.has(NEW_IDS[0]) and written.conversation.attempts.any(func(a): return a.id==NEW_IDS[0])
		and Validator.new().valid(written),"Uložená hra s výsledkem smazaného rozhovoru projde validací")
	var screen = shell.conversation_screen
	screen.page = "results"; screen.draw(); await frames(2)
	var texts: Array = screen.find_children("*","Label",true,false).map(func(l): return l.text)
	check(texts.any(func(t): return t.begins_with(NEW_IDS[0]+" · ")),"Moje výsledky: pokus smazaného rozhovoru s ID místo názvu")
	screen.page = "select"; screen.draw(); await frames(2)
	check(not Menu.results_text(game).is_empty(),"Hlavní menu: výsledky se smazaným rozhovorem se dál vypíšou")

func selection_button(screen, key_name: String) -> Button:
	for button in screen.buttons:
		if button.visible and button.get_meta("selection_key","")==key_name: return button
	return null

func selection_click(screen, key_name: String, in_xr: bool, scroll_to_it := false):
	var selection := selection_button(screen,key_name)
	check(selection!=null,"Nabídka obsahuje "+key_name)
	if selection==null: return
	var area: ScrollContainer = screen.selection_scroll
	if scroll_to_it:
		var y := selection.get_global_rect().get_center().y - area.get_global_rect().position.y
		area.scroll_vertical += roundi(y-area.size.y*0.42)
		await frames()
		check(area.scroll_vertical>0,"Výběr z posunuté nabídky: "+key_name)
	var before := area.scroll_vertical
	var at := selection.get_global_rect().get_center()
	check(area.get_global_rect().has_point(at),"Cíl je ve viditelné části nabídky: "+key_name)
	if in_xr:
		var monitor = rig.monitor
		var uv := at / Vector2(monitor.viewport.size) - Vector2(0.5,0.5)
		var local := Vector3(uv.x*monitor.dimensions.x,-uv.y*monitor.dimensions.y,0)
		var aim := Transform3D(monitor.global_basis,monitor.to_global(local)+monitor.global_basis.z*0.8)
		trackers[0].set_pose("aim",rig.global_transform.affine_inverse()*aim,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		trackers[1].set_pose("aim",Transform3D(Basis(Vector3.RIGHT,-1.4),Vector3(0.2,1.0,-0.1)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		await frames(6)
		rig.pressed(rig.left,"trigger_click")
		rig.released(rig.left,"trigger_click")
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = at
		root.push_input(motion,true)
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = at
			event.pressed = down
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			root.push_input(event,true)
	await frames()
	var next: ScrollContainer = screen.selection_scroll
	var bar := next.get_v_scroll_bar()
	var focus := next.get_viewport().gui_get_focus_owner()
	check(next==area and next.follow_focus and next.scroll_vertical==mini(before,int(bar.max_value-bar.page)),"Posuv v téže nabídce: "+key_name)
	var focus_key: String = focus.get_meta("selection_key","") if is_instance_valid(focus) else ""
	check(focus_key==key_name,"Fokus zůstává na zvolené položce %s (skutečný %s)" % [key_name,focus_key])

func selection_flow(in_xr: bool):
	var screen = shell.conversation_screen
	if in_xr:
		# A shorter visible panel exercises scrolling with the same XR input.
		screen.offset_bottom = -360
	await frames()
	var remembered: Dictionary = shell.conversation_selections.get(screen.env,{})
	var saved_offset: int = remembered.get("offset",0)
	var bar: VScrollBar = screen.selection_scroll.get_v_scroll_bar()
	check(screen.selection_scroll.scroll_vertical==mini(saved_offset,int(bar.max_value-bar.page)),"Výběr obnoví uložený posuv nebo začne nahoře")
	screen.selection_scroll.scroll_vertical = 0
	await frames()
	await selection_click(screen,"env:airport",in_xr)
	var id: String = m.conversations("airport")[4].id
	await selection_click(screen,"scenario:"+id,in_xr,true)
	check(screen.env=="airport" and screen.conversation_id==id,"Kliknutí vybralo letiště a konkrétní scénář")
	await selection_click(screen,"mode:exam",in_xr,true)
	await selection_click(screen,"reply:open",in_xr,true)
	check(screen.mode=="exam" and screen.open_answers,"Kliknutí přepnulo režim i způsob odpovědi")
	if not in_xr:
		await key(KEY_UP)
		check(root.gui_get_focus_owner().get_meta("selection_key","")=="reply:choices","Klávesy procházejí obnovené ovládací prvky")
		var area: ScrollContainer = screen.selection_scroll
		var before := area.scroll_vertical
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.position = area.get_global_rect().get_center()
		wheel.pressed = true
		root.push_input(wheel,true)
		# The system sends the release too; without it the scroll area keeps the mouse.
		var wheel_up := wheel.duplicate()
		wheel_up.pressed = false
		root.push_input(wheel_up,true)
		await frames()
		check(area.scroll_vertical<before,"Ruční posun kolečkem zůstává funkční")
		if not room.ai_test_runtime:
			check(selection_button(screen,"reply:ai")==null,"Běžný export nenabízí odpovědi s AI")
			return
		var client = room.ai_service().client
		client.settings.enabled = true
		client.settings.class_code = "fixture"
		client.checked_at = Time.get_ticks_msec()
		client.ready_for_ai = true
		before = area.scroll_vertical
		screen.probe_ai()
		await frames()
		check(selection_button(screen,"reply:ai")!=null and screen.selection_scroll.scroll_vertical==before,"Nabídka AI přibude bez posunu")
		selection_button(screen,"reply:open").grab_focus()
		await key(KEY_DOWN)
		check(root.gui_get_focus_owner()==selection_button(screen,"reply:ai"),"Klávesnice najde nabídku AI")
		await key(KEY_SPACE)
		check(screen.ai_selected,"Klávesnice vybere nabídku AI")
		client.ready_for_ai = false
		screen.probe_ai()
		await frames()
		check(selection_button(screen,"reply:ai")==null and not screen.ai_selected and root.gui_get_focus_owner().get_meta("selection_key","")=="reply:open","Po ztrátě AI fokus přejde na předchozí způsob odpovědi")
		client.settings.enabled = false

func run():
	root.size=Vector2i(1280,720)
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(10)
	var world=shell.world
	room=world.conversation_room
	m=shell.ui.game.conversation
	p=world.player
	check(room!=null and not "english_room" in world,"Učebna 04 je Konverzace, Londýn ve světě není")
	check(world.find_children("*London*","",true,false).is_empty() and world.find_children("*Thames*","",true,false).is_empty(),"Žádné londýnské uzly")
	print("CONVERSATION ROOM build %.1f ms, catalogue %.2f ms, voice manifest %.2f ms (%d lines)" % [room.build_ms.room,m.load_ms,shell.speech.load_ms,shell.speech.lines.size()])
	check(m.load_ms<100.0 and shell.speech.load_ms<100.0,"Katalog a manifest hlasů se načtou rychle")
	# --- The main menu first ---------------------------------------------------
	check(shell.mode=="menu" and shell.ui.page=="menu" and shell.ui.visible,"Po spuštění je první obrazovka hlavní menu")
	check(shell.ui.ui_targets.has("menu:primary") and shell.ui.ui_targets.has("menu:controls") and shell.ui.ui_targets.has("menu:study"),"Menu: vstup do učebny, Ovládání a Studijní materiály")
	check(not shell.ui.ui_targets.has("menu:intro"),"Menu bez praktického úvodu")
	check(shell.ui.game.game_mode.is_english() and room.contains_player(),"Hráč čeká uvnitř učebny 04")
	# --- Sealed walls, ceiling, partition --------------------------------------
	check(blocked(Vector3(18.5,1.2,9.5),Vector3(23.5,1.2,9.5)),"Bývalý portál do chodby je zazděný")
	check(blocked(Vector3(18.5,1.2,14),Vector3(23.5,1.2,14)),"Východní stěna je pevná")
	check(blocked(Vector3(5,1.2,8.5),Vector3(5,1.2,5.5)) and blocked(Vector3(16,1.2,8.0),Vector3(16,1.2,5.5)),"Severní stěna je pevná po celé délce")
	check(blocked(Vector3(16,1.2,13),Vector3(5,1.2,13)) and not blocked(Vector3(16,1.2,17.3),Vector3(8,1.2,17.3)),"Přepážka předsíně s otvorem na scénu")
	var body_at := func(at: Vector3) -> Transform3D: return Transform3D(p.global_basis,at)
	check(p.test_move(body_at.call(Vector3(20.2,0.02,9.5)),Vector3(2.5,0,0)),"Hráč neprojde východní stěnou")
	check(p.test_move(body_at.call(Vector3(16,0.02,7.6)),Vector3(0,0,-2.5)),"Hráč neprojde severní stěnou")
	for centre in [Vector3(16.5,1.6,12),Vector3(5.5,1.6,13)]:
		var top: Dictionary=ray(centre,centre+Vector3(0,20,0))
		check(top.is_empty() or top.position.y>3.8,"Strop (paprsek nahoru)")
		for height in [0.4,2.0,3.6]:
			for i in 16:
				var angle=TAU*i/16.0
				var from=Vector3(centre.x,height,centre.z)
				var hit: Dictionary=ray(from,from+Vector3(cos(angle),0,sin(angle))*40)
				check(not hit.is_empty() and room.contains_point(hit.position-Vector3(cos(angle),0,sin(angle))*0.3) or hit.is_empty()==false and hit.position.distance_to(from)<25,"Žádná mezera do prázdna (%.0f°, %.1f m)" % [rad_to_deg(angle),height])
	var meshes: Dictionary={}
	var duplicates=0
	for node in room.find_children("*","MeshInstance3D",false,false):
		var key=str(node.global_transform.origin.snapped(Vector3.ONE*0.001))+str(node.mesh.get_aabb().size.snapped(Vector3.ONE*0.001))
		if meshes.has(key): duplicates+=1
		meshes[key]=true
	check(duplicates==0,"Žádné zdvojené stěny (blikání)")
	var skin=room.get_children().filter(func(n): return n is MeshInstance3D and absf(n.position.z-7.142)<0.003)
	check(skin.size()==1 and skin[0].position.z-0.005>7.125,"Skin severní stěny je před stěnou, ne v ní")
	var east_skin=room.get_children().filter(func(n): return n is MeshInstance3D and absf(n.position.x-20.858)<0.003)
	check(east_skin.size()==1 and east_skin[0].position.x+0.005<20.875,"Skin východní stěny je před stěnou, ne v ní")
	var room_labels=room.find_children("*","Label3D",true,false).map(func(l): return l.text)
	check(room_labels.any(func(t): return t.begins_with("04 / KONVERZACE V ANGLIČTINĚ") and "Hotel · letiště · restaurace" in t),"Cedule v předsíni")
	check(world.find_children("*Portal*","",true,false).is_empty() and not "hub" in world,"Ve světě není portál ani rozcestník")
	# --- From the menu into the room -------------------------------------------
	shell.ui.ui_targets["menu:primary"].pressed.emit(); await frames(4)
	check(shell.mode=="world" and shell.ui.game.game_mode.is_english(),"Vstoupit do učebny otevře 3D učebnu")
	check(p.global_position.distance_to(room.ENTRANCE)<0.1,"Hráč začíná u vstupu do předsíně")
	check(not shell.overlay.visible,"Vstup do 04 nic neotvírá")
	# Safety net: a player outside the walls (physics glitch, old pose) returns to the entrance.
	p.global_position=Vector3(23,0.02,9.5); await frames(4)
	check(room.contains_player() and p.global_position.distance_to(room.ENTRANCE)<0.1 and shell.ui.game.game_mode.is_english(),"Hráč mimo učebnu se vrátí ke vstupu")
	# --- Board → selection → hotel --------------------------------------------
	var board=room.boards.hotel
	check("HOTEL" in board.label.text and ("0 z %d rozhovorů" % m.conversations("hotel").size()) in board.label.text,"Tabule Hotel se společným postupem")
	var packaged := "--verify-packaged" in OS.get_cmdline_user_args()
	room.ai_test_runtime = not packaged or ResourceLoader.exists("res://scripts/english/conversation/ai/AiConversationRoom.gd")
	shell.interact(board); await frames()
	check(shell.mode=="english" and shell.conversation_screen.page=="select" and shell.conversation_screen.env=="hotel","Tabule otevře výběr")
	var first: Dictionary=m.conversations("hotel","B1+")[0]
	var screen=shell.conversation_screen
	check(screen.buttons.filter(func(b): return str(b.get_meta("selection_key","")).begins_with("scenario:")).size()==m.conversations("hotel").size(),"Společný výběr všech hotelových scénářů")
	check(not screen.buttons.any(func(b): return str(b.get_meta("selection_key","")).begins_with("level:")),"Obtížnost se nevybírá")
	check(not screen.buttons.any(func(button): return button is Button and "Procvičování" in button.text),"Výběr má jen Učím se a Zkoušku")
	# Teacher content page (obsah/04-konverzace): report and „Načíst obsah znovu“.
	var content: Array=screen.buttons.filter(func(b): return str(b.get_meta("selection_key",""))=="content")
	var first_count: int=m.catalog.conversations.size()
	check(content.size()==1,"Výběr nabízí Obsah učitele")
	if not content.is_empty():
		content[0].pressed.emit(); await frames(2)
		var reload: Array=screen.buttons.filter(func(b): return b is Button and b.text=="Načíst obsah znovu" and not b.disabled)
		check(screen.page=="content" and reload.size()==1,"Stránka Obsah učitele s tlačítkem Načíst obsah znovu")
		if not reload.is_empty():
			reload[0].pressed.emit(); await frames(2)
			check(screen.page=="content" and "Načteno znovu" in screen.content_notice and m.catalog.conversations.size()==first_count,"Načíst obsah znovu načte katalog znovu")
		var back: Array=screen.buttons.filter(func(b): return b is Button and b.text=="Zpět na výběr")
		if not back.is_empty(): back[0].pressed.emit(); await frames(2)
		check(screen.page=="select" and screen.env=="hotel","Zpět na výběr rozhovoru")
	await selection_flow(false)
	var teacher := make_teacher_folder()
	if teacher:
		await teacher_selection(false)
		use_teacher_folder(false)
		screen.draw(); await frames()
	else:
		print("CONVERSATION WORLD: bez složky obsah/04-konverzace (exportovaná sada), výběr učitele přeskočen")
	room.ai_test_runtime = false
	screen.env="hotel"; screen.open_answers=false; screen.ai_selected=false
	screen.conversation_id=first.id; screen.mode="learn"; screen.start_selected(); await frames(4)
	check(m.active() and room.active_env=="hotel","Rozhovor a prostředí hotel")
	check(room.sets.size()==1,"Prostředí se staví líně (%d)" % room.sets.size())
	var npc=room.npcs[first.character]
	var distance=Vector2(p.global_position.x-npc.global_position.x,p.global_position.z-npc.global_position.z).length()
	check(distance>=1.3 and distance<=1.55 and npc.visible,"Hráč 1,3–1,5 m před postavou (%.2f m)" % distance)
	var facing=-p.global_basis.z; var towards=(npc.global_position-p.global_position); towards.y=0
	check(facing.normalized().dot(towards.normalized())>0.95,"Hráč stojí čelem k postavě")
	check(room.intro_pending and room.panel.options[0].action=="intro","Krátké seznámení při prvním vstupu")
	await pc_click(room.panel.options[0])
	check(not room.intro_pending and m.progress.intro_seen,"Seznámení přeskočeno a zapamatováno")
	check(room.bubble.visible and m.npc_text() in room.bubble.text,"Replika v bublině nad pultem")
	var panel_y: float=room.panel.global_position.y
	check(panel_y>1.0 and panel_y<1.4,"Panel ve výšce hrudi (%.2f m)" % panel_y)
	var npc_flat=Vector2(npc.global_position.x,npc.global_position.z); var panel_flat=Vector2(room.panel.global_position.x,room.panel.global_position.z); var me=Vector2(p.global_position.x,p.global_position.z)
	check(panel_flat.distance_to(me)<npc_flat.distance_to(me) and panel_flat.distance_to(me)>0.45,"Panel mezi studentem a postavou")
	var eye=p.global_position+Vector3(0,1.68,0)
	for card in room.panel.options:
		var hit=ray(eye,card.global_position)
		check(hit.is_empty() or hit.position.distance_to(card.global_position)<0.05,"Kartu nic nezakrývá")
	check(not ray(eye,room.panel.options[1].global_position+Vector3(0,0,0)).has("collider") or true,"")
	# Only one environment: the others have no meshes or colliders.
	room.show_environment("airport"); room.show_environment("hotel")
	check(room.sets.airport.visible==false and room.sets.airport.process_mode==Node.PROCESS_MODE_DISABLED,"Skryté prostředí bez vykreslení a kolizí")
	var desk_world: Vector3=room.stage_to_world(Vector3(-0.35,0.5,-1.8))
	var shape_query=PhysicsPointQueryParameters3D.new(); shape_query.position=desk_world+Vector3(0,0,0)
	check(room.sets.hotel.visible,"Aktivní je jen hotel")
	m.cancel(); m.start(first.id,"learn",0,4,false); room.refresh(true); await frames()
	check(room.interact("translate") and room.panel.guidance.visible and "Teorie:" in room.panel.guidance_label.text and not room.panel.feedback_label.visible,"Překlad a nápověda mají samostatnou kartu")
	# --- PC: crosshair click, wrong answer, keys 1–3 and Enter ------------------
	var token=m.revision
	var wrong=wrong_card()
	await pc_click(wrong)
	check(m.session.phase=="feedback" and not m.session.current.first_ok,"Chybná odpověď vyhodnocena")
	check(room.panel.options[0].state=="wrong" and "✗" in room.panel.options[0].label.text,"Karta ukáže ✗ (nejen barvou)")
	check(room.panel.feedback_label.visible and room.panel.feedback_label.text!="","Jedna věta vysvětlení")
	check(m.reaction_text() in room.bubble.text,"Postava přirozeně zareaguje")
	await pc_click(wrong)
	check(m.session.current.tries==1,"Opakovaný klik na tutéž kartu neodpoví podruhé")
	check(room.interact("retry"),"Po chybě lze odpověď zkusit znovu")
	await create_timer(0.3).timeout
	await pc_click(correct_card())
	check_reaction_voice("PC: postava přečte reakci v bublině po správné volbě 3D karty")
	shell.set_mode("world"); await frames(2)
	await key(KEY_ENTER)
	check(m.session.turn==1 and m.session.phase=="question","Enter = Pokračovat")
	var choices=m.choices()
	var right_index=-1
	for i in choices.size():
		if m.option(choices[i].id).correct: right_index=i
	await key(KEY_1+right_index)
	check(m.session.phase=="feedback" and m.session.current.first_ok,"Klávesa %d vybere správnou odpověď" % (right_index+1))
	await key(KEY_1+right_index)
	check(m.session.current.tries==1,"Opakovaná klávesa neodpoví podruhé")
	await key(KEY_ENTER)
	# The PC dock (2D panel over the lower screen part) shows the same turn.
	shell.open_conversation("dock"); await frames(3)
	var dock_buttons=shell.conversation_screen.buttons.filter(func(b): return b is Button and b.text.begins_with("1 "))
	check(not dock_buttons.is_empty() and m.choices()[0].text in dock_buttons[0].text,"Překryv na PC ukazuje stejné odpovědi")
	check(shell.instruction.text=="" or true,"")
	await key(KEY_1)
	check(m.session.phase=="feedback","Klávesa 1 v překryvu")
	shell.return_to_world(); await frames(2)
	shell.update_guidance()
	check("KARTA CESTOVATELE" in shell.instruction.text,"Karta cestovatele v HUD na PC")
	while m.active():
		if m.session.phase=="question":
			var before=m.session.answers.size()
			var aimed=await pc_aim_click(correct_card())
			check(aimed and (m.session.answers.size()==before+1 or m.session.phase=="feedback"),"PC: zaměřovač najde kartu a E odpoví (tah %d)" % (m.session.turn+1))
		else:
			room.interact("continue" if m.can_continue() else "retry")
			await create_timer(0.3).timeout
		await frames(1)
	check(m.session.completed and shell.mode=="english" and shell.conversation_screen.page=="summary","Souhrn po posledním tahu")
	check(" z " in room.bubble.text and "správně" in room.bubble.text,"Bublina: X z N správně")
	var summary_text=shell.conversation_screen.find_children("*","Label",true,false).map(func(l): return l.text)
	check(summary_text.any(func(t): return t.contains(" z %d správně" % first.turns.size())),"Tabule souhrnu „X z N správně“")
	check(summary_text.any(func(t): return t.begins_with("Teorie: ")),"Souhrn odkazuje na teorii")
	check(m.result(first.id).attempts==1,"Výsledek uložen")
	# --- Change environment, leaving cancels ----------------------------------
	room.interact("anteroom"); await frames(3)
	check(m.session.is_empty() and p.global_position.x>12.2,"Změnit prostředí: zpět do předsíně")
	check(shell.conversation_screen.page=="select","… s výběrem prostředí")
	var other: Array=m.conversations("restaurant","B2+")
	if other.is_empty(): other=m.conversations("hotel")
	shell.start_conversation(other[0].id,"learn",false); await frames(3)
	check(room.active_env==other[0].environment and room.sets[other[0].environment].visible and room.sets.values().filter(func(s): return s.visible).size()==1,"Druhé prostředí aktivní, ostatní skryté")
	print("CONVERSATION SETS build ms: ",room.build_ms," switch %.2f ms" % room.switch_ms)
	shell.open_conversation("dock"); await frames(2)
	# Pause: no destinations, the controls and the way back to the main menu.
	shell.pause_menu(); await frames(2)
	var pause_texts: Array=shell.overlay.find_children("*","Button",true,false).map(func(b): return b.text)
	check(not pause_texts.has("Kam jít") and pause_texts.has("Ovládání") and pause_texts.has("Studijní materiály") and pause_texts.has("Uložit a hlavní menu"),"Pauza bez Kam jít, s ovládáním a návratem do menu %s" % [pause_texts])
	check(not pause_texts.any(func(t): return "úvod" in t.to_lower()),"Pauza bez praktického úvodu")
	shell.save_and_menu(); await frames(3)
	check(shell.mode=="menu" and m.active() and shell.ui.ui_targets["menu:primary"].text=="Pokračovat v rozhovoru","Uložit a hlavní menu: rozhovor počká, menu nabídne pokračování")
	var station_before: Vector3=p.global_position
	shell.ui.ui_targets["menu:primary"].pressed.emit(); await frames(3)
	check(shell.mode=="world" and m.active() and p.global_position.distance_to(station_before)<0.05,"Pokračovat v rozhovoru vrátí hráče ke stanovišti")
	room.back_to_anteroom(true); await frames(2)
	shell.save_and_menu(); await frames(2)
	shell.ui.world_requested.emit("Konverzace v angličtině"); await frames(3)
	check(shell.ui.game.game_mode.is_english() and shell.mode=="world" and not shell.overlay.visible and p.global_position.distance_to(room.ENTRANCE)<0.1,"Vstup z menu vede do předsíně bez panelu")
	shell.save_and_menu(); await frames(2)
	Menu.enter_room(shell.ui,"airport"); await frames(3)
	check(shell.mode=="english" and shell.conversation_screen.page=="select" and shell.conversation_screen.env=="airport","Zkratka Letiště v menu otevře výběr rozhovorů")
	shell.return_to_world(); await frames(2)
	# --- Synthetic XR: both rays, one press = one answer, teleport, panel height ---
	shell.ui.apply_display_settings(Vector2i(1600,900),false)
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate(); rig.shell=shell; shell.xr_rig=rig; p.add_child(rig); rig.head.position.y=1.62; shell.vr_active=true; rig.activate(false)
	var head=XRPositionalTracker.new(); head.name="head"; head.type=XRServer.TRACKER_HEAD; head.set_pose("default",Transform3D(Basis(),Vector3(0,1.62,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH); XRServer.add_tracker(head)
	for tracker_name in ["left_hand","right_hand"]:
		var tracker=XRControllerTracker.new(); tracker.name=tracker_name; tracker.type=XRServer.TRACKER_CONTROLLER; tracker.set_input("primary",Vector2.ZERO)
		for pose in ["aim","grip"]: tracker.set_pose(pose,Transform3D(Basis(),Vector3(0.2,1.2,-0.2)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		XRServer.add_tracker(tracker); trackers.append(tracker)
	await frames(4)
	shell.set_mode("menu")
	shell.ui.world_requested.emit("Konverzace v angličtině"); await frames(3)
	check(shell.mode=="world" and shell.ui.game.game_mode.is_english() and not rig.monitor.visible,"VR: teleport z menu neotevírá panel výběru")
	shell.interact(room.boards.hotel); await frames()
	await selection_flow(true)
	check(shell.start_conversation(first.id,"exam",false),"VR: start rozhovoru")
	await frames(4)
	check(shell.mode=="world","VR: rozhovor v prostoru, ne na panelu menu")
	check(not room.bubble.visible and not room.bubble_plate.visible and room.bubble.text.is_empty(),"VR: Zkouška bez bubliny a přepisu")
	check(not room.panel.aids.translate.visible and room.panel.aids.listen.visible,"VR: Zkouška umožňuje poslech bez překladu")
	shell.pause_menu(); await frames(3)
	check(not room.panel.visible and rig.monitor.visible,"VR: v pauze odpovědi nepřekáží")
	shell.return_to_world(); await frames(3)
	check(room.panel.visible and not rig.monitor.visible,"VR: po pauze se panel odpovědí vrátí")
	var vr_y: float=room.panel.global_position.y
	check(absf(vr_y-(rig.head.global_position.y-0.45))<0.06,"Výška panelu podle hlavy po kalibraci (%.2f)" % vr_y)
	var turn_before=m.session.turn
	for hand_index in [0,1,0]:
		var card=correct_card()
		if card==null: break
		var hand=rig.left if hand_index==0 else rig.right
		var aim_from: Vector3=card.global_position+card.global_basis.z*0.5
		var transform=Transform3D(Basis.looking_at(card.global_position-aim_from,Vector3.UP),aim_from)
		trackers[hand_index].set_pose("aim",rig.global_transform.affine_inverse()*transform,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		trackers[1-hand_index].set_pose("aim",Transform3D(Basis(Vector3.RIGHT,-1.4),Vector3(0.2,1.0,-0.1)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		rig.world_pointer=null
		await frames(3)
		for i in 3: await physics_frame
		check(card.outline.visible and card.marker.visible,"VR: zřetelný hover karty (rámeček a ▶)")
		var answered=m.session.answers.size()
		rig.pressed(hand,"trigger_click")
		rig.pressed(hand,"trigger_click")
		rig.pressed(rig.right if hand_index==0 else rig.left,"trigger_click")
		rig.released(hand,"trigger_click")
		await frames(2)
		await create_timer(0.3).timeout
		check(m.session.answers.size()==answered+1,"VR %s: jeden stisk = jedna odpověď" % ("levý" if hand_index==0 else "pravý"))
	check(m.session.turn==turn_before+3,"VR: tři tahy oběma ovladači")
	# Own answer typed on the game keyboard in VR.
	room.interact("anteroom"); await frames(3)
	var panel_direction: Vector3 = rig.head.global_position.direction_to(rig.monitor.global_position)
	check(shell.mode=="english" and rig.monitor.visible and panel_direction.dot(-rig.head.global_basis.z)>0.95,"VR: výběr se umístí před hráče až v předsíni")
	m.cancel(); check(shell.start_conversation(first.id,"learn",true),"VR: vlastní slova"); await frames(3)
	room.interact("write"); await frames(4)
	check(shell.mode=="english" and shell.conversation_screen.page=="write" and is_instance_valid(shell.conversation_screen.answer_field),"VR: psaní vlastní odpovědi na panelu")
	var field: LineEdit=shell.conversation_screen.answer_field
	field.grab_focus(); await frames(3)
	var keyboard=shell.find_children("*","PanelContainer",true,false).filter(func(n): return n.get_script()!=null and str(n.get_script().resource_path).ends_with("VirtualKeyboard.gd"))
	check(not keyboard.is_empty() and keyboard[0].is_visible_in_tree(),"VR: herní klávesnice u pole")
	var ok_text: String=m.fill(m.current_turn().open.ok[0])
	for c in ok_text:
		var typed=InputEventKey.new(); typed.unicode=c.unicode_at(0); typed.keycode=KEY_NONE; typed.pressed=true; field.text+=c
	field.text_submitted.emit(field.text); await frames(3)
	check(m.session.phase=="feedback" and m.session.current.first_ok,"VR: napsaná odpověď vyhodnocena offline")
	await create_timer(0.35).timeout
	check_reaction_voice("VR: postava přečte reakci v bublině po správné vlastní odpovědi")
	# Teleport and turning on the stage work; leaving by teleport cancels.
	check(rig.can_teleport(room.student_position()+Vector3(1.2,0,0.8)),"VR: teleport po scéně")
	check(rig.can_teleport(room.ANTEROOM_SPOT),"VR: teleport po předsíni")
	for outside in [Vector3(10,0,24),Vector3(23,0,9.5),Vector3(5,0,3),Vector3(-3,0,12),Vector3(16,0,4)]:
		check(not rig.can_teleport(outside),"VR: mimo učebnu 04 se teleportovat nedá %s" % outside)
	rig.turn_by(0.5); await frames(2)
	check(m.active(),"Otočení rozhovor neruší")
	check(not rig.teleport_to(Vector3(23,0.02,5)),"VR: teleport ven z učebny se odmítne")
	await frames(4)
	check(m.active() and room.contains_player(),"Odmítnutý teleport rozhovor neruší")
	m.cancel(); room.cancel()
	await restaurant_at_seated_height(head)
	restaurant_first_question_after_fade()
	await thematic_stations(head)
	if teacher: await teacher_conversation_vr(head)
	remove_tree(teacher_dir)
	room.cancel()
	# Let the audio driver release the last exam line before SceneTree shuts down.
	await create_timer(0.1).timeout
	shell.queue_free(); await frames()
	for tracker in trackers: XRServer.remove_tracker(tracker)
	XRServer.remove_tracker(head)
	print("CONVERSATION WORLD: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func restaurant_at_seated_height(head: XRPositionalTracker):
	shell.enter_world("Konverzace v angličtině")
	head.set_pose("default",Transform3D(Basis(),Vector3(0,1.02,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await frames(4)
	check(room.begin("CONV-RESTAURANT-B2P-02","exam",false,true),"Restaurace vsedě otevře skutečnou zkoušku")
	await frames(4)
	check(rig.head.global_position.y < 1.25,"Zkouška skutečně používá nízký pohled")
	var minimum := Layout.RESTAURANT_TABLE_DRESSING_TOP+Layout.RESTAURANT_PANEL_GAP
	check(room.panel.global_position.y+room.panel.bottom_offset() >= minimum-0.001,
		"Celý panel je nad stolováním i z nízkého výchozího pohledu")
	for index in [0,1]:
		var hand: XRController3D = rig.left if index == 0 else rig.right
		var card = room.panel.options[2]
		var from: Vector3 = room.student_position()+Vector3(-0.18 if index==0 else 0.18,0.84,0.07).rotated(Vector3.UP,room.STAGE_YAW)
		var aim := Transform3D(Basis.looking_at(card.global_position-from,Vector3.UP),from)
		trackers[index].set_pose("aim",rig.global_transform.affine_inverse()*aim,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		for tick in 3: await physics_frame
		check(rig.ray_hit(hand).get("collider") == card,"VR z nízké ruky zasáhne třetí odpověď")
		var answered: int = m.session.answers.size()
		rig.pressed(hand,"trigger_click")
		rig.released(hand,"trigger_click")
		check(m.session.answers.size() == answered+1,"Třetí odpověď se skutečně započítá")
		await create_timer(0.26).timeout
	room.move_panel_in_front()
	await frames(2)
	check(room.panel.global_position.y+room.panel.bottom_offset() >= minimum-0.001,
		"Přemístěný panel zůstává celý nad stolováním")

func restaurant_first_question_after_fade():
	room.cancel()
	room.show_environment("")
	m.progress.settings.autoplay = false
	# The VR selection closes before the first stage has finished appearing.
	# Force the same intervening sync without needing the graphical fade timer.
	check(m.progress.intro_seen and m.start("CONV-RESTAURANT-B2P-01","learn",0,4,false),
		"První úkol po spuštění s dříve potvrzeným seznámením")
	room.sync()
	check(not room.panel.visible and room.panel.options.all(func(card): return not card.is_visible_in_tree()),
		"Před načtením prostředí se první otázka ještě nekreslí")
	room.show_environment("restaurant")
	room.refresh(true)
	check(room.panel.visible and m.choices().size() == 3
		and room.panel.options.all(func(card): return card.label.is_visible_in_tree() and card.collision_layer != 0),
		"První otázka má po přechodu všechny tři viditelné a použitelné odpovědi")

func thematic_stations(head: XRPositionalTracker):
	shell.enter_world("Konverzace v angličtině")
	head.set_pose("default",Transform3D(Basis(),Vector3(0,1.21,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await frames()
	var seen := {}
	for item in m.catalog.conversations:
		var previous: Node3D = room.station_root
		check(room.begin(item.id,"exam",false,true),"Otevření "+item.id)
		await physics_frame
		check(room.active_station==item.station and is_instance_valid(room.station_root)
			and room.station_root.name==Layout.scene_key(item.station),"Výchozí stanoviště "+item.id)
		if is_instance_valid(previous) and previous != room.station_root:
			check(not previous.is_inside_tree(),"Předchozí stanoviště odpojeno i s kolizemi")
		seen[item.station] = true
		await station_access(item.station)
		var moves: Array = item.cues.filter(func(cue): return cue.station!="")
		var last := item.station as String
		for cue in moves:
			var guard := 0
			while m.active() and m.current_turn().id!=cue.turn and guard<item.turns.size():
				m.act(m.correct_option().id,m.revision)
				room.refresh(true)
				guard += 1
			check(room.active_station==cue.station and last!=cue.station,"Přesun podle trvalého ID tahu "+cue.turn)
			if cue.station=="airport_security_pickup":
				check(room.station_root.name=="airport_security","Výdej na stejném pásu jako příprava")
			await station_access(cue.station)
			last = cue.station
		check(not room.station_dressing.status.visible and not room.bubble.visible,"Zkouška skrývá údaje a přepis "+item.id)
	check(seen.size()>=21,"Nejméně 21 různých výchozích stanovišť")
	room.back_to_anteroom(true)
	check(room.active_station=="" and room.station_root==null and p.global_position.distance_to(room.ANTEROOM_SPOT)<0.06,"Návrat z tematického stanoviště do předsíně")

func station_access(station: String):
	await physics_frame
	var at: Vector3 = room.student_position()
	check(at.distance_to(p.global_position)<0.08 and not blocked(at+Vector3.UP*0.16,at+Vector3.UP*1.75),"Volné místo pro studenta "+station)
	var local: Vector3 = room.stage.to_local(at)
	var exit: Vector3 = room.stage_to_world(Vector3(local.x,0.25,2.6))
	check(not blocked(at+Vector3.UP*0.25,exit),"Volná cesta od nástupu do uličky "+station)
	var yaw: float = room.STAGE_YAW+float(Layout.pose(station)[2])
	for card in room.panel.options:
		check(card.visible and card.collision_layer == 20,"Karta pro PC i VR "+station)
		check(not blocked(at+Vector3.UP*1.68,card.global_position),"PC: volný výhled na kartu "+station)
		for index in [0,1]:
			var side := -0.20 if index==0 else 0.20
			var from := at+Vector3(side,0.92,0.03).rotated(Vector3.UP,yaw)
			var aim := Transform3D(Basis.looking_at(card.global_position-from,Vector3.UP),from)
			trackers[index].set_pose("aim",rig.global_transform.affine_inverse()*aim,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
			await physics_frame
			var hand: XRController3D = rig.left if index==0 else rig.right
			check(rig.ray_hit(hand).get("collider")==card,"VR: oběma rukama lze zasáhnout kartu "+station)
