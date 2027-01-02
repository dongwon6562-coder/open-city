shader_type spatial;
render_mode cull_disabled;
// COLOR: r 칸 높이(가까우면 숨김), g 나무 종류, b와 a 폭과 키의 배율
// 먼 나무: 여덟 방향에서 찍은 사진 가운데 가까운 두 장을 섞어 늘 카메라를 보게 세운다
#include "tree.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform sampler2D bare : source_color, filter_linear_mipmap; uniform sampler2D tex_n : filter_linear_mipmap;
varying flat vec4 cell; varying flat float mixk; varying flat vec3 rt; varying flat vec3 fw; varying flat float shade_;
void vertex() {
	root_ = MODEL_MATRIX[3].xyz; tint_ = INSTANCE_CUSTOM; vec3 d = MAIN_CAM_INV_VIEW_MATRIX[3].xyz - root_; d.y = 0.0; d = normalize(d + vec3(1e-4, 0.0, 0.0)); fw = d; rt = vec3(d.z, 0.0, -d.x);
	vec3 l = normalize(inverse(mat3(MODEL_MATRIX)) * d); float v = fract(atan(l.x, l.z) / 6.28318 + 1.0) * 8.0; float a = floor(v); mixk = smoothstep(.3, .7, v - a); float b = mod(a + 1.0, 8.0); a = mod(a, 8.0);
	cell = vec4(mod(a, 4.0) / 4.0, (COLOR.g * 2.0 + floor(a / 4.0)) / 8.0, mod(b, 4.0) / 4.0, (COLOR.g * 2.0 + floor(b / 4.0)) / 8.0);
	vec2 mid = (floor(root_.xz / 50.0) + .5) * 50.0; bool near = COLOR.r >= 0.0 && distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, vec3(mid.x, COLOR.r, mid.y)) < 60.0; // builder.gd NEARTREE
	float s = near ? 0.0 : length(MODEL_MATRIX[0].xyz); float h = length(MODEL_MATRIX[1].xyz); vec2 q = VERTEX.xy * COLOR.ba; wp = root_ + rt * q.x * s + vec3(0.0, q.y * h, 0.0); wp += blow(wp, root_, q.y, .07); shade_ = UV.x > 1.5 ? 1.0 : 0.0;
	if (shade_ > .5) { // 바닥에 드리운 그늘: 해의 반대쪽으로 누인 나무 그림
		float far_ = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, root_); near = near || sun_dir.y < .05 || far_ < 105.0 || far_ > 1500.0; vec2 h2 = normalize(sun_dir.xz + 1e-5); float len = min(length(sun_dir.xz) / max(sun_dir.y, .2), 2.2);
		wp = root_ + vec3(h2.y, 0.0, -h2.x) * q.x * length(MODEL_MATRIX[0].xyz) + vec3(-h2.x, 0.0, -h2.y) * q.y * h * len + vec3(0.0, .30 + far_ * .0008, 0.0); }
	VERTEX = near ? vec3(0.0) : (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	if (shade_ > .5) { vec2 u = clamp(UV - vec2(2.0, 0.0), vec2(.006), vec2(.994)); u.y = 1.0 - u.y; ALPHA = texture(tex, cell.xy + u * vec2(.25, .125)).a * 1.2; ALPHA_SCISSOR_THRESHOLD = .46; vec3 s = far_sun(wp, vec3(0.0, 1.0, 0.0), 999.0); if (s.g < .6) discard; ALBEDO = mix(vec3(.030, .042, .018), vec3(.22, .25, .31), snow_k * .8); ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
	else {
	vec2 u = clamp(UV, vec2(.006), vec2(.994)) * vec2(.25, .125); bool twig = cell.y < .499 && h21(floor(root_.xz * 3.0)) < winter_k; vec4 a, b; if (twig) { vec2 k2 = vec2(1.0, 2.0); a = texture(bare, (cell.xy + u) * k2); b = texture(bare, (cell.zw + u) * k2); } else { a = texture(tex, cell.xy + u); b = texture(tex, cell.zw + u); } vec4 t = mix(a, b, mixk); vec3 n = mix(texture(tex_n, cell.xy + u).rgb, texture(tex_n, cell.zw + u).rgb, mixk) * 2.0 - 1.0; float lod = textureQueryLod(tex, u).y;
	t.rgb = (a.rgb * a.a * (1.0 - mixk) + b.rgb * b.a * mixk) / max(t.a, .01); vec3 c = dye(t.rgb, tint_) * mix(vec3(.80, .80, .76), vec3(.66, .66, .62), smoothstep(.03, .0, t.g - t.r * 1.32)); c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .82); float leaf = smoothstep(-.01, .02, t.g - t.r * .92); n = normalize(rt * n.x + vec3(0.0, n.y, 0.0) + fw * n.z);
	float open = sky_vis(wp, vec3(0.0)); c = mix(c, vec3(.72, .76, .82), snow_k * (cell.y < .5 ? .32 * smoothstep(-.2, .6, n.y + .15) : (.30 + .22 * smoothstep(-.3, .9, n.y)) * mix(.6, 1.15, smoothstep(.02, .12, t.g)))); if (twig) c *= 1.5; ALBEDO = c * 1.16; BACKLIGHT = c * vec3(1.0, 1.05, .5) * .85 * leaf; ROUGHNESS = .7; SPECULAR = .12; AO = mix(.3, 1.0, open) * mix(.6, .95, UV.y < .8 ? 1.0 - UV.y : .5); AO_LIGHT_AFFECT = .3;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ALPHA = t.a * (twig ? 1.35 : 1.0) * (1.0 + clamp(lod, 0.0, 6.0) * .06); ALPHA_SCISSOR_THRESHOLD = .46;
	ALBEDO *= far_sun(wp, normalize(n + vec3(0.0, .3, 0.0)), length(VERTEX)); }
}
