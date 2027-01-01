shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 머리카락: 가닥 그림에 머리색을 입히고, 결을 따라 두 줄의 윤기를 얹는다. UV2.x = 그림 층
uniform sampler2DArray hair_t : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://scripts/strand.gdshaderinc"
instance uniform vec4 hairc : source_color, instance_index(5) = vec4(.1, .08, .07, 1.0);
instance uniform vec4 sway : instance_index(6) = vec4(0.0); // 머리카락 끝이 쏠리는 쪽(머리 기준), 끝의 높이
varying flat float layer; varying float edge;
varying float occ; varying vec3 hp; // 머리 기준 자리
float hh(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * (3.0 - 2.0 * f); return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y); }
// 카드 한 장마다 빛이 다르면 머리가 얼룩지므로, 법선을 머리통의 둥근 면 쪽으로 모은다
void vertex() { hp = VERTEX; NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0.0, min(VERTEX.y - .001, .05), -.01)), .8)); layer = floor(UV2.x + .5); edge = clamp((UV2.x - layer) * 2.5, 0.0, 1.0); occ = UV2.y; float w = smoothstep(.06, -.28, VERTEX.y); VERTEX += sway.xyz * w * w; }
void fragment() { vec4 t = texture(hair_t, vec3(UV, layer));
	if (layer > 2.5 && layer < 7.5 && abs(layer - 4.0) > .5) { // 짧은 머리: 얼굴을 두른 가장자리는 그림이 흐려 모자처럼 끊긴다. 얼굴 가운데에서 바깥으로 뻗는 가닥을 더하고 끝을 성기게
		vec3 d = hp - vec3(0.0, .045, .02); vec2 q = vec2(atan(d.x, max(d.z, -.02) + .03), atan(d.y, length(d.xz))); float r = length(q), an = atan(q.x, q.y + .12 * r * r); vec2 g = vec2(an * 85.0 + sin(r * 21.0 + an * 9.0) * .5, r * 7.0);
		float px = length(fwidth(g)), e = textureLod(hair_t, vec3(UV, layer), 5.0).a * (1.0 - .62 * edge), fr = smoothstep(-.02, .03, hp.z), det = clamp(1.6 - px * 1.1, 0.0, 1.0), det2 = clamp(1.6 - px * 3.0, 0.0, 1.0); float s = .5 + (vn(g) - .5) * .55 * det + (vn(g * vec2(2.9, 1.9) + 31.0) - .5) * .6 * det2, rim = smoothstep(1.0, .80, e) * fr;
		t.r = mix(t.r, .5 * (.25 + 1.5 * s), rim * .8); float cut = .36 + .40 * (1.0 - s); if (layer < 3.5) cut = .34 + .55 * smoothstep(.25, .85, vn(vec2(an * 30.0 + r * 3.0, 2.0)) * .6 + (1.0 - s) * .5); // 앞머리를 내린 머리: 굵은 다발로 갈라진다
		t.a *= 1.0 - fr * det * (layer < 3.5 ? smoothstep(.106, .095, hp.y) : 1.0) * smoothstep(.10, -.02, e - cut); }
	if (layer > 17.5) { float h = smoothstep(.0, .35, UV.y); t.r *= (.66 + .62 * edge) * mix(.62, 1.0, h); } // 다발: 저마다 밝기가 다르고 뿌리는 그늘진다
	sa = vec2(t.r * 2.0, occ); strand(t, hairc.rgb, occ, UV, FRONT_FACING, FRAGCOORD.xy, ALBEDO, ALPHA); ALPHA_SCISSOR_THRESHOLD = .5; ROUGHNESS = .9; SPECULAR = .1; AO = occ; if (!FRONT_FACING) NORMAL = -NORMAL; if (abs(layer - 1.0) > .5) NORMAL = normalize(NORMAL + normalize((VIEW_MATRIX * vec4(.25, 1.0, .1, 0.0)).xyz) * clamp(t.r * 2.0 - 1.0, -.8, .8) * .55); // 가닥마다 눕는 각이 달라 빛의 띠가 갈라진다
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
