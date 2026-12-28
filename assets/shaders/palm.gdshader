shader_type spatial;
// Palm leaves (BeachLife): COLOR = own colour, UV.y = 0 at the trunk to 1 at the tip, UV.x = phase.
render_mode cull_disabled;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.3 + at.x * 0.13 + at.z * 0.17;
	float gust = 0.5 + 0.5 * sin(t * 0.8);
	float bend = UV.y * (0.35 + gust);
	VERTEX.y += bend * 0.03 * sin(t * 2.1 + UV.x * 17.0);
	VERTEX.x += bend * 0.028 * sin(t * 1.6 + UV.x * 9.0);
	VERTEX.z += bend * 0.02 * sin(t * 1.9 + UV.x * 23.0);
}

void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	BACKLIGHT = ALBEDO * 0.8;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
