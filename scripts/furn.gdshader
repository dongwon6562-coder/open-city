shader_type spatial;
render_mode unshaded, cull_back;
// 가구: 재질을 모아 담은 그림 여러 장에서 UV2.x 장을 읽는다. COLOR 색 바꾸기(a가 0이면 밝기만 남기고 이 색으로), UV2.y 1이면 스스로 빛나는 화면
#include "res://scripts/indoor.gdshaderinc"
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2DArray tex_n : filter_linear_mipmap, repeat_disable;
varying vec3 wp; varying flat vec2 k;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; k = UV2; }
void fragment() {
	vec4 c = texture(tex, vec3(UV, k.x)); vec4 s = texture(tex_n, vec3(UV, k.x)); vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	//CUT
	vec2 b = s.rg * 2.0 - 1.0; vec3 n = normalize(TANGENT * b.x + BINORMAL * b.y + NORMAL * sqrt(max(1.0 - dot(b, b), .05))); n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 t = pow(COLOR.rgb, vec3(2.2)); vec3 a = mix(dot(c.rgb, vec3(.3, .55, .15)) * 2.6 * t, c.rgb * t, COLOR.a);
	float y = wp.y - rc.y; float ao = mix(.5, 1.0, smoothstep(-.05, .55, y + max(NORMAL.y, 0.0)));
	ALBEDO = k.y > .5 ? c.rgb * 1.6 : lit(wp, n, v, a, clamp(s.b, .1, 1.0), 1.0 - s.a, ao);
}
