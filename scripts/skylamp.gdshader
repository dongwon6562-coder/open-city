shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
// 멀리서 본 가로등 불빛(skyroads.gd). 가까운 것은 builder.gd의 진짜 등이 있어 숨긴다. INSTANCE_CUSTOM: r 다리와 고속도로면 1(바닥에 번진 빛도 그린다), g 씨앗
uniform float night = 0.0; varying vec3 tone; varying vec2 at;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz; float d = distance(cam, o); float k = night * smoothstep(240.0, 420.0, d); at = UV * 2.0 - 1.0; bool on = k > .01;
	if (COLOR.r > .5) { VERTEX = (VIEW_MATRIX * vec4(o + vec3(0.0, 6.2, 0.0), 1.0)).xyz + vec3(VERTEX.xy * max(.8, d * .0019), 1.0); tone = mix(vec3(1.0, .62, .28), vec3(1.0, .86, .66), step(.72, INSTANCE_CUSTOM.g)) * 1.25 * min(1.0, 1100.0 / d); }
	else { VERTEX = (VIEW_MATRIX * vec4(o + VERTEX * vec3(15.0, 0.0, 15.0) + vec3(0.0, .5, 0.0), 1.0)).xyz; tone = vec3(1.0, .60, .27) * .075; on = on && INSTANCE_CUSTOM.r > .5 && d < 2400.0; }
	tone *= k; if (!on) VERTEX = vec3(0.0, 0.0, 1e6);
}
void fragment() { float r = dot(at, at); ALBEDO = tone * (exp(-r * 5.0) - .0067) * step(r, 1.0); }
