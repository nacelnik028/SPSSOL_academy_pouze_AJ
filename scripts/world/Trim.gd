extends RefCounted

# Skirting boards along every wall, found in the built geometry: tall thin opaque
# parts standing on the floor. Each long face of a wall gets a board where nothing
# covers it (a wall skin in front, a wall butting into it, a door opening) and where a
# floor lies in front of it, so the boards stop at corners, jambs and skins and never
# run outside the rooms. One merged mesh per room (a few draw calls), visual only: no
# collider, never an occluder; it takes baked light like the walls.
# --clean-rooms leaves them out (A/B comparisons).
const Geo = preload("res://scripts/world/Geometry.gd")
const Grime = preload("res://scripts/world/Grime.gd")
const HEIGHT := 0.085
const DEPTH := 0.016
# A step at the top edge (a moulded profile instead of a plain slab).
const LIP_HEIGHT := 0.014
const LIP_DEPTH := 0.007
const MIN_RUN := 0.3
const WALL_HEIGHT := 2.2
const WALL_THICKNESS := 0.45
const COLOR := Color("2f363c")

static func enabled() -> bool:
	return not "--clean-rooms" in OS.get_cmdline_user_args()

# Wall-like parts below scope: [{rect (XZ), axis (0 = thin in x, 1 = thin in z), bottom}].
static func walls(scope: Node) -> Array:
	var found := []
	gather(scope,found)
	return found

static func gather(node: Node, found: Array):
	if node is Node3D and not node.visible: return
	if node.has_method("set_focus") or node.get_meta("dynamic",false) or node.has_meta("grime"): return
	if node is MeshInstance3D and node.mesh != null and preload("res://scripts/world/BakedLighting.gd").lit_opaque(node):
		var basis: Basis = node.global_transform.basis
		if absf(basis.x.normalized().x) > 0.999 or absf(basis.x.normalized().z) > 0.999:
			var box: AABB = node.global_transform*node.get_aabb()
			var thin := 0 if box.size.x <= box.size.z else 1
			var thickness: float = box.size.x if thin == 0 else box.size.z
			var length: float = box.size.z if thin == 0 else box.size.x
			if box.size.y >= WALL_HEIGHT and box.position.y <= 0.06 and box.position.y >= -0.4 and thickness <= WALL_THICKNESS and length >= 0.6:
				found.append({"rect": Rect2(box.position.x,box.position.z,box.size.x,box.size.z), "axis": thin})
	for child in node.get_children(): gather(child,found)

# Free runs [from, to] of one wall face (along the face) after removing every other
# wall that touches the band in front of it.
static func runs(list: Array, index: int, side: float) -> Array:
	var wall: Dictionary = list[index]
	var rect: Rect2 = wall.rect
	var across: int = wall.axis # 0: face normal along x
	var face: float = (rect.position.x if side < 0 else rect.end.x) if across == 0 else (rect.position.y if side < 0 else rect.end.y)
	var band_low := minf(face,face+side*(DEPTH+0.02))
	var band_high := maxf(face,face+side*(DEPTH+0.02))
	var start: float = rect.position.y if across == 0 else rect.position.x
	var end: float = rect.end.y if across == 0 else rect.end.x
	var free := [[start,end]]
	for other_index in list.size():
		if other_index == index: continue
		var other: Rect2 = list[other_index].rect
		var low: float = other.position.x if across == 0 else other.position.y
		var high: float = other.end.x if across == 0 else other.end.y
		if high <= band_low+0.001 or low >= band_high-0.001: continue
		var from: float = other.position.y if across == 0 else other.position.x
		var to: float = other.end.y if across == 0 else other.end.x
		var next := []
		for run in free:
			if to <= run[0] or from >= run[1]:
				next.append(run)
				continue
			if from > run[0]: next.append([run[0],from])
			if to < run[1]: next.append([to,run[1]])
		free = next
	var result := []
	for run in free:
		if run[1]-run[0] >= MIN_RUN: result.append(run)
	return result

# Skirting boards for everything below scope; floor_scope adds the floors of the
# room a set of 04 stands in. Returns the merged nodes.
static func dress(scope: Node3D, floor_scope: Node = null) -> Array:
	if not enabled(): return []
	var floors := Grime.slabs(scope,false)
	if floor_scope != null: floors += Grime.slabs(floor_scope,false)
	var list := walls(scope)
	var by_room := {}
	for index in list.size():
		var wall: Dictionary = list[index]
		for side in [-1.0,1.0]:
			for run in runs(list,index,side):
				var rect: Rect2 = wall.rect
				var middle: float = (run[0]+run[1])*0.5
				var length: float = run[1]-run[0]
				var face: float = (rect.position.x if side < 0 else rect.end.x) if wall.axis == 0 else (rect.position.y if side < 0 else rect.end.y)
				var front: Vector2 = Vector2(face+side*0.3,middle) if wall.axis == 0 else Vector2(middle,face+side*0.3)
				var floor_y := Grime.surface_at(floors,front,false)
				if floor_y == -INF: continue
				var yaw := 0.0 if wall.axis == 1 else PI*0.5
				var parts := []
				for layer in [[HEIGHT,DEPTH,0.0],[LIP_HEIGHT,DEPTH+LIP_DEPTH,HEIGHT-LIP_HEIGHT]]:
					var depth: float = layer[1]
					var offset: float = face+side*depth*0.5
					var centre_y: float = floor_y+layer[2]+layer[0]*0.5
					var centre := Vector3(offset,centre_y,middle) if wall.axis == 0 else Vector3(middle,centre_y,offset)
					# Boxes along local X: depth goes to local Z (yaw turns it onto the face normal).
					parts.append([centre,Vector3(length,layer[0],depth),yaw])
				var room := Geo.room_of(Vector3(front.x,0.0,front.y))
				if not by_room.has(room): by_room[room] = []
				by_room[room].append_array(parts)
	var result := []
	var to_local := scope.global_transform.affine_inverse()
	var scope_yaw := scope.global_rotation.y
	var rooms := by_room.keys()
	rooms.sort()
	for room in rooms:
		var parts := []
		for part in by_room[room]: parts.append([to_local*part[0],part[1],part[2]-scope_yaw])
		var node := Geo.merged(scope,"Skirting_"+room,parts,Geo.material(COLOR))
		node.set_meta("skirting",true)
		result.append(node)
	return result
