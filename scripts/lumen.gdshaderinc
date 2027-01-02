uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float power = 1.0;
uniform float far_m = 70.0;
uniform int taps = 8;
uniform float haze = .0009; // 공기가 햇빛을 흩뜨리는 정도(1m마다)
uniform int steps = 6;
global uniform sampler2D cut_map : filter_linear, repeat_disable;
global uniform vec3 sun_dir;
global uniform vec3 sun_rgb;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
vec3 at(vec2 uv, vec4 k) { float z = -k.w / (textureLod(depth, uv, 0.0).r + k.z); return vec3((uv * 2.0 - 1.0) * k.xy * -z, z); } // 깊이에서 눈앞 자리로(행렬을 곱하지 않는다)
void fragment() {
	vec2 uv = SCREEN_UV; vec4 pr = vec4(1.0 / PROJECTION_MATRIX[0][0], 1.0 / PROJECTION_MATRIX[1][1], PROJECTION_MATRIX[2][2], PROJECTION_MATRIX[3][2]); vec3 p = at(uv, pr); float z = -p.z; float ao = 1.0; vec2 od = mod(floor(FRAGCOORD.xy), 2.0), h = od - .5; float cell = od.x * 2.0 + abs(od.y - od.x);
	#ifndef LEAF
	if (z < far_m) {
		vec2 px = 1.0 / VIEWPORT_SIZE; vec3 l = p - at(uv - vec2(px.x, 0.0), pr), r = at(uv + vec2(px.x, 0.0), pr) - p, d = p - at(uv - vec2(0.0, px.y), pr), u = at(uv + vec2(0.0, px.y), pr) - p;
		vec3 n = cross(abs(l.z) < abs(r.z) ? l : r, abs(d.z) < abs(u.z) ? d : u); n *= inversesqrt(max(dot(n, n), 1e-20)); if (dot(n, p) > 0.0) n = -n;
		float ph = cell * .6, // 네 점이 서로 다른 데를 보고 아래에서 한데 섞는다(얼룩 없이 네 배로 보는 셈)
			 k = PROJECTION_MATRIX[1][1] * .5 / z, asp = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, a = 0.0, b = 0.0, n2 = float(taps) * .5;
		float ra = min(.42, .16 / k), rb = min(2.2, .30 / k); // 가까운 물건에서 화면을 너무 넓게 뒤지지 않는다
		for (int i = 0; i < taps; i++) {
			bool w = (i & 1) == 1; float f = (float(i / 2) + .25 + .5 * od.x) / n2, t = ph + float(i / 2) * 2.39996; float R = w ? rb : ra; vec2 q = vec2(cos(t) * asp, sin(t)) * sqrt(f) * R * k; vec3 v = at(uv + q, pr) - p;
			float s = dot(v, v), g = max(0.0, dot(v, n) / sqrt(s + .0001) - .08 - .004 * z) * smoothstep(R * R * 1.6, R * R * .3, s); if (w) b += g; else a += g;
		}
		float same = step(max(abs(dFdxFine(z)), abs(dFdyFine(z))), .04 + z * .03); a -= dFdxFine(a) * h.x * same; a -= dFdyFine(a) * h.y * same; b -= dFdxFine(b) * h.x * same; b -= dFdyFine(b) * h.y * same;
		ao = clamp(1.0 - (a * 1.5 + b * 1.5) / n2 * power, 0.0, 1.0); ao = mix(1.0, ao * ao * .6 + ao * .4, smoothstep(far_m, far_m * .45, z));
	}
	#endif
	vec3 add = vec3(0.0);
	if (haze > .00001 && sun_rgb.r > .01 && steps > 0) {
		vec3 e = CAMERA_POSITION_WORLD, q = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz - e; float L = length(q); q /= max(L, .001); L = min(L, 480.0); float m = 0.0, c = dot(q, sun_dir), g = .72;
		for (int i = 0; i < steps; i++) {
			float f = (float(i) + (cell + .5) * .25) / float(steps), t = f * f * L, dt = 2.0 * f * L / float(steps); vec3 w = e + q * t; float lit = 1.0;
			if (max(abs(w.x), abs(w.z)) < 1490.0) lit = smoothstep(3.0, -3.0, textureLod(cut_map, w.xz / 3002.5 + .5, 0.0).r * 255.0 - w.y);
			m += lit * exp(-max(w.y, 0.0) / 45.0) * dt;
		}
		m -= dFdxFine(m) * h.x; m -= dFdyFine(m) * h.y;
		add = sun_rgb / max(sun_dir.y, .15) * (1.0 - exp(-m * haze)) * (.10 + .32 * (1.0 - g * g) / pow(max(1.0 + g * g - 2.0 * g * c, .05), 1.5) * .5);
	}
	ALBEDO = clamp(add, vec3(0.0), vec3(6.0)); ALPHA = clamp(1.0 - ao, 0.0, 1.0); // 한 점이라도 셈이 깨지면 번짐이 화면 전체를 까맣게 한다
}
