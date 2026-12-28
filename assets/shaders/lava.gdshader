shader_type spatial;
// The lava lake in the crater of the Dino-Vulkan (DinoLife): bright melt with dark plates of crust,
// bubbles that swell and burst. UV.x = 0 at the shore, 1 in the middle.
render_mode cull_back;
#include "surface.gdshaderinc"
#include "lava.gdshaderinc"

uniform float strength = 1.7;
varying vec3 world;
varying float swell;

// Bubbles: each cell swells one up now and then.
float bubble(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	float beat = fract(t * (0.16 + 0.12 * h.x) + h.y);
	float r = length(fract(p) - 0.3 - 0.4 * h) / (0.12 + 0.2 * beat);
	return (1.0 - smoothstep(0.0, 1.0, r)) * smoothstep(0.0, 0.75, beat) * (1.0 - smoothstep(0.93, 0.97, beat));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	swell = bubble(world.xz * 0.42, TIME) + 0.6 * bubble(world.xz * 0.27 + 7.3, TIME * 0.8);
	VERTEX.y += swell * 0.75 * smoothstep(0.02, 0.15, UV.x) + 0.12 * sin(world.x * 0.6 + TIME * 0.7) * sin(world.z * 0.5 - TIME * 0.5);
}

void fragment() {
	vec4 l = lava_flow(world.xz, vec2(0.25, 0.18), TIME);
	float crust = l.a * (1.0 - smoothstep(0.1, 0.45, swell));
	vec3 fine = textureLod(noise_tex, world.xz * 0.5, 0.0).rgb;
	ALBEDO = mix(vec3(0.05, 0.02, 0.01), vec3(0.045, 0.036, 0.036) * (0.6 + fine.r), crust);
	vec3 glow = l.rgb + vec3(0.5, 0.22, 0.02) * smoothstep(0.35, 0.9, swell);
	EMISSION = glow * strength * (1.0 - crust * 0.985) * (1.0 + 0.6 * (1.0 - smoothstep(0.0, 0.08, UV.x)));
	// No sky mirrored in it: seen flat over the rim, a mirror would turn the red pink.
	ROUGHNESS = 0.92;
	SPECULAR = 0.08;
}
