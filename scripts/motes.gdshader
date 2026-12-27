shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// 물속에 떠다니는 알갱이: 카메라를 따라다니며 되풀이된다. INSTANCE_CUSTOM = 자리
#include "res://scripts/shade.gdshaderinc"
global uniform vec4 head_p; global uniform vec4 head_d;
varying float f; varying float lit;
void vertex() {
	vec3 b = vec3(11.0, 7.0, 11.0); vec3 o = INSTANCE_CUSTOM.xyz * b + vec3(sin(TIME * .2 + INSTANCE_CUSTOM.w * 9.0), -TIME * .05, cos(TIME * .17 + INSTANCE_CUSTOM.w * 7.0)); vec3 c = CAMERA_POSITION_WORLD; vec3 p = mod(o - c, b) - b * .5 + c; float s = .004 + .008 * INSTANCE_CUSTOM.w;
	f = smoothstep(5.5, 2.5, length(p - c)) * smoothstep(.4, 1.2, length(p - c)) * step(p.y, -.6); vec3 u = p - head_p.xyz; lit = smoothstep(.84, .95, dot(normalize(u), normalize(head_d.xyz + vec3(1e-5)))) * head_d.w / (1.0 + dot(u, u) * .15) * .5; VERTEX = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
}
void fragment() { float r = length(UV - .5) * 2.0; ALBEDO = vec3(.55, .66, .62) * (mix(1.0, .15, night_k) + lit); ALPHA = smoothstep(1.0, .2, r) * f * .5; }
