shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// 땅에 찍힌 발자국과 핏자국. INSTANCE_CUSTOM.x = 모양(0 갈라진 발굽, 1 발바닥과 발가락, 2 통발굽, 3 토끼, 4 파헤친 자리, 5 핏자국), y = 살펴봐서 또렷해진 정도, z = 씨앗
uniform vec3 me = vec3(0.0); varying flat vec4 cu; varying float far; varying float near_;
void vertex() { cu = INSTANCE_CUSTOM; far = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	near_ = smoothstep(1.2, 2.2, distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz, me.xz));
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float k = 1.0 - mix(.1, 1.4, near_) / max(length(v.xyz), 2.0); vec4 c = PROJECTION_MATRIX * v, e = PROJECTION_MATRIX * vec4(v.xyz * k, 1.0); POSITION = vec4(c.xy, e.z / e.w * c.w, c.w); } // 풀에 가리지 않게 깊이만 눈 쪽으로 당긴다. 내 발치에서는 다리를 덮지 않게 조금만
float el(vec2 p, vec2 c, vec2 r) { vec2 d = (p - c) / r; return 1.0 - smoothstep(.75, 1.05, length(d)); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.8; float a = 0.0; // p.y 앞이 +. 네모는 1.8배 넓다(둘레에 번지는 빛 자리)
	if (cu.x < .5) { a = max(el(p, vec2(-.27 + .10 * p.y, .05), vec2(.22, .72)), el(p, vec2(.27 - .10 * p.y, .05), vec2(.22, .72))); }
	else if (cu.x < 1.5) { a = el(p, vec2(0.0, -.35), vec2(.52, .42)); for (int i = 0; i < 4; i++) { float t = float(i) - 1.5; a = max(a, el(p, vec2(t * .36, .38 - abs(t) * .16), vec2(.17, .24))); a = max(a, .7 * el(p, vec2(t * .40, .76 - abs(t) * .18), vec2(.05, .12))); } }
	else if (cu.x < 2.5) { a = el(p, vec2(0.0), vec2(.7, .85)) * (1.0 - .8 * el(p, vec2(0.0, -.35), vec2(.36, .75))); }
	else if (cu.x < 3.5) { a = max(max(el(p, vec2(-.4, .35), vec2(.18, .5)), el(p, vec2(.4, .35), vec2(.18, .5))), max(el(p, vec2(-.08, -.5), vec2(.14, .2)), el(p, vec2(.12, -.75), vec2(.14, .2)))); }
	else { float r = length(p) + .55 * (n2(p * 2.6 + cu.z * 31.0) - .5) + .3 * (n2(p * 7.0 + cu.z * 17.0) - .5); a = 1.0 - smoothstep(.45, .8, r); if (cu.x < 4.5) a *= .5 + .5 * n2(p * 9.0 + cu.z * 9.0); }
	vec3 c = cu.x > 4.5 ? vec3(.050, .003, .002) : vec3(.012, .008, .005); float k = cu.x > 4.5 ? .85 : .78; float lit = clamp(cu.y, 0.0, 1.0); float hot = lit * smoothstep(.0, .5, lit);
	float halo = pow(clamp(1.0 - length(p) / 1.75, 0.0, 1.0), 1.4) * .55 * hot; vec3 gold = vec3(2.6, 1.35, .22) * (.8 + .2 * sin(TIME * 3.0 + cu.z * 9.0)); // 햇빛 받은 낙엽보다 밝아야 보인다
	c = mix(c, gold, hot); k = mix(k, 1.0, hot); float al = max(a * k, halo);
	ALBEDO = mix(gold * .8, c, clamp(a * k / max(al, .001), 0.0, 1.0)); ALPHA = al * (1.0 - smoothstep(24.0, 32.0, far));
}
