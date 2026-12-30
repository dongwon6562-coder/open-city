class_name Seabed
extends Node3D
## 물속에 있을 때만 보이는 둘레의 바다 밑: 다시마 숲, 바다풀, 바위, 불가사리와 성게, 물고기 떼, 떠다니는 알갱이, 숨방울

const R := 30.0; const STEP := 2.5 ## 꾸미는 반지름과 칸의 크기. 물속 안개는 26m에서 끝난다
const FISHES := [["고등어", 22, .34, 2.6, 4.2], ["줄무늬농어", 13, .62, 1.5, 2.6], ["붉돔", 10, .50, 1.0, 1.6], ["고등어", 16, .26, 2.4, 2.4]] ## 이름, 마리, 길이, 빠르기, 떼의 크기
const MAX := {kelp = 150, grass = 420, rock = 150, star = 40, urchin = 46}
var game; var on := false
var _mm := {}; var _at := Vector2(1e9, 0); var _new := {}; var _row := 999; var _to := Vector2.ZERO; var _schools := []; var _bub: MultiMesh; var _bubs := []; var _exh := 0.0; var _murk: MeshInstance3D; var _far := 0.0
## 물속에서는 안개 너머를 그리지 않는다
func murk(e: bool) -> void:
	if e and _far == 0: _far = game.cam.far; game.cam.far = 34.0
	elif not e and _far > 0: game.cam.far = _far; _far = 0.0

func setup(g) -> void:
	game = g; visible = false
	for k: String in MAX: _mm[k] = _multi(Wrecks.mesh(k) if k in ["rock", "star", "urchin"] else _weed(k), MAX[k], false)
	for f in FISHES: var mm := _multi(_fish(f[0]), f[1], true); _schools.append({mm = mm, f = f, c = Vector3(1e6, 0, 0), to = Vector3.ZERO, t = 0.0, p = [], v = [], o = range(f[1]).map(func(_i): return Vector3(randfn(0, .42), randfn(0, .22), randfn(0, .5)) * f[4])})
	for S in _schools: for q in S.f[1]: S.mm.set_instance_custom_data(q, Color(randf(), S.f[3] * 4.5, 0, 0)); S.p.append(Vector3(1e6, 0, 0)); S.v.append(Vector3.FORWARD)
	var G := Geo.new(); G.quad(Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3.BACK, Color.WHITE); var m := ShaderMaterial.new(); m.shader = load("res://scripts/motes.gdshader"); var mm := _multi(G.mesh(m), 260, true)
	for q in 260: mm.set_instance_custom_data(q, Color(randf(), randf(), randf(), randf())); mm.set_instance_transform(q, Transform3D())
	mm.visible_instance_count = 260; var Q := QuadMesh.new(); Q.size = Vector2(1, 1); var sm := ShaderMaterial.new(); sm.shader = load("res://scripts/shaft.gdshader"); Q.material = sm; var sh := _multi(Q, 16, true); for q in 16: sh.set_instance_custom_data(q, Color(randf(), randf(), randf(), randf())); sh.set_instance_transform(q, Transform3D())
	sh.visible_instance_count = 16; _murk = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 31; sp.height = 62; sp.radial_segments = 24; sp.rings = 12; var um := ShaderMaterial.new(); um.shader = load("res://scripts/murk.gdshader"); sp.material = um; _murk.mesh = sp; _murk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_murk); if Geo.made != null: Geo.made.append([sp, null, false]); Geo.made.append([Wrecks.mesh("bottle"), null, false])
	var B := SphereMesh.new(); B.radius = 1; B.height = 1.7; B.radial_segments = 10; B.rings = 5; var bm := StandardMaterial3D.new(); bm.albedo_color = Color(.75, .9, .92, .38); bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.roughness = .05; bm.metallic_specular = 1.0; bm.rim_enabled = true; B.material = bm; _bub = _multi(B, 40, false)

func _multi(me: Mesh, n: int, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = custom; mm.mesh = me; if Geo.made != null: Geo.made.append([me, false, false]) # 처음 물에 들어갈 때 멈칫하지 않게 미리 그려 둔다
	mm.instance_count = n; mm.visible_instance_count = 0; mm.custom_aabb = AABB(Vector3(-6000, -60, -6000), Vector3(12000, 120, 12000))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return mm

static func _fish(k: String) -> Mesh:
	var m := Fish.mesh(k).duplicate() as ArrayMesh; var s := ShaderMaterial.new(); s.shader = load("res://scripts/shoal.gdshader"); m.surface_set_material(0, s); return m

## 다시마 한 포기는 줄기마다 잎이 어긋나게 붙고, 바다풀은 가는 잎 한 움큼
static func _weed(k: String) -> Mesh:
	var g := Geo.new(); var rn := RandomNumberGenerator.new(); rn.seed = 7
	if k == "grass":
		for q in 16:
			var a := rn.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * rn.randf_range(.02, .26); var h := rn.randf_range(.35, .95); var s := Vector3(cos(a + 1.3), 0, sin(a + 1.3)) * .014; _strip(g, [o, o + Vector3(cos(a) * .05, h * .5, sin(a) * .05), o + Vector3(cos(a) * .16, h, sin(a) * .16)], s, [1.0, .9, .2], Color("#4f6b2c").lerp(Color("#7d7f3a"), rn.randf()))
	else:
		for q in 5:
			var a := q * 1.3 + rn.randf(); var o := Vector3(cos(a), 0, sin(a)) * rn.randf_range(.05, .35); var H := rn.randf_range(2.4, 4.6); var col := Color("#38391a").lerp(Color("#5a5424"), rn.randf()); var P := []; for i in 8: P.append(o + Vector3(cos(a) * .05 * i, H * i / 7.0, sin(a) * .05 * i)); 
			_strip(g, P, Vector3(-sin(a), 0, cos(a)) * .014, [1, 1, 1, 1, 1, 1, 1, .8], col.darkened(.3))
			var n := int(H / .15); for i in n:
				var b := a + i * 2.4; var r := P[mini(6, int(i * 7.0 / n))] as Vector3; var w: Vector3 = Vector3(r.x, H * (i + .6) / n, r.z); var d := Vector3(cos(b), .35, sin(b)); var L := rn.randf_range(.5, .95) * (1.0 - .35 * absf(float(i) / n - .5)); var s := d.cross(Vector3.UP).normalized() * .085; _strip(g, [w, w + d * L * .4, w + d * L * .75 - Vector3(0, .05, 0), w + d * L - Vector3(0, .16, 0)], s, [.25, 1.0, .85, .1], col.lightened(rn.randf() * .15))
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/weed.gdshader"); return g.mesh(m)
static func _strip(g: Geo, P: Array, s: Vector3, w: Array, c: Color) -> void:
	for i in P.size():
		var k := g.p.size(); var t: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var n := s.cross(t).normalized()
		for e: float in [-1.0, 1.0]: g.p.append(P[i] + s * e * w[i]); g.n.append(n); g.u.append(Vector2(e * .5 + .5, float(i) / P.size())); g.c.append(c); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		if i: g.i.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])

static func hash_(x: int, z: int, s: int) -> float: return (hash(Vector3i(x, z, s)) & 0xffffff) / 16777216.0
## 다시마 숲과 바위 밭이 뭉쳐 있게 하는 굵은 무늬(0~1)
static func lump(x: float, z: float, s: int) -> float:
	var q := Vector2(x, z) / 26.0; var a := Vector2i(q.floor()); var f := q - Vector2(a); f = f * f * (Vector2(3, 3) - 2 * f)
	return lerpf(lerpf(hash_(a.x, a.y, s), hash_(a.x + 1, a.y, s), f.x), lerpf(hash_(a.x, a.y + 1, s), hash_(a.x + 1, a.y + 1, s), f.x), f.y)

func _begin(v: Vector2) -> void: _to = v; _row = -int(R / STEP); for k in MAX: _new[k] = []
## 칸을 몇 줄씩 나눠 채운다
func _fill(rows: int) -> void:
	var n := int(R / STEP); var c := Vector2i((_to / STEP).round())
	for _q in rows:
		if _row > n: _swap(); return
		for a in range(-n, n + 1):
			if a * a + _row * _row > n * n: continue
			var i := c.x + a; var j := c.y + _row; var r := hash_(i, j, 1); var x := (i + hash_(i, j, 2) - .5) * STEP; var z := (j + hash_(i, j, 3) - .5) * STEP; var y := World.land(x, z); var d := World.SEA - y; if d < 1.2: continue
			var yaw := hash_(i, j, 4) * TAU; var s := hash_(i, j, 5); var kp := lump(x, z, 21) if d > 4.0 else 0.0; var rk := lump(x + 90, z, 33)
			if game.relics and game.relics.near_wreck(x, z) and kp > .5: kp = .5
			if kp > .56 and r < .62: _put("kelp", x, y - .05, z, yaw, Vector3.ONE * minf(.65 + .6 * s, (d - .5) / 4.4))
			elif rk > .60 and r > .45:
				_put("rock", x, y - .15, z, yaw, Vector3(.35 + 1.5 * s * s, .3 + 1.1 * s * hash_(i, j, 6), .35 + 1.3 * s * s))
				if r > .75: _put("urchin", x + .9 + s, World.land(x + .9 + s, z + .3), z + .3, yaw, Vector3.ONE * (.8 + s))
			elif r < .05: _put("rock", x, y - .1, z, yaw, Vector3.ONE * (.2 + .5 * s))
			elif r > .965: _put("star", x, y + .01, z, yaw, Vector3.ONE * (.8 + s))
			if d < 9 and lump(x, z + 50, 44) > .52: for q in 3: var u := x + (hash_(i, j, 7 + q) - .5) * STEP; var w := z + (hash_(i, j, 17 + q) - .5) * STEP; _put("grass", u, World.land(u, w) - .03, w, yaw + q * 2, Vector3.ONE * (.7 + .8 * s))
		_row += 1
func _put(k: String, x: float, y: float, z: float, yaw: float, s: Vector3) -> void: if _new[k].size() < MAX[k]: _new[k].append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(s), Vector3(x, y, z)))
func _swap() -> void:
	_row = 999; _at = _to
	for k in MAX: var mm: MultiMesh = _mm[k]; var L: Array = _new[k]; for q in L.size(): mm.set_instance_transform(q, L[q])
	for k in MAX: _mm[k].visible_instance_count = _new[k].size()

## 땅이 없는 조각은 도시가 만들지 않는다. 그 자리의 바닥은 헤엄치는 동안 여기서 깐다
var _floor := {}
func _floors() -> void:
	var C := World.CH; var at := Vector2(game.px + World.R, game.pz + World.R); var want := {}
	for x: float in [-45.0, 45.0]: for z: float in [-45.0, 45.0]: var k := Vector2i(((at + Vector2(x, z)) / C).floor()); if not World.has_land(k): want[k] = 1
	for k in _floor.keys(): if not want.has(k): _floor[k].queue_free(); _floor.erase(k)
	for k: Vector2i in want:
		if _floor.has(k): continue
		var m := MeshInstance3D.new(); m.mesh = Builder.terrain(k.x * C - World.R, k.y * C - World.R, 30, 1); m.material_override = City._mats.ground; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; get_parent().add_child(m); _floor[k] = m; return

func tick(dt: float) -> void:
	var c: Vector3 = game.cam.global_position; on = game.moves.eye; visible = on
	if game.moves.swims(game.me): _floors()
	elif _floor.size(): for k in _floor: _floor[k].queue_free()
	if not game.moves.swims(game.me): _floor = {}
	if not on: _at = Vector2(1e9, 0); return
	_murk.position = c; (_murk.mesh as SphereMesh).material.set_shader_parameter("col", game.env.fog_light_color); var v := Vector2(c.x, c.z)
	if _row == 999 and v.distance_to(_at) > 4.0:
		var far := v.distance_to(_at) > 14.0; _begin(v); if far: _fill(999)
	if _row != 999: _fill(3)
	for S in _schools: _school(S, c, dt)
	_bubbles(dt)

func _school(S: Dictionary, c: Vector3, dt: float) -> void:
	var f: Array = S.f; var mm: MultiMesh = S.mm; var me: People.Person = game.me; var fear := Vector3(me.x, me.y + .8, me.z)
	if S.c.distance_to(c) > 34:
		S.t = 0.0; mm.visible_instance_count = 0; for _q in 6:
			var a := randf() * TAU; var o := c + Vector3(cos(a), 0, sin(a)) * randf_range(16, 26); var bed := World.land(o.x, o.z); if bed > World.SEA - 3.0: continue
			S.c = Vector3(o.x, randf_range(bed + .9, World.SEA - 1.0), o.z); S.to = S.c; for q in S.p.size(): S.p[q] = S.c + S.o[q]
			break
		if S.c.distance_to(c) > 34: return
	S.t -= dt
	if S.t <= 0: S.t = randf_range(3, 7); var a := randf() * TAU; var o := c.lerp(S.c, .4) + Vector3(cos(a), 0, sin(a)) * randf_range(5, 14); var bed := World.land(o.x, o.z); if bed < World.SEA - 2.6: S.to = Vector3(o.x, randf_range(bed + .8, World.SEA - .9), o.z)
	var scare: bool = S.c.distance_to(fear) < 4.0; if scare: var d: Vector3 = S.c - fear; d.y *= .3; S.to = S.c + d.normalized() * 9; S.t = 2.0
	S.c = S.c.move_toward(S.to, f[3] * (1.7 if scare else .7) * dt); var tm: float = game.clock * 60.0; mm.visible_instance_count = S.p.size()
	for q in S.p.size():
		var p: Vector3 = S.p[q]; var v: Vector3 = S.v[q]; var o: Vector3 = S.o[q]; var w := o.rotated(Vector3.UP, tm * .25 * f[3] / f[4] + sin(tm * .3 + q) * .3); var want: Vector3 = (S.c + w - p) * 1.2 + (S.to - S.c).limit_length(1) * f[3] * .6
		var e := p - fear; var el := e.length(); if el < 2.6: want += e / maxf(el, .1) * (2.6 - el) * 5.0
		v = v.lerp(want.limit_length(f[3] * 2.2), minf(1, 2.6 * dt)); p += v * dt; p.y = clampf(p.y, World.land(p.x, p.z) + .3, World.SEA - .5); S.p[q] = p; S.v[q] = v
		var h := Vector3(v.x, clampf(v.y, -.4, .4) * .6, v.z); if h.length() < .05: h = Vector3(sin(q), 0, cos(q))
		mm.set_instance_transform(q, Transform3D(Basis.looking_at(-h.normalized()).scaled_local(Vector3.ONE * f[2] * (.8 + .4 * fposmod(q * .37, 1.0))), p))

func burst(c: Vector3, n: int) -> void: for q in n: if _bubs.size() < 40: _bubs.append([c + Vector3(randf() - .5, randf() - .5, randf() - .5) * .9, randf_range(.02, .08), -randf() * .15])
func _bubbles(dt: float) -> void:
	_exh -= dt; var me: People.Person = game.me
	if _exh <= 0 and game.moves.sunk(): _exh = randf_range(2.2, 3.4); Sfx.play("splash", .10, .55); for q in randi_range(5, 9): if _bubs.size() < 40: _bubs.append([Vector3(me.x + sin(me.yaw) * .85, me.y + .75, me.z + cos(me.yaw) * .85) + Vector3(randf() - .5, randf() * .4, randf() - .5) * .3, randf_range(.012, .05), -q * .05])
	var L := []; for b in _bubs:
		b[2] += dt; if b[2] > 0: b[0] += Vector3(sin(b[2] * 9 + b[1] * 300) * .25, .75 + b[1] * 12, cos(b[2] * 8 + b[1] * 200) * .25) * dt
		if b[0].y < World.SEA - .05: L.append(b)
	_bubs = L; _bub.visible_instance_count = L.size()
	for q in L.size(): _bub.set_instance_transform(q, Transform3D(Basis().scaled(Vector3.ONE * L[q][1]), L[q][0]))
