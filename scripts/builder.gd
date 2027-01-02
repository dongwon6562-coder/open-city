class_name Builder
extends RefCounted
## 도시 한 조각(150m)을 다른 스레드에서 만든다: 땅, 길가 물건, 건물 자리의 건물, 숲.
## 건물과 물건은 begin()으로 정한 지역 좌표(+z가 길 쪽, y=.15가 땅)에서 만들고 end()가 제자리로 옮긴다. lite면 멀리서 볼 겉모양만 만든다.

const HR := 8.0; const CH := World.CH

static var stop := false
var root := Node3D.new(); var core := false; var lite := false; var ck := Vector2i.ZERO
var bounds := Rect2(); var box := AABB(Vector3(World.HX, -20, World.HZ), Vector3(World.SPAN + 900, 560, World.SPAN + 900))
var cols: Array = []; var grid := {}; var ramps := []; var park_spots := []; var vents: Array[Vector3] = []; var subs: Array[Vector2] = []; var carts: Array[Vector2] = []; var lamp_props := []; var spins := []; var signs := []; var screens := []; var fronts := []; var posts := [] ## 거리의 자리 {k, x, z, yaw}: 노점, 공연, 정류장 (street.gd)
var _rng := RandomNumberGenerator.new(); var _dr := RandomNumberGenerator.new() ## 소품만 따로 뽑아서 간단한 모양과 자세한 모양의 배치가 같게
var _batches := {}; var _lamps := []; var _trees := []; var _bushes := []; var _sigs := []; var _bins := []; var _hyd := []; var _kits := []; var _trash := Geo.new(); var sites: Sites

## 글자 간판은 적어만 두고 메인 스레드가 만든다(city.gd _place). Label3D는 글자를 넣는 순간 그리기를 메인에 맡겨서, 일꾼이 만들던 것을 둘이 함께 만지게 된다
var letters: Array[Dictionary] = []
func write() -> void:
	for o in letters:
		var t := Label3D.new(); t.font = load("res://assets/font/BlackHanSans-Regular.ttf"); for k: String in o: t.set(k, o[k])
		root.add_child(t)
	letters.clear()

func R() -> float: return _rng.randf()
func pick(a: Array): return a[posmod(_rng.randi(), a.size())]
func tex(s: String) -> Texture2D: return City.tex(s)
func has_point(x: float, z: float) -> bool: return bounds.has_point(Vector2(x, z))

# ---------- 지역 좌표 ----------
var F := Transform3D.IDENTITY; var _yaw := 0.0; var _in := false; var _mark := {}; var _ls := []
const TAN := ["glass", "office", "brick", "deco", "shop", "deck", "asphalt"] ## 노멀맵을 쓰는 재질

func begin(x: float, z: float, yaw: float, y: float, seed := 0) -> void:
	F = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y - .15, z)); _yaw = yaw; _in = true; _mark = {}; _ls = [_trees.size(), _bins.size(), _hyd.size(), park_spots.size(), vents.size(), subs.size(), carts.size(), _lamps.size(), posts.size(), _kits.size()]
	if seed: _rng.seed = seed; _dr.seed = seed + 5

func w2(x: float, z: float) -> Vector2: var v := F * Vector3(x, 0, z); return Vector2(v.x, v.z)
## 이 지역 좌표의 땅이 기준 높이에서 얼마나 떨어져 있나
## 거리를 비출 전광판을 적어 두고 그림 순서로 쓸 색을 돌려준다
func screen(p: Vector3, n: Vector3, wide: float, r: float) -> float:
	var seed := floorf(r * 96); if not lite: var q := F * p; var d := (F.basis * n).normalized(); screens.append([q + d * .4, d, clampf(wide * 2.0 + 12, 22, 42), seed, clampf(wide * .8, 5, 14)])
	return (seed + .5) / 97.0
func gy(x: float, z: float) -> float: var v := w2(x, z); return World.land(v.x, v.y) - F.origin.y - .15

func end() -> void:
	_in = false; var N3 := Transform3D(F.basis, Vector3.ZERO); var co := cos(_yaw); var si := sin(_yaw)
	for g: Geo in _mark:
		var s: int = _mark[g][0]; var m: String = _mark[g][1]; var v := F * g.p.slice(s); var nn := N3 * g.n.slice(s)
		if m in ["ao", "litter"]: for q in v.size(): v[q].y = World.land(v[q].x, v[q].z) + (.05 if m == "ao" else .065)
		if m in TAN and _yaw != 0: for q in range(s * 4, g.t.size(), 4): var a := g.t[q]; var b := g.t[q + 2]; g.t[q] = a * co + b * si; g.t[q + 2] = -a * si + b * co
		g.p.resize(s); g.p.append_array(v); g.n.resize(s); g.n.append_array(nn)
	for q in range(_ls[0], _trees.size()): var v := w2(_trees[q][0], _trees[q][1]); _trees[q] = [v.x, v.y, _trees[q][2]]
	for q in range(_ls[1], _bins.size()): _bins[q] = w2(_bins[q].x, _bins[q].y)
	for q in range(_ls[2], _hyd.size()): _hyd[q] = w2(_hyd[q].x, _hyd[q].y)
	for q in range(_ls[3], park_spots.size()): var e: Dictionary = park_spots[q]; var v := w2(e.x, e.z); e.x = v.x; e.z = v.y; e.yaw = float(e.yaw) + _yaw
	for q in range(_ls[4], vents.size()): var v := w2(vents[q].x, vents[q].z); vents[q] = Vector3(v.x, World.land(v.x, v.y) + .04 if vents[q].y < 2 else F.origin.y + vents[q].y, v.y)
	for q in range(_ls[5], subs.size()): subs[q] = w2(subs[q].x, subs[q].y)
	for q in range(_ls[6], carts.size()): carts[q] = w2(carts[q].x, carts[q].y)
	for q in range(_ls[8], posts.size()): var e: Dictionary = posts[q]; var v := w2(e.x, e.z); e.x = v.x; e.z = v.y; e.yaw = float(e.yaw) + _yaw
	for q in range(_ls[9], _kits.size()): var e: Array = _kits[q]; var v := w2(e[1], e[2]); e[1] = v.x; e[2] = v.y; e[3] = float(e[3]) + _yaw
	for q in range(_ls[7], _lamps.size()): var v := w2(_lamps[q][0], _lamps[q][1]); _lamps[q] = [v.x, v.y, float(_lamps[q][2]) + _yaw]

func _b(m: String, x: float, z: float) -> Geo:
	if lite and m != "far" and m != "screen":
		if _trash.p.size() > 4000: _trash = Geo.new()
		return _trash
	var k := m
	if _in: x = F.origin.x; z = F.origin.z
	if core: k = "%s|%d|%d" % [m, floori(x / 168.0), floori(z / 168.0)]
	elif m in ["prop", "board", "litter", "rail", "bush", "trim"]: k = "%s|%d|%d" % [m, floori(x / 42.0), floori(z / 42.0)] # 소품은 잘게 나눠 가까운 것만 그린다
	if not _batches.has(k): _batches[k] = Geo.new()
	var g: Geo = _batches[k]
	if _in and not _mark.has(g): _mark[g] = [g.p.size(), m]
	return g

## 옥상 바닥 한 장. 무늬는 roof.gdshaderinc가 건물 번호로 그린다
static func rid(x: float, z: float) -> float: return posmod(hash(Vector2i(int(x), int(z))), 256) / 255.0
func _roof(x: float, y: float, z: float, w: float, d: float) -> void: _b("far" if lite else "roof", x, z).quad(Vector3(x, y, z), Vector3(w / 2, 0, 0), Vector3(0, 0, -d / 2), Vector3.UP, Color(rid(F.origin.x, F.origin.z), w / 128, d / 128, .95 if lite else 1.0), Vector4(0, 0, w, d))
## 먼 벽의 창 모양을 COLOR.a에 적는 값(far.gdshaderinc의 K)과, 가까이서 보이는 사진 벽의 평균 색(wall.gdshader와 같은 셈)
const FACE := {"glass": .2, "brick": .35, "deco": .45, "office": .55}
static func tone(t: Color, style: String, x: float, z: float) -> Color:
	var c := t.darkened(.5)
	if style != "glass":
		var m: Vector4 = City.WALLM[clad(style, x, z)]; var l := t.srgb_to_linear(); var tl := l.r * .3 + l.g * .55 + l.b * .15; var k := lerpf(1, clampf(tl / .42, .55, 1.45), .55) * .95
		c = Color(m.y * lerpf(1, l.r / tl, .38) * k, m.z * lerpf(1, l.g / tl, .38) * k, m.w * lerpf(1, l.b / tl, .38) * k).linear_to_srgb()
	return Color(c.r, c.g, c.b, FACE[style])
## 멀리서 볼 건물 몸통. 창 무늬는 far.gdshader가 그린다
func far_box(style: String, x: float, z: float, w: float, d: float, y: float, h: float, t: Color) -> void:
	_b("far", x, z).box(x, y, z, w, h, d, tone(t, style, F.origin.x, F.origin.z), 1, 1, 0, y - .15, false); _roof(x, y + h, z, w, d)

func _add(me: Mesh, pos: Vector3, m: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.position = pos; mi.material_override = m
	if _in: mi.transform = F * mi.transform
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi); return mi

func _add_col(k: City.Col) -> void:
	if lite: return
	cols.append(k)
	for a in range(floori(k.x0 / City.CELL), floori(k.x1 / City.CELL) + 1):
		for b in range(floori(k.z0 / City.CELL), floori(k.z1 / City.CELL) + 1):
			var v := Vector2i(a, b)
			if grid.has(v): grid[v].append(k)
			else: grid[v] = [k]

## h는 지역 좌표의 꼭대기 높이 (지역 좌표 밖에서는 절대 높이)
## 자리에 놓는 실물 스캔(그루터기, 통나무): _wild가 한꺼번에 묶는다
const STUMP := 9; const LOG := 10
var _set := []
func plant(kind: int, x: float, y: float, z: float, yaw: float, s: float, thick := 0.0) -> void:
	var o := Vector3(x, y, z); var B := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, thick if thick else s, thick if thick else s)); _set.append([kind, Transform3D(F.basis * B, F * o) if _in else Transform3D(B, o)])
## 풀이 나지 않는 자리(집, 진입로): 1m 칸
var bare := {}
func clear_grass(x: float, z: float, w: float, d: float) -> void:
	if lite: return
	for a in ceili(w) + 1: for c in ceili(d) + 1:
		var v := Vector2(x - w / 2 + minf(a, w), z - d / 2 + minf(c, d)); if _in: v = w2(v.x, v.y)
		bare[Vector2i(roundi(v.x), roundi(v.y))] = true
func box_col(x: float, z: float, w: float, d: float, h: float, lo := -6.0, par := 0.0) -> void:
	var o := F * Vector3(x, 0, z) if _in else Vector3(x, 0, z); var yaw := _yaw if _in else 0.0; var k := City.Col.rect(o.x, o.z, w, d, yaw, o.y + lo, o.y + h); k.par = par; _add_col(k); if par > 0: k.kids.assign(_gear); for e in _gear: e.host = k
	if par > 0: _gear = []

## 옥상 위의 물건 하나. 다음에 놓는 건물의 충돌 네모에 딸린다
var _gear := []; var ladders := []; var _vs := 0.0
func _kid(x: float, z: float, w: float, d: float, lo: float, hi: float) -> void:
	if lite: return
	var o := F * Vector3(x, 0, z); _gear.append(City.Col.rect(o.x, o.z, w, d, _yaw, o.y + lo, o.y + hi))
## 땅에서 옥상까지 오르는 벽 사다리. o는 벽 위의 자리, nn은 바깥쪽, y는 옥상 높이
func ladder(o: Vector3, nn: Vector3, y: float, par: float, c: Color) -> void:
	if lite: return
	var foot := o + nn * .36; var g0 := gy(foot.x, foot.z) + .15; var a := Vector3(nn.z, 0, -nn.x); var g := _b("prop", foot.x, foot.z); var L := y + par + .12 - g0 - .25
	for s: float in [-1.0, 1.0]:
		var p := foot + a * s * .21; g.box(p.x, g0 + .25, p.z, .05, L, .05, c)
		for q in int(L / 3.0) + 1: var b := p - nn * .17; g.box(b.x, g0 + .8 + q * 3.0, b.z, .05 if absf(nn.x) < .5 else .36, .05, .05 if absf(nn.z) < .5 else .36, c)
		var h := p - nn * .30; g.box(h.x, y + par + .07, h.z, .05 if absf(nn.x) < .5 else .62, .05, .05 if absf(nn.z) < .5 else .62, c)
	for q in int((L - .1) / .3): var p := foot + Vector3.UP * (g0 + .4 + q * .3); g.quad(p, a * .21, Vector3(0, .02, 0), nn, c.lightened(.08)); g.quad(p + Vector3.UP * .02 - nn * .015, a * .21, -nn * .015, Vector3.UP, c.lightened(.12))
	var w := F * Vector3(foot.x, g0, foot.z); var t := F * (o - nn * .95); var n := F.basis * nn; ladders.append({at = w, out = Vector2(n.x, n.z), y1 = F.origin.y + y, top = Vector2(t.x, t.z), par = par})

func circle_col(x: float, z: float, r: float, h: float, prop: City.Prop = null) -> void:
	var o := F * Vector3(x, 0, z) if _in else Vector3(x, 0, z)
	var k := City.Col.new(); k.x0 = o.x - r; k.x1 = o.x + r; k.z0 = o.z - r; k.z1 = o.z + r; k.y0 = o.y - 6; k.h = o.y + h; k.r = r; k.cx = o.x; k.cz = o.z; k.prop = prop; _add_col(k)

## 물건이 땅에 닿는 곳의 어두운 그늘
func _foot(x: float, z: float, r: float, k: float) -> void: _shade(x, z, r, r, r * 1.6 + .12, World.land(x, z) + .05, k, true)
func commit() -> void:
	if not lite:
		for v: Vector2 in _bins: _foot(v.x, v.y, .42, .6)
		for v: Vector2 in _hyd: _foot(v.x, v.y, .26, .6)
		for v: Array in _lamps: if v.size() < 4: _foot(v[0], v[1], .26, .6)
		for v: Array in _sigs: _foot(v[0], v[1], .28, .6)
		for v: Array in _kits: if String(v[0]) != "manhole": _foot(v[1], v[2], {bench = .7, mailbox = .5, newsbox = .45}.get(v[0], .18), .5)
	for k in _batches:
		var nm: String = k.get_slice("|", 0); var g: Geo = _batches[k]
		if g.p.is_empty(): continue
		var mi := MeshInstance3D.new(); mi.mesh = g.mesh(City._mats[nm])
		if lite or nm in ["mark", "sign", "ao", "litter", "road", "deck", "win", "board", "trim"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nm in ["prop", "board", "litter", "bush"]: mi.visibility_range_end = 75; mi.visibility_range_end_margin = 6
		if nm == "trim": mi.visibility_range_end = 95; mi.visibility_range_end_margin = 8
		if nm == "rail": mi.visibility_range_end = 150; mi.visibility_range_end_margin = 10
		if core and nm != "far": # 시골 고속도로: 멀리서는 상판만, 아주 멀면 그리지 않는다
			var q: PackedStringArray = k.split("|"); var cx := (int(q[1]) + .5) * 168; var cz := (int(q[2]) + .5) * 168
			if World.out(cx, cz): mi.visibility_range_end = 320.0 if nm in ["mark", "win", "prop"] else 1900.0; mi.visibility_range_end_margin = 20
		root.add_child(mi)
	_batches.clear()

static func make_chunk(cx: int, cz: int, lt: bool) -> Builder:
	var B := Builder.new(); B.lite = lt; B.ck = Vector2i(cx, cz); B._rng.seed = cx * 7919 + cz * 104729 + 3; B._dr.seed = cx * 31 + cz * 977 + 9; B.sites = Sites.new(B)
	var x0 := cx * CH - World.R; var z0 := cz * CH - World.R; B.bounds = Rect2(x0, z0, CH, CH); B.box = AABB(Vector3(x0 - 12, -26, z0 - 12), Vector3(CH + 24, 574, CH + 24))
	B._ground(x0, z0)
	if not stop: B._lots()
	if not stop: B._streets()
	if not stop: B.sites.build(); B._wild(x0, z0); B._ruts(); B._instances()
	B.commit(); B.sites.b = null; B.sites = null; B._batches = {}; B._mark = {}; B._trash = null; return B # 서로 붙들고 있으면 조각을 지워도 메모리가 남는다

# ---------- 땅 ----------
## World.land()와 똑같은 삼각형으로 땅을 그린다. lite는 15m 칸에 가장자리 치마를 단다
static func terrain(x0: float, z0: float, n: int, st: int, drop := 0.0, low := false) -> ArrayMesh:
	var p := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array(); var i0 := roundi((x0 - World.HX) / 5); var j0 := roundi((z0 - World.HZ) / 5); var N := World.HN; var H := World.hgt; var m := n + 1; var s := st * 5.0
	for j in m: for i in m:
		var a := mini(i0 + i * st, N - 1); var b := mini(j0 + j * st, N - 1); var h := H[b * N + a]
		if low: for u in range(maxi(0, b - st), mini(N, b + st + 1), 2): for v in range(maxi(0, a - st), mini(N, a + st + 1), 2): h = minf(h, H[u * N + v])
		p.append(Vector3(x0 + i * s, h - drop, z0 + j * s)); var e := st
		nn.append(Vector3(H[b * N + maxi(a - e, 0)] - H[b * N + mini(a + e, N - 1)], e * 10.0, H[maxi(b - e, 0) * N + a] - H[mini(b + e, N - 1) * N + a]).normalized())
	for j in n: for i in n: var a := j * m + i; ix.append_array([a, a + 1, a + m, a + 1, a + m + 1, a + m])
	if st > 1 and not low: # 이웃 조각과 칸 크기가 달라 생기는 틈을 가린다
		for q in n: for e in [[q + 1, q], [n * m + q, n * m + q + 1], [q * m, q * m + m], [q * m + m + n, q * m + n]]:
			var k := p.size(); for v: int in e: p.append(p[v] - Vector3(0, 3, 0)); nn.append(nn[v])
			ix.append_array([e[0], e[1], k, e[1], k + 1, k])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return me

func _ground(x0: float, z0: float) -> void:
	_add(terrain(x0, z0, 10, 3) if lite else terrain(x0, z0, 30, 1), Vector3.ZERO, City._mats.ground)

## 땅 모양을 따라 까는 네모 (빛 웅덩이처럼 넓은 것)
static func drape(g: Geo, x: float, z: float, r: float, up: float, c: Color, n := 4) -> void:
	var k := g.p.size()
	for j in n + 1: for i in n + 1: var u := float(i) / n; var v := float(j) / n; var a := x + (u * 2 - 1) * r; var b := z + (v * 2 - 1) * r; g.p.append(Vector3(a, World.land(a, b) + up, b)); g.n.append(Vector3.UP); g.u.append(Vector2(u, v)); g.c.append(c); g.t.append_array([1.0, 0.0, 0.0, 1.0])
	for j in n: for i in n: var a := k + j * (n + 1) + i; g.i.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])

# ---------- 건물 ----------
const ROOFS := ["#8a8c8c", "#6a6b6b", "#a9aaa6", "#7d7368", "#777c80"]
const NN := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
const RAIL := Vector4(0, .52, 1, 1); const GRATE := Vector4(0, 0, 1, .5)
var _oh := 0.0; var _sides: Array = [0] ## 가게가 있는 면

## 땅이 기울어도 뜨지 않게 건물 밑을 채운다
func base(w: float, d: float, c: Color) -> void: _b("far" if lite else "plain", 0, 0).box(0, -7, 0, w, 7.16, d, c, 0, 0, 0, 0, false)

func _lots() -> void:
	for j: int in World.lchunk.get(ck, []):
		if stop: return
		var l: Array = World.lots[j]; var k: String = l[5]; var w: float = l[3]; var d: float = l[4]; begin(l[0], l[1], l[2], l[6], j * 131 + 17); _sides = [0]
		if not lite and k in ["tower", "mid", "old", "beach"]: # 옆이나 뒤가 길을 보면 거기에도 가게를 낸다
			for s: int in [1, 2, 3]: var v := w2((NN[s] as Vector3).x * (w / 2 + 4), (NN[s] as Vector3).z * (d / 2 + 4)); if World.sdf(v.x, v.y) < 4.4: _sides.append(s)
		if Metro.lots.has(j): Metro.house(self, j, w, d)
		elif Bank.LOT.has(j): Bank.house(self, Bank.LOT[j], w, d)
		else: call("_lot_" + k, j, w, d)
		end()

## 위로 갈수록 좁아지는 높은 건물. 도심 한가운데일수록 높다
func _lot_tower(j: int, w: float, d: float) -> void:
	var o := F.origin; var c := maxf(1 - Vector2(o.x - 60, o.z - 300).length() / 420, 1 - Vector2(o.x - 20, o.z + 90).length() / 400); var q0 := R(); var q1 := R(); var h := 24 + maxf(c, 0) * 62 + R() * 26
	if posmod(j, 13) == 5 and c > .25 and minf(w, d) > 16: h = 118 + R() * 62
	var st := "glass" if q0 < .3 else ("deco" if q0 < .7 else ("office" if q0 < .86 else "brick")); var tint: String = pick(["#a8c9cf", "#8fb0bf", "#c0d3cf", "#9fb7a9"] if st == "glass" else (["#c98f74", "#b9785e", "#d6a98a"] if st == "brick" else ["#e8d9bd", "#d9cfc2", "#c9b49a", "#e6e0d6", "#cfc3ae"]))
	var bs := 9.9 if h < 100 else 13.0; base(w, d, Color("#9a958a")); _bld(0, 0, w - .5, d - .5, bs, "office" if st == "glass" else st, "#d9d2c6" if st == "glass" else tint, true)
	if st == "glass": # 곧게 선 유리 건물
		var a := w - 2.5 - q1 * 2.5; var b := d - 2.5 - q1 * 2.5; _bld(0, 0, a, b, h, st, tint)
		if h > 90: _b("far" if lite else "plain", 0, 0).box(0, h, 0, a * .55, 7, b * .55, Color("#6b767b")); _b("far" if lite else "plain", 0, 0).body([[h + 7, .5, .5], [h + 26, .08, .08]], Color("#c9ced0"), 2, 8)
	else:
		var y0 := bs; var k := .93; var tiers := 4 if h > 100 else (3 if h > 62 else 2)
		for q in tiers:
			var y1: float = h * float([.42, .7, .88, 1.0][q]) if tiers == 4 else (h * float([.55, .82, 1.0][q]) if tiers == 3 else h * float([.7, 1.0][q])); _tier(0, 0, w * k, d * k, y0, y1, st, tint); y0 = y1; k *= .8 if q else .86
		_crown(j, w * k / (.8 if tiers > 1 else 1.0), d * k / (.8 if tiers > 1 else 1.0), h, Color(tint), c)
	if World.sites.has("plaza") and Vector2(o.x - float(World.sites.plaza[0]), o.z - float(World.sites.plaza[1])).length() < 105: sites.screens(w - .5, d - .5, h if st == "glass" else h * .5)

## 네모뿔대: 비탈진 지붕. 위가 좁으면 뾰족하다
func _hip(g: Geo, y0: float, y1: float, w0: float, d0: float, w1: float, d1: float, c: Color) -> void:
	var A := []; var B := []
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]: A.append(Vector3(q.x * w0 / 2, y0, q.y * d0 / 2)); B.append(Vector3(q.x * w1 / 2, y1, q.y * d1 / 2))
	for q in 4: var e := posmod(q + 1, 4); g.face(A[q], A[e], B[e], B[q], c, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	g.flat(0, y1, 0, w1, d1, c)

## 높은 건물의 꼭대기. 대부분은 기계실과 물탱크 가림벽이 있는 평평한 지붕이고, 몇 채만 비탈진 구리 지붕이나 계단 모양 왕관을 얹는다
func _crown(j: int, w: float, d: float, h: float, tint: Color, c: float) -> void:
	if h < 46: return
	var g := _b("far" if lite else "plain", 0, 0); var st := _stone(tint); var dk := st.darkened(.24); var mt := Color("#75797a"); var u := hash(Vector2i(j, 77)); var t := posmod(u, 100); var m := minf(w, d)
	var cop := Color(["#7d9488", "#6f877c", "#5d5a50", "#63676a"][posmod(u >> 8, 4)]) # 바랜 구리, 납, 슬레이트
	if t < 52 or h < 62: # 물러난 기계실 한두 채와 환기 굴뚝
		var a := w * (.48 + posmod(u >> 4, 5) * .05); var b := d * (.46 + posmod(u >> 6, 5) * .05); var y := 3.4 + posmod(u >> 9, 4) * .9; var ox := (w - a) * .22 * (1 if u & 1 else -1)
		g.box(ox, h, 0, a, y, b, st.darkened(.08)); g.box(ox, h + y, 0, a + .5, .35, b + .5, dk)
		if u & 2: g.box(ox, h + y + .35, 0, a * .55, 2.4, b * .55, mt); g.box(ox, h + y + 2.75, 0, a * .58, .25, b * .58, mt.darkened(.3))
		for q in 3: g.box(-ox * 2.2 + (q - 1) * 1.9, h, d * .26, 1.3, 1.5 + q * .3, 1.3, mt.darkened(.1 * q))
		if h > 84 and u & 4: g.body([[h + y, .16, .16], [h + y + 13 + posmod(u >> 5, 9), .05, .05]], Color("#a9adae"), 2, 6)
	elif t < 72: # 계단처럼 물러나는 돌 왕관
		var y := h; var n := 3 + posmod(u, 2)
		for q in n: var k := .84 - q * .19; var e := 3.6 - q * .5; g.box(0, y, 0, w * k, e, d * k, st.darkened(.03 * q)); g.box(0, y + e - .3, 0, w * k + .35, .3, d * k + .35, dk); y += e
		if h > 80: g.body([[y, .5, .5], [y + 3, .28, .28], [y + 14 + (6 if h > 110 else 0), .05, .05]], Color("#a3a7a6"), 2, 8)
	elif t < 90: # 비탈진 금속 지붕과 그 위의 난간
		var y := h + 2.6; g.box(0, h, 0, w * .86, 2.6, d * .86, st); g.box(0, y - .3, 0, w * .9, .35, d * .9, dk); var e := m * (.34 + posmod(u >> 5, 3) * .1); _hip(g, y, y + e, w * .86, d * .86, w * .86 - m * .5, d * .86 - m * .5, cop)
		g.box(0, y + e, 0, w * .86 - m * .5, .5, d * .86 - m * .5, cop.darkened(.25)); g.box(0, y + e + .5, 0, m * .16, 2.2, m * .16, st.darkened(.15))
		if u & 1: _hip(g, y + e + 2.7, y + e + 4.4, m * .2, m * .2, .1, .1, cop)
	else: # 팔각 탑과 낮은 돔
		var r := m * .34; g.box(0, h, 0, w * .8, 2.2, d * .8, st); g.body([[h + 2.2, r, r], [h + 7.6, r, r]], st.darkened(.05), 2, 8); g.body([[h + 7.6, r * 1.08, r * 1.08], [h + 8.0, r * 1.08, r * 1.08]], dk, 2, 8)
		g.body([[h + 8.0, r * .98, r * .98], [h + 8 + r * .42, r * .86, r * .86], [h + 8 + r * .74, r * .55, r * .55], [h + 8 + r * .9, r * .16, r * .16]], cop, 2, 16); g.body([[h + 8 + r * .9, r * .13, r * .13], [h + 11 + r * .9, r * .1, r * .1], [h + 14 + r * .9, .05, .05]], st.darkened(.2), 2, 8)

func _lot_mid(_j: int, w: float, d: float) -> void:
	var h := 3.7 + 3.25 * (4 + posmod(_rng.randi(), 4)); var br := R() < .8; var c: String = pick(["#d6a98a", "#c98f74", "#b5694f", "#a85f4a", "#d9b48f", "#c27a5c"]) if br else pick(["#e9dcc3", "#d8dcd6", "#cfc3ae"]); base(w - .1, d, Color(c).darkened(.3)); _bld(0, 0, w - .1, d - .4, h, "brick" if br else "office", c, true)
	if br: _escape(0, 0, w, d - .4, h, 0, 3.9, w * -.14)

func _lot_old(_j: int, w: float, d: float) -> void:
	_old_h(); var c: String = pick(["#bd8468", "#a8705c", "#e2c49a", "#d99b76", "#b5694f", "#c98f74"]); base(w - .1, d, Color(c).darkened(.3)); _bld(0, 0, w - .1, d - .4, _oh, "brick", c, true)
	if R() < .5: _escape(0, 0, w, d - .4, _oh, 0, 3.9)

const ROW := ["#8a5a46", "#9c6a52", "#7a4a3a", "#a87a60", "#b5694f", "#8f6550", "#c49a7c"]
func _lot_row(j: int, w: float, d: float) -> void:
	var c := _soft(ROW[posmod((j * 3 + posmod(_dr.randi(), 2)), 7)], "brick"); var h := 9.75 + (posmod(hash(World.lots[j][8]), 2)) * 3.25 + (posmod(_dr.randi(), 3)) * .35; base(w, d, c.darkened(.35)); _brown(0, 0, w - .04, d, h, 0, c); box_col(0, 0, w, d, h + .15, -6.0, .5)

func _lot_beach(j: int, w: float, d: float) -> void: # 낮고 밝은 색의 바닷가 가게와 모텔
	var h := 3.7 + 3.25 * (1 + posmod(_rng.randi(), 3)); var c: String = pick(["#f0c9b0", "#cfe3dd", "#f3e3b4", "#e8b8a8", "#bcd6e2", "#f4efe2"]); base(w - .1, d, Color("#b9b1a0")); _bld(0, 0, w - .2, d - .3, h, "deco" if posmod(j, 3) else "office", c, true)

func _lot_sub(j: int, w: float, d: float) -> void: sites.house(j, w, d)
func _lot_fact(j: int, w: float, d: float) -> void: sites.works(j, w, d)

# ---------- 길 ----------
## 길 한 자리에 지역 좌표를 놓는다: x는 길을 따라, z는 길 오른쪽. 옛 길 폭(8m)에 맞춘 물건이 그대로 맞게 옆으로 민다
func _at(e: World.Edge, s: float, side: float, seed := 0) -> void:
	var q := e.at(s); var f := e.dir(s); var n := Vector2(-f.y, f.x); var v: Vector2 = (q[0] as Vector2) + n * side * (e.w - HR); var c: Vector2 = (q[0] as Vector2) + n * side * (e.w + 1.5); begin(v.x, v.y, atan2(n.x, n.y), World.land(c.x, c.y) if not e.up() else lerpf(e.h[0], e.h[-1], s / e.len), seed)

func own(v: Vector2) -> bool: return World.chunk_of(v.x, v.y) == ck

func _streets() -> void:
	for e: World.Edge in World.echunk.get(ck, []):
		if e.k in ["hw", "ramp"]: continue
		if not lite and e.k != "bridge": _paint(e)
		var a := maxf(e.sa, 4.0) + 6.5; var z := e.len - maxf(e.sb, 4.0) - 6.5
		if e.k == "bridge":
			if not lite: _bridge(e)
			continue
		var s := a; var q := 0; var n := int((z - a) / 9.0)
		if n < 1: continue
		var gap := (z - a) / n
		while q <= n:
			s = a + q * gap; var p: Vector2 = e.at(s)[0]
			if own(p): for side: float in [1.0, -1.0]: _slot(e, s, side, q + (0 if side > 0 else 2), hash(Vector3i(e.i, q, int(side))) & 0xffffff)
			q += 1
	if not lite: for z in Works.zones: if own(z.v): Works.build(self, z)
	if not lite: for q in Transit.stops: if own(q.v): Transit.build(self, q)
	if not lite: for n in World.nodes.size(): if World.sig[n] and own(World.nodes[n]): _signals(n)

## 길가 한 칸(9m): 가로등, 나무, 세운 차, 물건 가운데 무엇을 놓을까
func _slot(e: World.Edge, s: float, side: float, q: int, seed: int) -> void:
	var f := e.dir(s); var nn := Vector2(-f.y, f.x) * side; var c: Vector2 = (e.at(s)[0] as Vector2) + nn * (e.w + 6.0); var D := World.district(c.x, c.y); var o: Vector2 = (e.at(s)[0] as Vector2) + nn * (e.w + 1.0)
	if World.sdf(o.x, o.y) < .4 or not World.dry(c.x, c.y): return
	if D == "wild": _rural(e, s, side, q, seed); return
	_at(e, s, side, seed); var S := side; var r := R(); var r2 := R(); var r3 := R(); var bs := Transit.near_stop(o)
	if bs < 7.5: pass # 버스 정류장 자리
	elif posmod(q, 4) == 0: _lamps.append([0.0, S * (HR + .7), PI if S > 0 else 0.0])
	elif Bank.near(o): pass # 은행 앞은 비운다
	elif posmod(q, 4) and D in ["tower", "mid", "beach"] and r3 / .62 >= .62 and r3 / .62 < .68: pass # 노점 자리에는 나무를 심지 않는다
	elif r < (.8 if D in ["row", "tower", "mid"] else .35): _trees.append([0.0, S * (HR + 1.3), 0 if D != "beach" else 1])
	if lite or Bank.near(o): end(); return
	if bs > 21 and r2 < (.5 if D in ["row", "mid", "old", "beach"] else .22): # 세워 둔 차: 우측통행 방향
		var v := w2(4.3, S * 6.75); if World.on_way(v.x, v.y, 90.0).is_empty() and not Works.inside(v): park_spots.append({x = 4.3, z = S * 6.75, yaw = PI / 2 if S > 0 else -PI / 2})
	if bs > 7.5 and posmod(q, 4) and r3 < (.62 if D in ["tower", "old", "mid", "beach"] else .3): _item(D, S, q, r3 / .62 if D in ["tower", "old", "mid", "beach"] else .3 + r3 / .3 * .5, seed)
	if D == "old" and posmod(q, 3) == 0: _pole(e, s, side)
	end()

## 시골길: 전봇대, 반사 말뚝, 비탈 쪽 가드레일
func _rural(e: World.Edge, s: float, side: float, q: int, seed: int) -> void:
	if lite or e.dirt: return
	var f := e.dir(s); var n := Vector2(-f.y, f.x) * side; var v: Vector2 = e.at(s)[0]; var drop := World.land(v.x, v.y) - World.land(v.x + n.x * (e.w + 9), v.y + n.y * (e.w + 9))
	_at(e, s, side, seed); var g := _b("prop", 0, 0)
	if drop > 2.6 and e.k == "main": # 내리막 쪽
		var z := side * (HR + .5); g.box(0, .5, z, 9.1, .34, .07, Color("#b9bdbc")); g.box(0, .62, z - side * .04, 9.1, .06, .05, Color("#8f9594")); for u in [-3.0, 0.0, 3.0]: g.box(u, -.3, z + side * .08, .12, 1.12, .1, Color("#7c8482"))
		box_col(0, z, 9.0, .3, 1.0)
	elif posmod(q, 2) == 0: var z := side * (HR + .25); g.box(0, .1, z, .1, .95, .1, Color("#e6e4dc")); g.box(0, .86, z - side * .01, .11, .13, .11, Color("#e2662c"))
	if e.k == "main" and side > 0 and posmod(q, 3) == 0 and drop < 2: _pole(e, s, side)
	end()

## 전봇대와 다음 전봇대까지 늘어진 전선
func _pole(e: World.Edge, s: float, side: float) -> void:
	var iron := Color("#434b50"); var g := _b("plain", 0, 0); var z := side * (HR + 3.0); g.body([[.1, .17, .17, 2, z], [9.2, .11, .11, 2, z]], Color("#8d8a82"), 2, 7); g.box(2, 8.4, z, .1, .12, 1.7, iron); g.box(2.35, 6.9, z, .5, .8, .5, Color("#7f8a8c")); circle_col(2, z, .2, 9)
	var s2 := s + 27.0; if s2 > e.len - e.sb - 6: return
	var f := e.dir(s2); var v3: Vector2 = (e.at(s2)[0] as Vector2) + Vector2(-f.y, f.x) * side * (e.w + 3.0) + f * 2; var b := F.affine_inverse() * Vector3(v3.x, World.land(v3.x, v3.y) + 8.6, v3.y); var a := Vector3(2, 8.6, z)
	for w in 3: for q in 6:
		var o := Vector3(0, 0, (w - 1) * .75); var f0 := q / 6.0; var f1 := (q + 1) / 6.0; var p0 := a.lerp(b, f0) + o - Vector3(0, sin(f0 * PI) * .9, 0); var p1 := a.lerp(b, f1) + o - Vector3(0, sin(f1 * PI) * .9, 0)
		for m: int in [1, -1]: g.quad((p0 + p1) / 2, (p1 - p0) / 2 * m, Vector3(0, .02, 0), Vector3(0, 0, 1), Color("#1c1f21"))

func _bridge(e: World.Edge) -> void:
	var s := 20.0
	while s < e.len - 12:
		var p: Vector2 = e.at(s)[0]
		if own(p):
			for side: float in [1.0, -1.0]: var v := e.way.at(s); var f := e.dir(s); var n := Vector2(-f.y, f.x) * side; var c := p + n * (e.way.hw - .5); _lamps.append([c.x, c.y, atan2(-n.x, -n.y), v[2]])
		s += 32.0

## 차선, 횡단보도, 정지선, 맨홀, 땜질 자국, 연석. 길을 따라 휘고 땅을 따라 오르내린다
func strip(e: World.Edge, s0: float, s1: float, o0: float, o1: float, c: Color, up := .03, m := "mark") -> void:
	if s1 - s0 < .02: return
	var mid: Vector2 = e.at((s0 + s1) / 2)[0]; var g := _b(m, mid.x, mid.y); var n := maxi(1, ceili((s1 - s0) / 3.0)); var pl := Vector3.ZERO; var pr := Vector3.ZERO
	for q in n + 1:
		var s := lerpf(s0, s1, float(q) / n); var v: Vector2 = e.at(s)[0]; var f := e.dir(s); var r := Vector2(-f.y, f.x); var a := v + r * o0; var b := v + r * o1; var A := Vector3(a.x, World.land(a.x, a.y) + up, a.y); var B := Vector3(b.x, World.land(b.x, b.y) + up, b.y)
		if q: g.face(pr, B, A, pl, c, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		pl = A; pr = B

func _paint(e: World.Edge) -> void:
	if e.dirt: return
	var yel := Color("#cfa03c"); var wh := Color("#cbc8bf"); var a := maxf(e.sa, 1.0); var z := e.len - maxf(e.sb, 1.0); var A := 4.8 if World.sig[e.a] else 0.0; var Z := 4.8 if World.sig[e.b] else 0.0; var s := a + A
	var main := e.k == "main"; var D: Vector2 = e.at(e.len / 2)[0]; var sub := World.district(D.x, D.y) == "sub"
	while s < z - Z - .5:
		var t := minf(s + 12, z - Z); var p: Vector2 = e.at((s + t) / 2)[0]
		if own(p):
			if main: strip(e, s, t, .06, .165, yel); strip(e, s, t, -.165, -.06, yel); for q: float in [-1, 1]: strip(e, s, t, q * (e.w - 2.34), q * (e.w - 2.24), wh)
			elif not sub:
				strip(e, s, t, -.055, .055, yel)
				if e.w > 6.5: for q: float in [-1, 1]: strip(e, s, minf(s + 5, t), q * (e.w - 2.25), q * (e.w - 2.15), wh)
			else: strip(e, s, minf(s + 3.5, t), -.06, .06, yel)
		s = t
	for en in 2: # 신호가 있는 교차로: 횡단보도와 정지선
		if not World.sig[e.a if en == 0 else e.b] or z - a < 16: continue
		var c: Vector2 = e.at(a + 2 if en == 0 else z - 2)[0]
		if not own(c): continue
		var n := int((e.w * 2 - 1.2) / 1.2); var s0 := a + .6 if en == 0 else z - 3.6
		for q in n: var o := -e.w + .9 + q * 1.2; strip(e, s0, s0 + 3, o, o + .55, wh)
		var l := s0 + 3.7 if en == 0 else s0 - 1.1
		if not (e.one and en == 0): strip(e, l, l + .4, -e.w + .5 if en == 0 else .3, -.3 if en == 0 else e.w - .5, wh)

## 신호등: 들어오는 길마다 건너편 오른쪽 모서리에 선다
func _signals(n: int) -> void:
	var v := World.nodes[n]
	for i: int in World.adj[n]:
		var e := World.edges[i]
		if e.k in ["hw", "ramp"] or (e.one and e.a == n): continue
		var d := -World.out_dir(e, n); var r := Vector2(-d.y, d.x); var p := v + r * (e.w + 1.0) + d * 3; var k := 0
		while k < 40 and World.sdf(p.x, p.y) < .8: p += d * .7 + r * .1; k += 1
		if k < 40 and World.on_way(p.x, p.y, 90.0).is_empty(): _sigs.append([p.x, p.y, atan2(-d.x, -d.y), e.pa if e.a == n else e.pb, posmod(i * 7, 18)])

## 길가 물건 하나. 지역 좌표의 x=0 자리에 놓는다
func _item(D: String, s: float, q: int, k: float, seed: int) -> void:
	var wood := Color("#9a6f48"); var iron := Color("#434b50"); var T := [0.0]; var at := func(t: float, o: float) -> Vector2: return Vector2(t - float(T[0]), s * o)
	var put := func(t: float, o: float, y: float, l: float, h: float, w: float, c: Color, m := "plain") -> void: var v: Vector2 = at.call(t, o); _b(m, v.x, v.y).box(v.x, y, v.y, l, h, w, c)
	if k < .24: # 벤치
		_kit("bench", at.call(0.0, 9.0), 0.0 if s > 0 else PI); box_col(0, s * 9.05, 1.8, .5, .9)
	elif k < .33: # 신문 판매함
		for e in 2: var c: Color = Color(pick(["#a83226", "#2c528a", "#c48f35", "#d8d4c8"])) if e else Color("#2c6a4c"); _kit("newsbox", at.call(-.3 + e * .62, 9.0), 0.0 if s > 0 else PI, c)
		box_col(0, s * 9.0, 1.0, .5, 1.6)
	elif k < .47: # 화단
		put.call(0.0, 9.2, .15, 3.2, .42, .8, Color("#8f8a80")); put.call(0.0, 9.2, .5, 3.0, .1, .62, Color("#4a3a2c"))
		for e in 7: bush(Vector3(-1.25 + e * .42, .78 + R() * .1, s * 9.2), .3, Color(pick(["#4f7a45", "#5f8a4a", "#6d9450", "#a86a6e"])))
		box_col(0, s * 9.2, 3.2, .8, .7)
	elif k < .55: for e in 4: _kit("bollardy" if D == "fact" else "bollard", at.call(-2.25 + e * 1.5, 8.55), 0.0)
	elif k < .62 and D in ["tower", "old", "mid"] and posmod(seed, 3) == 0: _subway(at, 0, 0.0, 9.65, seed); T[0] = 0.0
	elif k < .68 and D in ["tower", "mid", "beach"]: _cart(at, int(s), 0.0, seed)
	elif k < .74: _mailbox(at, put, s)
	elif k < .84: _bins.append(at.call(0.0, HR + 1.1)); _hyd.append(at.call(2.4, HR + .75))
	else: _post(at, s, 2.6, Rect2(4, 580, 120, 156) if posmod(q, 2) else Rect2(132, 580, 120, 156))
	if D in ["tower", "mid", "old"] and k < .5: T[0] = 0.0; _meter(at, put, s, 3.2)
	if D != "fact" and posmod(seed, 5) == 0: var o := Vector2(3, s * 2.3); vents.append(Vector3(o.x, 0, o.y)); _kit("manhole", o, seed * .7)

func _post(at: Callable, s: float, y: float, r: Rect2) -> void:
	var face := Vector2(-s, 0); var v: Vector2 = at.call(0.0, HR + .75); _b("prop", v.x, v.y).body([[.15, .035, .035, v.x, v.y], [y + .5, .035, .035, v.x, v.y]], Color("#5a6266"), 2, 6); _road_sign(v + face * .05, face, y, .3, .39, r); _b("prop", v.x, v.y).box(v.x + face.x * .018, y - .38, v.y, .02, .76, .58, Color("#8d9496"))

func _meter(at: Callable, put: Callable, _s: float, t: float) -> void:
	_kit("parkmeter", at.call(t, HR + .5), PI if _s > 0 else 0.0)

func _mailbox(at: Callable, put: Callable, s: float) -> void:
	var v: Vector2 = at.call(0.0, HR + 1.0); _kit("mailbox", v, PI if s > 0 else 0.0); box_col(v.x, v.y, .55, .55, 1.4)
	for f: float in [1.0, -1.0]: _road_sign(v + Vector2(f * .266, 0), Vector2(f, 0), .74, .19, .095, Rect2(0, 744, 256, 128))

# ---------- 숲과 풀 ----------
## 건물이 없는 풀밭과 숲에 나무를 흩는다. 간단한 모양과 자세한 모양이 같은 자리를 쓴다
func _wild(x0: float, z0: float) -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = hash(ck) + 3; var foot := []; var near_ := []; var n := 15 if not World.out(x0 + CH / 2, z0 + CH / 2) else 24; var c := CH / n
	for a in range(-1, 2): for b in range(-1, 2): near_.append_array(World.side.get(ck + Vector2i(a, b), []))
	for a in range(-1, 2): for b in range(-1, 2): for j in World.lchunk.get(ck + Vector2i(a, b), []): foot.append(World.lots[j])
	var yard := World.courts.filter(func(q: Dictionary) -> bool: return (q.at as Vector2).distance_to(Vector2(x0 + CH / 2, z0 + CH / 2)) < CH * .8 + 24)
	for e in World.walks.get(ck, []): # 공원 산책로 가의 가로등, 벤치, 가로수
		if not World.on_way(e[1], e[2], World.land(e[1], e[2]) + 9).is_empty(): continue
		match String(e[0]):
			"lamp": _lamps.append([e[1], e[2], e[3]])
			"bench":
				if not lite: _kit("bench", Vector2(e[1], e[2]), e[3]); circle_col(e[1], e[2], .55, World.land(e[1], e[2]) + .9)
			"tree": _trees.append([e[1], e[2], 3])
	for a in n: for b in n:
		var x := x0 + (a + rg.randf()) * c; var z := z0 + (b + rg.randf()) * c; var k := rg.randf(); var h := World.land(x, z); var kind := 0 if rg.randf() < (.84 if World.prk[World._p(x, z)] == 1 else .6 if not World.out(x, z) else clampf(.75 - h / 160.0, .06, .7) * (.45 if x < -1500 else 1.0)) else 1
		if h < 1.9 or World.sdf(x, z) < 4 or World.walk(x, z) < 7.5: continue
		var far_ := World.out(x, z); var pk := World.prk[World._p(x, z)]
		if pk == 20 or World.soil(x, z, 0) > 60 or World.soil(x, z, 1) > 80 or World.soil(x, z, 2) > 60: continue
		var p := .78 if World.soil(x, z, 3) > 120 else .02 + .05 * float(h > 40) if far_ else (.34 if pk else (.3 if World.district(x, z) == "sub" else .16)); if h > 45 and not pk and not far_: p = .8
		if far_ and (h > 285 + 40 * rg.randf() or World.wild(x, z, 1) > 20 or World.wild(x, z, 0) > 90): p = 0
		if k > p or World.normal(x, z).y < .72: continue
		var ok := true
		for l in foot:
			var d := Vector2(x - float(l[0]), z - float(l[1]))
			if d.length_squared() < 700 and absf(d.x * cos(l[2]) - d.y * sin(l[2])) < float(l[3]) / 2 + 2.2 and absf(d.x * sin(l[2]) + d.y * cos(l[2])) < float(l[4]) / 2 + (9.0 if String(l[5]) == "sub" else 3.4): ok = false; break
		for e in World.sites: var s: Array = World.sites[e]; if ok and Vector2(x - float(s[0]), z - float(s[1])).length() < float({stad = 84.0, pond = 19.0, wheel = 34.0, coaster = 66.0, college = 58.0}.get(e, 14.0)): ok = false
		if far_ and ok: for i in World.spots.size(): var s: Array = World.lay(i); if (s[0] as Vector2).distance_squared_to(Vector2(x, z)) < pow(World.ROOM[World.spots[i][0]], 2) * 1.1: ok = false
		if ok and far_: for q in near_: if (q[0] as Vector2).distance_squared_to(Vector2(x, z)) < pow(World.SIDE[q[2]], 2): ok = false
		for q in yard: var v := World.on_court(q, x, z); if absf(v.x) < 18 and absf(v.y) < 12.5: ok = false
		if ok and World.on_way(x, z, h + 9).is_empty(): _trees.append([x, z, kind])
	if World.out(x0 + CH / 2, z0 + CH / 2): _hedges(x0, z0)
	if World.out(x0 + CH / 2, z0 + CH / 2): # 산길 한가운데 선 나무는 뺀다
		var box := Rect2(x0, z0, CH, CH).grow(6)
		for T: Array in World.trails: for i in T.size() - 1:
			if box.intersects(Rect2(T[i], Vector2.ZERO).expand(T[i + 1]).grow(.1)): _trees = _trees.filter(func(q): return Vector2(q[0], q[1]).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(q[0], q[1]), T[i], T[i + 1])) > 2.4)
	if lite: return
	var S: Dictionary = City.shared; var far_ := World.out(x0 + CH / 2, z0 + CH / 2); var cells := {} # Vector3i(칸, 종류): 종류 0 풀 띠, 1 고사리, 2와 3 덤불, 4부터 바위
	var add := func(kind: int, x: float, y: float, z: float, bs: Basis, c: Color, st: int) -> void:
		var w := 50.0 if kind < 4 or kind in [11, 13] else CH; var k := Vector3i(floori(x / w), floori(z / w), kind) # 바위는 조각마다 한 묶음
		if not cells.has(k): cells[k] = []
		cells[k].append([Transform3D(bs, Vector3(x, y, z)), c, st])
	for q in yard: # 농구장: 풀을 걷고, 기둥과 철망에 부딪히게 한다
		begin(q.at.x, q.at.y, q.yaw, q.y); clear_grass(0, 0, 32, 20); end()
		if World.chunk_of(q.at.x, q.at.y) == ck: begin(q.at.x, q.at.y, q.yaw, q.y); Hoops.solid(self); end()
	for q in 3600:
		var x := x0 + rg.randf() * CH; var z := z0 + rg.randf() * CH; var h := hash(Vector2(x, z)); var y := World.land(x, z); var g := growth(x, z, y, h)
		if g.is_empty() or bare.has(Vector2i(roundi(x), roundi(z))) or World.sdf(x, z) < 3.5 or World.wild(x, z, 1) > 25 and posmod(q, 3) or not World.out(x, z) and World.soil(x, z, 3) < 120: continue # 깎은 잔디밭은 발밑의 촘촘한 풀(City.update_lawn)만 심는다
		var wood := World.soil(x, z, 3) > 120; var u := rg.randf(); if far_ and not wood and sin(x * .19 + sin(z * .12) * 2.4) + cos(z * .23 + sin(x * .1) * 2.4) < -.55 + (h & 31) * .02: continue # 풀은 무리 지어 난다
		if u > .5 and World.district(x, z) == "sub": continue
		if not World.on_way(x, z, y + 3).is_empty(): continue
		var s := .8 + rg.randf() * .7; var kind := 0; if u < (.10 if wood else .0): kind = 1
		elif wood and u < .14: kind = 11
		elif u < (.18 if wood else .012 if far_ else .0): kind = 2 + (floori(x / 50) * 3 + floori(z / 50) * 5 & 1) # 한 칸에 덤불은 한 가지
		var cl: Color = g[3]; if kind: cl = Color("#e8ecd8").darkened(rg.randf() * .25) if kind == 1 else Color(["#e6e6d0", "#dfe0c0", "#e8d8b8"][posmod(h, 3)]).darkened(rg.randf() * .2); s *= 1.0 + rg.randf() * .5; g = [0, 1.0, 1.0]
		add.call(kind, x, y - .02, z, Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(s * float(g[1]), s * float(g[2]), s * float(g[1]))), cl, g[0])
	if far_: for q in 130: # 바위: 산비탈, 황무지, 물가에 많다
		var x := x0 + rg.randf() * CH; var z := z0 + rg.randf() * CH; var y := World.land(x, z); if y < .8 or World.sdf(x, z) < 6 or World.wild(x, z, 1) > 25 or World.wild(x, z, 2) > 40 or World.soil(x, z, 0) > 30 or World.soil(x, z, 2) > 40: continue
		var red := World.wild(x, z, 0) > 60; var wood := World.soil(x, z, 3) > 120; var st := World.normal(x, z); var p := .5 if red else clampf((1.0 - st.y) * 3.0 + y / 700.0 + (.10 if wood else .015) + (.25 if y < 2.4 else 0.0), 0, .8); if rg.randf() > p or not World.on_way(x, z, y + 6).is_empty(): continue
		var ok := true; for i in World.spots.size(): var sp: Array = World.lay(i); if (sp[0] as Vector2).distance_squared_to(Vector2(x, z)) < pow(World.ROOM[World.spots[i][0]], 2): ok = false
		if not ok: continue
		var k: int = 5 if wood and rg.randf() < .25 else 6 if wood and rg.randf() < .3 else ([0, 4][posmod(rg.randi(), 2)] if red else posmod((ck.x * 2 + ck.y + 2 * (posmod(rg.randi(), 2))), 5)); var s := pow(rg.randf(), 3.0) * (2.6 if y > 60 or red else 1.2) + .3; if k > 4: s = .7 + rg.randf() * .5
		var cl := Color("#e8a888") if red else Color.WHITE.darkened(rg.randf() * .2); var up := Vector3.UP.lerp(st, .8 if k != 5 else .2).normalized(); var yw := rg.randf() * TAU; var bx := Vector3(cos(yw), 0, sin(yw)); bx = (bx - up * bx.dot(up)).normalized(); add.call(4 + k, x, y - .08 * s, z, Basis(bx, up, bx.cross(up)).scaled(Vector3(s, s * (.8 + rg.randf() * .4), s)), cl, 8 if wood else 0)
		if s > .75 and k != 6: circle_col(x, z, s * .75, y + s * .75)
	if far_: _floor(x0, z0, rg, add)
	for e in _set: var o: Vector3 = e[1].origin; add.call(e[0], o.x, o.y, o.z, e[1].basis, Color.WHITE, 0)
	for k: Vector3i in cells:
		var l: Array = cells[k]; var tm := Geo.multi(root, [S.tuft, S.fern, S.shrub, S.shrub2, S.r0, S.r1, S.r2, S.r3, S.r4, S.st, S.log, S.sapling, S.dt, S.twig, S.fall][k.z], 0, true, k.z > 1 and k.z != 13); tm.use_custom_data = true; tm.instance_count = l.size(); var lo := INF; var hi := -INF
		for q in l.size(): var T: Transform3D = l[q][0]; tm.set_instance_transform(q, T); tm.set_instance_color(q, l[q][1]); tm.set_instance_custom_data(q, Color(float(l[q][2]) / 8.0, 0, 0, 0)); lo = minf(lo, T.origin.y); hi = maxf(hi, T.origin.y)
		var w := 50.0 if k.z < 4 or k.z in [11, 13] else CH; tm.custom_aabb = AABB(Vector3(k.x * w - 3, lo - 3, k.y * w - 3), Vector3(w + 6, hi - lo + 8, w + 6)); root.get_child(-1).visibility_range_end = 95.0 if k.z == 0 else 75.0 if k.z == 1 else 105.0 if k.z < 4 or k.z == 11 else 60.0 if k.z == 13 else 140.0 if k.z > 11 else 230.0

	if far_: _crops(x0, z0)
	_set.clear()
## 숲 바닥: 떨어진 가지, 부러진 줄기, 쓰러진 소나무
func _floor(x0: float, z0: float, rg: RandomNumberGenerator, add: Callable) -> void:
	for q in 90:
		var x := x0 + rg.randf() * CH; var z := z0 + rg.randf() * CH; var u := rg.randf(); var yw := rg.randf() * TAU; var s := .8 + rg.randf() * .5
		if World.soil(x, z, 3) < 120 or World.soil(x, z, 0) > 30: continue
		var y := World.land(x, z); if y < 1.2 or World.sdf(x, z) < 7 or World.wild(x, z, 1) > 25 or World.wild(x, z, 2) > 40 or not World.on_way(x, z, y + 6).is_empty() or bare.has(Vector2i(roundi(x), roundi(z))): continue
		var n := World.normal(x, z); var d := Vector3(sin(yw), 0, cos(yw)); var kind := 13 if u < .62 else 12 if u < .84 else 14
		if kind != 13: # 긴 것은 양 끝 땅에 걸쳐 눕힌다. 산길과 야영지는 비운다
			var L := (4.0 if kind == 12 else 13.0) * s; var a := Vector3(x, 0, z) - d * L / 2; var b := Vector3(x, 0, z) + d * L / 2; a.y = World.land(a.x, a.z); b.y = World.land(b.x, b.z); var ok := absf((a.y + b.y) / 2 - y) < .35 and n.y > .8 and a.y > 1 and b.y > 1
			for v: Vector3 in [a, Vector3(x, y, z), b]: ok = ok and World.sdf(v.x, v.z) > 7 and World.wild(v.x, v.z, 2) < 40 and World.on_way(v.x, v.z, v.y + 6).is_empty()
			for i in World.spots.size(): if (World.lay(i)[0] as Vector2).distance_to(Vector2(x, z)) < float(World.ROOM[World.spots[i][0]]) + L / 2: ok = false
			for T: Array in World.trails: for i in T.size() - 1: if ok and Geometry2D.get_closest_point_to_segment(Vector2(x, z), T[i], T[i + 1]).distance_to(Vector2(x, z)) < L / 2 + 2: ok = false
			for t in _trees: if ok and Geometry2D.get_closest_point_to_segment(Vector2(t[0], t[1]), Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(Vector2(t[0], t[1])) < .8: ok = false
			if not ok: continue
			var f := (b - a).normalized(); var r := Vector3.UP.cross(f).normalized(); var up := f.cross(r)
			if kind == 12: add.call(12, x, (a.y + b.y) / 2 + .06 * s, z, Basis(f, up, f.cross(up)).scaled(Vector3(s, s, s)), Color.WHITE, 8)
			else: add.call(14, a.x, a.y + .09, a.z, Basis(r, f, r.cross(f)).scaled(Vector3(.78, .78, .78) * s), Color.WHITE, 8)
			var m := maxi(2, int(L / .9)); for i in m + 1: var v := a.lerp(b, (i + .0) / m); circle_col(v.x, v.z, .34 if kind == 12 else .26, v.y + (.75 if kind == 12 else .42))
		else: var bx := (d - n * d.dot(n)).normalized(); add.call(13, x, y, z, Basis(bx, n, bx.cross(n)).scaled(Vector3(s, s, s)), Color.WHITE.darkened(rg.randf() * .25), 0)

## 밭 가장자리: 한쪽은 바람막이 나무와 덤불, 나머지는 철사 울타리
## 흙길 지름길과 흙길 경주장에 파인 바퀴 자국 두 줄. 군데군데 옅어진다
func _ruts() -> void:
	if lite: return
	for l: Array in [World.cuts, World.rings]: for c: Dictionary in l:
		var P: Array = c.p; var n := P.size()
		for q in n - 1:
			var m: Vector2 = ((P[q] as Vector2) + (P[q + 1] as Vector2)) / 2; if not own(m) or not World.on_way(m.x, m.y, 200.0).is_empty(): continue
			var f0: Vector2 = ((P[mini(q + 1, n - 1)] as Vector2) - (P[maxi(q - 1, 0)] as Vector2)).normalized(); var f1: Vector2 = ((P[mini(q + 2, n - 1)] as Vector2) - (P[q] as Vector2)).normalized(); var g := _b("ao", m.x, m.y); var st := maxi(1, ceili((P[q] as Vector2).distance_to(P[q + 1]) / 1.8))
			for s: float in [-1, 1]:
				var k0 := g.p.size()
				for i in st + 1:
					var t := float(i) / st; var f := f0.lerp(f1, t).normalized(); var r := Vector2(-f.y, f.x); var a := .16 + .26 * (.5 + .5 * sin((q + t) * .7 + s * 3.0) * sin((q + t) * .23))
					for e in 4: var v: Vector2 = (P[q] as Vector2).lerp(P[q + 1], t) + r * (s * .84 + float([-.36, -.15, .15, .36][e])); g.p.append(Vector3(v.x, World.land(v.x, v.y) + .035, v.y)); g.n.append(Vector3.UP); g.u.append(Vector2.ZERO); g.c.append(Color(.07, .045, .03, a if e in [1, 2] else 0.0)); g.t.append_array([1.0, 0.0, 0.0, 1.0])
				for i in st: for e in 3: var z := k0 + i * 4 + e; g.i.append_array([z, z + 5, z + 1, z, z + 4, z + 5])

func _hedges(x0: float, z0: float) -> void:
	var R2 := Rect2(x0, z0, CH, CH); var o := R2.get_center()
	for f in World.fields:
		var c := Vector2(f[0], f[1]); if c.distance_to(o) > (float(f[3]) + float(f[4])) / 2 + 110: continue
		var U := Vector2(cos(-float(f[2])), sin(-float(f[2]))); var V := Vector2(-U.y, U.x); var hh := hash(c)
		for s in 4:
			var a: Vector2 = c + (U * float(f[3]) / 2 * (1 if posmod(s, 2) else -1) if s < 2 else V * float(f[4]) / 2 * (1 if posmod(s, 2) else -1)); var d := V if s < 2 else U; var L: float = f[4] if s < 2 else f[3]; var out_ := (a - c).normalized(); a += out_ * 2.6; var wood := s == posmod(hh, 4) or s == posmod(hh >> 4, 4)
			var st := 5.0 if wood else 4.0; var n := int(L / st); var last := Vector3.INF
			for q in n + 1:
				var v := a + d * (q * st - L / 2); if not R2.has_point(v): last = Vector3.INF; continue
				var h := hash(v.round()); var y := World.land(v.x, v.y)
				if y < 2.2 or World.sdf(v.x, v.y) < 5.5 or World.wild(v.x, v.y, 2) > 40 or World.wild(v.x, v.y, 1) > 25 or not World.on_way(v.x, v.y, y + 9).is_empty(): last = Vector3.INF; continue
				var ok := true
				for a2 in range(-1, 2): for b2 in range(-1, 2): for e in World.side.get(ck + Vector2i(a2, b2), []): if (e[0] as Vector2).distance_squared_to(v) < pow(World.SIDE[e[2]], 2): ok = false
				if not ok: last = Vector3.INF; continue
				if wood:
					var w := v + out_ * ((h & 15) / 6.0 - 1.2); if posmod(h, 3) == 0: _trees.append([w.x, w.y, 0 if posmod(h, 12) else 1])
					elif not lite: bush(Vector3(w.x, World.land(w.x, w.y) + .6, w.y), .7 + (h >> 5 & 15) / 28.0, Color("#5c7549"))
				elif not lite:
					var p := Vector3(v.x, y, v.y); var g := _b("prop", v.x, v.y); g.box(p.x, y - .3, p.z, .1, 1.55, .1, Color("#7a6852").darkened((h & 7) * .03))
					if last != Vector3.INF: for t: float in [.45, .8, 1.12]: var m := (p + last) / 2 + Vector3.UP * t; var sd := (p - last) / 2; var nn := Vector3(sd.z, 0, -sd.x).normalized(); g.quad(m, sd, Vector3(0, .009, 0), nn, Color("#9a9a94")); g.quad(m, -sd, Vector3(0, .009, 0), -nn, Color("#9a9a94"))
					last = p
## 밭의 작물: 이랑을 따라 3.6 m씩 심는다. 밀, 푸른 채소, 옥수수
func _crops(x0: float, z0: float) -> void:
	var seen := {}; for a in 16: for b in 16: var x := x0 + a * 10.0; var z := z0 + b * 10.0; if World.wild(x, z, 1) > 25: seen[World.wild(x, z, 3)] = true
	var cells := {}; var o := Vector2(x0 + CH / 2, z0 + CH / 2)
	for an: int in seen:
		var a := an / 255.0 * PI; var d := Vector2(cos(a), sin(a)); var n := Vector2(-d.y, d.x); var r0 := int((o.dot(n) - 107) / .8); var l0 := int((o.dot(d) - 107) / 3.6)
		for i in 268: for j in 60:
			var v := n * (r0 + i) * .8 + d * ((l0 + j) * 3.6 + (i & 3) * .9); if v.x < x0 or v.y < z0 or v.x >= x0 + CH or v.y >= z0 + CH or World.wild(v.x, v.y, 3) != an: continue
			var f := World.wild(v.x, v.y, 1); var k := int(f / 45.0 - .1); if f < 25 or k == 3 or k > 4 or posmod(i, 2) and k <= 1 or posmod(r0 + i, 2) and k > 1 or World.sdf(v.x, v.y) < 2.4: continue
			if World.wild(v.x + d.x * 1.8, v.y + d.y * 1.8, 1) < 25 or World.wild(v.x - d.x * 1.8, v.y - d.y * 1.8, 1) < 25: continue
			var h := hash(v); var y := World.land(v.x, v.y); var y1 := World.land(v.x + d.x, v.y + d.y); var c := Vector2i(floori(v.x / 50), floori(v.y / 50)); if not cells.has(c): cells[c] = []
			var s: Vector2 = [Vector2(1.5, 1.5), Vector2(1.5, 1.5), Vector2(.7, .85), Vector2.ONE, Vector2(1.0, 3.2)][k]; var e: float = .85 + (h & 255) / 850.0
			cells[c].append([Transform3D(Basis(Vector3(d.x, y1 - y, d.y), Vector3(0, s.y * e, 0), Vector3(-n.x, 0, -n.y) * s.x), Vector3(v.x, y - .04, v.y)), [Color("#d8b468"), Color("#d8b468"), Color("#b6dc84"), Color.WHITE, Color("#c8d878")][k].darkened((h >> 8 & 7) * .02), [3, 3, 0, 0, 2][k]])
	for c: Vector2i in cells:
		var l: Array = cells[c]; var tm := Geo.multi(root, City.shared.row, 0, true, false); tm.use_custom_data = true; tm.instance_count = l.size(); var y := World.land(c.x * 50 + 25, c.y * 50 + 25); tm.custom_aabb = AABB(Vector3(c.x * 50 - 3, y - 14, c.y * 50 - 3), Vector3(56, 30, 56)); root.get_child(-1).visibility_range_end = 120.0
		for q in l.size(): tm.set_instance_transform(q, l[q][0]); tm.set_instance_color(q, l[q][1]); tm.set_instance_custom_data(q, Color(float(l[q][2]) / 8.0, 0, 0, 0))

## 이 자리에 자라는 풀: [띠 번호, 폭, 키, 색]. 없으면 빈 배열
static func growth(x: float, z: float, y: float, h: int) -> Array:
	if y < 2.0 or y > 300 or World.soil(x, z, 0) > 30 or World.soil(x, z, 1) > 60 or World.soil(x, z, 2) > 40: return []
	var r := (h >> 5) & 63; var c := Color(["#eef2dc", "#f6f2d8", "#e2ead0", "#fbf4da"][r & 3])
	if World.walk(x, z) < .5: return []
	if not World.out(x, z): return [r & 1, 1.05, .30, Color(.80, 1.02, .82) * (1.0 - (r & 3) * .04)] if World.soil(x, z, 3) < 120 else [1 if r < 20 else 5, .36, .42, Color("#dcec9c").darkened((r & 3) * .04)]
	var f := World.wild(x, z, 1)
	if f > 25:
		var k := int(f / 45.0 - .1); if k == 3 or World.wild(x, z, 2) > 40: return []
		return [2, 1.0, 1.0, Color("#e2cf86")] if k >= 5 else [] # 줄 맞춘 작물은 _crops가 심는다
	if World.wild(x, z, 2) > 60 and World.sdf(x, z) < 2.6: return []
	if World.wild(x, z, 0) > 60: return [3, .7, .8, Color("#b99368")] if r < 9 else []
	if World.soil(x, z, 3) > 120: # 숲: 고사리 풀, 쐐기풀, 풀이 저마다 무리를 짓고 사이는 낙엽만 남는다
		var m := sin(x * .13 + sin(z * .09) * 2.0) + cos(z * .15 + sin(x * .07) * 2.0) + (r & 15) * .03
		return [6, 1.0, .95, c.darkened(.10)] if m > 1.15 else [5, 1.0, .95, c.darkened(.12)] if m > .45 else [1, 1.0, .9, c.darkened(.12)] if m > -.1 else [7, .8, .6, c.darkened(.2)] if r < 9 else []
	if y > 150: return [3 if r < 26 else 7 if r < 36 else 2, .9, .7, Color("#b8ac80")] if r < 44 else []
	return [[1, 1, 2, 2, 3, 1, 2, 0][int((sin(x * .021) + cos(z * .017)) * 2 + 4 + (r & 3)) & 7], 1.0, .95, Color("#cdca96")]

# ---------- 건물의 부분 ----------
func _sign(x: float, z: float, w: float, d: float, side: int, y: float, k: int) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var hw := minf(3, (d if posmod(side, 2) else w) / 2 - .5)
	var o := Vector3(x, y, z) + nn * ((w if posmod(side, 2) else d) / 2 + .32)
	var uv := Vector4(posmod(k, 4) / 4.0 + .002, 1 - ((k >> 2) + 1) / 16.0 + .001, (posmod(k, 4) + 1) / 4.0 - .002, 1 - (k >> 2) / 16.0 - .001)
	var a := Vector3(nn.z, 0, -nn.x); var g := _b("plain", x, z); var e := (a.abs() * (hw * 2 + .16)) + nn.abs() * .3
	g.box(o.x - nn.x * .17, y - hw / 4 - .08, o.z - nn.z * .17, e.x, hw / 2 + .16, e.z, Color("#3a3f42"))
	_b("sign", x, z).quad(o, a * hw, Vector3(0, hw / 4, 0), nn, Color.WHITE, uv)

func _vside(side: int) -> float:
	var s := 1.0 if R() < .5 else -1.0; if side == 0: _vs = s
	return s
func _vsign(x: float, z: float, w: float, d: float, side: int, y: float) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var a := Vector3(nn.z, 0, -nn.x); var k := posmod(_rng.randi(), 32)
	var o := Vector3(x, y, z) + nn * ((w if posmod(side, 2) else d) / 2 + .85) + a * ((d if posmod(side, 2) else w) / 2 - .6) * _vside(side)
	var uv := Vector4(posmod(k, 16) / 16.0 + .002, .5 - ((k >> 4) + 1) / 4.0 + .001, (posmod(k, 16) + 1) / 16.0 - .002, .5 - (k >> 4) / 4.0 - .001)
	_b("sign", x, z).quad(o + a * .1, -nn * .6, Vector3(0, 2.4, 0), a, Color.WHITE, uv)
	_b("sign", x, z).quad(o - a * .1, nn * .6, Vector3(0, 2.4, 0), -a, Color.WHITE, uv)

## 바닥에 깔리는 어두운 그늘 띠 (건물이 땅에 붙어 보이게)
## 낙엽과 종이가 흩어진 자리
func _litter(x: float, z: float, r: float) -> void:
	var a := _dr.randf() * TAU; _b("litter", x, z).quad(Vector3(x, .172 + _dr.randf() * .006, z), Vector3(cos(a), 0, sin(a)) * r, Vector3(sin(a), 0, -cos(a)) * r, Vector3.UP, Color.WHITE.darkened(_dr.randf() * .25))

## 가게 벽 앞의 생활 물건. 벽에 바짝 붙여 걷는 길을 막지 않는다
func _clutter(x: float, z: float, w: float, d: float, side: int) -> void:
	var out: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)][side]; var al := Vector2(-out.y, out.x); var L := w if side < 2 else d; var c0 := Vector2(x, z) + out * ((d if side < 2 else w) / 2); var t := -L / 2 + 1.2
	while t < L / 2 - 1.2:
		var k := _dr.randf(); var at := c0 + al * t; var g := _b("prop", at.x, at.y); var y := .16 + gy(at.x, at.y)
		var bx := func(u: float, yy: float, o: float, wu: float, h: float, wo: float, c: Color) -> void: var v := at + al * u + out * o; g.box(v.x, y + yy, v.y, wu if absf(al.x) > .5 else wo, h, wo if absf(al.x) > .5 else wu, c)
		if k < .13: # 쓰레기봉투
			for q in 2 + posmod(_dr.randi(), 3): var v := at + al * (_dr.randf() * 1.1) + out * (.3 + _dr.randf() * .3); var r := .2 + _dr.randf() * .1; _shade(v.x, v.y, r, r, .24, .178, .55, true); var c: Color = Color(["#23262a", "#2b2e33", "#8b8f8a", "#6f7c5c"][posmod(_dr.randi(), 4)]); g.ball(Vector3(v.x, y + r * .72, v.y), Vector3(r, r * .85, r), c, 7); g.ball(Vector3(v.x, y + r * 1.55, v.y), Vector3(.045, .07, .045), c, 6)
			_litter(at.x + out.x * .5, at.y + out.y * .5, .8)
		elif k < .24: # 종이 상자와 음료 궤짝
			for q in 3: var s := .36 + _dr.randf() * .14; bx.call(q * .5, 0, .32, s, s * .8, s * .9, Color("#b08a5c").darkened(_dr.randf() * .25)); bx.call(q * .5, s * .8, .32, .06, .006, s * .9, Color("#d8c9a4"))
			bx.call(.24, .36, .34, .4, .3, .36, Color("#a88254"))
		elif k < .33: # 플라스틱 궤짝
			var c := Color(["#b8392e", "#2f5fa0", "#d9a12e", "#3c7d58"][posmod(_dr.randi(), 4)]); for q in 2 + posmod(_dr.randi(), 3): bx.call(0, q * .29, .3, .5, .26, .36, c.darkened(_dr.randf() * .15)); bx.call(0, q * .29 + .26, .3, .44, .03, .3, Color("#22262a"))
		elif k < .52: # 화분
			for q in 1 + posmod(_dr.randi(), 3):
				var v := at + al * q * .55 + out * .32; _shade(v.x, v.y, .2, .2, .22, .178, .55, true); var h := .3 + _dr.randf() * .14; g.body([[y, .13, .13, v.x, v.y], [y + h, .18, .18, v.x, v.y]], Color(["#9c5a3c", "#d8d2c4", "#4d5458", "#7c6a58"][posmod(_dr.randi(), 4)]), 2, 10)
				for e in 7: var a := _dr.randf() * TAU; var len := .22 + _dr.randf() * .34; var b := Vector3(v.x, y + h - .02, v.y); var tip := b + Vector3(cos(a) * len * .6, len, sin(a) * len * .6); var sd := Vector3(-sin(a), 0, cos(a)) * .05; var lc := Color(["#4f7a45", "#5f8a4a", "#3f6b45"][posmod(_dr.randi(), 3)]); var md := b.lerp(tip, .55) + Vector3.UP * .05; g.tri(b, md + sd, md - sd, lc); g.tri(md - sd, md + sd, tip, lc.lightened(.1)); g.tri(b, md - sd, md + sd, lc.darkened(.2)); g.tri(md + sd, md - sd, tip, lc.darkened(.1))
		elif k < .62: # 입간판
			var o := out * 1.0; var v := at + o; var kk := posmod(_dr.randi(), 4); var ry := Vector3(al.x, 0, al.y) * .27; var up := Vector3(0, .42, 0); var bd := _b("board", v.x, v.y); var n3 := Vector3(out.x, 0, out.y)
			for f: float in [1.0, -1.0]: var m := bd.p.size(); bd.quad(Vector3(v.x, y + .46, v.y) + n3 * f * .11, -ry * f, up - n3 * f * .1, n3 * f, Color.WHITE, Vector4(kk * .25, 0, kk * .25 + .25, 1))
			_shade(v.x, v.y, .3, .3, .25, .178, .4)
		elif k < .74: # 벽에 기댄 자전거
			var c := Color(["#b8392e", "#2f7d6b", "#2a2f36", "#d8d2c4", "#355a8c"][posmod(_dr.randi(), 5)]); var P3 := func(u: float, yy: float) -> Vector3: var v := at + al * u + out * (.2 + (.9 - yy) * .12); return Vector3(v.x, y + yy, v.y)
			for u: float in [-.52, .52]:
				for q in 14: var a0 := TAU * q / 14; var a1 := TAU * (q + 1) / 14; _rod(g, P3.call(u + cos(a0) * .32, .33 + sin(a0) * .32), P3.call(u + cos(a1) * .32, .33 + sin(a1) * .32), .018, Color("#1b1d20"))
				for q in 4: var a0 := PI * q / 4; _rod(g, P3.call(u + cos(a0) * .3, .33 + sin(a0) * .3), P3.call(u - cos(a0) * .3, .33 - sin(a0) * .3), .004, Color("#9aa0a4"))
			for e in [[-.52, .33, -.05, .3], [-.05, .3, .34, .72], [-.05, .3, -.2, .82], [-.17, .72, .36, .78], [-.52, .33, -.17, .7], [.52, .33, .34, .95]]: _rod(g, P3.call(e[0], e[1]), P3.call(e[2], e[3]), .017, c)
			bx.call(-.2, .82, .22, .24, .05, .13, Color("#1b1d20")); var hv: Vector3 = P3.call(.34, .96); _rod(g, hv - Vector3(out.x, 0, out.y) * .12, hv + Vector3(out.x, 0, out.y) * .3, .013, Color("#8c9296"))
		elif k < .82: # 실외기
			bx.call(0, .12, .28, .82, .62, .34, Color("#d3d4cf")); bx.call(-.12, .2, .455, .46, .46, .012, Color("#3f464a")); for q in 5: bx.call(-.12, .24 + q * .09, .465, .46, .014, .012, Color("#a4a8a6")); bx.call(-.3, 0, .28, .08, .12, .3, Color("#55595a")); bx.call(.3, 0, .28, .08, .12, .3, Color("#55595a"))
			bx.call(.36, .7, .06, .05, 2.4, .05, Color("#c9c7bd"))
		elif k < .9: _litter(at.x + out.x * .8, at.y + out.y * .8, .9)
		t += 2.6 + _dr.randf() * 3.4

static func _rod(g: Geo, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var t := s.cross(d); var rings := []
	for e: Vector3 in [a, b]: var ring := PackedVector3Array(); for q in 4: var an := TAU * q / 4; ring.append(e + (s * cos(an) + t * sin(an)) * r); rings.append(ring)
	g.loft(rings, c, false)

func _shade(x: float, z: float, w: float, d: float, r := 1.5, y := .165, k := .5, fill := false) -> void:
	var g := _b("ao", x, z); var a := w / 2; var b := d / 2
	var c := [Vector3(x - a, y, z + b), Vector3(x + a, y, z + b), Vector3(x + a, y, z - b), Vector3(x - a, y, z - b)]
	var o := [Vector3(x - a - r, y, z + b + r), Vector3(x + a + r, y, z + b + r), Vector3(x + a + r, y, z - b - r), Vector3(x - a - r, y, z - b - r)]
	for q in 4:
		var e := posmod(q + 1, 4); var m := g.p.size()
		for v in [[o[q], 0.0], [o[e], 0.0], [c[e], k], [c[q], k]]: g.p.append(v[0]); g.n.append(Vector3.UP); g.u.append(Vector2.ZERO); g.c.append(Color(.03, .03, .05, v[1])); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		g.i.append_array([m, m + 2, m + 1, m, m + 3, m + 2])
	if fill:
		var m := g.p.size()
		for q in 4: g.p.append(c[q]); g.n.append(Vector3.UP); g.u.append(Vector2.ZERO); g.c.append(Color(.03, .03, .05, k)); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		g.i.append_array([m, m + 2, m + 1, m, m + 3, m + 2])

## 가게 앞면이 인도로 내는 빛
func _front(x: float, z: float, w: float, d: float, s: int) -> void:
	var n: Vector3 = NN[s]; var L := (d if posmod(s, 2) else w) / 2; var o := Vector3(x, 0, z) + n * ((w if posmod(s, 2) else d) / 2); var r := Vector3.UP.cross(n) * L; var a := o - r; var b := o + r; var t := w2(n.x, n.z) - w2(0, 0); var q := w2(o.x + n.x * 2, o.z + n.z * 2); if World.sdf(q.x, q.y) > 7: return # 뒷골목 쪽
	fronts.append([w2(a.x, a.z), w2(b.x, b.z), t.normalized(), Lamps.rgb(Color("#ffcf94").lerp(Color("#dfe9ff"), _dr2(x, z)), 1.65)])
func _dr2(x: float, z: float) -> float: return smoothstep(.55, .8, fposmod(sin(x * 12.9 + z * 78.2 + F.origin.x) * 437.5, 1.0))
func _awning(x: float, z: float, w: float, d: float, side: int) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]; var a := Vector3(nn.z, 0, -nn.x)
	var L := d if posmod(side, 2) else w; var dep := (w if posmod(side, 2) else d) / 2 + .16; var m := maxi(1, int(L / 5)); var g := _b("awning", x, z)
	for q in m:
		if R() < .22: continue
		var o := Vector3(x, 0, z) + a * (-L / 2 + (q + .5) * L / m) + nn * dep; var hw := L / m / 2 - .25; var v := (posmod(_rng.randi(), 8)) / 8.0
		var up := Vector3(0, .32, 0) - nn * .6
		if not lite: var ac := o + nn * .55; var aw := hw * 2 - .3; _shade(ac.x, ac.z, aw if posmod(side, 2) == 0 else .7, .7 if posmod(side, 2) == 0 else aw, .8, .17, .34, true) # 차양 밑 그늘
		g.quad(o + Vector3(0, 3.18, 0) + nn * .6, a * hw, up, (nn * .47 + Vector3.UP * .88).normalized(), Color.WHITE, Vector4(0, 1 - v - .12, hw / 1.2, 1 - v - .005))
		g.quad(o + Vector3(0, 2.75, 0) + nn * 1.2, a * hw, Vector3(0, .11, 0), nn, Color(.86, .86, .86), Vector4(0, 1 - v - .12, hw / 1.2, 1 - v - .08))

## 옥상에 물탱크가 있나. 간단한 모양과 자세한 모양이 같아야 해서 차례와 상관없이 자리로 정한다
func _tank(h: float) -> bool: return h < 80 and posmod(hash(Vector3i(int(F.origin.x), int(F.origin.z), 5)), 100) < 72
func _gear_far(x: float, z: float, w: float, d: float, y: float, h: float, pc: Color) -> void:
	var g := _b("far", x, z); g.box(x + w * .2, y, z - d * .2, minf(4, w * .35), 2.7, minf(4, d * .35), pc)
	if _tank(h): var k := 1.0 if w > 9 else .72; var tx := x - w * .24; var tz := z + d * .24; var y0 := y + 2.6 * k; g.body([[y, .5, .5, tx, tz], [y0, 1.0 * k, 1.0 * k, tx, tz], [y0 + .1, 1.5 * k, 1.5 * k, tx, tz], [y0 + 3.1 * k, 1.5 * k, 1.5 * k, tx, tz], [y0 + 4.3 * k, .08, .08, tx, tz]], Color("#6b5642"), 2, 6)
func _roofgear(x: float, z: float, w: float, d: float, y: float, h: float, pc: Color) -> void:
	var pb := _b("plain", x, z); var me := _b("metal", x, z)
	pb.box(x + w * .2, y, z - d * .2, minf(4, w * .35), 2.6, minf(4, d * .35), pc); pb.box(x + w * .2, y + 2.6, z - d * .2, minf(4.4, w * .38), .18, minf(4.4, d * .38), pc.darkened(.25))
	_kid(x + w * .2, z - d * .2, minf(4, w * .35), minf(4, d * .35), y - .5, y + 2.7)
	pb.quad(Vector3(x + w * .2, y + 1.05, z - d * .2 + minf(4, d * .35) / 2 + .02), Vector3(.45, 0, 0), Vector3(0, 1.0, 0), Vector3.BACK, Color("#56605f"))
	for q in 1 + posmod(_rng.randi(), 3): # 에어컨 실외기
		var ax := x - w * .3 + R() * w * .3; var az := z + (R() - .5) * d * .6
		_kid(ax, az, 1.3, .8, y - .5, y + 1.25); me.box(ax, y + .15, az, 1.3, 1.1, .8, Color("#cfd3d0")); pb.box(ax, y, az, 1.4, .15, .9, Color("#6b7072")); pb.disc(Vector3(ax + .66, y + .7, az), .32, 1, Color("#3f4648"), 10)
	if h < 80: R()
	if _tank(h): # 나무 물탱크
		var k := 1.0 if w > 9 else .72; var tx := x - w * .24; var tz := z + d * .24; var g := _b("plain", tx, tz); var wd := Color(["#8a6a4c", "#75583f", "#98805f"][posmod(_dr.randi(), 3)]); var dk := Color("#33302d"); var y0 := y + 2.6 * k
		g.body([[y0, 1.5 * k, 1.5 * k, tx, tz], [y0 + 3.1 * k, 1.42 * k, 1.42 * k, tx, tz]], wd, 2, 14); g.body([[y0 + 3.1 * k, 1.62 * k, 1.62 * k, tx, tz], [y0 + 4.3 * k, .08, .08, tx, tz]], Color("#4d4a44"), 2, 14)
		for q in 4: g.body([[y0 + (.25 + q * .8) * k, 1.53 * k, 1.53 * k, tx, tz], [y0 + (.32 + q * .8) * k, 1.53 * k, 1.53 * k, tx, tz]], dk, 2, 14)
		g.box(tx, y0 - .16, tz, 2.7 * k, .16, 2.7 * k, dk)
		_kid(tx, tz, 2.3 * k, 2.3 * k, y - .5, y0 + 4.3 * k)
		for s: int in [-1, 1]: for e: int in [-1, 1]: g.box(tx + s * 1.05 * k, y, tz + e * 1.05 * k, .16, 2.5 * k, .16, dk)
		for s: int in [-1, 1]: _rod(g, Vector3(tx - 1.05 * k, y + .2, tz + s * 1.05 * k), Vector3(tx + 1.05 * k, y0 - .3, tz + s * 1.05 * k), .04, dk); _rod(g, Vector3(tx + s * 1.05 * k, y + .2, tz - 1.05 * k), Vector3(tx + s * 1.05 * k, y0 - .3, tz + 1.05 * k), .04, dk)
	pb.box(x - w * .1, y, z - d * .1, .07, 3.6, .07, Color("#8a9294")); pb.box(x - w * .1, y + 3.0, z - d * .1, 1.1, .05, .05, Color("#8a9294")); pb.box(x - w * .1, y + 3.3, z - d * .1, .7, .05, .05, Color("#8a9294"))

## 벽돌은 재질에 이미 붉은색이 있어서 칠은 옅게 한다
## 어떤 사진 벽을 입힐지(city.gd WALLM의 번호)를 칠의 투명도 자리에 적는다. 같은 건물은 늘 같은 벽
static func clad(style: String, x: float, z: float) -> int:
	var q := posmod(hash(Vector3i(int(x), int(z), 7)), 100)
	match style:
		"brick": return 0 if q < 30 else 1 if q < 46 else 2 if q < 62 else 3 if q < 86 else 4
		"deco": return 5 if q < 62 else 7 if q < 80 else 2
		"office": return 6 if q < 55 else 5 if q < 80 else 7
	return 6
func _clad(t: Color, style: String) -> Color: return Color(t.r, t.g, t.b, (200 + clad(style, F.origin.x, F.origin.z)) / 255.0)
## 처마와 모서리 돌: 칠 색에서 색기를 뺀 돌빛
func _stone(t: Color) -> Color: return t.lerp(Color(.66, .62, .56), .68)
static func _soft(tint: String, style: String) -> Color:
	var c := Color(tint); return c.lerp(Color(c.v, c.v, c.v), .55) if style == "brick" else c

func _bld(x: float, z: float, w: float, d: float, h: float, style: String, tint: String, shop := false) -> void:
	var keep := _rng.state; var keep2 := _dr.state; _bld2(x, z, w, d, h, style, tint, shop)
	_rng.state = keep; _dr.state = keep2 # 간단한 모양과 자세한 모양이 같은 배치가 되게

func _bld2(x: float, z: float, w: float, d: float, h: float, style: String, tint: String, shop: bool) -> void:
	var t := _soft(tint, style); var sh := 3.7 if shop else 0.0; var y := .15 + h
	# 창이 반쪽에서 잘리지 않게 벽 길이를 창 폭(3m)에 맞춰 늘인다
	var uo := (posmod(_rng.randi(), 8)) / 8.0; var vo := (posmod(_rng.randi(), 8)) / 8.0; var st := _b(style, x, z); var k := st.p.size()
	st.box(x, .15 + sh, z, w, h - sh, d, _clad(t, style), 24, 26, uo, vo, false)
	for f in 4:
		var l := d if f > 1 else w; var fit := maxf(1, roundf(l / 3)) / 8.0
		for q: int in [1, 2]: st.u[k + f * 4 + q].x = uo + fit
	if lite: far_box(style, x, z, w, d, .15, h, t); _gear_far(x, z, w, d, y, h, _stone(t).darkened(.22))
	if lite: return
	var pb := _b("plain", x, z); var tr := _stone(t); var pc := tr.darkened(.22)
	if shop:
		_b("shop", x, z).box(x, .15, z, w + .3, sh, d + .3, Color.WHITE, 40, sh, (posmod(_rng.randi(), 8)) / 8.0, 0, false)
		pb.box(x, .15 + sh - .05, z, w + .62, .32, d + .62, tr)
		_shade(x, z, w + .3, d + .3)
		for s in 4: _front(x, z, w + .3, d + .3, s)
		for s: int in _sides: _awning(x, z, w, d, s); _clutter(x, z, w + .3, d + .3, [0, 2, 1, 3][s])
	else: _shade(x, z, w, d, 1.5, .185 if sh == 0 else .165)
	pick(ROOFS); _roof(x, y, z, w, d)
	if style != "glass": # 처마 띠와 모서리 기둥
		pb.box(x, y - .55, z, w + .5, .3, d + .5, tr)
		for s: int in [-1, 1]: for e: int in [-1, 1]: pb.box(x + s * (w / 2 - .12), .15 + sh, z + e * (d / 2 - .12), .5, h - sh - .5, .5, tr, 0, 0, 0, 0, false)
	else:
		for s: int in [-1, 1]: for e: int in [-1, 1]: pb.box(x + s * (w / 2 - .05), .15 + sh, z + e * (d / 2 - .05), .35, h - sh + .8, .35, Color("#77858c"))
	for s: int in [-1, 1]:
		pb.box(x, y, z + s * (d / 2 - .15), w, .9, .3, pc); pb.box(x + s * (w / 2 - .15), y, z, .3, .9, d, pc)
	_roofgear(x, z, w, d, y, h, pc)
	box_col(x, z, w + (.3 if shop else 0.0), d + (.3 if shop else 0.0), y, -6.0, .9); _vs = 0.0
	if shop:
		for s: int in _sides:
			if R() < .8: _sign(x, z, w, d, s, 4.85, posmod(_rng.randi(), 28))
			if h > 11 and R() < .5: _vsign(x, z, w, d, s, 9.5)

## 건물 앞면을 지그재그로 내려오는 쇠 비상계단. off는 벽 가운데에서 옆으로 떨어진 거리
func _escape(x: float, z: float, w: float, d: float, h: float, side: int, y0: float, off := 0.0) -> void:
	if lite: return
	var nn: Vector3 = NN[side]; var a := Vector3(nn.z, 0, -nn.x); var o := Vector3(x, 0, z) + a * off + nn * ((w if posmod(side, 2) else d) / 2 + .62); var g := _b("rail", o.x, o.z); var c := Color(["#23282b", "#23282b", "#3b2a26", "#2c3d36"][posmod(_dr.randi(), 4)]); var n := int((h - y0 - .8) / 3.25); var hw := 2.1
	var up := Vector3(0, .5, 0)
	for q in n:
		var y := y0 + .55 + q * 3.25; var m := o + Vector3.UP * y; var fl := 1.0 if posmod(q, 2) else -1.0
		g.quad(m, a * hw, nn * -.55, Vector3.UP, c, GRATE); g.quad(m + nn * .55 + up, a * hw, up, nn, c, RAIL)
		for s: float in [-1.0, 1.0]: g.quad(m + a * hw * s + up, nn * .55, up, a * s, c, Vector4(0, .52, .3, 1))
		if q < n - 1: # 다음 층으로 올라가는 계단
			var p0 := m + a * -1.5 * fl; var p1 := m + a * 1.2 * fl + Vector3.UP * 3.25; var mid := (p0 + p1) / 2; var half := (p1 - p0) / 2
			g.quad(mid + nn * .2, nn * .3, half, half.cross(nn).normalized() * -fl, c, GRATE); g.quad(mid + nn * .5 + up * .8, half, up * .8, nn, c, RAIL)
		elif q == n - 1: g.quad(m - nn * .2 + a * 1.6 * fl + Vector3.UP * 1.6, a * .22, Vector3(0, 1.6, 0), nn, c, GRATE)
	var sd := -_vs if _vs != 0 else (1.0 if off <= 0 else -1.0); ladder(Vector3(x, 0, z) + nn * (w if posmod(side, 2) else d) / 2 + a * sd * ((d if posmod(side, 2) else w) / 2 - .27), nn, .15 + h, .9, c)
	g.quad(o + nn * .5 + a * 1.5 + Vector3.UP * (y0 - .55), a * .22, Vector3(0, 1.1, 0), nn, c, GRATE) # 접힌 사다리

## 갈색 돌계단 주택 한 채. side는 길을 보는 쪽(0 남, 2 북)
func _brown(x: float, z: float, w: float, d: float, h: float, side: int, tint: Color) -> void:
	var nn: Vector3 = NN[side]; var st := _b("brick", x, z); var k := st.p.size(); st.box(x, .15, z, w, h, d, _clad(tint, "brick"), 24, 26, (posmod(_dr.randi(), 8)) / 8.0, (posmod(_dr.randi(), 8)) / 8.0, false)
	for f in 4: var l := d if f > 1 else w; var u: float = st.u[k + f * 4].x + maxf(1, roundf(l / 2.7)) / 8.0; st.u[k + f * 4 + 1].x = u; st.u[k + f * 4 + 2].x = u
	if lite: far_box("brick", x, z, w, d, .15, h, tint)
	if lite: return
	var pb := _b("plain", x, z); var y := .15 + h; var tr := tint.darkened(.32); var fz := z + nn.z * d / 2; var stone := tint.lerp(Color("#8a6a55"), .5)
	_roof(x, y, z, w, d); pb.box(x, y - .1, z - nn.z * (d / 2 - .1), w, .6, .2, tr)
	pb.box(x, y - .75, fz + nn.z * .12, w - .1, .5, .3, tr); pb.box(x, y - .25, fz + nn.z * .28, w, .4, .75, tr); for q in 6: pb.box(x + (q - 2.5) * (w - .7) / 5, y - .7, fz + nn.z * .35, .16, .48, .4, tr.darkened(.2))
	pb.box(x, .15, fz + nn.z * .05, w - .06, 1.05, .16, stone) # 밑단 돌
	var dx := x + w * .27; var g := _b("prop", dx, fz); var fl := .15
	for q in 7: pb.box(dx, fl, fz + nn.z * (2.45 - q * .32 - .16) , 1.5, .17 * (q + 1), .33, stone.lightened(.08 if posmod(q, 2) else .02))
	for s: int in [-1, 1]: pb.box(dx + s * .86, fl, fz + nn.z * 1.05, .24, 1.35, 2.1, stone); pb.box(dx + s * .86, fl, fz + nn.z * 2.3, .34, 1.25, .34, stone.darkened(.12)); pb.box(dx + s * .86, fl + 1.25, fz + nn.z * 2.3, .42, .1, .42, stone)
	var dc: Color = Color(["#2b3a33", "#5a1f1c", "#1d2733", "#3b2a1c", "#1c1c1e"][posmod(_dr.randi(), 5)])
	pb.box(dx, 1.34, fz + nn.z * .1, 1.75, 2.75, .26, stone.lightened(.1)); pb.box(dx, 4.05, fz + nn.z * .22, 2.0, .22, .5, stone.lightened(.05)); g.box(dx, 1.36, fz + nn.z * .2, 1.25, 2.1, .1, dc)
	for s: int in [-1, 1]: g.box(dx + s * .3, 1.75, fz + nn.z * .255, .4, 1.4, .02, dc.lightened(.12)); g.box(dx + s * .3, 2.3, fz + nn.z * .27, .3, .75, .02, Color("#6d7f86"))
	g.box(dx, 3.52, fz + nn.z * .22, 1.2, .4, .06, Color("#cdb98a"))
	var fx := x - w * .2; _b("rail", fx, fz).quad(Vector3(fx, .62, fz + nn.z * 1.5), Vector3(nn.z, 0, 0) * w * .28, Vector3(0, .47, 0), nn, Color("#1c1f21"), Vector4(0, .52, w * .19, 1)) # 앞마당 울타리
	_b("grass", fx, fz).flat(fx, .18, fz + nn.z * .8, w * .55, 1.35, Color("#6f8a4c"), 7)
	for q in 3: var r := .3 + _dr.randf() * .16; bush(Vector3(fx - w * .2 + q * w * .19, .4, fz + nn.z * .6), r * 1.25, Color(["#4f6b45", "#5c7549", "#435f42"][posmod(_dr.randi(), 3)]))
	box_col(dx, fz + nn.z * 1.25, 2.1, 2.5, 1.3)

## 덤불: 어두운 속 위에 잎가지 판을 여러 방향으로 두른다
func bush(at: Vector3, r: float, c: Color) -> void: _bushes.append([F * at if _in else at, r, c])

func _old_h() -> float: _oh = 3.7 + 3.25 * (2 + posmod(_rng.randi(), 4)); return _oh

## 높은 건물의 한 단
func _tier(x: float, z: float, w: float, d: float, y0: float, y1: float, style: String, tint: String) -> void:
	var t := _soft(tint, style); var st := _b(style, x, z); var k := st.p.size(); st.box(x, y0, z, w, y1 - y0, d, _clad(t, style), 24, 26, (posmod(_rng.randi(), 8)) / 8.0, 0, false);
	for f in 4: var fit := maxf(1, roundf((d if f > 1 else w) / 3)) / 8.0; for q: int in [1, 2]: st.u[k + f * 4 + q].x = st.u[k + f * 4].x + fit
	if lite: far_box(style, x, z, w, d, y0, y1 - y0, t)
	if lite: return
	var pb := _b("plain", x, z); _roof(x, y1, z, w, d); var tr := _stone(t)
	pb.box(x, y1 - .9, z, w + .5, .5, d + .5, tr); for s: int in [-1, 1]: pb.box(x, y1, z + s * (d / 2 - .2), w, 1.1, .4, t.darkened(.15)); pb.box(x + s * (w / 2 - .2), y1, z, .4, 1.1, d, t.darkened(.15))
	for s: int in [-1, 1]: for e: int in [-1, 1]: pb.box(x + s * (w / 2 - .5), y0, z + e * (d / 2 - .5), 1.4, y1 - y0 + 1.6, 1.4, tr)
	box_col(x, z, w, d, y1, -6.0, 1.1)

## 도로 표지판 한 장. r은 road.png 안의 자리(픽셀)
func _road_sign(at: Vector2, n: Vector2, y: float, hw: float, hh: float, r: Rect2, m := "road") -> void:
	var nn := Vector3(n.x, 0, n.y); _b(m, at.x, at.y).quad(Vector3(at.x, y, at.y), Vector3(nn.z, 0, -nn.x) * hw, Vector3(0, hh, 0), nn, Color.WHITE, Vector4(r.position.x / 512, 1 - r.end.y / 1024, r.end.x / 512, 1 - r.position.y / 1024))

## 지하철 입구: 계단통, 초록 난간, 둥근 등, 노선 표지. 도로와 나란히 놓인다
func _subway(at: Callable, ax: int, t0: float, o0: float, k: int) -> void:
	var v: Vector2 = at.call(t0, o0); subs.append(v); var gn := Color("#1f4a3a"); var al := Vector3(0, 0, 1) if ax else Vector3(1, 0, 0); var ac := Vector3(1, 0, 0) if ax else Vector3(0, 0, 1); var c := Vector3(v.x, .17, v.y); var pb := _b("plain", v.x, v.y); var L := 2.4; var W := .85
	pb.quad(c, al * L, ac * (W if al.cross(ac).y > 0 else -W), Vector3.UP, Color("#0b0c0d"))
	for q in 7: var m := c + al * (L - .18 - q * .42) + Vector3.UP * .006; pb.quad(m, al * .19, ac * (W if al.cross(ac).y > 0 else -W), Vector3.UP, Color("#a9a59b").darkened(q * .135)) # 어둠 속으로 내려가는 계단
	for s: float in [-1.0, 1.0]: var e := c + ac * W * s; pb.box(e.x, .16, e.z, .16 if ax else L * 2, .22, L * 2 if ax else .16, Color("#8f8b82")); _b("rail", e.x, e.z).quad(e + Vector3.UP * .72, al * L, Vector3.UP * .5, ac * s, gn, Vector4(0, .52, 3, 1)); box_col(e.x, e.z, .16 if ax else L * 2, L * 2 if ax else .16, 1.3)
	var bk := c - al * L; _b("rail", bk.x, bk.z).quad(bk + Vector3.UP * .72, ac * W, Vector3.UP * .5, -al, gn, RAIL); box_col(bk.x, bk.z, W * 2 if ax else .16, .16 if ax else W * 2, 1.3)
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = c + al * L + ac * W * s; var g := _b("prop", p.x, p.z); g.body([[.15, .09, .09, p.x, p.z], [2.5, .06, .06, p.x, p.z]], gn, 2, 8); _b("sign", p.x, p.z).ball(Vector3(p.x, 2.68, p.z), Vector3(.2, .2, .2), Color("#8fe0a8"), 10); circle_col(p.x, p.z, .1, 2.6)
	var tp := c + al * L + Vector3.UP * 2.1; pb.box(tp.x, 1.98, tp.z, .06 if not ax else W * 2, .5, W * 2 if not ax else .06, Color("#121416"))
	for f: float in [1.0, -1.0]: _road_sign(Vector2(tp.x, tp.z) + Vector2(al.x, al.z) * .045 * f, Vector2(al.x, al.z) * f, 2.23, W - .03, .22, Rect2(0, 876 + posmod(k, 2) * 64, 256, 64))

## 노점: 부딪히는 자리만 만들고, 수레와 사람은 street.gd가 그린다. 손님은 건물 쪽(+z)에 선다
func _cart(at: Callable, s: int, t0: float, seed: int) -> void:
	var v: Vector2 = at.call(t0, HR + 1.25); var k: String = ["dog", "coffee", "fruit"][posmod(int(seed / 7.0), 3)]; if k == "coffee": v = at.call(t0, HR + .95)
	carts.append(v); posts.append({k = k, x = v.x, z = v.y, yaw = 0.0 if s > 0 else PI, seed = seed}); var W: Vector2 = {dog = Vector2(1.74, .8), coffee = Vector2(2.3, 1.36), fruit = Vector2(2.4, .95)}[k]; box_col(v.x, v.y, W.x, W.y, 1.4 if k != "coffee" else 2.4)

func _ramp(x: float, z: float, dx: float, dz: float) -> void:
	var l := 13.0; var w := 5.5; var h := 2.7
	ramps.append({x = x, y = World.land(x, z), z = z, dx = dx, dz = dz, l = l, w = w, h = h})
	var g := Geo.new(); var c := Color("#e0a43a"); var a := w / 2; var b := l / 2
	g.quad(Vector3(0, h / 2, 0), Vector3(-a, 0, 0), Vector3(0, h / 2, b), Vector3(0, l, -h).normalized(), c)
	g.quad(Vector3(0, h / 2, b), Vector3(a, 0, 0), Vector3(0, h / 2, 0), Vector3.BACK, c.darkened(.3))
	g.tri(Vector3(a, 0, b), Vector3(a, 0, -b), Vector3(a, h, b), c.darkened(.2)); g.tri(Vector3(-a, 0, -b), Vector3(-a, 0, b), Vector3(-a, h, b), c.darkened(.2))
	for t: float in [.25, .5, .75]: g.quad(Vector3(0, h * t + .03, -b + l * t), Vector3(-a, 0, 0), Vector3(0, .06, .3), Vector3(0, l, -h).normalized(), Color("#2a2f33"))
	_add(g.mesh(), Vector3(x, World.land(x, z), z), Geo.mat({cull_mode = 2}), true).rotation.y = atan2(dx, dz)

# ---------- 되풀이되는 물건 ----------
## 같은 물건 여러 개를 구역별로 나눠, 보이는 구역만 그린다. 돌려주는 값은 자리마다 [묶음, 번호]
func _split(me: Mesh, at: Array, shadow := true, far := 0.0, near := 0.0, colors := false, w := 75.0) -> Array:
	var lo := {}; var hi := {}; var cells := {}; var out := []
	for v: Vector2 in at:
		var k := Vector2i(floori(v.x / w), floori(v.y / w))
		if not cells.has(k): cells[k] = [null, 0]
		out.append([k, cells[k][1]]); cells[k][1] = int(cells[k][1]) + 1
		if w < 75: var y := World.land(v.x, v.y); lo[k] = minf(lo.get(k, INF), y); hi[k] = maxf(hi.get(k, -INF), y)
	for k: Vector2i in cells:
		var mm := Geo.multi(root, me, cells[k][1], colors, shadow); mm.custom_aabb = AABB(Vector3(k.x * w - 7, -3, k.y * w - 7), Vector3(w + 14, 120, w + 14)); cells[k][0] = mm
		if w < 75: mm.custom_aabb = AABB(Vector3(k.x * w - 2, float(lo[k]) - 1, k.y * w - 2), Vector3(w + 4, float(hi[k]) - float(lo[k]) + 3, w + 4)) # 거리는 상자 가운데까지 재므로 땅에 붙인다
		if far > 0: var n: MultiMeshInstance3D = root.get_child(-1); n.visibility_range_end = far; n.visibility_range_begin = near
	for e in out: e[0] = cells[e[0]][0]
	return out

## 길가 물건을 가까운 그물과 먼 그물로 겹쳐 놓는다. [가까운 묶음, 번호, 먼 묶음]
func _pair(n: String, at: Array, far: float, colors := false) -> Array:
	var w := 75.0; var nk := NEARKIT
	if not n in ["lamppost", "signal"]: w = 37.5; nk = 45.0 # 그물이 촘촘해(쓰레기통 5,100개, 벤치 2,900개) 가까운 것만 자세히
	var a := _split(City.shared.kit[n][0], at, true, nk, 0.0, colors, w); var b := _split(City.shared.kit[n][1], at, n in ["lamppost", "signal"], far, nk, colors, w); for q in a.size(): a[q].append(b[q][0])
	return a
const NEARKIT := 78.0 ## 묶음 가운데까지의 거리(묶음 한 변 75m)
## 끝난 뒤 한꺼번에 놓을 물건 [이름, x, z, 방향, 색]
func _kit(n: String, v: Vector2, yaw: float, c := Color.WHITE) -> void: if not lite: _kits.append([n, v.x, v.y, yaw, c])
func _prop(p: City.Prop, v: Vector2, r: float, h: float, mm: Array) -> void:
	p.pos = Vector3(v.x, World.land(v.x, v.y), v.y); p.idx = mm[1]; p.mms = [mm[0], mm[2]]; p.yaw = roundf(fposmod(v.x * 3.1 + v.y * 1.7, 4.0)) * PI / 2 + v.x * .05; circle_col(v.x, v.y, r, p.pos.y + h, p); City._set_prop(p)

const LEAF := [["#a9823f", "#9a6a35", "#a89a45", "#7f8f45", "#a5562f", "#8f9a4a"], ["#4c6a47", "#5a7350"]]
const NEARTREE := 60.0 ## 이보다 먼 나무는 사진 한 장으로 그린다
## 나무 자리: 그물 하나에 한 묶음. 물든 색을 자리마다 넘긴다
func _grove(me: Mesh, n: int, ab: AABB, shadow: bool) -> MultiMesh:
	var mm := Geo.multi(root, me, 0, false, shadow); mm.use_custom_data = true; mm.use_colors = not shadow; mm.instance_count = n; mm.custom_aabb = ab; return mm
func _instances() -> void:
	var S: Dictionary = City.shared; var cells := {}
	for e: String in World.sites: if e.begins_with("heli"): var s: Array = World.sites[e]; var o := Vector2(float(s[0]), float(s[1])); _trees = _trees.filter(func(q: Array) -> bool: return Vector2(float(q[0]), float(q[1])).distance_to(o) > 21.0) # 헬기가 뜨고 내릴 자리
	for t in _trees:
		if _kits.any(func(e): return absf(float(e[1]) - float(t[0])) + absf(float(e[2]) - float(t[1])) < 1.7 and String(e[0]) != "manhole") or _bins.any(func(e): return absf(float(e.x) - float(t[0])) + absf(float(e.y) - float(t[1])) < 1.3) or _hyd.any(func(e): return absf(float(e.x) - float(t[0])) + absf(float(e.y) - float(t[1])) < 1.1): continue # 길가 물건을 뚫고 자라지 않게
		if not World.on_way(t[0], t[1], 200.0).is_empty() or not World.on_way(float(t[0]) + 2, float(t[1]) + 2, 200.0).is_empty() or not World.on_way(float(t[0]) - 2, float(t[1]) - 2, 200.0).is_empty(): continue
		var u := float(posmod(hash(Vector2(t[0], t[1])), 1000)) / 1000; var v: int = 1 if int(t[2]) == 2 else 0 if int(t[2]) == 3 else int(t[2]) * 2 + int(fmod(u * 37.0, 1.0) < (.55 if t[2] else .08 if World.prk[World._p(t[0], t[1])] == 1 else .3) and (int(t[2]) == 1 or World.sdf(t[0], t[1]) > 6)) # 길가에는 줄기가 곧은 나무만
		var k := Vector3i(floori(float(t[0]) / 50), floori(float(t[1]) / 50), v) if not lite else Vector3i(0, 0, v)
		if not cells.has(k): cells[k] = []
		cells[k].append([t[0], t[1], u if int(t[2]) != 2 else -.45 + u * .1, int(t[2]) == 3])
	# 먼 나무는 조각마다 한 묶음으로 그리고, 가까운 칸(50m)의 것은 treefar.gdshader가 칸 가운데까지의 거리로 숨긴다
	# 네 가지 나무가 모두 네모 한 장이라, 종류와 크기를 색 칸(g, b, a)에 넘겨 한꺼번에 그린다
	var lo: MultiMesh = null; var fn := 0; for k: Vector3i in cells: fn += (cells[k] as Array).size()
	if fn: lo = _grove(S.low[0], fn, box, false)
	var lo_y := INF; var hi_y := -INF; fn = 0
	for k: Vector3i in cells:
		var list: Array = cells[k]; var ab := box; var y := 0.0; if not lite: y = snappedf(World.land(k.x * 50 + 25, k.y * 50 + 25), 8.0); ab = AABB(Vector3(k.x * 50 - 6, y - 32, k.y * 50 - 6), Vector3(62, 84, 62))
		var mm: MultiMesh = null; var kin: Vector2 = S.kin[k.z]
		if not lite: mm = _grove(S.tree[k.z], list.size(), ab, true); root.get_child(-1).visibility_range_end = NEARTREE
		for q in list.size():
			var x: float = list[q][0]; var z: float = list[q][1]; var u: float = list[q][2]; var by := World.sdf(x, z) < 6; var u2 := fposmod(u * 13.7, 1.0); var s := (.72 + u * .22) if by else (.55 + u * .6 if k.z > 1 else .7 + u * .42)
			if not by and u > 0 and not World.out(x, z): s *= 1.3 if list[q][3] or World.prk[World._p(x, z)] else 1.12 # 도시 공원의 나무는 오래되어 크다
			var T := Transform3D(Basis(Vector3.UP, u * 40).scaled(Vector3(s, s * (.92 + u2 * .2), s)), Vector3(x, World.land(x, z) - .12, z)); var L: Array = LEAF[k.z >> 1]; var c := Color(L[posmod(int(u * 7919), L.size())]); c.a = .15 + .3 * u2 if k.z > 1 else maxf(0.0, u2 * 1.5 - .5) * .9; var i := fn; fn = i + 1; lo.set_instance_transform(i, T); lo.set_instance_custom_data(i, c); lo.set_instance_color(i, Color(-1.0 if lite else y + 10.0, k.z, kin.x, kin.y)); lo_y = minf(lo_y, T.origin.y); hi_y = maxf(hi_y, T.origin.y)
			if lite: continue
			mm.set_instance_transform(q, T); mm.set_instance_custom_data(q, c); circle_col(x, z, .3 if k.z != 1 else .6, T.origin.y + 5)
			if World.sdf(x, z) < 4:
				_shade(x, z, .5, .5, .7, T.origin.y + .1, .45)
				if k.z < 2: for e in 2: _litter(x + _dr.randf_range(-1.6, 1.6), z + _dr.randf_range(-1.6, 1.6), .75 + _dr.randf() * .4)
	if not lite and lo: lo.custom_aabb = AABB(Vector3(ck.x * CH - 20, lo_y - 3, ck.y * CH - 20), Vector3(CH + 40, hi_y - lo_y + 45, CH + 40))
	if lite: return
	for t in 2: # 화단과 산울타리의 덤불
		var list := _bushes.filter(func(e): return posmod(hash(e[0]), 3) >> 1 == t); if list.is_empty(): continue
		var bk := {}
		for e in list:
			var k := Vector2i(floori((e[0] as Vector3).x / 75), floori((e[0] as Vector3).z / 75))
			if not bk.has(k): bk[k] = []
			bk[k].append(e)
		for k in bk:
			var l: Array = bk[k]; var mm := Geo.multi(root, [S.shrub2, S.shrub][t], l.size(), true, false); mm.custom_aabb = AABB(Vector3(int(k.x) * 75 - 3, box.position.y, int(k.y) * 75 - 3), Vector3(81, box.size.y, 81)); root.get_child(-1).visibility_range_end = 110
			for q in l.size(): var e: Array = l[q]; var s: float = float(e[1]) * (1.75 if t == 0 else 1.3); var c: Color = e[2]; mm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, (e[0] as Vector3).x * 7).scaled(Vector3(s * 1.15, s, s * 1.15)), (e[0] as Vector3) - Vector3.UP * float(e[1]) * .8)); mm.set_instance_color(q, Color.WHITE.lerp(c.lightened(.35), .35 if c.g > c.r else .8))
	# 가로등
	var lm := _pair("lamppost", _lamps.map(func(l): return Vector2(l[0], l[1])), 330.0); var bm := _split(S.bulb, _lamps.map(func(l): return Vector2(l[0], l[1])), false, 500.0); var pools := Geo.new()
	for k in _lamps.size():
		var l: Array = _lamps[k]; var up := l.size() > 3; var y: float = l[3] if up else World.land(l[0], l[1]); var p := City.Prop.new(); p.pos = Vector3(l[0], y, l[1]); p.yaw = l[2]; p.idx = lm[k][1]; p.mms = [lm[k][0], bm[k][0], lm[k][2]]
		if not up: circle_col(l[0], l[1], .15, y + 6, p)
		City._set_prop(p); lamp_props.append(p)
		if not up: drape(pools, float(l[0]) + sin(l[2]) * 2.4, float(l[1]) + cos(l[2]) * 2.4, 7.5, .07, Color.WHITE)
	if pools.p.size(): _add(pools.mesh(), Vector3.ZERO, City._pool_mat)
	var m3 := _pair("bin", _bins, 150.0); for k in _bins.size(): _prop(City.Prop.new(), _bins[k], .3, 1.2, m3[k])
	var hm := _pair("hydrant", _hyd, 150.0); for k in _hyd.size(): _prop(City.Prop.new(), _hyd[k], .22, .9, hm[k])
	for n: String in City.shared.kit: # 우체통, 신문함, 요금기, 벤치, 말뚝, 맨홀
		var l := _kits.filter(func(e: Array) -> bool: return String(e[0]) == n); if l.is_empty(): continue
		var km := _pair(n, l.map(func(e): return Vector2(e[1], e[2])), 95.0 if n == "manhole" else 150.0, true)
		for k in l.size():
			var e: Array = l[k]; var y := World.land(e[1], e[2]); var B := Basis(Vector3.UP, e[3])
			if n == "manhole": var nn := Vector3(World.land(float(e[1]) - .5, e[2]) - World.land(float(e[1]) + .5, e[2]), 1, World.land(e[1], float(e[2]) - .5) - World.land(e[1], float(e[2]) + .5)).normalized(); B = Basis(Quaternion(Vector3.UP, nn)) * B; y += .012
			for w in [0, 2]: km[k][w].set_instance_transform(km[k][1], Transform3D(B, Vector3(e[1], y, e[2]))); km[k][w].set_instance_color(km[k][1], e[4])
	# 신호등
	var sm := _pair("signal", _sigs.map(func(s): return Vector2(s[0], s[1])), 380.0)
	for a in 2:
		var mine := _sigs.filter(func(s: Array) -> bool: return int(s[3]) == a)
		if mine.is_empty(): continue
		for q in 3: # 빨강, 노랑, 초록
			var l := Geo.multi(root, S.lens[a * 3 + q], mine.size(), false, false); l.custom_aabb = box
			for k in mine.size(): l.set_instance_transform(k, Transform3D(Basis(Vector3.UP, mine[k][2]), Vector3(mine[k][0], World.land(mine[k][0], mine[k][1]), mine[k][1])))
	for k in _sigs.size(): # 거리 이름판
		var s: Array = _sigs[k]; var y := World.land(s[0], s[1]); var f := Vector2(sin(s[2]), cos(s[2])); var rt := Vector2(f.y, -f.x); var v := Vector2(s[0], s[1]) - rt * 2.4; var n: int = s[4]
		for e: float in [1.0, -1.0]: _road_sign(v + f * e * .04, f * e, y + 5.6, .95, .22, Rect2(posmod(n, 2) * 256, (n >> 1) * 64, 256, 64))
		circle_col(s[0], s[1], .15, y + 6); for w in [0, 2]: sm[k][w].set_instance_transform(sm[k][1], Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], y, s[1])))

## 먼 나무 그물에 바닥 그늘 한 장을 더한다(UV.x가 1보다 크면 그늘. treefar.gdshader)
static func _shadowed(me: ArrayMesh) -> ArrayMesh:
	var a := me.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var k := v.size(); var w := me.get_aabb().size
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(Vector3(q.x * w.x / 2, (q.y + 1) * w.y / 2, 0)); n.append(Vector3.UP); u.append(Vector2(2.5 + q.x * .5, .5 + q.y * .5))
	i.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = v; b[Mesh.ARRAY_NORMAL] = n; b[Mesh.ARRAY_TEX_UV] = u; b[Mesh.ARRAY_INDEX] = i; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); return o

## 어디서나 되풀이되는 물건의 모양. 한 번만 만든다
static func make_shared() -> Dictionary:
	var S := {}
	# 나무: 실물 스캔을 줄인 그물(tools/trees.py). 0, 1 활엽수, 2, 3 침엽수
	S.tree = []; S.low = []; S.kin = []; var fm := City._sm("tree", {tex = load("res://assets/trees/cards.webp"), bare = load("res://assets/trees/cards_bare.webp")}); var em := City._sm("tree", {tex = load("res://assets/trees/cards.webp"), ever = 1.0}); var lm := City._sm("treefar", {tex = load("res://assets/trees/far.webp"), bare = load("res://assets/trees/far_bare.webp"), tex_n = load("res://assets/trees/far_n.webp")})
	for t in 4:
		var n: String = ["oak", "elm", "fira", "firb"][t]; var me: ArrayMesh = load("res://assets/trees/%s.res" % n).duplicate(); me.surface_set_material(0, City._sm("matte", {tex = City.tex("bark" if t < 2 else "bark_pine"), tex_n = City.tex("bark_n" if t < 2 else "bark_pine_n"), tri = .9, bump = 1.0})); me.surface_set_material(1, fm if t < 2 else em); S.tree.append(me)
		var lo := _shadowed(load("res://assets/trees/%s_far.res" % n)); lo.surface_set_material(0, lm); S.low.append(lo); var z: Vector3 = lo.get_aabb().size; var z0: Vector3 = S.low[0].get_aabb().size; S.kin.append(Vector2(z.x / z0.x, z.y / z0.y))
	# 길가 물건: tools/cars/furnish.py가 구운 그물. 가까운 것과 먼 것
	S.kit = {}; var km := City._sm("kit", {}); var kg := City._sm("carglass", {})
	for n: String in ["mailbox", "bin", "hydrant", "parkmeter", "newsbox", "bench", "bollard", "bollardy", "lamppost", "signal", "manhole"]:
		S.kit[n] = []
		for e in ["near", "far"]:
			var me: ArrayMesh = load("res://assets/street/%s_%s.res" % [n, e]); me.surface_set_material(0, km); S.kit[n].append(me)
			if me.get_surface_count() > 1: me.surface_set_material(1, kg)
	var bg := Geo.new(); bg.box(0, 6.262, 1.62, .20, .022, .40, Color.WHITE)
	City._bulb_mat = Geo.mat({shading_mode = 0})
	S.bulb = bg.mesh(City._bulb_mat)
	City._pool_mat = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	S.lens = []
	for a in 2: for q in 3:
		var lg := Geo.new(); var lo := Vector3(-4.7, 5.64 - q * .37, .135); for e in 14: lg.tri(lo, lo + Vector3(cos(TAU * e / 14), sin(TAU * e / 14), 0) * .145, lo + Vector3(cos(TAU * (e + 1) / 14), sin(TAU * (e + 1) / 14), 0) * .145, Color.WHITE); var mt := Geo.mat({shading_mode = 0, cull_mode = 2}); City._sig_mats.append(mt); S.lens.append(lg.mesh(mt))
	# 풀, 고사리, 덤불, 바위(tools/plants.py)
	var get_ := func(n: String, m: Material) -> Mesh: var me: ArrayMesh = load("res://assets/trees/%s.res" % n).duplicate(); me.surface_set_material(0, m); return me
	var pt := load("res://assets/trees/plants.webp"); City._lawn_mesh = get_.call("lawn", City._sm("plant", {tex = pt, strip = 1.0, reach = 21.0, gain = 1.3})); S.tuft = get_.call("lawn", City._sm("plant", {tex = pt, strip = 1.0, gain = 1.3})); var pm := City._sm("plant", {tex = pt, sway = .05, gain = 1.0}); for n in ["fern", "shrub", "shrub2", "sapling"]: S[n] = get_.call(n, pm)
	var rg := Geo.new() # 길게 선 판 셋과 가로지르는 판 다섯: 이랑을 따라 봐도 비지 않는다
	for q in 3: rg.quad(Vector3(q * 1.2 - 1.2, .28, (q - 1) * .1), Vector3(.64, 0, .16 if q % 2 else -.16), Vector3(0, .3, 0), Vector3.UP, Color.WHITE, Vector4(.002, .876, .248, .999))
	for q in 5: rg.quad(Vector3(q * .72 - 1.44, .28, 0), Vector3(.12 if q % 2 else -.10, 0, .32), Vector3(0, .3, 0), Vector3.UP, Color.WHITE, Vector4(.02 + q * .02, .876, .14 + q * .02, .999))
	S.row = rg.mesh(City._sm("plant", {tex = pt, strip = 1.0, sway = .06}))
	var rm := City._sm("rock", {tex = load("res://assets/trees/rocks.webp"), land_n = City.arr("land_n")}); for n in ["r0", "r1", "r2", "r3", "r4", "st", "log", "dt", "twig"]: S[n] = get_.call(n, rm)
	var fl := ArrayMesh.new(); fl.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, S.tree[2].surface_get_arrays(0)); fl.surface_set_material(0, S.tree[2].surface_get_material(0)); S.fall = fl # 쓰러진 소나무 줄기
	Sites.shared(S); return S
