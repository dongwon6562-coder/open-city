class_name Deco
extends RefCounted
## 방 하나를 꾸미는 도구. 벽과 상자 가구(sf), 실물 가구(fu), 빛나는 것(lit), 유리(gl), 바닥 그림자(bl)를 저마다 한 그물로 모아 한 번에 그린다.
## 방 좌표: u는 옆, v는 안쪽(0이 문), y는 바닥에서 높이. 가구의 방향은 0이면 문 쪽을 보고 90이면 +u 쪽을 본다

enum {LAMINATE, PARQUET, PLANK, WOOD, TILE, SQUARE, FLOOR, TERRAZZO, MARBLE, CARPET, CONCRETE, PLASTER, BRICK, CABINET, CLOTH, LEATHER, PLAIN, METAL, GLOSS}
const SPAN := [2.4, 2.2, 2.0, 1.4, 1.6, 1.8, 1.8, 1.6, 2.4, 2.0, 3.0, 2.6, 1.1, 1.2, .5, .8, 1.0, 1.0, 1.0] ## 그림 한 장이 덮는 미터
const DIR := "res://assets/rooms/"; const GOODS_L := 20; const ART_L := 21 ## 물건 그림, 포스터와 화면 그림이 있는 장

## 상자와 면. m 재질 번호를 정해 두면 그 뒤로 짓는 것에 입힌다
class Slab extends Geo:
	var m := PLAIN; var s := 0.0; var turn := false; var m2 := PackedVector2Array()
	func quad(o: Vector3, a: Vector3, b: Vector3, nor: Vector3, col: Color, uv := Vector4(0, 0, 1, 1)) -> void:
		super(o, a, b, nor, Color(col, 0.0 if turn else 1.0), uv); for q in 4: m2.append(Vector2(m, s if s > 0 else SPAN[m]))
	func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, uv: Array) -> void:
		super(a, b, d, e, col, uv); for q in 4: m2.append(Vector2(m, s if s > 0 else SPAN[m]))
	func mesh(mat: Material = null) -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV2] = m2; a[Mesh.ARRAY_INDEX] = i; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.surface_set_material(0, mat); return o
class Pile: ## 가구 조각을 모으는 곳
	var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var l := PackedVector2Array(); var c := PackedColorArray(); var t := PackedFloat32Array(); var i := PackedInt32Array()
	func mesh(mat: Material) -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = l; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TANGENT] = t; a[Mesh.ARRAY_INDEX] = i; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.surface_set_material(0, mat); return o

static var _items = null; static var _mats := {} ## 불러온 가구 모양과 재질. 가까이 갔을 때 미리 부르고 멀어지면 놓는다
static var _asked := false
static func files() -> Array: return ["furn.res", "furn_c.webp", "furn_n.webp", "surf_c.webp", "surf_n.webp"].map(func(f): return DIR + f)
static func ask() -> void: ## 문 가까이 가면 뒤에서 미리 읽기 시작한다
	if _asked: return
	_asked = true; for f in files(): ResourceLoader.load_threaded_request(f)
## 방에 처음 들어갈 때 멈칫하지 않게, 시작할 때 재질을 그림 없이 한 번 그려 둔다
static var _shaders := {}
static func shader(k: String) -> Shader:
	if not _shaders.has(k):
		if k == "cut": var c := Shader.new(); c.code = load("res://scripts/furn.gdshader").code.replace("//CUT", "if (c.a < .45) discard;").replace("cull_back", "cull_disabled"); _shaders[k] = c
		else: _shaders[k] = load("res://scripts/%s.gdshader" % k)
	return _shaders[k]
static func _smat(k: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = shader(k); return m
static func warm() -> Array:
	var o := []; var s := Slab.new(); s.quad(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Color.WHITE); o.append([s.mesh(_smat("surf")), null, false])
	for k in ["furn", "cut"]:
		var f := Pile.new(); f.p = s.p; f.n = s.n; f.u = s.u; f.l = s.m2; f.c = s.c; f.t = s.t; f.i = s.i; o.append([f.mesh(_smat(k)), null, false])
	var g := Geo.new(); g.quad(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK, Color.WHITE); o.append([g.mesh(Geo.mat({shading_mode = 0})), null, false]); o.append([g.mesh(Geo.mat({transparency = 1, shading_mode = 0, cull_mode = 0})), null, false]); o.append([_blob(g, s.m2), null, false])
	# 시작하는 거리에 없는 재질(집, 마당, 창, 전광판, 가라앉은 물건 따위)도 미리 그린다. 빠져 있어서 그 거리에 처음 들어설 때 1초 넘게 멈췄다
	var had := {}
	for e in Geo.made: for i in e[0].get_surface_count(): var m = e[0].surface_get_material(i); if m is ShaderMaterial: had[m.shader] = 1
	for m in City._mats.values() + [Wrecks.mat(false)]:
		var k = m.shader if m is ShaderMaterial else str([m.transparency, m.shading_mode, m.cull_mode, m.blend_mode, m.billboard_mode, m.albedo_texture != null, m.emission_enabled, m.emission_texture != null, m.normal_enabled, m.texture_filter, m.specular_mode]) if m is StandardMaterial3D else null
		if k != null and not had.has(k): had[k] = 1; o.append([g.mesh(m), null, true]); o.append([g.mesh(m), true, true])
	o.append([g.mesh(_smat("rock")), true, true])
	for c in [0, 2]: for k in [0, 1]: o.append([g.mesh(Geo.mat({cull_mode = c, shading_mode = k})), null, true])
	for k in [0, 1]: var bm := BoxMesh.new(); bm.material = Geo.mat({shading_mode = k}); o.append([bm, null, true])
	return o
static func _blob(b: Geo, u2: PackedVector2Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = b.p; a[Mesh.ARRAY_NORMAL] = b.n; a[Mesh.ARRAY_TEX_UV] = b.u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = b.c; a[Mesh.ARRAY_INDEX] = b.i; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var m := _smat("blob"); m.render_priority = -1; o.surface_set_material(0, m); return o
static func drop() -> void: _items = null; _mats = {}; _asked = false
static func ready() -> void:
	if _items != null: return
	ask(); var r := files().map(func(f): return ResourceLoader.load_threaded_get(f)); _items = r[0].get_meta("items")
	for e in [["furn", r[1], r[2]], ["cut", r[1], r[2]], ["surf", r[3], r[4]]]:
		var m := _smat(e[0]); m.set_shader_parameter("tex", e[1]); m.set_shader_parameter("tex_n", e[2]); m.set_shader_parameter("pano", City.arr("rooms")); _mats[e[0]] = m

var at: Vector2; var side: Vector2; var axis: Vector2; var fl := 0.0; var yaw := 0.0; var W := 12.0; var D := 11.0; var H := 3.0
var sf := Slab.new(); var fu := Pile.new(); var cu := Pile.new(); var lit := Geo.new(); var gl := Geo.new(); var dr := Geo.new(); var day: StandardMaterial3D; var bl := Geo.new(); var _b2 := PackedVector2Array(); var lamps: Array[Vector4] = []; var lampc := Color("#ffe9cc"); var amb := .5; var pano := 0; var cols := []; var rng := RandomNumberGenerator.new()
var wallc := Color.GRAY; var floorc := Color.GRAY; var ceilc := Color.GRAY; var back_wall := []; var low := []

func _init(p: Dictionary, floor_y: float) -> void: ready(); at = p.at; side = p.side; axis = p.axis; fl = floor_y; yaw = atan2(axis.x, axis.y); rng.seed = hash(p.id)
func w(u: float, v: float) -> Vector2: return at + side * u - axis * v

func block(u: float, v: float, wu: float, wv: float, h: float, y := -1.0, deg := 0.0) -> void:
	var c := w(u, v); var k := City.Col.rect(c.x, c.y, wu, wv, yaw - deg_to_rad(deg), fl + y, fl + h); City._add_col(k); cols.append(k)
## 상자: (u, y, v)는 바닥 가운데
func box(u: float, y: float, v: float, wu: float, h: float, wv: float, col: Color, mat := PLAIN, solid := false, to: Geo = null) -> void:
	var c := w(u, v); var ax := absf(axis.x) > .5; if to == null: to = sf; sf.m = mat
	to.box(c.x, fl + y, c.y, wv if ax else wu, h, wu if ax else wv, col); if solid: block(u, v, wu, wv, y + h)
func glow(u: float, y: float, v: float, wu: float, h: float, wv: float, col: Color) -> void: box(u, y, v, wu, h, wv, col, PLAIN, false, lit)
func glass(u: float, y: float, v: float, wu: float, h: float, wv: float, col := Color(.75, .9, .95, .22)) -> void: box(u, y, v, wu, h, wv, col, PLAIN, false, gl)
## 모서리 둥근 상자(쿠션, 상판): r만큼 깎는다
func soft(u: float, y: float, v: float, wu: float, h: float, wv: float, r: float, col: Color, mat := CLOTH, solid := false) -> void:
	var c := w(u, v); var ax := absf(axis.x) > .5; var hx := (wv if ax else wu) / 2; var hz := (wu if ax else wv) / 2; sf.m = mat; r = minf(r, minf(h / 2, minf(hx, hz))); var rings := []; var b := r * .3
	for e in [[0.0, r * .5], [b, b * .4], [r, 0.0], [h - r, 0.0], [h - b, b * .4], [h, r * .6]]:
		var q := []; var ix: float = hx - e[1]; var iz: float = hz - e[1]; for s in [[1, 1], [-1, 1], [-1, -1], [1, -1]]: for j in 3: var a: float = (j * .5) * PI / 2 + [0.0, PI / 2, PI, PI * 1.5][[[1, 1], [-1, 1], [-1, -1], [1, -1]].find(s)]; q.append(Vector3(c.x + s[0] * (ix - r) + cos(a) * r, fl + y + e[0], c.y + s[1] * (iz - r) + sin(a) * r))
		rings.append(q)
	_loft(rings, col); if solid: block(u, v, wu, wv, y + h)
## 원기둥이나 병처럼 돌려 깎은 것. prof = [[반지름, 높이], …]
func turned(u: float, y: float, v: float, prof: Array, col: Color, mat := PLAIN, seg := 10, to: Geo = null) -> void:
	var c := w(u, v); sf.m = mat; var rings := []
	for e in prof:
		var q := []; for j in seg: var a := TAU * j / seg; q.append(Vector3(c.x + cos(a) * maxf(e[0], .003), fl + y + e[1], c.y + sin(a) * maxf(e[0], .003)))
		rings.append(q)
	_loft(rings, col, to)
func _loft(rings: Array, col: Color, to: Geo = null) -> void:
	if to == null: to = sf
	var k := to.p.size(); to.loft(rings, col); if to == sf: for q in to.p.size() - k: sf.m2.append(Vector2(sf.m, sf.s if sf.s > 0 else SPAN[sf.m]))
## 바닥에 옅은 그림자
func shade(u: float, v: float, wu: float, wv: float, a := .55, y := .012, deg := 0.0) -> void:
	var c := w(u, v); var t := yaw - deg_to_rad(deg); var ex := wu / 2 + .16; var ez := wv / 2 + .16; bl.quad(Vector3(c.x, fl + y, c.y), Vector3(cos(t), 0, -sin(t)) * ex, Vector3(-sin(t), 0, -cos(t)) * ez, Vector3.UP, Color(0, 0, 0, a)); for q in 4: _b2.append(Vector2(maxf(0, 1 - .42 / ex), maxf(0, 1 - .42 / ez)))

## 실물 가구 하나. deg 방향, col 색 바꾸기(a = 0이면 밝기만 남기고 물들임), solid면 막는다. 돌려주는 값은 크기
func put(k: String, u: float, v: float, deg := 0.0, y := 0.0, col := Color.WHITE, s := 1.0, solid := false) -> Vector3:
	var e: Dictionary = _items[k]; var c := w(u, v); var t := yaw - deg_to_rad(deg); var b := Basis(Vector3.UP, t); var bs := b.scaled(Vector3.ONE * s); var o := Vector3(c.x, fl + y, c.y); var P: Pile = cu if k in ["plant1", "plant2", "sofa3", "wine", "books2"] else fu; var n0 := P.p.size(); var sz: Vector3 = (e.hi - e.lo) * s
	P.p.append_array(Transform3D(bs, o) * (e.p as PackedVector3Array)); P.n.append_array(Transform3D(b, Vector3.ZERO) * (e.n as PackedVector3Array)); P.u.append_array(e.u)
	var l := PackedVector2Array(); l.resize(e.p.size()); for q in l.size(): l[q] = Vector2(e.l[q], 0)
	P.l.append_array(l); var cc := PackedColorArray(); cc.resize(e.p.size()); cc.fill(col); P.c.append_array(cc)
	var tt: PackedFloat32Array = (e.t as PackedFloat32Array).duplicate(); var co := cos(t); var si := sin(t); for q in range(0, tt.size(), 4): var x := tt[q]; var z := tt[q + 2]; tt[q] = x * co + z * si; tt[q + 2] = -x * si + z * co
	P.t.append_array(tt); var ii: PackedInt32Array = (e.i as PackedInt32Array).duplicate(); if n0: for q in ii.size(): ii[q] += n0
	P.i.append_array(ii); if y < .05 and sz.y > .12: shade(u, v, sz.x, sz.z, .6, .012, deg)
	if solid: block(u, v, sz.x, sz.z, y + sz.y, -1.0, deg)
	return sz
static func size(k: String) -> Vector3: var e: Dictionary = _items[k]; return e.hi - e.lo

## 그림이 붙은 상자: page 장의 칸 cell(cols x cols)을 네 옆면에, 위는 그 색으로. 납작하면 포스터
func label(page: int, cell: int, cols_: int, u: float, y: float, v: float, wu: float, h: float, wv: float, on := false, span := Vector2.ONE, deg := 0.0, col := Color.WHITE) -> void:
	var c := w(u, v); var t := yaw - deg_to_rad(deg); var X := Vector3(cos(t), 0, -sin(t)); var Z := Vector3(sin(t), 0, cos(t)); var s := 1.0 / cols_; var x0 := (cell % cols_) * s + .004; var y0 := floorf(float(cell) / cols_) * s + .004; var x1 := x0 + s * span.x - .008; var y1 := y0 + s * span.y - .008; var o := Vector3(c.x, fl + y + h / 2, c.y); var mid := Vector2(x0 + .004, y0 + .004)
	for f in [[Z * wv / 2, X * wu / 2, Z, 1], [-Z * wv / 2, -X * wu / 2, -Z, 1], [X * wu / 2, -Z * wv / 2, X, 1], [-X * wu / 2, Z * wv / 2, -X, 1], [Vector3.UP * h / 2, X * wu / 2, Vector3.UP, 0]]:
		if f[3] and f[2] != Z and minf(wu, wv) < .05: continue
		var k := fu.p.size(); var a: Vector3 = f[1]; var b: Vector3 = Vector3.UP * h / 2 if f[3] else -Z * wv / 2; var m: Vector3 = o + f[0]; fu.p.append_array([m - a - b, m + a - b, m + a + b, m - a + b]); var ta: Vector3 = a.normalized()
		fu.u.append_array([Vector2(x0, y1), Vector2(x1, y1), Vector2(x1, y0), Vector2(x0, y0)] if f[3] else [mid, mid, mid, mid]); for q in 4: fu.n.append(f[2]); fu.l.append(Vector2(page, 1 if on else 0)); fu.c.append(col); fu.t.append_array([ta.x, ta.y, ta.z, 1.0])
		fu.i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
func good(cell: int, u: float, y: float, v: float, wu: float, h: float, wv: float, deg := 0.0) -> void: label(GOODS_L, cell, 8, u, y, v, wu, h, wv, false, Vector2.ONE, deg)
## 벽에 붙인 포스터. deg는 보는 쪽
func poster(i: int, u: float, y: float, v: float, wd := .7, h := .95, deg := 90.0) -> void: label(ART_L, i, 4, u, y, v, wd, h, .012, false, Vector2.ONE, deg)

func lamp(u: float, y: float, v: float, s := 1.0) -> void: var c := w(u, v); if lamps.size() < 14: lamps.append(Vector4(c.x, fl + y, c.y, s))

## 빈 방: 바닥, 벽, 천장, 걸레받이, 문. 재질과 색은 look = {w: [재질, 색], f: [재질, 색], c: [재질, 색], low: [재질, 색, 높이]}
func shell(look: Dictionary) -> void:
	var hu := W / 2; var v0 := -1.0; var v1 := D - 1.0; var mv := (v0 + v1) / 2; var c := w(0, mv); var ax := absf(axis.x) > .5; var dx := D if ax else W; var dz := W if ax else D; wallc = Color(look.w[1]); floorc = Color(look.f[1]); ceilc = Color(look.c[1])
	sf.m = look.f[0]; sf.quad(Vector3(c.x, fl, c.y), Vector3(dx / 2, 0, 0), Vector3(0, 0, -dz / 2), Vector3.UP, floorc)
	sf.m = look.c[0]; sf.quad(Vector3(c.x, fl + H, c.y), Vector3(dx / 2, 0, 0), Vector3(0, 0, dz / 2), Vector3.DOWN, ceilc)
	for s in [-1, 1]: box(s * (hu + .1), 0, mv, .2, H, D + .4, wallc, look.w[0], true); box(s * (hu - .015), 0, mv, .03, .12, D, wallc.darkened(.45), PLAIN)
	box(0, 0, v1 + .1, W + .4, H, .2, wallc, look.w[0], true); box(0, 0, v0 - .1, W + .4, H, .2, wallc, look.w[0], true); box(0, 0, v1 - .015, W, .12, .03, wallc.darkened(.45)); for s in [-1, 1]: box(s * (hu / 2 + .5), 0, v0 + .015, hu - 1.0, .12, .03, wallc.darkened(.45))
	if look.has("low"): var L: Array = look.low; for s in [-1, 1]: box(s * (hu - .02), .12, mv, .04, L[2] - .12, D, Color(L[1]), L[0]); box(s * (hu - .03), L[2], mv, .06, .05, D, Color(L[1]).darkened(.25), WOOD if L[0] != TILE else PLAIN)
	if look.has("low"): var L: Array = look.low; box(0, .12, v1 - .02, W, L[2] - .12, .04, Color(L[1]), L[0]); box(0, L[2], v1 - .03, W, .05, .06, Color(L[1]).darkened(.25), WOOD if L[0] != TILE else PLAIN)
## 유리문과 문틀. day는 바깥 밝기 색
func door() -> void:
	box(0, .05, -.985, 1.8, 2.2, .02, Color.WHITE, PLAIN, false, dr); for s in [-1, 1]: box(s * .95, 0, -.96, .1, 2.35, .1, Color("#2c3035"), METAL)
	box(0, 2.25, -.96, 2.0, .1, .1, Color("#2c3035"), METAL); box(0, 0, -.95, .06, 2.25, .07, Color("#2c3035"), METAL); box(0, 0, -.95, 1.8, .16, .06, Color("#2c3035"), METAL); for s in [-1, 1]: box(s * .12, .95, -.9, .03, .32, .05, Color("#c9ccd0"), METAL)
	box(0, .003, -.1, 1.7, .008, 1.1, Color("#5a5650"), CLOTH); glow(0, 2.45, -.94, .5, .16, .04, Color(.3, 1.9, .7))
## 천장의 긴 형광등
func tube(u: float, v: float, ln := 1.2, s := 1.0, along := true) -> void: box(u, H - .07, v, .28 if along else ln, .07, ln if along else .28, Color("#e8e8e4")); glow(u, H - .085, v, .22 if along else ln - .06, .02, ln - .06 if along else .22, Color(1.9, 1.9, 1.85) * minf(1.2, s + .3)); lamp(u, H - .3, v, s)
## 매단 등
func hang(k: String, u: float, v: float, s := 1.0, drop := 0.0, scale := 1.0) -> void:
	put(k, u, v, 0, H - drop, Color.WHITE, scale); var h := size(k).y * scale; if drop > 0: box(u, H - drop, v, .015, drop, .015, Color("#15161a"))
	glow(u, H - drop - h + .1, v, .1, .1, .1, Color(2.6, 2.0, 1.2)); lamp(u, H - drop - h + .02, v, s)

func build(parent: Node3D) -> void:
	var c := w(0, D / 2 - 1.0); var ax := absf(axis.x) > .5; var L := lamps.duplicate(); while L.size() < 14: L.append(Vector4.ZERO)
	var lin := func(q: Color) -> Vector3: var e := q.srgb_to_linear(); return Vector3(e.r, e.g, e.b)
	for e in [["surf", sf], ["furn", fu], ["cut", cu]]:
		if e[1].p.is_empty(): continue
		var m: ShaderMaterial = _mats[e[0]].duplicate(); m.set_shader_parameter("rc", Vector3(c.x, fl, c.y)); m.set_shader_parameter("rh", Vector3((D if ax else W) / 2, H, (W if ax else D) / 2)); m.set_shader_parameter("lamps", PackedVector4Array(L)); m.set_shader_parameter("lamp_n", lamps.size()); m.set_shader_parameter("lamp_c", lin.call(lampc)); m.set_shader_parameter("wall_c", lin.call(wallc)); m.set_shader_parameter("floor_c", lin.call(floorc)); m.set_shader_parameter("ceil_c", lin.call(ceilc)); m.set_shader_parameter("amb", amb); m.set_shader_parameter("pano_l", float(pano))
		_mesh(parent, e[1].mesh(m))
	if dr.p.size(): day = Geo.mat({shading_mode = 0}); _mesh(parent, dr.mesh(day))
	if lit.p.size(): _mesh(parent, lit.mesh(Geo.mat({shading_mode = 0})))
	if gl.p.size(): _mesh(parent, gl.mesh(Geo.mat({transparency = 1, shading_mode = 0, cull_mode = 0})))
	if bl.p.size(): _mesh(parent, _blob(bl, _b2))
func _mesh(parent: Node3D, m: Mesh) -> void: var i := MeshInstance3D.new(); i.mesh = m; i.cast_shadow = 0; parent.add_child(i)

# ---------- 자주 쓰는 묶음 ----------
static func facing(u: float, v: float, tu: float, tv: float) -> float: return rad_to_deg(atan2(tu - u, v - tv)) ## (u, v)에서 (tu, tv)를 보는 방향
## 술병 하나: 어깨가 있는 병과 상표 띠
func bottle(u: float, y: float, v: float, h: float, col: Color, tag: Color) -> void:
	var r := h * .15; turned(u, y, v, [[r * .8, 0.0], [r, .012], [r, h * .55], [r * .42, h * .72], [r * .36, h * .97], [r * .1, h]], col, GLOSS, 8); turned(u, y, v, [[r * 1.03, h * .14], [r * 1.03, h * .44]], tag, PLAIN, 8)
func bottles(u0: float, u1: float, y: float, v: float, along_v := false) -> void:
	var x := u0
	while x < u1:
		var h := rng.randf_range(.24, .33); var c := Color(["#4a2410", "#17351f", "#8a5a14", "#8fa4a8", "#3a0f12", "#c8c4b0", "#1f2a3a"][rng.randi() % 7]); var t := Color(["#e8dcc0", "#d8b04a", "#f2f0ea", "#8a1f1c", "#1f3a2c"][rng.randi() % 5]); var j := rng.randf_range(-.02, .02); if rng.randf() < .93: bottle(v if along_v else x, y, x if along_v else v + j, h, c, t)
		x += rng.randf_range(.1, .13)
## 물건이 가득한 진열 선반. ln 길이(v 방향), two면 양쪽
func gondola(u: float, v: float, ln: float, two := true, levels := 4, h := 1.7, top := "#1f8f86") -> void:
	var dp := .84 if two else .46; box(u, 0, v, dp, .14, ln, Color("#d8d6d0"), PLAIN, true); block(u, v, dp, ln, h); box(u + (0.0 if two else dp / 2 - .02), .14, v, .04, h - .14, ln, Color("#e4e2dc"), PLAIN); for e in [-1, 1]: box(u, .14, v + e * (ln / 2 - .02), dp if two else dp, h - .14, .03, Color("#dcdad4"), PLAIN)
	box(u, h, v, dp + .02, .05, ln + .02, Color(top), PLAIN); shade(u, v, dp, ln); if two: poster(rng.randi() % 5, u, .45, v - ln / 2 - .012, .62, .85, 0)
	var gap := (h - .2) / levels
	for lv in levels:
		var y := .16 + lv * gap; if lv: box(u, y - .03, v, dp - .02, .025, ln - .04, Color("#eceae4"), METAL if false else PLAIN)
		for s in ([-1, 1] if two else [-1]):
			box(u + s * (dp / 2 - .005), y - .045, v, .012, .045, ln - .06, Color("#f6e27a") if lv % 2 else Color("#f2f0ea")); var x := v - ln / 2 + .08; var end := v + ln / 2 - .06
			while x < end - .1:
				var cell := rng.randi() % 48; var gw := rng.randf_range(.1, .19); var gh := minf(rng.randf_range(.15, .32), gap - .07); var can := gw < .125
				for m in rng.randi_range(2, 4): if x + gw < end: good(cell, u + s * (dp / 2 - .13), y - .005, x + gw / 2, gw - .008, gh * (.62 if can else 1.0), .1 if can else .17, s * 90.0); x += gw
				x += .015
## 유리문 냉장고 줄 (벽 u에 붙여 방 안을 본다). s = 1이면 +u 벽
func fridge(s: float, v: float, n: int) -> void:
	var u := s * (W / 2 - .36); block(u, v + (n - 1) * .5, .72, n * 1.0, 2.2); shade(u, v + (n - 1) * .5, .72, n)
	for q in n:
		var z := v + q; box(u, 0, z, .7, .22, .99, Color("#2a2e33")); box(u, 2.02, z, .7, .24, .99, Color("#2a2e33")); box(u + s * .32, .2, z, .04, 1.85, .99, Color("#dfe6e8")); for e in [-1, 1]: box(u, .2, z + e * .48, .7, 1.84, .03, Color("#2a2e33"))
		glow(u - s * .27, 1.98, z, .05, .03, .9, Color(1.7, 1.9, 2.0)); glow(u + s * .29, .24, z, .01, 1.76, .9, Color(.62, .72, .76))
		for lv in 5:
			box(u, .23 + lv * .35, z, .56, .015, .92, Color("#cfd6d8"), METAL); var cell := rng.randi() % 48
			for m in 8:
				if m % 3 == 0: cell = [21, 22, 29, 34, 36, 37, 38, 43, 44, 5, 13, 35][rng.randi() % 12]
				good(cell, u - s * .17, .245 + lv * .35, z - .4 + m * .115, .085, .23, .085, -s * 90.0)
		glass(u - s * .345, .24, z, .012, 1.78, .9, Color(.75, .9, .95, .13)); box(u - s * .37, .8, z + .38, .03, .7, .03, Color("#c9ccd0"), METAL)
## 계산대나 바: 앞판, 상판, 발판. 앞이 문 쪽
func counter(u: float, v: float, wu: float, wv: float, h: float, body: Color, bm: int, top: Color, tm: int, over := .08) -> void:
	box(u, .08, v, wu, h - .08, wv, body, bm, false); block(u, v, wu, wv, h); box(u, 0, v, wu - .08, .1, wv - .1, Color("#17181a")); box(u, h, v, wu + over * 2, .05, wv + over * 2, top, tm); shade(u, v, wu, wv, .7)
	var n := maxi(1, roundi(wu / .95)); for q in n + 1: box(u - wu / 2 + wu * q / n, .12, v - wv / 2 - .008, .05, h - .16, .02, body.darkened(.3), bm)
## 칸막이 자리: 등받이 의자 둘과 탁자 (벽 쪽 u)
func booth(u: float, v: float, col: Color, table: Color, p: Dictionary) -> void:
	for s in [-1, 1]:
		box(u, 0, v + s * .76, 1.12, .3, .5, Color("#2a1c14"), WOOD); soft(u, .3, v + s * .74, 1.12, .17, .54, .05, col, LEATHER); block(u, v + s * .84, 1.12, .7, .47); box(u, 0, v + s * 1.05, 1.16, 1.12, .07, Color("#3a261a"), WOOD); for q in 3: soft(u - .37 + q * .37, .48, v + s * .97, .36, .58, .1, .05, col, LEATHER)
		seat(p, u + .1, v + s * .72, u + .1, v, .5)
	turned(u, 0, v, [[.26, 0.0], [.26, .02], [.05, .06], [.045, .7]], Color("#2c2e31"), METAL, 10); soft(u, .71, v, .98, .045, .72, .02, table, WOOD, false); block(u, v, .9, .66, .75); shade(u, v, 1.1, 1.9, .5)
func seat(p: Dictionary, u: float, v: float, tu: float, tv: float, h: float) -> void: var a := w(u, v); var b := w(tu, tv); p.seats.append([a, atan2(b.x - a.x, b.y - a.y), h])
## 탁자와 둘레 의자 n개
func dine(p: Dictionary, table: String, chair: String, u: float, v: float, n := 2, r := .72, start := 90.0, ts := 1.0, sit := .47) -> void:
	put(table, u, v, 0, 0, Color.WHITE, ts, true); for q in n: var a := deg_to_rad(start + 360.0 * q / n); var cu := u + sin(a) * r; var cv := v - cos(a) * r; put(chair, cu, cv, facing(cu, cv, u, v)); seat(p, cu, cv, u, v, sit)
## 옷걸이에 걸린 옷 한 벌 (deg 방향으로 얇다)
func shirt(u: float, y: float, v: float, deg: float, col: Color, long := false) -> void:
	var c := w(u, v); var t := yaw - deg_to_rad(deg); var X := Vector3(cos(t), 0, -sin(t)); var Z := Vector3(sin(t), 0, cos(t)); var o := Vector3(c.x, fl + y, c.y); sf.m = CLOTH; var hem := -1.05 if long else -.72; var L := [[.06, 0.0], [.2, -.05], [.21, hem]]; var S := [[.2, -.05], [.29, -.34 if not long else -.6], [.215, -.37 if not long else -.63], [.2, -.2]]; var uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for z in [1.0, -1.0]:
		var P := func(e: Array, sx: float, dz: float) -> Vector3: return o + X * e[0] * sx + Vector3.UP * e[1] + Z * z * dz
		for sx in [1.0, -1.0]:
			var q := [P.call([0.0, L[0][1] - .03], sx, .03), P.call([0.0, hem], sx, .045), P.call(L[2], sx, .025), P.call(L[1], sx, .012)]; if sx * z > 0: sf.face(q[0], q[1], q[2], q[3], col, uv)
			else: sf.face(q[3], q[2], q[1], q[0], col, uv)
			q = [P.call(S[0], sx, .02), P.call(S[3], sx, .03), P.call(S[2], sx, .02), P.call(S[1], sx, .02)]; if sx * z > 0: sf.face(q[0], q[1], q[2], q[3], col.darkened(.08), uv)
			else: sf.face(q[3], q[2], q[1], q[0], col.darkened(.08), uv)
	box(u, y - .01, v, .012, .1, .012, Color("#c9ccd0"), METAL)
## 책꽂이: 물건 그림 장의 책등을 층마다 꽂는다
func books(u: float, v: float, deg: float, wd: float, h: float, levels: int, col := Color("#4a2f1e")) -> void:
	var a := deg_to_rad(deg); var side_on := absf(sin(a)) > .5; var wu := .34 if side_on else wd; var wv := wd if side_on else .34; var fu_ := sin(a); var fv := -cos(a); block(u, v, wu, wv, h); shade(u, v, wu, wv)
	box(u - fu_ * .15, 0, v - fv * .15, .03 if side_on else wd, h, wd if side_on else .03, col.darkened(.3), WOOD); for s in [-1, 1]: box(u + (0.0 if side_on else s * (wd / 2 - .02)), 0, v + (s * (wd / 2 - .02) if side_on else 0.0), .34 if side_on else .04, h, .04 if side_on else .34, col, WOOD)
	var gap := (h - .1) / levels; for lv in levels + 1: box(u, .06 + lv * gap - .03, v, wu, .03, wv, col, WOOD)
	for lv in levels:
		var x := -wd / 2 + .04; while x < wd / 2 - .3: var ln := minf(rng.randf_range(.5, .8), wd / 2 - .05 - x); var bh := minf(gap - .06, .27); label(GOODS_L, 48 + rng.randi() % 16, 8, u + (.02 * fu_ if side_on else x + ln / 2), .06 + lv * gap, v + (x + ln / 2 if side_on else .02 * fv), ln, bh, .2, false, Vector2.ONE, deg); x += ln + (.02 if rng.randf() < .7 else .16)
