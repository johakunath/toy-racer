shader_type spatial;
// Standing toy water without a shore (the flooded tunnel): turquoise, ripples that mirror the sky,
// light nets drifting over it. Opaque: what is under it stays a secret.

uniform vec3 color : source_color = vec3(0.10, 0.55, 0.78);
uniform vec3 bright : source_color = vec3(0.45, 0.86, 0.95);

varying vec2 world_xz;

#include "water.gdshaderinc"

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float t = TIME;
	vec2 p = world_xz * 0.9;
	vec3 n1 = noise_d(p + vec2(t * 0.35, t * 0.22));
	vec3 n2 = noise_d(p * 2.3 - vec2(t * 0.5, t * 0.3));
	vec2 slope = n1.yz * 0.16 + n2.yz * 0.09;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.y)), 0.0)).xyz);
	float net = 1.0 - abs(n1.x + n2.x * 0.5 - 0.75) * 5.0;
	ALBEDO = mix(color, bright, clamp(net, 0.0, 1.0) * 0.55);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
