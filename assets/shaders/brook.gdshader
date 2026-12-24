shader_type spatial;
// A mountain brook with a waterfall (tools/track_alpine.gd). UV.x = across (0..1), UV.y = metres
// down the stream, COLOR.r = foam: 0 calm, 1 falling.
render_mode cull_disabled;
#include "water.gdshaderinc"

uniform vec3 water_color : source_color = vec3(0.05, 0.42, 0.5);
uniform vec3 shallow_color : source_color = vec3(0.35, 0.72, 0.7);

void fragment() {
	float fall = COLOR.r;
	float t = TIME;
	float a = UV.x * 5.0;
	float run = UV.y - t * mix(2.2, 8.0, fall);
	vec3 n1 = noise_d(vec2(a * 1.1, run * mix(0.55, 0.22, fall)));
	vec3 n2 = noise_d(vec2(a * 2.7 + 5.0, run * mix(1.3, 0.42, fall) + n1.x));
	float edge = min(UV.x, 1.0 - UV.x) * 2.0;
	float streak = n1.x * 0.6 + n2.x * 0.5;
	float foam = smoothstep(mix(0.42, -0.25, fall), mix(0.62, 0.35, fall), streak + (1.0 - smoothstep(0.0, 0.35, edge)) * 0.55);
	vec3 c = mix(water_color, shallow_color, clamp(0.4 + streak * 0.8 + fall * 0.5, 0.0, 1.0));
	c = mix(c, vec3(0.93, 0.97, 1.0), foam);
	vec2 slope = (n1.yz * 0.16 + n2.yz * 0.1) * (1.0 - foam * 0.6);
	ALBEDO = c;
	EMISSION = c * 0.06 * fall;
	ROUGHNESS = mix(0.08, 0.7, foam);
	SPECULAR = 0.55;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
}
