extends Node3D

# The world of SPŠSOL Academy – Angličtina: only the classroom
# 04 / Konverzace v angličtině (ConversationRoom), closed on all sides, and the
# player. The environment matches the one room 04 had in the full game.

const Geo = preload("res://scripts/world/Geometry.gd")
const Baked = preload("res://scripts/world/BakedLighting.gd")
var game
var player
var conversation_room
var batched_instances = 0

func _ready():
	build_environment()
	conversation_room = preload("res://scripts/english/conversation/ConversationRoom.gd").new()
	add_child(conversation_room)
	conversation_room.build(self)
	player = preload("res://scenes/world/Player.tscn").instantiate()
	add_child(player)
	player.position = conversation_room.entrance_position()
	player.rotation.y = conversation_room.FACING_WEST
	# Baked light (assets/lightmaps/, tools/bake_lightmaps.ps1) before batching:
	# lightmapped parts stay single nodes, small repeated parts are still batched.
	Baked.static_lights(self)
	preload("res://scripts/world/Trim.gd").dress(self)
	preload("res://scripts/world/Grime.gd").dress(self,"world")
	preload("res://scripts/world/ColorGrade.gd").probes(self)
	Baked.apply("world",self)
	batched_instances = Geo.batch_static(self)

func build_environment():
	var node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("142330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8ca6b9")
	environment.ambient_light_energy = 0.32
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.15
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.65
	environment.ssao_intensity = 1.65
	environment.glow_enabled = true
	environment.glow_intensity = 0.62
	environment.glow_bloom = 0.045
	environment.glow_hdr_threshold = 0.9
	# A very light depth haze adds distance and mood without hiding detail.
	environment.fog_enabled = true
	environment.fog_light_color = Color("16252e")
	environment.fog_density = 0.0045
	environment.fog_sky_affect = 0.0
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.ssr_enabled = true
		environment.ssr_max_steps = 40
		environment.ssil_enabled = true
		environment.ssil_intensity = 0.7
	# Static interior radiance plus SSR provides the base highlights. On the PC,
	# ColorGrade.gd adds one ReflectionProbe per room (UPDATE_ONCE); the reflection
	# atlas of Godot 4.7 then leaks 7 Texture RIDs once, at exit only (#122498).
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://assets/materials/interior_reflection.gdshader")
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	environment.sky = sky
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# PC grading (AgX and a colour table); the PICO keeps its own environment.
	preload("res://scripts/world/ColorGrade.gd").apply(environment)
	node.environment = environment
	add_child(node)

func sync_state():
	pass

func _exit_tree():
	preload("res://scripts/world/RoomSurfaces.gd").release()
	Baked.release()
	preload("res://scripts/world/Grime.gd").release()
	preload("res://scripts/world/ColorGrade.gd").release()
	Geo.materials.clear()
	Geo.meshes.clear()
	Geo.metal_normal = null
	Geo.detail_textures.clear()
