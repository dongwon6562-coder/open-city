shader_type spatial;
render_mode cull_back;
// 땅 한 장: 길까지의 거리(sdf)로 차도, 연석, 보도를 가르고 바닥 종류(gnd)로 잔디, 모래, 콘크리트, 숲을 섞는다
uniform sampler2D sdf : filter_linear, repeat_disable;
uniform sampler2D gnd : filter_linear, repeat_disable;
uniform sampler2D asph : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D asph_n : filter_linear_mipmap;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D pave_n : filter_linear_mipmap;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D grass_n : filter_linear_mipmap;
uniform sampler2D conc : source_color, filter_linear_mipmap_anisotropic;
#include "shade.gdshaderinc"
uniform sampler2D sdf2 : filter_linear, repeat_disable; uniform sampler2D gnd2 : filter_linear, repeat_disable; uniform sampler2D gnd3 : filter_linear, repeat_disable; // 도시 바깥 10km: 길 거리(4m), 바닥(5m), 시골 바닥(붉은 땅, 밭, 흙길, 밭 방향)
varying vec3 wp; varying vec3 wn;
// 젖은 길에서 되비친 빛을 따라가 길가 건물에 닿는 곳을 찾는다. 닿으면 가게 불빛과 창문, 못 닿으면 하늘
vec3 street_at(vec3 o, vec3 r) {
	vec2 h = normalize(r.xz + vec2(1e-5)); float sl = r.y / max(length(r.xz), .02); float t = 0.0; float hit = 0.0; float d = 0.0;
	for (int i = 0; i < 9; i++) { d = textureLod(sdf, ((o.xz + h * t) / 2.0 + 750.5) / 1501.0, 0.0).r; if (d > 4.6) { hit = 1.0; break; } t += max(4.9 - d, .9); if (t * sl > 90.0) break; }
	hit = max(hit, smoothstep(-6.0, 4.6, d) * .9);
	vec3 sky = mix(sky_hor, sky_top, smoothstep(.0, 1.2, sl)); vec2 q = o.xz + h * t; vec4 s = textureLod(shade_map, (q / 2.5 + 600.5) / 1201.0, 0.0); float built = textureLod(gnd, (q / 2.5 + 600.5) / 1201.0, 0.0).r;
	float y = t * sl; float top = mix(5.0, max(s.b * 255.0 - s.g * 127.5, 6.0) * 1.35, built); float wall = max(hit, smoothstep(.12, .03, sl)) * smoothstep(top * 1.5 + 3.0, top * .5, y);
	vec2 us = (q / 2.0 + 750.5) / 1501.0; float e = 2.0 / 1501.0; vec2 gr = vec2(textureLod(sdf, us + vec2(e, 0.0), 0.0).r - textureLod(sdf, us - vec2(e, 0.0), 0.0).r, textureLod(sdf, us + vec2(0.0, e), 0.0).r - textureLod(sdf, us - vec2(0.0, e), 0.0).r); gr = floor(atan(gr.x, gr.y) * 12.0 + .5) / 12.0 * vec2(1.0); float al = q.x * cos(gr.x) - q.y * sin(gr.x); float sid = floor(al / 5.0); float on = step(.25, h21(vec2(sid, 3.0)));
	vec3 lamp = mix(vec3(1.0, .72, .40), mix(vec3(1.0, .25, .35), vec3(.4, .8, 1.0), h21(vec2(sid, 8.0))), step(.72, h21(vec2(sid, 5.0))));
	float shop = on * smoothstep(6.5, .5, y) * smoothstep(.0, .3, fract(al / 5.0)) * smoothstep(1.0, .7, fract(al / 5.0));
	vec2 wc = vec2(al / 3.0, y / 3.25); float win = step(.80, h21(floor(wc))) * step(4.0, y) * smoothstep(.1, .3, fract(wc.x)) * smoothstep(.9, .7, fract(wc.x)); float fade = 1.0 / (1.0 + t * .02);
	vec3 face = mix(sky_hor * mix(vec3(.16, .13, .11), vec3(.22), h21(vec2(floor(al / 20.0), 1.0))), vec3(.012, .013, .02), night_k) + built * hit * night_k * fade * (lamp * shop * .8 + vec3(1.0, .76, .45) * win * .22);
	return mix(sky, face, wall);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; vec2 us = (p / 2.0 + 750.5) / 1501.0; float d = texture(sdf, us).r; vec4 g = texture(gnd, (p / 2.5 + 600.5) / 1201.0);
	bool wild = max(abs(p.x), abs(p.y)) > 1498.0; vec4 k3 = vec4(0.0); vec2 u2 = ((p - vec2(-5000.0, -7800.0)) / 5.0 + .5) / 2001.0;
	if (wild) { us = ((p - vec2(-5000.0, -7800.0)) / 4.0 + .5) / 2501.0; d = texture(sdf2, us).r; g = texture(gnd2, u2); k3 = texture(gnd3, u2); }
	float dist = length(VERTEX); vec3 n = normalize(wn); float steep = smoothstep(.86, .72, n.y);
	float big = texture(conc, p * .011).r; float mid = texture(conc, p * .047).g; float v = (big * .6 + mid * .4) * 2.0; // 넓은 얼룩
	// 풀, 숲, 모래, 바위
	vec3 gt = texture(grass, p / 6.0).rgb; float flat_ = wild ? smoothstep(25.0, 85.0, dist) * .9 : 0.0; gt = mix(gt, textureLod(grass, p / 6.0, 9.0).rgb, flat_); /* 멀리서는 고른 색: 같은 무늬가 줄지어 보이지 않게 */ vec3 c = gt * mix(vec3(.38, .51, .32), vec3(.52, .58, .36), clamp(v - .55, 0.0, 1.0)) * 1.05; vec3 nm = texture(grass_n, p / 6.0).rgb; float bump = .7;
	c = mix(c, gt * vec3(.52, .44, .30) * (.7 + .4 * v), g.a * .8);
	vec3 st = texture(conc, vec2(p.x + p.y, wp.y * 1.6) / 9.0).rgb; vec3 rock = st * mix(vec3(.50, .46, .41), vec3(.36, .33, .30), fract(wp.y * .31 + mid)); if (wild) { vec3 r1 = texture(conc, vec2(p.x * .7 + p.y * .7, wp.y * 1.1) / 23.0).rgb; rock = r1 * mix(vec3(.30, .29, .27), vec3(.17, .17, .165), smoothstep(.3, .7, texture(conc, vec2(p.x - p.y, wp.y * 2.2) / 61.0).g)); } c = mix(c, rock, steep);
	if (wild) { // 붉은 황무지, 줄 맞춘 밭, 산꼭대기의 눈
		c = mix(c, c * (texture(grass, p / 71.0).g * 1.1 + .45), .55 * smoothstep(20.0, 90.0, dist)) * mix(vec3(1.0), vec3(1.12, 1.02, .84), smoothstep(.45, .7, big)); // 되풀이되는 무늬를 흐트린다
		float red = k3.r; vec3 sandr = mix(texture(conc, p / 9.0).rgb, textureLod(conc, p / 9.0, 9.0).rgb, flat_); vec3 rc = sandr * mix(vec3(.80, .47, .30), vec3(.72, .54, .38), clamp(v - .5, 0.0, 1.0)) * .62; float band = fract(wp.y * .085 + big * .5); vec3 rk = st * mix(vec3(.62, .30, .20), vec3(.78, .50, .34), smoothstep(.2, .3, band) * smoothstep(.9, .8, band)) * .75;
		c = mix(c, mix(rc, rk, smoothstep(.93, .80, n.y)), red); bump *= 1.0 - red * .5;
		vec2 fq = (p - vec2(-5000.0, -7800.0)) / 5.0; ivec2 f0 = ivec2(floor(fq)); vec2 fw = fract(fq); vec4 fv = vec4(0.0); float fc = 0.0; /* 밭 가장자리가 계단처럼 보이지 않게 둘레 네 칸을 섞는다 */
		for (int q = 0; q < 4; q++) { ivec2 o_ = ivec2(q & 1, q >> 1); vec4 t_ = texelFetch(gnd3, f0 + o_, 0); fc += step(.15, t_.g) * (o_.x == 1 ? fw.x : 1.0 - fw.x) * (o_.y == 1 ? fw.y : 1.0 - fw.y); if (t_.g > fv.g) { fv = t_; } } float fk = floor(fv.g * 255.0 / 45.0 - .1); float isf = smoothstep(.42, .58, fc);
		if (isf > 0.0) { float a = fv.a * 3.14159; float row = dot(p, vec2(-sin(a), cos(a))); vec3 crop = fk < 1.5 ? vec3(.52, .40, .15) : fk < 2.5 ? vec3(.17, .27, .08) : fk < 3.5 ? vec3(.24, .16, .10) : fk < 4.5 ? vec3(.12, .22, .06) : vec3(.36, .35, .13); float w_ = fk < 1.5 ? .8 : 1.6; float rr = abs(fract(row / w_) - .5) * 2.0; float ff = clamp(1.6 - dist * .012 * 1.6 / w_, 0.0, 1.0); crop *= mix(.86, mix(.55, 1.12, smoothstep(.2, .75, rr)), ff) * (.72 + .3 * v); c = mix(c, crop * (.7 + .6 * gt.g), .9); }
		float snow = smoothstep(300.0, 345.0, wp.y + (big - .5) * 70.0) * smoothstep(.55, .75, n.y); c = mix(c, vec3(.86, .89, .94) * (.9 + .12 * v), snow); bump *= 1.0 - snow * .7;
	}
	float shore = smoothstep(2.1, 1.3, wp.y + (mid - .5) * .8) * (1.0 - g.r); c = mix(c, rock * .8, g.r * smoothstep(1.9, 1.5, wp.y)); g.r *= smoothstep(1.5, 1.9, wp.y);
	// 위: 도심 물가는 돌
	 vec3 sandc = texture(conc, p / 7.0).rgb * vec3(.74, .63, .46) * (wild ? .72 : 1.0); float sand = max(g.g, shore * step(d, 60.0));
	c = mix(c, sandc, sand); c = mix(c, c * .55, smoothstep(.5, -.1, wp.y)); bump *= 1.0 - sand * .6;
	c = mix(c, texture(conc, p / 8.0).rgb * mix(vec3(.30, .30, .29), mix(vec3(.40, .32, .22), vec3(.48, .28, .18), k3.r), smoothstep(.1, .5, k3.b)) * (.75 + .35 * v), smoothstep(.0, 1.0, g.b + (mid - .5) * .7 * step(.02, g.b)));
	float rough = 1.0; float spec = .15;
	// 보도
	float walk = clamp(g.r * 1.3, 0.0, 1.0) * step(0.0, d + .3); vec3 pv = texture(pave, p / 4.0).rgb * (.70 + .22 * v); c = mix(c, pv, walk); nm = mix(nm, texture(pave_n, p / 4.0).rgb, walk); bump = mix(bump, 1.0, walk);
	// 차도와 연석
	float aa = clamp(dist * .004, .02, 1.5); float road = smoothstep(aa, -aa, d);
	if (d < 1.6 + aa) {
		vec3 a = texture(asph, p / 8.0).rgb; float la = dot(a, vec3(.33)); a = mix(vec3(la), a, .35) * vec3(1.0, 1.01, 1.03); a = mix(a, vec3(.085), .30) * 1.5 + .012; // 회색 아스팔트
		float seam = texture(asph, p / 1.7).g; a *= .82 + .55 * seam; // 자갈 알갱이
		float patch_ = smoothstep(.60, .64, big + mid * .25); a *= mix(1.0, .86, patch_) * (.93 + .12 * v);
		float lane = abs(fract((-d - .2) / 3.4) - .5) * 3.4; float wear = smoothstep(.42, .12, abs(lane - .82)); a *= 1.0 - .13 * wear * step(d, -.6); a *= 1.0 - .20 * smoothstep(.45, .0, lane) * step(d, -1.2) * (.4 + .6 * mid); // 바퀴가 지나 매끈해진 자국과 가운데 기름때
		a = mix(a, a * .66, smoothstep(-.8, -.15, d)); // 배수로의 때
		if (k3.b > .3) { vec3 e_ = texture(conc, p / 5.0).rgb; float rut = smoothstep(.55, .1, abs(abs(-d - 2.7) - .0)); a = e_ * mix(vec3(.36, .28, .19), vec3(.46, .25, .16), k3.r) * (.85 + .3 * v) * (1.0 - .22 * rut); road *= smoothstep(.3, -1.2, d + (mid - .5) * 1.6); }
		c = mix(c, a, road); nm = mix(nm, texture(asph_n, p / 8.0).rgb, road); bump = mix(bump, .8, road); walk = mix(walk, 1.0, road);
		float curb = (wild ? smoothstep(.2, .5, g.r) : 1.0) * smoothstep(aa, -aa, abs(d - .17) - .17) * step(d, 1.5); vec3 cc = texture(conc, p * .4).rgb * vec3(.74, .73, .70); c = mix(c, cc, curb * (1.0 - smoothstep(60.0, 160.0, dist)));
		if (dist < 70.0 && !wild) { float e = 1.0 / 1501.0; vec2 gr = vec2(texture(sdf, us + vec2(e, 0.0)).r - d, texture(sdf, us + vec2(0.0, e)).r - d); float lip = smoothstep(.0, .05, d) * smoothstep(.16, .08, d); n = normalize(n - vec3(gr.x, 0.0, gr.y) * lip * .9); }
	}
	float w = wet_k * max(road, walk * .8); ROUGHNESS = mix(rough, .16, w * (.7 + .3 * (1.0 - v * .5))); SPECULAR = mix(spec, .12, w); c *= mix(1.0, .6, wet_k * mix(.5, 1.0, max(road, walk)));
	vec2 b = (nm.rg * 2.0 - 1.0) * bump * clamp(1.4 - dist / 60.0, 0.0, 1.0); n = normalize(n + vec3(b.x, 0.0, -b.y) * .8);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); float open = sky_vis(wp, vec3(0.0)); AO = mix(.48, 1.0, open); AO_LIGHT_AFFECT = .1;
	if (w > .01 && !wild && dist < 220.0 * detail_k) { // 젖은 길에 하늘, 건물, 켜진 창이 비친다. 웅덩이는 거울에 가깝다
		vec3 vd = normalize(CAMERA_POSITION_WORLD - wp); float pud = smoothstep(.52, .66, mid * .6 + big * .55) * road; vec3 fine = texture(asph_n, p / 2.6).rgb * 2.0 - 1.0; vec3 rn = normalize(mix(n + vec3(fine.x, 0.0, fine.y) * .35, vec3(0.0, 1.0, 0.0), .62 + .34 * pud)); vec3 r = reflect(-vd, rn); r.y = abs(r.y);
		float f = mix(.04, .62, pow(1.0 - clamp(dot(rn, vd), 0.0, 1.0), 4.0)) * mix(.42, 1.0, pud) * mix(1.0, .75, texture(asph, p / 5.0).r) * w * smoothstep(220.0, 120.0, dist / max(detail_k, .01)); EMISSION = street_at(wp, r) * f; c *= 1.0 - f * .7; ROUGHNESS = mix(ROUGHNESS, .06, pud * w);
	}
	ALBEDO = c;
}
