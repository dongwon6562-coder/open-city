shader_type spatial;
// 바다: 바람 물결 세 겹, 비스듬히 볼수록 하늘과 도시가 비치고, 물가는 얕게 비치다가 거품이 드나든다. 배 안쪽에는 물을 그리지 않는다
render_mode cull_back, ambient_light_disabled;
#include "res://scripts/shade.gdshaderinc"
global uniform float rain_k;
uniform sampler2D wave : filter_linear_mipmap_anisotropic, repeat_enable; // RG 기울기 B 높이 A 거품
uniform sampler2D bed : filter_linear, repeat_disable; // 바닥 높이(m)
uniform vec4 area; // 바닥 그림의 왼쪽 위와 크기
uniform vec4 boat[3]; // x, z, sin, cos
uniform vec2 hull[3]; // 반폭, 길이 (0이면 없음)
uniform vec4 ring[10]; uniform int rings = 0; // 헤엄치는 사람이 낸 물결: x, z, 지난 시간, 세기
varying highp vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	for (int i = 0; i < 3; i++) if (hull[i].x > 0.0) {
		vec2 d = at - boat[i].xy; float z = d.x * boat[i].z + d.y * boat[i].w; float x = abs(d.x * boat[i].w - d.y * boat[i].z); float L = hull[i].y;
		float k = clamp((z - .1 * L) / (.42 * L), 0.0, 1.0); if (z > -.465 * L && x < hull[i].x * (1.0 - k * k) && k < 1.0) discard;
	}
	float dist = length(VERTEX); vec3 wp = vec3(at.x, -.4, at.y); vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float dep = -.4 - texture(bed, (at - area.xy) / area.zw).r; if (at.x < area.x || at.y < area.y || at.x > area.x + area.z || at.y > area.y + area.w) dep = 20.0;
	float calm = mix(.45, 1.0, smoothstep(.3, 7.0, dep)) * (1.0 + rain_k * .5);
	vec4 a = texture(wave, at / 41.0 + TIME * vec2(.017, .011)); vec4 b = texture(wave, vec2(at.x * .8 - at.y * .6, at.x * .6 + at.y * .8) / 13.0 + TIME * vec2(-.021, .034)); vec4 e = texture(wave, vec2(at.x * .6 + at.y * .8, at.y * .6 - at.x * .8) / 230.0 + TIME * vec2(.004, .003));
	vec2 s = ((a.rg - .5) * 1.0 + (b.rg - .5) * .75 * smoothstep(160.0, 20.0, dist) + (e.rg - .5) * .8) * calm * 1.15;
	float hi = smoothstep(260.0, 1100.0, dist); if (hi > .01) { vec2 w1 = texture(wave, vec2(at.x * .36 - at.y * .93, at.x * .93 + at.y * .36) / 613.0 + TIME * .0016).rg - .5, w2 = texture(wave, vec2(at.x * .87 + at.y * .5, at.y * .87 - at.x * .5) / 97.0 + TIME * vec2(.008, -.005)).rg - .5; s = mix(s, (w1 * .55 + w2 * .55) * calm, hi); } // 높은 데서 같은 물결이 되풀이되어 얼룩지지 않게
	float froth = 0.0; if (dist < 70.0) for (int i = 0; i < rings; i++) { vec2 q = at - ring[i].xy; float l = length(q), g = ring[i].z, r0 = .25 + g * 1.15; if (l > r0 + 1.3) continue; float fade = ring[i].w * exp(-g * 1.1) * smoothstep(3.2, 2.4, g); s += q / max(l, .05) * sin((l - r0) * 11.0) * exp(-pow((l - r0) / (.28 + g * .22), 2.0)) * fade * 1.5; froth += smoothstep(.55 + g * .5, .1, l) * fade * smoothstep(1.7, .1, g); }
	float flat_ = smoothstep(30.0, 900.0, dist); vec3 n = normalize(vec3(-s.x * mix(1.0, .55, flat_), 1.0, -s.y * mix(1.0, .55, flat_)));
	float nv = clamp(dot(n, v), 0.0, 1.0); float F = .02 + .98 * pow(1.0 - nv, 5.0) * mix(1.0, .62, flat_); // 먼 바다는 물결이 서 있어 거울처럼 되지 않는다
	vec3 r = reflect(-v, n); r.y = abs(r.y) + .02; r = normalize(r); float el = r.y / max(length(r.xz), .001); vec3 sky = mix(sky_hor, sky_top, 1.0 - exp(-r.y * 3.4));
	if (detail_k > .5 && dist < 1400.0 && el < 1.6) { // 되비친 빛을 따라가 물가 건물에 닿는 곳을 찾는다
		vec2 h = normalize(r.xz); float t = 14.0; float hit = 0.0; vec4 sm = vec4(0.0);
		for (int i = 0; i < 9; i++) { vec2 q = at + h * t; if (max(abs(q.x), abs(q.y)) > 1490.0) break; sm = textureLod(shade_map, (q / 2.5 + 600.5) / 1201.0, 0.0); float over = sm.b * 255.0 - t * el; if (over > 0.0 && sm.b * 255.0 > sm.g * 127.5 + 3.0) { hit = smoothstep(0.0, 5.0, over); break; } t *= 1.62; }
		if (hit > 0.0) { vec2 q = at + h * t; float y = t * el; float id = floor((abs(h.x) > abs(h.y) ? q.y : q.x) / 7.0); float w = h21(vec2(id, floor(y / 9.0))); vec3 lamp = mix(vec3(1.0, .70, .36), mix(vec3(.55, .8, 1.0), vec3(1.0, .3, .4), step(.6, h21(vec2(id, 4.0)))), step(.80, h21(vec2(id, 9.0))));
			sky = mix(sky, mix(sky_hor * mix(vec3(.20, .19, .18), vec3(.34, .33, .32), w), vec3(.008, .009, .014) + lamp * (step(.70, w) * w * .30 + smoothstep(12.0, 0.0, y) * .32), night_k), hit); }
	}
	float lum = dot(sky_hor, vec3(.33)); float sh = exp(-max(dep, 0.0) * .55); vec3 body = mix(vec3(.008, .026, .033), vec3(.075, .105, .085), sh); body = mix(vec3(.128, .112, .088), body, smoothstep(-.02, .55, dep)); F *= smoothstep(-.05, .30, dep) * .85 + .15; body += vec3(.006, .022, .020) * clamp((a.b - .5) * 1.6, 0.0, 1.0) * (1.0 - flat_);
	// 물거품: 물가에서 밀려왔다 빠지는 띠, 바람이 센 날의 흰 물마루
	float sw = sin(TIME * .55 + texture(wave, at / 90.0).b * 9.0) * .5 + .5; float fr = .10 + sw * .42; float f2 = .95 + sin(TIME * .55 + texture(wave, at / 70.0).b * 8.0 + 2.0) * .28; float line = exp(-pow((dep - fr) / .045, 2.0)) + exp(-pow((dep - f2) / .07, 2.0)) * .45; float trail = step(dep, fr) * .55 + smoothstep(f2, f2 - .5, dep) * step(dep, f2) * .16; float cap = smoothstep(.80, .97, a.b * .7 + e.b * .4) * rain_k * .7;
	float net = texture(wave, at / 5.5 + s * .3 + TIME * .01).a; froth *= smoothstep(.15, .75, texture(wave, at / 1.7 + TIME * .03).a + .22 * froth) * 1.5; float foam = clamp(froth + line * (.30 + net * 1.6) + trail * smoothstep(.12, .6, net) * 1.3 + cap * net * 1.5, 0.0, 1.0) * .9 * smoothstep(420.0, 120.0, dist);
	ALBEDO = mix(body, vec3(.72, .76, .77), foam); EMISSION = (body * lum * .9 * (1.0 - F) + sky * F) * (1.0 - foam) + vec3(.55) * lum * foam;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ROUGHNESS = mix(mix(.10, .30, flat_) + .16 * hi, .9, foam); SPECULAR = mix(.5, .22, hi) * (1.0 - foam); METALLIC = 0.0;
}
