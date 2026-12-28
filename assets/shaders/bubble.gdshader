shader_type spatial;
// The shield round a kart: a soap bubble, clear in the middle, bright and rainbow-coloured at the rim.
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void vertex() {
	VERTEX += NORMAL * 0.025 * sin(TIME * 3.0 + VERTEX.y * 5.0 + VERTEX.x * 3.0);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float n = texture(noise_tex, UV * vec2(0.6, 0.3) + vec2(TIME * 0.03, -TIME * 0.05)).r;
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (n * 1.6 + rim * 0.8 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(0.35, 0.7, 1.0), film, 0.45);
	EMISSION = (vec3(0.25, 0.6, 1.2) * rim + film * 0.12) * 1.1;
	ALPHA = clamp(0.07 + rim * 0.75, 0.0, 0.85);
	ROUGHNESS = 0.03;
	SPECULAR = 0.8;
}
