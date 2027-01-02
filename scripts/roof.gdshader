shader_type spatial;
render_mode cull_back;
// 옥상 바닥. COLOR: r 건물 번호, gb 크기/128m. UV: 모서리에서 잰 미터
#include "res://scripts/lamps.gdshaderinc"
#include "shade.gdshaderinc"
#include "roof.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(VERTEX); vec3 c = roof_at(COLOR.r, vec2(UV.x, 1.0 - UV.y), COLOR.gb * 128.0, dist); c *= mix(1.0, pow(texture(tex, wp.xz * .45).g / .787, 5.0), clamp(1.4 - dist / 60.0, 0.0, 1.0)); vec3 n = vec3(0.0, 1.0, 0.0); float pud = smoothstep(.60, .72, rn(wp.xz * .22)) * wet_k;
	ALBEDO = c * mix(1.0, .6, wet_k); ROUGHNESS = mix(.95, mix(.35, .08, pud), wet_k); SPECULAR = mix(.15, .55, wet_k); AO = mix(.35, 1.0, sky_vis(wp, n)); AO_LIGHT_AFFECT = .18;
	SNOWY(wp, 1.0)
	ALBEDO *= far_sun(wp, n, dist);
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
