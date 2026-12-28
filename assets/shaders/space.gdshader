shader_type sky;
// The sky of the Sternenbahn: deep blue and violet, a milky way, soft clouds of pink and teal gas, stars.
// Nothing moves here (the sky also lights the scene and is drawn once); SpaceLife lets some stars twinkle.

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float value(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float clouds(vec3 p, int octaves) {
	float sum = 0.0;
	float weight = 0.5;
	for (int k = 0; k < octaves; k++) {
		sum += weight * value(p);
		p = p.yzx * 2.03 + 17.0;
		weight *= 0.5;
	}
	return sum;
}

// Round stars, one in some of the cells of a grid through which we look.
vec3 stars(vec3 d, float cells, float share, float size) {
	vec3 p = d * cells;
	vec3 first = floor(p - 0.5);
	vec3 total = vec3(0.0);
	for (int k = 0; k < 8; k++) {
		vec3 cell = first + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 h = hash33(cell + 50.0);
		vec3 at = cell + 0.3 + 0.4 * hash33(cell + 90.0);
		// Only cells the sphere runs through, or the same star would show twice.
		if (h.x > share || abs(length(at) - cells) > 0.5) {
			continue;
		}
		float r = length(d - normalize(at)) * cells;
		float s = size * (0.4 + h.y);
		vec3 tone = mix(vec3(1.0, 0.8, 0.55), vec3(0.6, 0.78, 1.0), h.z);
		total += mix(tone, vec3(1.0), 0.4) * ((1.0 - smoothstep(s * 0.4, s, r)) * (0.4 + h.y) + 0.12 * exp(-r * r / (s * s * 7.0)));
	}
	return total;
}

void sky() {
	vec3 d = EYEDIR;
	int fine = AT_CUBEMAP_PASS ? 2 : 5;
	vec3 c = mix(vec3(0.03, 0.01, 0.09), vec3(0.006, 0.012, 0.055), smoothstep(-0.5, 0.6, d.y));
	// Two layers of drifting gas, the second pushed about by the first.
	float n1 = clouds(d * 2.1 + 3.0, fine);
	float n2 = clouds(d * 2.6 + vec3(n1 * 1.6, 9.0, n1), fine);
	float n3 = clouds(d * 5.5 + n2 * 1.5 + 40.0, fine);
	// The band of the milky way, tilted across the sky, with dark dust along its middle.
	float off = dot(d, normalize(vec3(0.42, 0.78, -0.46))) + (n1 - 0.48) * 0.35;
	float band = exp(-pow(off / 0.2, 2.0));
	float dust = smoothstep(0.42, 0.62, n3) * exp(-pow((off + 0.03) / 0.1, 2.0));
	c += vec3(0.1, 0.085, 0.24) * band * (0.35 + n3 * 1.1) * (1.0 - dust * 0.8);
	c += vec3(0.3, 0.2, 0.32) * pow(band, 3.0) * smoothstep(0.35, 0.7, n3) * (1.0 - dust);
	float pink = smoothstep(0.5, 0.78, n2);
	float teal = smoothstep(0.5, 0.76, clouds(d * 1.9 + 71.0 + n1 * 1.2, fine));
	c += vec3(0.34, 0.03, 0.26) * pink * (0.3 + n3) + vec3(0.0, 0.13, 0.26) * teal * (0.3 + n3);
	c += vec3(0.5, 0.16, 0.3) * pow(pink, 3.0) * n3 * 0.6;
	if (!AT_CUBEMAP_PASS) {
		c += stars(d, 60.0, 0.16 + 0.3 * band, 0.07) * 0.8;
		c += stars(d, 21.0, 0.16, 0.05) * 1.5;
	}
	COLOR = c;
}
