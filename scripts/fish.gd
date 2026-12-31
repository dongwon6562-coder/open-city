class_name Fish
## 물고기의 생김새. 코는 +z, 길이 1로 만들고 무게에 맞춰 키운다

## 이름 -> [길이 배수, 몸 높이, 몸 두께, 등, 옆, 배, 무늬(bar 세로줄, line 가로줄, spot 점, band 분홍 띠), 지느러미, 모양]
const LOOK := {
	"블루길": [.9, .46, .15, "#3d4a2c", "#6f7d3c", "#d9a24a", "bar", "#4a5230", "round"], "배스": [1.0, .30, .17, "#3c4a26", "#7f8c4c", "#e6e4cc", "line", "#59643a", ""], "무지개송어": [1.1, .24, .13, "#46543a", "#9fa79a", "#eceae0", "band", "#8a7a6a", ""],
	"메기": [1.15, .20, .19, "#34352e", "#5e5c4a", "#d5cdb6", "", "#3c3b33", "whisker"], "민물 강꼬치고기": [1.45, .16, .11, "#46502a", "#7c8a4a", "#e8e6cc", "spot", "#8a6a3a", "long"], "황금 송어": [1.05, .27, .14, "#8a6a1e", "#e0a52c", "#f0c25a", "band", "#d8842a", ""],
	"잉어": [1.0, .31, .18, "#5a4a26", "#a88a44", "#e0cf98", "scale", "#8a5a34", ""], "철갑상어": [1.55, .15, .13, "#3a3f42", "#666d70", "#dcdcd6", "plate", "#4a5054", "long"],
	"고등어": [1.15, .20, .14, "#1f5a6a", "#a9bcc4", "#eef1f0", "wave", "#5a6a70", ""], "줄무늬농어": [1.15, .25, .14, "#3e4a48", "#b4bcb8", "#f0f0ea", "line", "#6a706a", ""], "넙치": [.95, .52, .07, "#4e4230", "#6a5a40", "#8a7a5a", "spot", "#574a34", "flat"], "대구": [1.1, .24, .17, "#5e5638", "#94895e", "#eae6d6", "spot", "#6e6648", ""],
	"붕장어": [2.1, .085, .075, "#3a362e", "#5e574a", "#d8d2c4", "", "#2c2924", "eel"], "참다랑어": [.98, .27, .20, "#16243c", "#5e7488", "#dfe4e6", "", "#d8b42c", "moon"], "붉돔": [.95, .38, .15, "#a83a2e", "#d8705c", "#f0d4c8", "", "#c04a3a", "round"], "방어": [1.12, .25, .16, "#2c4a56", "#a4b4b8", "#eef0ec", "belt", "#c8a83a", "moon"],
	"청새치": [1.5, .19, .12, "#142a52", "#4a6c94", "#e4e8ea", "bar", "#1c3a6a", "bill"], "청상아리": [1.25, .20, .16, "#25384e", "#50677c", "#eeeeea", "", "#2c4058", "shark"],
	"크래피": [.9, .40, .13, "#3f4a3c", "#aab09a", "#eceadb", "spot", "#59604e", "round"], "브라운 송어": [1.1, .25, .14, "#4a3a1e", "#a07c3c", "#e6d6a4", "spot", "#8a6430", ""], "월아이": [1.2, .22, .14, "#3e4420", "#8f8a3e", "#ece8cc", "bar", "#6a6a30", "long"], "연어": [1.12, .25, .15, "#3a4a52", "#b0b8b8", "#f0efe8", "spot", "#6a6e6c", ""],
	"소금 퍼치": [.95, .33, .15, "#6a4a30", "#c09a6a", "#efe4cc", "bar", "#b8603a", "round"], "블루피시": [1.15, .24, .13, "#2a5a5e", "#8fb0ae", "#eef2ee", "", "#3e6466", ""], "검은 볼락": [.95, .36, .17, "#1c1e22", "#3a3c40", "#6a6a68", "", "#18191c", "round"], "만새기": [1.3, .27, .10, "#1e7a5a", "#c8b830", "#f0e28a", "spot", "#2a6aa8", "moon"],
	"늙은 메기 그랜피": [1.1, .23, .22, "#22241f", "#4a4a3e", "#b8b098", "scale", "#2a2b25", "whisker"], "은빛 송어 실버 퀸": [1.12, .26, .14, "#7f8c94", "#dfe6e8", "#ffffff", "", "#a8b4ba", ""], "흰 잉어 팬텀": [1.0, .32, .18, "#cfc9bc", "#ece8de", "#fbf9f2", "scale", "#d8c8b0", ""], "외눈 농어 캡틴": [1.12, .27, .16, "#22302e", "#7f8c88", "#dfe2da", "line", "#33403c", ""]}
static var _m := {}
static func size(name: String, kg: float) -> float: return .38 * pow(kg, 1 / 3.0) * LOOK[name][0]
static func mesh(name: String) -> Mesh:
	if not _m.has(name): _m[name] = _make(LOOK[name])
	return _m[name]

const PROF := [[0, .05], [.03, .34], [.10, .62], [.2, .87], [.34, 1.0], [.5, .92], [.65, .68], [.8, .36], [.9, .19], [1, .17]]
const EVEN := [[0, .12], [.03, .55], [.08, .85], [.18, 1.0], [.4, 1.0], [.62, .9], [.8, .62], [.93, .3], [1, .2]]
static func _at(P: Array, t: float) -> float:
	for i in P.size() - 1: if t <= P[i + 1][0]: var k := clampf((t - P[i][0]) / (P[i + 1][0] - P[i][0]), 0, 1); return lerpf(P[i][1], P[i + 1][1], k * k * (3 - 2 * k))
	return P[-1][1]
static func _make(L: Array) -> Mesh:
	var g := Geo.new(); var N := 44; var S := 20; var h: float = L[1] / 2; var w: float = L[2] / 2; var sh: String = L[8]; var P: Array = EVEN if sh in ["long", "eel"] else PROF; var back := Color(L[3]); var mid := Color(L[4]); var belly := Color(L[5]); var fin := Color(L[7]); var tail := .16 if sh != "eel" else .02
	var body := 1.0 - tail; var cx := func(t: float) -> float: return sin(t * 7.0) * .05 * t if sh == "eel" else sin(t * 3.4) * .02 * t
	var zz := func(t: float) -> float: return .5 - t * body
	for r in N + 1:
		var t := float(r) / N; var k := _at(P, t); var hh := h * k; var ww := w * pow(k, .8) * (1.0 if t < .7 else lerpf(1.0, .5, (t - .7) / .3))
		for q in S:
			var a := q * TAU / S; var s := sin(a); var c := cos(a); var c3 := mid.lerp(back, smoothstep(.1, .75, s)) if s > 0 else mid.lerp(belly, smoothstep(.0, .6, -s)); var u := fposmod(sin(r * 12.9 + q * 78.2) * 43758.5, 1.0)
			match L[6]:
				"bar": if s > -.35: c3 = c3.lerp(back.darkened(.25), .55 * smoothstep(.2, .8, sin(t * 44)))
				"line": if s > -.35: c3 = c3.lerp(Color("#22261f"), .7 * smoothstep(.45, .9, sin(a * 11 + .8)) * float(t > .16))
				"band": c3 = c3.lerp(Color("#c65a62"), .7 * clampf(1 - absf(s) * 4.5, 0, 1)); if s > .1 and u > .86: c3 = Color("#22261f")
				"spot": if s > -.2 and u > .74: c3 = c3.lerp(back.darkened(.4) if q % 2 else belly, .55)
				"scale": if (r + q) % 2 == 0: c3 = c3.darkened(.14)
				"wave": if s > .25: c3 = c3.lerp(Color("#0c2630"), .85 * smoothstep(.1, .6, sin(t * 75 + s * 9)))
				"belt": c3 = c3.lerp(Color("#d0b040"), .8 * clampf(1 - absf(s - .12) * 7, 0, 1))
				"plate": if absf(s) < .22 or s > .93: c3 = c3.lerp(Color("#c4c4bc"), float(r % 4 == 0) * .8)
			if sh == "shark": c3 = belly if s < -.12 else back.lerp(mid, .3)
			if t > .15 and t < .175 and absf(s) < .8: c3 = c3.darkened(.35) # 아가미
			g.p.append(Vector3(c * ww + cx.call(t), signf(s) * pow(absf(s), .9) * hh * (1.0 if s > 0 else .92), zz.call(t))); g.n.append(Vector3(c / maxf(ww, .01), s / maxf(hh, .01), 0).normalized()); g.u.append(Vector2.ZERO); g.c.append(c3); g.t.append_array([1.0, 0.0, 0.0, 1.0])
	for r in N: for q in S: var a := r * S + q; var b := r * S + (q + 1) % S; g.i.append_array([a, b, a + S, b, b + S, a + S])
	var two := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void: g.tri(a, b, c, col); g.tri(a, c, b, col)
	var top := func(t: float, k := .93) -> Vector3: return Vector3(cx.call(t), h * _at(P, t) * k, zz.call(t))
	var fan := func(t0: float, t1: float, ht: float, sweep: float, sg: float, col: Color) -> void: # 등과 배의 지느러미: 살이 있는 부채꼴
		for q in 6:
			var a: Vector3 = top.call(lerpf(t0, t1, q / 6.0)); var b: Vector3 = top.call(lerpf(t0, t1, (q + 1) / 6.0)); a.y *= sg; b.y *= sg; var e := ht * (sin(PI * pow((q + .35) / 7.2, .6)) if sweep < .5 else 1.0 - q / 6.0); var e2 := ht * (sin(PI * pow((q + 1.35) / 7.2, .6)) if sweep < .5 else 1.0 - (q + 1) / 6.0)
			var a2 := a + Vector3(0, sg * e, -e * sweep - .01); var b2 := b + Vector3(0, sg * e2, -e2 * sweep - .01); var cl := col.darkened(.12 * (q % 2)); two.call(a, b, b2, cl); two.call(a, b2, a2, cl)
	match sh:
		"eel": fan.call(.2, .98, .035, .2, 1.0, fin); fan.call(.4, .98, .03, .2, -1.0, fin)
		"flat": fan.call(.08, .92, .10, .1, 1.0, fin); fan.call(.14, .92, .10, .1, -1.0, fin)
		"shark": fan.call(.36, .48, .15, .9, 1.0, fin); fan.call(.8, .84, .035, .9, 1.0, fin); fan.call(.78, .82, .03, .9, -1.0, fin)
		"bill": fan.call(.12, .62, .15, .6, 1.0, fin); fan.call(.66, .76, .06, .8, -1.0, fin); for q in 6: var a := q * TAU / 6; var b := (q + 1) * TAU / 6; g.tri(Vector3(0, 0, .74), Vector3(cos(a) * .012, sin(a) * .010, .47), Vector3(cos(b) * .012, sin(b) * .010, .47), back)
		"long": fan.call(.72, .86, .08, .4, 1.0, fin); fan.call(.74, .86, .07, .4, -1.0, fin)
		"moon": fan.call(.32, .5, .07, .8, 1.0, fin.lerp(back, .6)); fan.call(.56, .64, .09, 1.1, 1.0, fin); fan.call(.58, .66, .09, 1.1, -1.0, fin)
		_: fan.call(.28, .5, .10 + h * .2, .25, 1.0, fin); fan.call(.52, .74, .07 + h * .15, .3, 1.0, fin.lightened(.08)); fan.call(.62, .76, .07, .4, -1.0, fin)
	if sh != "eel": # 꼬리
		var o := Vector3(cx.call(1.0), 0, zz.call(1.0) + .01); var H: float = {moon = .19, bill = .20, shark = .19, flat = .11, round = .15}.get(sh, .14); var fork: float = {moon = .025, bill = .03, shark = .05, flat = .15, round = .10}.get(sh, .08); var y0 := h * .15
		for sg: float in [1.0, -1.0]:
			var tip := o + Vector3(0, sg * H * (.62 if sh == "shark" and sg < 0 else 1.0), -tail); var root_ := o + Vector3(0, sg * y0, 0); var notch := o + Vector3(0, 0, -fork)
			for q in 5: var a := root_.lerp(tip, q / 5.0) + Vector3(0, sg * sin(q / 5.0 * PI) * .012, 0); var b := root_.lerp(tip, (q + 1) / 5.0) + Vector3(0, sg * sin((q + 1) / 5.0 * PI) * .012, 0); two.call(notch, a, b, fin.darkened(.1 * (q % 2)))
	for sg: float in [1.0, -1.0]: # 가슴지느러미와 눈
		var t := .22; var ww := w * pow(_at(P, t), .8); var a := Vector3(sg * ww * .93 + cx.call(t), -h * .25, zz.call(t)); var ln := .24 if sh in ["shark", "moon", "bill"] else .13; if sh == "eel": ln = .04
		two.call(a, a + Vector3(sg * ln * .45, -ln * .25, -ln * .95), a + Vector3(sg * .01, -h * .12, -.055), fin)
		var te := .075 if sh != "bill" else .06; var we := w * pow(_at(P, te), .8); var es := .021 if sh != "eel" else .010; var ep := Vector3(sg * we * .86 + cx.call(te), h * _at(P, te) * .32, zz.call(te)); if sh == "flat": ep = Vector3(w * .8, h * (.18 if sg > 0 else .02), zz.call(.11))
		g.ball(ep, Vector3(es * .5, es, es), Color("#c9b45a") if sh != "shark" else Color("#101214"), 10); g.ball(ep + Vector3(sg * es * .32 if sh != "flat" else es * .3, 0, .002), Vector3(es * .35, es * .6, es * .6), Color("#08090a"), 8)
		if sh == "whisker": for q in 3: var m := Vector3(sg * w * .35, -h * .1 * q, .47); two.call(m, m + Vector3(sg * .10, -.03 - q * .02, .03 - q * .05), m + Vector3(0, -.006, 0), back)
	return g.mesh(Geo.mat({roughness = .24, metallic = .12, metallic_specular = .75}))
