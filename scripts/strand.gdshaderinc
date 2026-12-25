void strand(vec4 t, vec3 col, vec2 uv, bool front, vec2 px, out vec3 c, out float a) {
	float l = t.r * 2.0; c = col * clamp(.12 + l * l * .95, .05, 2.6) * (front ? 1.0 : .55);
	float n = fract(52.9829189 * fract(dot(px, vec2(.06711056, .00583715)))); float f = fwidth(t.a); a = clamp((t.a - .42) / max(f * 1.2, .02) + .5, 0.0, 1.0); a = a > .06 + .88 * n ? 1.0 : 0.0; // 끝은 점점이 성기게
}
void light() {
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec3 T = normalize(cross(NORMAL, cross(up, NORMAL)) + NORMAL * .05); vec3 h = normalize(LIGHT + VIEW);
	float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += clamp(nl * .7 + .3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float th = dot(T, h), t2 = dot(normalize(T + NORMAL * .14), h); float s1 = pow(max(1.0 - th * th, 0.0), 90.0), s2 = pow(max(1.0 - t2 * t2, 0.0), 18.0);
	SPECULAR_LIGHT += (vec3(.012) * s1 + ALBEDO * .16 * s2) * clamp(nl + .3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
