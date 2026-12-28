shader_type spatial;
// The giant sheet of squared drawing paper of "Strecke malen": printed squares, and meadows, sand
// and water a child has scribbled on it. Far away the meadow closes up to the hills in the sky.
#include "surface.gdshaderinc"
#include "crayon.gdshaderinc"
global uniform float night;
global uniform float wetness;

uniform float squares = 3.2;     // metres
uniform float scribbles = 1.0;   // 0 = the empty sheet
uniform float far_green = 1.0;

varying vec3 world;

float hash(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float away = length(world - CAMERA_POSITION_WORLD);
	vec3 c = sheet(p);
	// Printed squares.
	vec2 g = abs(fract(p / squares + 0.5) - 0.5) * squares;
	vec2 w = fwidth(p) * 0.8;
	vec2 ruled = (1.0 - smoothstep(vec2(0.03), vec2(0.03) + w + 0.01, g)) * clamp(0.05 / max(w, vec2(0.01)), 0.0, 1.0);
	c = mix(c, vec3(0.3, 0.52, 0.8), max(ruled.x, ruled.y) * 0.62);
	if (scribbles > 0.0) {
		// Meadows: each patch is filled with strokes in a direction of its own.
		vec3 big = texture(noise_tex, p * 0.0052 + 0.13).rgb;
		vec3 mid = texture(noise_tex, turn(p, 0.6) * 0.017).rgb;
		float where = big.r * 0.75 + mid.g * 0.25 + smoothstep(110.0, 300.0, away) * far_green * 0.6;
		float meadow = smoothstep(0.42, 0.47, where);
		vec2 cell = floor(turn(p, 0.35) / 26.0);
		float lean = floor(hash(cell) * 4.0) * 0.72 + 0.3;
		vec3 green = mix(vec3(0.1, 0.42, 0.07), vec3(0.3, 0.62, 0.06), smoothstep(0.25, 0.75, mid.r));
		float strokes = wax(turn(p, lean), 0.62, 0.62);
		c = mix(c, green, strokes * meadow * scribbles);
		// A dark line where the green ends, like every child draws it.
		float rim = smoothstep(0.045, 0.0, abs(where - 0.445)) * (1.0 - smoothstep(60.0, 160.0, away));
		c = mix(c, vec3(0.04, 0.24, 0.05), rim * wax(p + big.rg * 3.0, 0.75, 0.5) * scribbles);
		// A second colour over some of it: buttercups and sand.
		float sunny = smoothstep(0.86, 0.93, mid.b * 0.4 + big.g * 0.75) * (1.0 - meadow);
		c = mix(c, vec3(0.95, 0.62, 0.05), wax(turn(p, 1.1), 0.5, 0.55) * sunny * scribbles);
	}
	ALBEDO = c;
	// Paper is whiter than the tone mapping lets a lit surface be, without bleaching the wax.
	EMISSION = c * mix(0.3, 0.02, night) * (1.0 - 0.6 * wetness);
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
}
