shader_type spatial;
// Far stars that twinkle (SpaceLife): cards that always face the camera; COLOR = tone, INSTANCE_CUSTOM.x = when.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

varying float beat;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	beat = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * (0.8 + 1.7 * fract(INSTANCE_CUSTOM.x * 7.3)) + INSTANCE_CUSTOM.x * 40.0), 2.0);
}

void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float r = length(q);
	float cross_light = max(0.0, 1.0 - (q.x + q.y) - 9.0 * q.x * q.y);
	ALBEDO = COLOR.rgb * (1.5 * cross_light + 1.6 * exp(-r * r * 38.0));
	ALPHA = clamp((cross_light + exp(-r * r * 20.0)) * beat * (1.0 - smoothstep(0.8, 1.0, r)), 0.0, 1.0);
}
