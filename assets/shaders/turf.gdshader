shader_type spatial;
// Short grass round the camera (TurfField): every tuft stands on a repeating tile that follows the
// view, so the same tufts serve the whole lawn. The turf map says where grass grows.
render_mode cull_disabled, world_vertex_coords;
#define USE_LAWN
#include "surface.gdshaderinc"

uniform sampler2D turf_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 map_origin;
uniform vec2 map_size = vec2(1.0);
uniform float height_range = 8.0;
uniform float ground_y = -0.18;
uniform float tile = 40.0;
uniform float hole = 0.0;       // the near layer covers this many metres: nothing grows there twice
uniform vec2 wind_dir = vec2(0.92, 0.4);
uniform float wind_speed = 1.3;

varying vec3 tint;
varying float tip;
varying vec3 up_normal;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - root;
	// The tile lies mostly in front of the camera.
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 dir = normalize(ahead.xz + vec2(1e-5));
	vec2 middle = cam + dir * tile * 0.4;
	vec2 at = middle + mod(root.xz - middle + tile * 0.5, tile) - tile * 0.5;
	vec3 info = textureLod(turf_map, (at - map_origin) / map_size, 0.0).rgb;
	vec2 inside = step(map_origin, at) * step(at, map_origin + map_size);
	float grow = step(0.62, info.g) * inside.x * inside.y;
	// Sink away at the tile's rim, and leave the near layer's ground to the near layer.
	float rim = max(abs(at.x - middle.x), abs(at.y - middle.y)) / (tile * 0.5);
	grow *= 1.0 - smoothstep(0.72, 0.98, rim);
	if (hole > 0.0) {
		vec2 near_mid = cam + dir * hole * 0.4;
		float r = max(abs(at.x - near_mid.x), abs(at.y - near_mid.y)) / (hole * 0.5);
		grow *= smoothstep(0.7, 0.95, r);
	}
	float tall = info.b;
	vec3 mid = textureLod(noise_tex, at * 0.09, 0.0).rgb;
	float height = mix(0.62, 2.1, tall) * (0.75 + 0.5 * mid.g);
	local *= grow;
	local.y *= height;
	local.xz *= mix(1.0, 1.35, tall);
	float t = TIME * wind_speed;
	vec2 wd = normalize(wind_dir);
	float gust = 0.5 + 0.5 * sin(dot(at, wd) * 0.16 - t);
	float flutter = sin(t * 2.8 + INSTANCE_CUSTOM.r * 6.28) * 0.35;
	local.xz += wd * (gust * gust + flutter * (0.3 + gust)) * 0.32 * UV.y * local.y;
	VERTEX = vec3(at.x, ground_y + info.r * height_range - 0.01, at.y) + local;
	tip = UV.y;
	tint = lawn_color(at) * (0.88 + 0.26 * INSTANCE_CUSTOM.g);
	// Single dry and very fresh blades.
	float odd = fract(INSTANCE_CUSTOM.b * 17.0 + UV.x * 0.37);
	tint = mix(tint, lawn_dry, step(0.93, odd) * 0.55);
	up_normal = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.72));
}

void fragment() {
	// Dark between the blades, bright and a little yellow where the sun shines through the tips.
	vec3 c = tint * mix(0.52, 1.22, tip * tip * 0.6 + tip * 0.4);
	c += vec3(0.05, 0.05, 0.0) * tip * tip;
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.4;
	AO = mix(0.6, 1.0, tip);
	NORMAL = normalize((VIEW_MATRIX * vec4(up_normal, 0.0)).xyz);
}
