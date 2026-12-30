shader_type spatial;
// The ground of the Baustelle (scripts/site/earth.gd): one flat mesh, lifted by a map of heights that
// changes while they dig. The colour tells how deep: brown on top, then red clay, then yellow sand
// stone. What lies on it comes from a second map: asphalt, grass, sand, freshly dug; asphalt and sand
// together are concrete.
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D paint : filter_linear, repeat_disable;
uniform float side = 96.0;
uniform float points = 129.0;
uniform sampler2D soil_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform float wetness;

varying vec2 at;
varying float high;

vec2 to_map(vec2 p) {
	return ((p / side + 0.5) * (points - 1.0) + 0.5) / points;
}

// Four looks with a smoothed offset: soft hills instead of the grid's facets.
float ground(vec2 p) {
	vec2 g = (p / side + 0.5) * (points - 1.0);
	vec2 f = fract(g);
	vec2 k = floor(g);
	vec2 w0 = (1.0 - f) * (1.0 - f) * 0.5;
	vec2 w2 = f * f * 0.5;
	vec2 w1 = 1.0 - w0 - w2;
	// Halfway between the smoothed and the true height, so that wheels and ground agree.
	float soft = 0.0;
	vec2 a = (k + vec2(0.5) + vec2(-1.0) + w1 / (w0 + w1)) / points;
	vec2 b = (k + vec2(0.5) + vec2(1.0)) / points;
	soft += textureLod(heights, vec2(a.x, a.y), 0.0).r * (w0.x + w1.x) * (w0.y + w1.y);
	soft += textureLod(heights, vec2(b.x, a.y), 0.0).r * w2.x * (w0.y + w1.y);
	soft += textureLod(heights, vec2(a.x, b.y), 0.0).r * (w0.x + w1.x) * w2.y;
	soft += textureLod(heights, vec2(b.x, b.y), 0.0).r * w2.x * w2.y;
	return soft;
}

void vertex() {
	at = VERTEX.xz;
	high = textureLod(heights, to_map(at), 0.0).r;
	VERTEX.y = high;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

vec3 slope_normal(vec2 p) {
	float e = side / (points - 1.0) * 0.75;
	float dx = textureLod(heights, to_map(p + vec2(e, 0.0)), 0.0).r - textureLod(heights, to_map(p - vec2(e, 0.0)), 0.0).r;
	float dz = textureLod(heights, to_map(p + vec2(0.0, e)), 0.0).r - textureLod(heights, to_map(p - vec2(0.0, e)), 0.0).r;
	return normalize(vec3(-dx, 2.0 * e, -dz));
}

void fragment() {
	vec3 n = slope_normal(at);
	vec4 top = texture(paint, to_map(at));
	float cloud = texture(noise_tex, at * 0.035).r;
	float grain = texture(noise_tex, at * 0.31).g;
	top = clamp(top + (grain - 0.5) * 0.5 * top * (1.0 - top) * 4.0, 0.0, 1.0);
	float concrete = smoothstep(0.35, 0.65, min(top.r, top.b));
	float asphalt = smoothstep(0.35, 0.65, top.r) * (1.0 - concrete);
	float sand = smoothstep(0.35, 0.65, top.b) * (1.0 - concrete);
	float grass = smoothstep(0.4, 0.6, top.g) * (1.0 - asphalt) * (1.0 - sand) * (1.0 - concrete);

	// Layers of earth, waving a little.
	float deep = -high + (cloud - 0.5) * 0.5 + (grain - 0.5) * 0.12;
	vec3 brown = mix(vec3(0.42, 0.215, 0.085), vec3(0.50, 0.275, 0.115), cloud);
	vec3 dug = vec3(0.27, 0.12, 0.045);
	vec3 clay = vec3(0.56, 0.17, 0.055);
	vec3 stone = vec3(0.72, 0.46, 0.15);
	vec3 earth = mix(brown, dug, top.a * 0.65);
	earth = mix(earth, clay, smoothstep(0.55, 0.75, deep));
	earth = mix(earth, stone, smoothstep(1.35, 1.55, deep));
	vec3 detail = texture(soil_detail, at * 0.22).rgb;
	vec3 color = earth * (0.45 + detail * 1.1);
	vec3 bump = texture(soil_normal, at * 0.22).rgb;
	float rough = 0.95;

	vec3 green = mix(vec3(0.10, 0.36, 0.03), vec3(0.19, 0.50, 0.05), cloud) * (0.5 + texture(grass_detail, at * 0.3).rgb);
	color = mix(color, green, grass);
	bump = mix(bump, texture(grass_normal, at * 0.3).rgb, grass);

	vec3 yellow = mix(vec3(0.88, 0.62, 0.27), vec3(0.95, 0.72, 0.36), grain) * (0.75 + 0.4 * detail.r);
	color = mix(color, yellow, sand);

	vec3 grey = vec3(0.10, 0.105, 0.125) * (0.5 + texture(asphalt_detail, at * 0.35).rgb);
	color = mix(color, grey, asphalt);
	bump = mix(bump, texture(asphalt_normal, at * 0.35).rgb, asphalt);

	vec3 cement = mix(vec3(0.46, 0.46, 0.45), vec3(0.58, 0.575, 0.55), cloud * 0.6 + grain * 0.4);
	color = mix(color, cement, concrete);
	bump = mix(bump, vec3(0.5, 0.5, 1.0), concrete * 0.8);
	rough = mix(rough, 0.55, max(concrete, asphalt * 0.6));

	vec2 b = (bump.xy * 2.0 - 1.0) * 0.9;
	n = normalize(n + vec3(b.x, 0.0, -b.y) * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = color * (1.0 - 0.3 * wetness);
	ROUGHNESS = mix(rough, 0.35, wetness * 0.8);
	SPECULAR = 0.35;
	// Dents are darker: the sky does not reach into them.
	AO = clamp(1.0 + min(high, 0.0) * 0.12, 0.6, 1.0);
}
