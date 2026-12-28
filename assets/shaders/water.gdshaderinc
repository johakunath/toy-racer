// Noise and dancing light for the water shaders (toon_water, sea).

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453) * 2.0 - 1.0;
}

// Gradient noise with its slope: x = value, yz = derivative.
vec3 noise_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	vec2 ga = hash2(i);
	vec2 gb = hash2(i + vec2(1.0, 0.0));
	vec2 gc = hash2(i + vec2(0.0, 1.0));
	vec2 gd = hash2(i + vec2(1.0, 1.0));
	float va = dot(ga, f);
	float vb = dot(gb, f - vec2(1.0, 0.0));
	float vc = dot(gc, f - vec2(0.0, 1.0));
	float vd = dot(gd, f - vec2(1.0, 1.0));
	return vec3(va + u.x * (vb - va) + u.y * (vc - va) + u.x * u.y * (va - vb - vc + vd),
		ga + u.x * (gb - ga) + u.y * (gc - ga) + u.x * u.y * (ga - gb - gc + gd)
		+ du * (u.yx * (va - vb - vc + vd) + vec2(vb, vc) - va));
}

// Bright wavy net, like sunlight on the bottom of a pool.
float caustics(vec2 p, float t) {
	float a = noise_d(p + vec2(t * 0.35, t * 0.2)).x;
	float b = noise_d(p * 1.3 - vec2(t * 0.25, -t * 0.3) + 7.0).x;
	return pow(1.0 - min(abs(a + b) * 2.2, 1.0), 5.0);
}
