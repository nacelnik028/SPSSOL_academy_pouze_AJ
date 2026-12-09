extends RefCounted

# Surfaces of 01 / Serverovna, 02 / IT trénink, 03 / Programování,
# 04 / Konverzace v angličtině, 05 / Počítačové sítě and the academy hub (one system
# for the whole world; 05 had its own generated LabSurfaces until 2.3.7).
# Small seamless grey images (assets/textures/rooms/, made by
# tools/build_room_textures.gd) are shared, mipmapped and mapped in world
# triplanar UVs, so the pattern runs on across neighbouring boxes and MultiMesh
# instances. The colour is albedo_color; the image only carries structure
# (mean ~0.9, fine detail at most 5 % so it does not shimmer in VR).
# Since 4. 12. 2026 every kind has photoscanned CC0 maps (SurfaceTextures.gd, made by
# tools/build_pbr_textures.py): the PC gets colour, normal and ORM (occlusion R, roughness
# G) at 1024 px, the PICO only a 512 px colour with baked occlusion and relief, because it
# lights per vertex. The colour stays albedo_color times the set's gain (neutral image
# mean), so the palette is unchanged. --legacy-surfaces brings back the grey images below
# (A/B comparisons); headless runs load no images at all.
const FOLDER := "res://assets/textures/rooms/"
const PBR := preload("res://scripts/world/SurfaceTextures.gd")
# kind: [metres covered by one image, roughness, specular, default colour, metallic]
# Powder-coated steel keeps a little metallic response, so racks still read as
# metal on the PC after losing the shared normal-mapped metal material.
const KINDS := {
	"carpet": [1.0, 1.0, 0.18, Color("4b5157"), 0.0],
	"metal_panel": [2.0, 0.62, 0.5, Color("3a4a56"), 0.0],
	"plaster": [2.0, 0.92, 0.32, Color("4d5d68"), 0.0],
	"ceiling_tile": [1.2, 0.9, 0.3, Color("3b4955"), 0.0],
	"laminate": [1.0, 0.55, 0.5, Color("8999a1"), 0.0],
	"fabric": [0.25, 0.86, 0.35, Color("33454f"), 0.0],
	"powder": [0.5, 0.45, 0.5, Color("1d2933"), 0.45],
	"wood_hpl": [1.0, 0.6, 0.4, Color("8a6d55"), 0.0],
	# Light oak veneer desk tops of 02 and 03 (satin lacquer).
	"desk_wood": [1.2, 0.5, 0.45, Color("c4ad8c"), 0.0],
	# 03 / Programování
	# Matte enough that per-vertex specular on the PICO does not blotch the floor.
	"linoleum": [2.0, 0.72, 0.26, Color("9aa3a6"), 0.0],
	"whiteboard": [2.0, 0.22, 0.55, Color("e3e8e8"), 0.0],
	"cork": [0.5, 0.95, 0.2, Color("a57b54"), 0.0],
	"paper": [0.5, 0.9, 0.3, Color("ebe8df"), 0.0],
	# 04 / Konverzace v angličtině: oak panels and furniture, the restaurant's
	# brick wall (both images kept from the former London room) and the hub
	# benches (wood_slats).
	"brick": [0.9, 0.9, 0.3, Color("b39a72"), 0.0],
	"wood": [1.0, 0.6, 0.4, Color("8a6a4a"), 0.0],
	"wood_slats": [0.5, 0.7, 0.35, Color("b08660"), 0.0],
	# 04 environments (512 px images): hotel and restaurant herringbone parquet,
	# marble desk and bar tops, hotel wallpaper, rug and leather sofa; airport
	# tiles and baggage belt; restaurant linen tablecloth and slate board.
	"parquet": [1.2, 0.5, 0.45, Color("9a6b45"), 0.0],
	"marble": [1.6, 0.22, 0.6, Color("e6e2da"), 0.0],
	"wallpaper": [0.8, 0.9, 0.3, Color("c9b99a"), 0.0],
	"rug": [1.0, 1.0, 0.12, Color("7a2f2b"), 0.0],
	"leather": [0.5, 0.48, 0.45, Color("5a3a2a"), 0.0],
	"airport_tile": [1.8, 0.3, 0.55, Color("d4d7d6"), 0.0],
	"rubber": [0.5, 0.95, 0.2, Color("2b2f33"), 0.0],
	"linen": [0.2, 0.92, 0.25, Color("f2efe6"), 0.0],
	"slate": [1.2, 0.95, 0.2, Color("26302c"), 0.0],
	# Airport windows: unshaded colour image of the apron (6 m x 2.4 m period).
	"apron": [1.0, 1.0, 0.0, Color.WHITE, 0.0],
	# 05 / Počítačové sítě: static-dissipative vinyl tiles 0.6 m (2 x 2 per
	# image) and the grey painted plywood backboard behind the access desk.
	"esd_vinyl": [1.2, 0.68, 0.3, Color("8c979b"), 0.0],
	"plywood": [1.2, 0.86, 0.28, Color("8b9497"), 0.0],
	# Academy hub: oak lamellas beside the portals (vertical grain).
	"lamella": [1.0, 0.62, 0.38, Color("a5835e"), 0.0],
}
# Kinds with other scales or shading: the airport windows show an unshaded
# colour image of the apron (no lights, one texture; like the panorama).
const EXTRAS := {
	# Small parts of 05 and the hub without anisotropic filtering (PICO cost).
	"plywood": {"anisotropic": false},
	"lamella": {"anisotropic": false},
	"apron": {"scale": Vector3(6.0,2.4,6.0), "unshaded": true, "anisotropic": false},
}
# Kinds without a grey image of their own (--legacy-surfaces): the image they share.
const LEGACY_IMAGE := {"desk_wood": "wood_hpl"}
# Images besides KINDS: the speckle of the technical floor shader.
const SPECKLE := "floor_speckle"
const SERVER_FLOOR := preload("res://assets/materials/server_floor.gdshader")
const PANORAMA := preload("res://assets/materials/panorama.gdshader")
static var cache := {} # material key -> StandardMaterial3D
static var textures := {} # image name -> Texture2D
static var floors := [] # ShaderMaterial instances of server_floor.gdshader
static var skies := [] # ShaderMaterial instances of panorama.gdshader (hub corridor, 04 hotel pictures)
static var plain_for_comparison := false # A/B frame-time measurement only.
static var textures_on := true
static var generation_ms := 0.0 # time spent obtaining images (loading on PC/PICO)
# Tests only: load images in a headless run and pick the quality ("pc"/"mobile").
static var allow_headless := false
static var quality_override := ""
# PicoBench "rooms_legacy": the former grey images at run time (as --legacy-surfaces).
static var legacy_override := false

static func enabled() -> bool:
	return (DisplayServer.get_name()!="headless" or allow_headless) and not plain_for_comparison

# PBR sets unless --legacy-surfaces asks for the former grey images.
static func pbr_enabled() -> bool:
	return not legacy_override and not "--legacy-surfaces" in OS.get_cmdline_user_args()

# "mobile" wherever the PICO profile runs (Android, --pico-profile), else "pc".
static func quality() -> String:
	if quality_override!="": return quality_override
	return "mobile" if preload("res://scripts/xr/PicoPerformance.gd").wanted() else "pc"

static func pbr_set(kind: String) -> Dictionary:
	return PBR.SETS.get(kind,{}) if pbr_enabled() else {}

static func pbr_texture(image_name: String) -> Texture2D:
	return texture("pbr:"+image_name)

# Brightness of the old grey images (mean 0.9): the gain applies in linear light.
static func gained(color: Color, gain: float) -> Color:
	var linear := color.srgb_to_linear()
	var result := Color(minf(linear.r*gain,1.0),minf(linear.g*gain,1.0),minf(linear.b*gain,1.0)).linear_to_srgb()
	result.a = color.a
	return result

# Grey of the same (linear) luminance as color, times the gain: the image brings the hue.
static func neutral(color: Color, gain: float) -> Color:
	var linear := color.srgb_to_linear()
	var luminance := minf((0.2126*linear.r+0.7152*linear.g+0.0722*linear.b)*gain,1.0)
	var result := Color(luminance,luminance,luminance).linear_to_srgb()
	result.a = color.a
	return result

static func texture(image_name: String) -> Texture2D:
	if not enabled(): return null
	if not textures.has(image_name):
		var started := Time.get_ticks_usec()
		if image_name.begins_with("pbr:"): textures[image_name] = load(PBR.FOLDER+image_name.substr(4)+".jpg")
		else: textures[image_name] = load(FOLDER+image_name+".png")
		generation_ms += float(Time.get_ticks_usec()-started)/1000.0
	return textures[image_name]

static func material(kind: String, color: Color = Color(0,0,0,0), offset := Vector3.ZERO) -> StandardMaterial3D:
	var spec: Array = KINDS[kind]
	if color.a==0.0: color = spec[3]
	var key := kind+":"+color.to_html(false)+":"+str(offset)
	if cache.has(key): return cache[key]
	var result := StandardMaterial3D.new()
	result.resource_name = "surface_"+kind
	result.albedo_color = color
	result.uv1_triplanar = true
	result.uv1_world_triplanar = true
	var extra: Dictionary = EXTRAS.get(kind,{})
	var metres: float = pbr_set(kind).get("metres",float(spec[0]))
	result.uv1_scale = Vector3.ONE/(extra.scale if extra.has("scale") else Vector3.ONE*metres)
	if extra.get("unshaded",false): result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if extra.has("detail"):
		result.detail_enabled = true
		result.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		result.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		result.uv2_triplanar = true
		result.uv2_world_triplanar = true
		result.uv2_scale = Vector3.ONE/float(extra.detail_metres)
		if textures_on: result.detail_albedo = texture(extra.detail)
	result.uv1_offset = offset
	result.roughness = spec[1]
	result.metallic_specular = spec[2]
	result.metallic = spec[4]
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if extra.get("anisotropic",true) else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	result.set_meta("surface",kind)
	result.set_meta("base_color",color)
	result.set_meta("base_roughness",result.roughness)
	assign_textures(result,textures_on)
	cache[key] = result
	return result

# Images of one surface material: PBR set (PC maps or PICO colour) or the grey image;
# off = plain colour (rooms_plain A/B). Colour and roughness return to their base values.
static func assign_textures(item: StandardMaterial3D, on: bool):
	var kind: String = item.get_meta("surface")
	var pbr := pbr_set(kind)
	item.albedo_color = item.get_meta("base_color",item.albedo_color)
	item.roughness = item.get_meta("base_roughness",item.roughness)
	item.normal_enabled = false
	item.normal_texture = null
	item.roughness_texture = null
	item.ao_enabled = false
	item.ao_texture = null
	if not on or not enabled():
		item.albedo_texture = null
		return
	if pbr.is_empty():
		item.albedo_texture = texture(LEGACY_IMAGE.get(kind,kind))
		return
	var mobile := quality()=="mobile"
	item.albedo_texture = pbr_texture(kind+("_mobile" if mobile else "_albedo"))
	# Wood, stone, leather and cork show their own colour; the palette colour keeps
	# only its brightness, so signs keep their contrast.
	item.albedo_color = neutral(item.albedo_color,float(pbr.gain)) if pbr.get("own",false) else gained(item.albedo_color,float(pbr.gain))
	if mobile: return
	var orm := pbr_texture(kind+"_orm")
	item.normal_enabled = true
	item.normal_texture = pbr_texture(kind+"_normal")
	item.normal_scale = 1.0
	item.roughness = 1.0
	item.roughness_texture = orm
	item.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	item.ao_enabled = true
	item.ao_texture = orm
	item.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED

# Applies to the visible mesh of a Geometry.solid / Geometry.box / bevel node.
static func apply(node: Node, kind: String, color: Color = Color(0,0,0,0), offset := Vector3.ZERO) -> MeshInstance3D:
	var mesh: MeshInstance3D = node if node is MeshInstance3D else node.get_child(0)
	mesh.material_override = material(kind,color,offset)
	mesh.set_meta("surface",kind)
	return mesh

# Technical (raised) floor of 01 and the rack strip in 02.
static func server_floor(parameters: Dictionary) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.resource_name = "surface_server_floor"
	result.shader = SERVER_FLOOR
	for key in parameters: result.set_shader_parameter(key,parameters[key])
	floor_textures(result,textures_on)
	result.set_meta("surface","server_floor")
	floors.append(result)
	return result

# Terrazzo speckle of the tiles (PBR) or the former grey speckle; the PC adds the
# tile normal and ORM maps (surface = 1), the PICO only the speckle with baked relief.
static func floor_textures(item: ShaderMaterial, on: bool):
	var active := on and enabled()
	var pbr := active and pbr_enabled()
	var pc := pbr and quality()=="pc"
	var speckle: Texture2D = null
	if pbr: speckle = pbr_texture("floor_speckle" if pc else "floor_speckle_mobile")
	elif active: speckle = texture(SPECKLE)
	item.set_shader_parameter("speckle",speckle)
	item.set_shader_parameter("detail",1.0 if active else 0.0)
	item.set_shader_parameter("tile_normal",pbr_texture("floor_normal") if pc else null)
	item.set_shader_parameter("tile_orm",pbr_texture("floor_orm") if pc else null)
	item.set_shader_parameter("surface",1.0 if pc else 0.0)

# Evening city panorama (panorama.gdshader, panorama.png; with PBR textures the
# photo_city photograph): unshaded, mapped by world position. Shader parameters (room_rect, height, y_offset) map the image
# into the framed pictures in the hub corridor and in the hotel of 04 (until
# 2.3.8 it was also the sky of the London pavilion).
static func panorama(parameters := {}) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.resource_name = "surface_panorama"
	result.shader = PANORAMA
	for key in parameters: result.set_shader_parameter(key,parameters[key])
	result.set_shader_parameter("panorama",texture("panorama"))
	result.set_shader_parameter("detail",1.0 if textures_on and enabled() else 0.0)
	photo_textures(result,textures_on)
	result.set_meta("surface","panorama")
	skies.append(result)
	return result

# Photograph of the CC0 night HDRI (photo_city) in place of the drawn skyline; the
# callers give photo_period, photo_height, photo_offset and photo_shift of their frames.
static func photo_textures(item: ShaderMaterial, on: bool):
	var active := on and enabled() and pbr_enabled()
	item.set_shader_parameter("photo",pbr_texture("photo_city_mobile" if quality()=="mobile" else "photo_city") if active else null)
	item.set_shader_parameter("photo_on",1.0 if active else 0.0)

# A/B on the headset (PicoBench "rooms_plain"): the same materials without
# their images and without the floor detail. Switched on the materials, because
# Geometry.batch_static replaces repeated nodes with MultiMeshInstance3D.
static func set_textures_enabled(on: bool):
	textures_on = on
	for item in cache.values():
		assign_textures(item,on)
		if item.detail_enabled: item.detail_albedo = texture(EXTRAS[item.get_meta("surface")].detail) if on else null
	for item in floors: floor_textures(item,on)
	for item in skies:
		item.set_shader_parameter("panorama",texture("panorama") if on else null)
		item.set_shader_parameter("detail",1.0 if on and enabled() else 0.0)
		photo_textures(item,on)

static func surface_materials() -> Array:
	return cache.values()+floors+skies

# Called from Datacenter3D._exit_tree next to Geo.materials.clear(): the static
# cache must not outlive the world (resource leak warnings when tests quit).
static func release():
	cache.clear()
	textures.clear()
	floors.clear()
	skies.clear()
	textures_on = true
	legacy_override = false
