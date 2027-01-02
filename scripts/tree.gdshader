shader_type spatial;
render_mode cull_disabled;
stencil_mode write, 1; // 잎은 화면 단계의 그늘(shade.gdshader)을 받지 않는다
#include "res://scripts/lamps.gdshaderinc"
// 가까운 나무의 잎: 실물 나무의 잎 덩어리를 찍은 사진판. 옆으로 선 판은 사라지고 속은 어둡다
#include "tree.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float sway = .10; uniform float ever = 0.0; uniform sampler2D bare : source_color, filter_linear_mipmap; // ever 1이면 늘푸른나무
// 잎 한 장의 칸: x 잎 사이 틈, y 잎마다의 밝기
vec2 leaf_at(vec2 p, float w) { vec2 q = mat2(vec2(.8, .6), vec2(-.6, .8)) * p / vec2(w, w * 1.6); vec2 i = floor(q); vec2 f = q - i - .5; float h = h21(i), h2 = h21(i + 31.0); return vec2(max(smoothstep(.26, .52, length(f * vec2(1.05, .9) + (h - .5) * .3)), step(.74, h2)), h); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; root_ = MODEL_MATRIX[3].xyz; tint_ = INSTANCE_CUSTOM; VERTEX += inverse(mat3(MODEL_MATRIX)) * blow(w, root_, VERTEX.y, sway); wp = w;
}
void fragment() {
	bool twig = ever < .5 && h21(floor(root_.xz * 3.0)) < winter_k; vec4 t = twig ? texture(bare, UV * vec2(1.0, 2.0), -.6) : texture(tex, UV, -.6); if (twig) t.a *= 1.5; vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float lod = clamp(textureQueryLod(tex, UV).y, 0.0, 5.0);
	if (t.a < .22) discard; // 빈 곳은 잎과 빛을 셈하기 전에 버린다
	float a = t.a * (1.0 + lod * .16) * smoothstep(.20, .52, abs(dot(g, normalize(VERTEX))));
	vec2 tx = UV * vec2(2048.0, 4096.0); float l0 = floor(lod); float w0 = mix(7.0, 2.9, min(lod, 1.0)); vec2 n = mix(leaf_at(tx, w0 * exp2(l0)), leaf_at(tx, w0 * exp2(l0 + 1.0)), fract(lod)); float mag = max(smoothstep(.55, .22, length(dFdx(tx)) + length(dFdy(tx))), smoothstep(.2, 1.4, lod)); // 사진이 뭉개지는 거리에서는 화면에 보이는 크기의 잎으로 다시 가른다. 멀어져도 덩어리가 되지 않는다
	if (twig) { mag = 0.0; n = vec2(.5); } a -= mag * n.x * .55; if (a < .46) discard;
	t.rgb *= mix(1.0, .38 + 1.1 * n.y, .25 + .6 * mag);
	vec3 c = dye(t.rgb, tint_) * mix(vec3(.80, .80, .76), vec3(.66, .66, .62), smoothstep(.03, .0, t.g - t.r * 1.32)); c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .82); float sh = COLOR.r; float open = sky_vis(wp, vec3(0.0)); float leaf = smoothstep(-.01, .02, t.g - t.r * .92);
	ALBEDO = c * 1.28 * mix(.55, 1.0, sh); BACKLIGHT = c * vec3(1.0, 1.05, .5) * 1.15 * leaf * sh; ROUGHNESS = .6; SPECULAR = .2; AO = mix(.3, 1.0, open) * sh; AO_LIGHT_AFFECT = .35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz), 0.0)).xyz);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = .46;
	{ float s_ = snow_k * smoothstep(-.25, .55, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + n.y * .5 - .25) * (ever > .5 ? .74 * mix(.5, 1.0, smoothstep(.02, .14, t.g)) : .42 * step(.35, h21(floor(UV * 420.0)))) * open; if (twig) { ALBEDO = t.rgb * 2.1; AO = 1.0; } ALBEDO = mix(ALBEDO, vec3(.72, .76, .82), s_); BACKLIGHT *= 1.0 - s_; }
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
