shader_type spatial;
// Bath foam: white, packed with small bubbles that shimmer in all colours, slowly working.
uniform float cell = 0.42;       // metres, one bubble
uniform float glow = 0.16;

varying vec3 place;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.05 * sin(TIME * 2.4 + place.x * 2.0 + place.y * 3.0);
}

void fragment() {
	// The bubble this point belongs to: the nearest of the eight around it.
	vec3 p = place / cell + vec3(0.0, TIME * 0.05, 0.0) - 0.5;
	vec3 base = floor(p);
	vec3 f = p - base;
	float near = 9.0;
	float second = 9.0;
	vec3 to = vec3(0.0);
	vec3 id = vec3(0.0);
	for (int k = 0; k < 8; k++) {
		vec3 c = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 h = hash3(base + c);
		vec3 d = c + (h - 0.5) * 0.7 - f;
		float l = dot(d, d);
		if (l < near) {
			second = near;
			near = l;
			to = d;
			id = h;
		} else if (l < second) {
			second = l;
		}
	}
	float wall = smoothstep(0.0, 0.22, sqrt(second) - sqrt(near));
	float far = clamp(-VERTEX.z / 70.0, 0.0, 1.0);
	vec3 bump = (VIEW_MATRIX * vec4(-to, 0.0)).xyz;
	NORMAL = normalize(NORMAL + bump * mix(0.85, 0.15, far));
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 film = 0.5 + 0.5 * cos(6.2832 * (id.x + rim * 0.9 + vec3(0.0, 0.33, 0.67)));
	vec3 white = mix(vec3(0.80, 0.90, 1.0), vec3(1.0), wall);
	ALBEDO = mix(white, film, 0.05 + 0.13 * rim);
	EMISSION = vec3(0.82, 0.9, 1.0) * glow;
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
}
