shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// 모닥불: 엇갈려 세운 판마다 다른 불길이 위로 흐른다. UV.y 0 = 바닥
varying flat float sd;
void vertex() { sd = COLOR.r * 17.0 + MODEL_MATRIX[3].x * .37; float t = TIME * 2.6 + sd; VERTEX.x += sin(t * 1.7) * .05 * UV.y; VERTEX.z += cos(t * 1.3) * .05 * UV.y; }
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.0); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y); float t = TIME * 1.9 + sd; float n = n2(vec2(p.x * 2.4 + sd, p.y * 3.0 - t * 1.5)) * .6 + n2(vec2(p.x * 5.5 - sd, p.y * 6.5 - t * 2.9)) * .3 + n2(vec2(p.x * 12.0, p.y * 12.0 - t * 4.2)) * .1;
	p.x += (n - .5) * .7 * p.y; float w = .80 * (1.0 - pow(p.y, 1.3)) * smoothstep(-.05, .16, p.y) + .02; float b = 1.0 - smoothstep(w * .25, w, abs(p.x)); float f = clamp(b * 1.5 - (1.0 - n) * (.5 + 1.25 * p.y), 0.0, 1.0);
	vec3 c = mix(vec3(.55, .07, .005), vec3(1.0, .33, .035), smoothstep(.05, .4, f)); c = mix(c, vec3(1.0, .74, .28), smoothstep(.45, .95, f)); ALBEDO = c * f * 1.25 * (1.0 - .35 * p.y); ALPHA = 1.0;
}
