shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// 빨리 도는 헬리콥터 날개: 흐릿한 원판에 옅은 결이 돈다
varying vec2 q;
void vertex() { q = VERTEX.xz / 5.1; }
void fragment() {
	float r = length(q), a = atan(q.y, q.x), w = .5 + .5 * cos(a * 4.0);
	ALBEDO = vec3(.02); ALPHA = smoothstep(1.0, .97, r) * smoothstep(.05, .12, r) * (.07 + .16 * pow(w, 6.0)) * (1.0 - .4 * r);
}
