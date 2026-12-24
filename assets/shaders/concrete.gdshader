shader_type spatial;
// Wet concrete in its mould (BuildingSite): a flat plate that rises column by column where it is
// poured, with a soft heap under the stream and the footprints of everybody who could not wait.
const int COLUMNS = 24;
const int PRINTS = 8;
uniform float fill[24];
uniform vec2 half_size = vec2(5.6, 3.9);
uniform float deep = 0.5;
uniform vec4 pour_a = vec4(0.0);       // x, z, height, unused
uniform vec4 pour_b = vec4(0.0);
uniform vec4 prints[8];                // x, z, kind, how deep (0 .. 1)
uniform float wet = 1.0;               // 1 = shiny, 0 = dry
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec2 at;
varying vec3 flat_normal;

float level(float x) {
	float u = clamp((x / half_size.x * 0.5 + 0.5) * 24.0 - 0.5, 0.0, 22.999);
	int k = int(u);
	return mix(fill[k], fill[k + 1], smoothstep(0.0, 1.0, fract(u)));
}

float heap(vec2 p, vec4 s) {
	float d = distance(p, s.xy);
	return s.z * (exp(-d * d * 0.9) + 0.12 * sin(d * 7.0 - TIME * 9.0) * exp(-d * 0.9));
}

float height(vec2 p) {
	return level(p.x) * deep + heap(p, pour_a) + heap(p, pour_b);
}

void vertex() {
	at = VERTEX.xz;
	VERTEX.y += height(at);
	float e = 0.12;
	float dx = height(at + vec2(e, 0.0)) - height(at - vec2(e, 0.0));
	float dz = height(at + vec2(0.0, e)) - height(at - vec2(0.0, e));
	NORMAL = normalize(vec3(-dx, 2.0 * e, -dz));
	flat_normal = NORMAL;
}

float blob(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r) - 1.0;
}

// The outline of a print, below 0 inside; p in metres from its middle, its toes to the camera (+y).
float print_shape(vec2 p, int kind) {
	float d = 9.0;
	if (kind == 1) {           // a duck: two webbed feet
		for (int s = -1; s <= 1; s += 2) {
			vec2 q = p - vec2(0.24 * float(s), 0.1 * float(s));
			q.x += q.y * 0.15 * float(s);
			float toes = 0.16 + 0.05 * cos(q.x * 34.0);
			d = min(d, max(abs(q.x) - 0.06 - max(q.y + 0.2, 0.0) * 0.36, max(-q.y - 0.22, q.y - toes)) * 5.0);
		}
	} else if (kind == 2) {    // a paw
		d = blob(p, vec2(0.0, -0.1), vec2(0.27, 0.22));
		for (int k = 0; k < 4; k++) {
			float a = (float(k) - 1.5) * 0.55;
			d = min(d, blob(p, vec2(sin(a) * 0.36, cos(a) * 0.36 - 0.06), vec2(0.09, 0.12)));
		}
	} else if (kind == 3) {    // a dinosaur: three thick toes
		d = blob(p, vec2(0.0, -0.16), vec2(0.24, 0.24));
		for (int k = -1; k <= 1; k++) {
			vec2 q = p - vec2(0.0, -0.1);
			float a = float(k) * 0.6;
			q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
			d = min(d, blob(q, vec2(0.0, 0.3), vec2(0.11, 0.3)));
		}
	} else if (kind == 4) {    // a frog: two hands with round finger tips
		for (int s = -1; s <= 1; s += 2) {
			vec2 q = p - vec2(0.27 * float(s), 0.0);
			d = min(d, blob(q, vec2(0.0), vec2(0.13)));
			for (int k = -1; k <= 1; k++) {
				d = min(d, blob(q, vec2(sin(float(k) * 0.7), cos(float(k) * 0.7)) * 0.27, vec2(0.075)));
			}
		}
	} else if (kind == 5) {    // a heart
		vec2 q = vec2(abs(p.x), p.y + 0.12);
		d = min(blob(q, vec2(0.17, 0.2), vec2(0.21)), max(q.x + (0.12 - q.y) * 0.75 - 0.42 + 0.0, -q.y - 0.32 + q.x * 0.9) * 4.0);
		d = min(d, (abs(q.x) + abs(q.y + 0.0) - 0.3) * 3.5);
	} else if (kind == 6) {    // the mole, flat on his belly
		d = blob(p, vec2(0.0, -0.1), vec2(0.62, 0.72));
		d = min(d, blob(p, vec2(0.0, 0.72), vec2(0.46, 0.4)));
		for (int s = -1; s <= 1; s += 2) {
			vec2 c = vec2(0.95 * float(s), 0.42);
			d = min(d, blob(p, vec2(0.65 * float(s), 0.25), vec2(0.3, 0.16)));
			d = min(d, blob(p, c, vec2(0.2)));
			for (int k = -1; k <= 1; k++) {
				d = min(d, blob(p, c + vec2(0.14 * float(k), 0.24), vec2(0.07, 0.13)));
			}
			d = min(d, blob(p, vec2(0.32 * float(s), -0.86), vec2(0.2, 0.24)));
		}
		d = min(d, blob(p, vec2(0.0, 1.14), vec2(0.14, 0.12)));
	}
	return d;
}

float dent(vec2 p) {
	float most = 0.0;
	for (int k = 0; k < PRINTS; k++) {
		vec4 s = prints[k];
		if (s.w <= 0.0 || distance(p, s.xy) > 1.7) {
			continue;
		}
		most = max(most, smoothstep(0.22, -0.16, print_shape((p - s.xy) / 1.25, int(s.z))) * s.w);
	}
	return most;
}

void fragment() {
	float e = 0.03;
	float here = dent(at);
	vec2 slope = vec2(dent(at + vec2(e, 0.0)) - dent(at - vec2(e, 0.0)), dent(at + vec2(0.0, e)) - dent(at - vec2(0.0, e))) / (2.0 * e);
	float grain = texture(noise_tex, at * 0.35).r;
	float fine = texture(noise_tex, at * 1.9).g;
	vec3 n = normalize(normalize(flat_normal) + vec3(slope.x, 0.0, slope.y) * 0.16 + vec3(grain - 0.5, 0.0, fine - 0.5) * 0.18);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * n, 0.0)).xyz);
	vec3 color = mix(vec3(0.27, 0.28, 0.30), vec3(0.37, 0.37, 0.38), grain * 0.7 + fine * 0.3);
	color = mix(color, vec3(0.52, 0.51, 0.49), 1.0 - wet);
	ALBEDO = color * (1.0 - 0.42 * here);
	ROUGHNESS = mix(0.85, 0.28 + 0.25 * fine, wet);
	SPECULAR = 0.5;
}
