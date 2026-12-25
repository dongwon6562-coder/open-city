shader_type spatial;
render_mode cull_disabled;
// 골대 그물. UV.y = 테에서 아래로, sw = 공이 막 지나간 정도
instance uniform float sw = 0.0;
void vertex() {
	float k = UV.y; float t = TIME; VERTEX.xz += vec2(sin(t * 1.3 + VERTEX.y), cos(t * 1.1)) * .008 * k; VERTEX.xz *= 1.0 + sw * k * .35 * sin(k * 5.0 + sw * 9.0); VERTEX.y += sw * k * k * .22;
}
void fragment() { ALBEDO = vec3(.78, .77, .73); ROUGHNESS = .9; }
