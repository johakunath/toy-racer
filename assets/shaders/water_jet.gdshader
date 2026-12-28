shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_schlick_ggx;
// Water from the hose: a tube (x, y round, z 0..1 along) bent in the shader from `from` to `to`
// (both in the node's own space), rising by `sag` in the middle, streaks running along it.
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(0.0, 0.0, 1.0);
uniform float sag = 2.0;
uniform float radius_start = 0.2;
uniform float radius_end = 0.6;
uniform float pressure : hint_range(0.0, 1.0) = 1.0;  // 0 = shut: the jet has not left the nozzle
varying float along;
varying float around;

vec3 path(float t) {
	return mix(from, to, t) + vec3(0.0, sag * 4.0 * t * (1.0 - t), 0.0);
}

void vertex() {
	float t = VERTEX.z * pressure;
	along = VERTEX.z;
	around = UV.x;
	vec3 ahead = normalize(path(t + 0.01) - path(t - 0.01));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	vec3 up = cross(ahead, side);
	float r = mix(radius_start, radius_end, t * t);
	r *= 1.0 + 0.16 * sin(t * 26.0 - TIME * 34.0) * t;
	vec3 out_dir = side * VERTEX.x + up * VERTEX.y;
	VERTEX = path(t) + out_dir * r;
	NORMAL = out_dir;
}

void fragment() {
	float streak = sin(around * 25.13 + sin(along * 9.0) * 1.5) * 0.5 + 0.5;
	float run = sin(along * 46.0 - TIME * 42.0 + around * 12.566) * 0.5 + 0.5;
	float foam = smoothstep(0.55, 0.95, streak * 0.55 + run * 0.6);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = mix(vec3(0.16, 0.55, 0.95), vec3(0.95, 0.99, 1.0), clamp(foam + rim * 0.7, 0.0, 1.0));
	EMISSION = ALBEDO * 0.22;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	ALPHA = clamp(0.72 + foam * 0.25 + rim * 0.2, 0.0, 1.0) * smoothstep(1.0, 0.93, along) * step(0.02, pressure);
}
