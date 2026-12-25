shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// 눈썹과 속눈썹: 얼굴과 같은 표정을 따라간다
uniform sampler2DArray hair_t : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
instance uniform vec4 mood : instance_index(6) = vec4(0.0);
instance uniform vec4 headq : instance_index(8) = vec4(0.0, 0.0, 0.0, 1.0);
varying flat vec2 lay;
vec3 turn(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() { lay = floor(COLOR.xy * 255.0 + .5); VERTEX += turn((CUSTOM0.xyz * mood.x + CUSTOM1.xyz * mood.y + CUSTOM2.xyz * mood.z + CUSTOM3.xyz * mood.w) * .04, headq); }
void fragment() { float a = texture(hair_t, vec3(UV, lay.x)).a; float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715)))); ALBEDO = lay.y > 8.5 ? (hairc.rgb * .7 + .01) : vec3(.012, .009, .008); ALPHA = a * (lay.y > 8.5 ? 1.15 : 1.1) > .06 + .88 * n ? 1.0 : 0.0; ALPHA_SCISSOR_THRESHOLD = .5; ROUGHNESS = .9; SPECULAR = .1; if (!FRONT_FACING) NORMAL = -NORMAL; }
