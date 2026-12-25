shader_type spatial;
// The picture in a PictureDoor: the other world, rippling like water, with a bright rim. A kart
// that comes close (0..1) makes bigger waves from where it will drive in.
render_mode unshaded, shadows_disabled, cull_back;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 crop = vec2(1.0);        // the part of the picture that is shown
uniform float close_by = 0.0;
uniform vec2 toward = vec2(0.0, -0.4); // metres from the middle

varying vec2 at;                      // metres from the middle of the round top

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	vec2 from = at - toward;
	float d = length(from);
	float strength = mix(0.004, 0.02, close_by) * exp(-d * 0.18);
	float wave = sin(d * 3.2 - TIME * 4.0);
	vec2 drift = (texture(noise_tex, UV * 0.7 + vec2(TIME * 0.02, TIME * 0.015)).rg - 0.5) * 0.02;
	vec2 uv = (UV - 0.5) * crop * 0.94 + 0.5 + drift + normalize(from + 0.001) * wave * strength;
	vec3 color = texture(picture, uv).rgb;
	color += wave * strength * 9.0 * vec3(0.9, 1.0, 1.1);
	// The rim (COLOR.r = 1 at the edge) glows and glitters.
	float rim = smoothstep(0.35, 1.0, COLOR.r + (texture(noise_tex, UV * 2.0 - TIME * 0.05).r - 0.5) * 0.35);
	color = mix(color, vec3(1.0, 0.93, 0.62) * 1.5, rim * 0.85);
	ALBEDO = color * mix(1.05, 1.3, close_by);
}
