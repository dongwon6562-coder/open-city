// 먼 자동차의 자리(skyroads.gd). 기둥 0, 1: 굽은 토막의 조절점과 끝, 기둥 2: 길 처음부터 잰 거리, 토막 길이, 몇째 차. INSTANCE_CUSTOM: 차 사이 거리, 빠르기, 차로, 씨앗
uniform float night = 0.0;
float rh(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
// 있으면 true. o 자리, f 앞쪽, id 차마다 다른 수
bool car_at(mat4 M, vec4 c, float time, vec3 cam, out vec3 o, out vec3 f, out float id) {
	float s0 = M[2].x, L = M[2].y; float n = ceil((s0 - c.y * time) / c.x) + M[2].z; float s = n * c.x + c.y * time + .01; id = rh(vec2(mod(n, 997.0), c.w * 311.0 + 7.0)); float t = (s - s0) / L;
	o = M[3].xyz + M[0].xyz * (2.0 * t * (1.0 - t)) + M[1].xyz * (t * t); f = normalize(mix(M[0].xyz, M[1].xyz - M[0].xyz, t)); o += normalize(vec3(-f.z, 0.0, f.x)) * c.z + vec3(0.0, .05, 0.0);
	return t < 1.0 && id < .64 && distance(cam.xz, o.xz) > 205.0;
}
