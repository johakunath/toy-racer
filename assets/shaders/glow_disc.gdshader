shader_type spatial;
// Things made of light on the Sternenbahn (SpaceLife). UV.x = 0 at the rim .. 1 in the middle,
// UV.y = 0..1 round it. `kind`: 0 whirl in the star gate, 1 beam of a flying saucer.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.3, 0.8, 1.0);
uniform vec3 tint2 : source_color = vec3(1.0, 0.3, 0.8);
uniform int kind = 0;
uniform float strength = 1.0;

void fragment() {
	float r = 1.0 - UV.x;
	if (kind == 0) {
		float a = UV.y + 0.35 * r - TIME * 0.09;
		float arms = 0.5 + 0.5 * cos(a * 6.2832 * 4.0);
		float n = texture(noise_tex, vec2(a * 2.0, r * 0.7 - TIME * 0.12)).r;
		float light = smoothstep(0.25, 1.0, arms * 0.6 + n * 0.6) * smoothstep(0.1, 0.55, r) * (1.0 - smoothstep(0.94, 1.0, r));
		ALBEDO = mix(tint, tint2, 0.5 + 0.5 * sin(a * 6.2832 * 2.0)) * strength;
		// Fades when a camera comes close, so nobody drives into a bright wall.
		ALPHA = light * 0.5 * smoothstep(1.5, 9.0, length(VERTEX));
	} else {
		float stripes = 0.75 + 0.25 * sin(UV.x * 30.0 + TIME * 5.0);
		ALBEDO = tint * strength;
		ALPHA = (1.0 - UV.x) * 0.3 * stripes * pow(abs(dot(normalize(NORMAL), VIEW)), 1.5);
	}
}
