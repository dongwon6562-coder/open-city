shader_type spatial;
render_mode unshaded, cull_back;
// 방의 벽, 바닥, 상자 가구: 실제 사진 재질 16가지를 세 방향에서 비추고 색은 꼭짓점이 정한다. UV2.x 재질 번호(16 무늬 없음, 17 금속, 18 반들반들), UV2.y 한 장이 덮는 미터
#include "res://scripts/indoor.gdshaderinc"
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp; varying vec3 wn; varying flat vec2 k;
const float SHINE[16] = { .75, .7, 1.0, .9, .55, .9, .6, .7, .5, 1.0, .9, 1.0, 1.0, .8, 1.0, .8 };
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; k = UV2; }
void fragment() {
	vec3 n = normalize(wn), a = abs(n), v = normalize(CAMERA_POSITION_WORLD - wp), c = pow(COLOR.rgb, vec3(2.2)); int m = int(k.x + .5); float rough = .62, metal = 0.0, ao = 1.0;
	vec3 q = wp - rc; bool up = a.y > .6; vec2 uv = (up ? q.xz : a.x > a.z ? vec2(q.z, -q.y) : vec2(q.x, -q.y)) / k.y; if (!up && (m == 2 || m == 3 || m == 13)) uv = uv.yx; if (COLOR.a < .9) uv = uv.yx;
	if (m < 16) {
		vec4 s = texture(tex_n, vec3(uv, float(m))); vec3 t = s.rgb; c *= texture(tex, vec3(uv, float(m))).rgb * 2.5; rough = clamp(t.b * SHINE[m], .08, 1.0); ao = s.a; vec2 b = (t.rg * 2.0 - 1.0) * .9; if (COLOR.a < .9) b = b.yx;
		n = normalize(up ? n + vec3(b.x, 0.0, -b.y) : a.x > a.z ? n + vec3(0.0, b.y, b.x) : n + vec3(b.x, b.y, 0.0));
	} else if (m == 17) { metal = 1.0; rough = .32; } else if (m == 18) rough = .16; else rough = .55;
	ALBEDO = lit(wp, n, v, c, rough, metal, ao);
}
