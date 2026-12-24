shader_type spatial;
// Concrete running down from the mixer's chute: a thick grey rope that bulges and folds.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void vertex() {
	float t = TIME * 7.0 + VERTEX.y * 3.4;
	VERTEX.xz *= 1.0 + 0.14 * sin(t) + 0.07 * sin(t * 1.9 + VERTEX.x * 5.0) + 0.5 * smoothstep(-0.36, -0.5, VERTEX.y);
}

void fragment() {
	float streak = texture(noise_tex, vec2(UV.x * 2.0, UV.y * 0.4 - TIME * 0.8)).r;
	ALBEDO = mix(vec3(0.26, 0.27, 0.29), vec3(0.42), streak);
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}
