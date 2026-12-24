shader_type spatial;
render_mode cull_disabled;
// The castle's flag: red and yellow with a crown, waving from its left edge (UV.x = 0, the pole).
// `hang` 1 = carried by its corners and hanging down, 0 = flying from the pole.
uniform float hang = 0.0;
uniform float wind = 1.0;
uniform vec3 a : source_color = vec3(0.90, 0.13, 0.12);
uniform vec3 b : source_color = vec3(1.0, 0.78, 0.12);

varying float fold;

void vertex() {
	float u = UV.x;
	float w = sin(u * 9.0 - TIME * 7.0 * wind + UV.y * 1.5) * 0.5 + sin(u * 15.0 - TIME * 11.0 * wind) * 0.18;
	fold = w * u;
	VERTEX.z += w * u * 0.42;
	VERTEX.y -= u * u * 0.28 * (1.0 - hang);
	NORMAL = normalize(vec3(-cos(u * 9.0 - TIME * 7.0 * wind + UV.y * 1.5) * 0.55 * u, 0.0, 1.0));
}

float disc(vec2 p, vec2 at, float r) {
	return smoothstep(r + 0.008, r - 0.008, distance(p, at));
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.55, 0.5 - UV.y);
	// A crown with three points and pearls.
	float crown = step(abs(p.x), 0.27) * step(-0.17, p.y) * step(p.y, 0.02 + 0.19 * abs(1.0 - 2.0 * abs(fract((p.x + 0.27) / 0.27) - 0.5)) );
	float zig = abs(fract((p.x + 0.27) / 0.27 + 0.5) - 0.5) * 2.0;
	crown = step(abs(p.x), 0.27) * step(-0.17, p.y) * step(p.y, -0.04 + 0.2 * zig);
	for (int k = 0; k < 3; k++) {
		crown = max(crown, disc(p, vec2(-0.27 + 0.27 * float(k), 0.2), 0.045));
	}
	float edge = step(0.43, abs(p.y));
	vec3 color = mix(a, b, max(crown, edge));
	color = mix(color, vec3(0.2, 0.55, 0.95), disc(p, vec2(0.0, -0.1), 0.035) + disc(p, vec2(-0.15, -0.1), 0.028) + disc(p, vec2(0.15, -0.1), 0.028));
	ALBEDO = color * (0.92 + 0.16 * fold);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = color * 0.35;
}
