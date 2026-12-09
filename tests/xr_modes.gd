extends SceneTree

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var checks=0
var failures=0
var trackers=[]

func _init():
	Saves.path_override="user://academy_test_xr_modes.json"
	Display.path_override="user://academy_test_xr_modes.cfg"
	Comfort.path_override="user://academy_test_xr_comfort.cfg"
	Comfort.new().save_settings()
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames():
	for i in 8: await process_frame
	# A graphical run (the packaged Windows check) has the real 0.35 s fade of the
	# conversation room; wait until it ends, as a headless run changes scenes at once.
	var waited := 0
	while is_instance_valid(shell) and is_instance_valid(shell.world) and is_instance_valid(shell.world.conversation_room) \
			and shell.world.conversation_room.transition_active and waited < 600:
		await process_frame
		waited += 1

func physics():
	for i in 4: await physics_frame

func controller(name: String):
	var tracker=XRControllerTracker.new()
	tracker.name=name
	tracker.type=XRServer.TRACKER_CONTROLLER
	tracker.set_input("primary",Vector2.ZERO)
	tracker.set_input("trigger_click",false)
	tracker.set_input("grip_click",false)
	tracker.set_input("by_button",false)
	tracker.set_pose("aim",Transform3D(Basis(),Vector3(0.25,1.2,-0.2)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_pose("grip",Transform3D(Basis(),Vector3(0.25,1.2,-0.2)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

func point_controller(tracker, pixel: Vector2):
	var monitor=rig.monitor
	var at=Vector3((pixel.x/1600.0-0.5)*monitor.dimensions.x,(0.5-pixel.y/1200.0)*monitor.dimensions.y,0)
	var transform=Transform3D(monitor.global_basis,monitor.to_global(at)+monitor.global_basis.z*0.8)
	var local=rig.global_transform.affine_inverse()*transform
	tracker.set_pose("aim",local,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func run():
	shell=load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	check(shell.ui.ui_targets.has("menu:vr"),"Menu nabízí VR")
	shell.ui.ui_targets["menu:primary"].pressed.emit(); await frames()
	check(not shell.vr_active and shell.mode=="world" and shell.ui.game.game_mode.is_english() and shell.world.player.enabled,"Menu skutečně otevře desktopovou učebnu 04 s chůzí")
	shell.ui.page="menu"; shell.ui.draw_ui(); shell.set_mode("menu")
	shell.start_vr()
	check(not shell.vr_active and shell.mode=="menu","Chybějící OpenXR vrací menu")
	for child in shell.ui.get_children():
		if child is Window: child.hide(); child.queue_free()
	shell.enter_world()
	var talk=shell.ui.game.conversation
	talk.progress.intro_seen=true
	talk.progress.settings.autoplay=false
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell=shell
	shell.xr_rig=rig
	shell.world.player.add_child(rig)
	rig.head.position.y=1.68
	shell.vr_active=true
	# Synthetic rig: tests UI/physics/state without claiming hardware tracking.
	rig.activate(false)
	for text_scale in [1.0,1.3]:
		shell.ui.save_preference("text_scale",text_scale)
		shell.ui.page="menu"; shell.ui.draw_ui(); shell.set_mode("menu")
		await frames()
		var credit=shell.ui.find_child("AuthorCredit",true,false)
		check(credit.is_visible_in_tree() and credit.text=="Vytvořil Vít Kellner","VR menu contains exact credit")
		check(rig.monitor.viewport.get_visible_rect().encloses(credit.get_global_rect()) and credit.get_line_count()==1,"VR credit fits inside existing panel at "+str(text_scale))
		for action in shell.ui.root_box.find_children("*","Button",true,false):
			check(not credit.get_global_rect().intersects(action.get_global_rect()),"VR credit leaves menu controls clear")
		rig.monitor.viewport.gui_release_focus()
		rig.monitor.point(credit.get_global_rect().get_center()); rig.monitor.click(true); rig.monitor.click(false)
		await frames()
		check(rig.monitor.viewport.gui_get_hovered_control()!=credit and rig.monitor.viewport.gui_get_focus_owner()==null and shell.mode=="menu","Credit does not capture VR pointer, focus or trigger")
		if "--screenshots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			rig.monitor.viewport.get_texture().get_image().save_png("res://test-output/credit-vr-"+str(roundi(text_scale*100))+".png")
		rig.monitor.point(shell.ui.ui_targets["menu:settings"].get_global_rect().get_center())
		rig.monitor.click(true); rig.monitor.click(false); await frames()
		check(shell.ui.page=="Nastavení","VR ray still opens menu settings")
		shell.ui.close_settings(); await frames()
		check(shell.ui.find_child("AuthorCredit",true,false).is_visible_in_tree(),"VR menu return restores credit")
		rig.monitor.point(shell.ui.ui_targets["menu:study"].get_global_rect().get_center())
		rig.monitor.click(true); rig.monitor.click(false); await frames()
		check(shell.ui.page=="Materiály" and shell.ui.ui_targets.has("materials:body"),
			"VR paprsek otevře Studijní materiály z Notionu")
		rig.monitor.point(shell.app_bar.get_child(0).get_global_rect().get_center())
		rig.monitor.click(true); rig.monitor.click(false); await frames()
		check(shell.mode=="menu" and shell.ui.page=="menu","Tlačítko Zpět vrátí Materiály ve VR do hlavního menu")
	shell.ui.save_preference("text_scale",1.0)
	shell.set_mode("world")
	await frames()
	check(not shell.world.player.enabled,"VR vypne desktop vstup")
	check(rig.left.tracker==&"left_hand" and rig.right.tracker==&"right_hand","Standardní 6DoF ovladače")
	var actions=load("res://scenes/xr/academy_actions.tres")
	var pico=false
	for profile in actions.interaction_profiles:
		if profile.interaction_profile_path=="/interaction_profiles/bytedance/pico4_controller": pico=true
	check(pico,"Akční mapa obsahuje běžný PICO 4")
	# The anteroom board opens the selection on the spatial monitor; the game
	# keyboard edits a real field of the conversation screen.
	rig.interact_target(shell.world.conversation_room.boards.hotel,false,rig.right)
	await frames()
	check(shell.mode=="english" and shell.conversation_screen.page=="select","VR paprsek na tabuli otevře výběr rozhovoru")
	check(shell.ui.get_viewport()==rig.monitor.viewport,"Rozhraní je v SubViewport")
	check(rig.monitor.visible and rig.monitor.viewport.gui_embed_subwindows,"Prostorový monitor a vložené dialogy")
	check(shell.start_conversation(talk.catalog.conversations[0].id,"learn",true),"VR: rozhovor s vlastními odpověďmi")
	await frames()
	shell.world.conversation_room.interact("write")
	await frames()
	var field: LineEdit=shell.conversation_screen.answer_field
	field.text=""
	field.grab_focus()
	rig.monitor.keyboard.track_focus()
	rig.monitor.keyboard.type_text("A double room")
	check(field.text=="A double room","Virtuální klávesnice edituje skutečné pole odpovědi")
	rig.monitor.keyboard.send_key(KEY_BACKSPACE)
	check(field.text=="A double roo","Backspace funguje v SubViewport")
	if "--screenshots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		rig.monitor.viewport.get_texture().get_image().save_png("res://test-output/xr-monitor-answer.png")
	rig.monitor.keyboard.dismiss()
	await frames()
	check(not rig.monitor.keyboard.visible,"Zavřená klávesnice se sama znovu neotevře")
	talk.cancel(); shell.world.conversation_room.cancel()
	# Ray projection and actual button events, rather than invoking button callbacks.
	var button=Button.new()
	button.text="Ray test"
	button.position=Vector2(1250,800)
	button.size=Vector2(200,70)
	var pressed=[false]
	button.pressed.connect(func(): pressed[0]=true)
	rig.monitor.keyboard.hide()
	rig.monitor.keyboard.get_parent().add_child(button)
	await frames()
	rig.monitor.point(Vector2(1300,830))
	rig.monitor.click(true)
	rig.monitor.click(false)
	await frames()
	check(pressed[0],"Controller ray odesílá skutečný UI klik")
	pressed[0]=false
	rig.monitor.point(Vector2(1300,830))
	rig.monitor.click(true)
	rig.monitor.point(Vector2(-1,-1))
	rig.monitor.click(false)
	await frames()
	check(not pressed[0] and not rig.monitor.pointer_down,"Uvolnění paprsku mimo monitor zruší klik")
	button.queue_free()
	var pixel=rig.monitor.pixel_at(rig.monitor.global_position+rig.monitor.global_basis.z,-rig.monitor.global_basis.z)
	check(pixel.distance_to(Vector2(800,600))<0.01,"3D paprsek se mapuje do středu monitoru")
	check(rig.monitor.pixel_at(rig.monitor.global_position+rig.monitor.global_basis.z,rig.monitor.global_basis.z).x<0,"Paprsek opačným směrem odmítnut")
	for scale_value in [0.8,1.4]:
		for distance_value in [0.9,2.0]:
			rig.settings.panel_scale=scale_value; rig.settings.panel_distance=distance_value
			rig.monitor.configure(rig.settings); rig.monitor.place_in_front(rig.head)
			# 2.3.0: a far, small panel is enlarged to stay readable (>= 0.7 m width per metre).
			check(is_equal_approx(rig.monitor.screen.mesh.size.x,1.76*maxf(scale_value,0.7*distance_value)),"Velikost mesh odpovídá nastavení (s minimem čitelnosti)")
			check(is_equal_approx(rig.monitor.global_position.distance_to(rig.head.global_position),distance_value),"Panel respektuje vzdálenost")
			var target=rig.monitor.to_global(Vector3(rig.monitor.dimensions.x*0.25,rig.monitor.dimensions.y*0.25,0))
			check(rig.monitor.pixel_at(target+rig.monitor.global_basis.z,-rig.monitor.global_basis.z).distance_to(Vector2(1200,300))<0.02,"Převod ray/pixel respektuje změnu velikosti")
	rig.settings.panel_scale=1.0; rig.settings.panel_distance=1.25; rig.monitor.configure(rig.settings)
	check(not shell.diagnostics.visible and not shell.diagnostics.is_processing(),"Diagnostika je výchozím stavem vypnutá")
	shell.diagnostics.toggle(); shell.diagnostics.refresh()
	check(shell.diagnostics.text.contains("CPU/GPU časy: neměřeny") and shell.diagnostics.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Diagnostika uvádí skutečný rozsah a neblokuje paprsky")
	shell.diagnostics.toggle()
	shell.return_to_world()
	check(not rig.monitor.visible,"Monitor po návratu nepřekrývá svět")
	var yaw=shell.world.player.rotation.y
	rig.snap_turn(1.0)
	rig.snap_turn(1.0)
	check(is_equal_approx(shell.world.player.rotation.y,yaw-deg_to_rad(30)),"Snap turn jednou na vychýlení")
	rig.snap_turn(0)
	rig.snap_turn(-1)
	check(is_equal_approx(shell.world.player.rotation.y,yaw),"Snap turn po návratu joysticku")
	check(not rig.can_teleport(Vector3(16.5,1.4,12)),"Teleport do vzduchu odmítnut")
	check(not rig.can_teleport(Vector3(30,0,0)),"Teleport mimo budovu odmítnut")
	check(not rig.can_teleport(Vector3(21,0,13)),"Teleport do zdi odmítnut")
	for outside in [Vector3(0,0,3),Vector3(4,0,-11),Vector3(23,0,9.5),Vector3(15,0,3)]:
		check(not rig.can_teleport(outside),"Teleport do bývalých učeben a chodeb odmítnut %s" % outside)
	var head_tracker=XRPositionalTracker.new()
	head_tracker.name="head"
	head_tracker.type=XRServer.TRACKER_HEAD
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head_tracker)
	trackers.append(head_tracker)
	var left_tracker=controller("left_hand")
	var right_tracker=controller("right_hand")
	await physics()
	check(rig.left.get_has_tracking_data() and rig.right.get_has_tracking_data(),"Syntetické controller poses se připojí k XR uzlům")
	shell.ui.page="menu"
	shell.ui.draw_ui()
	shell.set_mode("menu")
	await frames()
	rig.monitor.point(shell.ui.ui_targets["menu:study"].get_global_rect().get_center())
	rig.monitor.click(true); rig.monitor.click(false); await frames()
	left_tracker.set_input("by_button",true)
	await physics()
	left_tracker.set_input("by_button",false)
	check(shell.mode=="menu" and shell.ui.page=="menu","Sledovaný VR ovladač vrátí Materiály do hlavního menu přes B/Y")
	shell.return_to_world()
	right_tracker.set_input("by_button",true)
	await frames()
	check(shell.mode=="pause","Skutečný XR input B otevře menu")
	right_tracker.set_input("by_button",false)
	var pause_buttons: Array = shell.overlay.find_children("*","Button",true,false)
	var material_buttons := pause_buttons.filter(func(control): return control.text=="Studijní materiály")
	check(material_buttons.size()==1,"Pauza ve VR nabízí tlačítko Studijní materiály")
	check(not pause_buttons.any(func(control): return control.text=="Kam jít"),"Pauza ve VR nemá Kam jít")
	if not material_buttons.is_empty():
		point_controller(left_tracker,material_buttons[0].get_global_rect().get_center())
		await physics()
		left_tracker.set_input("trigger_click",true)
		await physics()
		left_tracker.set_input("trigger_click",false)
		await frames()
		check(shell.mode=="app" and shell.ui.page=="Materiály" and shell.ui.ui_targets.has("materials:body"),
			"Spoušť v pauze otevře novou stránku s místními zápisy")
		left_tracker.set_input("by_button",true)
		await physics()
		left_tracker.set_input("by_button",false)
		check(shell.mode=="pause" and shell.pause_page=="main","B/Y z Materiálů vrátí pauzu ve VR")
	rig.settings.panel_scale=1.4; rig.settings.panel_distance=2.0
	rig.monitor.configure(rig.settings); rig.monitor.place_in_front(rig.head)
	var left_button=Button.new()
	left_button.position=Vector2(1250,800); left_button.size=Vector2(200,70)
	var left_clicked=[false]
	left_button.pressed.connect(func(): left_clicked[0]=true)
	rig.monitor.keyboard.get_parent().add_child(left_button)
	point_controller(left_tracker,Vector2(1300,830))
	point_controller(right_tracker,Vector2(100,100))
	await physics()
	left_tracker.set_input("trigger_click",true)
	await physics()
	left_tracker.set_input("trigger_click",false)
	await physics()
	check(left_clicked[0],"Levý trigger dokončí klik i při jiném směru pravého ovladače")
	left_button.queue_free()
	var slider=HSlider.new(); slider.position=Vector2(1250,650); slider.size=Vector2(220,60); slider.max_value=100
	rig.monitor.keyboard.get_parent().add_child(slider)
	point_controller(left_tracker,Vector2(1270,680)); await physics()
	left_tracker.set_input("trigger_click",true); await physics()
	point_controller(left_tracker,Vector2(1440,680)); await physics()
	left_tracker.set_input("trigger_click",false); await physics()
	check(slider.value>70,"Drag skutečného slideru po změně velikosti/vzdálenosti panelu")
	slider.queue_free()
	var scroll=ScrollContainer.new(); scroll.position=Vector2(1250,400); scroll.size=Vector2(250,180)
	var content=VBoxContainer.new(); scroll.add_child(content)
	for i in 24:
		var line=Label.new(); line.text="Posun "+str(i); line.custom_minimum_size.y=30; content.add_child(line)
	rig.monitor.keyboard.get_parent().add_child(scroll)
	point_controller(right_tracker,Vector2(1350,450)); await physics()
	right_tracker.set_input("primary",Vector2(0,-1))
	for i in 15: await physics_frame
	right_tracker.set_input("primary",Vector2.ZERO)
	check(scroll.scroll_vertical>0,"Skutečný scroll joystickem po změně panelu")
	scroll.queue_free()
	rig.settings.panel_scale=1.0; rig.settings.panel_distance=1.25; rig.monitor.configure(rig.settings)
	right_tracker.set_input("by_button",false)
	right_tracker.set_input("by_button",true)
	await frames()
	check(shell.mode=="world","Skutečný XR input B vrátí svět")
	right_tracker.set_input("by_button",false)
	rig.settings.locomotion="smooth"
	var before_move=shell.world.player.position
	left_tracker.set_input("primary",Vector2(0,1))
	for i in 12: await physics_frame
	left_tracker.set_input("primary",Vector2.ZERO)
	check(shell.world.player.position.distance_to(before_move)>0.1,"Levý joystick skutečně pohybuje kolizním tělem")
	rig.lose_focus()
	check(shell.mode=="pause" and not rig.focused,"Ztráta OpenXR focus pozastaví interakce")
	rig.focused=true
	shell.return_to_world()
	head_tracker.invalidate_pose("default")
	await physics()
	check(shell.mode=="pause" and rig.focused,"Dočasná ztráta head pose pozastaví svět bez ztráty session focus")
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await physics()
	right_tracker.set_input("by_button",true)
	right_tracker.set_input("by_button",false)
	await physics()
	check(shell.mode=="world","Po obnově tracking lze pokračovat bez restartu OpenXR")
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	# Room-scale boundary: a head that leaves the walls never takes the body out of 04.
	check(rig.teleport_to(Vector3(20.2,0,15)),"Příprava hranice místnosti")
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(1.6,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head_tracker)
	for i in 6: await physics()
	check(shell.ui.game.game_mode.is_english() and shell.world.conversation_room.contains_player(),"Fyzický krok hlavou ke zdi nevyvede hráče z učebny")
	XRServer.remove_tracker(head_tracker)
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	rig.head.position.x=0
	rig.position.x=0
	shell.save_and_menu()
	check(shell.mode=="menu" and rig.monitor.visible,"VR: Uložit a hlavní menu otevře menu na panelu")
	shell.request_play_mode("desktop")
	shell.enter_world()
	check(not shell.vr_active and shell.world.player.enabled and not root.use_xr,"Přepnutí zpět na desktop")
	check(shell.ui.get_viewport()==root,"UI se vrátí do desktopového viewportu")
	check(shell.ui.game.game_mode.is_english() and shell.world.conversation_room.contains_player(),"Přepnutí nechá hráče v učebně 04")
	var settings=Comfort.new()
	settings.locomotion="smooth"; settings.seated=true; settings.snap_degrees=45; settings.panel_scale=1.2; settings.panel_distance=1.7
	check(settings.save_settings()==OK,"Uložení VR komfortu")
	var restored=Comfort.new(); restored.load_settings()
	check(restored.locomotion=="smooth" and restored.seated and restored.snap_degrees==45,"Obnova VR komfortu")
	check(is_equal_approx(restored.panel_scale,1.2) and is_equal_approx(restored.panel_distance,1.7),"Trvalá velikost a vzdálenost panelu")
	check(shell.ui.game.save()==OK,"Uložení společné pozice")
	check(Saves.export_progress("user://academy_test_xr_transfer.json")==OK,"Export přenositelného postupu")
	shell.ui.game.conversation.progress.attempts.append({"id":"CONV-HOTEL-B1P-01","score":1,"total":1})
	shell.ui.game.save()
	check(Saves.import_progress("user://academy_test_xr_transfer.json")==OK,"Import přenositelného postupu")
	check(Saves.load_game().conversation.get("attempts",[]).is_empty(),"Import obnovil původní výsledky")
	var invalid=FileAccess.open("user://academy_test_xr_invalid.json",FileAccess.WRITE)
	invalid.store_string("{broken"); invalid.close()
	var before=FileAccess.get_file_as_string(Saves.save_path())
	check(Saves.import_progress("user://academy_test_xr_invalid.json")==ERR_INVALID_DATA,"Vadný import odmítnut")
	check(FileAccess.get_file_as_string(Saves.save_path())==before,"Vadný import nezmění save")
	print("XR_MODES: %d checks, %d failures; synthetic tests, no hardware tracking claim" % [checks,failures])
	shell.queue_free()
	await frames()
	quit(1 if failures else 0)
