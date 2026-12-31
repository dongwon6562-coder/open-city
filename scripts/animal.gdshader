shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 네 발 짐승: 다리 관절, 목, 머리, 꼬리를 꼭짓점마다의 무게로 굽힌다. 털 무늬는 몸의 자리로 셈한다
// INSTANCE_CUSTOM = (걸음 0~1, 걸음 크기, 고개 숙임, 무늬 번호 + 씨앗), COLOR = 털색, a = 꼬리와 귀의 빠르기
#include "shade.gdshaderinc"
uniform vec2 piv[9]; // 앞다리 위·아래·발, 뒷다리 위·아래·발, 목, 머리, 꼬리 (y, z)
uniform float tall = 1.3; uniform float down_n = 1.2; uniform float down_h = .3; uniform float kind = 0.0; // 0 소, 1 말, 2 사슴, 3 개
varying vec3 op; varying vec3 on; varying vec3 wp; varying flat vec4 cu; varying flat vec3 coat; varying vec4 cls; varying flat float dist;
void turn(inout vec3 p, inout vec3 n, vec2 c, float a) { float s = sin(a), k = cos(a); float y = p.y - c.x, z = p.z - c.y; p.y = c.x + y * k + z * s; p.z = c.y + z * k - y * s; n = vec3(n.x, n.y * k + n.z * s, n.z * k - n.y * s); }
void vertex() {
	op = VERTEX; on = NORMAL; cu = INSTANCE_CUSTOM; coat = COLOR.rgb; cls = vec4(UV, UV2); vec3 p = VERTEX, n = NORMAL; float A = cu.y, run = smoothstep(.42, .62, A), t = TIME * (.6 + COLOR.a) + fract(cu.w) * 40.0;
	int leg = int(CUSTOM0.w + .5);
	if (leg > 0) {
		bool fr = leg < 3; float walk = leg == 4 ? .5 : leg == 3 ? .0 : leg == 1 ? .25 : .75; float gal = leg == 3 ? .0 : leg == 4 ? .12 : leg == 1 ? .42 : .56; // 걷기와 달리기의 발 순서
		float ph = fract(cu.x + mix(walk, gal, run)), duty = mix(.62, .38, run), up, lift = 0.0;
		if (ph < duty) up = 1.0 - 2.0 * ph / duty; else { float s = (ph - duty) / (1.0 - duty); up = -cos(s * PI); lift = sin(s * PI); lift *= 1.25 - s * .5; }
		up *= A; float fold = lift * A * (fr ? 2.4 : 1.9); int b = fr ? 0 : 3; vec3 w = CUSTOM0.xyz;
		turn(p, n, piv[b + 2], -(fold * .9 - up * .35 * (1.0 - step(.01, lift))) * w.z);
		turn(p, n, piv[b + 1], -fold * w.y * (fr ? 1.0 : 1.0));
		turn(p, n, piv[b], (up + fold * (fr ? .45 : .55)) * w.x);
	}
	float g = cu.z; // 귀, 머리, 목, 꼬리
	if (abs(CUSTOM1.w) > .5) p.xz += vec2(CUSTOM1.w, .4) * .012 * tall * pow(max(sin(t * 1.7 + CUSTOM1.w), 0.0), 12.0) * smoothstep(.06, .14, abs(op.x));
	float nod = sin(cu.x * TAU * 2.0) * .05 * smoothstep(.05, .3, A) + sin(t * .7) * .03 + g * sin(t * 5.0) * .02;
	turn(p, n, piv[7], (-g * down_h * -1.0 + nod) * -CUSTOM1.y); turn(p, n, piv[6], -(g * down_n + nod - run * .18) * CUSTOM1.x);
	if (CUSTOM1.z > 0.0) { bool dg = kind > 2.5 && kind < 3.5 || kind > 5.5 && kind < 6.5; float wag = dg ? sin(t * (kind > 5.0 ? 2.0 : 9.0)) * (.25 + .5 * g * 0.0 + COLOR.a * .35) : sin(t * 1.3) * .22 + sin(t * 3.1) * .1; float a = wag * CUSTOM1.z; vec2 q = vec2(p.x, p.z - piv[8].y); if (dg) { p.x += (q.y * sin(a)); } else { p.x += (p.y - piv[8].x) * sin(a); } p.z -= run * CUSTOM1.z * .22 * tall * .4; }
	p.y += (abs(sin(cu.x * TAU)) * .02 + run * sin(cu.x * TAU + 1.0) * .05) * tall * smoothstep(.05, .5, A) + sin(t * 1.9) * .003;
	VERTEX = p; NORMAL = n; wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz; dist = length(MODEL_MATRIX[3].xyz - CAMERA_POSITION_WORLD);
}
float h31(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void fragment() {
	vec3 q = op / tall; float pat = floor(cu.w), seed = fract(cu.w) * 90.0, near = 1.0 - smoothstep(9.0, 26.0, dist); vec3 c = coat; float rough = .78, spec = .22;
	float leg = 1.0 - smoothstep(.20, .42, q.y), low = smoothstep(.66, .50, q.y) * smoothstep(-.15, -.75, on.y) * smoothstep(.40, .47, q.y); vec3 white = vec3(.70, .67, .61);
	if (kind < .5) { // 소
		if (pat < .5) { float m = n3(op * vec3(2.6, 2.3, 2.1) + seed) + .28 * n3(op * 6.5 + seed) - .14; c = mix(vec3(.022, .019, .018), white, smoothstep(.45, .48, m + leg * .35 + low * .2)); c = mix(c, white, step(.78, 1.0 - abs(op.x) * 9.0) * step(1.02, op.z)); } // 얼룩
		else if (pat < 1.5) { c = mix(c, white, max(smoothstep(1.0, 1.08, op.z + n3(op * 9.0) * .08) * step(abs(op.x), .115), max(low * .9, leg * step(q.y, .2)))); } // 얼굴이 흰 붉은 소
		if (op.y > 1.44 && abs(op.x) < .1) c *= .9 + .2 * n3(op * 40.0);
	} else if (kind < 1.5) { // 말
		c *= .82 + .3 * n3(op * 3.0 + seed); if (pat < .5) c = mix(c, vec3(.018, .014, .012), smoothstep(.55, .28, q.y)); else if (pat < 1.5) c = mix(c, white, leg * step(q.y, .24 + .05 * n3(op * 20.0))); else c = mix(c, c * .4, leg * .8 + .25 * smoothstep(.45, .7, n3(op * 14.0 + seed)) * .6);
		if (fract(seed * 1.7) > .4) c = mix(c, white, smoothstep(.030, .020, abs(op.x + .006 * sin(op.y * 40.0))) * smoothstep(1.24, 1.30, op.z)); c = mix(c, vec3(.03, .025, .024), smoothstep(1.46, 1.54, op.z) * .85);
	} else if (kind < 2.5) { // 사슴
		c *= .85 + .3 * n3(op * vec3(9.0, 9.0, 5.0) + seed); float back = smoothstep(.2, .9, on.y); c = mix(c, c * .62, back * .6); c = mix(c, white, max(low, smoothstep(.40, .50, op.z) * smoothstep(-.35, -.7, on.y) * step(op.y, 1.22))); c = mix(c, white, step(op.z, -.45) * smoothstep(-.1, -.7, on.z) * smoothstep(.075, .05, abs(op.x)) * step(.66, op.y) * step(op.y, .84));
		c = mix(c, vec3(.03, .025, .022), smoothstep(.835, .865, op.z)); c = mix(c, white * .9, smoothstep(.026, .012, length(vec3(abs(op.x) - .05, op.yz - vec2(1.225, .705)))) * .5); if (pat > .5) { c *= vec3(.86, .70, .55); vec2 g = op.zy * vec2(17.0, 19.0) + .35 * vec2(n3(op * 9.0), n3(op * 8.0 + 3.0)); g.x += .5 * mod(floor(g.y), 2.0); c = mix(c, white, smoothstep(.19, .10, length(fract(g) - .5)) * .6 * smoothstep(.68, .74, op.y) * smoothstep(.34, .26, op.z)); }
	} else if (kind > 3.5) { // 곰, 멧돼지, 늑대, 토끼
		float m = n3(op * vec3(9.0, 8.0, 5.0) + seed), up = smoothstep(-.3, .8, on.y);
		if (kind < 4.5) { c *= .78 + .45 * m; c = mix(c, vec3(.15, .085, .040), smoothstep(piv[7].y + .10, piv[7].y + .19, op.z) * (.75 + .25 * m)); c = mix(c, c * .55, leg * .7); c *= 1.0 + .35 * up; } // 주둥이가 누런 곰
		else if (kind < 5.5) { float st = n3(op * vec3(70.0, 18.0, 9.0) + seed); c *= .55 + .8 * n3(op * vec3(120.0, 40.0, 22.0) + seed); c = mix(c, c * 1.5 + .006, smoothstep(.5, .8, st) * .35); c = mix(c, vec3(.018, .015, .013), leg * .85); c = mix(c, vec3(.020, .017, .015), smoothstep(piv[7].y + .06, piv[7].y + .22, op.z) * .6); } // 빳빳한 털
		else if (kind < 6.5) { c *= .75 + .5 * m; c = mix(c, c * .22, smoothstep(.0, .75, on.y + m * .5 - .2) * smoothstep(.55, .8, q.y)); c = mix(c, white * .5, max(low * .8, leg * .35)); c = mix(c, white * .6, smoothstep(piv[7].y - .02, piv[7].y + .06, op.z) * smoothstep(.15, -.35, on.y)); c = mix(c, vec3(.02), smoothstep(-.02, -.12, op.z - piv[8].y + .22) * .6); }
		else { c *= .7 + .6 * n3(op * vec3(60.0, 60.0, 34.0) + seed); c = mix(c, white, smoothstep(-.2, -.75, on.y)); }
	} else { // 개
		c *= .8 + .4 * n3(op * vec3(14.0, 14.0, 7.0) + seed);
		if (pat < .5) c = mix(c, c * 1.5 + .06, max(low, leg * .5)); else if (pat < 1.5) { float m = n3(op * vec3(6.0, 5.0, 4.6) + seed); c = mix(c, white, max(step(.55, m) * step(.3, op.y), max(leg, smoothstep(.02, .012, abs(op.x)) * step(.42, op.z)))); } else { c = mix(c, vec3(.38, .19, .08), max(leg, max(low, step(.47, op.z) * step(op.y, .69)))); c = mix(c, vec3(.38, .19, .08), smoothstep(.012, .007, length(vec3(abs(op.x) - .028, op.yz - vec2(.748, .468))))); }
		c = mix(c, c * .6, smoothstep(.012, .0, abs(op.x) - .10 + op.y * 0.0) * 0.0);
	}
	float fine = n3(op * vec3(150.0, 26.0, 60.0)) - .5, hair = smoothstep(.35, .62, cls.x + fine * .5), skin = smoothstep(.25, .75, cls.y), hoof = smoothstep(.35, .65, cls.z), furs = 1.0 - max(skin, hoof);
	vec3 hc = kind < .5 ? c * .7 : pat < .5 ? vec3(.016, .013, .012) : c * .45 + .006; c = mix(c, hc, hair); rough = mix(rough, .5, hair); spec += hair * .13;
	c = mix(c, kind < .5 ? mix(vec3(.40, .25, .21), vec3(.05), step(fract(seed * 3.1), .4) * step(1.3, op.z)) : vec3(.05, .04, .04), skin); rough = mix(rough, .5, skin); c = mix(c, kind > 2.5 ? vec3(.015) : vec3(.045, .037, .032), hoof); rough = mix(rough, kind > 2.5 ? .28 : .45, hoof);
	if (kind > 6.5) { c = mix(c, white * .95, skin); } // 토끼의 솜꼬리
	if (kind > 4.5 && kind < 5.5 && cls.w > 1.5) { c = vec3(.55, .50, .38); rough = .35; furs = .0; } // 엄니
	else if (cls.w > 1.5) { c = kind < 1.5 ? mix(vec3(.5, .44, .33), vec3(.08), smoothstep(1.56, 1.63, op.y)) : mix(vec3(.17, .11, .07), vec3(.42, .35, .26), smoothstep(1.4, 1.75, op.y)); rough = .5; furs = .0; } else if (cls.w > .5) { c = vec3(.010, .006, .004); rough = .06; spec = .7; furs = .0; }
	// 털결: 몸을 따라 뒤와 아래로 누운 가는 줄
	vec3 f = hair > .5 ? op * vec3(240.0, 14.0, 240.0) : op.y / tall < .5 ? op * vec3(260.0, 38.0, 260.0) : op * vec3(230.0, 170.0, 42.0) + vec3(0.0, op.z * 60.0, 0.0); f /= mix(1.0, tall, .5);
	float fa = near > .01 ? n3(f) : .5, fb = near > .01 ? n3(f * .37 + 7.0) : .5; c *= 1.0 + ((fa - .5) * .55 + (fb - .5) * .45) * near * furs * .9;
	float open = sky_vis(wp, vec3(0.0)); vec3 nn = normalize(NORMAL); float rim = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 3.0);
	c *= mix(.55, 1.0, smoothstep(-1.0, .1, (INV_VIEW_MATRIX * vec4(nn, 0.0)).y)); c += c * rim * furs * .8;
	c *= 1.0 - .35 * smoothstep(.03, .0, op.y) - .25 * leg * furs * n3(op * 12.0); rough = mix(rough, rough * .6, wet_k); c *= 1.0 - .25 * wet_k * furs;
	if (near > .01) nn = normalize(nn + (vec3(dFdx(fa), dFdy(fa), 0.0) * .0 + vec3(fa - .5, fb - .5, 0.0) * .35 * near * furs));
	ALBEDO = c; NORMAL = nn; ROUGHNESS = rough; SPECULAR = spec; AO = mix(.35, 1.0, open); AO_LIGHT_AFFECT = .1;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
