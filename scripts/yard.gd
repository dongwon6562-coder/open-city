class_name Yard
## 공장, 창고, 컨테이너 마당, 주유소. S.b는 Builder, 지역 좌표(+z가 길 쪽). 재질은 yard.gdshader

enum { SHEET, OLD, CRATE, ROLL, RUST, CONC, BRICK, STEEL }
const PAINT := ["#7e2f22", "#27455f", "#37523f", "#83867f", "#a3762b", "#b9b6aa", "#a04a26", "#3d6468", "#5a3a34"] ## 컨테이너
const SKIN := ["#8f9a9c", "#a9a28d", "#5f7885", "#8d9484", "#9b8468", "#7d3a2c"] ## 골판 벽
const NAMES := ["HOLLOWAY MACHINE CO.", "TIDEWATER COLD STORAGE", "BRANNOCK STEEL", "MERIDIAN FREIGHT", "ASHBY PAPER MILL", "PIER NINE CANNERY", "NORTHGATE TOOL & DIE", "PELHAM LUMBER", "HARBOR ROPE WORKS", "DUNMORE GLASS", "KESTREL BOILER CO.", "EASTPOINT WAREHOUSE"]
const IRON := Color("#3f4649"); const GALV := Color("#9aa1a3"); const YELLOW := Color("#c99a22")

static func g(S: Sites, px: float, pz: float) -> Geo: return S.b._b("far" if S.b.lite else "trim" if S.small else "yard", px, pz)
static func c(S: Sites, col: Color, k: int, age := .3) -> Color:
	if S.b.lite: return Color("#80604c") if k == BRICK else Color("#6e4a34") if k == RUST else col.darkened(.12)
	return Color(col.r, col.g, col.b, (k + clampf(age, .03, .97)) / 8.0)
static func box(S: Sites, x: float, y: float, z: float, w: float, h: float, d: float, col: Color, k: int, age := .3, uo := 0.0, top := true) -> void: g(S, x, z).box(x, y, z, w, h, d, c(S, col, k, age), 1.0, 1.0, uo, 0, top)
## 바깥에서 볼 때 반시계인 네 점. 높이 y0에서 잰 미터 UV를 단다
static func face(S: Sites, a: Vector3, e: Vector3, f: Vector3, h: Vector3, col: Color, k: int, age := .3, y0 := -5.0) -> void:
	var L := a.distance_to(e); var H := a.distance_to(h); g(S, a.x, a.z).face(a, e, f, h, c(S, col, k, age), [Vector2(0, 1 + y0), Vector2(L, 1 + y0), Vector2(L, 1 + y0 - H), Vector2(0, 1 + y0 - H)])
static func tri(S: Sites, a: Vector3, e: Vector3, t: Vector3, col: Color, k: int, age := .3) -> void:
	var G := g(S, a.x, a.z); var q := G.p.size(); var L := a.distance_to(e); var d := (e - a) / L; G.tri(a, e, t, c(S, col, k, age)); var f := (t - a).dot(d); G.u[q] = Vector2(0, -4); G.u[q + 1] = Vector2(f, -4 - (t - a - d * f).length()); G.u[q + 2] = Vector2(L, -4)
	for j in 3: G.t[(q + j) * 4] = d.x; G.t[(q + j) * 4 + 1] = d.y; G.t[(q + j) * 4 + 2] = d.z
## 둥근 통(굴뚝, 탱크, 배관). prof는 Geo.body와 같다
static func tube(S: Sites, prof: Array, col: Color, k: int, age := .3, seg := 14) -> void:
	var G := g(S, prof[0][3], prof[0][4]); var q := G.p.size(); G.body(prof, c(S, col, k, age), 2, seg); if S.b.lite: return
	var m := prof.size() * seg; var ox: float = prof[0][3]; var oz: float = prof[0][4]; var y0: float = prof[0][0]; var r: float = maxf(prof[0][1], prof[-1][1])
	for j in G.p.size() - q: # 둘레를 따라 잰 미터. 마지막 칸은 그림이 한 바퀴 되감기지 않게 짝수 번 접는다
		var v := G.p[q + j]; var a := atan2(v.z - oz, v.x - ox); var n := Vector3(-sin(a), 0, cos(a)); G.u[q + j] = Vector2(absf(a) * r, 1 - (v.y - y0)) if j < m else Vector2(v.x, v.z - 6); G.t[(q + j) * 4] = n.x; G.t[(q + j) * 4 + 1] = 0; G.t[(q + j) * 4 + 2] = n.z

## 컨테이너 하나. 길이 L은 z를 따라가고, rot면 x를 따라간다. y는 바닥
static func crate(S: Sites, x: float, y: float, z: float, col: Color, age: float, rot := false) -> void:
	var L := 9.0; var W := 2.6; var H := 2.7; var uo := floorf(S.b._dr.randf() * 40)
	if S.b.lite: box(S, x, y, z, L if rot else W, H, W if rot else L, col, CRATE); return
	var P := func(a: float, h: float, e: float, w: float, hh: float, d: float, cc: Color, k: int, ag: float) -> void:
		if rot: box(S, x + e, y + h, z + a, d, hh, w, cc, k, ag, uo)
		else: box(S, x + a, y + h, z + e, w, hh, d, cc, k, ag, uo)
	S.small = false; P.call(0, .06, 0, W - .06, H - .02, L - .06, col, CRATE, age); S.small = true; var fr := col.darkened(.18)
	for a: float in [-1, 1]:
		for h: float in [0, H - .13]: P.call(a * (W / 2 - .05), h, 0, .1, .13, L, fr, STEEL, age * .9)
		for e: float in [-1, 1]: P.call(a * (W / 2 - .07), 0, e * (L / 2 - .07), .14, H, .14, fr, STEEL, age * .9)
	for e: float in [-1, 1]: for h: float in [0, H - .16]: P.call(0, h, e * (L / 2 - .05), W, .16, .1, fr, STEEL, age * .9)
	# 문 쪽: 매끈한 두 짝과 잠금 막대 넷
	for a: float in [-1, 1]:
		P.call(a * .57, .18, L / 2 - .035, 1.1, H - .38, .05, col.lightened(.03), STEEL, age); for f: float in [.32, .86]: P.call(a * f, .12, L / 2 + .02, .045, H - .26, .045, GALV, STEEL, age); P.call(a * (f + (.1 if f < .5 else -.1)), 1.05, L / 2 + .02, .22, .05, .03, GALV, STEEL, age)
	P.call(.57, 1.75, L / 2 - .008, .5, .34, .01, Color("#c9c6ba"), STEEL, .1); S.small = false

static func works(S: Sites, j: int, w: float, d: float) -> void: _works(S, j, w, d); S.small = false
static func _works(S: Sites, j: int, w: float, d: float) -> void:
	var b := S.b; var k := posmod(j, 7)
	if k == 6: gas(S, w, d); return
	if k == 2 or k == 5: stack(S, w, d); return
	var saw := k in [0, 3]; var skin := BRICK if saw else (OLD if posmod(j, 5) == 0 else SHEET); var age := .18 + .6 * b.R(); var h := 7 + b.R() * 5; var col := Color("#a59a94").lerp(Color("#7d7a78"), b.R()) if saw else Color(b.pick(SKIN))
	b.box_col(0, 0, w, d, h + 1); box(S, 0, -7, 0, w + .3, 8.1 if saw else 7.9, d + .3, Color("#8f8b80"), CONC, age, 0.0); box(S, 0, .15, 0, w, h, d, col, skin, age, floorf(b.R() * 30), false)
	var tin := Color("#7b8283") if posmod(j, 3) else Color("#74645a")
	if saw: # 톱니 지붕: 유리면이 뒤를 본다
		var n := maxi(2, int(d / 7)); var st := d / n; var a := w / 2; var y := h + .15; var t := 2.5
		for q in n:
			var z0 := -d / 2 + q * st; var z1 := z0 + st; face(S, Vector3(-a, y, z1), Vector3(a, y, z1), Vector3(a, y + t, z0), Vector3(-a, y + t, z0), tin, OLD, age)
			tri(S, Vector3(a, y, z1), Vector3(a, y, z0), Vector3(a, y + t, z0), col, BRICK, age); tri(S, Vector3(-a, y, z0), Vector3(-a, y, z1), Vector3(-a, y + t, z0), col, BRICK, age)
			if b.lite: g(S, 0, z0).quad(Vector3(0, y + t / 2, z0), Vector3(-a, 0, 0), Vector3(0, t / 2, 0), Vector3.FORWARD, Color("#8a9ba2")); continue
			panes(S, Vector3(0, y + t / 2, z0), Vector3.FORWARD, w - .6, t - .5, maxi(3, int(w / 1.6)), 2); box(S, 0, y + t - .2, z0 + .1, w + .2, .22, .4, GALV, STEEL, age); box(S, 0, y - .02, z0 - .06, w + .1, .28, .3, GALV, STEEL, age)
	else: roof(S, w, d, h + .15, 2.4, w > d, tin, col, skin, age)
	if k == 0:
		var hh := 26 + b.R() * 14; var px := w / 2 - 3; var cz := -d / 4; tube(S, [[h, 2.0, 2.0, px, cz], [hh, 1.25, 1.25, px, cz]], Color("#98857c"), BRICK, .4, 16); tube(S, [[hh - .9, 1.46, 1.46, px, cz], [hh + .1, 1.5, 1.5, px, cz]], Color("#8f8b80"), CONC, .8, 16)
		if not b.lite: b.vents.append(Vector3(px, hh, cz)); for q in 5: tube(S, [[h + 4 + q * (hh - h - 6) / 5, 1.9 - q * .13, 1.9 - q * .13, px, cz], [h + 4.14 + q * (hh - h - 6) / 5, 1.9 - q * .13, 1.9 - q * .13, px, cz]], IRON, STEEL, .8, 16)
	if b.lite: return
	S.small = true; b._shade(0, 0, w, d); var fz := d / 2; var n2 := maxi(1, int(w / 9)); var fr := IRON if saw else col.darkened(.45)
	for q in n2: # 셔터 문: 문틀, 말림통, 노란 말뚝, 등
		var px := (q - (n2 - 1) / 2.0) * w / n2; var rc := Color(["#7f8a8c", "#5b6f78", "#8a7f6a", "#6f3b30"][posmod(j + q, 4)]); var up := 1.1 if posmod(j + q, 4) == 1 else 0.0
		box(S, px, .15, fz + .02, 4.7, 4.3, .08, Color("#17191a"), STEEL, .05); box(S, px, .15 + up, fz + .06, 4.5, 4.2 - up, .1, rc, ROLL, age, floorf(b._dr.randf() * 9)); for e: float in [-1, 1]: box(S, px + e * 2.38, .15, fz + .12, .2, 4.35, .26, fr, STEEL, age)
		box(S, px, 4.4, fz + .2, 5.0, .55, .44, fr, STEEL, age); box(S, px, -.2, fz + .7, 4.9, .37, 1.3, Color("#8f8b80"), CONC, .7)
		for e: float in [-1, 1]: tube(S, [[-.6 + b.gy(px, fz + .9), .09, .09, px + e * 2.75, fz + .85], [1.1 + b.gy(px, fz + .9), .09, .09, px + e * 2.75, fz + .85]], YELLOW, STEEL, .5, 8)
		b._b("prop", px, fz).box(px, 5.15, fz + .28, .34, .2, .5, Color("#24282a"))
	walls(S, j, w, d, h, n2, saw, fr, age); S.small = true
	if posmod(j, 2): # 벽에 칠한 회사 이름. 오래돼 바랬다
		var t := Label3D.new(); t.text = NAMES[posmod(j * 7 + int(w), NAMES.size())]; t.font = load("res://assets/font/BlackHanSans-Regular.ttf"); t.font_size = 96; t.pixel_size = minf(.0105, (w - 2.5) / (t.text.length() * 60.0)); t.outline_size = 0; t.shaded = true; t.double_sided = false; t.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		t.modulate = Color("#cfc8b6") if saw or col.v < .55 else Color("#2c3f4c"); t.visibility_range_end = 160; t.transform = b.F * Transform3D(Basis(), Vector3(0, h - .35 if not saw else h - .75, fz + (.3 if saw else .06))); b.root.add_child(t)
	if posmod(j, 3) == 0:
		for q in 2: # 큰 쓰레기통
			var px := -w / 2 + 3 + q * 5; var y := .15 + b.gy(px, fz + 3); var cc := Color("#35573f") if q else Color("#40535f"); box(S, px, y + .12, fz + 3.0, 2.4, 1.1, 1.5, cc, STEEL, .75, q * 5.0); b.box_col(px, fz + 3.0, 2.4, 1.6, 1.6)
			box(S, px, y + 1.2, fz + 3.0, 2.5, .09, 1.6, Color("#24282a"), STEEL, .2); for e in 4: box(S, px - .9 + e * .6, y + .2, fz + 3.76, .08, .95, .06, cc.darkened(.1), STEEL, .7)
			for e: float in [-1, 1]: box(S, px + e * 1.22, y + .7, fz + 3.0, .14, .16, 1.0, cc.darkened(.15), STEEL, .7)

## 벽에 붙은 것: 창, 기둥, 홈통, 환기구, 굵은 배관
static func walls(S: Sites, j: int, w: float, d: float, h: float, n2: int, saw: bool, fr: Color, age: float) -> void:
	var b := S.b; var a := w / 2; var e := d / 2; var top := .15 + h
	for s in 4:
		var n: Vector3 = b.NN[s]; var L := d if posmod(s, 2) else w; var r := Vector3.UP.cross(n); var o := n * (a if posmod(s, 2) else e); var m := maxi(2, roundi(L / 5.5))
		var B := func(t: float, y: float, off: float, wd: float, hh: float, dp: float, cc: Color, k: int, ag: float) -> void: var v := o + r * t + n * off; box(S, v.x, y, v.z, dp if posmod(s, 2) else wd, hh, wd if posmod(s, 2) else dp, cc, k, ag, t)
		if saw: # 벽돌 기둥 사이마다 높은 쇠창
			S.small = false
			for q in m + 1:
				var t := (float(q) / m - .5) * (L - .7); var hit := false
				if s == 0: for i in n2: hit = hit or absf(t - (i - (n2 - 1) / 2.0) * w / n2) < 2.9
				B.call(t, 5.0 if hit else .15, .11, .7, h - (4.85 if hit else 0.0), .22, Color("#98908a"), BRICK, age)
			B.call(0, top - .5, .16, L + .5, .55, .34, Color("#8f8b80"), CONC, .8); S.small = true
			for q in m:
				var t := ((q + .5) / m - .5) * (L - .7); var cell := (L - .7) / m; var hi := h - 5.6 if s == 0 else h - 2.6; var y := top - .9 - hi / 2
				if hi < .9: continue
				panes(S, o + r * t + Vector3.UP * y, n, minf(cell - 1.5, 3.6), hi, 4, maxi(2, roundi(hi / .8))); B.call(t, y - hi / 2 - .16, .08, minf(cell - 1.3, 3.8), .16, .2, Color("#8f8b80"), CONC, .8)
		else: # 골판 벽: 모서리 덮개, 처마 홈통, 높은 띠창
			for f: float in [-1, 1]: B.call(f * (L / 2 - .09), .85, .03, .26, h - .7, .12, fr, STEEL, age)
			B.call(0, .82, .05, L + .1, .12, .12, fr, STEEL, age)
			for q in m: if posmod(q + j + s, 3) and (s or h > 7.4): panes(S, o + r * ((q + .5) / m - .5) * L + Vector3.UP * (top - 1.35), n, L / m - .9, 1.0, 4, 1)
		if s and s != 2 and h > 6: # 옆벽: 환기구와 지붕으로 올라가는 굵은 배관
			var t := L * (.18 if posmod(j + s, 2) else -.22); B.call(t, 2.2, .1, 1.3, 1.3, .2, GALV, STEEL, age); B.call(t, 2.3, .24, 1.1, 1.1, .1, Color("#2a2e30"), ROLL, .1)
			var t2 := t + 2.4; S.small = false; B.call(t2, 1.2, .45, .7, h + 1.0, .7, GALV, STEEL, age + .15); S.small = true; for q in 4: B.call(t2, 1.3 + q * h / 4, .45, .8, .09, .8, GALV.darkened(.15), STEEL, age); B.call(t2, top + 1.0, -.3, .7, .7, 2.2, GALV, STEEL, age)
		for f: float in ([-1.0, 1.0] if posmod(s, 2) == 0 else []): B.call(f * (L / 2 - .5), .2, .16, .13, h - .1, .13, fr.lightened(.12), STEEL, age + .1)
	# 사람이 드나드는 문
	if w > 13: var px := -a + 1.6; box(S, px, .15, e + .1, 1.25, 2.35, .16, fr, STEEL, age); box(S, px, .15, e + .15, 1.0, 2.2, .1, Color("#55636a"), STEEL, .4); box(S, px, 2.7, e + .5, 1.7, .08, 1.0, fr, STEEL, age); b._b("prop", px, e).box(px + .36, 1.1, e + .23, .12, .05, .08, Color("#c9ccca"))

## 쇠 창살로 잘게 나뉜 유리창
static func panes(S: Sites, o: Vector3, n: Vector3, w: float, h: float, nx: int, ny: int) -> void:
	var r := Vector3.UP.cross(n); S.b._b("pane", o.x, o.z).quad(o + n * .03, r * w / 2, Vector3(0, h / 2, 0), n, Color(S.b._dr.randf(), w / 4, h / 4, 1), Vector4(0, 0, 1, 1)); var G := g(S, o.x, o.z); var cc := c(S, Color("#363d3e"), STEEL, .35); var uv := Vector4(0, 5, 1, 6)
	for q in nx + 1: G.quad(o + n * .055 + r * w * (float(q) / nx - .5), r * (.06 if q in [0, nx] else .022), Vector3(0, h / 2, 0), n, cc, uv)
	for q in ny + 1: G.quad(o + n * .056 + Vector3.UP * h * (float(q) / ny - .5), r * w / 2, Vector3(0, .06 if q in [0, ny] else .022, 0), n, cc, uv)

## 골함석 박공지붕과 용마루 환기통
static func roof(S: Sites, w: float, d: float, y: float, h: float, ax: bool, tin: Color, wall: Color, wk: int, age: float) -> void:
	var W := (w if ax else d) / 2; var D := (d if ax else w) / 2; var P := func(u: float, yy: float, v: float) -> Vector3: return Vector3(u, y + yy, v) if ax else Vector3(v, y + yy, -u)
	var o := .45; var dy := h / D * o
	for s: float in [1.0, -1.0]:
		face(S, P.call(-s * (W + o), -dy + .12, s * (D + o)), P.call(s * (W + o), -dy + .12, s * (D + o)), P.call(s * (W + o), h + .12, 0), P.call(-s * (W + o), h + .12, 0), tin, OLD if wk == OLD else SHEET, age)
		tri(S, P.call(s * W, 0, s * D), P.call(s * W, 0, -s * D), P.call(s * W, h, 0), wall, wk, age)
		if S.b.lite: continue
		face(S, P.call(s * (W + o), -dy, s * (D + o)), P.call(-s * (W + o), -dy, s * (D + o)), P.call(-s * (W + o), h, 0), P.call(s * (W + o), h, 0), GALV.darkened(.3), STEEL, .2) # 밑면
		var e: Vector3 = P.call(0, -dy, s * (D + o + .06)); box(S, e.x, e.y - .05, e.z, (W + o) * 2 if ax else .16, .17, .16 if ax else (W + o) * 2, GALV.darkened(.1), STEEL, age + .1)
		for f: float in [-1, 1]: # 박공 끝막이
			var p0: Vector3 = P.call(s * (W + o), -dy, f * (D + o)); var p1: Vector3 = P.call(s * (W + o), h, 0); var nn: Vector3 = P.call(s, -y, 0); var v := Vector3(0, .14, 0); var u := (p1 - p0) / 2; g(S, p0.x, p0.z).quad((p0 + p1) / 2 + nn * .02, u if u.cross(v).dot(nn) > 0 else -u, v, nn, c(S, GALV.darkened(.1), STEEL, age), Vector4(0, 5, u.length() * 2, 5.3))
	if S.b.lite: return
	S.small = true; var n := maxi(1, int(W * 2 / 7))
	for q in n: var p: Vector3 = P.call((q + .5) / n * W * 2 - W, h - .15, 0); box(S, p.x, p.y, p.z, 1.9 if ax else 1.0, .75, 1.0 if ax else 1.9, GALV, STEEL, age); box(S, p.x, p.y + .75, p.z, 2.2 if ax else 1.4, .1, 1.4 if ax else 2.2, GALV.darkened(.15), STEEL, age)

## 컨테이너 마당
static func stack(S: Sites, w: float, d: float) -> void:
	var b := S.b
	for a in int(w / 3.6): for e in 2:
		var px := -w / 2 + 2 + a * 3.6; var pz := (e - .5) * minf(d - 9, 13.0); var n := posmod(b._rng.randi(), 4); var gh := b.gy(px, pz)
		if n == 0 or absf(gh) > 2.5: continue
		for q in n: var cc := Color(b.pick(PAINT)); var age := b.R(); crate(S, px, .15 + gh + q * 2.7, pz, cc, .12 + age * age * .7)
		b.box_col(px, pz, 2.6, 9, gh + n * 2.7); if not b.lite: b._shade(px, pz, 2.6, 9, 1.2, .17 + gh, .5)

static func gas(S: Sites, w: float, d: float) -> void: _gas(S, w, d); S.small = false
static func _gas(S: Sites, w: float, d: float) -> void:
	var b := S.b; var red := Color("#a8281f"); var wh := Color("#cbc8bd"); var cw := minf(w, 17); var bw := minf(w, 14); var bz := -d / 2 + 2.5; var fz := bz + 2.5
	box(S, 0, 4.6, 2, cw, .9, 10, wh, STEEL, .12); box(S, 0, 4.72, 2, cw + .16, .42, 10.16, red, STEEL, .15, 0, false); box(S, 0, -7, bz, bw + .2, 7.5, 5.2, Color("#8f8b80"), CONC, .5); box(S, 0, .3, bz, bw, 3.5, 5, Color("#c2bdae"), BRICK if posmod(int(w), 2) else SHEET, .15); box(S, 0, 3.3, bz, bw + .3, .75, 5.3, red, STEEL, .2)
	b.box_col(0, bz, bw, 5, 4); if b.lite: return
	S.small = true; b._shade(0, bz, bw, 5); S.small = false; g(S, 0, 2).quad(Vector3(0, 4.6, 2), Vector3(cw / 2, 0, 0), Vector3(0, 0, 5), Vector3.DOWN, c(S, wh, STEEL, .1), Vector4(0, 5, cw, 15)); S.small = true
	for e: float in [-5.5, 5.5]: box(S, e, -1, 2, .4, 5.7, .4, wh, STEEL, .35, e); box(S, e, -1, 2, .56, 1.9, .56, red, STEEL, .3); b.box_col(e, 2, .5, .5, 4.5)
	for e: float in [-3.0, 3.0]:
		var gh := b.gy(e, 2); box(S, e, .02 + gh, 2, 1.4, .28, 4.6, Color("#98948a"), CONC, .6); for f: float in [-1, 1]: tube(S, [[gh, .08, .08, e, 2 + f * 2.15], [1.15 + gh, .08, .08, e, 2 + f * 2.15]], YELLOW, STEEL, .3, 8)
		for f: float in [-1, 1]: # 주유기: 몸통, 화면, 걸린 총과 호스
			var pz := 2 + f * 1.1; var y := .3 + gh; box(S, e, y, pz, .62, 1.75, .95, wh, STEEL, .2); box(S, e, y, pz, .66, .42, .99, Color("#33383a"), STEEL, .3); box(S, e, y + 1.75, pz, .72, .36, 1.05, red, STEEL, .1); b.box_col(e, pz, .8, 1.0, 2.1); var p := b._b("prop", e, pz)
			for s: float in [-1, 1]:
				p.box(e + s * .315, y + 1.2, pz, .02, .34, .5, Color("#0f1518")); p.box(e + s * .325, y + 1.32, pz, .02, .13, .32, Color("#9fb7a8")); p.box(e + s * .34, y + .72, pz + .24, .07, .32, .11, Color("#1f6b3a")); p.box(e + s * .34, y + .72, pz - .24, .07, .32, .11, Color("#1c1e20"))
				for v: float in [-.24, .24]: Builder._rod(p, Vector3(e + s * .37, y + .75, pz + v), Vector3(e + s * .42, y + .28, pz + v * .7), .018, Color("#141617")); Builder._rod(p, Vector3(e + s * .42, y + .28, pz + v * .7), Vector3(e + s * .35, y + 1.6, pz + v * .3), .018, Color("#141617"))
	b._b("win", 0, 0).quad(Vector3(0, 4.55, 2), Vector3(6, 0, 0), Vector3(0, 0, 3.4), Vector3.DOWN, Color.WHITE, Vector4(.75, .5, .75, .5))
	for s: float in [-1, 1]: b.fronts.append([b.w2(-6, 2), b.w2(6, 2), b.w2(0, s) - b.w2(0, 0), Lamps.rgb(Color("#ffe2b4"), 2.4)]) # 지붕 불빛이 바닥을 비춘다
	panes(S, Vector3(-3, 1.85, fz), Vector3.BACK, 5.6, 2.2, 4, 1); panes(S, Vector3(4.0, 1.85, fz), Vector3.BACK, 3.0, 2.2, 2, 1); box(S, 1.25, .15, fz + .04, 1.3, 2.75, .1, Color("#4a5356"), STEEL, .1); b._b("pane", 0, 0).quad(Vector3(1.25, 1.5, fz + .1), Vector3(.52, 0, 0), Vector3(0, 1.2, 0), Vector3.BACK, Color(.4, .26, .6, 1), Vector4(0, 0, 1, 1))
	box(S, -bw / 2 + .9, .15, fz + .5, 1.5, 1.35, .8, Color("#b9b6ab"), STEEL, .3); b._b("prop", 0, 0).box(-bw / 2 + .9, .3, fz + .91, 1.3, 1.0, .02, Color("#39525e")); tube(S, [[.15, .3, .3, bw / 2 - .7, fz + .55], [1.0, .28, .28, bw / 2 - .7, fz + .55]], Color("#4f5a52"), STEEL, .5, 10)
	for q in 2: var x := -bw * .2 + q * bw * .4; box(S, x, 4.05, bz, 1.5, .95, 1.2, GALV, STEEL, .45); box(S, x, 4.15, bz + .62, 1.2, .7, .05, Color("#2a2e30"), ROLL, .1)
