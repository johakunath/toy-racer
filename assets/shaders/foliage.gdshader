shader_type spatial;
// Leaves of the trees and bushes (Foliage). Each card is one leaf cluster: those of a crown turn
// to the camera (COLOR.a = 1, corners in UV2), fir boughs stay where they grow. Lit by the soft
// normal of the crown, light shines through against the sun, the wind moves crown and leaves.
render_mode cull_disabled, world_vertex_coords, alpha_to_coverage;

uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 color_deep : source_color = vec3(0.1, 0.35, 0.12);
uniform vec3 color_bright : source_color = vec3(0.45, 0.7, 0.2);
uniform vec3 color_odd : source_color = vec3(0.65, 0.75, 0.25);
uniform vec2 wind_dir = vec2(0.92, 0.4);
uniform float wind = 1.0;
uniform float snow = 0.0;   // snow lying on the boughs (firs on the mountain)

varying vec3 tree;
varying vec3 crown_normal;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 local = VERTEX - origin;
	float up = local.y / max(size, 0.001);
	float t = TIME * 1.3;
	vec2 dir = normalize(wind_dir);
	float gust = 0.5 + 0.5 * sin(dot(origin.xz, dir) * 0.16 - t);
	// The whole tree leans a little with the gust, every cluster trembles on its own.
	local.xz += dir * (0.25 + gust) * up * up * 0.016 * size * wind;
	float phase = COLOR.g * 6.28 + dot(origin.xz, vec2(0.7, 1.3));
	vec3 tremble = vec3(sin(t * 2.3 + phase), sin(t * 2.9 + phase * 1.7), cos(t * 2.1 + phase * 1.3));
	local += tremble * 0.0042 * size * (0.4 + gust) * wind * mix(UV2.x, 1.0, COLOR.a);
	VERTEX = origin + local;
	if (COLOR.a > 0.5) {
		VERTEX += (INV_VIEW_MATRIX[0].xyz * UV2.x + INV_VIEW_MATRIX[1].xyz * UV2.y) * size;
		// The corners bend back a little, so a cluster is a cushion and not a card.
		VERTEX -= normalize(NORMAL) * length(UV2) * 0.25 * size;
	}
	crown_normal = normalize(NORMAL);
	tree = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec4 tex = texture(leaves, UV);
	// Small mipmaps lose alpha: keep far crowns as thick as near ones.
	vec2 texels = UV * vec2(textureSize(leaves, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels)))));
	ALPHA = clamp(tex.a * (1.0 + mip * 0.35), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = texels;
	float light = tex.r * (0.72 + 0.56 * COLOR.r) + (COLOR.b - 0.5) * 0.22 + (tex.g - 0.5) * 0.18 + (COLOR.g - 0.5) * 0.12;
	vec3 c = mix(color_deep * 0.8, color_bright, smoothstep(0.12, 0.95, light));
	// Every tree has its own tone; some lean to the odd colour, more so at the top.
	c = mix(c, color_odd * (0.55 + 0.6 * tex.r), smoothstep(0.55, 1.0, tree.r) * 0.5 * (0.4 + 0.6 * COLOR.b));
	c *= 0.86 + 0.28 * tree.g;
	float cap = snow * smoothstep(0.34, 0.62, tex.r * 0.5 + COLOR.r * 0.3 + crown_normal.y * 0.35 + (tex.g - 0.5) * 0.25 + (tree.b - 0.5) * 0.12);
	c = mix(c, vec3(0.82, 0.89, 0.98) * (0.72 + 0.4 * tex.r), cap);
	ALBEDO = c;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	BACKLIGHT = c * vec3(0.55, 0.6, 0.35) * (1.0 - cap * 0.6);
	AO = COLOR.r * mix(0.5, 1.0, tex.b);
	AO_LIGHT_AFFECT = 0.3;
	// Each leaf tips its own way, so the sun glitters on the crown.
	float a = tex.g * 6.2832;
	vec3 n = normalize(crown_normal + vec3(cos(a), 0.3, sin(a)) * 0.42);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
