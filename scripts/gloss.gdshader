shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// 젖은 길에 눈앞의 차, 사람, 나무, 불빛이 비친다. 이미 그린 화면을 깊이 그림으로 더듬어 찾는다. 길이 젖었을 때만 켠다(lumen.gd)
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D conc : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D asph_n : filter_linear_mipmap, repeat_enable;
uniform float wild = 0.0;
global uniform sampler2D shade_map : filter_linear, repeat_disable;
global uniform float wet_k;
global uniform float rain_k;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
vec3 at(vec2 uv, vec4 k) { float z = -k.w / (textureLod(depth, uv, 0.0).r + k.z); return vec3((uv * 2.0 - 1.0) * k.xy * -z, z); } // 깊이에서 눈앞 자리로(행렬을 곱하지 않는다)
void fragment() {
	vec2 uv = SCREEN_UV; vec4 pr = vec4(1.0 / PROJECTION_MATRIX[0][0], 1.0 / PROJECTION_MATRIX[1][1], PROJECTION_MATRIX[2][2], PROJECTION_MATRIX[3][2]); vec3 p = at(uv, pr); float z = -p.z; ALPHA = 0.0; ALBEDO = vec3(0.0); vec3 w = (INV_VIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (z < 70.0 && max(abs(w.x), abs(w.z)) < 1490.0) {
		float g = texture(shade_map, (w.xz / 2.5 + 600.5) / 1201.0).g * 127.5; vec3 n = cross(dFdx(p), dFdy(p)); n *= inversesqrt(max(dot(n, n), 1e-20)); if (dot(n, p) > 0.0) n = -n; vec3 wn = mat3(INV_VIEW_MATRIX) * n;
		if (abs(w.y - g) < .7 && wn.y > .96) {
			float big = texture(conc, w.xz * .011).r, mid = texture(conc, w.xz * .047).g, pud = smoothstep(.52, .66, mid * .6 + big * .55); vec3 fine = texture(asph_n, w.xz / 2.6).rgb * 2.0 - 1.0, rp = rain_k > .05 ? texture(asph_n, w.xz * 1.7 + vec2(TIME * .9, TIME * -.7)).rgb * 2.0 - 1.0 : vec3(0.0);
			vec3 b = normalize(vec3(0.0, 1.0, 0.0) + vec3(fine.x, 0.0, fine.y) * mix(.10, .012, pud) + vec3(rp.x, 0.0, rp.y) * .03 * rain_k); vec3 vd = p / max(length(p), .001), r = reflect(vd, normalize(mat3(VIEW_MATRIX) * b));
			float f = mix(.06, .72, pow(1.0 - clamp(dot(mat3(VIEW_MATRIX) * b, -vd), 0.0, 1.0), 4.0)) * mix(.62, 1.0, pud) * wet_k * smoothstep(70.0, 45.0, z);
			vec2 od = mod(floor(FRAGCOORD.xy), 2.0); float j = (od.x * 2.0 + abs(od.y - od.x) + .5) * .25, t = .0, was = 0.0, hit = 0.0; vec2 h = uv;
			if (f > .01) for (int i = 0; i < 18; i++) { // 걸음을 넓혀 가며 25m쯤까지
				float s = .12 + t * .22; t += i == 0 ? s * (.3 + j) : s; vec3 q = p + r * t; if (q.z > -.05) break; vec4 c = PROJECTION_MATRIX * vec4(q, 1.0); h = c.xy / c.w * .5 + .5; if (h.x < 0.0 || h.x > 1.0 || h.y < 0.0 || h.y > 1.0) break;
				float d = at(h, pr).z - q.z;
				if (d > 0.0 && d < s * 1.6 + .25) { float lo = was, hi = t; for (int k = 0; k < 4; k++) { float m = (lo + hi) * .5; vec3 y = p + r * m; vec4 e = PROJECTION_MATRIX * vec4(y, 1.0); vec2 v = e.xy / e.w * .5 + .5; if (at(v, pr).z > y.z) { hi = m; h = v; } else lo = m; } hit = 1.0; break; }
				was = t;
			}
			vec2 e = smoothstep(vec2(0.0), vec2(.07), h) * smoothstep(vec2(1.0), vec2(.93), h); hit *= e.x * e.y * smoothstep(30.0, 15.0, t);
			if (hit > .01) { ALBEDO = clamp(textureLod(screen, h, 0.0).rgb, vec3(0.0), vec3(4.0)) ; ALPHA = clamp(f * hit, 0.0, 1.0); }
		}
	}
}
