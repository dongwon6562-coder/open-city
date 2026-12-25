shader_type spatial;
// 바다: 잔물결 두 겹이 엇갈려 흐른다. 배 안쪽에는 물을 그리지 않는다
render_mode cull_back;
uniform vec4 tint : source_color = vec4(.122, .357, .42, 1.0);
uniform sampler2D ripple : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 boat[3]; // x, z, sin, cos
uniform vec2 hull[3]; // 반폭, 길이 (0이면 없음)
varying highp vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	for (int i = 0; i < 3; i++) if (hull[i].x > 0.0) {
		vec2 d = at - boat[i].xy; float z = d.x * boat[i].z + d.y * boat[i].w; float x = abs(d.x * boat[i].w - d.y * boat[i].z); float L = hull[i].y;
		float k = clamp((z - .1 * L) / (.42 * L), 0.0, 1.0); if (z > -.465 * L && x < hull[i].x * (1.0 - k * k) && k < 1.0) discard;
	}
	vec2 u = at / 20.0; vec3 a = texture(ripple, u + vec2(TIME * .011, TIME * .006)).xyz; vec3 b = texture(ripple, u * 1.37 + vec2(-TIME * .009, TIME * .012)).xyz;
	NORMAL_MAP = (a + b) * .5; NORMAL_MAP_DEPTH = .7; ALBEDO = tint.rgb; ROUGHNESS = .18; METALLIC = .2;
}
