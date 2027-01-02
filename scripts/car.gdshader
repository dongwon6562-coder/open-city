shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 자동차의 불투명한 면. UV.x = 재질 번호(tools/cars/body.py), UV.y = 둘레가 트인 정도(미리 구움)
// COLOR.rgb = 차 색, COLOR.a = (상태 + 차 번호) / 4. 상태 0 꺼짐, 1 켜짐, 2 켜고 멈추는 중, 3 탄 차
uniform float kind = 0.0; // 0 세단 1 스포츠 2 해치 3 밴 4 SUV 5 픽업 6 택시 7 순찰차 8 바퀴 9 오토바이 10 보트 11 경찰 보트 12 헬리콥터
uniform vec4 dim = vec4(.97, 2.5, 1.45, .93); // 반폭, 반길이, 높이, 창 아래 선
uniform vec2 scr = vec2(.37, .95); // 계기판 가운데
uniform vec4 helm = vec4(0.0); // 핸들 가운데, 꺾은 각도 (내가 모는 차만)
uniform float mine = -1.0;
uniform vec4 swing = vec4(0.0); uniform float door_car = -1.0; // 앞문이 열린 각도(왼쪽, 오른쪽), 경첩의 z와 x
uniform vec2 dial = vec2(0.0); // 속도계와 회전계 바늘 0~1
uniform vec2 plate = vec2(.4, .65); uniform vec2 psize = vec2(.305, .155);
uniform float bay = 0.0; // 수송차의 뒷문이 열렸나
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable;
#include "crush.gdshaderinc"
#include "shade.gdshaderinc"
#include "carlife.gdshaderinc"
uniform vec4 wind = vec4(0.0); uniform vec4 bow = vec4(0.0); uniform float bow2 = 0.0; uniform vec4 wipe1 = vec4(0.0); uniform vec4 wipe2 = vec4(0.0); // 앞유리의 면과 와이퍼 둘(축, 도는 각, 길이)
uniform vec2 axle = vec2(1.5, -1.4); uniform float amber = 0.0; // 바퀴 자리, 뒤에 노란 깜빡이가 따로 있나
varying flat vec4 soil; varying flat vec4 live; varying flat vec2 film;
float bowed(float u, float w) { return bow.x + bow.y * u * u + bow.z * w + bow.w * w * w + bow2 * u * u * w; }
varying vec3 wp; varying vec3 op; varying vec3 on; varying float dm; varying flat float mid; varying flat vec2 st; varying flat vec4 mods; // 꾸민 것: 마감, 줄무늬, 창, 줄무늬 색 (INSTANCE_CUSTOM의 정수 자리)
void vertex() {
	vec3 q = VERTEX, m = NORMAL; op = q; on = m; mid = floor(UV.x + .5); dm = 0.0; st = vec2(0.0); mods = floor(INSTANCE_CUSTOM + .0001); vec4 hit = max(INSTANCE_CUSTOM - mods, 0.0);
	if (kind < 7.5 || kind > 8.5) { if (kind < 7.5) { dm = hurt_at(q, hit); crush(q, m, hit); } float a = min(COLOR.a, .999) * 4.0; st = vec2(floor(a), fract(a)); }
	if (kind > 11.5) st = vec2(1.0, 0.0);
	soil = vec4(0.0); live = vec4(0.0); film = vec2(0.0);
	float ca = COLOR.a * 4.0; bool has = kind < 9.5 && ca < 3.999; // 표를 읽는 것은 거리의 차뿐
	if (has) { float id = fract(ca); soil = life(id, 0); live = life(id, 1); film = life(id, 3).xw;
		if (UV2.y > .5 && wipe1.w > .1) { // 와이퍼: 유리의 면을 따라 축을 돈다
			vec4 wp_ = UV2.y < 1.5 ? wipe1 : wipe2; float ph = life(id, 2).x, t_ = ph < 6.2832 ? (.5 - .5 * cos(ph)) * wp_.z : 0.0; vec2 d_ = q.yz - wind.xy; float w_ = dot(d_, wind.zw), h_ = dot(d_, vec2(-wind.w, wind.z)) - bowed(q.x, w_);
			vec2 e_ = vec2(q.x, w_) - wp_.xy; float c_ = cos(t_), s_ = sin(t_); e_ = wp_.xy + vec2(e_.x * c_ - e_.y * s_, e_.x * s_ + e_.y * c_); h_ += bowed(e_.x, e_.y); q.x = e_.x; q.yz = wind.xy + wind.zw * e_.y + vec2(-wind.w, wind.z) * h_;
		}
	}
	if (mid > .5 && mid < 10.5 && abs(st.y - mine) < .004) { vec3 d = op - helm.xyz; if (dot(d, d) < .047) { vec3 a = vec3(0.0, -.389, .921); float s = sin(helm.w), k = cos(helm.w); q = helm.xyz + d * k + cross(a, d) * s + a * dot(a, d) * (1.0 - k); m = m * k + cross(a, m) * s + a * dot(a, m) * (1.0 - k); } }
	if (UV2.x > .5 && door_car > 0.0 && abs(st.y - door_car) < .004) { float s_ = UV2.x < 1.5 ? 1.0 : -1.0, a_ = -s_ * (UV2.x < 1.5 ? swing.x : swing.y); vec3 h_ = vec3(s_ * swing.w, 0.0, swing.z), d_ = q - h_; float c_ = cos(a_), n_ = sin(a_); q = h_ + vec3(d_.x * c_ + d_.z * n_, d_.y, d_.z * c_ - d_.x * n_); m = vec3(m.x * c_ + m.z * n_, m.y, m.z * c_ - m.x * n_); }
	VERTEX = q; NORMAL = m; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
//                     칠          검은 부속     크롬        고무          전조등 알    후미등 바탕        유리(멀리)   틈            번호판       그릴          등 속        방향등           바닥          시트              화면          후진등      덮개(멀리)  낮등      후미등 줄       붉은 덮개(멀리)  휠            천장
const vec3 COL[25] = {vec3(1.0), vec3(.008), vec3(.62), vec3(.009), vec3(.75), vec3(.075, .003, .003), vec3(.012), vec3(.004), vec3(.72), vec3(.010), vec3(.05), vec3(.55, .16, .01), vec3(.012), vec3(.024, .022, .020), vec3(.008), vec3(.6), vec3(.22), vec3(.75), vec3(.30, .008, .006), vec3(.24, .008, .006), vec3(.36, .37, .385), vec3(.3), vec3(.66, .66, .63), vec3(.19, .085, .032), vec3(.050, .020, .009)};
const float RGH[25] = {.13, .52, .10, .85, .08, .25, .05, .9, .45, .6, .22, .2, .95, .8, .15, .2, .06, .2, .2, .08, .26, .9, .28, .55, .6};
const float RFL[25] = {.055, .035, .0, .012, .0, .05, .07, .0, .04, .02, .05, .05, .0, .010, .05, .05, .06, .05, .05, .06, .0, .0, .035, .025, .02};
float needle(vec2 g, float v, float w) { float a = mix(-2.1, 2.1, clamp(v, 0.0, 1.0)); vec2 d = vec2(sin(a), cos(a)); return smoothstep(w, .0, abs(g.x * d.y - g.y * d.x) - .0008) * step(0.0, dot(g, d)); }
const vec3 INK[8] = {vec3(.80), vec3(.006), vec3(.50, .012, .010), vec3(.62, .33, .035), vec3(.012, .07, .38), vec3(.75, .16, .008), vec3(.015, .20, .05), vec3(.38, .39, .40)}; // 줄무늬 색
float word(vec2 u, vec4 r) { vec2 a = step(vec2(0.0), u) * step(u, vec2(1.0)); return textureGrad(marks, (r.xy + clamp(u, 0.0, 1.0) * r.zw) / vec2(1024.0, 384.0), dFdx(u) * r.zw / vec2(1024.0, 384.0), dFdy(u) * r.zw / vec2(1024.0, 384.0)).r * a.x * a.y; }
void fragment() {
	if (bay > .5 && op.z < -2.98 && abs(op.x) < .875 && op.y > .80 && op.y < 2.505) discard;
	int k = int(mid + .5); vec3 paint = pow(COLOR.rgb, vec3(2.2)), c = COL[k], glow = vec3(0.0), n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp);
	float rg = RGH[k], rf = RFL[k], met = (k == 2 || k == 4 || k == 20) ? 1.0 : 0.0, ao = UV.y, lit = st.x > .5 && st.x < 2.5 && dm < .45 ? 1.0 : 0.0, brk = st.x > 1.5 && st.x < 2.5 && dm < .45 ? 1.0 : 0.0, flake = 0.0; float open = sky_vis(wp, vec3(0.0)); bool burnt = st.x > 2.5 && st.x < 3.5;
	float y = op.y, z = op.z, sg = op.x > 0.0 ? live.x : live.y, turn = clamp(sg, 0.0, 1.0), sig_ = step(.001, sg); // 켜짐 1, 깜빡이는 사이 .01
	if (!FRONT_FACING && kind < 8.5 && (k == 0 || k == 1 || k == 7)) { c = y > dim.w + .1 ? vec3(.15, .145, .135) : vec3(.022); rg = .9; rf = 0.0; ao = y > dim.w + .1 ? .55 : .35; n = -n; }
	else if (k == 0) {
		c = paint * .62;
		if (kind > 12.5 && kind < 13.5) { // 민간 헬기: 위는 흰색, 아래는 칠한 색, 사이에 짙은 띠
			float s = y - 1.16 - max(0.0, -z - .9) * .13 + smoothstep(1.6, 2.9, z) * .34, w = fwidth(s) + .001; c = mix(c, vec3(.74), smoothstep(-w, w, s)); c = mix(c, vec3(.010, .012, .018), smoothstep(-w, w, s) * smoothstep(w, -w, s - .055)); if (z < -6.2) c = paint * .62; c = mix(c, vec3(.016, .018, .022), smoothstep(.55, .62, z) * smoothstep(1.22, 1.26, y)); /* 유리를 잡은 테는 검게: 안에서 볼 때 눈부시지 않다 */
		} else if (kind > 13.5) { // 경비행기: 흰 몸에 꼬리로 올라가는 띠, 날개 끝과 꼬리는 칠한 색
			float s = y - 1.16 - max(0.0, -z - .4) * .15, w = fwidth(s) + .001, b = smoothstep(-w, w, s + .16) * smoothstep(w, -w, s - .02), t = smoothstep(-w, w, s - .05) * smoothstep(w, -w, s - .09); vec3 wh = vec3(.76, .76, .73); c = mix(wh, paint * .62, max(b, t) * step(abs(op.x), .9)); float wx = fwidth(op.x) + .001; c = mix(c, paint * .62, smoothstep(4.55 - wx, 4.55 + wx, abs(op.x))); if (z < -4.0 && y > 2.35) c = paint * .62; if (z > 2.40) c = paint * .62; if (y < .5) c = paint * .62;
		} else if (kind > 11.5) { // 남색 바탕에 비스듬한 흰 띠
			float s = y - 1.02 - max(0.0, -z - .9) * .17, w = fwidth(s) + .001; c = mix(vec3(.010, .016, .045), vec3(.78), smoothstep(-w, w, s) * smoothstep(w, -w, s - .20) * step(z, 2.3)); if (z < -1.4) c = mix(c, vec3(.78), step(.0, -z - 6.2) * .0);
			if (abs(on.x) > .4 && z < -1.6) c = mix(c, vec3(.80), word(vec2(sign(op.x) * -(z + 3.0) / 1.5 + .5, .5 - (y - 1.70) / .25), vec4(0.0, 128.0, 640.0, 128.0)));
		}
		if (abs(kind - 3.2) < .05) { // 수송차: 밝은 은회색 철판에 짙은 초록 띠와 회사 이름
			float w = fwidth(y) + .001, b = smoothstep(1.00 - w, 1.00 + w, y) * smoothstep(1.34 + w, 1.34 - w, y) * step(z, 1.5); c = mix(c, vec3(.006, .045, .030), b); float g = smoothstep(.016 + w, .016, abs(y - 1.385)) * step(z, 1.5); c = mix(c, vec3(.42, .27, .05), g);
			if (abs(on.x) > .6) { float s = -sign(op.x), za = s < 0.0 ? .68 : 1.95, zb = s < 0.0 ? 2.00 : .62; c = mix(c, vec3(.86), word(vec2(s * (z + za) / 1.15 + .5, .5 - (y - 1.17) / .25), vec4(0.0, 256.0, 512.0, 128.0))); c = mix(c, vec3(.86), word(vec2(s * (z + zb) / 1.15 + .5, .5 - (y - 1.17) / .19), vec4(512.0, 256.0, 512.0, 128.0))); }
			if (on.z < -.6) c = mix(c, vec3(.006, .045, .030), word(vec2(-op.x / .62 - .32, .5 - (y - 2.33) / .15), vec4(0.0, 256.0, 512.0, 128.0)));
			if (y > 2.55) c = mix(c, vec3(.40), .5);
		}
		if (kind > 6.5 && kind < 7.5) { float door = step(abs(z + .16), 1.04) * step(.25, y); c = mix(vec3(.003, .003, .004), vec3(.80), max(door, step(1.30, y)) ); if (abs(on.x) > .6) c = mix(c, vec3(.012, .02, .06), word(vec2(sign(op.x) * -(z - .30) / .86 * 1.0 + .5, .5 - (y - .66) / .19), vec4(0.0, 128.0, 640.0, 128.0))); }
		else if (kind > 5.5 && kind < 6.5 && abs(on.x) > .55) {
			vec2 g = vec2(z, y - .735) / .042; float w = max(fwidth(g.y), .001), band = smoothstep(1.0 + w, 1.0 - w, abs(g.y)) * step(-1.9, z) * step(z, 1.05); vec2 f = floor(g); c = mix(c, mix(vec3(.012), vec3(.85), mix(mod(f.x + f.y, 2.0), .5, clamp(w * 2.0 - .4, 0.0, 1.0))), band);
			c = mix(c, vec3(.012), word(vec2(sign(op.x) * -(z - .42) / .56 + .5, .5 - (y - .53) / .19), vec4(640.0, 128.0, 384.0, 128.0)));
		}
		else if (mods.y > .5 && kind < 7.5) { // 줄무늬
			vec3 ink = INK[int(clamp(mods.w, 0.0, 7.0) + .5)]; float ax = abs(op.x), w = max(fwidth(op.x), .001), up = smoothstep(.75, .6, abs(on.x)), m = 0.0; int s = int(mods.y + .5);
			if (s == 1) m = smoothstep(.095 + w, .095, abs(ax - .16)) * up;
			else if (s == 2) m = smoothstep(.20 + w, .20, ax) * up;
			else if (s == 3) { float wy = max(fwidth(y), .001); m = (1.0 - up) * smoothstep(.055 + wy, .055, abs(y - dim.w * .50)); m = max(m, (1.0 - up) * smoothstep(.010 + wy, .010, abs(y - dim.w * .50 - .085))); }
			else if (s == 4) m = smoothstep(dim.w + .015, dim.w + .025, y) * step(abs(z), dim.y - .35);
			else { float t = (dim.y - z) / (dim.y * 1.35), f = .5 + .5 * sin(y * 21.0 + 1.2 * sin(y * 9.0 + ax * 6.0) + ax * 17.0 * up); f = pow(f, 1.5) * .75 + .18; float e = fwidth(t) * 2.0; m = smoothstep(f + e, f, t) * step(y, dim.w + .16); ink = mix(ink, ink * vec3(1.0, .28, .12), smoothstep(f - .28, f, t)); }
			c = mix(c, ink, m);
		}
		flake = .30 * step(.002, abs(paint.r - paint.g) + abs(paint.b - paint.g) + step(paint.r, .4));
		if (mods.x > .5 && mods.x < 1.5) { flake = .62; } else if (mods.x > 1.5 && mods.x < 2.5) { flake = .06; rf = .006; rg = .62; } else if (mods.x > 2.5) { float q = 1.0 - clamp(dot(n, v), 0.0, 1.0); c = mix(c, c.gbr * .9 + vec3(.03, .02, .05), smoothstep(.15, .75, q)); flake = .55; }
	}
	else if (k == 1 && kind > 7.5 && kind < 8.5) { float r = length(op.yz); c = mix(vec3(.05), vec3(.42), step(r, .062)); rf = .05; rg = .35; }
	else if (k == 2 && kind > 7.5 && kind < 8.5) { float r = length(op.yz); rg = .3; c *= .55 + .1 * sin(r * 900.0); } // 브레이크 원판
	else if (k == 3) { float r = length(op.yz) / .335; c *= 1.0 + .7 * smoothstep(.012, .0, abs(r - .80)) + .5 * step(.97, r); }
	else if (k == 20 && kind > 7.5 && kind < 8.5) c *= COLOR.rgb;
	else if (k == 23) { float g = fract(op.x * 11.0); c *= .75 + .4 * vn(vec3(op.x * 40.0, 0.0, z * 2.5)); c *= 1.0 - .7 * smoothstep(.06, .0, min(g, 1.0 - g)) * clamp(.02 / max(fwidth(op.x), .0001), 0.0, 1.0); }
	else if (k == 22 && kind > 10.5 && kind < 11.5) { // 경찰 보트의 띠와 글자
		float s = z * .5 + y - .65, w = fwidth(s) + .001; if (abs(on.x) > .6 && y > .98 - .7 && y < 1.02 && abs(z) < 1.2) { c = mix(c, vec3(.012, .02, .06), word(vec2(sign(op.x) * -(z + .1) / 1.5 + .5, .5 - (y - .80) / .30), vec4(0.0, 128.0, 640.0, 128.0))); }
		if (y > 2.09 && y < 2.21) c = vec3(.012, .02, .06);
	}
	else if (k == 4) glow = vec3(1.0, .95, .86) * lit * (.25 + 5.0 * night_k);
	else if (k == 5) { glow = vec3(1.0, .02, .012) * (.015 + lit * (.02 + .10 * night_k) + brk * .25); if (amber < .5) glow = mix(glow, vec3(1.0, .02, .012) * .42, turn); }
	else if (k == 7) { float px = fwidth(op.x) + fwidth(op.y) + fwidth(op.z); c = mix(paint * .45, c, clamp(.003 / px, 0.0, 1.0)); rf = .03; } // 멀어서 틈이 점보다 가늘면 옅게
	else if (k == 8) {
		float e = z > 0.0 ? 0.0 : 1.0; vec2 u = vec2(op.x * (e > .5 ? -1.0 : 1.0) / psize.x + .5, .5 - (y - mix(plate.x, plate.y, e)) / psize.y);
		c = mix(vec3(.74, .73, .68), vec3(.05, .13, .30), max(step(u.y, .17), step(.93, u.y))); vec2 g = vec2((u.x - .06) / .88 * 7.0, (u.y - .22) / .66); float i = floor(g.x), h = fract(sin((st.y * 63.0 + i * 7.13 + kind * 3.1) * 12.9898) * 43758.5453); float d = i < 2.5 ? 10.0 + floor(h * 22.0) : floor(h * 10.0);
		if (i >= 0.0 && i < 7.0) c = mix(c, vec3(.02, .035, .09), word(vec2(fract(g.x), g.y), vec4(mod(d, 16.0) * 64.0, floor(d / 16.0) * 64.0, 64.0, 64.0)));
	}
	else if (k == 9) { float a = (kind > 3.5 && kind < 5.5) ? abs(fract(y * 17.0) - .5) * 2.0 : max(abs(fract((op.x + y) * 24.0) - .5), abs(fract((op.x - y) * 24.0) - .5)) * 2.0; float w = fwidth(y) * 60.0; c = mix(vec3(.004), vec3(.045), mix(smoothstep(.60, .80, a), .3, clamp(w, 0.0, 1.0))); }
	else if (k == 11) glow = vec3(1.0, .32, .02) * (lit * .06 * (1.0 - turn) + turn * 2.9 * (kind > 3.1 && kind < 3.3 && y > 2.6 ? 0.0 : 1.0) + (kind > 3.1 && kind < 3.3 && y > 2.6 ? lit * .3 : 0.0));
	else if (k == 15) glow = vec3(1.0, .96, .88) * live.z * 2.2;
	else if (k == 14) { // 계기판의 두 바늘 시계와 가운데 화면의 지도
		float on1 = step(.5, st.x) * step(st.x, 2.5), w = fwidth(op.x) + fwidth(op.y); vec3 e = vec3(.004, .010, .016);
		if (op.x > .16) { vec2 g = vec2(abs(op.x - scr.x) - .078, op.y - scr.y); float r = length(g), a = atan(g.x * sign(op.x - scr.x), g.y); e += vec3(.5, .55, .6) * smoothstep(w, .0, abs(r - .036) - .0008) + vec3(.6, .65, .7) * smoothstep(.5, .7, abs(fract(a * 3.2) - .5) * 2.0) * step(.028, r) * step(r, .033) + vec3(1.0, .12, .05) * needle(g * vec2(-1.0, 1.0) * vec2(sign(op.x - scr.x), 1.0), op.x > scr.x ? dial.x : dial.y, w) * step(r, .030); }
		else { vec2 g = op.xy * 1.0; float a = abs(fract(g.x * 16.0 + g.y * 5.0) - .5), b2 = abs(fract(g.y * 19.0 - g.x * 3.0) - .5); e = mix(vec3(.012, .021, .027), vec3(.09, .11, .12), max(smoothstep(.07, .03, a), smoothstep(.09, .04, b2))); e = mix(e, vec3(.03, .2, .55), smoothstep(.05, .02, abs(g.x * 8.0 + .25 + .5 * smoothstep(-.02, .02, g.y - scr.y - .02)))); }
		glow = e * on1 * mix(1.3, .6, night_k);
	}
	else if (k == 16) { glow = vec3(1.0, .95, .86) * lit * (.18 + 2.6 * night_k); }
	else if (k == 17) {
		if (kind > 5.5 && kind < 6.5 && y > dim.z + .02) { c = vec3(.8, .55, .12); float t = word(vec2(op.x * sign(on.z) / .46 + .5, .5 - (y - dim.z - .078) / .10), vec4(640.0, 128.0, 384.0, 128.0)) * step(.6, abs(on.z)); c = mix(c, vec3(.02), t); glow = vec3(1.0, .62, .16) * (1.0 - t) * step(.5, st.x) * step(st.x, 2.5) * (.12 + 1.3 * night_k); }
		else { glow = vec3(.93, .97, 1.0) * lit * (1.3 + 1.6 * night_k); if (kind < 7.5 && z > 0.0) { glow = mix(glow, vec3(1.0, .30, .015) * turn * 3.0, sig_); c = mix(c, vec3(.5, .2, .03), sig_); } } // 깜빡일 때는 낮등이 노란색으로 바뀐다
	}
	else if (k == 18) { glow = vec3(1.0, .035, .02) * (lit * (.35 + 1.1 * night_k) + brk * 2.6); if (amber < .5) glow = mix(glow, vec3(1.0, .035, .02) * turn * 3.0, sig_); }
	else if (k == 19) { glow = vec3(1.0, .03, .015) * (.02 + lit * (.05 + .55 * night_k) + brk * 1.2); glow += vec3(1.0, .20, .015) * turn * .8 * smoothstep(.35, .6, abs(op.x)); }
	if (burnt) { float a = vn(op * 5.0); c = mix(vec3(.012), vec3(.075, .045, .03), a * step(k == 0 ? 0.0 : 1.0, .5)); glow = vec3(0.0); rf = 0.0; rg = .95; met = 0.0; flake = 0.0; }
	glow *= mix(3.6, 1.0, night_k); float br = 0.0;
	if (dm > .02 && k == 0 && FRONT_FACING) { // 긁히고 벗겨진 도장
		float a = vn(op * 7.0), b = vn(op * 23.0), s = vn(vec3(op.x * 9.0, y * 60.0, z * 5.0)); br = smoothstep(.7, .8, a * .35 + b * .25 + s * .28 + dm * .22) * smoothstep(.05, .4, dm); c = mix(c * (1.0 - .25 * dm), vec3(.16, .155, .15), br * .8); rf *= 1.0 - .7 * smoothstep(.05, .7, dm); flake *= 1.0 - dm;
	}
	float dirt = 0.0, mudk = 0.0, foam = 0.0; // 흙과 먼지, 세차 거품
	if (soil.x + soil.y + soil.w > .012 && FRONT_FACING && kind < 9.5 && (k < 3 || k == 20 || k == 3 || k == 5 || k == 6 || k == 8 || k == 9 || k == 11 || k > 14 && k < 20) && !(k == 1 && kind < 7.5 && abs(op.x) < dim.x - .14 && abs(z) < 1.7 && y > .45 && y < dim.z - .04)) {
		float n1, n2, n3, low, sp = 0.0, tail = 0.0;
		if (kind > 7.5 && kind < 8.5) { vec3 q_ = op * 9.0 + st.y; n1 = vn(q_); n2 = vn(q_ * 3.1); n3 = vn(q_ * 8.0); low = .75 + .25 * smoothstep(.1, .33, length(op.yz)); }
		else {
			n1 = vn(op * 2.7 + st.y * 31.0); n2 = vn(op * 8.3 + 7.0); n3 = vn(op * 37.0 + 3.0); low = 1.0 - smoothstep(.05, kind > 8.5 ? .9 : dim.w + .06, y); tail = smoothstep(.3, .9, -on.z);
			vec2 e = vec2(z - axle.x, z - axle.y) + .46 + (y - .3) * .25; e = exp(-e * e * 9.0); sp = max(e.x, e.y) * (1.0 - smoothstep(.35, 1.15, y + n2 * .25)) * smoothstep(.35, .75, abs(on.x)); // 바퀴 뒤로 튄 흙
		}
		float up = smoothstep(.55, .95, on.y), nz = n1 * .42 + n2 * .36 + n3 * .22;
		mudk = smoothstep(.02, .17, soil.x * (low * .74 + sp * .62 + tail * .30 + .10) - nz * .80 + .04) * (.86 + .14 * n3); mudk = max(mudk, step(.90 - .30 * soil.x * (low + sp + tail * .6), vn(op * 74.0 + 11.0)) * smoothstep(.1, .5, soil.x) * clamp(.006 / max(fwidth(op.x) + fwidth(y) + fwidth(z), .0001), 0.0, 1.0) * .85);
		float run = kind < 7.5 ? vn(vec3(op.x * 13.0, y * 1.1, z * 13.0)) : .5; dirt = soil.y * clamp(.34 + .40 * low + .34 * tail + .30 * up + .25 * sp, 0.0, 1.0) * (.62 + .5 * n1) * (.72 + .5 * run * (1.0 - up)) * .92; dirt = min(dirt, .84) * (k == 1 || k == 9 ? .8 : 1.0);
		float bb = vn(op * 21.0) * .5 + vn(op * 55.0) * .3 + n1 * .5; foam = soil.w > .01 ? smoothstep(.0, .34, soil.w * (1.08 + .25 * run) - bb) * .96 : 0.0;
		if (k == 8) { mudk *= .75; dirt *= .55; }
		vec3 mc = soil_col(soil.z) * (.8 + .5 * n2), dc = mix(vec3(.245, .222, .190), soil_col(soil.z) * 1.6 + .02, soil.z > .6 ? .5 : .15); c = mix(mix(c, dc, dirt), mc, mudk); c = mix(c, vec3(.74, .78, .82) * (.58 + .42 * vn(op * 70.0)) * (.80 + .35 * n2), foam); glow *= (1.0 - .75 * mudk) * (1.0 - .4 * dirt);
		dirt = max(max(dirt, mudk), foam); flake *= 1.0 - dirt; met *= 1.0 - dirt;
	}
	float nv = clamp(dot(n, v), 0.0, 1.0), f = (rf + (1.0 - rf) * pow(1.0 - nv, 5.0) * .9 * smoothstep(.0, .02, rf)) * (1.0 - dirt) * mix(.35, 1.0, smoothstep(.2, .7, ao)); vec3 r = reflect(-v, n);
	if (k == 0) c = pow(c, vec3(1.12)); // 도장은 색이 깊다
	vec3 env = env_at(r, wp, open, k == 0 ? .9 + 1.3 * night_k : k == 2 || k == 4 ? 1.0 : 2.8), soft = flake > 0.0 || met > 0.0 ? env_at(normalize(r + n * .6), wp, open, 3.6) : vec3(0.0);
	if (k == 0 && mods.x < 1.5) env = env * env * 1.25 / (env + .30) + env * .25; // 비친 모습의 밝고 어두운 차이를 살린다
	ALBEDO = c * (1.0 - f) * (1.0 - met * .75) * (1.0 - flake * .5); EMISSION = glow + (env * f + c * soft * flake * 1.1 + c * mix(env, soft, k == 20 ? .6 : .15) * met * .85) * mix(.4, 1.0, ao);
	ROUGHNESS = mix(mix(rg, .7, br), foam > .3 ? .35 : mix(.88, .55, wet_k), dirt); SPECULAR = k == 0 ? (mods.x > 1.5 && mods.x < 2.5 ? .16 : .30) : k == 2 || k == 20 ? .5 : .22; METALLIC = met * .5; AO = ao * mix(.40, 1.0, open) * (k == 0 ? .75 : 1.0); AO_LIGHT_AFFECT = .35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (snow_k > .01 && k == 0 && n.y > .5 && kind < 7.5) { float a_ = vn(op * 3.1) * .6 + vn(op * 11.0) * .4, s_ = (1.0 - film.x) * smoothstep(.0, .22, snow_k * (.55 + .75 * fract(st.y * 7.3 + st.x * 3.1)) - a_ * .62 - (1.0 - n.y) * 1.3) * open; ALBEDO = mix(ALBEDO, snow_col(wp), s_); EMISSION *= 1.0 - s_; ROUGHNESS = mix(ROUGHNESS, .85, s_); METALLIC *= 1.0 - s_; }
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
