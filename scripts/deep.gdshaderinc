// 물속: 바닥에 어른거리는 햇빛 그물과 물속 물체의 빛깔
float caustic(vec2 p) { float t = TIME * .55; for (int i = 0; i < 3; i++) p += vec2(sin(p.y * 1.35 + t + float(i) * 1.7), cos(p.x * 1.2 - t * 1.15 + float(i) * 2.3)) * .55; float a = 1.0 - abs(sin(p.x * 1.1 + p.y * .5)), b = 1.0 - abs(cos(p.y * 1.2 - p.x * .4)); return pow(max(a, b), 7.0) * .75 + pow(a * b, 3.0); }
// 바다 밑(y가 수면 아래)에서 위를 보는 면에만 빛 그물이 얹힌다
float sunnet(vec3 w, float up, float night) { float d = -.4 - w.y; return d < .15 ? 0.0 : caustic(w.xz * .85 + w.y * .2) * clamp(up, 0.0, 1.0) * exp(-d * .11) * smoothstep(.15, .9, d) * (1.0 - night); }
