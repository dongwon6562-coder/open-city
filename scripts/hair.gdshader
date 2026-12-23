shader_type spatial;
// 머리카락: 결을 따라 가늘게 갈라지는 색과 번들거리지 않는 윤기
varying vec3 q;
void vertex() { q = VERTEX; }
void fragment() {
	float th = atan(q.x, .03 - q.z); float fine = sin(th * 210.0 + sin(q.y * 40.0) * 2.0) * .5 + sin(th * 131.0 - q.y * 90.0 + 1.0) * .5; float fade = 1.0 - smoothstep(.002, .012, fwidth(th));
	ALBEDO = COLOR.rgb * (1.0 + .32 * fine * fade); ROUGHNESS = .62 + .12 * fine * fade; SPECULAR = .3;
	float band = pow(clamp(1.0 - abs(dot(NORMAL, normalize(VIEW + vec3(0.0, .75, 0.0))) - .93) * 9.0, 0.0, 1.0), 2.0); ALBEDO += (COLOR.rgb * .7 + .012) * band * (.6 + .5 * fine * fade);
}
