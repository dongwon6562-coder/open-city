shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 둘레 햇빛을 모은다. R 바닥에서 올라오는 빛, G 벽에서 오는 빛, BA 그 벽이 있는 쪽
uniform sampler2D sun : filter_linear, repeat_disable;
void fragment() {
	float r = 0.0, rw = .001, w = 0.0; vec2 d = vec2(0.0);
	for (int i = 0; i < 40; i++) { float k = (float(i) + .5) / 40.0; float a = float(i) * 2.39996; float m = sqrt(k) * 26.0; vec2 o = vec2(cos(a), sin(a)); vec4 s = textureLod(sun, UV + o * m / 3002.5, 0.0);
		float f = 1.0 - k * .6; float n = smoothstep(18.0, 4.0, m) * (1.0 - s.b); r += s.r * n; rw += n; w += s.g * f; d += o * s.g * f; }
	COLOR = vec4(r / rw, clamp(w / 14.0, 0.0, 1.0), d / max(w, .5) * .5 + .5);
}
