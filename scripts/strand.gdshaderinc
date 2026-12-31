varying vec2 sa; // 가닥의 밝기, 그늘
void strand(vec4 t, vec3 col, float o, vec2 uv, bool front, vec2 px, out vec3 c, out float a) {
	float l = t.r * 2.0; float g = dot(col, vec3(.3, .59, .11)); col = mix(vec3(g), col, .8) * .92 + .006; c = col * clamp(.36 + l * (.32 + .34 * l), .05, 2.0) * mix(.28 + .4 * smoothstep(.05, .5, g), 1.0, smoothstep(.15, .95, o)) * (front ? 1.0 : .55);
	float n = fract(52.9829189 * fract(dot(px, vec2(.06711056, .00583715)))); float f = fwidth(t.a); a = clamp((t.a - .42) / max(f * 1.2, .02) + .5, 0.0, 1.0); a = a > .06 + .88 * n ? 1.0 : 0.0; // 끝은 점점이 성기게
}
void light() {
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec3 T = normalize(cross(NORMAL, cross(up, NORMAL)) + NORMAL * .05); vec3 h = normalize(LIGHT + VIEW);
	float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += clamp(nl * .7 + .3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float th = dot(normalize(T + NORMAL * (sa.x - 1.0) * .16), h), t2 = dot(normalize(T + NORMAL * (.14 + (sa.x - 1.0) * .22)), h); float s1 = pow(max(1.0 - th * th, 0.0), 90.0), s2 = pow(max(1.0 - t2 * t2, 0.0), 18.0);
	SPECULAR_LIGHT += smoothstep(.12, .55, length(cross(up, NORMAL))) * (vec3(.014) * s1 + (ALBEDO * .18 + .004) * s2) * sa.x * sa.y * clamp(nl + .3, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
