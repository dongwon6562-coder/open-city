shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 길에 칠한 선. 땅과 겹쳐 깜박이지 않게 눈 쪽으로 아주 조금 당긴다
varying float far;
void vertex() { vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); far = length(v.xyz); POSITION = PROJECTION_MATRIX * vec4(v.xyz * .996, 1.0); }
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)) * .9; ROUGHNESS = .8; SPECULAR = .2;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
