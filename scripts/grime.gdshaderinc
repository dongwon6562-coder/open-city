// 몸과 옷에 남은 흔적(grime.gd): 흙, 먼지, 그을음, 피. 기본 자세의 자리에 묻으므로 몸이 움직여도 따라다닌다
float lay_on(float m, float n, float e) { return smoothstep(n - e, n + e, m * 1.02) * smoothstep(0.0, .06, m); } // 얼룩덜룩하게 덮인다
float drops(vec2 p, float k, float cell) { // 튄 방울: 큰 것은 드물고 아래로 조금 흐른다
	vec2 q = p / cell, i = floor(q), f = q - i; vec2 r = h22(i + 3.0), s = h22(i + 57.0); vec2 d = f - (.25 + .5 * r); d.y *= d.y < 0.0 ? .55 : 1.0; float rad = (.06 + .24 * s.x * s.x) * step(s.y, k); return smoothstep(rad, rad * .6, length(d)) * step(.001, rad);
}
float wound(vec3 p, float side, vec4 g, float n) { // 천에 번진 피: 아래로 길게 흐른다
	if (g.w < .01) return 0.0; vec2 d = p.xy - g.xy; d.y *= d.y < 0.0 ? .42 : 1.25; d.x *= d.y < 0.0 ? 1.0 + .5 * smoothstep(0.0, .1, -d.y) : 1.0; float r = .014 + .085 * g.w; return smoothstep(r, r * .80, length(d) + (n - .5) * r * 1.1) * smoothstep(-.35, .15, side * sign(g.z));
}
// 색, 거칠기, 윤기를 바꾼다. skin이면 살. a = 높낮이를 더할 두께(m)
void grime(inout vec3 c, inout float rough, inout float spec, bool skin, vec3 p, vec2 uv, out float thick) {
	thick = 0.0; float low = fract(stain.x) * 1.02, tone = floor(stain.x), dry = blot.z; vec4 w; float n, big, side = 1.0, red = 0.0;
#ifdef FACE
	vec2 f = (uv - vec2(.6345, .18)) / vec2(.365, .6875), q = f * vec2(.46, .62); float la = (f.y - .49); big = vn(q * 34.0); n = clamp((big * .5 + vn(q * 110.0) * .3 + vn(q * 330.0) * .2 - .5) * 1.7 + .5, 0.0, 1.0); // 그림에서 x는 위에서 아래, y는 옆
	float fr = smoothstep(.17, .08, abs(la)), knob = smoothstep(.10, .0, length((f - vec2(.64, .49)) * vec2(.8, 1.3))) + smoothstep(.13, .02, abs(f.x - .42)) + smoothstep(.07, .02, abs(f.x - .86)); // 이마, 코, 턱이 먼저 닿는다
	w = vec4(fr * (.42 + .5 * knob), smoothstep(.16, .30, abs(la)), smoothstep(.05, .16, la), smoothstep(.05, .16, -la)) * .8; low = 0.0;
	if (stain.w > .01) { // 코피와 찢어진 눈썹
		float a = stain.w, wob = (vn(vec2(f.x * 26.0, 3.0)) - .5) * .018; float run = .685 + .30 * a; float nose = smoothstep(.0105, .0055, abs(abs(la + wob * .5) - .012) - .004 * n * a) * smoothstep(.672, .682, f.x) * smoothstep(run, run - .05, f.x + n * .05);
		float y0 = la + .078 + wob * 1.2, end = .47 + .42 * max(a - .3, 0.0); float cut = smoothstep(.006 + .010 * n, .003, abs(y0 + smoothstep(.5, .62, f.x) * .022)) * smoothstep(.47, .48, f.x) * smoothstep(end, end - .05, f.x + n * .04) * step(.3, a);
		float smear = smoothstep(.55, .9, n) * smoothstep(.06, .02, length((f - vec2(.70, .505)) * vec2(1.0, .8))) * a * .8; red = max(max(nose, cut), smear); }
	red = max(red, drops(q, blot.x * .55 * fr, .017));
#else
	float ax = abs(p.x), arm = smoothstep(.20, .30, ax), leg = smoothstep(.95, .80, p.y) * (1.0 - arm), z = p.z - arm * .022 - 1.42 * max(ax - .37, 0.0) - .026 * leg, zn = z / mix(mix(.10, .065, leg), .045, arm); big = n3(vec3(p.x * .8 + p.y * .6, p.y * .8 - p.x * .6, p.z) * 15.0); vec3 o = p + (big - .5) * .05; // 잡음의 칸이 보이지 않게 층마다 돌리고 비튼다
	float mid = n3(mat3(vec3(.36, .48, -.80), vec3(-.80, .60, .0), vec3(.48, .64, .60)) * o * 41.0), fine = n3(mat3(vec3(.60, .0, .80), vec3(.64, .60, -.48), vec3(-.48, .80, .36)) * (o + mid * .006) * 118.0); n = clamp((big * .46 + mid * .34 + fine * .20 - .5) * 1.8 + .5, 0.0, 1.0); side = clamp(zn, -1.0, 1.0);
	float fr = smoothstep(.0, .9, zn), bk = smoothstep(.0, .9, -zn); float knee = smoothstep(.13, .03, abs(p.y - .50)), seat = smoothstep(.14, .04, abs(p.y - .90)) * (1.0 - arm), top_ = smoothstep(.16, .05, abs(p.y - 1.34)) * (1.0 - arm);
	w = vec4(fr * (.66 + .30 * knee + .26 * arm + .12 * top_), bk * (.62 + .36 * seat + .30 * top_ + .12 * arm), smoothstep(.05, .17, p.x), smoothstep(.05, .17, -p.x)); w.zw *= .62 + .30 * arm + .30 * smoothstep(.16, .05, abs(p.y - .88));
	float up = smoothstep(.35, 1.25, p.y); low *= smoothstep(.52, .03, p.y + (big - .5) * .22); red = max(wound(p, side, gash, n), wound(p, side, gash2, n)); red = max(red, drops(p.xy + p.zz * .3, blot.x * .5 * up * smoothstep(-.1, .5, side), .032)); red = max(red, drops(p.xy * 1.9 + p.zz + 5.0, blot.x * .4 * up * smoothstep(-.1, .5, side), .032));
	if (blot.y > .01 && ax > .36) red = max(red, .9 * lay_on(blot.y * .85 * smoothstep(.43, .58, ax), .12 + .88 * n, .12)); // 손
#endif
	float m = max(max(soil.x * w.x, soil.y * w.y), max(max(soil.z * w.z, soil.w * w.w), low)); float film = stain.y * (.45 + .55 * n); // 먼지는 얇게 고루
	vec3 T = tone < .5 ? vec3(.104, .060, .030) : tone < 1.5 ? mix(vec3(.085, .062, .034), vec3(.085, .125, .030), smoothstep(.42, .70, n)) : tone < 2.5 ? vec3(.40, .32, .21) : tone < 3.5 ? vec3(.78, .82, .88) : vec3(.150, .142, .130); T *= .78 + .5 * n; // 진흙, 풀물, 모래, 눈, 길바닥의 때
	bool snow = tone > 2.5 && tone < 3.5; float k = lay_on(m, .16 + .84 * n, snow ? .05 : .13); k *= tone > 3.5 ? .60 : tone > .5 && tone < 1.5 ? .74 : snow ? .90 : .93; float haze = m * (snow ? .10 : .46);
	c = mix(c, vec3(.27, .245, .21), film * .62); c = mix(c, T * 1.15, haze * (1.0 - k)); c = mix(c, T * mix(1.0, .52, blot.w * step(tone, 1.5)), k); rough = mix(rough, mix(.95, .42, blot.w * step(tone, 1.5)), max(k, film * .7)); spec = mix(spec, mix(.10, .24, blot.w * step(tone, 1.5)), max(k, film * .7)); thick = k * (.3 + n) * (tone > 3.5 ? .0002 : .0011);
	if (stain.z > .01) { float s = skin ? lay_on(stain.z * .50, .08 + .92 * n, .20) * .62 : lay_on(stain.z * .86, .05 + .95 * n, .22) * .85; c = mix(c, skin ? vec3(.030, .030, .032) : vec3(.013, .012, .011), s * .92); rough = mix(rough, .95, s); spec *= 1.0 - .7 * s; } // 그을음. 살은 번진 얼룩만 져서 낯빛이 통째로 바뀌지 않게
	if (red > .004) { vec3 B = mix(vec3(.120, .0045, .0035), vec3(.042, .0100, .0060), dry) * (skin ? 1.15 : .66); if (!skin) B = min(B, c * vec3(.75, .5, .5) + vec3(.006, .0, .0)); c = mix(c, mix(c * vec3(.55, .05, .04), B, .78), red); rough = mix(rough, mix(skin ? .20 : .38, .78, dry), red); spec = mix(spec, mix(skin ? .55 : .22, .15, dry), red); }
}
