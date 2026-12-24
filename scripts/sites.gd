class_name Sites
extends RefCounted
## 새 땅의 동네들: 교외 주택가, 공장, 대학, 경기장, 공항, 놀이공원, 전광판 광장, 바닷가.
## 큰 덩어리를 먼저 정하고 lite면 거기서 멈춘다. 그래서 멀리서 본 모습과 가까이서 본 모습이 같다.

const KINDS := ["sub", "yard", "plaza", "fact", "civic", "stad", "green", "air", "fun"]
const HR := 8.0; const P := 84.0
var b: Builder; var bx := 0; var bz := 0; var x := 0.0; var z := 0.0
func _init(o: Builder) -> void: b = o

func build(D: String, i: int, j: int, cx: float, cz: float) -> void:
	bx = i; bz = j; x = cx; z = cz; call("_" + D)

# ---------- 도구 ----------
func own(px: float, pz: float) -> bool: return World.idx(px) == bx and World.idx(pz) == bz
func big(px: float, pz: float) -> Geo: return b._b("far" if b.lite else "plain", px, pz)
func bigbox(px: float, y: float, pz: float, w: float, h: float, d: float, c: Color) -> void: big(px, pz).box(px, y, pz, w, h, d, c)
## 벽에 창이 있는 건물 몸통. 멀리서는 창을 셰이더가 그린다
func hall(px: float, pz: float, w: float, d: float, h: float, style: String, tint: String) -> void:
	b._bld(px, pz, w, d, h, style, tint)

func room(px: float, pz: float, r: float) -> bool:
	for v in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
		if not World.on_way(px + v.x, pz + v.y, 90.0).is_empty(): return false
	return true

## 이 블록의 바닥. 합친 블록이면 이웃과 이어 붙인다. 돌려주는 값: 안쪽 네모 (가장자리 5m를 뺀 것)
func pad(m := "", c := Color.WHITE, edge := 5.0) -> Rect2:
	var k := World.merged(bx, bz); var e: Array[float] = [HR, HR, HR, HR]
	if k >= 0:
		var g: Array = World.MERGE[k]
		if bx > g[0]: e[0] = 0.0
		if bz > g[1]: e[1] = 0.0
		if bx < g[2] - 1: e[2] = 0.0
		if bz < g[3] - 1: e[3] = 0.0
	var x0 := x - P / 2 + e[0]; var x1 := x + P / 2 - e[2]; var z0 := z - P / 2 + e[1]; var z1 := z + P / 2 - e[3]
	if b.lite: b._b("far", x, z).flat((x0 + x1) / 2, .15, (z0 + z1) / 2, x1 - x0, z1 - z0, c if m else Color("#8d8b85"))
	else: b._b("pave", x, z).box((x0 + x1) / 2, 0, (z0 + z1) / 2, x1 - x0, .15, z1 - z0, Color.WHITE, 4, 4)
	for q in 4: if e[q] > 0: e[q] = edge
	x0 += e[0] if e[0] else 0.0; z0 += e[1] if e[1] else 0.0; x1 -= e[2] if e[2] else 0.0; z1 -= e[3] if e[3] else 0.0
	if m and not b.lite: b._b(m, x, z).flat((x0 + x1) / 2, .17, (z0 + z1) / 2, x1 - x0, z1 - z0, c, 7)
	return Rect2(x0, z0, x1 - x0, z1 - z0)

func clip(m: String, r: Rect2, y: float, c: Color, tw: float) -> void:
	var q := r.intersection(b.bounds)
	if q.size.x <= .01 or q.size.y <= .01: return
	var v := q.get_center(); b._b("far" if b.lite else m, v.x, v.y).flat(v.x, y, v.y, q.size.x, q.size.y, Color(c.r, c.g, c.b, 1) if not b.lite or m != "deck" else Color("#5b5d5f"), 0.0 if b.lite else tw)

func grect(k: int, m: float) -> Rect2:
	var r: Array = World.REGIONS[k].r; var a := Vector2(World.road(r[0]) - m, World.road(r[1]) - m); return Rect2(a, Vector2(World.road(r[2]) + m, World.road(r[3]) + m) - a)

## 아스팔트와 바닷가
const SHORE := [["", ""], ["grass", "#73904f"], ["plain", "#8c8a82"], ["grass", "#7d9656"], ["sand", "#d9c294"]]
func ground() -> void:
	for k in range(1, World.REGIONS.size()):
		var c: float = World.REGIONS[k].c + 6; var G := grect(k, HR); var O := grect(k, c)
		if not O.intersects(b.bounds): continue
		clip("deck", G, 0, Color.WHITE, 8)
		var sm: String = SHORE[k][0]; var sc := Color(SHORE[k][1]); var parts := [Rect2(O.position, Vector2(O.size.x, c - HR)), Rect2(O.position.x, G.end.y, O.size.x, c - HR), Rect2(O.position.x, G.position.y, c - HR, G.size.y), Rect2(G.end.x, G.position.y, c - HR, G.size.y)]
		for r: Rect2 in parts: clip(sm, r, .13, sc, 7)
		var W := G.grow(6)
		for r in [Rect2(W.position, Vector2(W.size.x, 6)), Rect2(W.position.x, G.end.y, W.size.x, 6), Rect2(W.position.x, G.position.y, 6, G.size.y), Rect2(G.end.x, G.position.y, 6, G.size.y)]: clip("pave", r, .16, Color.WHITE if not b.lite else Color("#a5a39b"), 4)
		# 물가의 돌벽
		var g := b._b("far" if b.lite else "plain", 0, 0); var st := Color("#8b867b")
		for e in [[O.position, Vector2(O.end.x, O.position.y), Vector3.FORWARD], [Vector2(O.position.x, O.end.y), O.end, Vector3.BACK], [O.position, Vector2(O.position.x, O.end.y), Vector3.LEFT], [Vector2(O.end.x, O.position.y), O.end, Vector3.RIGHT]]:
			var a: Vector2 = e[0].clamp(b.bounds.position, b.bounds.end); var d: Vector2 = e[1].clamp(b.bounds.position, b.bounds.end); var n: Vector3 = e[2]
			if a.distance_to(d) < .1 or absf((e[0] - a).dot(Vector2(n.x, n.z))) > .1: continue
			var m := (a + d) / 2; var h := (d - a) / 2; var hv := Vector3(h.x, 0, h.y); if Vector3.UP.cross(n).dot(hv) < 0: hv = -hv
			g.quad(Vector3(m.x, -.55, m.y), hv, Vector3(0, .7, 0), n, st)
			if not b.lite and sm != "sand":
				var L := h.length() * 2
				for q in int(L / 3.2):
					var v := a.lerp(d, (q + b._dr.randf()) / (L / 3.2)); var s := .5 + b._dr.randf() * .8; b._b("plain", v.x, v.y).ball(Vector3(v.x + n.x * s * .6, -.3, v.y + n.z * s * .6), Vector3(s, s * .7, s), Color("#7d7a72").darkened(b._dr.randf() * .25), 5)
		if b.lite: continue
		# 바닷가 나무, 벤치, 가로등
		for r: Rect2 in parts:
			var q := r.grow(-9).intersection(b.bounds)
			if q.size.x < 2 or q.size.y < 2: continue
			for _i in int(q.get_area() / (190.0 if sm == "grass" else 900.0)): b._trees.append([q.position.x + b._dr.randf() * q.size.x, q.position.y + b._dr.randf() * q.size.y, 0 if b._dr.randf() < .4 else 1])
			if sm == "grass": b.tufts.append([q, int(q.get_area() / 60), func(_a: float, _b2: float) -> bool: return true])
			if sm == "sand":
				for _i in int(q.get_area() / 420): parasol(q.position.x + b._dr.randf() * q.size.x, q.position.y + b._dr.randf() * q.size.y)
			if k == 2: for _i in int(q.get_area() / 700): b._crate(q.position.x + b._dr.randf() * q.size.x, q.position.y + b._dr.randf() * q.size.y, .14, b._dr.randf() < .5)
		var prom := G.grow(3.0)
		for e in 40:
			for v: Vector2 in [Vector2(prom.position.x + 20 + e * 42, prom.position.y), Vector2(prom.position.x + 20 + e * 42, prom.end.y), Vector2(prom.position.x, prom.position.y + 20 + e * 42), Vector2(prom.end.x, prom.position.y + 20 + e * 42)]:
				if v.x > prom.end.x + .1 or v.y > prom.end.y + .1 or not b.bounds.has_point(v): continue
				var o := Vector2(0, signf(v.y - prom.get_center().y)) if absf(v.y - prom.position.y) < .1 or absf(v.y - prom.end.y) < .1 else Vector2(signf(v.x - prom.get_center().x), 0)
				bench(v.x + o.x * 2.4, v.y + o.y * 2.4, o)

func bench(px: float, pz: float, o: Vector2) -> void:
	var g := b._b("prop", px, pz); var ax := absf(o.x) > .5; var w := Color("#9a6f48")
	for q in 3: g.box(px + o.x * q * .17, .6, pz + o.y * q * .17, .13 if ax else 1.8, .05, 1.8 if ax else .13, w)
	for q in 2: g.box(px - o.x * .14, .78 + q * .17, pz - o.y * .14, .05 if ax else 1.8, .11, 1.8 if ax else .05, w)
	for e in [-.7, .7]: g.box(px + o.x * .17 + (0.0 if ax else e), .15, pz + o.y * .17 + (e if ax else 0.0), .4 if ax else .07, .45, .07 if ax else .4, Color("#434b50"))

func parasol(px: float, pz: float) -> void:
	var g := b._b("prop", px, pz); var c := Color(["#d9543c", "#e0a43a", "#2f7d8c", "#f0ece0", "#355a8c"][b._dr.randi() % 5]); g.box(px, .1, pz, .07, 2.2, .07, Color("#e6e2d8"))
	for q in 8: var a := q * TAU / 8; var e := a + TAU / 8; var A := Vector3(px + cos(a) * 1.5, 1.95, pz + sin(a) * 1.5); var B := Vector3(px + cos(e) * 1.5, 1.95, pz + sin(e) * 1.5); var t := Vector3(px, 2.45, pz); g.tri(t, B, A, c if q % 2 else Color("#f4f0e4")); g.tri(t - Vector3(0, .02, 0), A, B, c.darkened(.4))
	g.box(px + 1.1, .3, pz + .4, .65, .08, 1.9, Color("#f0ece0")); g.box(px + 1.1, .14, pz + .4, .5, .18, 1.5, Color("#8a6a48"))

## 박공지붕. ax면 용마루가 x축을 따라간다
func gable(px: float, y: float, pz: float, w: float, d: float, h: float, ax: bool, c: Color, wall: Color) -> void:
	var g := big(px, pz); var o := Vector3(px, y, pz); var a := Vector3(w / 2, 0, 0) if ax else Vector3(0, 0, d / 2); var s := Vector3(0, 0, d / 2) if ax else Vector3(w / 2, 0, 0); var up := Vector3(0, h, 0)
	for e: float in [1.0, -1.0]:
		var sl := (up - s * e) / 2; var n := sl.cross(a).normalized(); if n.y < 0: n = -n
		var av := a if a.cross(sl).dot(n) > 0 else -a
		g.quad(o + s * e / 2 * 1.06 + up / 2, av * 1.05, sl * 1.06, n, c)
		var p0 := o + a * e - s; var p1 := o + a * e + s; var tp := o + a * e + up
		if (p1 - p0).cross(tp - p0).dot(a * e) > 0: g.tri(p0, p1, tp, wall)
		else: g.tri(p1, p0, tp, wall)

func window(px: float, y: float, pz: float, n: Vector3, w: float, h: float) -> void:
	var lit := b._dr.randf() < .45; var u := .75 if lit else .25; var r := Vector3.UP.cross(n)
	b._b("win", px, pz).quad(Vector3(px, y, pz) + n * .05, r * w / 2, Vector3(0, h / 2, 0), n, Color.WHITE, Vector4(u, .5, u, .5)); var g := b._b("plain", px, pz); var fr := Color("#f2efe6")
	for s: float in [-1, 1]: g.quad(Vector3(px, y, pz) + n * .07 + r * s * (w / 2 + .05), r * .07, Vector3(0, h / 2 + .1, 0), n, fr)
	for s: float in [-1, 1]: g.quad(Vector3(px, y, pz) + n * .07 + Vector3.UP * s * (h / 2 + .05), r * (w / 2 + .1), Vector3(0, .07, 0), n, fr)
	g.quad(Vector3(px, y, pz) + n * .065, r * .03, Vector3(0, h / 2, 0), n, fr)

# ---------- 교외 주택가 ----------
func _sub() -> void:
	pad("grass", Color("#7fa054"))
	for s: float in [-1, 1]: for q in 4:
		var hx := x - 24.6 + q * 16.4; var hz := z + s * 15.5; var two := b.R() < .55; var h := 6.0 if two else 3.4; var w := 10.6; var d := 9.6 + b.R() * 1.5; var wc := Color(b.pick(["#e9e2d0", "#cdd6d6", "#d8c7a4", "#b9c4ae", "#e6d3c4", "#a9b7c4", "#f0ece2"])); var rc := Color(b.pick(["#5b4a42", "#4b5054", "#6e4236", "#3f4a4a"])); var ax := b.R() < .6; var gar := 1.0 if (q + bx) % 2 else -1.0; var n := Vector3(0, 0, s)
		bigbox(hx, .15, hz, w, h + .1, d, wc); gable(hx, .2 + h, hz, w + 1.0, d + 1.0, 2.6 if ax else 3.0, ax, rc, wc)
		bigbox(hx + gar * 6.4, .15, hz - s * .6, 4.0, 2.7, 6.4, wc.darkened(.06)); gable(hx + gar * 6.4, 2.85, hz - s * .6, 4.6, 7.0, 1.1, false, rc, wc)
		if b.lite: continue
		var g := b._b("plain", hx, hz); var fz := hz + s * d / 2; b._shade(hx, hz, w, d, 1.2, .185); b.box_col(hx, hz, w, d, h + 1); b.box_col(hx + gar * 6.4, hz - s * .6, 4.0, 6.4, 3)
		g.box(hx + gar * 6.4, .2, hz + s * 2.55, 3.2, 2.2, .14, Color("#efece4")); for e in 4: g.box(hx + gar * 6.4, .5 + e * .5, hz + s * 2.63, 3.1, .04, .04, Color("#c4c0b4"))
		g.flat(hx + gar * 6.4, .19, (hz + s * 2.6 + z + s * 34) / 2, 3.4, absf(z + s * 34 - hz - s * 2.6), Color("#a9a69c")) # 진입로
		var dx := hx - gar * 2.6; b._b("prop", dx, fz).box(dx, .35, fz + s * .06, 1.0, 2.1, .1, Color(["#7a2c24", "#24405a", "#2f5a44", "#3a2c22"][b._dr.randi() % 4])); g.box(dx, .15, fz + s * 1.0, 3.4, .22, 2.0, Color("#b7b2a6")) # 현관
		for e: float in [-1.5, 1.5]: g.box(dx + e, .35, fz + s * 1.8, .16, 2.4, .16, Color("#f4f1e8"))
		g.box(dx, 2.7, fz + s * 1.0, 3.8, .16, 2.3, rc); g.flat(dx, .19, (fz + s * 2 + z + s * 34) / 2, 1.1, absf(z + s * 34 - fz - s * 2), Color("#b7b2a6"))
		window(hx + gar * 2.2, 1.75, fz, n, 2.2, 1.3)
		if two: for e: float in [-3.0, 0.0, 3.0]: window(hx + e, 4.6, fz, n, 1.2, 1.3); window(hx + e, 4.6, hz - s * d / 2, -n, 1.2, 1.3)
		for e: float in [-1, 1]:
			for f: float in [-2.4, 1.6]:
				if two: window(hx + e * w / 2, 4.6, hz + f, Vector3(e, 0, 0), 1.2, 1.3)
				if e != gar: window(hx + e * w / 2, 1.75, hz + f, Vector3(e, 0, 0), 1.2, 1.3)
			for f: float in [-1, 1]: g.box(hx + e * w / 2, .15, hz + f * d / 2, .26, h, .26, Color("#f2efe6"))
		for e in int(h / .42): for f: float in [-1, 1]: g.quad(Vector3(hx, .4 + e * .42, hz + f * (d / 2 + .012)), Vector3(f * w / 2, 0, 0), Vector3(0, .018, 0), Vector3(0, 0, f), wc.darkened(.22)); g.quad(Vector3(hx + f * (w / 2 + .012), .4 + e * .42, hz), Vector3(0, 0, -f * d / 2), Vector3(0, .018, 0), Vector3(f, 0, 0), wc.darkened(.22)) # 판자벽 줄
		window(hx - 2, 1.75, hz - s * d / 2, -n, 1.6, 1.3); g.box(hx - gar * 3.2, h, hz - s * 1.5, .9, 3.4, .9, Color("#8a4f3c"))
		for e in 5: var r := .38 + b._dr.randf() * .2; b._b("prop", hx, fz).ball(Vector3(hx + gar * (.6 + e * .9), .4, fz + s * .55), Vector3(r, r, r), Color(["#4f7a45", "#5f8a4a", "#3f6b45", "#b0566a"][b._dr.randi() % 4]), 6)
		b._trees.append([hx - gar * 5.8, z + s * (27 + b._dr.randf() * 4), 0]); if b._dr.randf() < .6: b._trees.append([hx + b._dr.randf_range(-6, 6), z + s * 4, b._dr.randi() % 2])
		b._b("prop", hx, z).box(dx + gar * 1.4, .15, z + s * 32.6, .08, 1.0, .08, Color("#6b5a44")); b._b("prop", hx, z).box(dx + gar * 1.4, 1.1, z + s * 32.6, .22, .24, .46, Color("#c23a2e") if q % 2 else Color("#3d4a58")) # 우편함
		if b._dr.randf() < .55: b.park_spots.append({x = hx + gar * 6.4, z = z + s * 25.5, yaw = 0.0 if s > 0 else PI})
	if b.lite: return
	for q in 42: b._b("prop", x - 31 + q * 1.5, z).box(x - 31.2 + q * 1.52, .15, z, 1.3, 1.5, .06, Color("#a98a62").darkened(b._dr.randf() * .12)) # 뒷마당 판자 울타리
	b.box_col(x, z, 63, .2, 1.6); b.tufts.append([Rect2(x - 31, z - 32, 62, 64), 160, func(a: float, c: float) -> bool: return absf(absf(c - z) - 16) > 8])

# ---------- 고속도로 옆 빈터: 주유소, 주차장, 자재 더미 ----------
func _yard() -> void:
	pad("deck", Color(1.25, 1.25, 1.25) if not b.lite else Color("#5b5d5f"), 2.0); var gas := false
	for a in 3: for c in 3:
		var px := x - 22 + a * 22.0; var pz := z - 22 + c * 22.0
		if not room(px, pz, 11): continue
		var k := b.R()
		if not gas and k < .5 and room(px, pz, 13):
			gas = true; bigbox(px, 4.6, pz, 17, .9, 11, Color("#f2efe6")); bigbox(px, 4.75, pz, 17.2, .5, 11.2, Color("#c9372c"))
			if b.lite: continue
			for e: float in [-5.5, 5.5]: for f: float in [-1, 1]: b._b("plain", px, pz).box(px + e, .15, pz + f * 2.6, .4, 4.5, .4, Color("#d8d4c8")); b.box_col(px + e, pz + f * 2.6, .5, .5, 4.5)
			for e: float in [-5.5, 0, 5.5]: b._b("plain", px, pz).box(px + e, .15, pz, 1.4, .18, 4.4, Color("#b9b6ae")); for f: float in [-1, 1]: var g := b._b("prop", px, pz); g.box(px + e, .33, pz + f * 1.2, .7, 1.65, .55, Color("#ece8de")); g.box(px + e, 1.55, pz + f * 1.2, .74, .42, .6, Color("#c9372c")); g.box(px + e + .36, 1.1, pz + f * 1.2, .03, .3, .4, Color("#20262a")); b.box_col(px + e, pz + f * 1.2, .8, .7, 2)
			b._b("win", px, pz).quad(Vector3(px, 4.55, pz), Vector3(6, 0, 0), Vector3(0, 0, 3.4), Vector3.DOWN, Color.WHITE, Vector4(.75, .5, .75, .5))
		elif k < .72:
			if b.lite: continue
			for q in 6: b._b("mark", px, pz).flat(px - 7.5 + q * 3, .19, pz, .12, 5.2, Color("#dcdad2")); if q < 5 and b._dr.randf() < .5: b.park_spots.append({x = px - 6 + q * 3, z = pz, yaw = 0.0 if b._dr.randf() < .5 else PI})
		elif k < .86:
			if b.lite: continue
			for q in 3: b._crate(px, pz - 5 + q * 4, .15, false); b.box_col(px, pz - 5 + q * 4, 9, 2.6, 2.85)
		else: for q in 5: b._trees.append([px + b._dr.randf_range(-8, 8), pz + b._dr.randf_range(-8, 8), 1])

# ---------- 전광판 광장 ----------
func _plaza() -> void:
	pad()
	var k := 0
	for t in [[-17, -17, 26.0], [17, -17, 26.0], [-17, 17, 26.0], [17, 17, 26.0]]:
		var tx: float = x + t[0]; var tz: float = z + t[1]; var h := 34 + b.R() * 66; b._bld(tx, tz, 26, 26, h, ["glass", "office", "glass", "deco"][(k + bx) % 4], b.pick(["#9fb4c4", "#c0d3cf", "#e0dccf", "#8fb0bf"]), true)
		for s in 4: # 길 쪽 두 면에 큰 화면
			var n: Vector3 = b.NN[s]
			if n.x * t[0] + n.z * t[1] < 0: continue
			var hh := 6 + b._dr.randf() * minf(9, h * .2); var y := 8.0 + hh + b._dr.randf() * 3; var w := 9.5 + b._dr.randf() * 2.6; var o := Vector3(tx, y, tz) + n * 13.55; var r := Vector3.UP.cross(n)
			b._b("screen", tx, tz).quad(o, r * w, Vector3(0, hh, 0), n, Color(b._dr.randf(), .5, w / hh / 8, 1)); if b.lite: continue
			b._b("plain", tx, tz).box(o.x - n.x * .3, y - hh - .3, o.z - n.z * .3, absf(r.x) * (w * 2 + .8) + absf(n.x) * .5, hh * 2 + .6, absf(r.z) * (w * 2 + .8) + absf(n.z) * .5, Color("#1a1d20"))
			if h > y + hh + 14: b._b("screen", tx, tz).quad(Vector3(tx, y + hh + 6, tz) + n * 13.3, r * 5, Vector3(0, 4, 0), n, Color(b._dr.randf(), .5, 5.0 / 4 / 8, 1))
		k += 1

# ---------- 공장 ----------
func _fact() -> void:
	pad("plain", Color("#7d7a72")); var c := Color(b.pick(["#9c6a52", "#8d8f8c", "#7f9ba6", "#b0a184"])); var h := 9 + b.R() * 4; var sx := 1.0 if b.R() < .5 else -1.0
	var mt := "far" if b.lite else "metal"; b._b(mt, x, z).box(x - sx * 10, .15, z - 6, 42, h, 40, c, 0.0 if b.lite else 3.0, 3); b._b(mt, x, z).box(x + sx * 22, .15, z - 16, 16, 6.5, 22, c.darkened(.12), 0.0 if b.lite else 3.0, 3)
	for q in 5: # 톱니 지붕
		var zz := z - 22 + q * 8.0; var y := h + .15; var g := big(x, z); var xx := x - sx * 10; g.quad(Vector3(xx, y + 1.5, zz), Vector3(21, 0, 0), Vector3(0, 1.5, -4), Vector3(0, .936, .351), Color("#6f7476")); g.quad(Vector3(xx, y + 1.5, zz - 4), Vector3(-21, 0, 0), Vector3(0, 1.5, 0), Vector3.FORWARD, Color("#a9bcc4"))
	for q in 2 if b.R() < .6 else 1: # 굴뚝
		var px := x + sx * (18 + q * 9); var hh := 30 + b.R() * 14; big(px, z).body([[.1, 2.2, 2.2, px, z + 3], [hh, 1.35, 1.35, px, z + 3]], Color("#a86a54"), 2, 10); for e in 2: big(px, z).body([[hh - 5 - e * 5, 1.56, 1.56, px, z + 3], [hh - 3 - e * 5, 1.52, 1.52, px, z + 3]], Color("#efe9dc"), 2, 10)
		b.circle_col(px, z + 3, 2.3, hh); if not b.lite: b.vents.append(Vector3(px, hh, z + 3))
	for q in 3: var px := x - sx * 8 + q * 13 * sx; big(px, z).body([[.15, 4.6, 4.6, px, z + 24], [7.5, 4.6, 4.6, px, z + 24], [8.6, 2.4, 2.4, px, z + 24]], Color("#c9c5b8") if q % 2 else Color("#a9b4b4"), 2, 14); b.circle_col(px, z + 24, 4.7, 8)
	b.box_col(x - sx * 10, z - 6, 42, 40, h + 2); b.box_col(x + sx * 22, z - 16, 16, 22, 6.6)
	if b.lite: return
	b._shade(x - sx * 10, z - 6, 42, 40); var g := b._b("plain", x, z)
	for q in 4: var px := x - sx * 10 - 15 + q * 10; b._b("metal", px, z).box(px, .15, z + 14.05, 5.5, 4.6, .15, Color("#5e6e78"), 3, 3); window(px, 6.8, z + 14, Vector3.BACK, 6, 1.6)
	for q in 2: g.box(x + sx * 4, 5.2 + q * .9, z + 19, 40, .4, .4, Color("#c9a63a") if q else Color("#8a9296"))
	for q in 5: g.box(x + sx * 4 - 18 + q * 9, .15, z + 19, .3, 6.0, .3, Color("#5a6064"))
	for q in 4: b._crate(x + sx * 22 - 4.5 + q * 3.2, z + 1 + 31 - 3, .15, true)

# ---------- 대학 ----------
func column(px: float, y: float, pz: float, h: float, r: float, c: Color) -> void:
	var g := big(px, pz); g.body([[y, r * 1.35, r * 1.35, px, pz], [y + .35, r * 1.35, r * 1.35, px, pz], [y + .4, r, r, px, pz], [y + h - .5, r * .85, r * .85, px, pz], [y + h - .45, r * 1.3, r * 1.3, px, pz], [y + h, r * 1.3, r * 1.3, px, pz]], c, 2, 10)

func _civic() -> void:
	pad("grass", Color("#789c50")); var mid := bx == 3; var st := Color("#dcd5c4"); var cz := World.road(-5)
	if not mid:
		var s := 1.0 if bz == -5 else -1.0; hall(x, z + s * 14, 56, 18, 15.5, "brick", "#b5694f"); hall(x + (24.0 if bx == 4 else -24.0), z - s * 11, 16, 30, 12.2, "brick", "#a85f4a"); gable(x, 16.55, z + s * 14, 57, 19, 4.6, true, Color("#4d5a5c"), Color("#b5694f"))
		if not b.lite: for q in 6: b._trees.append([x - 20 + q * 8, z - s * (28 + q % 2 * 3), 0])
	elif bz == -5: # 가운데 둥근 지붕 도서관
		bigbox(x, .15, cz, 40, 2.2, 34, st.darkened(.08)); bigbox(x, 2.35, cz - 2, 32, 12, 24, st); bigbox(x, 14.3, cz, 36, 1.8, 30, st.lightened(.1)); gable(x, 16.1, cz + 9, 26, 11, 4.5, false, st.darkened(.2), st)
		for q in 8: column(x - 15 + q * 4.29, 2.35, cz + 13.2, 12, .75, st.lightened(.12))
		big(x, cz).body([[16, 9, 9, x, cz - 3], [21, 9, 9, x, cz - 3], [21.4, 9.6, 9.6, x, cz - 3], [22, 8.8, 8.8, x, cz - 3], [26, 7.6, 7.6, x, cz - 3], [29.4, 4.8, 4.8, x, cz - 3], [31, 1.6, 1.6, x, cz - 3], [34, 1.2, 1.2, x, cz - 3], [36, .1, .1, x, cz - 3]], Color("#7fa595"), 2, 20)
		b.box_col(x, cz, 40, 28, 15); if b.lite: return
		for q in 12: b._b("plain", x, cz).box(x, .15, cz + 17 + .35 * (11.5 - q), 24, .185 * (12 - (11 - q)) if false else .18 * (12 - q), .35, st.darkened(.05 + .05 * (q % 2)))
		b._b("mark", x, z).flat(x, .2, z + 18, 5, 44, Color("#cdb98f")); for q in 5: for s: float in [-1, 1]: b._trees.append([x + s * 7, z + 2 + q * 8, 0]); bench(x + s * 4, z + 6 + q * 8, Vector2(-s, 0))
	elif not b.lite: b._b("mark", x, z).flat(x, .2, z - 18, 5, 44, Color("#cdb98f")); for q in 5: for s: float in [-1, 1]: b._trees.append([x + s * 7, z - 2 - q * 8, 0])
	if not b.lite: b.tufts.append([Rect2(x - 38, z - 38, 76, 76), 200, func(a: float, c: float) -> bool: return b.grid.is_empty() or absf(a - x) > 4])

# ---------- 경기장 ----------
func _stad() -> void:
	pad(); var cx := World.road(-6); var cz := World.road(6)
	if not own(cx + 1, cz + 1): return
	var g := big(cx, cz); var n := 40; var ring := func(a: float, r: float) -> Vector2: return Vector2(cx + signf(cos(a)) * pow(absf(cos(a)), .8) * r * 1.12, cz + signf(sin(a)) * pow(absf(sin(a)), .8) * r)
	var seat := [Color("#2f5f8c"), Color("#d8d4c8"), Color("#c9542f")]
	for q in n:
		var a0 := q * TAU / n; var a1 := (q + 1) * TAU / n; var gate := q % 10 == 0 or q % 10 == 9 # 네 방향의 입구
		for t in 7: # 계단식 관중석
			var r0 := 37 + t * 3.6; var r1 := r0 + 3.6; var y0 := 1.0 + t * 2.6; var A: Vector2 = ring.call(a0, r0); var B: Vector2 = ring.call(a1, r0); var C: Vector2 = ring.call(a1, r1); var D: Vector2 = ring.call(a0, r1); var y1 := y0 + 2.6; var c: Color = seat[(q / 5 + t / 3) % 3].darkened(.06 * (q % 2))
			if gate and t < 2: continue
			g.tri(Vector3(A.x, y0, A.y), Vector3(C.x, y1, C.y), Vector3(D.x, y1, D.y), c); g.tri(Vector3(A.x, y0, A.y), Vector3(B.x, y0, B.y), Vector3(C.x, y1, C.y), c)
		var A: Vector2 = ring.call(a0, 62.2); var B: Vector2 = ring.call(a1, 62.2); var v := (A + B) / 2; var nn := (v - Vector2(cx, cz)).normalized(); var hv := (B - A) / 2; var y := 5.5 if gate else .15
		var h3 := Vector3(hv.x, 0, hv.y); var N3 := Vector3(-hv.y, 0, hv.x).normalized(); if N3.dot(Vector3(nn.x, 0, nn.y)) < 0: N3 = -N3
		if Vector3.UP.cross(N3).dot(h3) < 0: h3 = -h3
		g.quad(Vector3(v.x, (y + 23) / 2, v.y), h3, Vector3(0, (23 - y) / 2, 0), N3, Color("#cfcabd") if q % 2 else Color("#bdb8ab")); g.quad(Vector3(v.x, 21.4, v.y) + N3 * .15, h3, Vector3(0, 1.0, 0), N3, Color("#2f5f8c"))
		g.quad(Vector3(v.x, 25.5, v.y) - N3 * 5, h3 * .95, Vector3(0, -.8, 0) - N3 * -6, (Vector3.UP * 6 + N3 * .8).normalized(), Color("#e9e6dc")); g.quad(Vector3(v.x, 25.4, v.y) - N3 * 5, -h3 * .95, Vector3(0, -.8, 0) - N3 * -6, -(Vector3.UP * 6 + N3 * .8).normalized(), Color("#9a978e")) # 차양
		if not gate:
			for t in 4: var w: Vector2 = ring.call((a0 + a1) / 2, 42 + t * 6.3); b.circle_col(w.x, w.y, 4.6, 23)
	for a in 4: # 조명탑
		var an := a * PI / 2 + PI / 4; var p: Vector2 = ring.call(an, 66); g.box(p.x, .15, p.y, 1.2, 38, 1.2, Color("#8a9094")); g.box(p.x, 36, p.y, 8, 5, .8 if a % 2 else .8, Color("#f4f1e4")); b.box_col(p.x, p.y, 1.4, 1.4, 38)
	if b.lite: big(cx, cz).flat(cx, .3, cz, 78, 70, Color("#5f8f45")); return
	b._b("grass", cx, cz).flat(cx, .2, cz, 82, 74, Color("#5f9445"), 7); var m := b._b("mark", cx, cz); var wh := Color("#f0efe6")
	for q in 13: m.flat(cx - 30 + q * 5, .215, cz, .16, 40, wh)
	for s: float in [-1, 1]: m.flat(cx, .215, cz + s * 20, 60, .2, wh); m.flat(cx + s * 33, .21, cz, 6, 40, Color("#c9542f")); var gg := b._b("plain", cx, cz); gg.box(cx + s * 36.4, .15, cz, .2, 3, .2, Color("#e0b23a")); gg.box(cx + s * 36.4, 3.1, cz, .2, .2, 5.6, Color("#e0b23a")); for e: float in [-2.8, 2.8]: gg.box(cx + s * 36.4, 3.1, cz + e, .2, 5, .2, Color("#e0b23a"))
	b._b("screen", cx, cz).quad(Vector3(cx, 27, cz - 57), Vector3(11, 0, 0), Vector3(0, 4.4, 0), Vector3.BACK, Color(.3, .5, 2.5 / 8, 1)); b._b("plain", cx, cz).box(cx, 22, cz - 57.7, 23, 9.6, 1, Color("#1a1d20"))

# ---------- 동네 공원 ----------
func _green() -> void:
	var r := pad("grass", Color("#79a052")); var m: Array = World.MERGE[World.merged(bx, bz)]; var cx := World.road(m[0] + 1); var cz := World.road(m[1] + 1)
	if b.lite: return
	b._b("mark", x, z).flat(x, .2, cz + (5.0 if z > cz else -5.0) * 0 + signf(z - cz) * 26, r.size.x, 3, Color("#cdb98f")); b._b("mark", x, z).flat(cx + signf(x - cx) * 26, .205, z, 3, r.size.y, Color("#cdb98f"))
	for q in 26: var px := r.position.x + b.R() * r.size.x; var pz := r.position.y + b.R() * r.size.y; if Vector2(px - cx, pz - cz).length() > 21 and absf(absf(px - cx) - 26) > 2.4 and absf(absf(pz - cz) - 26) > 2.4: b._trees.append([px, pz, 0 if b.R() < .6 else 1])
	for q in 3: bench(cx + signf(x - cx) * 28.2, z - 20 + q * 18, Vector2(-signf(x - cx), 0))
	b.tufts.append([r, 420, func(a: float, c: float) -> bool: return Vector2(a - cx, c - cz).length() > 19 and absf(absf(a - cx) - 26) > 2 and absf(absf(c - cz) - 26) > 2])
	if own(cx + 1, cz + 1):
		var pd := CylinderMesh.new(); pd.top_radius = 17; pd.bottom_radius = 17; pd.height = .2; pd.radial_segments = 36; b._add(pd, Vector3(cx, .16, cz), City.water_mat); b.circle_col(cx, cz, 17.4, 1.2)
		var g := b._b("plain", cx, cz); for q in 30: var a := q * TAU / 30; var s := .55 + b._dr.randf() * .4; g.ball(Vector3(cx + cos(a) * 17.2, .2, cz + sin(a) * 17.2), Vector3(s, s * .6, s), Color("#8f8b80").darkened(b._dr.randf() * .2), 6)
		g.body([[.2, 1.6, 1.6, cx, cz], [1.0, .5, .5, cx, cz], [2.4, .4, .4, cx, cz], [2.5, 1.5, 1.5, cx, cz], [2.8, 1.6, 1.6, cx, cz], [3.6, .25, .25, cx, cz]], Color("#cfc9ba"), 2, 14)

# ---------- 공항 ----------
static func plane_mesh() -> ArrayMesh:
	var g := Geo.new(); var wh := Color("#f1f1ee"); var bl := Color("#2f6f9c"); var rings := []
	for e in [[-19.0, .15, 3.6], [-16, .8, 3.4], [-11, 1.75, 3.0], [-5, 2.0, 2.8], [8, 2.0, 2.8], [13, 1.85, 2.75], [16, 1.25, 2.5], [17.6, .5, 2.3], [18, .08, 2.25]]:
		var r := PackedVector3Array(); for q in 14: var a := TAU * q / 14; r.append(Vector3(cos(a) * e[1], e[2] + sin(a) * e[1], e[0]))
		rings.append(r)
	g.loft(rings, wh)
	for s: float in [-1, 1]:
		var w := func(a: Vector3, c: Vector3, d: Vector3, e: Vector3, t: float, col: Color) -> void: # 얇은 날개
			var up := Vector3(0, t, 0); g.patch(a + up, c + up, d + up, e + up, col) if (c - a).cross(d - a).y > 0 else g.patch(e + up, d + up, c + up, a + up, col); g.patch(e - up, d - up, c - up, a - up, col.darkened(.2)) if (c - a).cross(d - a).y > 0 else g.patch(a - up, c - up, d - up, e - up, col.darkened(.2))
		w.call(Vector3(s * 1.6, 2.1, 4.5), Vector3(s * 17, 3.2, -4), Vector3(s * 17, 3.2, -6), Vector3(s * 1.6, 2.1, -3.5), .16, wh.darkened(.08)); w.call(Vector3(s * .6, 3.8, -14.5), Vector3(s * 6.4, 4.3, -18), Vector3(s * 6.4, 4.3, -19.2), Vector3(s * .6, 3.8, -17.8), .1, wh.darkened(.08))
		var er := []
		for e in [[4.4, .7], [3.4, .95], [.6, .9], [-.4, .55]]:
			var r := PackedVector3Array(); for q in 10: var a := TAU * q / 10; r.append(Vector3(s * 6 + cos(a) * e[1], 1.5 + sin(a) * e[1], e[0]))
			er.append(r)
		g.loft(er, bl); g.box(s * 2.4, 0, -1, .5, 1.6, 1.1, Color("#22262a"))
		for q in 15: g.quad(Vector3(s * 1.99, 3.15, 11 - q * 1.35), Vector3(0, 0, -s * .2), Vector3(0, .24, 0), Vector3(s, 0, 0), Color("#27323a")); 
		g.quad(Vector3(s * 2.015, 2.5, 1), Vector3(0, 0, -s * 13), Vector3(0, .16, 0), Vector3(s, 0, 0), bl)
		var f := [Vector3(s * .12, 4.4, -13), Vector3(s * .12, 10, -18.4), Vector3(s * .12, 10, -20.4), Vector3(s * .12, 4, -18.6)]; if s > 0: g.patch(f[3], f[2], f[1], f[0], bl); g.patch(f[0], f[1], f[2], f[3], bl)
	g.box(0, 0, 12.5, .4, 1.2, .8, Color("#22262a")); g.quad(Vector3(0, 3.35, 15.9), Vector3(1.05, 0, 0), Vector3(0, .3, -.35), Vector3(0, .7, .7), Color("#27323a"))
	return g.mesh(Geo.mat({roughness = .35, metallic_specular = .5}))

func plane(px: float, pz: float, yaw: float) -> void:
	if not own(px, pz) or b.lite: return
	var mi := b._add(City.shared.plane, Vector3(px, .15, pz), null, true); mi.rotation.y = yaw; var f := Vector2(sin(yaw), cos(yaw)); for q in 9: b.circle_col(px + f.x * (q - 4) * 4, pz + f.y * (q - 4) * 4, 2.0, 5)

func _air() -> void:
	pad("plain", Color("#b4b3ad"), 3.0); var x0 := World.road(14); var z0 := World.road(9); var rw := World.road(18) - 14
	var wh := Color("#eceae0")
	# 잔디밭과 활주로
	if bx >= 17:
		var g := Rect2(World.road(17) + 6, z0 + 14, 164, 812).intersection(Rect2(x - P / 2, z - P / 2, P, P)); if g.has_area(): b._b("far" if b.lite else "grass", x, z).flat(g.get_center().x, .18, g.get_center().y, g.size.x, g.size.y, Color("#7f9a56"), 0.0 if b.lite else 7.0)
		var r := Rect2(rw - 21, z0 + 26, 42, 788).intersection(Rect2(x - P / 2, z - P / 2, P, P)); if r.has_area(): b._b("far" if b.lite else "deck", x, z).flat(r.get_center().x, .2, r.get_center().y, r.size.x, r.size.y, Color("#4c4f52") if b.lite else Color.WHITE, 0.0 if b.lite else 8.0)
		if not b.lite:
			if absf(x - rw) < P / 2: for q in 5: b._b("mark", rw, z).flat(rw, .215, z - 34 + q * 17, .9, 9, wh)
			for s: float in [-1, 1]: if own(rw + s * 19, z): b._b("mark", x, z).flat(rw + s * 19, .215, z, .5, P, wh); for q in 6: b._b("win", x, z).quad(Vector3(rw + s * 21.6, .4, z - 35 + q * 14), Vector3(.2, 0, 0), Vector3(0, 0, -.2), Vector3.UP, Color.WHITE, Vector4(.75, .5, .75, .5))
			if bz in [9, 18] and own(rw, z): for q in 8: b._b("mark", rw, z).flat(rw - 14 + q * 4, .216, z + (18.0 if bz == 9 else -18.0), 1.8, 16, wh)
	if bx == 17: if not b.lite: b._b("mark", x, z).flat(World.road(17) + 3, .19, z, .4, P, Color("#e8b23a"))
	# 터미널: 흰 물결 지붕과 유리벽
	if bx == 14 and bz >= 11 and bz <= 15:
		var tx := x0 + 46; big(tx, z).box(tx, .15, z, 40, 1.0, P, Color("#d8d6cf")); b._b("far" if b.lite else "glass", tx, z).box(tx, 1.15, z, 38, 11, P, Color(.62, .74, .8, .2 if b.lite else 1.0), 1 if b.lite else 24, 1 if b.lite else 26, 0, 0, false)
		for q in 6: # 물결 지붕
			var zz := z - 35 + q * 14; for s: float in [-1, 1]: var a := Vector3(23, 0, 0); var c := Vector3(0, s * 1.4, -3.5) ; big(tx, z).quad(Vector3(tx, 13.8, zz - s * 3.5), a, c, Vector3(0, 3.5, s * 1.4).normalized(), Color("#f2f1ec")); big(tx, z).quad(Vector3(tx, 13.6, zz - s * 3.5), -a, c, -Vector3(0, 3.5, s * 1.4).normalized(), Color("#b9b7b0"))
		b.box_col(tx, z, 40, P, 15)
		if not b.lite:
			for q in 7: b._b("plain", tx, z).box(tx - 21.6, .15, z - 36 + q * 12, .5, 12.4, .5, Color("#c9c6bd")); b.box_col(tx - 21.6, z - 36 + q * 12, .5, .5, 12)
			var g := b._b("plain", tx, z); g.box(tx + 32, 4.5, z, 24, 3, 3.4, Color("#c4c8ca")); g.box(tx + 42, .15, z, 1.2, 4.4, 1.2, Color("#8a9094")); b.box_col(tx + 42, z, 1.2, 1.2, 4.4) # 탑승교
			if bz % 2: b._sign(tx, z, 40, 60, 3, 9, 28)
	plane(x0 + 112, z, -PI / 2) if bx == 15 and bz >= 11 and bz <= 15 and bz % 2 else null
	if bx == 15 and bz == 17: plane(x, z, .6)
	if own(rw, z) and bz == 10: plane(rw, z + 10, 0)
	if bx == 15 and bz == 10: # 관제탑
		big(x, z).body([[.1, 3.4, 3.4, x, z], [34, 2.6, 2.6, x, z], [36, 5.2, 5.2, x, z], [37, 5.6, 5.6, x, z]], Color("#dedbd2"), 2, 12); big(x, z).body([[37, 5.2, 5.2, x, z], [41, 6.2, 6.2, x, z]], Color("#3d5a68"), 2, 12); big(x, z).body([[41, 6.6, 6.6, x, z], [42, 6.4, 6.4, x, z], [43, 1, 1, x, z], [52, .1, .1, x, z]], Color("#c9372c"), 2, 12); b.circle_col(x, z, 3.6, 42)
	if bx in [14, 15] and bz in [17, 18] and not (bx == 15 and bz == 17): # 격납고
		var c := Color(["#8fa3ad", "#a9a48f", "#9c6a52"][(bx + bz) % 3]); var g := big(x, z); b.box_col(x, z + 4, 52, 44, 18)
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; var p := Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z + 4); var e := Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z + 4); var m := (a0 + a1) / 2; g.quad((p + e) / 2, Vector3(0, 0, -22) , (e - p) / 2, Vector3(cos(m), sin(m), 0), c.darkened(.05 * (q % 2)))
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; g.tri(Vector3(x, 4, z - 18), Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z - 18), Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z - 18), c.lightened(.1)); g.tri(Vector3(x, 4, z + 26), Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z + 26), Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z + 26), c.lightened(.1))
		g.box(x, .15, z + 4, 52, 3.85, 44, c); g.box(x, .15, z - 18.2, 38, 11, .3, Color("#5e6e78"))
	if not b.lite and bx == 14 and bz in [9, 10, 16]: # 주차장
		for a in 3: for q in 14: b._b("mark", x, z).flat(x - 20 + q * 3, .19, z - 24 + a * 22, .12, 5.2, wh); if q < 13 and b._dr.randf() < .35: b.park_spots.append({x = x - 18.5 + q * 3, z = z - 24 + a * 22, yaw = 0.0})

# ---------- 바닷가 놀이공원 ----------
func _fun() -> void:
	pad("pave", Color("#e8d3ae")); var cols := [Color("#d9543c"), Color("#e0a43a"), Color("#2f7d8c"), Color("#f0ece0"), Color("#7a4a8c")]
	var fx := World.road(2); var fz := World.road(17); var r5 := Vector2(World.road(5) + 30, World.road(17) + 42)
	if own(fx + 1, fz + 1): # 대관람차
		var g := big(fx, fz); for s: float in [-1, 1]: for e: float in [-1, 1]: g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, s), Color("#e9e6dc")); g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(-.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, -s), Color("#e9e6dc")); b.box_col(fx + e * 13, fz + s * 5.4, 2, 2, 8)
		if b.lite: for q in 24: var a := q * TAU / 24; g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(-sin(a), cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.BACK, cols[q % 5]); g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(sin(a), -cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.FORWARD, cols[q % 5])
		else: var n := Node3D.new(); n.position = Vector3(fx, 32, fz); b.root.add_child(n); var mi := MeshInstance3D.new(); mi.mesh = City.shared.wheel; n.add_child(mi); var lm := MeshInstance3D.new(); lm.mesh = City.shared.wheel_lights; n.add_child(lm); b.spins.append([n, Vector3.BACK, .06]); g.box(fx, .15, fz, 18, .9, 12, Color("#8f8a80"))
	var kx := World.road(4) + 42; var kz := World.road(16) + 42
	if own(kx, kz): # 회전목마
		var g := big(kx, kz); g.body([[8, 11, 11, kx, kz], [8.6, 11.4, 11.4, kx, kz], [12.5, .4, .4, kx, kz], [14, .1, .1, kx, kz]], cols[0], 2, 20); b.circle_col(kx, kz, 9.5, 9)
		if not b.lite: var n := Node3D.new(); n.position = Vector3(kx, .15, kz); b.root.add_child(n); var mi := MeshInstance3D.new(); mi.mesh = City.shared.carousel; n.add_child(mi); b.spins.append([n, Vector3.UP, .45])
	# 롤러코스터: 바닥 위 큰 고리. 자기 칸에 드는 부분만 만든다
	var T := coaster()
	for q in T.size() - 1:
		var p: Vector3 = T[q]; var e: Vector3 = T[q + 1]
		if not own(p.x, p.z): continue
		var d := (e - p).normalized(); var r := d.cross(Vector3.UP).normalized(); var u := r.cross(d); var g := big(p.x, p.z); var m := (p + e) / 2; var h := (e - p) / 2
		for s: float in [-.7, .7]: g.quad(m + r * s, h * 1.05, u * .14, r, Color("#d9543c")); g.quad(m + r * s, -h * 1.05, u * .14, -r, Color("#d9543c")); g.quad(m + r * s + u * .14, h * 1.05, -r * .1 if d.cross(-r).dot(u) > 0 else r * .1, u, Color("#e8745c"))
		if b.lite: continue
		b._b("prop", p.x, p.z).quad(m, r * .75, d * .12, u if r.cross(d).dot(u) > 0 else -u, Color("#5a6064"))
		if q % 4 == 0 and p.y > 2: for s: float in [-1, 1]: g.box(p.x + r.x * s * 1.1, .15, p.z + r.z * s * 1.1, .24, p.y - .3, .24, Color("#ece8de")); g.box(p.x, p.y * .55, p.z, absf(r.x) * 2.4 + .16, .16, absf(r.z) * 2.4 + .16, Color("#ece8de")); b.circle_col(p.x, p.z, .9, p.y)
	if own(T[0].x, T[0].z) and not b.lite: var n := Node3D.new(); b.root.add_child(n); for q in 5: var mi := MeshInstance3D.new(); mi.mesh = City.shared.coach; n.add_child(mi)
	if own(T[0].x, T[0].z) and not b.lite: b.spins.append([b.root.get_child(-1), "train", 0.0])
	# 매점과 게임 천막
	if not own(kx, kz):
		for q in 8:
			var px := x - 24 + q % 4 * 16; var pz := z + (20.0 if q < 4 else -14.0)
			if Vector2(px - fx, pz - fz).length() < 26 or Vector2((px - r5.x) / 104, (pz - r5.y) / 70).length() < 1 or px < World.road(1) + 16 or px > World.road(7) - 16 or pz > World.road(19) - 16: continue
			var c: Color = cols[(q + bx) % 5]; bigbox(px, .15, pz, 8, 3.0, 5.5, Color("#efe6d0")); big(px, pz).body([[3.1, 4.8, 3.6, px, pz], [5.6, .3, .3, px, pz], [6.4, .05, .05, px, pz]], c, 6, 12); b.box_col(px, pz, 8, 5.5, 3.6)
			if not b.lite: b._b("board", px, pz).quad(Vector3(px, 2.0, pz + 2.8), Vector3(3.4, 0, 0), Vector3(0, .8, 0), Vector3.BACK, Color.WHITE); b._b("win", px, pz).quad(Vector3(px, 3.02, pz + 2.9), Vector3(3.9, 0, 0), Vector3(0, .1, 0), Vector3.BACK, Color.WHITE, Vector4(.75, .5, .75, .5))
			if not b.lite: # 옆과 뒤: 색 줄무늬 벽과 밤에 켜지는 띠, 앞에 선반
				var g := b._b("plain", px, pz); var w := b._b("win", px, pz)
				for e in 5: g.quad(Vector3(px - 3.2 + e * 1.6, 1.5, pz - 2.77), Vector3(-.4, 0, 0), Vector3(0, 1.35, 0), Vector3.FORWARD, c)
				for f: float in [-1, 1]:
					for e in 3: g.quad(Vector3(px + f * 4.02, 1.5, pz - 1.8 + e * 1.8), Vector3(0, 0, -f * .45), Vector3(0, 1.35, 0), Vector3(f, 0, 0), c)
					w.quad(Vector3(px + f * 4.1, 3.02, pz), Vector3(0, 0, -f * 2.7), Vector3(0, .1, 0), Vector3(f, 0, 0), Color.WHITE, Vector4(.75, .5, .75, .5))
				w.quad(Vector3(px, 3.02, pz - 2.85), Vector3(-3.9, 0, 0), Vector3(0, .1, 0), Vector3.FORWARD, Color.WHITE, Vector4(.75, .5, .75, .5))
				g.box(px, .95, pz + 3.1, 7.4, .12, .8, Color("#8a5f3e"))
				for e in 3: bench(px - 2.6 + e * 2.6, pz + 6.2, Vector2(0, -1))
	if b.lite: return
	for q in 3: b._trees.append([x - 30 + q * 28, z - 32, 1]); bench(x - 26 + q * 24, z + 30, Vector2(0, -1))
	for q in 3: # 알전구가 걸린 기둥
		var px := x - 28 + q * 28; b._b("plain", px, z).box(px, .15, z + 3, .18, 5.6, .18, Color("#e9e6dc")); b.circle_col(px, z + 3, .15, 5)
		for e in 9: var f := e / 9.0; b._b("win", px, z).box(px + f * 28, 5.6 - sin(f * PI) * .9, z + 3, .22, .22, .22, Color.WHITE)
		b._b("sign", px, z).quad(Vector3(px, 4.4, z + 3.12), Vector3(1.0, 0, 0), Vector3(0, .5, 0), Vector3.BACK, Color.WHITE, Vector4(.25 * (q % 4), 1 - (q + 1) / 16.0, .25 * (q % 4) + .25, 1 - q / 16.0))

## 롤러코스터 길: 닫힌 고리
static var _track := PackedVector3Array()
static func coaster() -> PackedVector3Array:
	if _track.size(): return _track
	var o := PackedVector3Array(); var c := Vector2(World.road(5) + 30, World.road(17) + 42); var n := 150
	for q in n + 1: var a := TAU * q / n; var r := 1 + .16 * sin(a * 3); o.append(Vector3(c.x + cos(a) * 78 * r, 3.2 + 9 * (1 + sin(a * 2 - 1.0)) + 5.5 * (1 + sin(a * 5)), c.y + sin(a) * 48 * r))
	_track = o; return o

static func shared(S: Dictionary) -> void:
	S.plane = plane_mesh(); var cols := [Color("#d9543c"), Color("#e0a43a"), Color("#2f7d8c"), Color("#7a4a8c"), Color("#5a8a4a")]
	var g := Geo.new(); var l := Geo.new(); var st := Color("#e9e6dc") # 관람차 바퀴
	for s: float in [-1.4, 1.4]:
		for q in 40:
			var a := q * TAU / 40; var t := Vector3(-sin(a), cos(a), 0); var o := Vector3(cos(a), sin(a), 0)
			for r: float in [26.0, 23.5]: g.quad(o * r + Vector3(0, 0, s), t * 2.1, o * .16, Vector3.BACK, st); g.quad(o * r + Vector3(0, 0, s), -t * 2.1, o * .16, Vector3.FORWARD, st); g.quad(o * r + Vector3(0, 0, s) + o * .16, t * 2.1, Vector3(0, 0, -.14), o, st)
			for f: float in [1.0, -1.0]: l.quad(o * 26 + Vector3(0, 0, s + f * .06), t * f * .3, o * .3, Vector3(0, 0, f), cols[q % 5].lightened(.4))
			if q % 2 == 0: for f: float in [1.0, -1.0]: g.quad(o * 13 + Vector3(0, 0, s), t * f * .09, o * 13, Vector3(0, 0, f), st)
	for q in 20: var a := q * TAU / 20; var o := Vector3(cos(a), sin(a), 0) * 27.4; g.ball(o, Vector3(1.5, 1.5, 1.3), cols[q % 5], 9); g.box(o.x, o.y - .1, 0, 3.06, .5, 2.7, Color("#27323a"))
	g.disc(Vector3(1.8, 0, 0), 0.01, 1, st); g.box(-1.6, -1.6, 0, 3.2, 3.2, 5, st); S.wheel = g.mesh(Geo.mat({roughness = .6, metallic_specular = .4})); S.wheel_lights = l.mesh(City._bulb_mat2)
	g = Geo.new(); g.body([[0, 9, 9, 0, 0], [.6, 9, 9, 0, 0], [.7, 2, 2, 0, 0], [8, 1.6, 1.6, 0, 0]], Color("#e6c86a"), 2, 24) # 회전목마
	for q in 14:
		var a := q * TAU / 14; var r := 7.2 if q % 2 else 5.0; var o := Vector3(cos(a) * r, 1.6 + (q % 3) * .3, sin(a) * r); g.box(o.x, .6, o.z, .08, 7.4, .08, Color("#d8b25a")); var t := Vector3(-sin(a), 0, cos(a)); var hc: Color = [Color("#f2efe6"), Color("#6a4a36"), Color("#c9b49a")][q % 3]
		g.ball(o, Vector3(.35 + absf(t.x) * .45, .36, .35 + absf(t.z) * .45), hc, 8); g.ball(o + t * .85 + Vector3(0, .55, 0), Vector3(.2 + absf(t.x) * .18, .3, .2 + absf(t.z) * .18), hc, 6); g.ball(o + Vector3(0, .35, 0), Vector3(.3, .12, .3), cols[q % 5], 6)
		for e: float in [-.5, .5]: for f: float in [-.18, .18]: g.box(o.x + t.x * e + t.z * f, o.y - .95, o.z + t.z * e - t.x * f, .12, .75, .12, hc.darkened(.1))
	S.carousel = g.mesh(Geo.mat({roughness = .5, metallic_specular = .4}))
	g = Geo.new(); g.box(0, .2, 0, 1.5, .7, 2.6, cols[0]); g.box(0, .9, -1.1, 1.4, .7, .25, cols[1]); g.box(0, .9, .1, 1.4, .6, .2, cols[1]); g.ball(Vector3(0, .5, 1.3), Vector3(.75, .4, .5), cols[0].lightened(.1), 8); S.coach = g.mesh(Geo.mat({roughness = .4, metallic_specular = .5}))
