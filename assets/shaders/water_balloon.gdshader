shader_type spatial;
// A balloon full of water: it wobbles like jelly, more so right after a new gulp (jiggle).

uniform vec3 color : source_color = vec3(1.0, 0.25, 0.42);
uniform vec3 deep : source_color = vec3(0.75, 0.06, 0.3);
uniform float jiggle = 0.0;

void vertex() {
	vec3 n = normalize(VERTEX);
	float a = sin(n.x * 5.0 + TIME * 7.0) * sin(n.y * 4.0 - TIME * 5.5) + 0.6 * sin(n.z * 6.0 + TIME * 8.5);
	VERTEX += n * a * (0.012 + 0.05 * jiggle);
	VERTEX.y *= 1.0 + 0.10 * jiggle * sin(TIME * 16.0);
	VERTEX.xz *= 1.0 - 0.06 * jiggle * sin(TIME * 16.0);
	// It sits heavy: wide below, flat at the bottom.
	VERTEX.xz *= 1.0 - 0.10 * n.y;
	VERTEX.y = max(VERTEX.y, -0.93);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(color, deep, clamp(0.35 - UV.y * 0.2 + rim * 0.3, 0.0, 1.0));
	EMISSION = color * (0.10 + 0.30 * rim);
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.05;
}
