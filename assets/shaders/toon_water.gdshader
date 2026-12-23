shader_type spatial;
// Clear toy-garden water (Pond, puddles, the river of Spielzeugstadt): shallow turquoise over a
// sandy bed at the shore, deep blue in the middle, small wind ripples that mirror the sky, soft
// foam at the shore and light dancing on the bed. Opaque and without the depth texture, so it is
// cheap: the distance to the shore comes from the mesh (UV.x: 0 at the shore, 1 in the middle).
render_mode cull_back;

uniform vec3 shallow_color : source_color = vec3(0.16, 0.66, 0.74);
uniform vec3 deep_color : source_color = vec3(0.015, 0.2, 0.42);
uniform vec3 bed_color : source_color = vec3(0.78, 0.7, 0.5);
uniform vec3 foam_color : source_color = vec3(1.0);
uniform float foam_width = 0.1;
uniform float ripple_scale = 0.9;
// A river drifts its ripples downstream (metres per second along x and z); ponds keep 0.
uniform vec2 flow = vec2(0.0);

varying vec2 world_xz;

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

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float t = TIME;
	vec2 p = (world_xz - flow * t) * ripple_scale;
	float dist = length(VERTEX);
	float calm = 1.0 / (1.0 + dist * 0.03);   // far ripples melt together
	vec3 n1 = noise_d(p * 0.9 + vec2(t * 0.35, t * 0.22));
	vec3 n2 = noise_d(p * 2.1 - vec2(t * 0.45, -t * 0.3) + 11.0);
	vec3 n3 = noise_d(p * 4.7 + vec2(-t * 0.5, t * 0.62) + 23.0);
	vec2 slope = (n1.yz * 0.1 + n2.yz * 0.1 + n3.yz * 0.09 * calm) * calm;
	float swell = n1.x + n2.x * 0.5;
	float shore = UV.x;

	float depth = clamp(shore + swell * 0.04, 0.0, 1.0);
	vec3 bed = bed_color * (0.62 + 0.7 * caustics(p * 1.5 + slope * 2.0, t));
	vec3 water = mix(shallow_color, deep_color, smoothstep(0.05, 0.85, depth));
	vec3 col = mix(bed * shallow_color * 1.5, water, smoothstep(0.0, 0.5, depth));
	col += vec3(0.05, 0.12, 0.12) * smoothstep(0.1, 0.7, swell) * (1.0 - depth * 0.5);

	// Foam: a lace at the shore and one thin wave that runs in and fades.
	float lace = n2.x * 0.06 + n3.x * 0.05;
	float ring = foam_width * (0.75 + 0.2 * sin(t * 1.1 + n1.x * 5.0));
	float foam = 1.0 - smoothstep(ring * 0.45, ring, shore + lace);
	float cyc = fract(t * 0.18);
	float line_at = ring + 0.22 * (1.0 - cyc);
	foam = max(foam, (1.0 - smoothstep(0.004, 0.022, abs(shore + lace * 0.6 - line_at))) * cyc * 0.55);
	foam *= 0.75 + 0.5 * smoothstep(-0.2, 0.3, n3.x);
	foam = clamp(foam, 0.0, 1.0);

	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), foam * 0.7));
	ALBEDO = mix(col, foam_color, foam * 0.9);
	ROUGHNESS = mix(0.06 + 0.14 * (1.0 - calm), 0.8, foam);
	SPECULAR = 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
