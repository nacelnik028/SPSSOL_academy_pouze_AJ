extends SceneTree

const Saves := preload("res://scripts/progression/SaveManager.gd")
const Display := preload("res://scripts/core/DisplaySettings.gd")
const Comfort := preload("res://scripts/xr/VRSettings.gd")
const ULTRA := "/interaction_profiles/bytedance/pico4s_controller"
const PICO4 := "/interaction_profiles/bytedance/pico4_controller"
const SIMPLE := "/interaction_profiles/khr/simple_controller"
const CONFIDENCE := XRPose.XR_TRACKING_CONFIDENCE_HIGH

var shell
var rig
var head_tracker := XRPositionalTracker.new()
var left_tracker := XRControllerTracker.new()
var right_tracker := XRControllerTracker.new()
var checks := 0
var failures := 0
var accepted := 0
var before := "--before" in OS.get_cmdline_user_args()
var shots := ""
var guide_art := ""

func _init():
	var key := "user://academy_test_pico_controllers_" + str(OS.get_process_id())
	Saves.path_override = key + ".json"
	Display.path_override = key + "_display.cfg"
	Comfort.path_override = key + "_vr.cfg"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="): shots = argument.trim_prefix("--shots=")
		if argument.begins_with("--guide-art="): guide_art = argument.trim_prefix("--guide-art=")
	call_deferred("run")

func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func settle():
	for i in 5: await physics_frame
	for i in 3: await process_frame

func pose(tracker: XRPositionalTracker, name_value: String, transform: Transform3D):
	tracker.set_pose(name_value, transform, Vector3.ZERO, Vector3.ZERO, CONFIDENCE)

func add_controller(tracker: XRControllerTracker, hand: String):
	tracker.name = hand
	tracker.type = XRServer.TRACKER_CONTROLLER
	tracker.profile = ULTRA
	tracker.set_input("primary", Vector2.ZERO)
	for input in ["trigger_click", "grip_click", "primary_click", "ax_button", "by_button"]:
		tracker.set_input(input, false)
	XRServer.add_tracker(tracker)

func run():
	if not shots.is_empty(): DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	head_tracker.name = "head"
	head_tracker.type = XRServer.TRACKER_HEAD
	pose(head_tracker, "default", Transform3D(Basis(), Vector3(0, 1.68, 0)))
	XRServer.add_tracker(head_tracker)
	add_controller(left_tracker, "left_hand")
	add_controller(right_tracker, "right_hand")
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await settle()
	shell.enter_world()
	rig = load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell = shell
	shell.xr_rig = rig
	shell.world.player.add_child(rig)
	shell.vr_active = true
	rig.activate(false)
	shell.apply_vr_quality()
	await view(entrance(), Vector3(-1, -0.22, 0))
	if not before:
		await model_checks()
		await tracking_checks()
	if not shots.is_empty(): await capture_views()
	if not before and (not shots.is_empty() or not guide_art.is_empty()): await capture_replicas()
	rig.deactivate()
	shell.vr_active = false
	for tracker in [left_tracker, right_tracker, head_tracker]: XRServer.remove_tracker(tracker)
	shell.queue_free()
	await process_frame
	await process_frame
	print("PICO_CONTROLLERS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

# Room 04 is the whole world: the entrance of the anteroom, facing the boards.
func entrance() -> Vector3:
	return shell.world.conversation_room.entrance_position()

func view(feet: Vector3, direction: Vector3, height := 1.66):
	shell.set_mode("world")
	shell.world.player.global_position = feet
	shell.world.player.rotation = Vector3.ZERO
	shell.world.player.velocity = Vector3.ZERO
	rig.position = Vector3(0, rig.settings.height_offset, 0)
	var eye_basis := Basis.looking_at(direction, Vector3.UP)
	pose(head_tracker, "default", Transform3D(eye_basis, Vector3(0, height, 0)))
	await settle()
	var left_at: Vector3 = rig.head.to_global(Vector3(-0.185, -0.18, -0.57))
	var right_at: Vector3 = rig.head.to_global(Vector3(0.188, -0.17, -0.57))
	var body := eye_basis * Basis(Vector3.RIGHT, 0.42)
	place_hand(left_tracker, left_at, body.rotated(Vector3.UP, -0.14), left_at + eye_basis * Vector3(0, 0, -2))
	place_hand(right_tracker, right_at, body.rotated(Vector3.UP, 0.14), right_at + eye_basis * Vector3(0, 0, -2))
	await settle()

func place_hand(tracker: XRControllerTracker, grip: Vector3, basis: Basis, target: Vector3):
	var inverse: Transform3D = rig.global_transform.affine_inverse()
	pose(tracker, "grip", inverse * Transform3D(basis, grip))
	var ray_at := grip - basis.z * 0.036 + basis.y * 0.019
	var pointing := Basis.looking_at(target - ray_at, Vector3.UP)
	pose(tracker, "aim", inverse * Transform3D(pointing, ray_at))

func action(tracker: XRControllerTracker, name_value: String, pressed: bool):
	tracker.set_input(name_value, pressed)

func model_checks():
	var left_visual = rig.visuals[rig.left]
	var right_visual = rig.visuals[rig.right]
	check(left_visual.has_replica and right_visual.has_replica, "Profil Ultra načetl obě repliky")
	if not left_visual.has_replica or not right_visual.has_replica: return
	check(left_visual.get_parent() == rig.grip_nodes[rig.left] and right_visual.get_parent() == rig.grip_nodes[rig.right], "Repliky visí na grip")
	check(rig.beams[rig.left].get_parent() == rig.left and rig.beams[rig.right].get_parent() == rig.right, "Paprsky visí na aim")
	for visual in [left_visual, right_visual]:
		check(visual.model.find_children("*", "CollisionObject3D", true, false).is_empty(), "Ovladač je dekor bez kolizí")
		check(visual.pivots.size() == 5 and visual.parts.size() == 5, "Pět pohyblivých prvků")
		var cap: MeshInstance3D = visual.parts[&"trigger"]
		var rim := false
		for index in cap.mesh.get_surface_count():
			var material := cap.mesh.surface_get_material(index) as StandardMaterial3D
			if material != null and material.resource_name == "PanelSeam": rim = true
		check(rim and cap.get_parent() == visual.pivots[&"trigger"],
			"Obruba je součástí pohyblivého čela spouště na vybírání")
		var materials := {}
		for mesh: MeshInstance3D in visual.surfaces:
			for i in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if material != null and not material.no_depth_test:
					materials[material.resource_name] = material
		check(materials.size() == 9 and materials.has("Porcelain") and materials.has("ThumbRubber") and materials.has("Legends"), "Všechny původní materiály modelu mají hloubku")
	check(left_visual.model.find_child("Legend_X", true, false) != null and left_visual.model.find_child("Legend_Y", true, false) != null, "Levý ovladač má X/Y")
	check(right_visual.model.find_child("Legend_A", true, false) != null and right_visual.model.find_child("Legend_B", true, false) != null, "Pravý ovladač má A/B")
	left_tracker.set_input("trigger", 0.55)
	right_tracker.set_input("grip", 0.65)
	left_tracker.set_input("primary", Vector2(0.35, 0.8))
	await settle()
	var joint: Node3D = left_visual.pivots[&"stick"]
	var neutral: Transform3D = left_visual.neutral[&"stick"]
	var deflection := neutral.basis.inverse() * joint.basis.y
	check(deflection.x > 0.1 and deflection.z < -0.2, "Joystick vpravo a vpřed sleduje správné osy")
	check(left_visual.pivots[&"trigger"].transform != left_visual.neutral[&"trigger"], "Analogová spoušť se pohybuje")
	check(right_visual.pivots[&"grip"].transform != right_visual.neutral[&"grip"], "Analogový úchop se zasune")
	check(right_visual.pivots[&"trigger"].transform == right_visual.neutral[&"trigger"] and left_visual.pivots[&"grip"].transform == left_visual.neutral[&"grip"], "Ruce jsou nezávislé")
	left_tracker.set_input("trigger", 0.0)
	right_tracker.set_input("grip", 0.0)
	left_tracker.set_input("primary", Vector2.ZERO)
	shell.pause_menu()
	action(left_tracker, "primary_click", true)
	action(right_tracker, "trigger_click", true)
	action(right_tracker, "grip_click", true)
	action(left_tracker, "ax_button", true)
	await settle()
	check(joint.position.y < neutral.origin.y, "Stisk joysticku jej zasune")
	check(right_visual.pivots[&"trigger"].transform != right_visual.neutral[&"trigger"] and right_visual.pivots[&"grip"].transform != right_visual.neutral[&"grip"], "Funguje i binární spoušť a úchop")
	check(left_visual.pivots[&"ax"].transform != left_visual.neutral[&"ax"], "Stisk X se přenese do modelu")
	check(not rig.wrist.visible and rig.monitor.context_hint.visible, "Nápověda na monitoru při skrytém zápěstí")
	check(rig.monitor.context_card != null and rig.monitor.context_card.name == "CompactPause" and not shell.backing.visible,
		"Pauza ve VR je kompaktní karta nad světem")
	check(rig.monitor.context_hint.title.render_priority > rig.OVERLAY_PRIORITY,
		"Paprsek nemůže překreslit text nápovědy")
	check(rig.monitor.context_hint.position.y > -rig.monitor.dimensions.y * 0.22,
		"Nápověda je připojená pod kompaktní kartou")
	var key: MeshInstance3D = left_visual.parts[&"ax"]
	check(key.get_surface_override_material(0) is ShaderMaterial, "Menu ponechává materiál tlačítka s hloubkou")
	check(rig.overlay_parts.size() == 2, "Bez hloubky se překreslují jen dva paprsky")
	action(left_tracker, "primary_click", false)
	action(right_tracker, "trigger_click", false)
	action(right_tracker, "grip_click", false)
	action(left_tracker, "ax_button", false)
	action(right_tracker, "by_button", true)
	await settle()
	check(right_visual.pivots[&"by"].transform != right_visual.neutral[&"by"], "Stisk B se přenese do modelu")
	action(right_tracker, "by_button", false)
	await settle()
	for visual in [left_visual, right_visual]:
		for control in visual.pivots:
			check(visual.pivots[control].transform.is_equal_approx(visual.neutral[control]), "Ovládací prvek se vrací do původní polohy")
	left_tracker.profile = PICO4
	right_tracker.profile = "/interaction_profiles/oculus/touch_controller"
	await settle()
	check(left_visual.fallback.visible and right_visual.fallback.visible, "Původní PICO 4 a další zařízení mají zálohu")
	check(left_visual.uses_replica(SIMPLE, "A9210") and not left_visual.uses_replica(SIMPLE, "A8110"), "Obecný profil se omezuje na ověřený model headsetu")
	check(left_visual.uses_replica(SIMPLE, "A94Y0") and not left_visual.uses_replica(right_tracker.profile, "A94Y0"),
		"A94Y0 z Godotu rozpozná cílový PICO i s obecným profilem a respektuje odlišný profil")
	left_tracker.profile = ULTRA
	right_tracker.profile = ULTRA
	shell.return_to_world()
	await settle()
	# Without a practical introduction the wrist shows the anteroom hint.
	var wrist = rig.wrist
	var near_face: Vector3 = rig.head.to_global(Vector3(0.036, -0.32, -0.37))
	place_hand(left_tracker, near_face, rig.head.global_basis, near_face - rig.head.global_basis.z)
	await settle()
	check(wrist.is_visible_in_tree() and "04" in wrist.last_title and rig.head.find_child("RouteHint", true, false) == null,
		"Zvednutá levá ruka ukáže jedinou kartu s nápovědou předsíně učebny 04")
	check(not wrist.action.visible and wrist.plate.mesh == wrist.compact, "Karta u zápěstí má běžnou velikost bez směrovky")
	await screenshot("09-zapesti-predsin")
	shell.pause_menu()
	await settle()
	check(not wrist.visible and rig.monitor.context_hint.visible, "Po otevření pauzy se nápověda přesune na panel")
	shell.return_to_world()
	await settle()
	check(wrist.visible, "Po návratu do učebny je nápověda opět u zápěstí")

func tracking_checks():
	# The overlay (a shell panel) is shown in the pause mode of this edition.
	shell.set_mode("pause")
	var panel = shell.panel("Test obnovení sledování", "Stisk a uvolnění")
	var button: Button = shell.ui.button("Potvrdit", func(): accepted += 1, true)
	panel.add_child(button)
	await settle()
	check(caption_top() >= rig.monitor.WORK_HEIGHT + rig.monitor.HINT_GAP - 0.1,
		"Celá nápověda je pod plným pracovním panelem")
	var field := LineEdit.new()
	field.position = Vector2(375, 130)
	field.size = Vector2(650, 54)
	rig.monitor.keyboard.get_parent().add_child(field)
	field.grab_focus()
	await settle()
	rig.monitor.keyboard.track_focus()
	await settle()
	check(rig.monitor.keyboard.visible and caption_top() >= rig.monitor.PIXELS.y + rig.monitor.HINT_GAP - 0.1,
		"Celá nápověda je pod otevřenou klávesnicí")
	rig.monitor.keyboard.dismiss()
	field.queue_free()
	await settle()
	var pixel := button.get_global_rect().get_center()
	aim_at_pixel(left_tracker, pixel)
	await settle()
	action(left_tracker, "trigger_click", true)
	check(rig.monitor.pointer_down, "Levá spoušť začala platný stisk")
	left_tracker.invalidate_pose("aim")
	left_tracker.invalidate_pose("grip")
	await settle()
	check(not rig.visuals[rig.left].visible and rig.visuals[rig.right].visible and not rig.monitor.pointer_down, "Ztracená ruka zhasne a zruší nedokončený stisk")
	aim_at_pixel(left_tracker, pixel)
	await settle()
	check(rig.visuals[rig.left].visible, "Ruka se po návratu ukáže v nové poloze")
	action(left_tracker, "trigger_click", false)
	await settle()
	check(accepted == 0, "Uvolnění po ztrátě ovladače nikoho nepotvrdí")
	action(left_tracker, "trigger_click", true)
	action(left_tracker, "trigger_click", false)
	await settle()
	check(accepted == 1, "Nový úplný stisk tlačítko potvrdí")
	action(left_tracker, "trigger_click", true)
	head_tracker.invalidate_pose("default")
	await settle()
	check(not rig.visuals[rig.left].visible and not rig.visuals[rig.right].visible and not rig.wrist.visible, "Ztráta hlavy skryje oba modely i nápovědu")
	pose(head_tracker, "default", Transform3D(Basis(), Vector3(0, 1.66, 0)))
	await settle()
	action(left_tracker, "trigger_click", false)
	await settle()
	check(accepted == 1, "Uvolnění po návratu hlavy zůstane bez akce")
	aim_at_pixel(right_tracker, pixel)
	await settle()
	action(right_tracker, "trigger_click", true)
	rig.lose_focus()
	rig.focused = true
	await settle()
	action(right_tracker, "trigger_click", false)
	await settle()
	check(accepted == 1, "Uvolnění po návratu ze systémové pauzy zůstane bez akce")
	action(right_tracker, "trigger_click", true)
	action(right_tracker, "trigger_click", false)
	await settle()
	check(accepted == 2, "Pravá ruka po návratu přijme nový stisk")
	rig.deactivate()
	check(not rig.is_visible_in_tree() and not rig.monitor.visible, "Vypnutí VR skryje scénu i monitor")
	rig.activate(false)
	await settle()
	check(rig.is_visible_in_tree() and rig.visuals[rig.left].visible and rig.visuals[rig.right].visible, "Nové zapnutí VR obnoví obě ruce")
	shell.return_to_world()
	await settle()

func caption_top() -> float:
	var monitor = rig.monitor
	var visual_height: float = monitor.context_hint.HEIGHT * monitor.context_hint.scale.y
	var top: float = monitor.context_hint.position.y + visual_height * 0.5
	return (0.5 - top / monitor.dimensions.y) * monitor.PIXELS.y

func aim_at_pixel(tracker: XRControllerTracker, pixel: Vector2, depth := 0.57):
	var uv: Vector2 = pixel / Vector2(rig.monitor.PIXELS) - Vector2(0.5, 0.5)
	var local := Vector3(uv.x * rig.monitor.dimensions.x, -uv.y * rig.monitor.dimensions.y, 0)
	var target: Vector3 = rig.monitor.to_global(local)
	var x := -0.17 if tracker == left_tracker else 0.18
	var grip: Vector3 = rig.head.to_global(Vector3(x, -0.19, -depth))
	place_hand(tracker, grip, rig.head.global_basis * Basis(Vector3.RIGHT, 0.40), target)

func screenshot(key: String):
	if shots.is_empty() or DisplayServer.get_name() == "headless": return
	await settle()
	await RenderingServer.frame_post_draw
	var path := shots.path_join(key + ".png")
	var result := root.get_texture().get_image().save_png(path)
	check(result == OK, "Uložený snímek " + key)
	var draw := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("PICO_CONTROLLER_VIEW %s draw=%d" % [key, draw])

func capture_views():
	var room = shell.world.conversation_room
	shell.enter_world()
	await view(entrance(), Vector3(-1, -0.23, 0))
	await screenshot("01-vstup")
	await view(room.ANTEROOM_SPOT, Vector3(-1, -0.20, 0))
	await screenshot("02-predsin-tabule")
	shell.pause_menu()
	await settle()
	aim_at_pixel(left_tracker, Vector2(720, 380))
	aim_at_pixel(right_tracker, Vector2(920, 540))
	await screenshot("03-monitor")
	if not before:
		shell.show_controls_help(false)
		await screenshot("03-ovladani-vr")
		shell.open_pause_materials()
		await settle()
		aim_at_pixel(left_tracker, Vector2(950, 770))
		aim_at_pixel(right_tracker, Vector2(650, 770))
		await screenshot("03-studijni-materialy")
		shell.pause_menu()
	var layer: Node = rig.monitor.keyboard.get_parent()
	var field := LineEdit.new()
	field.position = Vector2(375, 130)
	field.size = Vector2(650, 52)
	layer.add_child(field)
	field.grab_focus()
	await settle()
	rig.monitor.keyboard.track_focus()
	aim_at_pixel(right_tracker, Vector2(800, 1000))
	await screenshot("04-klavesnice")
	field.queue_free()
	rig.monitor.keyboard.dismiss()
	if not before: await monitor_depth()
	shell.return_to_world()
	# The board of the hotel under the right ray.
	var board: Node3D = room.boards.hotel
	await view(room.ANTEROOM_SPOT, board.global_position - room.ANTEROOM_SPOT - Vector3.UP * 1.66)
	var right_at: Vector3 = rig.grip_nodes[rig.right].global_position
	place_hand(right_tracker, right_at, rig.head.global_basis * Basis(Vector3.RIGHT, 0.42), board.global_position)
	await screenshot("05-tabule-paprsek")
	await view(room.ANTEROOM_SPOT, Vector3(-1, -0.30, 0.2))
	var aim: Vector3 = rig.grip_nodes[rig.left].global_position
	place_hand(left_tracker, aim, rig.head.global_basis, aim + Vector3(-2.30, -1.33, 0))
	action(left_tracker, "primary_click", true)
	await screenshot("08-teleport")
	place_hand(left_tracker, aim, rig.head.global_basis, aim + Vector3(-1.0, 0.65, 0))
	await screenshot("09-teleport-neprujezdny")
	rig.finish_teleport(false)
	action(left_tracker, "primary_click", false)

func monitor_depth():
	var fill := ColorRect.new()
	fill.size = Vector2(rig.monitor.PIXELS)
	fill.color = Color("314054")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rig.monitor.keyboard.get_parent().add_child(fill)
	var model = rig.visuals[rig.left].model
	var anchor: Vector3 = rig.monitor.global_position
	var axis: Vector3 = rig.monitor.global_basis.z
	var lens: Camera3D = rig.head
	var samples := []
	for offset: float in [0.16, -0.16]:
		var grip := anchor + axis * offset
		place_hand(left_tracker, grip, lens.global_basis * Basis(Vector3.RIGHT, 0.55), grip - lens.global_basis.z)
		# Move the right beam clear and keep the 2D cursor fixed in both samples.
		place_hand(right_tracker, lens.to_global(Vector3(1.7, -1.0, -0.5)), lens.global_basis, anchor + Vector3.RIGHT * 6.0)
		await settle()
		await RenderingServer.frame_post_draw
		var with_hand := root.get_texture().get_image()
		model.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		var without_hand := root.get_texture().get_image()
		model.show()
		var center := Vector2i(lens.unproject_position(grip))
		var differences := 0
		for y in range(center.y - 55, center.y + 55):
			for x in range(center.x - 55, center.x + 55):
				if absf(with_hand.get_pixel(x,y).r - without_hand.get_pixel(x,y).r) > 0.03: differences += 1
		samples.append(differences)
	print("PICO_CONTROLLER_DEPTH changed_front=%d changed_behind=%d" % samples)
	check(samples[0] > 200 and samples[1] < 10, "Před panelem je ruka vidět a za neprůhlednou částí zakrytá")
	fill.queue_free()

func capture_replicas():
	var studio := SubViewport.new()
	studio.own_world_3d = true
	studio.size = Vector2i(1080, 740)
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -27, 0)
	light.light_energy = 0.85
	studio.add_child(light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 142, 0)
	fill.light_energy = 0.45
	studio.add_child(fill)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("e0efff")
	environment.environment.ambient_light_energy = 0.55
	studio.add_child(environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.175
	camera.near = 0.02
	camera.far = 2.0
	studio.add_child(camera)
	camera.make_current()
	var left_model: Node3D = load("res://scenes/xr/PicoUltraLeft.tscn").instantiate()
	var right_model: Node3D = load("res://scenes/xr/PicoUltraRight.tscn").instantiate()
	studio.add_child(left_model)
	studio.add_child(right_model)
	left_model.position.x = -0.055
	right_model.position.x = 0.055
	var views := {
		"model-shora": Vector3(0, 0.38, 0.04),
		"model-zpredu": Vector3(0, 0.09, -0.34),
		"model-zadni": Vector3(0, -0.10, 0.34),
		"model-oci": Vector3(0, 0.17, 0.33),
		"model-levy-vnitrni": Vector3(0.33, 0.04, 0.015),
		"model-pravy-vnitrni": Vector3(-0.33, 0.04, 0.015),
	}
	if not shots.is_empty():
		for view_name: String in views:
			left_model.visible = view_name != "model-pravy-vnitrni"
			right_model.visible = view_name != "model-levy-vnitrni"
			camera.position = views[view_name]
			var x := 0.0 if left_model.visible and right_model.visible else (-0.055 if left_model.visible else 0.055)
			camera.look_at(Vector3(x, 0.004, 0.0))
			await process_frame
			await RenderingServer.frame_post_draw
			studio.get_texture().get_image().save_png(shots.path_join(view_name + ".png"))
	if not guide_art.is_empty():
		studio.size = Vector2i(220, 162)
		camera.size = 0.151
		for i in 2:
			left_model.visible = i == 0
			right_model.visible = i == 1
			var x := -0.055 if i == 0 else 0.055
			camera.position = Vector3(x + (0.035 if i == 0 else -0.035), 0.32, 0.20)
			camera.look_at(Vector3(x, 0.002, 0))
			await process_frame
			await RenderingServer.frame_post_draw
			var file := "pico_ultra_left_preview.png" if i == 0 else "pico_ultra_right_preview.png"
			studio.get_texture().get_image().save_png(guide_art.path_join(file))
	studio.queue_free()
