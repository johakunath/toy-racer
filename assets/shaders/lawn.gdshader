shader_type spatial;
// The ground of the outdoor tracks: mown grass with fresh and dry patches, bumps from a photo of
// real grass, and softer detail far away. TurfField grows blades of the same colour on it.
render_mode cull_back;
#define USE_LAWN
#include "surface.gdshaderinc"

uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

global uniform float wetness;

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world.xz;
	vec3 fine = texture(grass_detail, p * 0.32).rgb;
	vec3 wide = texture(grass_detail, turn(p, 1.1) * 0.071).rgb;
	float light = 1.0 + (fine.r - 0.5) * 1.1 + (wide.r - 0.5) * 0.9;
	ALBEDO = lawn_color(p) * light;
	ALBEDO *= 1.0 - 0.22 * wetness;
	ROUGHNESS = mix(0.75, 1.0, fine.g) - 0.35 * wetness;
	SPECULAR = 0.2;
	AO = mix(0.75, 1.0, fine.b);
	vec2 b = unpack_bump(texture(grass_normal, p * 0.32)) + unpack_bump(texture(grass_normal, turn(p, 1.1) * 0.071)) * 0.6;
	vec3 n = bump_ground(world_n, b, 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
