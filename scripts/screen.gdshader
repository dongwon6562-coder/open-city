shader_type spatial;
render_mode unshaded;
// 큰 전광판: 간판 그림을 몇 초마다 바꿔 보여 준다. 색 r = 순서, b = 가로세로 비 / 8
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform float night = 0.0;
uniform float clock = 0.0; // lamps.gd와 같은 시계: 거리에 번지는 색이 그림과 맞게
float hash(float n) { return fract(n * .6180339); }
void fragment() {
	float seed = floor(COLOR.r * 97.0); float t = clock / 5.0 + seed * .37; float k = floor(t); float f = fract(t);
	float id = floor(hash(k + seed) * 28.0); vec2 cell = vec2(mod(id, 4.0), floor(id / 4.0));
	float asp = COLOR.b * 8.0; vec2 uv = UV - .5; uv.y *= max(1.0, 4.0 / asp) ; uv.x *= max(1.0, asp / 4.0);
	vec2 q = clamp(uv + .5, .03, .97); vec3 c = texture(art, (cell + q) * vec2(.25, .0625)).rgb; vec3 bg = texture(art, (cell + vec2(.012, .5)) * vec2(.25, .0625)).rgb;
	vec3 hue = .5 + .5 * cos(6.28 * (hash(k * 3.0 + seed * 1.7) + vec3(0.0, .33, .67))); float dark = 1.0 - smoothstep(.05, .3, dot(bg, vec3(.33))); bg = mix(bg, hue * .7, dark); c += hue * .22 * dark;
	float band = smoothstep(.0, .02, abs(uv.y) - .5); vec3 wave = bg * (.65 + .5 * sin(UV.x * 7.0 + UV.y * 5.0 + clock * 1.3));
	c = mix(c, wave, band); c *= .55 + .45 * smoothstep(0.0, .06, min(f, 1.0 - f));
	vec2 px = UV * vec2(asp * 60.0, 60.0); float grid = mix(.82 + .18 * step(.25, fract(px.x)) * step(.25, fract(px.y)), .9, clamp(fwidth(px.x), 0.0, 1.0));
	ALBEDO = c * grid * mix(.95, 1.7, night);
}
