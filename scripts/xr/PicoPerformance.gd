extends RefCounted

# Standalone PICO 4 (Snapdragon XR2, GL Compatibility, 72 Hz) rendering profile.
# Only rendering is changed: collisions, interaction targets, saves and the
# simulation stay identical, so tests and gameplay do not depend on it.
# Desktop and PC VR keep their quality unless the profile is explicitly forced
# (`--pico-profile`) for measurement on a development PC.
# Measured on the desktop Compatibility renderer (tests/pico_vr.gd): the busiest
# views fall from 2300-3450 to 300-500 draw calls. On a PICO 4 Ultra the GPU,
# not the CPU, was the limit (PxrMetric: CPU 3-4 ms, GPU 20-26 ms in room 05):
# per-pixel omni lights dominate, so the profile lights vertices instead
# (A/B on the headset: GPU 26.5 -> 10.6 ms, 37 -> 68-72 FPS).
const Geo = preload("res://scripts/world/Geometry.gd")

# Lights fade out before they stop contributing; the shader then skips them.
const LIGHT_FADE_BEGIN = 11.0
const LIGHT_FADE_LENGTH = 4.0
# Hard detail cut-offs (no alpha fade, which would cost overdraw on mobile).
const DETAIL_MIN_RANGE = 4.5
const DETAIL_MAX_RANGE = 18.0
const DETAIL_SIZE_LIMIT = 0.35
# Port names and screen text are unreadable beyond a few metres; signs and
# boards (taller glyphs) stay visible across a room.
const SMALL_TEXT_HEIGHT = 0.035
const SMALL_TEXT_RANGE = 4.5
const SIGN_MIN_RANGE = 8.0
const SIGN_MAX_RANGE = 30.0
# Opaque wall-like boxes become occluders for Godot's CPU occlusion culling.
const OCCLUDER_MIN_HEIGHT = 1.4
const OCCLUDER_MIN_LENGTH = 1.2
const OCCLUDER_MAX_THICKNESS = 0.7
# Large boxes/planes get a vertex grid so vertex lighting keeps light pools.
const VERTEX_GRID = 0.6
const MAX_SUBDIVISIONS = 40

var world: Node3D
var report := {"lights":0,"shadows_off":0,"details":0,"labels":0,"occluders":0,"particles":0,"materials":0,"late":0,"vertex_materials":0,"vertex_shaders":0,"subdivided":0}
var vertex_shaders := {}
var grid_meshes := {}
var active := false

static func wanted() -> bool:
	return OS.has_feature("android") or "--pico-profile" in OS.get_cmdline_user_args()

func apply(scene: Node3D, viewport: Viewport) -> Dictionary:
	world = scene
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.use_occlusion_culling = true
	for node in world.find_children("*","WorldEnvironment",true,false):
		var environment: Environment = node.environment
		if environment == null: continue
		# Glow forces an extra full-resolution post pass per eye on the tiler.
		environment.glow_enabled = false
		environment.ssao_enabled = false
		environment.ssil_enabled = false
		environment.ssr_enabled = false
		environment.sdfgi_enabled = false
		environment.volumetric_fog_enabled = false
	for light in world.find_children("*","Light3D",true,false): limit_light(light)
	# Drifting dust is pure decoration: many alpha quads updated on the CPU.
	for particles in world.find_children("*","CPUParticles3D",true,false):
		particles.emitting = false
		particles.hide()
		report.particles += 1
	for material in Geo.materials.values(): simplify_material(material)
	for node in world.find_children("*","GeometryInstance3D",true,false):
		limit_node(node)
		vertex_light(node)
	add_occluders(world)
	if not active:
		active = true
		# Device models, cables and markers created later get the same limits.
		world.get_tree().node_added.connect(node_added)
	return report

func node_added(node: Node):
	# UI redraws add many Controls; reject them before walking the parent chain.
	if not (node is GeometryInstance3D or node is Light3D): return
	if not is_instance_valid(world) or not world.is_ancestor_of(node): return
	if node is GeometryInstance3D:
		if limit_node(node): report.late += 1
		if node is MeshInstance3D: simplify_material(node.material_override)
		vertex_light(node)
	elif node is Light3D: limit_light(node)

func limit_light(light: Light3D):
	if light.shadow_enabled: report.shadows_off += 1
	light.shadow_enabled = false
	if light is DirectionalLight3D or light.distance_fade_enabled: return
	light.distance_fade_enabled = true
	light.distance_fade_begin = LIGHT_FADE_BEGIN
	light.distance_fade_length = LIGHT_FADE_LENGTH
	report.lights += 1

# Triplanar normal-mapped metal is the most expensive shared material.
# Textured room surfaces keep their world triplanar mapping (the colour image would
# stretch); normal, roughness and occlusion maps go, they do nothing with vertex lighting.
func simplify_material(material):
	if material is StandardMaterial3D and material.normal_enabled:
		material.normal_enabled = false
		if material.albedo_texture == null:
			material.uv1_triplanar = false
			material.uv1_world_triplanar = false
		if material.roughness_texture != null:
			material.roughness_texture = null
			material.ao_enabled = false
			material.ao_texture = null
			if material.has_meta("base_roughness"): material.roughness = material.get_meta("base_roughness")
		report.materials += 1

# Vertex lighting: every lit material evaluates the lights per vertex instead
# of per pixel. Unshaded UI, labels, the vignette and the teleport arc keep
# their look because unshaded materials are left alone.
func vertex_light(node: GeometryInstance3D):
	if node.get_meta("pico_keep",false) or node is Label3D: return
	var material = node.material_override
	if node is MeshInstance3D and node.mesh != null:
		grid_mesh(node)
		if material == null:
			for surface in node.mesh.get_surface_count(): vertex_material(node.mesh.surface_get_material(surface))
			for surface in node.get_surface_override_material_count(): vertex_material(node.get_surface_override_material(surface))
	vertex_material(material)

func vertex_material(material):
	if material is BaseMaterial3D:
		if material.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			report.vertex_materials += 1
	elif material is ShaderMaterial and material.shader != null and material.shader.get_mode() == Shader.MODE_SPATIAL:
		var original: Shader = material.shader
		if original in vertex_shaders.values(): return
		var code: String = original.code
		if code.contains("unshaded") or code.contains("vertex_lighting"): return
		if not vertex_shaders.has(original):
			var copy := Shader.new()
			copy.code = with_vertex_lighting(code)
			vertex_shaders[original] = copy
			report.vertex_shaders += 1
		material.shader = vertex_shaders[original]

static func with_vertex_lighting(code: String) -> String:
	var at := code.find("render_mode ")
	if at >= 0: return code.substr(0,at)+"render_mode vertex_lighting, "+code.substr(at+12)
	return code.replace("shader_type spatial;","shader_type spatial;\nrender_mode vertex_lighting;")

# Same size and material, more vertices: a 14 m floor lit per vertex would
# otherwise only know the light at its four corners.
func grid_mesh(node: MeshInstance3D):
	var mesh = node.mesh
	# Lightmapped parts get their light from the bake, not from their vertices.
	if node.get_meta("lightmapped",false): return
	if not (mesh is BoxMesh or mesh is PlaneMesh) or mesh in grid_meshes.values(): return
	var size: Vector3 = mesh.size if mesh is BoxMesh else Vector3(mesh.size.x,0.0,mesh.size.y)
	if maxf(size.x,maxf(size.y,size.z)) <= VERTEX_GRID*2.0: return
	var steps := Vector3i(cuts(size.x),cuts(size.y),cuts(size.z))
	var key := str(mesh.get_instance_id())+":"+str(steps)
	if not grid_meshes.has(key):
		var finer = mesh.duplicate()
		finer.subdivide_width = steps.x
		finer.subdivide_depth = steps.z
		if finer is BoxMesh: finer.subdivide_height = steps.y
		grid_meshes[key] = finer
		report.subdivided += 1
	node.mesh = grid_meshes[key]

static func cuts(length: float) -> int:
	return clampi(ceili(length/VERTEX_GRID)-1,0,MAX_SUBDIVISIONS)

func limit_node(node: GeometryInstance3D) -> bool:
	if node.visibility_range_end > 0.0 or node.get_meta("pico_keep",false): return false
	var range_end := detail_range(node)
	if range_end <= 0.0: return false
	node.visibility_range_end = range_end
	node.visibility_range_end_margin = 0.5
	if node is Label3D: report.labels += 1
	else: report.details += 1
	return true

static func detail_range(node: GeometryInstance3D) -> float:
	if node is Label3D:
		var height: float = node.font_size*node.pixel_size
		return SMALL_TEXT_RANGE if height < SMALL_TEXT_HEIGHT else clampf(height*220.0,SIGN_MIN_RANGE,SIGN_MAX_RANGE)
	if node is MeshInstance3D and node.mesh != null:
		var box: AABB = node.get_aabb()
		var scale_value: Vector3 = node.global_basis.get_scale().abs() if node.is_inside_tree() else Vector3.ONE
		var largest: float = maxf(box.size.x*scale_value.x,maxf(box.size.y*scale_value.y,box.size.z*scale_value.z))
		if largest > 0.0 and largest <= DETAIL_SIZE_LIMIT: return clampf(largest*60.0,DETAIL_MIN_RANGE,DETAIL_MAX_RANGE)
	return 0.0

static func static_branch(node: Node, root: Node) -> bool:
	var current := node
	while current != null and current != root:
		if current.has_method("set_focus") or current.get_meta("dynamic",false): return false
		current = current.get_parent()
	return true

static func opaque(node: MeshInstance3D) -> bool:
	var material = node.material_override
	if material == null and node.mesh != null and node.mesh.get_surface_count() > 0: material = node.mesh.surface_get_material(0)
	if material is StandardMaterial3D:
		return material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_color.a >= 0.99
	return material is ShaderMaterial

static func wall_like(node: MeshInstance3D) -> bool:
	if not node.mesh is BoxMesh: return false
	var size: Vector3 = node.mesh.size*node.global_basis.get_scale().abs()
	return size.y >= OCCLUDER_MIN_HEIGHT and maxf(size.x,size.z) >= OCCLUDER_MIN_LENGTH and minf(size.x,size.z) <= OCCLUDER_MAX_THICKNESS

# Interactables (doors, devices) and anything flagged dynamic never occlude,
# so an opening door cannot hide the room behind it.
func add_occluders(root: Node3D):
	for node in root.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree() or node.has_meta("pico_occluder"): continue
		if not wall_like(node) or not opaque(node) or not static_branch(node,root): continue
		var occluder := OccluderInstance3D.new()
		occluder.name = "PicoOccluder"
		var shape := BoxOccluder3D.new()
		# Slightly inside the wall so signs and panels on its faces stay visible.
		var local: Vector3 = node.mesh.size
		var inset := Vector3(0.995,0.995,0.995)
		inset[local.min_axis_index()] = 0.6
		shape.size = local*inset
		occluder.occluder = shape
		node.add_child(occluder)
		node.set_meta("pico_occluder",true)
		report.occluders += 1
