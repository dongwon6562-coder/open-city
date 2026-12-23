shader_type spatial;
render_mode unshaded;
// 전조등과 후미등. 부서진 쪽은 꺼진다
#include "crush.gdshaderinc"
uniform float gain = 1.0;
varying float dm;
void vertex() { vec3 v = VERTEX, n = NORMAL; dm = hurt_at(v, INSTANCE_CUSTOM); crush(v, n, INSTANCE_CUSTOM); VERTEX = v; NORMAL = n; }
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)) * gain * (dm > .45 ? .07 : 1.0); }
