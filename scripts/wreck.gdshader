shader_type spatial;
render_mode cull_disabled;
// 가라앉은 것들: UV.x = 재질(0 녹슨 철, 1 썩은 나무, 2 바위, 3 섬유 강화 플라스틱, 4 놋쇠와 구리, 5 유리와 도자기), COLOR = 처음 칠. 위쪽 면에는 모래와 이끼가 앉는다
#include "res://scripts/shade.gdshaderinc"
#include "res://scripts/deep.gdshaderinc"
#include "res://scripts/lamps.gdshaderinc"
uniform float age = 1.0; // 1 오래 잠겨 있던 것, 0 새것
varying vec3 op; varying vec3 wp; varying vec3 wn; varying flat float kind; varying flat vec3 sd;
float vn(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); vec2 u = i.xy + i.z * vec2(37.0, 17.0); float a = mix(mix(h21(u), h21(u + vec2(1, 0)), f.x), mix(h21(u + vec2(0, 1)), h21(u + vec2(1, 1)), f.x), f.y); u += vec2(37.0, 17.0); return mix(a, mix(mix(h21(u), h21(u + vec2(1, 0)), f.x), mix(h21(u + vec2(0, 1)), h21(u + vec2(1, 1)), f.x), f.y), f.z); }
void vertex() {
	kind = floor(UV.x + .5); op = VERTEX; sd = fract(MODEL_MATRIX[3].xyz * vec3(.137, 0.0, .091)) * 9.0;
	if (kind > 1.5 && kind < 2.5) VERTEX += NORMAL * (vn(VERTEX * 2.3 + sd) - .5) * .55 + NORMAL * (vn(VERTEX * 6.0 + sd) - .5) * .16;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL;
}
void fragment() {
	int k = int(kind + .5); vec3 g = normalize(cross(dFdy(wp), dFdx(wp))); vec3 n = k == 2 ? normalize(g * .45 + normalize(wn)) : normalize(wn); if (!FRONT_FACING && k != 2) n = -n; vec3 q = op + sd; float a = vn(q * 1.7), b = vn(q * 7.0), d = vn(q * 29.0); vec3 c = pow(COLOR.rgb, vec3(2.2)); float rg = .8, met = 0.0, sp = .3;
	if (k == 0) { float r = smoothstep(.30, .52, a * .45 + b * .35 + d * .2 - .16 * (1.0 - age)); vec3 rust = mix(vec3(.10, .036, .014), vec3(.24, .095, .030), b * .6 + d * .4); c = mix(c * (.6 + .4 * d), rust, r * mix(.35, 1.0, age)); n = normalize(n + (vec3(b, d, a) - .5) * .35 * r); }
	else if (k == 1) { float gr = vn(vec3(q.x * 60.0, q.y * 3.0, q.z * 60.0)) * .5 + vn(vec3(q.x * 9.0, q.y * 34.0, q.z * 2.2)) * .5; float pl = abs(fract(op.y * 3.6 + .02 * b) - .5) * 2.0; c *= (.45 + .8 * gr) * mix(.25, 1.0, smoothstep(.02, .14, 1.0 - pl)); c = mix(c, c * vec3(.55, .62, .5), a * age); n = normalize(n + (vec3(gr, b, d) - .5) * .3); }
	else if (k == 2) { c *= .55 + .7 * a * b + .3 * d; n = normalize(n + (vec3(b, a, d) - .5) * .5); }
	else if (k == 3) { c = mix(c, vec3(.20, .21, .15), smoothstep(.35, .8, a * .6 + b * .4) * .7 * age); rg = .5; }
	else if (k == 4) { c = mix(c, vec3(.06, .19, .15), smoothstep(.45, .7, a * .5 + b * .5) * age * .8); met = .8 * (1.0 - .6 * age); rg = .42 + .3 * b; sp = .5; }
	else { rg = .18 + .5 * b * age; sp = .6; c = mix(c, vec3(.16, .17, .11), smoothstep(.5, .8, b) * .6 * age); }
	float up = clamp(n.y, 0.0, 1.0); float algae = smoothstep(.38, .72, a * .55 + d * .25 + up * .3) * age; c = mix(c, mix(vec3(.040, .062, .020), vec3(.085, .075, .030), b), algae * (k == 4 || k == 5 ? .3 : .62)); // 이끼
	float barn = smoothstep(.72, .84, vn(q * 21.0) * .8 + d * .2) * smoothstep(.45, .7, vn(q * 1.1 + 5.0)) * age; c = mix(c, vec3(.30, .29, .24) * (.5 + .7 * d), barn * .7 * step(float(k), 3.5)); // 따개비
	float silt = smoothstep(.55, .95, up) * smoothstep(.25, .7, b * .4 + a * .6) * age; c = mix(c, vec3(.30, .25, .17), silt * .75);
	c *= 1.0 + 2.6 * sunnet(wp, up, night_k); ALBEDO = c; ROUGHNESS = rg; METALLIC = met; SPECULAR = sp; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
