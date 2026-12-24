shader_type spatial;
render_mode cull_back;
// 땅 한 장: 길까지의 거리(sdf)로 차도, 연석, 보도를 가르고 바닥 종류(gnd)로 잔디, 모래, 콘크리트, 숲을 섞는다
uniform sampler2D sdf : filter_linear, repeat_disable;
uniform sampler2D gnd : filter_linear, repeat_disable;
uniform sampler2D asph : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D asph_n : filter_linear_mipmap;
uniform sampler2D pave : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D pave_n : filter_linear_mipmap;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D grass_n : filter_linear_mipmap;
uniform sampler2D conc : source_color, filter_linear_mipmap_anisotropic;
uniform float wet = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 p = wp.xz; vec2 us = (p / 2.0 + 750.5) / 1501.0; float d = texture(sdf, us).r; vec4 g = texture(gnd, (p / 2.5 + 600.5) / 1201.0);
	float out_ = smoothstep(1500.0, 1512.0, max(abs(p.x), abs(p.y))); d = mix(d, 40.0, out_); g = mix(g, vec4(0.0, 0.0, 0.0, .8), out_); // 지도 끝 너머는 숲
	float dist = length(VERTEX); vec3 n = normalize(wn); float steep = smoothstep(.86, .72, n.y);
	float big = texture(conc, p * .011).r; float mid = texture(conc, p * .047).g; float v = (big * .6 + mid * .4) * 2.0; // 넓은 얼룩
	// 풀, 숲, 모래, 바위
	vec3 gt = texture(grass, p / 6.0).rgb; vec3 c = gt * mix(vec3(.46, .54, .36), vec3(.62, .62, .42), clamp(v - .55, 0.0, 1.0)) * 1.05; vec3 nm = texture(grass_n, p / 6.0).rgb; float bump = .7;
	c = mix(c, gt * vec3(.52, .44, .30) * (.7 + .4 * v), g.a * .8);
	vec3 st = texture(conc, vec2(p.x + p.y, wp.y * 1.6) / 9.0).rgb; vec3 rock = st * mix(vec3(.50, .46, .41), vec3(.36, .33, .30), fract(wp.y * .31 + mid)); c = mix(c, rock, steep);
	float shore = smoothstep(2.1, 1.3, wp.y + (mid - .5) * .8) * (1.0 - g.r); c = mix(c, rock * .8, g.r * smoothstep(1.9, 1.5, wp.y)); g.r *= smoothstep(1.5, 1.9, wp.y);
	// 위: 도심 물가는 돌
	 vec3 sandc = texture(conc, p / 7.0).rgb * vec3(.74, .63, .46); float sand = max(g.g, shore * step(d, 60.0));
	c = mix(c, sandc, sand); c = mix(c, c * .55, smoothstep(.5, -.1, wp.y)); bump *= 1.0 - sand * .6;
	c = mix(c, texture(conc, p / 8.0).rgb * vec3(.30, .30, .29) * (.75 + .35 * v), g.b);
	float rough = 1.0; float spec = .15;
	// 보도
	float walk = clamp(g.r * 1.3, 0.0, 1.0) * step(0.0, d + .3); vec3 pv = texture(pave, p / 4.0).rgb * (.70 + .22 * v); c = mix(c, pv, walk); nm = mix(nm, texture(pave_n, p / 4.0).rgb, walk); bump = mix(bump, 1.0, walk);
	// 차도와 연석
	float aa = clamp(dist * .004, .02, 1.5); float road = smoothstep(aa, -aa, d);
	if (d < 1.6 + aa) {
		vec3 a = texture(asph, p / 8.0).rgb; float patch_ = smoothstep(.60, .64, big + mid * .25); a *= mix(1.0, .84, patch_) * (.86 + .24 * v); a = mix(a, a * .72, smoothstep(-.75, -.2, d)); // 배수로의 때
		c = mix(c, a, road); nm = mix(nm, texture(asph_n, p / 8.0).rgb, road); bump = mix(bump, .8, road); walk = mix(walk, 1.0, road);
		float curb = smoothstep(aa, -aa, abs(d - .17) - .17) * step(d, 1.5); vec3 cc = texture(conc, p * .4).rgb * vec3(.74, .73, .70); c = mix(c, cc, curb * (1.0 - smoothstep(60.0, 160.0, dist)));
		if (dist < 70.0) { float e = 1.0 / 1501.0; vec2 gr = vec2(texture(sdf, us + vec2(e, 0.0)).r - d, texture(sdf, us + vec2(0.0, e)).r - d); float lip = smoothstep(.0, .05, d) * smoothstep(.16, .08, d); n = normalize(n - vec3(gr.x, 0.0, gr.y) * lip * .9); }
	}
	float w = wet * max(road, walk * .8); ROUGHNESS = mix(rough, .16, w * (.7 + .3 * (1.0 - v * .5))); SPECULAR = mix(spec, .7, w); c *= mix(1.0, .6, wet * mix(.5, 1.0, max(road, walk)));
	vec2 b = (nm.rg * 2.0 - 1.0) * bump * clamp(1.4 - dist / 60.0, 0.0, 1.0); n = normalize(n + vec3(b.x, 0.0, -b.y) * .8);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); ALBEDO = c;
}
