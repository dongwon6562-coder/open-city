class_name Skyline
extends Node3D
## 조각을 부르지 않은 먼 곳의 건물: 한 채에 상자 한두 개. 높이 날 때 도시와 마을이 끝까지 이어져 보이게 한다.
## 조각이 나타난 칸은 그림(mask) 한 점으로 알려 주고, far.gdshaderinc가 그 칸의 상자를 숨긴다. 크기와 색은 builder.gd가 같은 씨앗으로 짓는 것과 맞춘다

const N := 68 ## 섬 전체를 덮는 조각 칸 수
const CELL := 1250.0
const TILE := ["#8a5a46", "#9c6a52", "#7a4a3a", "#a87a60", "#b5694f", "#8f6550", "#c49a7c"]
var mat: ShaderMaterial; var _img: Image; var _tex: ImageTexture; var _o: Vector2i; var _dirty := true; var count := 0; var tall := PackedVector3Array() ## 높은 건물의 자리와 꼭대기

func build(near: Material) -> void:
	_o = World.chunk_of(World.X0, World.Z0); _img = Image.create_empty(N, N, false, Image.FORMAT_R8); _tex = ImageTexture.create_from_image(_img)
	mat = ShaderMaterial.new(); mat.shader = load("res://scripts/skyline.gdshader"); mat.set_shader_parameter("mask", _tex); mat.set_shader_parameter("area", Vector4(_o.x * World.CH - World.R, _o.y * World.CH - World.R, N * World.CH, 0)); mat.set_shader_parameter("night", near.get_shader_parameter("night"))
	var cells := {}; var g := RandomNumberGenerator.new(); var d := RandomNumberGenerator.new()
	for j in World.lots.size():
		var l: Array = World.lots[j]; var k := Vector2i(floori((float(l[0]) - World.X0) / CELL), floori((float(l[1]) - World.Z0) / CELL))
		if not cells.has(k): cells[k] = []
		_lot(cells[k], j, l, g, d)
	var box := BoxMesh.new(); box.size = Vector3.ONE
	for k: Vector2i in cells:
		var a: Array = cells[k]; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = box; m.instance_count = a.size(); var ab := AABB((a[0][0] as Transform3D).origin, Vector3.ZERO); count += a.size()
		for i in a.size(): m.set_instance_transform(i, a[i][0]); m.set_instance_color(i, a[i][1]); ab = ab.expand((a[i][0] as Transform3D).origin)
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.material_override = mat; n.custom_aabb = ab.grow(110); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func _lot(out: Array, j: int, l: Array, g: RandomNumberGenerator, d: RandomNumberGenerator) -> void:
	g.seed = j * 131 + 17; d.seed = j * 131 + 22; var w: float = l[3]; var e: float = l[4]; var h := 9.0; var c := Color.WHITE; var a := .5
	match String(l[5]):
		"tower":
			var x: float = l[0]; var z: float = l[1]; var k := maxf(1 - Vector2(x - 60, z - 300).length() / 420, 1 - Vector2(x - 20, z + 90).length() / 400); var q := g.randf(); var q1 := g.randf(); h = 24 + maxf(k, 0) * 62 + g.randf() * 26
			if posmod(j, 13) == 5 and k > .25 and minf(w, e) > 16: h = 118 + g.randf() * 62
			var L: Array = ["#a8c9cf", "#8fb0bf", "#c0d3cf", "#9fb7a9"] if q < .3 else ["#c98f74", "#b9785e", "#d6a98a"] if q >= .86 else ["#e8d9bd", "#d9cfc2", "#c9b49a", "#e6e0d6"]; c = Color(String(L[posmod(g.randi(), L.size())])); if q >= .86: c = c.lerp(Color(c.v, c.v, c.v), .55)
			if h > 40: tall.append(Vector3(x, float(l[6]) + h, z))
			if q < .3: a = .2; w -= 2.5 + q1 * 2.5; e -= 2.5 + q1 * 2.5
			else: _put(out, l, w * .8, e * .8, h, c, a); w *= .93; e *= .93; h *= .70 if h <= 62 else .55 if h <= 100 else .42
		"mid": h = 3.7 + 3.25 * (4 + posmod(g.randi(), 4)); c = Color(["#d6a98a", "#c98f74", "#b5694f", "#a85f4a", "#d9b48f", "#c27a5c"][posmod(j, 6)]).lerp(Color(.7, .7, .7), .5)
		"old": h = 3.7 + 3.25 * (2 + posmod(g.randi(), 4)); c = Color(["#bd8468", "#a8705c", "#e2c49a", "#d99b76", "#b5694f", "#c98f74"][posmod(g.randi(), 6)]); c = c.lerp(Color(c.v, c.v, c.v), .55)
		"row": c = Color(String(TILE[posmod(j * 3 + posmod(d.randi(), 2), 7)])); c = c.lerp(Color(c.v, c.v, c.v), .55); h = 9.75 + posmod(hash(l[8]), 2) * 3.25 + posmod(d.randi(), 3) * .35
		"beach": h = 3.7 + 3.25 * (1 + posmod(g.randi(), 3)); c = Color(["#f0c9b0", "#cfe3dd", "#f3e3b4", "#e8b8a8", "#bcd6e2", "#f4efe2"][posmod(g.randi(), 6)])
		"sub": h = 6.9 if g.randf() < .55 else 4.2; w = 10.6; e = minf(e, 10.0); c = Color(["#ece8de", "#d6dad9", "#ddd4bf", "#c2c9ba", "#e6dcd2", "#b9c1c7"][posmod(j, 6)]); a = .6
		_: h = 9.5; c = Color(["#a59a94", "#7d7a78", "#9aa4a8"][posmod(j, 3)]); a = .8; if posmod(j, 7) in [2, 5, 6]: h = 4.0; w *= .6; e *= .6
	_put(out, l, w, e, h, c, a)

func _put(out: Array, l: Array, w: float, d: float, h: float, c: Color, a: float) -> void:
	c.a = a; var y: float = l[6]; out.append([Transform3D(Basis(Vector3.UP, float(l[2])) * Basis.from_scale(Vector3(w, h + 6.0, d)), Vector3(float(l[0]), y + h / 2 - 3.0, float(l[1]))), c])

func mark() -> void: _dirty = true
## 나타난 조각 칸을 그림에 적는다
func sync(live: Dictionary) -> void:
	if not _dirty: return
	_dirty = false; _img.fill(Color.BLACK)
	for k: Vector2i in live: var e: Dictionary = live[k]; var v := k - _o; if (e.full or e.lite) and v.x >= 0 and v.y >= 0 and v.x < N and v.y < N: _img.set_pixelv(v, Color.WHITE)
	_tex.update(_img)
