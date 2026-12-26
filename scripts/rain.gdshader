shader_type spatial;
// 빗줄기: 카메라 둘레 상자 안에서 되풀이해 떨어진다. 움직임은 모두 여기서 계산한다. COLOR 빗방울마다 다른 씨앗, UV 줄기의 폭과 길이
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
#include "res://scripts/shade.gdshaderinc"
uniform float amount; uniform vec3 wind; uniform vec3 eye; // 빗줄기는 카메라가 움직이는 만큼 기울어 보인다
const vec3 BOX = vec3(26.0, 15.0, 26.0);
varying float alpha;
void vertex() {
	vec3 vel = wind + vec3(0.0, -8.5 - COLOR.a * 2.5, 0.0); vec3 p = mod(COLOR.rgb * BOX + vec3(wind.x, vel.y, wind.z) * TIME - CAMERA_POSITION_WORLD, BOX) - BOX * vec3(.5, .4, .5) + CAMERA_POSITION_WORLD;
	vec3 to = p - CAMERA_POSITION_WORLD; float d = length(to); vec3 dir = normalize(vel - eye); vec3 rt = normalize(cross(dir, to)); float w = max(.0024, d * .0011); float L = clamp(length(vel - eye) * .030, .2, .8);
	alpha = min(1.0, .0042 / w + .25) * smoothstep(.8, 2.2, d) * smoothstep(12.5, 7.0, d) * step(fract(COLOR.r * 71.0 + COLOR.a), amount);
	if (max(abs(p.x), abs(p.z)) < 1490.0) { vec4 s = textureLod(shade_map, (p.xz / 2.5 + 600.5) / 1201.0, 0.0); alpha *= mix(smoothstep(.45, .75, s.a), 1.0, smoothstep(5.0, 8.0, p.y - s.g * 127.5)); } // 다리 밑에는 비가 들지 않는다
	VERTEX = alpha > .001 ? p + rt * w * UV.x + dir * L * UV.y : vec3(0.0); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { float s = 1.0 - abs(UV.x); ALBEDO = mix(sky_hor * 1.25 + .06, vec3(.34, .32, .30), night_k); ALPHA = alpha * s * smoothstep(-.5, .1, UV.y) * smoothstep(.5, .3, UV.y) * .62; }
