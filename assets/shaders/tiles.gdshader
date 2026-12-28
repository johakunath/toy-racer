shader_type spatial;
// Glazed bathroom tiles (Piratenbad): walls with a coloured band below and little pirate pictures,
// or a chequered floor with puddles. The pattern follows world space; `floor_mode` 1 = the floor.
render_mode cull_back;

uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float floor_mode = 0.0;
uniform float size = 5.0;                 // metres per tile
uniform float band = 15.0;                // walls: coloured tiles up to here
uniform vec3 light_tile : source_color = vec3(0.9, 0.95, 0.95);
uniform vec3 blue_tile : source_color = vec3(0.36, 0.76, 0.82);
uniform vec3 deep_tile : source_color = vec3(0.09, 0.47, 0.62);
uniform vec3 grout : source_color = vec3(0.62, 0.72, 0.75);

varying vec3 world;
varying vec3 world_n;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float dice(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// Distances to the pictures, tile -0.5 .. 0.5, y up.
float anchor(vec2 p) {
	float d = abs(length(p - vec2(0.0, 0.27)) - 0.06) - 0.022;
	d = min(d, seg(p, vec2(0.0, 0.21), vec2(0.0, -0.28)) - 0.032);
	d = min(d, seg(p, vec2(-0.13, 0.1), vec2(0.13, 0.1)) - 0.028);
	float arc = abs(length(p - vec2(0.0, -0.02)) - 0.26) - 0.034;
	d = min(d, max(arc, p.y + 0.1));
	return min(d, min(length(p - vec2(-0.25, -0.1)), length(p - vec2(0.25, -0.1))) - 0.06);
}

float fish(vec2 p) {
	float body = max(length(p - vec2(0.03, 0.2)), length(p - vec2(0.03, -0.2))) - 0.33;
	vec2 q = p - vec2(-0.29, 0.0);
	float tail = max(abs(q.y) - 0.03 - max(-q.x, 0.0) * 0.9, max(q.x - 0.05, -q.x - 0.13));
	return min(body, tail);
}

float boat(vec2 p) {
	float hull = max(max(-p.y - 0.27, p.y + 0.08), abs(p.x) - 0.3 - (p.y + 0.08) * 0.55);
	float sail = max(-p.y + 0.0 - 0.02, max(p.x - 0.02, p.y - 0.32 - p.x * 1.4));
	float jib = max(-p.y - 0.02, max(-p.x + 0.05, p.y - 0.24 + p.x * 1.1));
	return min(hull, min(sail, jib));
}

float star(vec2 p) {
	float a = atan(p.x, p.y);
	float k = cos(floor(0.5 + a / 1.2566) * 1.2566 - a) * length(p);
	return mix(k - 0.17, length(p) - 0.28, 0.45);
}

void fragment() {
	vec3 n = normalize(world_n);
	bool on_floor = floor_mode > 0.5;
	vec2 at = on_floor ? world.xz : vec2(abs(n.x) > 0.5 ? world.z * -sign(n.x) : world.x * sign(n.z), world.y);
	vec2 q = at / size;
	vec2 id = floor(q);
	vec2 f = fract(q);
	float px = fwidth(q.x) + fwidth(q.y);
	vec2 e = min(f, 1.0 - f);
	float edge = min(e.x, e.y);
	float tile = smoothstep(0.012, 0.02 + px * 0.6, edge);
	float far = smoothstep(0.3, 1.0, px);
	float tone = dice(id);
	vec3 col;
	vec3 picture = vec3(0.0);
	float drawn = 0.0;
	if (on_floor) {
		col = mod(id.x + id.y, 2.0) < 0.5 ? light_tile : mix(blue_tile, deep_tile, 0.12);
		col *= 0.95 + 0.07 * tone;
	} else {
		float top = floor(band / size);
		col = light_tile * (0.96 + 0.05 * tone);
		if (id.y < top - 0.5) {
			col = mix(blue_tile, deep_tile, 0.15 + 0.45 * tone);
		}
		// A row of waves on top of the coloured band.
		if (abs(id.y - top) < 0.5) {
			vec2 w = vec2(fract(q.x * 1.0) - 0.5, f.y);
			float crest = 0.46 + 0.17 * sin(q.x * 12.566);
			col = f.y < crest ? deep_tile : light_tile;
			col = mix(col, vec3(1.0), (1.0 - smoothstep(0.03, 0.04 + px, abs(f.y - crest - 0.05))) * 0.9);
		}
		// Here and there a painted tile.
		float pick = dice(id + 31.7);
		if (id.y > top + 0.5 && pick > 0.84) {
			vec2 p = f - 0.5;
			float kind = fract(pick * 91.7);
			float d;
			if (kind < 0.28) {
				d = anchor(p);
				picture = deep_tile;
			} else if (kind < 0.55) {
				d = fish(p);
				picture = vec3(0.98, 0.42, 0.12);
			} else if (kind < 0.8) {
				d = boat(p);
				picture = vec3(0.82, 0.1, 0.08);
			} else {
				d = star(p);
				picture = vec3(1.0, 0.62, 0.04);
			}
			drawn = 1.0 - smoothstep(-px * 0.3, px * 0.4 + 0.004, d);
		}
	}
	col = mix(col, picture, drawn);
	col = mix(mix(grout, col, tile), col * 0.97, far);
	// Rounded edges and hand-made unevenness.
	vec2 lean = (vec2(dice(id + 3.0), dice(id + 7.0)) - 0.5) * 0.02;
	vec2 bend = (f - 0.5) * smoothstep(0.46, 0.5, abs(f - 0.5)) * 0.9;
	vec2 b = (lean + bend) * (1.0 - far);
	vec3 r = on_floor ? vec3(b.x, 0.0, b.y) : (abs(n.x) > 0.5 ? vec3(0.0, b.y, b.x * -sign(n.x)) : vec3(b.x * sign(n.z), b.y, 0.0));
	vec3 patches = texture(noise_tex, at * 0.013).rgb;
	float wet = on_floor ? smoothstep(0.56, 0.66, patches.r * 0.75 + patches.b * 0.3) : 0.0;
	n = normalize(n + r * (1.0 - wet));
	if (on_floor) {
		vec2 ring = texture(noise_tex, at * 0.09 + TIME * 0.006).rg - 0.5;
		n = normalize(n + vec3(ring.x, 0.0, ring.y) * 0.02 * wet);
		col *= 1.0 - 0.2 * wet;
	}
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.8, on_floor ? 0.3 : 0.24, tile), 0.05, wet);
	SPECULAR = 0.5;
	AO = mix(0.8, 1.0, tile);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
