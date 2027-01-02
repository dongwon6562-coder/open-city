shader_type spatial;
render_mode cull_disabled;
stencil_mode write, 1; // 잎은 화면 단계의 그늘(shade.gdshader)을 받지 않는다
#include "res://scripts/lamps.gdshaderinc"
// 풀, 고사리, 덤불: 실물을 찍은 사진판. INSTANCE_CUSTOM.x = 풀 띠 번호(덤불은 0), COLOR = 자리마다의 색
#include "shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap; uniform float sway = .10; uniform float reach = 0.0; uniform float strip = 0.0; uniform float gain = 1.7;
global uniform sampler2D tread_map : filter_linear, repeat_enable; // tread.gd 밟힌 풀
varying vec3 wp; varying vec3 root_; varying float sh; varying float hy; varying flat float stp;
void vertex() {
	stp = 0.0; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; root_ = MODEL_MATRIX[3].xyz; float ph = root_.x * .35 + root_.z * .27; float gust = .55 + .45 * sin(TIME * .43 + ph * .4); float k = clamp(VERTEX.y * 1.6, 0.0, 1.4); k *= k;
	vec3 off = (vec3(sin(TIME * 1.5 + ph), 0.0, cos(TIME * 1.2 + ph * 1.3)) + vec3(sin(TIME * 4.1 + w.x * 2.9), 0.0, cos(TIME * 3.7 + w.z * 2.7)) * .35) * sway * k * gust;
	if (reach > 0.0) VERTEX *= smoothstep(reach, reach * .7, length(root_.xz - CAMERA_POSITION_WORLD.xz));
	if (length(root_.xz - CAMERA_POSITION_WORLD.xz) < 28.0) { // 밟힌 풀은 지나간 쪽으로 눕는다
		vec4 tr = textureLod(tread_map, w.xz / 64.0, 0.0); float f = tr.r * smoothstep(28.0, 23.0, length(root_.xz - CAMERA_POSITION_WORLD.xz)) * (strip > .5 ? 1.0 : .45) * smoothstep(1.3, .7, w.y - root_.y); float h = max(w.y - root_.y, 0.0); vec2 d = tr.gb * 2.0 - 1.0; off = off * (1.0 - f) + vec3(d.x * h * f * .75, -h * f * .80, d.y * h * f * .75);
	}
	VERTEX *= 1.0 - .72 * smoothstep(.15, .8, snow_k) * (strip > .5 ? 1.0 : .25); VERTEX += inverse(mat3(MODEL_MATRIX)) * off; wp = w; hy = VERTEX.y; sh = 1.0; if (strip > .5) { sh = mix(2.0, 1.0, smoothstep(.0, .26, VERTEX.y)); float s = floor(INSTANCE_CUSTOM.x * 8.0 + .5); stp = s; UV += vec2(mod(s, 4.0) * .25, floor(s / 4.0) * .125); }
}
void fragment() {
	vec4 t = texture(tex, UV); vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float lod = textureQueryLod(tex, UV).y; float a = t.a * (1.0 + clamp(lod, 0.0, 5.0) * .22) * smoothstep(.10, strip > .5 ? .46 : .32, abs(dot(g, normalize(VERTEX))));
	if (strip > .5) a -= (1.0 - smoothstep(.0, .13, hy)) * (.25 + .75 * h21(floor(UV * vec2(420.0, 60.0)))) * .8; // 밑동이 자로 자른 듯 끊기지 않게
	vec3 c = t.rgb * pow(COLOR.rgb, vec3(2.2)) * gain * sh * mix(.9, 1.15, h21(floor(root_.xz * 3.0))); float open = sky_vis(wp, vec3(0.0)); c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .84);
	c *= 1.0 - .35 * smoothstep(.55, 1.1, dot(t.rgb, vec3(.33)) * 2.2) - .42 * step(2.5, stp) * step(stp, 3.5); // 흰 이삭이 눈처럼 뜨지 않게
	c = mix(c, vec3(dot(c, vec3(.3, .6, .1))) * vec3(1.45, 1.18, .74), winter_k * .75); c = mix(c, vec3(.72, .76, .82), snow_k * (strip > .5 ? .55 * smoothstep(.25, .0, hy) + .25 : .30 + .6 * smoothstep(.15, .7, hy)) * open);
	ALBEDO = c; BACKLIGHT = c * vec3(.9, 1.0, .5) * .5; ROUGHNESS = .75; SPECULAR = .12; AO = mix(.3, 1.0, open); AO_LIGHT_AFFECT = .1;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz), 0.0)).xyz);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = .42;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
