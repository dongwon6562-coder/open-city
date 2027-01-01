class_name Bank
## 은행 세 곳의 자리, 겉모습, 안쪽 모양. 터는 일은 heist.gd
## 방 좌표는 deco.gd와 같다: u 옆, v 안쪽(정문이 0). 로비 - 창구(v 7.2) - 직원 자리와 둥근 금고문(v 10.7) - 금고실, 복도, 경비실, 뒷문(v 16)

const D = preload("res://scripts/deco.gd")
## 이름, 간판, 난이도, 금고의 돈, 땅 번호
const LIST := [["올드 마켓 저축은행", "OLD MARKET SAVINGS", 1, 8000, 630], ["핼야드 신탁은행", "HALYARD TRUST", 2, 18000, 506], ["린던 머천트 은행", "LINDEN MERCHANT BANK", 3, 40000, 2800]]
const LOT := {630: 0, 506: 1, 2800: 2}
const SIZE := [18.0, 17.0, 4.6]
const DEEP := 3.4 ## 기둥 뒤로 물러난 깊이
const VAULT := Vector2(5.0, 10.7); const HOLE := 1.02 ## 금고문의 가운데와 구멍 반지름

static func near(o: Vector2) -> bool: ## 은행 정문 앞인가
	for j in LOT: var l: Array = World.lots[j]; if o.distance_to(Vector2(l[0], l[1]) + Vector2(sin(l[2]), cos(l[2])) * (float(l[4]) / 2 + 4)) < float(l[3]) / 2 + 1: return true
	return false
static func all() -> Array:
	var o := []
	for i in LIST.size(): var l: Array = World.lots[LIST[i][4]]; o.append({id = "bank%d" % i, k = "bank", n = i, name = LIST[i][0], near = Vector2(l[0], l[1]), kinds = [l[5]]})
	return o
## 자리가 정해진 뒤: 정문은 기둥 안쪽, 뒷문은 건물 뒤
static func place(p: Dictionary) -> void:
	var l: Array = World.lots[p.lot]; var f: Vector2 = p.out; p.at -= f * (DEEP + .1); p.rear = Vector2(l[0], l[1]) - f * (l[4] / 2 + .75)

# ---------- 겉모습 (builder.gd의 땅 좌표: +z가 길) ----------
static func house(b: Builder, i: int, w: float, d: float) -> void:
	var st: Color = [Color("#cfc4ac"), Color("#b9b6ae"), Color("#d6d0c2")][i]; var dk := st.darkened(.2); var g := b._b("far" if b.lite else "plain", 0, 0); var h: float = [10.6, 13.6, 16.8][i]; b.base(w - .1, d, dk)
	var front := d / 2 - DEEP; var dp := d - DEEP - .3; var cz := front - dp / 2; b._bld(0, cz, w - .3, dp, h, "deco", ["#d8ccb4", "#c4c0b6", "#dcd6c8"][i], false)
	g.box(0, .15, front - .1, w - .1, 6.2, .5, st) # 길 쪽 아래층은 창 없는 돌벽
	for q in 7: g.box(0, .15 + q * .88, front + .17, w - .1, .035, .05, dk.darkened(.25))
	var n := 6; var span := minf(w - 3.0, 15.0); var y := 6.0; var z := front + DEEP - .75
	g.box(0, .15, front + DEEP / 2, w - .1, .12, DEEP, dk); g.box(0, .15 + y, front + DEEP / 2 - .1, span + 2.0, 1.25, DEEP - .1, st); g.box(0, .15 + y + 1.25, front + DEEP / 2 - .05, span + 2.7, .3, DEEP + .5, st.lightened(.08)); g.box(0, .15 + y - .12, front + DEEP / 2 - .1, span + 2.2, .14, DEEP, dk)
	var y1 := .15 + y + 1.55; var z1 := front + DEEP + .05; var hw := span / 2 + 1.3; var up := 2.3 # 박공
	for e in [[z1, 1.0], [front, -1.0]]:
		if float(e[1]) > 0: g.tri(Vector3(-hw, y1, e[0]), Vector3(hw, y1, e[0]), Vector3(0, y1 + up, e[0]), st)
	var N := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	g.face(Vector3(hw + .2, y1, z1 + .15), Vector3(hw + .2, y1, front), Vector3(0, y1 + up + .2, front), Vector3(0, y1 + up + .2, z1 + .15), dk, N); g.face(Vector3(-hw - .2, y1, front), Vector3(-hw - .2, y1, z1 + .15), Vector3(0, y1 + up + .2, z1 + .15), Vector3(0, y1 + up + .2, front), dk, N)
	if b.lite: return
	for s: float in [-1.0, 1.0]: g.face(Vector3(s * (hw + .2), y1, z1 + .15), Vector3(0, y1 + up + .2, z1 + .15), Vector3(0, y1 + up - .1, z1 + .15), Vector3(s * (hw + .2), y1 - .25, z1 + .15), st.lightened(.1), N) if s < 0 else g.face(Vector3(0, y1 + up + .2, z1 + .15), Vector3(s * (hw + .2), y1, z1 + .15), Vector3(s * (hw + .2), y1 - .25, z1 + .15), Vector3(0, y1 + up - .1, z1 + .15), st.lightened(.1), N)
	for q in n:
		var x := -span / 2 + span * q / (n - 1); g.box(x, .15, z, 1.18, .28, 1.18, st)
		var prof := []; for e in [[.43, .56], [.5, .56], [.62, .47], [2.2, .465], [4.2, .42], [5.4, .39], [5.5, .47], [5.6, .47], [5.72, .56]]: prof.append([.15 + float(e[0]) - .15, e[1], e[1], x, z])
		g.body(prof, st.lightened(.04), 2, 18); g.box(x, .15 + 5.6, z, 1.2, .3, 1.2, st)
		b.box_col(x, z, .95, .95, 6.0)
	for q in 24: g.box(-span / 2 - .8 + (span + 1.6) * q / 23.0, .15 + y + 1.05, front + DEEP + .02, .26, .2, .22, st.darkened(.05)) # 이빨 무늬
	# 정문: 청동 문틀, 유리 두 짝, 위에 둥근 시계
	var br := Color("#5a4630"); var m := b._b("metal", 0, 0); g.box(0, .15, front + .2, 3.3, 3.9, .16, st.lightened(.1)); m.box(0, .15, front + .26, 2.5, 3.3, .14, br)
	g.box(0, .4, front + .3, 2.1, 2.7, .1, Color("#1a2226"))
	for s: float in [-1.0, 1.0]:
		m.box(s * .55, .27, front + .37, .06, 2.85, .06, br); m.box(s * .14, 1.15, front + .4, .05, .7, .09, Color("#c9a45a")); m.box(s * 1.05, .27, front + .37, .07, 2.85, .06, br)
	m.box(0, .27, front + .37, .1, 2.85, .07, br); m.box(0, 2.35, front + .37, 2.1, .07, .06, br); m.box(0, .27, front + .37, 2.1, .3, .05, br)
	for s: float in [-1.0, 1.0]: # 깃대와 벽등
		m.box(s * 2.5, 2.3, front + .3, .16, .5, .2, br); b._b("plain", 0, 0).box(s * 2.5, 2.42, front + .42, .2, .34, .14, Color("#fff0c8"))
	b._front(0, front - .5, 9.0, 1.0, 0); b._front(0, cz, w - .3, dp, 2)
	for s: float in [-1.0, 1.0]: # 화단
		g.box(s * (w / 2 - 1.4), .15, front + DEEP - 1.0, 1.5, .6, 1.2, dk); b.box_col(s * (w / 2 - 1.4), front + DEEP - 1.0, 1.5, 1.2, .8)
	# 뒷문: 철문, 차양, 등, 환풍구
	var bz := cz - dp / 2 - .02; g.box(0, .15, bz + .1, w * .5, 3.8, .3, dk); m.box(0, .15, bz - .08, 1.5, 2.5, .12, Color("#33393c")); m.box(0, .2, bz - .15, 1.2, 2.3, .06, Color("#5b6568")); m.box(.42, 1.1, bz - .2, .06, .22, .08, Color("#c4c8ca")); m.box(0, 2.85, bz - .55, 1.9, .08, 1.0, Color("#40484b")); g.box(0, 2.66, bz - .3, .34, .16, .2, Color("#ffe0a0"))
	m.box(2.6, 1.6, bz - .1, 1.1, .8, .12, Color("#6d7678")); for q in 5: m.box(2.6, 1.68 + q * .14, bz - .18, 1.0, .05, .05, Color("#3c4446"))
	m.box(-2.3, .15, bz - .6, 1.6, 1.25, .95, Color("#2f5a44")); b.box_col(-2.3, bz - .6, 1.6, .95, 1.3)

## 간판 글자와 뒷문 표시 (rooms.gd가 자리에 붙인다)
static func signs(p: Dictionary, par: Node3D) -> void:
	var l: Array = World.lots[p.lot]; var f: Vector2 = Vector2(sin(l[2]), cos(l[2])); var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf"); var o: Vector2 = Vector2(l[0], l[1]) + f * (l[4] / 2 + .03)
	var s := Label3D.new(); s.text = LIST[p.n][1]; s.font = font; s.font_size = 118; s.pixel_size = .0072; s.outline_size = 0; s.modulate = Color("#2a2117"); s.shaded = true; s.position = Vector3(o.x, l[6] + 6.5, o.y); s.rotation.y = l[2]; s.visibility_range_end = 180; s.double_sided = false; par.add_child(s)

# ---------- 안쪽 ----------
static func look(r: int, dark: bool) -> Dictionary:
	var o: Dictionary = [{w = [D.PLASTER, "#d8ccb0"], f = [D.TERRAZZO, "#b8ab94"], c = [D.PLASTER, "#e0d8c6"], low = [D.WOOD, "#5e3a22", 1.25], light = "#ffe2b8", amb = .46},
		{w = [D.PLASTER, "#b9c0c0"], f = [D.MARBLE, "#a8a49c"], c = [D.PLASTER, "#d4d6d2"], low = [D.WOOD, "#3f2a1e", 1.25], light = "#fff0dc", amb = .48},
		{w = [D.MARBLE, "#d6cfc0"], f = [D.MARBLE, "#cfc6b4"], c = [D.PLASTER, "#e8e2d2"], low = [D.MARBLE, "#3a4a44", 1.3], light = "#ffe8c4", amb = .5}][r]
	if dark: o.amb = .13; o.light = "#a9bfe0"
	return o

static func fill(p: Dictionary, d: Deco) -> void:
	var m := -1.0 if p.n == 1 else 1.0; var dark: bool = p.dark; var X := d.W / 2; var V := d.D - 1.0; var wall: Array = d.back_wall; var wc := Color(wall[1]).darkened(.04); var wood := Color(["#5e3a22", "#3f2a1e", "#33413c"][p.n]); var brass := Color("#c9a45a"); var steel := Color("#aab0b2")
	p.m = m; p.seats = []; p.acts = {}; p.aisle = d.w(0, 1.2); p.hides = []; p.safe = Vector2(1e6, 0); p.box = p.safe; p.cam = p.safe; p.till = p.safe
	var at := func(u: float, v: float) -> Vector2: return d.w(m * u, v)
	var bx := func(u: float, y: float, v: float, wu: float, h: float, wv: float, c: Color, mt := D.PLAIN, solid := false) -> void: d.box(m * u, y, v, wu, h, wv, c, mt, solid)
	var pt := func(k: String, u: float, v: float, deg := 0.0, y := 0.0, c := Color.WHITE, s := 1.0, solid := false) -> void: d.put(k, m * u, v, m * deg, y, c, s, solid)
	var wl := func(u0: float, u1: float, v0: float, v1: float) -> void: d.box(m * (u0 + u1) / 2, 0, (v0 + v1) / 2, maxf(u1 - u0, .2), d.H, maxf(v1 - v0, .2), wc, wall[0], true)
	# 천장 등. 밤에는 비상등 몇 개만
	for e in ([[-4.4, 3.2, 1.7], [4.4, 3.2, 1.7], [0.0, 5.6, 1.4]] if not dark else [[0.0, .4, .5]]): d.hang("chand" if p.n else "hang2", m * e[0], e[1], e[2], .5, 1.25)
	for e in [[-1.6, 9.1], [3.4, 9.1], [7.4, 9.1]]: if not dark or e[0] > 7: d.tube(m * e[0], e[1], 1.5, .8 if not dark else .35, false)
	for e in [[-6.8, 11.7, .8], [-1.0, 11.7, .7], [-1.2, 14.4, .8], [-6.6, 14.4, .7], [4.0, 13.4, 1.0], [7.2, 13.4, 1.0]]: d.tube(m * e[0], e[1], 1.2, e[2] * (.42 if dark else 1.0), false)
	# 로비: 기둥, 카펫, 줄 서는 띠, 소파, 필기대, 현금 인출기
	for s in [-1.0, 1.0]:
		for q in 2:
			var v := 1.5 + q * 4.0; d.turned(s * 4.5, 0, v, [[.46, 0.0], [.46, .22], [.36, .3], [.33, d.H - .45], [.43, d.H - .3], [.46, d.H]], Color("#d6ccb8") if p.n != 1 else Color("#8d938f"), D.MARBLE, 18); d.block(s * 4.5, v, .7, .7, 4.0)
	bx.call(0, .004, 2.6, 2.4, .008, 5.4, Color(["#6a2430", "#24384a", "#2c4a3e"][p.n]), D.CARPET)
	for e in [[-1.7, 6.0, 3.4], [-1.7, 5.1, 3.4]]:
		for q in 3: var u: float = e[0] + q * e[2] / 2; d.turned(m * u, 0, e[1], [[.15, 0.0], [.15, .03], [.025, .05], [.025, .92], [.045, .95], [.0, .99]], brass, D.METAL, 10)
		bx.call(e[0] + e[2] / 2, .84, e[1], e[2], .05, .012, Color("#7a1f2a"), D.CLOTH)
	bx.call(-7.4, .004, 2.8, 2.8, .01, 3.6, Color("#4a4438"), D.CARPET); pt.call("sofa1", -8.4, 2.8, 90, 0, Color.WHITE, 1.05, true); pt.call("arm2", -6.6, 1.2, 180, 0, Color.WHITE, .95); pt.call("arm2", -6.6, 4.4, 0, 0, Color.WHITE, .95); pt.call("low3", -7.1, 2.8, 90, 0, Color.WHITE, .9, true); pt.call("plant1", -8.4, .0, 0, 0, Color.WHITE, 1.15, true); pt.call("plant2", -8.4, 5.6, 0, 0, Color.WHITE, 1.3, true)
	d.counter(m * 2.2, 2.9, 1.7, .55, 1.08, wood, D.WOOD, Color("#d8d0c0"), D.MARBLE); pt.call("note", 1.8, 2.9, 10, 1.13); pt.call("note", 2.6, 2.9, 190, 1.13)
	for q in 2: # 현금 인출기
		var au := 2.4 + q * 1.1; bx.call(au, 0, -.72, .8, 1.75, .55, Color("#2b4a5e"), D.PLAIN, true); bx.call(au, 1.0, -.43, .56, .5, .04, Color("#11181c")); d.glow(m * au, 1.12, -.405, .4, .28, .01, Color(.35, .8, 1.1)); bx.call(au, .86, -.4, .5, .05, .16, steel, D.METAL); d.glow(m * au, 1.6, -.44, .6, .1, .01, Color(.9, 1.5, 1.7) * (.4 if dark else 1.0))
	_ring(d, 0, 3.55, 7.04, .33, .42, .08, brass); _disc(d, 0, 3.55, 7.08, .34, .06, Color("#ece6d4")); d.box(0, 3.55, 7.03, .025, .24, .02, Color("#17181a")); d.box(m * .07, 3.54, 7.03, .16, .025, .02, Color("#17181a")); bx.call(0, 2.74, 7.2, .3, .5, .2, wood, D.WOOD); pt.call("pic1", -X + .02, 2.8, 90, 1.6, Color.WHITE, 1.4); pt.call("pic2", X - .02, 4.8, -90, 1.6, Color.WHITE, 1.3)
	# 지점장 자리: 유리 칸막이
	for e in [[5.3, 5.3, 1.3, 2.7], [5.3, 5.3, 3.7, 4.4], [5.3, 9.0, 4.4, 4.4]]:
		var wu: float = maxf(e[1] - e[0], .06); var wv: float = maxf(e[3] - e[2], .06); var cu: float = (e[0] + e[1]) / 2; var cv: float = (e[2] + e[3]) / 2; bx.call(cu, 0, cv, wu, .9, wv, wood, D.WOOD); d.glass(m * cu, .9, cv, wu * .4 if wu < .1 else wu, 1.5, wv * .4 if wv < .1 else wv, Color(.8, .92, .95, .13)); bx.call(cu, 2.4, cv, wu, .06, wv, wood, D.WOOD); d.block(m * cu, cv, wu, wv, 2.4)
	pt.call("desk", 7.3, 2.7, 0, 0, Color.WHITE, 1.05, true); pt.call("laptop", 7.3, 2.75, 180, .8 * 1.05); pt.call("chair4", 7.3, 3.6, 0); pt.call("chair1", 6.7, 1.7, 180); pt.call("chair1", 7.9, 1.7, 180); pt.call("plant3", 8.55, 4.0, 0, 0, Color.WHITE, 1.4)
	p.boss = at.call(7.3, 3.55); p.desk = at.call(6.35, 3.4)
	# 창구: 대리석 받침, 유리, 은행원 셋
	var cw := 12.9; var cc := 2.45; d.counter(m * cc, 7.2, cw, .75, 1.08, wood, D.WOOD, Color("#d8d0c0"), D.MARBLE); p.tells = []
	for q in 4: var u: float = [-4.0, .0, 4.0, 8.85][q]; bx.call(u, 1.13, 7.2, .1, 1.5, .1, brass, D.METAL)
	bx.call(cc, 2.6, 7.2, cw, .14, .22, wood, D.WOOD)
	for q in 3:
		var u := -2.0 + q * 4.0; d.glass(m * u, 1.42, 7.2, 3.86, 1.18, .02, Color(.8, .93, .92, .10)); bx.call(u, 1.4, 7.2, 3.86, .025, .04, brass, D.METAL); pt.call("laptop", u + .75, 7.32, 200, 1.13); d.turned(m * (u - .55), 1.13, 7.05, [[.05, 0.0], [.05, .1], [.0, .1]], Color("#2a2c30"), D.PLAIN, 8); bx.call(u, .55, 7.68, 1.4, .3, .32, Color("#3a4246"), D.METAL)
		d.glow(m * u, 2.78, 7.15, .5, .2, .03, Color(.3, 1.3, .7) if not dark else Color(.05, .12, .08)); pt.call("stool1", u, 8.1, 0, 0, Color.WHITE, .85); p.tells.append(at.call(u, 7.95))
	wl.call(-X, -6.7, 7.1, 7.3); bx.call(-5.55, 3.0, 7.2, 2.3, d.H - 3.0, .2, wc, wall[0]) # 옆 통로
	# 뒷벽과 둥근 금고문 자리
	var r := HOLE + .12; var vu := VAULT.x; var z := VAULT.y
	wl.call(-X, -6.65, z - .15, z + .15); bx.call(-5.95, 2.25, z, 1.4, d.H - 2.25, .3, wc, wall[0]); d.box(m * (-5.25 + vu - r) / 2, 0, z, vu - r + 5.25, d.H, .3, wc, wall[0], true); d.box(m * (vu + r + X) / 2, 0, z, X - vu - r, d.H, .3, wc, wall[0], true); bx.call(vu, 2 * r + .02, z, 2 * r, d.H - 2 * r, .3, wc, wall[0])
	for e in [-6.7, -5.2]: bx.call(e, 0, z, .1, 2.3, .36, wood.darkened(.2), D.WOOD)
	bx.call(-5.95, 2.22, z, 1.6, .1, .36, wood.darkened(.2), D.WOOD)
	_ring(d, m * vu, r + .02, z - .17, r - .05, r + .42, .1, Color("#7c8588")); for q in 16: var a := TAU * q / 16; d.turned(m * vu + cos(a) * (r + .24), r + .02 + sin(a) * (r + .24) - .03, z - .26, [[.045, 0.0], [.045, .06], [.0, .06]], Color("#d4d8da"), D.METAL, 6)
	for s in [-1.0, 1.0]: for q in 6: # 둥근 구멍의 귀퉁이를 메운다
		var a := q * PI / 12; var x := r * cos(a + PI / 24); var yy := r * sin(a + PI / 12)
		for t in [-1.0, 1.0]: if x < r - .02 and (t > 0 or yy < r - .1): bx.call(vu + s * (x + r) / 2, r + .02 + (r * sin(a) if t > 0 else -r * sin(a + PI / 12)), z, r - x, r * (sin(a + PI / 12) - sin(a)) + .01, .29, steel.darkened(.2), D.METAL)
	p.tillat = [at.call(-2.0, 8.0), at.call(2.0, 8.0), at.call(6.0, 8.0)]
	pt.call("draw", -3.2, 10.2, 0, 0, Color.WHITE, 1.0, true); pt.call("draw", -2.3, 10.2, 0, 0, Color.WHITE, 1.0, true)
	# 금고실
	wl.call(1.7, 1.9, z + .15, V); var sc := Color("#7d868a")
	bx.call(5.45, .004, 13.4, 7.0, .008, 5.0, Color("#7d8284"), D.CONCRETE); bx.call(5.45, 0, V - .02, 7.0, 3.0, .05, Color("#868e91"), D.PLAIN); bx.call(5.45, 1.3, V - .06, 7.0, .05, .04, steel.darkened(.3), D.PLAIN); bx.call(5.45, 2.9, V - .06, 7.0, .08, .04, steel.darkened(.3), D.PLAIN)
	for u: float in [1.92, X - .02]: bx.call(u, 0, 13.4, .04, 3.25, 5.2, sc.darkened(.45), D.PLAIN)
	for u: float in [1.92, X - .02]: for a in 9: for b in 7: # 대여 금고 칸
		var v := 11.2 + a * .54; bx.call(u + (.03 if u < 5 else -.03), .25 + b * .42, v, .05, .39, .51, sc.lightened(.05 + .05 * ((a * 3 + b * 5) % 3)), D.PLAIN); bx.call(u + (.065 if u < 5 else -.065), .42 + b * .42, v + .16, .03, .05, .05, brass, D.METAL)
	p.spots = []
	for s in [-1.0, 1.0]: # 돈 선반 둘과 가운데 수레
		var su: float = 5.45 + s * 2.1; for lv in 3: bx.call(su, .3 + lv * .55, 15.45, 1.7, .04, .62, steel, D.METAL)
		for e in [-1.0, 1.0]: for f in [-1.0, 1.0]: bx.call(su + e * .82, 0, 15.45 + f * .28, .05, 1.75, .05, steel, D.METAL)
		d.block(m * su, 15.45, 1.7, .62, 1.7); d.shade(m * su, 15.45, 1.7, .62)
		for lv in 2: for e in [-1.0, 1.0]: p.spots.append([at.call(su + e * .4, 15.3), .89 + lv * .55, at.call(su + e * .4, 14.75)])
	bx.call(5.45, .55, 13.3, 1.5, .05, .9, steel, D.METAL); bx.call(5.45, .18, 13.3, 1.5, .04, .9, steel, D.METAL); d.block(m * 5.45, 13.3, 1.5, .9, .9); d.shade(m * 5.45, 13.3, 1.5, .9)
	for e in [-1.0, 1.0]: for f in [-1.0, 1.0]: bx.call(5.45 + e * .7, .05, 13.3 + f * .4, .04, .95, .04, steel, D.METAL); d.turned(m * (5.45 + e * .7), 0, 13.3 + f * .4, [[.05, 0.0], [.06, .05], [.0, .08]], Color("#1a1c1e"), D.PLAIN, 8)
	for e in [[-.42, -.2], [.42, -.2], [-.42, .24], [.42, .24]]: p.spots.append([at.call(5.45 + e[0], 13.3 + e[1]), .6, at.call(5.45 + signf(e[0]) * 1.15, 13.3 + e[1])])
	# 복도, 경비실, 쉬는 방, 뒷문
	wl.call(-X, -5.35, 12.7, 12.9); wl.call(-4.25, -3.7, 12.7, 12.9); bx.call(-4.8, 2.25, 12.8, 1.1, d.H - 2.25, .2, wc, wall[0]); wl.call(-3.9, -3.7, 12.9, V)
	for e in [-5.35, -4.25]: bx.call(e, 0, 12.8, .1, 2.3, .26, wood.darkened(.2), D.WOOD)
	pt.call("desk", -7.0, 15.35, 180, 0, Color.WHITE, 1.1, true); pt.call("chair4", -7.0, 14.5, 180); p.console = at.call(-6.2, 14.55); p.post = [at.call(-7.0, 14.5), at.call(-7.0, 15.8)]
	for a in 3: for b in 2: bx.call(-8.0 + a * 1.0, 1.35 + b * .62, V - .05, .94, .56, .06, Color("#15181a")); d.glow(m * (-8.0 + a), 1.4 + b * .62, V - .09, .84, .46, .01, [Color(.32, .42, .45), Color(.25, .34, .36), Color(.4, .5, .5)][(a + b) % 3])
	pt.call("rack3", -8.6, 13.4, 90, 0, Color.WHITE, .9, true)
	pt.call("round1", .2, 14.0, 0, 0, Color.WHITE, 1.0, true); pt.call("chair2", -.6, 14.0, 90); pt.call("chair2", 1.0, 14.0, -90); pt.call("fan", 1.4, 15.6, 20, 0, Color.WHITE, 1.0); d.counter(m * -2.7, 15.65, 1.6, .55, .9, Color("#8a8f90"), D.PLAIN, Color("#d8d4ca"), D.PLAIN); pt.call("kettle", -3.0, 15.65, 0, .95); pt.call("box", 1.35, 12.95, 10, 0, Color.WHITE, 1.1, true)
	bx.call(-.6, 0, V - .03, 1.5, 2.45, .1, Color("#33393c"), D.METAL); bx.call(-.6, .02, V - .1, 1.24, 2.3, .05, Color("#6b7578"), D.METAL); bx.call(-.6, 1.0, V - .15, 1.0, .06, .05, Color("#c23a2a"), D.PLAIN); d.glow(m * -.6, 2.6, V - .06, .5, .16, .04, Color(1.9, .3, .25))
	p.back = at.call(-.6, V - .7)
	# 감시 카메라 [자리, 높이, 가운데 방향(방 좌표의 도), 훑는 폭]
	p.eyes = []
	for e in [[8.5, -.5, -2.0, 5.0], [8.5, 7.7, 0.0, 9.4], [-8.6, 11.1, 2.0, 11.8], [-3.5, 13.05, .8, 12.2]]:
		var a: Vector2 = at.call(e[0], e[1]); var b: Vector2 = at.call(e[2], e[3]); p.eyes.append({at = a, y = 2.9, yaw = atan2(b.x - a.x, b.y - a.y), room = Vector2(e[0], e[1]), arc = .72 if e[1] != 13.05 else .5})
	# 걸을 수 있는 점
	p.nav = []
	for e in [[0, .3], [0, 2.4], [0, 4.4], [-3.2, 3.4], [-3.2, 6.2], [-5.5, 2.8], [-5.6, 6.2], [-5.6, 8.4], [3.4, 1.2], [3.4, 4.5], [4.7, 3.2], [6.0, 3.2], [2.6, 6.4], [6.8, 6.3], [-3.0, 9.1], [0, 9.1], [2.8, 9.2], [5.0, 9.2], [7.6, 9.2], [-5.95, 9.6], [-5.95, 11.7], [-4.8, 11.8], [-7.8, 11.8], [-2.0, 11.8], [.6, 11.8], [-2.2, 14.3], [-.6, 15.2], [-1.4, 13.0], [-4.8, 13.6], [-6.2, 14.0], [-7.6, 13.9], [5.0, 11.7], [3.6, 12.2], [7.4, 12.2], [3.4, 14.5], [7.6, 14.5], [5.45, 14.5]]: p.nav.append(at.call(e[0], e[1]))
	p.beat = [[-3.0, 9.1], [2.8, 9.2], [7.4, 9.2], [-5.95, 11.7], [-7.8, 11.8], [.6, 11.8]].map(func(e): return at.call(e[0], e[1])) # 밤 순찰
	p.beat2 = [[0, 1.2], [-3.2, 3.4], [-5.6, 6.2], [3.4, 1.2], [6.8, 6.3], [2.6, 6.4]].map(func(e): return at.call(e[0], e[1]))
	for e in [[-2.0, 6.25, -2.0, 8.0, 0.0], [2.0, 6.25, 2.0, 8.0, 0.0], [-.6, 5.5, -1.7, 5.5, 0.0], [-8.2, 2.4, 0, 2.4, .46], [-6.6, 4.3, -6.6, 2.0, .46], [2.2, 2.4, 2.2, 4.0, 0.0], [6.7, 1.75, 7.3, 3.5, .46], [2.9, -.0, 2.6, -1.0, 0.0]]: d.seat(p, m * e[0], e[1], m * e[2], e[3], e[4])
	p.clerk = p.tells[0]; p.teller = at.call(-2.0, 6.2); p.gate = at.call(-5.55, 7.2); p.staff = at.call(-5.95, z); p.vault = at.call(vu, z - .75)

## 둥근 쇠테 (벽에 붙은 고리)
static func _ring(d: Deco, u: float, y: float, v: float, r0: float, r1: float, t: float, col: Color) -> void:
	var n := 40; var c := d.w(u, v); var X := Vector3(d.side.x, 0, d.side.y); var Z := Vector3(d.axis.x, 0, d.axis.y); var o := Vector3(c.x, d.fl + y, c.y); d.sf.m = D.METAL if r1 < 1.0 else D.PLAIN; var U := [Vector2.ZERO, Vector2(.2, 0), Vector2(.2, .2), Vector2(0, .2)]; var flip := X.cross(Vector3.UP).dot(Z) < 0
	for q in n:
		var a := TAU * q / n; var b := TAU * (q + 1) / n; var A := X * cos(a) + Vector3.UP * sin(a); var B := X * cos(b) + Vector3.UP * sin(b)
		for e in [[o + A * r0 + Z * t, o + A * r1 + Z * t, o + B * r1 + Z * t, o + B * r0 + Z * t], [o + A * r1 + Z * t, o + A * r1, o + B * r1, o + B * r1 + Z * t], [o + A * r0, o + A * r0 + Z * t, o + B * r0 + Z * t, o + B * r0]]:
			if flip: d.sf.face(e[3], e[2], e[1], e[0], col, U)
			else: d.sf.face(e[0], e[1], e[2], e[3], col, U)

# ---------- 움직이는 것: 문, 금고문, 돈다발 ----------
## 돌쩌귀를 가운데로 하는 노드. make가 그리는 자리는 방 좌표 그대로
static func hinge(p: Dictionary, u: float, v: float, make: Callable) -> Node3D:
	var d := Deco.new(p, Rooms.FLOOR); d.W = p.W; d.D = p.D; d.H = p.H; d.amb = p.look.amb; d.lampc = Color(p.look.light); d.wallc = Color(p.look.w[1]); d.floorc = Color(p.look.f[1]); d.ceilc = Color(p.look.c[1]); d.lamps.assign(p.lamps); make.call(d)
	var c := d.w(p.m * u, v); var n := Node3D.new(); n.position = Vector3(c.x, 0, c.y); p.room.add_child(n); var k := Node3D.new(); k.position = -n.position; n.add_child(k); d.build(k); return n
static func gate(p: Dictionary) -> Node3D: # 창구 옆 낮은 문
	return hinge(p, -6.68, 7.2, func(d): d.box(p.m * -5.57, .12, 7.2, 2.14, .95, .06, Color("#5e3a22"), D.WOOD); d.box(p.m * -5.57, 1.07, 7.2, 2.2, .05, .16, Color("#c9a45a"), D.METAL))
static func staff(p: Dictionary) -> Node3D: # 직원 문
	return hinge(p, -6.65, 10.7, func(d): d.box(p.m * -5.95, .01, 10.7, 1.4, 2.2, .06, Color("#7a4a2c"), D.WOOD); d.box(p.m * -5.95, 1.45, 10.66, .62, .14, .02, Color("#e8e0cc")); d.turned(p.m * -5.42, 1.0, 10.63, [[.0, 0.0], [.04, .01], [.04, .07], [.0, .08]], Color("#c9a45a"), D.METAL, 10))
## 금고문: 두꺼운 원판, 손잡이 바퀴, 빗장
static func vault(p: Dictionary) -> Array:
	var r := HOLE + .1; var cy := r + .06; var u: float = p.m * VAULT.x; var v := VAULT.y - .2; var wheel := func(d: Deco) -> void:
		for q in 5: var a := TAU * q / 5; for e in 4: d.box(u + cos(a) * (.09 + e * .09), cy + sin(a) * (.09 + e * .09) - .02, v - .32, .05, .05, .05, Color("#d8dcde"), D.METAL)
		_ring(d, u, cy, v - .35, .34, .40, .06, Color("#d8dcde")); _disc(d, u, cy, v - .35, .1, .12, Color("#c9a45a"))
	var n := hinge(p, VAULT.x + r + .12, v, func(d: Deco):
		_disc(d, u, cy, v - .02, r + .06, .28, Color("#858e92")); _disc(d, u, cy, v - .22, r - .16, .12, Color("#a3abae")); _disc(d, u, cy, v + .1, r - .06, .2, Color("#6f777a")); _ring(d, u, cy, v - .34, r - .34, r - .26, .03, Color("#c9a45a"))
		for q in 12: var a := TAU * q / 12; d.turned(u + cos(a) * (r - .06), cy + sin(a) * (r - .06) - .03, v - .33, [[.04, 0.0], [.04, .06], [.0, .06]], Color("#e0e4e6"), D.METAL, 6)
		for s in [-1, 1]: d.box(u + p.m * (r + .08), cy + s * .55 - .14, v - .1, .26, .28, .2, Color("#6f777a"), D.METAL)
		d.box(u - .42, cy - .62, v - .33, .3, .22, .08, Color("#22272a")); d.glow(u - .42, cy - .5, v - .375, .2, .06, .01, Color(1.6, .3, .2)))
	var hub := Node3D.new(); var k := hinge(p, VAULT.x, v, wheel); var o: Vector3 = k.position; p.room.remove_child(k); hub.position = Vector3(o.x, Rooms.FLOOR + cy, o.z) - n.position; hub.rotation = Vector3.ZERO; k.position = Vector3(0, -Rooms.FLOOR - cy, 0); hub.add_child(k); n.add_child(hub); return [n, hub]
static func _disc(d: Deco, u: float, y: float, v: float, r: float, t: float, col: Color) -> void: # 벽을 보는 원판
	var n := 40; var c := d.w(u, v); var X := Vector3(d.side.x, 0, d.side.y); var Z := Vector3(d.axis.x, 0, d.axis.y); var o := Vector3(c.x, d.fl + y, c.y); var R := []; for e in [[r - .02, t / 2], [r, t / 2 - .02], [r, -t / 2 + .02], [r - .02, -t / 2]]: var q := []; for i in n: var a := TAU * i / n; q.append(o + (X * cos(a) + Vector3.UP * sin(a)) * e[0] + Z * e[1]); R.append(q)
	d.sf.m = D.METAL if r < .3 else D.PLAIN; d._loft(R, col)
static var _cash: ArrayMesh = null
static func money(p: Dictionary, i: int) -> Node3D:
	if _cash == null:
		var g := Geo.new(); for x in 3: for z in 2: for y in 3:
			var o := Vector3((x - 1) * .172, y * .047, (z - .5) * .085); var j := ((x * 7 + y * 3 + z * 5) % 5 - 2) * .003; g.box(o.x + j, o.y, o.z * 1.9, .164, .044, .15, Color("#7f9a78") if (x + y) % 2 else Color("#8aa583")); g.box(o.x + j, o.y - .0005, o.z * 1.9, .036, .046, .152, Color("#e4d9b8"))
		_cash = g.mesh(Geo.mat({roughness = .85}))
	var n := MeshInstance3D.new(); n.mesh = _cash; var s: Array = p.spots[i]; n.position = Vector3(s[0].x, Rooms.FLOOR + s[1], s[0].y); n.rotation.y = atan2(p.axis.x, p.axis.y) + (i % 3 - 1) * .08; p.room.add_child(n); return n
