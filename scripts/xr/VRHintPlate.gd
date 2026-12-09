extends Node3D

const WIDTH := 0.234
const HEIGHT := 0.057
const EXTRA_ROW := 0.019
const ACCENT := Color("5fe4ce")
var plate: MeshInstance3D
var compact: ImmediateMesh
var extended: ImmediateMesh
var title: Label3D
var detail: Label3D
var action: Label3D
var diagnostic: Label3D
var last_title := ""
var last_detail := ""
var last_action := ""

func build(overlay_priority: int = 0, with_action := false):
	plate = MeshInstance3D.new()
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.set_meta("pico_keep", true)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if overlay_priority > 0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		material.render_priority = overlay_priority
	compact = silhouette(material, 0.0)
	plate.mesh = compact
	add_child(plate)
	var column := 0.021 - WIDTH * 0.5
	title = add_label(34, 0.00033, Color("c3faf0"), Vector3(column, 0.010, 0.001), overlay_priority)
	detail = add_label(28, 0.00033, Color("f4f7fa"), Vector3(column, -0.009, 0.001), overlay_priority)
	if with_action:
		extended = silhouette(material, EXTRA_ROW)
		action = add_label(27, 0.00033, Color("d3e5ee"), Vector3(column, -0.009, 0.001), overlay_priority)
		action.hide()
	if overlay_priority == 0:
		diagnostic = add_label(23, 0.00031, Color("e7f8f7"), Vector3(0.013 - WIDTH * 0.5, HEIGHT * 0.5 + 0.016, 0.001), 0)
		diagnostic.outline_size = 9
		diagnostic.outline_modulate = Color("121e29")
		diagnostic.hide()
	hide()

func silhouette(material: StandardMaterial3D, rise: float) -> ImmediateMesh:
	var geometry := ImmediateMesh.new()
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	var w := WIDTH * 0.5
	var bottom := -HEIGHT * 0.5
	var top_y := HEIGHT * 0.5 + rise
	var corner := 0.006
	var rim := PackedVector2Array([
		Vector2(-w + corner, bottom), Vector2(w - corner, bottom),
		Vector2(w, bottom + corner), Vector2(w, top_y - corner),
		Vector2(w - corner, top_y), Vector2(-w + corner, top_y),
		Vector2(-w, top_y - corner), Vector2(-w, bottom + corner)])
	for i in rim.size():
		triangle(geometry, Vector2.ZERO, rim[i], rim[(i + 1) % rim.size()], Color("121e29"))
	var top := Vector2(-w + 0.012, top_y - 0.011)
	var low := Vector2(top.x + 0.002, bottom + 0.011)
	var a := Vector2(top.x, low.y)
	var b := Vector2(low.x, top.y)
	triangle(geometry, top, a, low, ACCENT, 0.0004)
	triangle(geometry, top, low, b, ACCENT, 0.0004)
	geometry.surface_end()
	return geometry

func triangle(mesh: ImmediateMesh, a: Vector2, b: Vector2, c: Vector2, color: Color, z := 0.0):
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(Vector3(a.x, a.y, z))
	mesh.surface_add_vertex(Vector3(b.x, b.y, z))
	mesh.surface_add_vertex(Vector3(c.x, c.y, z))

func add_label(size: int, pixels: float, color: Color, at: Vector3, priority: int) -> Label3D:
	var label := Label3D.new()
	label.font = ThemeDB.fallback_font
	label.font_size = size
	label.pixel_size = pixels
	label.modulate = color
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.position = at
	label.set_meta("pico_keep", true)
	if priority > 0:
		label.no_depth_test = true
		label.render_priority = priority + 1
	add_child(label)
	return label

func show_hint(heading: String, line: String, action_line := ""):
	if last_title != heading:
		last_title = heading
		title.text = fit(title, heading)
	if last_detail != line:
		last_detail = line
		detail.text = fit(detail, line)
	if action == null or last_action == action_line: return
	last_action = action_line
	var expanded := not action_line.is_empty()
	var rise := EXTRA_ROW if expanded else 0.0
	plate.mesh = extended if expanded else compact
	title.position.y = 0.010 + rise
	detail.position.y = -0.009 + rise
	action.text = fit(action, action_line)
	action.visible = expanded
	if diagnostic != null: diagnostic.position.y = HEIGHT * 0.5 + 0.016 + rise

func fit(label: Label3D, source: String) -> String:
	var line := source.get_slice("\n", 0).strip_edges()
	var limit := (WIDTH - 0.031) / label.pixel_size
	if label.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x <= limit: return line
	while not line.is_empty():
		line = line.left(-1)
		var shortened := line.strip_edges() + "…"
		if label.font.get_string_size(shortened, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x <= limit:
			return shortened
	return ""

func show_diagnostic(value: String):
	if diagnostic.text != value: diagnostic.text = value
	diagnostic.visible = not value.is_empty()

func follow_wrist(grip: Node3D, head: Camera3D, delta: float):
	var offset := grip.global_position - head.global_position
	var lateral := head.global_basis.x.slide(Vector3.UP).normalized()
	var target := grip.global_position + Vector3.UP * 0.105 - lateral * 0.039 + offset.normalized() * 0.025
	var toward := head.global_position - target
	if offset.length_squared() < 0.044 or toward.length_squared() < 0.063:
		hide()
		return
	var up := Vector3.UP if absf(toward.normalized().y) < 0.97 else head.global_basis.y
	var facing := Basis.looking_at(toward, up, true)
	if not visible or global_position.distance_squared_to(target) > 0.1225:
		global_transform = Transform3D(facing, target)
	else:
		var weight := 1.0 - exp(-20.0 * delta)
		global_transform = global_transform.interpolate_with(Transform3D(facing, target), weight)
	show()
