shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// The scarf's loose end between two points of the world: one still strip (x -1 .. 1 across, z 0 .. 1
// along), hung up and made to flutter here. Same wool as scarf.gdshader.
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(0.0, 0.0, 1.0);
uniform float wide = 0.5;
uniform vec3 a : source_color = vec3(0.93, 0.20, 0.17);
uniform vec3 b : source_color = vec3(1.0, 0.95, 0.86);
uniform vec3 c : source_color = vec3(1.0, 0.74, 0.12);
uniform vec3 d : source_color = vec3(0.20, 0.55, 0.92);

void vertex() {
	float u = UV.y;
	vec3 side = normalize(cross(to - from, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0));
	float free = sin(u * 3.14159);
	VERTEX = mix(from, to, u) + vec3(0.0, -free * 1.5 + (UV.x - 0.5) * 2.0 * wide, 0.0) + side * sin(u * 9.0 - TIME * 6.0) * 0.22 * free;
	NORMAL = normalize(side + vec3(0.0, 0.4, 0.0));
}

void fragment() {
	float s = fract(UV.y * 3.8) * 4.0;
	vec3 color = s < 1.0 ? a : (s < 2.0 ? b : (s < 3.0 ? c : d));
	vec2 k = vec2(UV.x * 14.0, UV.y * 76.0);
	float v = abs(fract(k.x) - 0.5);
	float loop = 0.5 + 0.5 * sin((k.y + v * 1.6) * 6.2831);
	float fade = clamp(1.0 - fwidth(k.y) * 1.4, 0.0, 1.0);
	ALBEDO = color * mix(0.86, mix(0.62, 1.06, loop) * mix(0.8, 1.05, smoothstep(0.5, 0.2, v)), fade);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + VIEW);  // evenly lit from both sides
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
