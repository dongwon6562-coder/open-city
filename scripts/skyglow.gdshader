shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// 밤에 멀리서 본 자동차 불빛: 다가오면 흰 점, 멀어지면 붉은 점, 앞길에 번진 빛
#include "skycar.gdshaderinc"
varying vec3 tone; varying vec2 at;
void vertex() {
	vec3 o, f; float id; vec3 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz; bool on = night > .15 && car_at(MODEL_MATRIX, INSTANCE_CUSTOM, TIME, cam, o, f, id); float d = distance(cam, o); at = UV * 2.0 - 1.0;
	if (COLOR.r > .5) { bool front = dot(f, cam - o) > 0.0; float s = max(.55, d * .0021); vec3 p = o + f * (front ? 2.4 : -2.4) + vec3(0.0, .7, 0.0); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy * s, .5); tone = (front ? vec3(1.0, .93, .80) * 1.5 : vec3(1.0, .06, .03) * 1.1) * min(1.0, 900.0 / d); }
	else { vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f)); VERTEX = (VIEW_MATRIX * vec4(o + r * VERTEX.x + f * VERTEX.z + vec3(0.0, VERTEX.y, 0.0), 1.0)).xyz; tone = vec3(1.0, .88, .66) * .16; on = on && d < 1100.0; }
	tone *= night; if (!on) VERTEX = vec3(0.0, 0.0, 1e6);
}
void fragment() { float r = dot(at, at); ALBEDO = tone * (exp(-r * 5.0) - .0067) * step(r, 1.0); }
