shader_type spatial;
// The big glass jar of the Sandkasten: clear in the middle, bright at the rim, with two long
// highlights that make it read as glass from every side.
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float streak = smoothstep(0.55, 0.62, n.x) * smoothstep(0.75, 0.68, n.x) + 0.6 * smoothstep(-0.52, -0.46, n.x) * smoothstep(-0.36, -0.42, n.x);
	ALBEDO = mix(vec3(0.75, 0.93, 1.0), vec3(1.0), streak);
	EMISSION = vec3(0.7, 0.9, 1.0) * edge * 0.15 + vec3(1.0) * streak * 0.2;
	ALPHA = clamp((FRONT_FACING ? 0.04 : 0.02) + edge * 0.4 + (FRONT_FACING ? streak * 0.4 : 0.0), 0.0, 0.8);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	NORMAL = n;
}
