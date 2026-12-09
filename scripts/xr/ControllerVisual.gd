extends Node3D

const Geo = preload("res://scripts/world/Geometry.gd")
const PANEL_SHADER = preload("res://assets/materials/xr_controller_panel.gdshader")
const ULTRA = "/interaction_profiles/bytedance/pico4s_controller"
const PICO4 = "/interaction_profiles/bytedance/pico4_controller"
const SIMPLE = "/interaction_profiles/khr/simple_controller"
const ULTRA_ANDROID_MODELS := ["A9210", "A94Y0"]
const MODELS = ["res://scenes/xr/PicoUltraLeft.tscn", "res://scenes/xr/PicoUltraRight.tscn"]
const CONTROLS = {
	&"stick": ["Stick", "Joystick", Vector3(0, 0.009, 0)],
	&"trigger": ["Trigger", "Spoušť", Vector3(0, 0.006, -0.0042)],
	&"grip": ["GripButton", "Úchop", Vector3(0, 0.004, 0)],
	&"ax": ["PrimaryButton", "", Vector3(0, 0.003, 0)],
	&"by": ["SecondaryButton", "", Vector3(0, 0.003, 0)],
}

var is_left: bool
var pico_lighting: bool
var has_replica := false
var model: Node3D
var fallback: MeshInstance3D
var accent: StandardMaterial3D
var tracked := false
var model_tried := false
var pivots := {}
var parts := {}
var neutral := {}
var surfaces: Array[MeshInstance3D] = []
var panel_materials: Dictionary
var monitor
var overlay := false
var highlighted: StringName
var cue: Label3D
var leader: MeshInstance3D

static func uses_replica(profile: String, android_model: String) -> bool:
	# PICO 4 Ultra Enterprise reports A9210 to ADB and A94Y0 to
	# Godot's Android OS.get_model_name() on the same headset.
	return profile == ULTRA or (android_model in ULTRA_ANDROID_MODELS and profile in ["", SIMPLE, PICO4])

func setup(left_side: bool, pico: bool, panel, shared_materials: Dictionary, highlight: StandardMaterial3D):
	is_left = left_side
	pico_lighting = pico
	monitor = panel
	panel_materials = shared_materials
	accent = highlight
	fallback = Geo.box(self, Vector3.ZERO, Vector3(0.065, 0.10, 0.12), Color("5fe4ce"))
	fallback.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pico_lighting: fallback.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	fallback.set_meta("pico_keep", true)
	hide()

func select_profile(profile: String, android_model: String, plain := false):
	var wanted := not plain and uses_replica(profile, android_model)
	if wanted and not model_tried:
		model_tried = true
		load_replica()
	var enabled := wanted and is_instance_valid(model)
	if enabled == has_replica: return
	set_highlight(&"")
	reset_controls()
	has_replica = enabled
	fallback.visible = not enabled
	if model != null: model.visible = enabled

func load_replica():
	var path: String = MODELS[0 if is_left else 1]
	if not ResourceLoader.exists(path, "PackedScene"): return
	var scene := load(path) as PackedScene
	if scene == null: return
	var replica := scene.instantiate() as Node3D
	if replica == null: return
	for control: StringName in CONTROLS:
		var joint := replica.find_child(CONTROLS[control][0], true, false) as Node3D
		var button: MeshInstance3D = null
		if joint != null:
			for child in joint.get_children():
				if child is MeshInstance3D and not child.name.begins_with("Legend"):
					button = child
					break
		if button == null:
			replica.free()
			pivots.clear()
			parts.clear()
			neutral.clear()
			return
		pivots[control] = joint
		parts[control] = button
		neutral[control] = joint.transform
	for mesh: MeshInstance3D in replica.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.set_meta("pico_keep", true)
		if pico_lighting:
			for index in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(index) as StandardMaterial3D
				if material != null: material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		surfaces.append(mesh)
	model = replica
	add_child(model)
	refresh_materials()

func set_tracked(enabled: bool):
	if tracked == enabled: return
	tracked = enabled
	visible = enabled
	if not enabled:
		set_highlight(&"")
		reset_controls()

static func analog(hand: XRController3D, axis: StringName, click: StringName) -> float:
	var amount: Variant = hand.get_input(axis)
	if amount is float and is_finite(amount) and (amount > 0.001 or not hand.is_button_pressed(click)):
		return clampf(amount, 0.0, 1.0)
	return 1.0 if hand.is_button_pressed(click) else 0.0

func animate(hand: XRController3D):
	if not has_replica or not tracked: return
	var input := hand.get_vector2("primary")
	var tilt := input.limit_length() if input.is_finite() else Vector2.ZERO
	# The seat's local -Z is forward along its face and its +Y is the cap
	# normal. Rotate from the original pivot each sample to avoid drift.
	var stick: Node3D = pivots[&"stick"]
	var rest: Transform3D = neutral[&"stick"]
	stick.transform = Transform3D(rest.basis * Basis.from_euler(Vector3(-tilt.y, 0, -tilt.x) * 0.34),
		rest.origin + Vector3.DOWN * (0.0012 if hand.is_button_pressed("primary_click") else 0.0))
	var trigger: Node3D = pivots[&"trigger"]
	rest = neutral[&"trigger"]
	trigger.transform = Transform3D(rest.basis * Basis(Vector3.RIGHT, analog(hand, &"trigger", &"trigger_click") * -0.29), rest.origin)
	depress(&"grip", analog(hand, &"grip", &"grip_click") * 0.0024)
	depress(&"ax", 0.0015 if hand.is_button_pressed("ax_button") else 0.0)
	depress(&"by", 0.0015 if hand.is_button_pressed("by_button") else 0.0)

func depress(control: StringName, amount: float):
	var joint: Node3D = pivots[control]
	var rest: Transform3D = neutral[control]
	joint.position = rest.origin - rest.basis.y * amount

func reset_controls():
	for control: StringName in pivots:
		pivots[control].transform = neutral[control]

func set_overlay(enabled: bool):
	if enabled == overlay: return
	overlay = enabled
	refresh_materials()
	if cue != null:
		cue.visible = not overlay and highlighted != &""
		leader.visible = cue.visible

func refresh_materials():
	for mesh: MeshInstance3D in surfaces:
		for index in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if original == null: continue
			var selected: bool = parts.get(highlighted) == mesh and original.resource_name != "PanelSeam"
			var material := accent if selected else original
			mesh.set_surface_override_material(index, panel_material(material) if overlay else (accent if selected else null))

func panel_material(original: StandardMaterial3D) -> ShaderMaterial:
	var key := original.resource_name
	if not panel_materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = PANEL_SHADER
		material.render_priority = monitor.RENDER_PRIORITY + 2
		material.set_shader_parameter("panel", monitor.viewport.get_texture())
		material.set_shader_parameter("base_color", original.albedo_color)
		material.set_shader_parameter("roughness_value", original.roughness)
		if original.emission_enabled:
			material.set_shader_parameter("accent_light", original.emission * original.emission_energy_multiplier)
		panel_materials[key] = material
		monitor.update_controller_depth(material)
	return panel_materials[key]

func set_highlight(control: StringName):
	if not has_replica or not tracked: control = &""
	if control == highlighted: return
	highlighted = control
	refresh_materials()
	if highlighted == &"":
		if cue != null: cue.hide(); leader.hide()
		return
	if cue == null: build_callout()
	var caption: String = CONTROLS[control][1]
	if control == &"ax": caption = "X" if is_left else "A"
	elif control == &"by": caption = "Y" if is_left else "B"
	cue.text = caption
	cue.visible = not overlay
	leader.visible = cue.visible

func build_callout():
	cue = Label3D.new()
	cue.font_size = 28
	cue.pixel_size = 0.00024
	cue.outline_size = 9
	cue.outline_modulate = Color("102229")
	cue.modulate = Color("ddfff8")
	cue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cue.set_meta("pico_keep", true)
	add_child(cue)
	var line := BoxMesh.new()
	line.size = Vector3(0.0011, 0.0011, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("75e6d7")
	leader = MeshInstance3D.new()
	leader.mesh = line
	leader.material_override = material
	leader.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leader.set_meta("pico_keep", true)
	add_child(leader)

func place_callout(head: Camera3D):
	if cue == null or not cue.visible: return
	var joint: Node3D = pivots[highlighted]
	var start: Vector3 = joint.to_global(CONTROLS[highlighted][2])
	var across := head.global_basis.x * (-1.0 if is_left else 1.0)
	var end := start + across * 0.033 + Vector3.UP * 0.017
	cue.global_position = end + across * 0.017
	var offset := end - start
	leader.global_position = start + offset * 0.5
	leader.look_at(end, Vector3.UP)
	leader.scale = Vector3(1.0, 1.0, offset.length())
