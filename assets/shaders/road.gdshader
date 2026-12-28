shader_type spatial;
// The whole road of a round track (one mesh, tools/build_round_track.gd). Vertex colour = toy
// colour (sRGB), UV = metres (across from the centre line, along from the start), UV2.x = what
// it is made of (the MAT_ numbers in the builder):
//   0 asphalt  1 wooden planks  2 cushion fabric  3 toy plastic  4 printed play rug  5 garland
//   10 painted line  11 kerb  12 barrier (UV.x runs 0..1 round its profile)  13 grass bank
//   14 wood of decks and legs  15 sign  16 fabric side  17 plain plastic
//   18 log (UV.x 0..1 round it)  19 trodden earth (Waldkurs, tools/tile_road.gd)
//   20 playground rubber  21 sand track  22 damp packed sand (castle walls, UV = metres)
//   23 lava rock with glowing cracks (Dino-Vulkan)  24 rainbow of glowing glass (Sternenbahn)
//   25 neon tube (UV.x 0..1 round it)  26 wet glass mosaic  27 terry towel  28 enamel of the bathtub
//   29 bath sponge  30 quilted toilet paper (Piratenbad)
//   31 field track with straw  32 rolls of straw (Kurvenkurs)
//   33 groomed snow  34 ice  35 snow wall  36 cobbles  37 stone wall (Bergab-Abenteuer)
//   38 road scribbled with wax  39 wax crayons laid end to end  40 folded card  41 wax line (DrawnTrack)
#define USE_LAWN
#include "surface.gdshaderinc"
#include "lava.gdshaderinc"
#include "crayon.gdshaderinc"

global uniform float wetness;
global uniform float night;

uniform sampler2D asphalt_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying vec3 world_n;
varying flat float kind;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c));
}

// Metres of road that are there already ("Strecke malen" unrolls the road along his line).
instance uniform float unrolled = 100000.0;

void vertex() {
	if (UV.y > unrolled) {
		VERTEX.y -= 14.0;   // still under the paper
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	kind = UV2.x;
}

// Soft bell curve, 1 at x = 0.
float bell(float x, float w) {
	return exp(-x * x / (w * w));
}

float hash_c(float x) {
	return fract(sin(x * 91.17) * 43758.5453);
}

float dice(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

// Loose straw on the ground: thin golden blades.
vec4 straw_litter(vec2 p, float much) {
	vec4 found = vec4(0.0);
	for (int layer = 0; layer < 3; layer++) {
		vec2 q = turn(p, 0.4 + float(layer) * 0.9) * (3.0 + float(layer)) + float(layer) * 9.7;
		vec2 cell = floor(q);
		float h = dice(cell);
		if (h > much) {
			continue;
		}
		float g = dice(cell + 31.7);
		vec2 f = turn(fract(q) - 0.5, g * 6.28);
		float blade = step(abs(f.x), 0.4) * smoothstep(0.045, 0.02, abs(f.y + 0.1 * f.x * f.x));
		if (blade > found.a) {
			found = vec4(mix(vec3(0.78, 0.55, 0.17), vec3(0.95, 0.76, 0.36), dice(cell + 7.3)), blade);
		}
	}
	return found;
}

// Rings of raindrops on standing water: the slope of the surface at p.
vec2 drops(vec2 p, float scale, float seed) {
	vec2 q = p * scale;
	vec2 cell = floor(q);
	float beat = TIME * 1.5 + dice(cell + seed);
	vec2 spot = 0.3 + 0.4 * vec2(dice(cell + floor(beat) * 1.7 + seed), dice(cell + floor(beat) * 2.3 + 9.0 + seed));
	vec2 f = fract(q) - spot;
	float away = length(f);
	float t = fract(beat);
	float ring = sin((away - t * 0.42) * 46.0) * smoothstep(0.1, 0.0, abs(away - t * 0.42)) * (1.0 - t);
	return f / max(away, 0.01) * ring;
}

void fragment() {
	int mat = int(kind + 0.5);
	vec3 base = to_linear(COLOR.rgb);
	vec3 n = normalize(world_n);
	if (!FRONT_FACING) {
		n = -n;
	}
	float across = UV.x;
	float along = UV.y;
	vec2 p = world.xz;
	vec3 patches = texture(noise_tex, p * 0.021).rgb;
	float rough = 0.6;
	float spec = 0.5;
	float ao = 1.0;
	float coat = 0.0;
	vec3 glow = vec3(0.0);

	// Directions on the surface: across the road and along it (world space).
	vec3 dpx = dFdx(world);
	vec3 dpy = dFdy(world);
	vec2 dux = dFdx(UV);
	vec2 duy = dFdy(UV);
	vec3 t_across = dpx * duy.y - dpy * dux.y;
	vec3 t_along = dpy * dux.x - dpx * duy.x;
	float sign_uv = sign(dux.x * duy.y - duy.x * dux.y);
	t_across = normalize(t_across * sign_uv + vec3(1e-6));
	t_along = normalize(t_along * sign_uv + vec3(1e-6));

	if (mat == 0 || mat == 10 || mat == 11) {
		vec3 fine = texture(asphalt_detail, p * 0.55).rgb;
		vec3 wide = texture(asphalt_detail, turn(p, 0.9) * 0.13).rgb;
		vec2 b = unpack_bump(texture(asphalt_normal, p * 0.55));
		float a = abs(across);
		// Rubber where everybody drives: two soft wheel tracks and single dark skid lines.
		float streak = texture(noise_tex, vec2(across * 0.33, along * 0.006)).b;
		float streak2 = texture(noise_tex, vec2(across * 0.9 + 0.3, along * 0.011)).g;
		float tracks = bell(a - 0.62, 0.5) * (0.35 + 0.65 * patches.r);
		float skids = smoothstep(0.78, 0.98, streak2) * smoothstep(0.35, 0.8, patches.g) * (1.0 - smoothstep(1.6, 2.6, a));
		float rubber = clamp(tracks * 0.42 + tracks * (streak - 0.5) * 0.5 + skids * 0.4, 0.0, 0.75);
		if (mat == 0) {
			float light = 1.0 + (fine.r - 0.5) * 1.35 + (wide.r - 0.5) * 0.9 + (patches.r - 0.5) * 0.22;
			base *= light;
			base *= 1.0 - rubber * 0.72;
			// Dust and light sand blown to the edges.
			float dust = smoothstep(1.9, 3.0, a) * (0.25 + 0.75 * patches.g);
			base = mix(base, vec3(0.42, 0.37, 0.30) * light, dust * 0.2);
			rough = mix(0.62, 0.98, fine.g) - rubber * 0.18;
			n = bump_ground(n, b, 0.95 * (1.0 - rubber * 0.5));
			spec = 0.4;
			ao = mix(0.7, 1.0, fine.b);
		} else if (mat == 10) {
			// Road paint, worn off where the stones stick out and where tyres roll.
			float worn = smoothstep(0.52, 0.8, fine.b * 0.55 + patches.b * 0.3 + patches.g * 0.35);
			base = mix(base * (0.93 + (fine.r - 0.5) * 0.4), vec3(0.11, 0.115, 0.15), worn * 0.55);
			base *= 1.0 - rubber * 0.35;
			rough = 0.6;
			n = bump_ground(n, b, 0.5);
		} else {
			// Kerb blocks: painted concrete, a little domed, dark joints, scuffed by tyres.
			float block = fract(along / 1.5);
			float joint = smoothstep(0.0, 0.02, block) * smoothstep(0.0, 0.02, 1.0 - block);
			float chip = smoothstep(0.86, 0.95, fine.b * 0.45 + patches.b * 0.65);
			base *= 0.96 + (fine.r - 0.5) * 0.35;
			base = mix(base, vec3(0.36, 0.35, 0.34) * (0.7 + 0.6 * fine.r), chip * 0.6);
			float scuff = smoothstep(0.62, 0.95, texture(noise_tex, vec2(across * 0.8, along * 0.03)).g) * smoothstep(0.3, 0.7, patches.r);
			base *= 1.0 - scuff * 0.35;
			base *= mix(0.3, 1.0, joint);
			n = normalize(n + t_along * (block - 0.5) * 0.28);
			n = bump_ground(n, b, 0.3);
			rough = 0.42 + 0.25 * fine.g;
			coat = 0.25;
		}
		// Shade in the corner under the barrier.
		ao *= mix(1.0, 0.45, smoothstep(3.25, 3.65, a) * step(float(mat), 11.5));
	} else if (mat == 1 || mat == 14) {
		// Planks along the road: grain, a tone per plank, dark gaps between the boards.
		float w = 0.75;
		float plank = floor(across / w + 100.0);
		float cut = fract(sin(plank * 12.9898) * 43758.5453);
		float board = floor(along / 6.0 + cut);
		float tone = fract(sin(plank * 78.233 + board * 37.719) * 43758.5453);
		vec2 q = mat == 1 ? vec2(along * 0.24 + tone * 3.0, across * 0.24 + tone) : vec2(world.y * 0.4 + p.x * 0.3, p.y * 0.3);
		vec3 grain = texture(wood_detail, q).rgb;
		vec2 b = unpack_bump(texture(wood_normal, q));
		base *= 1.0 + (grain.r - 0.5) * 1.6;
		if (mat == 1) {
			base *= 0.82 + 0.36 * tone;
			float edge = min(fract(across / w), 1.0 - fract(across / w)) * w;
			float end = min(fract(along / 6.0 + cut), 1.0 - fract(along / 6.0 + cut)) * 6.0;
			float gap = smoothstep(0.012, 0.035, edge) * smoothstep(0.01, 0.03, end);
			base *= mix(0.22, 1.0, gap);
			base *= 1.0 - 0.2 * bell(abs(across) - 0.62, 0.45) * patches.r;
			n = normalize(n + (t_along * b.x + t_across * b.y) * 0.55);
			ao *= mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
		}
		rough = mix(0.38, 0.72, grain.g);
		coat = 0.15;
	} else if (mat == 2 || mat == 4 || mat == 16) {
		vec2 q = mat == 16 ? vec2(along, world.y) : vec2(along, across);
		q *= mat == 4 ? 0.8 : 0.55;
		vec3 weave = texture(fabric_detail, q).rgb;
		vec2 b = unpack_bump(texture(fabric_normal, q));
		base *= 1.0 + (weave.r - 0.5) * 0.9 + (patches.g - 0.5) * 0.22;
		n = normalize(n + (t_along * b.x + t_across * b.y) * 0.8);
		rough = 0.95;
		spec = 0.25;
		ao = mix(0.75, 1.0, weave.b);
		if (mat != 16) {
			ao *= mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
		}
	} else if (mat == 13) {
		vec3 fine = texture(grass_detail, p * 0.32).rgb;
		base = lawn_color(p) * (1.0 + (fine.r - 0.5) * 1.2) * 0.92;
		n = bump_ground(n, unpack_bump(texture(grass_normal, p * 0.32)), 0.8);
		rough = 0.95;
		spec = 0.2;
	} else if (mat == 12) {
		// Barrier: glossy plastic tubes, 3 m each, plugged together with white collars.
		float part = fract(along / 3.0);
		float to_joint = min(part, 1.0 - part) * 3.0;
		float collar = 1.0 - smoothstep(0.2, 0.212, to_joint);
		float groove = 1.0 - smoothstep(0.0, 0.022, to_joint);
		float rim = 1.0 - smoothstep(0.0, 0.03, abs(to_joint - 0.212));
		base = mix(base, vec3(0.87, 0.88, 0.92), collar);
		base *= 1.0 - groove * 0.75;
		base *= 1.0 - rim * 0.3;
		n = normalize(n + t_along * rim * sign(part - 0.5) * 0.5);
		// Rubber marks where karts lean on it.
		float marks = smoothstep(0.7, 0.95, texture(noise_tex, vec2(across * 0.6, along * 0.02)).g) * (1.0 - smoothstep(0.1, 0.45, across));
		base *= 1.0 - marks * 0.45;
		vec3 fine = texture(asphalt_detail, vec2(along, across * 0.6) * 0.8).rgb;
		rough = 0.24 + 0.16 * fine.g + marks * 0.3;
		coat = 0.8;
		ao = mix(0.45, 1.0, smoothstep(0.0, 0.22, across));
	} else if (mat == 19 || mat == 31) {
		// Trodden earth: two smooth tracks, stones and crumbs between and beside them, fallen leaves
		// blown to the edges.
		vec3 fine = texture(soil_detail, p * 0.75).rgb;
		vec3 wide = texture(soil_detail, turn(p, 0.8) * 0.12).rgb;
		vec2 b = unpack_bump(texture(soil_normal, p * 0.75));
		float a = abs(across);
		float wob = (texture(noise_tex, vec2(along * 0.012, 0.3)).r - 0.5) * 0.5;
		float tracks = max(bell(across - 0.95 - wob, 0.42), bell(across + 0.95 - wob, 0.42)) * (0.6 + 0.4 * patches.r);
		base *= 1.0 + (fine.r - 0.5) * mix(1.5, 0.6, tracks) + (wide.r - 0.5) * 0.55 + (patches.g - 0.5) * 0.4;
		base = mix(base, base * vec3(1.2, 1.16, 1.08), tracks);
		float damp = smoothstep(0.62, 0.85, patches.b);
		base *= 1.0 - damp * 0.32;
		// Grass creeps in at the edges and in the middle.
		float weeds = smoothstep(0.55, 0.8, fine.b * 0.5 + patches.r * 0.35 + smoothstep(2.1, 2.9, a) * 0.42 + bell(across, 0.3) * 0.16);
		vec3 grass = texture(grass_detail, p * 0.32).rgb;
		base = mix(base, lawn_color(p) * (0.75 + grass.r * 0.5), weeds * 0.75);
		n = bump_ground(n, b, mix(0.75, 0.3, tracks));
		rough = mix(0.92, 0.75, damp);
		spec = 0.25;
		ao = mix(0.65, 1.0, fine.b) * mix(1.0, 0.6, smoothstep(2.6, 2.85, a));
		vec4 leaf = mat == 31 ? straw_litter(p, (0.1 + 0.45 * smoothstep(1.2, 2.8, a)) * (0.35 + patches.g)) : leaf_litter(p, (0.03 + 0.4 * smoothstep(1.5, 2.9, a)) * (0.3 + patches.g));
		base = mix(base, leaf.rgb, leaf.a);
	} else if (mat == 32) {
		// Rolls of pressed straw laid end to end, 2.4 m each, tied with red twine.
		float part = fract(along / 2.4) * 2.4;
		float roll = floor(along / 2.4);
		float to_joint = min(part, 2.4 - part);
		float fine = texture(noise_tex, vec2(across * 3.1 + roll * 0.37, along * 0.12)).r;
		float thin = texture(noise_tex, vec2(across * 9.0 + roll * 0.61, along * 0.4 + across)).g;
		float tone = fract(sin(roll * 12.9898) * 43758.5453);
		base *= (0.86 + 0.2 * tone) * (0.62 + 0.5 * fine + 0.36 * thin);
		base = mix(base, base * vec3(0.8, 0.95, 0.6), 0.35 * patches.r);
		n = normalize(n + t_across * (thin - 0.5) * 1.1 + t_along * (fine - 0.5) * 0.35);
		float twine = 1.0 - smoothstep(0.035, 0.05, abs(to_joint - 0.6));
		base = mix(base, vec3(0.55, 0.04, 0.02), twine);
		base *= 1.0 - 0.75 * (1.0 - smoothstep(0.0, 0.09, to_joint));
		rough = 0.9;
		spec = 0.2;
		ao = mix(0.5, 1.0, smoothstep(0.0, 0.25, across)) * mix(0.75, 1.0, fine);
	} else if (mat == 18) {
		// Logs laid end to end, 3 m each, with pale sawn ends.
		float part = fract(along / 3.0);
		float tone = fract(sin(floor(along / 3.0) * 12.9898 + floor(p.x * 0.05)) * 43758.5453);
		float to_joint = min(part, 1.0 - part) * 3.0;
		vec2 q = vec2(across * 0.5 + tone, along * 0.42);
		vec3 fine = texture(bark_detail, q).rgb;
		vec2 b = unpack_bump(texture(bark_normal, q));
		base *= (0.8 + 0.4 * tone) * (1.0 + (fine.r - 0.5) * 1.7);
		n = normalize(n + (t_across * b.x + t_along * b.y) * 0.9);
		float sawn = 1.0 - smoothstep(0.07, 0.085, to_joint);
		base = mix(base, vec3(0.75, 0.5, 0.25) * (0.8 + 0.3 * fine.r), sawn);
		base *= 1.0 - 0.8 * (1.0 - smoothstep(0.0, 0.03, to_joint));
		// Moss on top.
		float moss = smoothstep(0.55, 0.75, fine.b * 0.35 + patches.g * 0.55 + world_n.y * 0.18) * (1.0 - sawn);
		base = mix(base, vec3(0.16, 0.3, 0.05) * (0.7 + fine.r), moss * 0.7);
		rough = 0.88;
		spec = 0.3;
		ao = mix(0.5, 1.0, smoothstep(0.0, 0.25, across)) * mix(0.7, 1.0, fine.b);
	} else if (mat == 20) {
		// Soft playground floor, with a trace of tyre rubber where everybody drives.
		vec3 fine = texture(asphalt_detail, p * 0.5).rgb;
		base = rubber_granules(p, base) * (1.0 + (patches.r - 0.5) * 0.22);
		float track = bell(abs(across) - 0.62, 0.5) * (0.35 + 0.65 * patches.g);
		base *= 1.0 - track * 0.24;
		n = bump_ground(n, unpack_bump(texture(asphalt_normal, p * 0.5)), 0.45);
		rough = 0.85 - track * 0.1;
		spec = 0.35;
		ao = mix(0.8, 1.0, fine.b) * mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 21 || mat == 22) {
		vec2 q = mat == 21 ? p : UV;
		vec3 fine = texture(asphalt_detail, q * 0.9).rgb;
		vec3 wide = texture(soil_detail, turn(q, 0.7) * 0.1).rgb;
		vec3 waves = sand_ripples(p, mat == 21 ? smoothstep(1.2, 2.6, abs(across)) : 0.0);
		base *= waves.x * (1.0 + (fine.r - 0.5) * 0.5 + (wide.r - 0.5) * 0.35 + (patches.r - 0.5) * 0.18);
		if (mat == 21) {
			// Two pressed wheel tracks, darker and damp, with a tread pattern.
			float wob = (texture(noise_tex, vec2(along * 0.012, 0.3)).r - 0.5) * 0.4;
			float lane = max(bell(across - 0.95 - wob, 0.4), bell(across + 0.95 - wob, 0.4));
			float near_by = 1.0 / (1.0 + fwidth(along) * 12.0);
			float tread = smoothstep(0.1, 0.5, sin(along * 13.0 + abs(fract(across * 2.6) - 0.5) * 7.0)) * near_by;
			base *= 1.0 - lane * (0.2 + 0.14 * tread);
			n = normalize(n + (t_across * waves.y + t_along * waves.z) * 0.3);
			n = bump_ground(n, unpack_bump(texture(asphalt_normal, p * 0.9)), 0.4);
			ao = mix(1.0, 0.65, smoothstep(3.1, 3.6, abs(across)));
		} else {
			vec2 b = unpack_bump(texture(asphalt_normal, q * 0.9)) + unpack_bump(texture(soil_normal, q * 0.22)) * 0.8;
			n = normalize(n + (t_across * b.x + t_along * b.y) * 0.4);
		}
		rough = 0.95;
		spec = 0.3;
	} else if (mat == 23) {
		// Plates of black lava rock, worn smooth in the middle; it still glows between them outside.
		vec3 fine = texture(asphalt_detail, p * 0.5).rgb;
		vec3 wide = texture(soil_detail, turn(p, 0.7) * 0.12).rgb;
		vec2 cell = plates(p * 0.62 + (patches.rg - 0.5) * 1.4);
		float crack = 1.0 - smoothstep(0.02, 0.09, cell.x);
		base *= (0.72 + 0.5 * cell.y) * (1.0 + (fine.r - 0.5) * 0.8 + (wide.r - 0.5) * 0.5);
		base *= 1.0 - crack * 0.75;
		float track = max(bell(across - 0.95, 0.45), bell(across + 0.95, 0.45));
		base = mix(base, base * 1.35 + 0.012, track * 0.6);
		float outer = smoothstep(1.3, 2.7, abs(across) + (patches.b - 0.5) * 1.6);
		glow = heat(0.5 + 0.22 * sin(TIME * 0.9 + cell.y * 6.28)) * crack * outer * 2.6;
		n = bump_ground(n, unpack_bump(texture(asphalt_normal, p * 0.5)) + unpack_bump(texture(soil_normal, p * 0.2)), 0.5);
		rough = 0.86;
		spec = 0.35;
		ao = mix(0.75, 1.0, fine.b) * mix(1.0, 0.6, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 24) {
		// Six bands of glass lit from below; light runs along them, glitter twinkles inside.
		float t = clamp(across / 6.9 + 0.5, 0.0, 0.9999) * 6.0;
		int band = int(t);
		vec3 hues[6] = {vec3(1.0, 0.045, 0.07), vec3(1.0, 0.24, 0.0), vec3(1.0, 0.66, 0.01), vec3(0.03, 0.62, 0.12), vec3(0.01, 0.3, 1.0), vec3(0.36, 0.05, 0.95)};
		vec3 hue = hues[band];
		float edge = min(fract(t), 1.0 - fract(t)) * 1.15;
		float px = max(fwidth(across), 0.004);
		float seam = 1.0 - smoothstep(0.025, 0.025 + px * 1.5, edge);
		float tile = fract(along / 3.0) * 3.0;
		float cut = 1.0 - smoothstep(0.02, 0.02 + fwidth(along) * 1.5, min(tile, 3.0 - tile));
		// Waves of light that run ahead, each band a little later than its neighbour.
		float run = fract((along - TIME * 9.0) / 27.0 + float(band) * 0.045);
		float wave = smoothstep(0.55, 0.95, run) * (1.0 - smoothstep(0.95, 1.0, run));
		float shine = 0.2 + 0.42 * wave + 0.06 * patches.r;
		// Glitter: a few cells hold a small star that comes and goes.
		vec2 g = vec2(across, along) * 1.7;
		vec2 id = floor(g);
		vec2 h = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)))) * 43758.5453);
		vec2 q = abs(fract(g) - 0.25 - 0.5 * h);
		float star = max(0.0, 1.0 - (q.x + q.y) * 7.0 - 26.0 * q.x * q.y) * step(0.62, h.x);
		star *= pow(0.5 + 0.5 * sin(TIME * (1.2 + 2.0 * h.y) + h.x * 40.0), 3.0) / (1.0 + fwidth(along) * 14.0);
		base = hue * 0.3;
		glow = hue * shine * (1.0 - 0.6 * cut) + vec3(0.9, 0.95, 1.0) * star * 1.5;
		glow = mix(glow, vec3(1.0, 0.97, 0.9) * 0.45, seam * 0.6);
		rough = 0.34;
		spec = 0.35;
		coat = 0.12;
		ao = mix(1.0, 0.7, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 25) {
		// A neon tube in 6 m pieces; small lights chase each other along it.
		float part = fract(along / 6.0) * 6.0;
		float to_joint = min(part, 6.0 - part);
		float collar = 1.0 - smoothstep(0.16, 0.18, to_joint);
		float chase = smoothstep(0.7, 1.0, fract((along - TIME * 9.0) / 9.0));
		glow = base * (0.4 + 0.9 * chase) * (1.0 - collar) * mix(0.35, 1.0, smoothstep(0.0, 0.3, across));
		base = mix(base * 0.2, vec3(0.6, 0.62, 0.75), collar);
		rough = 0.2;
		coat = 0.8;
	} else if (mat == 26) {
		// Glass mosaic, 0.5 m stones in three blues with pale grout, wet in patches.
		vec2 q = vec2(across, along) / 0.5;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float px = fwidth(q.x) + fwidth(q.y);
		float far = smoothstep(0.25, 0.9, px);
		vec2 e = min(f, 1.0 - f);
		float stone = mix(smoothstep(0.035, 0.06 + px * 0.5, min(e.x, e.y)), 0.86, far);
		float tone = dice(id);
		vec3 tint = base * mix(0.72, 1.4, tone);
		tint = mix(tint, vec3(0.02, 0.42, 0.55), step(0.86, dice(id + 7.3)) * 0.75);
		tint = mix(tint, base * 1.05, far);
		// Every nine metres a wave of light stones runs across the road.
		float wave = abs(fract((id.y * 0.5 + floor(1.6 * sin(id.x * 0.75) + 0.5)) / 9.0) - 0.5) * 9.0;
		tint = mix(tint, vec3(0.2, 0.62, 0.78), (1.0 - smoothstep(0.24, 0.26 + px * 0.3, wave)) * 0.6);
		base = mix(vec3(0.3, 0.42, 0.5), tint, stone);
		float wet = smoothstep(0.5, 0.72, patches.r * 0.7 + patches.b * 0.35);
		base *= 1.0 - 0.18 * wet;
		vec2 lean = (vec2(dice(id + 3.1), dice(id + 5.7)) - 0.5) * 0.09 * (1.0 - far);
		vec2 round_edge = (f - 0.5) * smoothstep(0.32, 0.5, abs(f - 0.5)) * 0.5 * (1.0 - far);
		n = normalize(n + (t_across * (lean.x + round_edge.x) + t_along * (lean.y + round_edge.y)) * (1.0 - 0.6 * wet));
		rough = mix(0.85, mix(0.34, 0.12, wet), stone);
		coat = 0.3 * stone;
		spec = 0.45;
		ao = mix(1.0, 0.55, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 27) {
		// Terry towel: rows of small loops, broad stripes, a woven border every 12 m.
		vec3 weave = texture(fabric_detail, vec2(along, across) * 0.7).rgb;
		vec3 fluff = texture(asphalt_detail, vec2(across, along) * 1.1).rgb;
		vec2 b = unpack_bump(texture(asphalt_normal, vec2(across, along) * 1.1));
		float stripe = smoothstep(0.48, 0.5, abs(fract(along / 6.0) - 0.5) * 2.0);
		base = mix(base, base * 0.45 + vec3(0.5, 0.47, 0.42), stripe * 0.85);
		float border = 1.0 - smoothstep(0.3, 0.32, abs(fract(along / 12.0 + 0.5) - 0.5) * 12.0);
		float loops = 0.5 + 0.5 * sin(along * 28.0 + sin(across * 21.0) * 1.2);
		loops = mix(loops, 0.5, smoothstep(0.03, 0.12, fwidth(along)));
		base *= mix(0.74 + 0.3 * loops + (fluff.r - 0.5) * 0.9, 0.95 + (weave.r - 0.5) * 0.8, border);
		n = normalize(n + (t_across * b.x + t_along * (b.y + (loops - 0.5) * 0.5)) * mix(0.9, 0.2, border));
		float pressed = bell(abs(across) - 0.75, 0.5);
		base *= 1.0 - 0.14 * pressed;
		rough = 0.98;
		spec = 0.2;
		ao = mix(0.7, 1.0, fluff.b) * mix(1.0, 0.55, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 28) {
		// Enamel with a film of water: drops, and thin runs between them.
		vec2 q = vec2(across, along) * 1.3;
		vec2 id = floor(q);
		vec2 at = vec2(dice(id), dice(id + 9.1)) * 0.6 + 0.2;
		float size = 0.08 + 0.2 * dice(id + 4.4);
		vec2 d = fract(q) - at;
		float r = length(d) / size;
		float drop = (1.0 - smoothstep(0.85, 1.0, r)) * step(0.42, dice(id + 2.2)) / (1.0 + fwidth(along) * 9.0);
		n = normalize(n + (t_across * d.x + t_along * d.y) / size * drop * 0.7);
		base *= 1.0 + (patches.r - 0.5) * 0.16;
		base = mix(base, base * 1.18 + 0.03, drop * (0.4 + 0.6 * clamp(-d.y / size, 0.0, 1.0)));
		// Joined panels, so the speed shows.
		float part = fract(along / 6.0) * 6.0;
		base *= 1.0 - 0.45 * (1.0 - smoothstep(0.03, 0.05 + fwidth(along), min(part, 6.0 - part)));
		rough = 0.16;
		coat = 0.35;
		ao = mix(1.0, 0.6, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 29) {
		// Sponge: holes of two sizes, from every side.
		vec2 s = abs(n.y) > 0.6 ? p : (abs(n.x) > abs(n.z) ? world.zy : world.xy);
		float hole = 0.0;
		for (int layer = 0; layer < 2; layer++) {
			vec2 q = turn(s, float(layer) * 0.9) * (layer == 0 ? 1.15 : 2.7);
			vec2 id = floor(q);
			vec2 at = vec2(dice(id + float(layer) * 5.0), dice(id + 8.3)) * 0.5 + 0.25;
			vec2 d = (fract(q) - at) * vec2(1.0, 0.7 + 0.6 * dice(id + 1.7));
			float size = 0.1 + 0.14 * dice(id + 3.9);
			hole = max(hole, (1.0 - smoothstep(size * 0.7, size, length(d))) * step(0.3, dice(id + 6.1)));
		}
		vec3 fine = texture(asphalt_detail, s * 0.8).rgb;
		base *= 0.94 + (fine.r - 0.5) * 0.5 + (patches.r - 0.5) * 0.15;
		base = mix(base, base * vec3(0.55, 0.4, 0.22), hole * 0.85);
		rough = 0.95;
		spec = 0.2;
		ao = mix(1.0, 0.6, hole);
	} else if (mat == 30) {
		// Toilet paper: two soft plies with a printed quilt and a perforation every 4 m.
		vec2 q = vec2(across, along) * 0.9;
		vec2 dia = abs(fract(vec2(q.x + q.y, q.x - q.y) * 0.5) - 0.5);
		float seam = min(dia.x, dia.y);
		float dent = 1.0 - smoothstep(0.0, 0.07, seam);
		vec3 fine = texture(fabric_detail, vec2(along, across) * 0.9).rgb;
		base *= 0.93 + (fine.r - 0.5) * 0.22 - dent * 0.1;
		// A small heart in every other diamond.
		vec2 cell = vec2(q.x + q.y, q.x - q.y) * 0.5;
		vec2 h = fract(cell) - 0.5;
		h = vec2(h.x + h.y, h.x - h.y) * 2.6;
		h.y = h.y * 1.1 - 0.35 * sqrt(abs(h.x));
		float heart = (1.0 - smoothstep(0.42, 0.47, length(h))) * step(0.5, fract((floor(cell.x) + floor(cell.y)) * 0.5));
		base = mix(base, vec3(0.85, 0.42, 0.52), heart * 0.55);
		float row = abs(fract(along / 4.0 + 0.5) - 0.5) * 4.0;
		float dots = step(0.5, fract(across * 3.0));
		base *= 1.0 - (1.0 - smoothstep(0.04, 0.05 + fwidth(along), row)) * mix(0.25, 0.6, dots);
		n = normalize(n + (t_across * sign(dia.y - dia.x) + t_along) * dent * 0.1);
		rough = 0.97;
		spec = 0.2;
		ao = mix(1.0, 0.6, smoothstep(3.25, 3.65, abs(across)));
	} else if (mat == 33) {
		// A groomed piste: fine ribs along the way, pressed flat and bluish where everybody drives,
		// loose snow at the edges, single crystals that glitter.
		vec3 fine = texture(soil_detail, p * 0.4).rgb;
		vec2 b = unpack_bump(texture(soil_normal, p * 0.4));
		float wob = (texture(noise_tex, vec2(along * 0.01, 0.3)).r - 0.5) * 0.4;
		float lane = max(bell(across - 0.95 - wob, 0.42), bell(across + 0.95 - wob, 0.42)) * (0.55 + 0.45 * patches.r);
		float calm = 1.0 / (1.0 + fwidth(across) * 30.0);
		float loose = smoothstep(2.2, 3.1, abs(across) + (patches.g - 0.5) * 0.9);
		float ribs = (1.0 - lane) * (1.0 - loose) * calm;
		float wave = across * 26.0;
		base *= 1.0 + sin(wave) * 0.07 * ribs + (fine.r - 0.5) * 0.22 * (0.4 + loose);
		base = mix(base, base * vec3(0.72, 0.84, 0.98), lane * 0.75);
		n = normalize(n + t_across * cos(wave) * 0.28 * ribs);
		n = bump_ground(n, b, 0.16 + 0.3 * loose);
		vec2 g = floor(p * 14.0);
		float star = step(0.985, dice(g)) * pow(0.5 + 0.5 * sin(dot(VIEW, vec3(37.0, 51.0, 23.0)) * 3.0 + dice(g + 3.0) * 40.0), 6.0) / (1.0 + fwidth(along) * 22.0);
		glow = vec3(0.75, 0.88, 1.0) * star * 0.8;
		rough = mix(0.72, 0.34, lane);
		spec = 0.4;
		ao = mix(1.0, 0.72, smoothstep(3.2, 3.65, abs(across)));
	} else if (mat == 34) {
		// Blue ice: light from inside, white cracks at two depths, frost where nobody drives.
		vec2 q = n.y > 0.7 ? p : vec2(along, world.y + across);
		vec2 deep = plates(q * 0.34 + (patches.rg - 0.5) * 1.2 + VIEW.xy * 0.12);
		vec2 top = plates(q * 0.8 + (patches.gb - 0.5) * 1.6 + 7.0);
		float veins = (1.0 - smoothstep(0.008, 0.05, deep.x)) * 0.5 + (1.0 - smoothstep(0.004, 0.022, top.x)) * 0.8 * smoothstep(0.35, 0.7, patches.b);
		vec3 fine = texture(soil_detail, q * 0.5).rgb;
		float frost = smoothstep(1.7, 3.2, abs(across) + (fine.r - 0.5) * 1.8 + (patches.r - 0.5));
		base = mix(base * vec3(0.16, 0.5, 0.86), base * vec3(0.5, 0.86, 1.02), deep.y * 0.55 + patches.g * 0.4);
		base = mix(base, vec3(0.86, 0.95, 1.0), clamp(veins + frost * 0.8, 0.0, 1.0));
		glow = vec3(0.03, 0.2, 0.36) * (0.35 + 0.65 * patches.r) * (1.0 - frost);
		n = bump_ground(n, unpack_bump(texture(soil_normal, q * 0.3)), 0.08 + 0.4 * frost);
		rough = mix(0.1, 0.7, max(frost, veins * 0.5));
		spec = 0.6;
		coat = 0.5 * (1.0 - frost);
	} else if (mat == 35) {
		// The wall of snow the plough left: lumps, blue shade at the foot, a soft bright crest.
		vec3 fine = texture(soil_detail, vec2(along * 0.4, across * 0.9)).rgb;
		vec2 b = unpack_bump(texture(soil_normal, vec2(along * 0.4, across * 0.9)));
		vec2 b2 = unpack_bump(texture(soil_normal, vec2(along * 0.09, across * 0.35 + 0.3)));
		base *= 1.0 + (fine.r - 0.5) * 0.24;
		base = mix(base * vec3(0.72, 0.84, 1.0), base, smoothstep(-0.1, 0.75, n.y + (patches.r - 0.5) * 0.4));
		n = normalize(n + t_along * (b.x * 0.35 + b2.x * 0.7) + t_across * (b.y * 0.35 + b2.y * 0.5));
		rough = 0.8;
		spec = 0.35;
		ao = mix(0.62, 1.0, smoothstep(0.0, 0.25, across));
	} else if (mat == 36 || mat == 37) {
		// Cobbles on the ground, laid stones on walls and piers.
		vec2 q = mat == 36 ? p * 0.3 : (n.y > 0.7 ? p * 0.24 : vec2(along, world.y) * 0.24);
		vec3 st = texture(cobble_detail, q).rgb;
		vec2 b = unpack_bump(texture(cobble_normal, q));
		vec3 wide = texture(noise_tex, q * 0.31).rgb;
		base *= 0.34 + st.r * 1.25;
		base = mix(base, base * vec3(1.16, 1.0, 0.8), smoothstep(0.45, 0.8, wide.r) * 0.6);
		base = mix(base, base * vec3(0.78, 0.9, 1.08), smoothstep(0.5, 0.85, wide.g) * 0.6);
		if (mat == 36) {
			n = bump_ground(n, b, 0.8);
			base *= 1.0 - 0.16 * bell(abs(across) - 0.8, 0.5) * patches.r;
			ao = mix(0.6, 1.0, st.b) * mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
		} else {
			n = normalize(n + t_along * b.x * 0.8 + vec3(0.0, b.y * 0.8, 0.0));
			// Moss in the joints and on top.
			float moss = smoothstep(0.55, 0.8, (1.0 - st.r) * 0.6 + patches.g * 0.5 + max(n.y, 0.0) * 0.12);
			base = mix(base, vec3(0.12, 0.24, 0.05), moss * 0.55);
			ao = mix(0.6, 1.0, st.b);
		}
		rough = mix(0.86, 0.62, st.r);
		spec = 0.35;
	} else if (mat == 5) {
		// A garland of fir needles.
		vec3 fine = texture(grass_detail, p * 0.45 + world.y * 0.1).rgb;
		base *= 0.55 + fine.r * 1.0;
		n = bump_ground(n, unpack_bump(texture(grass_normal, p * 0.45)), 1.1);
		rough = 0.85;
		ao = mix(0.6, 1.0, fine.b) * mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
	} else {
		// 3 toy plastic road, 15 signs, 17 anything else: smooth, a little sheen, fine scratches.
		vec3 fine = texture(asphalt_detail, (mat == 3 ? p : vec2(along, across)) * 0.3).rgb;
		base *= 1.0 + (fine.r - 0.5) * 0.14 + (patches.r - 0.5) * 0.1;
		rough = 0.3 + 0.22 * fine.g;
		coat = 0.35;
		if (mat == 3) {
			// Track pieces of 9 m that click together.
			float part = fract(along / 9.0) * 9.0;
			float seam = 1.0 - smoothstep(0.0, 0.03, min(part, 9.0 - part));
			base *= 1.0 - seam * 0.6;
			float dark = bell(abs(across) - 0.62, 0.42) * smoothstep(0.35, 0.8, patches.g);
			base *= 1.0 - dark * 0.22;
			rough += dark * 0.2;
			n = bump_ground(n, unpack_bump(texture(asphalt_normal, p * 0.3)), 0.1);
			// Bright toy colours stay strong in the sun instead of mirroring the pale sky.
			coat = 0.16;
			spec = 0.35;
			rough = max(rough, 0.42);
			ao *= mix(1.0, 0.5, smoothstep(3.25, 3.65, abs(across)));
		}
	}
	if (mat == 38 || mat == 41) {
		// Wax on paper, rubbed along the road; pressed hard where everybody drives.
		vec2 q = vec2(along, across);
		float a = abs(across);
		vec3 ground = sheet(q);
		float much = mat == 41 ? 0.85 : 0.62 + 0.2 * bell(a - 0.8, 0.6) - 0.16 * patches.g;
		float on = wax(mat == 41 ? q : vec2(along, across + sin(along * 0.05) * 0.4), much, mat == 41 ? 0.16 : 0.42);
		if (mat == 38) {
			// A second layer crosswise, as children do to get it really dark.
			on = max(on, wax(vec2(across, along) + 5.0, 0.36 + 0.12 * patches.r, 0.4) * 0.7);
		}
		base = mix(ground, base * (0.86 + 0.3 * patches.b), on);
		rough = mix(0.95, 0.68, on);
		spec = mix(0.2, 0.35, on);
		n = normalize(n + t_across * (texture(noise_tex, q * vec2(0.05, 1.3)).b - 0.5) * 0.35 * on);
		ao *= mix(1.0, 0.55, smoothstep(3.25, 3.65, a));
	} else if (mat == 39) {
		// Wax crayons, 5.25 m each: paper sleeve with two wavy rings, bare wax at the end, a cone.
		float nr = floor(along / 5.25);
		float part = fract(along / 5.25) * 5.25;
		float pick = floor(fract(sin(nr * 78.233 + 3.0) * 43758.5453) * 8.0);
		vec3 own = pick < 1.0 ? vec3(0.8, 0.04, 0.03) : pick < 2.0 ? vec3(0.02, 0.2, 0.75) : pick < 3.0 ? vec3(0.95, 0.52, 0.01)
				: pick < 4.0 ? vec3(0.04, 0.45, 0.07) : pick < 5.0 ? vec3(0.9, 0.2, 0.01) : pick < 6.0 ? vec3(0.32, 0.07, 0.6)
				: pick < 7.0 ? vec3(0.9, 0.12, 0.35) : vec3(0.02, 0.45, 0.6);
		if (mod(nr, 2.0) < 1.0) {
			own = base;   // every second one in the colour he paints with
		}
		float sleeve = smoothstep(0.42, 0.44, part) * smoothstep(4.12, 4.1, part);
		float ring_at = min(abs(part - 0.95), abs(part - 3.6));
		float rings_on = smoothstep(0.09, 0.07, abs(ring_at + sin(across * 18.0) * 0.03 - 0.05)) + smoothstep(0.035, 0.025, abs(ring_at - 0.2));
		vec3 bare = own * (0.6 + 0.25 * texture(noise_tex, vec2(along, across) * 0.6).b);
		vec3 paper_c = mix(own, vec3(0.9), 0.025);
		paper_c = mix(paper_c, vec3(0.025, 0.025, 0.04), clamp(rings_on, 0.0, 1.0));
		// Its name, as a row of small dark letters nobody can read from the kart.
		float word = step(1.45, part) * step(part, 3.1) * step(0.44, across) * step(across, 0.62);
		float letters = step(0.45, fract(part * 5.0)) * step(0.25, hash_c(floor(part * 5.0) + nr * 13.0));
		paper_c = mix(paper_c, vec3(0.025, 0.025, 0.04), word * letters);
		base = mix(bare, paper_c, sleeve);
		// The cone at the front and the joint to the next crayon.
		float tip = smoothstep(4.45, 5.2, part);
		base *= 1.0 - tip * 0.35 * smoothstep(0.55, 0.2, abs(across - 0.5));
		base *= 1.0 - 0.82 * smoothstep(0.1, 0.0, min(part, 5.25 - part));
		n = normalize(n + t_along * tip * 0.25);
		rough = mix(0.42, 0.7, sleeve);
		spec = 0.45;
		coat = 0.25 * (1.0 - sleeve);
		ao = mix(0.5, 1.0, smoothstep(0.0, 0.22, across));
	} else if (mat == 40) {
		// Folded card.
		base *= sheet(vec2(along, world.y * 1.3 + across)) / 0.88;
		rough = 0.92;
		spec = 0.2;
	}
	if (wetness > 0.0 && mat != 33 && mat != 34 && mat != 35) {
		// Rain: open ground gets dark and shiny, water stands in the hollows.
		vec3 up_n = normalize(world_n) * (FRONT_FACING ? 1.0 : -1.0);
		float open = smoothstep(0.35, 0.9, up_n.y);
		bool soft = mat == 2 || mat == 16 || mat == 19 || mat == 21 || mat == 22 || mat == 31 || mat == 32 || mat == 13;
		float pool = smoothstep(0.5, 0.62, texture(noise_tex, p * 0.047).r * 0.65 + patches.g * 0.45) * smoothstep(0.9, 0.99, up_n.y);
		if (mat == 12 || mat == 13 || mat == 18 || mat == 32 || mat == 37 || mat == 39) {
			pool = 0.0;
		}
		base *= mix(1.0, soft ? 0.62 : 0.55, wetness * (0.35 + 0.65 * open));
		base = mix(base, base * vec3(0.75, 0.85, 1.0), pool * wetness);
		float shiny = mix(soft ? 0.5 : 0.24, 0.03, pool);
		rough = mix(rough, min(rough, shiny), wetness * (0.4 + 0.6 * open));
		vec2 rings = (drops(p, 1.7, 0.0) + drops(p + 0.37, 2.6, 5.0)) * 0.5;
		n = normalize(mix(n, normalize(up_n + vec3(rings.x, 0.0, rings.y) * 0.5), wetness * mix(soft ? 0.25 : 0.6, 1.0, pool) * open));
		spec = mix(spec, 0.62, wetness * open);
		ao = mix(ao, 1.0, pool * 0.7);
	}
	if (night > 0.0) {
		// What shows the way in the dark: glowing rings on the barrier, a shimmer on paint and signs.
		float to_ring = min(fract(along / 3.0), 1.0 - fract(along / 3.0)) * 3.0;
		vec3 warm = mod(floor(along / 3.0 + 0.5), 2.0) < 0.5 ? vec3(1.0, 0.5, 0.07) : vec3(0.08, 0.5, 1.0);
		if (mat == 12 || mat == 39) {
			glow += warm * (1.0 - smoothstep(0.17, 0.212, to_ring)) * 1.7 * night;
			base *= mix(1.0, 0.3, (1.0 - smoothstep(0.17, 0.212, to_ring)) * night);
		} else if (mat == 18 || mat == 32 || mat == 35 || mat == 37) {
			glow += warm * smoothstep(0.17, 0.1, length(vec2(to_ring, (across - 0.33) * 1.8))) * 2.6 * night;
		} else if (mat == 10 || mat == 41) {
			glow += base * 0.22 * night;
		} else if (mat == 11) {
			glow += base * 0.1 * night;
		} else if (mat == 15) {
			glow += base * 0.7 * night;
		}
	}
	ALBEDO = base;
	EMISSION = glow;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.15;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
