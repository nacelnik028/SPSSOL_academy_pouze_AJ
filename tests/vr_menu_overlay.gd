extends SceneTree

# P0-2 (audit 2.3.0): nothing from the world may draw over the VR menu panel.
# For every room the head is placed in front of floating signs and device
# labels (Label3D without a collider behind them) and of the nearest label,
# the pause menu is opened there and — with graphics — the head view is
# rendered twice: with the world and with the world hidden. Every sampled
# pixel inside the panel must be identical, so no sign, label, arrow or thin
# decoration covers the menu. Extreme panel sizes and distances are included.
# Headless runs check the material contract only. The PICO 4 itself is NOT
# claimed here.
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var checks=0
var failures=0
var trackers=[]
var head_tracker: XRPositionalTracker
var left_tracker: XRControllerTracker
var right_tracker: XRControllerTracker
var graphics: bool=DisplayServer.get_name()!="headless"
var shots_dir="res://docs/ui-review/vr-menu-overlay/"
var covering=0
var compared=0

func _init():
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots-dir="): shots_dir=argument.trim_prefix("--shots-dir=")
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_vr_overlay_"+tag+".json"
	Display.path_override="user://academy_test_vr_overlay_"+tag+".cfg"
	Comfort.path_override="user://academy_test_vr_overlay_"+tag+"_vr.cfg"
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 6):
	for i in count: await process_frame

func physics(count: int = 2):
	for i in count: await physics_frame

func controller(name_value: String) -> XRControllerTracker:
	var tracker=XRControllerTracker.new()
	tracker.name=name_value
	tracker.type=XRServer.TRACKER_CONTROLLER
	for input in ["trigger_click","grip_click","by_button","ax_button","primary_click","menu_button"]: tracker.set_input(input,false)
	tracker.set_input("primary",Vector2.ZERO)
	# Far below and behind the player: the controllers stay out of the rendered view.
	var pose=Transform3D(Basis(Vector3.UP,PI),Vector3(0.25 if name_value=="right_hand" else -0.25,-6.0,6.0))
	tracker.set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_pose("grip",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

func run():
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
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head_tracker); trackers.append(head_tracker)
	left_tracker=controller("left_hand")
	right_tracker=controller("right_hand")
	await physics(4)
	material_checks()
	await overlay_state_checks()
	if graphics: await transparency_checks()
	var mask: int=shell.world.player.collision_mask
	shell.world.player.collision_mask=0
	var world=shell.world
	# The whole world of this edition is room 04: the entrance and the anteroom.
	var rooms=[
		["konverzace",world.conversation_room,world.conversation_room.entrance_position()],
		["predsin",world.conversation_room,world.conversation_room.ANTEROOM_SPOT],
	]
	for room in rooms: await room_checks(room[0],room[1],room[2])
	shell.world.player.collision_mask=mask
	if graphics: check(covering>=2,"Test skutečně postavil panel za plovoucí popisky (%d situací)" % covering)
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.queue_free()
	await frames()
	print("VR_MENU_OVERLAY: %d checks, %d failures, %d panel views compared, %d with a label in front of the panel; synthetic XR, no headset claim" % [checks,failures,compared,covering])
	quit(1 if failures else 0)

func material_checks():
	var screen: MeshInstance3D=rig.monitor.screen
	var material: StandardMaterial3D=screen.material_override
	check(material.no_depth_test and material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED,"Panel menu se kreslí bez testu hloubky v průhledném průchodu")
	check(material.render_priority==rig.monitor.RENDER_PRIORITY and rig.OVERLAY_PRIORITY>rig.monitor.RENDER_PRIORITY,"Paprsky mají vyšší prioritu než panel")
	var highest=-200
	var offender=""
	for node in shell.world.find_children("*","GeometryInstance3D",true,false):
		if rig.monitor.is_ancestor_of(node) or rig.is_ancestor_of(node) or node is MeshInstance3D and node.get_parent()==rig.vignette: continue
		if node.get_parent()==rig.head: continue
		var priority=-200
		if node is Label3D: priority=maxi(node.render_priority,node.outline_render_priority)
		elif node is MeshInstance3D and node.material_override is Material: priority=node.material_override.render_priority
		if priority>highest: highest=priority; offender=node.name
	check(highest<rig.monitor.RENDER_PRIORITY,"Žádný objekt světa nemá prioritu vykreslení nad panelem (nejvyšší %d: %s)" % [highest,offender])

func overlay_state_checks():
	shell.set_mode("world"); await frames(2)
	check(rig.wrist.visible and not rig.overlay_on,"Ve světě je HUD na zápěstí vidět a ovladače se kreslí normálně")
	shell.pause_menu(); await frames(2)
	check(rig.monitor.visible and rig.overlay_on and not rig.wrist.visible,"V menu je HUD na zápěstí skrytý a ovladače se kreslí nad panelem")
	for part in rig.overlay_parts:
		check(part[0].material_override==part[2] and part[2].no_depth_test,"Paprsek používá překryvný materiál: "+part[0].name)
	# A ray aimed at the panel ends on its surface.
	var monitor=rig.monitor
	var pose=Transform3D(monitor.global_basis,monitor.global_position+monitor.global_basis.z*0.7)
	right_tracker.set_pose("aim",rig.global_transform.affine_inverse()*pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await physics(3)
	var beam: MeshInstance3D=rig.beams[rig.right]
	check(absf(beam.scale.z*rig.BEAM_LENGTH-0.7)<0.03,"Paprsek končí na panelu (%.2f m)" % (beam.scale.z*rig.BEAM_LENGTH))
	var away=Transform3D(Basis(Vector3.UP,PI),Vector3(0.25,-6.0,6.0))
	right_tracker.set_pose("aim",away,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await physics(3)
	check(is_equal_approx(beam.scale.z,1.0),"Paprsek mimo panel má plnou délku")
	shell.return_to_world(); await frames(2)
	check(rig.wrist.visible and not rig.overlay_on and is_equal_approx(beam.scale.z,1.0),"Po zavření menu se vše vrátí")

# User report 21. 11.: a big black box around the pause menu and an empty grey
# strip under menus. The panel texture is now transparent outside real UI.
func panel_alpha(at: Vector2i) -> float:
	rig.monitor.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	await frames(2)
	await RenderingServer.frame_post_draw
	return rig.monitor.viewport.get_texture().get_image().get_pixelv(at).a

func transparency_checks():
	shell.pause_menu(); await frames(4)
	var card: Control=shell.overlay.find_child("CompactPause",true,false)
	check(card!=null,"Ve VR je kompaktní karta pauzy")
	if card!=null:
		var inside: Vector2i=Vector2i(card.get_global_rect().get_center())
		check(await panel_alpha(inside)>0.99,"Karta pauzy je neprůhledná a čitelná")
	check(await panel_alpha(Vector2i(60,60))<0.05,"Kolem karty pauzy není černý box (roh panelu je průhledný)")
	check(await panel_alpha(Vector2i(800,1050))<0.05,"Pás pro klávesnici je bez klávesnice průhledný (pauza)")
	shell.open_pause_materials(); await frames(4)
	check(await panel_alpha(Vector2i(800,450))>0.99,"Pracovní obrazovka má neprůhledný podklad")
	check(await panel_alpha(Vector2i(800,1050))<0.05,"Pod menu není šedý pruh (pás klávesnice je průhledný)")
	var field=LineEdit.new(); field.position=Vector2(200,400); field.size=Vector2(500,46)
	rig.monitor.keyboard.get_parent().add_child(field); await frames(2)
	field.grab_focus(); rig.monitor.keyboard.track_focus(); await frames(2)
	check(rig.monitor.keyboard.visible and await panel_alpha(Vector2i(800,1050))>0.99,"S otevřenou klávesnicí je pás vidět")
	rig.monitor.keyboard.dismiss(); field.queue_free(); await frames(2)
	shell.return_to_world(); await frames(2)

func room_labels(room_root: Node, main: bool) -> Array:
	var others=[shell.world.conversation_room]
	var found=[]
	for label in room_root.find_children("*","Label3D",true,false):
		if not label.is_visible_in_tree() or label.text.strip_edges()=="" or rig.is_ancestor_of(label): continue
		if label.font_size*label.pixel_size<0.025: continue
		if main:
			var inside_other=false
			for other in others:
				if other!=null and other.is_ancestor_of(label): inside_other=true
			var at: Vector3=label.global_position
			if inside_other or at.x<-8.4 or at.x>20.4 or absf(at.z)>6.4: continue
		found.append(label)
	return found

func facing(label: Label3D, spawn: Vector3) -> Vector3:
	var normal: Vector3=label.global_basis.z
	if label.billboard!=BaseMaterial3D.BILLBOARD_DISABLED: normal=spawn-label.global_position
	normal.y=0
	return normal.normalized() if normal.length()>0.01 else Vector3.ZERO

func floating(label: Label3D, normal: Vector3) -> bool:
	var space=shell.world.get_world_3d().direct_space_state
	var at: Vector3=label.global_position
	var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+normal*0.03,at-normal*0.35,5))
	return hit.is_empty()

func room_checks(room_name: String, room_root: Node, spawn: Vector3):
	shell.set_mode("world")
	shell.world.player.global_position=spawn
	rig.position=Vector3(0,rig.position.y,0)
	await physics(3)
	shell.ui.game.reconcile_room()
	await frames(3)
	var labels=room_labels(room_root,room_root==shell.world)
	check(labels.size()>0,"Místnost má cedule a štítky: "+room_name)
	labels.sort_custom(func(a,b): return a.global_position.distance_to(spawn)<b.global_position.distance_to(spawn))
	var chosen=[]
	for label in labels:
		var normal=facing(label,spawn)
		if normal!=Vector3.ZERO and floating(label,normal) and chosen.size()<4: chosen.append(label)
	for label in labels:
		if chosen.size()>=6: break
		if not label in chosen and facing(label,spawn)!=Vector3.ZERO: chosen.append(label)
	var index=0
	for label in chosen:
		var sizes=[[1.0,1.25]]
		if index==0: sizes=[[1.0,1.25],[0.8,0.9],[1.4,2.0],[0.8,2.0],[1.4,0.9]]
		for size in sizes:
			await view_check(room_name,index,label,spawn,size[0],size[1])
		index+=1
	rig.settings.panel_scale=1.0; rig.settings.panel_distance=1.25; rig.monitor.configure(rig.settings)
	shell.set_mode("world")

func view_check(room_name: String, index: int, label: Label3D, spawn: Vector3, panel_scale: float, panel_distance: float):
	shell.set_mode("world")
	await frames(1)
	rig.settings.panel_scale=panel_scale; rig.settings.panel_distance=panel_distance; rig.monitor.configure(rig.settings)
	var normal=facing(label,spawn)
	var target: Vector3=label.global_position
	var eye: Vector3=target+normal*0.55
	eye.y=clampf(target.y,1.1,2.1)
	var look: Vector3=(target-eye).normalized()
	var player=shell.world.player
	player.global_position=Vector3(eye.x,0.02,eye.z)
	player.rotation=Vector3.ZERO
	player.velocity=Vector3.ZERO
	rig.position=Vector3(0,rig.position.y,0)
	await physics(2)
	var local_basis: Basis=rig.global_basis.inverse()*Basis.looking_at(look,Vector3.UP)
	head_tracker.set_pose("default",Transform3D(local_basis,rig.global_transform.affine_inverse()*eye),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await physics(2)
	await frames(2)
	shell.pause_menu()
	await frames(4)
	var monitor=rig.monitor
	var head: Camera3D=rig.head
	check(monitor.visible,"Menu je otevřené: "+room_name)
	var view=head.global_basis*Vector3.FORWARD
	var label_depth=(target-head.global_position).dot(view)
	var panel_depth=(monitor.global_position-head.global_position).dot(view)
	var in_front: bool=label_depth>0.05 and label_depth<panel_depth
	var caption="%s #%d „%s“ panel %.1f× / %.2f m" % [room_name,index,label.text.left(24).replace("\n"," "),panel_scale,panel_distance]
	if not graphics: return
	# Glow is a full-screen post effect: with the transparent panel background,
	# bright ceiling lights next to the pause card bleed a few pixels over its
	# edge. That is not world geometry drawn over the menu (and PICO runs
	# without glow, see PicoPerformance), so the comparison runs without glow.
	var glowing=[]
	for node in shell.world.find_children("*","WorldEnvironment",true,false):
		if node.environment!=null and node.environment.glow_enabled:
			node.environment.glow_enabled=false; glowing.append(node.environment)
	monitor.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	await frames(2)
	monitor.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	await RenderingServer.frame_post_draw
	# 2.3.0: the panel background is transparent; compare only where the panel
	# actually draws UI (opaque texels), e.g. the floating pause card.
	var panel_image: Image=monitor.viewport.get_texture().get_image()
	var with_world: Image=root.get_texture().get_image()
	var hidden=[]
	for node in shell.world.find_children("*","GeometryInstance3D",true,false):
		if node.visible and node!=monitor.screen and not rig.is_ancestor_of(node) and not monitor.is_ancestor_of(node):
			node.visible=false; hidden.append(node)
	await frames(1)
	await RenderingServer.frame_post_draw
	var without_world: Image=root.get_texture().get_image()
	for node in hidden: node.visible=true
	for environment in glowing: environment.glow_enabled=true
	var size: Vector2=Vector2(with_world.get_size())
	var samples=0
	var differing=0
	var label_pixel: Vector2=head.unproject_position(target)
	var label_on_panel=false
	for u in range(1,33):
		for v in range(1,25):
			var local=Vector3((u/33.0-0.5)*monitor.dimensions.x*0.9,(0.5-v/25.0)*monitor.dimensions.y*0.9,0)
			var texel=Vector2i(int((local.x/monitor.dimensions.x+0.5)*1600.0),int((0.5-local.y/monitor.dimensions.y)*1200.0))
			# Interior of the UI only: antialiased card edges blend with the
			# transparent surroundings when the texture is sampled.
			var opaque=true
			for offset in [Vector2i(-14,-14),Vector2i(14,-14),Vector2i(-14,14),Vector2i(14,14),Vector2i(0,-14),Vector2i(0,14),Vector2i(-14,0),Vector2i(14,0),Vector2i.ZERO]:
				var at: Vector2i=(texel+offset).clamp(Vector2i.ZERO,Vector2i(1599,1199))
				if panel_image.get_pixelv(at).a<0.99: opaque=false
			if not opaque: continue
			var point: Vector3=monitor.to_global(local)
			if head.is_position_behind(point): continue
			var pixel: Vector2=head.unproject_position(point)
			if pixel.x<1 or pixel.y<1 or pixel.x>=size.x-1 or pixel.y>=size.y-1: continue
			samples+=1
			var a: Color=with_world.get_pixelv(Vector2i(pixel))
			var b: Color=without_world.get_pixelv(Vector2i(pixel))
			if maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))>0.04:
				differing+=1
				print("  diff at ",Vector2i(pixel)," world ",a," without ",b)
	# Does the label actually project inside the panel's screen area?
	var corners=[]
	for corner in [Vector3(-0.5,-0.5,0),Vector3(0.5,-0.5,0),Vector3(0.5,0.5,0),Vector3(-0.5,0.5,0)]:
		corners.append(head.unproject_position(monitor.to_global(Vector3(corner.x*monitor.dimensions.x,corner.y*monitor.dimensions.y,0))))
	label_on_panel=Geometry2D.is_point_in_polygon(label_pixel,PackedVector2Array(corners))
	if in_front and label_on_panel: covering+=1
	compared+=1
	check(samples>=30,"Karta menu je v zorném poli (%d neprůhledných vzorků): %s" % [samples,caption])
	if differing>0 and "--debug-diff" in OS.get_cmdline_user_args():
		var dbg=ProjectSettings.globalize_path("res://test-output/vr-menu-overlay/")
		DirAccess.make_dir_recursive_absolute(dbg)
		with_world.save_png(dbg+"dbg-with.png"); without_world.save_png(dbg+"dbg-without.png"); panel_image.save_png(dbg+"dbg-panel.png")
	check(differing==0,"Nic ze světa se nekreslí přes panel (%d/%d pixelů se liší): %s" % [differing,samples,caption])
	if "--screenshots" in OS.get_cmdline_user_args() and panel_scale==1.0:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
		with_world.save_png(shots_dir+"%s-%d%s.png" % [room_name,index,"-pred-panelem" if in_front and label_on_panel else ""])
	monitor.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
