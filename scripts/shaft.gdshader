shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_add, cull_disabled, fog_disabled;
// 수면에서 비스듬히 내려오는 빛줄기. INSTANCE_CUSTOM = 자리(x, z), 굵기, 박자. 카메라를 따라다니며 되풀이된다
#include "res://scripts/shade.gdshaderinc"
varying float f; varying float ph;
void vertex() {
	vec2 b = vec2(26.0); vec3 c = CAMERA_POSITION_WORLD; vec2 o = mod(INSTANCE_CUSTOM.xy * b - c.xz, b) - b * .5; float d = length(o); vec2 s = vec2(-o.y, o.x) / max(d, .01); float w = .25 + 1.1 * INSTANCE_CUSTOM.z; float y = mix(-.45, -10.5, UV.y); ph = INSTANCE_CUSTOM.w * 17.0;
	VERTEX = vec3(c.x + o.x + s.x * VERTEX.x * w * (1.0 + UV.y) + UV.y * 3.2, y, c.z + o.y + s.y * VERTEX.x * w * (1.0 + UV.y) + UV.y * 1.6); f = smoothstep(2.0, 5.0, d) * smoothstep(13.0, 8.0, d);
}
void fragment() { float x = abs(UV.x - .5) * 2.0; float k = pow(1.0 - x, 1.6) * (.55 + .45 * sin(UV.x * 23.0 + ph + TIME * .5)) * pow(1.0 - UV.y, 1.3) * smoothstep(0.0, .04, UV.y) * (.45 + .55 * sin(TIME * .37 + ph)); ALBEDO = vec3(.20, .42, .42) * max(k, 0.0) * f * .30 * (1.0 - night_k); }
