shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// 맨홀에서 오르는 김 한 덩이. COLOR = 번호, 나이(0~1), -, 진하기. 덩이마다 다른 무늬가 뜯기며 흩어지고, 위에서 내려오는 가로등 빛에 물든다
#include "res://scripts/lamps.gdshaderinc"
#include "res://scripts/shade.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 k; varying vec3 light;
void vertex() {
	k = COLOR; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; 
	light = mix(vec3(.86, .87, .88), sky_hor * .9 + .012, night_k) + lamps(v.xyz, up, normalize(-v.xyz), INV_VIEW_MATRIX, vec3(.42), 1.0, 0.0);
}
void fragment() {
	vec2 p = UV - .5; float a = k.r * 6.28 * 3.0 + k.g * .9; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p; vec2 o = vec2(k.r * 7.3, k.r * 3.1);
	float n = texture(noise, q * .55 + o + vec2(0.0, TIME * .035)).r * .62 + texture(noise, q * 1.4 + o.yx - vec2(TIME * .05, 0.0)).r * .38; float d = 1.0 - smoothstep(.10, .5, length(p));
	ALBEDO = light; ALPHA = smoothstep(.30 + .30 * k.g, .78 + .12 * k.g, n * .75 + d * .42) * d * k.a;
}
