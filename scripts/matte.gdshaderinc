// 엔진 기본 재질 대신 쓰는 것: 그림 한 장에 칠 색을 곱한다. 밤 불빛(lamps)과 하늘이 보이는 정도를 함께 받는다
#include "res://scripts/lamps.gdshaderinc"
#include "res://scripts/shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap;
uniform float rough = 1.0; uniform float spec = 0.0; uniform float cut = 0.0; uniform float bump = 0.0; uniform float tri = 0.0; // cut 이보다 비치면 뚫림, tri 세 방향으로 입히는 배율
varying vec3 wp; varying vec3 wn; varying vec3 op; varying vec3 on;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); op = VERTEX; on = NORMAL; }
void fragment() {
	vec4 c; vec3 n = normalize(wn); if (!FRONT_FACING) n = -n;
	if (tri > 0.0) { vec3 a = pow(abs(on), vec3(4.0)); a /= a.x + a.y + a.z; vec3 q = op * tri; c = texture(tex, q.zy) * a.x + texture(tex, q.xz) * a.y + texture(tex, q.xy) * a.z; vec3 b = texture(tex_n, a.x > a.z ? q.zy : q.xy).xyz; NORMAL_MAP = b; NORMAL_MAP_DEPTH = bump; }
	else { c = texture(tex, UV); if (bump > 0.0) { NORMAL_MAP = texture(tex_n, UV).xyz; NORMAL_MAP_DEPTH = bump; } }
	float w = wet_k * clamp(n.y, 0.0, 1.0); ALBEDO = c.rgb * pow(COLOR.rgb, vec3(2.2)) * mix(1.0, .65, w); ROUGHNESS = mix(rough, .3, w); SPECULAR = mix(spec, .5, w); AO = mix(.3, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .15;
	if (cut > 0.0) { ALPHA = c.a * COLOR.a; ALPHA_SCISSOR_THRESHOLD = cut; }
	if (!FRONT_FACING) NORMAL = -NORMAL;
	SNOWY(wp, n.y)
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
