extends SceneTree

# Look of room 04 beyond the surfaces (headless): skirting boards along the walls
# (Trim.gd), signs of use as one multiply decal mesh per scope (Grime.gd),
# baked furniture of the three sets of 04 (ConversationModels.gd), edge wear of bevelled
# parts (Geometry.worn) and the PC colour table (ColorGrade.gd). None of them may add a
# collider (a box a model covers is hidden and keeps its own); the collision
# fingerprints stay with tests/room_surfaces*.gd. The look itself is checked by the
# graphical captures. Normal maps of all baked models (glTF without them, PC from
# ModelNormals.gd, none with the PICO profile, out of the APK).
const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const Geo = preload("res://scripts/world/Geometry.gd")
const Grime = preload("res://scripts/world/Grime.gd")
const Grade = preload("res://scripts/world/ColorGrade.gd")
const ConversationModels = preload("res://scripts/english/conversation/ConversationModels.gd")
const Normals = preload("res://scripts/world/ModelNormals.gd")
const MODEL_FOLDERS := ["conversation","characters"]
const MODEL_META := ["conversation_model","character_model"]
# Stations of 04 whose set and props hold every baked model: model -> count.
const MODELS_04 := {
	"hotel_checkout": {"hotel_sofa":1,"coffee_table":1,"suitcase_leather":2},
	"airport_checkin": {"airport_seats":1,"queue_post":6,"suitcase_shell":1},
	"restaurant_order": {"bar_bottles":1,"bar_stool":2,"restaurant_table":1,"bistro_chair":2},
}
# Solid boxes under the models (sofa, coffee table; stool columns, pedestal, chair bases).
# Signs of use in the world scope (the anteroom and the empty stage of 04).
const GRIME_QUADS := 10
const COVERED_04 := {"hotel_checkout":2,"airport_checkin":0,"restaurant_order":5}
var checks := 0
var failures := 0

func _init():
	var tag := "user://academy_test_room_polish_"+str(OS.get_process_id())
	Saves.path_override = tag+".json"; Display.path_override = tag+".cfg"; Comfort.path_override = tag+"_vr.cfg"
	Saves.save_game({},true)
	call_deferred("run")

func check(ok: bool, caption: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(caption)

func frames(n: int):
	for i in n: await process_frame

func run():
	grade()
	wear()
	var shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames(10)
	var world: Node3D = shell.world
	skirting(world)
	grime(world)
	var room = world.conversation_room
	for env in ["hotel","airport","restaurant"]:
		var set_root: Node3D = room.ensure_set(env)
		var marks := set_root.find_children("Grime","MeshInstance3D",false,false)
		check(marks.size() <= 1,"Špína: prostředí %s má nejvýš jednu síť" % env)
	conversation_models(room)
	model_normals(world,room)
	shell.queue_free()
	await frames(3)
	print("ROOM POLISH: %d checks, %d failures" % [checks,failures])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path_override))
	quit(1 if failures > 0 else 0)

# Neutral greys stay neutral and keep their order; the table has the planned size.
func grade():
	var last := -1.0
	for i in 21:
		var v := float(i)/20.0
		var out: Color = Grade.grade(Color(v,v,v))
		check(absf(out.r-out.g) < 0.02 and absf(out.g-out.b) < 0.03,"Tónování: šedá %.2f zůstala neutrální (%s)" % [v,out])
		check(out.g >= last-0.0001,"Tónování: jas šedé roste (%.2f)" % v)
		last = out.g
	check(absf(Grade.grade(Color(0.5,0.5,0.5)).g-0.5) < 0.03,"Tónování: střední šedá zůstává střední")
	var table: ImageTexture3D = Grade.table()
	check(table.get_width() == Grade.LUT_SIZE and table.get_depth() == Grade.LUT_SIZE,"Tónování: tabulka %d^3" % Grade.LUT_SIZE)

# Bevelled parts: lighter rounded edges, faces keep the colour asked for.
func wear():
	var parent := Node3D.new()
	root.add_child(parent)
	var colour := Color("5a6b78")
	var part: MeshInstance3D = Geo.bevel(parent,Vector3.ZERO,Vector3(0.6,0.4,0.3),colour,0.0,0.03)
	var arrays: Array = part.mesh.surface_get_arrays(0)
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var face := 0
	var rim := 0
	for c in colours:
		# Vertex colours are stored with 8 bits.
		if absf(c.r-Geo.WORN_FACE) < 0.006: face += 1
		elif absf(c.r-1.0) < 0.006: rim += 1
	check(face > 0 and rim > 0 and face+rim == colours.size(),"Opotřebení: plochy %d a hrany %d" % [face,rim])
	var material: StandardMaterial3D = part.material_override
	check(material.vertex_color_use_as_albedo and material.get_meta("albedo_source") == colour,"Opotřebení: materiál násobí barvou vrcholů")
	var shown := material.albedo_color.srgb_to_linear()
	var wanted := colour.srgb_to_linear()
	check(absf(shown.g*Geo.WORN_FACE-wanted.g) < 0.004,"Opotřebení: plocha má původní barvu")
	parent.free()

func skirting(world: Node3D):
	var boards := world.find_children("Skirting_*","MeshInstance3D",true,false)
	var rooms := {}
	for board in boards:
		rooms[str(board.name).trim_prefix("Skirting_")] = true
		check(board.find_children("*","CollisionShape3D",true,false).is_empty() and not board.get_parent() is CollisionObject3D,"Sokl %s nemá kolizi" % board.name)
		for part in board.get_meta("parts",[]):
			var size: Vector3 = part[1]
			check(size.y <= 0.09 and size.z <= 0.03,"Sokl %s: díl je nízký a tenký (%s)" % [board.name,size])
	check(rooms.keys()==["english"],"Sokl: sokly má jen učebna 04 (%s)" % [rooms.keys()])

func grime(world: Node3D):
	var marks := world.find_children("Grime","MeshInstance3D",false,false)
	check(marks.size() == 1,"Špína: svět má jednu sloučenou síť (%d)" % marks.size())
	if marks.is_empty(): return
	var node: MeshInstance3D = marks[0]
	print("ROOM POLISH grime quads ",int(node.get_meta("quads",0)))
	check(int(node.get_meta("quads",0)) >= GRIME_QUADS,"Špína: aspoň %d stop (%d)" % [GRIME_QUADS,int(node.get_meta("quads",0))])
	var material: StandardMaterial3D = node.material_override
	check(material.blend_mode == BaseMaterial3D.BLEND_MODE_MUL and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,"Špína: neosvětlené násobení")
	check(node.gi_mode == GeometryInstance3D.GI_MODE_DISABLED and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Špína: bez stínů a mimo zapékání")
	check(node.find_children("*","CollisionShape3D",true,false).is_empty(),"Špína nemá kolizi")

# 04: every model in its place, none with a collider of its own; the boxes they cover
# are hidden and keep their colliders.
func conversation_models(room):
	for station in MODELS_04:
		var env: String = station.get_slice("_",0)
		room.show_station(env,station)
		var set_root: Node3D = room.sets[env]
		var counts := {}
		for node in set_root.find_children("*","Node3D",true,false):
			if not node.has_meta("conversation_model"): continue
			var model := str(node.get_meta("conversation_model"))
			counts[model] = counts.get(model,0)+1
			check(node.find_children("*","CollisionShape3D",true,false).is_empty(),"Nábytek 04: model %s nemá vlastní kolizi" % model)
			check(not node.find_children("*","MeshInstance3D",true,false).is_empty(),"Nábytek 04: model %s má síť" % model)
		for model in MODELS_04[station]:
			check(ConversationModels.available(model),"Nábytek 04: model %s chybí v assets/models/conversation/" % model)
			check(counts.get(model,0) == MODELS_04[station][model],"Nábytek 04: %s má %d× %s (%d)" % [station,MODELS_04[station][model],model,counts.get(model,0)])
		var covered := 0
		for mesh in set_root.find_children("*","MeshInstance3D",true,false):
			if not mesh.get_meta("covered_by_model",false): continue
			covered += 1
			var body: Node = mesh.get_parent()
			check(not mesh.visible and body is StaticBody3D and not body.find_children("*","CollisionShape3D",false,false).is_empty(),"Nábytek 04: zakrytý kvádr %s je skrytý a má kolizi" % body.name)
		check(covered == COVERED_04[station],"Nábytek 04: %s skrývá %d kvádrů pod modely (%d)" % [station,COVERED_04[station],covered])
	room.show_environment("")

# Normal maps: the glTF files leave them out (tools/blender/gltf_normals.py), the PC
# assigns <model>_normal.png (ModelNormals.gd), the PICO profile none, and the PICO
# presets leave the maps out of the APK.
func model_normals(world: Node3D, room):
	var files := 0
	for folder in MODEL_FOLDERS:
		for file in DirAccess.get_files_at("res://assets/models/"+folder):
			if not file.ends_with(".gltf"): continue
			files += 1
			var path := "res://assets/models/%s/%s" % [folder,file]
			check(not FileAccess.get_file_as_string(path).contains("normalTexture"),"Normály: %s odkazuje na normálovou mapu" % path)
			check(ResourceLoader.exists(path.get_basename()+"_normal.png"),"Normály: chybí %s" % path.get_basename()+"_normal.png")
	check(files == 18,"Normály: 18 modelů v %s (%d)" % [str(MODEL_FOLDERS),files])
	var seen := {}
	pc_normals(world,seen)
	# Props of 04 exist only while their station is shown.
	for station in MODELS_04:
		room.show_station(station.get_slice("_",0),station)
		pc_normals(room.sets[station.get_slice("_",0)],seen)
	room.show_environment("")
	for model in MODELS_04.values().reduce(func(all, models): return all+models.keys(),[]):
		check(seen.has(model),"Normály PC: model %s nenalezen" % model)
	# PICO profile: no map; the shared materials get it back for the PC afterwards.
	var sofa: Node3D = load(ConversationModels.FOLDER+"hotel_sofa.gltf").instantiate()
	Normals.apply(sofa,ConversationModels.FOLDER+"hotel_sofa_normal.png",true)
	var plain: BaseMaterial3D = sofa.find_children("*","MeshInstance3D",true,false)[0].mesh.surface_get_material(0)
	check(not plain.normal_enabled and plain.normal_texture == null,"Normály PICO: pohovka má normálovou mapu")
	Normals.apply(sofa,ConversationModels.FOLDER+"hotel_sofa_normal.png",false)
	check(plain.normal_enabled and plain.normal_texture != null,"Normály: PC mapa se nevrátila")
	sofa.free()
	var config := ConfigFile.new()
	check(config.load("res://export_presets.cfg") == OK,"Normály: nelze načíst export_presets.cfg")
	for section in config.get_sections():
		if not config.has_section_key(section,"platform"): continue
		var excluded := str(config.get_value(section,"exclude_filter","")).contains("assets/models/*_normal.png")
		var android: bool = config.get_value(section,"platform") == "Android"
		check(excluded == android,"Normály: předvolba %s %s normálové mapy modelů" % [config.get_value(section,"name"),"balí" if android else "vynechává"])

func pc_normals(scope: Node, seen: Dictionary):
	for mesh in scope.find_children("*","MeshInstance3D",true,false):
		var model := model_name(mesh)
		if model == "": continue
		for surface in mesh.mesh.get_surface_count():
			var material = mesh.get_active_material(surface)
			if not material is BaseMaterial3D: continue
			var path: String = material.normal_texture.resource_path if material.normal_texture != null else ""
			check(material.normal_enabled and path.get_file() == model+"_normal.png","Normály PC: %s nemá svou normálovou mapu (%s)" % [model,path])
		seen[model] = true

func model_name(node: Node) -> String:
	if node.has_meta("character_model"): return str(node.get_meta("character_model"))
	while node != null:
		for key in MODEL_META:
			if node.has_meta(key): return str(node.get_meta(key))
		node = node.get_parent()
	return ""

# Nodes carrying a meta flag (Godot renames clashing sibling names, so not by name).
func tagged(scope: Node, flag: String) -> Array:
	return scope.find_children("*","Node3D",true,false).filter(func(node): return node.get_meta(flag,false))
