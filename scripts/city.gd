extends Node
## 도시: 조각 불러오기, 충돌, 바닥 높이, 신호, 재질. 땅과 길이 어디 있는지는 world.gd, 모양 만들기는 builder.gd와 sites.gd

const N := 8          ## 처음 섬의 한 변 블록 수
const P := 84.0       ## 블록 간격
const HR := 8.0       ## 도로 반폭
const HALF := N * P / 2
const LIMIT := HALF + 60
const CELL := 21.0
const NEAR := 230.0; const KEEP := 330.0; const FAR := 1150.0 ## 자세한 모양을 부르는 거리, 지우는 거리, 간단한 모양을 부르는 거리

class Col:
	var y0 := -5.0
	var x0 := 0.0; var x1 := 0.0; var z0 := 0.0; var z1 := 0.0; var h := 0.0
	var r := 0.0; var cx := 0.0; var cz := 0.0; var off := false; var prop: Prop = null

class Prop:
	var pos := Vector3.ZERO; var yaw := 0.0; var idx := 0; var mms: Array[MultiMesh] = []
	var tilt := 0.0; var vt := 0.0; var dir := 0.0; var vx := 0.0; var vz := 0.0

var grid := {}
var ramps := []; var park_spots := []; var pickups := []; var falling: Array[Prop] = []
var lamp_props := []; var subs: Array[Vector2] = []; var carts: Array[Vector2] = []; var vents: Array[Vector3] = [] ## 가로등, 지하철 입구, 수레 자리, 김이 나는 맨홀. 지금 불러온 조각들의 것
var signal_t := 0.0
var root: Node3D; var shared := {}
var core: Builder; var live := {} ## 조각 번호 -> {full, lite, job, want}
var _mats := {}; var _night := []
var _pool_mat: StandardMaterial3D; var _bulb_mat: StandardMaterial3D; var _bulb_mat2: StandardMaterial3D; var _sig_mats: Array[StandardMaterial3D] = []
var water_mat: StandardMaterial3D; var hill_mat: StandardMaterial3D ## 강 건너 도시
var _far_mat: StandardMaterial3D ## 그 도시의 밤 불빛
var _core_far: MeshInstance3D; var _sky_ring: Node3D; var _sea: Node3D; var _t := 0.0; var _way_col := Col.new(); var _far_sh: ShaderMaterial; var _screen: ShaderMaterial; var ver := 0 ## 조각이 바뀔 때마다 1씩 는다

func road(k: int) -> float: return World.road(k)

# ---------- 도로 ----------
func node_ok(a: int, b: int) -> bool: return World.node_ok(a, b)
func place_name(x: float, z: float, y := 0.0) -> String: return World.place_name(x, z, y)
func edge_at(x: float, z: float) -> Dictionary: return World.edge_at(x, z)
func route(x0: float, z0: float, x1: float, z1: float, fast := false, y0 := 0.0) -> PackedVector2Array: return World.route(x0, z0, x1, z1, fast, y0)

## 지나온 지점을 길에서 지운다. 다음 지점이 건물에 가려 있으면 먼저 도로로 돌아간다
func trim(path: PackedVector2Array, x: float, z: float) -> PackedVector2Array:
	var me := Vector2(x, z)
	while path.size() > 1:
		var a := path[0]; var b := path[1]
		if (a.distance_to(me) < 11 or ((a - me).dot(b - a) < 0 and absf((a - me).cross((b - a).normalized())) < 13)) and (a.distance_to(me) < 3 or not blocked(x, z, b.x, b.y, 1.0)): path.remove_at(0)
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
	World.rails(x, z, r, y, out, _way_col)
	return out

func solid_at(x: float, z: float, y: float, deck := true) -> bool:
	var list = grid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list != null:
		for k: Col in list:
			if k.r == 0 and y < k.h and y > k.y0 and x > k.x0 and x < k.x1 and z > k.z0 and z < k.z1: return true
	if not deck: return false
	var w := World.on_way(x, z, y)
	return not w.is_empty() and w.y > 1.5 and y < w.y and y > w.y - 1.2

func blocked(x0: float, z0: float, x1: float, z1: float, y := 1.5) -> bool:
	var m := ceili(Vector2(x1 - x0, z1 - z0).length() / 3)
	for q in range(1, m):
		if solid_at(lerpf(x0, x1, float(q) / m), lerpf(z0, z1, float(q) / m), y, false): return true
	return false

## 발밑의 높이. y는 지금 높이로, 다리나 고속도로 위인지 아래인지 가린다
func ground(x: float, z: float, y := .5) -> float:
	for r in ramps:
		var dx: float = x - r.x; var dz: float = z - r.z
		if absf(dx) > 9 or absf(dz) > 9: continue
		var a: float = dx * r.dx + dz * r.dz; var b := absf(-dx * r.dz + dz * r.dx)
		if b < r.w / 2 and absf(a) < r.l / 2: return .05 + (a / r.l + .5) * r.h
	var w := World.on_way(x, z, y); var l := World.land(x, z)
	return l if w.is_empty() else maxf(l, w.y)

## 이 자리에 서 있어도 되나. 물 위라면 가까운 땅을 돌려준다
func keep(x: float, z: float, y: float) -> Vector2:
	var v := Vector2(x, z)
	if y > .9: return v
	var q := World.keep(x, z)
	return v if q == v or not World.on_way(x, z, y).is_empty() else q

# ---------- 만들기 ----------
func tex(s: String) -> Texture2D: return load("res://assets/tex/%s.png" % s)
func _put(to: Node3D, me: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); return mi

func _lit(name: String, o: Dictionary, k: float, mn := 0.0) -> void:
	var m := Geo.mat(o); m.emission_enabled = true; m.emission = Color.BLACK; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color.WHITE; m.emission_energy_multiplier = mn
	_mats[name] = m; _night.append([m, k, mn])

func build(parent: Node3D) -> void:
	root = parent; _steam = null
	for k in live: if live[k].job >= 0: WorkerThreadPool.wait_for_task_completion(live[k].job)
	live.clear(); grid.clear(); pickups.clear(); _night.clear(); falling.clear(); _sig_mats.clear(); _way_col.h = 99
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
	_mats.prop = Geo.mat({roughness = .75, metallic_specular = .3}); _mats.litter = Geo.mat({albedo_texture = tex("litter"), transparency = 2, alpha_scissor_threshold = .5}); _mats.board = Geo.mat({albedo_texture = tex("board")}); _mats.rail = Geo.mat({albedo_texture = tex("rail"), transparency = 2, alpha_scissor_threshold = .35, cull_mode = 2, roughness = .7}); _mats.road = Geo.mat({albedo_texture = tex("road"), transparency = 2, alpha_scissor_threshold = .4, roughness = .5});
	_mats.asphalt = Geo.mat({albedo_texture = tex("asphalt"), normal_enabled = true, normal_texture = tex("asphalt_n"), normal_scale = .8, roughness_texture = tex("asphalt_r"), roughness_texture_channel = 1, uv1_scale = Vector3(86, 86, 1), roughness = 1.0, metallic_specular = .4}); _mats.deck = _mats.asphalt.duplicate(); _mats.deck.uv1_scale = Vector3.ONE
	_mats.sand = Geo.mat({albedo_texture = tex("conc"), uv1_triplanar = true, uv1_world_triplanar = true, uv1_scale = Vector3.ONE * .16})
	var wi := Image.create(4, 1, false, Image.FORMAT_RGB8); var we := Image.create(4, 1, false, Image.FORMAT_RGB8); for q in 4: wi.set_pixel(q, 0, Color("#33434c") if q < 2 else Color("#c9b88a")); we.set_pixel(q, 0, Color.BLACK if q < 2 else Color("#ffcf86")) # 왼쪽은 꺼진 창, 오른쪽은 켜진 창
	_lit("win", {albedo_texture = ImageTexture.create_from_image(wi), emission_texture = ImageTexture.create_from_image(we), roughness = .25, metallic_specular = .7, texture_filter = 0}, 1.6, .05)
	_far_sh = ShaderMaterial.new(); _far_sh.shader = load("res://scripts/far.gdshader"); _mats.far = _far_sh
	_screen = ShaderMaterial.new(); _screen.shader = load("res://scripts/screen.gdshader"); _screen.set_shader_parameter("art", tex("sign")); _mats.screen = _screen
	_bulb_mat2 = Geo.mat({shading_mode = 0})
	water_mat = StandardMaterial3D.new(); water_mat.albedo_color = Color("#1f5b6b"); water_mat.roughness = .18; water_mat.metallic = .2
	var nt := NoiseTexture2D.new(); nt.width = 256; nt.height = 256; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 3; nt.generate_mipmaps = true
	var fn := FastNoiseLite.new(); fn.frequency = .02; nt.noise = fn
	water_mat.normal_enabled = true; water_mat.normal_texture = nt; water_mat.normal_scale = .5; water_mat.uv1_scale = Vector3(130, 130, 1)
	_sea = _put(root, null, water_mat); var wp := PlaneMesh.new(); wp.size = Vector2(3200, 3200); _sea.mesh = wp; _sea.position.y = -.4; water_mat.uv1_scale = Vector3(160, 160, 1)
	_sky_ring = Node3D.new(); root.add_child(_sky_ring)
	var g := Geo.new()
	var fr := RandomNumberGenerator.new(); fr.seed = 5; var lg := Geo.new()
	for k in 210: # 멀리 보이는 도시의 윤곽. 플레이어를 따라다녀서 늘 멀리 있다
		var a := k / 210.0 * TAU + fr.randf() * .02; var rr := 1130 + fr.randf() * 120; var tall := pow(maxf(0, sin(a * 2.5 + 1.0)), 3) + .5 * pow(maxf(0, sin(a * 4.0 + 4.0)), 4); var h := 14 + fr.randf() * 26 + tall * (40 + fr.randf() * 150); var w := 9 + fr.randf() * 15
		var o := Vector3(cos(a) * rr, -5, sin(a) * rr); var tg := Vector3(-sin(a), 0, cos(a)); var nn := -Vector3(cos(a), 0, sin(a)); var sh := Color.WHITE.darkened(fr.randf() * .12)
		g.quad(o + Vector3.UP * h / 2, tg * w, Vector3.UP * h / 2, nn, sh); if h > 95: g.quad(o + Vector3.UP * (h + 7), tg * w * .55, Vector3.UP * 7, nn, sh); g.quad(o + Vector3.UP * (h + 24), tg * .7, Vector3.UP * 10, nn, sh)
		for q in int(h / 7): var s := fr.randf_range(-.85, .85) * w; lg.quad(o + tg * s + nn * 3 + Vector3.UP * (9 + fr.randf() * (h - 9)), tg * 1.1, Vector3.UP * 1.0, nn, Color(["#ffd98f", "#ffe7bb", "#cfe6ff"][fr.randi() % 3]))
	_far_mat = Geo.mat({shading_mode = 0, blend_mode = 1, transparency = 1, disable_fog = true, albedo_color = Color.BLACK}); _put(_sky_ring, lg.mesh(), _far_mat)
	hill_mat = StandardMaterial3D.new(); hill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hill_mat.disable_fog = true
	_put(_sky_ring, g.mesh(), hill_mat)
	shared = Builder.make_shared()
	var asp := PlaneMesh.new(); asp.size = Vector2.ONE * (HALF + HR) * 2; var cr := Node3D.new(); _put(cr, asp, _mats.asphalt)
	core = Builder.make_core(cr); var O := HALF + HR; var S := LIMIT + 14 - O
	for r in [[0, O + S / 2, O * 2 + S * 2, S, "#cdb386"], [0, -O - S / 2, O * 2 + S * 2, S, "#73904f"], [-O - S / 2, 0, S, O * 2, "#cdb386"], [O + S / 2, 0, S, O * 2, "#84827b"]]:
		core._b("grass" if r[1] < -HALF else "plain", r[0], r[1]).flat(r[0], .13, r[1], r[2], r[3], Color(r[4]), 7); core.far.flat(r[0], .13, r[1], r[2], r[3], Color(r[4]))
	for s in [-1, 1]:
		core._b("pave", 0, s * O).box(0, 0, s * (O + 3), O * 2 + 12, .16, 6, Color.WHITE, 4, 4); core._b("pave", s * O, 0).box(s * (O + 3), 0, 0, 6, .16, O * 2, Color.WHITE, 4, 4)
	core.commit(); root.add_child(cr)
	core.far.flat(0, 0, 0, O * 2, O * 2, Color("#5b5d5f")); for a in N: for b in N: core.far.flat(road(a) + 42, .15, road(b) + 42, 84 if World.merged(a, b) >= 0 else 68, 84 if World.merged(a, b) >= 0 else 68, Color("#79a052") if World.merged(a, b) >= 0 else Color("#8d8b85"))
	_core_far = _put(root, core.far.mesh(), _far_sh); _core_far.visible = false
	var D := Builder.new(); D.core = true; Deck.build(D); D.commit(); root.add_child(D.root); _join(D); _far_signs(D)
	_join(core); _refresh()

## 고속도로 표지판 글씨
func _far_signs(D: Builder) -> void:
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	for e in D.signs:
		var j: Array = World.JCT[e[2]]; var l := Label3D.new(); l.text = "EXIT %d  ↗\n%s" % [e[2] + 1, ["Oakridge", "Brickyard", "Iron Bay", "Linden", "Skyline", "City Airport", "Northpoint", "Coral Beach"][e[2]]]; l.font = font; l.font_size = 64; l.pixel_size = .0125; l.line_spacing = -8; l.position = e[0]; l.rotation.y = e[1]; l.visibility_range_end = 220; l.outline_size = 0; D.root.add_child(l)

func _join(b: Builder) -> void:
	for v in b.grid:
		if grid.has(v): grid[v].append_array(b.grid[v])
		else: grid[v] = b.grid[v].duplicate()

func _exit_tree() -> void: # 만들던 조각이 끝나기를 잠깐 기다린다
	Builder.stop = true
	for _q in 300:
		if live.values().all(func(e): return e.job < 0 or WorkerThreadPool.is_task_completed(e.job)): break
		RenderingServer.force_sync(); OS.delay_msec(5)

func _part(b: Builder) -> void:
	for v in b.grid:
		if not grid.has(v): continue
		for k in b.grid[v]: grid[v].erase(k)
		if grid[v].is_empty(): grid.erase(v)
	falling = falling.filter(func(p): return not b.lamp_props.has(p) and not b.has_point(p.pos.x, p.pos.z)); b.root.queue_free()

## 지금 불러온 조각들의 물건 목록을 다시 모은다
func _refresh() -> void:
	ver += 1; ramps = core.ramps.duplicate(); park_spots = core.park_spots.duplicate(); lamp_props = core.lamp_props.duplicate(); subs = core.subs.duplicate(); carts = core.carts.duplicate(); vents = core.vents.duplicate(); spins = []
	for k in live:
		var b: Builder = live[k].full
		if b: ramps += b.ramps; park_spots += b.park_spots; lamp_props += b.lamp_props; subs += b.subs; carts += b.carts; vents += b.vents; spins += b.spins

func _place(e: Dictionary, b: Builder) -> void:
	root.add_child(b.root)
	if b.lite: e.lite = b; b.root.visible = e.full == null
	else:
		e.full = b; _join(b)
		if e.lite: e.lite.root.visible = false

func _gap(k: Vector2i, x: float, z: float) -> float:
	var a := road(k.x * 2); var c := road(k.y * 2); return maxf(maxf(a - x, x - a - P * 2), maxf(c - z, z - c - P * 2))

## 가까운 조각은 자세히, 먼 조각은 간단히 불러오고 아주 먼 것은 지운다. now면 발밑 조각이 올 때까지 기다린다
func stream(x: float, z: float, now := false) -> void:
	_sky_ring.position = Vector3(x, 0, z); _sea.position = Vector3(snappedf(x, 20), -.4, snappedf(z, 20))
	var cd := maxf(absf(x), absf(z)) - LIMIT; core.root.visible = cd < 560; _core_far.visible = not core.root.visible
	var changed := false; var busy := 0
	for k in live.keys():
		var e: Dictionary = live[k]; var d := _gap(k, x, z)
		if e.job >= 0:
			if not WorkerThreadPool.is_task_completed(e.job): busy += 1; continue
			WorkerThreadPool.wait_for_task_completion(e.job); e.job = -1
			if e.full and not e.out[0].lite: e.out[0].root.free(); continue # 기다리지 못하고 먼저 만들었다
			_place(e, e.out[0]); changed = changed or not e.out[0].lite; _t = 0; break
		elif e.full and d > KEEP: _part(e.full); e.full = null; changed = true; if e.lite: e.lite.root.visible = true
		elif d > FAR + 150:
			if e.lite: e.lite.root.queue_free()
			live.erase(k)
	if now: # 순간 이동한 자리는 바로 만든다. 다른 스레드를 기다리면 서로 멈춘다
		for a in range(floori((x - 40 + HALF) / P / 2), floori((x + 40 + HALF) / P / 2) + 1): for b in range(floori((z - 40 + HALF) / P / 2), floori((z + 40 + HALF) / P / 2) + 1):
			var k := Vector2i(a, b)
			if not World.has_land(k) or (live.has(k) and live[k].full): continue
			if not live.has(k): live[k] = {full = null, lite = null, job = -1, out = [null]}
			_place(live[k], Builder.make_chunk(a, b, false)); changed = true
	if changed: _refresh()
	_t -= 1
	if _t > 0: return
	_t = 6
	var cx := floori((x + HALF) / P / 2); var cz := floori((z + HALF) / P / 2); var R := ceili(FAR / P / 2); var todo := []
	for a in range(cx - R, cx + R + 1): for b in range(cz - R, cz + R + 1):
		var k := Vector2i(a, b)
		if not World.has_land(k): continue
		var d := _gap(k, x, z); var e = live.get(k)
		if d > FAR or (e and e.job >= 0): continue
		if d < NEAR and (e == null or e.full == null): todo.append([d - 400, k, false])
		elif e == null or (e.lite == null and e.full == null): todo.append([d, k, true])
	todo.sort_custom(func(a, b): return a[0] < b[0])
	for t in todo:
		if busy >= 3: break
		var k: Vector2i = t[1]; var lite: bool = t[2]
		if not live.has(k): live[k] = {full = null, lite = null, job = -1, out = [null]}
		var e: Dictionary = live[k]; var out := [null]; e.out = out; e.job = WorkerThreadPool.add_task(func() -> void: out[0] = Builder.make_chunk(k.x, k.y, lite)); busy += 1

## 관람차, 회전목마, 롤러코스터
var spins := []
func update_spins(dt: float) -> void:
	for s in spins:
		if s[1] is String:
			s[2] += dt * 2.2; var T := Sites.coaster(); var n := T.size() - 1
			for q in s[0].get_child_count():
				var f: float = fposmod(s[2] * (4 + 1.6 * sin(s[2] * .5) * 0) - q * 1.05, n); var i := int(f); var p := T[i].lerp(T[(i + 1) % n], f - i); var d := (T[(i + 1) % n].lerp(T[(i + 2) % n], f - i) - p).normalized(); s[0].get_child(q).transform = Transform3D(Basis.looking_at(-d), p)
		else: s[0].rotate(s[1], s[2] * dt)

# ---------- 매 프레임 ----------
func set_night(k: float) -> void:
	_far_sh.set_shader_parameter("night", k); _screen.set_shader_parameter("night", k)
	for e in _night: e[0].emission_energy_multiplier = maxf(e[2], e[1] * k)
	_far_mat.albedo_color = Color.WHITE * (k * .9)
	_pool_mat.albedo_color = Color("#ffc67a") * (k * .5)
	_bulb_mat2.albedo_color = Color.WHITE * (.6 + k * 1.3)
	_bulb_mat.albedo_color = Color("#fff0c8") * (.45 + k * 1.6)

## 젖은 정도 0~1: 길이 짙어지고 하늘빛이 비친다
var _wet := -1.0
func set_wet(w: float) -> void:
	if absf(w - _wet) < .01: return
	_wet = w
	var a: StandardMaterial3D = _mats.asphalt if _mats.has("asphalt") else null
	for e in [[_mats.pave, 1.0, .36], [a, 1.0, .2], [_mats.get("deck"), 1.0, .2]]:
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

## 지도: 1px = 1.25m. (좌표 + MAP_OFF) * MAP_K
const MAP_OFF := World.EDGE + 60
const MAP_K := .8
func draw_map() -> ImageTexture:
	var s := int(MAP_OFF * 2 * MAP_K); var im := Image.create(s, s, true, Image.FORMAT_RGBA8); im.fill(Color("#2d6f80"))
	var r := func(x0: float, z0: float, x1: float, z1: float, c: String): im.fill_rect(Rect2i(roundi((x0 + MAP_OFF) * MAP_K), roundi((z0 + MAP_OFF) * MAP_K), roundi((x1 - x0) * MAP_K), roundi((z1 - z0) * MAP_K)), Color(c))
	var col := {down = "#5d7480", mid = "#7d8478", old = "#a8765c", apt = "#7f9667", port = "#8a8478", park = "#5f8a4a", green = "#5f8a4a", sub = "#8fa36e", yard = "#7b7d78", plaza = "#8a6f96", fact = "#8f7a6a", civic = "#8d9a62", stad = "#6f86a0", air = "#a5a8a6", fun = "#c98a5c"}
	for k in World.REGIONS.size():
		var g: Array = World.REGIONS[k].r; var c: float = World.REGIONS[k].c + 6; var x0 := road(g[0]); var z0 := road(g[1]); var x1 := road(g[2]); var z1 := road(g[3])
		r.call(x0 - c, z0 - c, x1 + c, z1 + c, ["#cdb98c", "#6d8a55", "#9a988f", "#6d8a55", "#d9c294"][k]); if k == 0: r.call(x0 - c, z0 - c, x1 + c, z0 - 8, "#6d8a55")
		r.call(x0 - 9, z0 - 9, x1 + 9, z1 + 9, "#dfe3e2")
		for a in range(g[0], g[2]): for b in range(g[1], g[3]):
			var B := World.block(a, b); if a == B[0] and b == B[1]: r.call(road(B[0]) + 7, road(B[1]) + 7, road(B[2]) - 7, road(B[3]) - 7, col[World.district(a, b)])
	r.call(road(18) - 35, road(9) + 26, road(18) + 7, road(19) - 26, "#5b5f62")
	for w in World.ways.list:
		var c := Color("#f2b84a") if w.k != "span" else Color("#dfe3e2"); var hw := 9.0 if w.k == "hw" else (3.0 if w.k == "ramp" else 8.0)
		for q in range(0, int(w.length()), 2):
			var v: Vector2 = w.at(q)[0]; im.fill_rect(Rect2i(roundi((v.x - hw + MAP_OFF) * MAP_K), roundi((v.y - hw + MAP_OFF) * MAP_K), int(hw * 2 * MAP_K), int(hw * 2 * MAP_K)), c)
	for e in [[Vector2(38, 36), 17], [Vector2(road(-5), road(0)), 17], [Vector2(road(-10), road(-10)), 17]]: for a in range(-17, 18): var h := sqrt(289.0 - a * a); r.call(e[0].x - h, e[0].y + a, e[0].x + h, e[0].y + a + 1.3, "#2d6f80")
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
