shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, fog_disabled;
// 물속 멀리: 안개 끝에서 모든 것을 가리는 벽. 위는 밝고 아래로 갈수록 어둡다
uniform vec3 col : source_color;
global uniform vec4 head_d; // 손전등 빛줄기가 물에 번진다
varying float h; varying vec3 dir;
void vertex() { h = normalize(VERTEX).y; dir = VERTEX; }
void fragment() { ALBEDO = col * mix(1.0, 1.35, smoothstep(.0, .5, h)) * mix(1.0, .55, smoothstep(-.05, -.6, h)) + (head_d.w > 0.0 ? vec3(.05, .105, .10) * head_d.w * .08 * pow(max(dot(normalize(dir), normalize(head_d.xyz)), 0.0), 14.0) : vec3(0.0)); }
