shader_type spatial;
render_mode cull_disabled;
// A knitted scarf that grows along its length: UV.y runs from its start (0) to its end (1), `grown`
// says how much of it is there; stripes in four colours, knitted loops all over.
uniform float grown = 0.0;
uniform float rows = 60.0;       // loops along the whole length, in tens
uniform vec3 a : source_color = vec3(0.93, 0.20, 0.17);
uniform vec3 b : source_color = vec3(1.0, 0.95, 0.86);
uniform vec3 c : source_color = vec3(1.0, 0.74, 0.12);
uniform vec3 d : source_color = vec3(0.20, 0.55, 0.92);

void fragment() {
	if (UV.y > grown) {
		discard;
	}
	float s = fract(UV.y * 9.0) * 4.0;
	vec3 color = s < 1.0 ? a : (s < 2.0 ? b : (s < 3.0 ? c : d));
	vec2 k = vec2(UV.x * 22.0, UV.y * rows * 10.0);
	float v = abs(fract(k.x) - 0.5);
	float loop = 0.5 + 0.5 * sin((k.y + v * 1.6) * 6.2831);
	float fade = clamp(1.0 - fwidth(k.y) * 1.4, 0.0, 1.0);
	float shade = mix(0.86, mix(0.62, 1.06, loop) * mix(0.8, 1.05, smoothstep(0.5, 0.2, v)), fade);
	ALBEDO = color * shade;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	RIM = 0.35;
	RIM_TINT = 0.7;
}
