shader_type spatial;
// Everything a toy world is built of, in one shader (SurfaceLook): the colour comes from the
// scene, the feel (grain, weave, bumps, shine) from `kind`, a number of scripts/track/surf.gd.
// kind < 0 = read it from the alpha of the vertex colour. Textures are laid on from the three
// sides in the object's own space, in metres, so nothing needs UVs and moving toys keep theirs.
#define USE_LAWN
#include "surface.gdshaderinc"

global uniform float wetness;
global uniform float night;
uniform vec3 tint : source_color = vec3(1.0);
uniform float kind = 0.0;
uniform bool vertex_colors = false;
uniform float rough_base = 0.35;
uniform float coat_base = 0.5;
uniform sampler2DArray details : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normals : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// Layers of the texture arrays (SurfaceLook.LAYERS).
const float L_WOOD = 0.0;
const float L_VENEER = 1.0;
const float L_LINEN = 2.0;
const float L_CARPET = 3.0;
const float L_PLASTER = 4.0;
const float L_ROCK = 5.0;
const float L_BARK = 6.0;
const float L_COBBLE = 7.0;
const float L_GRASS = 8.0;
const float L_ASPHALT = 9.0;

varying vec3 local_p;    // position in the object's space, in world metres
varying vec3 local_n;
varying vec3 world;
varying mat3 turned;     // object to world, without scale
varying flat float what;
varying flat vec3 paint;  // the vertex colour without blending, a steady seed for patterns

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c));
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	turned = mat3(MODEL_MATRIX[0].xyz / size.x, MODEL_MATRIX[1].xyz / size.y, MODEL_MATRIX[2].xyz / size.z);
	local_p = VERTEX * size;
	local_n = normalize(NORMAL / size);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = COLOR.rgb;
	what = kind >= 0.0 ? kind : floor((1.0 - COLOR.a) * 255.0 / 8.0 + 0.5);
}

// One layer from three sides. `grain`: axis the texture's x runs along (0, 1, 2; -1 = whatever).
// Returns light, roughness, height; `bump` is added to the object-space normal.
vec3 wrap(vec3 p, vec3 n, float layer, float scale, int grain, out vec3 bump) {
	vec3 w = pow(abs(n), vec3(8.0));
	w /= w.x + w.y + w.z;
	vec3 sum = vec3(0.0);
	bump = vec3(0.0);
	vec3 dx = dFdx(p) * scale;
	vec3 dy = dFdy(p) * scale;
	p *= scale;
	for (int a = 0; a < 3; a++) {
		if (w[a] < 0.02) {
			continue;
		}
		int u = a == 0 ? 2 : 0;
		int v = a == 1 ? 2 : 1;
		if (grain == v) {
			int t = u;
			u = v;
			v = t;
		}
		vec2 q = vec2(p[u], p[v]);
		vec2 qx = vec2(dx[u], dx[v]);
		vec2 qy = vec2(dy[u], dy[v]);
		if (grain == a) {   // end grain: short and dense
			q *= 2.2;
			qx *= 2.2;
			qy *= 2.2;
		}
		q += float(a) * 0.37;
		sum += textureGrad(details, vec3(q, layer), qx, qy).rgb * w[a];
		vec2 b = unpack_bump(textureGrad(normals, vec3(q, layer), qx, qy));
		bump[u] += b.x * w[a];
		bump[v] += b.y * w[a];
	}
	return sum;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Printed patterns on wrapping paper: dots, stripes, stars or checks. 0..1 = how much is printed.
float gift_print(vec2 p, float pick, float px) {
	if (pick < 0.27) {
		vec2 q = turn(p, 0.785) * 1.1;
		return 1.0 - smoothstep(0.22 - px, 0.22 + px, length(fract(q) - 0.5));
	}
	if (pick < 0.52) {
		float s = abs(fract((p.x + p.y) * 0.62) - 0.5);
		float thin = abs(fract((p.x + p.y) * 0.62 + 0.5) - 0.5);
		return max(1.0 - smoothstep(0.12 - px, 0.12 + px, s), 1.0 - smoothstep(0.025 - px, 0.025 + px, thin));
	}
	if (pick < 0.78) {
		vec2 cell = floor(p * 0.8);
		vec2 q = (fract(p * 0.8) - 0.5) * 2.0;
		q = turn(q, hash(cell) * 6.28);
		float a = atan(q.y, q.x);
		float star = cos(floor(0.5 + a / 1.2566) * 1.2566 - a) * length(q);
		return 1.0 - smoothstep(0.3 - px, 0.3 + px, star * (0.8 + 0.5 * hash(cell + 3.0)));
	}
	vec2 c = abs(fract(p * 0.7) - 0.5);
	return 0.55 * (1.0 - smoothstep(0.14 - px, 0.14 + px, c.x)) + 0.45 * (1.0 - smoothstep(0.14 - px, 0.14 + px, c.y));
}

void fragment() {
	int k = int(what + 0.5);
	vec3 raw = vertex_colors ? (what > 13.5 && what < 14.5 ? COLOR.rgb : paint) : vec3(1.0);
	vec3 base = tint * (vertex_colors ? to_linear(raw) : raw);
	vec3 n = normalize(local_n);
	vec3 p = local_p;
	vec3 patches = texture(noise_tex, vec2(p.x + p.y * 0.7, p.z - p.y * 0.6) * 0.043).rgb;
	vec3 bump = vec3(0.0);
	float rough = rough_base;
	float spec = 0.5;
	float coat = coat_base;
	float ao = 1.0;
	float rim = 0.1;

	if (night > 0.0 && k == 0 && distance(base, vec3(0.347, 0.672, 1.0)) < 0.03) {
		// Window panes of our house (#9fd6ff, tools/track_garden.gd): somebody is still up.
		float lamp = 0.7 + 0.5 * exp(-0.35 * abs(fract(p.x * 0.05) - 0.5) * 20.0) * (0.8 + 0.4 * patches.r);
		EMISSION = vec3(1.0, 0.47, 0.13) * lamp * 0.95 * night;
		base *= 0.2;
	} else if (k == 0) {
		// Moulded plastic: faint orange peel and wiped-in scratches in the shine.
		vec3 t = wrap(p, n, L_ASPHALT, 0.21, -1, bump);
		bump *= 0.05;
		base *= 1.0 + (t.r - 0.5) * 0.1 + (patches.r - 0.5) * 0.1;
		rough = clamp(rough_base + (t.g - 0.6) * 0.25 + (patches.g - 0.5) * 0.12, 0.12, 1.0);
		rim = 0.2;
	} else if (k <= 3) {
		vec3 t = wrap(p + floor(patches.b * 0.0), n, L_WOOD, 0.16, k - 1, bump);
		base *= 1.0 + (t.r - 0.5) * 1.7 + (patches.r - 0.5) * 0.3;
		bump *= 0.55;
		rough = mix(0.5, 0.85, t.g);
		ao = mix(0.75, 1.0, t.b);
		coat = 0.0;
	} else if (k <= 6) {
		// Polished wood. Every board has its own bit of the tree (its colour is the seed).
		vec3 shift = vec3(hash(raw.rg * 91.0), hash(raw.gb * 57.0), hash(raw.rb * 33.0)) * 23.0;
		vec3 t = wrap(p + (vertex_colors ? shift : vec3(0.0)), n, L_VENEER, 0.085, k - 4, bump);
		vec3 b2;
		vec3 t2 = wrap(p * vec3(1.0, 1.0, 1.0) + shift.zxy, n, L_WOOD, 0.12, k - 4, b2);
		base *= 1.0 + (t.r - 0.5) * 1.5 + (t2.r - 0.5) * 0.55 + (patches.r - 0.5) * 0.15;
		bump = bump * 0.1 + b2 * 0.12;
		rough = clamp(rough_base * 0.75 + (0.5 - t.r) * 0.25 + (patches.g - 0.5) * 0.15, 0.14, 0.9);
		coat = max(coat_base, 0.35);
		if (vertex_colors) {   // floors: seen flat, a full coat would only mirror the pale walls
			base *= vec3(0.86, 0.9, 0.98);
			coat = 0.12;
			spec = 0.28;
			rough = clamp(rough + 0.12, 0.3, 0.9);
		}
	} else if (k == 7) {
		vec3 t = wrap(p, n, L_LINEN, 0.3, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 1.5 + (patches.r - 0.5) * 0.28;
		bump *= 0.75;
		rough = 0.95;
		spec = 0.2;
		coat = 0.0;
		ao = mix(0.7, 1.0, t.b);
		rim = 0.18;
	} else if (k == 8 || k == 22) {
		// Wool; plush is the same with a deeper pile.
		vec3 t = wrap(p, n, L_CARPET, k == 8 ? 0.26 : 0.6, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 1.5 + (patches.r - 0.5) * 0.3;
		bump *= 0.9;
		rough = 1.0;
		spec = 0.15;
		coat = 0.0;
		ao = mix(0.6, 1.0, t.b);
		rim = 0.25;
	} else if (k == 9) {
		vec3 t = wrap(p, n, L_PLASTER, 0.05, -1, bump);
		vec3 b2;
		vec3 t2 = wrap(p, n, L_LINEN, 0.11, -1, b2);
		base *= 1.0 + (t.r - 0.5) * 0.5 + (patches.r - 0.5) * 0.07;
		bump = bump * 0.35 + b2 * 0.12;
		rough = 0.92;
		spec = 0.25;
		coat = 0.0;
		rim = 0.0;
		// A little shade where the wall meets floor and ceiling.
	} else if (k == 10) {
		vec3 t = wrap(p, n, L_ROCK, 0.2, -1, bump);
		vec3 b2;
		vec3 t2 = wrap(p, n, L_ROCK, 0.055, -1, b2);
		base *= 1.0 + (t.r - 0.5) * 1.4 + (t2.r - 0.5) * 1.1;
		bump = bump * 0.7 + b2 * 0.7;
		rough = 0.85;
		coat = 0.0;
		ao = mix(0.6, 1.0, t.b);
	} else if (k == 11) {
		vec3 t = wrap(p, n, L_BARK, 0.35, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 2.1;
		rough = 0.95;
		coat = 0.0;
		ao = mix(0.5, 1.0, t.b);
	} else if (k == 12) {
		vec3 t = wrap(p, n, L_COBBLE, 0.14, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 1.5 + (patches.r - 0.5) * 0.25;
		rough = 0.8;
		coat = 0.0;
		ao = mix(0.45, 1.0, t.b);
	} else if (k == 13) {
		vec3 t = wrap(p, n, L_GRASS, 0.32, -1, bump);
		base = lawn_color(world.xz) * (1.0 + (t.r - 0.5) * 1.2);
		rough = 0.95;
		spec = 0.2;
		coat = 0.0;
	} else if (k == 14) {
		// Toy mountain: grass below, rock on the steep parts, snow on top.
		float high = COLOR.r;
		vec3 g = wrap(p, n, L_GRASS, 0.3, -1, bump);
		vec3 b2;
		vec3 r = wrap(p * vec3(1.0, 1.35, 1.0), n, L_ROCK, 0.09, -1, b2);
		vec3 b3;
		vec3 r2 = wrap(p, n, L_ROCK, 0.3, -1, b3);
		vec3 grass = lawn_color(world.xz + world.y * 0.8) * (1.0 + (g.r - 0.5) * 1.2);
		vec3 stone = mix(vec3(0.23, 0.2, 0.19), vec3(0.5, 0.46, 0.42), clamp(r.r * 0.8 + r2.r * 0.35 - 0.1, 0.0, 1.0));
		float crag = smoothstep(0.44, 0.56, high * 0.62 + (1.0 - n.y) * 0.45 + (r.r - 0.5) * 0.28 + (patches.g - 0.5) * 0.42);
		float snow = smoothstep(0.7, 0.76, high + (r.r - 0.5) * 0.22 + (patches.r - 0.5) * 0.16 + n.y * 0.06);
		base = mix(grass, stone, crag);
		base = mix(base, vec3(0.88, 0.92, 0.99), snow);
		bump = mix(bump * 0.9, b2 * 1.1 + b3 * 0.6, crag) * (1.0 - snow * 0.75);
		ao = mix(1.0, mix(0.6, 1.0, r.b), crag * (1.0 - snow));
		rough = mix(0.92, 0.6, snow);
		spec = 0.3;
		coat = 0.0;
		rim = 0.0;
	} else if (k == 15) {
		vec3 t = wrap(p, n, L_GRASS, 0.55, -1, bump);
		vec3 b2;
		vec3 t2 = wrap(p, n, L_GRASS, 0.17, -1, b2);
		base *= 0.55 + t.r * 0.75 + (t2.r - 0.5) * 1.2;
		bump = bump * 1.3 + b2;
		rough = 0.7;
		coat = 0.0;
		ao = mix(0.45, 1.0, t2.b);
		rim = 0.35;
		BACKLIGHT = base * 0.25;
	} else if (k == 16) {
		// Wrapping paper: glossy, softly creased, printed.
		vec2 q = UV;   // metres on each side of the box (BevelBox)
		float px = clamp(fwidth(q.x) + fwidth(q.y), 0.004, 0.3);
		float seed = hash(floor(raw.rg * 40.0) + floor(tint.rb * 40.0) + floor(raw.bb * 20.0));
		float ink = gift_print(q, seed, px);
		vec3 bright = mix(base, vec3(1.0, 0.95, 0.8), 0.78);
		vec3 gold = vec3(0.95, 0.62, 0.12);
		vec3 print = hash(vec2(seed, 2.0)) > 0.5 ? bright : mix(gold, bright, step(0.4, base.r) * step(0.3, base.g));
		base = mix(base, print, ink * 0.85);
		// Broad soft folds, not crumbs.
		vec2 f = q * 0.022 + seed;
		float fold = textureLod(noise_tex, f, 2.5).g;
		bump = vec3(textureLod(noise_tex, f + vec2(0.01, 0.0), 2.5).g - fold, textureLod(noise_tex, f + vec2(0.0, 0.01), 2.5).g - fold, 0.0) * 0.9;
		rough = 0.28 - ink * 0.08;
		coat = 0.45;
	} else if (k == 17) {
		vec3 t = wrap(p, n, L_ASPHALT, 0.6, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 0.35 + (patches.r - 0.5) * 0.12;
		bump *= 0.35;
		rough = 0.82;
		spec = 0.3;
		coat = 0.0;
	} else if (k == 18) {
		vec3 t = wrap(p, n, L_WOOD, 0.9, 0, bump);
		base *= 1.0 + (t.r - 0.5) * 0.2;
		bump *= 0.05;
		METALLIC = 0.85;
		rough = 0.28 + (patches.g - 0.5) * 0.2;
		coat = 0.0;
	} else if (k == 19) {
		vec3 t = wrap(p, n, L_GRASS, 0.8, -1, bump);
		vec3 b2;
		vec3 t2 = wrap(p, n, L_GRASS, 0.26, -1, b2);
		base *= 0.4 + t.r * 0.9 + (t2.r - 0.5) * 1.5;
		bump = bump * 1.4 + b2 * 1.2;
		rough = 0.75;
		coat = 0.0;
		ao = mix(0.35, 1.0, t2.b);
		rim = 0.3;
	} else if (k == 20) {
		vec3 t = wrap(p, n, L_PLASTER, 0.3, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 0.4;
		bump *= 0.15;
		rough = 0.7;
		coat = 0.0;
	} else if (k == 21) {
		vec3 t = wrap(p, n, L_LINEN, 0.7, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 0.3;
		bump *= 0.12;
		rough = 0.3;
		coat = 0.15;
		rim = 0.3;
	} else if (k == 23) {
		vec3 t = wrap(p, n, L_PLASTER, 0.2, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 0.35 + (patches.r - 0.5) * 0.15;
		bump *= 0.12;
		rough = 0.22;
		coat = 0.6;
	} else if (k == 24) {
		vec3 t = wrap(p, n, L_ROCK, 0.5, -1, bump);
		base *= 0.75 + t.r * 0.6 + (patches.r - 0.5) * 0.3;
		rough = 1.0;
		spec = 0.15;
		coat = 0.0;
		ao = mix(0.6, 1.0, t.b);
	} else if (k == 26) {
		// Book spines: cloth or card, each colour with its own title plate, lines and tint.
		vec3 t = wrap(p, n, L_LINEN, 0.5, -1, bump);
		// All books of a shelf are one mesh: what tells them apart is their own colour (a steady seed).
		float h1 = hash(floor(paint.rg * 255.0 + 0.5));
		float h2 = hash(floor(paint.bg * 255.0 + 0.5) + 5.0);
		base = mix(base, base * vec3(0.35 + h2, 0.45 + h1, 0.4 + h2 * 0.8), 0.45) * (0.7 + 0.5 * h1);
		float y = UV.y;   // metres up from the middle of the book (BevelBox)
		float plate = step(abs(y - 1.2 - h1), 0.9 + h2 * 0.7);
		float edge = 1.0 - smoothstep(0.03, 0.06, abs(abs(y - 1.2 - h1) - 1.15 - h2 * 0.7));
		float low = 1.0 - smoothstep(0.05, 0.09, abs(abs(y + 2.0 + h2 * 0.6) - 0.22));
		vec3 gold = vec3(0.85, 0.58, 0.16);
		vec3 paper = mix(vec3(0.9, 0.86, 0.72), base * 0.35, step(0.5, h2));
		base = mix(base, paper, plate * step(0.3, h1));
		float text = step(0.45, hash(floor(vec2(y * 5.0, 3.0)))) * step(0.5, h2 + 0.4);
		base = mix(base, gold, max(edge, low) * 0.9);
		base *= 1.0 + (t.r - 0.5) * 0.7;
		bump *= 0.3;
		rough = 0.6;
		coat = 0.1;
	} else if (k == 27) {
		METALLIC = 0.75;
		base *= 1.0 + (patches.r - 0.5) * 0.1;
		rough = 0.12 + (patches.g - 0.5) * 0.06;
		coat = 0.8;
		rim = 0.0;
	} else if (k == 28) {
		// Asphalt; white on it is worn road paint.
		vec3 t = wrap(p, n, L_ASPHALT, 0.55, -1, bump);
		vec3 b2 = vec3(0.0);
		vec3 t2 = wrap(p.zyx, n, L_ASPHALT, 0.13, -1, b2);
		float paint_white = smoothstep(0.55, 0.75, base.g);
		vec3 dark = base * 0.62 * (1.0 + (t.r - 0.5) * 1.35 + (t2.r - 0.5) * 0.9 + (patches.r - 0.5) * 0.35);
		float worn = smoothstep(0.52, 0.8, t.b * 0.55 + patches.b * 0.3 + patches.g * 0.35);
		vec3 marks = mix(base * (0.93 + (t.r - 0.5) * 0.4), vec3(0.11, 0.115, 0.15), worn * 0.5);
		base = mix(dark, marks, paint_white);
		bump *= 0.7;
		rough = mix(0.62, 0.98, t.g);
		spec = 0.4;
		coat = 0.0;
		rim = 0.0;
		ao = mix(0.7, 1.0, t.b);
	} else if (k == 29) {
		// Sand, damp enough to build with: grains, crumbs and small dents.
		vec3 t = wrap(p, n, L_ASPHALT, 0.9, -1, bump);
		vec3 b2;
		vec3 t2 = wrap(p, n, L_ROCK, 0.16, -1, b2);
		vec3 waves = sand_ripples(world.xz, smoothstep(0.9, 0.99, n.y));
		base *= waves.x * (1.0 + (t.r - 0.5) * 0.55 + (t2.r - 0.5) * 0.3 + (patches.r - 0.5) * 0.2);
		bump = bump * 0.45 + b2 * 0.3 + vec3(waves.y, 0.0, waves.z) * 0.3;
		rough = 0.95;
		spec = 0.3;
		coat = 0.0;
		rim = 0.05;
		ao = mix(0.75, 1.0, t2.b);
	} else if (k == 30) {
		// Soft playground rubber.
		vec3 t = wrap(p, n, L_ASPHALT, 0.5, -1, bump);
		vec2 q = abs(n.y) > 0.6 ? p.xz : vec2(p.x + p.z, p.y);
		base = rubber_granules(q, base) * (1.0 + (patches.r - 0.5) * 0.2);
		bump *= 0.45;
		rough = 0.85;
		spec = 0.35;
		coat = 0.0;
		rim = 0.05;
	} else if (k == 31) {
		// Lamps and neon tubes: they breathe a little.
		EMISSION = base * (1.7 + 0.35 * sin(TIME * 2.2 + world.x * 0.7 + world.z * 0.5));
		base *= 0.25;
		rough = 0.35;
	} else {
		// Painted wood: silky, a hint of grain under the paint.
		vec3 t = wrap(p, n, L_WOOD, 0.14, -1, bump);
		base *= 1.0 + (t.r - 0.5) * 0.16 + (patches.r - 0.5) * 0.08;
		bump *= 0.12;
		rough = clamp(0.42 + (t.g - 0.5) * 0.2, 0.2, 0.9);
		coat = 0.2;
	}

	// In the rain everything is darker and shines, most where it lies open to the sky.
	float soaked = wetness * (0.45 + 0.55 * smoothstep(0.2, 0.9, (turned * n).y));
	base *= 1.0 - 0.25 * soaked;
	rough = mix(rough, rough * 0.4, soaked);
	coat = max(coat, 0.6 * soaked);
	n = normalize(n + bump);
	ALBEDO = max(base, vec3(0.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.18;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
	RIM = rim;
	RIM_TINT = 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(turned * n, 0.0)).xyz);
}
