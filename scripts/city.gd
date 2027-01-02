extends Node
## 도시: 조각 불러오기, 충돌, 바닥 높이, 신호, 재질. 땅과 길이 어디 있는지는 world.gd, 모양 만들기는 builder.gd와 sites.gd

const CELL := 21.0
const NEAR := 230.0; var KEEP := 330.0; var FAR := 1150.0 ## 자세한 모양을 부르는 거리, 지우는 거리, 간단한 모양을 부르는 거리
const CH := World.CH

class Col: ## 네모(돌아가 있을 수 있다)나 원
	var y0 := -5.0; var h := 0.0 ## 아래와 위의 절대 높이
	var x0 := 0.0; var x1 := 0.0; var z0 := 0.0; var z1 := 0.0 ## 감싸는 네모
	var r := 0.0; var cx := 0.0; var cz := 0.0; var hx := 0.0; var hz := 0.0; var co := 1.0; var si := 0.0; var off := false; var prop: Prop = null; var par := 0.0; var kids: Array[Col] = [] ## 옥상 난간의 높이, 옥상 위의 물건(옥상에 선 사람만 부딪힌다)
	var _host := 0 ## 이 물건이 있는 지붕. 서로를 붙잡으면 조각을 지워도 메모리에 남으므로 번호만 적어 둔다
	var host: Col:
		get: return instance_from_id(_host) as Col if _host else null
		set(v): _host = v.get_instance_id() if v else 0
	static func rect(x: float, z: float, w: float, d: float, yaw: float, lo: float, hi: float) -> Col:
		var k := Col.new(); k.cx = x; k.cz = z; k.hx = w / 2; k.hz = d / 2; k.co = cos(yaw); k.si = sin(yaw); k.y0 = lo; k.h = hi
		var ex := absf(k.co) * k.hx + absf(k.si) * k.hz; var ez := absf(k.si) * k.hx + absf(k.co) * k.hz; k.x0 = x - ex; k.x1 = x + ex; k.z0 = z - ez; k.z1 = z + ez; return k

class Prop:
	var pos := Vector3.ZERO; var yaw := 0.0; var idx := 0; var mms: Array[MultiMesh] = []
	var tilt := 0.0; var vt := 0.0; var dir := 0.0; var vx := 0.0; var vz := 0.0

var grid := {}
var ramps := []; var park_spots := []; var pickups := []; var falling: Array[Prop] = []
var lamp_props := []; var subs: Array[Vector2] = []; var carts: Array[Vector2] = []; var posts := []; var vents: Array[Vector3] = []; var ladders := []; var screens := []; var fronts := [] ## 가로등, 지하철 입구, 수레 자리, 김이 나는 맨홀. 지금 불러온 조각들의 것
var signal_t := 0.0; var bins := [] ## 쓰레기통 자리
var root: Node3D; var shared := {}
var live := {} ## 조각 번호 -> {full, lite, job, want}
var _mats := {}; var _night := []
var _pool_mat: StandardMaterial3D; var _bulb_mat: StandardMaterial3D; var _bulb_mat2: StandardMaterial3D; var _sig_mats: Array[StandardMaterial3D] = []
var water_mat: StandardMaterial3D; var sea_mat: ShaderMaterial
var _far_mat: StandardMaterial3D ## 먼 배의 밤 불빛
var _sky_ring: Node3D; var _sea: Node3D; var _t := 0.0; var _way_col := Col.new(); var _far_sh: ShaderMaterial; var _screen: ShaderMaterial; var ver := 0 ## 조각이 바뀔 때마다 1씩 는다

# ---------- 도로 ----------
func place_name(x: float, z: float, y := -999.0) -> String: return World.place_name(x, z, y)
func route(x0: float, z0: float, x1: float, z1: float, fast := false, y0 := -999.0, y1 := -999.0) -> PackedVector2Array: return World.route(x0, z0, x1, z1, fast, y0, y1)

## 지나온 지점을 길에서 지운다. 다음 지점이 건물에 가려 있으면 먼저 도로로 돌아간다
func trim(path: PackedVector2Array, x: float, z: float, y := -999.0) -> PackedVector2Array:
	var me := Vector2(x, z); var up := y > World.land(x, z) + 2.5
	while path.size() > 1:
		var a := path[0]; var b := path[1]
		if (a.distance_to(me) < 11 or ((a - me).dot(b - a) < 0 and absf((a - me).cross((b - a).normalized())) < 13)) and (up or a.distance_to(me) < 3 or not blocked(x, z, b.x, b.y, 1.0)): path.remove_at(0)
		else: break
	return path

## 신호: axis는 그 길의 차례(World.Edge.pa, pb)
func green(axis: int) -> bool: return fmod(signal_t, 12.0) < 10.0 and (1 if fmod(signal_t, 24.0) > 12.0 else 0) == axis

# ---------- 충돌 ----------
func _add_col(k: Col) -> void:
	for a in range(floori(k.x0 / CELL), floori(k.x1 / CELL) + 1):
		for b in range(floori(k.z0 / CELL), floori(k.z1 / CELL) + 1):
			var v := Vector2i(a, b)
			if grid.has(v): grid[v].append(k)
			else: grid[v] = [k]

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
					var ax := x - k.cx; var az := z - k.cz; var lx := ax * k.co - az * k.si; var lz := ax * k.si + az * k.co; var dx := lx - clampf(lx, -k.hx, k.hx); var dz := lz - clampf(lz, -k.hz, k.hz); var d2 := dx * dx + dz * dz
					if d2 >= r * r: continue
					var nx := 0.0; var nz := 0.0; var dep := 0.0
					if d2 > 1e-6: var d := sqrt(d2); nx = dx / d; nz = dz / d; dep = r - d
					elif k.hx - absf(lx) < k.hz - absf(lz): nx = 1.0 if lx > 0 else -1.0; dep = k.hx - absf(lx) + r
					else: nz = 1.0 if lz > 0 else -1.0; dep = k.hz - absf(lz) + r
					out.append([nx * k.co + nz * k.si, -nx * k.si + nz * k.co, dep, k])
	World.rails(x, z, r, y, out, _way_col)
	return out

## 벽 속에 갇힌 사람이 나올 가장 가까운 자리. 없으면 그 자리
func way_out(x: float, z: float, y: float) -> Vector2:
	for r: float in [.4, .8, 1.3, 2.0, 3.0, 4.5, 7.0, 10.0, 14.0, 19.0]:
		for k in 12:
			var v := Vector2(x, z) + Vector2.from_angle(k * TAU / 12) * r
			if hits(v.x, v.y, .34, y + .5).is_empty() and not solid_at(v.x, v.y, y + .9, false): return v
	return Vector2(x, z)

## 발밑에서 딛고 설 수 있는 네모(지붕, 담, 짐칸). 얇은 것 위에는 서지 못한다
func stand(x: float, z: float, y: float) -> Col:
	var list = grid.get(Vector2i(floori(x / CELL), floori(z / CELL))); var best: Col = null
	if list == null: return null
	for k: Col in list:
		if k.off or k.r > 0 or k.h > y + .55 or k.y0 > y or x < k.x0 or x > k.x1 or z < k.z0 or z > k.z1 or best and k.h <= best.h or minf(k.hx, k.hz) < .3: continue
		if _within(k, x, z): best = k
	if best: for e in best.kids: if e.h <= y + .55 and e.h > best.h and _within(e, x, z) and minf(e.hx, e.hz) >= .3: return e
	return best
func _within(k: Col, x: float, z: float) -> bool: var ax := x - k.cx; var az := z - k.cz; return absf(ax * k.co - az * k.si) < k.hx and absf(ax * k.si + az * k.co) < k.hz
## 옥상 위의 물건과 난간에 막히기. hits와 같은 목록에 덧붙인다
func gear(on: Col, x: float, z: float, r: float, y: float, out: Array) -> void:
	for k in on.kids:
		if y > k.h or y < k.y0: continue
		var ax := x - k.cx; var az := z - k.cz; var lx := ax * k.co - az * k.si; var lz := ax * k.si + az * k.co; var ox := absf(lx) - k.hx; var oz := absf(lz) - k.hz
		if ox > r or oz > r: continue
		if ox > oz: var s := signf(lx); out.append([k.co * s, -k.si * s, r - ox, k])
		else: var s := signf(lz); out.append([k.si * s, k.co * s, r - oz, k])
func fence(on: Col, p: Vector2, r := .62) -> Vector2:
	var ax := p.x - on.cx; var az := p.y - on.cz; var lx := clampf(ax * on.co - az * on.si, r - on.hx, on.hx - r); var lz := clampf(ax * on.si + az * on.co, r - on.hz, on.hz - r); return Vector2(on.cx + lx * on.co + lz * on.si, on.cz - lx * on.si + lz * on.co)

func solid_at(x: float, z: float, y: float, deck := true) -> bool:
	var list = grid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list != null:
		for k: Col in list:
			if k.off or k.r > 0 or y >= k.h or y <= k.y0 or x < k.x0 or x > k.x1 or z < k.z0 or z > k.z1: continue
			var ax := x - k.cx; var az := z - k.cz
			if absf(ax * k.co - az * k.si) < k.hx and absf(ax * k.si + az * k.co) < k.hz: return true
	if not deck: return false
	var w := World.on_way(x, z, y)
	return not w.is_empty() and w.y > World.land(x, z) + 1.5 and y < w.y and y > w.y - 1.2

## 두 자리 사이가 건물이나 언덕에 가렸나. h는 눈높이, ya와 yb는 두 자리의 발밑 높이(모르면 땅)
func blocked(x0: float, z0: float, x1: float, z1: float, h := 1.5, ya := -999.0, yb := -999.0) -> bool:
	var m := ceili(Vector2(x1 - x0, z1 - z0).length() / 3); if ya < -900: ya = World.land(x0, z0)
	if yb < -900: yb = World.land(x1, z1)
	for q in range(1, m):
		var f := float(q) / m; var x := lerpf(x0, x1, f); var z := lerpf(z0, z1, f); var y := lerpf(ya, yb, f) + h
		if y < World.land(x, z) - .2 or solid_at(x, z, y, false): return true
	return false

## 발밑의 높이. y는 지금 높이로, 다리나 고속도로 위인지 아래인지 가린다
func ground(x: float, z: float, y := -999.0) -> float:
	if y < -900: y = World.land(x, z)
	for r in ramps:
		var dx: float = x - r.x; var dz: float = z - r.z
		if absf(dx) > 9 or absf(dz) > 9 or y > r.y + 6 or y < r.y - 3: continue
		var a: float = dx * r.dx + dz * r.dz; var b := absf(-dx * r.dz + dz * r.dx)
		if b < r.w / 2 and absf(a) < r.l / 2: return maxf(World.land(x, z), r.y + (a / r.l + .5) * r.h)
	var w := World.on_way(x, z, y); var l := World.land(x, z)
	return l if w.is_empty() else maxf(l, w.y)

## 이 자리에 서 있어도 되나. 물 위라면 가까운 땅을 돌려준다
func keep(x: float, z: float, y: float) -> Vector2:
	var v := Vector2(clampf(x, World.X0 + 22, World.X0 + World.SPAN - 22), clampf(z, World.Z0 + 22, World.Z0 + World.SPAN - 22)); var l := World.land(v.x, v.y)
	if l > .35 or y > maxf(l, World.SEA) + 1.3 or not World.on_way(v.x, v.y, y).is_empty(): return v
	return World.keep(v.x, v.y)

# ---------- 만들기 ----------
func tex(s: String) -> Texture2D: return load("res://assets/tex/%s.png" % s)
func _put(to: Node3D, me: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(mi); return mi

func _lit(name: String, o: Dictionary, k: float, mn := 0.0) -> void:
	var m := Geo.mat(o); m.emission_enabled = true; m.emission = Color.BLACK; m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = Color.WHITE; m.emission_energy_multiplier = mn
	_mats[name] = m; _night.append([m, k, mn])

func _sm(sh: String, o: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/%s.gdshader" % sh)
	for k in o: m.set_shader_parameter(k, o[k])
	return m
func arr(s: String) -> TextureLayered: return load("res://assets/tex/%s.webp" % s)
## tools/street.py의 WALLS와 같은 순서: 사진 한 장의 미터와 평균 색
const WALLM := [Vector4(1.4, 0.250, 0.123, 0.076), Vector4(3, 0.124, 0.068, 0.045), Vector4(4, 0.262, 0.179, 0.119), Vector4(1, 0.109, 0.067, 0.055), Vector4(1.9, 0.045, 0.028, 0.023), Vector4(3, 0.359, 0.278, 0.168), Vector4(3, 0.255, 0.228, 0.156), Vector4(3, 0.322, 0.249, 0.179)]
func _wall(k: String, o: Dictionary) -> void:
	o.walls = arr("walls"); o.walls_n = arr("walls_n"); o.rooms = arr("rooms"); o.wall_m = WALLM
	o.tex = tex(k); o.tex_n = tex(k + "_n"); o.tex_r = tex(k + "_r"); o.tex_em = tex(k + "_em"); _mats[k] = _sm("wall", o)
func _solid(k: String, o: Dictionary) -> ShaderMaterial: o.tex = tex(k); return _sm("solid", o)

func build(parent: Node3D) -> void:
	Metro.plan(); Works.plan(); Transit.plan(); Sites.coaster(); root = parent; _steam = null; _lawn = null
	for k in live: if live[k].job >= 0: Lamps.rest(live[k].job)
	live.clear(); grid.clear(); pickups.clear(); _night.clear(); falling.clear(); _sig_mats.clear(); _way_col.h = 99
	RenderingServer.global_shader_parameter_set("shade_map", World.shade_tex); RenderingServer.global_shader_parameter_set("street_map", tex("street")); Lamps.boot(); Tread.boot()
	for e in [["glass", 1.5, .75, .85], ["office", 1.5, .5, .5], ["brick", 1.5, .5, .45], ["deco", 1.5, .5, .5]]: _wall(e[0], {spec = e[2], shine = e[3], lit = e[1], glass_tint = Vector3(.62, .84, .95) if e[0] == "glass" else Vector3.ONE, reveal = .08 if e[0] == "glass" else .32})
	_mats.shop = _sm("store", {shops = arr("shops"), shops_n = arr("shops_n"), rooms = arr("rooms")})
	_lit("sign", {albedo_texture = tex("sign"), emission_texture = tex("sign")}, 1.5, .12)
	_mats.plain = _solid("cast", {scale = .25}); _mats.home = _sm("home", {tex = arr("home"), tex_n = arr("home_n")}); _mats.yard = _sm("yard", {tex = arr("yard"), tex_n = arr("yard_n"), conc = tex("conc")}); _mats.trim = _mats.yard; _mats.pane = _sm("pane", {rooms = arr("rooms")})
	_mats.awning = _sm("matte2", {tex = tex("awning")})
	_mats.grass = Geo.mat({albedo_color = Color(.66, .62, .74), albedo_texture = tex("grass"), normal_enabled = true, normal_texture = tex("grass_n"), normal_scale = .7})
	_mats.roof = _sm("roof", {tex = tex("conc")})
	_mats.pave = Geo.mat({albedo_texture = tex("pave"), normal_enabled = true, normal_texture = tex("pave_n"), roughness_texture = tex("pave_r"), roughness_texture_channel = 1, roughness = 1.0, metallic_specular = .25})
	_mats.metal = _sm("matte", {tex = tex("metal"), rough = .55, spec = .45})
	_mats.ao = Geo.mat({shading_mode = 0, transparency = 1, render_priority = -2})
	_mats.mark = ShaderMaterial.new(); _mats.mark.shader = load("res://scripts/mark.gdshader"); _mats.mark.set_shader_parameter("tex", tex("conc"))
	_mats.prop = _sm("matte", {rough = .75, spec = .3}); _mats.litter = _sm("matte", {tex = tex("litter"), cut = .5}); _mats.board = _sm("matte", {tex = tex("board")}); _mats.rail = _sm("matte2", {tex = tex("rail"), cut = .35, rough = .7}); _mats.road = _sm("matte", {tex = tex("road"), cut = .4, rough = .5});
	_mats.asphalt = Geo.mat({albedo_texture = tex("asphalt"), normal_enabled = true, normal_texture = tex("asphalt_n"), normal_scale = .8, roughness_texture = tex("asphalt_r"), roughness_texture_channel = 1, uv1_scale = Vector3(86, 86, 1), roughness = 1.0, metallic_specular = .4}); _mats.deck = _mats.asphalt.duplicate(); _mats.deck.uv1_scale = Vector3.ONE
	var gm := _sm("ground", {}); _mats.ground = gm
	for k in [["asph", "asphalt"], ["asph_n", "asphalt_n"], ["pave", "pave"], ["pave_n", "pave_n"], ["conc", "conc"]]: gm.set_shader_parameter(k[0], tex(k[1]))
	gm.set_shader_parameter("land", arr("land")); gm.set_shader_parameter("land_n", arr("land_n"))
	for q in [["sdf2", World.SN2, Image.FORMAT_RH, World.sdf2], ["gnd2", World.GN2, Image.FORMAT_RGBA8, World.gnd2], ["gnd3", World.GN2, Image.FORMAT_RGBA8, World.gnd3]]: gm.set_shader_parameter(q[0], ImageTexture.create_from_image(Image.create_from_data(q[1], q[1], false, q[2], q[3]))) # 도시 바깥
	gm.set_shader_parameter("sdf", ImageTexture.create_from_image(Image.create_from_data(World.SN, World.SN, false, Image.FORMAT_RH, World.sdfd))); gm.set_shader_parameter("gnd", ImageTexture.create_from_image(Image.create_from_data(World.GN, World.GN, false, Image.FORMAT_RGBA8, World.gnd)))
	gm.set_shader_parameter("walk_d", ImageTexture.create_from_image(Image.create_from_data(World.GN, World.GN, false, Image.FORMAT_R8, World.walkd)))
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
	sea_mat = ShaderMaterial.new(); sea_mat.shader = load("res://scripts/sea.gdshader"); sea_mat.set_shader_parameter("wave", tex("wave")); var bd := Image.create_from_data(World.HN, World.HN, false, Image.FORMAT_RF, World.hgt.to_byte_array()); bd.resize(World.HN / 2, World.HN / 2, Image.INTERPOLATE_BILINEAR); bd.convert(Image.FORMAT_RH); sea_mat.set_shader_parameter("bed", ImageTexture.create_from_image(bd)); sea_mat.set_shader_parameter("area", Vector4(World.HX, World.HZ, World.HN * World.HS, World.HN * World.HS)); _sea = _put(root, null, sea_mat); var wp := PlaneMesh.new(); wp.size = Vector2(18000, 18000); _sea.mesh = wp; _sea.position = Vector3(World.MID.x, World.SEA, World.MID.y)
	_sky_ring = Node3D.new(); root.add_child(_sky_ring)
	var g := Geo.new()
	var fr := RandomNumberGenerator.new(); fr.seed = 5; var lg := Geo.new()
	for k in 14: # 도시는 섬이라 바깥은 바다뿐이다: 멀리 떠 있는 화물선과 불빛
		var a := k / 14.0 * TAU + fr.randf_range(-.12, .12); var rr := fr.randf_range(5900, 6700) / maxf(absf(cos(a)), absf(sin(a))) ** .6; var c := World.MID + Vector2(cos(a), sin(a)) * rr; var ax := k % 2 == 0; var bx := func(u: float, y: float, v: float, l: float, h: float, w: float, col: Color): g.box(c.x + (u if ax else v), y, c.y + (v if ax else u), l if ax else w, h, w if ax else l, col)
		var hull := Color(["#3a2320", "#1f2c3a", "#2a3a30"][k % 3]); bx.call(0, -2.0, 0, 150, 11.0, 24, hull); bx.call(0, 8.9, 0, 150, .7, 24.2, Color("#c9c4b6")); bx.call(-60, 9.0, 0, 13, 22.0, 20, Color("#d9d6cc")); bx.call(-60, 31.0, 0, 6, 5.0, 8, Color("#b5482f"))
		for q in 9: for r in 3: bx.call(-44 + q * 12.4, 9.4, -7.6 + r * 7.6, 11.6, fr.randi_range(1, 4) * 2.7, 7.0, Color(["#8f4a34", "#3f6076", "#a8823f", "#5f6a5a", "#9a9a94"][fr.randi() % 5]))
		for q in 7: for nn: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]: var tg := nn.cross(Vector3.UP); var half: Vector2 = Vector2(6.7, 10.2) if ax else Vector2(10.2, 6.7); lg.quad(Vector3(c.x + (-60 if ax else 0), 13 + q * 2.6, c.y + (0 if ax else -60)) + Vector3(nn.x * half.x, 0, nn.z * half.y), tg * 5, Vector3.UP * .6, nn, Color("#ffd98f"))
	_far_mat = Geo.mat({shading_mode = 0, blend_mode = 1, transparency = 1, disable_fog = true, albedo_color = Color.BLACK}); _put(_sky_ring, lg.mesh(), _far_mat)
	_put(_sky_ring, g.mesh(), Geo.mat({roughness = .8, metallic_specular = .3}))
	shared = Builder.make_shared()
	var low := _put(root, Builder.terrain(World.HX, World.HZ, 218, 10, 4.0, true), _mats.ground); low.name = "low" # 아주 먼 땅: 늘 보인다
	sky = Skyline.new(); sky.name = "skyline"; root.add_child(sky); sky.build(_far_sh); roads = Skyroads.new(); roads.name = "skyroads"; root.add_child(roads); roads.build()
	var D := Builder.new(); D.core = true; Deck.build(D); D.commit(); root.add_child(D.root); _deck = D; _join(D); _far_signs(D)
	var pr := RandomNumberGenerator.new(); pr.seed = 77 # 숨은 물건: 동네마다 길에서 조금 벗어난 자리
	for k in 20: var pl: Array = World.places[k % 18]; var a := pr.randf() * TAU; var e := World.near(pl[1] + cos(a) * 130, pl[2] + sin(a) * 130); var f: Vector2 = e.e.dir(e.s); var v: Vector2 = Vector2(e.x, e.z) + Vector2(-f.y, f.x) * (e.e.w + 2.2) * (1 if pr.randf() < .5 else -1); pickups.append({x = v.x, z = v.y, i = k, got = false})
	_refresh()

var _deck: Builder; var sky: Skyline; var roads: Skyroads
var lift := 0.0 ## 땅에서 얼마나 높이 떠서 보나(wings.gd). 높으면 발밑의 자세한 모양을 덜 부른다
## 고속도로 표지판 글씨
func _far_signs(D: Builder) -> void:
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	for e in D.signs:
		var l := Label3D.new(); l.text = "EXIT %d  ↗\n%s" % [e[2] + 1, e[3]]; l.font = font; l.font_size = 64; l.pixel_size = .0125; l.line_spacing = -8; l.position = e[0]; l.rotation.y = e[1]; l.visibility_range_end = 220; l.outline_size = 0; D.root.add_child(l)

func _join(b: Builder) -> void:
	for v in b.grid:
		if grid.has(v): grid[v].append_array(b.grid[v])
		else: grid[v] = b.grid[v].duplicate()

func _exit_tree() -> void: # 만들던 조각이 끝나기를 잠깐 기다린다
	Builder.stop = true; Lamps.close()
	for _q in 300:
		if live.values().all(func(e: Dictionary) -> bool: return int(e.job) < 0 or WorkerThreadPool.is_task_completed(e.job)): break
		RenderingServer.force_sync(); OS.delay_msec(5)

func _part(b: Builder) -> void:
	for v in b.grid:
		if not grid.has(v): continue
		for k in b.grid[v]: grid[v].erase(k)
		if grid[v].is_empty(): grid.erase(v)
	falling = falling.filter(func(p): return not b.lamp_props.has(p) and not b.has_point(p.pos.x, p.pos.z)); b.root.visible = false; _old.append(b.root); _old.append_array(b.root.get_children())

## 지금 불러온 조각들의 물건 목록을 다시 모은다
func _refresh() -> void:
	ver += 1; screens = []; fronts = []; ramps = []; park_spots = []; lamp_props = []; subs = []; carts = []; posts = []; vents = []; spins = []; ladders = []; bins = []
	for k in live:
		var b: Builder = live[k].full
		if b: screens += b.screens; fronts += b.fronts; ramps += b.ramps; park_spots += b.park_spots; lamp_props += b.lamp_props; subs += b.subs; carts += b.carts; posts += b.posts; vents += b.vents; spins += b.spins; ladders += b.ladders; bins += b._bins

var _soon := []; var _old := [] ## 나누어 나타날 조각 [칸, 조각, 숨긴 것들], 나누어 지울 것들
func _swap(e: Dictionary) -> void: if e.lite: e.lite.root.visible = e.full == null
func _slowly() -> void:
	if _soon.size():
		var q: Array = _soon[0]
		if q[0].full != q[1]: _soon.pop_front() # 다 나타나기 전에 멀어졌다
		else:
			for _i in mini(7 if _soon.size() < 3 else 24, q[2].size()): var c = q[2].pop_back(); if is_instance_valid(c): c.visible = true
			if q[2].is_empty(): _swap(q[0]); _soon.pop_front()
	for _i in mini(maxi(12, _old.size() / 40), _old.size()): var c = _old.pop_back(); if is_instance_valid(c): c.queue_free()
func _place(e: Dictionary, b: Builder, now := false) -> void:
	sky.mark()
	b.write(); root.add_child(b.root)
	if b.lite: e.lite = b; b.root.visible = e.full == null or _soon.any(func(q: Array) -> bool: return is_same(q[0], e))
	else:
		e.full = b; _join(b)
		if now: _swap(e)
		else: # 한꺼번에 처음 그리면 그 순간 멈칫한다. 간단한 모습 위에 몇 개씩 나누어 나타나게 한다
			var l := []; for c in b.root.get_children(): if c is Node3D and c.visible: c.visible = false; l.append(c)
			_soon.append([e, b, l])

func _gap(k: Vector2i, x: float, z: float) -> float:
	var a := k.x * CH - World.R; var c := k.y * CH - World.R; return maxf(maxf(a - x, x - a - CH), maxf(c - z, z - c - CH))

const DOING := ["stream", "spins", "lawn", "props", "env", "weather", "cars", "fight", "people", "law", "rooms", "folk", "sights", "mission", "camera", "cars.draw", "people.draw", "audio", "physics.end", "process", "engine", "place", "part", "far", "refresh", "todo", "draw", "after"]
var at := 0 ## 지금 하는 일. 멈칫거림을 찾는 검사(tests/world.gd)가 읽는다

## 처음 켠 폰에서는 엔진이 뒤에서 셰이더를 수십 초 동안 만든다. 그 줄은 하나뿐이라 조각 짓기도 그 뒤에 밀리고, 아직 못 만든 것을 그려야 하면 화면이 1초씩 멈춘다.
## 그래서 줄 끝에 빈 일을 하나 세워 두고, 그 일이 끝날 때까지는 조각을 급한 줄에 두 개씩만 넣는다. 준비 화면도 이것을 기다린다(game.gd)
var rush := true; var _probe := -1
func probe() -> bool: ## 밀린 셰이더를 다 만들었나
	if not rush: return true
	if _probe < 0: _probe = WorkerThreadPool.add_task(func() -> void: pass); return false
	if not WorkerThreadPool.is_task_completed(_probe): return false
	WorkerThreadPool.wait_for_task_completion(_probe); _probe = -1; rush = false; return true

## 폰 메모리가 모자라면 먼 조각을 덜 들고 있는다
func tighten() -> void: KEEP = 250.0; FAR = maxf(700.0, FAR - 250)
## 가까운 조각은 자세히, 먼 조각은 간단히 불러오고 아주 먼 것은 지운다. now면 발밑 조각이 올 때까지 기다린다
func stream(x: float, z: float, now := false) -> void:
	var changed := false; var busy := 0; _slowly(); var hi := maxf(0, lift - 60) * 1.1; sky.sync(live); roads.visible = lift > 22.0
	for k in live.keys():
		var e: Dictionary = live[k]; var d := _gap(k, x, z)
		if e.job >= 0:
			if not WorkerThreadPool.is_task_completed(e.job): busy += 1; continue
			WorkerThreadPool.wait_for_task_completion(e.job); e.job = -1
			if e.full and not e.out[0].lite: e.out[0].root.free(); continue # 기다리지 못하고 먼저 만들었다
			at = 21; _place(e, e.out[0]); at = 0; changed = changed or not e.out[0].lite; _t = 0; break
		elif e.full and Vector2(maxf(d, 0), hi).length() > KEEP:
			at = 22; _part(e.full); e.full = null; changed = true
			if e.lite: e.lite.root.visible = true
		elif d > FAR + 150:
			at = 23
			if e.lite: e.lite.root.queue_free()
			live.erase(k); sky.mark()
	if now: # 순간 이동한 자리는 바로 만든다. 다른 스레드를 기다리면 서로 멈춘다
		for a in range(floori((x - 40 + World.R) / CH), floori((x + 40 + World.R) / CH) + 1): for b in range(floori((z - 40 + World.R) / CH), floori((z + 40 + World.R) / CH) + 1):
			var k := Vector2i(a, b)
			if not World.has_land(k) or (live.has(k) and live[k].full): continue
			if not live.has(k): live[k] = {full = null, lite = null, job = -1, out = [null]}
			_place(live[k], Builder.make_chunk(a, b, false), true); changed = true
	if changed: at = 24; _refresh()
	at = 25
	_t -= 1
	if _t > 0: return
	_t = 6
	var cx := floori((x + World.R) / CH); var cz := floori((z + World.R) / CH); var R := ceili(FAR / CH); var todo := []
	for a in range(cx - R, cx + R + 1): for b in range(cz - R, cz + R + 1):
		var k := Vector2i(a, b)
		if not World.has_land(k): continue
		var d := _gap(k, x, z); var e = live.get(k)
		if d > FAR or (e and e.job >= 0): continue
		if (d < NEAR if hi <= 0 else Vector2(maxf(d, 0), hi).length() < NEAR) and (e == null or e.full == null): todo.append([d - 400, k, false])
		elif e == null or (e.lite == null and e.full == null): todo.append([d, k, true])
	todo.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	if rush: busy = live.values().reduce(func(n: int, e: Dictionary) -> int: return n + int(int(e.job) >= 0), 0) + 1; if _probe >= 0: probe()
	for t in todo:
		if busy >= 3: break
		var k: Vector2i = t[1]; var lite: bool = t[2]
		if not live.has(k): live[k] = {full = null, lite = null, job = -1, out = [null]}
		var e: Dictionary = live[k]; var out := [null]; e.out = out; e.job = WorkerThreadPool.add_task(func() -> void: out[0] = Builder.make_chunk(k.x, k.y, lite), rush); busy += 1

## 관람차, 회전목마, 롤러코스터
var spins := []
func update_spins(dt: float) -> void:
	for s in spins:
		if s[1] is String and s[1] == "train":
			s[2] += dt * 2.2; var T := Sites.coaster(); var n := T.size() - 1
			for q in s[0].get_child_count():
				var f: float = fposmod(s[2] * (4 + 1.6 * sin(s[2] * .5) * 0) - q * 1.05, n); var i := int(f); var p := T[i].lerp(T[(i + 1) % n], f - i); var d := (T[(i + 1) % n].lerp(T[(i + 2) % n], f - i) - p).normalized(); s[0].get_child(q).transform = Transform3D(Basis.looking_at(-d), p)
		elif s[1] == "wheel": s[2] += dt * .06; s[0].basis = s[3] * Basis(Vector3.BACK, s[2])
		elif s[1] == "mill": s[2] += dt * 1.1; s[0].basis = s[3] * Basis(Vector3.BACK, s[2])
		else: s[2] += dt * .45; s[0].basis = s[3] * Basis(Vector3.UP, s[2])

# ---------- 매 프레임 ----------
func set_night(k: float) -> void:
	RenderingServer.global_shader_parameter_set("night_k", k); _far_sh.set_shader_parameter("night", k); sky.mat.set_shader_parameter("night", k); roads.night(k); _screen.set_shader_parameter("night", k)
	for e in _night: e[0].emission_energy_multiplier = maxf(e[2], e[1] * k)
	_far_mat.albedo_color = Color.WHITE * (k * .9)
	_pool_mat.albedo_color = Color("#ffc67a") * (k * .5)
	_bulb_mat2.albedo_color = Color.WHITE * (.6 + k * 1.3)
	_bulb_mat.albedo_color = Color("#fff0c8") * (.45 + k * 1.6)

## 쌓인 눈 0~1: 낙엽은 묻히고, 엔진 재질을 쓰는 바닥은 하얘진다
func set_snow(k: float) -> void:
	_mats.litter.set_shader_parameter("cut", .5 if k < .3 else 2.0)
	for e in ["sand", "grass"]: if _mats.get(e) is StandardMaterial3D: var m: StandardMaterial3D = _mats[e]; m.emission_enabled = k > .02; m.emission = Color(.20, .21, .23) * k
## 젖은 정도 0~1: 길이 짙어지고 하늘빛이 비친다
var _wet := -1.0
func set_wet(w: float) -> void:
	if absf(w - _wet) < .01: return
	_wet = w
	RenderingServer.global_shader_parameter_set("wet_k", w)
	for e in [[_mats.pave, 1.0, .36], [_mats.deck, 1.0, .2]]:
		var m: StandardMaterial3D = e[0]
		if m: m.roughness = lerpf(e[1], e[2], w); m.metallic_specular = lerpf(.25, .75, w); m.albedo_color = Color.WHITE.lerp(Color(.6, .62, .66), w)

## 발밑 둘레의 촘촘한 풀. 바둑판 자리를 돌려 쓰며 새로 들어온 칸만 다시 심는다
const LN := 56; const LS := .7
var _lawn: MultiMesh; var _lawn_mesh: Mesh; var _lawn_at := {}
func update_lawn(cam: Vector3) -> void:
	if not _lawn: _lawn = Geo.multi(root, _lawn_mesh, 0, true, false); _lawn.use_custom_data = true; _lawn.instance_count = LN * LN; _lawn_at = {}
	var cx := floori(cam.x / LS); var cz := floori(cam.z / LS); var n := 0; var wait_ := false
	if _lawn_at.get("c") == Vector2i(cx, cz): return
	_lawn.custom_aabb = AABB(Vector3(cam.x - 24, cam.y - 60, cam.z - 24), Vector3(48, 120, 48))
	for i in range(cx - LN / 2, cx + LN / 2): for j in range(cz - LN / 2, cz + LN / 2):
		var q := posmod(i, LN) * LN + posmod(j, LN); var k := Vector2i(i, j)
		if _lawn_at.get(q) == k: continue
		if n > 170: return # 나머지는 다음 화면에서
		n += 1; _lawn_at[q] = k; var h := hash(k); var x := (i + (h & 255) / 255.0) * LS; var z := (j + (h >> 8 & 255) / 255.0) * LS; var y := World.land(x, z); var s := .42 + (h >> 16 & 255) / 460.0
		var g := Builder.growth(x, z, y, h);
		var lb = live.get(World.chunk_of(x, z)); if lb and not lb.full: wait_ = true; _lawn_at.erase(q); g = [] # 조각이 다 지어진 뒤에 심는다
		elif lb and lb.full.bare.has(Vector2i(roundi(x), roundi(z))): g = []
		if g.is_empty() or World.sdf(x, z) < 1.2 or World.walk(x, z) < .5 or not World.out(x, z) and World.soil(x, z, 0) > 50 or World.courts.any(func(q): return absf(World.on_court(q, x, z).x) < 19 and absf(World.on_court(q, x, z).y) < 13) or solid_at(x, z, y + .3, false) or not World.on_way(x, z, y + 3).is_empty(): s = 0.0001; g = [0, 1.0, 1.0, Color.WHITE]
		_lawn.set_instance_transform(q, Transform3D(Basis(Vector3.UP, h % 628 / 100.0).scaled(Vector3(s * g[1], s * g[2], s * g[1])), Vector3(x, y, z))); _lawn.set_instance_color(q, g[3]); _lawn.set_instance_custom_data(q, Color(g[0] / 8.0, 0, 0, 0))
	if not wait_: _lawn_at["c"] = Vector2i(cx, cz)

## 맨홀에서 오르는 김. 가까운 세 곳만 그린다. 여덟 덩이가 굵어지며 오르다 바람에 흩어진다
var _steam: MultiMesh
func update_steam(cam: Vector3, t: float) -> void:
	if not _steam:
		var g := Geo.new(); g.quad(Vector3.ZERO, Vector3(.5, 0, 0), Vector3(0, .5, 0), Vector3.BACK, Color.WHITE)
		_steam = Geo.multi(root, g.mesh(_sm("steam", {noise = tex("cloud")})), 30, true, false)
	var near := vents.filter(func(v: Vector3) -> bool: return Vector2(v.x - cam.x, v.z - cam.z).length_squared() < 6400); near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(cam) < b.distance_squared_to(cam)); var n := mini(3, near.size()); _steam.visible_instance_count = n * 10
	for m in n:
		var q := n - 1 - m; var h := fposmod(near[q].x * .37 + near[q].z * .61, 1.0); var gust := .75 + .45 * sin(t * .31 + h * 9) + .2 * sin(t * .83 + h * 5)
		for e in 10:
			var age := t * (.17 + .03 * h) + e / 10.0 + h; var f := fposmod(age, 1.0); var id := fposmod(floorf(age) * .618 + e * .271 + h, 1.0); var rise := 3.6 * (1 - pow(1 - f, 1.6)); var p: Vector3 = near[q] + Vector3((id - .5) * (.25 + f) + gust * f * f * 2.6, .10 + rise, (fposmod(id * 7.1, 1.0) - .5) * (.25 + f) + .5 * gust * f * f); var d := cam - p; d.y = 0; var l := d.length()
			if l < .3: d = Vector3.BACK
			_steam.set_instance_transform(m * 10 + e, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3(1, 1.15, 1) * (.6 + f * 3.0)), p)); _steam.set_instance_color(m * 10 + e, Color(id, f, 0, .62 * smoothstep(0, .035, f) * pow(1 - f, 1.3) * clampf((l - 1.2) / 3.5, 0, 1)))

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

## 도시 지도 그림은 tools/mappic.py가 미리 그린다. 한 변이 MAP_OFF * 2 미터
const MAP_OFF := 1560.0
func draw_map() -> Texture2D: return load("res://assets/map.png")

func screen_clock(t: float) -> void: _screen.set_shader_parameter("clock", t)
