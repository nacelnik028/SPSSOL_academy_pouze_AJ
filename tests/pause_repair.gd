extends SceneTree

# The main menu and the compact pause of SPŠSOL Academy – Angličtina, clicked
# for real with the mouse (PC) and with both synthetic XR rays: the menu is
# the first screen and has Ovládání, Studijní materiály, Nastavení and the
# author credit; the pause has no „Kam jít“ and no practical introduction;
# Materiály, Nastavení, the controls help, the progress transfer and the way
# back to the main menu (a failed save keeps the player in the pause).
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var trackers=[]
var checks=0
var failures=0
var suffix=""
var save_path=""
var capture_directory="res://docs/ui-review/anglictina-menu/"

func _init():
	var tag="user://academy_test_pause_repair_"+str(OS.get_process_id())
	# Windows reuses process IDs: an older run's files with this tag must not leak into this one.
	for ending in [".json",".json.tmp",".json.last-good.bak",".cfg","_vr.cfg"]:
		if FileAccess.file_exists(tag+ending): DirAccess.remove_absolute(ProjectSettings.globalize_path(tag+ending))
	save_path=tag+".json"; Saves.path_override=save_path; Display.path_override=tag+".cfg"; Comfort.path_override=tag+"_vr.cfg"
	Saves.save_game({},true); call_deferred("run")

func check(ok: bool, title: String):
	checks+=1
	if not ok: failures+=1; push_error(title+" / "+suffix)

func frames(n: int = 8):
	for i in n: await process_frame

func button(title: String):
	for b in shell.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==title: return b
	check(false,"Chybí skutečné tlačítko "+title); return null

func visible_texts() -> Array:
	return shell.find_children("*","Button",true,false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text)

func click(b, hand: int = -1):
	if b==null: return
	var parent=b.get_parent()
	while parent!=null:
		if parent is ScrollContainer: parent.ensure_control_visible(b)
		parent=parent.get_parent()
	await frames()
	var viewport=b.get_viewport(); var at=b.get_global_rect().get_center()
	# Scaling chrome can round the bottom edge by a fraction of a pixel.
	check(viewport.get_visible_rect().grow(0.01).encloses(b.get_global_rect()),"Cíl kliku je celý viditelný: "+b.text)
	if hand>=0:
		var monitor=rig.monitor
		var pixel=Vector3((at.x/1600-0.5)*monitor.dimensions.x,(0.5-at.y/1200)*monitor.dimensions.y,0)
		var pose=rig.global_transform.affine_inverse()*Transform3D(monitor.global_basis,monitor.to_global(pixel)+monitor.global_basis.z*0.8)
		trackers[hand+1].set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		for tick in 2: await physics_frame
		await frames()
		rig.pressed(rig.left if hand==0 else rig.right,"trigger_click"); await frames(2)
		rig.released(rig.left if hand==0 else rig.right,"trigger_click")
	else:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		var move=InputEventMouseMotion.new(); move.position=at; viewport.push_input(move,true)
		await frames(2)
		for down in [true,false]:
			var event=InputEventMouseButton.new(); event.position=at; event.button_index=MOUSE_BUTTON_LEFT; event.pressed=down; event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0; viewport.push_input(event,true)
			await frames(2)
	await frames()

func escape():
	var event=InputEventKey.new(); event.keycode=KEY_ESCAPE; event.physical_keycode=KEY_ESCAPE; event.pressed=true
	root.push_input(event,true); event=event.duplicate(); event.pressed=false; root.push_input(event,true); await frames()

func capture(title: String, viewport=null):
	if DisplayServer.get_name()=="headless" or "--screenshots" not in OS.get_cmdline_user_args(): return
	DirAccess.make_dir_recursive_absolute(capture_directory)
	await frames(); await RenderingServer.frame_post_draw
	var target=viewport if viewport!=null else root
	check(target.get_texture().get_image().save_png(capture_directory+title+"-"+suffix+"-"+RenderingServer.get_current_rendering_method()+".png")==OK,"Snímek "+title)

func check_panel():
	var panel=shell.overlay.find_child("CompactPause",true,false)
	check(panel!=null,"Pauza má vlastní kompaktní panel")
	if panel==null: return
	check(shell.overlay.get_viewport().get_visible_rect().encloses(panel.get_global_rect()),"Pauza se celá vejde do viewportu")
	check(panel.get_global_rect().size.x<shell.overlay.get_viewport().get_visible_rect().size.x*0.65,"Pauza nezabírá celou šířku")
	check(shell.overlay.find_children("*","ScrollContainer",true,false).is_empty(),"Základní pauza nemá posouvání")
	check(not shell.world.player.enabled,"Pauza skutečně zastaví chůzi")
	var texts := visible_texts()
	check(not texts.has("Kam jít") and not texts.any(func(t): return "úvod" in t.to_lower()),"Pauza bez Kam jít a bez praktického úvodu %s" % [texts])

func run():
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames()
	var ui=shell.ui; var g=ui.game
	g.conversation.progress.intro_seen=true
	check(shell.mode=="menu" and ui.page=="menu","První obrazovka je hlavní menu")
	for resolution in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(3840,2160)]:
		for text_scale in [1.0,1.3]:
			suffix="%d-%d" % [resolution.x,roundi(text_scale*100)]
			ui.apply_display_settings(resolution,false); ui.save_preference("text_scale",text_scale)
			ui.draw_menu(); shell.set_mode("menu"); await frames()
			var credit=ui.find_child("AuthorCredit",true,false)
			check(credit!=null and credit.text=="Vytvořil Vít Kellner" and credit.get_line_count()==1 and root.get_visible_rect().encloses(credit.get_global_rect()),"Přesný podpis bez ořezu")
			for target in ["menu:primary","menu:controls","menu:study","menu:settings","menu:quit"]:
				check(ui.ui_targets.has(target) and root.get_visible_rect().encloses(ui.ui_targets[target].get_global_rect()),"Menu: viditelný cíl "+target)
			check(not visible_texts().any(func(t): return "úvod" in t.to_lower() or t=="Kam jít"),"Menu bez praktického úvodu")
			await capture("menu")
			# Ovládání from the main menu and back with Esc.
			await click(ui.ui_targets["menu:controls"])
			check(shell.mode=="app" and ui.page=="Ovládání" and ui.ui_targets.has("controls:back"),"Menu otevře stránku Ovládání")
			await capture("controls")
			await escape(); check(shell.mode=="menu" and ui.page=="menu","Esc z Ovládání vrátí hlavní menu")
			await click(ui.ui_targets["menu:controls"]); await click(ui.ui_targets["controls:back"]); await frames(2)
			check(shell.mode=="menu" and ui.page=="menu","Zpět do hlavního menu z Ovládání")
			# Studijní materiály from the main menu.
			await click(ui.ui_targets["menu:study"])
			check(shell.mode=="app" and ui.page=="Materiály" and ui.ui_targets.has("materials:body"),"Menu otevře Studijní materiály z Notionu")
			await escape(); check(shell.mode=="menu" and ui.page=="menu","Esc ze Studijních materiálů vrátí hlavní menu")
			# The pause card.
			shell.enter_world("Konverzace v angličtině"); shell.pause_menu(); await frames(); check_panel(); await capture("pause")
			check(shell.overlay.find_children("*","Button",true,false).size()<=7,"Základní pauza je krátká")
			await click(button("Studijní materiály"))
			check(shell.mode=="app" and ui.page=="Materiály" and ui.ui_targets.has("materials:body"),"Pauza otevře offline Studijní materiály")
			check(ui.ui_targets["materials:home"].get_parent().get_children().map(func(b): return b.text)==["Studijní materiály","Jak se tu pracuje?","Nastavení"],"Materiály z pauzy mají tři příkazy")
			await click(ui.ui_targets["materials:settings"])
			await escape()
			check(shell.mode=="app" and ui.page=="Materiály","Nastavení se zavře zpět do Materiálů")
			await click(shell.app_bar.get_child(0))
			check(shell.mode=="pause" and shell.pause_page=="main","Zpět z Materiálů otevře pauzu")
			await click(button("Ovládání")); check(shell.pause_page=="help","Pauza ukáže ovládání")
			await escape(); check(shell.mode=="pause" and shell.pause_page=="main","Esc z ovládání vrátí pauzu")
			await click(button("Nastavení")); check(shell.mode=="app" and ui.page=="Nastavení","Nastavení funguje z pauzy")
			await click(ui.ui_targets["settings:Ovládání"]); await click(button("Ovládání a nápověda")); check(shell.pause_page=="help","Nápověda je dostupná z nastavení")
			await escape(); check(shell.mode=="app" and ui.page=="Nastavení","Esc z nápovědy vrátí nastavení")
			await click(ui.ui_targets["settings:Postup"]); await click(button("Exportovat / importovat postup")); check(shell.pause_page=="transfer","Přenos postupu je dostupný")
			await escape(); check(shell.mode=="app" and ui.page=="Nastavení","Esc z přenosu vrátí nastavení")
			await escape(); check(shell.mode=="pause","Esc z nastavení vrátí pauzu")
			await click(button("Pokračovat")); check(shell.mode=="world" and shell.world.player.enabled,"Pokračovat obnoví chůzi")
			shell.pause_menu(); await click(button("Uložit a hlavní menu"))
			check(shell.mode=="menu" and ui.page=="menu" and not g.unsaved,"Uložit a hlavní menu")
	Saves.path_override="user://missing-pause-repair-"+str(OS.get_process_id())+"/save.json"; g.save()
	shell.enter_world("Konverzace v angličtině"); shell.pause_menu(); await frames()
	check_panel(); await click(button("Uložit a hlavní menu")); check(shell.mode=="pause" and g.unsaved,"Chyba zápisu nepustí do menu")
	Saves.path_override=save_path; g.save()
	shell.return_to_world()
	ui.apply_display_settings(Vector2i(1600,900),false)
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate(); rig.shell=shell; shell.xr_rig=rig; shell.world.player.add_child(rig)
	var head=XRPositionalTracker.new(); head.name="head"; head.type=XRServer.TRACKER_HEAD; head.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH); XRServer.add_tracker(head); trackers.append(head)
	for name_value in ["left_hand","right_hand"]:
		var tracker=XRControllerTracker.new(); tracker.name=name_value; tracker.type=XRServer.TRACKER_CONTROLLER
		tracker.set_input("primary",Vector2.ZERO); tracker.set_input("trigger_click",false)
		tracker.set_pose("aim",Transform3D(Basis(),Vector3(0,1.3,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH); XRServer.add_tracker(tracker); trackers.append(tracker)
	shell.vr_active=true; rig.activate(false); await frames()
	for text_scale in [1.0,1.3]:
		ui.save_preference("text_scale",text_scale); suffix="vr-%d" % roundi(text_scale*100)
		for hand in [0,1]:
			shell.pause_menu(); await frames(); check_panel(); await capture("pause",rig.monitor.viewport)
			await click(button("Ovládání VR"),hand); check(shell.pause_page=="help","Obě ruce otevřou Ovládání VR")
			await click(button("Zpět do pauzy"),hand); check(shell.pause_page=="main","Obě ruce vrátí pauzu")
			await click(button("Komfort VR"),hand); check(shell.pause_page=="vr","Komfort VR je přímo dostupný")
			shell.pause_menu(); await click(button("Pokračovat"),hand); check(shell.mode=="world","Obě ruce pokračují ze skutečné pauzy")
		# The main menu in VR: Ovládání and the way into the room with the rays.
		shell.save_and_menu(); await frames()
		await click(ui.ui_targets["menu:controls"],0)
		check(shell.mode=="app" and ui.page=="Ovládání","VR: menu otevře Ovládání")
		await click(ui.ui_targets["controls:back"],1); await frames(2)
		check(shell.mode=="menu" and ui.page=="menu","VR: zpět do hlavního menu")
		await click(ui.ui_targets["menu:primary"],1)
		check(shell.mode=="world" and shell.ui.game.game_mode.is_english(),"VR: Vstoupit do učebny")
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	shell.queue_free(); await frames()
	print("PAUSE REPAIR: %d checks, %d failures; PC and synthetic XR" % [checks,failures]); quit(1 if failures else 0)
