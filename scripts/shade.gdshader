shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// 화면 단계의 빛. 1) 건물 사이로 드는 햇살: 그늘 지도(cut_map)를 눈에서부터 더듬어 햇빛이 지나는 공기만 밝힌다. 2) 그늘: 깊이 그림만 읽어서 물건이 맞닿은 자리와 구석을 어둡게 한다. Mobile 방식에서도 된다(가까운 틈 + 넓은 구석 두 겹)
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float power = 1.0;
uniform float far_m = 90.0;
uniform int taps = 12;
uniform float haze = .0009; // 공기가 햇빛을 흩뜨리는 정도(1m마다)
uniform int steps = 8;
global uniform sampler2D cut_map : filter_linear, repeat_disable;
global uniform vec3 sun_dir;
global uniform vec3 sun_rgb;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
vec3 at(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0); return v.xyz / v.w; }
void fragment() {
	vec2 uv = SCREEN_UV; vec3 p = at(uv, INV_PROJECTION_MATRIX); float z = -p.z; float ao = 1.0; vec2 od = mod(floor(FRAGCOORD.xy), 2.0), h = od - .5; float cell = od.x * 2.0 + abs(od.y - od.x);
	if (z < far_m) {
		vec2 px = 1.0 / VIEWPORT_SIZE; vec3 l = p - at(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX), r = at(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - p, d = p - at(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX), u = at(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - p;
		vec3 n = normalize(cross(abs(l.z) < abs(r.z) ? l : r, abs(d.z) < abs(u.z) ? d : u)); if (dot(n, p) > 0.0) n = -n;
		float ph = cell * .6, // 네 점이 서로 다른 데를 보고 아래에서 한데 섞는다(얼룩 없이 네 배로 보는 셈)
			 k = PROJECTION_MATRIX[1][1] * .5 / z, asp = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, a = 0.0, b = 0.0, n2 = float(taps) * .5;
		float ra = min(.42, .16 / k), rb = min(2.2, .30 / k); // 가까운 물건에서 화면을 너무 넓게 뒤지지 않는다
		for (int i = 0; i < taps; i++) {
			bool w = (i & 1) == 1; float f = (float(i / 2) + .25 + .5 * od.x) / n2, t = ph + float(i / 2) * 2.39996; float R = w ? rb : ra; vec2 q = vec2(cos(t) * asp, sin(t)) * sqrt(f) * R * k; vec3 v = at(uv + q, INV_PROJECTION_MATRIX) - p;
			float s = dot(v, v), g = max(0.0, dot(v, n) / sqrt(s + .0001) - .08 - .004 * z) * smoothstep(R * R * 1.6, R * R * .3, s); if (w) b += g; else a += g;
		}
		float same = step(max(abs(dFdxFine(z)), abs(dFdyFine(z))), .04 + z * .03); a -= dFdxFine(a) * h.x * same; a -= dFdyFine(a) * h.y * same; b -= dFdxFine(b) * h.x * same; b -= dFdyFine(b) * h.y * same;
		ao = clamp(1.0 - (a * 1.5 + b * 1.5) / n2 * power, 0.0, 1.0); ao = mix(1.0, ao * ao * .6 + ao * .4, smoothstep(far_m, far_m * .45, z));
	}
	vec3 add = vec3(0.0);
	if (haze > .00001 && sun_rgb.r > .01 && steps > 0) {
		vec3 e = CAMERA_POSITION_WORLD, q = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz - e; float L = length(q); q /= L; L = min(L, 480.0); float m = 0.0, was = 0.0, c = dot(q, sun_dir), g = .72;
		for (int i = 0; i < steps; i++) {
			float f = (float(i) + (cell + .5) * .25) / float(steps), t = f * f * L, dt = 2.0 * f * L / float(steps); vec3 w = e + q * t; float lit = 1.0;
			if (max(abs(w.x), abs(w.z)) < 1490.0) lit = smoothstep(3.0, -3.0, textureLod(cut_map, w.xz / 3002.5 + .5, 0.0).r * 255.0 - w.y);
			m += lit * exp(-max(w.y, 0.0) / 45.0) * dt;
		}
		m -= dFdxFine(m) * h.x; m -= dFdyFine(m) * h.y;
		add = sun_rgb / max(sun_dir.y, .15) * (1.0 - exp(-m * haze)) * (.10 + .32 * (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * c, 1.5) * .5);
	}
	ALBEDO = add; ALPHA = 1.0 - ao;
}
