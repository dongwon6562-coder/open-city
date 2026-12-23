class_name Geo
## 코드로 메시를 만드는 도구. 외부 3D 모델 없이 모든 모양을 여기서 만든다.

var p := PackedVector3Array()
var n := PackedVector3Array()
var u := PackedVector2Array()
var c := PackedColorArray()
var i := PackedInt32Array()

## o 중심, a 가로 반벡터, b 세로 반벡터, uv = (u0, v0, u1, v1), v는 아래에서 위로
func quad(o: Vector3, a: Vector3, b: Vector3, nor: Vector3, col: Color, uv := Vector4(0, 0, 1, 1)) -> void:
	var k := p.size()
	p.append(o - a - b); p.append(o + a - b); p.append(o + a + b); p.append(o - a + b)
	u.append(Vector2(uv.x, 1 - uv.y)); u.append(Vector2(uv.z, 1 - uv.y)); u.append(Vector2(uv.z, 1 - uv.w)); u.append(Vector2(uv.x, 1 - uv.w))
	for _q in 4:
		n.append(nor); c.append(col)
	for q in [0, 2, 1, 0, 3, 2]: i.append(k + q)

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
		i.append(p.size()); p.append(v); n.append(nor); u.append(Vector2.ZERO); c.append(col)

## 단면 고리들을 이어 매끈한 껍질을 만든다. 각 고리는 같은 개수의 점 (바깥에서 볼 때 반시계)
func loft(rings: Array, col: Color, cap := true) -> void:
	var m: int = rings[0].size()
	var k0 := p.size()
	var nn := PackedVector3Array(); nn.resize(rings.size() * m)
	for r in rings.size() - 1:
		for q in m:
			var q2 := (q + 1) % m
			var f: Vector3 = (rings[r][q2] - rings[r][q]).cross(rings[r + 1][q] - rings[r][q]) + (rings[r + 1][q] - rings[r + 1][q2]).cross(rings[r][q2] - rings[r + 1][q2])
			for e in [r * m + q, r * m + q2, (r + 1) * m + q, (r + 1) * m + q2]: nn[e] += f
			i.append_array([k0 + r * m + q, k0 + (r + 1) * m + q, k0 + r * m + q2, k0 + r * m + q2, k0 + (r + 1) * m + q, k0 + (r + 1) * m + q2])
	for r in rings.size():
		for q in m:
			p.append(rings[r][q]); n.append(nn[r * m + q].normalized()); u.append(Vector2.ZERO); c.append(col)
	if cap:
		for e in [0, rings.size() - 1]:
			var ctr := Vector3.ZERO
			for v in rings[e]: ctr += v
			ctr /= m
			for q in m:
				var a: Vector3 = rings[e][q]
				var b: Vector3 = rings[e][(q + 1) % m]
				if e == 0: tri(ctr, b, a, col)
				else: tri(ctr, a, b, col)

## y축을 따라 쌓는 둥근 사각 단면. prof 항목: [y, 반폭x, 반폭z, 중심x, 중심z]
func body(prof: Array, col: Color, power := 2.6, seg := 12) -> void:
	var rings := []
	for r in prof:
		var ring := PackedVector3Array()
		for q in seg:
			var a := TAU * q / seg
			var cx := cos(a); var sz := sin(a)
			ring.append(Vector3((r[3] if r.size() > 3 else 0.0) + signf(cx) * pow(absf(cx), 2 / power) * r[1], r[0], (r[4] if r.size() > 4 else 0.0) - signf(sz) * pow(absf(sz), 2 / power) * r[2]))
		rings.append(ring)
	loft(rings, col)

func disc(o: Vector3, r: float, side: float, col: Color, seg := 14, from := 0.0, to := TAU) -> void:
	for q in seg:
		var a := lerpf(from, to, float(q) / seg); var b := lerpf(from, to, float(q + 1) / seg)
		var va := o + Vector3(0, sin(a) * r, cos(a) * r); var vb := o + Vector3(0, sin(b) * r, cos(b) * r)
		if side > 0: tri(o, vb, va, col)
		else: tri(o, va, vb, col)

func mesh(mat: Material = null) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat: m.surface_set_material(0, mat)
	return m

static func mat(o := {}) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	for k in o: m.set(k, o[k])
	return m

static func multi(parent: Node, me: Mesh, count: int, colors := false, shadow := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = me
	mm.instance_count = count
	mm.custom_aabb = AABB(Vector3(-600, -20, -600), Vector3(1200, 200, 1200))
	var ins := MultiMeshInstance3D.new()
	ins.multimesh = mm
	ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ins)
	return mm
