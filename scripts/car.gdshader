shader_type spatial;
// 자동차 도장과 유리. 거리 그림을 반사 방향으로 읽어서 건물이 차체 위를 흘러가게 한다
uniform sampler2D street : filter_linear_mipmap, repeat_enable, hint_default_black; // R 벽 밝기, G 켜진 창, B 건물이 있는 곳
uniform vec3 top : source_color = vec3(.3, .5, .8);
uniform vec3 hor : source_color = vec3(.8, .8, .75);
uniform float night = 0.0;
uniform float base = .05;  // 정면에서도 비치는 양
uniform float rough = .22;
uniform float metal = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp), r = reflect(-v, n);
	float el = r.y / max(length(r.xz), .001);
	vec3 sky = mix(hor, top, smoothstep(.0, 1.2, el));
	vec4 s = textureLod(street, vec2(atan(r.x, r.z) * .6366 + (wp.x + wp.z) * .012, 1.0 - clamp(el * .8, .0, .99)), 1.2);
	vec3 wall = s.r * mix(hor * .55 + top * .1, vec3(.03, .035, .05), night) + s.g * vec3(1.0, .72, .38) * night * 1.1;
	vec3 env = mix(sky, wall, s.b * step(0.0, r.y));
	env = mix(env, mix(vec3(.11, .11, .115), vec3(.02), night), smoothstep(.0, -.06, r.y));
	env = mix(vec3(dot(env, vec3(.3, .6, .1))), env, .6);
	float f = base + (1.0 - base) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0) * .8;
	ALBEDO = c * (1.0 - f);
	EMISSION = env * f * .85;
	ROUGHNESS = rough; METALLIC = metal; SPECULAR = .5;
}
