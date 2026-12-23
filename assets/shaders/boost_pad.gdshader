shader_type spatial;
// Turbo arrows on the road (BoostPad): glowing chevrons that run forward over a blue plate with a
// light frame. UV = metres from the plate's middle (x across, y forward).
uniform vec2 half_size = vec2(1.2, 1.7);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = UV;
	float aa = max(fwidth(p.x), fwidth(p.y)) * 1.2;
	// Rounded plate.
	vec2 q = abs(p) - half_size + 0.22;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.22;
	if (edge > 0.0) {
		discard;
	}
	float frame = 1.0 - smoothstep(0.07 - aa, 0.07 + aa, -edge);
	// Three chevrons running forward.
	float run = p.y - (half_size.x - abs(p.x)) * 0.55 - TIME * 2.2;
	float band = abs(fract(run / 1.05) - 0.5) * 1.05;
	float arrow = (1.0 - smoothstep(0.19 - aa, 0.19 + aa, band)) * (1.0 - smoothstep(half_size.x - 0.3, half_size.x - 0.24, abs(p.x)));
	float halo = exp(-max(band - 0.19, 0.0) * 7.0) * 0.35;
	float forward = clamp(p.y / half_size.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 gold = mix(vec3(1.0, 0.62, 0.03), vec3(1.0, 0.24, 0.01), forward);
	vec3 plate = mix(vec3(0.0, 0.07, 0.42), vec3(0.0, 0.16, 0.72), forward) * (0.8 + 0.3 * texture(noise_tex, p * 0.4).r);
	vec3 c = mix(plate, gold, arrow);
	c = mix(c, vec3(0.75, 0.92, 1.0), frame);
	float pulse = 0.85 + 0.15 * sin(TIME * 6.0);
	ALBEDO = c * 0.8;
	EMISSION = (gold * vec3(0.55, 0.42, 0.2) * arrow + gold * halo * 0.25 + vec3(0.1, 0.4, 1.0) * frame * 0.35) * pulse;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
