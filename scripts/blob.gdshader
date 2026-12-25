shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
// 가구 밑의 옅은 그림자
void fragment() { vec2 d = max(abs(UV * 2.0 - 1.0) - UV2, vec2(0.0)) / (1.0 - UV2); ALBEDO = vec3(0.0); ALPHA = COLOR.a * (1.0 - smoothstep(0.0, 1.0, length(d))); }
