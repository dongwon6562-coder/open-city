// 가로등, 전조등, 총구 불빛, 농구장 조명, 모닥불. 엔진의 불빛을 쓰면 물체에 닿는 불빛 수가 바뀔 때마다 그래픽 장치가 재질을 새로 준비하느라
// 0.2~0.7초씩 멈춘다. 그래서 가까운 불빛 다섯 개와 전조등만 여기서 직접 계산한다. 값은 scripts/lamps.gd가 넣는다
global uniform float lamp_n;
global uniform vec4 lamp_p0; global uniform vec4 lamp_p1; global uniform vec4 lamp_p2; global uniform vec4 lamp_p3; global uniform vec4 lamp_p4; // 자리, 1/닿는 거리
global uniform vec3 lamp_c0; global uniform vec3 lamp_c1; global uniform vec3 lamp_c2; global uniform vec3 lamp_c3; global uniform vec3 lamp_c4;
global uniform vec4 head_p; global uniform vec4 head_d; // 전조등: 자리와 1/거리, 방향과 세기

vec3 lamp_hit(vec3 d, float inv, vec3 c, vec3 n, vec3 v, float gl, inout vec3 sp) {
	float l = length(d); float k = l * inv; if (k >= 1.0) return vec3(0.0);
	k *= k; k = 1.0 - k * k; vec3 u = d / max(l, .001); float nl = max(dot(n, u), 0.0); vec3 e = c * (k * k * nl / max(l, .3));
	sp += e * pow(max(dot(n, normalize(u + v)), 0.0), gl) * (gl + 8.0) * .125; return e;
}
vec3 lamps(vec3 vert, vec3 nor, vec3 view, mat4 inv_view, vec3 alb, float rough, float metal) {
	if (lamp_n < .5) return vec3(0.0);
	vec3 w = (inv_view * vec4(vert, 1.0)).xyz; vec3 n = normalize((inv_view * vec4(nor, 0.0)).xyz); vec3 v = (inv_view * vec4(view, 0.0)).xyz; vec3 sp = vec3(0.0); float a = max(rough * rough, .03); float gl = min(2.0 / (a * a) - 1.0, 900.0);
	vec3 s = lamp_hit(lamp_p0.xyz - w, lamp_p0.w, lamp_c0, n, v, gl, sp) + lamp_hit(lamp_p1.xyz - w, lamp_p1.w, lamp_c1, n, v, gl, sp) + lamp_hit(lamp_p2.xyz - w, lamp_p2.w, lamp_c2, n, v, gl, sp) + lamp_hit(lamp_p3.xyz - w, lamp_p3.w, lamp_c3, n, v, gl, sp) + lamp_hit(lamp_p4.xyz - w, lamp_p4.w, lamp_c4, n, v, gl, sp);
	if (head_d.w != 0.0) { vec3 d = head_p.xyz - w; float q = dot(-normalize(d), normalize(head_d.xyz)); if (q > .848) s += lamp_hit(d, head_p.w, vec3(1.0, .814, .552) * head_d.w * (1.0 - pow((1.0 - q) / .152, .8)), n, v, gl, sp); }
	return s * alb * (1.0 - metal) + sp * mix(vec3(.04), alb, metal);
}
