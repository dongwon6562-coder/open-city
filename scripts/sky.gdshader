shader_type sky;
// 하늘: 해 쪽 지평선은 덥고 반대쪽은 차다. 구름은 해를 향해 짙은 정도를 따라가 스스로 그늘진다
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_col : source_color;
uniform vec3 sun_dir;
uniform float stars; // 밤의 정도 (구름에 가리면 별이 준다)
uniform float night; uniform float city; // 도시 불빛이 하늘에 번지는 정도
uniform float drift;
uniform float cloud;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable; // R 뭉게구름 G 잔 결 B 새털구름

float h21(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float puff(vec2 q, float lod) { return textureLod(clouds, q, lod).r + (textureLod(clouds, q * 5.3 + drift * .02, lod).g - .5) * .20; }
void sky() {
	vec3 e = EYEDIR; float h = max(e.y, 0.0); float d = max(dot(e, sun_dir), 0.0); float up = 1.0 - exp(-h * mix(3.4, 6.5, smoothstep(.55, .12, sun_dir.y) * (1.0 - night)));
	float low = smoothstep(.55, .12, sun_dir.y) * (1.0 - night) * (1.0 - cloud); float side = dot(normalize(e.xz + 1e-5), normalize(sun_dir.xz + 1e-5)) * .5 + .5; // 해 질 녘에만 방향에 따라 갈린다
	vec3 cool = mix(horizon, mix(top * 1.25, vec3(dot(horizon, vec3(.33))) * vec3(.98, 1.0, 1.06), .55), .72); vec3 hz = mix(horizon, mix(cool, horizon * 1.12, smoothstep(.15, .95, side)), low);
	vec3 c = mix(hz, top, up) * mix(vec3(1.0), vec3(.94, 1.10, .96), 4.0 * up * (1.0 - up) * low); c += sun_col * (1.0 - cloud * .92) * (1.0 - night) * (pow(d, 5.0) * .10 * (1.0 + low) + pow(d, 40.0) * .22 + pow(d, 400.0) * .5);
	vec3 glow = vec3(1.0, .58, .30) * city * night; c += glow * (.055 * exp(-h * 7.0) + .010);
	float veil = 0.0;
	if (e.y > .004) {
		float lod = AT_CUBEMAP_PASS ? 3.0 : 0.0; float far = 1.0 / (e.y + .07); vec2 p = e.xz * far; float seen = smoothstep(.0, .16, e.y);
		vec4 s2 = textureLod(clouds, p * .05 + vec2(drift * .006, .3), lod); float ci = s2.b * .34 * (1.0 - cloud) * seen; c = mix(c, mix(hz, sun_col, .45) * mix(1.0, .10, night) + sun_col * pow(d, 12.0) * .3 * (1.0 - night), ci); veil = ci;
		vec2 q = p * .085 + drift * vec2(.020, .013); float n = puff(q, lod + min(far * .12, 1.5)); float lo = mix(.53, -.06, cloud); float wd = mix(.30, .55, cloud); float a = smoothstep(lo, lo + wd * .55, n);
		if (a > .003) { // 두께: 가운데는 해를 가려 어둡고 가장자리는 해를 받아 빛난다
			float thick = clamp((n - lo) / (1.0 - lo), 0.0, 1.0); vec2 to = sun_dir.xz / (sun_dir.y + .35) * .011; float s = 0.0;
			for (int i = 1; i <= (AT_CUBEMAP_PASS || cloud > .7 ? 1 : 3); i++) s += clamp((puff(q + to * float(i), lod + 1.0) - lo) / (1.0 - lo), 0.0, 1.0) * (AT_CUBEMAP_PASS || cloud > .7 ? 3.0 : 1.0);
			float T = exp(-s * 1.5 - thick * .5); vec3 amb = mix(hz, top, .35) * mix(.92, .62, thick);
			vec3 day = amb * mix(1.0, .95, cloud) + sun_col * T * (.62 + .55 * pow(d, 8.0)) * (1.0 - cloud * .93); day *= 1.0 - .30 * cloud * (thick - .5);
			vec3 nite = mix(hz, top, .4) * .8 + sun_col * T * .045 * (1.0 - cloud) + glow * .030 * (.6 + thick); a *= mix(1.0, seen, .85 - .5 * cloud) * .97; c = mix(c, mix(day, nite, night), a); veil = max(veil, a);
		}
	}
	if (!AT_CUBEMAP_PASS) {
		float open = 1.0 - veil;
		if (stars > .02 && e.y > .0) {
			vec3 ad = abs(e); vec2 g = (ad.y > .6 ? e.xz / ad.y : ad.x > ad.z ? e.yz / ad.x + 7.0 : e.xy / ad.z + 17.0) * 110.0; vec2 id = floor(g); float s = h21(id); vec2 o = vec2(h21(id + 3.1), h21(id + 8.7)) * .6 + .2;
			float m = pow(h21(id + 21.0), 6.0); c += mix(vec3(.75, .85, 1.0), vec3(1.0, .85, .7), h21(id + 5.0)) * step(.90 + .05 * city, s) * smoothstep(.16 + m * .10, .0, length(fract(g) - o)) * (.10 + 1.3 * m) * stars * open * smoothstep(.02, .45, e.y) * (1.0 - city * .55);
		}
		if (night > .5) { // 달: 바다 무늬가 있는 밝은 원과 옅은 달무리
			vec3 rt = normalize(cross(sun_dir, vec3(0.0, 1.0, 0.0))); vec2 m = vec2(dot(e, rt), dot(e, cross(rt, sun_dir))) / .0125; float r2 = dot(m, m); float md = step(0.0, dot(e, sun_dir));
			c += sun_col * (pow(d, 900.0) * .10 + pow(d, 60.0) * .018) * (1.0 - cloud) * night;
			c = mix(c, vec3(1.0, .97, .90) * (1.5 - .8 * smoothstep(.42, .62, textureLod(clouds, m * .06 + .37, 2.0).r)) * (1.0 - .25 * r2), smoothstep(1.0, .9, r2) * md * (1.0 - .92 * veil) * (1.0 - cloud) * smoothstep(.5, .9, night));
		} else c += sun_col * smoothstep(.99990, .99995, d) * 9.0 * (1.0 - cloud) * (1.0 - .8 * veil);
	}
	COLOR = c;
}
