shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
// 하늘에서 본 먼 자동차의 몸
#include "shade.gdshaderinc"
#include "skycar.gdshaderinc"
varying vec3 tone; varying vec3 wp; varying vec3 wn;
void vertex() {
	vec3 o, f; float id; vec3 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz; bool on = car_at(MODEL_MATRIX, INSTANCE_CUSTOM, TIME, cam, o, f, id) && distance(cam, o) < 1400.0;
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f)), u = cross(f, r); mat3 B = mat3(r, u, f); float big = id < .05 ? 1.6 : 1.0; wp = o + B * (VERTEX * vec3(mix(1.0, big, .4), big, big)); wn = B * NORMAL;
	float h = fract(id * 41.0); vec3 p = h < .30 ? vec3(.62) : h < .52 ? vec3(.025) : h < .68 ? vec3(.28, .29, .30) : h < .76 ? vec3(.10, .11, .12) : h < .83 ? vec3(.32, .03, .025) : h < .90 ? vec3(.05, .08, .15) : h < .96 ? vec3(.72, .42, .03) : vec3(.05, .11, .07);
	tone = COLOR.r > .9 ? p : COLOR.r > .1 ? mix(p, vec3(.02, .025, .03), .8) : vec3(.012); VERTEX = on ? (VIEW_MATRIX * vec4(wp, 1.0)).xyz : vec3(0.0, 0.0, 1e6); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
void fragment() { ALBEDO = tone * far_sun(wp, normalize(wn), length(VERTEX)); ROUGHNESS = .35; SPECULAR = .5; }
