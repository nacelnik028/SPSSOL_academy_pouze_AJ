extends RefCounted

# Signs of use: wear across the doorways, caster marks under chairs, dried stains on
# the floors and water marks on ceiling tiles. Multiply decals (unshaded,
# BLEND_MODE_MUL) from assets/textures/grime/grime_atlas.png
# (tools/build_grime_textures.py): they darken whatever light the surface gets, baked
# or real time, on the PC and on the PICO alike. All quads of one scope are one mesh
# (one draw call; multiplying does not depend on the drawing order). Places come from
# the built geometry (floors, ceilings, seats, portals), positions from a fixed seed,
# so every run sees the same rooms. No collider, no light map, never an occluder.
# --clean-rooms leaves them out (A/B comparisons).
const ATLAS := "res://assets/textures/grime/grime_atlas.png"
enum {SCUFF, STAIN, SMUDGE, WHEEL}
# Lift above the surface (no z-fighting at VR distances, no visible gap).
const LIFT := 0.004
const FLOOR_STAINS_PER_M2 := 1.0/22.0
const CEILING_STAINS_PER_M2 := 1.0/70.0
const CORNERS := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
static var shared_material: StandardMaterial3D = null

static func enabled() -> bool:
	return not "--clean-rooms" in OS.get_cmdline_user_args() and ResourceLoader.exists(ATLAS)

static func material() -> StandardMaterial3D:
	if shared_material != null: return shared_material
	var result := StandardMaterial3D.new()
	result.resource_name = "grime"
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	result.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	result.albedo_texture = load(ATLAS)
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	result.disable_receive_shadows = true
	result.disable_fog = true
	shared_material = result
	return result

# Floor and ceiling slabs below scope in world space: [{rect, y}] (top or bottom face).
static func slabs(scope: Node, ceilings: bool) -> Array:
	var found := []
	for node in scope.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree() or node.has_meta("grime") or node.mesh == null: continue
		var box: AABB = node.global_transform*node.get_aabb()
		if box.size.y > 0.35 or box.size.x < 2.0 or box.size.z < 2.0: continue
		var y: float = box.position.y if ceilings else box.end.y
		if ceilings and (y < 2.6 or y > 4.6): continue
		if not ceilings and (y < -0.05 or y > 0.06): continue
		found.append({"rect": Rect2(box.position.x,box.position.z,box.size.x,box.size.z), "y": y})
	return found

static func surface_at(list: Array, point: Vector2, ceilings: bool) -> float:
	var best := INF if ceilings else -INF
	for slab in list:
		if slab.rect.has_point(point): best = minf(best,slab.y) if ceilings else maxf(best,slab.y)
	return best

# One horizontal quad (in the XZ plane of basis) at a world position.
static func quad(list: Array, cell: int, at: Vector3, size: Vector2, basis: Basis):
	list.append([Transform3D(basis,at),size,cell])

# Signs of use in everything built below scope (the world, a set of 04). floor_scope
# adds the floors of the room a set stands in (seats there still get caster marks).
static func dress(scope: Node3D, seed_text: String, floor_scope: Node = null) -> MeshInstance3D:
	if not enabled(): return null
	var own_floors := slabs(scope,false)
	var floors := own_floors+(slabs(floor_scope,false) if floor_scope != null else [])
	var ceilings := slabs(scope,true)
	var random := RandomNumberGenerator.new()
	random.seed = hash(seed_text)
	var quads := []
	# Dried spills and water marks spread over the larger floors and tiled ceilings.
	for slab in own_floors:
		var rect: Rect2 = slab.rect.grow(-0.8)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0: continue
		for i in int(round(rect.get_area()*FLOOR_STAINS_PER_M2)):
			var at := rect.position+Vector2(random.randf(),random.randf())*rect.size
			var size := random.randf_range(0.35,0.9)
			if surface_at(floors,at,false) > slab.y+0.001: continue
			quad(quads,STAIN,Vector3(at.x,slab.y+LIFT,at.y),Vector2(size,size*random.randf_range(0.7,1.0)),Basis(Vector3.UP,random.randf()*TAU))
	for slab in ceilings:
		var rect: Rect2 = slab.rect.grow(-1.0)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0: continue
		for i in int(round(rect.get_area()*CEILING_STAINS_PER_M2)):
			var at := rect.position+Vector2(random.randf(),random.randf())*rect.size
			var size := random.randf_range(0.3,0.6)
			if surface_at(ceilings,at,true) < slab.y-0.001: continue
			quad(quads,STAIN,Vector3(at.x,slab.y-LIFT,at.y),Vector2(size,size),Basis(Vector3.UP,random.randf()*TAU))
	# Caster marks under every upholstered seat at sitting height.
	for node in scope.find_children("*","MeshInstance3D",true,false):
		if not node.is_visible_in_tree() or node.get_meta("surface","") != "fabric": continue
		var centre: Vector3 = (node.global_transform*node.get_aabb()).get_center()
		if centre.y < 0.3 or centre.y > 0.7: continue
		var y := surface_at(floors,Vector2(centre.x,centre.z),false)
		if y == -INF: continue
		quad(quads,WHEEL,Vector3(centre.x,y+LIFT,centre.z),Vector2(1.3,1.3),Basis(Vector3.UP,random.randf()*TAU))
	# Wear across every portal threshold, on both sides.
	for frame in scope.find_children("PortalFrame","Node3D",true,false):
		if not frame.is_visible_in_tree(): continue
		var across: Basis = Basis(Vector3.UP,frame.global_rotation.y)
		for side in [-1.0,1.0]:
			var at: Vector3 = frame.global_transform*Vector3(0,0,side*1.0)
			var y := surface_at(floors,Vector2(at.x,at.z),false)
			if y == -INF: continue
			quad(quads,SCUFF,Vector3(at.x,y+LIFT,at.z),Vector2(2.6,1.6),across*Basis(Vector3.UP,PI*0.5*(1.0+side)))
	if quads.is_empty(): return null
	var node := MeshInstance3D.new()
	node.name = "Grime"
	node.mesh = build(quads,scope.global_transform.affine_inverse())
	node.material_override = material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.set_meta("grime",true)
	node.set_meta("quads",quads.size())
	scope.add_child(node)
	return node

# All quads as one mesh in the space of the node that will hold it.
static func build(quads: Array, to_local: Transform3D) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry in quads:
		var place: Transform3D = to_local*entry[0]
		var half: Vector2 = entry[1]*0.5
		var cell: int = entry[2]
		var offset := Vector2(0.5*(cell%2),0.5*(cell/2))
		var normal := (place.basis*Vector3.UP).normalized()
		for i in [0,1,2,0,2,3]:
			var corner: Vector2 = CORNERS[i]
			tool.set_normal(normal)
			tool.set_uv(offset+(corner*0.5+Vector2(0.5,0.5))*0.5)
			tool.add_vertex(place*Vector3(corner.x*half.x,0.0,corner.y*half.y))
	return tool.commit()

static func release():
	shared_material = null
