shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 농구공: 가죽 오톨도톨함과 검은 솔기
instance uniform float money = 0.0;
varying vec3 q;
void vertex() { q = normalize(VERTEX); }
void fragment() {
	float d = min(min(abs(q.x), abs(q.y)), abs(length(vec2(abs(q.x) - 1.02, q.z * .92)) - .72)); float f = fwidth(d) + .004; float s = 1.0 - smoothstep(.018, .018 + f, d);
	vec3 c = vec3(.58, .20, .065); if (money > .5) c = q.x * q.y > 0.0 ? vec3(.10, .20, .52) : vec3(.72, .70, .66);
	ALBEDO = mix(c, vec3(.025), s); ROUGHNESS = .62; SPECULAR = .4;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
