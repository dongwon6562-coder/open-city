// 방 안의 빛: 천장 등 여러 개를 하나씩 더하고, 구석은 어둡게, 반짝이는 것에는 실제 실내 사진을 비춘다. 방은 움직이지 않으므로 엔진의 빛 대신 직접 셈한다
uniform vec3 rc; uniform vec3 rh; // 방 가운데(바닥 높이), 반크기(y는 천장 높이)
uniform vec4 lamps[14]; uniform int lamp_n = 0; uniform vec3 lamp_c = vec3(1.0, .92, .8); // 등 자리와 세기
uniform vec3 wall_c = vec3(.5); uniform vec3 floor_c = vec3(.3); uniform vec3 ceil_c = vec3(.6); uniform float amb = .5;
uniform sampler2DArray pano : source_color, filter_linear_mipmap, repeat_enable; uniform float pano_l = 0.0; uniform float turn = 0.0;
vec3 lit(vec3 wp, vec3 n, vec3 v, vec3 alb, float rough, float metal, float ao) {
	vec3 q = wp - rc; vec3 a = abs(n); vec3 near = vec3(rh.x - abs(q.x), min(q.y, rh.y - q.y), rh.z - abs(q.z));
	vec3 oc = exp(-max(near, vec3(0.0)) / vec3(.45, .38, .45)) * (1.0 - a) * vec3(.42, .46, .42); ao *= (1.0 - oc.x) * (1.0 - oc.y) * (1.0 - oc.z);
	vec3 am = mix(mix(floor_c * .75, wall_c, .5), ceil_c, n.y * .5 + .5) * amb; vec3 dif = am * ao, sp = vec3(0.0); float nv = clamp(dot(n, v), .02, 1.0), r2 = max(rough * rough, .0025), k = r2 * r2; vec3 f0 = mix(vec3(.04), alb, metal);
	for (int i = 0; i < lamp_n; i++) {
		vec3 l = lamps[i].xyz - wp; float d2 = dot(l, l); l *= inversesqrt(d2); float nl = dot(n, l), at = lamps[i].w / (1.0 + d2 * .42);
		dif += lamp_c * at * max(nl * .82 + .18, 0.0) * mix(ao, 1.0, .45);
		if (nl > 0.0) { vec3 h = normalize(l + v); float nh = dot(n, h), dd = nh * nh * (k - 1.0) + 1.0; sp += lamp_c * at * nl * min(k / (3.14 * dd * dd), 60.0) * .25 / max(nl + nv, .3) * (f0 + (1.0 - f0) * pow(1.0 - clamp(dot(h, v), 0.0, 1.0), 5.0)); }
	}
	vec3 r = reflect(-v, n); vec3 ir = 1.0 / (abs(r) + 1e-4); vec3 cq = q - vec3(0.0, rh.y * .5, 0.0); vec3 hb = vec3(rh.x, rh.y * .5, rh.z); vec3 t = (hb - sign(r) * cq) * ir; vec3 p = cq + r * max(min(t.x, min(t.y, t.z)), 0.0); // 상자에 맞춘 반사
	vec3 e = textureLod(pano, vec3(atan(p.x, p.z) / 6.28319 + turn, .5 - atan(p.y, length(p.xz)) / 3.14159, pano_l), rough * 6.5).rgb * (.55 + amb);
	vec3 fr = f0 + (max(vec3(1.0 - rough), f0) - f0) * pow(1.0 - nv, 5.0);
	return alb * (1.0 - metal) * dif + sp * ao + e * fr * ao * mix(1.0, .5, rough);
}
