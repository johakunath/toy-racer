shader_type spatial;
// The picture in a PictureDoor: the other world, rippling like water, with a bright rim. A kart
// that comes close (0..1) makes bigger waves from where it will drive in.
render_mode unshaded, shadows_disabled, cull_back;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 crop = vec2(1.0);        // the part of the picture that is shown
uniform float close_by = 0.0;
uniform vec2 toward = vec2(0.0, -0.4); // metres from the middle

uniform float awake = 1.0;            // 0: asleep, a blue curtain with shut eyes; the picture opens out of the middle

varying vec2 at;                      // metres from the middle of the round top

void vertex() {
	at = VERTEX.xy;
}

// 1 on a line bent downward like a shut eye (or a smile).
float bow(vec2 p, float r, float wide) {
	float bend = smoothstep(wide, wide * 0.6, abs(length(p) - r)) * step(p.y, 0.0);
	return max(bend, smoothstep(wide, wide * 0.6, length(vec2(abs(p.x) - r, p.y))));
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
	color *= mix(1.05, 1.3, close_by);
	float breath = sin(TIME * 1.6) * 0.06;
	vec3 curtain = mix(vec3(0.10, 0.16, 0.45), vec3(0.14, 0.23, 0.58), smoothstep(-0.2, 0.2, sin(at.x * 5.0)));
	vec2 face = vec2(abs(at.x) - 1.45, at.y - 1.2 - breath);
	curtain = mix(curtain, vec3(1.0, 0.93, 0.7), max(bow(face, 0.8, 0.13), bow(vec2(at.x, at.y + 0.1 - breath), 0.6, 0.11)));
	curtain = mix(curtain, vec3(1.0, 0.45, 0.62), smoothstep(0.42, 0.34, length(vec2(abs(at.x) - 2.35, at.y - 0.05 - breath))) * 0.8);
	float hole = awake * 7.0 - length(at - vec2(0.0, 0.6));
	color = mix(curtain, color, smoothstep(-0.05, 0.05, hole));
	color += vec3(1.0, 0.9, 0.55) * smoothstep(0.35, 0.0, abs(hole)) * step(0.001, awake) * step(awake, 0.999);
	ALBEDO = mix(color, vec3(1.0, 0.93, 0.62) * 1.2, smoothstep(0.86, 1.0, COLOR.r) * (1.0 - awake) * 0.6);
}
