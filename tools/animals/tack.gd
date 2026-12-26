extends SceneTree
## 말에게 씌우는 안장과 굴레: godot --headless --path . -s tools/animals/tack.gd → assets/animals/saddle.res, bridle.res
## 말의 몸에 바깥에서 선을 쏘아 살갗을 찾고, 그 위에 담요와 가죽을 얹는다. 그래서 몸에 꼭 맞는다
const WOOL := Color("#5b2620"); const CREAM := Color("#c9b793"); const HIDE := Color("#5a3219"); const DARK := Color("#36200f"); const IRON := Color("#8d8b86")
var T := [] ## 말의 삼각형 (다리는 뺀다)
var g: Geo
func _init() -> void:
	var a: Array = (load("res://assets/animals/horse0.res") as ArrayMesh).surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var W: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var F: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var hd := []
	for i in range(0, I.size(), 3):
		var t := [V[I[i]], V[I[i + 1]], V[I[i + 2]]]; var mane := U[I[i]].x > .5
		if (W[I[i] * 4 + 3] < .5 or W[I[i] * 4 + 1] < .3 and V[I[i]].y > .85) and V[I[i]].z > -.65 and V[I[i]].z < .5 and not mane: T.append(t)
		if F[I[i] * 4 + 1] > .9 and not mane and absf(F[I[i] * 4 + 3]) < .5: hd.append(t)
	g = Geo.new(); _saddle(); _keep(g, "saddle"); T = hd; g = Geo.new(); _bridle(); _keep(g, "bridle"); quit()
func _keep(o: Geo, id: String) -> void: var m := o.mesh(Geo.mat({roughness = .62, metallic_specular = .4})); print(id, " ", m.surface_get_array_index_len(0) / 3); ResourceSaver.save(m, "res://assets/animals/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
## 바깥에서 축으로 쏜 선이 처음 닿는 거리
func _skin(o: Vector3, d: Vector3, far := .8) -> float:
	var r := 0.0
	for t in T:
		if minf(t[0].distance_squared_to(o), t[1].distance_squared_to(o)) > far * far: continue
		var h = Geometry3D.ray_intersects_triangle(o + d * far, -d, t[0], t[1], t[2]); if h != null: r = maxf(r, (h - o).dot(d))
	return r
## 몸을 감싸는 한 장. z0~z1과 각도(위가 0) a0~a1, 두께와 색은 (z 비율, 각도 비율)로 정한다. 가장자리는 몸속으로 말려 든다
func _sheet(z0: float, z1: float, a0: float, a1: float, nz: int, na: int, thick: Callable, col: Callable, edge := .012) -> void:
	var P := []; var C := []
	for i in nz + 3:
		var row := []; var cr := []
		for j in na + 3:
			var u := clampf((i - 1.0) / nz, 0, 1); var v := clampf((j - 1.0) / na, 0, 1); var z := lerpf(z0, z1, u); var a := lerpf(a0, a1, v); var d := Vector3(sin(a), cos(a), 0); var o := Vector3(0, 1.24, z); var h: float = thick.call(u, v)
			if i == 0 or j == 0 or i == nz + 2 or j == na + 2: h = minf(h, edge) - .02
			row.append(o + d * (minf(_skin(o, d), .44) + h)); cr.append(col.call(u, v))
		P.append(row); C.append(cr)
	_grid(P, C)
func _grid(P: Array, C: Array) -> void:
	var w: int = P[0].size(); var base := g.p.size()
	for i in P.size(): for j in w:
		var n: Vector3 = (P[mini(i + 1, P.size() - 1)][j] - P[maxi(i - 1, 0)][j]).cross(P[i][mini(j + 1, w - 1)] - P[i][maxi(j - 1, 0)]).normalized(); g.p.append(P[i][j]); g.n.append(n); g.u.append(Vector2(j, i)); g.c.append(C[i][j])
	var q: Vector3 = g.n[base + w * (P.size() / 2) + w / 2]; var out := q.dot(P[P.size() / 2][w / 2] - Vector3(0, 1.24, P[P.size() / 2][w / 2].z)) > 0
	if not out: for k in range(base, g.n.size()): g.n[k] = -g.n[k]
	for i in P.size() - 1: for j in w - 1:
		var a := base + i * w + j; var L := [a, a + 1, a + w, a + 1, a + w + 1, a + w]
		if not out: L = [a, a + w, a + 1, a + 1, a + w, a + w + 1]
		for k in L: g.i.append(k)
static func _bell(x: float, c: float, w: float) -> float: return exp(-pow((x - c) / w, 2))
func _saddle() -> void:
	_sheet(-.40, .27, -1.72, 1.72, 26, 40, func(u, v): return .016 + .003 * sin(v * 90), func(u, v): return CREAM if _bell(u, .09, .022) > .5 or _bell(u, .91, .022) > .5 or _bell(absf(v - .5), .47, .012) > .5 else WOOL.darkened(.12 * sin(v * 60 + u * 40)))
	_sheet(.10, .175, -PI, PI, 3, 44, func(_u, _v): return .014, func(_u, _v): return DARK) # 배띠
	var round_ := func(u: float, v: float) -> float: return smoothstep(0, .16, u) * smoothstep(0, .16, 1 - u) * smoothstep(0, .06, v) * smoothstep(0, .06, 1 - v)
	_sheet(-.33, .21, -1.18, 1.18, 22, 32, func(u, v): return .024 + .016 * round_.call(u, v), func(u, v): return HIDE.darkened(.35 * (1 - round_.call(u, v)))) # 가죽 치마
	_sheet(-.25, .20, -.92, .92, 30, 26, func(u, v): # 앉는 자리: 앞머리와 뒤턱이 솟는다
		var c := cos((v - .5) * PI); return .036 + .02 * sqrt(c) + (.105 * smoothstep(.34, .06, u) + .085 * smoothstep(.76, .93, u)) * pow(c, .55) - .035 * smoothstep(0, .06, .06 - u) - .05 * smoothstep(.94, 1.0, u), func(u, v): return HIDE.lightened(.05).darkened(.3 * smoothstep(.3, .05, u) + .3 * smoothstep(.78, .95, u) + .35 * smoothstep(.40, .5, absf(v - .5))), .03)
	var hz := .165; var top := 1.24 + _skin(Vector3(0, 1.24, hz), Vector3.UP) + .12 # 뿔
	for q in [[top, .026, .030], [top + .045, .020, .022]]: g.ball(Vector3(0, q[0], hz + .012), Vector3(q[1], q[2], q[1]), DARK, 12)
	g.ball(Vector3(0, top + .085, hz + .022), Vector3(.036, .016, .036), DARK, 14)
	for s: float in [-1.0, 1.0]: # 다리 가리개, 등자 끈, 등자
		_sheet(-.09, .10, s * .95, s * 1.75, 10, 14, func(u, v): return .040 + .008 * sin(u * PI), func(u, v): return HIDE.darkened(.1 + .25 * absf(u - .5) + .15 * v), .02)
		var y0 := 1.24 + cos(1.7) * .33; var x: float = s * .355
		for k in 6: g.box(x - s * .004 * k, y0 - .30 + k * .055, .02, .010, .06, .045, DARK)
		var R := .062; var o := Vector3(x, y0 - .345, .02)
		for q in 14: var a0 := lerpf(-.6, PI + .6, q / 14.0); var a1 := lerpf(-.6, PI + .6, (q + 1) / 14.0); _bar(o + Vector3(cos(a0) * R, sin(a0) * R * 1.15, 0), o + Vector3(cos(a1) * R, sin(a1) * R * 1.15, 0), .009, .028, IRON)
		_bar(o + Vector3(-R * .85, -.042, 0), o + Vector3(R * .85, -.042, 0), .008, .055, DARK)
func _bar(a: Vector3, b: Vector3, t: float, w: float, col: Color) -> void: # 얇고 넓은 막대
	var d := (b - a).normalized(); var n := d.cross(Vector3.BACK).normalized() * t; var z := Vector3(0, 0, w / 2)
	for q in [[n, z], [z, -n], [-n, -z], [-z, n]]: var e: Vector3 = q[0]; var f: Vector3 = q[1]; _four(a + e - f, b + e - f, b + e + f, a + e + f, e.normalized(), col)
func _four(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	var k := g.p.size(); for q in [a, b, c, d]: g.p.append(q); g.n.append(n); g.u.append(Vector2.ZERO); g.c.append(col)
	var L := [0, 1, 2, 0, 2, 3] if (b - a).cross(c - a).dot(n) < 0 else [0, 2, 1, 0, 3, 2]
	for q in L: g.i.append(k + q)
const A := Vector3(0, 1.93, 1.09); const D := Vector3(0, -.6, .8); const UPV := Vector3(0, .8, .6)
func _pt(s: float, a: float, h: float) -> Vector3: var o := A + D * s; var d := Vector3(sin(a), 0, 0) + UPV * cos(a); return o + d * (minf(_skin(o, d, .4), .2) + h)
func _strap(L: Array, w: float) -> void: # 얼굴 위의 [길이 자리, 각도]를 잇는 끈
	for i in L.size() - 1:
		var a := _pt(L[i][0], L[i][1], .005); var b := _pt(L[i + 1][0], L[i + 1][1], .005); var o: Vector3 = (a + b) / 2 - (A + D * ((L[i][0] + L[i + 1][0]) / 2)); var d := (b - a).normalized(); var n := (o - d * o.dot(d)).normalized(); var z := d.cross(n) * w / 2; a -= d * .002; b += d * .002
		_four(a - z, b - z, b + z, a + z, n, DARK); _four(a - z, b - z, b - z - n * .008, a - z - n * .008, -z.normalized(), DARK); _four(a + z, b + z, b + z - n * .008, a + z - n * .008, z.normalized(), DARK)
func _bridle() -> void:
	var ring := func(s: float, k: float): return range(29).map(func(i): var a: float = i / 28.0 * TAU; return [s + k * cos(a), a])
	_strap(ring.call(.36, .015), .022); _strap(range(15).map(func(i): var a: float = lerpf(-1.7, 1.7, i / 14.0); return [.115 + .02 * cos(a), a]), .02) # 코끈과 이마끈
	for s: float in [-1.0, 1.0]: _strap(range(12).map(func(i): return [lerpf(.115, .46, i / 11.0), s * lerpf(1.7, 1.75, i / 11.0)]), .018); _strap(range(10).map(func(i): return [lerpf(.115, .0, i / 9.0), s * lerpf(1.7, .3, i / 9.0)]), .02); g.ball(_pt(.46, s * 1.75, .008), Vector3(.012, .03, .03), IRON, 12)
