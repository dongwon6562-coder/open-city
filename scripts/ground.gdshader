shader_type spatial;
render_mode cull_back;
#define LAMP_SHADOW
#include "res://scripts/lamps.gdshaderinc"
// 땅 한 장: 길까지의 거리(sdf)로 차도, 연석, 보도를 가르고 바닥 종류(gnd)로 잔디, 모래, 콘크리트, 숲을 섞는다
uniform sampler2D sdf : filter_linear, repeat_disable;
uniform sampler2D gnd : filter_linear, repeat_disable;
uniform sampler2D asph : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D asph_n : filter_linear_mipmap;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D pave_n : filter_linear_mipmap;
uniform sampler2DArray land : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray land_n : filter_linear_mipmap, repeat_enable; // 0 풀밭 1 마른 흙풀 2 낙엽 3 흙 4 바위 5 붉은 절벽 6 자갈흙 7 바위 비탈 8 자갈 흙길 9 돌 박힌 마른 흙 10 마른 진흙 11 낡은 콘크리트
uniform sampler2D conc : source_color, filter_linear_mipmap_anisotropic;
#include "shade.gdshaderinc"
#include "res://scripts/deep.gdshaderinc"
global uniform float rain_k;
uniform sampler2D sdf2 : filter_linear, repeat_disable; uniform sampler2D gnd2 : filter_linear, repeat_disable; uniform sampler2D gnd3 : filter_linear, repeat_disable; // 도시 바깥 10km: 길 거리(4m), 바닥(5m), 시골 바닥(붉은 땅, 밭, 흙길, 밭 방향)
uniform sampler2D walk_d : filter_linear, repeat_disable; // 공원 산책로까지의 거리
varying vec3 wp; varying vec3 wn;
float nz(float x) { return clamp((x - .787) * 4.2 + .5, 0.0, 1.0); } // 콘크리트 사진(밝고 고름)을 0~1 얼룩으로
// 젖은 길에서 되비친 빛을 따라가 길가 건물에 닿는 곳을 찾는다. 닿으면 가게 불빛과 창문, 못 닿으면 하늘
vec3 street_at(vec3 o, vec3 r) {
	vec2 h = normalize(r.xz + vec2(1e-5)); float sl = r.y / max(length(r.xz), .02); float t = 0.0; float hit = 0.0; float d = 0.0;
	for (int i = 0; i < 9; i++) { d = textureLod(sdf, ((o.xz + h * t) / 2.0 + 750.5) / 1501.0, 0.0).r; if (d > 4.6) { hit = 1.0; t = max(t - (d - 4.6), 0.0); break; } t += max(4.9 - d, .9); if (t * sl > 90.0) break; }
	hit = max(hit, smoothstep(-6.0, 4.6, d) * .9);
	vec3 sky = mix(sky_hor, sky_top, smoothstep(.0, 1.2, sl)); vec2 q = o.xz + h * t; vec4 s = textureLod(shade_map, (q / 2.5 + 600.5) / 1201.0, 0.0); float built = textureLod(gnd, (q / 2.5 + 600.5) / 1201.0, 0.0).r;
	float y = t * sl; float top = mix(5.0, max(s.b * 255.0 - s.g * 127.5, 6.0) * 1.35, built); float wall = max(hit, smoothstep(.12, .03, sl)) * smoothstep(top * 1.5 + 3.0, top * .5, y);
	float al = q.x + q.y * .62; // 벽을 따라 가는 자리. 벽 방향을 재지 않아 굽은 모퉁이에서도 끊기지 않는다
	float sid = floor(al / 5.0); float on = step(.25, h21(vec2(sid, 3.0)));
	vec3 lamp = mix(vec3(1.0, .72, .40), mix(vec3(1.0, .25, .35), vec3(.4, .8, 1.0), h21(vec2(sid, 8.0))), step(.72, h21(vec2(sid, 5.0))));
	float shop = on * smoothstep(6.5, .5, y) * smoothstep(.0, .35, fract(al / 5.0)) * smoothstep(1.0, .65, fract(al / 5.0)); float blur = smoothstep(35.0, 90.0, t); shop = mix(shop, .34 * smoothstep(6.5, .5, y), blur); lamp = mix(lamp, vec3(.92, .68, .45), blur); // 먼 가게들은 한데 뭉갠다
	vec2 wc = vec2(al / 3.0, y / 3.25); float win = step(.80, h21(floor(wc))) * step(4.0, y) * smoothstep(.1, .3, fract(wc.x)) * smoothstep(.9, .7, fract(wc.x)); float fade = 1.0 / (1.0 + t * .02);
	vec3 face = mix(sky_hor * mix(vec3(.16, .13, .11), vec3(.22), mix(h21(vec2(floor(al / 20.0), 1.0)), h21(vec2(floor(al / 20.0) + 1.0, 1.0)), smoothstep(.0, 1.0, fract(al / 20.0)))), vec3(.012, .013, .02), night_k) + built * hit * night_k * fade * (lamp * shop * .8 + vec3(1.0, .76, .45) * win * .22);
	return mix(sky, face, wall);
}
// 빗방울이 떨어진 자리에 번지는 동그라미
vec3 ripple(vec2 p) {
	vec2 o = vec2(0.0);
	for (int i = 0; i < 2; i++) { vec2 g = p * (i == 0 ? 2.3 : 3.1) + float(i) * 5.7; vec2 id = floor(g); float t = TIME * 1.5 + h21(id) * 9.0; float k = floor(t); t -= k; vec2 c = vec2(h21(id + k * 1.7), h21(id.yx + k * 2.3)) * .5 + .25; vec2 d = fract(g) - c; float l = length(d); float r = l - t * .26; o += d / max(l, .01) * sin(clamp(r * 60.0, -6.283, 6.283)) * smoothstep(.10, .0, abs(r)) * (1.0 - t); }
	return vec3(o.x, 0.0, o.y) * .55;
}
// 땅 재질 한 겹: rgb 색, a 높이. far 1에 가까우면 여섯 배로 넓게 편 사진
vec4 lay(float k, vec2 p, float m, float far) { vec4 a = vec4(texture(land, vec3(p / m, k)).rgb, texture(land_n, vec3(p / m, k)).b); if (far > .01) { vec2 q = vec2(p.x * .8 - p.y * .6, p.x * .6 + p.y * .8) / (m * 7.0); a.rgb = mix(a.rgb, textureLod(land, vec3(p / m, k), 7.0).rgb * .35 + texture(land, vec3(q, k)).rgb * .65, far * .85); } return a; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; vec2 us = (p / 2.0 + 750.5) / 1501.0; float d = texture(sdf, us).r; vec4 g = texture(gnd, (p / 2.5 + 600.5) / 1201.0);
	bool wild = max(abs(p.x), abs(p.y)) > 1498.0; vec4 k3 = vec4(0.0); vec2 u2 = ((p - vec2(-5000.0, -7800.0)) / 5.0 + .5) / 2001.0;
	if (wild) { us = ((p - vec2(-5000.0, -7800.0)) / 4.0 + .5) / 2501.0; d = texture(sdf2, us).r; g = texture(gnd2, u2); k3 = texture(gnd3, u2); }
	float dist = length(VERTEX); vec3 n = normalize(wn); float steep = smoothstep(.86, .72, n.y);
	float big = texture(conc, p * .011).r; float mid = texture(conc, p * .047).g; float v = (big * .6 + mid * .4) * 2.0; // 넓은 얼룩
	// 풀, 숲, 모래, 바위: 가까이서는 사진 그대로, 멀리서는 넓게 편 사진으로 바꿔 되풀이를 숨긴다
	float far1 = smoothstep(14.0, 60.0, dist); float dry_ = smoothstep(.42, .62, big * .7 + mid * .3 + (wild ? .06 : -.06)); vec4 l0 = lay(0.0, p, 3.1, far1); vec4 l1 = lay(1.0, p, 3.6, far1);
	vec3 gt = l0.rgb * (wild ? mix(vec3(.66, 1.22, .50), vec3(1.05, 1.36, .62), clamp(v - .5, 0.0, 1.0)) : mix(vec3(.40, .98, .44), vec3(.62, 1.14, .54), clamp(v - .5, 0.0, 1.0))); float w1 = clamp((dry_ - .5) * 2.0 + (l1.a - l0.a) * 1.2 - .15, 0.0, 1.0) * (wild ? .75 : .16); vec3 c = mix(gt, l1.rgb * vec3(.78, .76, .62), w1); vec3 nm = texture(land_n, vec3(p / 3.1, 0.0)).rgb; float bump = 1.0;
	if (g.a > .02) { vec4 l2 = lay(2.0, p, 2.6, far1); float w2 = clamp(g.a * 2.2 - .7 + (l2.a - l0.a) * .8 + (mid - .5) * .6, 0.0, 1.0); c = mix(c, mix(vec3(dot(l2.rgb, vec3(.3, .6, .1))), l2.rgb, .55) * vec3(1.45, 1.35, 1.2), w2 * .9); nm = mix(nm, texture(land_n, vec3(p / 2.6, 2.0)).rgb, w2); }
	{ float hi = smoothstep(60.0, 220.0, dist); float gl = dot(c, vec3(.3, .6, .1)); c = mix(c, mix(vec3(gl), c, .62) * vec3(.80, .74, .78) * mix(.72, 1.22, nz(texture(conc, p * .0043 + .6).r) * .6 + nz(big) * .4), hi); } // 하늘에서 본 풀밭은 누렇고 어둡고 얼룩덜룩하다
	if (dist > 850.0) { float gr = nz(texture(conc, p * .031).r) * .6 + nz(texture(conc, p * .083).g) * .4; c = mix(c, vec3(.040, .056, .022) * (.45 + 1.1 * gr), smoothstep(.15, .45, g.a + (gr - .5) * .3) * smoothstep(850.0, 1250.0, dist)); } // 나무를 그리지 않는 먼 숲
	vec2 fu = abs(n.x) > abs(n.z) ? vec2(p.y, -wp.y) : vec2(p.x, -wp.y); float red = k3.r; vec3 rock = vec3(.2);
	if (steep > .01 || wp.y < 2.2 || n.y < .93) { vec4 r0 = lay(4.0, fu, 7.0, smoothstep(40.0, 160.0, dist)); rock = mix(vec3(dot(r0.rgb, vec3(.33))), r0.rgb, .35) * .95; vec3 rn = texture(land_n, vec3(fu / 7.0, 4.0)).rgb; if (red > .02) { rock = mix(rock, lay(5.0, fu, 11.0, smoothstep(60.0, 200.0, dist)).rgb * 1.15, red); rn = mix(rn, texture(land_n, vec3(fu / 11.0, 5.0)).rgb, red); }
		if (wild) { float hill = smoothstep(.95, .86, n.y) * (1.0 - red); vec4 l7 = lay(7.0, p, 19.0, 0.0); l7.rgb = mix(vec3(dot(l7.rgb, vec3(.33))), l7.rgb, .55); c = mix(c, l7.rgb * vec3(1.05, 1.06, 1.0), hill * smoothstep(.2, .6, l7.a + hill * .5)); }
		c = mix(c, rock, steep); nm = mix(nm, rn, steep); }
	if (wild) { // 붉은 황무지, 줄 맞춘 밭, 산꼭대기의 눈
		if (red > .01) { // 붉은 황무지: 고운 모래, 돌 박힌 흙, 검게 그을린 자갈밭이 섞이고 물이 지나간 자리는 옅다
			vec4 l6 = lay(6.0, p, 4.0, far1); vec4 l3 = lay(3.0, p, 3.4, far1); vec4 l9 = lay(9.0, p, 4.6, far1 * .8); float m1 = nz(big) * .6 + nz(mid) * .4, m2 = nz(texture(conc, p * .0031 + .37).r), m3 = nz(texture(conc, vec2(p.x * .9 - p.y * .3, p.y * .24 + p.x * .1) * .019).r);
			vec3 rc = mix(l6.rgb * vec3(1.0, .98, .92), l3.rgb * vec3(.50, .45, .40), smoothstep(.35, .7, m1 + (l3.a - .5) * .3)); float stony = smoothstep(.38, .68, m1 * .5 + m2 * .5 + (l9.a - .5) * .35); rc = mix(rc, l9.rgb * vec3(.98, .72, .54), stony * .85);
			rc *= mix(vec3(1.06, 1.0, .92), vec3(.62, .54, .50), smoothstep(.55, .85, m2 * .6 + nz(mid) * .4)); rc = mix(rc, rc * vec3(1.22, 1.24, 1.26), smoothstep(.62, .85, m3)); rc *= .84; c = mix(c, mix(rc, rock * mix(1.0, .82, m3), smoothstep(.93, .80, n.y)), red); nm = mix(nm, mix(texture(land_n, vec3(p / 4.0, 6.0)).rgb, texture(land_n, vec3(p / 4.6, 9.0)).rgb, stony), red * (1.0 - steep)); }
		else if (g.g < .5) { // 들판: 풀이 닳아 돌 섞인 흙이 드러난 자리와 누렇게 마른 자리
			float m1 = nz(texture(conc, p * .0067 + .2).r) * .55 + nz(mid) * .45; vec4 l8 = lay(8.0, p, 3.8, far1); float bare = smoothstep(.60, .84, m1 + (l8.a - l0.a) * .18) * (1.0 - g.a) * .8; c = mix(c, l8.rgb * vec3(.60, .53, .42), bare); nm = mix(nm, texture(land_n, vec3(p / 3.8, 8.0)).rgb, bare); c *= mix(vec3(1.0), vec3(.80, .86, .82), smoothstep(.5, .15, m1)); }
		vec2 fq = (p - vec2(-5000.0, -7800.0)) / 5.0; ivec2 f0 = ivec2(floor(fq)); vec2 fw = fract(fq); vec4 fv = vec4(0.0); float fc = 0.0; /* 밭 가장자리가 계단처럼 보이지 않게 둘레 네 칸을 섞는다 */
		for (int q = 0; q < 4; q++) { ivec2 o_ = ivec2(q & 1, q >> 1); vec4 t_ = texelFetch(gnd3, f0 + o_, 0); fc += step(.15, t_.g) * (o_.x == 1 ? fw.x : 1.0 - fw.x) * (o_.y == 1 ? fw.y : 1.0 - fw.y); if (t_.g > fv.g) { fv = t_; } } float fk = floor(fv.g * 255.0 / 45.0 - .1); float isf = smoothstep(.42, .58, fc + (mid - .5) * .3);
		if (isf > 0.0) { // 흙 이랑 위에 작물. 멀리서는 줄이 뭉개져 고른 색이 된다
			float a = fv.a * 3.14159; float row = dot(p, vec2(-sin(a), cos(a))) + (mid - .5) * .25; vec3 crop = fk < 1.5 ? vec3(.33, .235, .085) : fk < 2.5 ? vec3(.075, .10, .032) : fk < 3.5 ? vec3(.15, .095, .058) : fk < 4.5 ? vec3(.07, .105, .025) : vec3(.20, .185, .06);
			float w_ = fk < 1.5 ? .8 : 1.6; float rr = abs(fract(row / w_) - .5) * 2.0; float ff = clamp(1.7 - dist * .03 / w_, 0.0, 1.0); vec4 so = lay(3.0, p, 2.6, far1); vec3 soil = so.rgb * vec3(.27, .29, .30) * (.7 + .6 * so.a); float grow_ = fk > 2.5 && fk < 3.5 ? 0.0 : fk < 1.5 || fk > 4.5 ? .85 : smoothstep(.35, .75, rr);
			vec3 near_ = mix(soil * mix(.7, 1.1, rr), crop * (.55 + l0.a * .9), grow_); vec3 even = mix(soil, crop, fk > 2.5 && fk < 3.5 ? .3 : .78); c = mix(c, mix(even * (.9 + .1 * rr), near_, ff) * (.62 + .42 * v) * (.8 + .4 * texture(conc, p * .0037).r * 1.4), isf); }
		float snow = smoothstep(300.0, 345.0, wp.y + (big - .5) * 70.0) * smoothstep(.55, .75, n.y); c = mix(c, vec3(.80, .84, .90) * (.88 + .14 * v), snow); bump *= 1.0 - snow * .7;
	}
	float shore = smoothstep(2.1, 1.3, wp.y + (mid - .5) * .8) * (1.0 - g.r); c = mix(c, rock * .8, g.r * smoothstep(1.9, 1.5, wp.y)); g.r *= smoothstep(1.5, 1.9, wp.y);
	// 위: 도심 물가는 돌
	 vec3 sandc = texture(conc, p / 7.0).rgb * vec3(.74, .63, .46) * (wild ? .72 : 1.0); float sand = max(g.g, shore * step(d, 60.0));
	c = mix(c, sandc, sand); c = mix(c, c * .55, smoothstep(.5, -.1, wp.y)); bump *= 1.0 - sand * .6;
	if (g.b > .02) { // 공장 마당과 흙마당: 판으로 부은 콘크리트가 닳아 자갈이 드러나고, 기름과 물 얼룩이 있다. 시골 흙길 둘레는 자갈 섞인 흙
		float dirt_ = smoothstep(.1, .5, k3.b); vec4 y8 = lay(8.0, p, 3.4, far1), y9 = lay(k3.r > .5 ? 9.0 : 10.0, p, 4.2, far1); float nb = nz(big), nm_ = nz(mid); y8.rgb = mix(vec3(dot(y8.rgb, vec3(.33))), y8.rgb, .55); vec3 yc = y8.rgb * vec3(.62, .58, .54); vec3 yn = texture(land_n, vec3(p / 3.4, 8.0)).rgb;
		if (dirt_ < .99) { vec4 y11 = lay(11.0, p, 3.3, far1); vec2 sl = p / 4.6; vec2 e = abs(fract(sl) - .5); float jo = max(smoothstep(.488, .496, e.x), smoothstep(.488, .496, e.y)) * smoothstep(70.0, 20.0, dist); float s1 = h21(floor(sl) + 5.0); vec3 slab = y11.rgb * vec3(1.45, 1.42, 1.34) * (.78 + .34 * s1) * (1.0 - .6 * jo);
			slab *= 1.0 - .5 * smoothstep(.66, .95, nz(texture(conc, p * .16 + 3.1).r)) * step(.45, s1); float worn = smoothstep(.48, .92, nb * .65 + nm_ * .35 + (y8.a - .5) * .25 + .10 * jo); vec3 gy = mix(slab, y8.rgb * vec3(.55, .54, .52), worn); yc = mix(gy, yc, dirt_); yn = mix(mix(texture(land_n, vec3(p / 3.3, 11.0)).rgb, yn, worn), yn, dirt_); }
		if (dirt_ > .01) yc = mix(yc, mix(yc * mix(vec3(1.0), vec3(1.0, .62, .42), k3.r), y9.rgb * mix(vec3(.72, .68, .62), vec3(.95, .68, .50), k3.r), smoothstep(.35, .7, nb * .6 + nm_ * .4)), dirt_);
		float gk = smoothstep(.0, 1.0, g.b + (mid - .5) * .7 * step(.02, g.b)); c = mix(c, yc * (.80 + .3 * nb), gk); nm = mix(nm, yn, gk); }
	float rough = 1.0; float spec = .15;
	// 보도
	float wk = 9.0; if (!wild) { // 공원 산책로: 오래된 아스팔트, 가장자리는 밟혀서 흙이 드러난다
		wk = texture(walk_d, (p / 2.5 + 600.5) / 1201.0).r * 12.75 - 2.5; float wa = clamp(dist * .004, .04, 1.2);
		c = mix(c, texture(land, vec3(p / 3.4, 3.0)).rgb * vec3(.30, .34, .34), smoothstep(1.1, .0, wk + (mid - .5) * 1.6) * .75); float on = smoothstep(wa, -wa, wk);
		vec3 pa = texture(asph, p / 5.0).rgb; pa = mix(vec3(dot(pa, vec3(.33))), pa, .5) * vec3(2.05, 2.0, 1.9) * (.80 + .22 * v); c = mix(c, pa, on); nm = mix(nm, texture(asph_n, p / 5.0).rgb, on); bump = mix(bump, .7, on); }
	float walk = (wild ? clamp(g.r * 1.3, 0.0, 1.0) : smoothstep(.36, .62, g.r + (mid - .5) * .12)) * step(0.0, d + .3); float up_ = smoothstep(24.0, 62.0, dist); /* 하늘에서 보면 사진이 되풀이되는 것이 점무늬로 보여 고른 색으로 바꾼다 */ vec3 pv = mix(texture(pave, p / 4.0).rgb, textureLod(pave, p / 4.0, 8.0).rgb, up_ * .92) * (.70 + .22 * v); if (!wild && walk > .01) { // 보도블록마다 색이 다르고, 갈아 끼운 것과 밟힌 껌, 물 얼룩이 있다
		vec2 sl = p / 1.33333; vec2 si = floor(sl); float s1 = h21(si + 7.0), s2 = h21(si + 31.0); float near_ = smoothstep(60.0, 25.0, dist);
		pv *= mix(1.0, .80 + .36 * s1, .8); pv = mix(pv, dot(pv, vec3(.33)) * vec3(1.13, 1.09, 1.02), step(.92, s2) * .75); pv *= mix(vec3(1.0), vec3(1.03, .99, .93), step(s2, .3));
		vec2 gc = p * 3.1; vec2 gi = floor(gc); float gh = h21(gi + 3.0); vec2 gp = gc - gi - vec2(.25 + .5 * h21(gi + 11.0), .25 + .5 * h21(gi + 19.0)); pv *= 1.0 - .42 * near_ * step(.80, gh) * smoothstep(.10 + .05 * gh, .05, length(gp)); // 껌 자국
		pv *= 1.0 - .30 * smoothstep(.55, .85, mid * .55 + big * .5) * (.6 + .4 * v);
	} c = mix(c, pv, walk); nm = mix(nm, texture(pave_n, p / 4.0).rgb, walk); bump = mix(bump, 1.0, walk);
	// 차도와 연석
	float aa = clamp(dist * .004, .02, 1.5); float road = smoothstep(aa, -aa, d);
	if (d < 1.6 + aa) {
		vec3 a = mix(texture(asph, p / 8.0).rgb, textureLod(asph, p / 8.0, 8.0).rgb, up_ * .92) * vec3(.97, 1.03, 1.15); // 사진 아스팔트. 넓은 얼룩을 얹어 되풀이를 숨긴다
		a *= .72 + .56 * clamp(texture(asph, vec2(p.y, p.x) / 37.0).g / .075, .3, 1.7) * .5;
		float patch_ = smoothstep(.60, .64, big + mid * .25); a *= mix(1.0, .86, patch_) * (.93 + .12 * v);
		float lane = abs(fract((-d - .2) / 3.4) - .5) * 3.4; float wear = smoothstep(.42, .12, abs(lane - .82)); a *= 1.0 - .13 * wear * step(d, -.6); a *= 1.0 - .20 * smoothstep(.45, .0, lane) * step(d, -1.2) * (.4 + .6 * mid); // 바퀴가 지나 매끈해진 자국과 가운데 기름때
		a = mix(a, a * .66, smoothstep(-.8, -.15, d)); // 배수로의 때
		if (k3.b > .3) { // 흙길: 다져진 바퀴 자국 두 줄, 가운데와 가장자리에 쌓인 자갈, 군데군데 물 고였던 자리
			vec4 e8 = lay(8.0, p, 3.1, far1), e9 = lay(k3.r > .5 ? 9.0 : 10.0, p, 3.7, far1); float wob = (nz(mid) - .5) * .5; float rd = abs(lane - .82 + wob * .5); float rut = smoothstep(.62, .12, rd) * step(d, -.5); float berm = smoothstep(.55, .95, rd) * (1.0 - rut);
			vec3 grit = e8.rgb * mix(vec3(.60, .54, .46), vec3(.78, .46, .30), k3.r), pack_ = e9.rgb * mix(vec3(.88, .80, .68), vec3(1.05, .70, .48), k3.r); a = mix(grit, pack_, clamp(rut * .85 + (nz(big) - .5) * .7 + (e9.a - e8.a) * .3 * (1.0 - far1), 0.0, 1.0)); a *= (1.0 - .20 * rut) * (1.0 + .14 * berm) * (.86 + .22 * nz(big)); a *= 1.0 - .34 * smoothstep(.70, .92, nz(texture(conc, p * .085 + 1.7).r)) * rut;
			nm = mix(nm, texture(land_n, vec3(p / 3.1, 8.0)).rgb, road); road *= smoothstep(.3, -1.2, d + (nz(mid) - .5) * 1.9); }
		if (k3.b <= .3) a *= .78; // 햇빛 아래에서 시멘트처럼 허옇지 않게
		c = mix(c, a, road); if (k3.b <= .3) nm = mix(nm, texture(asph_n, p / 8.0).rgb, road); bump = mix(bump, .8, road); walk = mix(walk, 1.0, road);
		float curb = (wild ? smoothstep(.2, .5, g.r) : 1.0) * smoothstep(aa, -aa, abs(d - .17) - .17) * step(d, 1.5); vec3 cc = texture(conc, p * .4).rgb * vec3(.74, .73, .70); c = mix(c, cc, curb * (1.0 - smoothstep(60.0, 160.0, dist)));
		if (dist < 70.0 && !wild) { float e = 1.0 / 1501.0; vec2 gr = vec2(texture(sdf, us + vec2(e, 0.0)).r - d, texture(sdf, us + vec2(0.0, e)).r - d); float lip = smoothstep(.0, .05, d) * smoothstep(.16, .08, d); n = normalize(n - vec3(gr.x, 0.0, gr.y) * lip * (.9 - .78 * smoothstep(.25, .6, snow_k))); }
	}
	float cov = 0.0; vec2 sg = vec2(0.0); // 쌓인 눈: 차가 다닌 자리는 먼저 녹고, 길가에는 밀어낸 눈이 쌓이고, 보도는 사람이 다닌 데가 얇다
	if (snow_k > .004 && wp.y > .05) {
		float lim = road_lim(conc, p), k = snow_k * (wild ? 1.0 : mix(snow_bare(wp), 1.0, .0)), dirt = 0.0, tr = 0.0, hg = 0.0; float onw = clamp(walk, 0.0, 1.0) * (1.0 - road);
		float rl = abs(fract((-d - .2) / 3.4) - .5) * 3.4, rut = (.52 + .48 * smoothstep(.95, .25, abs(rl - .82) + (lim - .5) * .5) * smoothstep(-13.0, -8.5, d)) * smoothstep(-.3, -1.3, d), bank = smoothstep(-1.15, -.45, d + (lim - .5) * .7) * smoothstep(1.25, .5, d + (lim - .5) * .5) * (k3.b > .3 ? 0.0 : 1.0) * (wild ? smoothstep(.2, .5, g.r) : 1.0);
		float path = smoothstep(1.35, .55, abs(d - 2.9) + (nz(mid) - .5) * .9) * onw; k *= 1.0 - .46 * path;
		if (road > .0) { float worn = k3.b > .3 ? .35 : .80; k = mix(k, k * mix(.98, 1.0 - worn * 1.08, rut) * mix(1.0, .55 + .9 * nz(big), .6), road); dirt = road * mix(.55, .8, rut); }
		k = mix(k, snow_k, bank * .95 * step(.35, snow_k)); dirt = max(dirt * (1.0 - bank), bank * .45 * lim); dirt = max(dirt, path * .28);
		if (track_o.z > .5 && dist < 30.0 && max(abs(p.x - track_o.x), abs(p.y - track_o.y)) < 25.0) { vec2 tu = p / 51.2; float e = 1.5 / 1024.0; tr = texture(track_map, tu).r; sg = (vec2(texture(track_map, tu + vec2(e, 0.0)).r, texture(track_map, tu + vec2(0.0, e)).r) - tr) * smoothstep(30.0, 18.0, dist); tr *= smoothstep(30.0, 22.0, dist); k *= 1.0 - tr * mix(.18, .72, max(road, path * .5)); }
		cov = smoothstep(.0, .28, k * 1.25 - lim * .85) * smoothstep(.45, .75, n.y) * smoothstep(.05, .5, wp.y + (mid - .5));
		float f1 = nz(texture(conc, p * .61).r), f2 = nz(texture(conc, p * .13 + .4).g); vec3 sc = vec3(.62, .66, .72) * (.92 + .10 * f2 + .05 * f1) * mix(vec3(1.0), vec3(.56, .62, .72), tr); sc = mix(sc, vec3(.30, .29, .28) * (.8 + .5 * f1), clamp(dirt * (1.15 - .5 * f2), 0.0, .85)); c = mix(c * mix(1.0, .62, smoothstep(.1, .5, snow_k)), sc, cov);
		bump *= 1.0 - .88 * cov; sg = sg * 2.2 * cov + (vec2(nz(texture(conc, p * .33 + vec2(.02, 0.0)).r), nz(texture(conc, p * .33 + vec2(0.0, .02)).r)) - nz(texture(conc, p * .33).r)) * (.10 + .55 * bank) * cov * smoothstep(60.0, 15.0, dist);
		rough = mix(rough, .82, cov); spec = mix(spec, .22, cov);
	}
	float damp = smoothstep(.12, -.22, wp.y + (mid - .5) * .25) * (1.0 - walk) * step(.6, n.y); c *= 1.0 - .42 * damp; rough = mix(rough, .38, damp); spec = mix(spec, .4, damp);
	float w = wet_k * max(road, walk * .8) * (1.0 - cov); ROUGHNESS = mix(rough, .16, w * (.7 + .3 * (1.0 - v * .5))); SPECULAR = mix(spec, .12, w); c *= mix(1.0, .6, (1.0 - cov) * wet_k * mix(.5, 1.0, max(road, walk)));
	vec2 b = (nm.rg * 2.0 - 1.0) * bump * clamp(1.4 - dist / 60.0, 0.0, 1.0); n = normalize(n + vec3(b.x, 0.0, -b.y) * .8 + vec3(sg.x, 0.0, sg.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); float open = sky_vis(wp, vec3(0.0)); AO = mix(.48, 1.0, open); AO_LIGHT_AFFECT = .1;
	if (w > .01 && !wild && dist < 220.0 * detail_k) { // 젖은 길에 하늘, 건물, 켜진 창이 비친다. 웅덩이는 거울에 가깝다
		vec3 vd = normalize(CAMERA_POSITION_WORLD - wp); float pud = smoothstep(.52, .66, mid * .6 + big * .55) * road; vec3 fine = texture(asph_n, p / 2.6).rgb * 2.0 - 1.0; vec3 rn = normalize(mix(n + vec3(fine.x, 0.0, fine.y) * .35, vec3(0.0, 1.0, 0.0), .62 + .34 * pud)); if (rain_k > .05 && dist < mix(9.0, 15.0, pud)) rn = normalize(rn + ripple(p) * (.35 + .65 * pud) * rain_k * smoothstep(mix(9.0, 15.0, pud), 6.0, dist)); vec3 r = reflect(-vd, rn); r.y = abs(r.y);
		float f = mix(.04, .62, pow(1.0 - clamp(dot(rn, vd), 0.0, 1.0), 4.0)) * mix(.42, 1.0, pud) * mix(1.0, .75, texture(asph, p / 5.0).r) * w * smoothstep(220.0, 120.0, dist / max(detail_k, .01)); float sq = smoothstep(.3, 2.2, d); vec3 rl = vec3(0.0); if (sq < .99) rl = street_at(wp, r) * (1.0 - sq); if (sq > .01) rl += env_at(r, wp, open, 5.5) * sq; if (lamp_o.w > .5) rl += lamp_streak(wp, r); EMISSION = rl * f; c *= 1.0 - f * .7; ROUGHNESS = mix(ROUGHNESS, .06, pud * w);
	}
	if (w < .5 && road + walk > .05 && !wild && dist > 3.0 && dist < 400.0 && night_k < .99) { // 마른 길도 눕혀 보면 하늘이 희미하게 비친다
		vec3 vd = normalize(CAMERA_POSITION_WORLD - wp); float gz = pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 5.0) * (1.0 - cov) * (1.0 - 2.0 * w); vec3 r = reflect(-vd, n); r.y = abs(r.y) + .12;
		vec3 sh = env_at(r, wp, open, 7.5); EMISSION += clamp(mix(vec3(dot(sh, vec3(.3, .55, .15))), sh, .45) * gz * mix(.10, .17, road) * (.7 + .6 * v), vec3(0.0), vec3(4.0));
	}
	if (wp.y < -.55) c *= 1.0 + 1.9 * sunnet(wp, n.y, night_k); ALBEDO = c * far_sun(wp, n, dist);
	if (night_k > .01 && dist > 180.0) { // 하늘에서 본 밤길: 가로등이 죽 이어져 길이 불빛 띠로 보인다
		float kl = smoothstep(180.0, 340.0, dist) * (wild ? smoothstep(.1, .5, g.r) * (1.0 - step(.3, k3.b)) : 1.0) * night_k; float sp = clamp(d, -40.0, 60.0);
		EMISSION += vec3(1.0, .60, .27) * kl * (exp(-max(sp, 0.0) * .22) * (.5 + .5 * smoothstep(-9.0, -1.0, sp))) * (.035 + .30 * c) * (.55 + .9 * nz(mid));
	}
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
