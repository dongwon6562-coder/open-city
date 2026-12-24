shader_type spatial;
render_mode cull_back;
// 건물 벽. 유리 부분에는 안쪽에 진짜 깊이가 있는 방이 보이고, 비스듬히 보면 하늘과 거리가 비친다
#include "shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D tex_n : hint_normal, filter_linear_mipmap; uniform sampler2D tex_r : filter_linear_mipmap; uniform sampler2D tex_em : source_color, filter_linear_mipmap;
uniform vec2 cells = vec2(8.0, 8.0);     // 타일 한 장에 든 방의 수
uniform vec3 room = vec3(3.0, 3.25, 4.5); // 방 크기 m
uniform float spec = .5; uniform float shine = .55; uniform float lit = 1.0; uniform float em_min = 0.0; uniform vec3 glass_tint = vec3(1.0); uniform float store = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 base = texture(tex, UV).rgb; vec3 tint = pow(COLOR.rgb, vec3(2.2)); float rg = texture(tex_r, UV).g; float dist = length(VERTEX);
	float open = sky_vis(wp, wn);
	float pane = smoothstep(.5, .32, rg); float glass = pane * smoothstep(.004, .03, base.b - base.r) * smoothstep(.17, .10, base.r); // pane 유리(커튼 포함), glass 안이 들여다보이는 곳
	if (store > .5) { vec2 q = fract(UV * cells); float b5 = step(.5, abs(floor(mod(UV.x * cells.x, 8.0)) - 5.0)); glass = step(.032, q.x) * step(q.x, .64) * step(.26, q.y) * step(q.y, .82) * step(.008, abs(q.x - .345)) * b5; pane = max(pane * b5, glass); }
	if (store < .5) { vec3 soft = textureLod(tex, UV, 5.0).rgb; vec3 flat_ = mix(base, base * dot(soft, vec3(.33)) / max(dot(textureLod(tex, UV, 3.0).rgb, vec3(.33)), .02), .55); base = mix(flat_, base, pane); base = mix(base, vec3(dot(base, vec3(.3, .55, .15))), .16 * (1.0 - pane)); } // 벽의 얼룩을 누른다
	vec3 em = texture(tex_em, UV).rgb * (em_min + night_k * lit);
	vec3 c = base * mix(tint, vec3(1.0), pane * .7); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); vec3 gl = vec3(0.0);
	if (pane > .02) {
		vec2 g = UV * cells; vec2 id = floor(g); vec2 f = g - id; float rnd = h21(id + floor(wp.xz / 40.0));
		vec3 inner = base * .6 * (1.0 - night_k * .9); float on = step(.0005, dot(em, vec3(1.0)));
		if (dist < 130.0 * detail_k) { // 방: 벽 다섯 면을 광선으로 찾는다
			vec3 right = normalize((INV_VIEW_MATRIX * vec4(TANGENT, 0.0)).xyz); float dn = max(dot(v, wn), .05);
			vec3 d = vec3(-dot(v, right), -v.y, dn); vec3 o = vec3(f.x * room.x, (1.0 - f.y) * room.y, 0.0);
			vec3 q3 = vec3(abs(d.x) < .001 ? .001 : d.x, abs(d.y) < .001 ? .001 : d.y, d.z); vec3 t3 = vec3(((q3.x > 0.0 ? room.x : 0.0) - o.x) / q3.x, ((q3.y > 0.0 ? room.y : 0.0) - o.y) / q3.y, room.z / q3.z);
			float t = min(t3.x, min(t3.y, t3.z)); vec3 h = o + d * t; vec3 paint = mix(vec3(.62, .57, .49), vec3(.45, .52, .55), rnd) * (.75 + .35 * h21(id + 3.7));
			vec3 k = paint; float fall = 1.0;
			if (t == t3.z) { // 안쪽 벽: 문, 액자, 책장
				vec2 q = h.xy; float dr = step(abs(q.x - room.x * (.25 + .5 * rnd)), .45) * step(q.y, 2.1); k = mix(k, vec3(.23, .15, .10), dr);
				float pic = step(abs(q.x - room.x * (.78 - .5 * rnd)), .5) * step(abs(q.y - 1.7), .33); k = mix(k, vec3(h21(id + 1.0), h21(id + 2.0), h21(id + 5.0)) * .5, pic * step(.35, h21(id + 9.0)));
				if (store > .5) { // 선반에 놓인 물건
					vec2 sh = vec2(q.x * 6.0, q.y * 2.6), sc = floor(sh), sf = fract(sh); float tone = h21(sc + id * 7.0), hue = h21(sc * 1.3 + 9.0); vec3 item = mix(mix(vec3(.55, .16, .10), vec3(.70, .52, .22), hue), mix(vec3(.12, .28, .30), vec3(.62, .60, .55), hue), step(.5, h21(sc + 5.1))) * (.35 + .65 * tone);
					k = mix(vec3(.09, .07, .055), item, step(.08, sf.x) * step(sf.x, .9) * step(.12, sf.y) * step(sf.y, .45 + .45 * tone) * step(q.y, 2.5) * step(.12, tone)); }
				fall = .75;
			} else if (t == t3.y) { k = q3.y > 0.0 ? vec3(.72, .70, .66) : mix(vec3(.24, .16, .10), vec3(.28, .28, .27), step(.5, rnd)); fall = q3.y > 0.0 ? 1.0 : .7; float tube = step(abs(h.x - room.x * .5), .55) * step(abs(h.z - 2.2), .16) * step(0.0, q3.y); k = mix(k, vec3(3.0) * on * night_k + vec3(.8), tube); }
			if (store > .5 && t == t3.x) { vec2 sh = vec2(h.z * 5.0, h.y * 2.6), sf = fract(sh); float tone = h21(floor(sh) + id * 3.0); k = mix(vec3(.12, .09, .07), mix(vec3(.50, .20, .14), vec3(.20, .36, .38), h21(floor(sh) + 2.0)) * (.4 + .6 * tone), step(.1, sf.x) * step(.12, sf.y) * step(sf.y, .4 + .45 * tone) * step(h.y, 2.5)); fall = .8; }
			float sofa = step(h.y, .85) * step(1.6, h.z) * step(abs(h.x - room.x * .55), .9) * step(t3.y, 90.0); k = mix(k, k * .45, sofa * (1.0 - store)); // 가구 그림자
			if (store > .5) { // 창가 진열대: 1m 안쪽에 선 물건들
				float tz = .9 / d.z; vec3 q = o + d * tz; float cx = floor(q.x / .55); float hh = .75 + .25 * step(.4, h21(vec2(cx, id.x))) + .95 * h21(vec2(cx * 1.7, id.x + 3.0)); float px = abs(fract(q.x / .55) - .5); float body = step(px, .16 + .2 * h21(vec2(cx, 8.0))) * step(q.y, hh);
				if (q.x > 0.0 && q.x < room.x && (body > .5 || q.y < .72)) { k = q.y < .72 ? vec3(.20, .13, .08) : mix(vec3(h21(vec2(cx, id.x + 1.0)), h21(vec2(cx, id.x + 2.0)), h21(vec2(cx, id.x + 6.0))), vec3(.5, .42, .34), .6) * .75; fall = .9 - px * .8; h = q; }
			}
			float day = (1.0 - night_k) * exp(-h.z * .45) * open * .3; inner = k * fall * (sky_hor * .75 + .12) * (day + .02);
			vec3 lamp = mix(vec3(1.0, .74, .44), vec3(.82, .92, 1.0), step(.72, h21(id + 11.0))); gl = k * fall * lamp * on * lit * night_k * (.95 + .5 * h21(id + 6.0)) * mix(1.0, .55, h.z / room.z);
			if (store > .5) gl += k * fall * vec3(1.0, .88, .68) * (.10 * (1.0 - night_k) + .55 * night_k) * mix(1.15, .55, h.z / room.z);
			float far = smoothstep(80.0, 130.0, dist / max(detail_k, .01)); gl = mix(gl, em, far); inner = mix(inner, base * .6 * (1.0 - night_k * .9), far);
		} else gl = em;
		vec3 n = normalize(wn + (h21(id * 1.7) - .5) * .05 * vec3(1.0, .6, 1.0) + (h21(id * 2.3 + 4.0) - .5) * .05 * vec3(-1.0, .3, 1.0)); // 유리마다 살짝 다른 기울기
		float fr = mix(.07, 1.0, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0)) * shine * 1.5; fr = min(fr, .92);
		vec3 refl = env_at(reflect(-v, n), wp, open, 1.0 + dist * .01);
		fr *= pane; gl = (gl + inner * glass_tint) * glass * (1.0 - fr) + refl * fr; c *= (1.0 - glass) * (1.0 - fr); em *= (1.0 - glass) * (1.0 - fr);
	}
	c *= mix(1.0, .72, wet_k * (1.0 - pane) * .6);
	ALBEDO = c; EMISSION = em + gl; ROUGHNESS = mix(max(rg, .55), .14, pane); SPECULAR = spec * mix(.35, 1.0, pane); AO = mix(.25, 1.0, open); AO_LIGHT_AFFECT = .18;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - pane;
}
