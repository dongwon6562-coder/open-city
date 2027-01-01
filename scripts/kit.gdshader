shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 거리의 물건(tools/cars/street.py): UV.x = 재질 번호, UV.y = 둘레가 트인 정도. COLOR.rgb = 바탕색(재질 0), COLOR.a = 등과 주황 불이 켜진 정도
#include "shade.gdshaderinc"
varying vec3 wp; varying vec3 op; varying flat float mid; varying float ao_; varying flat vec4 tint; varying flat vec3 sd; varying vec3 on;
float vn(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); vec2 u = i.xy + i.z * vec2(37.0, 17.0) + f.xy; vec2 a = floor(u), b = fract(u); vec4 k = vec4(h21(a), h21(a + vec2(1, 0)), h21(a + vec2(0, 1)), h21(a + vec2(1, 1))); a += vec2(37.0, 17.0); vec4 l = vec4(h21(a), h21(a + vec2(1, 0)), h21(a + vec2(0, 1)), h21(a + vec2(1, 1))); k = mix(k, l, f.z); return mix(mix(k.x, k.y, b.x), mix(k.z, k.w, b.x), b.y); }
void vertex() { op = VERTEX; mid = floor(UV.x + .5); ao_ = UV.y; tint = COLOR; on = NORMAL; sd = fract(MODEL_MATRIX[3].xyz * vec3(.137, .0, .091)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
//                      바탕색      검정         크롬        고무         등           빨강                  유리(멀리)   어두운 속    흰 칠       그물        아연 도금            주황                 콘크리트             빨간 천              크림 천              파란 천              -         놋쇠                 노랑                 -         스테인리스            가문비나무            마호가니             합판                 빵                   소시지               채소                 사과                 바나나               귤                   골판지               반사띠     표지판     초록 칠               파란 칠               흙                   주황 불              흰 플라스틱
const vec3 COL[47] = {vec3(1.0), vec3(.016), vec3(.60), vec3(.014), vec3(.85), vec3(.42, .018, .014), vec3(.03, .035, .035), vec3(.006), vec3(.72), vec3(.025), vec3(.34, .35, .355), vec3(.80, .155, .012), vec3(.27, .262, .25), vec3(.36, .020, .018), vec3(.66, .59, .46), vec3(.026, .062, .20), vec3(.5), vec3(.58, .38, .12), vec3(.72, .40, .018), vec3(.5), vec3(.50, .505, .51), vec3(.62, .37, .15), vec3(.115, .036, .014), vec3(.44, .28, .14), vec3(.56, .27, .075), vec3(.27, .060, .022), vec3(.10, .22, .030), vec3(.40, .022, .016), vec3(.78, .50, .035), vec3(.80, .24, .010), vec3(.36, .22, .105), vec3(.74), vec3(.7), vec3(.028, .12, .055), vec3(.022, .075, .24), vec3(.105, .066, .038), vec3(.30, .11, .01), vec3(.70, .70, .66), vec3(.012, .062, .036), vec3(.36, .022, .014), vec3(.60, .56, .44), vec3(.012, .030, .095), vec3(.030, .034, .033), vec3(.62, .33, .016), vec3(.060, .057, .054), vec3(.24, .155, .088), vec3(1.0)};
const float RGH[47] = {.45, .50, .14, .88, .4, .35, .06, .95, .42, .75, .46, .48, .92, .95, .95, .95, .5, .32, .42, .5, .30, .26, .30, .82, .62, .38, .48, .26, .5, .48, .93, .35, .5, .5, .42, .97, .3, .36, .48, .42, .5, .38, .50, .52, .62, .78, .40};
const float MET[47] = {0., 0., 1., 0., 0., 0., 0., 0., 0., 0., .85, 0., 0., 0., 0., 0., 0., 1., 0., 0., 1., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., .25, 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., .55, 0., 0.};
// 밖에서 몇 해를 보낸 칠: 물마다 다르게 벗겨지고, 녹물이 흐르고, 햇볕에 바래고, 틈에 때가 낀다
void worn(int k, float ao, inout vec3 c, inout float rg, inout float met) {
	vec3 q = op + sd * 17.0; float a = vn(q * 3.1), b = vn(q * 13.0), d = vn(q * 47.0); float chip = smoothstep(.672, .700, a * .34 + b * .34 + d * .32 + .055 * smoothstep(.6, .0, op.y) + .02 * smoothstep(.75, .5, ao)); vec3 rust = mix(vec3(.115, .046, .020), vec3(.045, .027, .018), d);
	c *= .78 + .40 * a; c = mix(c, vec3(dot(c, vec3(.33))) * 1.5 + .02, .22 * clamp(on.y, 0.0, 1.0) + .10 * b); float run = smoothstep(.56, .78, vn(vec3(q.x * 24.0, q.y * 1.7, q.z * 24.0))) * smoothstep(.35, .7, a) * (1.0 - abs(on.y));
	c = mix(c, rust * 1.4, run * .30); c = mix(c, mix(vec3(.30, .29, .27), rust, step(.32, b)), chip); rg = mix(rg + .12 * b, .9, max(chip, run * .6)); c *= mix(.72, 1.0, smoothstep(.15, .75, ao));
}
// 누가 붙이고 간 스티커
void stickers(inout vec3 c, inout float rg) {
	if (op.y < .45 || op.y > 2.1 || abs(on.y) > .4) return; vec2 uv = vec2(length(op.xz) < .16 ? atan(op.x, op.z) * .09 : abs(on.x) > .7 ? op.z : op.x, op.y) + sd.xz * 5.0; vec2 cs = vec2(.15, .13); vec2 id = floor(uv / cs); float h = h21(id + sd.xz * 91.0); if (h < .84) return;
	vec2 p = (fract(uv / cs) - .5) * cs; float an = (h21(id + 3.7) - .5) * .7; p = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p; vec2 hs = mix(vec2(.028, .020), vec2(.046, .034), h21(id + 9.1)); vec2 e = abs(p) - hs; if (max(e.x, e.y) > 0.0) return;
	float k = h21(id + 5.3); vec3 s = k < .35 ? vec3(.72, .70, .64) : k < .55 ? vec3(.55, .05, .04) : k < .72 ? vec3(.02) : k < .86 ? vec3(.70, .48, .04) : vec3(.05, .20, .42); vec3 ink = k < .35 || k > .72 && k < .86 ? vec3(.03) : vec3(.7);
	float w = step(max(e.x, e.y), -.005) * smoothstep(.55, .62, vn(vec3(p * vec2(210.0, 90.0), k * 40.0))); float torn = step(vn(vec3(p * 45.0, h * 30.0)), .86); s = mix(s, ink, w) * (.55 + .4 * vn(vec3(p * 40.0, 2.0))); c = mix(c, s, torn); rg = mix(rg, .6, torn);
}
void fragment() {
	int k = int(mid + .5); vec3 c = COL[k], n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp), glow = vec3(0.0); if (!FRONT_FACING) n = -n;
	float rg = RGH[k], met = MET[k], ao = k >= 38 ? mix(.42, 1.0, ao_) : ao_, open = sky_vis(wp, vec3(0.0)), a1 = vn(op * 4.3 + 3.0), a2 = vn(op * 17.0);
	if (k >= 38 && k != 44 && k != 45) { if (k == 46) c = pow(tint.rgb, vec3(2.2)); worn(k, ao, c, rg, met); if (k == 41 || k == 42 || k == 46) stickers(c, rg); }
	else if (k == 44) { float t = smoothstep(.45, .7, a2 * .5 + a1 * .5); c = mix(c * (.7 + .5 * a2), vec3(.075, .042, .024), t * .5); c = mix(c, vec3(.16, .15, .14), step(.004, op.y) * .5); rg += .2 * t; }
	else if (k == 45) { float g = vn(vec3(op.x * 2.5, op.y * 90.0, op.z * 90.0) + sd * 9.0); c = mix(c, vec3(.17, .155, .135), .35 + .4 * a1) * (.55 + .7 * g); }
	else if (k == 0) c = pow(tint.rgb, vec3(2.2));
	else if (k == 20) { float s = vn(vec3(op.x * 6.0, op.y * 160.0, op.z * 6.0)); c *= .84 + .20 * s; rg += .14 * a1 - .04; } // 결을 낸 스테인리스
	else if (k == 10) { c *= .72 + .5 * a2; rg += .2 * a1; }
	else if (k == 18 || k == 11) { float w = smoothstep(.60, .74, vn(op * 9.0) * .35 + vn(op * 38.0) * .5); c = mix(c, vec3(.13, .10, .08), w * .30); c = mix(c, vec3(.20, .15, .10), (1.0 - smoothstep(.05, .9, op.y)) * a1 * .5); rg += .2 * w; }
	else if (k == 21 || k == 22 || k == 23) { float g = vn(vec3(op.x * 3.0, op.y * 95.0, op.z * 60.0)), h = vn(vec3(op.x * 1.3, op.y * 26.0, op.z * 18.0)); c *= .70 + .34 * g + .26 * h; }
	else if (k == 24) c = mix(c * 1.35, c * .55, smoothstep(.2, .9, a2 * .5 + a1 * .4 + n.y * .35));
	else if (k == 27) c = mix(c, vec3(.55, .30, .04), smoothstep(.55, .85, a1)) * (.8 + .4 * a2);
	else if (k == 26 || k == 28 || k == 29) c *= .72 + .5 * a1 + .12 * a2;
	else if (k == 13 || k == 14 || k == 15) { c *= .86 + .22 * a1; if (!FRONT_FACING || n.y < -.1) c *= 1.0; } // 천
	else if (k == 35 || k == 12) { float b = vn(op * 9.0) * .5 + vn(op * 31.0) * .5; c *= .55 + .9 * b; }
	else if (k == 30) c *= .85 + .2 * a1 + .08 * step(.5, fract(op.x * 90.0));
	else if (k == 9) { vec2 g = fract(op.xy * 130.0) - .5; float w = clamp(fwidth(op.x) * 180.0, 0.0, 1.0); c *= mix(mix(.3, 2.4, smoothstep(.35, .20, length(g))), 1.1, w); }
	else if (k == 4) glow = vec3(1.0, .93, .80) * (.10 + 2.2 * night_k);
	else if (k == 36) glow = vec3(1.0, .42, .05) * (.03 + min(tint.a / .7, 1.0) * (2.2 + 1.5 * night_k));
	else if (k == 31) { float r = pow(clamp(dot(n, v), 0.0, 1.0), 2.0); glow = vec3(.10) * r * night_k; }
	c *= 1.0 - .22 * smoothstep(.45, .05, wp.y - op.y > -90.0 ? op.y : 1.0) * a1; // 아래쪽 때
	float w = wet_k * clamp(n.y, 0.0, 1.0) * step(.5, open); rg = mix(rg, .16, w * .8); if (k == 35 || k == 12 || k == 23) c *= 1.0 - .4 * w;
	float nv = clamp(dot(n, v), 0.0, 1.0), rf = k == 1 || k == 37 || k == 6 ? .045 : rg < .5 ? .040 : .012; float f = (rf + (1.0 - rf) * pow(1.0 - nv, 5.0) * (1.0 - rg)) * (1.0 - rg * .8) * mix(.3, 1.0, ao);
	vec3 r = reflect(-v, n), env = env_at(r, wp, open, 1.0 + rg * 5.0);
	ALBEDO = c * (1.0 - met * .8); EMISSION = glow + (env * f * (1.0 - met) + c * env * met * .95) * mix(.35, 1.0, ao); ROUGHNESS = rg; SPECULAR = .25; METALLIC = met * .5; AO = ao * mix(.35, 1.0, open); AO_LIGHT_AFFECT = .4;
	if (k == 13 || k == 14 || k == 15) BACKLIGHT = c * .55 * open;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	SNOWY(wp, n.y)
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
