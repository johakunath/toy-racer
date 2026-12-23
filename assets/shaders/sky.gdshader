shader_type sky;
// Outdoor sky: a deep gradient, haze over the horizon, a glowing sun, and big rendered clouds
// (tools/make_clouds.py). The cloud panorama is turned so its light comes from our sun.

uniform vec3 top : source_color = vec3(0.12, 0.36, 0.86);
uniform vec3 middle : source_color = vec3(0.32, 0.6, 0.95);
uniform vec3 horizon : source_color = vec3(0.72, 0.86, 0.98);
uniform vec3 ground : source_color = vec3(0.32, 0.5, 0.36);
uniform vec3 cloud_sun : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.68, 0.92);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.9, 0.7);
uniform float cloud_light = 1.5;
uniform float glow_size = 1.0;
uniform vec3 to_sun = vec3(0.0, 0.7, 0.7);
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable, hint_default_transparent;

void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	c = mix(c, top, smoothstep(0.12, 0.75, up));
	float near_sun = max(dot(d, normalize(to_sun)), 0.0);
	c += sun_glow * (pow(near_sun, 6.0 / glow_size) * 0.16 + pow(near_sun, 48.0 / glow_size) * 0.35);
	if (d.y > -0.02) {
		vec2 f = normalize(to_sun.xz);
		vec2 r = vec2(-f.y, f.x);
		float u = 0.5 + atan(dot(d.xz, r), dot(d.xz, f)) / TAU;
		float v = 1.0 - asin(clamp(d.y, 0.0, 1.0)) / (PI * 0.5);
		vec4 cl = textureLod(clouds, vec2(u, min(v, 0.995)), 0.0);
		vec3 lit = cloud_sun * cl.r * cloud_light + cloud_shade * (0.42 + 0.5 * cl.g);
		// A bright rim where the sun stands behind a cloud.
		lit += sun_glow * pow(near_sun, 14.0) * (1.0 - cl.a) * 1.2;
		// Far clouds drown in the haze.
		lit = mix(lit, horizon * 1.05, (1.0 - smoothstep(0.02, 0.24, up)) * 0.55);
		c = mix(c, lit, cl.a * smoothstep(0.0, 0.05, d.y));
	} 
	if (!AT_CUBEMAP_PASS) {
		c += sun_glow * smoothstep(0.99925, 0.9997, near_sun) * 14.0 * step(0.0, d.y);
	}
	c = mix(c, mix(horizon, ground, smoothstep(0.0, 0.35, -d.y)), step(d.y, 0.0));
	COLOR = c;
}
