shader_type spatial;
// The country round a track (Horizon): meadows, woods and fields on rolling hills, rock and snow on
// the mountains behind them. Fine detail fades into the haze. COLOR.r = share of mountain,
// COLOR.g = share of sand (behind a beach).
#define USE_LAWN
#include "surface.gdshaderinc"

uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 wood_dark : source_color = vec3(0.07, 0.27, 0.12);
uniform vec3 wood_light : source_color = vec3(0.24, 0.5, 0.17);
uniform vec3 rock_color : source_color = vec3(0.42, 0.43, 0.5);
uniform vec3 sand_color : source_color = vec3(0.92, 0.77, 0.5);
uniform float snow_line = 104.0;
global uniform float night;
uniform vec3 haze_near : source_color = vec3(0.62, 0.8, 0.9);
uniform vec3 haze_far : source_color = vec3(0.46, 0.66, 0.95);
uniform float haze = 0.0013;

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world.xz;
	vec3 n = normalize(world_n);
	vec3 big = texture(noise_tex, p * 0.0021).rgb;
	vec3 mid = texture(noise_tex, p * 0.011).rgb;
	vec3 fine = texture(noise_tex, p * 0.055).rgb;
	vec3 tex = texture(grass_detail, p * 0.09).rgb;
	vec3 c = lawn_color(p) * (0.9 + 0.35 * (tex.r - 0.5));
	// Woods: soft dark crowns with lit tops.
	float wood = (1.0 - COLOR.g) * smoothstep(0.5, 0.56, big.g * 0.72 + mid.g * 0.28 + (fine.g - 0.5) * 0.08);
	vec3 crowns = mix(wood_dark, wood_light, smoothstep(0.2, 0.95, fine.g * 0.4 + fine.b * 0.3 + mid.b * 0.3));
	c = mix(c, crowns, wood);
	vec2 bump = vec2(texture(noise_tex, p * 0.055 + vec2(0.004, 0.0)).g - fine.g, texture(noise_tex, p * 0.055 + vec2(0.0, 0.004)).g - fine.g);
	n = normalize(n - vec3(bump.x, 0.0, bump.y) * wood * 4.0);
	c = mix(c, sand_color * (0.86 + 0.3 * mid.r + 0.12 * tex.r), COLOR.g);
	float mountain = COLOR.r;
	if (mountain > 0.01) {
		vec3 rock = texture(rock_detail, vec2(p.x + p.y, world.y * 1.6) * 0.012).rgb;
		vec3 stone = rock_color * (0.35 + rock.r * 1.15);
		float ledge = smoothstep(0.62, 0.86, n.y + (rock.r - 0.5) * 0.3);
		vec3 m = mix(stone, mix(crowns, c, 0.4), ledge * (1.0 - smoothstep(snow_line * 0.45, snow_line * 0.8, world.y)));
		float snow = smoothstep(snow_line - 8.0, snow_line + 10.0, world.y + (rock.r - 0.5) * 60.0 + (n.y - 0.7) * 60.0);
		m = mix(m, vec3(0.9, 0.94, 1.0), snow);
		c = mix(c, m, mountain);
	}
	ALBEDO = c;
	// Its own air: blue with distance, so the mountains stay mountains.
	float away = length(world - CAMERA_POSITION_WORLD);
	FOG = vec4(mix(haze_near, haze_far, smoothstep(150.0, 600.0, away)) * mix(vec3(1.0), vec3(0.07, 0.1, 0.22), night), 1.0 - exp(-away * haze));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
