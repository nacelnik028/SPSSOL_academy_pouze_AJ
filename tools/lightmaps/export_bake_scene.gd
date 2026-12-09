extends SceneTree

# Step 1 of tools/bake_lightmaps.ps1: builds the game world headless (own save and
# settings, never the player's), collects the static parts of every area exactly as
# BakedLighting.apply() does at run time and writes the bake scene
# tools/lightmaps/bake/bake.scn: one node per area with copies of the parts (key as
# name, same mesh with UV2, a plain material of the same colour), copies of the
# lights (shadows on; the bake mode of each map, BakedLighting.direct_baked, in metas
# direct_pc / direct_mobile for LightmapBaker.gd) and two LightmapGI nodes (PC and PICO) whose empty
# LightmapGIData already carries the target path in assets/lightmaps/. The UV2 charts
# made for parts built by code go to assets/lightmaps/uv2_layouts.res (the run time
# only reads them).
# Interactive objects that stand still go in as shadow casters only (caster_*): the
# bake gets their shadows, the run time drops them. The sets of 04 also get the
# surrounding walls of 04 (context_*) so their light bounces off a closed room.
const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const Baked = preload("res://scripts/world/BakedLighting.gd")
const SCENE := "res://tools/lightmaps/bake/bake.scn"
const EXPORT := "res://tools/lightmaps/bake/export.json"
const BAKER := "res://tools/lightmaps/LightmapBaker.gd"
# PC: directional maps (normal maps keep their relief), 10 texels per metre.
# PICO: one layer, 7.5 texels per metre (memory and bandwidth of the headset).
const SETTINGS := {
	"pc": {"directional": true, "texel_scale": 2.0, "max_texture_size": 4096},
	"mobile": {"directional": false, "texel_scale": 1.5, "max_texture_size": 4096},
}
const CASTER_TEXELS := 0.25
const CONTEXT_TEXELS := 0.5
var bake_root: Node3D
var report := {"areas": {}}

func _init():
	var tag := "user://academy_lightmap_export_"+str(OS.get_process_id())
	Saves.path_override = tag+".json"; Display.path_override = tag+".cfg"; Comfort.path_override = tag+"_vr.cfg"
	Saves.save_game({},true)
	# Fresh UV2 charts for every part built by code, stored next to the maps.
	Baked.release()
	Baked.recording = true
	call_deferred("run")

func frames(n: int):
	for i in n: await process_frame

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCENE.get_base_dir()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Baked.FOLDER))
	var shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames(30)
	var world: Node3D = shell.world
	bake_root = Node3D.new()
	bake_root.name = "LightmapBake"
	var lights := []
	for light in world.find_children("*","Light3D",true,false):
		if light.is_visible_in_tree() and light.light_energy > 0.0: lights.append(light)
	var everything := Baked.collect(world,"world",true)
	add_area("world",everything,lights,[])
	var room = world.conversation_room
	for env in ["hotel","airport","restaurant"]:
		var set_root: Node3D = room.ensure_set(env)
		for id in room.sets: room.sets[id].visible = id == env
		var entries := Baked.collect(set_root,env,true)
		var bounds := bounds_of(entries).grow(1.0)
		var context := []
		for entry in everything:
			if not entry.caster and room.is_ancestor_of(entry.node) and bounds.intersects(world_box(entry.node)): context.append(entry)
		var near := []
		for light in lights:
			if bounds.grow(reach(light)).has_point(light.global_position): near.append(light)
		add_area(env,entries,near,context)
		set_root.visible = false
	# The scene's flat ambient light: Godot leaves it out on lightmapped surfaces and on
	# objects lit by the bake's probes, so tools/lightmaps/add_ambient.py and
	# LightmapBaker.gd put it into the maps and probes (the rooms keep their designed fill).
	var ambient := scene_ambient(world)
	for area in report.areas: report.areas[area].ambient = [ambient.r,ambient.g,ambient.b]
	var layouts_saved := Baked.save_layouts()
	report.uv2_layouts = Baked.layout_store().layouts.size()
	Baked.recording = false
	bake_root.set_script(load(BAKER))
	var packed := PackedScene.new()
	var error := packed.pack(bake_root)
	if error == OK: error = ResourceSaver.save(packed,SCENE)
	if error == OK: error = layouts_saved
	report.scene = SCENE
	report.saved = error == OK
	var file := FileAccess.open(EXPORT,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  ",false))
	file.close()
	for area in report.areas:
		var a: Dictionary = report.areas[area]
		print("LIGHTMAP_EXPORT %s users=%d casters=%d context=%d lights=%d generated_uv2=%d" % [area,a.users.size(),a.casters,a.context,a.lights.size(),a.generated_uv2])
	print("LIGHTMAP_EXPORT_SAVED %s" % str(error == OK))
	bake_root.free()
	shell.queue_free()
	await frames(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path_override))
	quit(0 if error == OK else 1)

# Linear ambient colour times energy, as the renderer hands it to the shaders.
func scene_ambient(world: Node) -> Color:
	for node in world.find_children("*","WorldEnvironment",true,false):
		var environment: Environment = node.environment
		if environment == null or environment.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR: continue
		var colour := environment.ambient_light_color.srgb_to_linear()*environment.ambient_light_energy
		return Color(snappedf(colour.r,0.0001),snappedf(colour.g,0.0001),snappedf(colour.b,0.0001))
	return Color(0,0,0)

func reach(light: Light3D) -> float:
	if light is OmniLight3D: return light.omni_range
	if light is SpotLight3D: return light.spot_range
	return 1000.0

func world_box(node: MeshInstance3D) -> AABB:
	return node.global_transform*node.get_aabb()

func bounds_of(entries: Array) -> AABB:
	var result := AABB()
	var first := true
	for entry in entries:
		var box := world_box(entry.node)
		result = box if first else result.merge(box)
		first = false
	return result

func add_area(area: String, entries: Array, lights: Array, context: Array):
	var holder := Node3D.new()
	holder.name = "Area_"+area
	bake_root.add_child(holder)
	holder.owner = bake_root
	var materials := {}
	var users := []
	var casters := 0
	var generated := 0
	for entry in entries+context:
		var node: MeshInstance3D = entry.node
		var copy := MeshInstance3D.new()
		var is_context: bool = entry in context
		copy.name = ("context_" if is_context else "caster_" if entry.caster else "")+entry.key
		copy.mesh = node.mesh
		copy.transform = node.global_transform
		for surface in node.mesh.get_surface_count():
			var source = node.get_active_material(surface)
			var id: int = source.get_instance_id() if source != null else 0
			if not materials.has(id): materials[id] = Baked.bake_material(source)
			copy.set_surface_override_material(surface,materials[id])
		copy.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		copy.gi_lightmap_texel_scale = CONTEXT_TEXELS if is_context else CASTER_TEXELS if entry.caster else 1.0
		holder.add_child(copy)
		copy.owner = bake_root
		if entry.caster: casters += 1
		elif not is_context: users.append(entry.key)
		if node.mesh.has_meta("generated_uv2"): generated += 1
	var light_records := []
	for light in lights:
		var copy: Light3D = light.duplicate(0)
		copy.transform = light.global_transform
		# Shadowless lights stay BAKE_DYNAMIC in the PC map (it gets only their bounce);
		# the PICO map bakes every light whole. LightmapBaker.gd sets the mode of each
		# light from these metas before each bake.
		for kind in SETTINGS: copy.set_meta("direct_"+kind,Baked.direct_baked(light,kind))
		copy.light_bake_mode = Light3D.BAKE_STATIC if Baked.direct_baked(light,"pc") else Light3D.BAKE_DYNAMIC
		copy.shadow_enabled = true
		# Soft baked shadows from the size of the fitting (the run time light is unchanged).
		copy.light_size = maxf(light.light_size,0.25)
		copy.visible = true
		holder.add_child(copy)
		copy.owner = bake_root
		light_records.append({"class": light.get_class(), "position": var_to_str(light.global_position.snappedf(0.001)), "energy": light.light_energy, "color": light.light_color.to_html(false), "direct_pc": Baked.direct_baked(light,"pc")})
	for kind in SETTINGS:
		var lightmap := LightmapGI.new()
		lightmap.name = "Bake_"+kind
		lightmap.quality = LightmapGI.BAKE_QUALITY_HIGH
		lightmap.bounces = 3
		lightmap.directional = SETTINGS[kind].directional
		lightmap.texel_scale = SETTINGS[kind].texel_scale
		lightmap.max_texture_size = SETTINGS[kind].max_texture_size
		lightmap.interior = true
		lightmap.environment_mode = LightmapGI.ENVIRONMENT_MODE_DISABLED
		lightmap.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_8
		lightmap.use_denoiser = true
		var path := Baked.data_path(area,kind)
		# An empty data resource at the target path tells the editor where to save.
		ResourceSaver.save(LightmapGIData.new(),path)
		lightmap.light_data = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		holder.add_child(lightmap)
		lightmap.owner = bake_root
	users.sort()
	report.areas[area] = {"users": users, "casters": casters, "context": context.size(), "lights": light_records, "generated_uv2": generated, "settings": SETTINGS}
