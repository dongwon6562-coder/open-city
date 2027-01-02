// far.gdshader와 skyline.gdshader가 함께 쓰는 몸통
// COLOR.a: .2 유리벽, .35~.75 창이 있는 벽(아래 K), .95 옥상(roof.gdshaderinc), 1 민무늬
#include "shade.gdshaderinc"
#include "roof.gdshaderinc"
uniform float night = 0.0; varying vec3 wp; varying vec3 wn; varying flat float id_;
#ifdef SKYLINE
uniform sampler2D mask : filter_nearest, repeat_disable; uniform vec4 area; // 조각이 나타난 칸과 그 그림이 덮는 곳(왼쪽 위, 한 변)
void vertex() { // 상자 한 채: 크기에 맞춰 창을 내고, 조각이 나타난 칸이면 접어 숨긴다. INSTANCE_CUSTOM: r 건물 번호, g 바닥에서 아랫면까지(/256m)
	vec3 o = MODEL_MATRIX[3].xyz; vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / s)); id_ = INSTANCE_CUSTOM.r;
	if (NORMAL.y > .5) { bool house = COLOR.a > .78 && COLOR.a < .84; UV = vec2(VERTEX.x + .5, VERTEX.z + .5) * s.xz; if (house) { COLOR = vec4(vec3(.36, .33, .32) + .10 * fract(o.x), 1.0); } else { COLOR = vec4(id_, s.xz / 128.0, .95); } }
	else if (COLOR.a > .78 && COLOR.a < .84) { COLOR.rgb *= .80; UV = vec2(0.0); }
	if (NORMAL.y < .5) { UV = vec2((abs(NORMAL.x) > .5 ? VERTEX.z * s.z : VERTEX.x * s.x) + .5 * (abs(NORMAL.x) > .5 ? s.z : s.x), (VERTEX.y + .5) * s.y + INSTANCE_CUSTOM.g * 256.0 - 6.0); }
	if (texture(mask, (o.xz - area.xy) / area.z).r > .5) { VERTEX = vec3(0.0); }
}
#else
void vertex() { UV.y = 1.0 - UV.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); id_ = fract(dot(floor(COLOR.rgb * 255.0 + .5), vec3(.0137, .0713, .1391))); }
#endif
// 창 불: 멀어서 창 하나가 한 점보다 작아지면 여러 창을 묶은 칸으로 바꿔 뿌연 한 덩어리가 되지 않게 한다
float lit_at(vec2 g, float w, float p) {
	float l = max(log2(w * 1.5), 0.0); float s = exp2(floor(l)), f = fract(l); float a = rh(floor(g / s) + s * 3.1 + id_ * 51.0), b = rh(floor(g / (s * 2.0)) + s * 6.2 + id_ * 51.0);
	float m = clamp(l, 0.0, 1.0); return mix(mix(step(1.0 - p, a), p * 2.4 * a * a * 1.25, m), p * 3.0 * b * b, f * m);
}
void fragment() {
	float dist = length(VERTEX); vec3 a = pow(COLOR.rgb, vec3(2.2)); vec3 n = normalize(wn); float low = 0.0;
	bool town = max(abs(wp.x), abs(wp.z)) < 1490.0; vec4 sh = town ? texture(shade_map, (wp.xz / 2.5 + 600.5) / 1201.0) : vec4(1.0, 0.0, 0.0, 1.0); float up = town ? wp.y - sh.g * 127.5 : 40.0;
#ifdef SKYLINE
	if (!town) up = n.y > .5 ? 40.0 : UV.y;
#endif
	if (COLOR.a < .9) {
		float K = COLOR.a < .3 ? -1.0 : COLOR.a > .78 ? 3.0 : floor((COLOR.a - .3) * 10.0 + .001); float glass = K < 0.0 ? 1.0 : 0.0; // 0 벽돌, 1 기둥이 선 돌벽, 2 사무실, 3 민짜, 4 공장
		vec2 cell = K > 3.5 ? vec2(4.5, 4.2) : vec2(3.0, 3.25); vec2 g = UV / cell; vec2 f = abs(fract(g) - .5); vec2 w = fwidth(g); float ww = max(w.x, w.y);
		vec2 hw = glass > .5 ? vec2(.47, .39) : K < .5 ? vec2(.25, .33) : K < 1.5 ? vec2(.25, .33) : K < 2.5 ? vec2(.40, .32) : K < 3.5 ? vec2(.22, .26) : vec2(.34, .22);
		vec2 m = 1.0 - smoothstep(hw - w * .5, hw + w * .5, f); float blur = clamp(ww * 1.4 - .3, 0.0, 1.0); float win = mix(m.x * m.y, hw.x * hw.y * 4.0, blur); float mx = mix(m.x, hw.x * 2.0, clamp(w.x * 1.4 - .3, 0.0, 1.0)); vec2 gi = floor(g); float h = rh(gi + id_ * 37.0);
		float fl = floor(g.y); float mech = glass * step(.5, fract(id_ * 9.7)) * step(13.5, mod(fl, 15.0)); // 유리 건물 중간의 기계층
		vec3 wall = a * mix(.86 + .22 * rn(vec2(UV.x * .13, UV.y * .035) + id_ * 60.0), 1.0, glass); // 빗물이 흘러내린 얼룩
		if (K > .5 && K < 1.5) { wall = mix(wall * 1.14, wall * .42, mx); } // 밝은 돌기둥과 창 사이의 어두운 판
		else if (K > 1.5 && K < 2.5) { wall *= 1.0 - .20 * (1.0 - smoothstep(.02, .05 + w.y, abs(fract(g.y) - .97))) * (1.0 - blur); }
		else if (glass > .5) { wall = vec3(.20, .205, .21) * (.8 + .4 * fract(id_ * 5.0)); }
		float band = smoothstep(.46, .49, abs(fract(g.y / 7.0 + .02) - .5)) * (1.0 - glass) * step(K, 2.5) * (1.0 - clamp(w.y * 3.0 - .4, 0.0, 1.0)); wall *= 1.0 + .22 * band;
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 r = reflect(-v, normalize(n + (vec3(h, rh(gi + 3.0), rh(gi + 19.0)) - .5) * .07 * (1.0 - blur))); // 창마다 조금씩 다른 하늘이 비친다
		vec3 sky = mix(sky_hor, sky_top, smoothstep(.0, .8, abs(r.y))) * mix(.25, .9, smoothstep(-10.0, 70.0, wp.y + r.y * 60.0)); float fr = mix(.16, .80, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0)) * mix(.5, 1.0, glass);
		vec3 tint = glass > .5 ? mix(vec3(.018, .042, .060), vec3(.030, .060, .055), fract(id_ * 3.3)) * (1.0 + .8 * (h - .5) * (1.0 - blur)) : vec3(.016, .022, .028) + .10 * step(.74, h) * (1.0 - blur) * vec3(1.0, .97, .88); // 블라인드를 내린 창
		vec3 pane = mix(tint, sky * .55, fr); pane = mix(pane, vec3(.06), mech); a = mix(wall, pane, win);
		float shop = town && K < 2.5 ? smoothstep(4.3, 3.6, up) : 0.0; if (shop > .01) { float sx = fract(UV.x / 5.5); a = mix(a, mix(vec3(.05, .055, .06), vec3(.16, .13, .10) * (.5 + rh(vec2(floor(UV.x / 5.5), id_ * 91.0))), step(.86, sx)), shop); } // 일 층 가게
		float busy = (K > 1.5 && K < 2.5 || glass > .5) ? mix(.08, .32, fract(id_ * 13.0)) : mix(.16, .34, fract(id_ * 13.0)); float row = glass + step(1.5, K) * step(K, 2.5); // 사무실은 층째로 켜져 있다
		float lit = lit_at(g, ww, busy); lit = mix(lit, max(lit, step(1.0 - busy * .35, rh(vec2(fl, id_ * 77.0))) * .9 * step(.12, h)), step(.5, row) * (1.0 - clamp(w.y * 1.6 - .4, 0.0, 1.0))) * (1.0 - mech);
		vec3 warm = mix(vec3(1.0, .68, .36), vec3(.86, .92, 1.0), clamp(step(.80, rh(gi + 8.0)) * (1.0 - blur) + row * step(.35, fract(id_ * 17.0)) * .8, 0.0, 1.0));
		float on = night * smoothstep(.05, .75, night); EMISSION = warm * win * lit * on * (.55 + .75 * rh(gi + 5.0) * (1.0 - blur)); EMISSION += vec3(1.0, .70, .40) * shop * on * .55 * step(.3, rh(vec2(floor(UV.x / 5.5), id_ * 33.0)));
		if (town && n.y < .5) EMISSION += a * vec3(1.0, .62, .30) * night * .9 * exp(-max(up, 0.0) / 9.0); // 가로등이 벽 아래쪽을 비춘다
		if (town && glass < .5 && up > 62.0 && night > .01 && fract(id_ * 29.0) < .45) { float top = textureLod(shade_map, ((wp.xz - n.xz * 6.0) / 2.5 + 600.5) / 1201.0, 0.0).b * 255.0 - wp.y; EMISSION += a * vec3(1.0, .80, .55) * night * .9 * smoothstep(16.0, 1.0, top); } // 꼭대기를 비추는 조명
		a *= 1.0 - .25 * night; ROUGHNESS = mix(.9, mix(.45, .22, glass), win); SPECULAR = mix(.2, .5, win); AO = mix(.34, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .22;
	} else if (COLOR.a < .97) { a = roof_at(COLOR.r, UV, COLOR.gb * 128.0, dist); AO = mix(.4, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .2; ROUGHNESS = .95; SPECULAR = .12;
#ifdef SKYLINE
		vec2 s = COLOR.gb * 128.0, q = UV; vec2 b = abs(q - s * vec2(.7, .3)) - min(vec2(2.2), s * .18); a = mix(a, vec3(.20, .19, .18), step(max(b.x, b.y), 0.0)); vec2 b2 = b - sun_dir.xz * -3.0; // 멀어서 그려 넣은 기계실
#endif
	} else { ROUGHNESS = .95; SPECULAR = .1; }
	ALBEDO = a; SNOWY(wp, n.y)
	ALBEDO *= far_sun(wp, n, dist);
}
