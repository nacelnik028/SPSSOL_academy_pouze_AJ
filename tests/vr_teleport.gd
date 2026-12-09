extends SceneTree

# VR teleport in every room (audit 2.3.0, report: "teleport ve VR mi nefunguje").
# 1) Floor grid: wherever the player can physically stand (floor below, free
#    capsule), can_teleport() must accept the point.
# 2) Real controller input: clicking the walking stick aims an arc at the floor
#    a few metres ahead, the target is valid and releasing moves the body.
# Synthetic XR; the PICO 4 controller binding itself is checked on hardware.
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

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_vr_teleport_"+tag+".json"
	Display.path_override="user://academy_test_vr_teleport_"+tag+".cfg"
	Comfort.path_override="user://academy_test_vr_teleport_"+tag+"_vr.cfg"
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 4):
	for i in count: await process_frame

func physics(count: int = 2):
	for i in count: await physics_frame

func controller(name_value: String) -> XRControllerTracker:
	var tracker=XRControllerTracker.new()
	tracker.name=name_value
	tracker.type=XRServer.TRACKER_CONTROLLER
	for input in ["trigger_click","grip_click","by_button","ax_button","primary_click","menu_button"]: tracker.set_input(input,false)
	tracker.set_input("primary",Vector2.ZERO)
	aim(tracker,0.0)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

# Hand at chest height, pitched down by `pitch` radians, in rig space.
func aim(tracker: XRControllerTracker, pitch: float):
	var at=Vector3(0.2 if tracker.name=="right_hand" else -0.2,1.25,-0.25)
	var pose=Transform3D(Basis(Vector3.RIGHT,pitch),at)
	tracker.set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_pose("grip",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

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
	shell.set_mode("world")
	await physics(4)
	var world=shell.world
	# The whole world of this edition is room 04 (anteroom and stage).
	var rooms=[
		["konverzace",world.conversation_room.entrance_position(),func(p): return world.conversation_room.walkable_point(p)],
		["scena",world.conversation_room.stage_to_world(Vector3(0,0.02,1.2)),func(p): return world.conversation_room.walkable_point(p)],
	]
	# Former rooms, corridor and hub are gone: nothing outside 04 accepts a teleport.
	for outside in [Vector3(0,0,0),Vector3(7,0,3.5),Vector3(4,0,-11),Vector3(23,0,9.5),Vector3(0,0,-20),Vector3(15,0,25)]:
		check(not rig.can_teleport(outside),"Teleport mimo učebnu 04 odmítnut: %s" % outside)
	action_map_checks()
	for room in rooms:
		grid_checks(room[0],room[2])
		await click_checks(room[0],room[1])
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.queue_free()
	await frames()
	print("VR_TELEPORT: %d checks, %d failures; synthetic XR, PICO controller binding needs hardware" % [checks,failures])
	quit(1 if failures else 0)

# PICO 4 Ultra (also Enterprise) reports its native profile
# /interaction_profiles/bytedance/pico4s_controller. Without it the runtime
# emulated pico4_controller and the thumbstick click (teleport) never arrived
# (headset log 21. 11. 2026: primary_touch yes, primary_click never).
func action_map_checks():
	var actions=load("res://scenes/xr/academy_actions.tres")
	for path in ["/interaction_profiles/bytedance/pico4_controller","/interaction_profiles/bytedance/pico4s_controller"]:
		var clicks=[]
		for profile in actions.interaction_profiles:
			if profile.interaction_profile_path!=path: continue
			for binding in profile.bindings:
				if binding.action.resource_name=="primary_click": clicks.append(binding.binding_path)
		check("/user/hand/left/input/thumbstick/click" in clicks and "/user/hand/right/input/thumbstick/click" in clicks,"Akční mapa: klik joysticku → teleport pro "+path+" "+str(clicks))

func standable(point: Vector3) -> Dictionary:
	var space=shell.world.get_world_3d().direct_space_state
	var down=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3(0,1.0,0),point+Vector3(0,-1.0,0),1,[shell.world.player.get_rid()]))
	if down.is_empty() or down.normal.y<0.9: return {}
	var shape=CapsuleShape3D.new(); shape.radius=0.31; shape.height=1.8
	var query=PhysicsShapeQueryParameters3D.new(); query.shape=shape; query.collision_mask=1
	query.transform=Transform3D(Basis(),down.position+Vector3(0,0.94,0)); query.exclude=[shell.world.player.get_rid()]
	if not space.intersect_shape(query,1).is_empty(): return {}
	return down

func grid_checks(room_name: String, inside: Callable):
	var standing=0
	var rejected=[]
	for x in range(-12,26):
		for z in range(-42,30):
			var probe=Vector3(x+0.5,0.5,z+0.5)
			if not inside.call(Vector3(probe.x,0.05,probe.z)): continue
			var floor_hit=standable(probe)
			# Only the floor itself; desk and bench tops are not teleport targets.
			if floor_hit.is_empty() or absf(floor_hit.position.y)>0.2: continue
			standing+=1
			if not rig.can_teleport(floor_hit.position): rejected.append("(%.1f, %.2f, %.1f)" % [floor_hit.position.x,floor_hit.position.y,floor_hit.position.z])
	check(standing>20,"Místnost má dost podlahy pro teleport: %s (%d bodů)" % [room_name,standing])
	check(rejected.is_empty(),"Teleport přijme každé místo, kde se dá stát: %s (%d/%d odmítnuto: %s)" % [room_name,rejected.size(),standing,", ".join(rejected.slice(0,8))])

func click_checks(room_name: String, spawn: Vector3):
	var player=shell.world.player
	var moved_count=0
	var tries=0
	for yaw in [0.0,PI*0.5,PI,PI*1.5]:
		player.global_position=spawn
		player.rotation=Vector3(0,yaw,0)
		player.velocity=Vector3.ZERO
		rig.position=Vector3(0,rig.position.y,0)
		await physics(3)
		shell.ui.game.reconcile_room()
		await frames(2)
		# Any panel that opened on arrival is closed; a teleport needs the world view.
		if shell.mode!="world": shell.return_to_world(); await frames(2)
		var start: Vector3=player.global_position
		aim(left_tracker,-0.45)
		await physics(1)
		left_tracker.set_input("primary_click",true)
		await physics(3)
		var shown: bool=rig.teleporting and rig.teleport_line.visible
		var valid: bool=rig.teleport_valid
		var target: Vector3=rig.teleport_point
		left_tracker.set_input("primary_click",false)
		await physics(3)
		tries+=1
		var distance: float=Vector2(player.global_position.x-start.x,player.global_position.z-start.z).length()
		check(shown,"Klik levého joysticku ukáže oblouk: %s %d° (režim %s, monitor %s, teleporting %s)" % [room_name,roundi(rad_to_deg(yaw)),shell.mode,str(rig.monitor.visible),str(rig.teleporting)])
		if valid:
			check(distance>0.8,"Uvolnění kliku přesune hráče: %s %d° (%.2f m)" % [room_name,roundi(rad_to_deg(yaw)),distance])
			if distance>0.8: moved_count+=1
		else:
			print("  %s %d°: cíl %s neplatný (oblouk mimo podlahu nebo u překážky)" % [room_name,roundi(rad_to_deg(yaw)),str(target)])
	check(moved_count>=2,"Teleport klikem funguje aspoň ve dvou směrech od vstupu: %s (%d/%d)" % [room_name,moved_count,tries])
	aim(left_tracker,0.0)
	await stick_checks(room_name,spawn)

# "Teleport only": the walking (left) stick pushed forward aims, release jumps,
# pulling back cancels. The right stick stays turning only.
func stick_checks(room_name: String, spawn: Vector3):
	rig.settings.locomotion="teleport"
	var player=shell.world.player
	var moved_count=0
	var cancelled=true
	for yaw in [0.0,PI*0.5,PI,PI*1.5]:
		player.global_position=spawn
		player.rotation=Vector3(0,yaw,0)
		player.velocity=Vector3.ZERO
		rig.position=Vector3(0,rig.position.y,0)
		await physics(3)
		shell.ui.game.reconcile_room()
		await frames(2)
		if shell.mode!="world": shell.return_to_world(); await frames(2)
		var start_yaw: float=player.rotation.y
		var start: Vector3=player.global_position
		aim(left_tracker,-0.45)
		await physics(1)
		left_tracker.set_input("primary",Vector2(0.0,1.0))
		await physics(4)
		var shown: bool=rig.teleporting and rig.teleport_line.visible and rig.teleport_hand==rig.left
		var valid: bool=rig.teleport_valid
		check(shown,"Jen teleport: levý joystick dopředu ukáže oblouk: %s %d°" % [room_name,roundi(rad_to_deg(yaw))])
		check(is_equal_approx(player.rotation.y,start_yaw),"Míření teleportu neotáčí hráče")
		left_tracker.set_input("primary",Vector2.ZERO)
		await physics(3)
		var distance: float=Vector2(player.global_position.x-start.x,player.global_position.z-start.z).length()
		check(not rig.teleporting and not rig.teleport_line.visible,"Puštění joysticku ukončí míření")
		if valid and distance>0.8: moved_count+=1
		# Pull back cancels without moving.
		var before: Vector3=player.global_position
		left_tracker.set_input("primary",Vector2(0.0,1.0)); await physics(3)
		left_tracker.set_input("primary",Vector2(0.0,-1.0)); await physics(3)
		left_tracker.set_input("primary",Vector2.ZERO); await physics(3)
		if before.distance_to(player.global_position)>0.05 or rig.teleporting: cancelled=false
		# The right stick only turns, also in teleport-only mode.
		right_tracker.set_input("primary",Vector2(0.0,1.0)); await physics(4)
		if rig.teleporting: cancelled=false
		right_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(moved_count>=2,"Jen teleport: levý joystick dopředu funguje aspoň ve dvou směrech: %s (%d/4)" % [room_name,moved_count])
	check(cancelled,"Stažení zpět zruší teleport a pravý joystick neteleportuje: "+room_name)
	aim(left_tracker,0.0)
	rig.settings.locomotion="smooth"
