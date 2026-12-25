shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// 마름모 철망. UV = 미터. 멀면 옅은 막으로 바뀐다
void fragment() {
	vec2 u = vec2(UV.x + UV.y, UV.x - UV.y) / .085; vec2 w = fwidth(u); vec2 d = abs(fract(u) - .5); float f = max(w.x, w.y);
	float near = 1.0 - (1.0 - smoothstep(.44 - f * .5, .5, d.x)) * (1.0 - smoothstep(.44 - f * .5, .5, d.y)); // 가운데가 비고 가장자리가 철사
	ALPHA = mix(near, .17, smoothstep(.35, 1.0, f)); ALBEDO = vec3(.50, .52, .53); METALLIC = .4; ROUGHNESS = .5;
}
