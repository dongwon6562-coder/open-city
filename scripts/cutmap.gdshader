shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 도시를 위에서 본 그림: 자리마다 몇 m 아래가 건물 그늘인가(R, 1 = 255m). 하늘에서 보이는 먼 그림자에 쓴다 (shade.gdshaderinc의 far_sun)
global uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec3 to_sun = vec3(.3, .8, .5);
void fragment() {
	vec2 h = normalize(to_sun.xz + 1e-5); float sl = to_sun.y / max(length(to_sun.xz), .05); float cut = 0.0; float t = 2.5;
	for (int i = 0; i < 40; i++) { cut = max(cut, textureLod(shade_map, UV + h * t / 3002.5, 0.0).b * 255.0 - t * sl); t += 2.5 + t * .055; }
	COLOR = vec4(cut / 255.0, 0.0, 0.0, 1.0);
}
