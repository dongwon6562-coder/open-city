class_name Flats
## 보통 건물의 안: 아파트 복도(hall), 집(flat, house), 사무실(office). 방의 모양과 뒤질 곳, 숨을 곳, 사람이 있을 자리를 정한다.
## 방 좌표는 furnish.gd와 같다. 집은 좌우가 뒤집힌 것도 있다(S). 길은 nav의 점들을 이어 찾는다

const D = preload("res://scripts/deco.gd")
const KINDS := ["hall", "flat", "house", "office"]
const SIZE := {hall = [3.8, 17.0, 2.9], flat = [12.0, 11.0, 2.8], house = [12.0, 11.0, 2.9], office = [17.0, 15.0, 3.1]}
const OFFICE := ["GRANT & WELLS", "NORTHPIER MEDIA", "HOLLIS REALTY", "BLUEHAVEN INSURANCE", "KESTREL DESIGN", "MERIDIAN ACCOUNTING", "TALLOW & FINCH LAW", "ORCHARD DATA"]

static func look(k: String, r: int, rich: int, dark: bool, life := "plain") -> Dictionary:
	var o := {}
	match k:
		"hall": o = {w = [D.PLASTER, ["#b8ac90", "#9aa89a", "#b09a88", "#a4a8ac"][r % 4]], f = [[D.TILE, "#a8a294"], [D.TERRAZZO, "#9a948a"], [D.CARPET, "#6a3a34"]][r % 3 if rich else r % 2], c = [D.PLAIN, "#cfcabc"], low = [D.WOOD if rich else D.TILE, ["#5a3a26", "#6a7a70", "#7a4a3a", "#4a5a68"][r % 4], 1.15], light = "#ffe2b0", amb = .4 + .06 * rich}
		"office": o = {w = [D.PLAIN, ["#dcdcd6", "#c8d0d2", "#d8d0c2"][r % 3]], f = [[D.CARPET, "#4a5058"], [D.CARPET, "#5a564e"], [D.LAMINATE, "#a89478"]][r % 3], c = [D.PLAIN, "#dcdedc"], light = "#f2f5ff", amb = .56}
		_: o = {w = [D.PLASTER if rich == 0 else D.PLAIN, [["#c4baa4", "#b4b4a0", "#c0a898"], ["#d4ccba", "#a9bac0", "#ccb8a4"], ["#e0dcd0", "#a8b8b0", "#c8b8a4"]][rich][r / 4 % 3]], f = [[[D.PLANK, "#7a6248"], [D.LAMINATE, "#8a7458"]], [[D.LAMINATE, "#a8805a"], [D.PLANK, "#8a6a50"]], [[D.PARQUET, "#a07a50"], [D.PARQUET, "#6a4a30"]]][rich][r % 2], c = [D.PLAIN, "#e0dcd0"], light = "#ffdcb0", amb = .5}
	if k != "hall" and k != "office": Lives.look(o, life, r, rich)
	if dark: o.light = "#8aa4d8"; o.amb *= .55
	return o

## 창문: 바깥 밝기로 빛나는 유리, 틀, 커튼. deg 0은 앞벽, 90은 왼벽(+u를 봄), -90은 오른벽
static func window(d: Deco, u: float, v: float, w: float, deg: float, cur: Color, y := .95, h := 1.35) -> void:
	var a := absf(absf(deg) - 90) < 45; var n := Vector2(signf(deg), 0) if a else Vector2(0, 1 if absf(deg) < 45 else -1); var fr := Color("#e4e0d6")
	var bx := func(o: float, yy: float, along: float, hh: float, th: float, off: float, col: Color, m: int, to) -> void: d.box(u + n.x * off + (0.0 if a else o), yy, v + n.y * off + (o if a else 0.0), th if a else along, hh, along if a else th, col, m, false, to)
	bx.call(0.0, y, w, h, .01, .012, Color.WHITE, D.PLAIN, d.dr)
	for s in [-1, 1]: bx.call(s * w / 2, y - .04, .07, h + .08, .06, .03, fr, D.PLAIN, null)
	for q in [y - .06, y + h / 2 - .02, y + h]: bx.call(0.0, q, w + .07, .05, .06, .03, fr, D.PLAIN, null)
	bx.call(0.0, y + h + .16, w + .7, .025, .025, .10, Color("#4a4038"), D.METAL, null)
	for s in [-1, 1]:
		for q in 4: bx.call(s * (w / 2 + .12 - q * .085), .25 if h > 1.2 else y - .1, .075, y + h - .1 if h > 1.2 else h + .25, .04 + .035 * (q % 2), .10, cur.darkened(.08 * (q % 2)), D.CLOTH, null)
	var c := d.w(u + n.x * .9, v + n.y * .9); if d.lamps.size() < 14: d.lamps.append(Vector4(c.x, d.fl + y + h * .7, c.y, .34))

static func wall(d: Deco, u: float, v: float, wu: float, wv: float) -> void:
	d.box(u, 0, v, wu, d.H, wv, d.wallc, d.back_wall[0], true); d.box(u, 0, v, wu + .03, .1, wv + .03, Color("#d8d4c8"), D.PLAIN)
	if d.low: d.box(u, .1, v, wu + .02, d.low[2] - .1, wv + .05, Color(d.low[1]), d.low[0]); d.box(u, d.low[2], v, wu + .03, .05, wv + .08, Color(d.low[1]).darkened(.25), D.WOOD)
## 문틀. along이면 u를 따라 난 벽의 문
static func frame(d: Deco, u: float, v: float, w: float, along: bool) -> void:
	var c := Color("#d8d2c4"); for s in [-1, 1]: d.box(u + (s * w / 2 if along else 0.0), 0, v + (0.0 if along else s * w / 2), .08 if along else .2, 2.14, .2 if along else .08, c)
	d.box(u, 2.1, v, w if along else .2, .08, .2 if along else w, c); d.box(u, 2.18, v, w if along else .13, d.H - 2.18, .13 if along else w, d.wallc, d.back_wall[0])
static func entry(d: Deco, col: Color) -> void: ## 집 안쪽에서 본 나무 현관문
	d.box(0, 0, -.98, 1.0, 2.1, .05, col, D.WOOD); for s in [-1, 1]: d.box(s * .55, 0, -.96, .1, 2.2, .1, Color("#d8d2c4"))
	d.box(0, 2.1, -.96, 1.2, .1, .1, Color("#d8d2c4")); d.turned(.38, .98, -.93, [[.0, 0.0], [.035, .02], [.0, .06]], Color("#c9a24a"), D.METAL, 8)
	for q in 2: d.box(0, .25 + q * .95, -.945, .7, .75, .02, col.lightened(.08), D.WOOD)
	d.box(0, .003, -.3, 1.0, .01, .65, Color("#5a4a3a"), D.CLOTH); d.box(.38, 1.25, -.94, .03, .1, .03, Color("#c4c8ca"), D.METAL)

static func fill(p: Dictionary, d: Deco, r: int) -> void:
	p.seats = []; p.acts = {}; p.loot = []; p.hides = []; p.nav = []; p.spots = []; p.bed = []; p.aisle = d.w(0, 1.4); p.till = Vector2(1e6, 0); p.clerk = Vector2(1e6, 0)
	match p.k:
		"hall": _hall(p, d, r)
		"office": _office(p, d, r)
		_:
			if not p.has("life"): p.life = "plain"; p.open = false
			_home(p, d, r)

static func _nav(p: Dictionary, d: Deco, l: Array) -> void: for e in l: p.nav.append(d.w(e[0], e[1]))
## 숨을 곳: 설 자리, 이름, 바라볼 쪽
static func _hide(p: Dictionary, d: Deco, u: float, v: float, su: float, sv: float, n: String, tu: float, tv: float) -> void: var a := d.w(u, v); var b := d.w(tu, tv); p.hides.append({at = a, front = d.w(su, sv), n = n, yaw = atan2(b.x - a.x, b.y - a.y)})
static func _loot(p: Dictionary, d: Deco, u: float, v: float, n: String, k: float) -> void: p.loot.append({at = d.w(u, v), n = n, k = k})
## 사람이 머무는 자리 [자리, 보는 쪽, 앉은 높이]
static func _spot(p: Dictionary, d: Deco, u: float, v: float, tu: float, tv: float, h := 0.0) -> void: var a := d.w(u, v); var b := d.w(tu, tv); p.spots.append([a, atan2(b.x - a.x, b.y - a.y), h])

static func _hall(p: Dictionary, d: Deco, r: int) -> void:
	var X := d.W / 2; var dc := Color(["#5a2e22", "#2f4a3c", "#3a4a5e", "#6a5236"][r / 3 % 4]); d.door()
	for q in 4: d.tube(0, 1.0 + q * 3.6, .9, .62 if q != 2 or p.rich else .3)
	p.flats = []; var fl: int = 1 + r % 5
	for i in 4:
		var s := -1 if i % 2 == 0 else 1; var v := 4.2 + (i / 2) * 5.2; var u := s * (X - .02)
		d.box(u, 0, v, .06, 2.12, .98, dc, D.WOOD); for e in [-1, 1]: d.box(u, 0, v + e * .54, .1, 2.2, .1, dc.darkened(.35), D.WOOD)
		d.box(u, 2.12, v, .1, .1, 1.18, dc.darkened(.35), D.WOOD); d.turned(s * (X - .1), .98, v + s * .38, [[.0, 0.0], [.035, .02], [.0, .06]], Color("#c9a24a"), D.METAL, 8); d.box(s * (X - .06), 1.5, v, .02, .035, .035, Color("#c9a24a"), D.METAL)
		for q in 2: d.box(s * (X - .055), .25 + q * .95, v, .02, .75, .7, dc.lightened(.07), D.WOOD)
		d.box(s * (X - .42), .003, v, .5, .012, .85, Color(["#5a4a3a", "#3a4a3a", "#6a3a30", "#4a4a52"][(r + i) % 4]), D.CLOTH)
		p.flats.append({at = d.w(s * (X - .55), v), out = d.w(0, v), no = "%d%s" % [fl, "ABCD"[i]], u = s * (X - .09), v = v, s = s}); p.acts["flat%d" % i] = d.w(s * (X - .55), v); p.nav.append(d.w(0, v))
		if d.rng.randf() < .35: d.put("box", s * (X - .3), v + 1.05, 20)
	# 우편함
	d.box(-X + .09, .95, 1.2, .14, .82, 1.7, Color("#8a867a"), D.PLAIN)
	for a in 5: for b in 2: d.box(-X + .17, .99 + b * .4, .54 + a * .33, .012, .35, .29, Color("#9a9078"), D.GLOSS); d.box(-X + .18, 1.23 + b * .4, .54 + a * .33, .01, .02, .16, Color("#2a2a2a"))
	d.box(X - .13, .1, 1.2, .2, .62, 1.3, Color("#c8c2b0"), D.METAL, true); for q in 9: d.box(X - .25, .14, .66 + q * .135, .04, .54, .06, Color("#d4cebc"), D.METAL) # 라디에이터
	d.poster(r % 6, X - .03, 1.4, 2.7, .5, .65, -90); d.turned(X - .22, 0.05, 12.0, [[.08, 0.0], [.085, .02], [.085, .42], [.04, .48], [.03, .54], [.0, .54]], Color("#b8241c"), D.GLOSS, 12); d.put("plant1" if p.rich else "bin", X - .4 if p.rich else X - .35, 14.7 if p.rich else 6.8, 0 if p.rich else 90, 0, Color.WHITE, 1.0 if p.rich else .55)
	# 계단: 왼쪽 절반이 안쪽으로 올라간다. 오른쪽 안은 막다른 그늘
	for q in 9: d.box(-X + .85, 0, 12.0 + q * .3, 1.7, .18 * (q + 1), .3, Color("#8a8478") if not p.rich else Color("#6a4630"), D.TERRAZZO if not p.rich else D.WOOD, false); d.box(-X + .85, .18 * (q + 1), 11.87 + q * .3, 1.7, .02, .05, Color("#3a3a3a"))
	d.block(-X + .85, 14.0, 1.7, 4.3, 2.9); for q in 6: d.box(-X + 1.74, .18 + q * .36, 12.1 + q * .5, .04, .95, .04, Color("#2a2c30"), D.METAL)
	var ring := func(y: float, v: float) -> Array:
		var o := []; for e in [[-.03, 0.0], [.03, 0.0], [.03, .06], [-.03, .06]]: var c := d.w(-X + 1.74 + e[0], v); o.append(Vector3(c.x, d.fl + y + e[1], c.y))
		return o
	d.sf.m = D.WOOD; d._loft([ring.call(1.02, 11.85), ring.call(2.64, 14.55)], Color("#5a3a26"))
	window(d, X - .8, 15.98, .7, 180, Color("#c8c0ac"), 1.3, .9); _hide(p, d, 1.05, 14.9, 1.0, 13.4, "계단 뒤", 1.0, 8.0); _nav(p, d, [[0, .3], [0, 1.6], [0, 6.8], [.7, 11.4], [1.0, 13.4]]); p.acts.hide0 = p.hides[0].front

static func _home(p: Dictionary, d: Deco, r: int) -> void:
	var S := -1.0 if r % 2 else 1.0; var R: int = p.rich; var X := d.W / 2; var rg := d.rng; var dark: bool = p.dark; var L: String = p.life; var B2: bool = p.open; var Q := Lives.Hand.new(d, S); var wood := Color([["#6a5038", "#7a6248"], ["#7a5436", "#5a3a26"], ["#4a2f1e", "#8a6a48"]][R][r / 2 % 2]); var cur := Color(["#8a3a30", "#3a5a6a", "#7a8a5a", "#c8b890", "#5a4a6a"][r / 5 % 5])
	var B := func(u: float, y: float, v: float, wu: float, h: float, wv: float, c: Color, m := D.PLAIN, solid := false) -> void: d.box(u * S, y, v, wu, h, wv, c, m, solid)
	var P := func(k: String, u: float, v: float, deg := 0.0, y := 0.0, s := 1.0, solid := false, c := Color.WHITE) -> void: d.put(k, u * S, v, deg * S, y, c, s, solid)
	entry(d, wood)
	# 벽: 앞은 거실과 부엌, 뒤는 침실(왼쪽)과 욕실(오른쪽)
	d.wallc = Color(d.wallc); wall(d, 4.7 * S, 6.0, 2.6, .13)
	if B2: wall(d, 1.85 * S, 6.0, 1.1, .13)
	else: wall(d, -4.05 * S, 6.0, 3.9, .13); wall(d, .7 * S, 6.0, 3.4, .13); frame(d, -1.55 * S, 6.0, 1.1, true)
	frame(d, 2.9 * S, 6.0, 1.0, true); wall(d, 1.3 * S, 8.0, .13, 4.0)
	var hang := func(u: float, v: float, s: float) -> void:
		if dark: d.put("hang2", u * S, v, 0, d.H - .2)
		else: d.hang("hang2", u * S, v, s, .2, .9)
	hang.call(2.7, 1.9, .95); hang.call(4.4, 4.3, .7); hang.call(-2.6, 8.0, .8); hang.call(3.7, 8.2, .8)
	if L == "posh" and not dark: d.hang("chand", -3.4 * S, 2.4, 1.1, .1, 1.2)
	elif L == "posh": d.put("chand", -3.4 * S, 2.4, 0, d.H - 1.0, Color.WHITE, 1.2)
	else: hang.call(-3.4, 2.2, 1.05)
	window(d, -X * S, 4.9 if B2 else 2.2, 1.3 if B2 else 1.7, 90 * S, cur); window(d, -3.4 * S, -1.0, 1.5, 0, cur); window(d, -X * S, 8.0, 1.3, 90 * S, cur.lightened(.15)); window(d, X * S, 8.6, .8, -90 * S, Color("#e4e4e0"), 1.35, .7)
	var so: String = "sofa3" if L == "posh" else "sofa1" if L in ["old", "messy"] else ["sofa1", "sofa2", "sofa3"][clampi(R + r / 3 % 2, 0, 2)]; var lo: String = ["low1", "low3", "low2"][r / 11 % 3]; var rug := Color(["#7a3a30", "#3a4a5a", "#8a7a5a", "#5a6a5a"][r / 7 % 4]); var sc := .9 if so == "sofa3" else 1.05; var tb := Vector2(-3.1, 2.6) if B2 else Vector2(-3.5, 1.75)
	if B2: # 트인 집: 소파가 방 가운데에서 왼벽을 본다. 침대는 책장 뒤
		B.call(-3.3, .004, 2.6, 2.6, .01, 3.0, rug, D.CARPET); P.call(so, -1.9, 2.6, -90, 0, sc, true); P.call(lo, tb.x, tb.y, 90, 0, .85, true)
		P.call("cab1", -5.72, 2.6, 90, 0, .85, true); if R == 0: P.call("tv", -5.7, 2.6, 90, .46, 1.05)
		else: B.call(-5.78, .56, 2.6, .05, .78, 1.45, Color("#0d0e10"), D.GLOSS); B.call(-5.7, .46, 2.6, .16, .1, .4, Color("#1a1b1e"), D.METAL)
		if not dark: d.glow((-5.752 if R else -5.43) * S, .62, 2.6, .006, .66 if R else .3, 1.36 if R else .36, Color(.10, .15, .21))
		for q in 2: P.call("shelf1" if R else "rack1", -5.2 + q * 1.5, 6.1, 180 * q, 0, .95, true)
		P.call("arm1", -4.3, 4.6, 20, 0, .9, true); P.call("plant1", -.2, 9.4, 0, 0, 1.0); P.call("pic2" if R else "pic1", 1.22, 7.0, -90, 1.4, .8)
	else: # 거실: 소파는 앞벽 창 아래, 텔레비전은 가운데 벽
		B.call(-3.5, .004, 2.3, 3.0, .01, 2.5, rug, D.CARPET); P.call(so, -3.5, .1, 180, 0, sc, true); P.call(lo, tb.x, tb.y, 0, 0, .85, true)
		P.call("cab1", -3.5, 5.62, 0, 0, .95, true); if R == 0: P.call("tv", -3.5, 5.62, 0, .52, 1.05)
		else: B.call(-3.5, .62, 5.7, 1.35 + .25 * R, .78 + .12 * R, .05, Color("#0d0e10"), D.GLOSS); B.call(-3.5, .52, 5.66, .4, .1, .16, Color("#1a1b1e"), D.METAL)
		if not dark: d.glow(-3.5 * S, .68, 5.668 if R else 5.36, 1.27 + .25 * R if R else .36, .66 + .12 * R if R else .3, .006, Color(.10, .15, .21))
		P.call("arm1" if L in ["old", "messy"] or R == 0 else "arm3", -5.1, 3.6, 60, 0, .9, true)
		if L == "old": P.call("clock", -.55, 5.72, 0, 0, .9, true)
		elif L != "messy" and R: d.books(-.55 * S, 5.76, 0, .7, 1.9, 5, wood)
		else: P.call("box", -.5, 5.65, 15)
		if L != "messy": P.call("plant1", -5.4, 5.35, 0, 0, 1.0)
		if L not in ["kids", "hunter", "old"]: P.call("pic1", .75, 5.92, 0, 1.35, .8)
		if L != "hunter": P.call("pic2" if R else "clock", -5.98 if R else 1.2, 4.6 if R else 5.72, 90 if R else 0, 1.3 if R else 0, .75 if R else .85)
	if L != "messy": P.call("note", tb.x + .2, tb.y - .05, 30, .47); P.call("books1", tb.x - .25, tb.y, 10, .47, .8)
	# 부엌: 오른벽
	var kc := Color([["#c8bea8", "#7a8a7a"], ["#d8d2c4", "#5a6a60"], ["#e4e2dc", "#2f3a44"]][R][r / 3 % 2]); var top := Color(["#9a8a70", "#8a8680", "#2a2c30"][R]); d.box(5.62 * S, 0, .9, .64, .88, 2.6, kc, D.CABINET if r % 3 == 0 else D.PLAIN, true); d.box(5.6 * S, .88, .9, .7, .04, 2.66, top, D.MARBLE if R else D.LAMINATE)
	for q in 4: B.call(5.29, .1, -.08 + q * .65, .02, .74, .6, kc.lightened(.06)); B.call(5.27, .72, -.08 + q * .65, .02, .02, .2, Color("#c4c8ca"), D.METAL)
	for q in 3: B.call(5.8, 1.55, .05 + q * .85, .36, .72, .82, kc.darkened(.03), D.CABINET if r % 3 == 0 else D.PLAIN)
	P.call("stove", 5.6, 2.55, -90, 0, 1.05, true); d.box(5.6 * S, 0, 3.5, .7, 1.85, .78, Color(["#d8d4c4", "#d8dcdc", "#5a5e62"][R]), D.GLOSS, true); B.call(5.24, .7, 3.5, .02, .015, .76, Color("#6a6c6e")); B.call(5.22, .85, 3.2, .03, .7, .03, Color("#b4b8ba"), D.METAL)
	P.call("micro", 5.66, .1, -90, .92); P.call("kettle", 5.55, 2.6, -40, .92, .75); P.call("banana", 5.5, 1.5, 0, .92); B.call(5.55, .925, .85, .42, .012, .55, Color("#b4b8ba"), D.METAL); d.turned(5.8 * S, .92, .85, [[.02, 0.0], [.018, .28], [.0, .3]], Color("#d8dcde"), D.METAL, 8)
	for q in 3: d.good(rg.randi() % 40, 5.75 * S, .92, 1.75 + q * .13, .1, .22, .08, -90 * S)
	B.call(4.4, .003, 1.6, 1.0, .01, 1.9, Color("#8a8a84"), D.CLOTH); d.dine(p, "table2" if r % 3 else "round2", "chair3" if r % 3 else "chair2", 2.7 * S, 1.9, 2, .78); p.seats = []; P.call("vase", 2.7, 1.9, 0, .8, .6); P.call("bin", 5.55, 4.6, -90, 0, .5)
	# 침실
	var bd := Vector2(-4.2, 8.85); P.call("bed2", bd.x, bd.y, 0, 0, 1.06); d.block(bd.x * S, bd.y, 1.5, 2.05, .62); d.soft(bd.x * S, .52, 8.45, 1.5, .1, 1.35, .05, cur.lightened(.2)); B.call(-4.2, .004, 7.4, 2.4, .01, 1.5, Color("#8a7a6a"), D.CARPET)
	for s in [-1, 1]: P.call("night", bd.x + s * 1.12, 9.62, 0, 0, .85, true)
	d.turned((bd.x + 1.12) * S, .6, 9.62, [[.07, 0.0], [.08, .02], [.02, .06], [.02, .24]], Color("#c9a24a"), D.METAL, 10); d.turned((bd.x + 1.12) * S, .8, 9.62, [[.16, 0.0], [.1, .2], [.09, .2]], Color("#e8d8b0"), D.CLOTH, 12)
	if not dark: d.glow((bd.x + 1.12) * S, .84, 9.62, .1, .1, .1, Color(2.4, 1.7, .9)); d.lamp((bd.x + 1.12) * S, 1.25, 9.3, .4)
	d.box(.92 * S, 0, 8.7, .62, 2.25, 2.3, wood, D.WOOD, true); for q in 4: B.call(.6, .08, 7.85 + q * .57, .03, 2.1, .54, wood.lightened(.1), D.WOOD); B.call(.57, 1.0, 7.85 + q * .57 + (.2 if q % 2 == 0 else -.2), .03, .18, .02, Color("#c9a24a"), D.METAL)
	var dr := Vector3(-1.5, 9.7, -1) if B2 else Vector3(-2.75, 6.32, 1); d.box(dr.x * S, 0, dr.y, 1.0, .86, .46, wood, D.WOOD, true); for q in 3: B.call(dr.x, .1 + q * .25, dr.y + dr.z * .24, .92, .22, .02, wood.lightened(.1), D.WOOD); B.call(dr.x, .2 + q * .25, dr.y + dr.z * .26, .3, .02, .02, Color("#c9a24a"), D.METAL)
	P.call("mirror", dr.x, 9.96 if B2 else 6.08, 0 if B2 else 180, .95, .75); P.call("plant3", dr.x - .3, dr.y, 0, .86); P.call("pic1", -4.2, 9.96, 0, 1.75, .85)
	# 욕실
	d.box(3.7 * S, .005, 8.0, 4.7, .01, 3.9, Color("#c8d0ce") if r % 2 else Color("#3a4448"), D.TILE); for e in [[3.7, 9.96, 4.7, .03], [5.97, 8.0, .03, 3.9], [1.39, 8.0, .03, 3.9]]: B.call(e[0], .02, e[1], e[2], 1.5, e[3], Color("#dce4e2"), D.TILE)
	var W := Color("#f0f0ec"); d.box(2.5 * S, 0, 9.55, 1.9, .55, .78, W, D.GLOSS, true); B.call(2.5, .5, 9.55, 1.66, .06, .56, Color("#a8b0b0")); for q in 11: B.call(1.6 + q * .115, .3, 9.12 + .03 * (q % 2), .11, 1.75, .02, Color(["#8fb0b8", "#d8d0c0", "#c89a8a"][r % 3]).darkened(.07 * (q % 2)), D.CLOTH)
	B.call(2.5, 2.05, 9.12, 2.1, .025, .025, Color("#c4c8ca"), D.METAL); B.call(5.6, .35, 9.75, .44, .42, .2, W, D.GLOSS); d.turned(5.6 * S, 0, 9.4, [[.13, 0.0], [.12, .1], [.13, .2], [.21, .38], [.22, .42], [.2, .44], [.0, .44]], W, D.GLOSS, 14); d.block(5.6 * S, 9.5, .45, .7, .8)
	d.box(5.68 * S, 0, 7.2, .5, .8, 1.0, Color("#8a9a98") if R else W, D.PLAIN, true); B.call(5.66, .8, 7.2, .56, .06, 1.06, W, D.MARBLE); P.call("mirror", 5.94, 7.2, -90, 1.1, .8); B.call(3.0, .012, 8.6, 1.1, .015, .6, Color("#7a9a9a"), D.CLOTH)
	# 할 일과 길
	_loot(p, d, (-4.75 if B2 else -3.5) * S, 2.6 if B2 else 4.95, "텔레비전 서랍", .8); _loot(p, d, 4.85 * S, .5, "부엌 서랍", .5); _loot(p, d, dr.x * S, dr.y + dr.z * .78, "서랍장", 1.2); _loot(p, d, (bd.x + 1.12) * S, 8.95, "침대 옆 탁자", 1.4)
	p.acts.fridge = d.w(4.8 * S, 3.5); _hide(p, d, .75 * S, 8.4, .1 * S, 8.4, "옷장", -4.0 * S, 8.0); _hide(p, d, 2.4 * S, 9.55, 2.6 * S, 8.65, "욕조 커튼 뒤", 3.0 * S, 6.0)
	if B2:
		_nav(p, d, [[0, .2], [0, 1.6], [-.6 * S, 4.4], [1.0 * S, 4.4], [-1.55 * S, 5.6], [-1.55 * S, 7.0], [-1.4 * S, 8.4], [2.9 * S, 5.2], [2.9 * S, 6.9], [3.4 * S, 8.3], [4.5 * S, 1.6], [4.2 * S, 3.6], [-2.0 * S, .8], [-4.5 * S, .9], [-4.4 * S, 3.7], [-2.9 * S, 4.6], [-2.9 * S, 7.4]])
		_spot(p, d, -2.05 * S, 2.35, -5.0 * S, 2.5, .47); _spot(p, d, 4.75 * S, 1.3, 6.0 * S, 1.3); _spot(p, d, 4.7 * S, 7.2, 6.0 * S, 7.2); _spot(p, d, -2.9 * S, 4.6, -5.0 * S, 4.9); _spot(p, d, .05 * S, 8.4, 1.0 * S, 8.4)
	else:
		_nav(p, d, [[0, .2], [0, 1.6], [-1.6 * S, 3.4], [1.0 * S, 4.4], [-1.55 * S, 5.3], [-1.55 * S, 6.8], [-1.4 * S, 8.4], [2.9 * S, 5.2], [2.9 * S, 6.9], [3.4 * S, 8.3], [4.5 * S, 1.6], [4.2 * S, 3.6], [-3.5 * S, 3.7], [-2.9 * S, 7.4]])
		_spot(p, d, -3.2 * S, .2, -3.4 * S, 5.0, .47); _spot(p, d, 4.75 * S, 1.3, 6.0 * S, 1.3); _spot(p, d, 4.7 * S, 7.2, 6.0 * S, 7.2); _spot(p, d, -3.5 * S, 3.7, -3.5 * S, 6.0); _spot(p, d, .05 * S, 8.4, 1.0 * S, 8.4)
	p.bed = [[d.w((bd.x - .34) * S, 8.05), d.w((bd.x + 1.1) * S, 7.4)], [d.w((bd.x + .36) * S, 8.05), d.w((bd.x + 1.1) * S, 7.4)]]
	Lives.fill(p, d, r, S, L, Q, tb, bd, cur)
	for i in p.loot.size(): p.acts["loot%d" % i] = p.loot[i].at
	for i in p.hides.size(): p.acts["hide%d" % i] = p.hides[i].front

static func _office(p: Dictionary, d: Deco, r: int) -> void:
	var X := d.W / 2; var dark: bool = p.dark; var acc := Color(["#1f5a7a", "#a8482a", "#2f6a4a", "#5a3a7a", "#b8862a"][r / 3 % 5]); var wood := Color(["#8a6a48", "#5a4030", "#b89a70"][r % 3]); d.door()
	var tube := func(u: float, v: float, along := true) -> void:
		if dark: d.box(u, d.H - .07, v, .28 if along else 1.4, .07, 1.4 if along else .28, Color("#c8c8c4"))
		else: d.tube(u, v, 1.4, .8, along)
	for q in 3: for e in 3: tube.call(-5.6 + q * 4.6, 1.6 + e * 4.4)
	tube.call(6.4, 2.0); tube.call(6.4, 11.0); window(d, -X, 3.0, 2.6, 90, Color("#c8ccd0"), .8, 1.6); window(d, -X, 8.0, 2.6, 90, Color("#c8ccd0"), .8, 1.6); window(d, X, 11.2, 2.2, -90, Color("#c8ccd0"), .8, 1.6)
	# 접수대와 이름 벽
	d.counter(-1.2, 2.7, 3.0, .7, 1.05, wood, D.WOOD, Color("#e4e2dc"), D.MARBLE); d.put("laptop", -.7, 2.85, 180, 1.1); d.put("plant3", -2.4, 2.7, 0, 1.1); wall(d, -1.2, 4.4, 4.2, .14); d.box(-1.2, 0, 4.32, 4.2, d.H, .02, acc, D.PLAIN)
	d.put("sofa2", -6.4, -.3, 180, 0, Color.WHITE, 1.0, true); d.put("low3", -6.4, 1.1, 0, 0, Color.WHITE, 1.0, true); d.put("plant1", -8.0, -.4, 0, 0, Color.WHITE, 1.1, true); d.put("pic1", -4.3, -.98, 180, 1.4); d.put("plant2", 2.6, -.4, 0, 0, Color.WHITE, 1.2, true)
	# 책상들
	for q in 6:
		var u := -6.9 + (q % 3) * 3.1; var v := 6.9 + (q / 3) * 3.0; d.box(u, .7, v, 1.6, .04, .8, Color("#dcd8cc") if r % 2 else wood, D.LAMINATE); for s in [-1, 1]: d.box(u + s * .74, 0, v, .05, .7, .74, Color("#3a3c40"), D.METAL)
		d.block(u, v, 1.6, .8, .75); d.shade(u, v, 1.6, .8, .6); d.box(u, .74, v - .42, 1.6, .42, .03, acc.lerp(Color("#a8a8a4"), .6), D.CLOTH); d.put("chair4", u, v + .78, 0, 0, Color(.16, .17, .19, .1), .95); d.box(u + .2, .74, v - .24, .62, .03, .2, Color("#1a1b1e")); d.box(u + .2, .8, v - .2, .66, .4, .03, Color("#141518"), D.GLOSS)
		if not dark: d.glow(u + .2, .83, v - .18, .6, .34, .006, Color(.55, .68, .8) if q % 2 else Color(.72, .72, .62))
		d.put("note", u - .45, v + .1, 15 - q * 9, .74); if q % 3 == 1: d.put("dlamp", u - .6, v - .15, 30, .74, Color.WHITE, .6)
		if q % 2: d.box(u + .55, .1, v + .1, .4, .5, .5, Color("#8a8c90"), D.METAL)
		_spot(p, d, u, v + .72, u, v - 1.0, .48)
		if q in [0, 2, 4]: _loot(p, d, u + (.0 if q != 4 else 0.0), v + 1.35, "책상", .9)
	# 회의실: 유리벽
	for e in [[4.0, .35, .06, 2.7], [4.0, 4.05, .06, 1.9]]: d.glass(e[0], .1, e[1], .03, 2.5, e[3], Color(.7, .85, .9, .16)); d.block(e[0], e[1], .1, e[3], 2.7); d.box(e[0], 0, e[1], .07, .1, e[3], Color("#2c3035"), D.METAL); d.box(e[0], 2.6, e[1], .07, .06, e[3], Color("#2c3035"), D.METAL)
	d.box(4.0, 2.66, 2.0, .08, d.H - 2.66, 6.0, d.wallc, d.back_wall[0]); wall(d, 6.25, 5.0, 4.5, .14); for v in [-1.0, 1.72, 3.08]: d.box(4.0, 0, v, .08, 2.64, .06, Color("#2c3035"), D.METAL)
	d.put("table1", 6.3, 1.9, 90, 0, Color.WHITE, 1.1, true); for q in 4: var s := -1 if q % 2 else 1; d.put("chair4", 6.3 + s * 1.15, 1.2 + (q / 2) * 1.4, -90 * s, 0, Color(.16, .17, .19, .1))
	d.box(6.3, 1.1, 4.9, 1.7, 1.0, .05, Color("#0d0e10"), D.GLOSS); if not dark: d.label(D.ART_L, 12, 4, 6.3, 1.14, 4.86, 1.62, .92, .012, true, Vector2.ONE, 0)
	# 사장 방
	wall(d, 4.0, 12.2, .14, 3.7); wall(d, 4.0, 7.6, .14, 2.8); frame(d, 4.0, 9.68, 1.3, false); wall(d, 6.25, 6.2, 4.5, .14); d.box(5.3, .004, 10.4, 2.4, .01, 3.4, Color("#5a2a2a") if r % 2 else Color("#2f3a4a"), D.CARPET)
	d.box(6.6, .72, 11.4, .9, .05, 1.9, wood.darkened(.2), D.WOOD); d.box(6.6, 0, 11.4, .8, .72, 1.8, wood.darkened(.3), D.WOOD, true); d.put("chair4", 7.45, 11.4, -90, 0, Color(.2, .11, .07, .1), 1.05); d.put("laptop", 6.7, 11.2, -90, .77); d.put("dlamp", 6.5, 12.1, 0, .77, Color.WHITE, .7); d.put("arm2", 4.72, 12.1, 90, 0, Color.WHITE, .9, true); d.books(6.4, 6.5, 180, 2.2, 2.2, 6, wood.darkened(.2)); d.put("pic2", 5.2, 13.94, 0, 1.3); d.put("plant1", 8.0, 7.0, 0, 0, Color.WHITE, 1.1)
	d.box(7.9, 0, 13.4, .8, 1.05, .8, Color("#3a3f46"), D.METAL, true); d.box(7.48, .1, 13.4, .03, .85, .66, Color("#4a5058"), D.METAL); d.turned(7.44, .5, 13.4, [[.07, 0.0], [.07, .02], [.02, .05], [.0, .05]], Color("#c4c8ca"), D.METAL, 10)
	# 창고 방과 커피
	wall(d, -5.0, 12.9, .14, 2.2); wall(d, -7.5, 11.8, 2.0, .14); frame(d, -5.8, 11.8, 1.2, true); for q in 2: d.put("rack3", -7.9 + q * 1.05, 13.6, 0, 0, Color.WHITE, 1.0, true)
	for q in 3: d.put("box", -8.0, 12.3 + q * .3, 90, .34 * (q % 2)); 
	d.counter(-1.6, 13.55, 3.4, .6, .92, Color("#d8d8d2"), D.PLAIN, Color("#5a5e62"), D.MARBLE); d.put("kettle", -2.2, 13.55, 0, .97); d.put("micro", -.6, 13.6, 0, .97); for q in 4: d.turned(-1.6 + q * .11, .97, 13.5, [[.035, 0.0], [.04, .09], [.035, .09], [.0, .02]], Color(["#e8e4d8", "#b8322c", "#2f5a7a", "#e8e4d8"][q]), D.GLOSS, 10)
	d.box(1.5, 0, 13.5, .7, 1.0, .7, Color("#c8c8c4"), D.PLAIN, true); d.box(1.5, 1.0, 13.5, .74, .16, .74, Color("#3a3c40")); d.poster(6, -1.0, 1.5, 13.97, .7, .95, 0); d.turned(2.6, 0, 13.6, [[.16, 0.0], [.16, .9], [.12, .94], [.14, 1.0], [.14, 1.3], [.06, 1.36], [.0, 1.36]], Color("#b8d0d8"), D.GLOSS, 14)
	p.clerk = d.w(-1.2, 3.5); _loot(p, d, 6.6, 9.95, "사장 책상", 1.6); p.acts.vault = d.w(6.95, 13.3); p.acts.coffee = d.w(-1.6, 12.8)
	_hide(p, d, -5.8, 13.4, -5.8, 12.5, "비품 창고", -5.8, 8.0); _hide(p, d, 7.45, 12.2, 7.3, 12.75, "책상 밑", 5.0, 11.0)
	_nav(p, d, [[0, .3], [1.4, 1.6], [1.6, 3.2], [1.8, 5.2], [2.3, 8.2], [2.6, 9.7], [4.9, 9.7], [5.75, 9.0], [5.75, 12.9], [6.9, 13.1], [1.8, 11.7], [-1.6, 12.6], [-4.2, 11.6], [-5.8, 11.2], [-5.8, 12.5], [-3.7, 5.4], [-8.0, 5.3], [-5.3, 8.6], [-2.2, 8.6], [-5.3, 5.4], [-3.4, 1.4], [3.1, 2.4], [4.8, 2.4]])
	for i in p.loot.size(): p.acts["loot%d" % i] = p.loot[i].at
	for i in p.hides.size(): p.acts["hide%d" % i] = p.hides[i].front
