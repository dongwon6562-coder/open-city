shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 집의 벽, 지붕, 마루: 색의 투명도 칸에 재질 번호가 들어 있다(tools/plants.py home). 돌아앉은 집도 면을 따라 결이 눕는다
#include "shade.gdshaderinc"
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
const float SIZE_[8] = { 1.3, 2.2, 2.4, 1.4, 2.0, 2.0, 1.8, 1.6 };
varying vec3 wp; varying vec3 wn; varying flat float lay_;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); lay_ = floor(COLOR.a * 8.0); }
void fragment() {
	vec3 n = normalize(wn); vec3 u = abs(n.y) > .97 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(n.z, 0.0, -n.x)); vec3 v = cross(n, u); int k = int(clamp(lay_, 0.0, 7.0)); vec2 q = vec2(dot(wp, u), -dot(wp, v)) / SIZE_[k];
	vec3 c = texture(tex, vec3(q, lay_)).rgb; vec3 m = texture(tex_n, vec3(q, lay_)).rgb; vec3 tint = pow(COLOR.rgb, vec3(2.2)); c = c * tint * (k == 3 || k == 4 ? 1.0 : 1.95); float stain = h21(floor(vec2(dot(wp, u) * 3.0, 1.0))); c *= .94 + .08 * stain;
	if (k == 1 && tint.r > tint.b * 2.2) { // 짚더미: 둥글게 감긴 지푸라기 결
		vec2 h = vec2(dot(wp, u), dot(wp, v)); float a0 = h21(floor(h * vec2(9.0, 160.0) + h21(floor(vec2(h.y * 160.0, 3.0))) * 7.0)), a1 = h21(floor(h.yx * vec2(14.0, 210.0) + 5.0)), far = clamp(1.6 - length(VERTEX) / 14.0, 0.0, 1.0);
		c = vec3(.50, .36, .155) * (1.0 + (a0 - .5) * .75 * far + (a1 - .5) * .35 * far) * mix(.92, 1.05, h21(floor(h * 2.3))); c *= 1.0 - .3 * step(.92, a1) * far; m = vec3(.5 + (a0 - .5) * .5, .5 + (a1 - .5) * .5, .95);
	}
	float dist = length(VERTEX); vec2 b = (m.rg * 2.0 - 1.0) * clamp(1.4 - dist / 45.0, 0.0, 1.0); float up = clamp(n.y, 0.0, 1.0); n = normalize(n + (u * b.x + v * b.y) * .9);
	ALBEDO = min(c, vec3(.92)) * mix(1.0, .62, wet_k * up); ROUGHNESS = mix(clamp(m.b + .1, .3, 1.0), .3, wet_k * up); SPECULAR = k == 6 ? .5 : .22; AO = mix(.3, 1.0, sky_vis(wp, wn)); AO_LIGHT_AFFECT = .18; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	SNOWY(wp, wn.y)
	ALBEDO *= far_sun(wp, normalize(n), length(VERTEX));
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
