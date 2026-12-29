shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 도시를 위에서 본 그림 한 장에 햇빛이 닿는 곳을 적는다. R 땅에 닿는 정도, G 그 자리 건물 벽에서 햇빛을 받는 몫, B 건물인가
global uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec3 to_sun = vec3(.3, .8, .5);
void fragment() {
	vec4 s = textureLod(shade_map, UV, 0.0); float g = s.g * 127.5, top = s.b * 255.0; vec2 h = normalize(to_sun.xz + 1e-5); float sl = to_sun.y / max(length(to_sun.xz), .05); float cut = -99.0; float t = 3.0;
	for (int i = 0; i < 26; i++) { cut = max(cut, textureLod(shade_map, UV + h * t / 3002.5, 0.0).b * 255.0 - t * sl); t += 3.0 + t * .09; }
	float b = smoothstep(2.0, 5.0, top - g);
	COLOR = vec4(smoothstep(1.5, -1.0, cut - g) * mix(.35, 1.0, s.a), b * clamp((top - max(cut, g)) / max(top - g, 1.0), 0.0, 1.0), b, 1.0);
}
