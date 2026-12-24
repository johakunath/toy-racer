shader_type spatial;
// Glacier ice: the cave's walls, icicles, crystals. Blue light inside, white cracks at two depths.
// `snow` lets snow lie on top (the outside of the glacier).
render_mode cull_disabled;
#include "surface.gdshaderinc"
#include "lava.gdshaderinc"

uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float snow = 0.0;
uniform float inner_light = 0.5;

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 a = abs(n);
	vec2 q = a.y > a.x && a.y > a.z ? world.xz : (a.x > a.z ? world.zy : world.xy);
	vec3 soft = texture(noise_tex, q * 0.03 + world.y * 0.01).rgb;
	vec3 blobs = texture(noise_tex, q * 0.09).rgb;
	vec2 deep = plates(q * 0.2 + (soft.rg - 0.5) * 1.6 + VIEW.xy * 0.22);
	vec2 top = plates(q * 0.55 + (blobs.gb - 0.5) * 1.8 + 3.0);
	float veins = (1.0 - smoothstep(0.01, 0.06, deep.x)) * 0.45 + (1.0 - smoothstep(0.004, 0.02, top.x)) * 0.6 * smoothstep(0.4, 0.75, blobs.b);
	vec3 c = mix(vec3(0.01, 0.13, 0.36), vec3(0.1, 0.5, 0.78), clamp(deep.y * 0.4 + soft.g * 0.75, 0.0, 1.0));
	c = mix(c, vec3(0.8, 0.94, 1.0), clamp(veins, 0.0, 1.0));
	vec2 b = unpack_bump(texture(soil_normal, q * 0.11));
	vec3 bend = a.y > a.x && a.y > a.z ? vec3(b.x, 0.0, b.y) : (a.x > a.z ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0));
	vec3 nn = normalize(n + bend * 0.45);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	float white = snow * smoothstep(0.34, 0.6, n.y + (blobs.r - 0.5) * 0.5 + b.x * 0.2);
	c = mix(c, vec3(0.86, 0.92, 0.99), white);
	ALBEDO = c;
	EMISSION = (mix(vec3(0.01, 0.16, 0.42), vec3(0.08, 0.5, 0.75), soft.b) * inner_light + vec3(0.3, 0.7, 0.95) * rim * 0.35) * (1.0 - white);
	ROUGHNESS = mix(mix(0.12, 0.45, veins), 0.72, white);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nn, n, white * 0.6), 0.0)).xyz);
}
