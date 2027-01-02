shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 공장, 부두, 주유소: UV는 미터(높이 = 1 - UV.y), 색의 투명도 칸 = (재질 번호 + 낡은 정도) / 8. 재질은 tools/yard.py
#include "shade.gdshaderinc"
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D conc : source_color, filter_linear_mipmap;
const float SIZE_[8] = { 2.0, 1.8, 1.94, 2.0, 2.2, 2.6, 1.5, 1.4 };
varying vec3 wp; varying vec3 wn; varying flat float lay_; varying flat float age;
float nz(float x) { return clamp((x - .787) * 4.2 + .5, 0.0, 1.0); } // 콘크리트 사진을 고른 얼룩으로
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); lay_ = floor(COLOR.a * 8.0); age = fract(COLOR.a * 8.0); }
void fragment() {
	vec3 n = normalize(wn); int k = int(clamp(lay_, 0.0, 7.0)); float hy = 1.0 - UV.y; float side = 1.0 - smoothstep(.3, .6, abs(n.y)); float dist = length(VERTEX); vec2 q = UV / SIZE_[k];
	vec3 c = texture(tex, vec3(q, lay_)).rgb; vec3 m = texture(tex_n, vec3(q, lay_)).rgb; vec3 tint = pow(COLOR.rgb, vec3(2.2)); bool metal = k != 5 && k != 6;
	float big = nz(texture(conc, UV * .021 + tint.rg).r), mid = nz(texture(conc, UV * .13 + tint.gb).r), fine = nz(texture(conc, UV * .9).r); float v = clamp(big * .6 + mid * .4, 0.0, 1.0); // 넓은 얼룩
	c *= k == 4 ? vec3(1.0) : k == 6 ? tint * 1.7 : tint * 2.6; float rough = m.b; float rust = 0.0; float drip = 0.0; float thin = clamp(1.6 - dist / 70.0, 0.0, 1.0);
	for (int i = 0; i < 2; i++) { // 이음매와 지붕 끝에서 흘러내린 자국. 멀면 넓은 얼룩만 남는다
		float w_ = i == 0 ? .42 : .97; float cell = floor(UV.x / w_ + float(i) * .37); float fx = fract(UV.x / w_ + float(i) * .37) - .5; float s_ = i == 0 ? 2.4 : 3.6; float row = floor(hy / s_ + h21(vec2(cell, 4.0)) * .3); float below = 1.0 - fract(hy / s_ + h21(vec2(cell, 4.0)) * .3); float r = h21(vec2(cell, row + float(i) * 17.0));
		drip = max(drip, step(1.0 - .20 - .45 * age, r) * smoothstep(.12 + .3 * r, .0, abs(fx + (mid - .5) * .25)) * smoothstep(.25 + .7 * h21(vec2(cell, row + 5.0)), .0, below) * (.45 + .55 * mid)); }
	drip *= side * mix(.35, 1.0, thin); float foot = smoothstep(.9 + .8 * mid, .0, hy) * side;
	if (metal && k != 4) { // 녹: 밑동, 흐른 자국, 칠이 뜬 자리
		float spot = smoothstep(1.10 - .46 * age, 1.34 - .46 * age, v * .85 + fine * .42); rust = clamp(max(spot * .95, max(drip * (.25 + age), foot * (age * 1.1 - .22) * (.4 + mid))), 0.0, 1.0);
		vec3 rc = texture(tex, vec3(UV / 2.2, 4.0)).rgb * mix(vec3(1.0, .82, .66), vec3(.62, .48, .42), mid); float edge = smoothstep(.0, .35, rust) * (1.0 - smoothstep(.35, .8, rust)); c = mix(c, rc, smoothstep(.10, .75, rust) * .88) * (1.0 - .18 * edge); rough = mix(rough, .92, rust);
		c = mix(c, vec3(dot(c, vec3(.3, .6, .1))) * vec3(1.02, 1.0, .95), .28 * v * (1.0 - rust)); // 햇볕에 바랜 칠
	} else if (k == 5) { // 타설 이음매와 검은 물때
		vec2 pc = vec2(UV.x / 3.0, hy / 2.6); vec2 e = abs(fract(pc) - .5); float line = max(smoothstep(.4935, .4975, e.x), smoothstep(.492, .4975, e.y)) * side; c *= mix(1.0, .90 + .2 * h21(floor(pc) + tint.rb), side); c *= 1.0 - .55 * line * clamp(1.8 - dist / 60.0, .25, 1.0); c *= 1.0 - (.30 + .4 * age) * drip; }
	else c *= 1.0 - .35 * drip;
	c *= mix(vec3(1.0), vec3(.60, .55, .48), foot * .75) * (.80 + .34 * v); float w = wet_k * clamp(n.y, 0.0, 1.0);
	ALBEDO = min(c, vec3(.85)) * mix(1.0, .62, w); ROUGHNESS = mix(clamp(rough + .08, .32, 1.0), .28, w); SPECULAR = metal ? mix(.5, .15, rust) : .2; AO = mix(.3, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .18;
	NORMAL_MAP = vec3(m.rg, 1.0); NORMAL_MAP_DEPTH = 1.3 * clamp(1.5 - dist / 50.0, 0.0, 1.0);
	SNOWY(wp, n.y)
	ALBEDO *= far_sun(wp, normalize(n), length(VERTEX));
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
