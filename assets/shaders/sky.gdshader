shader_type sky;
// Outdoor sky: a deep gradient, haze over the horizon, a glowing sun, and big rendered clouds
// (tools/make_clouds.py). The cloud panorama is turned so its light comes from our sun.

uniform vec3 top : source_color = vec3(0.12, 0.36, 0.86);
uniform vec3 middle : source_color = vec3(0.32, 0.6, 0.95);
uniform vec3 horizon : source_color = vec3(0.72, 0.86, 0.98);
uniform vec3 ground : source_color = vec3(0.32, 0.5, 0.36);
uniform vec3 cloud_sun : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.68, 0.92);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.9, 0.7);
uniform float cloud_light = 1.5;
uniform float glow_size = 1.0;
uniform vec3 to_sun = vec3(0.0, 0.7, 0.7);
uniform float stars = 0.0;     // 1 = a clear night: stars and a moon with a sleeping face
uniform vec3 to_moon = vec3(0.0, 0.3, 1.0);
uniform float rainbow = 0.0;   // 1 = sun and rain at once
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable, hint_default_transparent;

float dice(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

// Small stars in the cells of a grid round the sky. They stand still: with TIME in this shader the
// light of the whole scene would be worked out again in every frame.
float star_field(vec3 d, float fine, float much) {
	vec2 q = vec2(atan(d.x, d.z) * cos(asin(clamp(d.y, -1.0, 1.0)) * 0.6), d.y * 1.4) * fine;
	vec2 cell = floor(q);
	float h = dice(cell);
	vec2 f = fract(q) - 0.5 - (vec2(dice(cell + 3.1), dice(cell + 7.7)) - 0.5) * 0.7;
	float big = dice(cell + 11.0);
	float size = 0.035 + 0.075 * big * big;
	return step(h, much) * smoothstep(size, size * 0.2, length(f));
}

// The moon of a picture book: craters, closed eyes, a smile. rgb, a = 1 inside.
vec4 moon(vec3 d) {
	vec3 m = normalize(to_moon);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), m));
	vec3 u = cross(m, r);
	if (dot(d, m) < 0.5) {
		return vec4(0.0);
	}
	vec2 q = vec2(-dot(d, r), dot(d, u)) / 0.105;   // 1 = its rim
	float away = length(q);
	float inside = smoothstep(1.0, 0.975, away);
	vec3 c = mix(vec3(1.0, 0.93, 0.66), vec3(0.95, 0.74, 0.4), smoothstep(0.35, 1.0, length(q - vec2(-0.2, 0.25))));
	c *= 1.0 - 0.12 * smoothstep(0.17, 0.14, length(q - vec2(0.55, 0.5))) - 0.12 * smoothstep(0.12, 0.09, length(q - vec2(-0.62, -0.42))) - 0.1 * smoothstep(0.1, 0.07, length(q - vec2(0.1, 0.72)));
	for (int k = 0; k < 2; k++) {
		vec2 e = q - vec2(k == 0 ? -0.34 : 0.34, 0.12);
		float lid = smoothstep(0.05, 0.03, abs(length(e) - 0.17)) * step(e.y, 0.0);
		c = mix(c, vec3(0.36, 0.2, 0.1), lid);
		c = mix(c, vec3(1.0, 0.55, 0.42), 0.5 * smoothstep(0.17, 0.05, length(e - vec2(k == 0 ? -0.16 : 0.16, -0.3))));
	}
	vec2 s = q - vec2(0.0, -0.16);
	c = mix(c, vec3(0.36, 0.2, 0.1), smoothstep(0.05, 0.03, abs(length(s) - 0.24)) * step(s.y, -0.1));
	return vec4(c, inside);
}

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	c = mix(c, top, smoothstep(0.12, 0.75, up));
	float near_sun = max(dot(d, normalize(to_sun)), 0.0);
	c += sun_glow * (pow(near_sun, 6.0 / glow_size) * 0.16 + pow(near_sun, 48.0 / glow_size) * 0.35);
	if (stars > 0.0) {
		float s = star_field(d, 26.0, 0.42) + star_field(d.zyx, 52.0, 0.3) * 0.6;
		c += vec3(0.85, 0.92, 1.0) * s * stars * smoothstep(0.02, 0.2, d.y) * 1.5;
		vec4 m = moon(d);
		c = mix(c, m.rgb * 1.5, m.a * stars);
		c += vec3(0.5, 0.55, 0.8) * pow(max(dot(d, normalize(to_moon)), 0.0), 40.0) * 0.35 * stars * (1.0 - m.a);
	}
	if (d.y > -0.02) {
		vec2 f = normalize(to_sun.xz);
		vec2 r = vec2(-f.y, f.x);
		float u = 0.5 + atan(dot(d.xz, r), dot(d.xz, f)) / TAU;
		float v = 1.0 - asin(clamp(d.y, 0.0, 1.0)) / (PI * 0.5);
		vec4 cl = textureLod(clouds, vec2(u, min(v, 0.995)), 0.0);
		vec3 lit = cloud_sun * cl.r * cloud_light + cloud_shade * (0.42 + 0.5 * cl.g);
		// A bright rim where the sun stands behind a cloud.
		lit += sun_glow * pow(near_sun, 14.0) * (1.0 - cl.a) * 1.2;
		// Far clouds drown in the haze.
		lit = mix(lit, horizon * 1.05, (1.0 - smoothstep(0.02, 0.24, up)) * 0.55);
		c = mix(c, lit, cl.a * smoothstep(0.0, 0.05, d.y));
	} 
	if (!AT_CUBEMAP_PASS) {
		c += sun_glow * smoothstep(0.99925, 0.9997, near_sun) * 14.0 * step(0.0, d.y) * (1.0 - stars);
	}
	if (rainbow > 0.0) {
		// A fat toy rainbow: 42 degrees round the point opposite the sun.
		float a = degrees(acos(clamp(dot(d, -normalize(to_sun)), -1.0, 1.0)));
		float band = (a - 37.5) / 6.0;   // 0 violet .. 1 red
		vec3 hue = clamp(abs(fract(vec3(0.78 * (1.0 - band)) + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		float there = smoothstep(0.0, 0.12, band) * smoothstep(1.0, 0.88, band) * smoothstep(0.0, 0.07, d.y);
		c = mix(c, hue * 1.05 + 0.1, there * 0.55 * rainbow);
	}
	c = mix(c, mix(horizon, ground, smoothstep(0.0, 0.35, -d.y)), step(d.y, 0.0));
	COLOR = c;
}
