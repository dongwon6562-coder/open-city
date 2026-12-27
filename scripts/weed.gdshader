shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// 다시마와 바다풀: 밑동은 박혀 있고 위로 갈수록 물살에 크게 흔들린다
#include "res://scripts/shade.gdshaderinc"
#include "res://scripts/deep.gdshaderinc"
#include "res://scripts/lamps.gdshaderinc"
varying vec3 wp; varying float h;
void vertex() {
	vec3 r = MODEL_MATRIX[3].xyz; h = VERTEX.y; float k = pow(clamp(VERTEX.y / 3.6, 0.0, 1.6), 1.5) + VERTEX.y * .05; float ph = r.x * .31 + r.z * .23; vec3 o = vec3(sin(TIME * .62 + ph + VERTEX.y * .55), 0.0, cos(TIME * .51 + ph * 1.3 + VERTEX.y * .5)) * .75 * k + vec3(sin(TIME * 1.7 + VERTEX.y * 2.2 + ph), 0.0, 0.0) * .07 * k + vec3(.35, 0.0, .15) * k;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + o; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float s = abs(UV.x - .5) * 2.0; c *= .75 + .35 * (1.0 - s) + .15 * sin(UV.y * 40.0); c *= mix(.45, 1.1, clamp(h / 2.5, 0.0, 1.0)); ALBEDO = c * (1.0 + 1.6 * sunnet(wp, .8, night_k)); BACKLIGHT = c * vec3(.55, .55, .25); ROUGHNESS = .45; SPECULAR = .35; if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
