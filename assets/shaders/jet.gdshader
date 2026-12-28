shader_type spatial;
// Boost flame of a kart (KartFx): an open cone, UV.y = 0 at the nozzle, 1 at the tip.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;

void vertex() {
	float flick = 0.86 + 0.14 * sin(TIME * 47.0 + MODEL_MATRIX[3].x * 3.0);
	VERTEX.z *= power * flick;
	VERTEX.xy *= 0.7 + 0.3 * power;
	VERTEX.xy += vec2(sin(TIME * 31.0 + UV.y * 7.0), cos(TIME * 27.0 + UV.y * 6.0)) * 0.03 * UV.y;
}

void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 0.5, UV.y * 0.25 - TIME * 1.7)).r;
	float tongue = texture(noise_tex, vec2(UV.x * 1.5, UV.y * 0.12 - TIME * 1.1)).g;
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float body = smoothstep(0.0, 0.75, facing) * (1.0 - smoothstep(0.1 + tongue * 0.5, 0.45 + tongue * 0.6, UV.y));
	float core = smoothstep(0.55, 1.0, facing) * (1.0 - smoothstep(0.05, 0.5, UV.y));
	vec3 c = mix(vec3(1.5, 0.42, 0.03), vec3(1.2, 0.09, 0.01), smoothstep(0.25, 0.9, UV.y + (n - 0.5) * 0.4));
	c += vec3(0.2, 0.7, 2.4) * core;
	ALBEDO = c;
	ALPHA = clamp(body * (0.45 + n * 0.6), 0.0, 1.0) * power;
}
