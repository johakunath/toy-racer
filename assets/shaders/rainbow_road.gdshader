shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// The rainbow a kart paints on the road (scripts/race/rainbow_road.gd). It unrolls from its middle,
// light runs along it, and the oldest end closes again.

uniform float now = 0.0;
uniform float last = 26.0;

const vec3 BANDS[7] = {
	vec3(0.86, 0.03, 0.05), vec3(1.0, 0.22, 0.01), vec3(1.0, 0.66, 0.02), vec3(0.07, 0.6, 0.1),
	vec3(0.02, 0.45, 0.9), vec3(0.07, 0.1, 0.72), vec3(0.42, 0.05, 0.62)
};

// Small four-pointed stars that light up and fade, each in its own time.
float sparkle(vec2 at) {
	vec2 cell = floor(at);
	vec3 roll = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5);
	vec2 d = abs(fract(at) - (0.3 + 0.4 * roll.xy));
	float star = 0.02 / (d.x * d.y * 26.0 + dot(d, d) * 2.2 + 0.012);
	return smoothstep(0.35, 1.0, star) * pow(0.5 + 0.5 * sin(now * (1.6 + roll.z) + roll.z * 40.0), 3.0);
}

void fragment() {
	float age = now - UV2.x;
	float open = smoothstep(0.0, 0.35, age) * (1.0 - smoothstep(last - 2.5, last, age));
	float x = UV.x * 2.0 - 1.0;
	float inside = open - abs(x);
	float at = clamp((x / max(open, 0.001)) * 0.5 + 0.5, 0.0, 0.9999) * 7.0;
	int band = int(at);
	float soft = smoothstep(0.86, 1.0, fract(at));
	vec3 color = mix(BANDS[band], BANDS[min(band + 1, 6)], soft);
	// A light that runs forward, and glitter.
	float run = pow(0.5 + 0.5 * sin(UV.y * 0.9 - now * 7.0), 6.0);
	color = mix(color, vec3(1.0), clamp(run * 0.28 + sparkle(vec2(UV.x * 5.0, UV.y * 2.0)), 0.0, 1.0));
	ALBEDO = color * 1.05;
	ALPHA = smoothstep(0.0, 0.07, inside) * 0.88;
}
