// 밤의 불빛: 가로등, 전광판, 자동차, 농구장, 모닥불, 총구, 가게 앞. 엔진의 불빛을 쓰면 물체에 닿는 불빛 수가 바뀔 때마다 그래픽 장치가 재질을 새로 준비하느라
// 0.2~0.7초씩 멈춘다. 그래서 여기서 직접 계산한다. 값은 scripts/lamps.gd가 넣는다
global uniform vec4 lamp_o; // 격자 왼쪽 위 xz, 켜진 정도(0이면 아무것도 안 함), 젖은 길에 비칠 불빛 수
global uniform sampler2D lamp_cell : filter_nearest, repeat_disable; // 8m 칸 48x48마다 번호 넷(위부터: 서 있는 불빛, 움직이는 불빛, 그림자를 드리울 사람과 차)
global uniform sampler2D lamp_data : filter_nearest, repeat_disable; // 번호마다 [자리, 1/닿는 거리] [색, 닿는 가장 낮은 높이] [방향, 퍼지는 각의 cos]
global uniform sampler2D lamp_glow : filter_linear, repeat_disable; // 2m 칸 192x192. 위: 가게 불빛 색과 땅 높이, 아래: 빛이 오는 쪽
global uniform vec4 lamp_p4; global uniform vec3 lamp_c4; // 총구 불빛
global uniform vec4 head_p; global uniform vec4 head_d; // 내 차 전조등: 자리와 1/거리, 방향과 세기

vec3 lamp_hit(vec3 d, float inv, vec3 c, vec3 n, vec3 v, float gl, inout vec3 sp) {
	float l = length(d); float k = l * inv; if (k >= 1.0) return vec3(0.0);
	k *= k; k = 1.0 - k * k; vec3 u = d / max(l, .001); float nl = max(dot(n, u), 0.0); vec3 e = c * (k * k * nl / max(l, .3));
	sp += e * pow(max(dot(n, normalize(u + v)), 0.0), gl) * (gl + 8.0) * .125; return e;
}
#ifdef LAMP_SHADOW
// 불빛을 가리는 사람(서 있는 기둥)과 차(상자)의 그림자. d = 여기서 불빛까지
float lamp_shade(vec3 w, vec3 d, ivec4 who) {
	float k = 1.0; float dd = max(dot(d.xz, d.xz), .0001);
	for (int i = 0; i < 4; i++) {
		if (who[i] == 0) break;
		vec4 p = texelFetch(lamp_data, ivec2(255 + who[i], 0), 0); vec4 b = texelFetch(lamp_data, ivec2(255 + who[i], 1), 0); vec2 a = p.xz - w.xz; float y0 = w.y - p.y; if (y0 > p.w || y0 < -1.5) continue;
		if (b.z <= 0.0) { float t = clamp(dot(a, d.xz) / dd, 0.0, 1.0); float l = length(a - d.xz * t); float h = y0 + d.y * t; float r = mix(.13, .23, smoothstep(.35, .95, h)) * mix(1.0, .55, smoothstep(p.w - .32, p.w - .2, h)); float soft = .05 + .30 * t; k *= 1.0 - .88 * smoothstep(r + soft, r - soft * .7, l) * smoothstep(p.w + soft * .6, p.w - soft * .4, h); }
		else { vec2 o = vec2(a.x * b.y - a.y * b.x, a.x * b.x + a.y * b.y) * -1.0; vec2 e = vec2(d.x * b.y - d.z * b.x, d.x * b.x + d.z * b.y); vec2 q = 1.0 / (e + vec2(e.x < 0.0 ? -1e-4 : 1e-4, e.y < 0.0 ? -1e-4 : 1e-4)); vec2 m = -q * o, z = abs(q) * b.zw; vec2 t0 = m - z, t1 = m + z; float n = max(max(t0.x, t0.y), 0.0), f = min(min(t1.x, t1.y), 1.0);
			k *= 1.0 - .88 * smoothstep(.0, .35, (f - n) * sqrt(dd)) * smoothstep(p.w + .12, p.w - .25, y0 + d.y * n); }
	}
	return k;
}
#endif
vec3 lamps_(vec3 vert, vec3 nor, vec3 view, mat4 inv_view, vec3 alb, float rough, float metal) {
	if (lamp_o.z < .004) return vec3(0.0);
	vec3 w = (inv_view * vec4(vert, 1.0)).xyz; vec3 n = normalize((inv_view * vec4(nor, 0.0)).xyz); vec3 v = (inv_view * vec4(view, 0.0)).xyz; vec3 sp = vec3(0.0); float a = max(rough * rough, .03); float gl = min(2.0 / (a * a) - 1.0, 900.0); vec3 s = vec3(0.0);
	vec2 q = (w.xz - lamp_o.xy) * .125; float far = smoothstep(150.0, 105.0, length(vert));
	if (far > 0.0 && min(q.x, q.y) > .5 && max(q.x, q.y) < 47.5) {
		ivec2 c = ivec2(q);
#ifdef LAMP_SHADOW
		ivec4 who = length(vert) < 60.0 ? ivec4(texelFetch(lamp_cell, c + ivec2(0, 96), 0) * 255.0 + .5) : ivec4(0);
#endif
		for (int h = 0; h < 2; h++) { ivec4 ids = ivec4(texelFetch(lamp_cell, c + ivec2(0, h * 48), 0) * 255.0 + .5);
			for (int i = 0; i < 4; i++) {
				int id = ids[i]; if (id == 0) break;
				vec4 p = texelFetch(lamp_data, ivec2(id, 0), 0); vec3 d = p.xyz - w; if (dot(d, d) * p.w * p.w >= 1.0) continue;
				vec4 col = texelFetch(lamp_data, ivec2(id, 1), 0); if (w.y < col.w) continue;
				vec4 t = texelFetch(lamp_data, ivec2(id, 2), 0); float k = far; if (t.w > -1.0) { float g = dot(-normalize(d), t.xyz); if (g <= t.w) continue; g = (1.0 - g) / (1.0 - t.w); k *= 1.0 - g * g; }
#ifdef LAMP_SHADOW
				if (who.x != 0) k *= lamp_shade(w, d, who);
#endif
				s += lamp_hit(d, p.w, col.rgb * k, n, v, gl, sp);
			}
		}
		vec2 gu = vec2(q.x, q.y * .5) / 48.0; vec4 g = texture(lamp_glow, gu); float up = w.y - g.a;
		if (g.r + g.b > .004 && up < 7.0 && up > -2.0) { vec2 to = texture(lamp_glow, gu + vec2(0.0, .5)).rg; s += g.rgb * far * lamp_o.z * smoothstep(7.0, 1.2, up) * clamp(dot(n, normalize(vec3(to.x, .75, to.y))) * .8 + .2, 0.0, 1.0); }
	}
	if (lamp_p4.w < 1.0) s += lamp_hit(lamp_p4.xyz - w, lamp_p4.w, lamp_c4, n, v, lamp_p4.w > .2 ? min(gl, 24.0) : gl, sp);
	if (head_d.w != 0.0) { vec3 d = head_p.xyz - w; float g = dot(-normalize(d), normalize(head_d.xyz)); if (g > .848) { float k = head_d.w * (1.0 - pow(max(1.0 - g, 0.0) / .152, .8));
#ifdef LAMP_SHADOW
		if (min(q.x, q.y) > .5 && max(q.x, q.y) < 47.5) { ivec4 who = ivec4(texelFetch(lamp_cell, ivec2(q) + ivec2(0, 96), 0) * 255.0 + .5); if (who.x != 0) k *= lamp_shade(w, d, who); }
#endif
		s += lamp_hit(d, head_p.w, (head_p.y < -.9 ? vec3(.82, .96, .88) : vec3(1.0, .814, .552)) * k, n, v, head_p.w > .05 ? min(gl, 24.0) : gl, sp); } }
	return s * alb * (1.0 - metal) + sp * mix(vec3(.04), alb, metal);
}
global uniform sampler2D sun_map : filter_linear, repeat_disable; // R 바닥에서 올라오는 햇빛, G 벽에서 오는 햇빛, BA 그 벽이 있는 쪽 (bounce.gd)
global uniform vec3 sun_rgb;
// 햇빛을 받은 바닥과 벽에서 튕겨 온 빛
vec3 bounce(vec3 w, vec3 n) {
	if (sun_rgb.r < .01) return vec3(0.0);
	vec4 b = texture(sun_map, (w.xz + n.xz * 2.0) / 3002.5 + .5); vec2 d = b.ba * 2.0 - 1.0;
	return sun_rgb * (vec3(.20, .19, .17) * b.r * (.62 - .5 * n.y) + vec3(.36, .31, .25) * b.g * clamp(.42 + dot(n.xz, d) * .75, 0.0, 1.0));
}
vec3 lamps(vec3 vert, vec3 nor, vec3 view, mat4 inv_view, vec3 alb, float rough, float metal) {
	return lamps_(vert, nor, view, inv_view, alb, rough, metal) + bounce((inv_view * vec4(vert, 1.0)).xyz, normalize((inv_view * vec4(nor, 0.0)).xyz)) * alb * (1.0 - metal);
}
// 젖은 길에 세로로 길게 늘어지는 불빛. r = 되비친 방향
vec3 lamp_streak(vec3 w, vec3 r) {
	vec3 s = vec3(0.0); int m = int(lamp_o.w + .5); vec2 hr = normalize(r.xz + vec2(1e-5)); float er = r.y / max(length(r.xz), .02);
	for (int i = 0; i < m; i++) {
		vec4 p = texelFetch(lamp_data, ivec2(240 + i, 0), 0); vec3 d = p.xyz - w; float l = length(d.xz) + .01; vec2 hd = d.xz / l; float side = (hd.x * hr.y - hd.y * hr.x) * step(0.0, dot(hd, hr)) + step(dot(hd, hr), 0.0); float up = (d.y / l - er) / (.10 + .55 * abs(er));
		s += texelFetch(lamp_data, ivec2(240 + i, 1), 0).rgb * exp(-side * side * p.w - up * up) * step(-.3, d.y);
	}
	return s;
}
