shader_type spatial;
render_mode cull_disabled;
// Corn (FarmLife): vertex colours, swaying in slow gusts, with light shining through the leaves.

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float gust = sin(TIME * 1.1 + at.x * 0.18 + at.z * 0.11) * 0.6 + sin(TIME * 2.7 + at.x * 0.7) * 0.25;
	float up = VERTEX.y * VERTEX.y * 0.018;
	vec3 push = (inverse(mat3(MODEL_MATRIX)) * vec3(1.0, 0.0, 0.35)) * gust * up;
	VERTEX += push;
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c));
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
