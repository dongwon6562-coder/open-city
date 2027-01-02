class_name Sites
extends RefCounted
## 특별한 자리(경기장, 공항, 놀이공원, 대학, 등대, 부두)와 주택, 공장. 모두 Builder의 지역 좌표에서 만든다.
## 큰 덩어리를 먼저 정하고 lite면 거기서 멈춘다. 그래서 멀리서 본 모습과 가까이서 본 모습이 같다.

const P := 84.0
var small := false ## 참이면 yard.gd가 만드는 것을 가까울 때만 그리는 묶음(trim)에 넣는다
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
	if not b.lite: for p: Dictionary in World.piers: if World.chunk_of(p.a.x, p.a.y) == b.ck: b.begin(p.a.x, p.a.y, atan2(p.d.x, p.d.y), float(p.y) + .15, 77); Rural.pier(self, p); b.end()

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
	for e: float in [-.7, .7]: g.box(px + o.x * .17 + (0.0 if ax else e), .15, pz + o.y * .17 + (e if ax else 0.0), .4 if ax else .07, .45, .07 if ax else .4, Color("#434b50"))

func parasol(px: float, pz: float) -> void:
	var g := b._b("prop", px, pz); var c := Color(["#d9543c", "#e0a43a", "#2f7d8c", "#f0ece0", "#355a8c"][posmod(b._dr.randi(), 5)]); g.box(px, .1, pz, .07, 2.2, .07, Color("#e6e2d8"))
	for q in 8: var a := q * TAU / 8; var e := a + TAU / 8; var A := Vector3(px + cos(a) * 1.5, 1.95, pz + sin(a) * 1.5); var B := Vector3(px + cos(e) * 1.5, 1.95, pz + sin(e) * 1.5); var t := Vector3(px, 2.45, pz); g.tri(t, B, A, c if posmod(q, 2) else Color("#f4f0e4")); g.tri(t - Vector3(0, .02, 0), A, B, c.darkened(.4))
	g.box(px + 1.1, .3, pz + .4, .65, .08, 1.9, Color("#f0ece0")); g.box(px + 1.1, .14, pz + .4, .5, .18, 1.5, Color("#8a6a48"))

## 집 재질 번호(home.gdshader): 흰 판자벽, 나무 너와, 지붕 너와, 벽돌, 돌담, 세로 판자, 골함석, 마루
enum { SIDING, SHAKE, ROOF, BRICK, STONE, BOARD, TIN, DECK }
func hg(px: float, pz: float) -> Geo: return b._b("far" if b.lite else "home", px, pz)
func hc(c: Color, k: int) -> Color:
	if b.lite: return c if k != BRICK and k != STONE else Color("#8a5a4a") if k == BRICK else Color("#857a6c")
	return Color(c.r, c.g, c.b, (k + .5) / 8.0)
func hbox(px: float, y: float, pz: float, w: float, h: float, d: float, c: Color, k: int) -> void: hg(px, pz).box(px, y, pz, w, h, d, hc(c, k), 0, 0, 0, 0, k == DECK or h < .6)
## 박공지붕. ax면 용마루가 x축을 따라간다. w, d는 처마까지의 크기
func gable(px: float, y: float, pz: float, w: float, d: float, h: float, ax: bool, c: Color, wall: Color, wk := SIDING, rk := ROOF) -> void:
	var g := hg(px, pz); var o := Vector3(px, y, pz); var a := Vector3(w / 2, 0, 0) if ax else Vector3(0, 0, d / 2); var s := Vector3(0, 0, d / 2) if ax else Vector3(w / 2, 0, 0); var up := Vector3(0, h, 0); var wc := hc(wall, wk); var rc := hc(c, rk); var tk := Vector3(0, .16, 0); var trim := Color("#ebe8df")
	for e: float in [1.0, -1.0]:
		var sl := (up - s * e) / 2; var n := sl.cross(a).normalized(); if n.y < 0: n = -n
		var av := a if a.cross(sl).dot(n) > 0 else -a; var mid := o + s * e / 2 * 1.06 + up / 2
		g.quad(mid + tk, av * 1.04, sl * 1.06, n, rc)
		var ga := a * .955; var p0 := o + ga * e - s * .94; var p1 := o + ga * e + s * .94; var tp := o + ga * e + up
		if (p1 - p0).cross(tp - p0).dot(a * e) > 0: g.tri(p0, p1, tp, wc)
		else: g.tri(p1, p0, tp, wc)
		if b.lite: continue
		var q := b._b("plain", px, pz); q.quad(mid, -av * 1.04, sl * 1.06, -n, trim.darkened(.25)) # 처마 밑
		var eo := o + s * e * 1.06 - up * .06 + tk / 2; var ev := av * 1.04; q.quad(eo + s.normalized() * e * .01, ev if ev.cross(Vector3.UP).dot(s * e) > 0 else -ev, tk * .62, s.normalized() * e, trim) # 처마 끝 널
		var gu := eo + s.normalized() * e * .07; if ax: q.box(gu.x, gu.y - .02, gu.z, w * 1.04, .11, .12, trim.darkened(.06))
		else: q.box(gu.x, gu.y - .02, gu.z, .12, .11, d * 1.04, trim.darkened(.06))
		for f: float in [-1, 1]: # 박공 널
			var nn := a.normalized() * f; var u := sl * 1.06; var c0 := mid + a * 1.04 * f + tk * .35 + nn * .012; var v := Vector3(0, .13, 0); q.quad(c0, u if u.cross(v).dot(nn) > 0 else -u, v, nn, trim)

const NOGLASS := Color(0, 0, 0)
## 창: 유리 안에 방이 보인다. shut이면 덧창을 단다
func window(px: float, y: float, pz: float, n: Vector3, w: float, h: float, shut := NOGLASS) -> void:
	var r := Vector3.UP.cross(n); var o := Vector3(px, y, pz); b._b("pane", px, pz).quad(o + n * .03, r * w / 2, Vector3(0, h / 2, 0), n, Color(b._dr.randf(), w / 4, h / 4, 1), Vector4(0, 0, 1, 1)); var g := b._b("plain", px, pz); var fr := Color("#f2efe6"); var ax := absf(n.x) > .5
	for s: float in [-1, 1]: var c := o + n * .05 + r * s * (w / 2 + .05); g.box(c.x, y - h / 2 - .05, c.z, .1 if ax else .11, h + .1, .11 if ax else .1, fr)
	var t := o + n * .06; g.box(t.x, y + h / 2, t.z, .14 if ax else w + .3, .13, w + .3 if ax else .14, fr); g.box(t.x, y - h / 2 - .1, t.z, .2 if ax else w + .34, .1, w + .34 if ax else .2, fr)
	if shut != NOGLASS: for s: float in [-1, 1]:
		var c := o + n * .04 + r * s * (w / 2 + .1 + w * .24); g.box(c.x, y - h / 2, c.z, .06 if ax else w * .44, h, w * .44 if ax else .06, shut)
		for q in 5: var k := c + n * .035; g.box(k.x, y - h / 2 + .08 + q * h * .19, k.z, .02 if ax else w * .34, h * .12, w * .34 if ax else .02, shut.lightened(.07))
func door(px: float, y: float, pz: float, c: Color, w := 1.0) -> void: # 앞(+z)을 보는 현관문
	var g := b._b("plain", px, pz); var fr := Color("#f2efe6"); g.box(px, y, pz + .03, w, 2.1, .06, c); for e: float in [-1, 1]: g.box(px + e * (w / 2 + .07), y, pz + .05, .14, 2.2, .1, fr); 
	g.box(px, y + 2.1, pz + .05, w + .28, .16, .12, fr); for e: float in [-1, 1]: for q in 2: g.box(px + e * w * .22, y + .18 + q * .62, pz + .065, w * .3, .5, .02, c.lightened(.09))
	b._b("pane", px, pz).quad(Vector3(px, y + 1.68, pz + .08), Vector3(w * .37, 0, 0), Vector3(0, .24, 0), Vector3.BACK, Color(b._dr.randf(), w * .74 / 4, .12, 1), Vector4(0, 0, 1, 1)); g.box(px + w * .4, y + 1.0, pz + .1, .06, .06, .08, Color("#c9a85a"))
	b._b("prop", px, pz).box(px + w / 2 + .38, y + 1.75, pz + .1, .14, .26, .16, Color("#2b2c2d"))
## 집 한 채. y0 = 바닥, h = 벽 높이. 앞은 +z
func cottage(px: float, y0: float, pz: float, w: float, d: float, h: float, wc: Color, wk: int, rc: Color, rise: float, ax: bool, o := {}) -> void:
	var fz := pz + d / 2; var sk: int = o.get("rk", ROOF); hbox(px, y0 - 3.0, pz, w + .12, 3.0, d + .12, Color.WHITE, STONE); hbox(px, y0, pz, w, h, d, wc, wk); gable(px, y0 + h, pz, w + .9, d + .9, rise, ax, rc, wc, wk, sk); b.box_col(px, pz, w, d, y0 + h + 1); var two := h > 4.4; var wing: float = o.get("wing", 0.0); var wx := px + wing * (w / 2 - 2.35)
	if wing != 0.0: hbox(wx, y0 - 3.0, fz + .7, 4.62, 3.0, 1.52, Color.WHITE, STONE); hbox(wx, y0, fz + .7, 4.5, h, 1.4, wc, wk); gable(wx, y0 + h, fz - .6, 5.3, 4.9, rise * .78, false, rc, wc, o.get("gk", wk), sk); b.box_col(wx, fz + .7, 4.5, 1.4, y0 + h)
	if b.lite: return
	var tr := Color("#f0ede4"); var g := b._b("plain", px, pz); b._shade(px, pz, w, d, 1.2); b.clear_grass(px, pz + 1, w + .6, d + 2.4); var shut: Color = o.get("shut", NOGLASS)
	if wk != STONE: for e: float in [-1, 1]:
		for f: float in [-1, 1]: g.box(px + e * (w / 2 - .04), y0, pz + f * (d / 2 - .04), .2, h, .2, tr)
		g.box(px, y0 - .06, pz + e * d / 2, w + .1, .2, .08, tr); g.box(px + e * w / 2, y0 - .06, pz, .08, .2, d + .1, tr)
	var ny := 2 if two else 1; var dx: float = px - wing * 1.4 if wing != 0.0 else px; var fr := fz + (1.4 if wing != 0.0 else 0.0)
	for f in ny:
		var y := y0 + 1.55 + f * 2.8
		if wing != 0.0:
			window(wx, y, fr, Vector3.BACK, 2.0, 1.45, shut)
			if f: for e: float in [-1.0, 1.0]: window(dx + e * 1.3 - wing * .6, y, fz, Vector3.BACK, .95, 1.35, shut)
			else: window(px - wing * (w / 2 - 1.35), y, fz, Vector3.BACK, 1.3, 1.35, shut)
		else:
			var n := maxi(1, int(w / 5.2)); for q in n: for e: float in [-1, 1]: window(px + e * (1.9 + q * 2.3), y, fz, Vector3.BACK, 1.05, 1.4, shut)
			if f: window(px, y, fz, Vector3.BACK, 1.05, 1.4, shut)
		for e: float in [-1, 1]: for q: float in [-d * .24, d * .2]: if e != float(o.get("gar", 0.0)) or f: window(px + e * w / 2, y, pz + q, Vector3(e, 0, 0), 1.0, 1.35)
		for e: float in [-.32, .02, .32]: if f or e != .02: window(px + e * w, y, pz - d / 2, Vector3.FORWARD, 1.1, 1.35)
	if ax == false: window(px, y0 + h + rise * .36, fz + .02, Vector3.BACK, .8, .9)
	door(dx, y0, fz, o.get("door", Color("#6e2a24")))
	var pw: float = o.get("pw", 3.6); var pd := 2.0; hbox(dx, y0 - 3.0, fz + pd / 2, pw, 2.94, pd, Color("#a89a86"), DECK); var py := y0 + 2.55; var post := tr # 현관 마루와 지붕
	var rp := hg(dx, fz); var pc := Vector3(dx, py + .42, fz + pd / 2 + .1); rp.quad(pc, Vector3(pw / 2 + .25, 0, 0), Vector3(0, .32, -pd / 2 - .15), Vector3(0, .95, .28).normalized(), hc(rc, sk)); g.box(dx, py - .08, fz + pd - .06, pw + .1, .2, .16, tr); g.quad(pc - Vector3(0, .06, 0), Vector3(-pw / 2 - .25, 0, 0), Vector3(0, .32, -pd / 2 - .15), Vector3(0, -.95, -.28).normalized(), tr.darkened(.2)); g.box(dx, py + .02, fz + pd + .26, pw + .5, .12, .05, tr)
	for e: float in [-1, 1]:
		var bx := dx + e * (pw / 2 - .14); g.box(bx, y0 - .06, fz + pd - .14, .17, 2.6, .17, post); g.box(bx, y0 - .06, fz + pd - .14, .28, .22, .28, post); g.box(bx, py - .22, fz + pd - .14, .28, .14, .28, post)
		g.box(bx, y0 + .78, fz + pd / 2, .07, .07, pd - .2, post); for q in 7: g.box(bx, y0, fz + .2 + q * .26, .035, .8, .035, post)
		var rw := pw / 2 - .85; if rw > .3: var rx := dx + e * (pw / 2 - rw / 2 - .1); g.box(rx, y0 + .78, fz + pd - .14, rw, .07, .07, post); for q in int(rw / .2): g.box(rx - rw / 2 + .1 + q * .2, y0, fz + pd - .14, .035, .8, .035, post)
	var st: int = o.get("steps", 2); for q in st: hbox(dx, y0 - 1.6, fz + pd + .16 + q * .3, 1.5, 1.6 - .06 - (q + 1) * .17, .32, Color("#b4aa9a"), DECK)
	if float(o.get("chim", 1.0)) != 0.0: var cx: float = px + float(o.get("chim", 1.0)) * (w / 2 - 1.6); var ch := y0 + h + rise + .75; hbox(cx, y0 + h - .2, pz - d * .2, .95, ch - y0 - h, .75, Color.WHITE, BRICK); g.box(cx, ch, pz - d * .2, 1.1, .12, .9, Color("#a8a196")); g.box(cx, ch + .1, pz - d * .2, .3, .28, .3, Color("#7a4a38"))
	for e: float in [-1, 1]: g.box(px + e * (w / 2 + .1), y0, fz + .12 if wing != e else pz - d / 2 - .1, .08, h, .08, tr) # 홈통

# ---------- 주택 ----------
func house(j: int, _lw: float, ld: float) -> void:
	var gar := 1.0 if posmod(j, 2) else -1.0; var hx := -gar * 1.6; var hz := 0.0; var s := 1.0; var two := b.R() < .55; var h := 5.7 if two else 3.0; var w := 10.6; var d := minf(ld, 9.6 + b.R() * 1.4); var wc := Color(b.pick(["#ece8de", "#d6dad9", "#ddd4bf", "#c2c9ba", "#e6dcd2", "#b9c1c7", "#f0ede6", "#a9acad", "#b08478"])); var rc := Color(b.pick(["#8a7f78", "#7d8488", "#8f6f62", "#74807c"])); var ax := b.R() < .6; var road := ld / 2 + 8.0; var y0 := .62
	var wk: int = [SIDING, SIDING, SHAKE, SIDING, BRICK][posmod(hash(j * 7 + 3), 5)]; var wing := 0.0 if posmod(j, 5) == 0 else -gar; if posmod(j, 3) == 1 and b.R() < .4: wing = 0.0
	if wing != 0.0: ax = true
	var trim: Color = [NOGLASS, Color("#2f4a5c"), Color("#34483c"), Color("#4a2f2c"), Color("#2c2f33")][posmod(j, 5)]
	cottage(hx, y0, hz, w, d, h, wc, wk, rc, 2.7 if ax else 3.3, ax, {wing = wing, gar = gar, gk = SHAKE if wk == SIDING and posmod(j, 2) else wk, shut = trim if two or posmod(j, 2) else NOGLASS, door = Color(["#7a2c24", "#24405a", "#2f5a44", "#3a2c22", "#c08a2e"][posmod(j * 3, 5)]), chim = -gar, pw = 5.0 if wing == 0.0 else 3.8})
	var gx := hx + gar * 7.35; var gz := hz - .6; hbox(gx, -5.6, gz, 4.3, 6.0, 6.5, Color.WHITE, STONE); hbox(gx, .2, gz, 4.2, 2.75, 6.4, wc, wk); gable(gx, 2.95, gz, 4.9, 7.2, 1.35, false, rc, wc, wk)
	b._trees.append([hx - gar * 6.9, ld / 2 + 2.5 + b._dr.randf() * 2, 0]); if b._dr.randf() < .7: b._trees.append([hx + b._dr.randf_range(-6, 6), -ld / 2 - 4 - b._dr.randf() * 5, posmod(b._dr.randi(), 2)])
	if b.lite: return
	var g := b._b("plain", hx, hz); var fz := hz + s * d / 2; b.box_col(gx, gz, 4.2, 6.4, 3.2); var gf := gz + 3.2; var dc := Color("#ece9e0") if posmod(j, 4) else Color("#7a6250")
	g.box(gx, .2, gf + .03, 3.1, 2.25, .06, dc); for q in 4: for e in 4: g.box(gx - 1.14 + e * .76, .28 + q * .56, gf + .07, .62, .42, .03, dc.darkened(.05)) # 차고 문
	for e in 4: b._b("pane", gx, gf).quad(Vector3(gx - 1.14 + e * .76, 2.17, gf + .1), Vector3(.26, 0, 0), Vector3(0, .13, 0), Vector3.BACK, Color(b._dr.randf(), .13, .07, 0), Vector4(0, 0, 1, 1))
	for e: float in [-1, 1]: g.box(gx + e * 1.65, .2, gf + .06, .2, 2.35, .12, Color("#f0ede4")); g.box(gx + e * 2.06, .2, gf - .02, .18, 2.75, .18, Color("#f0ede4"))
	g.box(gx, 2.45, gf + .06, 3.5, .2, .14, Color("#f0ede4")); b._b("prop", gx, gf).box(gx + 1.95, 1.9, gf + .1, .14, .24, .16, Color("#2b2c2d"))
	b.clear_grass(gx, (gf + road) / 2, 3.6, road - gf); b.clear_grass(gx, gz, 4.4, 6.6)
	for e in 3: b._b("mark", 0, 0).flat(gx, .19, gf + (road - gf) * (e + .5) / 3, 3.4, (road - gf) / 3, Color("#a9a69c")) # 진입로
	var dx := hx - wing * 1.4 if wing != 0.0 else hx; for e in 3: b.clear_grass(dx, fz + 2.6 + (road - fz - 2.6) * (e + .5) / 3, 1.2, (road - fz - 2.6) / 3); b._b("mark", 0, 0).flat(dx, .19, fz + 2.6 + (road - fz - 2.6) * (e + .5) / 3, 1.2, (road - fz - 2.6) / 3, Color("#b7b2a6"))
	for e in 9: # 집 둘레 화단
		var ex := hx - w / 2 + .5 + e * (w - 1.0) / 8.0; if absf(ex - dx) < (2.7 if wing == 0.0 else 2.1): continue
		var r := .36 + b._dr.randf() * .22; b.bush(Vector3(ex, .15 + r * .8 + b.gy(ex, fz + 1.9), fz + (2.0 if wing != 0.0 and absf(ex - hx - wing * 2.95) < 2.5 else .65)), r * 1.15, Color(["#4f6b45", "#5c7549", "#435f42", "#9a6468", "#8a7aa8"][posmod(b._dr.randi(), 5)]))
	var by := -ld / 2 - 3.2; var ty := b.gy(hx, by) # 뒷마당: 탁자와 불판, 그네 또는 창고
	if posmod(j, 3) == 1: var pg := b._b("prop", hx, by); pg.box(hx + 1.0, ty + .82, by, 1.8, .06, .9, Color("#8a6a4c")); for e: float in [-.7, .7]: pg.box(hx + 1.0, ty + .5, by + e, 1.8, .05, .28, Color("#8a6a4c")); pg.box(hx + 1.0 + e, ty + .15, by, .08, .68, .8, Color("#6b523c"))
	elif posmod(j, 3) == 2: var sy := b.gy(hx + gar * 4, by - 1.5); hbox(hx + gar * 4, sy - .8, by - 1.5, 2.4, 3.0, 2.0, Color("#a9886a"), BOARD); gable(hx + gar * 4, sy + 2.2, by - 1.5, 2.9, 2.5, .7, true, rc, Color("#a9886a"), BOARD); g.box(hx + gar * 4, sy + .2, by - .48, .9, 1.8, .06, Color("#e6e0d2")); b.box_col(hx + gar * 4, by - 1.5, 2.4, 2.0, sy + 2.5)
	var my := road - 1.4; var gm := b.gy(dx + gar * 1.4, my); b._b("prop", hx, z).box(dx + gar * 1.4, .15 + gm, my, .08, 1.0, .08, Color("#6b5a44")); b._b("prop", hx, z).box(dx + gar * 1.4, 1.1 + gm, my, .22, .24, .46, Color("#c23a2e") if posmod(j, 3) else Color("#3d4a58")) # 우편함
	if b._dr.randf() < .55: b.park_spots.append({x = hx + gar * 7.35, z = ld / 2 + 2.6, yaw = 0.0})
	if posmod(j, 3) == 0: # 뒷마당 판자 울타리
		var fv := b.w2(0, -ld / 2 - 7)
		if World.sdf(fv.x, fv.y) > 9: for q in 11: var fx := -7.6 + q * 1.52; b._b("prop", 0, 0).box(fx, .15 + b.gy(fx, -ld / 2 - 7), -ld / 2 - 7, 1.4, 1.5, .06, Color("#a98a62").darkened(b._dr.randf() * .12))

# ---------- 공장 지대: 공장, 창고, 컨테이너 마당, 주유소 ----------
func works(j: int, w: float, d: float) -> void: Yard.works(self, j, w, d)
func _gas(w: float, d: float) -> void: Yard.gas(self, w, d)

## 전광판 광장 둘레의 건물에 다는 큰 화면
func screens(w: float, d: float, h: float) -> void:
	for s: int in b._sides if not b.lite else [0]:
		var n: Vector3 = b.NN[s]; var L := (d if posmod(s, 2) else w); var hh := 5 + b._dr.randf() * minf(8, h * .2); var y := 7.5 + hh; var a := L / 2 - 1.2; var o := n * ((w if posmod(s, 2) else d) / 2 + .75) + Vector3.UP * y; var r := Vector3.UP.cross(n)
		b._b("screen", 0, 0).quad(o, r * a, Vector3(0, hh, 0), n, Color(b.screen(o, n, a * 2, b._dr.randf()), .5, a / hh / 8, 1))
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
	for q in 12: b._b("plain", x, cz).box(x, .15, cz + 17 + .35 * (11.5 - q), 24, .18 * (12 - q), .35, st.darkened(.05 + .05 * (posmod(q, 2))))
	b._b("mark", 0, 0).flat(0, .2, 30, 5, 44, Color("#cdb98f"))

# ---------- 경기장 ----------
func _stad() -> void:
	var cx := 0.0; var cz := 0.0
	var g := big(cx, cz); var n := 40; var ring := func(a: float, r: float) -> Vector2: return Vector2(cx + signf(cos(a)) * pow(absf(cos(a)), .8) * r * 1.12, cz + signf(sin(a)) * pow(absf(sin(a)), .8) * r)
	var seat := [Color("#2f5f8c"), Color("#d8d4c8"), Color("#c9542f")]
	for q in n:
		var a0 := q * TAU / n; var a1 := (q + 1) * TAU / n; var gate := posmod(q, 10) == 0 or posmod(q, 10) == 9 # 네 방향의 입구
		for t in 7: # 계단식 관중석
			var r0 := 37 + t * 3.6; var r1 := r0 + 3.6; var y0 := 1.0 + t * 2.6; var A: Vector2 = ring.call(a0, r0); var B: Vector2 = ring.call(a1, r0); var C: Vector2 = ring.call(a1, r1); var D: Vector2 = ring.call(a0, r1); var y1 := y0 + 2.6; var c: Color = seat[posmod(int(q / 5.0) + int(t / 3.0), 3)].darkened(.06 * (posmod(q, 2)))
			if gate and t < 2: continue
			if b.lite: g.tri(Vector3(A.x, y0, A.y), Vector3(C.x, y1, C.y), Vector3(D.x, y1, D.y), c); g.tri(Vector3(A.x, y0, A.y), Vector3(B.x, y0, B.y), Vector3(C.x, y1, C.y), c); continue
			var aisle := posmod(q, 4) == 0; Yard.face(self, Vector3(A.x, y0, A.y), Vector3(B.x, y0, B.y), Vector3(C.x, y1, C.y), Vector3(D.x, y1, D.y), Color("#8f8b80") if aisle else c.lerp(Color("#4c5458"), .38), Yard.CONC if aisle else Yard.ROLL, .04)
		var A: Vector2 = ring.call(a0, 62.2); var B: Vector2 = ring.call(a1, 62.2); var v := (A + B) / 2; var nn := (v - Vector2(cx, cz)).normalized(); var hv := (B - A) / 2; var y := 5.5 if gate else .15
		var h3 := Vector3(hv.x, 0, hv.y); var N3 := Vector3(-hv.y, 0, hv.x).normalized(); if N3.dot(Vector3(nn.x, 0, nn.y)) < 0: N3 = -N3
		if Vector3.UP.cross(N3).dot(h3) < 0: h3 = -h3
		var yg := Yard.g(self, v.x, v.y); var wl := hv.length() * 2; var Q := func(o: Vector3, hw: Vector3, up: Vector3, nn3: Vector3, cc: Color, k: int, ag: float) -> void: var l := hw.length(); yg.quad(o, hw, up, nn3, Yard.c(self, cc, k, ag), Vector4(q * wl - l, o.y - up.y, q * wl + l, o.y + up.y))
		var V := func(h: float, off: float) -> Vector3: return Vector3(v.x, h, v.y) + N3 * off
		Q.call(V.call((y + 23) / 2, 0), h3, Vector3(0, (23 - y) / 2, 0), N3, Color("#b4afa2") if posmod(q, 2) else Color("#a8a396"), Yard.CONC, .35); Q.call(V.call(21.6, .15), h3, Vector3(0, .9, 0), N3, Color("#2a527a"), Yard.STEEL, .15)
		g.quad(Vector3(v.x, 25.5, v.y) - N3 * 5, h3 * .95, Vector3(0, -.8, 0) - N3 * -6, (Vector3.UP * 6 + N3 * .8).normalized(), Color("#a9aaa4")); g.quad(Vector3(v.x, 25.4, v.y) - N3 * 5, -h3 * .95, Vector3(0, -.8, 0) - N3 * -6, -(Vector3.UP * 6 + N3 * .8).normalized(), Color("#6f6f6a")) # 차양
		if not b.lite: # 바깥벽: 튀어나온 기둥, 층마다 난 긴 구멍, 일 층의 문과 매표소
			var pil := Vector3(A.x, 0, A.y); var hp := h3.normalized() * .45; Q.call(pil + N3 * .7 + Vector3(0, 11.5, 0), hp, Vector3(0, 11.5, 0), N3, Color("#c4bfb2"), Yard.CONC, .3)
			for f: float in [-1, 1]: var sn := hp.normalized() * f; Q.call(pil + hp * f + N3 * .2 + Vector3(0, 11.5, 0), N3 * -.5 * f, Vector3(0, 11.5, 0), sn, Color("#b4afa2"), Yard.CONC, .3)
			for t in 2: Q.call(V.call(10.2 + t * 5.0, .02), h3 * .86, Vector3(0, 1.1, 0), N3, Color("#14181b"), Yard.STEEL, .03); Q.call(V.call(8.85 + t * 5.0, .22), h3, Vector3(0, .28, 0), N3, Color("#c4bfb2"), Yard.CONC, .5); Q.call(V.call(9.9 + t * 5.0, .06), h3 * .86, Vector3(0, .05, 0), N3, Color("#8d9698"), Yard.STEEL, .3)
			if not gate: Q.call(V.call(2.1, .05), h3 * .66, Vector3(0, 1.75, 0), N3, Color(["#2a527a", "#6c7274", "#6c7274"][posmod(q, 3)]), Yard.ROLL, .4); Q.call(V.call(4.1, .12), h3 * .72, Vector3(0, .24, 0), N3, Color("#3f4649"), Yard.STEEL, .5)
		if not gate:
			for t in 4: var w: Vector2 = ring.call((a0 + a1) / 2, 42 + t * 6.3); b.circle_col(w.x, w.y, 4.6, 23)
	for a in 4: # 조명탑
		var an := a * PI / 2 + PI / 4; var p: Vector2 = ring.call(an, 66); Yard.box(self, p.x, .15, p.y, 1.2, 38, 1.2, Color("#8a9094"), Yard.STEEL, .5); Yard.box(self, p.x, 36, p.y, 8, 5, .8, Color("#5d6568"), Yard.STEEL, .3)
		for q in (0 if b.lite else 24): var lx := p.x - 3.4 + posmod(q, 6) * 1.36; for f: float in [-1, 1]: g.box(lx, 36.4 + int(q / 6.0) * 1.15, p.y + f * .45, 1.0, .8, .2, Color("#f4f1e4")); b.box_col(p.x, p.y, 1.4, 1.4, 38)
	if b.lite: big(cx, cz).flat(cx, .3, cz, 78, 70, Color("#5f8f45")); return
	b._b("grass", cx, cz).flat(cx, .2, cz, 82, 74, Color("#5f9445"), 7); var m := b._b("plain", cx, cz); var wh := Color("#f0efe6")
	for q in 13: m.flat(cx - 30 + q * 5, 0.26, cz, .16, 40, wh)
	for s: float in [-1, 1]: m.flat(cx, .26, cz + s * 20, 60, .2, wh); m.flat(cx + s * 33, .25, cz, 6, 40, Color("#c9542f")); var gg := b._b("plain", cx, cz); gg.box(cx + s * 36.4, .15, cz, .2, 3, .2, Color("#e0b23a")); gg.box(cx + s * 36.4, 3.1, cz, .2, .2, 5.6, Color("#e0b23a")); for e: float in [-2.8, 2.8]: gg.box(cx + s * 36.4, 3.1, cz + e, .2, 5, .2, Color("#e0b23a"))
	b._b("screen", cx, cz).quad(Vector3(cx, 27, cz - 57), Vector3(11, 0, 0), Vector3(0, 4.4, 0), Vector3.BACK, Color(b.screen(Vector3(cx, 27, cz - 57), Vector3.BACK, 22, .3), .5, 2.5 / 8, 1)); b._b("plain", cx, cz).box(cx, 22, cz - 57.7, 23, 9.6, 1, Color("#1a1d20"))

# ---------- 바닷가 놀이공원 ----------
const COLS := [Color("#d9543c"), Color("#e0a43a"), Color("#2f7d8c"), Color("#f0ece0"), Color("#7a4a8c")]
func _wheel() -> void:
	var fx := 0.0; var fz := 0.0; var cols := COLS
	var g := big(fx, fz); for s: float in [-1, 1]: for e: float in [-1, 1]: g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, s), Color("#e9e6dc")); g.quad(Vector3(fx + e * 7, 16, fz + s * 4), Vector3(-.7, 0, 0), Vector3(-e * 7, 16, -s * 1.6), Vector3(0, 0, -s), Color("#e9e6dc")); b.box_col(fx + e * 13, fz + s * 5.4, 2, 2, 8)
	if b.lite: for q in 24: var a := q * TAU / 24; g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(-sin(a), cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.BACK, cols[posmod(q, 5)]); g.quad(Vector3(fx + cos(a) * 27, 32 + sin(a) * 27, fz), Vector3(sin(a), -cos(a), 0) * 3.6, Vector3(cos(a), sin(a), 0) * .6, Vector3.FORWARD, cols[posmod(q, 5)])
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
		if posmod(q, 4) == 0 and p.y - gy > 2: for s: float in [-1, 1]: g.box(p.x + r.x * s * 1.1, gy - 1, p.z + r.z * s * 1.1, .24, p.y - gy + .8, .24, Color("#ece8de")); b.circle_col(p.x, p.z, .9, p.y)
	if not b.lite: var n := Node3D.new(); b.root.add_child(n); for q in 5: var mi := MeshInstance3D.new(); mi.mesh = City.shared.coach; n.add_child(mi)
	if not b.lite: b.spins.append([b.root.get_child(-1), "train", 0.0])
	var c := Vector2(World.sites.coaster[0], World.sites.coaster[1])
	for q in 9: # 매점과 게임 천막, 알전구
		var a := q * TAU / 9 + .3; var v := c + Vector2(cos(a) * 30, sin(a) * 14); if posmod(q, 3) == 2: v = c + Vector2(-72 - q * 3, -30 + q * 7)
		if World.sdf(v.x, v.y) < 8 or not World.dry(v.x, v.y): continue
		b.begin(v.x, v.y, 0 if posmod(q, 2) else PI, World.land(v.x, v.y), q + 900); _stall(COLS[posmod(q, 5)]); b.end()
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

# ---------- 헬기장 ----------
func _heli() -> void: # 둥근 콘크리트 바닥에 H, 둘레의 불, 바람 자루
	var g := big(0, 0); var n := 28; var cc := Color("#8d8f8c"); var wh := Color("#eceae0"); var ye := Color("#e0a92c")
	for q in n:
		var a := q * TAU / n; var e := (q + 1) * TAU / n; var p := Vector3(cos(a) * 8.0, 0, sin(a) * 8.0); var u := Vector3(cos(e) * 8.0, 0, sin(e) * 8.0); g.tri(Vector3.ZERO, u, p, cc); var d := Vector3(0, -1.6, 0); var m := ((p + u) / 2).normalized(); g.quad((p + u + d) / 2, (u - p) / 2, d / 2, m, cc.darkened(.3)); g.quad((p + u + d) / 2, (p - u) / 2, d / 2, m, cc.darkened(.3))
	if b.lite: return
	var k := b._b("plain", 0, 0)
	for q in n: var a := (q + .5) * TAU / n; var o := Vector3(cos(a), 0, sin(a)); k.quad(o * 7.0 + Vector3(0, .02, 0), Vector3(-o.z, 0, o.x) * .80, o * .16, Vector3.UP, ye)
	for s: float in [-1.0, 1.0]: k.flat(s * 1.55, .02, 0, .62, 5.2, wh)
	k.flat(0, .02, 0, 2.6, .62, wh)
	for q in 10: var a := q * TAU / 10; b._b("win", 0, 0).box(cos(a) * 7.7, 0, sin(a) * 7.7, .16, .10, .16, Color.WHITE)
	k.box(9.6, -1.0, 4, .10, 5.6, .10, Color("#c9c6bd")); b.circle_col(9.6, 4, .15, 5) # 바람 자루
	for q in 4: k.box(9.9 + q * .42, 4.30 - q * .07, 4, .42, .34 - q * .05, .34 - q * .05, Color("#e8641e") if posmod(q, 2) == 0 else wh)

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
		var f := [Vector3(s * .12, 4.4, -13), Vector3(s * .12, 10, -18.4), Vector3(s * .12, 10, -20.4), Vector3(s * .12, 4, -18.6)]; g.patch(f[3], f[2], f[1], f[0], bl); g.patch(f[0], f[1], f[2], f[3], bl)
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

func _arch(px: float, pz: float, dz: float, a: float, e: float, c: Color) -> void:
	var o := Vector3(px, 4, pz + dz); var G := Yard.g(self, px, pz); var q := G.p.size(); G.tri(o, o + Vector3(cos(a) * 26, sin(a) * 13, 0), o + Vector3(cos(e) * 26, sin(e) * 13, 0), Yard.c(self, c.lightened(.06), Yard.SHEET, .35)); for j in 3: G.u[q + j] = Vector2(G.p[q + j].x, -4 - G.p[q + j].y)
func _hangar() -> void:
	for t in 2:
		var x := (t - .5) * 60.0; var z := 0.0; var c := Color(["#8fa3ad", "#a9a48f"][t]); 
		var g := big(x, z); b.box_col(x, z + 4, 52, 44, 18)
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; var p := Vector3(x + cos(a0) * 26, 4 + sin(a0) * 13, z + 4); var e := Vector3(x + cos(a1) * 26, 4 + sin(a1) * 13, z + 4); var m := (a0 + a1) / 2; Yard.g(self, x, z).quad((p + e) / 2, Vector3(0, 0, -22) , (e - p) / 2, Vector3(cos(m), sin(m), 0), Yard.c(self, c, Yard.SHEET, .4), Vector4(0, 5 + q * 5, 44, 10 + q * 5))
		for q in 10: var a0 := PI * q / 10; var a1 := PI * (q + 1) / 10; _arch(x, z, -18.0, a1, a0, c); _arch(x, z, 26.0, a0, a1, c)
		Yard.box(self, x, .15, z + 4, 52, 3.85, 44, c, Yard.SHEET, .45); Yard.box(self, x, -3, z + 4, 52.3, 3.9, 44.3, Color("#8f8b80"), Yard.CONC, .5)
		for q in 6: Yard.box(self, x - 15.9 + q * 6.36, .15, z - 18.2 - (posmod(q, 2)) * .12, 6.3, 11, .3, Color("#6a7a84"), Yard.SHEET, .3, q * 7.0)
		if not b.lite: Yard.box(self, x, 11.1, z - 18.3, 40, .7, .8, Color("#4a5458"), Yard.STEEL, .4); Yard.box(self, x, .1, z - 18.4, 39, .14, .7, Color("#4a5458"), Yard.STEEL, .6)
	plane(8, -48, .6)

# ---------- 공원의 연못과 정자, 등대, 부두 ----------
func _pond() -> void:
	var pd := CylinderMesh.new(); pd.top_radius = 17; pd.bottom_radius = 17; pd.height = .2; pd.radial_segments = 36; b._add(pd, Vector3(0, .16, 0), City.water_mat)
	if b.lite: return
	b.circle_col(0, 0, 17.4, 1.2); var g := b._b("plain", 0, 0)
	for q in 30: var a := q * TAU / 30; var s := .55 + b._dr.randf() * .4; g.ball(Vector3(cos(a) * 17.2, .2, sin(a) * 17.2), Vector3(s, s * .6, s), Color("#8f8b80").darkened(b._dr.randf() * .2), 6)
	g.body([[.2, 1.6, 1.6], [1.0, .5, .5], [2.4, .4, .4], [2.5, 1.5, 1.5], [2.8, 1.6, 1.6], [3.6, .25, .25]], Color("#cfc9ba"), 2, 14)
	var px := 34.0; var y := b.gy(px, 0) # 정자
	for a: float in [-4, 4]: for s: float in [-4, 4]: g.box(px + a, y - 1, s, .6, 5.15, .6, Color("#b5442f")); b.box_col(px + a, s, .6, .6, 5)
	var rf := Color("#39534f"); g.box(px, y - 1, 0, 9.6, 1.3, 9.6, Color("#a39c8c")); g.box(px, y + 4.1, 0, 11, .5, 11, rf); g.box(px, y + 4.6, 0, 8, .9, 8, rf); g.box(px, y + 5.5, 0, 4.4, .9, 4.4, rf); g.box(px, y + 6.4, 0, 1, 1, 1, Color("#d8b25a"))

func _light() -> void: # 등대
	bigbox(0, -3, 0, 12, 5, 12, Color("#b8b2a4")); b.box_col(0, 0, 12, 12, 30)
	if b.lite: for q in 6: big(0, 0).body([[2 + q * 4, 3.4 - q * .22, 3.4 - q * .22], [6 + q * 4, 3.18 - q * .22, 3.18 - q * .22]], Color("#c9402f") if posmod(q, 2) else Color("#f0ece0"), 2, 12)
	else: var cy := CylinderMesh.new(); cy.top_radius = 2.1; cy.bottom_radius = 3.4; cy.height = 24; cy.radial_segments = 16; b._add(cy, Vector3(0, 14, 0), Geo.mat({albedo_texture = City.tex("stripe"), uv1_scale = Vector3(1, 2, 1)}), true)
	var lt := CylinderMesh.new(); lt.top_radius = 1.7; lt.bottom_radius = 1.7; lt.height = 2.6; b._add(lt, Vector3(0, 27.3, 0), Geo.mat({albedo_color = Color("#fff0b8"), shading_mode = 0}))
	var lc := CylinderMesh.new(); lc.top_radius = 0; lc.bottom_radius = 2.6; lc.height = 2.2; b._add(lc, Vector3(0, 29.7, 0), Geo.mat({albedo_color = Color("#cf4a34")}))

func _crane() -> void: # 항구 크레인
	var c := Color("#b5452c"); var K := Yard.STEEL
	for s: float in [-8, 8]:
		for a: float in [-7, 7]: Yard.box(self, a, -3, s, 1.2, 37, 1.2, c, K, .45, a); b.box_col(a, s, 1.2, 1.2, 34); Yard.box(self, a, .15, s, 2.2, 1.0, 2.0, Color("#33393b"), K, .6)
		Yard.box(self, 0, 18, s, 15, 1, 1, c, K, .4); Yard.box(self, 0, 34, s, 15, 1.2, 1.2, c, K, .4)
		if not b.lite: for f: float in [-1, 1]: Builder._rod(b._b("plain", 0, s), Vector3(-7 * f, 18.5, s), Vector3(7 * f, 34, s), .22, c.darkened(.15)); Builder._rod(b._b("plain", 0, s), Vector3(-7 * f, 1, s), Vector3(7 * f, 18, s), .2, c.darkened(.15))
	Yard.box(self, 14, 35, 0, 62, 1.8, 2.4, c, K, .35); Yard.box(self, -2, 36.8, 0, 6, 4, 5, Color("#c4bfae"), Yard.SHEET, .4); Yard.box(self, 0, 35, 0, 1.4, 16, 1.4, c, K, .4)
	if b.lite: return
	var p := b._b("plain", 0, 0); for f: float in [-16, 24, 44]: for e: float in [-.8, .8]: Builder._rod(p, Vector3(0, 50.8, e * .4), Vector3(f, 36.8, e), .09, Color("#2b3032"))
	Yard.box(self, 26, 33.6, 0, 3, 1.5, 3, Color("#c99a22"), K, .4); for f: float in [-1, 1]: for e: float in [-1, 1]: Builder._rod(p, Vector3(26 + f, 33.6, e), Vector3(26 + f, 16.8, e), .04, Color("#1c1f20"))
	Yard.box(self, 26, 16.2, 0, 2.6, .6, 9, Color("#c99a22"), K, .4); Yard.crate(self, 26, 13.4, 0, Color("#27455f"), .3)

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
