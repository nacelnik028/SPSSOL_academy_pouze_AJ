extends Node

# Developer A/B benchmark for the standalone headset. Runs only when the file
# user://pico_bench.cfg exists (push it with `adb shell run-as`). It moves the
# player to fixed views and applies one rendering variant at a time, logging
# ACADEMY_BENCH lines; the PICO runtime logs GPU/CPU frame times (PxrMetric)
# every second, so both can be matched by timestamp. Every variant is reverted.
const FILE = "user://pico_bench.cfg"
const ROOM := "Konverzace v angličtině"
const VARIANTS = ["base","msaa_off","scale_85","scale_70","foveation_3","lights_near","lights_off","lambert","vertex_shading","fog_off","no_labels","rooms_legacy","rooms_plain","light_realtime","polish_off","base_again"]
const CONTROLLERS = ["controllers_plain", "controllers_final", "controllers_plain_again"]
var shell
var settle := 2.0
var measure := 6.0
var views := [["predsin",ROOM,Vector3(19.6,0.02,9.5),PI/2],["konverzace",ROOM,Vector3(4.4,0.02,13),PI/2]]
var variants: Array = VARIANTS
var saved := {}
var banner: Label3D
var legacy_wrist: Label3D
var controller_bench := false

func _init():
	name = "PicoBench"
	process_mode = Node.PROCESS_MODE_ALWAYS

static func requested() -> bool:
	return FileAccess.file_exists(FILE)

func _ready():
	var config := ConfigFile.new()
	if config.load(FILE) == OK:
		settle = float(config.get_value("bench","settle",settle))
		measure = float(config.get_value("bench","measure",measure))
		controller_bench = config.get_value("bench","controller_views",false) == true
		if controller_bench:
			views = [
				["predsin", ROOM, Vector3(19.6, 0.02, 9.5), PI/2],
				["monitor", ROOM, Vector3(19.6, 0.02, 9.5), PI/2],
			]
			variants = CONTROLLERS
		# Optional subsets keep a session short, e.g. variants=["base","rooms_plain","base_again"]
		# and only_views=["konverzace"]; unknown names are ignored.
		var subset = config.get_value("bench","variants",[])
		if subset is Array and not subset.is_empty(): variants = variants.filter(func(v): return v in subset)
		var only = config.get_value("bench","only_views",[])
		if only is Array and not only.is_empty(): views = views.filter(func(v): return v[0] in only)
	run.call_deferred()

func interface():
	var value = XRServer.find_interface("OpenXR")
	return value if value != null and value.is_initialized() else null

# The runtime renders nothing until the headset is worn (proximity sensor), so
# wait for a focused session with head tracking for a few seconds first.
func worn() -> bool:
	var tracker = XRServer.get_tracker("head")
	return shell.xr_rig != null and shell.xr_rig.focused and tracker != null and tracker.has_pose("default") and tracker.get_pose("default").has_tracking_data

func show_banner(words: String):
	if banner == null:
		banner = Label3D.new()
		banner.font_size = 40
		banner.pixel_size = 0.0012
		banner.no_depth_test = true
		banner.render_priority = 120
		banner.set_meta("pico_keep",true)
		banner.position = Vector3(0,-0.32,-1.1)
		shell.xr_rig.head.add_child(banner)
	banner.text = words

func run():
	var stable := 0.0
	while stable < 3.0:
		await get_tree().create_timer(0.5).timeout
		stable = stable+0.5 if worn() else 0.0
	var openxr = interface()
	print("ACADEMY_BENCH info target=%s multiplier=%s foveation_supported=%s msaa=%d" % [str(openxr.get_render_target_size()) if openxr else "?", str(openxr.render_target_size_multiplier) if openxr else "?", str(openxr.is_foveation_supported()) if openxr else "?", shell.world.get_viewport().msaa_3d])
	for view in views:
		if view[1] != "": shell.enter_world(view[1])
		if view[0] == "konverzace": shell.world.conversation_room.show_environment("hotel")
		shell.set_mode("world")
		shell.world.player.global_position = view[2]
		shell.world.player.rotation.y = view[3]
		shell.xr_rig.position = Vector3.ZERO
		if view[0] == "monitor": shell.pause_menu()
		for index in variants.size():
			var variant: String = variants[index]
			show_banner("Měření výkonu %d/%d — stůj v klidu a dívej se rovně" % [index+1,variants.size()])
			apply(variant,true)
			await get_tree().create_timer(settle).timeout
			print("ACADEMY_BENCH begin view=%s variant=%s" % [view[0],variant])
			if controller_bench: log_controller_poses("begin")
			var frames := 0
			var worst := 0.0
			var started := Time.get_ticks_usec()
			var last := started
			while Time.get_ticks_usec()-started < measure*1000000.0:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				worst = maxf(worst,(now-last)/1000.0)
				last = now
				frames += 1
			print("ACADEMY_BENCH end view=%s variant=%s fps=%.1f worst_ms=%.1f draw=%d" % [view[0],variant,frames/measure,worst,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			if controller_bench: log_controller_poses("end")
			apply(variant,false)
	print("ACADEMY_BENCH done")
	show_banner("Měření hotovo — děkuji")
	# One run per pushed file; the next start is a normal game again.
	DirAccess.remove_absolute(FILE)
	await get_tree().create_timer(4.0).timeout
	banner.queue_free()
	if legacy_wrist != null: legacy_wrist.queue_free()
	shell.enter_world(ROOM)

func log_controller_poses(stage: String):
	var rig = shell.xr_rig
	var poses := []
	for hand in rig.hands:
		var grip: XRController3D = rig.grip_nodes[hand]
		var local: Transform3D = rig.head.global_transform.affine_inverse() * grip.global_transform
		poses.append("%s tracked=%s hand_position=%s hand_rotation=%s in_view=%s" % [hand.tracker, grip.get_has_tracking_data(),
			local.origin, local.basis.get_euler(), rig.head.is_position_in_frustum(grip.global_position)])
	print("ACADEMY_BENCH_POSE %s head=%s yaw_pitch_roll=%s %s" % [stage, rig.head.global_position,
		rig.head.global_basis.get_euler(), " | ".join(poses)])

func plain_controllers(enabled: bool):
	var rig = shell.xr_rig
	rig.use_benchmark_controllers(enabled)
	if legacy_wrist == null:
		var grip: Node3D = rig.grip_nodes[rig.left]
		legacy_wrist = preload("res://scripts/world/Geometry.gd").text(grip, "", Vector3(0, 0.17, -0.15), 26, 0.0009)
		legacy_wrist.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	legacy_wrist.visible = enabled and shell.mode == "world"
	if legacy_wrist.visible:
		legacy_wrist.text = shell.status_label.text + "\n" + shell.instruction.text + "\n" + shell.direction.text + "\n" + shell.prompt.text + "\n" + rig.controls_hint()

func materials() -> Array:
	var found := {}
	for node in shell.world.find_children("*","GeometryInstance3D",true,false):
		var material = node.material_override
		if material is StandardMaterial3D: found[material] = true
		if node is MeshInstance3D and node.mesh != null:
			for surface in node.mesh.get_surface_count():
				var own = node.mesh.surface_get_material(surface)
				if own is StandardMaterial3D: found[own] = true
	return found.keys()

func apply(variant: String, enable: bool):
	var viewport: Viewport = shell.world.get_viewport()
	var openxr = interface()
	var environment: Environment = null
	for node in shell.world.find_children("*","WorldEnvironment",true,false): environment = node.environment
	match variant:
		"controllers_plain", "controllers_plain_again":
			plain_controllers(enable)
		"controllers_final":
			plain_controllers(false)
		"msaa_off": viewport.msaa_3d = Viewport.MSAA_DISABLED if enable else Viewport.MSAA_2X
		"msaa_4x": viewport.msaa_3d = Viewport.MSAA_4X if enable else Viewport.MSAA_2X
		"scale_85", "scale_70":
			if openxr: openxr.render_target_size_multiplier = (0.85 if variant=="scale_85" else 0.7) if enable else 1.0
		"foveation_3":
			if openxr and openxr.is_foveation_supported(): openxr.foveation_level = 3 if enable else 2
		"lights_near", "lights_off":
			for light in shell.world.find_children("*","Light3D",true,false):
				if light is DirectionalLight3D: continue
				if enable:
					saved[light] = [light.distance_fade_begin,light.distance_fade_length,light.visible]
					if variant == "lights_near": light.distance_fade_begin = 5.0; light.distance_fade_length = 2.0
					else: light.visible = false
				elif saved.has(light):
					light.distance_fade_begin = saved[light][0]; light.distance_fade_length = saved[light][1]; light.visible = saved[light][2]
			if not enable: saved.clear()
		"lambert", "vertex_shading":
			for material in materials():
				if enable:
					saved[material] = [material.diffuse_mode,material.specular_mode,material.shading_mode]
					if variant == "lambert":
						material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
						material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if material.metallic < 0.3 else BaseMaterial3D.SPECULAR_SCHLICK_GGX
					elif material.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
						material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
				elif saved.has(material):
					material.diffuse_mode = saved[material][0]; material.specular_mode = saved[material][1]; material.shading_mode = saved[material][2]
			if not enable: saved.clear()
		"fog_off":
			if environment: environment.fog_enabled = not enable
		"rooms_legacy":
			# Former grey surface images instead of the CC0 sets (tools/build_pbr_textures.py):
			# the same materials, only the images change (one colour image either way).
			var surfaces = preload("res://scripts/world/RoomSurfaces.gd")
			surfaces.legacy_override = enable
			surfaces.set_textures_enabled(true)
		"rooms_plain":
			# Room surfaces of 04 without images; floor and panorama
			# shaders without detail or animation (RoomSurfaces.set_textures_enabled).
			preload("res://scripts/world/RoomSurfaces.gd").set_textures_enabled(not enable)
		"light_realtime":
			# Real-time light instead of the baked maps (BakedLighting.gd), as with
			# --realtime-lighting: the maps are taken off, every light lights directly.
			for lightmap in shell.world.find_children("BakedLight_*","LightmapGI",true,false):
				if enable:
					saved[lightmap] = lightmap.light_data
					lightmap.light_data = null
				elif saved.has(lightmap): lightmap.light_data = saved[lightmap]
			for light in shell.world.find_children("*","Light3D",true,false):
				if enable:
					saved[light] = light.light_bake_mode
					light.light_bake_mode = Light3D.BAKE_DYNAMIC
				elif saved.has(light): light.light_bake_mode = saved[light]
			if not enable: saved.clear()
		"polish_off":
			# Signs of use and skirting boards hidden (Grime.gd, Trim.gd).
			for node in shell.world.find_children("*","MeshInstance3D",true,false):
				if node.name != "Grime" and not str(node.name).begins_with("Skirting"): continue
				if enable:
					saved[node] = node.visible; node.visible = false
				elif saved.has(node): node.visible = saved[node]
			if not enable: saved.clear()
		"no_labels":
			for label in shell.world.find_children("*","Label3D",true,false):
				if enable:
					saved[label] = label.visible; label.visible = false
				elif saved.has(label): label.visible = saved[label]
			if not enable: saved.clear()
