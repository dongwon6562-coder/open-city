shader_type spatial;
// 자동차 도장과 유리. 거리 그림을 반사 방향으로 읽어서 건물이 차체 위를 흘러가게 한다
uniform float base = .05;  // 정면에서도 비치는 양
uniform float rough = .22;
uniform float metal = 0.0;
uniform float glass = 0.0;
#include "crush.gdshaderinc"
#include "shade.gdshaderinc"
varying vec3 wp;
varying vec3 op;
varying float dm;
void vertex() { vec3 q = VERTEX, m = NORMAL; op = q; dm = hurt_at(q, INSTANCE_CUSTOM); crush(q, m, INSTANCE_CUSTOM); VERTEX = q; NORMAL = m; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp), r = reflect(-v, n);
	float open = sky_vis(wp, vec3(0.0)); vec3 env = env_at(r, wp, open, 1.2);
	env = mix(vec3(dot(env, vec3(.3, .6, .1))), env, .6);
	float f = base + (1.0 - base) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0) * .8;
	float br = 0.0;
	if (dm > .02) {
		float a = vn(op * 7.0), b = vn(op * 23.0);
		if (glass > .5) { // 거미줄처럼 금이 간 유리
			float k = min(abs(vn(op * 5.0) - .5), abs(vn(op * 9.0 + 40.0) - .5)); br = smoothstep(.3, .5, dm) * max(smoothstep(.05, .0, k), .25 * dm); c = mix(c, vec3(.75, .8, .82), br); f *= 1.0 - br * .7;
		} else { // 긁히고 벗겨진 도장
float st = vn(vec3(op.x * 9.0, op.y * 60.0, op.z * 5.0)); br = smoothstep(.7, .8, a * .35 + b * .25 + st * .28 + dm * .22) * smoothstep(.05, .4, dm); c = mix(c * (1.0 - .25 * dm), vec3(.16, .155, .15), br * .8); f *= 1.0 - .7 * smoothstep(.05, .7, dm);
		}
	}
	ALBEDO = c * (1.0 - f);
	EMISSION = env * f * .85;
	ROUGHNESS = mix(rough, .7, br); METALLIC = metal; SPECULAR = .5; AO = mix(.25, 1.0, open); AO_LIGHT_AFFECT = .1;
}
