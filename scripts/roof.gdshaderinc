// 옥상 바닥: 가까이서(roof.gdshader)와 멀리서(far.gdshaderinc) 같은 모습. id 건물 번호, q 모서리에서 잰 미터, s 옥상의 크기
float rh(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float rn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(rh(i), rh(i + vec2(1.0, 0.0)), f.x), mix(rh(i + vec2(0.0, 1.0)), rh(i + vec2(1.0, 1.0)), f.x), f.y); }
vec3 roof_at(float id, vec2 q, vec2 s, float dist) {
	float k = fract(id * 7.13 + .11), h = fract(id * 23.7); vec2 o = q + id * 97.0; float fine = clamp(1.3 - dist / 260.0, 0.0, 1.0);
	vec3 c = k < .34 ? vec3(.060, .060, .063) : k < .60 ? vec3(.165, .155, .140) : k < .78 ? vec3(.235, .235, .23) : k < .88 ? vec3(.33, .33, .32) : vec3(.125, .095, .078); c *= .82 + .36 * h; // 타르, 자갈, 은색 칠, 흰 막, 낡은 갈색
	float st = rn(o * .16) * .6 + rn(o * .47) * .4; c *= mix(1.0, .62 + .62 * st, .85); // 물이 고였다 마른 자국
	vec2 pc = o / vec2(6.5, 4.8); vec2 pi = floor(pc); float ph = rh(pi + 3.0); vec2 pf = fract(pc); float patch_ = step(.80, ph) * step(.12, pf.x) * step(pf.x, .35 + .5 * rh(pi + 9.0)) * step(.15, pf.y) * step(pf.y, .4 + .5 * rh(pi + 5.0)); c = mix(c, c * (ph > .9 ? .55 : 1.7) + .01, patch_ * .8); // 땜질
	float seam = abs(fract((h > .5 ? o.x : o.y) / 1.05) - .5); c *= 1.0 - .22 * smoothstep(.44, .49, seam) * fine * step(k, .9);
	vec2 e = min(q, s - q); float ed = min(e.x, e.y); c *= mix(.66, 1.0, smoothstep(.2, 2.2, ed)); // 난간 밑 그늘과 때
	return c;
}
