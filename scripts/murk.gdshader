shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, fog_disabled;
// 물속 멀리: 안개 끝에서 모든 것을 가리는 벽. 위는 밝고 아래로 갈수록 어둡다
uniform vec3 col : source_color;
varying float h;
void vertex() { h = normalize(VERTEX).y; }
void fragment() { ALBEDO = col * mix(1.0, 1.35, smoothstep(.0, .5, h)) * mix(1.0, .55, smoothstep(-.05, -.6, h)); }
