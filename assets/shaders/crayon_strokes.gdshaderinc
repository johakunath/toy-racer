// The strokes themselves, before the paper's tooth: two bundles that lean a little differently, as
// a hand going to and fro leaves them. q in stroke widths, x along the strokes.
float to_and_fro(vec2 q) {
	float full = 0.0;
	for (int k = 0; k < 2; k++) {
		float v = q.y + q.x * (k == 0 ? 0.045 : -0.075) + 0.7 * sin(q.x * 0.1 + float(k) * 2.0) + float(k) * 0.5;
		float own = fract(sin(floor(v) * 127.1 + float(k) * 57.3) * 43758.5453);
		float wide = 0.5 + 0.4 * own + 0.22 * sin(q.x * 0.21 + own * 20.0);
		full = max(full, smoothstep(wide + 0.4, wide - 0.2, abs(fract(v) - 0.5) * 2.0) * (0.78 + 0.22 * own));
	}
	return full;
}
