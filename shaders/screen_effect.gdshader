shader_type canvas_item;
render_mode unshaded;

// Efecto de pantalla compartido por todas las cámaras: viñeta, destellos,
// escarcha, marea de sangre y pulso de poder. No muestrea el búfer de pantalla,
// así que funciona igual en Forward+ y en renderizadores de compatibilidad.

uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform float power_glow : hint_range(0.0, 1.0) = 0.0;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
uniform float blood : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float distortion : hint_range(0.0, 1.0) = 0.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	float d = distance(uv, vec2(0.5));
	float vig = smoothstep(0.34, 0.82, d) * vignette;

	vec3 col = vec3(0.0);
	float alpha = vig * 0.78;

	float grain = hash(floor(uv * vec2(120.0, 72.0)));
	float frost_mask = frost * smoothstep(0.28, 0.82, d) * (0.35 + 0.4 * grain);
	col = mix(col, vec3(0.55, 0.82, 1.0), frost_mask);
	alpha = max(alpha, frost_mask * 0.34);

	float blood_mask = blood * (0.12 + 0.55 * smoothstep(0.2, 0.78, d));
	blood_mask *= 0.8 + 0.2 * sin(TIME * 2.2 + pulse);
	col = mix(col, vec3(0.62, 0.025, 0.03), blood_mask);
	alpha = max(alpha, blood_mask * 0.24);

	float power_mask = power_glow * (0.08 + 0.45 * smoothstep(0.18, 0.8, d));
	power_mask *= 0.82 + 0.18 * sin(TIME * 6.0);
	col = mix(col, vec3(0.25, 0.93, 1.0), power_mask);
	alpha = max(alpha, power_mask * 0.2);

	col = mix(col, vec3(1.0), flash);
	alpha = max(alpha, flash);

	alpha = clamp(alpha + grain * distortion * 0.05, 0.0, 0.92);
	COLOR = vec4(col, alpha);
}
