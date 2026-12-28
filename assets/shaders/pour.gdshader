shader_type spatial;
// Water pouring from the tap (BathLife): clear in the middle, white streaks running down.
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void vertex() {
	float t = TIME * 6.0 + VERTEX.y * 1.4;
	VERTEX.xz *= 1.0 + 0.06 * sin(t) + 0.04 * sin(t * 1.7 + VERTEX.x * 4.0);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float streak = texture(noise_tex, vec2(UV.x * 1.0, UV.y * 0.25 - TIME * 0.9)).r;
	float fine = texture(noise_tex, vec2(UV.x * 3.0, UV.y * 0.6 - TIME * 1.4)).g;
	float white = smoothstep(0.5, 0.75, streak * 0.6 + fine * 0.5) + smoothstep(0.75, 1.0, UV.y) * 0.5;
	ALBEDO = mix(vec3(0.25, 0.72, 0.88), vec3(0.95, 1.0, 1.0), clamp(white + rim * 0.4, 0.0, 1.0));
	ALPHA = clamp(0.6 + white * 0.4 + rim * 0.3, 0.0, 0.96);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}
