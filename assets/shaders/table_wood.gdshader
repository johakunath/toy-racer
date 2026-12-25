shader_type canvas_item;
// The wooden table under the sticker album: planks from the grey grain of a wood picture.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 at = FRAGCOORD.xy * vec2(1.0 / 1500.0, 1.0 / 620.0) * (1920.0 * SCREEN_PIXEL_SIZE.x);
	float plank = floor(at.y * 2.2);
	float edge = abs(fract(at.y * 2.2) - 0.5) * 2.0;
	float tone = fract(sin(plank * 12.99) * 43758.5);
	float g = texture(grain, at + vec2(tone * 3.7, plank * 0.31)).g;
	vec3 wood = mix(vec3(0.50, 0.27, 0.12), vec3(0.80, 0.52, 0.28), clamp((g - 0.5) * 1.5 + 0.5 + (tone - 0.5) * 0.25, 0.0, 1.0));
	COLOR = vec4(wood * (1.0 - 0.5 * smoothstep(0.985, 1.0, edge)), 1.0);
}
