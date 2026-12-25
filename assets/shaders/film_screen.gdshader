shader_type spatial;
// The big screen over the living room (SofaCinema): white cloth, an old film's 3-2-1 with its
// turning hand, then the live picture. At bedtime a moon with its eyes shut.
render_mode unshaded, shadows_disabled;

uniform sampler2D film : source_color, filter_linear;
uniform float lead = 0.0;      // seconds of the count-down left (0 = the film)
uniform float light = 0.0;     // 0 = the projector is off
uniform float moon = 0.0;      // 1 = good night
const float WIDE = 1.777;

float disc(vec2 p, vec2 at, float r) {
	return smoothstep(r + 0.004, r - 0.004, distance(p, at));
}

float ring(vec2 p, float r, float thick) {
	return smoothstep(thick + 0.004, thick - 0.004, abs(length(p) - r));
}

vec3 night_picture(vec2 p) {
	vec3 c = mix(vec3(0.02, 0.03, 0.12), vec3(0.1, 0.14, 0.4), 0.5 - p.y);
	for (int k = 0; k < 14; k++) {
		float f = float(k);
		vec2 at = vec2(fract(sin(f * 12.9) * 437.5) - 0.5, fract(sin(f * 78.2) * 197.3) - 0.5) * vec2(WIDE, 0.95);
		c += vec3(1.0, 0.95, 0.7) * disc(p, at, 0.008 + 0.004 * sin(TIME * 1.3 + f)) * 0.9;
	}
	c = mix(c, vec3(1.0, 0.9, 0.62), disc(p, vec2(0.0), 0.3));
	vec2 q = vec2(abs(p.x) - 0.11, p.y - 0.03);
	float lid = smoothstep(0.012, 0.004, abs(length(q) - 0.055)) * step(q.y, 0.0);
	float smile = smoothstep(0.012, 0.004, abs(length(p - vec2(0.0, -0.03)) - 0.11)) * step(p.y, -0.09);
	c = mix(c, vec3(0.2, 0.14, 0.2), max(lid, smile));
	return mix(c, vec3(1.0, 0.6, 0.55), 0.4 * disc(vec2(abs(p.x), p.y), vec2(0.19, -0.07), 0.04));
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * WIDE, 0.5 - UV.y);
	vec3 cloth = vec3(0.62, 0.63, 0.66);
	vec3 c = texture(film, UV).rgb * 1.1 + 0.01;
	if (lead > 0.0) {
		// Old film paper, a cross, two rings, and the hand that wipes round once a second.
		float turn = fract(atan(p.x, p.y) / TAU + 1.0);
		float swept = step(turn, 1.0 - fract(lead));
		float noise = fract(sin(dot(floor(UV * 220.0) + floor(TIME * 18.0), vec2(12.9898, 78.233))) * 43758.5);
		c = mix(vec3(0.86, 0.8, 0.66), vec3(0.62, 0.55, 0.42), swept) * (0.94 + 0.08 * noise);
		float lines = max(smoothstep(0.004, 0.001, abs(p.x)), smoothstep(0.004, 0.001, abs(p.y)));
		lines = max(lines, max(ring(p, 0.4, 0.007), ring(p, 0.34, 0.007)));
		c = mix(c, vec3(0.13, 0.1, 0.08), lines);
	}
	c = mix(c, night_picture(p), moon);
	float edge = smoothstep(0.0, 0.05, min(min(UV.x, 1.0 - UV.x) * WIDE, min(UV.y, 1.0 - UV.y)));
	ALBEDO = mix(cloth, c * mix(0.7, 1.0, edge), light);
}
