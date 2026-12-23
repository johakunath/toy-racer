// Shared by the surface shaders: bumps without tangents, and the lawn, which the ground, the
// embankments and the grass blades must all colour the same way.

uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

vec2 unpack_bump(vec4 t) {
	return t.xy * 2.0 - 1.0;
}

// Bends a world normal by a bump sampled on the ground plane (texture x along +X, y along +Z).
vec3 bump_ground(vec3 n, vec2 b, float depth) {
	return normalize(n + vec3(b.x, 0.0, -b.y) * depth);
}

vec2 turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

#ifdef USE_LAWN
uniform vec3 lawn_deep : source_color = vec3(0.10, 0.42, 0.13);
uniform vec3 lawn_fresh : source_color = vec3(0.36, 0.68, 0.16);
uniform vec3 lawn_dry : source_color = vec3(0.66, 0.74, 0.26);
uniform float lawn_stripes = 1.0;   // mown stripes, 0 = a wild meadow

// The lawn's colour (linear) at a spot on the ground, without its fine texture.
vec3 lawn_color(vec2 p) {
	vec3 big = textureLod(noise_tex, p * 0.0075, 0.0).rgb;
	vec3 mid = textureLod(noise_tex, turn(p, 0.7) * 0.031, 0.0).rgb;
	float fresh = smoothstep(0.12, 0.9, big.r * 0.6 + mid.g * 0.4);
	vec3 c = mix(lawn_deep, lawn_fresh, fresh);
	c = mix(c, lawn_dry, smoothstep(0.7, 1.0, mid.r) * 0.45);
	// The mower went up and down: light and dark stripes with soft edges.
	float lane = sin(dot(p, vec2(0.42, 0.91)) * 0.7 + (big.g - 0.5) * 1.2);
	c *= 1.0 + lawn_stripes * 0.13 * smoothstep(-0.35, 0.35, lane) - lawn_stripes * 0.05;
	return c;
}
#endif


// Fallen leaves lying about: rgb = leaf colour, a = 1 on a leaf. `much` 0..1.
vec4 leaf_litter(vec2 p, float much) {
	vec4 found = vec4(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = turn(p, 0.6 + float(layer) * 1.1) * (layer == 0 ? 3.4 : 4.6) + float(layer) * 17.3;
		vec2 cell = floor(q);
		vec4 h = fract(sin(vec4(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)), dot(cell, vec2(57.3, 97.1)))) * 43758.5453);
		if (h.x > much) {
			continue;
		}
		vec2 f = turn(fract(q) - 0.5 - (h.yz - 0.5) * 0.4, h.w * 6.28);
		float half_w = 0.17 * (1.0 - f.x * f.x / (0.32 * 0.32)) * (1.0 + 0.25 * sin(f.x * 40.0));
		float blade = step(abs(f.x), 0.32) * smoothstep(0.0, 0.03, half_w - abs(f.y));
		if (blade > found.a) {
			vec3 c = mix(vec3(0.72, 0.2, 0.03), vec3(0.85, 0.5, 0.06), h.y);
			c = mix(c, vec3(0.42, 0.13, 0.03), step(0.75, h.z));
			c *= 0.75 + 0.4 * h.w;
			c *= 1.0 - 0.35 * smoothstep(0.018, 0.0, abs(f.y));
			found = vec4(c, blade);
		}
	}
	return found;
}

// Playground rubber: small granules pressed together, most in the colour of the mat, some light,
// dark and cream ones. Multiply the colour by rgb; far away the granules melt together.
vec3 rubber_granules(vec2 p, vec3 base) {
	vec2 q = p * 19.0;
	float blur = clamp((fwidth(q.x) + fwidth(q.y)) * 0.9, 0.0, 1.0);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float best = 9.0;
	float pick = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(vec2(float(x), float(y)) + h - f);
			if (d < best) {
				best = d;
				pick = fract(h.x * 17.0 + h.y * 31.0);
			}
		}
	}
	vec3 c = base * (0.86 + 0.28 * fract(pick * 7.0));
	c = mix(c, base * 0.42, step(0.86, pick));
	c = mix(c, mix(base, vec3(0.85, 0.74, 0.5), 0.5), step(pick, 0.07));
	c *= mix(1.0, 0.72, smoothstep(0.35, 0.8, best));
	return mix(c, base * 0.94, blur);
}

// Dry sand: soft wind ripples, dark and glittering grains. x = light, yz = slope of the ripples.
vec3 sand_ripples(vec2 p, float strength) {
	float bend = textureLod(noise_tex, p * 0.012, 1.0).r * 9.0 + textureLod(noise_tex, turn(p, 1.0) * 0.05, 1.0).g * 2.0;
	vec2 dir = normalize(vec2(0.86, 0.5));
	float phase = dot(p, dir) * 5.2 + bend;
	float calm = 1.0 / (1.0 + fwidth(phase) * 2.5);
	float where = smoothstep(0.35, 0.65, textureLod(noise_tex, p * 0.02 + 0.4, 1.0).b) * strength * calm;
	return vec3(1.0 + sin(phase) * 0.055 * where, dir * cos(phase) * where);
}
