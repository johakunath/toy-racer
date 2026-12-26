shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// The little rainbow over the lawn sprinkler: always seen from the front, as real ones are.
uniform float strength = 0.3;

void vertex() {
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	to_eye.y = 0.0;
	vec3 z = normalize(to_eye + vec3(0.0001, 0.0, 0.0));
	mat4 turn = mat4(vec4(cross(vec3(0.0, 1.0, 0.0), z), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(z, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turn;
}

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float r = length(p);
	float band = (0.98 - r) / 0.2;
	float edge = smoothstep(0.0, 0.18, band) * smoothstep(1.0, 0.82, band);
	float fade = smoothstep(0.0, 0.35, p.y);
	ALBEDO = hue(clamp(band, 0.0, 1.0) * 0.78);
	ALPHA = edge * fade * strength;
}
