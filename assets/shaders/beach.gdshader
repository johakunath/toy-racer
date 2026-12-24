shader_type spatial;
// The sand of Sandburg-Strand: pale and rippled by the wind on the dunes, dark and shining where
// the waves and the moat wet it, shells and pebbles along the tide line. COLOR.g = dune grass, COLOR.r = damp.
render_mode cull_back;
#include "surface.gdshaderinc"
#include "shore.gdshaderinc"

uniform sampler2D asphalt_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float inland = 0.0;   // 1 = no sea near (the Sandkasten)
uniform vec3 sand_light : source_color = vec3(0.93, 0.78, 0.52);
uniform vec3 sand_dark : source_color = vec3(0.80, 0.60, 0.34);
uniform vec3 sand_wet : source_color = vec3(0.56, 0.40, 0.22);
uniform vec3 scrub : source_color = vec3(0.52, 0.58, 0.24);

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world.xz;
	vec3 n = normalize(world_n);
	vec3 big = texture(noise_tex, p * 0.009).rgb;
	vec3 mid = texture(noise_tex, p * 0.05).rgb;
	vec3 fine = texture(asphalt_detail, p * 0.45).rgb;
	vec3 wide = texture(asphalt_detail, turn(p, 1.1) * 0.13).rgb;
	float ds = mix(p.y - shore_z(p.x), -60.0, inland);

	vec3 waves = sand_ripples(p, 1.0 - smoothstep(-10.0, -7.0, ds));
	vec3 c = mix(sand_dark, sand_light, clamp(0.25 + big.r * 0.5 + mid.g * 0.4 + (waves.x - 1.0) * 5.0, 0.0, 1.0));
	c *= 1.0 + (fine.r - 0.5) * 0.4 + (wide.r - 0.5) * 0.25;
	c = mix(c, scrub * (0.7 + 0.6 * mid.r), COLOR.g * 0.75);

	// Wet by the last waves (dries slowly) and beside the moat.
	float tide = ds + 3.6 + (mid.r - 0.5) * 1.6;
	float wet = smoothstep(-0.5, 0.5, tide);
	wet = max(wet, 1.0 - smoothstep(-0.42, -0.26, world.y + (mid.g - 0.5) * 0.08));
	wet = max(wet, smoothstep(0.25, 0.75, COLOR.r + (mid.r - 0.5) * 0.7) * 0.75);   // damp sand round a castle
	float fresh = smoothstep(-0.3, 1.6, ds + run_up(p.x, TIME - 0.9) + 0.6);
	c = mix(c, sand_wet * (0.9 + 0.3 * mid.b), wet * 0.9);
	// Shells and pebbles, thickest where the highest waves drop them.
	vec2 q = p * 2.6;
	vec2 cell = floor(q);
	vec4 h = fract(sin(vec4(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)), dot(cell, vec2(57.3, 97.1)))) * 43758.5453);
	float high = (ds + 4.6 + (mid.r - 0.5) * 2.0) / 0.8;
	float line = exp(-high * high);
	vec2 f = turn(fract(q) - 0.5 - (h.yz - 0.5) * 0.5, h.w * 6.28) * vec2(1.0, 1.5);
	float shell = step(h.x, 0.025 + 0.4 * line) * smoothstep(0.17, 0.13, length(f)) * (1.0 - smoothstep(16.0, 34.0, length(VERTEX)));
	c = mix(c, mix(vec3(0.9, 0.84, 0.76), mix(vec3(0.75, 0.42, 0.34), vec3(0.4, 0.38, 0.4), step(0.5, h.w)), step(0.55, h.y)) * (0.75 + 0.35 * f.y * 5.0 * 0.3 + 0.2), shell);

	vec2 b = unpack_bump(texture(asphalt_normal, p * 0.45)) * 0.5 + unpack_bump(texture(asphalt_normal, turn(p, 1.1) * 0.13)) * 0.4;
	n = bump_ground(n, b, 0.5 * (1.0 - wet * 0.75));
	n = normalize(n + vec3(waves.y, 0.0, waves.z) * 0.14 * (1.0 - wet));
	ALBEDO = c;
	ROUGHNESS = mix(0.96, mix(0.55, 0.16, fresh * step(-12.0, ds)), wet);
	SPECULAR = mix(0.2, 0.5, wet);
	AO = mix(0.85, 1.0, fine.b);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
