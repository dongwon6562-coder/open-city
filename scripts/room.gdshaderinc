// 창 안의 방: 실제 실내 사진(파노라마)을 방 다섯 벽에 비춰, 걸어가며 보면 깊이가 느껴진다
uniform sampler2DArray rooms : source_color, filter_linear_mipmap, repeat_enable;
const vec2 FACE_[9] = { vec2(.62, .27), vec2(.17, .76), vec2(.28, .72), vec2(.66, .60), vec2(.36, .72), vec2(.34, .66), vec2(.42, .78), vec2(.45, .88), vec2(.14, .63) }; // 사진마다 가구와 물건이 많은 쪽 둘
// f 칸 안의 자리(0~1, y는 위에서 아래로), size 방 크기 m, d 안으로 들어가는 시선(x 오른쪽, y 아래, z 안쪽), layer 사진, turn 0~1 어느 쪽을 볼지
vec3 room_at(vec2 f, vec3 size, vec3 d, float layer, float turn, float blur, out float depth) {
	vec3 o = vec3(f * size.xy, 0.0); vec3 q = vec3(abs(d.x) < .001 ? .001 : d.x, abs(d.y) < .001 ? .001 : d.y, max(d.z, .05));
	vec3 t3 = vec3(((q.x > 0.0 ? size.x : 0.0) - o.x) / q.x, ((q.y > 0.0 ? size.y : 0.0) - o.y) / q.y, size.z / q.z); vec3 h = o + q * min(t3.x, min(t3.y, t3.z));
	vec3 v = h - vec3(size.x * .5, size.y * .52, size.z * .42); depth = h.z / size.z;
	return textureLod(rooms, vec3(atan(v.x, v.z) / 6.28319 + (turn < .5 ? FACE_[int(layer)].x : FACE_[int(layer)].y), .5 + atan(v.y, length(v.xz)) / 3.14159, layer), blur).rgb;
}
