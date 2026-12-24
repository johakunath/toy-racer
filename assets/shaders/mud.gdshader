shader_type spatial;
render_mode cull_back;
// A coat of wet mud over whatever wears it (material_overlay): up to `level` metres above the ground
// of the scene, with drips and spots; `level` below zero = clean.
uniform float level = -1.0;
uniform float ground = 0.0;
uniform vec3 color : source_color = vec3(0.29, 0.17, 0.08);
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float around = world.x + world.z;
	float h = world.y - ground;
	float drip = noise(vec2(around * 2.2, h * 0.7)) * 0.9 + noise(vec2(around * 6.0, h * 1.5)) * 0.3;
	float spots = noise(vec2(around * 4.0 + 7.0, h * 4.0));
	float coat = step(h, level - 0.55 + drip) + step(0.80, spots) * step(h, level + 1.1);
	if (level < 0.0 || coat < 0.5) {
		discard;
	}
	ALBEDO = color * (0.75 + 0.5 * noise(vec2(around, h) * 9.0));
	ROUGHNESS = 0.28;
	SPECULAR = 0.6;
}
