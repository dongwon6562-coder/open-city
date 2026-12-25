shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// 헬리콥터 탐조등의 빛기둥. UV.y = 등에서 바닥까지
uniform float k = .1;
void fragment() {
	float e = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = vec3(.90, .95, 1.0); ALPHA = k * e * mix(1.0, .25, UV.y) * smoothstep(1.0, .9, UV.y);
}
