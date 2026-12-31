shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// 땅에 찍힌 발자국과 핏자국. INSTANCE_CUSTOM.x = 모양(0 갈라진 발굽, 1 발바닥과 발가락, 2 통발굽, 3 토끼, 4 파헤친 자리, 5 핏자국), y = 살펴봐서 또렷해진 정도, z = 씨앗
varying flat vec4 cu; varying float far;
void vertex() { cu = INSTANCE_CUSTOM; far = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD); }
float el(vec2 p, vec2 c, vec2 r) { vec2 d = (p - c) / r; return 1.0 - smoothstep(.75, 1.05, length(d)); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = 0.0; // p.y 앞이 +
	if (cu.x < .5) { a = max(el(p, vec2(-.27 + .10 * p.y, .05), vec2(.22, .72)), el(p, vec2(.27 - .10 * p.y, .05), vec2(.22, .72))); }
	else if (cu.x < 1.5) { a = el(p, vec2(0.0, -.35), vec2(.52, .42)); for (int i = 0; i < 4; i++) { float t = float(i) - 1.5; a = max(a, el(p, vec2(t * .36, .38 - abs(t) * .16), vec2(.17, .24))); a = max(a, .7 * el(p, vec2(t * .40, .76 - abs(t) * .18), vec2(.05, .12))); } }
	else if (cu.x < 2.5) { a = el(p, vec2(0.0), vec2(.7, .85)) * (1.0 - .8 * el(p, vec2(0.0, -.35), vec2(.36, .75))); }
	else if (cu.x < 3.5) { a = max(max(el(p, vec2(-.4, .35), vec2(.18, .5)), el(p, vec2(.4, .35), vec2(.18, .5))), max(el(p, vec2(-.08, -.5), vec2(.14, .2)), el(p, vec2(.12, -.75), vec2(.14, .2)))); }
	else { float r = length(p) + .55 * (n2(p * 2.6 + cu.z * 31.0) - .5) + .3 * (n2(p * 7.0 + cu.z * 17.0) - .5); a = 1.0 - smoothstep(.45, .8, r); if (cu.x < 4.5) a *= .5 + .5 * n2(p * 9.0 + cu.z * 9.0); }
	vec3 c = cu.x > 4.5 ? vec3(.050, .003, .002) : vec3(.012, .008, .005); float k = cu.x > 4.5 ? .82 : .62; float lit = clamp(cu.y, 0.0, 1.0);
	c = mix(c, vec3(1.0, .62, .16) * (.75 + .25 * sin(TIME * 3.0 + cu.z * 9.0)), lit * .85); k = mix(k, .9, lit);
	ALBEDO = c; ALPHA = a * k * (1.0 - smoothstep(24.0, 32.0, far));
}
