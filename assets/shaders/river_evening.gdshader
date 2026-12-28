shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled;
// Evening over the river picture behind the living room's glass wall: the same picture in dusk
// colours, a moon with its path on the water, stars, and light in the windows of the houses.
// `night` fades it in (RoomEvening). UV: the whole window wall; `picture` = bottom and height of
// the picture in it.

uniform sampler2D view : source_color, filter_linear_mipmap, repeat_disable;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec2 picture = vec2(0.2, 0.75);
uniform float aspect = 2.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

bool brick(vec3 c) {
	return c.r > 0.45 && c.r > c.g * 1.7 && c.r > c.b * 1.7;
}

void fragment() {
	float up = 1.0 - UV.y;
	vec2 at = vec2(UV.x, 1.0 - (up - picture.x) / picture.y);
	vec3 day = texture(view, clamp(at, vec2(0.001), vec2(0.999))).rgb;
	float grey = dot(day, vec3(0.3, 0.5, 0.2));
	// Dusk: blue shadows, a warm rim low in the sky.
	vec3 col = mix(vec3(grey), day, 0.45) * vec3(0.17, 0.2, 0.42);
	float is_sky = step(day.r * 1.05, day.b) * step(0.45, up);
	vec3 sky = mix(vec3(0.75, 0.36, 0.36), vec3(0.07, 0.09, 0.27), smoothstep(0.42, 0.72, up));
	col = mix(col, sky, is_sky * 0.85);
	// Houses: a light pixel with brick on both sides is a window.
	float d = 0.006;
	bool window = !brick(day) && grey > 0.35
		&& brick(texture(view, at + vec2(d, 0.0)).rgb) && brick(texture(view, at - vec2(d, 0.0)).rgb);
	if (window && hash(floor(at * vec2(90.0, 40.0))) > 0.35) {
		col = vec3(1.5, 0.98, 0.42);
	}
	// Moon, its light on the water, stars.
	vec2 p = vec2(UV.x * aspect, up);
	vec2 moon = vec2(0.63 * aspect, 0.86);
	float far = distance(p, moon);
	col += vec3(0.5, 0.55, 0.7) * exp(-far * 14.0) * 0.6;
	col = mix(col, vec3(1.4, 1.34, 1.1), smoothstep(0.052, 0.048, far));
	vec2 cell = floor(p * 26.0);
	vec2 off = vec2(hash(cell), hash(cell + 7.1)) * 0.6 + 0.2;
	float star = smoothstep(0.09, 0.02, distance(fract(p * 26.0), off)) * step(0.72, hash(cell + 3.3));
	col += vec3(1.0, 0.97, 0.85) * star * is_sky * smoothstep(0.55, 0.7, up) * (0.75 + 0.25 * sin(TIME * 2.0 + cell.x * 5.0 + cell.y));
	float water = step(up, 0.34) * smoothstep(0.05, 0.0, abs(p.x - moon.x) - 0.05 * (0.4 + 0.6 * sin(up * 260.0 + TIME * 1.4)));
	col += vec3(0.8, 0.78, 0.62) * water * 0.35;
	ALBEDO = col;
	ALPHA = night;
}
