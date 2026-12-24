shader_type spatial;
// The mountain of the Bergab-Abenteuer (tools/track_alpine.gd): meadow like the turf that grows on
// it, grey crags wherever it is steep, snow on everything high that can hold it.
// COLOR: r = snow (0..1), g = bare soil, b = wet ground.
render_mode cull_back;
#define USE_LAWN
#include "surface.gdshaderinc"

uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world.xz;
	vec3 n = normalize(world_n);
	vec3 mid = texture(noise_tex, p * 0.05).rgb;
	vec3 big = texture(noise_tex, p * 0.013).rgb;

	// Rock seen from the side it faces, at two sizes.
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float size = 0.12;
	vec3 rk = texture(rock_detail, world.zy * size).rgb * w.x + texture(rock_detail, p * size).rgb * w.y + texture(rock_detail, world.xy * size).rgb * w.z;
	vec3 rk2 = texture(rock_detail, world.zy * 0.035).rgb * w.x + texture(rock_detail, p * 0.035).rgb * w.y + texture(rock_detail, world.xy * 0.035).rgb * w.z;
	vec2 b1 = unpack_bump(texture(rock_normal, world.zy * size)) + unpack_bump(texture(rock_normal, world.zy * 0.035));
	vec2 b2 = unpack_bump(texture(rock_normal, p * size)) + unpack_bump(texture(rock_normal, p * 0.035));
	vec2 b3 = unpack_bump(texture(rock_normal, world.xy * size)) + unpack_bump(texture(rock_normal, world.xy * 0.035));
	vec3 rock_n = normalize(n + (vec3(0.0, b1.y, b1.x) * w.x + vec3(b2.x, 0.0, -b2.y) * w.y + vec3(b3.x, b3.y, 0.0) * w.z) * 0.75);
	// Slanting layers, warm and cool greys.
	float layer = world.y * 0.55 + (p.x + p.y * 0.4) * 0.12 + (mid.r - 0.5) * 2.4;
	float band = 0.5 + 0.5 * sin(layer * 2.7) * sin(layer * 1.13 + 1.0);
	vec3 rock = mix(vec3(0.17, 0.18, 0.225), vec3(0.42, 0.39, 0.37), band * 0.6 + rk2.r * 0.4) * (0.3 + 1.0 * rk.r + 0.45 * rk2.r);
	rock = mix(rock, vec3(0.2, 0.21, 0.08) * (0.5 + rk.r), smoothstep(0.55, 0.8, big.b) * (1.0 - COLOR.r) * 0.5);

	vec3 fine = texture(grass_detail, p * 0.32).rgb;
	vec3 lawn = lawn_color(p) * (0.55 + 0.85 * fine.r);
	vec3 earth = texture(soil_detail, p * 0.2).rgb;
	vec3 soil = mix(vec3(0.20, 0.125, 0.07), vec3(0.40, 0.28, 0.17), mid.r) * (0.6 + 0.8 * earth.r);
	soil = mix(soil, vec3(0.23, 0.24, 0.25) * (0.6 + 0.8 * rk.r), clamp(COLOR.b, 0.0, 1.0) * 0.6);

	float steep = 1.0 - smoothstep(0.6, 0.8, n.y + (rk.r - 0.5) * 0.3 + (rk2.r - 0.5) * 0.2);
	vec3 c = mix(lawn, soil, smoothstep(0.25, 0.7, max(COLOR.g, COLOR.b) + (fine.r - 0.5) * 0.6));
	vec3 nn = bump_ground(n, unpack_bump(texture(grass_normal, p * 0.32)), 0.6);
	c = mix(c, rock, steep);
	nn = normalize(mix(nn, rock_n, steep));

	// Snow: deep and soft, thin on ledges, gone from the steepest faces.
	float hold = n.y + (rk.r - 0.5) * 0.3 + (rk2.b - 0.5) * 0.25;
	float white = smoothstep(0.35, 0.6, COLOR.r + (mid.g - 0.5) * 0.5) * smoothstep(0.5, 0.66, hold);
	vec2 drift = unpack_bump(texture(soil_normal, p * 0.045)) * 0.5 + unpack_bump(texture(soil_normal, p * 0.21)) * 0.25;
	vec3 snow_n = bump_ground(n, drift, 0.32);
	vec3 snow = mix(vec3(0.76, 0.85, 0.97), vec3(0.9, 0.93, 0.97), smoothstep(0.35, 0.75, mid.b)) * (0.95 + 0.1 * earth.r);
	c = mix(c, snow, white);
	nn = normalize(mix(nn, snow_n, white));
	vec2 g = floor(p * 11.0);
	float pick = fract(sin(dot(g, vec2(127.1, 311.7))) * 43758.5453);
	float star = step(0.985, pick) * pow(0.5 + 0.5 * sin(dot(VIEW, vec3(37.0, 51.0, 23.0)) * 3.0 + pick * 4000.0), 6.0) / (1.0 + length(fwidth(p)) * 20.0);

	ALBEDO = c * mix(1.0, 0.62, COLOR.b * (1.0 - white));
	EMISSION = vec3(0.75, 0.88, 1.0) * star * white * 0.7;
	ROUGHNESS = mix(mix(0.92, 0.78, steep), 0.7, white) * mix(1.0, 0.5, COLOR.b * (1.0 - white));
	SPECULAR = 0.3;
	AO = mix(mix(mix(0.7, 1.0, fine.b), mix(0.45, 1.0, rk.b), steep), 1.0, white);
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
