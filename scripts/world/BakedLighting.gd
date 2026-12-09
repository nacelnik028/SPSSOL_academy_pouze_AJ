extends RefCounted

# Baked light (Godot LightmapGI) for the rooms that are built by code.
# tools/bake_lightmaps.ps1 builds the world headless, writes one bake scene with
# every static part, bakes it in the editor (on a hidden desktop) and stores the
# result in assets/lightmaps/: <area>_pc.lmbake + .exr for the PC (directional, normal
# maps keep their relief) and <area>_mobile.lmbake for the PICO (one layer, fewer
# texels); each export preset ships only its own. At run time the rooms are built by code as before; apply() finds every
# static part again by a key of its mesh and world transform and hands it the baked
# texels. Collisions, interaction and the scene tree stay as they were.
# Lights that cast shadows (the spots of 01 / 02) switch to BAKE_STATIC: lightmapped
# surfaces take their direct and indirect light from the bake. The shadowless lights
# (most of them: the hub and the classrooms are lit through shared walls by design)
# stay BAKE_DYNAMIC: their direct light stays real time as designed and the bake adds
# only their bounce (a baked shadow would black out the hub). Objects that move or
# change (interactive devices, cables, characters, props of 04) stay lit in real time
# and get the bounce light from the probes of the bake.
# Parts the bake does not know (new or moved since the last bake) simply stay lit in
# real time; tests/baked_lighting.gd reports them, so a rebake is never forgotten.
# --realtime-lighting brings back the former real-time light (A/B comparisons).
const FOLDER := "res://assets/lightmaps/"
const MANIFEST := "res://assets/lightmaps/lightmaps.json"
const LAYOUTS := "res://assets/lightmaps/uv2_layouts.res"
const PicoPerformance = preload("res://scripts/xr/PicoPerformance.gd")
const Layouts = preload("res://scripts/world/Uv2Layouts.gd")
# "world" is everything built at start; the three sets of 04 are built on first use.
const AREAS := ["world","hotel","airport","restaurant"]
# Parts smaller than this in every direction stay lit in real time (screws, keys,
# feet): they cost atlas space but show no light gradient of their own.
const MIN_PART := 0.25
# Generated UV2 charts: texels per metre at texel_scale 1, the same density as
# Godot's primitive meshes (rendering/lightmapping/primitive_meshes/texel_size 0.2 m).
const TEXELS_PER_METRE := 5.0
const CHART_PADDING := 2
# A chart must be a height field over its plane; steeper triangles start a new chart.
const CHART_NORMAL_LIMIT := 0.35

static var uv2_cache := {} # "<source mesh id>:<layout>" -> mesh with UV2 (or null)
static var layouts: Resource = null # Uv2Layouts: stored charts (loaded on first use)
static var recording := false # the bake export unwraps and records new charts
static var recorded := {} # source mesh instance id -> layout index (export only)
static var reports := {} # area -> report of the last apply()
static var off_for_test := false
static var variant_override := ""
static var unwrap_usec := 0

static func enabled() -> bool:
	return not off_for_test and not "--realtime-lighting" in OS.get_cmdline_user_args()

static func variant() -> String:
	if variant_override != "": return variant_override
	return "mobile" if PicoPerformance.wanted() else "pc"

static func data_path(area: String, kind := "") -> String:
	if kind == "": kind = variant()
	return FOLDER+area+"_"+kind+".lmbake"

# --- Which parts take baked light ------------------------------------------------

# Static parts below scope: [{node, key, caster}]. Interactive objects (and, with
# casters, the parts inside them, which only cast shadows in the bake), nodes that
# change at run time (meta "dynamic") and other areas (meta "bake_area") are skipped.
static func collect(scope: Node, area: String, casters := false) -> Array:
	var found := []
	walk(scope,area,false,found,casters,true,{})
	return found

# Parts with the same key (twins at one place) get _1, _2, ... in tree order.
static func walk(node: Node, area: String, interactive: bool, found: Array, casters: bool, top: bool, seen: Dictionary):
	if node is Node3D and not node.visible: return
	if node.get_meta("dynamic",false) or not node.get_meta("bake",true): return
	if not top and node.has_meta("bake_area") and node.get_meta("bake_area") != area: return
	if node is CharacterBody3D or node is XROrigin3D or node is Camera3D: return
	if node.has_method("set_focus"):
		if not casters or str(node.get("kind")) == "door": return
		interactive = true
	if node is MeshInstance3D and big_enough(node) and lit_opaque(node):
		var key := key_of(node)
		var count: int = seen.get(key,0)
		seen[key] = count+1
		if count > 0: key = "%s_%d" % [key,count]
		if with_uv2(node,key): found.append({"node": node, "caster": interactive, "key": key})
	for child in node.get_children(): walk(child,area,interactive,found,casters,false,seen)

static func big_enough(node: MeshInstance3D) -> bool:
	if node.mesh == null: return false
	var size: Vector3 = node.mesh.get_aabb().size*node.global_transform.basis.get_scale()
	return maxf(size.x,maxf(size.y,size.z)) >= MIN_PART

static func lit_opaque(node: GeometryInstance3D) -> bool:
	if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: return false
	if node is MeshInstance3D:
		if node.mesh == null or node.mesh.get_surface_count() == 0: return false
		for surface in node.mesh.get_surface_count():
			if not lit_opaque_material(node.get_active_material(surface)): return false
		return true
	return lit_opaque_material(node.material_override)

# Lit and opaque (no material means Godot's default one, which is both).
static func lit_opaque_material(material) -> bool:
	if material == null: return true
	if material is BaseMaterial3D:
		if material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: return false
		if material.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA,BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS,BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]: return false
		return material.blend_mode == BaseMaterial3D.BLEND_MODE_MIX
	if material is ShaderMaterial:
		if material.shader == null: return false
		var code: String = material.shader.code
		return not (code.contains("unshaded") or code.contains("blend_add") or code.contains("blend_mul") or RegEx.create_from_string("\\bALPHA\\s*=").search(code) != null)
	return false

# Rounded to 1 mm / 0.001 with the rounding edge moved off round numbers, so the
# same part gets the same key on the PC and on the PICO.
static func quantised(value: float) -> int:
	return int(floor(value*1000.0+0.377))

static func key_of(node: MeshInstance3D) -> String:
	var t := node.global_transform
	var aabb: AABB = node.mesh.get_aabb()
	var words := PackedStringArray([node.mesh.get_class(),str(node.mesh.get_surface_count())])
	for v in [aabb.position,aabb.size,t.origin,t.basis.x,t.basis.y,t.basis.z]:
		for i in 3: words.append(str(quantised(v[i])))
	return "k"+"|".join(words).md5_text().substr(0,16)

# --- UV2 ------------------------------------------------------------------------

static func has_uv2(mesh: Mesh) -> bool:
	for surface in mesh.get_surface_count():
		if mesh.surface_get_format(surface) & Mesh.ARRAY_FORMAT_TEX_UV2 == 0: return false
	return true

static func layout_store() -> Resource:
	if layouts == null:
		layouts = load(LAYOUTS) if not recording and ResourceLoader.exists(LAYOUTS) else Layouts.new()
	return layouts

# Primitive meshes make their own UV2; imported meshes have it when imported with
# "Static Lightmaps"; other array meshes take the charts stored with the bake
# (the bake export makes them with layout_of()).
static func with_uv2(node: MeshInstance3D, key: String) -> bool:
	var mesh: Mesh = node.mesh
	if mesh is PrimitiveMesh:
		if not mesh.add_uv2: mesh.add_uv2 = true
		return true
	if not mesh is ArrayMesh: return false
	if has_uv2(mesh): return mesh.lightmap_size_hint != Vector2i.ZERO
	var store := layout_store()
	var index := -1
	if recording:
		var id := mesh.get_instance_id()
		if not recorded.has(id):
			var layout := layout_of(mesh)
			recorded[id] = store.add(layout) if not layout.is_empty() else -1
		index = recorded[id]
		if index >= 0: store.keys[key] = index
	else:
		index = store.keys.get(key,-1)
	if index < 0: return false
	var cache_key := "%d:%d" % [mesh.get_instance_id(),index]
	if not uv2_cache.has(cache_key):
		var clock := Time.get_ticks_usec()
		uv2_cache[cache_key] = with_layout(mesh,store.layouts[index])
		unwrap_usec += Time.get_ticks_usec()-clock
	if uv2_cache[cache_key] == null: return false
	node.mesh = uv2_cache[cache_key]
	return true

# The bake export: stores every chart it made (assets/lightmaps/uv2_layouts.res).
static func save_layouts() -> int:
	return ResourceSaver.save(layout_store(),LAYOUTS)

static func release():
	uv2_cache.clear()
	layouts = null
	recorded.clear()

# The source mesh de-indexed (native SurfaceTool) with the stored charts as UV2;
# null when the mesh no longer matches the charts (changed since the bake).
static func with_layout(source: ArrayMesh, layout: Dictionary) -> ArrayMesh:
	var stored: Array = layout.get("surfaces",[])
	if stored.size() != source.get_surface_count(): return null
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var tool := SurfaceTool.new()
		tool.create_from(source,surface)
		tool.deindex()
		var arrays := tool.commit_to_arrays()
		var uv2: PackedVector2Array = stored[surface]
		if PackedVector3Array(arrays[Mesh.ARRAY_VERTEX]).size() != uv2.size(): return null
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,source.surface_get_material(surface))
		result.surface_set_name(surface,source.surface_get_name(surface))
	result.lightmap_size_hint = layout.hint
	result.set_meta("generated_uv2",true)
	return result

# The mesh with freshly made charts (tests; the export goes through with_uv2()).
static func unwrap(source: ArrayMesh) -> ArrayMesh:
	var layout := layout_of(source)
	return null if layout.is_empty() else with_layout(source,layout)

# Charts: triangles joined by shared vertices, split where a triangle turns away
# from the chart's direction, projected onto the plane across that direction and
# packed on shelves. Deterministic: the bake and every run make the same UV2.
# UV2 per surface in the order of the de-indexed mesh (corners of triangle 0, 1, ...).
static func layout_of(source: ArrayMesh) -> Dictionary:
	var surfaces := []
	var charts := [] # [surface, triangle list, axis u, axis v, min, size]
	for surface in source.get_surface_count():
		if source.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return {}
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if indices.is_empty(): indices = PackedInt32Array(range(vertices.size()))
		surfaces.append([vertices,indices])
		var parent := PackedInt32Array(range(vertices.size()))
		var triangles := indices.size()/3
		for t in triangles:
			for corner in [1,2]: join(parent,indices[t*3],indices[t*3+corner])
		# A box made of separate faces gives one flat chart per face.
		var groups := {}
		for t in triangles:
			var root := find(parent,indices[t*3])
			if not groups.has(root): groups[root] = []
			groups[root].append(t)
		for root in groups.keys():
			for chart in split(groups[root],vertices,indices):
				charts.append([surface]+chart)
	if charts.is_empty(): return {}
	var sizes := []
	for chart in charts:
		var extent: Vector2 = chart[5]
		sizes.append(Vector2i(maxi(1,ceili(extent.x*TEXELS_PER_METRE))+CHART_PADDING*2,maxi(1,ceili(extent.y*TEXELS_PER_METRE))+CHART_PADDING*2))
	var packed := pack(sizes)
	var atlas: Vector2i = packed.size
	var result := []
	for surface in surfaces.size():
		var vertices: PackedVector3Array = surfaces[surface][0]
		var indices: PackedInt32Array = surfaces[surface][1]
		var uv2 := PackedVector2Array()
		uv2.resize(indices.size())
		for index in charts.size():
			var chart: Array = charts[index]
			if chart[0] != surface: continue
			var origin: Vector2 = Vector2(packed.positions[index]+Vector2i.ONE*CHART_PADDING)
			var axis_u: Vector3 = chart[2]
			var axis_v: Vector3 = chart[3]
			var low: Vector2 = chart[4]
			for t in chart[1]:
				for corner in 3:
					var p: Vector3 = vertices[indices[t*3+corner]]
					var flat: Vector2 = Vector2(p.dot(axis_u),p.dot(axis_v))-low
					uv2[t*3+corner] = (origin+flat*TEXELS_PER_METRE)/Vector2(atlas)
		result.append(uv2)
	return {"surfaces": result, "hint": atlas}

static func find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i

static func join(parent: PackedInt32Array, a: int, b: int):
	var ra := find(parent,a)
	var rb := find(parent,b)
	if ra != rb: parent[maxi(ra,rb)] = mini(ra,rb)

static func normal_of(vertices: PackedVector3Array, indices: PackedInt32Array, t: int) -> Vector3:
	var a := vertices[indices[t*3]]
	return (vertices[indices[t*3+1]]-a).cross(vertices[indices[t*3+2]]-a)

# Splits one connected part into height-field charts: [triangles, u, v, min, size].
static func split(triangles: Array, vertices: PackedVector3Array, indices: PackedInt32Array) -> Array:
	var normal := Vector3.ZERO
	for t in triangles: normal += normal_of(vertices,indices,t)
	var direction := normal.normalized() if normal.length() > 0.000001 else Vector3.UP
	var flat := []
	var rest := []
	for t in triangles:
		var n := normal_of(vertices,indices,t)
		if n.length() < 0.0000001 or n.normalized().dot(direction) >= CHART_NORMAL_LIMIT: flat.append(t)
		else: rest.append(t)
	if flat.is_empty():
		# No common direction (a closed solid): one chart per facing axis.
		var by_axis := {}
		for t in triangles:
			var n := normal_of(vertices,indices,t)
			var axis := n.abs().max_axis_index()
			var key := axis*2+(1 if n[axis] >= 0.0 else 0)
			if not by_axis.has(key): by_axis[key] = []
			by_axis[key].append(t)
		var charts := []
		var keys := by_axis.keys()
		keys.sort()
		for key in keys:
			var axis_direction := Vector3.ZERO
			axis_direction[key/2] = 1.0 if key%2 == 1 else -1.0
			charts.append(chart(by_axis[key],vertices,indices,axis_direction))
		return charts
	var result := [chart(flat,vertices,indices,direction)]
	if not rest.is_empty(): result.append_array(split(rest,vertices,indices))
	return result

static func chart(triangles: Array, vertices: PackedVector3Array, indices: PackedInt32Array, direction: Vector3) -> Array:
	var helper := Vector3.UP if absf(direction.y) < 0.9 else Vector3.RIGHT
	var u := helper.cross(direction).normalized()
	var v := direction.cross(u).normalized()
	var low := Vector2(INF,INF)
	var high := Vector2(-INF,-INF)
	for t in triangles:
		for corner in 3:
			var p := vertices[indices[t*3+corner]]
			var q := Vector2(p.dot(u),p.dot(v))
			low = Vector2(minf(low.x,q.x),minf(low.y,q.y))
			high = Vector2(maxf(high.x,q.x),maxf(high.y,q.y))
	return [triangles,u,v,low,high-low]

# Shelf packing, tallest first (ties by order): {positions, size}.
static func pack(sizes: Array) -> Dictionary:
	var order := range(sizes.size())
	order.sort_custom(func(a, b):
		if sizes[a].y != sizes[b].y: return sizes[a].y > sizes[b].y
		if sizes[a].x != sizes[b].x: return sizes[a].x > sizes[b].x
		return a < b)
	var area := 0
	var widest := 0
	for size in sizes:
		area += size.x*size.y
		widest = maxi(widest,size.x)
	var width := maxi(widest,ceili(sqrt(float(area))*1.12))
	var positions := []
	positions.resize(sizes.size())
	var x := 0
	var y := 0
	var shelf := 0
	for index in order:
		var size: Vector2i = sizes[index]
		if x+size.x > width:
			y += shelf
			x = 0
			shelf = 0
		positions[index] = Vector2i(x,y)
		x += size.x
		shelf = maxi(shelf,size.y)
	return {"positions": positions, "size": Vector2i(width,y+shelf)}

# --- At run time -------------------------------------------------------------------

# Hands the baked texels of one area to its static parts. The LightmapGI node sits
# at the world origin below scope, so a hidden set hides its light map too.
static func apply(area: String, scope: Node3D) -> Dictionary:
	var report := {"area": area, "variant": variant(), "state": "off", "users": 0, "unbaked": 0, "dropped": 0, "ms": 0.0}
	reports[area] = report
	if not enabled(): return report
	var started := Time.get_ticks_usec()
	var path := data_path(area)
	if not ResourceLoader.exists(path):
		report.state = "missing"
		return report
	# A fresh copy per apply (its users are replaced below); the textures come from
	# the cache. duplicate() would fail in the Compatibility renderer (null texture).
	var source: LightmapGIData = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	var stored = source.get("user_data")
	stored = stored.duplicate() if stored is Array else stored
	if not stored is Array or source.lightmap_textures.is_empty():
		report.state = "empty"
		return report
	var nodes := {}
	unwrap_usec = 0
	var collect_started := Time.get_ticks_usec()
	for entry in collect(scope,area): nodes[entry.key] = entry.node
	report.collect_ms = float(Time.get_ticks_usec()-collect_started)/1000.0
	report.unwrap_ms = float(unwrap_usec)/1000.0
	var load_ms := float(collect_started-started)/1000.0
	report.load_ms = load_ms
	var lightmap := LightmapGI.new()
	lightmap.name = "BakedLight_"+area
	scope.add_child(lightmap)
	lightmap.global_transform = Transform3D.IDENTITY
	var data := source
	data.clear_users()
	var matched := {}
	for i in range(0,stored.size(),4):
		var stored_path := NodePath(stored[i])
		var key := str(stored_path.get_name(stored_path.get_name_count()-1))
		var node = nodes.get(key)
		if node == null:
			report.dropped += 1
			continue
		data.add_user(lightmap.get_path_to(node),stored[i+1],stored[i+2],-1)
		node.set_meta("lightmapped",true)
		matched[key] = true
	report.users = matched.size()
	report.unbaked = nodes.size()-matched.size()
	lightmap.light_data = data
	report.state = "baked"
	report.ms = float(Time.get_ticks_usec()-started)/1000.0
	return report

# PC maps: shadow casting lights are baked whole (on lightmapped surfaces Godot skips
# their real time light, so it counts once); shadowless lights keep real time direct
# light and are baked for their bounce only. The designed shadow setting decides
# (DisplaySettings keeps it in meta "original_shadow" when the quality turns shadows
# off), so the bake and every run agree.
# PICO maps: every light is baked whole. The PICO lights per vertex and baked parts get
# no vertex grid (PicoPerformance.grid_mesh), so a shadowless ceiling light would reach
# a 14 m floor only at its corners (03 and 05 were a fifth darker than 2.4.6); from the
# map the pools of light and the shadows are smooth and lightmapped parts skip the
# light passes. Objects outside the map (interactive parts, props) keep real time light.
static func direct_baked(light: Light3D, kind := "") -> bool:
	if kind == "": kind = variant()
	if kind == "mobile": return true
	return bool(light.get_meta("original_shadow",light.shadow_enabled))

static func static_lights(scope: Node):
	if not enabled(): return
	for light in scope.find_children("*","Light3D",true,false):
		light.light_bake_mode = Light3D.BAKE_STATIC if direct_baked(light) else Light3D.BAKE_DYNAMIC

# --- Bake scene (tools/bake_lightmaps.ps1) --------------------------------------------

# Colour the light bounces off: the material colour (the textures keep its mean).
static func bake_material(material) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	var colour := Color(0.5,0.5,0.5)
	if material is BaseMaterial3D:
		colour = material.get_meta("albedo_source",material.albedo_color)
		if material.emission_enabled:
			result.emission_enabled = true
			result.emission = material.emission
			result.emission_energy_multiplier = material.emission_energy_multiplier
			# A textured emission (the LED masks of the baked models: white x2 times the
			# mask) glows only where its texture does: the bake gets the mean of the
			# texture, not the whole surface lit up.
			if material.emission_texture != null:
				var mean := mean_colour(material.emission_texture)
				result.emission = (material.emission.srgb_to_linear()*mean).linear_to_srgb()
				result.emission.a = 1.0
	elif material is ShaderMaterial:
		for parameter in ["base_color","albedo","albedo_color","color","tint"]:
			var value = material.get_shader_parameter(parameter)
			if value is Color:
				colour = value
				break
	colour.a = 1.0
	result.albedo_color = colour
	return result

# Mean linear colour of a texture (black when its pixels cannot be read). Headless
# runs may not keep imported pixels, so the source image file is the fallback.
static func mean_colour(texture: Texture2D) -> Color:
	var image: Image = texture.get_image()
	if (image == null or image.is_empty()) and texture.resource_path != "":
		image = Image.load_from_file(ProjectSettings.globalize_path(texture.resource_path))
	if image == null or image.is_empty(): return Color.BLACK
	image = image.duplicate()
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.srgb_to_linear()
	image.convert(Image.FORMAT_RGBAF)
	# The last mipmap level (1x1, box filtered) is the mean of every pixel.
	image.clear_mipmaps()
	image.generate_mipmaps()
	var data := image.get_data()
	var offset := image.get_mipmap_offset(image.get_mipmap_count())
	return Color(data.decode_float(offset),data.decode_float(offset+4),data.decode_float(offset+8),1.0)
