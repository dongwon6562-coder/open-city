class_name CarBody
## 차체 하나를 이음매 없는 면으로 만든다. 유리, 문틈, 등, 그릴은 car.gdshader가 자리로 가려 그린다
## S = 모양 값: belt 창 아래 선, hood 보닛, trunk 트렁크, c0~c3 뒷유리 아래/위, 앞유리 위/아래의 z, low 바닥 높이
static func shape(t: String, L: float) -> Dictionary:
	var o := {belt = .93, hood = .83, trunk = .95, c0 = -L * .72, c1 = -L * .38, c2 = L * .06, c3 = L * .44, low = .2, box = 0.0, mid = -.12}
	match t:
		"sport": o.merge({belt = .8, hood = .7, trunk = .84, c0 = -L * .78, c1 = -L * .16, c2 = L * .04, c3 = L * .46, low = .15, mid = -.42}, true)
		"hatch": o.merge({belt = .97, hood = .9, trunk = .98, c0 = -L * .95, c1 = -L * .76, c2 = L * .12, c3 = L * .5, low = .2, mid = -.12}, true)
		"van": o.merge({belt = 1.14, hood = 1.04, trunk = 1.16, c0 = -L * .985, c1 = -L * .93, c2 = L * .46, c3 = L * .8, low = .24, box = .5, mid = .42}, true)
		"suv": o.merge({belt = 1.15, hood = 1.07, trunk = 1.17, c0 = -L * .955, c1 = -L * .82, c2 = L * .14, c3 = L * .44, low = .32, box = .6, mid = -.2}, true)
		"truck": o.merge({belt = 1.22, hood = 1.17, trunk = 1.1, c0 = -L * .06, c1 = -L * .02, c2 = L * .27, c3 = L * .48, low = .38, box = .8, mid = .0}, true)
	return o

static func _at(k: Array, z: float) -> float:
	for q in k.size() - 1: if z <= k[q + 1][0]: return lerpf(k[q][1], k[q + 1][1], clampf((z - k[q][0]) / maxf(k[q + 1][0] - k[q][0], .0001), 0, 1))
	return k[-1][1]
static func _soft(k: Array, z: float, r: float) -> float: # 꺾인 선을 둥글게
	var s := 0.0; for q in 9: s += _at(k, z + (q - 4) / 4.0 * r) * [1, 2, 3, 4, 5, 4, 3, 2, 1][q]
	return s / 25.0

## 반폭 W, 반길이 L, 높이 H, 바퀴 배율 wr
static func mesh(t: String, W: float, L: float, H: float, wr: float) -> Geo:
	var o := shape(t, L); var g := Geo.new(); var bx: float = o.box; var zw := L * .62; var ra := .385 * wr; var wy := .33 * wr
	var top := [[-L, o.trunk - .2 + bx * .06], [-L + .07, o.trunk - .06], [-L + .2, o.trunk], [o.c0, o.trunk + .015], [o.c1, H - .035], [lerpf(o.c1, o.c2, .5), H], [o.c2, H - .03], [o.c3, o.belt + .01], [lerpf(o.c3, L, .55), lerpf(o.belt, o.hood, .72)], [L - .34, o.hood], [L - .12, o.hood - .07 + bx * .03], [L, o.hood - .2 + bx * .06]]
	if t == "van": top = [[-L, H - .16], [-L + .08, H - .03], [-L * .4, H], [o.c2, H - .03], [o.c3, o.belt + .03], [L - .2, o.hood], [L - .06, o.hood - .08], [L, o.hood - .22]]
	if t in ["hatch", "suv"]: top = [[-L, o.trunk - .06], [o.c0, o.trunk + .015], [o.c1, H - .035], [lerpf(o.c1, o.c2, .45), H], [o.c2, H - .03], [o.c3, o.belt + .01], [lerpf(o.c3, L, .55), lerpf(o.belt, o.hood, .72)], [L - .3, o.hood], [L - .1, o.hood - .06], [L, o.hood - .2 + bx * .06]]
	var sh := [[-L, o.trunk - .26], [-L + .3, o.trunk - .05], [o.c0, minf(o.belt, o.trunk) - .02], [o.c1, o.belt - .015], [0.0, o.belt - .02], [o.c3, o.belt - .04], [L - .4, o.hood - .065], [L, o.hood - .27]]
	if t == "van": sh[0][1] = o.belt - .1; sh[1][1] = o.belt - .02
	var plan := [[-L, .87 + bx * .06], [-L + .16, .94 + bx * .035], [-L + .55, .985], [-L * .2, 1.0], [L * .35, .995], [L - .55, .98], [L - .16, .925 + bx * .05], [L, .84 + bx * .09]]
	var zs := []; for q in 34: zs.append(lerpf(-L, L, q / 33.0))
	for e in [-1, 1]:
		for q in 11: zs.append(e * zw + cos(PI * q / 10) * (ra + .001))
		for d in [.03, .08]: zs.append(e * (L - d))
	for v in [o.c0, o.c1, o.c2, o.c3]: zs.append(v)
	zs.sort(); var st := [zs[0]]; for v in zs: if v - st[-1] > .022: st.append(v)
	st[-1] = L
	var wt := W * lerpf(.70, .80, bx) * (1.06 if t == "van" else 1.0); var rings := []
	for z: float in st:
		var yt := _soft(top, z, .05 + .05 * (1 - bx) if absf(z) < L - .25 else .05); var ys := minf(_soft(sh, z, .16), yt - .035); var w := W * _soft(plan, z, .1); var lo: float = o.low + smoothstep(L - .5, L, absf(z)) * .05; var arch := 0.0
		for e in [-1, 1]: var d := absf(z - e * zw); if d < ra: lo = maxf(lo, wy + sqrt(ra * ra - d * d)); arch = maxf(arch, smoothstep(ra * 1.35, ra * .8, d))
		w += arch * .014; var hb := ys - lo; var ub := w * .885; var tum := clampf((yt - ys) / (H - ys), 0, 1); var rw := lerpf(ub, minf(wt, ub), tum); var hh := yt - ys; var er := minf(.075, hh * .5)
		var s := [Vector2(w * .9, lo - .0), Vector2(w * .965, lo + .004), Vector2(w * .988, lo + hb * .14), Vector2(w * 1.0, lo + hb * .42), Vector2(w * .998, lo + hb * .66), Vector2(w * .982, lo + hb * .86), Vector2(w * .955, ys - .012), Vector2(w * .925, ys + .008), Vector2(ub, ys + minf(.022, hh * .4))]
		for f: float in [.3, .62, .92]: s.append(Vector2(lerpf(ub, rw, f), lerpf(ys + minf(.022, hh * .4), yt - er, f)))
		s.append(Vector2(rw - er * .28, yt - er * .38)); s.append(Vector2(rw - er * .95, yt - er * .1)); s.append(Vector2(rw * .62, yt + .006 * tum)); s.append(Vector2(rw * .3, yt + .012))
		var full := PackedVector3Array()
		var bow := smoothstep(L - .6, L, absf(z)) * signf(z) * (.13 - bx * .05); var glass_bow := .10 * smoothstep(0.0, 1.0, (z - o.c2) / maxf(o.c3 - o.c2, .01)) * smoothstep(o.c3 + .5, o.c3, z) - (.07 * smoothstep(1.0, 0.0, (z - o.c0) / maxf(o.c1 - o.c0, .01)) * smoothstep(o.c0 - .5, o.c0, z) if bx < .3 else 0.0) # 유리와 범퍼는 가운데가 볼록하다
		for sd in [1, -1]:
			var n := s.size()
			for q in n:
				var v: Vector2 = s[q if sd > 0 else n - 1 - q]; var u := v.x / W; full.append(Vector3(v.x * sd, v.y, z - bow * u * u + glass_bow * (1 - u * u) * clampf((v.y - ys) / .05, 0, 1)))
			if sd > 0: full.append(Vector3(0, yt + .014, z + glass_bow))
		rings.append(full)
	# 앞뒤 얼굴: 테두리에서 가운데로 살짝 볼록하게 메운다
	for e in [0, 1]:
		var r: PackedVector3Array = rings[0 if e == 0 else -1]; var lo: float = r[0].y; var m := r.size() - 1; for f: float in [.9, .68, .42, .18, 0.0]:
			var k := PackedVector3Array(); for q in r.size(): var v := r[q]; var h := (v.y - lo) * f; k.append(Vector3(v.x * (1 - .02 * (1 - f)), lo + h, v.z + (1 if e else -1) * sin(PI * f) * .03))
			if e: rings.append(k)
			else: rings.push_front(k)
	_skin(g, rings); return g

static func _skin(g: Geo, r: Array) -> void: # 열린 단면(아래는 비어 있음)을 이어 붙인다
	var m: int = r[0].size(); var k0 := g.p.size(); var nn := PackedVector3Array(); nn.resize(r.size() * m)
	for a in r.size() - 1: for q in m - 1:
		var i0 := a * m + q; var A: Vector3 = r[a][q]; var B: Vector3 = r[a][q + 1]; var C: Vector3 = r[a + 1][q]; var D: Vector3 = r[a + 1][q + 1]; var f := (D - A).cross(B - C)
		for e in [i0, i0 + 1, i0 + m, i0 + m + 1]: nn[e] += f
		g.i.append_array([k0 + i0, k0 + i0 + 1, k0 + i0 + m, k0 + i0 + 1, k0 + i0 + m + 1, k0 + i0 + m])
	var sgn := 1.0 if nn[(r.size() / 2) * m + m / 2].y > 0 else -1.0
	if sgn < 0: for q in range(g.i.size() - (r.size() - 1) * (m - 1) * 6, g.i.size(), 3): var x := g.i[q]; g.i[q] = g.i[q + 1]; g.i[q + 1] = x
	for a in r.size(): for q in m: g.p.append(r[a][q]); g.n.append((nn[a * m + q] * sgn).normalized()); g.u.append(Vector2.ZERO); g.c.append(Color.WHITE); g.t.append_array([1.0, 0.0, 0.0, 1.0])
