shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.3, 0.27, 0.23);
uniform vec3 joint_color : source_color = vec3(0.12, 0.11, 0.1);
uniform float tile_scale = 0.5;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * tile_scale;
	vec2 cell = floor(uv);
	vec2 f = fract(uv);

	float joint = smoothstep(0.0, 0.035, f.x) * smoothstep(0.0, 0.035, 1.0 - f.x);
	joint *= smoothstep(0.0, 0.035, f.y) * smoothstep(0.0, 0.035, 1.0 - f.y);

	float grain = noise(world_pos.xz * 1.8) * 0.5 + noise(world_pos.xz * 7.0) * 0.25;
	float tint = hash(cell) * 0.1;

	vec3 color = mix(joint_color, base_color * (0.92 + tint), 0.25 + 0.75 * joint);
	color *= 0.8 + 0.35 * grain;
	color = mix(color, vec3(0.2, 0.24, 0.19), smoothstep(0.7, 1.0, noise(world_pos.xz * 0.7)) * 0.25);

	ALBEDO = color;
	ROUGHNESS = 0.82;
	SPECULAR = 0.22;
}
