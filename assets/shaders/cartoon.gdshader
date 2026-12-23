shader_type spatial;
// The television in the living room: an endless cartoon of a little red car driving over hills
// by day and by night. Drawn from simple shapes, no picture file.
render_mode unshaded, shadows_disabled;

float disc(vec2 p, vec2 at, float r) {
	return smoothstep(r + 0.006, r - 0.006, distance(p, at));
}

float slab(vec2 p, vec2 at, vec2 half_size, float r) {
	vec2 q = abs(p - at) - half_size + r;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
	return smoothstep(0.006, -0.006, d);
}

float hill(float x, float k) {
	return 0.1 * sin(x * 2.1 + k * 1.7) + 0.05 * sin(x * 4.7 + k * 3.1);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.77, 0.5 - UV.y);
	float t = TIME;
	float night = smoothstep(-0.25, 0.25, sin(t * 0.13));
	vec3 c = mix(mix(vec3(0.72, 0.92, 1.0), vec3(0.2, 0.6, 0.98), UV.y * -1.0 + 1.0), mix(vec3(0.42, 0.3, 0.62), vec3(0.06, 0.08, 0.3), 1.0 - UV.y), night);
	vec2 sun = vec2(0.55, 0.27);
	float rays = 0.5 + 0.5 * sin(atan(p.y - sun.y, p.x - sun.x) * 12.0 + t);
	c = mix(c, vec3(1.0, 0.86, 0.3), disc(p, sun, 0.12 + 0.03 * rays) * 0.6);
	c = mix(c, mix(vec3(1.0, 0.8, 0.1), vec3(0.98, 0.96, 0.82), night), disc(p, sun, 0.1));
	for (int k = 0; k < 4; k++) {
		float f = float(k);
		vec2 at = vec2(mod(f * 0.57 - t * (0.02 + 0.008 * f), 2.4) - 1.2, 0.3 - 0.07 * mod(f, 3.0));
		float puff = max(disc(p, at, 0.06), max(disc(p, at + vec2(0.07, -0.01), 0.045), disc(p, at - vec2(0.07, 0.012), 0.042)));
		c = mix(c, vec3(1.0), puff * mix(0.95, 0.35, night));
	}
	vec3 dim = mix(vec3(1.0), vec3(0.42, 0.48, 0.8), night);
	float back = -0.02 + hill(p.x + t * 0.12, 1.0);
	c = mix(c, vec3(0.45, 0.78, 0.45) * dim, smoothstep(back + 0.005, back - 0.005, p.y));
	float mid = -0.13 + hill(p.x + t * 0.3, 2.0) * 0.8;
	c = mix(c, vec3(0.28, 0.68, 0.32) * dim, smoothstep(mid + 0.005, mid - 0.005, p.y));
	// Trees gliding by.
	float x = p.x + t * 0.3;
	float cell = floor(x / 0.42);
	float in_cell = (fract(x / 0.42) - 0.5) * 0.42;
	float foot = -0.13 + hill((cell + 0.5) * 0.42, 2.0) * 0.8;
	c = mix(c, vec3(0.45, 0.28, 0.14) * dim, slab(vec2(in_cell, p.y), vec2(0.0, foot + 0.02), vec2(0.009, 0.05), 0.0));
	c = mix(c, mix(vec3(0.95, 0.5, 0.15), vec3(0.12, 0.5, 0.25), step(0.5, fract(cell * 0.5 + 0.1))) * dim, disc(vec2(in_cell, p.y), vec2(0.0, foot + 0.11), 0.06));
	// The road and the car, hopping over bumps.
	float road = -0.3;
	c = mix(c, vec3(0.3, 0.32, 0.4) * dim, smoothstep(road + 0.004, road - 0.004, p.y));
	c = mix(c, vec3(1.0, 0.9, 0.5) * dim, slab(vec2(mod(p.x + t * 0.62, 0.3) - 0.15, p.y), vec2(0.0, -0.4), vec2(0.07, 0.01), 0.004));
	float hop = max(0.0, sin(t * 2.2)) * 0.06 * step(0.0, sin(t * 0.55)) + 0.004 * sin(t * 17.0);
	vec2 car = vec2(-0.18 + 0.1 * sin(t * 0.4), road + 0.06 + hop);
	c = mix(c, vec3(0.92, 0.16, 0.12), slab(p, car + vec2(0.0, 0.02), vec2(0.17, 0.05), 0.035));
	c = mix(c, vec3(0.92, 0.16, 0.12), slab(p, car + vec2(-0.02, 0.085), vec2(0.09, 0.055), 0.04));
	c = mix(c, vec3(0.75, 0.93, 1.0), slab(p, car + vec2(0.012, 0.09), vec2(0.045, 0.03), 0.02));
	c = mix(c, vec3(1.0, 0.8, 0.2), disc(p, car + vec2(-0.045, 0.09), 0.03));
	c = mix(c, vec3(1.0, 0.95, 0.6), disc(p, car + vec2(0.16, 0.03), 0.018));
	for (int k = 0; k < 2; k++) {
		vec2 w = car + vec2(k == 0 ? -0.09 : 0.09, -0.035);
		c = mix(c, vec3(0.1, 0.1, 0.13), disc(p, w, 0.042));
		c = mix(c, vec3(0.9), disc(p, w, 0.02));
	}
	ALBEDO = c * 1.25;
}
