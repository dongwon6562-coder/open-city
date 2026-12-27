shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/lamps.gdshaderinc"
// 거리의 물건(tools/cars/street.py): UV.x = 재질 번호, UV.y = 둘레가 트인 정도. COLOR.rgb = 바탕색(재질 0), COLOR.a = 등과 주황 불이 켜진 정도
#include "shade.gdshaderinc"
varying vec3 wp; varying vec3 op; varying flat float mid; varying float ao_; varying flat vec4 tint;
float vn(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); vec2 u = i.xy + i.z * vec2(37.0, 17.0) + f.xy; vec2 a = floor(u), b = fract(u); vec4 k = vec4(h21(a), h21(a + vec2(1, 0)), h21(a + vec2(0, 1)), h21(a + vec2(1, 1))); a += vec2(37.0, 17.0); vec4 l = vec4(h21(a), h21(a + vec2(1, 0)), h21(a + vec2(0, 1)), h21(a + vec2(1, 1))); k = mix(k, l, f.z); return mix(mix(k.x, k.y, b.x), mix(k.z, k.w, b.x), b.y); }
void vertex() { op = VERTEX; mid = floor(UV.x + .5); ao_ = UV.y; tint = COLOR; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
//                      바탕색      검정         크롬        고무         등           빨강                  유리(멀리)   어두운 속    흰 칠       그물        아연 도금            주황                 콘크리트             빨간 천              크림 천              파란 천              -         놋쇠                 노랑                 -         스테인리스            가문비나무            마호가니             합판                 빵                   소시지               채소                 사과                 바나나               귤                   골판지               반사띠     표지판     초록 칠               파란 칠               흙                   주황 불              흰 플라스틱
const vec3 COL[38] = {vec3(1.0), vec3(.016), vec3(.60), vec3(.014), vec3(.85), vec3(.42, .018, .014), vec3(.03, .035, .035), vec3(.006), vec3(.72), vec3(.025), vec3(.34, .35, .355), vec3(.80, .155, .012), vec3(.27, .262, .25), vec3(.36, .020, .018), vec3(.66, .59, .46), vec3(.026, .062, .20), vec3(.5), vec3(.58, .38, .12), vec3(.72, .40, .018), vec3(.5), vec3(.50, .505, .51), vec3(.62, .37, .15), vec3(.115, .036, .014), vec3(.44, .28, .14), vec3(.56, .27, .075), vec3(.27, .060, .022), vec3(.10, .22, .030), vec3(.40, .022, .016), vec3(.78, .50, .035), vec3(.80, .24, .010), vec3(.36, .22, .105), vec3(.74), vec3(.7), vec3(.028, .12, .055), vec3(.022, .075, .24), vec3(.105, .066, .038), vec3(.30, .11, .01), vec3(.70, .70, .66)};
const float RGH[38] = {.45, .50, .14, .88, .4, .35, .06, .95, .42, .75, .46, .48, .92, .95, .95, .95, .5, .32, .42, .5, .30, .26, .30, .82, .62, .38, .48, .26, .5, .48, .93, .35, .5, .5, .42, .97, .3, .36};
const float MET[38] = {0., 0., 1., 0., 0., 0., 0., 0., 0., 0., .85, 0., 0., 0., 0., 0., 0., 1., 0., 0., 1., 0., 0., 0., 0., 0., 0., 0., 0., 0., 0., .25, 0., 0., 0., 0., 0., 0.};
void fragment() {
	int k = int(mid + .5); vec3 c = COL[k], n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), v = normalize(CAMERA_POSITION_WORLD - wp), glow = vec3(0.0); if (!FRONT_FACING) n = -n;
	float rg = RGH[k], met = MET[k], ao = ao_, open = sky_vis(wp, vec3(0.0)), a1 = vn(op * 4.3 + 3.0), a2 = vn(op * 17.0);
	if (k == 0) c = pow(tint.rgb, vec3(2.2));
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
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
