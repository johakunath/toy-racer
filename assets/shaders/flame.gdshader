shader_type spatial;
// A stylised flame on one upright card that always faces the camera (CampFire).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.0;

void vertex() {
	vec3 to_cam = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME + phase;
	float n = texture(noise_tex, vec2(UV.x * 0.35 + phase, UV.y * 0.3 + t * 0.55)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 0.7 - phase, UV.y * 0.6 + t * 0.9)).g;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 1.1 * y;
	float width = 0.62 * sqrt(max(y + 0.04, 0.0)) * pow(max(1.0 - y, 0.0), 0.75) * 1.9;
	float shape = width - abs(x) + (n2 - 0.55) * 0.55 * (0.3 + y);
	float body = smoothstep(0.0, 0.12, shape);
	float heart = smoothstep(0.16, 0.5, shape - y * 0.25);
	vec3 c = mix(vec3(1.5, 0.26, 0.03), vec3(2.2, 0.95, 0.12), smoothstep(0.03, 0.26, shape - y * 0.12));
	c = mix(c, vec3(2.8, 2.2, 1.0), heart);
	ALBEDO = c;
	ALPHA = body * smoothstep(0.0, 0.08, y) * 0.95;
}
