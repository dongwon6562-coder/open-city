shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 처마, 기둥, 지붕처럼 무늬만 있는 것. 콘크리트 결을 세상 좌표로 입히고 하늘이 보이는 만큼만 밝다
#include "shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float scale = .3; uniform float mapped = 0.0; uniform float rough = 1.0; uniform float spec = .1; uniform float wetness = .7;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), a = abs(n); vec2 q = mapped > .5 ? UV : (a.y > .6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy)) * scale;
	vec3 c = texture(tex, q).rgb * pow(COLOR.rgb, vec3(2.2)); float up = clamp(n.y, 0.0, 1.0); float w = wet_k * up * wetness;
	if (a.y < .5) c *= .82 + .18 * texture(tex, vec2(wp.x + wp.z, wp.y * .12) * .35).r * 1.6; // 흘러내린 물 자국
	ALBEDO = c * mix(1.0, .6, w); ROUGHNESS = mix(rough, .25, w); SPECULAR = mix(spec, .6, w); AO = mix(.25, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .18;
	SNOWY(wp, n.y)
	ALBEDO *= far_sun(wp, n, length(VERTEX));
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
