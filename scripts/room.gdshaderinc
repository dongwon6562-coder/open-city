// 창 안의 방: 실제 실내 사진(파노라마)을 방 다섯 벽에 비춰, 걸어가며 보면 깊이가 느껴진다
uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_enable;
const vec2 FACE_[9] = { vec2(.62, .27), vec2(.17, .76), vec2(.28, .72), vec2(.66, .60), vec2(.36, .72), vec2(.34, .66), vec2(.42, .78), vec2(.45, .88), vec2(.14, .63) }; // 사진마다 가구와 물건이 많은 쪽 둘
// f 칸 안의 자리(0~1, y는 위에서 아래로), size 방 크기 m, d 안으로 들어가는 시선(x 오른쪽, y 아래, z 안쪽), layer 사진, turn 0~1 어느 쪽을 볼지
vec3 room_at(vec2 f, vec3 size, vec3 d, float layer, float turn, float blur, out float depth) {
	vec3 o = vec3(f * size.xy, 0.0); vec3 q = vec3(abs(d.x) < .001 ? .001 : d.x, abs(d.y) < .001 ? .001 : d.y, max(d.z, .05));
	vec3 t3 = vec3(((q.x > 0.0 ? size.x : 0.0) - o.x) / q.x, ((q.y > 0.0 ? size.y : 0.0) - o.y) / q.y, size.z / q.z); vec3 h = o + q * min(t3.x, min(t3.y, t3.z));
	vec3 v = h - vec3(size.x * .5, size.y * .52, size.z * .42); depth = h.z / size.z;
	vec3 at = vec3(atan(v.x, v.z) / 6.28319 + (turn < .5 ? FACE_[int(layer)].x : FACE_[int(layer)].y), .5 + atan(v.y, length(v.xz)) / 3.14159, layer); vec4 c = textureLod(rooms, at, blur);
	vec2 g = at.xy * vec2(110.0, 60.0); vec2 id = floor(g); vec2 q2 = fract(g) - .5; float r = fract(sin(dot(id, vec2(12.99, 78.23)) + layer) * 4375.5); // 밤의 창밖: 어두운 거리에 번진 불빛 몇 개
	vec3 out_ = vec3(.010, .014, .024) + c.rgb * .035 + mix(vec3(1.0, .62, .26), vec3(.7, .85, 1.0), step(.95, r)) * step(.90, r) * smoothstep(.12 + .34 * fract(r * 57.0), .02, length(q2 + (vec2(fract(r * 91.0), fract(r * 173.0)) - .5) * .4)) * (.12 + .5 * fract(r * 311.0)) * smoothstep(3.0, 1.0, blur) * smoothstep(.40, .47, at.y);
	return mix(c.rgb, out_, (1.0 - c.a) * night_k);
}
