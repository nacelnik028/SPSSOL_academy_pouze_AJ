extends SceneTree

# PICO 4 standalone: joystick locomotion, comfort options and the rendering
# profile. Synthetic XR trackers drive the real rig and physics; with graphics
# the Compatibility renderer also measures draw calls before/after the profile.
# Hardware tracking, the headset frame rate and comfort for a human player are
# NOT claimed here (PerfLog reports the real numbers through adb logcat).
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
const Locomotion=preload("res://scripts/xr/Locomotion.gd")
const Profile=preload("res://scripts/xr/PicoPerformance.gd")
const Vignette=preload("res://scripts/xr/ComfortVignette.gd")
var shell
var rig
var checks=0
var failures=0
var trackers=[]
var head_tracker: XRPositionalTracker
var left_tracker: XRControllerTracker
var right_tracker: XRControllerTracker
var graphics: bool=DisplayServer.get_name()!="headless"
var shots_dir="res://docs/ui-review/pico/"
const FREE := Vector3(16.5,0.02,12.5)
# Minimum effect of the PICO profile on the single room 04 (just below the values measured 9. 12. 2026).
const OCCLUDERS := 6
const LABELS := 30
const DETAILS := 200
const LIGHTS := 4
const VERTEX_MATERIALS := 15

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_pico_vr_"+tag+".json"
	Display.path_override="user://academy_test_pico_vr_"+tag+".cfg"
	Comfort.path_override="user://academy_test_pico_vr_"+tag+"_vr.cfg"
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 8):
	for i in count: await process_frame

func physics(count: int = 4):
	for i in count: await physics_frame

func controller(name_value: String) -> XRControllerTracker:
	var tracker=XRControllerTracker.new()
	tracker.name=name_value
	tracker.type=XRServer.TRACKER_CONTROLLER
	for input in ["trigger_click","grip_click","by_button","ax_button","primary_click","menu_button"]: tracker.set_input(input,false)
	tracker.set_input("primary",Vector2.ZERO)
	aim(tracker,Basis())
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

func aim(tracker: XRControllerTracker, basis: Basis):
	var at=Vector3(0.25 if tracker.name=="right_hand" else -0.25,1.2,-0.2)
	tracker.set_pose("aim",Transform3D(basis,at),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_pose("grip",Transform3D(basis,at),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func look(basis: Basis, at: Vector3 = Vector3(0,1.68,0)):
	head_tracker.set_pose("default",Transform3D(basis,at),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func place(at: Vector3, yaw: float):
	shell.world.player.global_position=at
	shell.world.player.rotation.y=yaw
	shell.world.player.velocity=Vector3.ZERO
	# Like a real teleport: horizontal reset only, the calibrated height stays.
	rig.position=Vector3(0,rig.position.y,0)
	await physics(3)

# Holds a stick for a number of physics ticks and returns the body displacement.
func hold(tracker: XRControllerTracker, stick: Vector2, ticks: int) -> Vector3:
	var start: Vector3=shell.world.player.global_position
	tracker.set_input("primary",stick)
	await physics(ticks)
	tracker.set_input("primary",Vector2.ZERO)
	await physics(2)
	return shell.world.player.global_position-start

func run():
	settings_checks()
	helper_checks()
	shell=load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.ui.ui_targets["menu:primary"].pressed.emit()
	await frames()
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell=shell
	shell.xr_rig=rig
	shell.world.player.add_child(rig)
	shell.vr_active=true
	rig.activate(false)
	head_tracker=XRPositionalTracker.new()
	head_tracker.name="head"
	head_tracker.type=XRServer.TRACKER_HEAD
	XRServer.add_tracker(head_tracker); trackers.append(head_tracker)
	look(Basis())
	left_tracker=controller("left_hand")
	right_tracker=controller("right_hand")
	shell.set_mode("world")
	await physics(4)
	check(rig.left.get_has_tracking_data() and rig.right.get_has_tracking_data(),"Syntetické ovladače mají tracking")
	check(rig.settings.locomotion=="smooth","Nová instalace chodí joystickem")
	await locomotion_checks()
	await turn_checks()
	await comfort_checks()
	await transition_checks()
	await profile_checks()
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.queue_free()
	await frames()
	print("PICO_VR: %d checks, %d failures; synthetic XR + desktop Compatibility, no headset FPS claim" % [checks,failures])
	quit(1 if failures else 0)

func settings_checks():
	var fresh=Comfort.new()
	check(fresh.locomotion=="smooth" and fresh.turn_mode=="snap" and fresh.vignette=="mild" and fresh.move_hand=="left" and fresh.refresh_rate==72,"Výchozí komfort: chůze joystickem, snap turn, mírná vinětka, 72 Hz")
	check(fresh.haptics,"V nové konfiguraci jsou vibrace zapnuté")
	# Version 1 files always contained the forced default "teleport".
	var legacy=ConfigFile.new()
	legacy.set_value("comfort","locomotion","teleport"); legacy.set_value("comfort","snap_degrees",45); legacy.set_value("comfort","seated",true)
	legacy.save(Comfort.path_override)
	var migrated=Comfort.new(); migrated.load_settings()
	check(migrated.locomotion=="smooth" and migrated.snap_degrees==45 and migrated.seated,"Starý soubor v1 přejde na chůzi joystickem a zachová ostatní volby")
	legacy.set_value("comfort","version",2)
	legacy.save(Comfort.path_override)
	migrated.load_settings()
	check(migrated.locomotion=="teleport" and migrated.haptics,"V2 zachová vědomě zvolený teleport a dostane výchozí vibrace")
	var chosen=Comfort.new()
	chosen.locomotion="teleport"; chosen.turn_mode="smooth"; chosen.turn_speed=120; chosen.move_direction="hand"; chosen.vignette="strong"; chosen.move_hand="right"; chosen.refresh_rate=90; chosen.speed=2.2; chosen.height_offset=0.24
	chosen.haptics = false
	check(chosen.save_settings()==OK,"Uložení komfortu v3")
	var restored=Comfort.new(); restored.load_settings()
	check(restored.locomotion=="teleport" and not restored.haptics,"V3 obnoví teleport i vypnuté vibrace")
	check(restored.turn_mode=="smooth" and restored.turn_speed==120 and restored.move_direction=="hand" and restored.vignette=="strong" and restored.move_hand=="right" and restored.refresh_rate==90 and is_equal_approx(restored.speed,2.2) and is_equal_approx(restored.height_offset,0.24),"Všechny nové volby včetně výšky postavy se obnoví")
	var broken=ConfigFile.new()
	broken.set_value("comfort","version",3)
	broken.set_value("comfort","haptics","false")
	for item in [["locomotion","fly"],["turn_mode",3],["turn_speed",999],["move_direction","feet"],["vignette","max"],["move_hand","both"],["refresh_rate",120],["speed",INF]]: broken.set_value("comfort",item[0],item[1])
	broken.save(Comfort.path_override)
	var safe=Comfort.new(); safe.load_settings()
	check(safe.locomotion=="smooth" and safe.turn_mode=="snap" and safe.turn_speed==90 and safe.move_direction=="head" and safe.vignette=="mild" and safe.move_hand=="left" and safe.refresh_rate==72 and safe.haptics and is_equal_approx(safe.speed,1.8),"Neplatné hodnoty se ignorují")
	safe.reset_comfort()
	check(safe.locomotion=="smooth" and safe.turn_mode=="snap","Výchozí pohyb lze obnovit")
	Comfort.new().save_settings()

func helper_checks():
	check(Locomotion.deadzone(Vector2(0.1,0.1))==Vector2.ZERO,"Mrtvá zóna pohlcuje drift joysticku")
	check(Locomotion.deadzone(Vector2(0,1)).is_equal_approx(Vector2(0,1)),"Plné vychýlení = plná rychlost")
	var half=Locomotion.deadzone(Vector2(0,0.59)).y
	check(half>0.45 and half<0.55,"Mrtvá zóna je přeškálovaná plynule")
	check(Locomotion.deadzone(Vector2(INF,0))==Vector2.ZERO,"Neplatný vstup nepohne hráčem")
	check(Locomotion.flat_forward(Basis()).is_equal_approx(Vector3.FORWARD),"Rovný pohled jde dopředu")
	var down=Basis(Vector3.RIGHT,deg_to_rad(-89.0))
	var up=Basis(Vector3.RIGHT,deg_to_rad(89.0))
	check(Locomotion.flat_forward(down).dot(Vector3.FORWARD)>0.99 and Locomotion.flat_forward(up).dot(Vector3.FORWARD)>0.99,"Pohled dolů i nahoru stále chodí tam, kam hráč stojí čelem")
	var yawed=Basis(Vector3.UP,PI/2)
	check(Locomotion.direction(yawed,Vector2(0,1)).is_equal_approx(Vector3.LEFT),"Otočení o 90° mění směr chůze")
	check(Locomotion.direction(Basis(),Vector2(1,0)).is_equal_approx(Vector3.RIGHT),"Úkrok doprava")
	check(Locomotion.direction(Basis(Vector3.FORWARD,0.6),Vector2(0,1)).length()>0.99,"Naklonění hlavy nezpomalí chůzi")
	check(is_equal_approx(Locomotion.smooth_turn_angle(1.0,90,1.0),-PI/2),"Plynulé otáčení 90°/s")
	check(Locomotion.smooth_turn_angle(0.1,90,1.0)==0.0,"Otáčení má mrtvou zónu")

func locomotion_checks():
	await place(FREE,0.0)
	var walked=await hold(left_tracker,Vector2(0,1),36)
	var expected=rig.settings.speed*36.0/Engine.physics_ticks_per_second
	check(walked.z< -expected*0.75 and absf(walked.x)<0.05,"Levý joystick vpřed chodí ve směru pohledu (%.2f m)" % -walked.z)
	check(walked.length()<expected*1.15,"Rychlost chůze odpovídá nastavení")
	await physics(30)
	check(not rig.vignette.visible,"Vinětka po zastavení plynule zmizí")
	var back=await hold(left_tracker,Vector2(0,-1),20)
	check(back.z>0.3,"Joystick vzad couvá")
	var side=await hold(left_tracker,Vector2(1,0),20)
	check(side.x>0.3 and absf(side.z)<0.05,"Joystick do strany = úkrok")
	var drift=await hold(left_tracker,Vector2(0.1,-0.12),30)
	check(drift.length()<0.01,"Drift v mrtvé zóně nehýbe hráčem")
	var right_stick=await hold(right_tracker,Vector2(0,1),20)
	check(right_stick.length()<0.01 and not rig.teleporting,"Pravý joystick ve výchozím stavu nechodí ani neteleportuje (je jen na otáčení)")
	# Looking right (head yaw -90°) walks right with the default head direction.
	look(Basis(Vector3.UP,-PI/2)); await physics(2)
	var head_dir=await hold(left_tracker,Vector2(0,1),24)
	check(head_dir.x>0.4 and absf(head_dir.z)<0.1,"Směr chůze sleduje hlavu")
	rig.settings.move_direction="hand"
	aim(left_tracker,Basis(Vector3.UP,PI/2)); await physics(2)
	var hand_dir=await hold(left_tracker,Vector2(0,1),24)
	check(hand_dir.x< -0.4 and absf(hand_dir.z)<0.1,"Volba Kam míří ovladač chodí podle levého ovladače")
	rig.settings.move_direction="head"
	aim(left_tracker,Basis()); look(Basis()); await physics(2)
	# Teleport aiming freezes walking; teleport-only mode ignores the stick.
	rig.teleporting=true
	var aiming=await hold(left_tracker,Vector2(0,1),12)
	rig.teleporting=false; rig.marker.hide(); rig.teleport_line.hide()
	check(aiming.length()<0.01,"Během míření teleportu se nechodí")
	rig.settings.locomotion="teleport"
	# 2.3.0: in teleport-only mode the walking stick pushed forward aims a
	# teleport instead of walking; pulling back cancels without moving.
	var only_start: Vector3=shell.world.player.global_position
	left_tracker.set_input("primary",Vector2(0,1))
	await physics(20)
	var only_teleport: Vector3=shell.world.player.global_position-only_start
	check(only_teleport.length()<0.01 and rig.teleporting,"Režim Jen teleport joystickem nechodí, jen míří teleport")
	left_tracker.set_input("primary",Vector2(0,-1)); await physics(2)
	left_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(not rig.teleporting and (shell.world.player.global_position-only_start).length()<0.01,"Stažení joysticku zpět míření zruší")
	rig.settings.locomotion="smooth"
	# Real controller input: the walking stick's click aims and releases a teleport.
	await place(FREE,0.0)
	left_tracker.set_input("primary_click",true); await physics(3)
	check(rig.teleporting and rig.teleport_line.visible,"Klik joysticku ukáže oblouk teleportu")
	var line_mesh=rig.teleport_line.mesh
	await physics(3)
	check(rig.teleport_line.mesh==line_mesh,"Oblouk teleportu nealokuje nový mesh každý snímek")
	left_tracker.set_input("primary_click",false); await physics(3)
	check(not rig.teleporting and not rig.teleport_line.visible,"Uvolnění kliku ukončí míření")
	# Collisions: walking into the solid east wall of 04 stops at the wall.
	await place(Vector3(19.5,0.02,15),-PI/2)
	check(rig.can_teleport(Vector3(19.5,0,15)),"Start u zdi je volný")
	var wall=await hold(left_tracker,Vector2(0,1),150)
	var final_x=shell.world.player.global_position.x
	check(wall.x>0.8 and final_x<20.87,"Chůze joystickem se zastaví o zeď (x=%.2f)" % final_x)
	# Left-handed layout: the right stick walks and the left stick turns.
	await place(FREE,0.0)
	rig.settings.move_hand="right"
	var lefty=await hold(right_tracker,Vector2(0,1),24)
	check(lefty.z< -0.4,"Pro leváky chodí pravý joystick")
	var yaw=shell.world.player.rotation.y
	left_tracker.set_input("primary",Vector2(1,0)); await physics(3); left_tracker.set_input("primary",Vector2.ZERO); await physics(3)
	check(is_equal_approx(wrapf(yaw-shell.world.player.rotation.y,-PI,PI),deg_to_rad(rig.settings.snap_degrees)),"Pro leváky otáčí levý joystick")
	right_tracker.set_input("primary_click",true); await physics(2)
	check(rig.teleporting,"Pro leváky teleportuje klik pravého joysticku")
	right_tracker.set_input("primary_click",false); await physics(2)
	check(rig.walk_hint().begins_with("Pravý joystick: chůze") and rig.controls_hint().contains("Levý joystick: otáčení"),"Nápověda odpovídá zvolené ruce")
	rig.settings.move_hand="left"
	check(rig.wrist.last_title != "" and rig.wrist.last_detail != "","Zápěstí má stručnou kontextovou nápovědu")
	check(shell.controls_help_text().begins_with("Levý joystick: chůze"),"Nápověda ovládání VR popisuje chůzi joystickem")

func turn_checks():
	await place(FREE,0.0)
	look(Basis(),Vector3(0.3,1.68,0.2)); await physics(3)
	rig.settings.turn_mode="smooth"; rig.settings.turn_speed=90
	var yaw=shell.world.player.rotation.y
	var head_before=rig.head.global_position
	right_tracker.set_input("primary",Vector2(1,0))
	await physics(Engine.physics_ticks_per_second)
	right_tracker.set_input("primary",Vector2.ZERO)
	await physics(2)
	var turned=wrapf(yaw-shell.world.player.rotation.y,-PI,PI)
	check(absf(turned-PI/2)<0.12,"Plynulé otáčení doprava ~90° za sekundu (%.1f°)" % rad_to_deg(turned))
	var shift=Vector2(rig.head.global_position.x-head_before.x,rig.head.global_position.z-head_before.z).length()
	check(shift<0.03,"Otáčení kolem hlavy neposouvá pohled (%.3f m)" % shift)
	rig.settings.turn_mode="snap"
	look(Basis()); await physics(2)

func comfort_checks():
	await place(FREE,0.0)
	var plain: Array=await edge_and_center() if graphics else []
	rig.settings.vignette="mild"
	left_tracker.set_input("primary",Vector2(0,1)); await physics(20)
	var mild: float=rig.vignette.amount
	check(rig.vignette.visible and mild>0.3,"Vinětka ztmaví okraje během chůze")
	rig.settings.vignette="strong"; await physics(20)
	check(rig.vignette.amount>mild,"Silná vinětka je silnější")
	if graphics:
		var dimmed: Array=await edge_and_center()
		check(dimmed[0]<plain[0]*0.5+0.004 and dimmed[1]>plain[1]*0.6,"Vinětka v Compatibility rendereru ztmaví okraj a nechá střed (%.3f→%.3f, střed %.3f→%.3f)" % [plain[0],dimmed[0],plain[1],dimmed[1]])
	rig.settings.vignette="off"; await physics(20)
	check(not rig.vignette.visible,"Vypnutá vinětka se neukáže")
	left_tracker.set_input("primary",Vector2.ZERO); await physics(30)
	rig.settings.vignette="mild"; await physics(4)
	check(not rig.vignette.visible and rig.vignette.amount<0.01,"Ve stoji je vinětka skrytá")
	# Player height: +10 cm by default, adjustable, also on top of seated play.
	check(is_equal_approx(rig.settings.height_offset,0.1) and absf(rig.position.y-0.1)<0.001,"Postava je ve výchozím stavu o 10 cm vyšší (%.3f)" % rig.position.y)
	for hop in 8:
		rig.teleport_to(Vector3(14.5+hop*0.4,0,12.5)); await physics(3)
	var stepped=await hold(left_tracker,Vector2(0,-1),20)
	check(absf(rig.position.y-0.1)<0.001 and stepped.length()>0.2,"Opakované teleporty ani chůze nemění výšku očí (%.3f)" % rig.position.y)
	rig.settings.height_offset=0.3; rig.calibrate_height()
	check(is_equal_approx(rig.position.y,0.3),"Výšku postavy lze zvýšit")
	rig.settings.seated=true; rig.calibrate_height()
	check(is_equal_approx(rig.position.y,maxf(0.0,1.68-rig.head.position.y)+0.3),"Výška platí i při hraní vsedě")
	rig.settings.seated=false; rig.settings.height_offset=0.1; rig.calibrate_height()
	# The menu panel never sinks into a wall: it moves in front and keeps its apparent size.
	await place(Vector3(20.15,0.02,15),-PI/2); look(Basis()); await physics(3)
	rig.monitor.configure(rig.settings); rig.monitor.place_in_front(rig.head)
	var wall_gap: float=20.875-rig.head.global_position.x
	var panel_gap: float=rig.head.global_position.distance_to(rig.monitor.global_position)
	check(panel_gap<wall_gap-0.05 and rig.monitor.global_position.x<20.85,"Panel u zdi je před zdí, ne v ní (%.2f m, zeď %.2f m)" % [panel_gap,wall_gap])
	check(is_equal_approx(rig.monitor.dimensions.x/1.76,panel_gap/1.25),"Panel u zdi se zmenší úměrně, zdánlivá velikost zůstane")
	check(rig.monitor.pixel_at(rig.monitor.global_position+rig.monitor.global_basis.z,-rig.monitor.global_basis.z).distance_to(Vector2(800,600))<0.5,"Paprsek míří správně i na zmenšený panel")
	await place(FREE,0.0); look(Basis()); await physics(3)
	rig.monitor.place_in_front(rig.head)
	check(is_equal_approx(rig.monitor.dimensions.x,1.76) and is_equal_approx(rig.head.global_position.distance_to(rig.monitor.global_position),1.25),"Ve volném prostoru má panel plnou velikost a vzdálenost")
	shell.pause_menu(); await frames()
	check(not rig.vignette.visible,"Otevřený panel vinětku vypne")
	shell.show_vr_settings(); await frames()
	var options=shell.overlay.find_children("*","OptionButton",true,false)
	check(options.size()>=8,"Komfort VR nabízí volby pohybu, směru, ruky, otáčení, vinětky a frekvence")
	var captions=[]
	for option in options: captions.append(option.get_item_text(option.selected))
	check(captions.has("Chůze joystickem + teleport kliknutím (výchozí)"),"Výchozí pohyb je chůze joystickem")
	options[0].select(1); options[0].item_selected.emit(1)
	check(rig.settings.locomotion=="teleport","Volba v panelu mění pohyb")
	options[0].select(0); options[0].item_selected.emit(0)
	shell.return_to_world(); await frames()

# The whole game is room 04: walking inside it never writes the save and never
# rebuilds the hidden UI page (both caused 100+ ms hitches on the headset); a
# body that ends up outside the walls returns to the entrance.
func transition_checks():
	var game=shell.ui.game
	await place(FREE,0.0); game.reconcile_room(); await physics(3)
	var writes=[0]
	var counter=func(): writes[0]+=1
	game.persistence_changed.connect(counter)
	shell.world.player.global_position=Vector3(13.5,0.02,16)
	var started=Time.get_ticks_usec()
	game.reconcile_room()
	var spent=(Time.get_ticks_usec()-started)/1000.0
	Saves.wait_for_background()
	check(game.game_mode.is_english() and writes[0]==0,"Chůze po učebně nic neukládá (%d×)" % writes[0])
	shell.world.player.global_position=Vector3(23,0.02,9.5)
	await physics(3); await frames(2)
	check(game.game_mode.is_english() and shell.world.conversation_room.contains_player(),"Hráč za stěnou se vrátí do učebny")
	check(shell.world.player.global_position.distance_to(shell.world.conversation_room.ENTRANCE)<0.1,"… přímo ke vstupu do předsíně")
	game.persistence_changed.disconnect(counter)
	shell.set_mode("app")
	check(not shell.ui.stale and shell.ui.visible,"Zobrazení panelu stránku dokreslí")
	shell.return_to_world(); await frames()
	print("PICO_VR reconcile in 04 %.2f ms" % spent)

func profile_checks():
	check(not Profile.wanted(),"Desktop bez --pico-profile mobilní profil nepoužije")
	shell.apply_vr_quality()
	check(shell.pico_profile==null,"PC VR zachová plnou kvalitu")
	var views=[["vstup",shell.world.conversation_room.ENTRANCE,PI/2],["predsin",Vector3(16.5,0.02,13),PI/2],["scena",Vector3(9,0.02,17.3),PI/2]]
	var before={}
	if graphics:
		for view in views: before[view[0]]=await sample(view,"before")
	var profile=Profile.new()
	var report: Dictionary=profile.apply(shell.world,shell.world.get_viewport())
	print("PICO_VR profile report ",report)
	check(report.occluders>=OCCLUDERS and report.labels>=LABELS and report.details>=DETAILS and report.lights>=LIGHTS,"Profil přidal occludery, vzdálenosti detailů a útlum světel %s" % str(report))
	check(shell.world.get_viewport().use_occlusion_culling and shell.world.get_viewport().msaa_3d==Viewport.MSAA_2X,"Occlusion culling a MSAA 2×")
	# Custom lit shaders: server_floor (01/02) at least; raised_floor of 03 was
	# removed by the 03/04 texture work. The exact per-surface check follows.
	check(report.vertex_materials>=VERTEX_MATERIALS,"Osvětlení po vrcholech pro materiály")
	var per_pixel_lit=0
	for node in shell.world.find_children("*","MeshInstance3D",true,false):
		var material=node.material_override
		if material is BaseMaterial3D and material.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL and not node.get_meta("pico_keep",false): per_pixel_lit+=1
		if material is ShaderMaterial and material.shader!=null and material.shader.get_mode()==Shader.MODE_SPATIAL and not material.shader.code.contains("unshaded") and not material.shader.code.contains("vertex_lighting"): per_pixel_lit+=1
	check(per_pixel_lit==0,"Žádná osvětlená plocha nezůstala se světly po pixelech (%d)" % per_pixel_lit)
	check(rig.vignette.material_override.shader.code.contains("unshaded") and not rig.vignette.material_override.shader.code.contains("vertex_lighting"),"Vinětka zůstala beze změny")
	check(rig.monitor.screen.material_override.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"Panel menu zůstal neosvětlený a ostrý")
	for node in shell.world.find_children("*","WorldEnvironment",true,false): check(not node.environment.glow_enabled,"Bloom vypnutý (ušetří post-process)")
	var faded=true
	for light in shell.world.find_children("*","Light3D",true,false):
		if light.shadow_enabled: faded=false
		if not light is DirectionalLight3D and not light.distance_fade_enabled: faded=false
	check(faded,"Světla bez stínů a s útlumem na dálku")
	for particles in shell.world.find_children("*","CPUParticles3D",true,false): check(not particles.visible and not particles.emitting,"Prach vypnutý")
	var doors_free=true
	for node in shell.world.find_children("PicoOccluder","OccluderInstance3D",true,false):
		if not Profile.static_branch(node.get_parent(),shell.world): doors_free=false
	check(doors_free,"Dveře ani interaktivní předměty nejsou occludery")
	check(rig.vignette.visibility_range_end==0.0 and rig.teleport_line.visibility_range_end==0.0,"Vinětka a oblouk teleportu se nikdy neořezávají")
	var probe=MeshInstance3D.new(); var box=BoxMesh.new(); box.size=Vector3(0.05,0.05,0.05); probe.mesh=box
	shell.world.add_child(probe)
	check(probe.visibility_range_end>=Profile.DETAIL_MIN_RANGE,"Později vytvořený detail dostane vzdálenost automaticky")
	probe.queue_free()
	var count: int=report.occluders
	profile.apply(shell.world,shell.world.get_viewport())
	check(profile.report.occluders==count,"Opakované použití profilu nepřidá duplicitní occludery")
	# Interaction does not depend on rendering: rays still hit the boards of the anteroom.
	await place(Vector3(13.5,0.02,11.5),PI/2)
	check(not rig.ray_hit(rig.right,3.0).is_empty(),"Paprsek ovladače dál zasahuje skutečné cíle")
	var log_node=preload("res://scripts/xr/PerfLog.gd").new(); log_node.shell=shell; shell.world.add_child(log_node)
	var line: String=log_node.summary()
	check(line.begins_with("ACADEMY_PERF fps=") and line.contains("draw=") and line.contains("mode=world"),"Výkonový záznam pro adb logcat")
	log_node.queue_free()
	if graphics:
		var lines=["| Pohled | Draw calls před | po | Trojúhelníky před | po |","|---|---:|---:|---:|---:|"]
		for view in views:
			var after: Array=await sample(view,"after")
			var old: Array=before[view[0]]
			lines.append("| %s | %d | %d | %d | %d |" % [view[0],old[0],after[0],old[1],after[1]])
			check(after[0]<=700,"%s: nejvýš 700 draw calls (%d)" % [view[0],after[0]])
			if old[0]>1500: check(after[0]*3<old[0],"%s: draw calls aspoň 3× méně (%d → %d)" % [view[0],old[0],after[0]])
		print("\n".join(lines))
		if "--screenshots" in OS.get_cmdline_user_args():
			var report_file=FileAccess.open(shots_dir+"draw-calls.md",FileAccess.WRITE)
			report_file.store_string("# Draw calls v Compatibility rendereru (PC, pohled 1280×720)\n\n"+"\n".join(lines)+"\n")
			report_file.close()

# Mean luminance of the left edge band (mid height) and of the view centre.
func edge_and_center() -> Array:
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	var size: Vector2i=image.get_size()
	var edge=0.0; var center=0.0
	for y in range(size.y/2-20,size.y/2+20,4):
		for x in range(0,8,2): edge+=image.get_pixel(x,y).get_luminance()
		for x in range(size.x/2-8,size.x/2+8,4): center+=image.get_pixel(x,y).get_luminance()
	return [edge/40.0,center/40.0]

func sample(view: Array, phase: String) -> Array:
	await place(view[1],view[2])
	look(Basis()); await frames(6)
	var draws=0.0; var primitives=0.0
	for i in 4:
		await process_frame
		draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	if "--screenshots" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots_dir+phase+"-"+view[0]+".png")
	return [roundi(draws/4.0),roundi(primitives/4.0)]
