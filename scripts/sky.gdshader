shader_type sky;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_col : source_color;
uniform vec3 sun_dir;
uniform float stars;
uniform float drift;
uniform float cloud;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(horizon, top, pow(smoothstep(0.0, 0.75, h), 0.65));
	float d = max(dot(EYEDIR, sun_dir), 0.0);
	c += sun_col * (pow(d, 6.0) * 0.22 + pow(d, 60.0) * 0.35) * (1.0 - cloud * 0.9);
	if (EYEDIR.y > 0.015) {
		vec2 q = EYEDIR.xz / (EYEDIR.y + 0.12) * 1.3 + drift;
		float n = noise(q) * 0.5 + noise(q * 2.3) * 0.3 + noise(q * 5.1) * 0.2;
		float m = smoothstep(mix(0.52, 0.12, cloud), mix(0.8, 0.62, cloud), n) * smoothstep(0.015, 0.2, EYEDIR.y);
		c = mix(c, mix(horizon, sun_col, (0.35 + 0.4 * pow(d, 3.0)) * (1.0 - cloud * 0.85)) * (1.0 - stars * 0.6), m * 0.75);
		if (!AT_CUBEMAP_PASS) {
			vec2 g = EYEDIR.xz / (EYEDIR.y + 0.4) * 90.0; float s = hash(floor(g));
			c += stars * step(0.985, s) * smoothstep(0.4, 0.0, length(fract(g) - 0.5)) * (1.0 - m) * fract(s * 91.0);
		}
	}
	if (!AT_CUBEMAP_PASS) c += sun_col * smoothstep(0.9988, 0.9993, d) * 3.0 * (1.0 - cloud);
	COLOR = c;
}
