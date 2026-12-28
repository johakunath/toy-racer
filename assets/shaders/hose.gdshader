shader_type spatial;
// The fire hose of PumpJob: every stroke of the pump sends a fat lump of water through it.
// UV.x runs from the pump (0) to the end (1); lumps[] are where the lumps are (outside 0..1: none).

uniform vec3 color : source_color = vec3(0.93, 0.24, 0.16);
uniform vec3 stripe : source_color = vec3(1.0, 0.82, 0.25);
uniform float lumps[8];
uniform float fat = 0.55;          // metres a lump sticks out
uniform float metres = 10.0;       // of the hose

varying float swell;

void vertex() {
	swell = 0.0;
	for (int k = 0; k < 8; k++) {
		float d = (UV.x - lumps[k]) * metres / 0.75;
		swell = max(swell, exp(-d * d));
	}
	VERTEX += NORMAL * swell * fat;
}

void fragment() {
	float band = step(0.8, fract(UV.x * metres * 0.55));
	ALBEDO = mix(color, stripe, band) * (1.0 + 0.25 * swell);
	ROUGHNESS = mix(0.6, 0.25, swell);
	RIM = 0.4;
	RIM_TINT = 0.5;
}
