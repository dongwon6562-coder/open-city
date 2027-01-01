shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
#include "res://scripts/shade.gdshaderinc"
// 길에 칠한 선. 땅과 겹쳐 깜박이지 않게 눈 쪽으로 아주 조금 당긴다
uniform sampler2D tex : filter_linear_mipmap;
varying float far; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); far = length(v.xyz); POSITION = PROJECTION_MATRIX * vec4(v.xyz * .996, 1.0); }
void fragment() { // 바퀴에 닳아 아스팔트가 비치고, 넓게는 자리마다 바랜 정도가 다르다
	float a = texture(tex, wp.xz * .37).g * .5 + texture(tex, wp.zx * 1.3).g * .5; float b = texture(tex, wp.xz * .043).r; float wear = smoothstep(.915, .85, a * .62 + b * .38) * .72 + .16;
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)) * (.42 + .42 * b), vec3(.052, .052, .055), wear); ROUGHNESS = .8; SPECULAR = .2;
	if (snow_k > .004) { float tr = track_o.z > .5 && max(abs(wp.x - track_o.x), abs(wp.z - track_o.y)) < 25.0 ? texture(track_map, wp.xz / 51.2).r : 0.0; float lim = road_lim(tex, wp.xz); if (smoothstep(.0, .28, snow_k * .95 * (1.0 - .75 * tr) * 1.25 - lim * .85) > .35) discard; }
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
