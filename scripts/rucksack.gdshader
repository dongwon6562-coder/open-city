shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
#include "res://scripts/shade.gdshaderinc"
global uniform float indoor_k;
// 배낭(tools/people/rucksack.py). UV = (길이 m, 폭 -1..1), UV2 = (재질 번호 + 그늘, 바느질 골), COLOR = 천 색 배율
varying flat float mid; varying float ao_; varying float seam; varying vec3 op; varying vec3 on; varying vec3 tint;
float h3(vec3 p) { p = fract(p * .3183099 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { mid = floor(UV2.x + .02); ao_ = clamp((UV2.x - mid) / .9, 0.0, 1.0); seam = UV2.y; op = VERTEX; on = NORMAL; tint = COLOR.rgb; }
vec3 lump(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v), py = dFdy(v); vec3 r1 = cross(py, n), r2 = cross(n, px); float det = dot(px, r1); vec3 o = max(abs(det), 1e-12) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); float l = dot(o, o); return l > 1e-24 && l < 1e12 ? o * inversesqrt(l) : n;
}
void fragment() {
	int k = int(mid + .5); vec3 N = NORMAL, c; float rough = .82, spec = .28, met = 0.0, h = 0.0; float px = length(fwidth(op)) + 1e-5; float near_ = clamp(1.5 - px * 420.0, 0.0, 1.0), fine = clamp(1.5 - px * 1300.0, 0.0, 1.0);
	float big = n3(op * 19.0), mid_ = n3(op * 61.0), sm = n3(op * 240.0); vec2 q = abs(on.x) > .6 ? op.zy : abs(on.y) > .7 ? op.xz : op.xy; vec2 t = q * 1900.0; float weave = sin(t.x) * sin(t.y);
	if (k == 0 || k == 1) { // 코듀라 천: 굵은 실, 스친 자리는 바래고 접힌 골은 짙다
		c = k == 0 ? vec3(.032, .058, .078) : vec3(.016, .018, .020); c *= .82 + .30 * big + .14 * mid_; float fold = n3(op * vec3(34.0, 15.0, 34.0) + 7.0) - n3(op * vec3(17.0, 41.0, 17.0)); h = fold * .0042 + (mid_ - .5) * .0010 + weave * .00010 * fine; c *= 1.0 + clamp(fold, -.5, .5) * .22 + weave * .10 * fine;
		float wear = smoothstep(.30, .9, seam) * smoothstep(.35, .7, mid_ * .6 + sm * .4); c = mix(c, c * 1.9 + .012, wear * .45); h += .0012 * sin((op.y + op.x * .8 + op.z) * 330.0 + mid_ * 5.0) * seam; c *= 1.0 - .25 * smoothstep(.75, 1.0, seam);
		float dust = smoothstep(.16, .0, op.y) * smoothstep(.35, .75, big * .6 + mid_ * .5); c = mix(c, vec3(.11, .095, .075), dust * .30); c *= k == 0 ? tint : mix(vec3(1.0), tint, .4);
	} else if (k == 2 || k == 9) { c = vec3(.017, .020, .023) * (.85 + .3 * mid_); float r = sin(UV.x * 1900.0) * .5 + sin(UV.y * 22.0 + step(0.0, sin(UV.x * 950.0)) * 3.14) * .5; h = r * .00016 * near_; c *= 1.0 + .25 * r * near_; c *= 1.0 - .35 * smoothstep(.06, .02, abs(abs(UV.y) - .78)); if (k == 9) c = vec3(.62, .30, .045) * (.8 + .3 * mid_); }
	else if (k == 3) { // 지퍼: 천 띠 가운데 이가 맞물린다
		float a = abs(UV.y); float tape = smoothstep(.34, .40, a); float z = sin(UV.x * 2200.0 + step(0.0, UV.y) * 3.14); float aa = clamp(1.6 - px * 900.0, 0.0, 1.0); c = mix(vec3(.030, .032, .034) * (1.0 + .8 * z * aa), vec3(.013, .015, .017), tape); h = (1.0 - tape) * (.0009 + .0004 * z * aa); rough = mix(.38, .85, tape); spec = mix(.5, .25, tape); float st = smoothstep(.05, .02, abs(a - .72)) * step(.3, fract(UV.x * 330.0)); c += st * .035 * near_; h += st * .0002;
	} else if (k == 4) { c = vec3(.014) * (.9 + .3 * mid_); rough = .36; spec = .5; c += .012 * smoothstep(.62, .75, sm); }
	else if (k == 5) { c = vec3(.46, .44, .40); rough = .34; met = 1.0; }
	else if (k == 6) { vec2 g = q * 260.0; g.x += .5 * mod(floor(g.y), 2.0); float d = length(fract(g) - .5); c = vec3(.020, .022, .024) * mix(.85, smoothstep(.18, .36, d) * .8 + .35, near_); h = smoothstep(.15, .38, d) * .0006 * near_; }
	else if (k == 7) { vec2 g = mat2(vec2(.707, .707), vec2(-.707, .707)) * UV * 420.0; vec2 f = abs(fract(g) - .5); float w = smoothstep(.20, .34, max(f.x, f.y)); c = mix(vec3(.006), vec3(.022, .026, .029), mix(.62, w, near_)); h = w * .0006 * near_ + (big - .5) * .004; rough = .7; }
	else { c = vec3(.155, .072, .030) * (.75 + .35 * mid_ + .15 * sm); vec2 a = abs(UV); float e = max(a.x, a.y); float st = smoothstep(.05, .02, abs(e - .80)) * step(.35, fract((a.x > a.y ? UV.y : UV.x) * 7.0)); c = mix(c, vec3(.42, .33, .20), st * near_); h = -.0006 * smoothstep(.06, .0, abs(e - .80)) + (sm - .5) * .0003; rough = .55; spec = .4; }
	N = lump(N, VERTEX, h); float o = ao_; c *= mix(.45, 1.0, o); float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 4.0); if (k < 2) c += c * rim * .5;
	ALBEDO = c; NORMAL = N; ROUGHNESS = rough; SPECULAR = spec * o; METALLIC = met; vec3 wn_ = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz); float open_ = mix(sky_vis((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0)), 1.0, indoor_k); AO = o * mix(.42, 1.0, open_) * mix(1.0, .62 + .38 * smoothstep(-.7, .8, wn_.y), 1.0 - indoor_k); AO_LIGHT_AFFECT = .22;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
