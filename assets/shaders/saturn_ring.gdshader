shader_type spatial;
// Saturn's ring (SpaceLife): UV.x = 0 at the inner edge, 1 at the outer one. Bands of toy colours
// with gaps, a little see-through.
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	float u = UV.x;
	float fine = textureLod(noise_tex, vec2(u * 3.1, 0.37), 0.0).r;
	float wide = textureLod(noise_tex, vec2(u * 0.6 + 0.2, 0.81), 0.0).g;
	vec3 c = mix(vec3(1.0, 0.62, 0.24), vec3(1.0, 0.86, 0.55), smoothstep(0.25, 0.75, wide + (fine - 0.5) * 0.7));
	c = mix(c, vec3(0.85, 0.42, 0.62), smoothstep(0.62, 0.72, u) * (1.0 - smoothstep(0.8, 0.9, u)) * 0.6);
	float gap = (1.0 - smoothstep(0.0, 0.018, abs(u - 0.58) - 0.012)) + (1.0 - smoothstep(0.0, 0.01, abs(u - 0.28) - 0.004));
	float grains = texture(noise_tex, UV * vec2(9.0, 160.0)).b;
	ALBEDO = c * (0.75 + 0.5 * grains) * (0.8 + 0.4 * fine);
	ALPHA = clamp((0.62 + 0.5 * fine) * smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(0.96, 1.0, u)) * (1.0 - clamp(gap, 0.0, 1.0) * 0.95), 0.0, 1.0);
	EMISSION = ALBEDO * 0.18;
	ROUGHNESS = 0.7;
}
