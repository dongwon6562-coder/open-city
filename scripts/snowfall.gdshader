shader_type spatial;
// 눈송이: 빗줄기(rain.gdshader)처럼 카메라 둘레 상자를 되풀이해 떨어지며 흔들린다. 차로 달리면 길게 늘어져 보인다
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
#include "res://scripts/shade.gdshaderinc"
uniform float amount; uniform vec3 drift; uniform vec3 eye; uniform vec2 gale; // drift 바람에 밀린 거리(쌓아 온 값), gale 지금 바람
const vec3 BOX = vec3(20.0, 12.0, 20.0);
varying float alpha; varying float sz;
void vertex() {
	float s = COLOR.a; vec3 b = COLOR.rgb * BOX + drift * (.8 + .4 * s) + vec3(sin(TIME * (.9 + s) + COLOR.r * 40.0), 0.0, cos(TIME * (.7 + s) + COLOR.b * 40.0)) * .35; vec3 p = mod(b - CAMERA_POSITION_WORLD, BOX) - BOX * vec3(.5, .42, .5) + CAMERA_POSITION_WORLD;
	vec3 to = p - CAMERA_POSITION_WORLD; float d = length(to); vec3 vel = vec3(gale.x, -1.3 - .7 * s, gale.y) - eye; float sp = length(vel); vec3 dir = vel / sp; vec3 v = to / max(d, .01); vec3 rt = normalize(cross(dir, v)); vec3 up = mix(normalize(cross(rt, v)), dir, smoothstep(3.0, 9.0, sp));
	float w = max(.010 + .014 * fract(s * 17.0), d * .0022); float L = w + min(sp * .010, .22) * smoothstep(3.0, 10.0, sp); sz = w;
	alpha = smoothstep(.5, 1.6, d) * smoothstep(10.0, 7.0, d) * step(fract(COLOR.r * 71.0 + s), amount) * mix(.95, .55, smoothstep(w, w * 4.0, L));
	if (max(abs(p.x), abs(p.z)) < 1490.0) { vec4 m = textureLod(shade_map, (p.xz / 2.5 + 600.5) / 1201.0, 0.0); alpha *= mix(smoothstep(.45, .75, m.a), 1.0, smoothstep(5.0, 8.0, p.y - m.g * 127.5)); }
	VERTEX = alpha > .001 ? p + rt * w * UV.x + up * L * UV.y * 2.0 : vec3(0.0); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { float r = length(vec2(UV.x, UV.y * 2.0)); ALBEDO = mix(max(sky_hor * 1.15, vec3(.0)) + .22, vec3(.30, .30, .32), night_k); ALPHA = alpha * smoothstep(1.0, .35, r); }
