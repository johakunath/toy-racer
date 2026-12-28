shader_type spatial;
// Drops falling from the shower head (BathLife). INSTANCE_CUSTOM: x = when, y = how fast.
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform float fall = 26.0;

void vertex() {
	float u = fract(TIME * 0.9 * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x);
	VERTEX.y -= u * fall;
	VERTEX.xz += normalize(MODEL_MATRIX[3].xz - NODE_POSITION_WORLD.xz + vec2(0.001)) * u * 1.6;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = vec3(0.8, 0.95, 1.0);
	ALPHA = 0.42 + 0.4 * rim;
	ROUGHNESS = 0.05;
	EMISSION = vec3(0.12, 0.17, 0.2);
}
