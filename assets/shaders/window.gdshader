shader_type spatial;
// A window pane with the world outside: sky, clouds and a soft garden, always at the right angle
// because they are looked up by view direction, like the real sky. Evening: dusk, warm lights in
// the houses across the street and falling snow.
render_mode unshaded, shadows_disabled;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable, hint_default_transparent;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float evening = 0.0;
uniform float glow = 1.5;
uniform float snowing = 1.0;   // the evening: with snow on the roofs, or a clear starry night
uniform float rain = 0.0;      // the day: grey, drops run down the pane

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float flakes(vec2 p, float t, float size) {
	p.y += t;
	p.x += sin(p.y * 0.7 + t * 0.3) * 0.25;
	vec2 cell = floor(p);
	vec2 q = fract(p) - 0.5;
	float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	q += (vec2(h, fract(h * 17.3)) - 0.5) * 0.6;
	return smoothstep(size, size * 0.3, length(q)) * step(0.45, fract(h * 7.7));
}

void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	float up = d.y;
	float turn_at = atan(d.x, d.z) / TAU;
	vec3 sky = mix(vec3(0.62, 0.82, 0.98), vec3(0.16, 0.45, 0.92), smoothstep(0.0, 0.7, up));
	vec4 cl = texture(clouds, vec2(turn_at + 0.3, 1.0 - asin(clamp(up, 0.0, 1.0)) / (PI * 0.5) * 0.9 - 0.05));
	vec3 day = mix(sky, vec3(1.0) * cl.r * 1.15 + vec3(0.5, 0.6, 0.75) * (0.3 + 0.4 * cl.g), cl.a);
	// Trees at the end of the garden: three soft rows.
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float edge = 0.16 - f * 0.055 + (texture(noise_tex, vec2(turn_at * (3.0 + f * 2.0) + f * 0.3, 0.2 + f * 0.27)).g - 0.5) * (0.13 - f * 0.02);
		float leaf = texture(noise_tex, vec2(turn_at * 14.0, up * 2.6) + f * 0.37).b;
		vec3 green = mix(vec3(0.2, 0.42, 0.2), vec3(0.42, 0.66, 0.2), leaf) * (1.0 - f * 0.12);
		green = mix(green, vec3(0.62, 0.78, 0.8), 0.42 - f * 0.17);
		day = mix(day, green, smoothstep(edge + 0.012, edge - 0.012, up + (leaf - 0.5) * 0.03));
	}
	vec3 night = mix(vec3(0.32, 0.3, 0.5), vec3(0.05, 0.09, 0.26), smoothstep(-0.05, 0.6, up));
	// Snowy roofs with lit windows.
	float street = turn_at * 34.0;
	float house = floor(street);
	float hh = fract(sin(house * 12.9898) * 43758.5453);
	float x = fract(street) - 0.5;
	float roof = 0.13 + hh * 0.09 - abs(x) * 0.12;
	float inside = smoothstep(roof + 0.004, roof - 0.004, up);
	vec3 wall = mix(vec3(0.07, 0.07, 0.15), vec3(0.12, 0.09, 0.14), hh);
	vec2 w = vec2(x * 7.0, up * 26.0);
	float lit = step(0.35, fract(sin(dot(floor(w) + house * 3.1, vec2(41.3, 17.7))) * 9371.13));
	float pane = smoothstep(0.32, 0.26, abs(fract(w.x) - 0.5)) * smoothstep(0.34, 0.28, abs(fract(w.y) - 0.5)) * step(up, roof - 0.045) * step(abs(x), 0.43);
	wall = mix(wall, vec3(1.0, 0.68, 0.26) * 1.25, pane * lit);
	wall = mix(wall, vec3(0.62, 0.68, 0.9), smoothstep(roof - 0.022, roof - 0.014, up) * snowing);
	night = mix(night, wall, inside);
	night = mix(night, vec3(0.42, 0.48, 0.7) * mix(0.25, 1.0, snowing), smoothstep(0.0, -0.03, up));
	vec2 s = vec2(turn_at * 60.0, up * 9.5);
	float snow = flakes(s * 1.2, TIME * 0.55, 0.13) + flakes(s * 2.1 + 5.0, TIME * 0.8, 0.12) * 0.7 + flakes(s * 3.6 + 9.0, TIME * 1.1, 0.12) * 0.45;
	night += vec3(0.8, 0.86, 1.0) * min(snow, 1.0) * 0.8 * snowing;
	vec2 star_cell = floor(vec2(turn_at * 170.0, up * 26.0));
	vec2 star_at = fract(vec2(turn_at * 170.0, up * 26.0)) - 0.5;
	float star = step(0.86, fract(sin(dot(star_cell, vec2(12.9898, 78.233))) * 43758.5453)) * smoothstep(0.2, 0.05, length(star_at));
	night += vec3(1.0, 0.95, 0.8) * star * (1.0 - inside) * (1.0 - snowing) * smoothstep(0.1, 0.25, up);
	if (rain > 0.0) {
		float grey = dot(day, vec3(0.3, 0.5, 0.2));
		day = mix(day, vec3(grey) * vec3(0.62, 0.7, 0.8), 0.75 * rain);
		vec2 g = vec2(turn_at * 220.0, up * 9.0);
		float run = fract(sin(floor(g.x) * 91.7) * 4375.5);
		float drop = fract(g.y + TIME * (0.25 + 0.5 * run) + run * 9.0);
		float streak = smoothstep(0.45, 0.1, abs(fract(g.x) - 0.5)) * smoothstep(0.25, 0.0, drop) * step(0.55, run);
		day += vec3(0.5, 0.58, 0.66) * streak * 0.5 * rain;
	}
	vec3 c = mix(day * glow, night * mix(0.45, 1.15, snowing), evening);
	// The pane itself: a faint reflection that climbs with the angle.
	float shine = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 4.0);
	ALBEDO = mix(c, vec3(0.8, 0.8, 0.78) * mix(1.0, 0.25, evening), shine * 0.5);
}
