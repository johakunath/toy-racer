shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// A pale glow along the edges of the ghost in the time trial (scripts/race/ghost.gd).

uniform float share = 1.0;
uniform vec3 tint : source_color = vec3(0.72, 0.9, 1.0);

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = tint;
	ALPHA = (0.1 + 0.75 * edge) * share * (0.92 + 0.08 * sin(TIME * 3.0));
}
