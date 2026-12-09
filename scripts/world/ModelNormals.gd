extends RefCounted

# Normal maps of the baked models (server room, office, furniture of 04, characters).
# The glTF files leave them out (tools/blender/gltf_normals.py): the PC assigns
# <model>_normal.png here, the PICO lights per vertex, where a normal map would only
# cost bandwidth, and its export filters keep the maps out of the APK (about 16 MB).
# The materials of an imported scene are shared by its instances, so one call per
# instance only repeats the same assignment.
const PicoPerformance = preload("res://scripts/xr/PicoPerformance.gd")

static func apply(node: Node, normal_path: String, pico := PicoPerformance.wanted()):
	var texture: Texture2D = null
	if not pico and ResourceLoader.exists(normal_path): texture = load(normal_path)
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var material = mesh.mesh.surface_get_material(surface)
			if not material is BaseMaterial3D: continue
			material.normal_enabled = texture != null
			material.normal_texture = texture
