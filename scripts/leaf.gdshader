shader_type spatial;
render_mode cull_disabled;
// 나뭇잎과 풀. 바람에 흔들리고, 햇빛이 잎을 뚫고 비치고, 옆으로 선 판은 흐려져서 종이처럼 보이지 않는다
#include "shade.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float sway = .10; uniform float grass = 0.0; uniform vec3 through : source_color = vec3(.55, .60, .22); uniform float reach = 0.0;
varying vec3 wp; varying vec3 root_; varying float solid_;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; root_ = MODEL_MATRIX[3].xyz; float ph = root_.x * .35 + root_.z * .27; float gust = .55 + .45 * sin(TIME * .43 + ph * .4);
	float k = grass > .5 ? VERTEX.y * 2.2 : smoothstep(1.6, 6.0, VERTEX.y);
	vec3 off = vec3(sin(TIME * 1.35 + ph), 0.0, cos(TIME * 1.1 + ph * 1.3)) * sway * k * gust; // 나무 전체
	off += vec3(sin(TIME * 3.7 + w.x * 1.9 + w.y * 2.3), .6 * sin(TIME * 4.3 + w.z * 2.1), cos(TIME * 3.3 + w.z * 1.7)) * sway * .28 * k * gust; // 가지마다
	if (reach > 0.0) { float d = length(root_.xz - CAMERA_POSITION_WORLD.xz); VERTEX *= smoothstep(reach, reach * .72, d); }
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * off); wp = w; solid_ = step(COLOR.a, .5);
}
void fragment() {
	vec4 t = texture(tex, UV); vec3 g = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float lod = textureQueryLod(tex, UV).y;
	float a = t.a * (1.0 + clamp(lod, 0.0, 5.0) * .22); if (grass < .5) a *= smoothstep(.06, .30, abs(dot(g, normalize(VERTEX)))); a = mix(a, 1.0, solid_);
	vec3 tint = pow(COLOR.rgb, vec3(2.2)); vec3 c = mix(t.rgb, vec3(.12), solid_) * tint; if (grass > .5) { c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .62) * vec3(.95, 1.0, .85); } float v = h21(floor(root_.xz * 3.0)); c *= mix(vec3(1.0), vec3(1.12, 1.0, .8), v * .6);
	float open = sky_vis(wp, vec3(0.0)); ALBEDO = c * (grass > .5 ? 1.0 : 1.45); BACKLIGHT = c * through * 1.9 * (1.0 - solid_); ROUGHNESS = .62; SPECULAR = .18 * (1.0 - solid_); AO = mix(.3, 1.0, open) * mix(.7, 1.0, COLOR.g); AO_LIGHT_AFFECT = .1;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz), 0.0)).xyz);
	ALPHA = a; ALPHA_SCISSOR_THRESHOLD = .42;
}
