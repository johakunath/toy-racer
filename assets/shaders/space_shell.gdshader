shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// A ball round the camera that turns the sky into space: `dark` 0 = nothing to see, 1 = full of stars.
uniform float dark = 0.0;
uniform vec3 low : source_color = vec3(0.24, 0.20, 0.62);
uniform vec3 high : source_color = vec3(0.045, 0.035, 0.16);
varying vec3 dir;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

float stars(vec3 d, float scale, float size) {
	vec3 p = d * scale;
	vec3 cell = floor(p);
	vec3 r = hash3(cell);
	float far = length(fract(p) - 0.25 - 0.5 * r);
	float on = step(0.72, r.x);
	return on * smoothstep(size, 0.0, far) * (0.6 + 0.4 * sin(TIME * (1.5 + 3.0 * r.y) + r.z * 40.0));
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float up = smoothstep(-0.7, 0.75, d.y);
	vec3 color = mix(low, high, up);
	float haze = 0.5 + 0.5 * sin(d.x * 4.0 + sin(d.y * 5.0) * 1.4 + d.z * 3.0);
	color += vec3(0.20, 0.06, 0.26) * haze * haze * 0.5;
	color += vec3(1.0, 0.95, 0.8) * (stars(d, 26.0, 0.17) * 1.6 + stars(d, 48.0, 0.2) * 0.9);
	ALBEDO = color;
	ALPHA = clamp(dark * 1.35 - (1.0 - up) * 0.35 * (1.0 - dark), 0.0, 1.0);
}
