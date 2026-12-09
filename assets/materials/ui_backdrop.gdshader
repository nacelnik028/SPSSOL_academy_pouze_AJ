shader_type canvas_item;

// Animated "operations centre" backdrop for menus and work panels.
// Deep ink gradient, two slowly drifting light pools, a faint data grid with
// travelling packets and twinkling nodes, a soft scan band and a vignette.
// Everything stays low-contrast so text above it keeps full legibility.
uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform float cell = 64.0;
uniform vec4 accent : source_color = vec4(0.302, 0.878, 0.796, 1.0);
uniform vec4 warm : source_color = vec4(0.937, 0.769, 0.490, 1.0);
uniform vec4 base_top : source_color = vec4(0.047, 0.075, 0.098, 1.0);
uniform vec4 base_bottom : source_color = vec4(0.024, 0.039, 0.055, 1.0);

float hash1(float n) {
	return fract(sin(n * 127.1 + 11.7) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float packet(float along, float row, float span, float t) {
	// One packet per selected lane; the head is bright, the tail fades.
	float pick = step(0.62, hash1(row * 3.17));
	float speed = 70.0 + hash1(row + 9.0) * 120.0;
	float head = mod(t * speed + hash1(row + 4.0) * span * 3.0, span * 1.8) - span * 0.4;
	float behind = head - along;
	float tail = exp(-max(behind, 0.0) / 90.0) * step(0.0, behind);
	float spark = exp(-abs(behind) / 3.5);
	return pick * (tail * 0.55 + spark);
}

void fragment() {
	vec2 p = UV * rect_size;
	float t = TIME;
	vec3 col = mix(base_top.rgb, base_bottom.rgb, smoothstep(0.0, 1.0, UV.y));

	// Drifting light pools.
	vec2 g1 = vec2(0.14 + 0.05 * sin(t * 0.043), 0.02 + 0.04 * cos(t * 0.061)) * rect_size;
	vec2 g2 = vec2(0.90 + 0.04 * cos(t * 0.037), 0.98 + 0.03 * sin(t * 0.052)) * rect_size;
	float d1 = length(p - g1) / rect_size.x;
	float d2 = length(p - g2) / rect_size.x;
	col += accent.rgb * 0.11 * exp(-d1 * d1 * 7.0) * intensity;
	col += warm.rgb * 0.055 * exp(-d2 * d2 * 9.0) * intensity;

	// Data grid; the lines are fainter towards the lower half.
	vec2 gp = p + vec2(t * 3.0, t * 5.0);
	vec2 local = mod(gp, cell);
	vec2 lane = floor(gp / cell);
	float gx = 1.0 - smoothstep(0.0, 1.3, min(local.x, cell - local.x));
	float gy = 1.0 - smoothstep(0.0, 1.3, min(local.y, cell - local.y));
	float grid_fade = mix(1.0, 0.45, UV.y);
	col += accent.rgb * max(gx, gy) * 0.035 * grid_fade * intensity;

	// Travelling packets along horizontal and vertical lanes.
	float horizontal = packet(gp.x, lane.y + (local.y > cell * 0.5 ? 1.0 : 0.0), rect_size.x, t) * gy;
	float vertical = packet(gp.y, 100.0 + lane.x + (local.x > cell * 0.5 ? 1.0 : 0.0), rect_size.y, t * 0.8) * gx;
	col += accent.rgb * (horizontal + vertical) * 0.16 * intensity;

	// Twinkling nodes at a few grid intersections.
	vec2 node = floor((gp + cell * 0.5) / cell);
	vec2 offset = gp - node * cell;
	float chosen = step(0.86, hash2(node));
	float twinkle = 0.5 + 0.5 * sin(t * (0.8 + hash2(node + 3.1) * 1.6) + hash2(node) * 6.28);
	col += accent.rgb * chosen * exp(-dot(offset, offset) / 10.0) * (0.25 + 0.55 * twinkle) * intensity;

	// Slow scan band.
	float band = UV.y - fract(t * 0.035);
	col += accent.rgb * 0.018 * exp(-band * band * 900.0) * intensity;

	// Vignette and dithering against gradient banding.
	vec2 v = UV - 0.5;
	col *= 1.0 - 0.42 * dot(v, v) * 1.6;
	col += (hash2(p + fract(t) * 37.0) - 0.5) / 255.0;
	COLOR = vec4(col, 1.0);
}
