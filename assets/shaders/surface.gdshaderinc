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
