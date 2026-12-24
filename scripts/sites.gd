class_name Sites
extends RefCounted
## 특별한 자리(경기장, 공항, 놀이공원, 대학, 등대, 부두)와 주택, 공장. 모두 Builder의 지역 좌표에서 만든다.
## 큰 덩어리를 먼저 정하고 lite면 거기서 멈춘다. 그래서 멀리서 본 모습과 가까이서 본 모습이 같다.

const P := 84.0
var b: Builder; var x := 0.0; var z := 0.0 ## 지역 좌표의 가운데라 늘 0
func _init(o: Builder) -> void: b = o

## 점프대 [x, z, 방향]: 앞이 트인 평지
const JUMPS := [[-86, 654, 4.28], [1388, 686, 1.2], [1179, 780, 5.48], [389, 1257, 4.53], [546, 1311, 1.65], [-753, 915, 2.83], [-248, -362, .29], [-46, 1220, 1.69]]
func build() -> void:
	if not b.lite: for j in JUMPS: if World.chunk_of(j[0], j[1]) == b.ck: b._ramp(j[0], j[1], sin(j[2]), cos(j[2]))
	for n: String in World.sites:
		var s: Array = World.sites[n]
		if World.chunk_of(s[0], s[1]) != b.ck or n == "plaza": continue
		b.begin(s[0], s[1], s[2], s[3], hash(n) & 0xffff); call("_" + n.rstrip("0123456789")); b.end()

	for i in World.spots.size():
		var L: Array = World.lay(i); var v: Vector2 = L[0]; if World.chunk_of(v.x, v.y) != b.ck: continue
		b.begin(v.x, v.y, L[1], World.land(v.x, v.y) + .15, hash(World.spots[i][0]) & 0xffff); Rural.build(self, World.spots[i][0]); b.end()
	for q in World.side.get(b.ck, []): b.begin(q[0].x, q[0].y, q[1], World.land(q[0].x, q[0].y) + .15, hash(q[0]) & 0xffff); Rural.side(self, q[2]); b.end()
	if not b.lite: for p in World.piers: if World.chunk_of(p.a.x, p.a.y) == b.ck: b.begin(p.a.x, p.a.y, atan2(p.d.x, p.d.y), p.y + .15, 77); Rural.pier(self, p); b.end()

# ---------- 도구 ----------
func big(px: float, pz: float) -> Geo: return b._b("far" if b.lite else "plain", px, pz)
func bigbox(px: float, y: float, pz: float, w: float, h: float, d: float, c: Color) -> void: big(px, pz).box(px, y, pz, w, h, d, c)
## 벽에 창이 있는 건물 몸통. 멀리서는 창을 셰이더가 그린다
func hall(px: float, pz: float, w: float, d: float, h: float, style: String, tint: String) -> void:
	b._bld(px, pz, w, d, h, style, tint)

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

# ---------- 주택 ----------
func house(j: int, _lw: float, ld: float) -> void:
	var gar := 1.0 if j % 2 else -1.0; var hx := -gar * 1.6; var hz := 0.0; var s := 1.0; var two := b.R() < .55; var h := 6.0 if two else 3.4; var w := 10.6; var d := minf(ld, 9.6 + b.R() * 1.4); var wc := Color(b.pick(["#e9e2d0", "#cdd6d6", "#d8c7a4", "#b9c4ae", "#e6d3c4", "#a9b7c4", "#f0ece2"])); var rc := Color(b.pick(["#5b4a42", "#4b5054", "#6e4236", "#3f4a4a"])); var ax := b.R() < .6; var n := Vector3(0, 0, s); var road := ld / 2 + 8.0
	big(0, 0).box(hx, -6, hz, w, 6.16, d, Color("#8d877b"), 0, 0, 0, 0, false); big(0, 0).box(hx + gar * 6.4, -6, hz - .6, 4.0, 6.16, 6.4, Color("#8d877b"), 0, 0, 0, 0, false)
	bigbox(hx, .15, hz, w, h + .1, d, wc); gable(hx, .2 + h, hz, w + 1.0, d + 1.0, 2.6 if ax else 3.0, ax, rc, wc)
	bigbox(hx + gar * 6.4, .15, hz - s * .6, 4.0, 2.7, 6.4, wc.darkened(.06)); gable(hx + gar * 6.4, 2.85, hz - s * .6, 4.6, 7.0, 1.1, false, rc, wc)
	b._trees.append([hx - gar * 6.6, ld / 2 + 2.5 + b._dr.randf() * 2, 0]); if b._dr.randf() < .7: b._trees.append([hx + b._dr.randf_range(-6, 6), -ld / 2 - 4 - b._dr.randf() * 5, b._dr.randi() % 2])
	if b.lite: return
	var g := b._b("plain", hx, hz); var fz := hz + s * d / 2; b._shade(hx, hz, w, d, 1.2); b.box_col(hx, hz, w, d, h + 1); b.box_col(hx + gar * 6.4, hz - s * .6, 4.0, 6.4, 3)
	g.box(hx + gar * 6.4, .2, hz + s * 2.55, 3.2, 2.2, .14, Color("#efece4")); for e in 4: g.box(hx + gar * 6.4, .5 + e * .5, hz + s * 2.63, 3.1, .04, .04, Color("#c4c0b4"))
	for e in 3: b._b("mark", 0, 0).flat(hx + gar * 6.4, .19, 2.6 + (road - 2.6) * (e + .5) / 3, 3.4, (road - 2.6) / 3, Color("#a9a69c")) # 진입로
	var dx := hx - gar * 2.6; b._b("prop", dx, fz).box(dx, .35, fz + s * .06, 1.0, 2.1, .1, Color(["#7a2c24", "#24405a", "#2f5a44", "#3a2c22"][b._dr.randi() % 4])); g.box(dx, .15, fz + s * 1.0, 3.4, .22, 2.0, Color("#b7b2a6")) # 현관
	for e: float in [-1.5, 1.5]: g.box(dx + e, .35, fz + s * 1.8, .16, 2.4, .16, Color("#f4f1e8"))
	g.box(dx, 2.7, fz + s * 1.0, 3.8, .16, 2.3, rc); for e in 3: b._b("mark", 0, 0).flat(dx, .19, fz + 2 + (road - fz - 2) * (e + .5) / 3, 1.1, (road - fz - 2) / 3, Color("#b7b2a6"))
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
	var my := road - 1.4; var gm := b.gy(dx + gar * 1.4, my); b._b("prop", hx, z).box(dx + gar * 1.4, .15 + gm, my, .08, 1.0, .08, Color("#6b5a44")); b._b("prop", hx, z).box(dx + gar * 1.4, 1.1 + gm, my, .22, .24, .46, Color("#c23a2e") if j % 3 else Color("#3d4a58")) # 우편함
	if b._dr.randf() < .55: b.park_spots.append({x = hx + gar * 6.4, z = ld / 2 + 2.6, yaw = 0.0})
	if j % 3 == 0: # 뒷마당 판자 울타리
		var fv := b.w2(0, -ld / 2 - 7)
		if World.sdf(fv.x, fv.y) > 9: for q in 11: var fx := -7.6 + q * 1.52; b._b("prop", 0, 0).box(fx, .15 + b.gy(fx, -ld / 2 - 7), -ld / 2 - 7, 1.4, 1.5, .06, Color("#a98a62").darkened(b._dr.randf() * .12))

# ---------- 공장 지대: 공장, 창고, 컨테이너 마당, 주유소 ----------
func works(j: int, w: float, d: float) -> void:
	var c := Color(b.pick(["#9c6a52", "#8d8f8c", "#7f9ba6", "#b0a184", "#b8674a"])); var k := j % 7; var g := big(0, 0); var mt := "far" if b.lite else "metal"
	if k == 6: _gas(w, d); return
	if k == 2 or k == 5: # 컨테이너 마당
		for a in int(w / 3.6): for e in 2:
			var px := -w / 2 + 2 + a * 3.6; var pz := (e - .5) * minf(d - 9, 13.0); var n := b._rng.randi() % 4; var gh := b.gy(px, pz)
			if n == 0 or absf(gh) > 2.5: continue
			for q in n: var cc := Color(b.pick(["#c8553d", "#2f7d8c", "#e0a43a", "#5a7d4a", "#3d5a8c", "#d8d4c8"])); b._b(mt, px, pz).box(px, .15 + gh + q * 2.7, pz, 2.6, 2.7, 9.0, cc, 0.0 if b.lite else 2.4, 2.7)
			b.box_col(px, pz, 2.6, 9, gh + n * 2.7)
		return
	var h := 7 + b.R() * 5; b.base(w, d, Color("#8b877d")); b._b(mt, 0, 0).box(0, .15, 0, w, h, d, c, 0.0 if b.lite else 3.0, 3); b.box_col(0, 0, w, d, h + 1)
	if k in [0, 3]: # 톱니 지붕
		var n := maxi(2, int(d / 7)); var st := d / n
		for q in n: var zz := -d / 2 + (q + .5) * st; g.quad(Vector3(0, h + 1.4, zz), Vector3(w / 2, 0, 0), Vector3(0, 1.25, -st / 2), Vector3(0, st / 2, 1.25).normalized(), Color("#6f7476")); g.quad(Vector3(0, h + 1.4, zz - st / 2), Vector3(-w / 2, 0, 0), Vector3(0, 1.25, 0), Vector3.FORWARD, Color("#a9bcc4"))
	else: gable(0, h + .15, 0, w + .8, d + .8, 2.4, w > d, Color("#6b7478"), c)
	if k == 0: # 굴뚝
		var hh := 26 + b.R() * 14; var px := w / 2 - 3; g.body([[h, 2.0, 2.0, px, -d / 4], [hh, 1.25, 1.25, px, -d / 4]], Color("#a86a54"), 2, 10); for e in 2: g.body([[hh - 5 - e * 5, 1.46, 1.46, px, -d / 4], [hh - 3 - e * 5, 1.42, 1.42, px, -d / 4]], Color("#efe9dc"), 2, 10)
		if not b.lite: b.vents.append(Vector3(px, hh, -d / 4))
	if b.lite: return
	b._shade(0, 0, w, d); var fz := d / 2; var n2 := maxi(1, int(w / 9))
	for q in n2: var px := (q - (n2 - 1) / 2.0) * w / n2; b._b("metal", px, 0).box(px, .15, fz + .05, 4.6, 4.2, .15, Color("#5e6e78"), 3, 3); window(px, 5.9, fz, Vector3.BACK, 5.0, 1.0)
	if j % 2: b._sign(0, 0, w, d, 0, 5.2, j % 28)
	if j % 3 == 0: for q in 2: var px := -w / 2 + 3 + q * 5; b._b("metal", px, fz).box(px, .15 + b.gy(px, fz + 3), fz + 3.0, 2.4, 1.3, 1.6, Color("#3d6f4f") if q else Color("#4d6272"), 2, 2); b.box_col(px, fz + 3.0, 2.4, 1.6, 1.6)

func _gas(w: float, d: float) -> void:
	var red := Color("#c9372c"); bigbox(0, 4.6, 2, minf(w, 17), .9, 10, Color("#f2efe6")); bigbox(0, 4.75, 2, minf(w, 17) + .2, .5, 10.2, red); b.base(minf(w, 14), 5, Color("#8b877d")); bigbox(0, .15, -d / 2 + 2.5, minf(w, 14), 3.6, 5, Color("#ece8de")); bigbox(0, 3.3, -d / 2 + 2.5, minf(w, 14) + .3, .7, 5.3, red); b.box_col(0, -d / 2 + 2.5, minf(w, 14), 5, 4)
	if b.lite: return
	for e: float in [-5.5, 5.5]: b._b("plain", 0, 0).box(e, -1, 2, .4, 5.7, .4, Color("#d8d4c8")); b.box_col(e, 2, .5, .5, 4.5)
	for e: float in [-3.0, 3.0]:
		var gh := b.gy(e, 2); b._b("plain", 0, 0).box(e, .05 + gh, 2, 1.4, .25, 4.4, Color("#b9b6ae"))
		for f: float in [-1, 1]: var g := b._b("prop", 0, 0); g.box(e, .33 + gh, 2 + f * 1.2, .7, 1.65, .55, Color("#ece8de")); g.box(e, 1.55 + gh, 2 + f * 1.2, .74, .42, .6, red); g.box(e + .36, 1.1 + gh, 2 + f * 1.2, .03, .3, .4, Color("#20262a")); b.box_col(e, 2 + f * 1.2, .8, .7, 2)
	b._b("win", 0, 0).quad(Vector3(0, 4.55, 2), Vector3(6, 0, 0), Vector3(0, 0, 3.4), Vector3.DOWN, Color.WHITE, Vector4(.75, .5, .75, .5)); window(-3, 1.9, -d / 2 + 5, Vector3.BACK, 5, 1.8); window(3.4, 1.9, -d / 2 + 5, Vector3.BACK, 3, 1.8)

## 전광판 광장 둘레의 건물에 다는 큰 화면
func screens(w: float, d: float, h: float) -> void:
	for s: int in b._sides if not b.lite else [0]:
		var n: Vector3 = b.NN[s]; var L := (d if s % 2 else w); var hh := 5 + b._dr.randf() * minf(8, h * .2); var y := 7.5 + hh; var a := L / 2 - 1.2; var o := n * ((w if s % 2 else d) / 2 + .75) + Vector3.UP * y; var r := Vector3.UP.cross(n)
		b._b("screen", 0, 0).quad(o, r * a, Vector3(0, hh, 0), n, Color(b._dr.randf(), .5, a / hh / 8, 1))
		if not b.lite: b._b("plain", 0, 0).box(o.x - n.x * .3, y - hh - .3, o.z - n.z * .3, absf(r.x) * (a * 2 + .8) + absf(n.x) * .5, hh * 2 + .6, absf(r.z) * (a * 2 + .8) + absf(n.z) * .5, Color("#1a1d20"))

# ---------- 대학 ----------
func column(px: float, y: float, pz: float, h: float, r: float, c: Color) -> void:
	var g := big(px, pz); g.body([[y, r * 1.35, r * 1.35, px, pz], [y + .35, r * 1.35, r * 1.35, px, pz], [y + .4, r, r, px, pz], [y + h - .5, r * .85, r * .85, px, pz], [y + h - .45, r * 1.3, r * 1.3, px, pz], [y + h, r * 1.3, r * 1.3, px, pz]], c, 2, 10)

func _college() -> void:
	var st := Color("#dcd5c4"); var cz := -14.0
	for s: float in [-1, 1]:
		big(0, 0).box(s * 44, -5, 6, 17, 5.2, 44, Color("#6d5a4e"), 0, 0, 0, 0, false); hall(s * 44, 6, 16, 42, 15.5, "brick", "#b5694f"); gable(s * 44, 15.6, 6, 17, 43, 4.6, false, Color("#4d5a5c"), Color("#b5694f"))
		if not b.lite: for q in 5: b._trees.append([s * 24, -4 + q * 9, 0]); bench(s * 6, 14 + q * 8, Vector2(-s, 0))
	bigbox(x, .15, cz, 40, 2.2, 34, st.darkened(.08)); bigbox(x, 2.35, cz - 2, 32, 12, 24, st); bigbox(x, 14.3, cz, 36, 1.8, 30, st.lightened(.1)); gable(x, 16.1, cz + 9, 26, 11, 4.5, false, st.darkened(.2), st)
	for q in 8: column(x - 15 + q * 4.29, 2.35, cz + 13.2, 12, .75, st.lightened(.12))
	big(x, cz).body([[16, 9, 9, x, cz - 3], [21, 9, 9, x, cz - 3], [21.4, 9.6, 9.6, x, cz - 3], [22, 8.8, 8.8, x, cz - 3], [26, 7.6, 7.6, x, cz - 3], [29.4, 4.8, 4.8, x, cz - 3], [31, 1.6, 1.6, x, cz - 3], [34, 1.2, 1.2, x, cz - 3], [36, .1, .1, x, cz - 3]], Color("#7fa595"), 2, 20)
	b.box_col(x, cz, 40, 28, 15); if b.lite: return
	for q in 12: b._b("plain", x, cz).box(x, .15, cz + 17 + .35 * (11.5 - q), 24, .18 * (12 - q), .35, st.darkened(.05 + .05 * (q % 2)))
	b._b("mark", 0, 0).flat(0, .2, 30, 5, 44, Color("#cdb98f"))

# ---------- 경기장 ----------
func _stad() -> void:
	var cx := 0.0; var cz := 0.0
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
	b._b("grass", cx, cz).flat(cx, .2, cz, 82, 74, Color("#5f9445"), 7); var m := b._b("plain", cx, cz); var wh := Color("#f0efe6")
	for q in 13: m.flat(cx - 30 + q * 5, 0.26, cz, .16, 40, wh)
	for s: float in [-1, 1]: m.flat(cx, .26, cz + s * 20, 60, .2, wh); m.flat(cx + s * 33, .25, cz, 6, 40, Color("#c9542f")); var gg := b._b("plain", cx, cz); gg.box(cx + s * 36.4, .15, cz, .2, 3, .2, Color("#e0b23a")); gg.box(cx + s * 36.4, 3.1, cz, .2, .2, 5.6, Color("#e0b23a")); for e: float in [-2.8, 2.8]: gg.box(cx + s * 36.4, 3.1, cz + e, .2, 5, .2, Color("#e0b23a"))
	b._b("screen", cx, cz).quad(Vector3(cx, 27, cz - 57), Vector3(11, 0, 0), Vector3(0, 4.4, 0), Vector3.BACK, Color(.3, .5, 2.5 / 8, 1)); b._b("plain", cx, cz).box(cx, 22, cz - 57.7, 23, 9.6, 1, Color("#1a1d20"))

# ---------- 바닷가 놀이공원 ----------
const COLS := [Color("#d9543c"), Color("#e0a43a"), Color("#2f7d8c"), Color("#f0ece0"), Color("#7a4a8c")]
func _wheel() -> void:
	var fx := 0.0; var fz := 0.0; var cols := COLS
	var g := big(fx, fz); for s: float in [-1, 1]: for e: float in [-1, 1]: g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, s), Color("#e9e6dc")); g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(-.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, -s), Color("#e9e6dc")); b.box_col(fx + e * 13, fz + s * 5.4, 2, 2, 8)
	if b.lite: for q in 24: var a := q * TAU / 24; g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(-sin(a), cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.BACK, cols[q % 5]); g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(sin(a), -cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.FORWARD, cols[q % 5])
	else: var n := Node3D.new(); n.transform = b.F * Transform3D(Basis(), Vector3(fx, 32, fz)); b.root.add_child(n); var mi := MeshInstance3D.new(); mi.mesh = City.shared.wheel; n.add_child(mi); var lm := MeshInstance3D.new(); lm.mesh = City.shared.wheel_lights; n.add_child(lm); b.spins.append([n, "wheel", 0.0, n.basis]); g.box(fx, .15, fz, 18, .9, 12, Color("#8f8a80"))
func _carousel() -> void:
	var kx := 0.0; var kz := 0.0; var cols := COLS
	var g := big(kx, kz); g.body([[8, 11, 11, kx, kz], [8.6, 11.4, 11.4, kx, kz], [12.5, .4, .4, kx, kz], [14, .1, .1, kx, kz]], cols[0], 2, 20); b.circle_col(kx, kz, 9.5, 9)
	if not b.lite: var n := Node3D.new(); n.transform = b.F * Transform3D(Basis(), Vector3(kx, .15, kz)); b.root.add_child(n); var mi := MeshInstance3D.new(); mi.mesh = City.shared.carousel; n.add_child(mi); b.spins.append([n, "spin", 0.0, n.basis])
## 롤러코스터는 세상 좌표의 닫힌 고리라서 지역 좌표를 쓰지 않는다
func _coaster() -> void:
	b.end(); var T := coaster(); var gy: float = World.sites.coaster[3]
	for q in T.size() - 1:
		var p: Vector3 = T[q]; var e: Vector3 = T[q + 1]
		var d := (e - p).normalized(); var r := d.cross(Vector3.UP).normalized(); var u := r.cross(d); var g := big(p.x, p.z); var m := (p + e) / 2; var h := (e - p) / 2
		for s: float in [-.7, .7]: g.quad(m + r * s, h * 1.05, u * .14, r, Color("#d9543c")); g.quad(m + r * s, -h * 1.05, u * .14, -r, Color("#d9543c")); g.quad(m + r * s + u * .14, h * 1.05, -r * .1 if d.cross(-r).dot(u) > 0 else r * .1, u, Color("#e8745c"))
		if b.lite: continue
		b._b("prop", p.x, p.z).quad(m, r * .75, d * .12, u if r.cross(d).dot(u) > 0 else -u, Color("#5a6064"))
		if q % 4 == 0 and p.y - gy > 2: for s: float in [-1, 1]: g.box(p.x + r.x * s * 1.1, gy - 1, p.z + r.z * s * 1.1, .24, p.y - gy + .8, .24, Color("#ece8de")); b.circle_col(p.x, p.z, .9, p.y)
	if not b.lite: var n := Node3D.new(); b.root.add_child(n); for q in 5: var mi := MeshInstance3D.new(); mi.mesh = City.shared.coach; n.add_child(mi)
	if not b.lite: b.spins.append([b.root.get_child(-1), "train", 0.0])
	var c := Vector2(World.sites.coaster[0], World.sites.coaster[1])
	for q in 9: # 매점과 게임 천막, 알전구
		var a := q * TAU / 9 + .3; var v := c + Vector2(cos(a) * 30, sin(a) * 14); if q % 3 == 2: v = c + Vector2(-72 - q * 3, -30 + q * 7)
		if World.sdf(v.x, v.y) < 8 or not World.dry(v.x, v.y): continue
		b.begin(v.x, v.y, 0 if q % 2 else PI, World.land(v.x, v.y), q + 900); _stall(COLS[q % 5]); b.end()
	b.begin(c.x, c.y, 0, gy)

func _stall(c: Color) -> void:
	var px := 0.0; var pz := 0.0; bigbox(px, .15, pz, 8, 3.0, 5.5, Color("#efe6d0"))
	big(px, pz).body([[3.1, 4.8, 3.6, px, pz], [5.6, .3, .3, px, pz], [6.4, .05, .05, px, pz]], c, 6, 12); b.box_col(px, pz, 8, 5.5, 3.6)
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
	for q in 2: var ex := -8.0 + q * 16; b._b("plain", ex, 5).box(ex, -.5, 5, .18, 6.2, .18, Color("#e9e6dc")); b.circle_col(ex, 5, .15, 5)
	for e in 11: var f := e / 10.0; b._b("win", 0, 5).box(-8 + f * 16, 5.6 - sin(f * PI) * .9, 5, .22, .22, .22, Color.WHITE)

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
	if b.lite: return
	var mi := b._add(City.shared.plane, Vector3(px, .15, pz), null, true); mi.transform = b.F * Transform3D(Basis(Vector3.UP, yaw), Vector3(px, .15, pz)); var f := Vector2(sin(yaw), cos(yaw)); for q in 9: b.circle_col(px + f.x * (q - 4) * 4, pz + f.y * (q - 4) * 4, 2.0, 5)

func _runway() -> void:
	var wh := Color("#eceae0"); var L := 460.0; b._b("far" if b.lite else "deck", 0, 0).flat(0, .26, 0, 42, L, Color("#4c4f52") if b.lite else Color.WHITE, 0.0 if b.lite else 8.0)
	b._b("far" if b.lite else "deck", 0, 0).flat(-90, .24, 0, 24, L - 80, Color("#55585b") if b.lite else Color(1.15, 1.15, 1.15), 0.0 if b.lite else 8.0); for s: float in [-1, 1]: b._b("far" if b.lite else "deck", 0, 0).flat(-50, .22, s * 170, 100, 22, Color("#55585b") if b.lite else Color(1.15, 1.15, 1.15), 0.0 if b.lite else 8.0)
	if b.lite: return
	var m := b._b("plain", 0, 0)
	for q in 24: m.flat(0, .29, -L / 2 + 30 + q * 17.4, .9, 9, wh)
	for s: float in [-1, 1]:
		m.flat(s * 19, .29, 0, .5, L, wh); for q in 32: b._b("win", 0, 0).quad(Vector3(s * 21.6, .5, -L / 2 + 5 + q * 14.5), Vector3(.2, 0, 0), Vector3(0, 0, -.2), Vector3.UP, Color.WHITE, Vector4(.75, .5, .75, .5))
		for q in 8: m.flat(-14 + q * 4, .295, s * (L / 2 - 12), 1.8, 16, wh)
	m.flat(-90, .29, 0, .4, L - 90, Color("#e8b23a")); plane(0, -L / 2 + 40, 0); plane(-90, 60, PI)

func _term() -> void: # 터미널: 흰 물결 지붕과 유리벽
	big(0, 0).box(0, -4, 0, 41, 4.2, P * 3 + 1, Color("#a5a39b"), 0, 0, 0, 0, false)
	for t in 3:
		var tx := 0.0; var z := (t - 1) * P
		big(tx, z).box(tx, .15, z, 40, 1.0, P, Color("#d8d6cf")); b._b("far" if b.lite else "glass", tx, z).box(tx, 1.15, z, 38, 11, P, Color(.62, .74, .8, .2 if b.lite else 1.0), 1 if b.lite else 24, 1 if b.lite else 26, 0, 0, false)
		for q in 6: # 물결 지붕
			var zz := z - 35 + q * 14; for s: float in [-1, 1]: var a := Vector3(23, 0, 0); var c := Vector3(0, s * 1.4, -3.5) ; big(tx, z).quad(Vector3(tx, 13.8, zz - s * 3.5), a, c, Vector3(0, 3.5, s * 1.4).normalized(), Color("#f2f1ec")); big(tx, z).quad(Vector3(tx, 13.6, zz - s * 3.5), -a, c, -Vector3(0, 3.5, s * 1.4).normalized(), Color("#b9b7b0"))
		b.box_col(tx, z, 40, P, 15)
		if not b.lite:
			for q in 7: b._b("plain", tx, z).box(tx - 21.6, .15, z - 36 + q * 12, .5, 12.4, .5, Color("#c9c6bd")); b.box_col(tx - 21.6, z - 36 + q * 12, .5, .5, 12)
			var g := b._b("plain", tx, z); g.box(tx + 32, 4.5, z, 24, 3, 3.4, Color("#c4c8ca")); g.box(tx + 42, .15, z, 1.2, 4.4, 1.2, Color("#8a9094")); b.box_col(tx + 42, z, 1.2, 1.2, 4.4) # 탑승교
			if t == 1: b._sign(tx, z, 40, 60, 3, 9, 28)
	for q in 2: plane(46, -58 + q * 100, -PI / 2)
	if b.lite: return
	for a in 2: for q in 26: # 주차장
		b._b("plain", 0, 0).flat(-42 - a * 20, .2, -70 + q * 3, 5.2, .12, Color("#eceae0")); if q < 25 and b._dr.randf() < .3: b.park_spots.append({x = -42.0 - a * 20, z = -68.5 + q * 3, yaw = PI / 2})

func _tower() -> void: # 관제탑
	big(x, z).body([[.1, 3.4, 3.4, x, z], [34, 2.6, 2.6, x, z], [36, 5.2, 5.2, x, z], [37, 5.6, 5.6, x, z]], Color("#dedbd2"), 2, 12); big(x, z).body([[37, 5.2, 5.2, x, z], [41, 6.2, 6.2, x, z]], Color("#3d5a68"), 2, 12); big(x, z).body([[41, 6.6, 6.6, x, z], [42, 6.4, 6.4, x, z], [43, 1, 1, x, z], [52, .1, .1, x, z]], Color("#c9372c"), 2, 12); b.circle_col(x, z, 3.6, 42)

func _hangar() -> void:
	for t in 2:
		var x := (t - .5) * 60.0; var z := 0.0; var c := Color(["#8fa3ad", "#a9a48f"][t]); 
		var g := big(x, z); b.box_col(x, z + 4, 52, 44, 18)
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; var p := Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z + 4); var e := Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z + 4); var m := (a0 + a1) / 2; g.quad((p + e) / 2, Vector3(0, 0, -22) , (e - p) / 2, Vector3(cos(m), sin(m), 0), c.darkened(.05 * (q % 2)))
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; g.tri(Vector3(x, 4, z - 18), Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z - 18), Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z - 18), c.lightened(.1)); g.tri(Vector3(x, 4, z + 26), Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z + 26), Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z + 26), c.lightened(.1))
		g.box(x, .15, z + 4, 52, 3.85, 44, c); g.box(x, .15, z - 18.2, 38, 11, .3, Color("#5e6e78"))
	plane(8, -48, .6)

# ---------- 공원의 연못과 정자, 등대, 부두 ----------
func _pond() -> void:
	var pd := CylinderMesh.new(); pd.top_radius = 17; pd.bottom_radius = 17; pd.height = .2; pd.radial_segments = 36; b._add(pd, Vector3(0, .16, 0), City.water_mat)
	if b.lite: return
	b.circle_col(0, 0, 17.4, 1.2); var g := b._b("plain", 0, 0)
	for q in 30: var a := q * TAU / 30; var s := .55 + b._dr.randf() * .4; g.ball(Vector3(cos(a) * 17.2, .2, sin(a) * 17.2), Vector3(s, s * .6, s), Color("#8f8b80").darkened(b._dr.randf() * .2), 6)
	g.body([[.2, 1.6, 1.6], [1.0, .5, .5], [2.4, .4, .4], [2.5, 1.5, 1.5], [2.8, 1.6, 1.6], [3.6, .25, .25]], Color("#cfc9ba"), 2, 14)
	for q in 24: var a := q * TAU / 24; var o := Vector3(cos(a), 0, sin(a)); b._b("mark", 0, 0).quad(o * 21.0, Vector3(-sin(a), 0, cos(a)) * 2.9, o * -1.4, Vector3.UP, Color("#cdb98f")); if q % 3 == 1: bench(o.x * 23.4, o.z * 23.4, Vector2(-signf(o.x), 0) if absf(o.x) > absf(o.z) else Vector2(0, -signf(o.z)))
	var px := 34.0; var y := b.gy(px, 0) # 정자
	for a: float in [-4, 4]: for s: float in [-4, 4]: g.box(px + a, y - 1, s, .6, 5.15, .6, Color("#b5442f")); b.box_col(px + a, s, .6, .6, 5)
	var rf := Color("#39534f"); g.box(px, y - 1, 0, 9.6, 1.3, 9.6, Color("#a39c8c")); g.box(px, y + 4.1, 0, 11, .5, 11, rf); g.box(px, y + 4.6, 0, 8, .9, 8, rf); g.box(px, y + 5.5, 0, 4.4, .9, 4.4, rf); g.box(px, y + 6.4, 0, 1, 1, 1, Color("#d8b25a"))

func _light() -> void: # 등대
	bigbox(0, -3, 0, 12, 5, 12, Color("#b8b2a4")); b.box_col(0, 0, 12, 12, 30)
	if b.lite: for q in 6: big(0, 0).body([[2 + q * 4, 3.4 - q * .22, 3.4 - q * .22], [6 + q * 4, 3.18 - q * .22, 3.18 - q * .22]], Color("#c9402f") if q % 2 else Color("#f0ece0"), 2, 12)
	else: var cy := CylinderMesh.new(); cy.top_radius = 2.1; cy.bottom_radius = 3.4; cy.height = 24; cy.radial_segments = 16; b._add(cy, Vector3(0, 14, 0), Geo.mat({albedo_texture = City.tex("stripe"), uv1_scale = Vector3(1, 2, 1)}), true)
	var lt := CylinderMesh.new(); lt.top_radius = 1.7; lt.bottom_radius = 1.7; lt.height = 2.6; b._add(lt, Vector3(0, 27.3, 0), Geo.mat({albedo_color = Color("#fff0b8"), shading_mode = 0}))
	var lc := CylinderMesh.new(); lc.top_radius = 0; lc.bottom_radius = 2.6; lc.height = 2.2; b._add(lc, Vector3(0, 29.7, 0), Geo.mat({albedo_color = Color("#cf4a34")}))

func _crane() -> void: # 항구 크레인
	var g := big(0, 0); var c := Color("#d8553c")
	for s in [-8, 8]:
		for a in [-7, 7]: g.box(a, -3, s, 1.2, 37, 1.2, c); b.box_col(a, s, 1.2, 1.2, 34)
		g.box(0, 18, s, 15, 1, 1, c); g.box(0, 34, s, 15, 1.2, 1.2, c)
	g.box(14, 35, 0, 62, 1.8, 2.4, c); g.box(-2, 36.8, 0, 6, 4, 5, Color("#eee6d2")); g.box(0, 35, 0, 1.4, 16, 1.4, c)

## 롤러코스터 길: 닫힌 고리
static var _track := PackedVector3Array()
static func coaster() -> PackedVector3Array:
	if _track.size(): return _track
	var o := PackedVector3Array(); var c := Vector2(World.sites.coaster[0], World.sites.coaster[1]); var y: float = World.sites.coaster[3]; var n := 130
	for q in n + 1: var a := TAU * q / n; var r := 1 + .13 * sin(a * 3); o.append(Vector3(c.x + cos(a) * 56 * r, y + 3.0 + 8 * (1 + sin(a * 2 - 1.0)) + 4 * (1 + sin(a * 5)), c.y + sin(a) * 34 * r))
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
