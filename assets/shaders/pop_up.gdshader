shader_type spatial;
render_mode cull_disabled;
// Pictures cut out of paper that stand on the sheet: two of the same picture stuck through each
// other. `up` 0: they lie flat on the paper, 1: they stand. They sway in the wind and lean away from
// karts that rush past. COLOR.r of the mesh: 0 = first card, 1 = the one across.
global uniform float night;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float up = 1.0;
uniform float wind = 1.0;
uniform vec4 karts[6];          // xyz = place, w = speed (0: no kart)

varying float across;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float tall = length(MODEL_MATRIX[1].xyz);
	float own = fract(sin(dot(at.xz, vec2(12.99, 78.23))) * 43758.5);
	across = COLOR.r;
	// Every picture stands up a little later than its neighbour, with a small bounce.
	float t = clamp(up * 2.0 - own, 0.0, 1.0);
	float stand = clamp(1.0 - pow(1.0 - t, 3.0) * cos(t * 9.0), 0.0, 1.15);
	float lie = (1.0 - stand) * 1.5708;
	vec3 v = VERTEX;
	if (across > 0.5) {
		v *= vec3(1.0, stand, stand);
	}
	float c = cos(lie);
	float s = sin(lie);
	v = vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	float high = max(w.y - at.y, 0.0);
	vec2 lean = vec2(sin(TIME * 1.1 + own * 40.0), cos(TIME * 0.9 + own * 17.0)) * 0.035 * wind;
	for (int k = 0; k < 6; k++) {
		vec2 off = at.xz - karts[k].xz;
		float d = length(off);
		lean += off / max(d, 0.1) * smoothstep(9.0, 3.0, d) * min(karts[k].w * 0.035, 0.38);
	}
	w.xz += lean * high * stand;
	w.y += 0.03 + own * 0.01;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec4 c = texture(picture, UV);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	// Paper lets light through from behind.
	BACKLIGHT = c.rgb * 0.45;
	EMISSION = c.rgb * 0.05 * night;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
