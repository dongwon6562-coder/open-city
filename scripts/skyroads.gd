class_name Skyroads
extends Node3D
## 하늘에서 본 길: 먼 자동차와 가로등. 자동차는 길을 100m 안팎의 휜 토막(이차 곡선)으로 나눠 토막마다 몇 대씩 두고, 움직임은 모두 skycar.gdshader가 시간으로 셈한다
## 진짜 자동차(cars.gd)가 있는 200m 안에서는 숨고, 내가 높이 떴을 때만 그린다

const CELL := 1250.0
var lamp: ShaderMaterial; var car: ShaderMaterial; var glow: ShaderMaterial; var n_cars := 0; var n_lamps := 0

func build() -> void:
	visible = false; lamp = City._sm("skylamp", {}); car = City._sm("skycar", {}); glow = City._sm("skyglow", {}); var C := {}; var L := {}
	for e in World.edges:
		if e.dirt or e.k == "ramp" or e.len < 12: continue
		var mid: Vector2 = e.at(e.len / 2)[0]; var wild := World.district(mid.x, mid.y) == "wild"
		_cars(C, e, wild)
		if e.k != "hw" and (not wild or e.k == "bridge"): _lamps(L, e)
	var q := Geo.new(); q.quad(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Color.WHITE); q.quad(Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, Color.BLACK); _put(L, q.mesh(lamp), 4200.0, 30.0); var m := _mesh(); _put(C, m, 3000.0, 12.0)
	for k: Vector2i in C: n_cars += C[k].size()
	for k: Vector2i in L: n_lamps += L[k].size()

func _put(cells: Dictionary, me: Mesh, far: float, up: float) -> void:
	for k: Vector2i in cells:
		var a: Array = cells[k]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = me; m.instance_count = a.size(); var ab := AABB((a[0][0] as Transform3D).origin, Vector3.ZERO)
		for i in a.size(): m.set_instance_transform(i, a[i][0]); m.set_instance_custom_data(i, a[i][1]); ab = ab.expand((a[i][0] as Transform3D).origin)
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.custom_aabb = ab.grow(130.0).merge(ab.grow(up)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = far; add_child(n)

func _add(d: Dictionary, at: Vector3, e: Array) -> void:
	var k := Vector2i(floori((at.x - World.X0) / CELL), floori((at.z - World.Z0) / CELL))
	if not d.has(k): d[k] = []
	d[k].append(e)

func _p(e: World.Edge, s: float) -> Vector3: var v: Vector2 = e.at(s)[0]; var y := e.y_at(s); return Vector3(v.x, y if e.up() else maxf(y, World.land(v.x, v.y)), v.y)

func _cars(d: Dictionary, e: World.Edge, wild: bool) -> void:
	var lanes: Array = {hw = [[3.2, 46.0], [6.4, 62.0]], main = [[2.6, 52.0]], bridge = [[2.6, 40.0]]}.get(e.k, [[e.w * .36, 74.0]]); if e.k == "main" and not wild: lanes = [[1.9, 47.0], [5.0, 66.0]]
	var n := maxi(1, ceili(e.len / (150.0 if e.k == "hw" else 95.0))); var L := e.len / n
	for i in n:
		var a := _p(e, i * L); var m := _p(e, (i + .5) * L); var b := _p(e, (i + 1) * L); var c := m * 2 - (a + b) / 2 # 가운데를 지나게 하는 조절점
		for way: float in ([1.0] if e.one else [1.0, -1.0]):
			var o := a if way > 0 else b; var z := b if way > 0 else a; var s0 := i * L if way > 0 else e.len - (i + 1) * L
			for l in lanes.size():
				var D: float = lanes[l][1] * (1.9 if wild else 1.0); var seed := fposmod(e.i * .377 + l * .29 + (0.0 if way > 0 else .51), 1.0); var v := e.pace() * (.92 + .2 * seed)
				for k in int(L / D) + 1: _add(d, m, [Transform3D(c - o, z - o, Vector3(s0, L, k), o), Color(D, v, lanes[l][0], seed)])

func _lamps(d: Dictionary, e: World.Edge) -> void:
	var up := e.k == "bridge"; var s := 20.0 if up else maxf(e.sa, 4.0) + 6.5; var gap := 36.0; var q := 0
	while s < e.len - 8:
		for side: float in ([1.0, -1.0] if up else [1.0 if q & 1 else -1.0]):
			var f := e.dir(s); var v: Vector2 = (e.at(s)[0] as Vector2) + Vector2(-f.y, f.x) * side * ((e.w if not up else e.way.hw - .5) - 1.2); var y := e.y_at(s) if up else World.land(v.x, v.y)
			_add(d, Vector3(v.x, y, v.y), [Transform3D(Basis(), Vector3(v.x, y, v.y)), Color(1.0 if up else 0.0, fposmod(s * .37 + e.i * .13, 1.0), 0, 0)])
		s += gap if up else gap / 2; q += 1

## 차 한 대: 위가 좁은 상자와 바닥 그늘(재질 car), 앞뒤 불빛과 앞길을 비추는 빛(재질 glow). UV2.x: 0 차체 1 그늘 2 불빛 3 앞길
func _mesh() -> ArrayMesh:
	var g := Geo.new(); var b := [Vector3(-.95, .22, 2.3), Vector3(.95, .22, 2.3), Vector3(.95, .22, -2.3), Vector3(-.95, .22, -2.3)]; var m := [Vector3(-.95, .85, 2.25), Vector3(.95, .85, 2.25), Vector3(.95, .85, -2.25), Vector3(-.95, .85, -2.25)]; var t := [Vector3(-.68, 1.42, .55), Vector3(.68, 1.42, .55), Vector3(.68, 1.42, -1.5), Vector3(-.68, 1.42, -1.5)]; var Z := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for i in 4: var j := (i + 1) % 4; g.face(b[i], b[j], m[j], m[i], Color.WHITE, Z); g.face(m[i], m[j], t[j], t[i], Color(.25, .25, .25), Z)
	g.face(t[0], t[1], t[2], t[3], Color.WHITE, Z); g.quad(Vector3(0, .07, 0), Vector3(1.25, 0, 0), Vector3(0, 0, -2.6), Vector3.UP, Color.BLACK)
	var h := Geo.new(); h.quad(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Color.WHITE); h.quad(Vector3(0, .25, 10.5), Vector3(2.6, 0, 0), Vector3(0, 0, -8.0), Vector3.UP, Color.BLACK)
	var A := g.mesh(car); var h2 := h.mesh(); A.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, h2.surface_get_arrays(0)); A.surface_set_material(1, glow); return A

func night(k: float) -> void:
	for m: ShaderMaterial in [lamp, car, glow]: m.set_shader_parameter("night", k)
