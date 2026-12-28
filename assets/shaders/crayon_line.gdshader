shader_type spatial;
render_mode cull_disabled;
// A line of wax on the sheet ("Strecke malen"): what a kart with a crayon leaves behind it, and the
// ring round the start flag. UV.x across (metres), UV.y along (metres).
#include "surface.gdshaderinc"
#include "crayon.gdshaderinc"
global uniform float night;

uniform vec3 color : source_color = vec3(0.9, 0.2, 0.15);
uniform float half_width = 0.9;
uniform float glow = 0.0;
uniform float fade = 0.0;       // 1 = rubbed out

void fragment() {
	float a = abs(UV.x);
	float on = wax(vec2(UV.y, UV.x + 0.15 * sin(UV.y * 0.7)), 0.78 - fade * 1.1, 0.34);
	// Ragged edges, as wax has them.
	float edge = half_width - 0.22 * texture(noise_tex, vec2(UV.y * 0.11, sign(UV.x) * 0.3)).r;
	on *= smoothstep(edge, edge - 0.12, a);
	if (on < 0.45) {
		discard;
	}
	ALBEDO = color * (0.85 + 0.3 * texture(noise_tex, UV.yx * 0.4).b);
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
	EMISSION = color * (glow + night * 0.3);
}
