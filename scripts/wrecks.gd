class_name Wrecks
## 바다 밑에 가라앉은 것들과 건져 올리는 물건의 모양. 앞은 +z, 바닥이 y=0. UV.x에 재질 번호(wreck.gdshader)를 적는다
enum {IRON, WOOD, ROCK, SHELL, BRASS, GLASS}
static var _made := {}; static var _mat: ShaderMaterial; static var _new: ShaderMaterial
static func mat(fresh := false) -> ShaderMaterial:
	if not is_instance_valid(_mat): _mat = ShaderMaterial.new(); _mat.shader = load("res://scripts/wreck.gdshader"); _new = _mat.duplicate(); _new.set_shader_parameter("age", .35)
	return _new if fresh else _mat
static func mesh(k: String) -> Mesh:
	if not _made.has(k): _made[k] = form(k)
	return _made[k]
## 새로 만들기만 한다. 일꾼 스레드가 부르므로 _made와 _solid를 건드리지 않는다(담는 일은 keep이 메인에서)
static func form(k: String) -> Mesh:
	var g := Geo.new(); var fresh := false
	match k:
		"trawler": _trawler(g, Color("#2f5d86"), 7)
		"tug": _trawler(g, Color("#8c3324"), 23)
		"galleon": _galleon(g, 30.0, 8.2, 5)
		"sloop": _galleon(g, 17.0, 5.0, 11)
		"plane": _plane(g)
		"barge": _barge(g)
		"cars": _cars(g)
		"rock": g.ball(Vector3(0, .25, 0), Vector3(1.0, .75, .85), Color("#6d6a5e"), 18); _k(g, 0, ROCK)
		"star": _star(g)
		"urchin": g.ball(Vector3(0, .05, 0), Vector3(.07, .055, .07), Color("#3a2430"), 10); _k(g, 0, ROCK); for q in 26: var v := Vector3(cos(q * 2.4) * sqrt(1 - pow(q / 26.0, 2)), q / 26.0, sin(q * 2.4) * sqrt(1 - pow(q / 26.0, 2))); _rod(g, Vector3(0, .05, 0) + v * .05, Vector3(0, .05, 0) + v * .13, .004, Color("#2a1822"), SHELL, 3)
		_: _item(g, k); fresh = true
	return g.mesh(mat(fresh))

static func _k(g: Geo, from: int, kind: int) -> void: for i in range(from, g.u.size()): g.u[i] = Vector2(kind, 0)
static func _box(g: Geo, c: Vector3, s: Vector3, col: Color, kind: int, b := Basis()) -> void:
	var k0 := g.p.size(); g.box(0, -s.y / 2, 0, s.x, s.y, s.z, col); g.quad(Vector3(0, -s.y / 2, 0), Vector3(s.x / 2, 0, 0), Vector3(0, 0, s.z / 2), Vector3.DOWN, col)
	for i in range(k0, g.p.size()): g.p[i] = c + b * g.p[i]; g.n[i] = b * g.n[i]
	_k(g, k0, kind)
static func _rod(g: Geo, a: Vector3, b: Vector3, r: float, col: Color, kind: int, seg := 7, r2 := -1.0) -> void:
	if r2 < 0: r2 = r
	var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var t := s.cross(d); var k0 := g.p.size(); var ra := PackedVector3Array(); var rb := PackedVector3Array()
	for q in seg: var v := s * cos(q * TAU / seg) + t * sin(q * TAU / seg); ra.append(a + v * r); rb.append(b + v * r2)
	g.loft([ra, rb], col); _k(g, k0, kind)

## 배의 몸통. at(u, t, side): u 뒤(0)→앞(1), t 바닥(0)→뱃전(1). hole이 참이면 뜯겨 나간 판
static func _hull(g: Geo, L: float, at: Callable, hole: Callable, col: Callable, kind: int, N := 46, M := 10) -> void:
	var k0 := g.p.size()
	for s: float in [-1.0, 1.0]:
		for a in N:
			for b in M:
				var u0 := float(a) / N; var u1 := float(a + 1) / N; var t0 := float(b) / M; var t1 := float(b + 1) / M
				if hole.call((u0 + u1) / 2, (t0 + t1) / 2, s): continue
				var p0: Vector3 = at.call(u0, t0, s); var p1: Vector3 = at.call(u1, t0, s); var p2: Vector3 = at.call(u1, t1, s); var p3: Vector3 = at.call(u0, t1, s); var n := (p1 - p0 + p2 - p3).cross(p3 - p0 + p2 - p1).normalized() * s * -1.0; if n.x * s < 0: n = -n
				var i := g.p.size(); var cl: Color = col.call(t0); for v: Vector3 in [p0, p1, p2, p3]: g.p.append(v); g.n.append(n); g.u.append(Vector2.ZERO); g.c.append(cl); g.t.append_array([0.0, 0.0, 1.0, 1.0])
				if s > 0: g.i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
				else: g.i.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	# 안쪽 늑골: 판이 뜯긴 자리로 드러난다
	var R := int(L / .85); for a in range(1, R):
		var u := float(a) / R; for s: float in [-1.0, 1.0]:
			for b in M: var p0: Vector3 = at.call(u, float(b) / M, s); var p1: Vector3 = at.call(u, float(b + 1) / M, s); var w := .09 if kind == IRON else .16; var off := Vector3(-s * w * .7, w * .3, 0); _box(g, (p0 + p1) / 2 + off, Vector3(w, p0.distance_to(p1) + .03, w), (col.call(.9) as Color).darkened(.3), kind, _along(p1 - p0))
	_k(g, k0, kind)
static func _along(v: Vector3) -> Basis: var y := v.normalized(); var x := y.cross(Vector3.BACK).normalized() if absf(y.z) < .95 else Vector3.RIGHT; return Basis(x, y, x.cross(y))
static func _rnd(a: float, b: float, s: int) -> float: return fposmod(sin(a * 127.1 + b * 311.7 + s * 74.7) * 43758.5, 1.0)

static func _trawler(g: Geo, paint: Color, sd: int) -> void:
	var L := 18.0; var at := func(u: float, t: float, s: float) -> Vector3:
		var w := 2.7 * (1.0 - pow(maxf(0, (u - .52) / .48), 2.3)) * lerpf(.82, 1.0, minf(1, u / .2)); var keel := 1.9 * pow(maxf(0, (u - .72) / .28), 2.0) + .5 * pow(maxf(0, (.15 - u) / .15), 2.0); var deck := 2.6 + 1.5 * pow(maxf(0, (u - .5) / .5), 1.7) + .3 * pow(maxf(0, (.4 - u) / .4), 2.0)
		return Vector3(s * w * minf(1.0, pow(t * 1.35, .55)) * lerpf(.94, 1.0, t), lerpf(keel, deck + .75, t), (u - .5) * L + maxf(0, u - .8) * t * 4.0)
	var hole := func(u: float, t: float, s: float) -> bool: return s > 0 and Vector2((u - .62) * 9, (t - .45) * 2.4).length() < .8 + .4 * _rnd(u, t, sd) or _rnd(floorf(u * 14), floorf(t * 4), sd + int(s)) > .955
	_hull(g, L, at, hole, func(t: float) -> Color: return Color("#6e2a20") if t < .42 else Color("#d8d4c4") if t < .52 else paint, IRON)
	for q in 26: # 갑판
		var u := .03 + q * .036; var v: Vector3 = at.call(u, .82, 1.0); if _rnd(q, 3, sd) > .84 or q in [9, 10]: continue
		_box(g, Vector3(0, v.y - .1, v.z), Vector3(v.x * 2 - .06, .07, .62), Color("#7a6a52"), WOOD, Basis(Vector3.BACK, (_rnd(q, 5, sd) - .5) * .05))
	var wh := Vector3(0, 2.75, 1.0) # 조타실: 창이 뚫린 상자
	for s: float in [-1.0, 1.0]:
		_box(g, wh + Vector3(s * 1.5, .6, 0), Vector3(.08, 1.2, 3.2), Color("#d9d6c8"), IRON); _box(g, wh + Vector3(s * 1.5, 2.15, 0), Vector3(.08, .4, 3.2), Color("#d9d6c8"), IRON); _box(g, wh + Vector3(0, .6, s * 1.6), Vector3(3.0, 1.2, .08), Color("#d9d6c8"), IRON); _box(g, wh + Vector3(0, 2.15, s * 1.6), Vector3(3.0, .4, .08), Color("#d9d6c8"), IRON)
		for q in 4: _box(g, wh + Vector3(s * 1.5, 1.6, -1.6 + q * 1.066), Vector3(.10, .8, .12), Color("#d9d6c8"), IRON); _box(g, wh + Vector3(-1.5 + q, 1.6, s * 1.6), Vector3(.12, .8, .10), Color("#d9d6c8"), IRON)
	_box(g, wh + Vector3(0, 2.42, 0), Vector3(3.5, .12, 3.7), paint, IRON); _box(g, wh + Vector3(0, .95, 1.2), Vector3(1.6, .9, .5), Color("#4a4238"), WOOD); _rod(g, wh + Vector3(-.4, 2.4, -.8), wh + Vector3(-.4, 4.1, -.8), .34, Color("#2a2a2a"), IRON, 12); _rod(g, wh + Vector3(.7, 2.4, .6), wh + Vector3(.9, 5.2, .3), .05, Color("#c8c4b4"), IRON)
	_rod(g, Vector3(0, 2.4, -4.6), Vector3(.5, 8.2, -5.0), .13, Color("#caa23a"), IRON, 9, .08); _rod(g, Vector3(.1, 3.4, -4.6), Vector3(1.4, 6.0, -8.6), .08, Color("#caa23a"), IRON); for s: float in [-1.0, 1.0]: _rod(g, Vector3(s * 2.1, 3.1, -3.4), Vector3(.45, 7.8, -4.95), .018, Color("#3a3a36"), IRON, 4)
	_rod(g, Vector3(-1.0, 3.2, -2.6), Vector3(1.0, 3.2, -2.6), .42, Color("#4d4a40"), IRON, 14); for s: float in [-1.0, 1.0]: _rod(g, Vector3(s * 1.0, 3.2, -2.6), Vector3(s * 1.08, 3.2, -2.6), .68, Color("#6a5a3a"), IRON, 16); _box(g, Vector3(s * 1.2, 2.85, -2.6), Vector3(.12, 1.0, .7), Color("#5a5648"), IRON)
	for q in 12: var u := .06 + q * .075; for s: float in [-1.0, 1.0]: var v: Vector3 = at.call(u, 1.0, s); if _rnd(q, s, sd + 9) < .8: _rod(g, v, v + Vector3(0, .5, 0), .025, Color("#c8c4b4"), IRON, 5); var v2: Vector3 = at.call(u + .075, 1.0, s); if _rnd(q, s, sd + 4) < .62: _rod(g, v + Vector3(0, .5, 0), v2 + Vector3(0, .5, 0), .022, Color("#c8c4b4"), IRON, 5)
	for q in 5: _rod(g, Vector3(0, .85, -L / 2 - .15), Vector3(cos(q * TAU / 5) * .55, .85 + sin(q * TAU / 5) * .55, -L / 2 - .25), .10, Color("#a88a3c"), BRASS, 5, .16)
	_box(g, Vector3(0, 1.1, -L / 2 - .55), Vector3(.10, 1.9, .8), Color("#6e2a20"), IRON)

static func _galleon(g: Geo, L: float, B: float, sd: int) -> void:
	var H := L * .165; var at := func(u: float, t: float, s: float) -> Vector3:
		var w := B / 2 * (1.0 - pow(maxf(0, (u - .55) / .45), 2.6)) * lerpf(.70, 1.0, smoothstep(0, .35, u)); var keel := H * .75 * pow(maxf(0, (u - .78) / .22), 2.2); var top := H * (1.0 + .75 * pow(maxf(0, (.32 - u) / .32), .7) * float(u < .32) + .40 * smoothstep(.78, .84, u)); var bulge := sin(pow(t, .7) * PI * .62) / sin(PI * .5)
		return Vector3(s * w * minf(1.0, bulge * 1.02) * (1.0 - .16 * maxf(0, t - .7) / .3), lerpf(keel, top, t), (u - .5) * L + t * maxf(0, u - .8) * L * .22)
	var hole := func(u: float, t: float, s: float) -> bool: return Vector2((u - .52) * (4.6 if s > 0 else 8.5), (t - .72) * 1.5).length() < .72 + .5 * _rnd(floorf(u * 40), 1, sd) and t > .18 + .2 * _rnd(floorf(u * 46), s, sd) or t > .55 and _rnd(floorf(u * 23), floorf(t * 10), sd) > .80 or _rnd(floorf(u * 30), floorf(t * 7), sd + int(s)) > .94
	_hull(g, L, at, hole, func(t: float) -> Color: return Color("#5a452e").darkened(.12 * float(posmod(int(t * 10), 2))) if t < .78 else Color("#6b4a26"), WOOD, 50, 12)
	var n := int(L / .5); for q in n: # 갑판: 가운데는 무너졌다
		var u := (q + .5) / n; if u > .92 or absf(u - .52) < .15 or _rnd(q, 7, sd) > .82: continue
		for e: float in ([.72] if u > .32 and u < .8 else [.62, .93]): var v: Vector3 = at.call(u, e, 1.0); _box(g, Vector3(0, v.y, v.z), Vector3(v.x * 1.94, .08, .44), Color("#65513a"), WOOD, Basis(Vector3.BACK, (_rnd(q, e, sd) - .5) * .07))
	_rod(g, Vector3(0, .1, -L * .47), Vector3(0, .1, L * .30), .16, Color("#3f3122"), WOOD, 6); _rod(g, Vector3(0, H * .8, L * .52), Vector3(0, H * 1.75, L * .82), .22, Color("#5a452e"), WOOD, 9, .10)
	for m: PackedFloat64Array in [PackedFloat64Array([-.24, 1.9, .24]), PackedFloat64Array([.05, 1.3, .30]), PackedFloat64Array([.29, 2.3, .25])]: _rod(g, Vector3(0, .2, m[0] * L), Vector3(_rnd(m[0], 1, sd) - .5, H * m[1], m[0] * L - .4), m[2] * L / 30, Color("#5e4a32"), WOOD, 11, m[2] * .85 * L / 30)
	_rod(g, Vector3(B * .30, H * .95, L * .02), Vector3(B * 1.35, .25, -L * .28), .27 * L / 30, Color("#5e4a32"), WOOD, 10, .15 * L / 30); _rod(g, Vector3(B * .52, .5, -L * .20), Vector3(B * 1.25, 1.5, -L * .07), .11, Color("#5e4a32"), WOOD) # 부러져 누운 돛대와 활대
	for q in int(L / 5): # 대포
		for s: float in [-1.0, 1.0]:
			if _rnd(q, s, sd + 2) > .7: continue
			var c := Vector3(s * B * (.30 if posmod(q, 2) else .72), H * .62 if posmod(q, 2) else .22, -L * .24 + q * L * .11); var d := Vector3(s, .02 if posmod(q, 2) else -.05, (_rnd(q, s, 3) - .5) * (.1 if posmod(q, 2) else 2.4)).normalized(); _rod(g, c - d * .75, c + d * .95, .17, Color("#3d3d38"), IRON, 11, .11); _rod(g, c - d * .82, c - d * .70, .20, Color("#3d3d38"), IRON, 11)
			_box(g, c - Vector3(0, .24, 0), Vector3(.9, .22, .5), Color("#4d3a26"), WOOD, Basis(Vector3.UP, atan2(-d.z, d.x)))
	for q in 3: var y := H * (1.12 + .0 * q); _box(g, Vector3((q - 1) * B * .19, y, -L * .505), Vector3(B * .11, H * .28, .08), Color("#2a2a20"), GLASS); _box(g, Vector3((q - 1) * B * .19, y + H * .17, -L * .51), Vector3(B * .16, .10, .16), Color("#7a5a26"), WOOD)
	for q in 9: var v := Vector3(B * (.55 + _rnd(q, 1, sd) * .9), .08, L * (_rnd(q, 2, sd) - .55) * .7); _box(g, v, Vector3(.28, .08, 1.2 + _rnd(q, 3, sd) * 1.8), Color("#5a452e"), WOOD, Basis(Vector3.UP, _rnd(q, 4, sd) * 6) * Basis(Vector3.RIGHT, .12))
	for q in 4: var v := Vector3(-B * (.6 + _rnd(q, 5, sd) * .4), .36, L * (.02 + q * .07)); _barrel(g, v, .34, .9, Basis(Vector3.UP, q * 1.9) * Basis(Vector3.RIGHT, PI / 2 if posmod(q, 2) else .1))
static func _barrel(g: Geo, o: Vector3, r: float, h: float, b: Basis) -> void:
	var k0 := g.p.size(); g.body([[-h / 2, r * .78, r * .78], [-h * .2, r * .97, r * .97], [h * .2, r * .97, r * .97], [h / 2, r * .78, r * .78]], Color("#5e4326"), 2, 14); _k(g, k0, WOOD); var k1 := g.p.size(); for y: float in [-.32, .32]: g.body([[y * h - .03, r * .93, r * .93], [y * h + .03, r * .93, r * .93]], Color("#3a3630"), 2, 14)
	_k(g, k1, IRON); for i in range(k0, g.p.size()): g.p[i] = o + b * g.p[i]; g.n[i] = b * g.n[i]

static func _plane(g: Geo) -> void: # 물 위에 내리려다 가라앉은 작은 수상 비행기
	var w := Color("#dcdad0"); var r := Color("#b23a26"); var k0 := g.p.size(); var rings := []
	for e in [[-4.6, .10, .14, 1.55], [-3.4, .22, .28, 1.45], [-1.6, .50, .62, 1.30], [-.2, .62, .82, 1.32], [1.3, .60, .74, 1.22], [2.4, .52, .56, 1.12], [3.1, .40, .42, 1.12]]:
		var ring := PackedVector3Array(); for q in 16: var a := q * TAU / 16; ring.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), .75) * float(e[1]), float(e[3]) + signf(sin(a)) * pow(absf(sin(a)), .75) * float(e[2]), e[0]))
		rings.append(ring)
	g.loft(rings, w); for i in range(k0, g.p.size()): if absf(g.p[i].y - 1.3) < .16: g.c[i] = r
	_k(g, k0, SHELL)
	_wing(g, Vector3(.45, 2.12, .5), Vector3(6.2, 2.42, .3), 1.55, 1.15, w, r); _wing(g, Vector3(-.45, 2.12, .5), Vector3(-2.9, 2.18, .45), 1.55, 1.35, w, r); _wing(g, Vector3(-5.2, .20, -1.6), Vector3(-7.6, .75, -2.9), 1.3, 1.1, w, r) # 한쪽 날개는 부러져 옆에 떨어졌다
	_wing(g, Vector3(.1, 1.6, -4.2), Vector3(2.0, 1.65, -4.3), .95, .7, w, r); _wing(g, Vector3(-.1, 1.6, -4.2), Vector3(-2.0, 1.65, -4.3), .95, .7, w, r); _box(g, Vector3(0, 2.35, -4.35), Vector3(.08, 1.5, .95), r, SHELL, Basis(Vector3.RIGHT, -.18))
	for s: float in [-1.0, 1.0]:
		var k1 := g.p.size(); var fl := []; for e in [[-2.6, .06, .10], [-1.8, .26, .22], [.4, .32, .30], [2.0, .28, .26], [2.8, .08, .10]]: var ring := PackedVector3Array(); for q in 10: ring.append(Vector3(s * 1.25 + cos(q * TAU / 10) * float(e[1]), .32 + sin(q * TAU / 10) * float(e[2]), float(e[0]) + .3)); fl.append(ring)
		g.loft(fl, w); _k(g, k1, SHELL); for z: float in [-.7, 1.4]: _rod(g, Vector3(s * 1.2, .5, z), Vector3(s * .45, .95, z), .045, Color("#8a8a84"), IRON, 6)
		_box(g, Vector3(s * .605, 1.62, .55), Vector3(.03, .42, .9), Color("#15201f"), GLASS); _rod(g, Vector3(s * .55, .9, .5), Vector3(s * 2.6, 2.1, .5), .04, w, SHELL, 6)
	_box(g, Vector3(0, 1.72, 1.62), Vector3(.95, .5, .04), Color("#15201f"), GLASS, Basis(Vector3.RIGHT, -.75)); _rod(g, Vector3(0, 1.12, 3.05), Vector3(0, 1.12, 3.5), .20, r, SHELL, 12, .04)
	for s: float in [-1.0, 1.0]: _box(g, Vector3(s * .52, 1.12 + s * .28, 3.25), Vector3(1.05, .16, .04), Color("#3a3a38"), IRON, Basis(Vector3.BACK, .5) * Basis(Vector3.RIGHT, .3 * s))
static func _wing(g: Geo, a: Vector3, b: Vector3, ca: float, cb: float, w: Color, r: Color) -> void:
	var k0 := g.p.size(); var R := []; for q in 7:
		var t := q / 6.0; var o := a.lerp(b, t); var c := lerpf(ca, cb, t); var ring := PackedVector3Array(); for e in [[.5, 0.0], [.36, .055], [.1, .085], [-.2, .06], [-.5, .008], [-.2, -.025], [.2, -.045], [.42, -.03]]: ring.append(o + Vector3(0, float(e[1]) * c, float(e[0]) * c))
		R.append(ring)
	g.loft(R, w); for i in range(k0, g.p.size()): if g.p[i].distance_to(b) < 1.0: g.c[i] = r
	_k(g, k0, SHELL)

static func _barge(g: Geo) -> void: # 짐배와 쏟아진 컨테이너
	var hole := func(u: float, t: float, s: float) -> bool: return s < 0 and absf(u - .4) < .09 + .05 * _rnd(t, 1, 3) and t > .2 or _rnd(floorf(u * 20), floorf(t * 4), 4 + int(s)) > .96
	_hull(g, 24, func(u: float, t: float, s: float) -> Vector3: return Vector3(s * 3.6 * minf(1, t * 3.0), lerpf(1.3 * (pow(maxf(0, (u - .85) / .15), 1.5) + pow(maxf(0, (.12 - u) / .12), 1.5)), 2.2, t), (u - .5) * 24), hole, func(t: float) -> Color: return Color("#5c241c") if t < .5 else Color("#2c2e2e"), IRON)
	for q in 30: if _rnd(q, 2, 8) < .86: _box(g, Vector3(0, 1.9, -11.6 + q * .8), Vector3(7.1, .06, .78), Color("#4a3a30"), IRON)
	for e in [[Vector3(.4, 3.25, -5.6), Basis(Vector3.UP, .08), "#2e6f8c"], [Vector3(-6.2, 1.15, 1.5), Basis(Vector3.UP, .7) * Basis(Vector3.BACK, .16), "#b5562a"], [Vector3(5.9, 1.0, 5.2), Basis(Vector3.UP, -.5) * Basis(Vector3.BACK, -1.35), "#3f7a4a"], [Vector3(-.3, 3.2, 6.4), Basis(Vector3.UP, -.22) * Basis(Vector3.RIGHT, .05), "#8a2f38"]]: _container(g, e[0], e[1], Color(e[2]))
static func _container(g: Geo, o: Vector3, b: Basis, c: Color) -> void:
	var k0 := g.p.size(); var w := 1.22; var h := 1.29; var l := 3.05
	for s: float in [-1.0, 1.0]:
		for q in 44: var z0 := -l + q * l / 22; var z1 := z0 + l / 22; var x0 := w - (.045 if (q >> 1) & 1 else 0.0); var x1 := w - (.045 if ((q + 1) >> 1) & 1 else 0.0); g.quad(Vector3(s * (x0 + x1) / 2, 0, (z0 + z1) / 2), Vector3(s * (x1 - x0) / 2, 0, (z1 - z0) / 2), Vector3(0, h, 0), Vector3(s, 0, (x0 - x1) * 8).normalized(), c)
		g.quad(Vector3(0, s * h, 0), Vector3(w, 0, 0), Vector3(0, 0, l), Vector3(0, s, 0), c); for e: float in [-1.0, 1.0]: g.box(s * w, -h, e * l, .14, h * 2, .14, c.darkened(.2)); g.box(0, e * h - .07, s * l, w * 2, .14, .14, c.darkened(.2)); g.box(s * w, e * h - .07, 0, .14, .14, l * 2, c.darkened(.2))
	g.quad(Vector3(0, 0, -l), Vector3(w, 0, 0), Vector3(0, h, 0), Vector3.FORWARD, c); g.quad(Vector3(-w - .5, 0, l + .95), Vector3(.45, 0, .95), Vector3(0, h, 0), Vector3(.9, 0, -.4), c); g.quad(Vector3(w * .5, 0, l), Vector3(w * .5, 0, 0), Vector3(0, h, 0), Vector3.BACK, c) # 한쪽 문이 열려 있다
	for i in range(k0, g.p.size()): g.p[i] = o + b * g.p[i]; g.n[i] = b * g.n[i]
	_k(g, k0, IRON)

## 물에 버려진 옛 승용차 세 대: 유리는 깨졌고 하나는 뒤집혔다
static func _cars(g: Geo) -> void:
	for e in [[Vector3(-1.2, .28, -1.5), Basis(Vector3.UP, .3), "#6f8f9a"], [Vector3(3.4, .15, 2.6), Basis(Vector3.UP, -.9) * Basis(Vector3.BACK, .22), "#a33c2c"], [Vector3(-4.6, 1.55, 3.6), Basis(Vector3.UP, 2.0) * Basis(Vector3.BACK, 2.9), "#c8b98a"]]: _car(g, e[0], e[1], Color(e[2]))
static func _car(g: Geo, o: Vector3, b: Basis, c: Color) -> void:
	var k0 := g.p.size(); var R := []; for e in [[-2.45, .34, .70, .78], [-2.35, .24, .84, .90], [-1.3, .20, .92, .93], [0.0, .20, .93, .93], [1.2, .20, .90, .92], [2.2, .24, .82, .88], [2.4, .36, .70, .80]]:
		var ring := PackedVector3Array(); for q in 16: var a := q * TAU / 16; ring.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), .35) * float(e[3]), (float(e[1]) + float(e[2])) / 2 + signf(sin(a)) * pow(absf(sin(a)), .45) * (float(e[2]) - float(e[1])) / 2, e[0]))
		R.append(ring)
	g.loft(R, c); _k(g, k0, IRON)
	for s: float in [-1.0, 1.0]: # 기둥만 남은 지붕
		for q in [[Vector3(.86, .88, .95), Vector3(.62, 1.40, .30)], [Vector3(.88, .90, -.25), Vector3(.64, 1.42, -.30)], [Vector3(.86, .88, -1.55), Vector3(.62, 1.38, -1.05)]]: _rod(g, (q[0] as Vector3) * Vector3(s, 1, 1), (q[1] as Vector3) * Vector3(s, 1, 1), .045, c, IRON, 6)
		for z: float in [-1.45, 1.42]: var w := Vector3(s * .80, .30, z); _rod(g, w - Vector3(.11, 0, 0), w + Vector3(.11, 0, 0), .33, Color("#191a19"), IRON, 18); _rod(g, w - Vector3(.12, 0, 0), w + Vector3(.12, 0, 0), .17, Color("#8a8a84"), IRON, 14)
		_box(g, Vector3(s * .42, .98, -.45), Vector3(.5, .5, .16), Color("#4a3a2c"), WOOD, Basis(Vector3.RIGHT, -.15)); _rod(g, Vector3(s * .62, .62, 2.36), Vector3(s * .62, .62, 2.44), .10, Color("#a8a89a"), GLASS, 12)
	_box(g, Vector3(0, 1.41, -.38), Vector3(1.30, .05, 1.42), c, IRON); for z: float in [-2.46, 2.46]: _box(g, Vector3(0, .42, z), Vector3(1.7, .12, .08), Color("#9a9a92"), IRON)
	for i in range(k0, g.p.size()): g.p[i] = o + b * g.p[i]; g.n[i] = b * g.n[i]

static func _star(g: Geo) -> void:
	var c := Color("#c4622c"); for q in 5: var a := q * TAU / 5; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(-u.z, 0, u.x); for s: float in [-1.0, 1.0]: g.tri(Vector3(0, .035, 0), u * .13 + Vector3(0, .008, 0), (u.rotated(Vector3.UP, s * .628) * .045), c); g.tri(Vector3(0, .035, 0), (u.rotated(Vector3.UP, s * .628) * .045), u * .13 + Vector3(0, .008, 0), c)
	_k(g, 0, ROCK)
	for i in g.u.size(): g.u[i] = Vector2(SHELL, 0)

## 건져 올리는 물건
static func _item(g: Geo, k: String) -> void:
	match k:
		"bottle": g.body([[0, .042, .042], [.02, .046, .046], [.15, .045, .045], [.19, .030, .030], [.215, .015, .015], [.28, .015, .015], [.285, .019, .019], [.30, .018, .018]], Color("#2f5a3a"), 2, 14); _k(g, 0, GLASS); _rod(g, Vector3(0, .30, 0), Vector3(0, .32, 0), .013, Color("#a8845a"), WOOD)
		"bell": g.body([[0, .17, .17], [.03, .155, .155], [.12, .115, .115], [.20, .10, .10], [.25, .07, .07], [.265, .02, .02]], Color("#c09a4a"), 2, 20); _k(g, 0, BRASS); _rod(g, Vector3(-.03, .30, 0), Vector3(.03, .30, 0), .02, Color("#c09a4a"), BRASS); _rod(g, Vector3(0, .03, 0), Vector3(0, -.03, 0), .03, Color("#5a5040"), IRON)
		"helmet": # 옛 잠수부의 투구
			g.ball(Vector3(0, .30, 0), Vector3(.17, .18, .17), Color("#b98046"), 20); g.body([[0, .23, .19], [.04, .22, .18], [.10, .15, .14], [.16, .13, .13]], Color("#b98046"), 2, 20); _k(g, 0, BRASS)
			for e: Vector3 in [Vector3(0, 0, 1), Vector3(.94, .05, .2), Vector3(-.94, .05, .2)]: var o := Vector3(0, .31, 0) + e * .16; _rod(g, o, o + e * .035, .075, Color("#d0a860"), BRASS, 16); _rod(g, o + e * .02, o + e * .037, .055, Color("#16211f"), GLASS, 16)
			for q in 8: var a := q * TAU / 8; _rod(g, Vector3(cos(a) * .19, .03, sin(a) * .16), Vector3(cos(a) * .19, .055, sin(a) * .16), .014, Color("#e0c080"), BRASS, 6)
		"compass": g.body([[0, .075, .075], [.035, .08, .08], [.04, .075, .075]], Color("#c8a455"), 2, 20); _k(g, 0, BRASS); _rod(g, Vector3(0, .038, 0), Vector3(0, .043, 0), .065, Color("#e8e4d4"), GLASS, 18); _box(g, Vector3(0, .046, 0), Vector3(.012, .004, .10), Color("#b02a20"), IRON, Basis(Vector3.UP, .6)); _rod(g, Vector3(0, .01, -.08), Vector3(0, .09, -.14), .076, Color("#c8a455"), BRASS, 18, .076)
		"coins": for q in 26: var a := q * 2.4; var r := .11 * sqrt(q / 26.0); var o := Vector3(cos(a) * r, .006 + .05 * (1 - q / 26.0), sin(a) * r); _rod(g, o, o + Vector3(.3 * sin(q * 3.1), 1, .3 * cos(q * 1.7)).normalized() * .005, .022, Color("#cfae52") if posmod(q, 3) else Color("#c8c6bc"), BRASS, 12)
		"plate": g.body([[0, .05, .05], [.006, .06, .06], [.022, .115, .115], [.026, .13, .13]], Color("#e4e6e4"), 2, 22); _k(g, 0, GLASS); for q in 12: var a := q * TAU / 12; _rod(g, Vector3(cos(a) * .10, .0215, sin(a) * .10), Vector3(cos(a) * .10, .0235, sin(a) * .10), .011, Color("#2a4a8a"), GLASS, 7)
		"watch": _rod(g, Vector3(0, .01, 0), Vector3(0, .022, 0), .024, Color("#c8a24a"), BRASS, 16); _rod(g, Vector3(0, .02, 0), Vector3(0, .0235, 0), .019, Color("#10161c"), GLASS, 16); for s: float in [-1.0, 1.0]: _box(g, Vector3(0, .012, s * .055), Vector3(.02, .004, .07), Color("#4a2f1c"), WOOD, Basis(Vector3.RIGHT, s * .12))
		"anchor": _rod(g, Vector3(0, .06, -.4), Vector3(0, .10, .42), .035, Color("#3a3630"), IRON, 8); _rod(g, Vector3(-.26, .10, .30), Vector3(.26, .10, .30), .028, Color("#3a3630"), IRON, 8); for s: float in [-1.0, 1.0]: _rod(g, Vector3(0, .06, -.42), Vector3(s * .22, .07, -.32), .035, Color("#3a3630"), IRON, 8); _rod(g, Vector3(s * .22, .07, -.32), Vector3(s * .31, .08, -.14), .032, Color("#3a3630"), IRON, 8, .055)
		"chest", "vault": # 뚜껑이 둥근 궤짝
			var s := 1.0 if k == "chest" else 1.45; var w := Color("#5e3f22"); _box(g, Vector3(0, .15, 0) * s, Vector3(.62, .30, .38) * s, w, WOOD); var k0 := g.p.size(); for q in 8: var a := q * PI / 8; var b := (q + 1) * PI / 8; var pa := Vector3(0, .30 + sin(a) * .13, cos(a) * .19) * s; var pb := Vector3(0, .30 + sin(b) * .13, cos(b) * .19) * s; g.quad((pa + pb) / 2, Vector3(.31 * s, 0, 0), (pb - pa) / 2, Vector3(0, sin((a + b) / 2), cos((a + b) / 2)), w)
			for e: float in [-1.0, 1.0]: g.disc(Vector3(e * .31 * s, .30 * s, 0), .16 * s, e, w, 12, 0, PI)
			_k(g, k0, WOOD); for x: float in [-.27, 0.0, .27]: _box(g, Vector3(x, .15, 0) * s, Vector3(.045, .31, .40) * s, Color("#7a6a44") if k == "chest" else Color("#c8a24a"), BRASS); for q in 8: var a := (q + .5) * PI / 8; _box(g, Vector3(x, .30 + sin(a) * .135, cos(a) * .195) * s, Vector3(.045, .012, .085) * s, Color("#7a6a44") if k == "chest" else Color("#c8a24a"), BRASS, Basis(Vector3.RIGHT, PI / 2 - a))
			_box(g, Vector3(0, .27, .205) * s, Vector3(.09, .10, .03) * s, Color("#c8a24a"), BRASS)
		"tin": # 옥상에 숨겨진 양철통과 말아 넣은 지도 조각
			_box(g, Vector3(0, .035, 0), Vector3(.20, .07, .13), Color("#8c3a2c"), IRON); _box(g, Vector3(0, .09, -.075), Vector3(.205, .015, .135), Color("#8c3a2c"), IRON, Basis(Vector3.RIGHT, -1.15)); _box(g, Vector3(0, .071, 0), Vector3(.18, .002, .11), Color("#1c1816"), IRON); _rod(g, Vector3(-.10, .09, .01), Vector3(.10, .095, .02), .022, Color("#d8c49a"), WOOD, 12); _rod(g, Vector3(-.006, .092, .015), Vector3(.012, .092, .015), .0235, Color("#8a2a20"), WOOD, 12)

# ---------- 부딪히는 모양 ----------
const VOX := .6
static var _solid := {}
## 모양의 면 위에 VOX 간격으로 뿌린 점들. 칸 -> 점
static func solid(k: String) -> Dictionary:
	if not _solid.has(k): _solid[k] = cells(mesh(k))
	return _solid[k]
static func keep(k: String, m: Mesh, d: Dictionary) -> void: if not _solid.has(k): _made[k] = m; _solid[k] = d
static func cells(m: Mesh) -> Dictionary:
	var a := (m as ArrayMesh).surface_get_arrays(0); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var D := {}
	for t in int(I.size() / 3.0):
		var o := P[I[t * 3]]; var u := P[I[t * 3 + 1]] - o; var v := P[I[t * 3 + 2]] - o; var n := maxi(1, ceili(maxf(maxf(u.length(), v.length()), (u - v).length()) / .5))
		for x in n + 1: for y in n + 1 - x: var w := o + u * (float(x) / n) + v * (float(y) / n); D[Vector3i((w / VOX).floor())] = w
	return D
## at에 있는 반지름 r의 공을 밀어낸다(모양의 좌표)
static func push(D: Dictionary, at: Vector3, r: float) -> Vector3:
	var c := Vector3i((at / VOX).floor()); var o := at
	for x in range(-1, 2): for y in range(-1, 2): for z in range(-1, 2):
		var q = D.get(c + Vector3i(x, y, z)); if q is not Vector3: continue
		var d: Vector3 = o - (q as Vector3); var l := d.length(); if l < r and l > .001: o += d / l * (r - l)
	return o
