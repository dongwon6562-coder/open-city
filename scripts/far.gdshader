shader_type spatial;
render_mode cull_back;
// 멀리 있는 동네: 재질 하나로 벽, 지붕, 바닥, 창문 불빛을 모두 그린다. 색의 a < 0.9 이면 창이 있는 벽
uniform float night = 0.0;
float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec3 a = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < .9) {
		float glass = step(COLOR.a, .3);
		vec2 g = UV / vec2(3.0, 3.25); vec2 f = abs(fract(g) - .5); vec2 w = fwidth(g);
		vec2 half_w = mix(vec2(.24, .28), vec2(.46, .4), glass);
		vec2 m = 1.0 - smoothstep(half_w - w * .5, half_w + w * .5, f);
		float blur = clamp(max(w.x, w.y) * 1.4 - .3, 0.0, 1.0);
		float win = mix(m.x * m.y, half_w.x * half_w.y * 4.0, blur);
		a = mix(a, a * .28 + vec3(.012, .02, .028), win);
		float h = hash(floor(g) + 7.0); float lit = mix(step(.68, h), .13, blur); a *= 1.0 - .35 * night;
		EMISSION = mix(vec3(1.0, .72, .4), vec3(.75, .88, 1.0), step(.9, h) * (1.0 - blur)) * win * lit * night * .75;
		ROUGHNESS = mix(.9, .35, win); SPECULAR = mix(.2, .5, win);
	} else { ROUGHNESS = .95; SPECULAR = .1; }
	ALBEDO = a;
}
