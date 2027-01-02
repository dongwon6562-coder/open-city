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
instance uniform vec4 soil : instance_index(10) = vec4(0.0); // 묻은 쪽: 앞, 뒤, 왼쪽, 오른쪽
instance uniform vec4 stain : instance_index(11) = vec4(0.0); // 흙의 종류(정수) + 발과 정강이(소수), 먼지, 그을음, 얼굴의 피
instance uniform vec4 gash : instance_index(12) = vec4(0.0); // 상처: 옆, 높이, 앞(+)이나 뒤(-), 번진 정도
instance uniform vec4 gash2 : instance_index(13) = vec4(0.0);
instance uniform vec4 blot : instance_index(14) = vec4(0.0); // 튄 피, 손의 피, 마른 정도, 흙의 물기
varying flat float dirty;
varying flat vec2 lay;
varying vec3 at; // 옷: 기본 자세의 자리 / 얼굴: 두피, 수염
varying flat float flesh_; varying vec2 sew; varying flat float fab; // 끝단과 바느질 선까지의 거리(m), 천의 종류(0 면, 1 뜨개, 2 청, 3 모직, 4 두꺼운 면)
varying float occ; // 구석의 그늘 (구워 둔 것)
vec3 turn(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() {
	lay = floor(COLOR.xy * 255.0 + .5); occ = COLOR.z; float w = body.y > 0.0 ? body.y : body.y * .4;
#ifdef FACE
	VERTEX += turn(expr(CUSTOM1, CUSTOM2), headq) + NORMAL * CUSTOM0.x * .05 * w; at = vec3(CUSTOM0.yz, 0.0); NORMAL = normalize(NORMAL + turn(expr_n(CUSTOM3, UV2), headq)); if (lay.y > 5.5 && lay.y < 6.5) VERTEX -= turn(vec3(0.0, 0.0, .0016), headq) * clamp(mood.z, 0.0, 1.2); // 크게 웃을 때 올라온 아래 눈꺼풀을 눈알이 뚫지 않게
#else
	VERTEX += NORMAL * CUSTOM0.x * w; at = CUSTOM0.yzw; sew = UV2; int ly = int(lay.x);
	fab = COLOR.a < .75 || ly == 15 ? 1.0 : ly == 2 ? 1.5 : ly == 26 || ly == 31 || ly == 12 || ly == 21 || ly == 48 ? 2.0 : ly == 16 || ly == 32 || ly == 7 || ly == 23 || ly == 42 || ly == 52 || ly == 9 || ly == 30 || ly == 50 ? 3.0 : ly == 5 || ly == 6 || ly == 20 || ly == 49 ? 4.0 : 0.0;
	if (lay.y > 1.5 && lay.y < 2.5) { vec2 rad = at.xz / max(length(at.xz), .02); VERTEX -= vec3(rad.x, 0.0, rad.y) * .017 * step(mood.w, .01) * smoothstep(.91, .96, at.y); } // 바지 허리가 윗옷 밑단을 뚫지 않게
	// 옷자락: mood = 쏠리는 쪽(xyz)과 치마인지(w). 바람을 받는 쪽은 몸에 붙고 뒤쪽만 부푼다
	float hem = lay.y > .5 && lay.y < 1.5 || lay.y > 3.5 && lay.y < 4.5 ? smoothstep(1.12, .84, at.y) * smoothstep(.27, .22, abs(at.x)) : lay.y > 1.5 && lay.y < 2.5 ? smoothstep(.86, .42, at.y) * mood.w * 1.15 : 0.0;
	if (hem > .001) {
		float l = length(mood.xyz) + 1e-5; vec3 dir = mood.xyz / l; float side = dot(normalize(NORMAL * vec3(1.0, .3, 1.0)), dir), fold = sin(at.x * 34.0 + at.z * 27.0 + at.y * 11.0);
		VERTEX += mood.xyz * hem * hem * (.25 + .75 * smoothstep(-.6, .9, side)) + NORMAL * fold * hem * min(l * .14, .009);
	}
#endif
	dirty = dot(soil, vec4(1.0)) + fract(stain.x) + dot(stain.yzw, vec3(1.0)) + gash.w + gash2.w + blot.x + blot.y > .01 ? 1.0 : 0.0;
	flesh_ = lay.y < .5 || lay.y > 5.5 ? 1.0 : 0.0;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
vec2 h22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 pore(vec2 u) { // 가장 가까운 모공까지의 쪽(xy)과 거리(z)
	vec2 i = floor(u), f = u - i; vec3 b = vec3(0.0, 0.0, 9.0); for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 g = vec2(float(x), float(y)); vec2 d = g + h22(i + g) * .9 - f; float l = dot(d, d); if (l < b.z) b = vec3(d, l); } b.z = sqrt(b.z); return b;
}
vec3 skin_at(vec2 u, float l, out float fine) {
	vec2 f = (u - vec2(.6345, .18)) / vec2(.365, .6875); vec2 b = vec2(u.x / .76, u.y);
	vec2 fx = dFdx(u), fy = dFdy(u); fine = clamp(1.5 - length(fwidth(u)) * 700.0, 0.0, 1.0);
	if (f.x > 0.0 && f.y > 0.0 && f.y < 1.0) return textureGrad(face_t, vec3(f, l), fx / vec2(.365, .6875), fy / vec2(.365, .6875)).rgb;
	if (b.x > 1.0) { fine = -1.0; return vec3(.34, .085, .075); } // 입 안
	fine *= .5; return textureGrad(skin_t, vec3(b, l), fx / vec2(.76, 1.0), fy / vec2(.76, 1.0)).rgb;
}
vec3 bend(vec3 n, vec3 v, vec2 uv, vec2 g) { // 접선 없이 노멀맵 쓰기
	vec3 px = dFdx(v), py = dFdy(v); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 a = cross(py, n), b = cross(n, px);
	vec3 T = a * ux.x + b * uy.x, B = a * ux.y + b * uy.y; float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); vec3 o = n + (T * g.x + B * g.y) * m; float l = dot(o, o); return l > 1e-4 && l < 100.0 ? o * inversesqrt(l) : n;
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
	float low = smoothstep(1.22, 1.0, p.y) * .8 + .22 + smoothstep(.10, .2, ax) * .4; float big = sin(p.y * 27.0 + (p.x + .02) * 24.0 + w * 1.9 + p.z * 11.0) * (.5 + .5 * sin(p.y * 9.0 - p.x * 14.0 + w * 1.3)); // 천이 접힌 큰 주름
	return mix(t * low * .0016 + big * low * .0052, a * .0017 + big * .0040, arm);
}
float h3(vec3 p) { p = fract(p * .3183099 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
// 천: 실의 결, 물 빠짐, 바느질 골과 실땀, 뜨개 옷의 골지 단. 높이(m)를 돌려주고 색 배율은 m에
float sq2(float v) { return v * v; }
float cloth(vec2 uv, vec3 p, out float m) {
	float px = length(fwidth(p)) + 1e-5; float big = n3(p * 26.0), mid = n3(p * vec3(95.0, 70.0, 95.0)); float sd = sew.y, hd = sew.x, h = 0.0; m = 1.0;
	float close = clamp(1.5 - px * 2200.0, 0.0, 1.0); vec2 t = uv * 1500.0; float along = fract((p.x * .9 + p.y * 1.25 + p.z * .8) * 260.0); float line = smoothstep(.0016 + px, .0004, abs(sd - .0065));
	float arm = smoothstep(.27, .33, abs(p.x)); vec3 aw = vec3(abs(p.x), p.yz) - (body.x > 7.5 ? vec3(.463, 1.062, .164) : vec3(.527, 1.123, .224)); float ang = mix(atan(p.x, p.z + .02) * 248.0, atan(dot(aw, vec3(.69, .72, 0.0)), dot(aw, vec3(-.518, .497, .691))) * 57.0, arm);
	if (fab < .5) { h += (sin(t.x * 2.2) * .5 + sin(t.y * 1.7 + sin(t.x * 2.2))) * .00006 * close; m *= .95 + .10 * big; }
	else if (fab < 1.75) { m *= .86 + .13 * big + .16 * mid; h += (mid - .5) * .0011 * clamp(1.5 - px * 260.0, 0.0, 1.0); h += abs(sin(t.x * 1.4 + abs(fract(t.y * .45) - .5) * 3.0)) * .00012 * close;
		float cuff = fab > 1.25 ? 0.0 : smoothstep(.056, .052, hd); if (fab > 1.25) hd = 1.0; float rib = sin(ang); float rf = clamp(1.3 - px * 420.0, 0.0, 1.0); h += cuff * rib * .0009 * rf; m *= 1.0 - cuff * (.12 - .16 * rib * rf); h -= .0022 * exp(-sq2((hd - .054) / .0035)); m *= 1.0 - .28 * exp(-sq2((hd - .054) / (.003 + px))); }
	else if (fab < 2.5) { m *= .74 + .34 * big + .20 * mid; float tw = sin((t.x + t.y) * 1.5); h += tw * .00008 * close; m *= 1.0 + .10 * tw * close; float worn = exp(-sq2((sd - .007) / .006)) * (.4 + mid) + exp(-sq2((hd - .012) / .009)) * (.3 + mid); m *= 1.0 + .34 * worn; }
	else if (fab < 3.5) { m *= .95 + .07 * big + .05 * mid; h += sin((t.x - t.y) * 1.3) * .00004 * close; }
	else { m *= .84 + .20 * big + .14 * mid; h += (sin(t.x * 1.6) * sin(t.y * 1.6)) * .00008 * close; m *= 1.0 + .22 * exp(-sq2((sd - .006) / .006)) * mid; }
	h -= .0016 * exp(-sq2(sd / (.0022 + px * .5))); m *= 1.0 - .34 * smoothstep(.0030 + px, .0004, sd) * clamp(.0045 / px, .25, 1.0); // 옷본이 만나는 골
	h += .0010 * sin((p.y * 150.0 + p.x * 130.0 + p.z * 90.0) + mid * 5.0) * exp(-sd * 90.0) * .6; // 바느질 자리가 우는 주름
	if (fab > 1.5 && fab < 2.5 || fab > 3.5) { float s = max(line, smoothstep(.0016 + px, .0004, abs(hd - .017))) * step(.28, along) * clamp(.0022 / px, 0.0, 1.0); m *= 1.0 + s * (fab < 2.5 ? 1.1 : .45); h += s * .0004; }
	else if (fab < .5) { h -= .0008 * exp(-sq2((hd - .019) / (.0016 + px * .5))); m *= 1.0 - .16 * smoothstep(.0022 + px, .0, abs(hd - .019)); }
	return h;
}
vec3 lump(vec3 n, vec3 v, float h) {
	vec3 px = dFdx(v), py = dFdy(v); vec3 r1 = cross(py, n), r2 = cross(n, px); float det = dot(px, r1); vec3 o = max(abs(det), 1e-12) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); float l = dot(o, o); return l > 1e-24 && l < 1e12 ? o * inversesqrt(l) : n;
}
#endif
#include "res://scripts/grime.gdshaderinc"
void fragment() {
	float wet = 0.0; vec3 c; float rough = .85, spec = .2; vec3 N = NORMAL; int slot = int(lay.y + .5);
	if (slot == 0) {
		float fine; c = skin_at(UV, body.x, fine); if (fine < 0.0) { fine = 0.0; wet = .42; } float l = dot(c, vec3(.35, .5, .15));
		if (fine > .02 && wet < .1) { float f1, f2; vec3 L_ = vec3(.35, .5, .15); float e = .00075; float gx = dot(skin_at(UV + vec2(e, 0.0), body.x, f1), L_) - l, gy = dot(skin_at(UV + vec2(0.0, e), body.x, f2), L_) - l; // 피부 그림의 밝고 어두움을 모공과 주름의 높낮이로
			float near_ = clamp(1.4 - length(fwidth(UV)) * 1400.0, 0.0, 1.0); vec2 po = vec2(0.0); if (near_ > .01) { vec3 q = pore(UV * 620.0); float dip = smoothstep(.55, .08, q.z) * near_; po = q.xy * dip * .42; c *= 1.0 - .07 * dip; } // 가까이서만 보이는 모공
			N = bend(N, VERTEX, UV, -clamp(vec2(gx, gy) / max(l, .12) * 1.7, vec2(-.35), vec2(.35)) * fine + po); }
		rough = .56 - .1 * (l - .3); spec = .4;
#ifdef FACE
		float gr = hash(floor(UV * 1500.0)); float stub = look.x * smoothstep(.05, .75, at.y); vec3 hc = hairc.rgb * .7 + c * .08;
		c = mix(c, hc, clamp(stub * (.55 + .7 * gr * fine), 0.0, .9)); if (at.x * look.z > .01) { // 두피의 짧은 머리: 결을 따라 성기게 돋아 이마 선이 칼로 자른 듯하지 않게
			vec2 q = vec2(UV.x * 760.0 + sin(UV.y * 90.0) * 2.0 + sin(UV.x * 210.0 + UV.y * 50.0) * 1.5, UV.y * 95.0); float s1 = vn(q), s2 = vn(q * vec2(2.3, 1.6) + 17.0), hd = clamp(1.5 - length(fwidth(q)) * .9, 0.0, 1.0); float st = mix(.5, s1 * .6 + s2 * .4, hd);
			float cov = smoothstep(.06, .95, at.x), buzz = step(.9, look.z); float k = mix(smoothstep(.30, .80, cov), smoothstep(st - .18, st + .18, cov * 1.3 - .17), hd) * smoothstep(.02, .15, cov) * mix(.92, .86, buzz); c = mix(c * mix(1.0, .74, smoothstep(0.0, .5, cov)), hairc.rgb * (.42 + .95 * st) * mix(.34 + .4 * smoothstep(.05, .5, dot(hairc.rgb, vec3(.3, .59, .11))), 1.0, buzz) + c * mix(.04, .10, buzz), k); N = normalize(N + vec3((s1 - .5) * .5 * k * hd, 0.0, 0.0)); } rough = mix(rough, .8, max(at.x * look.z, stub));
#endif
	} else if (slot == 6) {
		// 눈: 흰자는 그림(핏줄)에서, 홍채는 결, 테두리, 안쪽 고리를 그려 넣고 각막 깊이만큼 어긋나 보이게
		c = texture(cloth_t, vec3(UV, lay.x)).rgb; c *= c; c = mix(vec3(dot(c, vec3(.3, .59, .11))), c, .75) * vec3(.94, .86, .80);
		vec2 e1 = UV - vec2(.703, .297), e2 = UV - vec2(.289, .706); vec2 e = (dot(e1, e1) < dot(e2, e2) ? e1 : e2) / .1146; float er = length(e), aa = fwidth(er) + .01, det = clamp(1.6 - aa * 9.0, 0.0, 1.0);
		if (er < 1.2) {
			vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); vec2 ex = dFdx(e), ey = dFdy(e); vec3 tv = VIEW - N * dot(VIEW, N); vec2 sh = vec2(dot(tv, px) / max(dot(px, px), 1e-12), dot(tv, py) / max(dot(py, py), 1e-12)); vec2 ie = e - clamp((ex * sh.x + ey * sh.y) * .0011, vec2(-.3), vec2(.3)) * smoothstep(1.0, .6, er); float ir = length(ie);
			float an = atan(ie.y, ie.x); float fib = sin(an * 41.0 + sin(an * 13.0 + ir * 3.0) * 2.2) * .5 + sin(an * 67.0 + ir * 5.0 + sin(an * 19.0) * 1.7) * .5; float cr = smoothstep(.24, .0, abs(ir - .50 - .035 * sin(an * 11.0 + sin(an * 5.0) * 2.0)));
			vec3 dark = look.y > .5 ? vec3(.030, .075, .115) : vec3(.030, .0125, .0055), lit = look.y > .5 ? vec3(.20, .33, .40) : vec3(.120, .050, .019), ring = look.y > .5 ? vec3(.22, .17, .085) : vec3(.150, .066, .023);
			vec3 k = mix(dark, lit, clamp(.50 + .42 * fib * det, 0.0, 1.0) * smoothstep(1.02, .62, ir)); k = mix(k, ring, cr * (.45 + .3 * fib * det)); k *= mix(1.0, .22, smoothstep(.76, .98, ir)); k *= smoothstep(.34 - aa, .40 + aa, ir) * .985 + .015;
			c = mix(c * mix(.55, 1.0, smoothstep(.98, 1.16, er)), k, smoothstep(1.03 + aa, .97 - aa, er));
		} rough = .06; spec = .55;
	} else if (slot == 7) { c = texture(cloth_t, vec3(UV, lay.x)).rgb; c *= c * vec3(.95, .86, .72); c = pow(c, vec3(.62)) * vec3(.92, .87, .78) * TOOTH; rough = mix(.8, .22, TOOTH); spec = .5 * TOOTH;
#ifdef FACE
		float gap = smoothstep(.05, .24, mood.y + mood2.w * .7 + max(mood.z - .45, 0.0) * .8); c = mix(vec3(.060, .016, .013), c, gap); spec *= gap; rough = mix(.7, rough, gap); // 다문 입술 사이로는 이가 아니라 그늘이 보인다
#endif
	}
	else if (slot == 5) { c = texture(cloth_t, vec3(UV, lay.x)).rgb; c *= c; }
	else {
#ifdef FACE
		vec3 t = texture(cloth_t, vec3(UV, lay.x)).rgb;
#else
		vec3 t = texture(cloth_t, vec3(UV, lay.x), fab > 1.25 && fab < 1.75 || fab > 2.5 && fab < 3.5 ? 1.8 : 0.0).rgb; // 모직과 후드 모자는 그림의 잔털이 짐승 털 같아 뭉갠다
#endif
		vec3 k = slot == 1 ? top.rgb : slot == 2 ? legs.rgb : slot == 3 ? shoes.rgb : inner.rgb;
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
		if (slot != 3 && VERTEX.z > -12.0) { float near_ = clamp(1.4 - length(fwidth(at)) * 160.0, 0.0, 1.0); float m; float h = cloth(UV, at, m); c *= mix(1.0, m, smoothstep(12.0, 9.0, -VERTEX.z)); if (slot == 1) { float w = crease(at); h += w; c *= 1.0 + clamp(w * 60.0, -.36, .13); } N = lump(N, VERTEX, h * near_); }
#endif
		if (slot == 3) { rough = .5; spec = .4; } else { float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.5); c += c * rim * .35; }
		float hi = max(c.r, max(c.g, c.b)); if (hi > .5) c *= (.5 + .22 * (1.0 - exp((.5 - hi) / .22))) / hi; // 흰 천도 종이처럼 눈부시지 않게
	}
	float o = max(clamp(occ * 1.12, 0.0, 1.0), slot == 7 ? .8 : wet); // 입을 벌리면 입 안에도 빛이 든다
#ifndef FACE
	if (slot == 0) { o = max(o, mix(.95, .5, smoothstep(.0, .25, 1.25 - at.y))); float chest = smoothstep(1.22, 1.32, at.y) * smoothstep(.20, .12, abs(at.x)); c = mix(c, dot(c, vec3(.35, .5, .15)) * vec3(1.42, .86, .68), .45 * chest); } // 옷깃 사이로 보이는 가슴: 목과 살색을 맞춘다
#endif
	if (slot == 0) { c = pow(c, vec3(.96, 1.03, 1.06)) * mix(vec3(1.0), vec3(.80, .73, .67), smoothstep(.22, .55, dot(c, vec3(.35, .5, .15)))) * mix(vec3(1.0), vec3(.96, 1.36, 1.12), smoothstep(.20, .06, dot(c, vec3(.35, .5, .15)))); c *= pow(vec3(o), vec3(.80, .84, .86)); c.b = max(c.b, c.r * .20); } // 살: 그늘진 곳은 붉은 기가 남는다. 짙은 살은 자주색이 돌지 않게 갈색으로, 밝은 살은 하얗게 날아가지 않게
	else if (slot == 6) { vec3 r = reflect(-VIEW, N); c = c * o * 1.15 + (smoothstep(.972, .990, dot(r, normalize(vec3(.32, .5, .8)))) * .34 + smoothstep(.80, .99, dot(r, normalize(vec3(.32, .5, .8)))) * .035) * smoothstep(.25, .5, occ); }
	else c *= mix(.6, 1.0, o);
	if (dirty > .5 && slot != 6 && slot != 7 && wet < .1) { float th;
#ifdef FACE
		grime(c, rough, spec, true, at, UV, th);
#else
		grime(c, rough, spec, slot == 0, at, UV, th); if (th > 0.0 && VERTEX.z > -9.0) N = lump(N, VERTEX, th * clamp(1.4 - length(fwidth(at)) * 160.0, 0.0, 1.0));
#endif
	}
	float soak = min(1.0, body.w * 1.3); if (soak > .0 && slot != 6 && slot != 7) { if (slot == 0) { rough = mix(rough, .26, soak); spec = mix(spec, .6, soak); } else { c *= mix(1.0, .50, soak); rough = mix(rough, .46, soak); spec = mix(spec, .42, soak); } } // 물에 젖으면 어둡고 매끈해진다
	if (!FRONT_FACING) { N = -N; c *= .5; }
	ALBEDO = c; NORMAL = N; ROUGHNESS = rough; SPECULAR = spec * o; vec3 wn_ = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz); float open_ = mix(sky_vis((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0)), 1.0, indoor_k); AO = o * o * mix(.42, 1.0, open_) * mix(1.0, .62 + .38 * smoothstep(-.7, .8, wn_.y), 1.0 - indoor_k); AO_LIGHT_AFFECT = .22;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
void light() {
	float nl = dot(NORMAL, LIGHT); vec3 a = vec3(ATTENUATION); vec3 d = vec3(clamp(nl, 0.0, 1.0));
	if (flesh_ > .5) { vec3 w = vec3(.28, .13, .08); d = clamp((nl + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0); a.r = mix(a.r, sqrt(a.r), .10); } // 붉은 빛이 피부 속으로 더 번진다
	DIFFUSE_LIGHT += d * a * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0), nv = max(dot(NORMAL, VIEW), .05), lh = max(dot(LIGHT, h), 0.0); float r2 = max(ROUGHNESS * ROUGHNESS, .005); float a2 = r2 * r2;
	float q = nh * nh * (a2 - 1.0) + 1.0; float s = a2 / (PI * q * q); if (flesh_ > .5) { float b2 = a2 * .13; q = nh * nh * (b2 - 1.0) + 1.0; s = s * .8 + .2 * b2 / (PI * q * q); }
	float f0 = flesh_ > .5 ? .028 : .035; float f = f0 + (1.0 - f0) * pow(max(1.0 - lh, 0.0), 5.0); SPECULAR_LIGHT += s * f * max(nl, 0.0) / max(4.0 * mix(nv, 1.0, .5), .1) * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * (flesh_ > .5 ? 1.0 : .6);
}
