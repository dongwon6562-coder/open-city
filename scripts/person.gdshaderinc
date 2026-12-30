#include "res://scripts/lamps.gdshaderinc"
#include "res://scripts/shade.gdshaderinc"
global uniform float indoor_k;
// 사람의 살과 옷. 정점 색 = (그림 층, 부위). FACE가 켜지면 얼굴(표정, 두피, 수염)까지 다룬다
uniform sampler2DArray face_t : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray skin_t : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray cloth_t : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 top : source_color, instance_index(0) = vec4(1.0);
instance uniform vec4 legs : source_color, instance_index(1) = vec4(1.0);
instance uniform vec4 shoes : source_color, instance_index(2) = vec4(1.0);
instance uniform vec4 inner : source_color, instance_index(3) = vec4(1.0);
instance uniform vec4 body : instance_index(4) = vec4(0.0); // 피부 층, 몸집, 옷 무늬, 땀
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
#ifdef FACE
#include "res://scripts/expr.gdshaderinc"
#else
instance uniform vec4 mood : instance_index(6) = vec4(0.0); // 옷: 쏠리는 쪽, 치마인지
#endif
instance uniform vec4 look : instance_index(7) = vec4(0.0); // 수염, 눈동자 색, 짧은 머리, 눈썹 색
instance uniform vec4 headq : instance_index(8) = vec4(0.0, 0.0, 0.0, 1.0);
varying flat vec2 lay;
varying vec3 at; // 옷: 기본 자세의 자리 / 얼굴: 두피, 수염
varying flat float flesh_;
varying float occ; // 구석의 그늘 (구워 둔 것)
vec3 turn(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() {
	lay = floor(COLOR.xy * 255.0 + .5); occ = COLOR.z; float w = body.y > 0.0 ? body.y : body.y * .4;
#ifdef FACE
	VERTEX += turn(expr(CUSTOM1, CUSTOM2), headq) + NORMAL * CUSTOM0.x * .05 * w; at = vec3(CUSTOM0.yz, 0.0); NORMAL = normalize(NORMAL + turn(expr_n(CUSTOM3, UV2), headq)); if (lay.y > 5.5 && lay.y < 6.5) VERTEX -= turn(vec3(0.0, 0.0, .0016), headq) * clamp(mood.z, 0.0, 1.2); // 크게 웃을 때 올라온 아래 눈꺼풀을 눈알이 뚫지 않게
#else
	VERTEX += NORMAL * CUSTOM0.x * w; at = CUSTOM0.yzw;
	// 옷자락: mood = 쏠리는 쪽(xyz)과 치마인지(w). 바람을 받는 쪽은 몸에 붙고 뒤쪽만 부푼다
	float hem = lay.y > .5 && lay.y < 1.5 || lay.y > 3.5 && lay.y < 4.5 ? smoothstep(1.12, .84, at.y) * smoothstep(.27, .22, abs(at.x)) : lay.y > 1.5 && lay.y < 2.5 ? smoothstep(.86, .42, at.y) * mood.w * 1.15 : 0.0;
	if (hem > .001) {
		float l = length(mood.xyz) + 1e-5; vec3 dir = mood.xyz / l; float side = dot(normalize(NORMAL * vec3(1.0, .3, 1.0)), dir), fold = sin(at.x * 34.0 + at.z * 27.0 + at.y * 11.0);
		VERTEX += mood.xyz * hem * hem * (.25 + .75 * smoothstep(-.6, .9, side)) + NORMAL * fold * hem * min(l * .14, .009);
	}
#endif
	flesh_ = lay.y < .5 || lay.y > 5.5 ? 1.0 : 0.0;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 skin_at(vec2 u, float l, out float fine) {
	vec2 f = (u - vec2(.6345, .18)) / vec2(.365, .6875); vec2 b = vec2(u.x / .76, u.y);
	vec2 fx = dFdx(u), fy = dFdy(u); fine = clamp(1.5 - length(fwidth(u)) * 700.0, 0.0, 1.0);
	if (f.x > 0.0 && f.y > 0.0 && f.y < 1.0) return textureGrad(face_t, vec3(f, l), fx / vec2(.365, .6875), fy / vec2(.365, .6875)).rgb;
	if (b.x > 1.0) { fine = -1.0; return vec3(.34, .085, .075); } // 입 안
	fine *= .5; return textureGrad(skin_t, vec3(b, l), fx / vec2(.76, 1.0), fy / vec2(.76, 1.0)).rgb;
}
vec3 bend(vec3 n, vec3 v, vec2 uv, vec2 g) { // 접선 없이 노멀맵 쓰기
	vec3 px = dFdx(v), py = dFdy(v); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 a = cross(py, n), b = cross(n, px);
	vec3 T = a * ux.x + b * uy.x, B = a * ux.y + b * uy.y; float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); return normalize(n + (T * g.x + B * g.y) * m);
}
#ifdef FACE
#define TOOTH mix(.22, 1.0, at.x)
#else
#define TOOTH 1.0
#endif
#ifndef FACE
// 윗옷의 주름(m): 팔꿈치와 소매는 팔을 가로질러, 몸통은 겨드랑이와 허리에서 비스듬히 접힌다. p = 기본 자세의 자리
float crease(vec3 p) {
	float ax = abs(p.x), s = ax * .72 - p.y * .69, arm = smoothstep(.20, .27, ax); float w = sin(p.z * 26.0 + p.x * 9.0) * .9 + sin(p.y * 13.0 - p.z * 17.0 + p.x * 7.0) * 1.3;
	float a = sin(s * 118.0 + w * 1.7) * (.35 + .65 * sin(s * 31.0 + w) * sin(p.z * 19.0 + s * 9.0)); float t = sin(p.y * 74.0 + ax * 46.0 + w * 2.1) * smoothstep(-.2, .9, sin(p.y * 15.0 + p.x * 12.0 + w));
	float low = smoothstep(1.22, 1.0, p.y) * .8 + .22 + smoothstep(.10, .2, ax) * .4; float big = sin(p.y * 27.0 + ax * 24.0 * sign(p.x + .02) + w * 1.9 + p.z * 11.0) * (.5 + .5 * sin(p.y * 9.0 - p.x * 14.0 + w * 1.3)); // 천이 접힌 큰 주름
	return mix(t * low * .0016 + big * low * .0052, a * .0017 + big * .0040, arm);
}
vec3 lump(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v), py = dFdy(v); vec3 r1 = cross(py, n), r2 = cross(n, px); float det = dot(px, r1); return normalize(max(abs(det), 1e-20) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
#endif
void fragment() {
	float wet = 0.0; vec3 c; float rough = .85, spec = .2; vec3 N = NORMAL; int slot = int(lay.y + .5);
	if (slot == 0) {
		float fine; c = skin_at(UV, body.x, fine); if (fine < 0.0) { fine = 0.0; wet = .42; } float l = dot(c, vec3(.35, .5, .15));
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); float lx = dFdx(l), ly = dFdy(l); vec3 r1 = cross(py, N), r2 = cross(N, px); float det = dot(px, r1);
		N = normalize(max(abs(det), 1e-20) * N - sign(det) * (lx * r1 + ly * r2) * .0032 * fine / max(l, .12)); // 피부 그림의 밝고 어두움을 모공과 주름의 높낮이로
		rough = .56 - .1 * (l - .3); spec = .4;
#ifdef FACE
		float gr = hash(floor(UV * 1500.0)); float stub = look.x * smoothstep(.05, .75, at.y); vec3 hc = hairc.rgb * .7 + c * .08;
		c = mix(c, hc, clamp(stub * (.55 + .7 * gr * fine), 0.0, .9)); c = mix(c, hairc.rgb * .8 + c * .06, clamp(at.x * look.z * (.86 + .2 * gr * fine), 0.0, .96)); rough = mix(rough, .8, max(at.x * look.z, stub));
#endif
	} else if (slot == 6) {
		c = mix(texture(cloth_t, vec3(UV, lay.x)).rgb, texture(cloth_t, vec3(UV, lay.x + 1.0)).rgb, step(.5, look.y)); c = mix(vec3(dot(c, vec3(.3, .59, .11))), c, look.y > .5 ? .5 : .55); c *= c * vec3(.93, .88, .84); c = mix(c, c * vec3(.75, 1.05, .95), step(look.y, .5)); rough = .08; spec = .5; // 눈
	} else if (slot == 7) { c = texture(cloth_t, vec3(UV, lay.x)).rgb; c *= c * vec3(.95, .86, .72); c = pow(c, vec3(.62)) * vec3(.92, .87, .78) * TOOTH; rough = mix(.8, .22, TOOTH); spec = .5 * TOOTH; }
	else if (slot == 5) { c = texture(cloth_t, vec3(UV, lay.x)).rgb; c *= c; }
	else {
		vec3 t = texture(cloth_t, vec3(UV, lay.x)).rgb; vec3 k = slot == 1 ? top.rgb : slot == 2 ? legs.rgb : slot == 3 ? shoes.rgb : inner.rgb;
#ifndef FACE
		if (slot == 1 && body.z > .5) { // 윗옷 무늬
			float w = fwidth(at.y) + .0004; float q = 0.0; int kind = int(body.z + .5);
			if (kind == 1) q = smoothstep(.5 - w * 22.0, .5 + w * 22.0, abs(fract(at.y * 22.0) - .5) * 2.0);
			else if (kind == 2) { float a = smoothstep(.42 - w * 16.0, .42 + w * 16.0, abs(fract(at.y * 16.0) - .5)); float b = smoothstep(.40 - w * 16.0, .40 + w * 16.0, abs(fract(at.x * 16.0 + .25) - .5)); q = (a + b) * .42; }
			else if (kind == 4) q = smoothstep(.19, .194, abs(at.x));
			else if (kind == 5) q = smoothstep(.042 + w, .042 - w, abs(at.y - 1.27)) - .8 * smoothstep(.012 + w, .012 - w, abs(at.y - 1.27));
			k = mix(k, inner.rgb, clamp(q, 0.0, 1.0) * .9);
		}
#endif
		k = mix(vec3(dot(k, vec3(.3, .59, .11))), k, .8) * .82; c = k * t.b * t.b * 4.0; vec2 g = (t.rg * 2.0 - 1.0); N = bend(N, VERTEX, UV, vec2(-g.x, g.y) * 1.1);
#ifndef FACE
		if (slot == 1 && VERTEX.z > -12.0) { float h = crease(at); N = lump(N, VERTEX, h * clamp(1.4 - length(fwidth(at)) * 160.0, 0.0, 1.0)); c *= 1.0 + clamp(h * 42.0, -.24, .10); }
#endif
		if (slot == 3) { rough = .5; spec = .4; } else { float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.5); c += c * rim * .35; }
		float hi = max(c.r, max(c.g, c.b)); if (hi > .5) c *= (.5 + .22 * (1.0 - exp((.5 - hi) / .22))) / hi; // 흰 천도 종이처럼 눈부시지 않게
	}
	float o = max(clamp(occ * 1.12, 0.0, 1.0), slot == 7 ? .8 : wet); // 입을 벌리면 입 안에도 빛이 든다
#ifndef FACE
	if (slot == 0) { o = max(o, mix(.95, .5, smoothstep(.0, .25, 1.25 - at.y))); float chest = smoothstep(1.22, 1.32, at.y) * smoothstep(.20, .12, abs(at.x)); c = mix(c, dot(c, vec3(.35, .5, .15)) * vec3(1.42, .86, .68), .45 * chest); } // 옷깃 사이로 보이는 가슴: 목과 살색을 맞춘다
#endif
	if (slot == 0) { c = pow(c, vec3(.96, 1.03, 1.06)) * mix(vec3(1.0), vec3(.80, .73, .67), smoothstep(.22, .55, dot(c, vec3(.35, .5, .15)))) * mix(vec3(1.0), vec3(.96, 1.36, 1.12), smoothstep(.20, .06, dot(c, vec3(.35, .5, .15)))); c *= pow(vec3(o), vec3(.80, .84, .86)); c.b = max(c.b, c.r * .20); } // 살: 그늘진 곳은 붉은 기가 남는다. 짙은 살은 자주색이 돌지 않게 갈색으로, 밝은 살은 하얗게 날아가지 않게
	else if (slot == 6) { vec3 r = reflect(-VIEW, N); c = c * o * 1.15 + smoothstep(.95, .975, dot(r, normalize(vec3(.32, .5, .8)))) * .4 * smoothstep(.25, .5, occ); }
	else c *= mix(.6, 1.0, o);
	float soak = min(1.0, body.w * 1.3); if (soak > .0 && slot != 6 && slot != 7) { if (slot == 0) { rough = mix(rough, .26, soak); spec = mix(spec, .6, soak); } else { c *= mix(1.0, .50, soak); rough = mix(rough, .46, soak); spec = mix(spec, .42, soak); } } // 물에 젖으면 어둡고 매끈해진다
	if (!FRONT_FACING) { N = -N; c *= .5; }
	ALBEDO = c; NORMAL = N; ROUGHNESS = rough; SPECULAR = spec * o; vec3 wn_ = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz); float open_ = mix(sky_vis((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0)), 1.0, indoor_k); AO = o * o * mix(.42, 1.0, open_) * mix(1.0, .62 + .38 * smoothstep(-.7, .8, wn_.y), 1.0 - indoor_k); AO_LIGHT_AFFECT = .22;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 a = vec3(ATTENUATION); vec3 d = vec3(clamp(nl, 0.0, 1.0));
	if (flesh_ > .5) { vec3 w = vec3(.28, .13, .08); d = clamp((nl + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0); a.r = mix(a.r, sqrt(a.r), .25); } // 붉은 빛이 피부 속으로 더 번진다
	DIFFUSE_LIGHT += d * a * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0), nv = max(dot(NORMAL, VIEW), .05), lh = max(dot(LIGHT, h), 0.0); float r2 = max(ROUGHNESS * ROUGHNESS, .005); float a2 = r2 * r2;
	float q = nh * nh * (a2 - 1.0) + 1.0; float s = a2 / (PI * q * q); if (flesh_ > .5) { float b2 = a2 * .13; q = nh * nh * (b2 - 1.0) + 1.0; s = s * .8 + .2 * b2 / (PI * q * q); }
	float f0 = flesh_ > .5 ? .028 : .035; float f = f0 + (1.0 - f0) * pow(max(1.0 - lh, 0.0), 5.0); SPECULAR_LIGHT += s * f * max(nl, 0.0) / max(4.0 * mix(nv, 1.0, .5), .1) * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * (flesh_ > .5 ? 1.0 : .6);
}
