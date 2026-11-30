shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.36, 0.32, 0.27);
uniform vec3 dark_color : source_color = vec3(0.18, 0.16, 0.14);
uniform vec3 moss_color : source_color = vec3(0.16, 0.26, 0.15);
uniform float brick_scale = 0.55;

varying vec3 world_pos;
varying vec3 world_normal;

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
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float use_x = step(abs(world_normal.z), abs(world_normal.x));
	float u = mix(world_pos.z, world_pos.x, use_x);
	vec2 uv = vec2(u, world_pos.y) * brick_scale;

	vec2 bricks = uv * vec2(1.0, 2.2);
	float row = floor(bricks.y);
	bricks.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(bricks);
	float mortar = smoothstep(0.0, 0.045, f.x) * smoothstep(0.0, 0.045, 1.0 - f.x);
	mortar *= smoothstep(0.0, 0.06, f.y) * smoothstep(0.0, 0.06, 1.0 - f.y);

	float grain = noise(uv * 4.0) * 0.55 + noise(uv * 13.0) * 0.25;
	vec3 color = mix(dark_color, base_color, 0.35 + 0.65 * mortar);
	color *= 0.72 + 0.55 * grain;

	float moss = smoothstep(1.4, 0.05, world_pos.y) * 0.45;
	moss += smoothstep(0.65, 0.95, noise(uv * 1.3)) * 0.25;
	color = mix(color, moss_color, clamp(moss, 0.0, 1.0) * (0.35 + 0.65 * grain));

	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
