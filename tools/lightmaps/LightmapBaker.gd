@tool
extends Node3D

# Step 2 of tools/bake_lightmaps.ps1: root script of tools/lightmaps/bake/bake.scn.
# When the editor opens the scene it bakes every LightmapGI below this node with the
# editor's own "Bake Lightmaps" action (LightmapGI has no bake method for scripts),
# writes tools/lightmaps/bake/result.json and assets/lightmaps/lightmaps.json and quits
# the editor. Outside the editor
# the script does nothing. After each bake the scene's ambient light (export.json) goes
# into the probes of the map (see add_probe_ambient); tools/lightmaps/add_ambient.py
# does the same for the textures.
const RESULT := "res://tools/lightmaps/bake/result.json"
const EXPORT := "res://tools/lightmaps/bake/export.json"
const MANIFEST := "res://assets/lightmaps/lightmaps.json"
var frames := 0
var started := false

func _process(_delta):
	if not Engine.is_editor_hint() or started: return
	frames += 1
	if frames < 60: return
	started = true
	run()

func bake_button() -> Button:
	for button in EditorInterface.get_base_control().find_children("*","Button",true,false):
		for connection in button.get_signal_connection_list("pressed"):
			var action: Callable = connection.callable
			if action.is_standard() and action.get_method() == &"_bake" and str(action).contains("LightmapGI"):
				return button
	return null

# assets/lightmaps/lightmaps.json: what the bake knew (the parts of every area that the
# game must find again, from export.json) and what came out (tests/baked_lighting.gd).
func write_manifest(result: Dictionary):
	var exported = JSON.parse_string(FileAccess.get_file_as_string(EXPORT))
	if not exported is Dictionary: return
	var manifest := {"godot": Engine.get_version_info().string, "areas": {}}
	for area in exported.areas:
		var entry: Dictionary = exported.areas[area].duplicate(true)
		entry.bakes = {}
		for bake in result.bakes:
			if bake.area == area: entry.bakes[str(bake.lightmap).trim_prefix("Bake_")] = bake
		manifest.areas[area] = entry
	var file := FileAccess.open(MANIFEST,FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest,"	",true))
	file.close()

# Godot lights objects inside a LightmapGI from its probes (spherical harmonics) and
# leaves the scene's ambient out there; a flat ambient is the first coefficient only
# (irradiance c0 * sh0 with c0 = 0.886227 in the shaders). Marked in meta, never twice.
const SH_C0 := 0.886227
func add_probe_ambient(data: LightmapGIData, ambient: Color) -> int:
	if data == null or data.has_meta("academy_ambient"): return 0
	var probes = data.get("probe_data")
	if not probes is Dictionary or not probes.has("sh"): return 0
	var sh: PackedColorArray = probes.sh
	for i in range(0,sh.size(),9):
		var c := sh[i]
		sh[i] = Color(c.r+ambient.r/SH_C0,c.g+ambient.g/SH_C0,c.b+ambient.b/SH_C0,c.a)
	probes.sh = sh
	data.set("probe_data",probes)
	data.set_meta("academy_ambient",ambient)
	ResourceSaver.save(data,data.resource_path)
	return sh.size()/9

func run():
	var result := {"bakes": [], "ok": true}
	var exported = JSON.parse_string(FileAccess.get_file_as_string(EXPORT))
	var button := bake_button()
	if button == null:
		result.ok = false
		result.error = "Bake Lightmaps action not found"
	else:
		for lightmap in find_children("Bake_*","LightmapGI",true,false):
			# Bake mode of the lights for this map (export_bake_scene.gd: metas direct_pc / direct_mobile).
			var kind := str(lightmap.name).trim_prefix("Bake_")
			var direct := 0
			for light in lightmap.get_parent().find_children("*","Light3D",true,false):
				var whole := bool(light.get_meta("direct_"+kind,light.light_bake_mode == Light3D.BAKE_STATIC))
				light.light_bake_mode = Light3D.BAKE_STATIC if whole else Light3D.BAKE_DYNAMIC
				if whole: direct += 1
			EditorInterface.get_selection().clear()
			EditorInterface.get_selection().add_node(lightmap)
			EditorInterface.edit_node(lightmap)
			await get_tree().process_frame
			await get_tree().process_frame
			var clock := Time.get_ticks_msec()
			button.emit_signal("pressed")
			var data: LightmapGIData = lightmap.light_data
			var entry := {"area": str(lightmap.get_parent().name).trim_prefix("Area_"), "lightmap": str(lightmap.name), "seconds": float(Time.get_ticks_msec()-clock)/1000.0,
				"path": data.resource_path if data != null else "", "users": data.get_user_count() if data != null else 0,
				"textures": data.lightmap_textures.size() if data != null else 0, "direct_lights": direct}
			if data != null and not data.lightmap_textures.is_empty():
				var texture = data.lightmap_textures[0]
				entry.layers = texture.get_layers() if texture is TextureLayered else 0
				entry.size = [texture.get_width(),texture.get_height()] if texture is TextureLayered else []
			var light_ambient: Array = exported.areas.get(entry.area,{}).get("ambient",[0,0,0]) if exported is Dictionary else [0,0,0]
			entry.probes_with_ambient = add_probe_ambient(data,Color(light_ambient[0],light_ambient[1],light_ambient[2]))
			if entry.users == 0 or entry.textures == 0: result.ok = false
			result.bakes.append(entry)
			print("LIGHTMAP_BAKED ",JSON.stringify(entry))
	var file := FileAccess.open(RESULT,FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"  ",false))
	file.close()
	if result.ok: write_manifest(result)
	EditorInterface.save_scene()
	get_tree().quit()
