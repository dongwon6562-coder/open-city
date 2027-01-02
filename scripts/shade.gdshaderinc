// 모든 재질이 함께 쓰는 빛: 하늘이 보이는 정도(shade_map)와 거리 반사
global uniform sampler2D shade_map : filter_linear, repeat_disable; // R 하늘, G 땅 높이, B 건물 꼭대기, A 다리 밑
global uniform sampler2D street_map : filter_linear_mipmap, repeat_enable; // R 벽 밝기, G 켜진 창, B 건물이 있는 곳
global uniform vec3 sky_top;
global uniform vec3 sky_hor;
global uniform float night_k;
global uniform float wet_k;
global uniform float detail_k; // 화질: 낮으면 먼 창문의 방과 젖은 길 반사를 줄인다

global uniform sampler2D cut_map : filter_linear, repeat_disable; // 이 높이(1 = 255m) 아래는 건물 그늘 (bounce.gd)
global uniform vec3 sun_dir; // 해가 있는 쪽 (밤에는 0)

// 엔진의 그림자는 130m까지만 닿는다. 그 너머는 그늘 지도로 어둡게 한다. 재질 색에 곱한다
vec3 far_sun(vec3 wp, vec3 n, float dist) {
	float nl = dot(n, sun_dir); float f = smoothstep(95.0, 130.0, dist) * step(.01, nl); if (f < .01 || max(abs(wp.x), abs(wp.z)) > 1490.0) return vec3(1.0);
	vec2 u = (wp.xz + n.xz * 2.6) / 3002.5 + .5; vec2 o = vec2(1.9, .8) / 3002.5; float y = wp.y + .6; // 네 곳을 섞어 지도 칸(2.5m)의 계단을 지운다
	vec4 cut = vec4(textureLod(cut_map, u + o, 0.0).r, textureLod(cut_map, u - o, 0.0).r, textureLod(cut_map, u + vec2(-o.y, o.x), 0.0).r, textureLod(cut_map, u + vec2(o.y, -o.x), 0.0).r) * 255.0 - y; float s = dot(smoothstep(vec4(2.2), vec4(-2.2), cut), vec4(.25));
	return mix(vec3(1.0), mix(vec3(.17, .195, .24) / (.2 + nl), vec3(1.0), s), f);
}
// 이 자리에서 하늘이 얼마나 보이나. 높이 올라갈수록 트인다
float sky_vis(vec3 wp, vec3 wn) {
	if (max(abs(wp.x), abs(wp.z)) > 1499.0) return 1.0; // 도시 바깥은 트여 있다
	vec4 s = texture(shade_map, ((wp.xz + wn.xz * 2.2) / 2.5 + 600.5) / 1201.0); float g = s.g * 127.5, up = wp.y - g;
	float v = mix(s.r, 1.0, smoothstep(.0, 1.0, up / max(s.b * 255.0 - g, 5.0)));
	v *= mix(1.0, mix(.62, 1.0, smoothstep(-.2, 3.2, up)), clamp(1.0 - abs(wn.y), 0.0, 1.0)); // 벽 아래쪽
	return v * mix(s.a, 1.0, smoothstep(3.0, 8.0, up));
}
// 반사 방향으로 보이는 하늘과 거리. open = 하늘이 트인 정도
vec3 env_at(vec3 r, vec3 wp, float open, float blur) {
	float el = r.y / max(length(r.xz), .001); vec3 sky = mix(sky_hor, sky_top, smoothstep(.0, 1.2, el));
	float tall = mix(.42, 1.5, clamp(open, 0.0, 1.0)); // 좁은 거리에서는 건물이 하늘을 더 가린다
	vec4 s = textureLod(street_map, vec2(atan(r.x, r.z) * .6366 + (wp.x + wp.z) * .012, 1.0 - clamp(el * tall, .0, .99)), blur);
	vec3 wall = s.r * mix(sky_hor * .34 + sky_top * .1, vec3(.03, .035, .05), night_k) * mix(.28, 1.0, open) + s.g * vec3(1.0, .72, .38) * night_k * 1.1;
	return mix(mix(vec3(.10, .10, .105) * mix(.3, 1.0, open), vec3(.02), night_k), mix(sky, wall, s.b * step(0.0, r.y)), smoothstep(-.06, .0, r.y));
}
float h21(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
#include "res://scripts/snow.gdshaderinc"
