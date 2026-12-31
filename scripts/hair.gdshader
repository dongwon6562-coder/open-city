shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 머리카락: 가닥 그림에 머리색을 입히고, 결을 따라 두 줄의 윤기를 얹는다. UV2.x = 그림 층
uniform sampler2DArray hair_t : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://scripts/strand.gdshaderinc"
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
instance uniform vec4 sway : instance_index(6) = vec4(0.0); // 머리카락 끝이 쏠리는 쪽(머리 기준), 끝의 높이
varying flat float layer;
varying float occ;
// 카드 한 장마다 빛이 다르면 머리가 얼룩지므로, 법선을 머리통의 둥근 면 쪽으로 모은다
void vertex() { NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0.0, min(VERTEX.y - .001, .05), -.01)), .8)); layer = floor(UV2.x + .5); occ = UV2.y; float w = smoothstep(.06, -.28, VERTEX.y); VERTEX += sway.xyz * w * w; }
void fragment() { vec4 t = texture(hair_t, vec3(UV, layer)); sa = vec2(t.r * 2.0, occ); strand(t, hairc.rgb, occ, UV, FRONT_FACING, FRAGCOORD.xy, ALBEDO, ALPHA); ALPHA_SCISSOR_THRESHOLD = .5; ROUGHNESS = .9; SPECULAR = .1; AO = occ; if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
