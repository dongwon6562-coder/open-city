shader_type spatial;
// 헤엄치는 물고기: 꼬리로 갈수록 크게 휜다. INSTANCE_CUSTOM = 박자, 빠르기
#include "res://scripts/shade.gdshaderinc"
#include "res://scripts/deep.gdshaderinc"
#include "res://scripts/lamps.gdshaderinc"
varying vec3 wp; varying vec3 wn;
void vertex() { float k = .5 - VERTEX.z; float w = sin(TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 6.283 - VERTEX.z * 5.5); VERTEX.x += w * k * k * .13; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec3 c = pow(COLOR.rgb, vec3(2.2)); ALBEDO = c * (1.0 + 2.0 * sunnet(wp, wn.y, night_k)); ROUGHNESS = .28; METALLIC = .15; SPECULAR = .7; EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC); }
