shader_type spatial;
render_mode cull_disabled;
// 자동차. 도장에는 하늘과 거리가 비치고, body = 1이면 유리, 문틈, 등, 그릴을 차체 위의 자리로 가려 그린다
uniform float base = .05;  // 정면에서도 비치는 양
uniform float rough = .22;
uniform float body = 0.0;
uniform vec4 cz = vec4(-1.8, -.9, .1, 1.1);   // 뒷유리 아래, 위, 앞유리 위, 아래의 z
uniform vec4 dim = vec4(.97, 2.5, 1.45, .93); // 반폭, 반길이, 높이, 창 아래 선
uniform vec4 frm = vec4(.83, .95, .2, -.1);    // 보닛, 트렁크, 바닥 높이, 가운데 기둥 z
uniform float kind = 0.0; // 0 세단 1 스포츠 2 해치 3 밴 4 SUV 5 픽업 6 택시 7 순찰차
uniform float box = 0.0;
#include "crush.gdshaderinc"
#include "shade.gdshaderinc"
varying vec3 wp; varying vec3 op; varying vec3 on; varying vec3 od; varying float dm;
void vertex() { vec3 q = VERTEX, m = NORMAL; op = q; on = m; dm = hurt_at(q, INSTANCE_CUSTOM); crush(q, m, INSTANCE_CUSTOM); VERTEX = q; NORMAL = m; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; od = transpose(mat3(MODEL_MATRIX)) * (wp - CAMERA_POSITION_WORLD); }
float smax(float a, float b, float k) { float h = clamp(.5 + .5 * (a - b) / k, 0.0, 1.0); return mix(b, a, h) + k * h * (1.0 - h); }
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r; }
float cov(float d, float w) { return smoothstep(w, -w, d); } // 거리로 칠하는 양
// 창 너머 차 안: 좌석, 운전자, 반대편 창
vec3 cabin(vec3 o, vec3 d, float open, float who, vec3 world_dir) {
	float w = dim.x * .84, y1 = dim.z - .05, belt = dim.w; vec3 s = vec3(abs(d.x) < .001 ? .001 : d.x, abs(d.y) < .001 ? .001 : d.y, abs(d.z) < .001 ? .001 : d.z);
	float z0 = cz.x + .1, z1 = cz.w - .05; float tx = ((s.x > 0.0 ? w : -w) - o.x) / s.x, ty = ((s.y > 0.0 ? y1 : belt - .5) - o.y) / s.y, tz = ((s.z > 0.0 ? z1 : z0) - o.z) / s.z;
	tx = max(tx, .02); ty = max(ty, .02); tz = max(tz, .02); float t = min(tx, min(ty, tz)); vec3 h = o + s * t; float amb = (.25 + .75 * open) * (1.0 - night_k * .85); vec3 c = vec3(.030, .030, .032) * amb;
	if (t < ty && h.y > belt + .03 && h.y < y1 - .05 && !(t == tx && abs(h.z - frm.w) < .06)) c = env_at(world_dir, wp, open, 2.5) * .42; // 반대편 창으로 트인 곳
	float f1 = min(cz.z - .55, frm.w + .1), f2 = max(cz.x + .75, f1 - 1.0); float bt = 1e3;
	for (int i = 0; i < 2; i++) {
		if (i == 1 && (kind == 1.0 || kind == 3.0 || kind == 5.0)) break;
		float z = i == 0 ? f1 : f2; float k = (z - o.z) / s.z; if (k < .02 || k > t || k > bt) continue; vec3 p = o + s * k; float ax = abs(p.x) - dim.x * .39;
		float seat = i == 0 ? min(rbox(vec2(ax, p.y - belt + .22), vec2(.25, .34), .1), rbox(vec2(ax, p.y - belt - .19), vec2(.13, .09), .05)) : min(rbox(vec2(p.x, p.y - belt + .25), vec2(w - .06, .32), .08), rbox(vec2(ax, p.y - belt - .12), vec2(.13, .07), .05));
		if (seat < 0.0) { c = mix(vec3(.075, .068, .062), vec3(.03), smoothstep(-.02, -.05, seat) * .4) * amb; bt = k; }
	}
	if (who > .5) { float k = (f1 + .2 - o.z) / s.z; vec3 p = o + s * k; vec2 q = vec2(p.x - dim.x * .39, p.y - belt); // 운전자
		if (k > .02 && k < min(t, bt)) { float hd = length((q - vec2(0.0, .17)) / vec2(.085, .115)) - 1.0; float bd = rbox(q + vec2(0.0, .22), vec2(.22, .24), .12);
			if (hd < 0.0) { c = mix(vec3(.05, .035, .025), vec3(.38, .24, .17), step(q.y, .2) * step(0.0, s.z * -1.0) + .0) * amb; } else if (bd < 0.0) c = mix(vec3(.10, .12, .17), vec3(.20, .16, .13), fract(who * 7.3)) * amb; } }
	return c;
}
void fragment() {
	vec3 paint = pow(COLOR.rgb, vec3(2.2)), c = paint, glow = vec3(0.0); vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp);
	float on_ = COLOR.a < .99 ? 1.0 : 0.0; // 사람이 탄 차만 불을 켠다
	float gl = 0.0, tr = 0.0, rg = rough, bs = base, met = 0.0; float ax = abs(op.x), y = op.y, z = op.z, px = max(fwidth(op.x) + fwidth(op.y) + fwidth(op.z), .0008) * .6; vec3 no = normalize(on); float open = sky_vis(wp, vec3(0.0));
	if (!FRONT_FACING) { c = vec3(.012); bs = 0.0; }
	else if (body > .5) {
		float W = dim.x, L = dim.y, H = dim.z, belt = dim.w, cab = clamp((y - belt) / (H - belt), 0.0, 1.0);
		if (kind == 7.0) c = mix(vec3(.012, .013, .016), vec3(.80), max(step(belt, y), step(abs(z + .05), 1.02) * step(frm.z + .1, y)) * step(abs(no.y), .97)); // 순찰차 옆문과 지붕
		// 창: 네 방향의 선으로 둘러싼 자리, 모서리는 둥글게
		float za = mix(cz.w, cz.z, cab) - .15, zc = mix(cz.x, cz.y, cab) + .16; float sd = smax(smax(z - za, zc - z, .10), smax(belt + .045 - y, y - (H - .105), .05), .09);
		if (kind == 5.0) sd = max(sd, cz.y + .1 - z); if (kind == 3.0) sd = max(sd, frm.w - .02 - z);
		float side = step(.45, abs(no.x)) * step(ax, W) ; float pil = kind == 5.0 ? 1.0 : abs(z - frm.w) - .032; float win = max(sd, -pil);
		float rx = mix(W * .87, W * mix(.70, .80, box), cab) - .085; float fd = smax(smax(ax - rx, z - (cz.w + .02), .08), smax(cz.z + .045 - z, belt + .03 - y, .05), .05); float front = step(.12, no.z) * step(abs(no.x), .7);
		float bd = smax(smax(ax - rx, z - (cz.y - .05), .08), smax(cz.x + .035 - z, belt + .05 - y, .05), .05); if (box > .4 || kind == 2.0) bd = smax(ax - rx, smax(belt + .06 - y, y - (H - .14), .05), .07); float back = step(.12, -no.z) * step(abs(no.x), .7) * step(z, cz.y + .02); if (kind == 5.0) back = step(.5, -no.z) * step(-.6, z);
		float ws = mix(1.0, min(win, 1.0), side), wf = mix(1.0, fd, front), wb = mix(1.0, bd, back); float g = min(ws, min(wf, wb));
		float rim = cov(min(mix(1.0, sd, side), min(wf, wb)) - .022, px); // 창틀 고무
		c = mix(c, vec3(.012), rim); tr = max(tr, rim); gl = cov(g, px);
		// 문틈, 보닛, 트렁크 선
		float ls = 1.0; float lowd = frm.z + .12;
		float dside = step(.55, abs(no.x)) * step(y, belt + .02) * step(lowd, y); float zf = cz.w - .16 - (belt - y) * .12; float zr = (kind == 0.0 || kind == 6.0 || kind == 7.0 || kind == 2.0 || kind == 4.0) ? cz.x + .42 + max(0.0, .75 - y) * .5 : frm.w;
		if (kind == 5.0) { ls = min(abs(z - zf), abs(z - (cz.y + .08))); } else if (kind == 3.0) { ls = min(min(abs(z - zf), abs(z - frm.w + .06)), abs(z + .95)); } else ls = min(min(abs(z - zf), abs(z - frm.w)), abs(z - zr));
		ls = min(ls, z < zf && z > zr ? abs(y - lowd - .004) : 1.0); ls = mix(1.0, ls, dside);
		float hl = step(.5, no.y) * step(cz.w + .08, z) * step(z, L - .12); ls = min(ls, mix(1.0, min(abs(ax - W * .80), abs(z - cz.w - .10)), hl));
		if (box < .4 && kind != 2.0) { float tl = step(z, cz.x - .06) * step(.55, no.y); ls = min(ls, mix(1.0, min(abs(ax - W * .78), abs(z - cz.x + .09)), tl)); }
		if (no.z < -.6) ls = min(ls, kind == 5.0 || box > .4 || kind == 2.0 ? (y > .52 ? abs(ax - W * .82) : 1.0) : abs(y - .55)); if (no.z < -.6 && (box > .4 || kind == 2.0)) ls = min(ls, abs(y - .52));
		float gap = cov(ls - .0055, max(px, .002)) * min(1.0, .016 / px); c = mix(c, vec3(.008), gap * .9 * (1.0 - gl)); bs *= 1.0 - gap;
		// 손잡이
		if (abs(no.x) > .6) { float hz = min(abs(z - (frm.w + .20)), (kind == 1.0 || kind == 3.0 || kind == 5.0) ? 9.0 : abs(z - (zr + .20))); float hd = rbox(vec2(hz, y - belt + .13), vec2(.085, .014), .012); float cup = cov(hd - .012, px); c = mix(c, c * .35, cup); c = mix(c, mix(paint * .9, vec3(.45), box * .0 + step(5.5, kind) * step(kind, 6.5)), cov(hd, px)); }
		// 아래 몰딩과 범퍼
		float skirt = cov(y - frm.z - (kind == 4.0 ? .16 : kind == 5.0 ? .10 : .055), px); float lip = 0.0;
		if (kind == 4.0) { float a = length(vec2(abs(z) - L * .62, y - .33 * 1.14)); lip = cov(a - .385 * 1.14 - .055, px) * step(y, .92); }
		float trim = max(skirt, lip); c = mix(c, vec3(.022), trim); tr = max(tr, trim);
		// 앞 얼굴
		if (z > L - .62) {
			float hood = frm.x, hy = hood - (box > .4 ? .30 : .235), fz = step(.35, no.z); float hw = box > .4 ? .17 : kind == 1.0 ? .21 : .20;
			vec2 hq = vec2(ax - W * (box > .4 ? .74 : .70), y - hy - (box > .4 ? 0.0 : (ax - W * .6) * .16)); float hh = kind == 1.0 ? .036 : box > .4 ? .10 : kind == 2.0 ? .068 : .052; float lamp = rbox(hq, vec2(W * hw + (box > .4 ? 0.0 : .05), hh), box > .4 ? .03 : hh * .75);
			float gw = W * (box > .4 ? .50 : kind == 1.0 ? .42 : .40), gy = box > .4 ? hy - .0 : hood - .40, gh = box > .4 ? .12 : kind == 1.0 ? .03 : .075; float grill = rbox(vec2(ax, y - gy), vec2(gw, gh), .03); float low = rbox(vec2(ax, y - frm.z - .15), vec2(W * .62, .065), .04);
			float hole = max(cov(grill, px), cov(low, px)) * fz; float slat = smoothstep(.30, .45, abs(fract((box > .4 ? y * 14.0 : y * 26.0)) - .5)); float mesh_ = smoothstep(.25, .45, max(abs(fract(op.x * 22.0) - .5), abs(fract(y * 22.0) - .5)));
			c = mix(c, vec3(.006) + vec3(.05) * (grill < 0.0 ? slat : mesh_) * smoothstep(.02, .006, px), hole); tr = max(tr, hole); float chrome = cov(abs(grill) - .011, px) * fz * step(.5, box + step(kind, .5) + step(5.5, kind) * step(kind, 6.5)); c = mix(c, vec3(.55), chrome); met = max(met, chrome);
			float hc = cov(lamp, px); vec2 b1 = hq - vec2(-W * hw * .42, 0.0), b2 = hq - vec2(W * hw * .30, 0.0); float r1 = length(b1), r2 = length(b2), R = min(hh * .74, .05); float bulb = max(smoothstep(R, R * .55, r1), smoothstep(R, R * .55, r2)); float ring = max(smoothstep(.01, .0, abs(r1 - R)), smoothstep(.01, .0, abs(r2 - R)));
			float drl = cov(abs(lamp + .010) - .004, max(px, .002)) * step(hq.y, .0); vec3 lc = mix(vec3(.02, .022, .025), vec3(.35), ring) + vec3(.10) * bulb; c = mix(c, lc, hc); tr *= 1.0 - hc; gl *= 1.0 - hc; bs = mix(bs, .10, hc);
			glow += hc * (dm > .45 ? .03 : 1.0) * (vec3(1.0, .95, .84) * bulb * (.06 + on_ * (.3 + 3.2 * night_k)) + vec3(.95, .97, 1.0) * drl * on_ * (.9 + 1.2 * night_k)); glow += (1.0 - hc) * cov(rbox(vec2(ax - W * .80, y - frm.z - .20), vec2(.045, .012), .01), px) * vec3(.9, .35, .04) * mix(.12, .5, on_);
		}
		// 뒤 얼굴
		if (z < -L + .6 && gl < .5) {
			float ty = frm.y - (box > .4 || kind == 2.0 ? .16 : .19); vec2 q = vec2(ax - W * (kind == 1.0 ? .60 : .72), y - ty); vec2 hb = box > .4 || kind == 2.0 ? vec2(.10, .17) : vec2(W * .24, kind == 1.0 ? .030 : .052); if (box > .4 || kind == 2.0) q.x = ax - W * .86;
			float lamp = rbox(q, hb, .028); if (kind < 2.0 || kind == 6.0) lamp = min(lamp, max(abs(y - ty) - .012, ax - W * .5)); float hc = cov(lamp, px); float cell = smoothstep(.015, .0, abs(lamp + .016)); c = mix(c, vec3(.10, .004, .004), hc); bs = mix(bs, .09, hc); tr *= 1.0 - hc; gap = 0.0;
			glow += hc * (dm > .45 ? .05 : 1.0) * vec3(1.0, .03, .015) * mix(.03, 1.0 - .75 * night_k, open) * (.16 + .55 * cell * (.3 + .7 * on_)) + hc * vec3(1.0, .03, .015) * on_ * night_k * (.35 + 1.5 * cell); float w2 = cov(rbox(q + vec2(hb.x * .55, 0.0), hb * vec2(.22, .5), .01), px); c = mix(c, vec3(.4), w2 * hc);
			float low = cov(y - frm.z - .17, px) * step(.3, -no.z); c = mix(c, vec3(.02), low); tr = max(tr, low);
		}
	}
	if (tr > 0.0) { bs = mix(bs, .03, tr); rg = mix(rg, .5, tr); }
	float br = 0.0;
	if (dm > .02) {
		float a = vn(op * 7.0), b = vn(op * 23.0);
		if (gl > .5) { float k = min(abs(vn(op * 5.0) - .5), abs(vn(op * 9.0 + 40.0) - .5)); br = smoothstep(.3, .5, dm) * max(smoothstep(.05, .0, k), .25 * dm); } // 거미줄처럼 금이 간 유리
		else { float st = vn(vec3(op.x * 9.0, y * 60.0, z * 5.0)); br = smoothstep(.7, .8, a * .35 + b * .25 + st * .28 + dm * .22) * smoothstep(.05, .4, dm); c = mix(c * (1.0 - .25 * dm), vec3(.16, .155, .15), br * .8); bs *= 1.0 - .7 * smoothstep(.05, .7, dm); } // 긁히고 벗겨진 도장
	}
	float f = bs + (1.0 - bs) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0) * .85 * step(.001, bs) * (1.0 - tr * .7); vec3 env = env_at(reflect(-v, n), wp, open, mix(gl > .5 ? 1.6 : 2.3, 3.5, tr)); env = mix(env, vec3(dot(env, vec3(.3, .6, .1))), .25 * (1.0 - gl));
	if (gl > .01) { float who = COLOR.a < .99 ? COLOR.a + .5 : 0.0; vec3 in_ = cabin(op, normalize(od), open, who, -v) * vec3(.80, .92, .90); in_ = mix(in_, vec3(.6, .65, .67) * (.3 + .7 * open) * (1.0 - night_k * .8), br); float fg = min(.05 + pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0) * .9, .85) * (1.0 - br * .7); glow = mix(glow, in_ * (1.0 - fg) + env * fg, gl); c *= 1.0 - gl; f *= 1.0 - gl; rg = mix(rg, .05, gl); }
	ALBEDO = c * (1.0 - f); EMISSION = glow + env * mix(vec3(1.0), vec3(.8), met) * mix(f, .75, met);
	ROUGHNESS = mix(rg, .7, br * (1.0 - gl)); SPECULAR = .5; AO = mix(.25, 1.0, open) * mix(.55, 1.0, smoothstep(.1, .75, y)); AO_LIGHT_AFFECT = .1;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
