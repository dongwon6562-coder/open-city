shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 운전자: 꼭짓점 색만 쓴다. 알파 1인 곳(윗옷)에는 INSTANCE_CUSTOM의 옷 색을 입힌다
varying vec3 c;
void vertex() { c = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(1.0), pow(INSTANCE_CUSTOM.rgb, vec3(2.2)), COLOR.a); }
void fragment() { ALBEDO = c * .8; ROUGHNESS = .8; SPECULAR = .2; AO = .6; AO_LIGHT_AFFECT = .3;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
