class_name Rural
## 시골의 이름난 곳에 서 있는 것들. S.b는 Builder, 좌표는 그 자리의 지역 좌표(+z가 길 쪽)이고 높이는 땅을 따라간다

const WOOD := Color("#8a6547"); const PLANK := Color("#a98660"); const DARK := Color("#4d3b2c"); const STEEL := Color("#8c9498"); const CONC := Color("#b3afa4")

static func build(S: Sites, n: String) -> void:
	match n:
		"블랙손 전망대": _view(S)
		"캠핑장": _camp(S)
		"낚시터": _boats(S)
		"제재소": _mill(S)
		"휴게소": _rest(S)
		"경비행장": _field(S)
		"이글 등대", "남쪽 등대": _lamp(S)
		"채석장": _quarry(S)
		"댐": _dam(S)
		"스키장": _ski(S)
		"풍력 발전소": _wind(S)
		"온천": _spring(S)

## 땅 위에 놓은 상자. 멀리서도 보여야 하는 큰 것은 far = true
static func put(S: Sites, x: float, y: float, z: float, w: float, h: float, d: float, c: Color, solid := false, far := false) -> void:
	var g := S.b.gy(x, z); var G := S.big(x, z) if far else S.b._b("plain", x, z)
	G.box(x, y + g, z, w, h, d, c); if solid: S.b.box_col(x, z, w, d, g + y + h)
static func pole(S: Sites, x: float, z: float, y0: float, y1: float, r0: float, r1: float, c: Color, far := false) -> void:
	var g := S.b.gy(x, z); var G := S.big(x, z) if far else S.b._b("plain", x, z); G.body([[y0 + g, r0, r0, x, z], [y1 + g, r1, r1, x, z]], c, 2, 8)
static func tri_house(S: Sites, x: float, z: float, w: float, d: float, h: float, wall: Color, roof: Color, rise := 2.4) -> void: # 나무집
	var g := S.b.gy(x, z); S.big(x, z).box(x, g - 3, z, w, h + 3, d, wall); S.gable(x, g + h, z, w + 1.2, d + 1.2, rise, w > d, roof, wall); S.b.box_col(x, z, w, d, g + h + 1)
	if S.b.lite: return
	S.b._b("plain", x, z).box(x, g + .1, z + d / 2 + .04, 1.2, 2.2, .1, DARK); var n := maxi(1, int(w / 6))
	for q in n: for s: float in [-1, 1]: S.window(x + s * (1.8 + q * 2.6), g + 1.7, z + d / 2, Vector3.BACK, 1.3, 1.2)

static func _table(S: Sites, x: float, z: float) -> void: put(S, x, .7, z, 1.8, .08, .8, PLANK); put(S, x, .1, z, .12, .6, .6, DARK); for s: float in [-.75, .75]: put(S, x, .42, z + s, 1.8, .06, .3, PLANK); put(S, x, .1, z + s, .1, .32, .2, DARK)
static func _logs(S: Sites, x: float, z: float, L: float, n: int, c := WOOD) -> void: # 쌓아 둔 통나무
	var g := S.b.gy(x, z); var G := S.big(x, z); var q := n; var y := g + .45
	while q > 0:
		for i in q:
			var px := x + (i - (q - 1) / 2.0) * .92; var k := c.darkened(.06 * ((i * 7 + q * 3) % 4))
			for s in 8: var a0 := s * TAU / 8; var a1 := (s + 1) * TAU / 8; var p0 := Vector3(px + cos(a0) * .45, y + sin(a0) * .45, z); var p1 := Vector3(px + cos(a1) * .45, y + sin(a1) * .45, z); var m := (a0 + a1) / 2; G.quad((p0 + p1) / 2, Vector3(0, 0, -L / 2), (p1 - p0) / 2, Vector3(cos(m), sin(m), 0), k)
			for e: float in [-1, 1]: G.box(px, y - .3, z + e * L / 2, .6, .6, .06, Color("#d9b98a"))
		q -= 1; y += .8
	S.b.box_col(x, z, n * .92, L, g + 2.6)

static func pier(S: Sites, p: Dictionary) -> void:
	var g := S.b._b("plain", 0, 0); var L: float = p.L
	for q in int(L / .5): g.box(0, .02 + .012 * (q % 3), .25 + q * .5, 3.0, .1, .46, PLANK.darkened(.05 * ((q * 5) % 4)))
	for q in int(L / 4) + 1:
		for s: float in [-1.4, 1.4]: g.box(s, -7, minf(q * 4.0, L - .2), .22, 8.1 if q % 2 else 7.2, .22, DARK)
	for s: float in [-1.4, 1.4]: g.box(s, .95, L / 2, .08, .08, L, WOOD)
	g.box(0, .95, L - .15, 2.8, .08, .08, WOOD); g.box(.95, .12, L - 2.2, .6, .5, .45, Color("#c9453a")); g.box(.95, .62, L - 2.2, .62, .06, .47, Color("#efece2")); g.box(-1.05, .12, L - 1.6, .34, .36, .34, Color("#4f8f9a"))
	g.box(-1.9, -.4, 0, .12, 2.9, .12, DARK); g.box(-1.9, 1.5, .07, 1.5, .8, .06, Color("#2f5d62"))
	var t := Label3D.new(); t.text = "MARINA" if p.has("shop") else "FISHING PIER"; t.font = load("res://assets/font/BlackHanSans-Regular.ttf"); t.font_size = 40; t.pixel_size = .005; t.width = 280; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.transform = S.b.F * Transform3D(Basis(Vector3.UP, PI), Vector3(-1.9, 1.9, -.02)); S.b.root.add_child(t)
	var gx := 4.6; var bz := L - 6 # 묶어 둔 나룻배
	g.body([[-1.35, .45, 1.5, gx, bz], [-1.0, .7, 2.1, gx, bz], [-.65, .78, 2.3, gx, bz]], Color("#3f7f8f"), 2.2, 14)
	g.box(gx, -.68, bz - .7, 1.3, .06, .3, PLANK); g.box(gx, -.68, bz + .6, 1.3, .06, .3, PLANK)

static func _view(S: Sites) -> void: # 전망대: 나무 데크와 망원경
	for q in 24: put(S, -5.75 + q * .5, -1.2, 0, .47, 1.5, 9, PLANK.darkened(.05 * (q % 3)), false, q == 0)
	S.b.box_col(0, 0, 12, 9, S.b.gy(0, 0) + .3)
	for s in 13: put(S, -6 + s, .3, -4.4, .1, 1.05, .1, DARK)
	put(S, 0, 1.3, -4.4, 12.1, .1, .14, WOOD); S.b.box_col(0, -4.4, 12, .2, S.b.gy(0, -4.4) + 1.4)
	for s: float in [-3, 3]: pole(S, s, -3.6, .3, 1.35, .09, .07, STEEL); put(S, s, 1.35, -3.7, .22, .24, .6, Color("#2f6f8f"))
	S.bench(0, 1.5, Vector2(0, -1)); tri_house(S, 8.8, 1, 4, 5, 2.6, WOOD, Color("#3f5a4c"), 1.4)

static func _tent(S: Sites, x: float, z: float, c: Color) -> void:
	var y := S.b.gy(x, z); var G := S.big(x, z); var a := 1.5; var h := 1.75; var L := 1.7; var t0 := Vector3(x, y + h, z - L); var t1 := Vector3(x, y + h, z + L)
	for s: float in [-1, 1]:
		var p0 := Vector3(x + s * a, y - .05, z - L); var p1 := Vector3(x + s * a, y - .05, z + L); var k := c.darkened(.12 if s > 0 else 0.0)
		if s > 0: G.tri(t0, t1, p1, k); G.tri(t0, p1, p0, k)
		else: G.tri(t1, t0, p0, k); G.tri(t1, p0, p1, k)
	var l0 := Vector3(x - a, y - .05, z - L); var r0 := Vector3(x + a, y - .05, z - L); G.tri(l0, t0, r0, c.darkened(.25)); G.tri(r0, t0, l0, c.darkened(.25)); var l1 := Vector3(x - a, y - .05, z + L); var r1 := Vector3(x + a, y - .05, z + L); G.tri(l1, r1, t1, c.lightened(.12)); G.tri(r1, l1, t1, c.lightened(.12))
	S.b.box_col(x, z, a * 1.7, L * 2, y + 1.3)
static func _camp(S: Sites) -> void:
	for q in 6: var v := Vector2.from_angle(.5 + q * PI / 5.5 + PI) * (11 + q % 2 * 4); _tent(S, v.x, v.y, Color(["#d9783a", "#3f7f8f", "#c9a23a", "#5f8a4f", "#b84f45", "#4f6fa0"][q]))
	if not S.b.lite:
		var y := S.b.gy(0, 0); for q in 12: var a := q * TAU / 12; S.b._b("plain", 0, 0).ball(Vector3(cos(a) * 1.05, y + .12, sin(a) * 1.05), Vector3(.26, .2, .24), Color("#7f7b72").darkened(.05 * (q % 3)), 6)
		for q in 3: var a := q * TAU / 3 + .4; S.b._b("plain", 0, 0).box(cos(a) * .25, y + .1, sin(a) * .25, .8 if q else .16, .16, .16 if q else .8, DARK)
		for q in 4: var a := q * TAU / 4 + .4; var ax := q % 2 == 0; put(S, cos(a) * 3.1, .05, sin(a) * 3.1, .5 if ax else 2.0, .42, 2.0 if ax else .5, WOOD, true)
		for s: float in [-1, 1]: _table(S, s * 8, 7)
	tri_house(S, 0, 15, 7, 5, 2.8, Color("#7d5a3f"), Color("#40594a"), 1.8)
	put(S, -13, .5, 10, 6.2, 2.4, 2.3, Color("#efe9da"), true, true); put(S, -13, 1.2, 11.16, 6.24, .35, .04, Color("#d9783a")); for s: float in [-1.8, 1.8]: put(S, -13 + s, 0, 10, .7, .6, 2.36, Color("#25282a"))

static func _boats(S: Sites) -> void:
	tri_house(S, 0, 0, 7, 5.5, 2.8, Color("#4f7f86"), Color("#7a3f35"), 1.8); if S.b.lite: return
	for q in 3: var x := -7.0 - q * 2.2; var g := S.b.gy(x, 0); S.b._b("plain", x, 0).body([[g + .05, .45, 1.5, x, 0], [g + .4, .7, 2.1, x, 0], [g + .75, .78, 2.3, x, 0]], Color(["#c9453a", "#e0b03a", "#3f7f8f"][q]), 2.2, 14); S.b.box_col(x, 0, 1.5, 4.2, g + .8)
	for q in 5: pole(S, 4.4 + q * .3, 3.0, .1, 2.6, .025, .015, Color("#c9a04a"))
	_table(S, 7, 1)

static func _mill(S: Sites) -> void: # 제재소
	var g := S.b.gy(0, -10); S.big(0, -10).box(0, g + 6, -10, 30, .5, 14, Color("#6f7a70")); for x: float in [-14, -5, 5, 14]: for z: float in [-16, -4]: put(S, x, -1, z, .5, 7.2, .5, WOOD, true, true)
	S.gable(0, g + 6.5, -10, 31, 15, 2.6, true, Color("#5f6b66"), WOOD); put(S, 0, 0, -10, 18, 1.1, 1.6, STEEL, true, true); put(S, 2, 1.1, -10, .12, 1.5, 1.5, Color("#c9ced0")); put(S, -9, 0, -13, 4, 3.4, 4, Color("#c9a03a"), true, true)
	for q in 3: _logs(S, -18 + q * 8.5, 9, 9.0, 6 - q)
	for q in 5: for k in 3 + q % 2: put(S, 8 + q * 3.2, k * .75, 4, 2.6, .62, 4.4, Color("#d8b888").darkened(.05 * ((q + k) % 3)), k == 0, true)
	var h := S.b.gy(20, -8); S.big(20, -8).body([[h - 1, 6, 6, 20, -8], [h + 1.6, 3.6, 3.6, 20, -8], [h + 3.6, .3, .3, 20, -8]], Color("#cfae7c"), 2, 12); S.b.circle_col(20, -8, 4, h + 1.6)

static func _rest(S: Sites) -> void:
	S._gas(17, 16); tri_house(S, 18, -4, 12, 8, 3.4, Color("#c9d3cf"), Color("#a8433a"), 1.8)
	put(S, 18, 3.5, .3, 9, 1.1, .2, Color("#2f6f8f"), false, true); pole(S, -13, 6, -1, 12, .35, .3, STEEL, true); put(S, -13, 9, 6, 5, 3, .5, Color("#c9372c"), false, true); put(S, -13, 9.8, 6.3, 4.2, 1.2, .1, Color("#f4efe2"))
	if not S.b.lite: for q in 3: _table(S, 13 + q * 5, 6); 
	for q in 4: S.b.park_spots.append({x = 10.0 + q * 3.4, z = 11.0, yaw = 0.0})

static func small_plane(S: Sites, x: float, z: float, c: Color) -> void:
	var g := S.b.gy(x, z) + 1.35; var G := S.big(x, z); var w := Color("#f1eee4")
	G.box(x, g - .5, z, 1.1, 1.15, 3.2, w); G.box(x, g - .3, z - 2.9, .55, .7, 2.8, w); G.box(x, g - .45, z + 1.9, .95, .85, .9, c); G.box(x, g + .72, z + .3, 10.4, .14, 1.5, c); G.box(x, g + .1, z - 4.0, 3.4, .1, .9, c); G.box(x, g + .1, z - 4.0, .1, 1.5, 1.0, c); G.box(x, g + .2, z + 1.35, 1.0, .5, .12, Color("#33505c")); G.box(x, g - .1, z + 2.4, 1.9, .14, .06, Color("#25282a"))
	for s: float in [-1.0, 1.0]: G.box(x + s, g - 1.35, z + .4, .16, .5, .5, Color("#25282a")); G.box(x + s * .8, g - .95, z + .4, .1, .6, .1, STEEL)
	S.b.box_col(x, z - .8, 1.3, 6.6, g + .8)
static func _field(S: Sites) -> void:
	for t in 2:
		var x := -26.0 + t * 24; var g := S.b.gy(x, -14); var G := S.big(x, -14); var c := Color(["#8fa3ad", "#b0a184"][t]); S.b.box_col(x, -14, 19, 15, g + 7)
		G.box(x, g - 2, -14, 19, 5, 15, c)
		for q in 8: var a0 := PI * q / 8; var a1 := PI * (q + 1) / 8; var p := Vector3(x + cos(a0) * 9.5, g + 3 + sin(a0) * 4.5, -14); var e := Vector3(x + cos(a1) * 9.5, g + 3 + sin(a1) * 4.5, -14); var m := (a0 + a1) / 2; G.quad((p + e) / 2, Vector3(0, 0, -7.6), (e - p) / 2, Vector3(cos(m), sin(m), 0), c.darkened(.05 * (q % 2))); G.tri(Vector3(x, g + 3, -6.5), p + Vector3(0, 0, 7.5), e + Vector3(0, 0, 7.5), c.lightened(.1)); G.tri(Vector3(x, g + 3, -21.5), e - Vector3(0, 0, 7.5), p - Vector3(0, 0, 7.5), c.lightened(.1))
		G.box(x, g + .05, -6.42, 14, 5.2, .15, Color("#5e6e78"))
	for q in 3: small_plane(S, 12 + q * 13, -6 - q % 2 * 9, Color(["#c9372c", "#2f6f8f", "#e0a43a"][q]))
	pole(S, 4, 8, 0, 7, .1, .07, STEEL); put(S, 5.4, 6.3, 8, 2.6, .6, .6, Color("#e8762e")); tri_house(S, -34, 6, 6, 6, 5.4, Color("#e6e2d6"), Color("#8f3f35"), 1.2)

static func _lamp(S: Sites) -> void: S._light(); tri_house(S, 10.5, 2, 7, 6, 3, Color("#efece2"), Color("#a8433a"), 2); if not S.b.lite: for q in 9: put(S, -12 + q * 3, 0, 9.5, .12, 1.1, .12, Color("#efece2")); put(S, -12 + q * 3, .8, 9.5, 3, .09, .06, Color("#efece2"))

static func truck(S: Sites, x: float, z: float, c: Color) -> void: # 큰 덤프트럭
	var g := S.b.gy(x, z); var G := S.big(x, z); var dk := Color("#2a2d2f"); G.box(x, g + 1.0, z, 2.4, .5, 7.4, dk); S.b.box_col(x, z, 3.4, 7.8, g + 3.4)
	for a: float in [-2.6, -1.1, 2.4]: for s: float in [-1.35, 1.35]:
		var o := Vector3(x + s, g + .8, z + a); for q in 10: var a0 := q * TAU / 10; var a1 := (q + 1) * TAU / 10; var m := (a0 + a1) / 2; var p0 := o + Vector3(0, cos(a0), sin(a0)) * .8; var p1 := o + Vector3(0, cos(a1), sin(a1)) * .8; G.quad((p0 + p1) / 2, Vector3(-.35, 0, 0), (p1 - p0) / 2, Vector3(0, cos(m), sin(m)), dk); var f := Vector3(signf(s) * .35, 0, 0); G.tri(o + f, (p0 if s > 0 else p1) + f, (p1 if s > 0 else p0) + f, Color("#6d7275"))
	for s: float in [-1, 1]: G.box(x + s * 1.6, g + 1.6, z - 1.3, .14, 1.7, 4.9, c.darkened(.08))
	G.box(x, g + 1.5, z - 1.3, 3.2, .3, 4.9, c.darkened(.2)); G.box(x, g + 1.6, z - 3.7, 3.2, 1.9, .14, c); G.box(x, g + 1.6, z + 1.1, 3.2, 2.0, .14, c); G.box(x, g + 1.8, z - 1.3, 3.0, 1.1, 4.7, Color("#a98a6c")); G.box(x, g + 3.5, z + 1.9, 3.0, .12, 1.8, c)
	G.box(x, g + 1.2, z + 2.6, 2.6, 2.2, 2.0, c); G.box(x, g + 2.3, z + 3.61, 2.2, .85, .04, Color("#31484f")); for s: float in [-1.31, 1.31]: G.box(x + s, g + 2.3, z + 2.7, .04, .85, 1.3, Color("#31484f"))
	G.box(x, g + .7, z + 3.7, 2.8, .5, .2, dk); for s: float in [-1, 1]: G.box(x + s, g + 1.35, z + 3.62, .4, .25, .06, Color("#fff2c8"))
static func _heap(S: Sites, x: float, z: float, r: float, c: Color) -> void:
	var g := S.b.gy(x, z); var G := S.big(x, z); var top := Vector3(x, g + r * .62, z); var n := 18
	for q in n:
		var f := func(i: int, k: float) -> Vector3: var a := (i % n) * TAU / n; var w := r * k * (1 + .13 * sin(a * 3 + x) + .08 * sin(a * 7 + z)); return Vector3(x + cos(a) * w, g + r * .62 * (1 - k) * (1 + .1 * sin(a * 5)) - (.6 if k >= 1 else 0.0), z + sin(a) * w)
		var a: Vector3 = f.call(q, .5); var e: Vector3 = f.call(q + 1, .5); var a2: Vector3 = f.call(q, 1.0); var e2: Vector3 = f.call(q + 1, 1.0); var k := c.darkened(.05 * (q % 3)); G.tri(top, e, a, k.lightened(.05)); G.tri(a, e, e2, k); G.tri(a, e2, a2, k)
	S.b.circle_col(x, z, r * .7, g + r * .35)
static func _quarry(S: Sites) -> void:
	for q in 4: _heap(S, [-20, -6, 12, 25][q], [-14, -21, -17, -6][q], [9.0, 7.0, 10.0, 6.0][q], Color(["#a8745a", "#b99a80", "#9a6650", "#c2a68c"][q]))
	var c := Color("#d9a032"); var g := S.b.gy(0, 2); var G := S.big(0, 0) # 돌 깨는 기계: 다리, 깔때기, 벨트 두 줄
	for x: float in [-2.6, 2.6]: for z: float in [0, 4]: put(S, x, -1, z, .4, 6.4, .4, STEEL, true, true)
	G.body([[g + 3.0, 1.2, 1.2, 0, 2], [g + 6.6, 3.4, 3.4, 0, 2], [g + 7.0, 3.4, 3.4, 0, 2]], c, 8, 12); G.box(0, g + 1.2, 2, 3.2, 2.2, 2.8, Color("#5e6e78")); G.box(0, g + 5.0, 2, 6.2, .2, 5.0, STEEL); for s: float in [-1, 1]: G.box(s * 3.1, g + 5.2, 2, .06, 1.0, 5.0, c); G.box(0, g + 5.2, 2 + s * 2.5, 6.2, .08, .06, c)
	for t in 2:
		var a := Vector3(1.4, g + 1.4, 1) if t == 0 else Vector3(-10, g + .8, 8); var e := Vector3(11, g + 7.4, -12.5) if t == 0 else Vector3(-1.4, g + 7.8, 2.6); var d := (e - a) / 2; var n := Vector3(-d.z, 0, d.x).normalized(); var up := d.cross(n).normalized(); if up.y < 0: up = -up
		for s: float in [1, -1]: G.quad((a + e) / 2 + up * s * .14, n * .62 * s, d, up * s, Color("#33373a")); G.quad((a + e) / 2 + n * s * .66 + up * .1, d * s, up * .26, n * s, c); G.quad((a + e) / 2 + n * s * .6 + up * .1, -d * s, up * .26, -n * s, c)
		for q in 3: var p := a.lerp(e, .3 + q * .28); G.box(p.x, g - 1, p.z, .22, p.y - g + .9, .22, STEEL)
	truck(S, -15, 12, c); truck(S, -9, 14, c)

## 강을 가로막는 콘크리트 벽. 강 방향은 땅 모양에서 찾는다
static func _dam(S: Sites) -> void:
	var o := S.b.F.origin; var by := 0.0; var bk := -1e9
	for q in 24:
		var u := Vector2.from_angle(q * PI / 24); var k := 0.0
		for r: float in [-60, -45, 45, 60]: k += minf(World.land(o.x + u.x * r, o.z + u.y * r), 12)
		for r: float in [-60, -40, 40, 60]: k -= maxf(World.land(o.x - u.y * r, o.z + u.x * r), -3)
		if k > bk: bk = k; by = u.angle()
	var L := 0.0; var u := Vector2.from_angle(by); while L < 90 and minf(World.land(o.x + u.x * L, o.z + u.y * L), World.land(o.x - u.x * L, o.z - u.y * L)) < 6.0: L += 3
	S.b.end(); S.b.begin(o.x, o.z, -by, 6.0); L = minf(L + 4, 90); var G := S.big(0, 0)
	G.box(0, -16, 0, L * 2, 17, 5, CONC); G.box(0, 1, -2.2, L * 2, 1.0, .3, CONC.darkened(.1)); G.box(0, 1, 2.2, L * 2, 1.0, .3, CONC.darkened(.1)); S.b.box_col(0, 0, L * 2, 5, 1.0, -20)
	for q in 5: var x := (q - 2) * minf(12, L / 3); G.box(x, -14, 3.2, 1.6, 17.5, 3, CONC.darkened(.08)); G.box(x, 1, 0, 3.2, 3.4, 4, Color("#8f9a96"))

static func _ski(S: Sites) -> void:
	tri_house(S, 0, 0, 18, 11, 5.4, Color("#8a5f40"), Color("#46545c"), 4.6); tri_house(S, -17, 2, 7, 7, 3, WOOD, Color("#46545c"), 2.6)
	var o := S.b.F.origin; var up := Vector2.ZERO; for q in 16: var a := Vector2.from_angle(q * TAU / 16); up += a * World.land(o.x + a.x * 130, o.z + a.y * 130)
	up = up.normalized(); var inv := S.b.F.basis.inverse(); var d3 := inv * Vector3(up.x, 0, up.y); var d := Vector2(d3.x, d3.z).normalized(); var n := Vector2(-d.y, d.x); var was := Vector3.ZERO
	for q in 7: # 리프트 기둥과 줄, 의자
		var p := d * (18 + q * 34); var g := S.b.gy(p.x, p.y); pole(S, p.x, p.y, -2, 9, .35, .28, Color("#c9ced0"), true); var t := Vector3(p.x, g + 9, p.y); var N := Vector3(n.x, 0, n.y); var G := S.big(p.x, p.y); G.quad(t, N * 2.6, Vector3(0, .18, 0), Vector3(d.x, 0, d.y), Color("#a8433a")); G.quad(t, -N * 2.6, Vector3(0, .18, 0), -Vector3(d.x, 0, d.y), Color("#a8433a"))
		if q: for s: float in [-2.5, 2.5]: var a := was + N * s; var e := t + N * s; G.quad((a + e) / 2, (e - a) / 2, Vector3(0, .05, 0), N, DARK); G.quad((a + e) / 2, (a - e) / 2, Vector3(0, .05, 0), -N, DARK); for f: float in [.25, .75]: var c := a.lerp(e, f); G.box(c.x, c.y - 2.3, c.z, .08, 2.3, .08, DARK); G.box(c.x, c.y - 2.6, c.z, 1.1, .1, 1.1, Color("#c9372c")); G.box(c.x, c.y - 2.5, c.z, .9, .7, .1, Color("#c9372c"))
		was = t

static func _wind(S: Sites) -> void:
	var o := S.b.F.origin; var inv := S.b.F.affine_inverse()
	for q in 7:
		var w := Vector2(o.x, o.z) + Vector2((q % 4 - 1.5) * 105 + (q / 4) * 50, (q / 4 - .5) * 130); if World.land(w.x, w.y) < 2 or World.sdf(w.x, w.y) < 8: continue
		var l := inv * Vector3(w.x, 0, w.y); var g := S.b.gy(l.x, l.z); var wh := Color("#eef0ee"); S.big(l.x, l.z).body([[g - 3, 2.1, 2.1, l.x, l.z], [g + 62, 1.1, 1.1, l.x, l.z]], wh, 2, 12); S.b.circle_col(l.x, l.z, 2.2, g + 30)
		var B := Basis(Vector3.UP, .6 - S.b._yaw); var G := Geo.new(); G.box(0, -1.2, -2.4, 2.4, 2.4, 6.4, wh); var nn := Node3D.new(); nn.transform = S.b.F * Transform3D(B, Vector3(l.x, g + 62.6, l.z)); S.b.root.add_child(nn); var nac := MeshInstance3D.new(); nac.mesh = G.mesh(Geo.mat()); nn.add_child(nac)
		var R := Geo.new(); R.ball(Vector3.ZERO, Vector3(1.1, 1.1, 1.3), wh, 8)
		for e in 3: var a := e * TAU / 3; var u := Vector3(cos(a), sin(a), 0); var v := Vector3(-sin(a), cos(a), 0); for s: float in [1, -1]: R.tri(u * 1.0 + v * .5, u * 34.0, u * 1.0 - v * .9, wh) if s > 0 else R.tri(u * 1.0 - v * .9, u * 34.0, u * 1.0 + v * .5, wh); R.tri(u * 1.0 + v * .5, u * 9.0 + v * 1.5, u * 34.0, wh) if s < 0 else R.tri(u * 34.0, u * 9.0 + v * 1.5, u * 1.0 + v * .5, wh)
		var rot := Node3D.new(); rot.position = Vector3(0, 0, 1.6); rot.basis = Basis(Vector3.BACK, q * .7); nn.add_child(rot); var mi := MeshInstance3D.new(); mi.mesh = R.mesh(Geo.mat({cull_mode = 2})); rot.add_child(mi)
		if not S.b.lite: S.b.spins.append([rot, "mill", q * .7, Basis()])

static func _spring(S: Sites) -> void: # 온천: 돌로 두른 탕 셋과 나무집
	for q in 3:
		var p: Vector2 = [Vector2(-5, -2), Vector2(4, -5), Vector2(7, 5)][q]; var r: float = [4.2, 3.2, 2.6][q]; var g := S.b.gy(p.x, p.y); S.big(p.x, p.y).body([[g - 2, r, r, p.x, p.y], [g + .32, r, r, p.x, p.y]], Color("#5fb0b4"), 2, 18)
		if S.b.lite: continue
		for k in 16: var a := k * TAU / 16; var s := .5 + S.b._dr.randf() * .35; var v := p + Vector2.from_angle(a) * r; S.b._b("plain", v.x, v.y).ball(Vector3(v.x, S.b.gy(v.x, v.y) + .2, v.y), Vector3(s, s * .75, s), Color("#8b877d").darkened(S.b._dr.randf() * .2), 6)
		S.b.vents.append(Vector3(p.x, g + .5 if g + .5 >= 2 else 0.0, p.y))
	tri_house(S, -9, -13, 11, 6, 3, WOOD, Color("#46545c"), 2.2)

# ---------- 길가 ----------
static func side(S: Sites, k: String) -> void:
	var r := S.b._rng
	match k:
		"farm": _farm(S, r)
		"barn": _barn(S, 0, 0, Color(["#9c3b30", "#8a4a36", "#7d7468"][r.randi() % 3])); for q in 5: _bale(S, -11.0 + q * 1.9, 6.0 + q % 2 * 1.4)
		"stop": _stop(S)
		"gas": _gas(S, r.randi() % 3)
		"diner": _diner(S, r.randi() % 3)
		"view": _lookout(S)
		"board": _board(S, r.randi() % 6)
		"tank": _tank(S, Color(["#8fa3ad", "#b0584a", "#c9c2ae"][r.randi() % 3]))
		"wreck": _wreck(S, Color(["#8a5a3f", "#5f7480", "#7d7a52"][r.randi() % 3]))
		"stall": _stall(S)
		"cabin": tri_house(S, 0, -1, 7.5, 6, 2.8, Color(["#7d5a3f", "#6b4f3a", "#8a6a4c"][r.randi() % 3]), Color(["#40594a", "#5b3f35", "#46545c"][r.randi() % 3]), 2.4); _logs(S, 6.6, -1, 2.4, 3); if not S.b.lite: _table(S, -5.5, 4)
		"ruin": _ruin(S, r)

static func _barn(S: Sites, x: float, z: float, c: Color) -> void: # 꺾인 지붕의 헛간
	var g := S.b.gy(x, z); var G := S.big(x, z); var w := 5.0; var d := 7.0; var rf := Color("#5b5f60"); G.box(x, g - 2, z, w * 2, 6, d * 2, c); S.b.box_col(x, z, w * 2, d * 2, g + 7)
	var P := [Vector2(w + .4, 3.8), Vector2(w * .62, 6.4), Vector2(0, 7.6)]
	for s: float in [-1, 1]:
		for q in 2:
			var a: Vector2 = P[q]; var e: Vector2 = P[q + 1]; var up := Vector3(x + (a.x + e.x) / 2 * s, g + (a.y + e.y) / 2, z); var t := Vector3((e.x - a.x) * s, e.y - a.y, 0) / 2; var n := Vector3((e.y - a.y) * s, a.x - e.x, 0).normalized(); G.quad(up, Vector3(0, 0, (d + .5) * -s), t, n, rf.lightened(.08 * q))
		for f: float in [-1, 1]:
			var o := Vector3(x, g + 4, z + d * f); var p1 := Vector3(x + s * w, g + 4, z + d * f); var p2 := Vector3(x + s * w * .62, g + 6.4, z + d * f); var p3 := Vector3(x, g + 7.6, z + d * f)
			for t in [[o, p1, p2], [o, p2, p3]]:
				if s * f > 0: G.tri(t[0], t[1], t[2], c)
				else: G.tri(t[0], t[2], t[1], c)
	var wh := Color("#ece6d6"); G.box(x, g, z + d + .04, 4.0, 3.4, .1, c.darkened(.25)); if S.b.lite: return
	for s: float in [-2.05, 0, 2.05]: G.box(x + s, g, z + d + .1, .16, 3.5, .06, wh)
	G.box(x, g + 3.4, z + d + .1, 4.3, .16, .06, wh); G.box(x, g + 1.65, z + d + .1, 4.1, .14, .06, wh); G.box(x, g + 5.0, z + d + .06, 1.2, 1.2, .08, DARK)
static func _silo(S: Sites, x: float, z: float) -> void: var g := S.b.gy(x, z); S.big(x, z).body([[g - 1, 2, 2, x, z], [g + 9, 2, 2, x, z], [g + 10.4, 1.4, 1.4, x, z], [g + 11, .3, .3, x, z]], Color("#c3c8c9"), 2, 14); S.b.circle_col(x, z, 2, g + 10)
static func _bale(S: Sites, x: float, z: float) -> void: # 둥근 짚더미
	var o := Vector3(x, S.b.gy(x, z) + .72, z); var G := S.b._b("plain", x, z); var c := Color("#cda855"); S.b.box_col(x, z, 1.5, 1.4, o.y + .7)
	for q in 10:
		var a0 := q * TAU / 10; var a1 := (q + 1) * TAU / 10; var p0 := o + Vector3(cos(a0), sin(a0), 0) * .75; var p1 := o + Vector3(cos(a1), sin(a1), 0) * .75; G.quad((p0 + p1) / 2, Vector3(0, 0, -.65), (p1 - p0) / 2, Vector3(cos((a0 + a1) / 2), sin((a0 + a1) / 2), 0), c)
		var f := Vector3(0, 0, .65); G.tri(o + f, p0 + f, p1 + f, c.lightened(.12)); G.tri(o - f, p1 - f, p0 - f, c.darkened(.1))
static func _farm(S: Sites, r: RandomNumberGenerator) -> void: # 농가: 집, 헛간, 저장탑, 울타리
	var m := 1.0 if r.randf() < .5 else -1.0; tri_house(S, -7 * m, 3, 9, 7.5, 4.8, Color(["#ece6d6", "#d8cfae", "#b9c7c4", "#e3d3b8"][r.randi() % 4]), Color(["#59534c", "#7a3f35", "#46545c"][r.randi() % 3]), 3); put(S, -7 * m, .1, 7.7, 9, .3, 2, PLANK); put(S, -7 * m, 2.7, 7.7, 9.4, .16, 2.4, Color("#59534c"), false, true)
	for q: float in [-4.3, 0, 4.3]: put(S, -7 * m + q, .3, 8.6, .16, 2.4, .16, Color("#ece6d6"))
	_barn(S, 9 * m, -6, Color(["#9c3b30", "#8f8a7c", "#8a4a36"][r.randi() % 3])); _silo(S, 1.2 * m, -10); if S.b.lite: return
	for q in 4: _bale(S, 13.5 * m, 5.0 + q * 1.8)
	for q in 13: var x := -17.0 + q * 2.8; if absf(x) > 2.4: put(S, x, 0, 15.5, .12, 1.1, .12, Color("#ece6d6")); put(S, x, .85, 15.5, 2.8, .1, .06, Color("#ece6d6")); put(S, x, .45, 15.5, 2.8, .1, .06, Color("#ece6d6"))
	put(S, 3.2, 0, 15.6, .1, 1.1, .1, DARK); put(S, 3.2, 1.1, 15.6, .28, .26, .5, Color("#c9372c"))
static func _stop(S: Sites) -> void: # 쉼터: 지붕 있는 탁자와 안내판
	for x: float in [-2.4, 2.4]: for z: float in [-1.8, 1.8]: put(S, x, -.6, z, .2, 3.2, .2, WOOD, true)
	S.gable(0, S.b.gy(0, 0) + 2.6, 0, 6, 4.8, 1.3, true, Color("#46594a"), WOOD); if S.b.lite: return
	_table(S, -1.1, 0); _table(S, 1.3, 0); put(S, 5, 0, 1, .12, 2.0, .12, DARK); put(S, 6.4, 0, 1, .12, 2.0, .12, DARK); put(S, 5.7, 1.0, 1, 1.6, 1.0, .08, Color("#3f6b4c")); put(S, 5.7, 1.15, 1.05, 1.3, .7, .04, Color("#e6dfc4")); put(S, -4.6, 0, .5, .6, 1.0, .6, Color("#3d6f4f"), true)
	for q in 3: S.b.park_spots.append({x = -4.0 + q * 4.0, z = 6.4, yaw = 0.0})
const ADS := [["CRAB HOUSE", "PORT GRAYSON", "#c9372c"], ["FRESH PIES", "HAYFIELD", "#d98a2b"], ["ROCK BOTTOM BBQ", "DUSTY FLAT", "#7a3f2c"], ["SLEEP BY THE LAKE", "LAKESIDE CABINS", "#2f6f8f"], ["LAST GAS", "20 MILES", "#25282a"], ["HOT SPRINGS", "FEEL NEW AGAIN", "#3f8f86"]]
static func _board(S: Sites, i: int) -> void: # 길가 광고판
	var g := S.b.gy(0, 0); var G := S.big(0, 0); for x: float in [-3, 0, 3]: G.box(x, g - 1.5, 0, .3, 5, .3, DARK)
	G.box(0, g + 2.8, .1, 9, 3.6, .25, Color(ADS[i][2])); G.box(0, g + 2.6, .1, 9.3, .2, .4, Color("#d8d4c8")); S.b.box_col(0, 0, 6.6, .5, g + 6); if S.b.lite: return
	for q in 2: var t := Label3D.new(); t.text = ADS[i][q]; t.font = load("res://assets/font/BlackHanSans-Regular.ttf"); t.font_size = 96 if q == 0 else 64; t.pixel_size = .009; t.outline_size = 0; t.modulate = Color("#f6efdc") if q == 0 else Color("#ffd98a"); t.transform = S.b.F * Transform3D(Basis(), Vector3(0, g + 5.0 - q * 1.15, .26)); t.visibility_range_end = 170; S.b.root.add_child(t)
static func _tank(S: Sites, c: Color) -> void: # 급수탑
	var g := S.b.gy(0, 0); var G := S.big(0, 0); for q in 4: var a := PI / 4 + q * PI / 2; G.box(cos(a) * 2.2, g - 1.5, sin(a) * 2.2, .28, 11, .28, STEEL); S.b.box_col(cos(a) * 2.2, sin(a) * 2.2, .3, .3, g + 9)
	for y: float in [3, 6.4]: for q: float in [-1.55, 1.55]: G.box(0, g + y, q, 3.2, .14, .14, STEEL); G.box(q, g + y, 0, .14, .14, 3.2, STEEL)
	G.body([[g + 9.3, 1.6, 1.6, 0, 0], [g + 9.9, 2.8, 2.8, 0, 0], [g + 13.6, 2.8, 2.8, 0, 0], [g + 15.2, .2, .2, 0, 0]], c, 2, 14)
static func _wreck(S: Sites, c: Color) -> void: # 버려진 트럭과 타이어
	var g := S.b.gy(0, 0); var G := S.big(0, 0); G.box(0, g + .35, 0, 1.9, .75, 5.0, c); G.box(0, g + 1.1, .5, 1.75, .8, 1.5, c.darkened(.1)); G.box(0, g + 1.2, 1.27, 1.5, .5, .04, Color("#2b3133")); G.box(0, g + 1.05, -1.5, 1.7, .5, 1.9, c.darkened(.3)); S.b.box_col(0, 0, 2, 5, g + 1.7); if S.b.lite: return
	for x: float in [-.9, .9]: for z: float in [-1.6, 1.6]: put(S, x, 0, z, .25, .55, .6, Color("#1f2122"))
	for q in 4: var x := 2.6 + q % 2 * .8; var z := -1.0 + q * .5; var gg := S.b.gy(x, z); S.b._b("plain", x, z).body([[gg, .36, .36, x, z], [gg + .2, .38, .38, x, z]], Color("#232527"), 2, 10)
static func _stall(S: Sites) -> void: # 과일 가판대
	for x: float in [-2, 2]: for z: float in [-1, 1]: put(S, x, -.4, z, .12, 2.9, .12, WOOD)
	for q in 6: S.big(0, 0).box(-2.1 + q * .84, S.b.gy(0, 0) + 2.5, 0, .84, .12, 2.9, Color("#c9453a") if q % 2 else Color("#f2ead8"))
	put(S, 0, 0, .6, 4, .85, .9, PLANK, true); if S.b.lite: return
	for q in 4:
		var x := -1.5 + q; put(S, x, .85, .6, .85, .14, .7, WOOD); var c := Color(["#d9542b", "#e0b03a", "#b8322c", "#6f9a3f"][q]); var y := S.b.gy(x, .6) + 1.02
		for a in 3: for e in 2: S.b._b("plain", x, .6).ball(Vector3(x - .26 + a * .26, y, .45 + e * .28), Vector3(.12, .12, .12), c, 6)
	put(S, 3.4, 0, 2.2, .1, 1.3, .1, DARK); put(S, 3.4, .7, 2.26, 1.2, .7, .05, Color("#f2ead8")); put(S, -3.6, 0, 0, 1.1, .7, 1.1, WOOD, true)
static func _ruin(S: Sites, r: RandomNumberGenerator) -> void: # 지붕 없는 돌집 터
	var c := Color("#a39a88"); for q in 9:
		var h := .8 + r.randf() * 2.4; put(S, -4 + q, -1, -3, 1.02, 1 + h, .5, c.darkened(.06 * (q % 3)), true, true)
		if q < 7: put(S, -4, -1, -3 + q, .5, 1 + .6 + r.randf() * 2.2, 1.02, c.darkened(.05 * (q % 2)), true, true)
		if q < 4: put(S, 4, -1, -3 + q, .5, 1 + .4 + r.randf() * 1.6, 1.02, c, true, true)
	put(S, 1.5, -1, -2.4, 1.6, 6.2, 1.0, c.darkened(.12), true, true)

# ---------- 주유소, 식당, 전망 쉼터 ----------
static func _text(S: Sites, s: String, n: int, c: Color, o: Vector3, yaw := 0.0) -> void:
	var t := Label3D.new(); t.text = s; t.font = load("res://assets/font/BlackHanSans-Regular.ttf"); t.font_size = n; t.pixel_size = .009; t.outline_size = 0; t.modulate = c; t.transform = S.b.F * Transform3D(Basis(Vector3.UP, yaw), o); t.visibility_range_end = 240; S.b.root.add_child(t)
static func _glow(S: Sites, o: Vector3, w: float, h: float, n: Vector3) -> void: # 밤에 켜지는 면
	var r := Vector3.UP.cross(n) if absf(n.y) < .5 else Vector3.RIGHT; S.b._b("win", o.x, o.z).quad(o, r * w / 2, n.cross(r) * h / 2, n, Color.WHITE, Vector4(.75, .5, .75, .5))
static func _parking(S: Sites, z: float, n: int, x0: float) -> void: for q in n: S.b.park_spots.append({x = x0 + q * 3.4, z = z, yaw = 0.0})

static func _gas(S: Sites, i: int) -> void:
	var c := Color(["#c9372c", "#1f6f8f", "#d98a2b"][i]); var nm: String = ["PORTER", "NORTH STAR", "SUNNY'S"][i]; var g := S.b.gy(0, 0); var G := S.big(0, 0); var wh := Color("#ece8dc")
	# 가게
	var gs := S.b.gy(0, -9.5); G.box(0, gs - 2, -10, 15, 6, 6.6, wh); G.box(0, gs + 4, -10, 15.5, .7, 7.1, c); S.b.box_col(0, -10, 15, 6.6, gs + 5)
	# 지붕과 기둥
	G.box(0, g + 5.0, 2, 15, .9, 8.4, wh); G.box(0, g + 5.2, 2, 15.12, .45, 8.52, c); for x: float in [-5.2, 5.2]: G.box(x, g - 1, 2, .45, 6.1, .45, Color("#c9c6bc")); S.b.box_col(x, 2, .5, .5, g + 5)
	# 높은 간판
	G.box(13.2, g - 1.5, 10.5, .4, 11.5, .4, DARK); G.box(13.2, g + 7.6, 10.5, 5.4, 2.6, .5, c); G.box(13.2, g + 5.2, 10.5, 4.2, 2.1, .5, wh); S.b.box_col(13.2, 10.5, .5, .5, g + 10)
	if S.b.lite: return
	for x: float in [-5.2, 5.2]:
		put(S, x, .0, 2, 1.5, .22, 6.0, Color("#b9b6ac"))
		for z: float in [.2, 3.8]: put(S, x, .2, z, .7, 1.75, .95, wh, true); put(S, x, 1.95, z, .8, .3, 1.05, c); for s: float in [-1, 1]: put(S, x + s * .36, 1.25, z, .03, .45, .6, Color("#20262a")); put(S, x + s * .42, .7, z + .3, .1, .4, .12, DARK)
	for x: float in [-4.6, 0, 4.6]: _glow(S, Vector3(x, g + 4.97, 2), 1.4, 1.4, Vector3.DOWN)
	for x: float in [-5.2, -2.2, 3.0, 5.6]: _glow(S, Vector3(x, gs + 1.9, -6.66), 2.5, 2.2, Vector3.BACK)
	S.b._b("plain", 0, -7).box(.4, gs + .1, -6.66, 1.5, 2.5, .08, Color("#2b3438")); put(S, -6.6, 0, -5.9, 1.0, 1.7, .8, Color("#2f6f8f"), true); put(S, 6.8, 0, -5.8, 1.1, 1.0, .8, Color("#e6e2d6"), true)
	for z: float in [10.79, 10.21]: var y := 0.0 if z > 10.5 else PI; _text(S, nm, 88, wh, Vector3(13.2, g + 8.9, z), y); _text(S, "GAS  3.%d9" % (2 + i * 3), 72, Color("#25282a"), Vector3(13.2, g + 6.25, z), y)
	_text(S, nm + " MART", 80, wh, Vector3(0, gs + 4.36, -6.42)); _text(S, nm, 70, wh, Vector3(0, g + 5.44, 6.3)); _parking(S, -3.6, 2, -3.0)

static func _diner(S: Sites, i: int) -> void: # 은빛 기차 칸처럼 생긴 길가 식당
	var c := Color(["#c9372c", "#2f8f86", "#d8662b"][i]); var g := S.b.gy(0, -5); var G := S.big(0, -5); var al := Color("#c3c8ca")
	G.box(0, g - 2, -6, 19, 3.1, 6.4, al); G.box(0, g + 1.1, -6, 19, 1.7, 6.4, Color("#8fa0a6")); G.box(0, g + 2.8, -6, 19.4, .5, 6.8, c); G.box(0, g + 3.3, -6, 18.6, .5, 5.8, al); G.box(0, g + 3.8, -6, 17.2, .3, 4.2, al.darkened(.1)); S.b.box_col(0, -6, 19, 6.4, g + 4)
	G.box(-4, g - 2, -10.6, 9, 5.4, 3.4, Color("#a9a294")); S.b.box_col(-4, -10.6, 9, 3.4, g + 3.4); G.box(-8.2, g + 3.8, -4.6, .3, 5.6, .3, DARK); G.box(8.2, g + 3.8, -4.6, .3, 5.6, .3, DARK); G.box(0, g + 6.4, -4.6, 17.5, 2.6, .35, c)
	if S.b.lite: return
	for q in 8: var x := -8.1 + q * 2.3; if q != 4: _glow(S, Vector3(x, g + 1.95, -2.77), 1.95, 1.35, Vector3.BACK)
	for y: float in [.35, .62]: G.box(0, g + y, -2.78, 19, .1, .06, c)
	S.b._b("plain", 1, -2).box(1.1, g + .1, -2.76, 1.4, 2.4, .1, Color("#2b3438")); put(S, 1.1, -.4, -1.9, 2.4, .5, 1.6, Color("#b9b6ac")); for z: float in [-4.41, -4.79]: _text(S, ["ROSIE'S DINER", "BLUE PLATE DINER", "HIGHWAY DINER"][i], 170, Color("#fff3d6"), Vector3(0, g + 7.7, z), 0.0 if z > -4.6 else PI)
	_parking(S, 6.5, 5, -7.0); for x: float in [-8.5, 8.5]: _table(S, x, 1.6)

static func _lookout(S: Sites) -> void: # 낮은 돌담과 망원경. 길 반대쪽이 트여 있다
	var c := Color("#9a9384"); for q in 9: put(S, -8.0 + q * 2.0, -1.5, -8.6 - absf(q - 4) * -.18, 2.05, 2.35, .55, c.darkened(.05 * (q % 3)), true)
	if S.b.lite: return
	put(S, 0, 0, -7.9, .16, 1.15, .16, STEEL); put(S, 0, 1.15, -7.9, .34, .34, .8, Color("#3f7f86")); put(S, 0, 1.22, -8.4, .22, .22, .3, DARK); put(S, 4.6, 0, -7.4, .1, 1.0, .1, DARK); put(S, 4.6, .95, -7.4, 1.5, .1, .9, Color("#e6dfc4")); _table(S, -5, -5); _parking(S, 3.0, 4, -5.2)
