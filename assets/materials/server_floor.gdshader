shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Technical floor of 01 / Serverovna and of the rack strip in 02: light HPL
// tiles 0.6 m on aluminium-edged pedestals, grid from the world origin.
// Started as a copy of the former raised_floor.gdshader (03 has linoleum now).
// All depth cues (joints, perforation, darker band at the walls) live in the
// albedo: the PICO profile lights per vertex and has no SSAO or shadows.
// No light() function; the PICO profile adds vertex_lighting to render_mode.
uniform vec3 base_color : source_color = vec3(0.541,0.580,0.604);
uniform float tile_size = 0.6;
uniform float metal = 0.04;
uniform float roughness = 0.58;
// 1 = speckle, tile tone, broad variation and perforation; 0 = plain tiles
// (A/B measurement on the headset, RoomSurfaces.set_textures_enabled).
uniform float detail = 1.0;
uniform sampler2D speckle : filter_linear_mipmap, repeat_enable;
uniform float speckle_strength = 0.09;
// PC only (RoomSurfaces.floor_textures, surface = 1): CC0 terrazzo tile normal map and
// ORM (occlusion R, roughness multiplier G around 0.5) in the same turned tile UVs.
uniform float surface = 0.0;
uniform sampler2D tile_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_strength = 1.0;
uniform float tile_tone = 0.03;
uniform float broad_tone = 0.04;
uniform float joint_width = 0.003;
uniform float edge_width = 0.015;
uniform float edge_gain = 1.1;
uniform vec3 joint_color : source_color = vec3(0.045,0.055,0.065);
// Inner faces of the room walls (x0, z0, x1, z1) for the darker band.
uniform vec4 room_rect = vec4(-8.875,-6.875,8.875,6.875);
uniform float wall_band = 0.3;
uniform float wall_darkening = 0.16;
// Perforated row in the cold aisle: rack centres (x), row centre (z).
uniform vec4 perforated_x = vec4(10000.0);
uniform float perforated_z = 10000.0;
uniform float perforated_half_width = 0.55;
varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0,1.0)),f.x),f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal = (MODEL_MATRIX*vec4(NORMAL,0.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz/tile_size;
	vec2 cell = floor(p);
	vec2 f = p-cell;
	// Metres per pixel along each axis; a joint fades to its mean colour only
	// when it is no longer resolved across its own direction (no moiré, but
	// lines running away from the viewer stay visible).
	vec2 aa2 = max(fwidth(p)*tile_size,vec2(0.0001));
	float aa = max(aa2.x,aa2.y);
	vec2 d2 = min(f,1.0-f)*tile_size;
	vec3 tile = base_color;
	float hole = 0.0;
	float rough_scale = 1.0;
	float tile_ao = 1.0;
	vec3 surface_normal = vec3(0.0,1.0,0.0);
	bool bumped = false;
	if (detail > 0.0) {
		// Speckle in tile UVs with a random quarter turn and offset per tile.
		float turn = floor(hash(cell+17.0)*4.0);
		vec2 uv = f;
		if (turn == 1.0) uv = vec2(1.0-f.y,f.x);
		else if (turn == 2.0) uv = 1.0-f;
		else if (turn == 3.0) uv = vec2(f.y,1.0-f.x);
		uv += vec2(hash(cell+3.0),hash(cell+5.0));
		float s = textureGrad(speckle,uv,dFdx(p),dFdy(p)).r-0.5;
		if (surface > 0.0 && world_normal.y > 0.9) {
			// Texture directions in the world for this tile's quarter turn: u and v.
			vec3 du = vec3(1.0,0.0,0.0);
			vec3 dv = vec3(0.0,0.0,1.0);
			if (turn == 1.0) { du = vec3(0.0,0.0,-1.0); dv = vec3(1.0,0.0,0.0); }
			else if (turn == 2.0) { du = vec3(-1.0,0.0,0.0); dv = vec3(0.0,0.0,-1.0); }
			else if (turn == 3.0) { du = vec3(0.0,0.0,1.0); dv = vec3(-1.0,0.0,0.0); }
			// Normal maps are imported as RG only (RGTC): rebuild z like BaseMaterial3D does.
			vec3 t = vec3(textureGrad(tile_normal,uv,dFdx(p),dFdy(p)).rg*2.0-1.0,0.0);
			t.z = sqrt(max(0.0,1.0-dot(t.xy,t.xy)));
			// OpenGL normal map: green points against v.
			surface_normal = normalize(du*t.x*normal_strength-dv*t.y*normal_strength+vec3(0.0,1.0,0.0)*t.z);
			vec3 orm = textureGrad(tile_orm,uv,dFdx(p),dFdy(p)).rgb;
			rough_scale = 0.7+0.6*orm.g;
			tile_ao = orm.r;
			bumped = true;
		}
		float broad = value_noise(world_position.xz/6.0)*0.6+value_noise(world_position.xz/3.7+11.0)*0.4;
		tile *= 1.0+detail*((hash(cell)-0.5)*2.0*tile_tone+s*2.0*speckle_strength+(broad-0.5)*2.0*broad_tone);
		// Round holes (~25 % of the perforated field), dark void underneath.
		vec2 centre = (cell+0.5)*tile_size;
		vec4 dx = abs(perforated_x-vec4(centre.x));
		if (abs(centre.y-perforated_z) < tile_size*0.5 && min(min(dx.x,dx.y),min(dx.z,dx.w)) < perforated_half_width) {
			float pitch = tile_size/12.0;
			vec2 q = f*12.0;
			vec2 index = floor(q);
			float inside = step(1.0,index.x)*step(index.x,10.0)*step(1.0,index.y)*step(index.y,10.0);
			float radius = pitch*0.282;
			float dist = length(fract(q)-0.5)*pitch;
			float sharp = 1.0-smoothstep(radius-aa,radius+aa,dist);
			float holes_near = 1.0-smoothstep(pitch*0.15,pitch*0.5,aa);
			hole = mix(0.25*0.69,sharp*inside,holes_near)*detail;
		}
	}
	tile = mix(tile,vec3(0.02,0.025,0.03),hole);
	// Light aluminium lip around a thin dark joint, per axis.
	vec2 joint2 = clamp((joint_width*0.5-d2)/aa2+0.5,0.0,1.0);
	vec2 edge2 = clamp((joint_width*0.5+edge_width-d2)/aa2+0.5,0.0,1.0)-joint2;
	vec2 near2 = 1.0-smoothstep(vec2(0.005),vec2(0.03),aa2);
	joint2 = mix(vec2(joint_width/tile_size),joint2,near2);
	edge2 = mix(vec2(2.0*edge_width/tile_size),edge2,near2);
	float joint_mix = max(joint2.x,joint2.y);
	float edge_mix = max(edge2.x,edge2.y)*(1.0-joint_mix);
	vec3 edge = base_color*edge_gain;
	vec3 colour = mix(mix(tile,edge,edge_mix),joint_color,joint_mix);
	// Darker band along the walls replaces ambient occlusion on the headset.
	float wall_distance = min(min(world_position.x-room_rect.x,room_rect.z-world_position.x),min(world_position.z-room_rect.y,room_rect.w-world_position.z));
	colour *= 1.0-wall_darkening*(1.0-smoothstep(0.0,wall_band,wall_distance));
	ALBEDO = colour;
	METALLIC = mix(metal,0.25,edge_mix)*(1.0-joint_mix);
	float tile_mix = (1.0-edge_mix)*(1.0-joint_mix)*(1.0-hole);
	ROUGHNESS = clamp(mix(mix(roughness,0.42,edge_mix),0.85,max(joint_mix,hole))*mix(1.0,rough_scale,tile_mix),0.04,1.0);
	SPECULAR = 0.5;
	AO = (1.0-0.5*joint_mix-0.4*hole)*mix(1.0,tile_ao,tile_mix);
	if (bumped) {
		vec3 n = normalize(mix(vec3(0.0,1.0,0.0),surface_normal,tile_mix));
		NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	}
}
