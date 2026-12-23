extends Node
## 도시 생성: 도로, 건물, 간판, 나무, 가로등, 충돌 영역, 길 찾기

const N := 8          ## 한 변의 블록 수
const P := 84.0       ## 블록 간격
const HR := 8.0       ## 도로 반폭
const HALF := N * P / 2
const LIMIT := HALF + 60
const CELL := 21.0

class Col:
	var y0 := -5.0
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
var hill_mat: StandardMaterial3D ## 강 건너 도시
var _far_mat: StandardMaterial3D ## 그 도시의 밤 불빛
var subs: Array[Vector2] = []; var carts: Array[Vector2] = [] ## 지하철 입구와 핫도그 수레 자리
var vents: Array[Vector3] = [] ## 김이 나는 맨홀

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
	return {"park": "하버 파크", "port": "이스트 피어", "apt": "메이플 힐", "old": "올드 마켓", "down": "다운타운", "mid": "벨포드"}[district(clampi(int((x + HALF) / P), 0, N - 1), clampi(int((z + HALF) / P), 0, N - 1))]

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
				if k.off or y > k.h or y < k.y0: continue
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
			if k.r == 0 and y < k.h and y > k.y0 and x > k.x0 and x < k.x1 and z > k.z0 and z < k.z1: return true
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
	var cs := 42.0 if m in ["prop", "board", "litter", "rail"] else 168.0; var k := "%s|%d|%d" % [m, floori(x / cs), floori(z / cs)] # 소품은 잘게 나눠 가까운 것만 그린다
	if not _batches.has(k): _batches[k] = Geo.new()
	return _batches[k]

func tex(s: String) -> Texture2D: return load("res://assets/tex/%s.png" % s)

func _lit(name: String, o: Dictionary, k: float, mn := 0.0) -> void:
	var m := Geo.mat(o); m.emission_enabled = true; m.emission = Color.BLACK; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color.WHITE; m.emission_energy_multiplier = mn
	_mats[name] = m; _night.append([m, k, mn])

func build(parent: Node3D) -> void:
	root = parent; _steam = null
	_rng.seed = 20261
	grid.clear(); ramps.clear(); park_spots.clear(); pickups.clear(); _batches.clear(); _night.clear(); falling.clear(); _sig_mats.clear()
	for e in [["glass", 1.5, .75], ["office", 1.5, .5], ["brick", 1.5, .5], ["deco", 1.5, .5]]:
		var k: String = e[0]
		_lit(k, {albedo_texture = tex(k), emission_texture = tex(k + "_em"), normal_enabled = true, normal_texture = tex(k + "_n"), normal_scale = 1.0, roughness_texture = tex(k + "_r"), roughness_texture_channel = 1, metallic_specular = e[2]}, e[1])
	_lit("shop", {albedo_texture = tex("shop"), emission_texture = tex("shop_em"), normal_enabled = true, normal_texture = tex("shop_n"), roughness_texture = tex("shop_r"), roughness_texture_channel = 1, metallic_specular = .5}, 1.1, .1)
	_lit("sign", {albedo_texture = tex("sign"), emission_texture = tex("sign")}, 1.5, .12)
	_mats.plain = Geo.mat({albedo_texture = tex("conc"), uv1_triplanar = true, uv1_world_triplanar = true, uv1_scale = Vector3.ONE * .3})
	_mats.awning = Geo.mat({albedo_texture = tex("awning"), cull_mode = 2})
	_mats.grass = Geo.mat({albedo_texture = tex("grass"), normal_enabled = true, normal_texture = tex("grass_n"), normal_scale = .7})
	_mats.roof = Geo.mat({albedo_texture = tex("roof")})
	_mats.pave = Geo.mat({albedo_texture = tex("pave"), normal_enabled = true, normal_texture = tex("pave_n"), roughness_texture = tex("pave_r"), roughness_texture_channel = 1, roughness = 1.0, metallic_specular = .25})
	_mats.metal = Geo.mat({albedo_texture = tex("metal"), roughness = .55, metallic_specular = .45})
	_mats.ao = Geo.mat({shading_mode = 0, transparency = 1, render_priority = -2})
	_mats.mark = Geo.mat()
	_mats.prop = Geo.mat({roughness = .75, metallic_specular = .3}); _mats.litter = Geo.mat({albedo_texture = tex("litter"), transparency = 2, alpha_scissor_threshold = .5}); _mats.board = Geo.mat({albedo_texture = tex("board")}); _mats.rail = Geo.mat({albedo_texture = tex("rail"), transparency = 2, alpha_scissor_threshold = .35, cull_mode = 2, roughness = .7}); _mats.road = Geo.mat({albedo_texture = tex("road"), transparency = 2, alpha_scissor_threshold = .4, roughness = .5}); _dr.seed = 99
	_ground(); _roads(); _blocks(); _landmarks(); _furniture(); _instances()
	for k in _batches:
		var nm: String = k.get_slice("|", 0)
		var mi := MeshInstance3D.new()
		mi.mesh = _batches[k].mesh(_mats[nm])
		if nm in ["mark", "pave", "sign", "ao", "grass", "litter", "road"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nm in ["prop", "board", "litter"]: mi.visibility_range_end = 75; mi.visibility_range_end_margin = 6
		if nm == "rail": mi.visibility_range_end = 150; mi.visibility_range_end_margin = 10
		root.add_child(mi)
	_batches.clear()

func _add(me: Mesh, pos: Vector3, m: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.position = pos; mi.material_override = m
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi); return mi

func _ground() -> void:
	var W := Color.WHITE
	var asp := PlaneMesh.new(); asp.size = Vector2.ONE * (HALF + HR) * 2
	_mats.asphalt = Geo.mat({albedo_texture = tex("asphalt"), normal_enabled = true, normal_texture = tex("asphalt_n"), normal_scale = .8, roughness_texture = tex("asphalt_r"), roughness_texture_channel = 1, uv1_scale = Vector3(86, 86, 1), roughness = 1.0, metallic_specular = .4}); _add(asp, Vector3.ZERO, _mats.asphalt)
	var O := HALF + HR; var S := LIMIT + 14 - O
	for r in [[0, O + S / 2, O * 2 + S * 2, S, "#cdb386"], [0, -O - S / 2, O * 2 + S * 2, S, "#73904f"], [-O - S / 2, 0, S, O * 2, "#cdb386"], [O + S / 2, 0, S, O * 2, "#84827b"]]:
		_b("grass" if r[1] < -HALF else "plain", r[0], r[1]).flat(r[0], .13, r[1], r[2], r[3], Color(r[4]), 7)
	for s in [-1, 1]:
		_b("pave", 0, s * O).box(0, 0, s * (O + 3), O * 2 + 12, .16, 6, W, 4, 4)
		_b("pave", s * O, 0).box(s * (O + 3), 0, 0, 6, .16, O * 2, W, 4, 4)
	water_mat = StandardMaterial3D.new(); water_mat.albedo_color = Color("#1f5b6b"); water_mat.roughness = .18; water_mat.metallic = .2
	var nt := NoiseTexture2D.new(); nt.width = 256; nt.height = 256; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 3; nt.generate_mipmaps = true
	var fn := FastNoiseLite.new(); fn.frequency = .02; nt.noise = fn
	water_mat.normal_enabled = true; water_mat.normal_texture = nt; water_mat.normal_scale = .5; water_mat.uv1_scale = Vector3(130, 130, 1)
	var wp := PlaneMesh.new(); wp.size = Vector2(2600, 2600); _add(wp, Vector3(0, -.4, 0), water_mat)
	var g := Geo.new()
	var fr := RandomNumberGenerator.new(); fr.seed = 5; var lg := Geo.new()
	for k in 44: for _q in 4: R() # 도시 배치의 난수 순서를 그대로 둔다
	for k in 210: # 강 건너편 도시의 윤곽
		var a := k / 210.0 * TAU + fr.randf() * .02; var rr := 860 + fr.randf() * 170; var tall := pow(maxf(0, sin(a * 2.5 + 1.0)), 3) + .5 * pow(maxf(0, sin(a * 4.0 + 4.0)), 4); var h := 14 + fr.randf() * 26 + tall * (40 + fr.randf() * 150); var w := 9 + fr.randf() * 15
		var o := Vector3(cos(a) * rr, -5, sin(a) * rr); var tg := Vector3(-sin(a), 0, cos(a)); var nn := -Vector3(cos(a), 0, sin(a)); var sh := Color.WHITE.darkened(fr.randf() * .12)
		g.quad(o + Vector3.UP * h / 2, tg * w, Vector3.UP * h / 2, nn, sh); if h > 95: g.quad(o + Vector3.UP * (h + 7), tg * w * .55, Vector3.UP * 7, nn, sh); g.quad(o + Vector3.UP * (h + 24), tg * .7, Vector3.UP * 10, nn, sh)
		for q in int(h / 7): var s := fr.randf_range(-.85, .85) * w; lg.quad(o + tg * s + nn * 3 + Vector3.UP * (9 + fr.randf() * (h - 9)), tg * 1.1, Vector3.UP * 1.0, nn, Color(["#ffd98f", "#ffe7bb", "#cfe6ff"][fr.randi() % 3]))
	_far_mat = Geo.mat({shading_mode = 0, blend_mode = 1, transparency = 1, disable_fog = true, albedo_color = Color.BLACK}); _add(lg.mesh(), Vector3.ZERO, _far_mat)
	hill_mat = StandardMaterial3D.new(); hill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hill_mat.disable_fog = true
	_add(g.mesh(), Vector3.ZERO, hill_mat)

var lamp_props: Array[Prop] = []
var _dr := RandomNumberGenerator.new() ## 소품만 따로 뽑아서 도시 배치는 그대로 둔다
var _lamps := []; var _trees := []; var _sigs := []; var _bins := []; var _hyd := []

func _roads() -> void:
	_lamps.clear(); lamp_props.clear(); _trees.clear(); _sigs.clear(); _bins.clear(); vents.clear(); subs.clear(); carts.clear(); _hyd.clear()
	var yel := Color("#e8b23a"); var wh := Color("#dcdad2")
	for i in N + 1: for j in N + 1: for ax in 2:
		if not node_ok(i, j) or not node_ok(i + (1 - ax), j + ax): continue
		var x := road(i); var z := road(j)
		var at := func(t: float, o: float) -> Vector2: return Vector2(x + o, z + t) if ax else Vector2(x + t, z + o)
		var put := func(t: float, o: float, l: float, w: float, c: Color):
			var v: Vector2 = at.call(t, o); _b("mark", v.x, v.y).flat(v.x, .025, v.y, w if ax else l, l if ax else w, c)
		for s in [-1, 1]: # 경계석과 배수로 그늘
			var v: Vector2 = at.call(P / 2, s * (HR + .12)); _b("plain", v.x, v.y).box(v.x, 0, v.y, .3 if ax else P - HR * 2, .19, P - HR * 2 if ax else .3, Color("#b9b6ae"))
			put.call(P / 2, s * (HR - .22), P - HR * 2, .4, Color("#46484a"))
			if R() < .7: put.call(18 + R() * 48, s * (2.2 + R() * 2), .75, .75, Color("#3c3e40"))
			if R() < .5: put.call(20 + R() * 40, s * (2.5 + R() * 2.5), 3 + R() * 6, 1.4 + R() * 1.4, Color("#47494c"))
			# 직진 화살표
			var tt := 21.0 if s < 0 else P - 21.0; var oo: float = (3.4 if ax else -3.4) * -s; put.call(tt, oo, 3.0, .18, wh); for q in 5: put.call(tt + s * (1.7 + q * .28), oo, .3, 1.0 - q * .2, wh)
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
			if node_ok(i - d.x, j - d.y): _sigs.append([road(i) + d.x * 9 - d.y * 9, road(j) + d.y * 9 + d.x * 9, atan2(-d.x, -d.y), 1 if d.x else 0, i if d.x else 9 + j])

const ROOFS := ["#8a8c8c", "#6a6b6b", "#a9aaa6", "#7d7368", "#777c80"]

func _sign(x: float, z: float, w: float, d: float, side: int, y: float, k: int) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var hw := minf(3, (d if side % 2 else w) / 2 - .5)
	var o := Vector3(x, y, z) + nn * ((w if side % 2 else d) / 2 + .32)
	var uv := Vector4(k % 4 / 4.0 + .002, 1 - (k / 4 + 1) / 16.0 + .001, (k % 4 + 1) / 4.0 - .002, 1 - (k / 4) / 16.0 - .001)
	var a := Vector3(nn.z, 0, -nn.x); var g := _b("plain", x, z); var e := (a.abs() * (hw * 2 + .16)) + nn.abs() * .3
	g.box(o.x - nn.x * .17, y - hw / 4 - .08, o.z - nn.z * .17, e.x, hw / 2 + .16, e.z, Color("#3a3f42"))
	_b("sign", x, z).quad(o, a * hw, Vector3(0, hw / 4, 0), nn, Color.WHITE, uv)

func _vsign(x: float, z: float, w: float, d: float, side: int, y: float) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]
	var a := Vector3(nn.z, 0, -nn.x); var k := _rng.randi() % 32
	var o := Vector3(x, y, z) + nn * ((w if side % 2 else d) / 2 + .85) + a * ((d if side % 2 else w) / 2 - .6) * (1 if R() < .5 else -1)
	var uv := Vector4(k % 16 / 16.0 + .002, .5 - (k / 16 + 1) / 4.0 + .001, (k % 16 + 1) / 16.0 - .002, .5 - (k / 16) / 4.0 - .001)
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
		var k := _dr.randf(); var at := c0 + al * t; var g := _b("prop", at.x, at.y); var y := .16
		var bx := func(u: float, yy: float, o: float, wu: float, h: float, wo: float, c: Color) -> void: var v := at + al * u + out * o; g.box(v.x, y + yy, v.y, wu if absf(al.x) > .5 else wo, h, wo if absf(al.x) > .5 else wu, c)
		if k < .13: # 쓰레기봉투
			for q in 2 + _dr.randi() % 3: var v := at + al * (_dr.randf() * 1.1) + out * (.3 + _dr.randf() * .3); var r := .2 + _dr.randf() * .1; var c: Color = Color(["#23262a", "#2b2e33", "#8b8f8a", "#6f7c5c"][_dr.randi() % 4]); g.ball(Vector3(v.x, y + r * .72, v.y), Vector3(r, r * .85, r), c, 7); g.ball(Vector3(v.x, y + r * 1.55, v.y), Vector3(.045, .07, .045), c, 6)
			_litter(at.x + out.x * .5, at.y + out.y * .5, .8)
		elif k < .24: # 종이 상자와 음료 궤짝
			for q in 3: var s := .36 + _dr.randf() * .14; bx.call(q * .5, 0, .32, s, s * .8, s * .9, Color("#b08a5c").darkened(_dr.randf() * .25)); bx.call(q * .5, s * .8, .32, .06, .006, s * .9, Color("#d8c9a4"))
			bx.call(.24, .36, .34, .4, .3, .36, Color("#a88254"))
		elif k < .33: # 플라스틱 궤짝
			var c := Color(["#b8392e", "#2f5fa0", "#d9a12e", "#3c7d58"][_dr.randi() % 4]); for q in 2 + _dr.randi() % 3: bx.call(0, q * .29, .3, .5, .26, .36, c.darkened(_dr.randf() * .15)); bx.call(0, q * .29 + .26, .3, .44, .03, .3, Color("#22262a"))
		elif k < .52: # 화분
			for q in 1 + _dr.randi() % 3:
				var v := at + al * q * .55 + out * .32; var h := .3 + _dr.randf() * .14; g.body([[y, .13, .13, v.x, v.y], [y + h, .18, .18, v.x, v.y]], Color(["#9c5a3c", "#d8d2c4", "#4d5458", "#7c6a58"][_dr.randi() % 4]), 2, 10)
				for e in 7: var a := _dr.randf() * TAU; var len := .22 + _dr.randf() * .34; var b := Vector3(v.x, y + h - .02, v.y); var tip := b + Vector3(cos(a) * len * .6, len, sin(a) * len * .6); var sd := Vector3(-sin(a), 0, cos(a)) * .05; var lc := Color(["#4f7a45", "#5f8a4a", "#3f6b45"][_dr.randi() % 3]); var md := b.lerp(tip, .55) + Vector3.UP * .05; g.tri(b, md + sd, md - sd, lc); g.tri(md - sd, md + sd, tip, lc.lightened(.1)); g.tri(b, md - sd, md + sd, lc.darkened(.2)); g.tri(md + sd, md - sd, tip, lc.darkened(.1))
		elif k < .62: # 입간판
			var o := out * 1.0; var v := at + o; var kk := _dr.randi() % 4; var ry := Vector3(al.x, 0, al.y) * .27; var up := Vector3(0, .42, 0); var bd := _b("board", v.x, v.y); var n3 := Vector3(out.x, 0, out.y)
			for f in [1.0, -1.0]: var m := bd.p.size(); bd.quad(Vector3(v.x, y + .46, v.y) + n3 * f * .11, -ry * f, up - n3 * f * .1, n3 * f, Color.WHITE, Vector4(kk * .25, 0, kk * .25 + .25, 1))
			_shade(v.x, v.y, .3, .3, .25, .178, .4)
		elif k < .74: # 벽에 기댄 자전거
			var c := Color(["#b8392e", "#2f7d6b", "#2a2f36", "#d8d2c4", "#355a8c"][_dr.randi() % 5]); var P3 := func(u: float, yy: float) -> Vector3: var v := at + al * u + out * (.2 + (.9 - yy) * .12); return Vector3(v.x, y + yy, v.y)
			for u in [-.52, .52]:
				for q in 14: var a0 := TAU * q / 14; var a1 := TAU * (q + 1) / 14; _rod(g, P3.call(u + cos(a0) * .32, .33 + sin(a0) * .32), P3.call(u + cos(a1) * .32, .33 + sin(a1) * .32), .018, Color("#1b1d20"))
				for q in 4: var a0 := PI * q / 4; _rod(g, P3.call(u + cos(a0) * .3, .33 + sin(a0) * .3), P3.call(u - cos(a0) * .3, .33 - sin(a0) * .3), .004, Color("#9aa0a4"))
			for e in [[-.52, .33, -.05, .3], [-.05, .3, .34, .72], [-.05, .3, -.2, .82], [-.17, .72, .36, .78], [-.52, .33, -.17, .7], [.52, .33, .34, .95]]: _rod(g, P3.call(e[0], e[1]), P3.call(e[2], e[3]), .017, c)
			bx.call(-.2, .82, .22, .24, .05, .13, Color("#1b1d20")); var hv: Vector3 = P3.call(.34, .96); _rod(g, hv - Vector3(out.x, 0, out.y) * .12, hv + Vector3(out.x, 0, out.y) * .3, .013, Color("#8c9296"))
		elif k < .82: # 실외기
			bx.call(0, .12, .28, .82, .62, .34, Color("#d3d4cf")); bx.call(-.12, .2, .455, .46, .46, .012, Color("#3f464a")); for q in 5: bx.call(-.12, .24 + q * .09, .465, .46, .014, .012, Color("#a4a8a6")); bx.call(-.3, 0, .28, .08, .12, .3, Color("#55595a")); bx.call(.3, 0, .28, .08, .12, .3, Color("#55595a"))
			bx.call(.36, .7, .06, .05, 2.4, .05, Color("#c9c7bd"))
		elif k < .9: _litter(at.x + out.x * .8, at.y + out.y * .8, .9)
		t += 2.6 + _dr.randf() * 3.4

func _rod(g: Geo, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var t := s.cross(d); var rings := []
	for e in [a, b]: var ring := PackedVector3Array(); for q in 4: var an := TAU * q / 4; ring.append(e + (s * cos(an) + t * sin(an)) * r); rings.append(ring)
	g.loft(rings, c, false)

func _shade(x: float, z: float, w: float, d: float, r := 1.5, y := .165, k := .5) -> void:
	var g := _b("ao", x, z); var a := w / 2; var b := d / 2
	var c := [Vector3(x - a, y, z + b), Vector3(x + a, y, z + b), Vector3(x + a, y, z - b), Vector3(x - a, y, z - b)]
	var o := [Vector3(x - a - r, y, z + b + r), Vector3(x + a + r, y, z + b + r), Vector3(x + a + r, y, z - b - r), Vector3(x - a - r, y, z - b - r)]
	for q in 4:
		var e := (q + 1) % 4; var m := g.p.size()
		for v in [[o[q], 0.0], [o[e], 0.0], [c[e], k], [c[q], k]]: g.p.append(v[0]); g.n.append(Vector3.UP); g.u.append(Vector2.ZERO); g.c.append(Color(.03, .03, .05, v[1])); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		g.i.append_array([m, m + 2, m + 1, m, m + 3, m + 2])

func _awning(x: float, z: float, w: float, d: float, side: int) -> void:
	var nn: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][side]; var a := Vector3(nn.z, 0, -nn.x)
	var L := d if side % 2 else w; var dep := (w if side % 2 else d) / 2 + .16; var m := maxi(1, int(L / 5)); var g := _b("awning", x, z)
	for q in m:
		if R() < .22: continue
		var o := Vector3(x, 0, z) + a * (-L / 2 + (q + .5) * L / m) + nn * dep; var hw := L / m / 2 - .25; var v := (_rng.randi() % 8) / 8.0
		var up := Vector3(0, .32, 0) - nn * .6
		g.quad(o + Vector3(0, 3.18, 0) + nn * .6, a * hw, up, (nn * .47 + Vector3.UP * .88).normalized(), Color.WHITE, Vector4(0, 1 - v - .12, hw / 1.2, 1 - v - .005))
		g.quad(o + Vector3(0, 2.75, 0) + nn * 1.2, a * hw, Vector3(0, .11, 0), nn, Color(.86, .86, .86), Vector4(0, 1 - v - .12, hw / 1.2, 1 - v - .08))

func _roofgear(x: float, z: float, w: float, d: float, y: float, h: float, pc: Color) -> void:
	var pb := _b("plain", x, z); var me := _b("metal", x, z)
	pb.box(x + w * .2, y, z - d * .2, minf(4, w * .35), 2.6, minf(4, d * .35), pc); pb.box(x + w * .2, y + 2.6, z - d * .2, minf(4.4, w * .38), .18, minf(4.4, d * .38), pc.darkened(.25))
	pb.quad(Vector3(x + w * .2, y + 1.05, z - d * .2 + minf(4, d * .35) / 2 + .02), Vector3(.45, 0, 0), Vector3(0, 1.0, 0), Vector3.BACK, Color("#56605f"))
	for q in 1 + _rng.randi() % 3: # 에어컨 실외기
		var ax := x - w * .3 + R() * w * .3; var az := z + (R() - .5) * d * .6
		me.box(ax, y + .15, az, 1.3, 1.1, .8, Color("#cfd3d0")); pb.box(ax, y, az, 1.4, .15, .9, Color("#6b7072")); pb.disc(Vector3(ax + .66, y + .7, az), .32, 1, Color("#3f4648"), 10)
	if h < 80 and R() < .72: # 나무 물탱크
		var k := 1.0 if w > 9 else .72; var tx := x - w * .24; var tz := z + d * .24; var g := _b("plain", tx, tz); var wd := Color(["#8a6a4c", "#75583f", "#98805f"][_dr.randi() % 3]); var dk := Color("#33302d"); var y0 := y + 2.6 * k
		g.body([[y0, 1.5 * k, 1.5 * k, tx, tz], [y0 + 3.1 * k, 1.42 * k, 1.42 * k, tx, tz]], wd, 2, 14); g.body([[y0 + 3.1 * k, 1.62 * k, 1.62 * k, tx, tz], [y0 + 4.3 * k, .08, .08, tx, tz]], Color("#4d4a44"), 2, 14)
		for q in 4: g.body([[y0 + (.25 + q * .8) * k, 1.53 * k, 1.53 * k, tx, tz], [y0 + (.32 + q * .8) * k, 1.53 * k, 1.53 * k, tx, tz]], dk, 2, 14)
		g.box(tx, y0 - .16, tz, 2.7 * k, .16, 2.7 * k, dk)
		for s in [-1, 1]: for e in [-1, 1]: g.box(tx + s * 1.05 * k, y, tz + e * 1.05 * k, .16, 2.5 * k, .16, dk)
		for s in [-1, 1]: _rod(g, Vector3(tx - 1.05 * k, y + .2, tz + s * 1.05 * k), Vector3(tx + 1.05 * k, y0 - .3, tz + s * 1.05 * k), .04, dk); _rod(g, Vector3(tx + s * 1.05 * k, y + .2, tz - 1.05 * k), Vector3(tx + s * 1.05 * k, y0 - .3, tz + 1.05 * k), .04, dk)
	pb.box(x - w * .1, y, z - d * .1, .07, 3.6, .07, Color("#8a9294")); pb.box(x - w * .1, y + 3.0, z - d * .1, 1.1, .05, .05, Color("#8a9294")); pb.box(x - w * .1, y + 3.3, z - d * .1, .7, .05, .05, Color("#8a9294"))

## 벽돌은 재질에 이미 붉은색이 있어서 칠은 옅게 한다
func _soft(tint: String, style: String) -> Color:
	var c := Color(tint); return c.lerp(Color(c.v, c.v, c.v), .55) if style == "brick" else c

func _bld(x: float, z: float, w: float, d: float, h: float, style: String, tint: String, shop := false) -> void:
	var t := _soft(tint, style); var sh := 3.7 if shop else 0.0; var y := .15 + h
	# 창이 반쪽에서 잘리지 않게 벽 길이를 창 폭(3m)에 맞춰 늘인다
	var uo := (_rng.randi() % 8) / 8.0; var vo := (_rng.randi() % 8) / 8.0; var st := _b(style, x, z); var k := st.p.size()
	st.box(x, .15 + sh, z, w, h - sh, d, t, 24, 26, uo, vo, false)
	for f in 4:
		var l := d if f > 1 else w; var fit := maxf(1, roundf(l / 3)) / 8.0
		for q in [1, 2]: st.u[k + f * 4 + q].x = uo + fit
	var pb := _b("plain", x, z); var pc := t.darkened(.22); var tr := t.lightened(.12)
	if shop:
		_b("shop", x, z).box(x, .15, z, w + .3, sh, d + .3, Color.WHITE, 40, sh, (_rng.randi() % 8) / 8.0, 0, false)
		pb.box(x, .15 + sh - .05, z, w + .62, .32, d + .62, tr)
		_shade(x, z, w + .3, d + .3)
		for s in 4: _awning(x, z, w, d, s); _clutter(x, z, w + .3, d + .3, s)
	else: _shade(x, z, w, d, 1.5, .185 if sh == 0 else .165)
	_b("roof", x, z).flat(x, y, z, w, d, Color(pick(ROOFS)), 6)
	if style != "glass": # 처마 띠와 모서리 기둥
		pb.box(x, y - .55, z, w + .5, .3, d + .5, tr)
		for s in [-1, 1]: for e in [-1, 1]: pb.box(x + s * (w / 2 - .12), .15 + sh, z + e * (d / 2 - .12), .5, h - sh - .5, .5, tr, 0, 0, 0, 0, false)
	else:
		for s in [-1, 1]: for e in [-1, 1]: pb.box(x + s * (w / 2 - .05), .15 + sh, z + e * (d / 2 - .05), .35, h - sh + .8, .35, Color("#77858c"))
	for s in [-1, 1]:
		pb.box(x, y, z + s * (d / 2 - .15), w, .9, .3, pc); pb.box(x + s * (w / 2 - .15), y, z, .3, .9, d, pc)
	_roofgear(x, z, w, d, y, h, pc)
	box_col(x, z, w + (.3 if shop else 0.0), d + (.3 if shop else 0.0), y)
	if shop:
		for s in 4:
			if R() < .8: _sign(x, z, w, d, s, 4.85, _rng.randi() % 28)
			if h > 11 and R() < .5: _vsign(x, z, w, d, s, 9.5)

const NN := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
const RAIL := Vector4(0, .52, 1, 1); const GRATE := Vector4(0, 0, 1, .5)

## 건물 앞면을 지그재그로 내려오는 쇠 비상계단. off는 벽 가운데에서 옆으로 떨어진 거리
func _escape(x: float, z: float, w: float, d: float, h: float, side: int, y0: float, off := 0.0) -> void:
	var nn: Vector3 = NN[side]; var a := Vector3(nn.z, 0, -nn.x); var o := Vector3(x, 0, z) + a * off + nn * ((w if side % 2 else d) / 2 + .62); var g := _b("rail", o.x, o.z); var c := Color(["#23282b", "#23282b", "#3b2a26", "#2c3d36"][_dr.randi() % 4]); var n := int((h - y0 - .8) / 3.25); var hw := 2.1
	var up := Vector3(0, .5, 0)
	for q in n:
		var y := y0 + .55 + q * 3.25; var m := o + Vector3.UP * y; var fl := 1.0 if q % 2 else -1.0
		g.quad(m, a * hw, nn * -.55, Vector3.UP, c, GRATE); g.quad(m + nn * .55 + up, a * hw, up, nn, c, RAIL)
		for s in [-1.0, 1.0]: g.quad(m + a * hw * s + up, nn * .55, up, a * s, c, Vector4(0, .52, .3, 1))
		if q < n - 1: # 다음 층으로 올라가는 계단
			var p0 := m + a * -1.5 * fl; var p1 := m + a * 1.2 * fl + Vector3.UP * 3.25; var mid := (p0 + p1) / 2; var half := (p1 - p0) / 2
			g.quad(mid + nn * .2, nn * .3, half, half.cross(nn).normalized() * -fl, c, GRATE); g.quad(mid + nn * .5 + up * .8, half, up * .8, nn, c, RAIL)
		elif q == n - 1: g.quad(m - nn * .2 + a * 1.6 * fl + Vector3.UP * 1.6, a * .22, Vector3(0, 1.6, 0), nn, c, GRATE)
	g.quad(o + nn * .5 + a * 1.5 + Vector3.UP * (y0 - .55), a * .22, Vector3(0, 1.1, 0), nn, c, GRATE) # 접힌 사다리

## 갈색 돌계단 주택 한 채. side는 길을 보는 쪽(0 남, 2 북)
func _brown(x: float, z: float, w: float, d: float, h: float, side: int, tint: Color) -> void:
	var nn: Vector3 = NN[side]; var st := _b("brick", x, z); var k := st.p.size(); st.box(x, .15, z, w, h, d, tint, 24, 26, (_dr.randi() % 8) / 8.0, (_dr.randi() % 8) / 8.0, false)
	for f in 4: var l := d if f > 1 else w; var u: float = st.u[k + f * 4].x + maxf(1, roundf(l / 2.7)) / 8.0; st.u[k + f * 4 + 1].x = u; st.u[k + f * 4 + 2].x = u
	var pb := _b("plain", x, z); var y := .15 + h; var tr := tint.darkened(.32); var fz := z + nn.z * d / 2; var stone := tint.lerp(Color("#8a6a55"), .5)
	_b("roof", x, z).flat(x, y, z, w, d, Color(ROOFS[4]), 6); pb.box(x, y - .1, z - nn.z * (d / 2 - .1), w, .6, .2, tr)
	pb.box(x, y - .75, fz + nn.z * .12, w - .1, .5, .3, tr); pb.box(x, y - .25, fz + nn.z * .28, w, .4, .75, tr); for q in 6: pb.box(x + (q - 2.5) * (w - .7) / 5, y - .7, fz + nn.z * .35, .16, .48, .4, tr.darkened(.2))
	pb.box(x, .15, fz + nn.z * .05, w - .06, 1.05, .16, stone) # 밑단 돌
	var dx := x + w * .27; var g := _b("prop", dx, fz); var fl := .15
	for q in 7: pb.box(dx, fl, fz + nn.z * (2.45 - q * .32 - .16) , 1.5, .17 * (q + 1), .33, stone.lightened(.08 if q % 2 else .02))
	for s in [-1, 1]: pb.box(dx + s * .86, fl, fz + nn.z * 1.05, .24, 1.35, 2.1, stone); pb.box(dx + s * .86, fl, fz + nn.z * 2.3, .34, 1.25, .34, stone.darkened(.12)); pb.box(dx + s * .86, fl + 1.25, fz + nn.z * 2.3, .42, .1, .42, stone)
	var dc: Color = Color(["#2b3a33", "#5a1f1c", "#1d2733", "#3b2a1c", "#1c1c1e"][_dr.randi() % 5])
	pb.box(dx, 1.34, fz + nn.z * .1, 1.75, 2.75, .26, stone.lightened(.1)); pb.box(dx, 4.05, fz + nn.z * .22, 2.0, .22, .5, stone.lightened(.05)); g.box(dx, 1.36, fz + nn.z * .2, 1.25, 2.1, .1, dc)
	for s in [-1, 1]: g.box(dx + s * .3, 1.75, fz + nn.z * .255, .4, 1.4, .02, dc.lightened(.12)); g.box(dx + s * .3, 2.3, fz + nn.z * .27, .3, .75, .02, Color("#6d7f86"))
	g.box(dx, 3.52, fz + nn.z * .22, 1.2, .4, .06, Color("#cdb98a"))
	var fx := x - w * .2; _b("rail", fx, fz).quad(Vector3(fx, .62, fz + nn.z * 1.5), Vector3(nn.z, 0, 0) * w * .28, Vector3(0, .47, 0), nn, Color("#1c1f21"), RAIL) # 앞마당 울타리
	_b("grass", fx, fz).flat(fx, .18, fz + nn.z * .8, w * .55, 1.35, Color("#6f8a4c"), 7)
	for q in 3: var r := .3 + _dr.randf() * .16; g.ball(Vector3(fx - w * .2 + q * w * .19, .4, fz + nn.z * .6), Vector3(r, r, r), Color(["#4f7a45", "#5f8a4a", "#3f6b45"][_dr.randi() % 3]), 6)
	box_col(dx, fz + nn.z * 1.25, 2.1, 2.5, 1.3)

func _crate(x: float, z: float, y: float, rot: bool) -> void:
	_b("metal", x, z).box(x, y, z, 2.6 if rot else 9.0, 2.7, 9.0 if rot else 2.6, Color(pick(["#c8553d", "#2f7d8c", "#e0a43a", "#5a7d4a", "#3d5a8c", "#d8d4c8"])), 2.4, 2.7)

var _oh := 0.0
func _old_h() -> float: _oh = 3.7 + 3.25 * (2 + _rng.randi() % 4); return _oh

## 높은 건물의 한 단
func _tier(x: float, z: float, w: float, y0: float, y1: float, style: String, tint: String) -> void:
	var t := _soft(tint, style); var st := _b(style, x, z); var k := st.p.size(); st.box(x, y0, z, w, y1 - y0, w, t, 24, 26, (_rng.randi() % 8) / 8.0, 0, false); var fit := maxf(1, roundf(w / 3)) / 8.0
	for f in 4: for q in [1, 2]: st.u[k + f * 4 + q].x = st.u[k + f * 4].x + fit
	var pb := _b("plain", x, z); _b("roof", x, z).flat(x, y1, z, w, w, Color(ROOFS[4]), 6); var tr := t.lightened(.1)
	pb.box(x, y1 - .9, z, w + .5, .5, w + .5, tr); for s in [-1, 1]: pb.box(x, y1, z + s * (w / 2 - .2), w, 1.1, .4, t.darkened(.15)); pb.box(x + s * (w / 2 - .2), y1, z, .4, 1.1, w, t.darkened(.15))
	for s in [-1, 1]: for e in [-1, 1]: pb.box(x + s * (w / 2 - .5), y0, z + e * (w / 2 - .5), 1.4, y1 - y0 + 1.6, 1.4, tr)
	box_col(x, z, w, w, y1)

func _blocks() -> void:
	for bx in N: for bz in N:
		var x := road(bx) + P / 2; var z := road(bz) + P / 2; var D := district(bx, bz)
		if D == "park": continue
		_b("pave", x, z).box(x, 0, z, P - HR * 2, .15, P - HR * 2, Color.WHITE, 4, 4)
		match D:
			"down": # 위로 갈수록 좁아지는 높은 건물
				var one := R() < .34
				for t in ([[0, 0, 56.0]] if one else [[-14.5, -14.5, 27.0], [14.5, -14.5, 27.0], [-14.5, 14.5, 27.0], [14.5, 14.5, 27.0]]):
					var h := 128 + R() * 62 if one else 38 + R() * 74; var q0 := R(); var st := "glass" if q0 < .3 else ("deco" if q0 < .72 else ("office" if q0 < .88 else "brick"))
					var tint: String = pick(["#a8c9cf", "#8fb0bf", "#c0d3cf", "#9fb7a9"] if st == "glass" else (["#c98f74", "#b9785e", "#d6a98a"] if st == "brick" else ["#e8d9bd", "#d9cfc2", "#c9b49a", "#e6e0d6", "#cfc3ae"]))
					var tx: float = x + t[0]; var tz: float = z + t[1]; var w: float = t[2]; var base := 13.0 if one else 9.9
					_bld(tx, tz, w, w, base, "office" if st == "glass" else st, "#d9d2c6" if st == "glass" else tint, true)
					if st == "glass": # 곧게 선 유리 건물
						var w2 := w - 5 - R() * 4; _bld(tx, tz, w2, w2, h, st, tint)
						if h > 90: _b("plain", tx, tz).box(tx, h, tz, w2 * .55, 7, w2 * .55, Color("#6b767b")); _b("plain", tx, tz).body([[h + 7, .5, .5, tx, tz], [h + 26, .08, .08, tx, tz]], Color("#c9ced0"), 2, 8)
					else:
						var y0 := base; var ww := w - 3.0; var tiers := 4 if one else (3 if h > 62 else 2)
						for q in tiers: var y1: float = h * [.42, .7, .88, 1.0][q + 4 - tiers] if tiers == 4 else (h * [.55, .82, 1.0][q] if tiers == 3 else h * [.7, 1.0][q]); _tier(tx, tz, ww, y0, y1, st, tint); y0 = y1; ww *= .8 if q else .84
						if h > 62: # 꼭대기: 계단 모양 왕관과 첨탑
							var g := _b("plain", tx, tz); var cc := Color(tint).darkened(.1); var cp := Color(["#6f9c88", "#6f9c88", "#b08d4a"][_dr.randi() % 3]); for q in 3: g.box(tx, h + q * 2.2, tz, ww * (.86 - q * .2), 2.2, ww * (.86 - q * .2), cc if q < 2 else cp)
							g.body([[h + 6.6, ww * .22, ww * .22, tx, tz], [h + 11, ww * .1, ww * .1, tx, tz], [h + 20 + (12 if one else 0), .08, .08, tx, tz]], cp, 2, 8)
			"mid": # 벽돌 아파트와 1층 가게, 앞면에 비상계단
				for ox in [-20, 0, 20]: for oz in [-15, 15]:
					var h := 3.7 + 3.25 * (4 + _rng.randi() % 4); var br := R() < .8; _bld(x + ox, z + oz, 19.0, 26, h, "brick" if br else "office", pick(["#d6a98a", "#c98f74", "#b5694f", "#a85f4a", "#d9b48f", "#c27a5c"]) if br else pick(["#e9dcc3", "#d8dcd6", "#cfc3ae"]), true)
					if br: _escape(x + ox, z + oz, 19.0, 26, h, 0 if oz > 0 else 2, 3.9, -2.5)
					if ox and R() < .7: _escape(x + ox, z + oz, 19.0, 26, h, 1 if ox > 0 else 3, 3.9, 3.5)
			"old":
				var market := bx == 1 and bz == 6
				for a in 4: for b in 4:
					if market and a in [1, 2] and b in [1, 2]: continue
					_bld(x - 23 + a * 15.3, z - 23 + b * 15.3, 12 + R() * .8, 12 + R() * .8, _old_h(), "brick", pick(["#bd8468", "#a8705c", "#e2c49a", "#d99b76", "#b5694f", "#c98f74"]), a in [0, 3] or b in [0, 3])
					if (a + b) % 2 == 0 and (b in [0, 3] or a in [0, 3]): _escape(x - 23 + a * 15.3, z - 23 + b * 15.3, 12.6, 12.6, _oh, (0 if b == 3 else 2) if b in [0, 3] else (1 if a == 3 else 3), 3.9)
				if market:
					for k in 6:
						var px := x - 8 + k % 3 * 8; var pz := z - 4 + k / 3 * 8; var g := _b("plain", px, pz)
						g.box(px, .15, pz, 3, .9, 2, Color("#a8754a")); g.box(px, 2.4, pz, 3.8, .15, 2.8, Color(pick(["#d9543c", "#e0a43a", "#2f7d6b", "#355a8c"])))
						for s in [-1, 1]: g.box(px + s * 1.6, .15, pz - 1.1, .1, 2.3, .1, Color("#cccccc"))
						box_col(px, pz, 3, 2, 2.4)
			"apt": # 갈색 돌계단 주택이 늘어선 골목, 가운데는 안뜰
				_b("grass", x, z).flat(x, .17, z, 30, 28, Color("#7f9d58"), 7)
				for s in [-1, 1]:
					var tints := ["#8a5a46", "#9c6a52", "#7a4a3a", "#a87a60", "#b5694f", "#8f6550", "#c49a7c"]; var bh := 13.0 + (_dr.randi() % 2) * 3.25
					for q in 8: _brown(x - 26.25 + q * 7.5, z + s * 21, 7.46, 12, bh + (_dr.randi() % 3) * .35, 0 if s > 0 else 2, _soft(tints[(q * 3 + bx + _dr.randi() % 2) % 7], "brick"))
					box_col(x, z + s * 21, 60, 12, bh + 1); _shade(x, z + s * 21, 60, 12)
					var h := 16.4 + (_dr.randi() % 3) * 3.25; _bld(x + s * 22.5, z, 15, 26, h, "brick", pick(["#b5694f", "#c98f74", "#d9b48f"])); _escape(x + s * 22.5, z, 15, 26, h, 1 if s > 0 else 3, .8, 5.0)
					_b("plain", x, z).box(x + s * 30.06, .15, z - 1, .3, 3.0, 2.6, Color("#cfc3ae")); _b("prop", x + s * 30.2, z).box(x + s * 30.18, .16, z - 1, .1, 2.4, 1.7, Color("#24302b")); _b("awning", x, z).quad(Vector3(x + s * 31.0, 3.0, z - 1), Vector3(0, 0, -s * 1.3), Vector3(-s * 1.0, .3, 0), Vector3(s * .3, 1, 0).normalized(), Color.WHITE, Vector4(0, .01, 1, .12))
					for q in 3: _trees.append([x + s * 8, z - 8 + q * 8, 0])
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
	_b("pave", 1, 1).box(0, 0, 0, PS, .15, PS, Color.WHITE, 4, 4); _b("grass", 1, 1).flat(0, .17, 0, PS - 10, PS - 10, Color("#79a052"), 7)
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

## 벤치, 자판기, 버스 정류장, 화분, 전봇대
func _furniture() -> void:
	var wood := Color("#9a6f48"); var iron := Color("#434b50")
	for i in N + 1: for j in N + 1: for ax in 2:
		if not node_ok(i, j) or not node_ok(i + (1 - ax), j + ax): continue
		for s in [-1, 1]:
			var at := func(t: float, o: float) -> Vector2: return Vector2(road(i) + s * o, road(j) + t) if ax else Vector2(road(i) + t, road(j) + s * o)
			var bx := clampi(floori((at.call(42.0, 12.0).x + HALF) / P), 0, N - 1); var bz := clampi(floori((at.call(42.0, 12.0).y + HALF) / P), 0, N - 1); var D := district(bx, bz)
			var put := func(t: float, o: float, y: float, l: float, h: float, w: float, c: Color, m := "plain") -> void:
				var v: Vector2 = at.call(t, o); _b(m, v.x, v.y).box(v.x, y, v.y, w if ax else l, h, l if ax else w, c)
			var k := R()
			if k < .22 and D != "port": # 벤치
				for q in 3: put.call(36.5, 9.0 + q * .17, .6, 1.8, .05, .13, wood)
				for q in 2: put.call(36.5, 8.86, .78 + q * .17, 1.8, .11, .05, wood)
				for e in [-.75, .75]: put.call(36.5 + e, 9.17, .15, .07, .45, .5, iron); put.call(36.5 + e, 8.84, .6, .06, .5, .05, iron)
			elif k < .36 and D in ["down", "mid", "apt"]: # 버스 정류장
				for e in [-1.9, 1.9]: put.call(45.0 + e, 9.9, .15, .1, 2.5, .1, iron)
				put.call(45.0, 9.5, 2.6, 4.4, .12, 1.7, Color("#3d6f8c")); put.call(45.0, 9.9, .9, 3.7, 1.5, .04, Color("#a9c4cc")); put.call(45.0, 9.55, .55, 2.6, .07, .42, wood)
				for e in [-1.0, 1.0]: put.call(45.0 + e, 9.6, .15, .08, .4, .3, iron)
				put.call(48.3, 8.8, .15, .08, 2.9, .08, iron); put.call(48.3, 8.8, 2.5, .6, .6, .06, Color("#2f6fb0"))
				var v: Vector2 = at.call(45.0, 9.9); box_col(v.x, v.y, .2 if ax else 4.0, 4.0 if ax else .2, 2.5)
			elif k < .5 and D in ["mid", "old", "down"]: # 자판기
				var t := 60.0 + R() * 4; var v: Vector2 = at.call(t, 11.3); var c := Color(pick(["#c9372c", "#2f62a8", "#e0a43a"]))
				for q in 8: R() # 난수 순서를 그대로 둔다
				for q in 2: # 신문 판매함
					var u := t - .3 + q * .62; var cc := c if q else Color("#2f7d58"); put.call(u, 11.3, .15, .08, .5, .1, iron, "prop"); put.call(u, 11.3, .6, .5, .75, .45, cc, "prop"); put.call(u, 11.3, 1.35, .5, .1, .3, cc.darkened(.2), "prop")
					_road_sign(at.call(u, 11.06), Vector2(-s, 0) if ax else Vector2(0, -s), 1.08, .2, .13, Rect2(256, 744, 256, 128))
				box_col(v.x, v.y, .7 if ax else 1.0, 1.0 if ax else .7, 2.0)
			elif k < .72 and D != "port": # 화단
				var t := 26.0; put.call(t, 9.2, .15, 3.2, .42, .8, Color("#8f8a80")); put.call(t, 9.2, .5, 3.0, .1, .62, Color("#4a3a2c"))
				for q in 7: var v: Vector2 = at.call(t - 1.25 + q * .42, 9.2); _b("plain", v.x, v.y).ball(Vector3(v.x, .78 + R() * .1, v.y), Vector3(.3, .3, .3), Color(pick(["#4f7a45", "#5f8a4a", "#6d9450", "#c4576a"])), 7)
			_curb(D, at, put, ax, s, i, j)
			if D == "port" or R() < .5: # 차 막는 말뚝
				for q in 4: put.call(16.5 + q * 1.5, 8.55, .15, .14, .75, .14, Color("#c9a63a") if D == "port" else iron)
			if D == "old": # 전봇대와 전선
				var pc := Color("#8d8a82"); var ps := []
				for t in [12.0, 42.0, 72.0]: var v: Vector2 = at.call(t, 11.0); _b("plain", v.x, v.y).body([[.1, .17, .17, v.x, v.y], [9.2, .11, .11, v.x, v.y]], pc, 2, 7); put.call(t, 11.0, 8.4, .1, .12, 1.7, iron); put.call(t + .35, 11.0, 6.9, .5, .8, .5, Color("#7f8a8c")); ps.append(v); circle_col(v.x, v.y, .2, 9)
				for q in 2: for w in 3:
					var a: Vector2 = ps[q]; var b: Vector2 = ps[q + 1]; var off := Vector2(w - 1, 0) * .75 if ax else Vector2(0, w - 1) * .75
					for e in 5:
						var f0 := e / 5.0; var f1 := (e + 1) / 5.0; var p0 := Vector3(lerpf(a.x, b.x, f0) + off.x, 8.6 - sin(f0 * PI) * .9, lerpf(a.y, b.y, f0) + off.y); var p1 := Vector3(lerpf(a.x, b.x, f1) + off.x, 8.6 - sin(f1 * PI) * .9, lerpf(a.y, b.y, f1) + off.y)
						_b("plain", a.x, a.y).quad((p0 + p1) / 2, (p1 - p0) / 2, Vector3(0, .02, 0), Vector3.UP, Color("#1c1f21")); _b("plain", a.x, a.y).quad((p0 + p1) / 2, (p0 - p1) / 2, Vector3(0, .02, 0), Vector3.UP, Color("#1c1f21"))

## 도로 표지판 한 장. r은 road.png 안의 자리(픽셀)
func _road_sign(at: Vector2, n: Vector2, y: float, hw: float, hh: float, r: Rect2, m := "road") -> void:
	var nn := Vector3(n.x, 0, n.y); _b(m, at.x, at.y).quad(Vector3(at.x, y, at.y), Vector3(nn.z, 0, -nn.x) * hw, Vector3(0, hh, 0), nn, Color.WHITE, Vector4(r.position.x / 512, 1 - r.end.y / 1024, r.end.x / 512, 1 - r.position.y / 1024))

## 차도 옆 물건: 소화전, 우체통, 주차 미터기, 제한 속도와 주차 금지 표지
func _curb(D: String, at: Callable, put: Callable, ax: int, s: int, i: int, j: int) -> void:
	var dir := (-s if ax else s); var face := Vector2(0, -dir) if ax else Vector2(-dir, 0); var road_side := Vector2(-s, 0) if ax else Vector2(0, -s); var iron := Color("#5a6266"); var h := _dr.randf()
	var post := func(t: float, y: float, r: Rect2) -> void:
		var v: Vector2 = at.call(t, HR + .75); _b("prop", v.x, v.y).body([[.15, .035, .035, v.x, v.y], [y + .5, .035, .035, v.x, v.y]], iron, 2, 6); _road_sign(v + face * .05, face, y, .3, .39, r); var b := face * .045; _b("prop", v.x, v.y).box(v.x + b.x * .4, y - .38, v.y + b.y * .4, .58 if ax else .02, .76, .02 if ax else .58, Color("#8d9496"))
	if D in ["down", "mid", "old"] and (i * 3 + j * 5 + ax + (s + 1) / 2) % 9 == 0: _subway(at, ax, 53.5, 9.65, i + j)
	elif D in ["down", "mid"] and h > .45 and h < .62: _cart(at, ax, s, 53.5)
	if D != "port" and h < .3 and s > 0: var mh: Vector2 = at.call(30.0 + h * 80, 2.3); vents.append(Vector3(mh.x, .04, mh.y)); _b("prop", mh.x, mh.y).body([[.026, .42, .42, mh.x, mh.y], [.034, .42, .42, mh.x, mh.y]], Color("#2f3133"), 2, 14)
	if (i + j) % 2 == 0: post.call(17.5 if dir > 0 else P - 17.5, 2.6, Rect2(4, 580, 120, 156))
	elif h < .5 and D != "port": post.call(35.0, 2.5, Rect2(132, 580, 120, 156))
	if h < .62: _hyd.append(at.call(28.6, HR + .75))
	if h > .6 and D != "port": # 파란 우체통
		var v: Vector2 = at.call(68.0, HR + 1.0); var bl := Color("#23508f"); var g := _b("prop", v.x, v.y)
		for a in [-.2, .2]: for b in [-.2, .2]: g.box(v.x + a, .15, v.y + b, .05, .2, .05, Color("#1a3a68"))
		var pr := []; for q in 7: var a := PI * q / 6; pr.append(Vector2(-cos(a) * .27, 1.12 + sin(a) * .25))
		g.box(v.x, .33, v.y, .52, .8, .52, bl)
		var al := Vector3(0, 0, 1) if ax else Vector3(1, 0, 0); var ac := Vector3(1, 0, 0) if ax else Vector3(0, 0, 1); var c := Vector3(v.x, 0, v.y)
		for q in 6: var p0: Vector2 = pr[q]; var p1: Vector2 = pr[q + 1]; var m := (p0 + p1) / 2; var nn := (ac * m.x + Vector3.UP * (m.y - 1.12)).normalized(); var tt := (p1 - p0) / 2; var e := ac * tt.x + Vector3.UP * tt.y; var sd := al * .26; g.quad(c + ac * m.x + Vector3.UP * m.y, sd if sd.cross(e).dot(nn) > 0 else -sd, e, nn, bl)
		for f: float in [-1.0, 1.0]: for q in 6: var p0: Vector2 = pr[q]; var p1: Vector2 = pr[q + 1]; var o := c + al * .26 * f + Vector3.UP * 1.12; var a := c + al * .26 * f + ac * p0.x + Vector3.UP * p0.y; var b := c + al * .26 * f + ac * p1.x + Vector3.UP * p1.y; var ok: bool = (b - a).cross(o - a).dot(al * f) > 0; g.tri(a if ok else b, b if ok else a, o, bl)
		for f in [1.0, -1.0]: _road_sign(v + road_side * f * .272, road_side * f, .78, .25, .125, Rect2(0, 744, 256, 128))
		put.call(68.0, HR + 1.0 - .262, 1.16, .34, .05, .04, Color("#c9ced0"), "prop"); box_col(v.x, v.y, .55, .55, 1.4)
	if D in ["down", "mid", "old"]: # 주차 미터기
		for t in [24.0, 38.0, 45.5, 57.0]:
			var v: Vector2 = at.call(t, HR + .5); var g := _b("prop", v.x, v.y); g.body([[.15, .035, .035, v.x, v.y], [1.05, .03, .03, v.x, v.y]], iron, 2, 6); g.body([[1.03, .06, .06, v.x, v.y], [1.12, .1, .075, v.x, v.y], [1.32, .1, .075, v.x, v.y], [1.42, .045, .04, v.x, v.y]], Color("#7d878b"), 2.4, 8); put.call(t, HR + .42, 1.22, .11, .08, .02, Color("#1b2022"), "prop")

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
	for f in [1.0, -1.0]: _road_sign(Vector2(tp.x, tp.z) + Vector2(al.x, al.z) * .045 * f, Vector2(al.x, al.z) * f, 2.23, W - .03, .22, Rect2(0, 876 + k % 2 * 64, 256, 64))

## 핫도그 수레와 줄무늬 파라솔
func _cart(at: Callable, ax: int, s: int, t0: float) -> void:
	var v: Vector2 = at.call(t0, HR + 1.25); carts.append(v); var g := _b("prop", v.x, v.y); var W := Vector3(.8, 0, 1.7) if ax else Vector3(1.7, 0, .8); var st := Color("#b9c0c2"); g.box(v.x, .55, v.y, W.x, .55, W.z, st); g.box(v.x, 1.1, v.y, W.x + .1, .05, W.z + .1, Color("#dfe4e5")); g.box(v.x, .72, v.y, W.x + .02, .22, W.z + .02, Color("#c8372d"))
	var al := Vector3(0, 0, 1) if ax else Vector3(1, 0, 0); var ac := Vector3(1, 0, 0) if ax else Vector3(0, 0, 1); var c := Vector3(v.x, 0, v.y)
	for e: float in [-.55, .55]: for f: float in [-.42, .42]: var p := c + al * e + ac * f + Vector3.UP * .4; for h in 12: var a0 := TAU * h / 12; var a1 := TAU * (h + 1) / 12; _rod(g, p + (al * cos(a0) + Vector3.UP * sin(a0)) * .23, p + (al * cos(a1) + Vector3.UP * sin(a1)) * .23, .028, Color("#1b1d20")); if h % 3 == 0: _rod(g, p, p + (al * cos(a0) + Vector3.UP * sin(a0)) * .23, .014, Color("#8c9296"))
	for q in 3: var p := c + al * (-.5 + q * .28); g.box(p.x, 1.15, p.z, .2, .12, .2, Color(["#c8372d", "#e0b23c", "#5f8a4a"][q]))
	g.box(v.x + al.x * .5, 1.15, v.y + al.z * .5, .5, .22, .5, st.darkened(.2)); g.body([[1.1, .03, .03, v.x, v.y], [2.5, .03, .03, v.x, v.y]], Color("#d8d8d4"), 2, 6)
	for q in 10: var a0 := TAU * q / 10; var a1 := TAU * (q + 1) / 10; var tp := c + Vector3.UP * 2.75; var p0 := c + Vector3(cos(a0) * 1.25, 2.3, sin(a0) * 1.25); var p1 := c + Vector3(cos(a1) * 1.25, 2.3, sin(a1) * 1.25); var col := Color("#e0b23c") if q % 2 else Color("#24457a"); g.tri(p1, p0, tp, col); g.tri(p0, p1, tp, col.darkened(.35)); g.quad((p0 + p1) / 2 - Vector3.UP * .09, (p0 - p1) / 2, Vector3.UP * .09, Vector3(cos(a0 + .3), 0, sin(a0 + .3)), col.darkened(.1))
	for f: float in [1.0, -1.0]: _road_sign(v + Vector2(ac.x, ac.z) * .425 * f, Vector2(ac.x, ac.z) * f, .83, .8, .11, Rect2(256, 876, 256, 40))
	box_col(v.x, v.y, W.x, W.z, 1.4)

func _ramp(x: float, z: float, dx: int, dz: int) -> void:
	var l := 13.0; var w := 5.5; var h := 2.7
	ramps.append({x = x, z = z, dx = float(dx), dz = float(dz), l = l, w = w, h = h})
	var g := Geo.new(); var c := Color("#e0a43a"); var a := w / 2; var b := l / 2
	g.quad(Vector3(0, h / 2, 0), Vector3(-a, 0, 0), Vector3(0, h / 2, b), Vector3(0, l, -h).normalized(), c)
	g.quad(Vector3(0, h / 2, b), Vector3(a, 0, 0), Vector3(0, h / 2, 0), Vector3.BACK, c.darkened(.3))
	g.tri(Vector3(a, 0, b), Vector3(a, 0, -b), Vector3(a, h, b), c.darkened(.2)); g.tri(Vector3(-a, 0, -b), Vector3(-a, 0, b), Vector3(-a, h, b), c.darkened(.2))
	for t in [.25, .5, .75]: g.quad(Vector3(0, h * t + .03, -b + l * t), Vector3(-a, 0, 0), Vector3(0, .06, .3), Vector3(0, l, -h).normalized(), Color("#2a2f33"))
	_add(g.mesh(), Vector3(x, .05, z), Geo.mat({cull_mode = 2}), true).rotation.y = atan2(dx, dz)

## 같은 물건 여러 개를 구역별로 나눠, 보이는 구역만 그린다. 돌려주는 값은 자리마다 [묶음, 번호]
func _split(me: Mesh, at: Array, shadow := true, far := 0.0) -> Array:
	var cells := {}; var out := []
	for v: Vector2 in at:
		var k := Vector2i(floori(v.x / 84), floori(v.y / 84))
		if not cells.has(k): cells[k] = [null, 0]
		out.append([k, cells[k][1]]); cells[k][1] += 1
	for k: Vector2i in cells:
		var mm := Geo.multi(root, me, cells[k][1], false, shadow); mm.custom_aabb = AABB(Vector3(k.x * 84 - 7, -1, k.y * 84 - 7), Vector3(98, 10, 98)); cells[k][0] = mm
		if far > 0: var n: MultiMeshInstance3D = root.get_child(-1); n.visibility_range_end = far
	for e in out: e[0] = cells[e[0]][0]
	return out

func _instances() -> void:
	# 나무
	var kinds := [Geo.new(), Geo.new()]; var trunks := [Geo.new(), Geo.new()]
	var tr := RandomNumberGenerator.new(); tr.seed = 7
	var card := func(g: Geo, o: Vector3, c: Vector3, sz: float, tilt: float) -> void:
		var d := (o - c).normalized(); var a := d.cross(Vector3.UP).normalized()
		if a.length() < .5: a = Vector3.RIGHT
		a = a.rotated(d, tr.randf() * tilt); var b := a.cross(d).normalized(); var k := g.p.size()
		g.quad(o, a * sz, b * sz, d, Color.WHITE.darkened(clampf(.16 - (o.y - c.y) * .1, 0, .3)))
		for q in 4: g.n[k + q] = ((g.p[k + q] - c).normalized() * .8 + Vector3.UP * .35).normalized()
	# 활엽수: 줄기에서 갈라진 가지 끝마다 잎가지를 단다
	var bk := Color.WHITE; var top := Vector3(0, 4.35, 0); var limb := func(o: Vector3, e: Vector3, r0: float, r1: float) -> void:
		var pr := []; for q in 3: var u := q / 2.0; var m := o.lerp(e, u) + Vector3.DOWN * sin(u * PI) * .12; pr.append([m.y, lerpf(r0, r1, u), lerpf(r0, r1, u), m.x, m.z])
		trunks[0].body(pr, bk, 2, 4 if r0 < .05 else 5)
	for m in 7:
		var a := m * 2.39996 + tr.randf() * .4; var o := Vector3(0, 1.9 + m * .24, 0); var up := .55 + m * .17; var e := o + Vector3(cos(a), up, sin(a)).normalized() * (1.7 - m * .07 + tr.randf() * .3); limb.call(o, e, .075 - m * .004, .025)
		for w in 4:
			var o2 := o.lerp(e, .45 + w * .18); var a2 := a + (w - 1.4) * .75 + tr.randf() * .4; var e2 := o2 + Vector3(cos(a2), .5 + tr.randf() * .5, sin(a2)).normalized() * (.45 + tr.randf() * .4)
			if w < 3: limb.call(o2, e2, .028, .01)
			card.call(kinds[0], e2, o2 - Vector3.UP * .4, .72 + tr.randf() * .22, 1.2); card.call(kinds[0], e2 - Vector3(0, .16, 0), top - Vector3(cos(a2 + 1.4), .2, sin(a2 + 1.4)) * 1.5, .6 + tr.randf() * .2, TAU)
	for q in 5: card.call(kinds[0], Vector3(cos(q * 1.26) * .4, 5.5 + tr.randf() * .4, sin(q * 1.26) * .4), top, .8, TAU)
	for i in kinds[0].p.size(): # 안쪽과 아래는 그늘지고, 빛은 둥근 덩어리처럼 받는다
		var v: Vector3 = kinds[0].p[i]; var out: float = clampf(((v - top) / Vector3(2.1, 1.7, 2.1)).length(), 0, 1); kinds[0].c[i] = Color.WHITE * lerpf(.42, 1.0, out * .7 + clampf((v.y - 2.8) / 3.0, 0, 1) * .3); kinds[0].c[i].a = 1; kinds[0].n[i] = ((v - top) * Vector3(1, 1.2, 1) + Vector3.UP * .7).normalized()
	for lv in 6: # 침엽수: 층층이 처진 가지
		var rad := 1.75 - lv * .27; var y := 1.7 + lv * .82
		for q in 7: var a := TAU * q / 7 + lv * .5; card.call(kinds[1], Vector3(cos(a) * rad * .55, y, sin(a) * rad * .55), Vector3(0, y - .55, 0), .5 + rad * .42, .5)
	for q in 3: card.call(kinds[1], Vector3(cos(q * 2.1) * .12, 6.6, sin(q * 2.1) * .12), Vector3(0, 5.4, 0), .5, .3)
	for t in 2:
		trunks[t].body([[0, .26, .26], [.25, .19, .19], [1.6, .15, .15], [3.2, .11, .11, .05, 0], [4.4, .05, .05]], Color.WHITE if t == 0 else Color("#b8a890"), 2, 8)
	var cells := {}
	for t in _trees:
		var k := Vector3i(floori(t[0] / 168), floori(t[1] / 168), t[2])
		if not cells.has(k): cells[k] = []
		cells[k].append(t)
	var fm := []
	for f in ["leaf", "needle"]: fm.append(Geo.mat({albedo_texture = tex(f), transparency = 2, alpha_scissor_threshold = .42, cull_mode = 2, albedo_color = Color(1.4, 1.4, 1.35), backlight_enabled = true, backlight = Color(.32, .34, .14)}))
	var bark := Geo.mat({albedo_texture = tex("bark"), normal_enabled = true, normal_texture = tex("bark_n"), uv1_triplanar = true, uv1_scale = Vector3.ONE * .9})
	for k: Vector3i in cells:
		var list: Array = cells[k]; var mm := Geo.multi(root, kinds[k.z].mesh(fm[k.z]), list.size(), true); var mt := Geo.multi(root, trunks[k.z].mesh(bark), list.size())
		mt.custom_aabb = AABB(Vector3(k.x * 168 - 4, 0, k.y * 168 - 4), Vector3(176, 10, 176))
		mm.custom_aabb = AABB(Vector3(k.x * 168 - 4, 0, k.y * 168 - 4), Vector3(176, 10, 176))
		for q in list.size():
			var s := .85 + R() * .5; mm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, R() * TAU).scaled(Vector3(s, s, s)), Vector3(list[q][0], .1, list[q][1]))); mt.set_instance_transform(q, mm.get_instance_transform(q))
			if absf(list[q][0]) < HALF + 10 and absf(list[q][1]) < HALF + 10: _shade(list[q][0], list[q][1], .5, .5, .7, .19, .45)
			mm.set_instance_color(q, Color(pick(["#c99a3c", "#b9853a", "#b3a24c", "#7f9447", "#6c8a45", "#84984c"] if k.z == 0 else ["#4f7f5a", "#5d8c5e", "#46755c", "#6b935c"])))
			circle_col(list[q][0], list[q][1], .3, 5)
			if k.z == 0: for e in 2: _litter(list[q][0] + _dr.randf_range(-1.6, 1.6), list[q][1] + _dr.randf_range(-1.6, 1.6), .75 + _dr.randf() * .4)
	# 풀
	var tg2 := Geo.new()
	for q in 3: var a := q * PI / 3; tg2.quad(Vector3(0, .22, 0), Vector3(cos(a), 0, sin(a)) * .42, Vector3(0, .24, 0), Vector3.UP, Color.WHITE)
	var gm := Geo.mat({albedo_texture = tex("tuft"), transparency = 2, alpha_scissor_threshold = .4, cull_mode = 2, albedo_color = Color(1.3, 1.3, 1.3)}); var spots := []
	for q in 900:
		var x := (R() - .5) * 140; var z := (R() - .5) * 140
		if absf(x) > 4.5 and absf(z) > 4.5 and Vector2(x - 38, z - 36).length() > 18.6: spots.append(Vector2(x, z))
	var tm := Geo.multi(root, tg2.mesh(gm), spots.size(), true, false); tm.custom_aabb = AABB(Vector3(-72, 0, -72), Vector3(144, 2, 144))
	for q in spots.size(): var s := .7 + R() * .8; tm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, R() * TAU).scaled(Vector3(s, s, s)), Vector3(spots[q].x, .16, spots[q].y))); tm.set_instance_color(q, Color(pick(["#7ea152", "#8fae5a", "#6f9448", "#a3b566"])))
	# 가로등
	var g := Geo.new(); g.body([[0, .12, .12], [6.4, .07, .07]], Color("#4a565c"), 2, 6); g.box(0, 6.35, .9, .1, .1, 2, Color("#4a565c"))
	var bg := Geo.new(); bg.box(0, 6.25, 1.6, .3, .12, .8, Color.WHITE)
	_bulb_mat = Geo.mat({shading_mode = 0})
	var m1 := Geo.multi(root, g.mesh(Geo.mat()), _lamps.size()); var m2 := Geo.multi(root, bg.mesh(_bulb_mat), _lamps.size(), false, false)
	var pools := Geo.new()
	for k in _lamps.size():
		var l: Array = _lamps[k]; var p := Prop.new(); p.pos = Vector3(l[0], .15, l[1]); p.yaw = l[2]; p.idx = k; p.mms = [m1, m2]
		circle_col(l[0], l[1], .15, 6, p); _set_prop(p); lamp_props.append(p)
		pools.flat(l[0] + sin(l[2]) * 2.4, .22, l[1] + cos(l[2]) * 2.4, 15, 15, Color.WHITE)
	_pool_mat = Geo.mat({shading_mode = 0, albedo_texture = tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_add(pools.mesh(), Vector3.ZERO, _pool_mat)
	# 휴지통
	var tg := Geo.new(); tg.body([[0, .27, .27], [.95, .32, .32]], Color("#2f7d6b"), 2, 8)
	var m3 := _split(tg.mesh(Geo.mat()), _bins, true, 120.0)
	for k in _bins.size():
		var p := Prop.new(); p.pos = Vector3(_bins[k].x, .15, _bins[k].y); p.idx = m3[k][1]; p.mms = [m3[k][0]]; circle_col(_bins[k].x, _bins[k].y, .3, 1.2, p); _set_prop(p)
	# 소화전
	var hg := Geo.new(); var hr := Color("#c4372b"); hg.body([[0, .19, .19], [.05, .19, .19], [.06, .13, .13], [.5, .125, .125], [.51, .165, .165], [.56, .165, .165], [.6, .13, .13], [.7, .07, .07], [.72, .035, .035], [.78, .035, .035]], hr, 2, 10)
	for q in 3: var d := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][q] as Vector3; var o := Vector3(0, .4, 0); _rod(hg, o + d * .1, o + d * .2, .062 if q else .08, hr); _rod(hg, o + d * .2, o + d * .235, .072 if q else .092, Color("#d9d5c8"))
	var hm := _split(hg.mesh(Geo.mat({roughness = .5, metallic_specular = .5})), _hyd, true, 110.0)
	for k in _hyd.size(): var p := Prop.new(); p.pos = Vector3(_hyd[k].x, .15, _hyd[k].y); p.idx = hm[k][1]; p.mms = [hm[k][0]]; circle_col(_hyd[k].x, _hyd[k].y, .22, .9, p); _set_prop(p)
	# 신호등
	var sg := Geo.new(); var sc := Color("#6b7478"); var hy := Color("#d9a21e"); sg.body([[0, .17, .17], [.3, .17, .17], [.32, .11, .11], [6.1, .08, .08]], sc, 2, 8); _rod(sg, Vector3(0, 5.75, 0), Vector3(-5.3, 6.0, 0), .055, sc); _rod(sg, Vector3(0, 4.9, 0), Vector3(-1.6, 5.82, 0), .03, sc)
	sg.box(-4.7, 4.72, 0, .4, 1.2, .26, hy); sg.box(-4.7, 5.92, 0, .06, .1, .06, sc); sg.box(-4.7, 4.66, -.14, .56, 1.32, .02, Color("#17191b"))
	for q in 3: var y := 5.1 + q * .37 - .2; sg.box(-4.7, y + .15, .2, .3, .03, .2, hy); sg.box(-4.86, y - .02, .18, .03, .18, .14, hy); sg.box(-4.54, y - .02, .18, .03, .18, .14, hy) # 등 위의 챙
	sg.box(.22, 2.2, 0, .3, .36, .24, Color("#22272a")); sg.box(0, 1.1, .12, .1, .16, .06, hy) # 보행 신호와 단추
	var sm := _split(sg.mesh(Geo.mat()), _sigs.map(func(s): return Vector2(s[0], s[1])), false)
	for a in 2:
		var mine := _sigs.filter(func(s): return s[3] == a)
		for q in 3: # 빨강, 노랑, 초록
			var lg := Geo.new(); var lo := Vector3(-4.7, 5.64 - q * .37, .135); for e in 14: lg.tri(lo, lo + Vector3(cos(TAU * e / 14), sin(TAU * e / 14), 0) * .145, lo + Vector3(cos(TAU * (e + 1) / 14), sin(TAU * (e + 1) / 14), 0) * .145, Color.WHITE)
			var mt := Geo.mat({shading_mode = 0, cull_mode = 2}); _sig_mats.append(mt); var lm := Geo.multi(root, lg.mesh(mt), mine.size(), false, false)
			for k in mine.size(): lm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, mine[k][2]), Vector3(mine[k][0], .1, mine[k][1])))
	for s in _sigs: # 거리 이름판
		var f := Vector2(sin(s[2]), cos(s[2])); var rt := Vector2(f.y, -f.x); var v := Vector2(s[0], s[1]) - rt * 2.4; var k: int = s[4]
		for e in [1.0, -1.0]: _road_sign(v + f * e * .04, f * e, 5.6, .95, .22, Rect2(k % 2 * 256, k / 2 * 64, 256, 64))
	for k in _sigs.size(): sm[k][0].set_instance_transform(sm[k][1], Transform3D(Basis(Vector3.UP, _sigs[k][2]), Vector3(_sigs[k][0], .1, _sigs[k][1])))

# ---------- 매 프레임 ----------
func set_night(k: float) -> void:
	for e in _night: e[0].emission_energy_multiplier = maxf(e[2], e[1] * k)
	_far_mat.albedo_color = Color.WHITE * (k * .9)
	_pool_mat.albedo_color = Color("#ffc67a") * (k * .5)
	_bulb_mat.albedo_color = Color("#fff0c8") * (.45 + k * 1.6)

## 젖은 정도 0~1: 길이 짙어지고 하늘빛이 비친다
var _wet := -1.0
func set_wet(w: float) -> void:
	if absf(w - _wet) < .01: return
	_wet = w
	var a: StandardMaterial3D = _mats.asphalt if _mats.has("asphalt") else null
	for e in [[_mats.pave, 1.0, .36], [a, 1.0, .2]]:
		var m: StandardMaterial3D = e[0]
		if m: m.roughness = lerpf(e[1], e[2], w); m.metallic_specular = lerpf(.25, .75, w); m.albedo_color = Color.WHITE.lerp(Color(.6, .62, .66), w)

## 맨홀에서 오르는 김. 가까운 세 곳만 그린다
var _steam: MultiMesh
func update_steam(cam: Vector3, t: float) -> void:
	if not _steam:
		var g := Geo.new(); g.quad(Vector3.ZERO, Vector3(.5, 0, 0), Vector3(0, .5, 0), Vector3.BACK, Color.WHITE)
		_steam = Geo.multi(root, g.mesh(Geo.mat({shading_mode = 0, transparency = 1, cull_mode = 2, albedo_texture = tex("glow"), vertex_color_use_as_albedo = true})), 36, true, false)
	var near := vents.filter(func(v): return Vector2(v.x - cam.x, v.z - cam.z).length_squared() < 4900); near.sort_custom(func(a, b): return a.distance_squared_to(cam) < b.distance_squared_to(cam)); var n := mini(3, near.size()); _steam.visible_instance_count = n * 12
	for q in n: for e in 12:
		var f := fposmod(t * .22 + e / 12.0 + q * .37, 1.0); var p: Vector3 = near[q] + Vector3(sin(e * 2.4 + t * .5) * .3 * f + f * f * 1.4, .2 + f * 3.4, cos(e * 1.7 + t * .4) * .3 * f); var d := cam - p; d.y = 0
		if d.length() < .3: d = Vector3.BACK
		_steam.set_instance_transform(q * 12 + e, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3.ONE * (.7 + f * 2.6)), p)); _steam.set_instance_color(q * 12 + e, Color(.86, .87, .88, .3 * sin(f * PI) * clampf((d.length() - 1.5) / 3, 0, 1)))

func update_signals(dt: float) -> void:
	signal_t += dt
	for a in 2:
		var on := (1 if fmod(signal_t, 24.0) > 12.0 else 0) == a; var lit := 2 if green(a) else (1 if on else 0)
		for q in 3: var col := Color(["#ff3b28", "#ffc02e", "#37e08a"][q]); _sig_mats[a * 3 + q].albedo_color = col * 1.5 if q == lit else col.darkened(.82)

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
