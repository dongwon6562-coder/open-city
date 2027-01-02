shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// 자동차 유리와 등 덮개. 뒤가 비치고, 비스듬할수록 거리가 비치고, 세게 부딪히면 금이 가다가 깨져 떨어진다
#include "crush.gdshaderinc"
#include "shade.gdshaderinc"
#include "carlife.gdshaderinc"
uniform vec4 wind = vec4(0.0); uniform vec4 bow = vec4(0.0); uniform float bow2 = 0.0; uniform vec4 wipe1 = vec4(0.0); uniform vec4 wipe2 = vec4(0.0); uniform vec2 rest = vec2(0.0); // 앞유리와 와이퍼(car.gdshader와 같은 값)
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
varying flat vec4 wipe; varying flat vec4 more; varying flat vec2 grim; varying vec3 on;
float fanned(vec2 p, vec4 w, float a0, out float since) { // 와이퍼가 지나는 자리인가. since는 지나간 뒤 흐른 만큼
	vec2 d = p - w.xy; float r = length(d), x = (atan(d.y, d.x) - a0) / max(w.z, .01); since = 1e3; if (x < -.02 || x > 1.0) return 0.0;
	float a = acos(clamp(1.0 - 2.0 * x, -1.0, 1.0)); since = min(mod(wipe.x - a, max(wipe.y, 6.3)), mod(wipe.x - (6.2832 - a), max(wipe.y, 6.3))); return smoothstep(.10, .12, r) * smoothstep(w.w + .006, w.w - .006, r) * smoothstep(-.02, .02, x) * smoothstep(1.0, .985, x);
}
vec3 beads(vec2 p, float s, float dens, float t) { // 맺힌 물방울: 기운 쪽(xy)과 덮은 정도
	vec2 q = p * s, i = floor(q); float a = h3(vec3(i, 1.7)), b = h3(vec3(i, 5.1)), k = t * .22 + a * 9.0, life_ = fract(k); vec2 o = vec2(h3(vec3(i, floor(k) + 2.0)), h3(vec3(i, floor(k) + 8.0))) * .5 + .25; if (b > dens) return vec3(0.0);
	float r = (.10 + .24 * a) * min(1.0, life_ * 5.0) * (1.0 - smoothstep(.85, 1.0, life_)) + .001; vec2 d = (q - i - o) / r; float l = dot(d, d); return l > 1.0 ? vec3(0.0) : vec3(d, smoothstep(1.0, .75, l));
}
uniform vec4 swing = vec4(0.0); uniform float door_car = -1.0;
varying vec3 wp; varying vec3 op; varying float dm; varying flat float mid; varying flat float burnt; varying vec4 hit; varying flat float dark;
void vertex() { vec3 q = VERTEX, m = NORMAL; op = q; on = m; wipe = vec4(0.0); more = vec4(0.0); grim = vec2(0.0); if (COLOR.a * 4.0 < 3.999 && UV.x > 5.5 && UV.x < 6.5) { float id_ = fract(COLOR.a * 4.0); wipe = life(id_, 2); more = life(id_, 3); grim = vec2(life(id_, 1).w, life(id_, 0).w); } mid = floor(UV.x + .5); vec4 md = floor(INSTANCE_CUSTOM + .0001); hit = max(INSTANCE_CUSTOM - md, 0.0); dark = md.z; float a = min(COLOR.a, .999) * 4.0; burnt = a >= 3.0 ? 1.0 : 0.0; crush(q, m, hit); if (UV2.x > .5 && door_car > 0.0 && abs(fract(a) - door_car) < .004) { float s_ = UV2.x < 1.5 ? 1.0 : -1.0, a_ = -s_ * (UV2.x < 1.5 ? swing.x : swing.y); vec3 h_ = vec3(s_ * swing.w, 0.0, swing.z), d_ = q - h_; float c_ = cos(a_), n_ = sin(a_); q = h_ + vec3(d_.x * c_ + d_.z * n_, d_.y, d_.z * c_ - d_.x * n_); m = vec3(m.x * c_ + m.z * n_, m.y, m.z * c_ - m.x * n_); } VERTEX = q; NORMAL = m; wp = (MODEL_MATRIX * vec4(q, 1.0)).xyz;
	// 앞유리는 앞에서, 옆 창은 그쪽 옆에서 받은 충격에 깨진다
	float side = step(.55, abs(NORMAL.x)); dm = mid > 6.5 ? hurt_at(op, hit) : max(max(hit.x * smoothstep(-.2, .7, op.z) * (1.0 - side * .6), hit.y * smoothstep(.2, -.7, op.z) * (1.0 - side * .6)), max(hit.z * smoothstep(.2, .6, op.x), hit.w * smoothstep(.2, .6, -op.x)) * mix(.5, 1.0, side)); }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp); if (dot(n, v) < 0.0) n = -n;
	float open = sky_vis(wp, vec3(0.0)), nv = clamp(dot(n, v), 0.0, 1.0), F = .045 + .955 * pow(1.0 - nv, 5.0); vec3 env = env_at(reflect(-v, n), wp, open, 1.2);
	float T = mid < 6.5 ? .34 : mid < 16.5 ? .04 : .42; vec3 tint = mid < 6.5 ? vec3(.004, .007, .006) : mid < 16.5 ? vec3(.3) : vec3(.20, .004, .003);
	if (mid < 6.5) T = mix(T, 1.0, dark * .30); // 창을 어둡게
	float crack = 0.0;
	if (dm > .16) {
		vec3 p = op * vec3(1.0, 1.4, 1.0); float a = vn(p * 7.0 + 3.0), b = vn(p * 19.0 + 11.0), k = min(abs(vn(p * 5.0) - .5), min(abs(vn(p * 11.0 + 40.0) - .5), abs(b - .5) * 1.5)); float w = .006 + fwidth(op.x + op.y + op.z) * 1.6;
		crack = smoothstep(.16, .4, dm) * max(smoothstep(w, w * .3, k), .22 * dm); if (a * .7 + b * .3 < (dm - .46) * 1.9) discard; // 떨어져 나간 조각
	}
	if (burnt > .5) discard;
	T = mix(T, .85, crack); tint = mix(tint, vec3(.42, .46, .47) * (.25 + .75 * open) * (1.0 - night_k * .85), crack); F *= 1.0 - crack * .6;
	float cov = 0.0, bead = 0.0; vec3 gum = vec3(0.0), wet_ = vec3(0.0); // 덮은 것(먼지, 눈, 거품)은 빛을 받고, 물방울은 둘레를 비춘다
	if (mid < 6.5 && wipe.z + grim.x + grim.y + more.y > .01) {
		bool front = op.z > .05 && on.z > .08 && abs(on.x) < .72; vec2 p = front && wind.w < 0.0 ? vec2(op.x, dot(op.yz - wind.xy, wind.zw)) : abs(on.x) > .55 ? vec2(op.z, op.y) : vec2(op.x, op.y * 1.2 + op.z * .3); float fan = 0.0, since = 1e3;
		if (front && wipe1.w > .1) { float s1, s2, f1 = fanned(p, wipe1, rest.x, s1), f2 = fanned(p, wipe2, rest.y, s2); fan = max(f1, f2); since = min(mix(1e3, s1, step(.3, f1)), mix(1e3, s2, step(.3, f2))); }
		float n1 = vn(op * 5.0 + 3.0), n2 = vn(op * 17.0), sky = .25 + .75 * open, dim_ = mix(1.0, .10, night_k); vec3 lit = env_at(vec3(n.x * .3, .9, n.z * .3), wp, open, 4.0) * .8 + .004;
		// 때: 와이퍼가 닦은 부채꼴은 맑고, 그 가장자리에 밀린 흙이 줄로 남는다
		float film_ = grim.x * (.66 + .34 * n1 + .22 * n2) * (1.0 - .93 * fan * wipe.w), ridge = front ? fan * (1.0 - fan) * 4.0 * grim.x * wipe.w * .5 : 0.0; cov = clamp(film_ + ridge, 0.0, .93);
		if (!front && op.z < 0.0 && on.z < -.1 && abs(on.x) < .6 && more.z > .5 && grim.x > .4) { // 먼지 낀 뒷유리에 손가락으로 쓴 글씨 WASH ME
			vec2 g = vec2((-op.x / .62 + .5) * 7.0, .5 - (op.y - wind.x - .15) / .15); float i = floor(g.x), d = i < .5 ? 28.0 : i < 1.5 ? 10.0 : i < 2.5 ? 24.0 : i < 3.5 ? 16.0 : i < 4.5 ? -1.0 : i < 5.5 ? 20.0 : 14.0; vec2 u = vec2(fract(g.x), g.y + .07 * sin(i * 2.3)); vec2 in_ = step(vec2(0.0), vec2(g.x, u.y)) * step(vec2(g.x, u.y), vec2(6.999, 1.0));
			if (d > -.5) cov *= 1.0 - .95 * in_.x * in_.y * textureGrad(marks, (vec2(mod(d, 16.0), floor(d / 16.0)) + u) * 64.0 / vec2(1024.0, 384.0), vec2(dFdx(g.x), dFdx(g.y)) * 64.0 / vec2(1024.0, 384.0), vec2(dFdy(g.x), dFdy(g.y)) * 64.0 / vec2(1024.0, 384.0)).r;
		}
		gum = mix(vec3(.205, .192, .170), vec3(.15, .11, .075), n2 * .3);
		if (more.y > .01) { float s_ = smoothstep(.0, .25, more.y * 1.5 - n1 * .5 - n2 * .3 - .1) * (1.0 - fan * wipe.w); gum = mix(gum, vec3(.62, .66, .72), s_); cov = max(cov, s_ * .96); } // 쌓인 눈
		if (grim.y > .01) { float s_ = smoothstep(.0, .3, grim.y * 1.5 - vn(op * 21.0) * .5 - vn(op * 55.0) * .3 - n1 * .4); gum = mix(gum, vec3(.80, .83, .86), s_); cov = max(cov, s_ * .85); } // 거품
		if (wipe.z > .01) { // 빗방울: 와이퍼가 지나가면 사라졌다가 다시 맺힌다
			float d = wipe.z * mix(1.0, 1.0 - exp(-max(since - .12, 0.0) * .34), fan * step(.001, wipe.y)), px = (fwidth(p.x) + fwidth(p.y)) * 46.0, fine = smoothstep(1.1, .4, px); vec3 b = vec3(0.0);
			if (fine > .0) { b = beads(p, 46.0, d * .75, TIME); vec3 b2 = beads(p + 3.7, 98.0, d * .8, TIME * .8 + 2.0); if (b.z < .1) b = b2; }
			vec3 dn = normalize(n + (INV_VIEW_MATRIX * vec4(b.x, b.y, 0.0, 0.0)).xyz * .9), low = env_at(-dn * vec3(1.0, -1.0, 1.0) * sign(dot(n, v) + .001), wp, open, 1.5); float rim = dot(b.xy, b.xy);
			vec3 w = mix(lit * 1.1, low * .5, smoothstep(.2, .9, rim)) + env * .25; bead = b.z * fine * .62; wet_ = w; float haze = d * .22 * (1.0 - fine); if (haze > bead) { bead = haze; wet_ = lit * .8; }
			float line = front ? fan * smoothstep(.22, .0, since) * .18 : 0.0; if (line * wipe.z > bead) { bead = line * wipe.z; wet_ = lit * .9; } // 막 닦인 물이 번진 결
		}
	}
	vec3 e_ = tint * T * (1.0 - cov), a_ = gum * cov; float op_ = 1.0 - (1.0 - T) * (1.0 - cov); if (cov > .01) { vec3 s_ = env_at(vec3(0.0, 1.0, .01), wp, open, 4.0); e_ += a_ * mix(s_, vec3(dot(s_, vec3(.33))), .8) * (FRONT_FACING ? 2.8 : 1.1); } // 안에서 보면 빛이 비쳐 든다
	e_ = mix(e_, wet_, bead); a_ *= 1.0 - bead; op_ = 1.0 - (1.0 - op_) * (1.0 - bead); F *= (1.0 - cov * .85) * (1.0 - bead * .5);
	float A = 1.0 - (1.0 - op_) * (1.0 - F); ALBEDO = a_ * (1.0 - F) / A; EMISSION = (env * F + e_ * (1.0 - F)) / A; ALPHA = A; ROUGHNESS = mix(.06, .9, cov); SPECULAR = .5 - .35 * cov; AO = mix(open, mix(.5, 1.0, open), cov);
}
