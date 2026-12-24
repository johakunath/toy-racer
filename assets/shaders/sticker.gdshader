shader_type canvas_item;
// A sticker of the album. empty = 1: only its place is there, a pale shape with a dashed line.
// glitter = 1: a rainbow and little sparks wander over it.

uniform float empty : hint_range(0.0, 1.0) = 0.0;
uniform float glitter : hint_range(0.0, 1.0) = 0.0;
uniform vec4 place_color : source_color = vec4(0.905, 0.845, 0.70, 1.0);
uniform vec4 line_color : source_color = vec4(0.70, 0.585, 0.40, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 rainbow(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (empty > 0.5) {
		float inside = 1.0;
		for (int k = 0; k < 8; k++) {
			float a = 6.28318 * float(k) / 8.0;
			inside = min(inside, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * 0.016).a);
		}
		float edge = clamp(tex.a - inside, 0.0, 1.0);
		vec2 d = UV - 0.5;
		float dash = smoothstep(0.35, 0.45, abs(fract(atan(d.y, d.x) * 5.1) - 0.5) * 2.0);
		COLOR = vec4(mix(place_color.rgb, line_color.rgb, edge * dash), tex.a * mix(0.85, 1.0, edge));
	} else {
		if (glitter > 0.0) {
			float band = UV.x * 1.3 + UV.y * 0.9 + sin(UV.y * 9.0) * 0.05 - TIME * 0.16;
			vec3 shine = rainbow(band) * (0.55 + 0.45 * sin(band * 25.0));
			tex.rgb = mix(tex.rgb, 1.0 - (1.0 - tex.rgb) * (1.0 - shine * 0.55), glitter * 0.75);
			vec2 cell = floor(UV * 17.0);
			float when = fract(hash(cell) + TIME * (0.25 + 0.3 * hash(cell + 3.0)));
			vec2 mid = fract(UV * 17.0) - 0.5;
			float spark = step(0.78, hash(cell + 7.0)) * pow(max(0.0, 1.0 - abs(when - 0.5) * 6.0), 2.0);
			float cross = max(0.0, 1.0 - 26.0 * abs(mid.x * mid.y)) * max(0.0, 1.0 - 2.2 * length(mid));
			tex.rgb += vec3(1.0, 0.97, 0.85) * spark * cross * glitter * 1.4;
		}
		COLOR = tex;
	}
}
