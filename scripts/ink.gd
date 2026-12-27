class_name Ink extends Control
## 화면 위 그림(버튼, 작은 지도, 별)의 붓. 엔진의 draw_circle, draw_arc, draw_polyline, 둥근 상자는 부를 때마다 그래픽 메모리를 새로 만들고 버려서
## 매 화면 수십 번이면 느리다. 여기서는 미리 만든 그림 몇 장을 늘려 붙이고 네모 조각으로만 그린다. 끝은 똑같이 부드럽다

const R0 := 126.0 ## 256칸 그림 속 동그라미의 반지름
var _dot: Texture2D; var _rings := {}; var _edge := {}

static func _grad(size: Vector2i, off: PackedFloat32Array, al: PackedFloat32Array, round_: bool, mips: bool) -> Texture2D:
	var g := Gradient.new(); var c := PackedColorArray(); for a in al: c.append(Color(1, 1, 1, a))
	g.offsets = off; g.colors = c; var t := GradientTexture2D.new(); t.width = size.x; t.height = size.y; t.gradient = g; t.fill_from = Vector2(.5, .5) if round_ else Vector2(0, 0); t.fill_to = Vector2(1, .5) if round_ else Vector2(0, 1)
	if round_: t.fill = GradientTexture2D.FILL_RADIAL
	var im := t.get_image(); if mips: im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
func _dot_() -> Texture2D:
	if not _dot: texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _dot = _grad(Vector2i(256, 256), [0, (R0 - .9) / 128, (R0 + .9) / 128, 1], [1, 1, 0, 0], true, true)
	return _dot

func disc(p: Vector2, r: float, col: Color, _fill := true, _w := -1.0, _aa := true) -> void:
	var h := r * 128 / R0; draw_texture_rect(_dot_(), Rect2(p.x - h, p.y - h, h * 2, h * 2), false, col)

func box(r: Rect2, c: Color, rad := 14.0) -> void:
	rad = minf(rad, minf(r.size.x, r.size.y) / 2)
	if rad < 1: draw_rect(r, c); return
	var t := _dot_(); var k := rad / R0 * 2; var a := r.position; var b := r.end
	var X := [a.x - k, a.x + rad, b.x - rad, b.x + k]; var Y := [a.y - k, a.y + rad, b.y - rad, b.y + k]; const U := [0.0, 127.5, 128.5, 256.0]
	for i in 3:
		if X[i + 1] - X[i] < .01: continue
		for j in 3:
			if Y[j + 1] - Y[j] < .01: continue
			draw_texture_rect_region(t, Rect2(X[i], Y[j], X[i + 1] - X[i], Y[j + 1] - Y[j]), Rect2(U[i], U[j], U[i + 1] - U[i], U[j + 1] - U[j]), c, false, false)

func ring(c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w := 1.0, _aa := true) -> void:
	if absf(a1 - a0) < TAU - .001: # 일부만 있는 호
		var p := PackedVector2Array(); for i in n + 1: p.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
		strip(p, col, w); return
	var key := Vector2i(roundi(r), roundi(w * 2)); var h := key.x + key.y * .25 + 1.5; var t: Texture2D = _rings.get(key)
	if not t: var i := (key.x - key.y * .25) / h; var o := (key.x + key.y * .25) / h; var e := .6 / h; t = _grad(Vector2i.ONE * mini(512, ceili(h * 3.4)), [0, maxf(.001, i - e), i + e, o - e, o + e, 1], [0, 0, 1, 1, 0, 0], true, false); _rings[key] = t
	h *= r / maxf(key.x, 1); draw_texture_rect(t, Rect2(c.x - h, c.y - h, h * 2, h * 2), false, col)

## 꺾은선. 모서리는 겹치지 않게 비스듬히 잇는다
func strip(p: PackedVector2Array, col: Color, w := 1.0, _aa := true) -> void:
	var n := p.size(); if n < 2: return
	var key := roundi(w * 2); var t: Texture2D = _edge.get(key)
	if not t: var e := 1.2 / (w + 1.2); t = _grad(Vector2i(4, 64), [0, e, 1 - e, 1], [0, 1, 1, 0], false, false); _edge[key] = t
	var h := (w + 1.2) / 2; var c := PackedColorArray([col]); var a := Vector2.ZERO; var d := Vector2.ZERO
	for i in n:
		var u := (p[i] - p[i - 1]).normalized() if i > 0 else (p[1] - p[0]).normalized(); var v := (p[i + 1] - p[i]).normalized() if i < n - 1 else u
		var m := (u + v).normalized().orthogonal() if (u + v).length_squared() > .01 else u.orthogonal(); m *= h / maxf(.35, m.dot(u.orthogonal()))
		if i > 0: draw_primitive([a + d, p[i] + m, p[i] - m, a - d], c, [Vector2(.5, 0), Vector2(.5, 0), Vector2(.5, 1), Vector2(.5, 1)], t)
		a = p[i]; d = m

func poly(p: PackedVector2Array, col: Color, uv := PackedVector2Array(), t: Texture2D = null) -> void:
	var c := PackedColorArray([col]); var ix := Geometry2D.triangulate_polygon(p)
	for i in range(0, ix.size(), 3):
		if t: draw_primitive([p[ix[i]], p[ix[i + 1]], p[ix[i + 2]]], c, [uv[ix[i]], uv[ix[i + 1]], uv[ix[i + 2]]], t)
		else: draw_primitive([p[ix[i]], p[ix[i + 1]], p[ix[i + 2]]], c, PackedVector2Array())
