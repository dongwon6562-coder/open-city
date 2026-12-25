// 실물 나무 사진판이 함께 쓰는 색과 바람. 자리마다 주는 색(instance)의 rgb는 단풍 색, a는 물든 정도
#include "shade.gdshaderinc"
varying vec3 wp; varying vec3 root_; varying vec4 tint_;
vec3 blow(vec3 w, vec3 r, float h, float sway) {
	float ph = r.x * .35 + r.z * .27; float gust = .55 + .45 * sin(TIME * .43 + ph * .4); float k = smoothstep(.8, 9.0, h);
	return vec3(sin(TIME * 1.1 + ph), 0.0, cos(TIME * .9 + ph * 1.3)) * sway * 1.4 * k * gust + vec3(sin(TIME * 3.3 + w.x * 1.9 + w.y * 2.3), .6 * sin(TIME * 3.9 + w.z * 2.1), cos(TIME * 2.9 + w.z * 1.7)) * sway * .3 * smoothstep(1.0, 3.0, h) * gust;
}
// 푸른 잎만 물들인다. 가지는 그대로
vec3 dye(vec3 c, vec4 t) { float leaf = smoothstep(-.01, .02, c.g - c.r * .92); float l = dot(c, vec3(.3, .6, .1)); vec3 y = pow(t.rgb, vec3(2.2)); return mix(c, l * y / max(dot(y, vec3(.3, .6, .1)), .02), leaf * t.a); }
