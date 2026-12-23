// The coast of Sandburg-Strand, the same line as in scripts/track/shore.gd: the land lies north of
// it (smaller z), the sea south. Metres.

const float SEA_Y = -0.5;

float shore_z(float x) {
	float bay = 1.4 * sin(x * 0.05) + 0.6 * sin(x * 0.13 + 1.0);
	float e = (x - 212.0) / 34.0;
	float w = (x + 190.0) / 46.0;
	float cape = 62.0 * exp(-e * e) + 40.0 * exp(-w * w);
	return 12.0 + bay + cape;
}

// How far (metres) the water runs up the sand just now: quickly up, slowly back.
float run_up(float x, float t) {
	float late = sin(x * 0.045) * 0.22 + sin(x * 0.017 + 2.0) * 0.3;
	float c = fract(t / 6.5 + late);
	float up = smoothstep(0.0, 0.32, c) * (1.0 - smoothstep(0.36, 1.0, c));
	float c2 = fract(t / 6.5 + late + 0.5);
	float up2 = smoothstep(0.0, 0.32, c2) * (1.0 - smoothstep(0.36, 1.0, c2));
	return -0.4 + max(up * 4.2, up2 * 2.6);
}
