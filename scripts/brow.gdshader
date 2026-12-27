shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 눈썹과 속눈썹: 얼굴과 같은 표정을 따라간다
uniform sampler2DArray hair_t : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
#include "res://scripts/expr.gdshaderinc"
instance uniform vec4 headq : instance_index(8) = vec4(0.0, 0.0, 0.0, 1.0);
varying flat vec2 lay;
vec3 turn(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() { lay = floor(COLOR.xy * 255.0 + .5); VERTEX += turn(expr(CUSTOM1, CUSTOM2), headq); }
void fragment() { float a = texture(hair_t, vec3(UV, lay.x)).a; float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715)))); ALBEDO = lay.y > 8.5 ? (hairc.rgb * .7 + .01) : vec3(.012, .009, .008); ALPHA = a * (lay.y > 8.5 ? 1.15 : 1.1) > .06 + .88 * n ? 1.0 : 0.0; ALPHA_SCISSOR_THRESHOLD = .5; ROUGHNESS = .9; SPECULAR = .1; if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
