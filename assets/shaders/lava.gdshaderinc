// Lava, shared by the crater lake (lava.gdshader), the volcano's ground (jungle.gdshader) and the
// glowing cracks in the road over it (road.gdshader).

// Cracks between plates of rock: x = distance to the nearest crack (0 on it), y = a number per plate.
vec2 plates(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float pick = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(vec2(float(x), float(y)) + 0.15 + h * 0.7 - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				pick = fract(h.x * 17.0 + h.y * 31.0);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, pick);
}

// Colour of glowing rock from cool red (0) to white-hot (1).
vec3 heat(float t) {
	t = clamp(t, 0.0, 1.0);
	return mix(mix(vec3(0.3, 0.006, 0.0), vec3(1.0, 0.09, 0.0), smoothstep(0.0, 0.5, t)), vec3(1.0, 0.42, 0.03), smoothstep(0.5, 1.0, t));
}

// Slowly flowing lava with dark crust swimming on it. rgb = glow, a = how much crust. Needs noise_tex.
vec4 lava_flow(vec2 p, vec2 drift, float time) {
	vec2 q = p - drift * time;
	vec2 warp = texture(noise_tex, q * 0.02 + time * 0.003).rg - 0.5;
	vec2 cell = plates(q * 0.19 + warp * 1.0);
	float slow = texture(noise_tex, q * 0.021 - time * 0.004).b;
	float cover = smoothstep(0.3, 0.55, slow + cell.y * 0.3);
	float crust = smoothstep(0.05, 0.17, cell.x + (texture(noise_tex, q * 0.16).g - 0.5) * 0.12) * cover;
	// Dull red beside the plates, brighter in the open streams between them.
	float hot = 0.3 + 0.5 * texture(noise_tex, q * 0.04 + warp * 0.3).r + 0.12 * (1.0 - cover) - 0.18 * smoothstep(0.0, 0.2, cell.x) * cover;
	return vec4(heat(hot + 0.05 * sin(time * 0.9 + cell.y * 6.28)), crust);
}
