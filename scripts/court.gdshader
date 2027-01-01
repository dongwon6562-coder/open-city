shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 농구장 바닥: 아스팔트에 칠한 페인트와 선. 모형의 xz가 곧 코트의 미터
uniform sampler2D tar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://scripts/shade.gdshaderinc"
instance uniform vec3 paint : source_color = vec3(.10, .28, .42);
instance uniform vec3 key : source_color = vec3(.62, .18, .12);
varying vec2 at; varying vec3 wp;
float ln(float d, float f) { return 1.0 - smoothstep(.026 - f, .026 + f, abs(d)); }
float box(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
void vertex() { at = VERTEX.xz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(abs(at.x), at.y); float f = clamp(length(fwidth(at)) * .7, .004, .5); float fade = clamp(.052 / f, .0, 1.0);
	float rim = length(p - vec2(11.43, 0.0)); float w = abs(p.y);
	float l = max(ln(box(p, vec2(13.0, 7.0)), f), ln(p.x, f) * step(w, 7.0)); l = max(l, ln(length(p) - 1.8, f));
	l = max(l, ln(box(p - vec2(10.1, 0.0), vec2(2.9, 2.45)), f)); l = max(l, ln(length(p - vec2(7.2, 0.0)) - 1.8, f));
	l = max(l, ln(rim - 6.75, f) * step(p.x, 8.54)); l = max(l, ln(w - 6.1, f) * step(8.54, p.x) * step(p.x, 13.0)); l = max(l, ln(rim - 1.25, f) * step(p.x, 11.43));
	vec3 t = texture(tar, at * .22).rgb; vec3 t2 = texture(tar, at * .061 + .37).rgb; float g = dot(t, vec3(.33)); float big = dot(t2, vec3(.33));
	vec3 road = vec3(.20) * (.6 + g * 1.7) * (.7 + big);
	float in_ = 1.0 - smoothstep(-f, f, box(p, vec2(13.0, 7.0))); float k = 1.0 - smoothstep(-f, f, min(box(p - vec2(10.1, 0.0), vec2(2.9, 2.45)), length(p) - 1.8));
	vec3 c = mix(mix(paint * .62, paint, in_), key, k);
	// 많이 밟힌 골대 앞은 칠이 벗겨져 아스팔트가 드러난다
	float worn = smoothstep(.62, .25, g + (big - .4) * .9 - .20 * exp(-rim * .35)); c = mix(c * (.72 + g * .75), road, clamp(worn * .85, 0.0, .9));
	c = mix(c, vec3(.80, .79, .74) * (.75 + g * .5), l * fade * (1.0 - worn * .5));
	ALBEDO = c * mix(1.0, .55, wet_k); ROUGHNESS = mix(.86, .25, wet_k); SPECULAR = .35; NORMAL_MAP = texture(tar_n, at * .22).rgb; NORMAL_MAP_DEPTH = .7;
	{ float sk_ = smoothstep(.0, .3, snow_k * 1.2 - sn_(wp.xz * 1.1) * .5 - sn_(wp.xz * 4.0) * .35 - .25 * in_); ALBEDO = mix(ALBEDO, snow_col(wp), sk_); ROUGHNESS = mix(ROUGHNESS, .85, sk_); }
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
