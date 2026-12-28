shader_type spatial;
// Pennants that stream in the wind (BeachLife). UV.x = 0 at the mast, 1 at the point.
// INSTANCE_CUSTOM.r = phase.
render_mode cull_disabled;

void vertex() {
	float t = TIME * 5.0 + INSTANCE_CUSTOM.r * 6.0;
	float a = UV.x * 7.0 - t;
	float loose = UV.x * (0.75 + 0.25 * sin(TIME * 0.7 + INSTANCE_CUSTOM.r * 3.0));
	VERTEX.z += loose * 0.34 * sin(a);
	VERTEX.y -= loose * 0.22 + loose * 0.07 * sin(a * 0.6 + 1.0);
	NORMAL = normalize(vec3(-loose * 0.8 * cos(a), 0.0, 1.0));
}

void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = mix(c, vec3(0.95), step(abs(UV.y - 0.5), 0.09) * step(UV.x, 0.86));
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.5;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
