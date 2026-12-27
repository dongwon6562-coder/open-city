shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 집의 창유리: 안에 방 사진과 커튼이 보이고 하늘이 비친다. COLOR.r = 창마다 다른 수, g와 b = 폭과 높이(4m = 1), a가 0이면 살 없는 통유리
#include "shade.gdshaderinc"
#include "room.gdshaderinc"
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 al = vec3(wn.z, 0.0, -wn.x); vec3 d = vec3(-dot(v, al), v.y, max(dot(v, wn), .06)); float r = COLOR.r; vec2 sz = max(COLOR.gb * 4.0, vec2(.1)); vec2 f = UV; float dist = length(VERTEX); float dp; float open = sky_vis(wp, wn);
	float on = step(.5, fract(r * 7.13)); vec3 rm = room_at((f * sz + vec2(1.0, .5)) / (sz + vec2(2.0, 1.4)), vec3(sz.x + 2.0, sz.y + 1.4, 4.5), d, 5.0 + floor(fract(r * 3.7) * 3.999), step(.5, fract(r * 11.3)), clamp(log2(dist * .16), 0.0, 5.0), dp);
	vec3 c = rm * ((sky_hor * .30 + .03) * mix(.9, .3, dp) * (1.0 - night_k) + vec3(1.15, .85, .55) * on * night_k);
	float w = .16 + .2 * fract(r * 5.1); float cur = max(smoothstep(w, w - .02, f.x), smoothstep(1.0 - w, 1.0 - w + .02, f.x)); float bl = step(.62, fract(r * 9.7)) * step(f.y, .2 + .35 * fract(r * 13.0)); float fold = .72 + .28 * sin(f.x * sz.x * 46.0); vec3 cloth = mix(vec3(.62, .60, .55), vec3(.46, .50, .54), step(.5, fract(r * 17.0))) * mix(fold, .85 + .15 * step(.2, fract(f.y * sz.y * 14.0)), bl);
	c = mix(c, cloth * (sky_hor * .32 * (1.0 - night_k) + vec3(.9, .62, .34) * on * night_k * .8), max(cur, bl) * .94);
	float fr = min(.07 + pow(1.0 - clamp(dot(wn, v), 0.0, 1.0), 4.0), .85); vec3 rf = env_at(reflect(-v, normalize(wn + al * (r - .5) * .03)), wp, max(open, .75), 1.5); c = mix(c, rf, fr);
	vec2 e = f * sz; float bar = COLOR.a < .5 ? 0.0 : max(step(abs(e.y - sz.y * .5), .035), step(abs(fract(f.x * max(1.0, floor(sz.x / .75 + .5)) + .5) - .5) * sz.x / max(1.0, floor(sz.x / .75 + .5)), .014) * step(.05, f.x) * step(f.x, .95));
	ALBEDO = vec3(.78, .77, .73) * bar; EMISSION = c * (1.0 - bar); ROUGHNESS = .5; SPECULAR = .2 * bar; AO = mix(.3, 1.0, open);
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
