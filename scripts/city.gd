extends Node
## 도시 생성: 도로, 건물, 간판, 나무, 가로등, 충돌 영역, 길 찾기

const N := 8          ## 한 변의 블록 수
const P := 84.0       ## 블록 간격
const HR := 8.0       ## 도로 반폭
const HALF := N * P / 2
const LIMIT := HALF + 60
const CELL := 21.0

class Col:
	var x0 := 0.0; var x1 := 0.0; var z0 := 0.0; var z1 := 0.0; var h := 0.0
	var r := 0.0; var cx := 0.0; var cz := 0.0; var off := false; var prop: Prop = null

class Prop:
	var pos := Vector3.ZERO; var yaw := 0.0; var idx := 0; var mms: Array[MultiMesh] = []
	var tilt := 0.0; var vt := 0.0; var dir := 0.0; var vx := 0.0; var vz := 0.0

var grid := {}
var ramps := []
var park_spots := []
var pickups := []
var falling: Array[Prop] = []
var signal_t := 0.0
var root: Node3D

var _rng := RandomNumberGenerator.new()
var _batches := {}
var _mats := {}
var _night := []
var _pool_mat: StandardMaterial3D
var _bulb_mat: StandardMaterial3D
var _sig_mats: Array[StandardMaterial3D] = []
var water_mat: StandardMaterial3D
var hill_mat: StandardMaterial3D

func road(k: int) -> float: return k * P - HALF
func R() -> float: return _rng.randf()
func pick(a: Array): return a[_rng.randi() % a.size()]

# ---------- 도로 ----------
func node_ok(a: int, b: int) -> bool: return a >= 0 and b >= 0 and a <= N and b <= N and not (a == 4 and b == 4)
func is_park(bx: int, bz: int) -> bool: return (bx == 3 or bx == 4) and (bz == 3 or bz == 4)

func district(bx: int, bz: int) -> String:
	if is_park(bx, bz): return "park"
	if bx >= 6 and bz >= 5: return "port"
	if bz <= 1: return "apt"
	if bx <= 2 and bz >= 4: return "old"
	if bx >= 2 and bx <= 5 and bz >= 2 and bz <= 5: return "down"
	return "mid"

func place_name(x: float, z: float) -> String:
	if absf(x) > HALF + 9 or absf(z) > HALF + 9: return "해안 산책로"
	return {"park": "안개공원", "port": "동부항", "apt": "윗마을", "old": "등대시장", "down": "중앙로", "mid": "새길동"}[district(clampi(int((x + HALF) / P), 0, N - 1), clampi(int((z + HALF) / P), 0, N - 1))]

## 가장 가까운 도로 구간 {a, b, x, z}
func edge_at(x: float, z: float) -> Dictionary:
	var best := {}; var bd := 1e9
	var gx := (x + HALF) / P; var gz := (z + HALF) / P
	for k in [floori(gx), ceili(gx)]:
		var i := clampi(k, 0, N); var j := clampi(floori(gz), 0, N - 1)
		if not node_ok(i, j) or not node_ok(i, j + 1): continue
		var d := absf(x - road(i)) + maxf(0, absf(z) - HALF)
		if d < bd: bd = d; best = {a = Vector2i(i, j), b = Vector2i(i, j + 1), x = road(i), z = clampf(z, road(j), road(j + 1))}
	for k in [floori(gz), ceili(gz)]:
		var j := clampi(k, 0, N); var i := clampi(floori(gx), 0, N - 1)
		if not node_ok(i, j) or not node_ok(i + 1, j): continue
		var d := absf(z - road(j)) + maxf(0, absf(x) - HALF)
		if d < bd: bd = d; best = {a = Vector2i(i, j), b = Vector2i(i + 1, j), x = clampf(x, road(i), road(i + 1)), z = road(j)}
	if best.is_empty(): # 공원 한가운데
		var s := 1 if x >= 0 else -1
		return {a = Vector2i(4 + s, 4), b = Vector2i(4 + s, 5), x = road(4 + s), z = clampf(z, -P, P)} if z >= 0 else {a = Vector2i(4 + s, 3), b = Vector2i(4 + s, 4), x = road(4 + s), z = clampf(z, -P, P)}
	return best

## 도로를 따라가는 길 (Vector2 = x, z)
func route(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	var s := edge_at(x0, z0); var e := edge_at(x1, z1)
	if s.a == e.a and s.b == e.b: return PackedVector2Array([Vector2(s.x, s.z), Vector2(e.x, e.z), Vector2(x1, z1)])
	var dist := PackedFloat32Array(); dist.resize(81); dist.fill(1e9)
	var prev := PackedInt32Array(); prev.resize(81); prev.fill(-1)
	var queue: Array[int] = []
	for q: Vector2i in [s.a, s.b]:
		dist[q.y * 9 + q.x] = absf(road(q.x) - s.x) + absf(road(q.y) - s.z); queue.append(q.y * 9 + q.x)
	while not queue.is_empty():
		var bi := 0
		for q in queue.size():
			if dist[queue[q]] < dist[queue[bi]]: bi = q
		var k: int = queue.pop_at(bi)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var a := k % 9 + d.x; var b := k / 9 + d.y
			if not node_ok(a, b): continue
			var v := b * 9 + a
			if dist[k] + P < dist[v] - .01: dist[v] = dist[k] + P; prev[v] = k; queue.append(v)
	var ca: float = dist[e.a.y * 9 + e.a.x] + absf(road(e.a.x) - e.x) + absf(road(e.a.y) - e.z)
	var cb: float = dist[e.b.y * 9 + e.b.x] + absf(road(e.b.x) - e.x) + absf(road(e.b.y) - e.z)
	var en: Vector2i = e.a if ca < cb else e.b
	var o := PackedVector2Array([Vector2(x1, z1), Vector2(e.x, e.z)])
	var k := en.y * 9 + en.x
	while k >= 0: o.append(Vector2(road(k % 9), road(k / 9))); k = prev[k]
	o.append(Vector2(s.x, s.z)); o.reverse()
	return o

## 지나온 지점을 길에서 지운다. 다음 지점이 건물에 가려 있으면 먼저 도로로 돌아간다
func trim(path: PackedVector2Array, x: float, z: float) -> PackedVector2Array:
	var me := Vector2(x, z)
	while path.size() > 1:
		var a := path[0]; var b := path[1]
		if (a.distance_to(me) < 11 or (a - me).dot(b - a) < 0) and (a.distance_to(me) < 3 or not blocked(x, z, b.x, b.y, 1.0)): path.remove_at(0)
		else: break
	return path

## 신호: 축 0 = z방향 도로, 1 = x방향 도로
func green(axis: int) -> bool: return fmod(signal_t, 12.0) < 10.0 and (1 if fmod(signal_t, 24.0) > 12.0 else 0) == axis

# ---------- 충돌 ----------
func _add_col(k: Col) -> void:
	for a in range(floori(k.x0 / CELL), floori(k.x1 / CELL) + 1):
		for b in range(floori(k.z0 / CELL), floori(k.z1 / CELL) + 1):
			var v := Vector2i(a, b)
			if grid.has(v): grid[v].append(k)
			else: grid[v] = [k]

func box_col(x: float, z: float, w: float, d: float, h: float) -> void:
	var k := Col.new(); k.x0 = x - w / 2; k.x1 = x + w / 2; k.z0 = z - d / 2; k.z1 = z + d / 2; k.h = h; _add_col(k)

func circle_col(x: float, z: float, r: float, h: float, prop: Prop = null) -> void:
	var k := Col.new(); k.x0 = x - r; k.x1 = x + r; k.z0 = z - r; k.z1 = z + r; k.h = h; k.r = r; k.cx = x; k.cz = z; k.prop = prop; _add_col(k)

## 원을 막는 물체들: [법선x, 법선z, 깊이, Col]
func hits(x: float, z: float, r: float, y: float) -> Array:
	var out := []
	for a in range(floori((x - r) / CELL), floori((x + r) / CELL) + 1):
		for b in range(floori((z - r) / CELL), floori((z + r) / CELL) + 1):
			var list = grid.get(Vector2i(a, b))
			if list == null: continue
			for k: Col in list:
				if k.off or y > k.h: continue
				if k.r > 0:
					var dx := x - k.cx; var dz := z - k.cz; var m := r + k.r; var d2 := dx * dx + dz * dz
					if d2 < m * m: var d := sqrt(d2) + .0001; out.append([dx / d, dz / d, m - d, k])
				else:
					var px := clampf(x, k.x0, k.x1); var pz := clampf(z, k.z0, k.z1); var dx := x - px; var dz := z - pz; var d2 := dx * dx + dz * dz
					if d2 >= r * r: continue
					if d2 > 1e-6: var d := sqrt(d2); out.append([dx / d, dz / d, r - d, k])
					else:
						var l := x - k.x0; var q := k.x1 - x; var t := z - k.z0; var w := k.z1 - z; var m := minf(minf(l, q), minf(t, w))
						if m == l: out.append([-1.0, 0.0, l + r, k])
						elif m == q: out.append([1.0, 0.0, q + r, k])
						elif m == t: out.append([0.0, -1.0, t + r, k])
						else: out.append([0.0, 1.0, w + r, k])
	return out

func solid_at(x: float, z: float, y: float) -> bool:
	var list = grid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list != null:
		for k: Col in list:
			if k.r == 0 and y < k.h and x > k.x0 and x < k.x1 and z > k.z0 and z < k.z1: return true
	return false

func blocked(x0: float, z0: float, x1: float, z1: float, y := 1.5) -> bool:
	var m := ceili(Vector2(x1 - x0, z1 - z0).length() / 3)
	for q in range(1, m):
		if solid_at(lerpf(x0, x1, float(q) / m), lerpf(z0, z1, float(q) / m), y): return true
	return false

func ground(x: float, z: float) -> float:
	for r in ramps:
		var dx: float = x - r.x; var dz: float = z - r.z
		if absf(dx) > 9 or absf(dz) > 9: continue
		var a: float = dx * r.dx + dz * r.dz; var b := absf(-dx * r.dz + dz * r.dx)
		if b < r.w / 2 and absf(a) < r.l / 2: return .05 + (a / r.l + .5) * r.h
	if absf(x) > HALF + HR or absf(z) > HALF + HR: return .15
	if absf(x) < P - HR and absf(z) < P - HR: return .15
	var fx := absf(fposmod(x + HALF + P / 2, P) - P / 2); var fz := absf(fposmod(z + HALF + P / 2, P) - P / 2)
	return 0.0 if fx < HR or fz < HR else .15

# ---------- 생성 ----------
func _b(m: String, x: float, z: float) -> Geo:
	var k := "%s|%d|%d" % [m, floori(x / 168), floori(z / 168)]
	if not _batches.has(k): _batches[k] = Geo.new()
	return _batches[k]

func tex(s: String) -> Texture2D: return load("res://assets/tex/%s.png" % s)

func _lit(name: String, o: Dictionary, k: float, mn := 0.0) -> void:
	var m := Geo.mat(o); m.emission_enabled = true; m.emission = Color.BLACK; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color.WHITE; m.emission_energy_multiplier = mn
	_mats[name] = m; _night.append([m, k, mn])

func build(parent: Node3D) -> void:
	root = parent
	_rng.seed = 20261
	grid.clear(); ramps.clear(); park_spots.clear(); pickups.clear(); _batches.clear(); _night.clear(); falling.clear(); _sig_mats.clear()
	_lit("glass", {albedo_texture = tex("glass"), emission_texture = tex("glass_em"), roughness = .22, metallic_specular = .8, metallic = .35}, 1.6)
	for s in ["office", "brick", "apt"]: _lit(s, {albedo_texture = tex(s), emission_texture = tex(s + "_em")}, 1.6)
	_lit("shop", {albedo_texture = tex("shop"), emission_texture = tex("shop_em")}, .95, .12)
	_lit("sign", {albedo_texture = tex("sign"), emission_texture = tex("sign")}, 1.5, .12)
	_mats.plain = Geo.mat()
	_mats.pave = Geo.mat({albedo_texture = tex("pave")})
	_mats.metal = Geo.mat({albedo_texture = tex("metal"), roughness = .6, metallic_specular = .4})
	_mats.mark = Geo.mat()
	_ground(); _roads(); _blocks(); _landmarks(); _instances()
	for k in _batches:
		var nm: String = k.get_slice("|", 0)
		var mi := MeshInstance3D.new()
		mi.mesh = _batches[k].mesh(_mats[nm])
		if nm in ["mark", "pave", "sign"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	_batches.clear()

func _add(me: Mesh, pos: Vector3, m: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.position = pos; mi.material_override = m
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi); return mi

func _ground() -> void:
	var W := Color.WHITE
	var asp := PlaneMesh.new(); asp.size = Vector2.ONE * (HALF + HR) * 2
	_add(asp, Vector3.ZERO, Geo.mat({albedo_texture = tex("asphalt"), uv1_scale = Vector3(60, 60, 1), roughness = .85, metallic_specular = .3}))
	var O := HALF + HR; var S := LIMIT + 14 - O
	for r in [[0, O + S / 2, O * 2 + S * 2, S, "#cdb386"], [0, -O - S / 2, O * 2 + S * 2, S, "#73904f"], [-O - S / 2, 0, S, O * 2, "#cdb386"], [O + S / 2, 0, S, O * 2, "#84827b"]]:
		_b("plain", r[0], r[1]).flat(r[0], .13, r[1], r[2], r[3], Color(r[4]))
	for s in [-1, 1]:
		_b("pave", 0, s * O).box(0, 0, s * (O + 3), O * 2 + 12, .16, 6, W, 4, 4)
		_b("pave", s * O, 0).box(s * (O + 3), 0, 0, 6, .16, O * 2, W, 4, 4)
	water_mat = StandardMaterial3D.new(); water_mat.albedo_color = Color("#1f5b6b"); water_mat.roughness = .18; water_mat.metallic = .2
	var nt := NoiseTexture2D.new(); nt.width = 256; nt.height = 256; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 3; nt.generate_mipmaps = true
	var fn := FastNoiseLite.new(); fn.frequency = .02; nt.noise = fn
	water_mat.normal_enabled = true; water_mat.normal_texture = nt; water_mat.normal_scale = .5; water_mat.uv1_scale = Vector3(130, 130, 1)
	var wp := PlaneMesh.new(); wp.size = Vector2(2600, 2600); _add(wp, Vector3(0, -.4, 0), water_mat)
	var g := Geo.new()
	for k in 44:
		var a := k / 44.0 * TAU; var r := 880 + R() * 140; var h := 40 + R() * 110; var w := 90 + R() * 70
		var o := Vector3(cos(a) * r, -5, sin(a) * r); var t := Vector3(-sin(a), 0, cos(a)) * w
		g.tri(o - t, o + t, o + Vector3(0, h, 0), Color.WHITE); g.tri(o + t, o - t, o + Vector3(0, h, 0), Color.WHITE)
	hill_mat = StandardMaterial3D.new(); hill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hill_mat.disable_fog = true
	_add(g.mesh(), Vector3.ZERO, hill_mat)

var _lamps := []; var _trees := []; var _sigs := []; var _bins := []

func _roads() -> void:
	_lamps.clear(); _trees.clear(); _sigs.clear(); _bins.clear()
	var yel := Color("#e8b23a"); var wh := Color("#dcdad2")
	for i in N + 1: for j in N + 1: for ax in 2:
		if not node_ok(i, j) or not node_ok(i + (1 - ax), j + ax): continue
		var x := road(i); var z := road(j)
		var at := func(t: float, o: float) -> Vector2: return Vector2(x + o, z + t) if ax else Vector2(x + t, z + o)
		var put := func(t: float, o: float, l: float, w: float, c: Color):
			var v: Vector2 = at.call(t, o); _b("mark", v.x, v.y).flat(v.x, .025, v.y, w if ax else l, l if ax else w, c)
		put.call(P / 2, -.16, P - 30, .13, yel); put.call(P / 2, .16, P - 30, .13, yel)
		for s in [-1, 1]:
			put.call(P / 2, s * 5.5, P - 30, .1, wh)
			for k in 9: put.call(11.0 if s < 0 else P - 11, -6.4 + k * 1.6, 3, .8, wh)
			put.call(14.2 if s < 0 else P - 14.2, (3.8 if ax else -3.8) * -s, .4, 7, wh)
			for t in [21.0, 63.0]:
				var v: Vector2 = at.call(t, s * (HR + .7)); _lamps.append([v.x, v.y, (-s * PI / 2) if ax else (PI if s > 0 else 0.0)])
			for t in [32.0, 50.0]:
				if R() < .72: var v: Vector2 = at.call(t, s * (HR + 1.3)); _trees.append([v.x, v.y, 0])
			if R() < .4: var v: Vector2 = at.call(41.0, s * (HR + 1.1)); _bins.append(v)
			if R() < .5:
				var v: Vector2 = at.call(26 + R() * 32, s * 6.75)
				# 우측통행 방향으로 주차
				var yaw := (PI if s < 0 else 0.0) if ax else (PI / 2 if s > 0 else -PI / 2)
				if ax: yaw = 0.0 if s < 0 else PI
				park_spots.append({x = v.x, z = v.y, yaw = yaw})
	for i in N + 1: for j in N + 1:
		if not node_ok(i, j): continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if node_ok(i - d.x, j - d.y): _sigs.append([road(i) + d.x * 9 - d.y * 9, road(j) + d.y * 9 + d.x * 9, atan2(-d.x, -d.y), 1 if d.x else 0])

const ROOFS := ["#5f8a68", "#5f8a68", "#8d8a80", "#a7603f", "#777c80"]

func _sign(x: float, z: float, w: float, d: float, side: int, y: float, k: int) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var hw := minf(3, (d if side % 2 else w) / 2 - .5)
	var o := Vector3(x, y, z) + nn * ((w if side % 2 else d) / 2 + .32)
	var uv := Vector4(k % 4 / 4.0 + .002, 1 - (k / 4 + 1) / 16.0 + .001, (k % 4 + 1) / 4.0 - .002, 1 - (k / 4) / 16.0 - .001)
	_b("sign", x, z).quad(o, Vector3(nn.z, 0, -nn.x) * hw, Vector3(0, hw / 4, 0), nn, Color.WHITE, uv)

func _vsign(x: float, z: float, w: float, d: float, side: int, y: float) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var a := Vector3(nn.z, 0, -nn.x); var k := _rng.randi() % 32
	var o := Vector3(x, y, z) + nn * ((w if side % 2 else d) / 2 + .85) + a * ((d if side % 2 else w) / 2 - .6) * (1 if R() < .5 else -1)
	var uv := Vector4(k % 16 / 16.0 + .002, .5 - (k / 16 + 1) / 4.0 + .001, (k % 16 + 1) / 16.0 - .002, .5 - (k / 16) / 4.0 - .001)
	_b("sign", x, z).quad(o + a * .1, -nn * .6, Vector3(0, 2.4, 0), a, Color.WHITE, uv)
	_b("sign", x, z).quad(o - a * .1, nn * .6, Vector3(0, 2.4, 0), -a, Color.WHITE, uv)

func _bld(x: float, z: float, w: float, d: float, h: float, style: String, tint: String, shop := false) -> void:
	var t := Color(tint); var sh := 3.7 if shop else 0.0; var y := .15 + h
	_b(style, x, z).box(x, .15 + sh, z, w, h - sh, d, t, 24, 26, (_rng.randi() % 8) / 8.0, (_rng.randi() % 8) / 8.0, false)
	if shop: _b("shop", x, z).box(x, .15, z, w + .3, sh, d + .3, Color.WHITE, 40, sh, (_rng.randi() % 8) / 8.0)
	var pb := _b("plain", x, z); var pc := t.darkened(.2)
	pb.flat(x, y, z, w, d, Color(pick(ROOFS)))
	for s in [-1, 1]:
		pb.box(x, y, z + s * (d / 2 - .15), w, .8, .3, pc); pb.box(x + s * (w / 2 - .15), y, z, .3, .8, d, pc)
	pb.box(x + w * .2, y, z - d * .2, minf(4, w * .35), 2.6, minf(4, d * .35), pc)
	if R() < .6 and h < 40: pb.box(x - w * .22, y, z + d * .2, 1.8, 2, 1.8, Color(pick(["#3f78a8", "#e0b23c", "#d9dcdc"])))
	box_col(x, z, w + (.3 if shop else 0.0), d + (.3 if shop else 0.0), y)
	if shop:
		for s in 4:
			if R() < .8: _sign(x, z, w, d, s, 4.65, _rng.randi() % 28)
			if h > 11 and R() < .5: _vsign(x, z, w, d, s, 9.5)

func _crate(x: float, z: float, y: float, rot: bool) -> void:
	_b("metal", x, z).box(x, y, z, 2.6 if rot else 9.0, 2.7, 9.0 if rot else 2.6, Color(pick(["#c8553d", "#2f7d8c", "#e0a43a", "#5a7d4a", "#3d5a8c", "#d8d4c8"])), 2.4, 2.7)

func _blocks() -> void:
	for bx in N: for bz in N:
		var x := road(bx) + P / 2; var z := road(bz) + P / 2; var D := district(bx, bz)
		if D == "park": continue
		_b("pave", x, z).box(x, 0, z, P - HR * 2, .15, P - HR * 2, Color.WHITE, 4, 4)
		match D:
			"down":
				var one := R() < .3
				for t in ([[0, 0, 44.0]] if one else [[-15, -15, 27.0], [15, -15, 27.0], [-15, 15, 27.0], [15, 15, 27.0]]):
					var h := 92 + R() * 30 if one else 24 + R() * 52
					var st := "glass" if R() < .55 else "office"
					var tint: String = pick(["#a8c9cf", "#8fb0bf", "#c0d3cf", "#9fb7a9"] if st == "glass" else ["#e8d9bd", "#d9cfc2", "#c9b49a", "#e6e0d6"])
					var tx: float = x + t[0]; var tz: float = z + t[1]; var w: float = t[2]
					_bld(tx, tz, w, w, 9, "office", "#d9d2c6", true)
					var w2 := w - 5 - R() * 4; var d2 := w - 5 - R() * 4
					_bld(tx, tz, w2, d2, h, st, tint)
					if h > 60:
						_bld(tx, tz, w2 * .6, d2 * .6, h + 12, st, tint); _b("plain", tx, tz).box(tx, h + 12, tz, .5, 14, .5, Color("#d8553c"))
			"mid":
				for ox in [-20, 0, 20]: for oz in [-15, 15]:
					_bld(x + ox, z + oz, 17.5, 26, 9.9 + (_rng.randi() % 6) * 3.25, "office" if R() < .5 else "brick", pick(["#e9dcc3", "#d6a98a", "#c98f74", "#d8dcd6", "#b7c4bd", "#e7c9a0"]), true)
			"old":
				var market := bx == 1 and bz == 6
				for a in 4: for b in 4:
					if market and a in [1, 2] and b in [1, 2]: continue
					_bld(x - 23 + a * 15.3, z - 23 + b * 15.3, 12 + R() * .8, 12 + R() * .8, 6.95 + (_rng.randi() % 3) * 3.25, "brick", pick(["#c9785a", "#b9654a", "#e2c49a", "#d99b76", "#cfd3c6", "#e6ddc9"]), a in [0, 3] or b in [0, 3])
				if market:
					for k in 6:
						var px := x - 8 + k % 3 * 8; var pz := z - 4 + k / 3 * 8; var g := _b("plain", px, pz)
						g.box(px, .15, pz, 3, .9, 2, Color("#a8754a")); g.box(px, 2.4, pz, 3.8, .15, 2.8, Color(pick(["#d9543c", "#e0a43a", "#2f7d6b", "#355a8c"])))
						for s in [-1, 1]: g.box(px + s * 1.6, .15, pz - 1.1, .1, 2.3, .1, Color("#cccccc"))
						box_col(px, pz, 3, 2, 2.4)
			"apt":
				_b("plain", x, z).flat(x, .17, z, 58, 58, Color("#6f8f4c"))
				for k in 3:
					var az := z - 21 + k * 21; var h := 39 + (_rng.randi() % 4) * 3.25
					_bld(x, az, 46, 10, h, "apt", pick(["#f3e6d0", "#e8ecea", "#f0d8c4"]))
					_b("plain", x, az).box(x, .15, az, 46.2, 3, 10.2, Color("#b0785c"))
					for s in [-1, 1]:
						var q := 28 + (k + bx) % 4
						_b("sign", x, az).quad(Vector3(x + s * 23.15, h - 5, az), Vector3(0, 0, -s * 4), Vector3(0, 1, 0), Vector3(s, 0, 0), Color.WHITE, Vector4(q % 4 / 4.0 + .002, .5626, (q % 4 + 1) / 4.0 - .002, .6245))
					for q in 5: _trees.append([x - 22 + q * 11, az + 9.6, 1])
			"port":
				_b("plain", x, z).flat(x, .17, z, 60, 60, Color("#858379"))
				if (bx + bz) % 2:
					for s in [-1, 1]:
						var wx: float = x + s * 15
						_b("metal", wx, z).box(wx, .15, z - 8, 24, 11, 38, Color(pick(["#7f9ba6", "#b8674a", "#c2b48f"])), 3, 3); _b("plain", wx, z).box(wx, 11.15, z - 8, 25, .5, 39, Color("#6b7478")); box_col(wx, z - 8, 24, 38, 11.6); _sign(wx, z - 8, 24, 38, 0, 7, _rng.randi() % 28)
					for k in 4:
						var y := 1 + _rng.randi() % 2
						for q in y: _crate(x - 21 + k * 14, z + 23, .15 + q * 2.7, false)
						box_col(x - 21 + k * 14, z + 23, 9, 2.6, y * 2.7)
				else:
					for a in 5: for b in 4:
						if R() < .22: continue
						var y := 1 + _rng.randi() % 4
						for q in y: _crate(x - 24 + a * 12, z - 22 + b * 14.5, .15 + q * 2.7, true)
						box_col(x - 24 + a * 12, z - 22 + b * 14.5, 2.6, 9, y * 2.7)

func _landmarks() -> void:
	var O := HALF + HR
	for z in [110.0, 190.0, 270.0]: # 항구 크레인
		var x := O + 26; var g := _b("plain", x, z); var c := Color("#d8553c")
		for s in [-8, 8]:
			for a in [-7, 7]: g.box(x + a, .1, z + s, 1.2, 34, 1.2, c); box_col(x + a, z + s, 1.2, 1.2, 34)
			g.box(x, 18, z + s, 15, 1, 1, c); g.box(x, 34, z + s, 15, 1.2, 1.2, c)
		g.box(x + 14, 35, z, 62, 1.8, 2.4, c); g.box(x - 2, 36.8, z, 6, 4, 5, Color("#eee6d2")); g.box(x, 35, z, 1.4, 16, 1.4, c)
	var lx := -O - 40; var lz := O + 40 # 등대
	_b("plain", lx, lz).box(lx, .1, lz, 12, 2, 12, Color("#b8b2a4")); box_col(lx, lz, 12, 12, 30)
	var cy := CylinderMesh.new(); cy.top_radius = 2.1; cy.bottom_radius = 3.4; cy.height = 24; cy.radial_segments = 16
	_add(cy, Vector3(lx, 14, lz), Geo.mat({albedo_texture = tex("stripe"), uv1_scale = Vector3(1, 2, 1)}), true)
	var lt := CylinderMesh.new(); lt.top_radius = 1.7; lt.bottom_radius = 1.7; lt.height = 2.6
	_add(lt, Vector3(lx, 27.3, lz), Geo.mat({albedo_color = Color("#fff0b8"), shading_mode = 0}))
	var lc := CylinderMesh.new(); lc.top_radius = 0; lc.bottom_radius = 2.6; lc.height = 2.2
	_add(lc, Vector3(lx, 29.7, lz), Geo.mat({albedo_color = Color("#cf4a34")}))
	# 공원
	var PS := P * 2 - HR * 2
	_b("pave", 1, 1).box(0, 0, 0, PS, .15, PS, Color.WHITE, 4, 4); _b("plain", 1, 1).flat(0, .17, 0, PS - 10, PS - 10, Color("#648a45"))
	_b("mark", 1, 1).flat(0, .2, 0, 7, PS - 8, Color("#cdb98f")); _b("mark", 1, 1).flat(0, .205, 0, PS - 8, 7, Color("#cdb98f"))
	var pd := CylinderMesh.new(); pd.top_radius = 17; pd.bottom_radius = 17; pd.height = .2; pd.radial_segments = 40; _add(pd, Vector3(38, .16, 36), water_mat)
	var rim := TorusMesh.new(); rim.inner_radius = 16.6; rim.outer_radius = 17.8; rim.rings = 40; rim.ring_segments = 6; _add(rim, Vector3(38, .2, 36), Geo.mat({albedo_color = Color("#a39c8c")}))
	circle_col(38, 36, 17.4, 1.2)
	var g := _b("plain", 1, 1)
	for a in [-4, 4]: for s in [-4, 4]: g.box(-36 + a, .15, -34 + s, .6, 4, .6, Color("#b5442f")); box_col(-36 + a, -34 + s, .6, .6, 4)
	var rf := Color("#39534f"); g.box(-36, 4.1, -34, 11, .5, 11, rf); g.box(-36, 4.6, -34, 8, .9, 8, rf); g.box(-36, 5.5, -34, 4.4, .9, 4.4, rf); g.box(-36, 6.4, -34, 1, 1, 1, Color("#d8b25a"))
	for k in 110:
		var x := (R() - .5) * 136; var z := (R() - .5) * 136
		if absf(x) < 6 or absf(z) < 6 or Vector2(x - 38, z - 36).length() < 20 or Vector2(x + 36, z + 34).length() < 10: continue
		_trees.append([x, z, 0 if R() < .4 else 1])
	for k in 130: _trees.append([(R() * 2 - 1) * LIMIT, -O - 12 - R() * 44, 1])
	for k in 30: _trees.append([-O - 26 - R() * 20, (R() * 2 - 1) * HALF, 1])
	for r in [[O + 14, 20, 0, 1], [O + 14, -150, 0, -1], [-O - 16, 150, 0, -1], [0, -58, 0, 1], [-120, O + 18, 1, 0], [140, O + 18, -1, 0], [-O - 16, -120, 0, 1]]: _ramp(r[0], r[1], r[2], r[3])
	var spots := [[0, 0], [38, 58], [-36, -34], [O + 40, 150], [O + 40, 230], [O + 14, 45], [O + 14, -175], [-O - 30, O + 24], [-O - 16, 120], [-95, O + 18], [115, O + 18], [road(1) + 42, road(6) + 42], [LIMIT - 8, -LIMIT + 8], [-LIMIT + 10, -LIMIT + 10], [0, -O - 45], [LIMIT - 10, LIMIT - 10], [road(6) + 4 + P / 2, road(1) + 31.5], [road(2) + P / 2, road(0) + 52.5], [0, O + 45], [-O - 16, -92]]
	for k in spots.size(): pickups.append({x = float(spots[k][0]), z = float(spots[k][1]), i = k, got = false})

func _ramp(x: float, z: float, dx: int, dz: int) -> void:
	var l := 13.0; var w := 5.5; var h := 2.7
	ramps.append({x = x, z = z, dx = float(dx), dz = float(dz), l = l, w = w, h = h})
	var g := Geo.new(); var c := Color("#e0a43a"); var a := w / 2; var b := l / 2
	g.quad(Vector3(0, h / 2, 0), Vector3(-a, 0, 0), Vector3(0, h / 2, b), Vector3(0, l, -h).normalized(), c)
	g.quad(Vector3(0, h / 2, b), Vector3(a, 0, 0), Vector3(0, h / 2, 0), Vector3.BACK, c.darkened(.3))
	g.tri(Vector3(a, 0, b), Vector3(a, 0, -b), Vector3(a, h, b), c.darkened(.2)); g.tri(Vector3(-a, 0, -b), Vector3(-a, 0, b), Vector3(-a, h, b), c.darkened(.2))
	for t in [.25, .5, .75]: g.quad(Vector3(0, h * t + .03, -b + l * t), Vector3(-a, 0, 0), Vector3(0, .06, .3), Vector3(0, l, -h).normalized(), Color("#2a2f33"))
	_add(g.mesh(), Vector3(x, .05, z), Geo.mat({cull_mode = 2}), true).rotation.y = atan2(dx, dz)

func _instances() -> void:
	# 나무
	var kinds := [Geo.new(), Geo.new()]
	for s in 5: # 은행나무: 겹친 잎 덩어리
		var o: Vector3 = [Vector3(0, 4.7, 0), Vector3(.75, 3.7, .35), Vector3(-.7, 3.6, -.3), Vector3(.1, 3.5, -.8), Vector3(-.2, 3.9, .75)][s]; var r: float = [1.05, .85, .9, .8, .8][s]
		var pf := []; for q in 7: var an := -PI / 2 + PI * q / 6; pf.append([o.y + sin(an) * r, maxf(.03, cos(an) * r), maxf(.03, cos(an) * r), o.x, o.z])
		kinds[0].body(pf, Color.WHITE.darkened(.1 * (s % 3)), 2, 9)
	for s in 3: kinds[1].body([[1.6 + s * 1.3, 1.75 - s * .45, 1.75 - s * .45], [3.9 + s * 1.3, .05, .05]], Color(1, 1, 1).darkened(.12 - s * .06), 2, 8)
	for t in 2: kinds[t].body([[0, .2, .2], [2.8, .12, .12]], Color(.42, .34, .3), 2, 6)
	var cells := {}
	for t in _trees:
		var k := Vector3i(floori(t[0] / 168), floori(t[1] / 168), t[2])
		if not cells.has(k): cells[k] = []
		cells[k].append(t)
	var fm := Geo.mat()
	for k: Vector3i in cells:
		var list: Array = cells[k]; var mm := Geo.multi(root, kinds[k.z].mesh(fm), list.size(), true)
		mm.custom_aabb = AABB(Vector3(k.x * 168 - 4, 0, k.y * 168 - 4), Vector3(176, 10, 176))
		for q in list.size():
			var s := .85 + R() * .5; mm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, R() * TAU).scaled(Vector3(s, s, s)), Vector3(list[q][0], .1, list[q][1])))
			mm.set_instance_color(q, Color(pick(["#e3b341", "#d99a2f", "#c9b04a", "#8fa54a", "#e0a035"] if k.z == 0 else ["#3f6b4f", "#4d7a52", "#35604f", "#5c8250"])))
			circle_col(list[q][0], list[q][1], .3, 5)
	# 가로등
	var g := Geo.new(); g.body([[0, .12, .12], [6.4, .07, .07]], Color("#4a565c"), 2, 6); g.box(0, 6.35, .9, .1, .1, 2, Color("#4a565c"))
	var bg := Geo.new(); bg.box(0, 6.25, 1.6, .3, .12, .8, Color.WHITE)
	_bulb_mat = Geo.mat({shading_mode = 0})
	var m1 := Geo.multi(root, g.mesh(Geo.mat()), _lamps.size()); var m2 := Geo.multi(root, bg.mesh(_bulb_mat), _lamps.size(), false, false)
	var pools := Geo.new()
	for k in _lamps.size():
		var l: Array = _lamps[k]; var p := Prop.new(); p.pos = Vector3(l[0], .15, l[1]); p.yaw = l[2]; p.idx = k; p.mms = [m1, m2]
		circle_col(l[0], l[1], .15, 6, p); _set_prop(p)
		pools.flat(l[0] + sin(l[2]) * 2.4, .22, l[1] + cos(l[2]) * 2.4, 15, 15, Color.WHITE)
	_pool_mat = Geo.mat({shading_mode = 0, albedo_texture = tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_add(pools.mesh(), Vector3.ZERO, _pool_mat)
	# 휴지통
	var tg := Geo.new(); tg.body([[0, .27, .27], [.95, .32, .32]], Color("#2f7d6b"), 2, 8)
	var m3 := Geo.multi(root, tg.mesh(Geo.mat()), _bins.size())
	for k in _bins.size():
		var p := Prop.new(); p.pos = Vector3(_bins[k].x, .15, _bins[k].y); p.idx = k; p.mms = [m3]; circle_col(_bins[k].x, _bins[k].y, .3, 1.2, p); _set_prop(p)
	# 신호등
	var sg := Geo.new(); var sc := Color("#3b464b"); sg.body([[0, .1, .1], [5.6, .07, .07]], sc, 2, 6); sg.box(-2.5, 5.45, 0, 5, .1, .1, sc); sg.box(-4.6, 5.25, .05, 1.2, .5, .3, sc)
	var sm := Geo.multi(root, sg.mesh(Geo.mat()), _sigs.size(), false, false)
	var lg := Geo.new(); lg.quad(Vector3(-4.6, 5.5, .22), Vector3(.36, 0, 0), Vector3(0, .17, 0), Vector3.BACK, Color.WHITE)
	for a in 2:
		var mt := Geo.mat({shading_mode = 0}); _sig_mats.append(mt)
		var mine := _sigs.filter(func(s): return s[3] == a); var lm := Geo.multi(root, lg.mesh(mt), mine.size(), false, false)
		for k in mine.size(): lm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, mine[k][2]), Vector3(mine[k][0], .1, mine[k][1])))
	for k in _sigs.size(): sm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _sigs[k][2]), Vector3(_sigs[k][0], .1, _sigs[k][1])))

# ---------- 매 프레임 ----------
func set_night(k: float) -> void:
	for e in _night: e[0].emission_energy_multiplier = maxf(e[2], e[1] * k)
	_pool_mat.albedo_color = Color("#ffc67a") * (k * .5)
	_bulb_mat.albedo_color = Color("#fff0c8") * (.45 + k * 1.6)

func update_signals(dt: float) -> void:
	signal_t += dt
	for a in 2:
		var on := (1 if fmod(signal_t, 24.0) > 12.0 else 0) == a
		_sig_mats[a].albedo_color = Color("#37e08a") * 1.4 if green(a) else (Color("#ffc02e") * 1.4 if on else Color("#ff3b28") * 1.4)

func _set_prop(p: Prop) -> void:
	var b := Basis(Vector3.UP, p.yaw)
	if p.tilt > 0: b = Basis(Vector3(cos(p.dir), 0, -sin(p.dir)), p.tilt) * b
	for m in p.mms: m.set_instance_transform(p.idx, Transform3D(b, p.pos))

func break_prop(k: Col, vx: float, vz: float) -> void:
	k.off = true; var p := k.prop
	p.dir = atan2(vx, vz); p.vt = 2 + Vector2(vx, vz).length() * .12; p.vx = vx * .35; p.vz = vz * .35; falling.append(p)

func update_props(dt: float) -> void:
	for q in range(falling.size() - 1, -1, -1):
		var p := falling[q]
		p.vt += 5 * dt; p.tilt = minf(1.53, p.tilt + p.vt * dt); p.pos.x += p.vx * dt; p.pos.z += p.vz * dt; p.vx *= 1 - 2 * dt; p.vz *= 1 - 2 * dt; _set_prop(p)
		if p.tilt >= 1.53 and Vector2(p.vx, p.vz).length() < .3: falling.remove_at(q)

## 미니맵용 전체 지도 (픽셀 = (좌표 + MAP_OFF) * MAP_K)
const MAP_OFF := LIMIT + 20
const MAP_K := 1.0
func draw_map() -> ImageTexture:
	var s := int(MAP_OFF * 2 * MAP_K); var im := Image.create(s, s, false, Image.FORMAT_RGBA8); im.fill(Color("#2d6f80"))
	var r := func(x: float, z: float, w: float, d: float, c: String): im.fill_rect(Rect2i(int((x - w / 2 + MAP_OFF) * MAP_K), int((z - d / 2 + MAP_OFF) * MAP_K), int(w * MAP_K), int(d * MAP_K)), Color(c))
	r.call(0, 0, LIMIT * 2 + 20, LIMIT * 2 + 20, "#cdb98c"); r.call(0, -HALF - 38, LIMIT * 2 + 20, 60, "#6d8a55"); r.call(HALF + 40, 0, 62, HALF * 2, "#9a988f"); r.call(0, 0, HALF * 2 + 16, HALF * 2 + 16, "#f0ead9")
	var col := {down = "#5d7480", mid = "#7d8478", old = "#a8765c", apt = "#7f9667", port = "#8a8478"}
	for a in N: for b in N:
		if not is_park(a, b): r.call(road(a) + P / 2, road(b) + P / 2, P - 14, P - 14, col[district(a, b)])
	r.call(0, 0, P * 2 - 14, P * 2 - 14, "#5f8a4a")
	for a in range(-17, 18): r.call(38, 36 + a, sqrt(289.0 - a * a) * 2, 1, "#2d6f80")
	return ImageTexture.create_from_image(im)
