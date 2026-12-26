shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// 자동차 유리와 등 덮개. 뒤가 비치고, 비스듬할수록 거리가 비치고, 세게 부딪히면 금이 가다가 깨져 떨어진다
#include "crush.gdshaderinc"
#include "shade.gdshaderinc"
uniform vec4 swing = vec4(0.0); uniform float door_car = -1.0;
varying vec3 wp; varying vec3 op; varying float dm; varying flat float mid; varying flat float burnt; varying vec4 hit; varying flat float dark;
void vertex() { vec3 q = VERTEX, m = NORMAL; op = q; mid = floor(UV.x + .5); vec4 md = floor(INSTANCE_CUSTOM + .0001); hit = max(INSTANCE_CUSTOM - md, 0.0); dark = md.z; float a = min(COLOR.a, .999) * 4.0; burnt = a >= 3.0 ? 1.0 : 0.0; crush(q, m, hit); if (UV2.x > .5 && door_car > 0.0 && abs(fract(a) - door_car) < .004) { float s_ = UV2.x < 1.5 ? 1.0 : -1.0, a_ = -s_ * (UV2.x < 1.5 ? swing.x : swing.y); vec3 h_ = vec3(s_ * swing.w, 0.0, swing.z), d_ = q - h_; float c_ = cos(a_), n_ = sin(a_); q = h_ + vec3(d_.x * c_ + d_.z * n_, d_.y, d_.z * c_ - d_.x * n_); m = vec3(m.x * c_ + m.z * n_, m.y, m.z * c_ - m.x * n_); } VERTEX = q; NORMAL = m; wp = (MODEL_MATRIX * vec4(q, 1.0)).xyz;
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
	float A = 1.0 - (1.0 - T) * (1.0 - F); ALBEDO = vec3(0.0); EMISSION = (env * F + tint * T * (1.0 - F)) / A; ALPHA = A; ROUGHNESS = .06; SPECULAR = .5; AO = open;
}
