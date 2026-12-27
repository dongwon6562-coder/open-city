shader_type spatial;
#include "res://scripts/lamps.gdshaderinc"
// 사람 한 명을 한 번에 그린다. UV.x = 부위(윗옷, 바지, 살, 신발, 속옷, 머리카락, 얼굴, 눈알), COLOR.a = 틈의 그늘
// 얼굴은 기본 자세의 자리(UV2, UV.y)로 눈, 눈썹, 입술, 수염을 그리고, 같은 자리로 얼굴형과 표정을 움직인다
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
instance uniform vec4 top : source_color = vec4(1.0);
instance uniform vec4 legs : source_color = vec4(1.0);
instance uniform vec4 skin : source_color = vec4(1.0);
instance uniform vec4 shoes : source_color = vec4(1.0);
instance uniform vec4 inner : source_color = vec4(1.0);
instance uniform vec4 hairc : source_color = vec4(.1, .08, .07, 1.0);
instance uniform vec4 shape = vec4(0.0); // 턱 너비, 코 크기, 얼굴 길이, 여성스러움
instance uniform vec4 mood = vec4(0.0); // 눈 감음, 입 벌림, 웃음, 눈썹(+놀람 -화남)
instance uniform vec4 look = vec4(0.0); // 시선 x, y, 수염, 눈동자 색
instance uniform vec4 cut = vec4(0.0); // 몸집(마름 -1 ~ 1 큼), 윗옷 무늬, 바지 끝 높이, 치마
instance uniform vec4 headq = vec4(0.0, 0.0, 0.0, 1.0); // 머리가 돌아간 만큼
varying flat int reg;
varying vec3 fp;
float sq(float v) { return v * v; }
float bump(vec2 d, float r) { return exp(-dot(d, d) / (r * r)); }
vec3 turn(vec3 v, vec4 q) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() {
	reg = int(UV.x + .5); fp = vec3(UV2.x, UV2.y - 1.592, UV.y - .002);
	if (reg == 0 || reg == 1 || reg == 4) { // 몸집
		float y = UV2.y; float body = 1.0 - smoothstep(.15, .21, abs(UV2.x)); float belly = exp(-sq((y - 1.05) / .13)); float b = cut.x > 0.0 ? cut.x : cut.x * .4;
		VERTEX += NORMAL * b * (reg == 1 ? .012 * smoothstep(.45, .9, y) + .022 * exp(-sq((y - .97) / .09)) : mix(.009, .012 + (.02 + .024 * smoothstep(-.02, .1, UV.y)) * belly, body));
		if (reg == 1 && cut.w > .5) VERTEX -= NORMAL * .055 * smoothstep(.56, .66, y); // 치마 속 허벅지는 가늘게 숨긴다
		if (reg == 1 && y < cut.z) VERTEX -= NORMAL * .013;
	}
	if (reg == 6) {
		float a = abs(fp.x); float s = sign(fp.x); vec3 o = vec3(0.0); float low = smoothstep(.1, .03, fp.y); float face = smoothstep(-.03, .04, fp.z); float neck = smoothstep(.0, -.03, fp.y);
		o.x += fp.x * (shape.x * .13 * low * (1.0 - neck) - shape.w * (.065 * low * (1.0 - neck) + .13 * neck));
		o.y += face * smoothstep(.075, .0, fp.y) * smoothstep(-.05, -.01, fp.y) * (-shape.z * .008 + shape.w * .004);
		float nose = exp(-(fp.x * fp.x / .0003 + sq(fp.y - .088) / .0006)) * smoothstep(.08, .095, fp.z); o.z += nose * (shape.y * .006 - shape.w * .003); o.x += fp.x * nose * (shape.y * .35 - shape.w * .16); // 코
		o.z -= shape.w * .003 * bump(vec2(a - .028, fp.y - .1345), .014) * face; // 눈썹뼈
		o.z += shape.w * .0014 * bump(vec2(a * .6, fp.y - .051), .009) * face; // 입술
		// 입 벌리기: 입술 사이에서 갈라지고 볼 쪽은 부드럽게 늘어난다
		float jaw = mix(smoothstep(.0524, .0500, fp.y), smoothstep(.078, .028, fp.y), smoothstep(.017, .031, a)) * smoothstep(-.035, .0, fp.y) * smoothstep(-.01, .05, fp.z); float gape = max(mood.y, 0.0);
		o.y -= jaw * gape * .017 * mix(1.0, .7, smoothstep(.0, .024, a) * smoothstep(.03, .045, fp.y)); o.z -= jaw * gape * .004; o.x -= s * gape * .003 * bump(vec2(a - .024, fp.y - .051), .012);
		float cor = bump(vec2(a - .026, fp.y - .051), .012) * face; o += vec3(s * .0045, .0055, -.0015) * cor * mood.z; o += vec3(s * .001, .002, .0018) * bump(vec2(a - .042, fp.y - .087), .015) * face * max(mood.z, 0.0);
		float br = bump(vec2((a - .028) * .5, fp.y - .137), .011) * face; float in_ = smoothstep(.034, .012, a); o.y += br * (mood.w > 0.0 ? mood.w * (.0035 + .003 * in_) : mood.w * (.001 + .0055 * in_)); o.x += s * br * in_ * min(mood.w, 0.0) * .0025;
		VERTEX += turn(o, headq);
	} else if ((reg == 0 || reg == 4) && shape.w > .5) {
		float y = UV2.y; VERTEX += turn(vec3(0.0, 0.0, .024 * smoothstep(.04, .09, UV.y)) * exp(-sq((abs(UV2.x) - .07) / .05) - sq((y - 1.265) / .06)), headq);
	}
}
float grain(vec2 p) { return sin(p.x * 1.7 + sin(p.y * 2.3)) * sin(p.y * 1.9 + sin(p.x * 1.3)); }
void fragment() {
	vec3 c = reg == 0 ? top.rgb : reg == 1 ? legs.rgb : reg == 3 ? shoes.rgb : reg == 4 ? inner.rgb : skin.rgb;
	bool bare = reg == 1 && UV2.y < cut.z; if (bare) c = skin.rgb;
	if (reg == 0 && cut.y > .5) { // 윗옷 무늬
		float w = fwidth(UV2.y) + .0004; float y = UV2.y; float x = UV2.x; float k = 0.0; int kind = int(cut.y + .5);
		if (kind == 1) k = smoothstep(.5 - w * 22.0, .5 + w * 22.0, abs(fract(y * 22.0) - .5) * 2.0);
		else if (kind == 2) { float a = smoothstep(.42 - w * 16.0, .42 + w * 16.0, abs(fract(y * 16.0) - .5)); float b = smoothstep(.40 - w * 16.0, .40 + w * 16.0, abs(fract(x * 16.0 + .25) - .5)); k = (a + b) * .42; }
		else if (kind == 3) k = step(.0, UV.y) * (smoothstep(.047 + w, .047 - w, length(vec2(x, (y - 1.315) * 1.1))) * smoothstep(.0, w * 2.0, abs(y - 1.315 + .25 * x) - .006) + smoothstep(.055, .053, abs(x)) * smoothstep(.007 + w, .007 - w, abs(y - 1.235)));
		else if (kind == 4) k = smoothstep(.168, .172, abs(x) - (1.42 - y) * .12);
		else k = smoothstep(.042 + w, .042 - w, abs(y - 1.27)) - .8 * smoothstep(.012 + w, .012 - w, abs(y - 1.27));
		c = mix(c, inner.rgb, clamp(k, 0.0, 1.0) * .9);
	}
	if (reg == 1 && !bare) c *= 1.0 + .16 * bump(vec2((abs(UV2.x) - .09) * .6, (UV2.y - .7) * .35), .05) * smoothstep(.0, .05, UV.y) - .18 * smoothstep(.0035, .0, abs(UV.y + .002)) * smoothstep(.12, .13, abs(UV2.x)); // 허벅지 물 빠짐과 옆선
	c *= COLOR.rgb * 4.0; bool flesh = reg == 2 || reg >= 6 || bare; float rough = flesh ? .5 : reg == 3 ? .5 : .92; float spec = flesh ? .42 : .22;
	if (flesh) c *= .78; else c *= mix(.8, 1.16, texture(weave, reg == 1 ? UV2 * vec2(7.0, 5.0) : UV2 * 5.0).r);
	if (reg >= 6) {
		float a = abs(fp.x); float s = fp.x < 0.0 ? -1.0 : 1.0; float w = max(fwidth(fp.y), .0002); vec3 sk = c; float lid = 0.0;
		c *= 1.0 + .035 * grain(fp.xy * 260.0) + .03 * grain(fp.zy * 90.0);
		c *= 1.0 - vec3(0.0, .13, .12) * (bump(vec2(a - .043, fp.y - .083), .016) + .8 * bump(vec2(a, fp.y - .085), .012)) * smoothstep(.03, .06, fp.z); // 볼과 코끝의 붉은 기
		c *= 1.0 - vec3(.16, .2, .17) * bump(vec2((a - .0318) * .55, fp.y - .113), .0095) * smoothstep(.05, .07, fp.z); // 눈가
		if (reg == 6) {
			float front = smoothstep(.055, .068, fp.z);
			// 수염 자국
			float bd = smoothstep(.074, .05, fp.y + a * -.35 + .012) * smoothstep(-.025, -.004, fp.y) * smoothstep(-.005, .03, fp.z); bd = max(bd, front * smoothstep(.0045, .001, abs(fp.y - .0655) - .002) * smoothstep(.024, .017, a)); bd *= 1.0 - front * smoothstep(.022, .015, a) * smoothstep(.013, .009, abs(fp.y - .049));
			c = mix(c, hairc.rgb * .9 + sk * .12, clamp(bd * look.z * (.85 + .22 * grain(fp.xy * 1300.0)), 0.0, .92));
			// 머리카락 뿌리: 머리선이 뚝 끊기지 않게 옅게 번진다
			float ln = fp.z > .06 ? .1865 : fp.z > .012 ? mix(.122, .1865, smoothstep(.008, .062, fp.z)) : fp.z > -.03 ? mix(.055, .122, (fp.z + .03) / .042) : .04; c = mix(c, hairc.rgb * .9 + sk * .03, smoothstep(-.006, .0045, fp.y - ln + .0022 * grain(vec2(fp.x * 1500.0, fp.y * 300.0))) * .97 * step(.0, fp.y - .035));
			// 눈썹
			float e = (a - .0145) / .036; float by = .1345 + .0052 * sin(clamp(e, 0.0, 1.0) * 2.3) - .0025 * clamp(e, 0.0, 1.0); float th = mix(.0036, .0013, clamp(e, 0.0, 1.0)) * mix(1.0, .68, shape.w); float edge = grain(vec2(a * 1500.0 - fp.y * 900.0, fp.y * 300.0));
			float brow = smoothstep(th + w + .0008, th - .0008, abs(fp.y - by) + edge * .0004) * smoothstep(-.05, .1, e) * smoothstep(1.05, .85, e) * front; c = mix(c, hairc.rgb * .5 + sk * .1, brow * .86);
			// 입술: 윗입술 산, 아랫입술, 벌린 입 안
			float m = clamp(1.0 - pow(a / .0245, 2.0), 0.0, 1.0); float hi = .0512 + (.0082 + .0014 * shape.w) * pow(m, .7) * (1.0 - .16 * exp(-a * a / .000016)); float lo = .0512 - (.0098 + .001 * shape.w) * pow(m, .6);
			float lip = smoothstep(w + .0007, -.0007, max(fp.y - hi, lo - fp.y)) * step(a, .0245) * front; vec3 lipc = mix(vec3(.86, .6, .58), vec3(.8, .4, .42), shape.w); c = mix(c, sk * lipc, lip * .85); rough = mix(rough, .42, lip); spec *= mix(1.0, clamp(.0008 / w, .15, 1.0), lip); spec *= 1.0 - .8 * smoothstep(.0055, .002, abs(fp.y - .0512)) * step(a, .028) * front;
			c *= 1.0 - .45 * smoothstep(.0012 + w, .0, abs(fp.y - .0512)) * step(a, .025) * front;
			float gap = smoothstep(.02, .1, mood.y) * smoothstep(.0013, .0010, abs(fp.y - .0512)) * step(a, .0222) * front; float teeth = smoothstep(.05125, .0514, fp.y) * smoothstep(.019, .013, a) * smoothstep(.1, .3, mood.y) * clamp(.0006 / w, 0.0, 1.0); c = mix(c, mix(vec3(.06, .015, .015), vec3(.72, .69, .62), teeth), gap);
			lid = smoothstep(.0012, .0, abs(fp.y - .116 - .0064 * clamp(1.0 - pow(abs(a - .0318) / .0165, 2.4), 0.0, 1.0)) - .0003) * front * smoothstep(.016, .0145, abs(a - .0318)); c *= 1.0 - lid * (.55 + .25 * shape.w); // 속눈썹
		} else {
			float ex = fp.x - s * .0318; float ey = fp.y - .116; vec2 d = vec2(ex, ey - .0004) - look.xy * vec2(.0045, .003); float r = length(d); float ww = max(fwidth(ex), .0002);
			vec3 white = vec3(.66, .63, .6) * (1.0 - .35 * smoothstep(.006, .014, abs(ex))) * mix(1.0, .55, smoothstep(.002, .0062, ey)); vec3 iris = mix(vec3(.13, .06, .03), vec3(.2, .34, .42), look.w) * (.65 + .8 * smoothstep(.002, .0055, r)) * (1.0 + .25 * sin(atan(d.y, d.x) * 22.0));
			vec3 eye = mix(white, iris * smoothstep(.0068, .0052, r), smoothstep(.0061 + ww, .0061 - ww, r)); eye = mix(eye, vec3(.008), smoothstep(.0027 + ww, .0027 - ww, r)); float far = clamp(.0009 / ww, 0.0, 1.0); eye = mix(eye * .6, eye, far) + vec3(.9) * far * far * smoothstep(.0012 + ww, .0008, length(vec2(ex, ey) - vec2(.0022, .0026)));
			float up = mix(.0053, -.0052, mood.x) - ex * ex * 14.0 * (1.0 - mood.x); float shut = smoothstep(-ww, ww, ey - up); c = mix(eye, sk * .84, shut); c *= 1.0 - .75 * smoothstep(.0011 + ww, .0002, abs(ey - up)); rough = mix(mix(.6, .12, far), .5, shut); spec = mix(.15, .5, far);
		}
	}
	vec3 shade = flesh ? mix(vec3(.46, .27, .22), vec3(1.0), COLOR.a) : vec3(mix(.45, 1.0, COLOR.a));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); ALBEDO = c * shade + c * rim * (flesh ? .12 : .3); AO = COLOR.a; AO_LIGHT_AFFECT = .35; ROUGHNESS = rough; SPECULAR = spec;
	EMISSION += lamps(VERTEX, NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, ROUGHNESS, METALLIC);
}
