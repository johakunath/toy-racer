// Wax crayon on paper: strokes with the paper's tooth showing through. Needs noise_tex
// (surface.gdshaderinc).

#include "crayon_strokes.gdshaderinc"

// How much wax lies at p (0..1): x runs along the strokes, y across them, in metres. `press` 0..1:
// how hard the child pressed. `size` = metres of one stroke's width.
float wax(vec2 p, float press, float size) {
	float tooth = texture(noise_tex, p * 0.23).b * 0.6 + texture(noise_tex, p.yx * 0.61 + 0.37).b * 0.4;
	float full = to_and_fro(p / size) * (0.5 + press * 0.75) - tooth;
	// Far away the strokes are finer than a pixel: the mean colour stays.
	float blur = clamp(length(fwidth(p)) * 1.3 / size - 0.15, 0.0, 1.0);
	return mix(smoothstep(-0.1, 0.12, full), clamp(0.5 + press * 0.55, 0.0, 1.0), blur);
}

// The white of the sheet with its fibres.
vec3 sheet(vec2 p) {
	float fibre = texture(noise_tex, p * 0.31).b * 0.6 + texture(noise_tex, p * vec2(1.7, 0.6)).b * 0.4;
	return vec3(0.9, 0.875, 0.8) * (0.94 + 0.12 * fibre);
}
