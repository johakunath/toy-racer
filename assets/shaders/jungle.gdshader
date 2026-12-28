shader_type spatial;
// The land of the Dino-Vulkan (tools/track_dino.gd): the same grass as the turf that grows on it,
// brown soil on banks, layered rock wherever it is steep, black lava rock on the volcano.
// COLOR: r = volcano (0..1), g = bare soil, b = lava, a = grass left out.
render_mode cull_back;
#define USE_LAWN
#include "surface.gdshaderinc"
#include "lava.gdshaderinc"

uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 crater = vec2(0.0);      // middle of the volcano
uniform float glow_strength = 1.7;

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

	// Rock seen from the side it faces: three projections.
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float size = 0.16;
	vec3 r1 = texture(rock_detail, world.zy * size).rgb;
	vec3 r2 = texture(rock_detail, p * size).rgb;
	vec3 r3 = texture(rock_detail, world.xy * size).rgb;
	vec3 rk = r1 * w.x + r2 * w.y + r3 * w.z;
	vec2 b1 = unpack_bump(texture(rock_normal, world.zy * size));
	vec2 b2 = unpack_bump(texture(rock_normal, p * size));
	vec2 b3 = unpack_bump(texture(rock_normal, world.xy * size));
	vec3 rock_n = normalize(n + (vec3(0.0, b1.y, b1.x) * w.x + vec3(b2.x, 0.0, -b2.y) * w.y + vec3(b3.x, b3.y, 0.0) * w.z) * 0.9);

	// Layers of ash and lava in the cliffs.
	float layer = world.y * 0.8 + (mid.r - 0.5) * 2.2;
	float band = 0.5 + 0.5 * sin(layer * 3.1) * sin(layer * 1.27 + 1.0);
	vec3 warm = mix(vec3(0.30, 0.155, 0.085), vec3(0.50, 0.29, 0.15), band);
	vec3 black = mix(vec3(0.045, 0.036, 0.042), vec3(0.15, 0.085, 0.07), band * (0.4 + 0.6 * mid.g));
	float burnt = clamp(COLOR.r * 1.25 + (mid.b - 0.5) * 0.5, 0.0, 1.0) * smoothstep(1.0, 7.0, world.y + mid.g * 2.0);
	vec3 rock = mix(warm, black, burnt) * (0.45 + 1.1 * rk.r);

	vec3 fine = texture(grass_detail, p * 0.32).rgb;
	vec3 lawn = lawn_color(p) * (0.55 + 0.85 * fine.r);
	vec3 soil = mix(vec3(0.24, 0.125, 0.06), vec3(0.42, 0.25, 0.13), mid.r) * (0.6 + 0.8 * texture(soil_detail, p * 0.2).r);

	float steep = 1.0 - smoothstep(0.66, 0.84, n.y + (rk.r - 0.5) * 0.25);
	float bare = clamp(COLOR.a * 1.4 - 0.2 + (rk.r - 0.5) * 0.6, 0.0, 1.0);
	float is_rock = max(steep, bare);
	vec3 c = mix(lawn, soil, smoothstep(0.25, 0.7, COLOR.g + (fine.r - 0.5) * 0.6));
	c = mix(c, rock, is_rock);
	vec3 lawn_n = bump_ground(n, unpack_bump(texture(grass_normal, p * 0.32)), 0.6);
	vec3 nn = normalize(mix(lawn_n, rock_n, is_rock));

	// Glowing cracks near the crater, and the streams of lava.
	float close = 1.0 - smoothstep(15.0, 27.0, length(p - crater) + (big.r - 0.5) * 14.0);
	vec2 cell = plates(vec2(p.x + p.y * 0.3, p.y * 0.9 + world.y * 0.8) * 0.26 + (mid.rg - 0.5) * 1.1);
	float crack = (1.0 - smoothstep(0.01, 0.055, cell.x)) * close * is_rock * smoothstep(0.35, 0.7, big.g + 0.25);
	vec4 flow = lava_flow(vec2(p.x + p.y * 0.4, p.y * 0.6 - world.y) * 1.5, vec2(0.0, 0.55), TIME);
	float molten = smoothstep(0.38, 0.55, COLOR.b + (rk.r - 0.5) * 0.16);
	float rim = smoothstep(0.12, 0.4, COLOR.b) * (1.0 - molten);
	vec3 glow = flow.rgb * (1.0 - flow.a * 0.95) * molten + heat(0.25) * rim * 0.3 + heat(0.5 + 0.25 * sin(TIME * 0.8 + cell.y * 6.0)) * crack * 0.8;
	c = mix(c, vec3(0.04, 0.03, 0.03), max(molten, crack));

	ALBEDO = c;
	EMISSION = glow * glow_strength;
	ROUGHNESS = mix(0.92, 0.8, is_rock);
	SPECULAR = 0.3;
	AO = mix(mix(0.7, 1.0, fine.b), mix(0.45, 1.0, rk.b), is_rock);
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
