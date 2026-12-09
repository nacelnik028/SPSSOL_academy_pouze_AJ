shader_type spatial;
render_mode depth_draw_always, vertex_lighting;

uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 accent_light : source_color = vec4(0.0);
uniform float roughness_value = 0.65;
uniform sampler2D panel : filter_linear, repeat_disable;
uniform mat4 world_to_panel;
uniform vec2 panel_size;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The game UI is a late overlay. Draw the real controller surfaces in
	// that pass as well, still testing against the usual scene depth. Clip
	// against the occupied pixels of the monitor when a hand reaches past
	// it. Use the actual eye here so the edge resolves separately per eye.
	vec3 point = (world_to_panel * vec4(world_point, 1.0)).xyz;
	float alpha = 1.0;
	if (point.z < 0.0) {
		vec3 eye = (world_to_panel * INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0)).xyz;
		if (eye.z > 0.0) {
			vec2 on_panel = mix(point.xy, eye.xy, -point.z / (eye.z - point.z));
			vec2 uv = on_panel / vec2(panel_size.x, -panel_size.y) + vec2(0.5);
			if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)))) {
				alpha -= texture(panel, uv).a;
			}
		}
	}
	if (alpha < 0.01) {
		discard;
	}
	ALBEDO = base_color.rgb;
	ROUGHNESS = roughness_value;
	EMISSION = accent_light.rgb;
	ALPHA = alpha;
}
