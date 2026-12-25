// 찌그러짐: d = 앞, 뒤, 왼쪽(+x), 오른쪽(-x)이 부서진 정도 0~1
float h3(vec3 p) { p = fract(p * .3183 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float hurt_at(vec3 v, vec4 d) {
	float mid = 1.0 - smoothstep(1.4, 2.4, abs(v.z));
	return max(max(d.x * smoothstep(.7, 2.0, v.z), d.y * smoothstep(.9, 2.1, -v.z)), max(d.z * smoothstep(.3, .85, v.x), d.w * smoothstep(.3, .85, -v.x)) * mid);
}
void crush(inout vec3 v, inout vec3 n, vec4 d) {
	if (d.x + d.y + d.z + d.w < .01) return;
	vec3 o = v; float a = vn(o * 3.1 + 5.0), b = vn(o * 6.3 + 31.0) - .5, low = 1.0 - .5 * smoothstep(.9, 1.5, o.y);
	float fr = smoothstep(1.35, 2.5, o.z) * d.x, re = smoothstep(1.3, 2.5, -o.z) * d.y, mid = 1.0 - smoothstep(.75, 1.25, abs(o.z)); // 바퀴 둘레는 덜 밀려서 바퀴가 밖으로 나오지 않는다
	v.z += (re - fr) * (.16 + .42 * a) * low; v.y += smoothstep(.6, 1.7, o.z) * d.x * (a - .3) * .26 * step(.6, o.y) + (fr + re) * b * .1;
	v.x += (smoothstep(.3, .9, -o.x) * d.w - smoothstep(.3, .9, o.x) * d.z) * mid * (.08 + .26 * a) * low + (fr + re) * (b * .16 - sign(o.x) * .05);
	n = normalize(n + (vec3(vn(o * 5.0), vn(o * 5.0 + 9.0), vn(o * 5.0 + 19.0)) - .5) * hurt_at(o, d) * 1.7);
}
