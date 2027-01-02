shader_type spatial;
render_mode cull_disabled;
// 안테나: 밑동은 차에 붙고 끝으로 갈수록 크게 휜다. INSTANCE_CUSTOM.xy 휜 만큼(차 기준 옆, 앞뒤, m), z 길이, w 굵기
void vertex() {
	float t = VERTEX.y; VERTEX.xz *= INSTANCE_CUSTOM.w; VERTEX.y = t * INSTANCE_CUSTOM.z; vec2 b = INSTANCE_CUSTOM.xy * t * t; VERTEX.xz += b; VERTEX.y -= dot(b, b) * .5 / max(INSTANCE_CUSTOM.z, .05);
	float d = length((VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX.xz += (VERTEX.xz - b) * 0.0 + NORMAL.xz * max(0.0, d * .00055 - .0015); // 멀면 점보다 가늘어져 끊기지 않게
}
void fragment() { ALBEDO = vec3(.012); ROUGHNESS = .45; SPECULAR = .4; if (!FRONT_FACING) NORMAL = -NORMAL; }
