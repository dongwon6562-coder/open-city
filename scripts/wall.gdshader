shader_type spatial;
render_mode cull_back;
#include "res://scripts/lamps.gdshaderinc"
// 건물 벽. 창 그림 위에 실제 벽돌과 돌 사진을 실물 크기로 입히고, 창은 벽 안쪽으로 들어가 있으며 그 안에 진짜 방이 보인다
#include "shade.gdshaderinc"
#include "room.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap; uniform sampler2D tex_r : filter_linear_mipmap; uniform sampler2D tex_em : source_color, filter_linear_mipmap; // tex_r: R 사진을 입힐 벽, G 거칠기, B 창이 뚫린 자리
uniform sampler2DArray walls : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray walls_n : filter_linear_mipmap, repeat_enable; uniform vec4 wall_m[8]; // x: 사진 한 장의 미터, yzw: 평균 색(멀리서)
uniform vec2 cells = vec2(8.0, 8.0);      // 타일 한 장에 든 방의 수
uniform vec2 tile = vec2(24.0, 26.0);     // 타일 한 장의 미터
uniform float spec = .5; uniform float shine = .55; uniform float lit = 1.0; uniform vec3 glass_tint = vec3(1.0); uniform float reveal = .28; uniform float rooms0 = 5.0; uniform float rooms_n = 4.0;
varying vec3 wp; varying vec3 wn; varying flat float mat_;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); mat_ = floor(COLOR.a * 255.0 + .5) - 200.0; if (mat_ < 0.0 || mat_ > 7.5) { mat_ = 6.0; } }
void fragment() {
	float dist = length(VERTEX); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 along = vec3(wn.z, 0.0, -wn.x); float dn = max(dot(v, wn), .05);
	vec3 d = vec3(-dot(v, along), v.y, dn); vec2 uv = UV; vec2 gx = dFdx(UV), gy = dFdy(UV); float side = 0.0;
	if (dist < 90.0 * detail_k) { // 창이 벽보다 안쪽에 있다: 시선을 따라 들어가 창틀에 닿는지, 옆면에 닿는지
		vec2 u2 = UV + clamp(d.xy / dn, -2.5, 2.5) * reveal / tile; float in0 = textureGrad(tex_r, UV, gx, gy).b;
		if (in0 > .5) { float in1 = textureGrad(tex_r, u2, gx, gy).b; side = (1.0 - smoothstep(.35, .65, in1)); uv = u2; }
	}
	float cast = 1.0, ns = dot(sun_dir, wn); // 창틀이 해의 반대쪽으로 유리와 옆면에 드리운 그림자
	float soot = 0.0, lint = 1.0; // 창턱 아래로 흘러내린 때, 창 위쪽 인방이 드리운 그늘
	if (dist < 160.0 * detail_k) {
		float inw = textureGrad(tex_r, UV, gx, gy).b, u1 = textureGrad(tex_r, UV - vec2(0.0, .20 / tile.y), gx, gy).b, u3 = textureGrad(tex_r, UV - vec2(0.0, .75 / tile.y), gx, gy).b; float fd = smoothstep(160.0, 90.0, dist / max(detail_k, .01));
		lint = mix(1.0, mix(.62, 1.0, u1), inw * fd); if (inw > .5 && ns > .03) { vec2 st = vec2(dot(sun_dir, along), -sun_dir.y) / ns; cast = mix(1.0, smoothstep(.3, .7, textureGrad(tex_r, uv + clamp(st, -5.0, 5.0) * reveal * (1.0 - side * .5) / tile, gx, gy).b), fd); } soot = (1.0 - inw) * max(u1, u3 * .6) * fd;
	}
	vec3 base = textureGrad(tex, uv, gx, gy).rgb; vec3 rr = textureGrad(tex_r, uv, gx, gy).rgb; float rg = rr.g; vec3 tint = pow(COLOR.rgb, vec3(2.2)); float open = sky_vis(wp, wn);
	float pane = smoothstep(.5, .32, rg) * (1.0 - side); float glass = pane * smoothstep(.004, .03, base.b - base.r) * smoothstep(.17, .10, base.r); // pane 유리(커튼 포함), glass 안이 들여다보이는 곳
	int k = int(mat_ + .5); vec4 wm = wall_m[k]; float far = smoothstep(70.0, 190.0, dist); vec2 w2 = vec2(dot(wp, along), -wp.y) / wm.x; float photo = max(rr.r, side);
	vec3 brick = mix(texture(walls, vec3(w2, mat_)).rgb, wm.yzw, far * .8); vec3 bn = texture(walls_n, vec3(w2, mat_)).rgb;
	float tl = dot(tint, vec3(.3, .55, .15)); vec3 hue = mix(vec3(1.0), tint / max(tl, .02), .38) * mix(1.0, clamp(tl / .42, .55, 1.45), .55); // 건물마다 조금씩 다른 색
	vec3 stain = mix(base / .47, vec3(.42), side); // .72의 선형 값
	vec3 c = mix(base * mix(tint, vec3(dot(tint, vec3(.33))), .35) * 1.15, brick * hue * stain, photo); c = mix(c, base, pane * .8); vec3 em = textureGrad(tex_em, uv, gx, gy).rgb * night_k * lit * (1.0 - side); vec3 gl = vec3(0.0);
	float streak = texture(walls, vec3(w2.x * 2.3 + .37, w2.y * .06, 6.0)).g / max(wall_m[6].z, .05); float low = smoothstep(4.5, .2, wp.y - texture(shade_map, (wp.xz / 2.5 + 600.5) / 1201.0).g * 127.5);
	c *= 1.0 - (1.0 - pane) * clamp(soot * smoothstep(.75, 1.25, streak) * .42 + low * .16 * streak, 0.0, .6); c *= lint * mix(.40, 1.0, cast);
	if (pane > .02) {
		vec2 g = uv * cells; vec2 id = floor(g); vec2 f = g - id; float rnd = h21(id + floor(wp.xz / 40.0)); vec3 inner = base * .5 * (1.0 - night_k * .9); float on = step(.0005, dot(em, vec3(1.0)));
		if (dist < 130.0 * detail_k) {
			float dp; vec3 rm = room_at(f, vec3(tile / cells, 4.6), d, rooms0 + floor(rnd * rooms_n * .999), h21(id + 3.3), clamp(log2(dist * .12), .5, 5.0), dp);
			float fl = smoothstep(80.0, 130.0, dist / max(detail_k, .01)); inner = mix(rm * (sky_hor * .5 + .1) * (1.0 - night_k) * mix(.55, .22, dp) * mix(.45, 1.0, open), inner, fl);
			vec3 lamp = mix(vec3(1.0, .78, .52), vec3(.86, .94, 1.0), step(.72, h21(id + 11.0))); gl = mix(rm * lamp * on * lit * night_k * (.9 + .6 * h21(id + 6.0)), em, fl);
		} else gl = em;
		vec3 n = normalize(wn + (h21(id * 1.7) - .5) * .05 * vec3(1.0, .6, 1.0) + (h21(id * 2.3 + 4.0) - .5) * .05 * vec3(-1.0, .3, 1.0)); // 유리마다 살짝 다른 기울기
		float fr = min(mix(.09, 1.0, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0)) * shine * 1.5, .92) * pane; vec3 refl = env_at(reflect(-v, n), wp, open, 1.0 + dist * .01);
		gl = ((gl + inner * glass_tint) * glass * (1.0 - fr) + refl * fr) * mix(1.0, lint, 1.0 - night_k * .6) * mix(.62, 1.0, cast); c *= (1.0 - glass) * (1.0 - fr); em *= (1.0 - glass) * (1.0 - fr);
	}
	c *= mix(1.0, .72, wet_k * (1.0 - pane) * .6);
	ALBEDO = c; EMISSION = em + gl; ROUGHNESS = mix(mix(max(rg, .55), bn.b, photo), .14, pane); SPECULAR = spec * mix(.35, 1.0, pane); AO = mix(.25, 1.0, open) * (1.0 - side * .45); AO_LIGHT_AFFECT = .18;
	vec3 nm = textureGrad(tex_n, uv, gx, gy).rgb; nm.xy += (bn.xy - .5) * photo * (1.0 - far); NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 1.0 - pane;
	ALBEDO *= far_sun(wp, normalize(wn), length(VERTEX));
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
