extends SceneTree

# Baked light (BakedLighting.gd, tools/bake_lightmaps.ps1, assets/lightmaps/).
# Headless: every area has its PC and PICO maps, the world and the three sets of 04
# find every baked part again (no part built since the bake stays unlit by the bake,
# no baked part is missing), lightmapped parts stay single nodes outside MultiMesh
# batches, on the PC shadow casting lights are BAKE_STATIC and shadowless ones
# BAKE_DYNAMIC, on the PICO every light is BAKE_STATIC (and so are the maps), bake
# materials glow only where the game does, --realtime-lighting brings back real-time
# light, generated UV2 charts never overlap and are the same on every run, and each
# export preset ships only the maps of its platform. The look is checked by the
# graphical captures (tests/conversation_captures.gd).
const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const Baked = preload("res://scripts/world/BakedLighting.gd")
const Geo = preload("res://scripts/world/Geometry.gd")
const SETS := ["hotel","airport","restaurant"]
var checks := 0
var failures := 0
var manifest := {}

func _init():
	var tag := "user://academy_test_baked_lighting_"+str(OS.get_process_id())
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
	files()
	uv2()
	emission()
	await world("pc")
	await world("mobile")
	await realtime()
	export_filters()
	print("BAKED_LIGHTING: %d checks, %d failures" % [checks,failures])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path_override))
	quit(1 if failures > 0 else 0)

func files():
	check(FileAccess.file_exists(Baked.MANIFEST),"Světlo: chybí assets/lightmaps/lightmaps.json")
	manifest = JSON.parse_string(FileAccess.get_file_as_string(Baked.MANIFEST)) if FileAccess.file_exists(Baked.MANIFEST) else {}
	var areas: Dictionary = manifest.get("areas",{})
	for area in Baked.AREAS:
		check(areas.has(area),"Světlo: manifest nezná oblast %s" % area)
		for kind in ["pc","mobile"]:
			var path := Baked.data_path(area,kind)
			check(ResourceLoader.exists(path),"Světlo: chybí %s" % path)
			if not ResourceLoader.exists(path): continue
			var data: LightmapGIData = load(path)
			check(not data.lightmap_textures.is_empty(),"Světlo: %s nemá obrázek" % path)
			check(data.get_user_count() >= areas.get(area,{}).get("users",[]).size(),"Světlo: %s má méně dílů než manifest" % path)
			check(data.is_using_spherical_harmonics() == (kind == "pc"),"Světlo: %s má mít %s" % [path,"směrovou mapu" if kind == "pc" else "jednu vrstvu"])
			# The scene's ambient light is in the maps (add_ambient.py) and in the probes
			# (LightmapBaker.gd): Godot leaves it out on everything the bake lights.
			var ambient: Array = areas.get(area,{}).get("ambient",[])
			check(ambient.size() == 3 and ambient[1] > 0.05,"Světlo: manifest %s nemá okolní světlo scény" % area)
			check(areas.get(area,{}).get("bakes",{}).get(kind,{}).get("ambient_added",[]) == ambient,"Světlo: mapa %s nemá přidané okolní světlo" % path)
			check(data.has_meta("academy_ambient"),"Světlo: sondy %s nemají okolní světlo" % path)
			# PC map: only the shadow casting lights whole; PICO map: every light whole
			# (BakedLighting.direct_baked).
			var lights: Array = areas.get(area,{}).get("lights",[])
			var wanted := lights.size() if kind == "mobile" else lights.filter(func(light): return light.get("direct_pc",false)).size()
			check(int(areas.get(area,{}).get("bakes",{}).get(kind,{}).get("direct_lights",-1)) == wanted,"Světlo: mapa %s nemá zapečené přímé světlo %d světel" % [path,wanted])

# Generated UV2: charts inside the unit square, never overlapping, same on every run.
func uv2():
	var parent := Node3D.new()
	root.add_child(parent)
	var bevel := Geo.bevel(parent,Vector3.ZERO,Vector3(1.2,0.75,0.6),Color.GRAY,0.0,0.03)
	var merged := Geo.merged(parent,"Test",[[Vector3.ZERO,Vector3(1,1,1)],[Vector3(0,1.5,0),Vector3(1,1,1)],[Vector3(2,0,0),Vector3(0.4,2,0.4),PI/2]])
	for node in [bevel,merged]:
		var first := Baked.unwrap(node.mesh)
		var second := Baked.unwrap(node.mesh)
		check(first != null and Baked.has_uv2(first),"Světlo: rozbalení UV2 selhalo")
		if first == null: continue
		var uv: PackedVector2Array = first.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		check(uv == second.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2],"Světlo: UV2 se při opakování liší")
		var inside := true
		for point in uv: inside = inside and point.x >= 0.0 and point.y >= 0.0 and point.x <= 1.0 and point.y <= 1.0
		check(inside,"Světlo: UV2 mimo jednotkový čtverec")
		check(first.lightmap_size_hint.x > 0 and first.lightmap_size_hint.y > 0,"Světlo: rozbalená síť nemá velikost mapy")
	parent.free()
	# Packing: random rectangles never overlap and stay inside the atlas.
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var sizes := []
	for i in 300: sizes.append(Vector2i(random.randi_range(3,40),random.randi_range(3,40)))
	var packed := Baked.pack(sizes)
	var rects := []
	for i in sizes.size(): rects.append(Rect2i(packed.positions[i],sizes[i]))
	var clean := true
	for i in rects.size():
		clean = clean and Rect2i(Vector2i.ZERO,packed.size).encloses(rects[i])
		for j in range(i+1,rects.size()): clean = clean and not rects[i].intersects(rects[j])
	check(clean,"Světlo: balení map se překrývá")

# Bake materials glow like the game: a textured emission (the LED masks of the baked
# models, white x2 times the mask) gives the mean of its texture, never the whole
# surface lit up; a plain emission (the procedural light strips) stays whole.
func emission():
	var plain := StandardMaterial3D.new()
	plain.emission_enabled = true
	plain.emission = Color("308caa")
	plain.emission_energy_multiplier = 0.8
	var baked := Baked.bake_material(plain)
	check(baked.emission_enabled and baked.emission.is_equal_approx(plain.emission) and is_equal_approx(baked.emission_energy_multiplier,0.8),"Světlo: zapékání nezachovalo jednobarevnou emisi")
	var models := []
	for folder in ["res://assets/models/conversation","res://assets/models/characters"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gltf"): models.append(folder.path_join(file))
	check(not models.is_empty(),"Světlo: pečené modely učebny 04 jsou k dispozici")
	for path in models:
		var node: Node = load(path).instantiate()
		for mesh in node.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				var material = mesh.mesh.surface_get_material(surface)
				if not material is BaseMaterial3D or material.emission_texture == null: continue
				var glow: float = Baked.bake_material(material).emission.srgb_to_linear().get_luminance()
				var whole: float = material.emission.srgb_to_linear().get_luminance()
				check(glow > 0.0 and glow < whole*0.1,"Světlo: %s svítí při zapékání celým povrchem (%.3f z %.3f)" % [path.get_file(),glow,whole])
		node.free()

func world(kind: String):
	Baked.variant_override = kind
	var shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames(12)
	var world_node: Node3D = shell.world
	var report: Dictionary = Baked.reports.get("world",{})
	var expected: Array = manifest.get("areas",{}).get("world",{}).get("users",[])
	check(report.get("state") == "baked","Světlo %s: svět není zapečený (%s)" % [kind,report.get("state")])
	check(report.get("unbaked",-1) == 0,"Světlo %s: %d dílů postavených po zapečení (spusť tools/bake_lightmaps.ps1)" % [kind,report.get("unbaked",-1)])
	check(report.get("users",0) == expected.size(),"Světlo %s: zapečeno %d z %d dílů" % [kind,report.get("users",0),expected.size()])
	var lightmap: LightmapGI = world_node.get_node_or_null("BakedLight_world")
	check(lightmap != null and lightmap.global_transform.is_equal_approx(Transform3D.IDENTITY),"Světlo %s: chybí mapa světa v počátku" % kind)
	var whole := 0
	var lights := world_node.find_children("*","Light3D",true,false)
	for light in lights:
		var wanted := Light3D.BAKE_STATIC if Baked.direct_baked(light) else Light3D.BAKE_DYNAMIC
		if wanted == Light3D.BAKE_STATIC: whole += 1
		check(light.light_bake_mode == wanted,"Světlo %s: %s má režim zapečení %d místo %d" % [kind,light.name,light.light_bake_mode,wanted])
	check(lights.size() >= 3,"Světlo %s: učebna 04 má svá stropní světla (%d)" % [kind,lights.size()])
	if kind == "mobile": check(whole == lights.size(),"Světlo PICO: zapečená mají být všechna světla (%d z %d)" % [whole,lights.size()])
	else: check(whole < lights.size(),"Světlo PC: světla bez stínů mají svítit v reálném čase")
	# PicoBench "light_realtime" (A/B on the headset) takes the maps off and puts them back.
	if lightmap != null:
		var bench = load("res://scripts/xr/PicoBench.gd").new()
		bench.shell = shell
		var data: LightmapGIData = lightmap.light_data
		var modes := world_node.find_children("*","Light3D",true,false).map(func(light): return light.light_bake_mode)
		bench.apply("light_realtime",true)
		await frames(2)
		check(lightmap.light_data == null and world_node.find_children("*","Light3D",true,false).all(func(light): return light.light_bake_mode == Light3D.BAKE_DYNAMIC),"Světlo %s: PicoBench light_realtime nevypnulo mapy" % kind)
		bench.apply("light_realtime",false)
		await frames(2)
		check(lightmap.light_data == data and world_node.find_children("*","Light3D",true,false).map(func(light): return light.light_bake_mode) == modes,"Světlo %s: PicoBench light_realtime nevrátilo mapy" % kind)
		bench.free()
	for node in world_node.find_children("*","MultiMeshInstance3D",true,false):
		var mesh: Mesh = node.multimesh.mesh
		var size := mesh.get_aabb().size
		check(maxf(size.x,maxf(size.y,size.z)) < Baked.MIN_PART or not Baked.lit_opaque_material(node.material_override),"Světlo %s: zapékaný díl skončil v MultiMesh" % kind)
	print("BAKED_LIGHTING %s world: %d parts, %.1f ms (load %.1f, collect %.1f, unwrap %.1f)" % [kind,report.get("users",0),report.get("ms",0.0),report.get("load_ms",0.0),report.get("collect_ms",0.0),report.get("unwrap_ms",0.0)])
	var room = world_node.conversation_room
	for env in SETS:
		room.ensure_set(env)
		var set_report: Dictionary = Baked.reports.get(env,{})
		var set_expected: Array = manifest.get("areas",{}).get(env,{}).get("users",[])
		check(set_report.get("state") == "baked" and set_report.get("unbaked",-1) == 0,"Světlo %s: prostředí %s (%s, %d nezapečených)" % [kind,env,set_report.get("state"),set_report.get("unbaked",-1)])
		check(set_report.get("users",0) == set_expected.size(),"Světlo %s: %s zapečeno %d z %d" % [kind,env,set_report.get("users",0),set_expected.size()])
		check(room.sets[env].get_node_or_null("BakedLight_"+env) != null,"Světlo %s: prostředí %s nemá mapu" % [kind,env])
	shell.queue_free()
	await frames(3)
	Baked.variant_override = ""

func realtime():
	Baked.off_for_test = true
	var shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames(12)
	check(shell.world.find_children("BakedLight_*","LightmapGI",true,false).is_empty(),"Světlo: --realtime-lighting nechalo mapu")
	var dynamic := true
	for light in shell.world.find_children("*","Light3D",true,false): dynamic = dynamic and light.light_bake_mode == Light3D.BAKE_DYNAMIC
	check(dynamic,"Světlo: --realtime-lighting nevrátilo světla v reálném čase")
	shell.queue_free()
	await frames(3)
	Baked.off_for_test = false

func export_filters():
	var config := ConfigFile.new()
	check(config.load("res://export_presets.cfg") == OK,"Světlo: nelze načíst export_presets.cfg")
	for section in config.get_sections():
		if not section.ends_with(".options") and config.has_section_key(section,"platform"):
			var platform: String = config.get_value(section,"platform")
			var exclude: String = config.get_value(section,"exclude_filter","")
			if platform == "Android":
				check(exclude.contains("assets/lightmaps/*_pc.*"),"Světlo: APK %s balí mapy PC" % section)
				check(not exclude.contains("_mobile."),"Světlo: APK %s vynechává mapy PICO" % section)
			elif platform == "Windows Desktop":
				check(exclude.contains("assets/lightmaps/*_mobile.*"),"Světlo: Windows %s balí mapy PICO" % section)
