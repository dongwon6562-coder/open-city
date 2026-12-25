shader_type spatial;
render_mode cull_disabled;
// 머리카락: 가닥 그림에 머리색을 입히고, 결을 따라 두 줄의 윤기를 얹는다. UV2.x = 그림 층
uniform sampler2DArray hair_t : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://scripts/strand.gdshaderinc"
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
varying flat float layer;
void vertex() { layer = UV2.x; }
void fragment() { strand(texture(hair_t, vec3(UV, layer)), hairc.rgb, UV, FRONT_FACING, FRAGCOORD.xy, ALBEDO, ALPHA); ALPHA_SCISSOR_THRESHOLD = .5; ROUGHNESS = .9; SPECULAR = .1; if (!FRONT_FACING) NORMAL = -NORMAL; }
