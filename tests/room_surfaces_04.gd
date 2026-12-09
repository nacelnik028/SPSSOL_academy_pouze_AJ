extends "res://tests/test_helpers.gd"

# Surfaces of room 04 / Konverzace v angličtině, the whole world of this
# edition. Headless: collision layout of the sealed room and of each of its
# three environments, surface materials of the room and per environment
# (limits, world UVs, no normal maps, shaders without light() or screen/depth
# reads), PICO profile and release of the caches. The look is checked by
# tests/conversation_captures.gd. Isolated save and configs: pause_repair._init.
const RoomSurfaces=preload("res://scripts/world/RoomSurfaces.gd")
const Profile=preload("res://scripts/xr/PicoPerformance.gd")
const PLAN_04=[
	["04 předsíň koberec","",Vector3(16.5,-0.05,12),"carpet"],
	["04 scéna linoleum","",Vector3(5.5,-0.05,13),"linoleum"],
	["04 strop","",Vector3(10,4.0,13),"ceiling_tile"],
	["04 západní stěna","",Vector3(-1,2,13),"plaster"],
	["04 jižní stěna","",Vector3(10,2,19),"plaster"],
	["04 skin severní stěny","",Vector3(10,2,7.142),"plaster"],
	["04 přepážka předsíně","",Vector3(12,2,10),"plaster"],
	["04 skin východní stěny","",Vector3(20.858,2,15),"plaster"],
	["hotel parkety","hotel",Vector3(2,0,1.5),"parquet"],
	["hotel koberec","hotel",Vector3(0.5,0.009,-0.4),"rug"],
	["hotel obložení za recepcí","hotel",Vector3(2,1.5,-3.3),"wood"],
	["hotel přední stěna pultu","hotel",Vector3(0.5,0.52,-1.6),"wood"],
	["hotel mramorová deska pultu","hotel",Vector3(0,1.06,-1.8),"marble"],
	["hotel tapeta","hotel",Vector3(-4.6,2,0),"wallpaper"],
	["hotel kožená pohovka","hotel",Vector3(-3.6,0.22,0.6),"leather","hotel_sofa"],
	["hotel obrazy","hotel",Vector3(-4.508,1.85,-0.2),"panorama"],
	["letiště dlažba","airport",Vector3(2,0,1.5),"airport_tile"],
	["letiště stěna","airport",Vector3(2.5,1.5,-3.3),"plaster"],
	["letiště přepážka","airport",Vector3(-0.35,0.52,-1.6),"laminate"],
	["letiště pás","airport",Vector3(1.35,0.42,-1.7),"rubber"],
	["letiště okna na plochu","airport",Vector3(4.538,1.75,-0.8),"apron"],
	["letiště sloupky fronty","airport",Vector3(-3.6,0.48,0.4),"powder","queue_post"],
	["letiště sedadla","airport",Vector3(3.9,0.45,1.2),"leather","airport_seats"],
	["restaurace parkety","restaurant",Vector3(2,0,1.5),"parquet"],
	["restaurace cihlová stěna","restaurant",Vector3(-2,1.5,-3.3),"brick"],
	["restaurace cihly u stropu vlevo","restaurant",Vector3(-4.5,3.9,-3.3),"brick"],
	["restaurace cihly u stropu vpravo","restaurant",Vector3(4.5,3.9,-3.3),"brick"],
	["restaurace ubrus","restaurant",Vector3(0,0.755,-1.55),"linen","restaurant_table"],
	["restaurace bar","restaurant",Vector3(3.1,0.55,-2.2),"wood"],
	["restaurace deska baru","restaurant",Vector3(3.1,1.12,-2.2),"marble"],
	["restaurace tabule","restaurant",Vector3(-2.6,1.45,-2.605),"slate"]
]
const ENVIRONMENTS=["hotel","airport","restaurant"]
const ConversationModels=preload("res://scripts/english/conversation/ConversationModels.gd")
# Collision layout (shapes, sizes and positions to the millimetre).
const LAYOUT_SHA_04="b34bb4eea2a7bfc04d042c065715c1a88005f3e0204dce2d20c15928caf80ad9"
# The restaurant baseline includes the three walls meeting at the ceiling.
const LAYOUT_SHA_ENV={"hotel":"76e1d2c3cf690159323b13de4537b4bc51cc4715dc54a00db2c7fb3a54fa6fe3","airport":"6fcee80f029880a2c4ca99976921f997a35b8be48683c6ae8ca3c11dc887a262","restaurant":"01fc4633e8bdea6c0b6d22c00239d657d21d660b9ae95cd82ec61721e2f8ed4c"}
# The shell of 04; each environment has its own limit of 14.
const LIMIT_04=8
const ENV_LIMIT=14
# Unlit surfaces mapped by their own UVs (no world triplanar).
const UNLIT=["panorama","apron"]

func kind_of(material) -> String:
	if material==null: return ""
	return str(material.get_meta("surface","")) if material.has_meta("surface") else ""

# Visible meshes (also MultiMesh instances from Geometry.batch_static) whose
# world AABB contains the point.
func meshes_at(point: Vector3) -> Array:
	var found=[]
	for node in shell.world.find_children("*","GeometryInstance3D",true,false):
		if not node.is_visible_in_tree(): continue
		if node is MeshInstance3D and node.mesh!=null and node.has_meta("parts"):
			# Merged decor (Geometry.merged): test the part boxes, not the whole mesh.
			for part in node.get_meta("parts"):
				if inside_part(part,node.to_local(point)): found.append(node.material_override); break
		elif node is MeshInstance3D and node.mesh!=null:
			if (node.global_transform*node.mesh.get_aabb()).grow(0.002).has_point(point): found.append(node.material_override)
		elif node is MultiMeshInstance3D and node.multimesh!=null and node.multimesh.mesh!=null:
			var box: AABB=node.multimesh.mesh.get_aabb()
			for i in node.multimesh.instance_count:
				if (node.global_transform*node.multimesh.get_instance_transform(i)*box).grow(0.002).has_point(point): found.append(node.material_override); break
	return found

# Point (in the merged mesh's space) inside a part [centre, size, yaw], 2 mm slack.
func inside_part(part: Array, point: Vector3) -> bool:
	var local: Vector3=Basis(Vector3.UP,float(part[2])).inverse()*(point-part[0])
	var half: Vector3=part[1]*0.5+Vector3.ONE*0.002
	return absf(local.x)<=half.x and absf(local.y)<=half.y and absf(local.z)<=half.z

# Batched instances (Geometry.batch_static) record their room.
func batched_in(node: Node, rooms: Array) -> bool:
	return node is MultiMeshInstance3D and str(node.get_meta("room","")) in rooms

func layout_fingerprint(within: Callable) -> Array:
	var lines=[]
	for shape in shell.world.find_children("*","CollisionShape3D",true,false):
		if not within.call(shape.global_position) or shell.world.player.is_ancestor_of(shape): continue
		var t: Transform3D=shape.global_transform
		var size="?"
		if shape.shape is BoxShape3D: size=str(shape.shape.size.snapped(Vector3.ONE*0.001))
		elif shape.shape is CylinderShape3D or shape.shape is CapsuleShape3D: size="%s r%.3f h%.3f" % [shape.shape.get_class(),shape.shape.radius,shape.shape.height]
		elif shape.shape is SphereShape3D: size="sphere r%.3f" % shape.shape.radius
		elif shape.shape!=null: size=shape.shape.get_class()
		lines.append("%s|%s|%s|%s|%s" % [size,str(t.origin.snapped(Vector3.ONE*0.001)),str(t.basis.x.snapped(Vector3.ONE*0.001)),str(t.basis.y.snapped(Vector3.ONE*0.001)),str(shape.disabled)])
	lines.sort()
	return lines

func in_04(point: Vector3) -> bool:
	return AABB(Vector3(-1.3,-0.6,6.7),Vector3(22.6,5.2,12.6)).has_point(point)

# Visible baked models of 04 with a mesh whose world AABB contains the point.
func models_at(point: Vector3) -> Array:
	var found=[]
	# Clashing sibling names are renamed (@Node3D@n): by meta, not by name.
	for node in shell.world.find_children("*","Node3D",true,false):
		if not node.has_meta("conversation_model") or not node.is_visible_in_tree(): continue
		for mesh in node.find_children("*","MeshInstance3D",true,false):
			if (mesh.global_transform*mesh.mesh.get_aabb()).grow(0.002).has_point(point): found.append(node.get_meta("conversation_model")); break
	return found

# Surface materials of the room -> number of nodes using them. Meshes belong to
# the room node; instances merged by Geometry.batch_static carry their room.
func surfaces_04() -> Dictionary:
	var found={}
	var room=shell.world.conversation_room
	for node in shell.world.find_children("*","GeometryInstance3D",true,false):
		var material=node.material_override
		if kind_of(material)=="" and not node.has_meta("surface"): continue
		if node is MultiMeshInstance3D:
			if not batched_in(node,["english"]): continue
		elif not room.is_ancestor_of(node): continue
		# The environments are counted separately (env_surfaces).
		if shell.world.conversation_room.stage.is_ancestor_of(node): continue
		found[material]=found.get(material,0)+1
		check(material!=null and kind_of(material)!="","Povrch v 04 má materiál se značkou surface: %s" % node.name)
		check(node is MultiMeshInstance3D or not node.has_meta("surface") or node.get_meta("surface")==kind_of(material),"Značka povrchu odpovídá materiálu: "+str(node.get_path()))
	return found

# Surface materials of one environment of 04 (descendants of its set root).
func env_surfaces(env: String) -> Dictionary:
	var found={}
	for node in shell.world.conversation_room.sets[env].find_children("*","GeometryInstance3D",true,false):
		var material=node.material_override
		if kind_of(material)=="": continue
		found[material]=found.get(material,0)+1
	return found

func env_layout(env: String) -> Array:
	var lines=[]
	var set_root: Node3D=shell.world.conversation_room.sets[env]
	for shape in set_root.find_children("*","CollisionShape3D",true,false):
		var t: Transform3D=set_root.global_transform.affine_inverse()*shape.global_transform
		lines.append("%s %s %s" % [str(t.origin.snapped(Vector3.ONE*0.001)),str(shape.shape.size.snapped(Vector3.ONE*0.001)) if shape.shape is BoxShape3D else shape.shape.get_class(),str(t.basis.get_euler().snapped(Vector3.ONE*0.001))])
	lines.sort()
	return lines

func shader_rules(material: ShaderMaterial, title: String):
	var code: String=material.shader.code if material.shader!=null else ""
	check(code.contains("render_mode "),"%s: shader má řádek render_mode" % title)
	check(not code.contains("void light("),"%s: shader nemá vlastní light()" % title)
	for word in ["SCREEN_TEXTURE","DEPTH_TEXTURE","hint_screen_texture","hint_depth_texture","blend_add","depth_draw_always"]:
		check(not code.contains(word),"%s: shader nepoužívá %s" % [title,word])

func run():
	var args=OS.get_cmdline_user_args()
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(20)
	var world=shell.world
	# Collision layout of the sealed room 04 is unchanged.
	var layout=layout_fingerprint(in_04)
	var sha="\n".join(layout).sha256_text()
	if "--print-baseline" in args: print("ROOM SURFACES 04 layout room %d shapes sha %s" % [layout.size(),sha])
	check(sha==LAYOUT_SHA_04,"Kolize učebny 04 jsou beze změny (%d tvarů, %s)" % [layout.size(),sha.left(12)])
	var active=0
	var room04=world.conversation_room
	# The shells and station furnishings are lazy: only the active station
	# has nodes. Check PICO's late-node handling as well as the initial world.
	var profile = Profile.new()
	profile.apply(world,world.get_viewport())
	var env_materials={}
	for env in [""]+ENVIRONMENTS:
		if env!="":
			room04.show_environment(env)
			check(room04.sets.values().filter(func(s): return s.visible).size()==1,"Aktivní je jen prostředí "+env)
			var env_sha="\n".join(env_layout(env)).sha256_text()
			if "--print-baseline" in args: print("ROOM SURFACES 04 layout %s %d shapes sha %s" % [env,env_layout(env).size(),env_sha])
			check(env_sha==LAYOUT_SHA_ENV[env],"Kolize prostředí %s jsou beze změny (%s)" % [env,env_sha.left(12)])
			var own=env_surfaces(env)
			check(own.size()<=ENV_LIMIT,"Nejvýš %d povrchových materiálů v prostředí %s (%d)" % [ENV_LIMIT,env,own.size()])
			for material in own: env_materials[material]=env
		for entry in PLAN_04:
			if entry[1]!=env: continue
			active+=1
			var at: Vector3=entry[2] if env=="" else room04.stage_to_world(entry[2])
			# Baked furniture (ConversationModels.gd) in place of the surface box.
			if entry.size()>4 and ConversationModels.available(entry[4]):
				var models=models_at(at)
				check(entry[4] in models,"%s je baked model %s (nalezeno %s)" % [entry[0],entry[4],str(models)])
				continue
			var kinds=meshes_at(at).map(kind_of)
			check(entry[3] in kinds,"%s má povrch %s (nalezeno %s)" % [entry[0],entry[3],str(kinds)])
	room04.show_environment("")
	var talk = shell.ui.game.conversation
	for conversation in talk.catalog.conversations:
		var stations: Array = [conversation.station]
		for cue in conversation.cues:
			if cue.station != "": stations.append(cue.station)
		for station in stations:
			room04.show_station(conversation.environment,station)
			var own := env_surfaces(conversation.environment)
			check(own.size()<=ENV_LIMIT,"Nejvýš %d povrchů na stanovišti %s (%d)" % [ENV_LIMIT,station,own.size()])
			for material in own: env_materials[material]=conversation.environment
	room04.show_environment("")
	# Materials per room: limit, world UVs, no normal maps, cheap shaders.
	var used={}
	for material in env_materials: used[material]="04 "+env_materials[material]
	var own_04=surfaces_04()
	check(own_04.size()<=LIMIT_04,"Nejvýš %d povrchových materiálů v 04 (%d)" % [LIMIT_04,own_04.size()])
	for material in own_04:
		used[material]="04"
		var title="04 %s" % kind_of(material)
		if material is StandardMaterial3D:
			if kind_of(material) in UNLIT: check(material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"%s je neosvětlený" % title)
			else: check(material.uv1_triplanar and material.uv1_world_triplanar,"%s je mapovaný ve světových souřadnicích" % title)
			check(not material.normal_enabled,"%s nemá normálovou mapu" % title)
		elif material is ShaderMaterial: shader_rules(material,title)
		else: check(false,"%s má nečekaný typ materiálu %s" % [title,str(material)])
	check(not own_04.is_empty(),"Učebna 04 má povrchové materiály")
	for removed in ["raised_floor.gdshader","river.gdshader","perforated_metal.gdshader"]:
		check(not FileAccess.file_exists("res://assets/materials/"+removed),removed+" je smazaný")
	check(FileAccess.file_exists("res://assets/materials/panorama.gdshader") and FileAccess.file_exists("res://assets/textures/rooms/panorama.png"),"Panorama zůstává (obrazy v hotelu)")
	# Headless: no images, no shader detail, switching (PicoBench rooms_plain) returns.
	check(not RoomSurfaces.enabled(),"V headless režimu jsou textury vypnuté")
	for material in used:
		if material is StandardMaterial3D: check(material.albedo_texture==null,"Headless povrch bez textury: "+kind_of(material))
		elif material is ShaderMaterial and material.get_shader_parameter("detail")!=null: check(material.get_shader_parameter("detail")==0.0,"Headless shader bez detailu: "+kind_of(material))
	RoomSurfaces.set_textures_enabled(false); RoomSurfaces.set_textures_enabled(true)
	check(RoomSurfaces.textures_on,"Přepnutí textur (A/B na headsetu) se vrátí")
	# PICO profile: lit surfaces stay world triplanar and are lit per vertex,
	# unlit ones (panorama) stay unshaded, shaders get vertex lighting.
	for material in used:
		var title="%s %s" % [used[material],kind_of(material)]
		if material is StandardMaterial3D:
			if kind_of(material) in UNLIT: check(material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED,"PICO: %s zůstal neosvětlený" % title)
			else: check(material.uv1_world_triplanar and material.shading_mode==BaseMaterial3D.SHADING_MODE_PER_VERTEX,"PICO: %s zůstal triplanar a po vrcholech" % title)
		elif material is ShaderMaterial:
			check(material.shader.code.contains("vertex_lighting") or material.shader.code.contains("unshaded"),"PICO: shader %s je po vrcholech nebo neosvětlený" % title)
	shell.queue_free(); await frames()
	check(RoomSurfaces.cache.is_empty() and RoomSurfaces.floors.is_empty() and RoomSurfaces.skies.is_empty(),"Cache povrchů se uvolní s místností")
	print("ROOM SURFACES 04: %d checks, %d failures; %d planned surfaces, materials 04 %d, environments %d" % [checks,failures,active,used.values().count("04"),env_materials.size()]); quit(1 if failures else 0)
