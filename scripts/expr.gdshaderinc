// 표정: 실수 하나에 세 숫자씩 담긴 여덟 가지 움직임(CUSTOM1, 2)과 여섯 가지 법선(CUSTOM3, UV2). tools/people/pack.gd가 담는다
instance uniform vec4 mood : instance_index(6) = vec4(0.0); // 눈 감음, 입 벌림, 웃음, 눈썹 올림
instance uniform vec4 mood2 : instance_index(9) = vec4(0.0); // 화남, 슬픔, 입술 오므림, 이를 드러냄
vec3 three(float v) { return vec3(mod(v, 256.0), mod(floor(v / 256.0), 256.0), floor(v / 65536.0)) / 127.0 - 1.0; }
vec3 expr(vec4 a, vec4 b) {
	return three(a.x) * .02 * mood.x + three(a.y) * .04 * mood.y + three(a.z) * .024 * mood.z + three(a.w) * .016 * mood.w + three(b.x) * .016 * mood2.x + three(b.y) * .016 * mood2.y + three(b.z) * .02 * mood2.z + three(b.w) * .016 * mood2.w;
}
vec3 expr_n(vec4 a, vec2 b) { return three(a.x) * mood.y + three(a.y) * mood.z + three(a.z) * mood.w + three(a.w) * mood2.x + three(b.x) * mood2.y + three(b.y) * mood2.w; }
