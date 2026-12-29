shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 가까운 나무의 잎: 실물 나무의 잎 덩어리를 찍은 사진판. 옆으로 선 판은 사라지고 속은 어둡다
#include "tree.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float sway = .10;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; root_ = MODEL_MATRIX[3].xyz; tint_ = INSTANCE_CUSTOM; VERTEX += inverse(mat3(MODEL_MATRIX)) * blow(w, root_, VERTEX.y, sway); wp = w;
}
void fragment() {
	vec4 t = texture(tex, UV); vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float lod = textureQueryLod(tex, UV).y;
	float a = t.a * (1.0 + clamp(lod, 0.0, 5.0) * .3) * smoothstep(.10, .38, abs(dot(g, normalize(VERTEX))));
	vec2 tx = UV * vec2(2048.0, 4096.0); float mag = smoothstep(.9, .35, length(dFdx(tx)) + length(dFdy(tx))); vec2 lc = mat2(vec2(.8, .6), vec2(-.6, .8)) * tx / vec2(5.0, 9.0); vec2 li = floor(lc); vec2 lf = lc - li - .5; float lh = h21(li); // 아주 가까우면 잎을 낱장으로 가른다
	a -= mag * smoothstep(.30, .52, length(lf * vec2(1.0, .9)) + lh * .12) * .42; t.rgb *= mix(1.0, .72 + .56 * lh, .35 + .5 * mag);
	vec3 c = dye(t.rgb, tint_) * mix(vec3(.80, .80, .76), vec3(.66, .66, .62), smoothstep(.03, .0, t.g - t.r * 1.32)); c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .82); float sh = COLOR.r; float open = sky_vis(wp, vec3(0.0)); float leaf = smoothstep(-.01, .02, t.g - t.r * .92);
	ALBEDO = c * 1.5 * mix(.55, 1.0, sh); BACKLIGHT = c * vec3(1.0, 1.05, .5) * 1.5 * leaf * sh; ROUGHNESS = .6; SPECULAR = .2; AO = mix(.3, 1.0, open) * sh; AO_LIGHT_AFFECT = .35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz), 0.0)).xyz);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = .46;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
