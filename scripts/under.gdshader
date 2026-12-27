shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// 물속에서 올려다본 수면: 머리 위로만 하늘빛이 들고 비스듬한 쪽은 어둡다
#include "res://scripts/shade.gdshaderinc"
uniform sampler2D wave : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 s = texture(wave, wp.xz / 13.0 + TIME * .03).rg + texture(wave, wp.zx / 7.0 - TIME * .04).rg - 1.0; vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float up = v.y + dot(s, vec2(.35, .28)); float win = smoothstep(.52, .78, up);
	ALBEDO = mix(vec3(.010, .055, .065) * (1.2 - night_k), sky_top * .8 + sky_hor * .5, win) + vec3(.10, .14, .14) * pow(max(texture(wave, wp.xz / 5.0 + s * .2).a, 0.0), 2.0) * (1.0 - night_k); ALPHA = 1.0 - smoothstep(40.0, 85.0, length(wp.xz - CAMERA_POSITION_WORLD.xz));
}
