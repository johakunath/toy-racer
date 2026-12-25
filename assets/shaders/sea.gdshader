shader_type spatial;
// The sea of Sandburg-Strand: turquoise over the sand near the shore, deep blue farther out, swell
// that rolls in and breaks, and waves that run up the beach with a lace of foam and slide back.
// Opaque: where no water is just now, the pixel is left out and the wet sand shows.
render_mode cull_disabled;
#include "water.gdshaderinc"
#include "shore.gdshaderinc"

uniform vec3 shallow_color : source_color = vec3(0.16, 0.72, 0.72);
uniform vec3 middle_color : source_color = vec3(0.02, 0.42, 0.6);
uniform vec3 deep_color : source_color = vec3(0.01, 0.15, 0.4);
uniform vec3 bed_color : source_color = vec3(0.86, 0.74, 0.5);
global uniform float night;
uniform vec3 haze_color : source_color = vec3(0.62, 0.84, 0.96);

varying vec3 world;

float swell_phase(float ds, float x, float t) {
	return ds * 0.42 + t * 1.15 + sin(x * 0.045) * 1.2 + sin(x * 0.017 + 2.0) * 1.7;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ds = world.z - shore_z(world.x);
	float far = smoothstep(30.0, 120.0, ds);
	float wave = sin(swell_phase(ds, world.x, TIME));
	float high = (0.17 + 0.2 * far) * smoothstep(0.5, 9.0, ds);
	world.y = SEA_Y + max(-ds, 0.0) * 0.06 + 0.05 + (wave * abs(wave) + 0.2) * high;
	VERTEX.y = world.y - MODEL_MATRIX[3].y;
}

void fragment() {
	float t = TIME;
	vec2 p = world.xz;
	float ds = p.y - shore_z(p.x);
	float away = length(VERTEX);
	float calm = 1.0 / (1.0 + away * 0.025);
	vec3 n1 = noise_d(p * 0.55 + vec2(t * 0.2, -t * 0.3));
	vec3 n2 = noise_d(p * 1.5 - vec2(t * 0.3, t * 0.35) + 11.0);
	vec3 n3 = noise_d(p * 3.7 + vec2(-t * 0.4, t * 0.3) + 23.0);
	float lace = n1.x * 0.7 + n2.x * 0.3 + n3.x * 0.12;
	float edge = ds + run_up(p.x, t) + lace * 0.8;   // metres from the water's edge
	if (edge < 0.0) {
		discard;
	}
	float phase = swell_phase(ds, p.x, t);
	float wave = sin(phase);
	float slope_z = cos(phase) * abs(wave) * 0.3 * smoothstep(0.5, 9.0, ds) * calm;

	vec2 slope = (n1.yz * 0.13 + n2.yz * 0.12 + n3.yz * 0.1 * calm) * calm;
	float depth = clamp(ds * 0.035 + n1.x * 0.05, 0.0, 1.0);
	vec3 bed = bed_color * (0.6 + 0.65 * caustics(p * 0.8 + slope * 2.0, t));
	vec3 col = mix(shallow_color, middle_color, smoothstep(0.04, 0.45, depth));
	col = mix(col, deep_color, smoothstep(0.4, 1.0, depth));
	col = mix(bed * mix(vec3(0.8, 0.95, 0.9), shallow_color * 1.7, smoothstep(0.0, 0.16, depth)), col, smoothstep(0.0, 0.3, depth));
	// Light shines through the crests, here and there (even stripes would look painted).
	float patchy = mix(1.0, smoothstep(-0.25, 0.5, noise_d(p * vec2(0.035, 0.06) + t * 0.02).x), smoothstep(12.0, 30.0, ds));
	col += vec3(0.04, 0.2, 0.17) * smoothstep(0.3, 1.0, wave) * patchy * smoothstep(1.0, 8.0, ds) * (1.0 - 0.7 * smoothstep(20.0, 80.0, ds));

	// Foam: at the edge, a net behind it, and the breakers.
	float net = 1.0 - smoothstep(0.02, 0.16, abs(noise_d(p * 1.15 + slope * 1.5 + vec2(0.0, t * 0.12)).x + n3.x * 0.12));
	float foam = 1.0 - smoothstep(0.16, 0.5, edge);
	foam = max(foam, net * (1.0 - smoothstep(0.4, 5.5, edge)) * 0.85);
	float breaker = smoothstep(0.52, 0.95, wave + n1.x * 0.5 + n2.x * 0.3) * (1.0 - smoothstep(7.0, 17.0, ds)) * smoothstep(0.5, 3.0, ds);
	foam = max(foam, breaker * (0.65 + 0.5 * net));
	float caps = smoothstep(0.93, 1.05, wave + n1.x * 0.55) * smoothstep(0.1, 0.5, noise_d(p * 0.05 + t * 0.03).x);
	foam = clamp(max(foam, caps * 0.6 * calm), 0.0, 1.0);

	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y - slope_z));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), foam * 0.6));
	ALBEDO = mix(col, vec3(0.97, 1.0, 1.0), foam);
	ROUGHNESS = mix(0.08 + 0.2 * (1.0 - calm), 0.8, foam);
	SPECULAR = 0.5;
	float haze = 1.0 - exp(-max(away - 60.0, 0.0) * 0.0022);
	FOG = vec4(haze_color * mix(vec3(1.0), vec3(0.07, 0.1, 0.22), night), haze);
	NORMAL = normalize((VIEW_MATRIX * vec4(n * (FRONT_FACING ? 1.0 : 1.0), 0.0)).xyz);
}
