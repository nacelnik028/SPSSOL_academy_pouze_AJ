shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, depth_draw_opaque;

// Evening city panorama: until 2.3.8 the sky of the London pavilion (04); today the
// framed pictures in the hub corridor and in the hotel of 04 (room_rect, height, y_offset).
// Walls: a dusk gradient computed from the world height (no banding from
// texture compression) with the city silhouettes, lit windows and clouds of
// panorama.png on top (premultiplied alpha). The image runs around the four
// walls by world position, one period per two walls, so every corner is
// seamless; the wall is picked by the face normal. Ceiling: the zenith colour
// of the walls' top edge, a little deeper towards the middle (no visible edge).
// Unshaded and without fog: the PICO profile leaves it alone, one texture fetch.
// photo_on = 1 (RoomSurfaces.panorama, PBR textures): the walls show photo_city instead,
// a 360 degree band of a CC0 night HDRI (tools/build_pbr_textures.py) that is
// photo_period metres wide and photo_height high (the same angular scale both ways),
// shifted by photo_shift so every frame shows its own part of the skyline.
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
// Inner faces of the pavilion walls: x0, z0, x1, z1.
uniform vec4 room_rect = vec4(-0.875, 7.125, 20.875, 28.875);
uniform float height = 10.925;
// Height of the image's lower edge (0 in 04; the framed pictures in the hub
// corridor map the whole skyline into 1.2 m with height and y_offset).
uniform float y_offset = 0.0;
// 1 = silhouettes and clouds, 0 = gradient only (rooms_plain A/B on the headset).
uniform float detail = 1.0;
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float photo_on = 0.0;
uniform float photo_period = 12.0;
uniform float photo_height = 1.5;
uniform float photo_offset = 0.85;
uniform float photo_shift = 0.0;
uniform vec3 horizon_color : source_color = vec3(0.93, 0.62, 0.38);
uniform vec3 glow_color : source_color = vec3(0.76, 0.49, 0.47);
uniform vec3 high_color : source_color = vec3(0.33, 0.35, 0.53);
uniform vec3 zenith_color : source_color = vec3(0.08, 0.105, 0.23);
uniform vec3 deep_zenith : source_color = vec3(0.055, 0.075, 0.18);
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 sky(float y) {
	float t = clamp((y - y_offset) / height, 0.0, 1.0);
	vec3 c = mix(horizon_color, glow_color, smoothstep(0.1, 0.32, t));
	c = mix(c, high_color, smoothstep(0.28, 0.62, t));
	// Dark enough above 8 m that the light titles up there keep their contrast.
	return mix(c, zenith_color, smoothstep(0.52, 0.9, t));
}

void fragment() {
	vec3 n = normalize(world_normal);
	if (n.y < -0.5) {
		vec2 p = world_position.xz;
		float edge = min(min(p.x - room_rect.x, room_rect.z - p.x), min(p.y - room_rect.y, room_rect.w - p.y));
		ALBEDO = mix(zenith_color, deep_zenith, smoothstep(0.0, 9.0, edge));
	} else {
		float side = room_rect.z - room_rect.x;
		float depth = room_rect.w - room_rect.y;
		// Distance along the walls, clockwise from the north-west corner seen
		// from above, so the picture never appears mirrored.
		float s;
		if (n.z > 0.5) s = world_position.x - room_rect.x;
		else if (n.x < -0.5) s = side + world_position.z - room_rect.y;
		else if (n.z < -0.5) s = side + depth + room_rect.z - world_position.x;
		else s = 2.0 * side + depth + room_rect.w - world_position.z;
		vec3 c = sky(world_position.y);
		if (photo_on > 0.0) {
			c = texture(photo, vec2(s / photo_period + photo_shift, 1.0 - (world_position.y - photo_offset) / photo_height)).rgb;
		} else if (detail > 0.0) {
			vec4 front = texture(panorama, vec2(s / (side + depth), 1.0 - (world_position.y - y_offset) / height));
			c = c * (1.0 - front.a) + front.rgb;
		}
		ALBEDO = c;
	}
}
