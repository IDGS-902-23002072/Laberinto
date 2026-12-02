shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

// Fantasma procedural: ondulación en los vértices, borde luminoso y pulso
// de transparencia. El color lo ajusta cada fantasma desde GDScript.

uniform vec4 ghost_color : source_color = vec4(0.62, 0.86, 1.0, 0.72);
uniform float wave_speed = 2.4;
uniform float wobble = 0.055;
uniform float alpha_base = 0.5;
uniform float pulse_speed = 3.0;

void vertex() {
	float wave = sin(TIME * wave_speed + VERTEX.y * 5.0 + VERTEX.x * 2.0);
	VERTEX.x += wave * wobble;
	VERTEX.z += cos(TIME * wave_speed * 0.8 + VERTEX.y * 4.0) * wobble * 0.7;
	VERTEX.y += sin(TIME * wave_speed * 1.3 + VERTEX.x * 3.0) * wobble * 0.35;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.7);
	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	ALBEDO = ghost_color.rgb;
	EMISSION = ghost_color.rgb * (0.65 + rim * 1.75) * pulse;
	ALPHA = clamp(alpha_base + rim * 0.5, 0.0, 1.0) * pulse;
}
