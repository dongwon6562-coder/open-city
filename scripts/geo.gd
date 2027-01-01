class_name Geo
## 코드로 메시를 만드는 도구. 외부 3D 모델 없이 모든 모양을 여기서 만든다.

var p := PackedVector3Array()
var n := PackedVector3Array()
var u := PackedVector2Array()
var c := PackedColorArray()
var i := PackedInt32Array()
var t := PackedFloat32Array() ## 접선 (노멀맵용)

## o 중심, a 가로 반벡터, b 세로 반벡터, uv = (u0, v0, u1, v1), v는 아래에서 위로
func quad(o: Vector3, a: Vector3, b: Vector3, nor: Vector3, col: Color, uv := Vector4(0, 0, 1, 1)) -> void:
	var k := p.size()
	p.append(o - a - b); p.append(o + a - b); p.append(o + a + b); p.append(o - a + b)
	u.append(Vector2(uv.x, 1 - uv.y)); u.append(Vector2(uv.z, 1 - uv.y)); u.append(Vector2(uv.z, 1 - uv.w)); u.append(Vector2(uv.x, 1 - uv.w))
	var ta := a.normalized()
	for _q in 4:
		n.append(nor); c.append(col); t.append_array([ta.x, ta.y, ta.z, 1.0])
	for q: int in [0, 2, 1, 0, 3, 2]: i.append(k + q)

## 바닥이 y인 상자. tw, th: 텍스처 한 장이 덮는 미터
func box(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, tw := 0.0, th := 0.0, uo := 0.0, vo := 0.0, top := true) -> void:
	var cy := y + h / 2
	var uw := Vector4(uo, vo, uo + w / tw, vo + h / th) if tw > 0 else Vector4(0, 0, 1, 1)
	var ud := Vector4(uo, vo, uo + d / tw, vo + h / th) if tw > 0 else Vector4(0, 0, 1, 1)
	var up := Vector3(0, h / 2, 0)
	quad(Vector3(x, cy, z + d / 2), Vector3(w / 2, 0, 0), up, Vector3.BACK, col, uw)
	quad(Vector3(x, cy, z - d / 2), Vector3(-w / 2, 0, 0), up, Vector3.FORWARD, col, uw)
	quad(Vector3(x + w / 2, cy, z), Vector3(0, 0, -d / 2), up, Vector3.RIGHT, col, ud)
	quad(Vector3(x - w / 2, cy, z), Vector3(0, 0, d / 2), up, Vector3.LEFT, col, ud)
	if top: flat(x, y + h, z, w, d, col, tw)

func flat(x: float, y: float, z: float, w: float, d: float, col: Color, tw := 0.0) -> void:
	quad(Vector3(x, y, z), Vector3(w / 2, 0, 0), Vector3(0, 0, -d / 2), Vector3.UP, col, Vector4(x / tw, -z / tw, (x + w) / tw, (d - z) / tw) if tw > 0 else Vector4(0, 0, 1, 1))

func tri(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
	var nor := (b - a).cross(d - a).normalized()
	for v in [a, d, b]:
		i.append(p.size()); p.append(v); n.append(nor); u.append(Vector2.ZERO); c.append(col); t.append_array([1.0, 0.0, 0.0, 1.0])

## 네 귀퉁이가 제각각인 면. a, b, d, e는 바깥에서 볼 때 반시계, uv는 귀퉁이마다
func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, uv: Array) -> void:
	var k := p.size(); var nor := (b - a).cross(e - a).normalized(); var ta := (b - a).normalized(); var q := [a, b, d, e]
	for j in 4: p.append(q[j]); n.append(nor); u.append(uv[j]); c.append(col); t.append_array([ta.x, ta.y, ta.z, 1.0])
	i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])

## 단면 고리들을 이어 매끈한 껍질을 만든다. 각 고리는 같은 개수의 점 (바깥에서 볼 때 반시계)
func loft(rings: Array, col: Color, cap := true) -> void:
	var m: int = rings[0].size()
	# 고리 순서가 반대면 안팎이 뒤집히므로 바로잡는다
	var out := 0.0
	for r in rings.size() - 1:
		var ctr := Vector3.ZERO
		for v: Vector3 in rings[r]: ctr += v / m
		for q in m: out += ((rings[r][posmod(q + 1, m)] as Vector3) - (rings[r][q] as Vector3)).cross((rings[r + 1][q] as Vector3) - (rings[r][q] as Vector3)).dot((rings[r][q] as Vector3) - ctr)
	if out < 0: rings = rings.duplicate(); rings.reverse()
	var k0 := p.size()
	var nn := PackedVector3Array(); nn.resize(rings.size() * m)
	for r in rings.size() - 1:
		for q in m:
			var q2 := posmod(q + 1, m)
			var f: Vector3 = ((rings[r][q2] as Vector3) - (rings[r][q] as Vector3)).cross((rings[r + 1][q] as Vector3) - (rings[r][q] as Vector3)) + ((rings[r + 1][q] as Vector3) - (rings[r + 1][q2] as Vector3)).cross((rings[r][q2] as Vector3) - (rings[r + 1][q2] as Vector3))
			for e in [r * m + q, r * m + q2, (r + 1) * m + q, (r + 1) * m + q2]: nn[e] += f
			i.append_array([k0 + r * m + q, k0 + (r + 1) * m + q, k0 + r * m + q2, k0 + r * m + q2, k0 + (r + 1) * m + q, k0 + (r + 1) * m + q2])
	for r in rings.size():
		for q in m:
			p.append(rings[r][q]); n.append(nn[r * m + q].normalized()); u.append(Vector2.ZERO); c.append(col); t.append_array([1.0, 0.0, 0.0, 1.0])
	if cap:
		for e: int in [0, rings.size() - 1]:
			var ctr := Vector3.ZERO
			for v: Vector3 in rings[e]: ctr += v
			ctr /= m
			for q in m:
				var a: Vector3 = rings[e][q]
				var b: Vector3 = rings[e][posmod(q + 1, m)]
				if e == 0: tri(ctr, b, a, col)
				else: tri(ctr, a, b, col)

## y축을 따라 쌓는 둥근 사각 단면. prof 항목: [y, 반폭x, 반폭z, 중심x, 중심z]
func body(prof: Array, col: Color, power := 2.6, seg := 12, smooth := 1) -> void:
	if smooth > 1: prof = spline(prof, smooth)
	var rings := []
	for r: Array in prof:
		var ring := PackedVector3Array()
		for q in seg:
			var a := TAU * q / seg
			var cx := cos(a); var sz := sin(a)
			ring.append(Vector3((float(r[3]) if r.size() > 3 else 0.0) + signf(cx) * pow(absf(cx), 2 / power) * float(r[1]), r[0], (float(r[4]) if r.size() > 4 else 0.0) - signf(sz) * pow(absf(sz), 2 / power) * float(r[2])))
		rings.append(ring)
	loft(rings, col)

## 단면 값들을 부드럽게 이어 중간 단면을 채운다 (Catmull-Rom)
static func spline(prof: Array, k: int) -> Array:
	var o := []
	for q in prof.size() - 1:
		var a: Array = prof[maxi(q - 1, 0)]; var b: Array = prof[q]; var d: Array = prof[q + 1]; var e: Array = prof[mini(q + 2, prof.size() - 1)]
		for j in k:
			var f := float(j) / k; var r := []
			for m in 5:
				var g := func(v: Array) -> float: return v[m] if v.size() > m else 0.0
				r.append(cubic_interpolate(g.call(b), g.call(d), g.call(a), g.call(e), f) if m else lerpf(b[0], d[0], f))
			for m in [1, 2]: r[m] = maxf(r[m], .004)
			o.append(r)
	var l: Array = prof[-1].duplicate()
	while l.size() < 5: l.append(0.0)
	o.append(l); return o

## 네 점을 잇는 휜 면 (유리창 등). 점은 바깥에서 볼 때 반시계
func patch(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	tri(a, b, d, col); tri(a, d, e, col)

func ball(o: Vector3, r: Vector3, col: Color, seg := 10) -> void:
	var pf := []
	for q in 7: var an := -PI / 2 + PI * q / 6; pf.append([o.y + sin(an) * r.y, maxf(.001, cos(an) * r.x), maxf(.001, cos(an) * r.z), o.x, o.z])
	body(pf, col, 2, seg)

func disc(o: Vector3, r: float, side: float, col: Color, seg := 14, from := 0.0, to := TAU) -> void:
	for q in seg:
		var a := lerpf(from, to, float(q) / seg); var b := lerpf(from, to, float(q + 1) / seg)
		var va := o + Vector3(0, sin(a) * r, cos(a) * r); var vb := o + Vector3(0, sin(b) * r, cos(b) * r)
		if side > 0: tri(o, vb, va, col)
		else: tri(o, va, vb, col)

func mesh(mat: Material = null) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
	if t.size() == p.size() * 4: a[Mesh.ARRAY_TANGENT] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat: m.surface_set_material(0, mat)
	return m

## 모양이 err 미터까지 달라져도 되는 만큼 삼각형을 줄인 그물. keep이 있으면 앞의 그만큼의 면만 남긴다
static func coarse(m: ArrayMesh, err: float, keep := 99) -> ArrayMesh:
	var o := ArrayMesh.new()
	for s in mini(keep, m.get_surface_count()):
		var a := m.surface_get_arrays(s); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(25, 60, [])
		for q in im.get_surface_lod_count(0): if im.get_surface_lod_size(0, q) <= err: a[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, q)
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); o.surface_set_material(s, m.surface_get_material(s))
	return o

static func mat(o := {}) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	for k in o: m.set(k, o[k])
	return m

static var made = [] ## 첫 화면에서 미리 한 번 그려 둘 것들 [모양, 색 사용, 그림자]. 준비가 끝나면 null
## 차, 사람, 먼지처럼 자리가 늘 바뀌는 그림의 "보이는 범위". 내 둘레를 따라다닌다. 예전에는 도시 한가운데에 멈춰 있어 시골에서 도시를 등지면 내 차가 사라졌다
const ALL := AABB(Vector3(-6500, -120, -9300), Vector3(13000, 760, 13000)) ## 섬 전체와 둘레 바다. 늘 움직이는 여럿 묶음의 보이는 범위
static var _box := AABB(Vector3(-600, -120, -600), Vector3(1200, 500, 1200)); static var _near: Array[WeakRef] = []
static func follow(p: Vector3) -> void:
	if (p - _box.get_center()).abs()[(p - _box.get_center()).abs().max_axis_index()] < 150: return
	var b := AABB(p.snappedf(1.0) - Vector3(600, 250, 600), Vector3(1200, 500, 1200)); var keep_: Array[WeakRef] = []
	for w in _near: var m: MultiMesh = w.get_ref(); if m and m.custom_aabb == _box: m.custom_aabb = b; keep_.append(w)
	_near = keep_; _box = b
static func multi(parent: Node, me: Mesh, count: int, colors := false, shadow := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = me
	mm.instance_count = count
	mm.custom_aabb = _box
	if OS.get_thread_caller_id() == OS.get_main_thread_id(): _near.append(weakref(mm))
	var ins := MultiMeshInstance3D.new()
	ins.multimesh = mm
	ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ins)
	if OS.get_thread_caller_id() == OS.get_main_thread_id() and made is Array: made.append([me, colors, shadow])
	return mm
