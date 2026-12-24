shader_type spatial;
render_mode cull_disabled;
// Washing on a line: hangs from its top edge (UV2.y = 0) and waves more toward the bottom (1).
uniform float wind = 1.0;
varying float fold;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float low = UV2.y * UV2.y;
	float t = TIME * 1.7 + dot(at.xz, vec2(0.35, 0.21));
	float wave = sin(t + UV2.y * 2.2) * 0.55 + sin(t * 2.3 + VERTEX.x * 1.3) * 0.22;
	VERTEX.z += (wave + 0.5) * low * 1.9 * wind + sin(VERTEX.x * 2.4 + t) * 0.12 * (0.3 + UV2.y);
	VERTEX.y += low * wave * wave * 0.25;
	fold = cos(VERTEX.x * 2.4 + t) * (0.3 + UV2.y);
	NORMAL = normalize(vec3(-fold * 0.3, -wave * low * 0.5, 1.0));
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.93 + 0.07 * fold);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.45;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
