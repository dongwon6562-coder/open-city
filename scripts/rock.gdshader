shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 바위, 그루터기, 쓰러진 통나무: 실물 스캔. 가까이서는 바위 사진의 잔결을 얹는다
#include "shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform sampler2DArray land_n : filter_linear_mipmap, repeat_enable;
varying vec3 wp; varying vec3 wn; varying flat float moss;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); moss = INSTANCE_CUSTOM.x; }
void fragment() {
	vec3 t = texture(tex, UV).rgb * pow(COLOR.rgb, vec3(2.2)) * 1.25; vec3 n = normalize(wn); vec2 u = abs(n.y) > .6 ? wp.xz : abs(n.x) > abs(n.z) ? wp.zy : wp.xy; vec3 d = texture(land_n, vec3(u * .9, 4.0)).rgb; t *= .72 + .5 * d.b; vec2 b = (d.rg * 2.0 - 1.0) * .9 * clamp(1.3 - length(VERTEX) / 30.0, 0.0, 1.0); vec3 up = abs(n.y) > .6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0); vec3 sd = normalize(cross(up, n)); n = normalize(n + sd * b.x + cross(n, sd) * b.y);
	float ms = moss * smoothstep(.25, .75, wn.y * .8 + d.b * .5 - .25 + sin(wp.x * 3.1 + sin(wp.z * 2.3)) * .12); t = mix(t, vec3(.030, .042, .011) * (.35 + 1.2 * d.b), ms * .85); // 그늘진 숲의 바위와 통나무 위에는 이끼
	float open = sky_vis(wp, vec3(0.0)); ALBEDO = t; ROUGHNESS = mix(.9, .45, wet_k * .8); SPECULAR = .25; AO = mix(.35, 1.0, open) * COLOR.a; AO_LIGHT_AFFECT = .2; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	SNOWY(wp, n.y)
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
