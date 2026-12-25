shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// 마름모 철망. UV = 미터. 멀면 옅은 막으로 바뀐다
void fragment() {
	vec2 u = vec2(UV.x + UV.y, UV.x - UV.y) / .085; vec2 w = fwidth(u); vec2 d = abs(fract(u) - .5); float f = max(w.x, w.y);
	vec2 k = clamp((d - .445) / max(f, .02) + .5, 0.0, 1.0); float near = 1.0 - (1.0 - k.x) * (1.0 - k.y); // 가운데가 비고 가장자리가 철사
	ALPHA = mix(near, .13, smoothstep(.25, .8, f)); ALBEDO = vec3(.36, .38, .39); ROUGHNESS = .8; SPECULAR = .1;
}
