extends MeshInstance3D

# Comfort tunnel vignette for joystick walking and smooth turning. A clip-space
# quad attached to the XR camera darkens only the periphery of both eyes; it is
# hidden (zero cost) whenever the player stands still or the option is off.
const PRESETS = {"off":[0.0,1.0],"mild":[0.6,0.62],"strong":[0.88,0.42]}
const SHADER_CODE = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 0.0;
uniform float inner = 0.6;
void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}
void fragment() {
	float edge = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = clamp(smoothstep(inner, 1.2, edge) * strength, 0.0, 1.0);
}
"""
var amount := 0.0
var preset := "mild"
var shader_material: ShaderMaterial

func _init():
	name = "ComfortVignette"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh = quad
	var shader := Shader.new()
	shader.code = SHADER_CODE
	shader_material = ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.render_priority = Material.RENDER_PRIORITY_MAX
	material_override = shader_material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	position = Vector3(0,0,-0.3)
	set_meta("pico_keep",true)
	hide()

# motion: 0 = still, 1 = full stick deflection (walking or smooth turning).
func update(motion: float, delta: float):
	if preset == "off" or not PRESETS.has(preset):
		reset()
		return
	var target: float = clampf(motion,0.0,1.0)*float(PRESETS.get(preset,PRESETS.mild)[0])
	amount = move_toward(amount,target,delta*(6.0 if target>amount else 3.0))
	visible = amount > 0.01
	shader_material.set_shader_parameter("strength",amount)
	shader_material.set_shader_parameter("inner",PRESETS.get(preset,PRESETS.mild)[1])

func reset():
	amount = 0.0
	hide()
