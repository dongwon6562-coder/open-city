shader_type spatial;
render_mode cull_back;
// 멀리 있는 동네: 재질 하나로 벽, 지붕, 바닥, 창문 불빛을 모두 그린다. 색의 a < 0.9 이면 창이 있는 벽
#include "shade.gdshaderinc"
uniform float night = 0.0; varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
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
		float h = hash(floor(g) + 7.0); float band = 1.0 - .16 * smoothstep(.5, .42, abs(fract(g.y / 6.0) - .5)) * (1.0 - blur) ; float pier = mix(.90 + .14 * step(.5, fract(g.x * .5)), .97, blur); a *= mix(band * pier, 1.0, glass);
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 r = reflect(-v, normalize(wn + (vec3(h, hash(floor(g) + 3.0), hash(floor(g) + 19.0)) - .5) * .06 * (1.0 - blur))); // 창마다 조금씩 다른 하늘이 비친다
		vec3 sky = mix(sky_hor, sky_top, smoothstep(.0, .8, abs(r.y))) * mix(.35, .85, smoothstep(-20.0, 60.0, wp.y)); float fr = mix(.16, .75, pow(1.0 - clamp(dot(wn, v), 0.0, 1.0), 3.0)) * mix(.55, 1.0, glass);
		vec3 pane = mix(a * .30 + vec3(.012, .02, .028) + .05 * step(.72, h) * (1.0 - blur) * (1.0 - glass), sky * .5, fr); a = mix(a, pane, win * mix(.82, 1.0, glass)); float lit = mix(step(.68, h), .13, blur); a *= 1.0 - .35 * night;
		EMISSION = mix(vec3(1.0, .72, .4), vec3(.75, .88, 1.0), step(.9, h) * (1.0 - blur)) * win * lit * night * .75;
		ROUGHNESS = mix(.9, .5, win); SPECULAR = mix(.2, .5, win);
	} else { ROUGHNESS = .95; SPECULAR = .1; }
	ALBEDO = a; SNOWY(wp, normalize(wn).y)
}
