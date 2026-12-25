shader_type sky;
// The sky of "Strecke malen": scribbled with a wax crayon on paper, with a row of drawn hills. It
// stands still (no TIME), because it lights the scene.

uniform vec3 blue : source_color = vec3(0.36, 0.66, 0.95);
uniform vec3 deep : source_color = vec3(0.16, 0.45, 0.9);
uniform vec3 paper : source_color = vec3(0.98, 0.97, 0.92);
uniform vec3 hill_near : source_color = vec3(0.3, 0.7, 0.3);
uniform vec3 hill_far : source_color = vec3(0.45, 0.72, 0.85);
uniform vec3 line : source_color = vec3(0.08, 0.32, 0.14);
uniform float press = 0.5;
uniform float stars = 0.0;
uniform vec3 to_moon = vec3(0.0, 0.3, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

float tooth(vec2 q) {
	return texture(noise_tex, q * 1.6).b * 0.6 + texture(noise_tex, q.yx * 4.1 + 0.37).b * 0.4;
}

#include "crayon_strokes.gdshaderinc"

// Wax at q (radians): strokes along x, `size` radians wide.
float strokes(vec2 q, float much, float size) {
	return smoothstep(-0.1, 0.12, to_and_fro(q / size) * (0.5 + much * 0.75) - tooth(q));
}

float ridge(float a, float seed) {
	return sin(a * 3.0 + seed) * 0.4 + sin(a * 7.0 + seed * 2.7) * 0.3 + sin(a * 13.0 + seed * 5.1) * 0.12 + 0.6;
}

// Five points round a middle.
float star(vec2 f, float size) {
	float a = atan(f.x, f.y);
	float r = length(f) * (1.0 + 0.32 * cos(a * 5.0));
	return smoothstep(size, size * 0.8, r);
}

void sky() {
	vec3 d = EYEDIR;
	float a = atan(d.x, d.z);
	float up = asin(clamp(d.y, -1.0, 1.0));
	// Two sheets of strokes, so no seam or pole shows.
	vec2 q = vec2(a, up);
	vec2 flat_q = d.xz * 1.4;
	float pole = smoothstep(0.95, 1.2, up);
	float s = mix(strokes(vec2(q.x * 0.94 + q.y * 0.34, q.y * 0.94 - q.x * 0.34), press, 0.034), strokes(flat_q, press, 0.034), pole);
	vec3 c = mix(paper, mix(blue, deep, smoothstep(0.1, 0.9, up)), s * smoothstep(-0.02, 0.16, up) * 0.92 + 0.0);
	if (stars > 0.0) {
		vec2 g = vec2(a * cos(up * 0.8), up) * 9.0;
		vec2 cell = floor(g);
		float h = hash(cell);
		vec2 f = fract(g) - 0.5 - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.5;
		float on = step(h, 0.5) * star(f, 0.09 + 0.12 * hash(cell + 11.0)) * step(0.12, up);
		c = mix(c, vec3(1.0, 0.78, 0.12) * 1.5, on * smoothstep(0.75, 0.35, tooth(q * 1.7)) * stars);
		// The moon: a yellow disc with a sleeping face.
		vec3 m = normalize(to_moon);
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), m));
		vec3 u = cross(m, r);
		vec2 e = vec2(-dot(d, r), dot(d, u)) / 0.13;
		float inside = step(0.0, dot(d, m)) * smoothstep(1.03, 0.97, length(e) + (texture(noise_tex, e * 0.2).g - 0.5) * 0.08);
		vec3 yellow = mix(vec3(1.0, 0.95, 0.75), vec3(1.0, 0.72, 0.1), strokes(e * 0.13 + 2.0, 0.55, 0.016)) * 1.25;
		yellow = mix(yellow, vec3(0.85, 0.42, 0.02), smoothstep(0.86, 0.92, length(e)));
		for (int k = 0; k < 2; k++) {
			vec2 eye = e - vec2(k == 0 ? -0.36 : 0.36, 0.14);
			yellow = mix(yellow, vec3(0.25, 0.12, 0.05), smoothstep(0.06, 0.035, abs(length(eye) - 0.17)) * step(eye.y, 0.0));
		}
		vec2 lips = e - vec2(0.0, -0.18);
		yellow = mix(yellow, vec3(0.25, 0.12, 0.05), smoothstep(0.06, 0.035, abs(length(lips) - 0.26)) * step(lips.y, -0.1));
		c = mix(c, yellow, inside * stars);
	}
	// Hills: a pale row far away, a green row in front, each with its outline.
	float far_top = 0.05 + ridge(a, 1.3) * 0.075;
	float near_top = 0.015 + ridge(a + 0.4, 4.1) * 0.05;
	float shake = (texture(noise_tex, vec2(a * 0.9, 0.2)).g - 0.5) * 0.008;
	c = mix(c, mix(paper, hill_far, 0.35 + 0.65 * strokes(vec2(q.x * 0.7 + q.y, q.y * 0.7 - q.x * 0.7), 0.6, 0.02)), smoothstep(0.003, 0.0, up - far_top - shake));
	c = mix(c, hill_far * 0.5, smoothstep(0.0065, 0.004, abs(up - far_top - shake)) * smoothstep(0.75, 0.4, tooth(q)));
	c = mix(c, mix(paper, hill_near, 0.4 + 0.6 * strokes(vec2(q.x * 0.8 - q.y, q.y * 0.8 + q.x * 0.6), 0.65, 0.018)), smoothstep(0.003, 0.0, up - near_top - shake));
	c = mix(c, line, smoothstep(0.0075, 0.005, abs(up - near_top - shake)) * smoothstep(0.8, 0.45, tooth(q)));
	COLOR = c;
}
