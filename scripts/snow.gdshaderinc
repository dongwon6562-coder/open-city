// 쌓인 눈(1.5.9). snow_k 쌓인 정도 0~1, winter_k 겨울이면 1(잎이 지고 풀이 바랜다), track_map 카메라 둘레 51.2m의 눌린 눈(prints.gd), track_o 그 한가운데 xz와 켜졌는지
global uniform float snow_k; global uniform float winter_k;
global uniform sampler2D track_map : filter_linear, repeat_enable; global uniform vec3 track_o;
float sn_(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// 지붕이나 다리 밑인가 (1이면 눈을 맞는다)
float snow_bare(vec3 wp) { if (max(abs(wp.x), abs(wp.z)) > 1499.0) return 1.0; vec4 s = texture(shade_map, (wp.xz / 2.5 + 600.5) / 1201.0); return mix(smoothstep(.35, .75, s.a), 1.0, smoothstep(4.0, 8.0, wp.y - s.g * 127.5)); }
// 위를 보는 면에 얼마나 쌓였나. up = 세상 좌표 법선의 y
float snow_on(vec3 wp, float up) {
	if (snow_k < .004 || up < .22) return 0.0;
	float a = sn_(wp.xz * 1.7 + wp.y * .9) * .6 + sn_(wp.xz * 7.3 + wp.y * 3.1) * .4;
	return smoothstep(.0, .30, snow_k * 1.3 - a * .75 - (1.0 - up) * 1.15) * snow_bare(wp);
}
vec3 snow_col(vec3 wp) { return vec3(.62, .66, .72) * (.90 + .12 * sn_(wp.xz * 2.3 + wp.y)); }
// 길바닥에서 눈이 먼저 녹는 자리 (0 늦게 ~ 1 먼저). conc 얼룩 사진으로
float road_lim(sampler2D t, vec2 p) { return clamp((texture(t, p * .047).g * .5 + texture(t, p * .29).r * .5 - .787) * 4.2 + .5, 0.0, 1.0); }
#define SNOWY(WP, UP) { float sk_ = snow_on(WP, UP); if (sk_ > .0) { ALBEDO = mix(ALBEDO, snow_col(WP), sk_); ROUGHNESS = mix(ROUGHNESS, .85, sk_); SPECULAR = mix(SPECULAR, .2, sk_); METALLIC *= 1.0 - sk_; EMISSION *= 1.0 - sk_; } }
