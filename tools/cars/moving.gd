extends SceneTree
## 구워 둔 차체에 움직이는 것을 표시한다: 와이퍼 꼭짓점(UV2.y = 1 운전석, 2 조수석), 앞유리의 굽은 면(와이퍼가 그 위를 미끄러진다), 안테나 자리. 결과는 assets/cars의 그물과 cars.json
## godot --headless --path . -s tools/cars/moving.gd   (tools/cars로 차체를 다시 구운 뒤 한 번)
const KINDS := ["sedan", "sport", "hatch", "van", "suv", "truck", "taxi", "police", "armor"]
const WHIP := {sedan = [0.0, -.60, .20], hatch = [0.0, -1.18, .34], van = [-.60, .40, .62], suv = [-.60, -1.35, .46], truck = [-.78, 1.42, .92], taxi = [.52, -1.72, .80], police = [-.42, -1.78, .74], armor = [-.80, .30, 1.05]} ## 옆, 앞뒤, 길이
func _initialize() -> void:
	var path := "res://assets/cars/cars.json"; var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for t: String in KINDS:
		var near: ArrayMesh = load("res://assets/cars/%s_near.res" % t); var P := _glass(near)
		# 면: 가운데를 지나는 기운 평면 + 굽음. 좌우가 같다
		var lo := Vector2(0, 1e9); var hi := Vector2(0, -1e9); var c0 := Vector2.ZERO
		for p in P: c0 += Vector2(p.y, p.z) / P.size()
		var a := Vector2.ZERO; for p in P: var d := Vector2(p.y, p.z) - c0; a += Vector2(d.x * d.x - d.y * d.y, 2 * d.x * d.y)
		var th := atan2(a.y, a.x) * .5; var W := Vector2(cos(th), sin(th)); if W.x < 0: W = -W
		if W.y > 0: push_error(t + " 앞유리가 거꾸로 기움")
		var wl := 1e9; var wh := -1e9; for p in P: var w := (Vector2(p.y, p.z) - c0).dot(W); wl = minf(wl, w); wh = maxf(wh, w)
		var O := c0 + W * wl; var N := Vector2(-W.y, W.x); wh -= wl # N: (y, z)에서 바깥
		var A := []; for i in 5: A.append([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
		for p in P:
			var d := Vector2(p.y, p.z) - O; var w := d.dot(W); var f := [1.0, p.x * p.x, w, w * w, p.x * p.x * w]; var h := d.dot(N)
			for i in 5: for j in 5: A[i][j] += f[i] * f[j]
			for i in 5: A[i][5] += f[i] * h
		var K := _solve(A); var err := 0.0; var half := [0.0, 0.0]
		for p in P: var d := Vector2(p.y, p.z) - O; var w := d.dot(W); err = maxf(err, absf(d.dot(N) - _h(K, p.x, w))); half[0] = maxf(half[0], absf(p.x) if w < wh * .25 else 0.0); half[1] = maxf(half[1], absf(p.x) if w > wh * .8 else 0.0)
		var wp := []; var rest := []
		for lv: String in ["near", "mid"]:
			var file := "res://assets/cars/%s_%s.res" % [t, lv]; var m: ArrayMesh = load(file) if lv == "mid" else near; var s := []; for i in m.get_surface_count(): s.append([m.surface_get_arrays(i), m.surface_get_format(i)])
			var arr: Array = s[0][0]; var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var F := PackedVector2Array(); F.resize(V.size()); var box := [AABB(), AABB()]; var got := [0, 0]
			var C := _parts(V, U, arr[Mesh.ARRAY_INDEX]); var bb := {}
			for i in V.size(): if int(U[i].x + .5) == 1: bb[C[i]] = bb[C[i]].expand(V[i]) if bb.has(C[i]) else AABB(V[i], Vector3.ZERO)
			for i in V.size():
				if not bb.has(C[i]) or int(U[i].x + .5) != 1: continue
				var b: AABB = bb[C[i]]; var m_ := b.get_center(); var d := Vector2(m_.y, m_.z) - O; var w := d.dot(W); var off := d.dot(N) - _h(K, m_.x, w)
				if b.size.x < .12 or b.end.x > .63 or b.position.x < -.63 or b.size.z > .2 or absf(w) > .14 or absf(off) > .07: continue # 팔과 날은 따로 떨어진 두 조각
				var q := 0 if m_.x > .0 else 1; F[i] = Vector2(0, q + 1); box[q] = box[q].expand(V[i]) if got[q] else AABB(V[i], Vector3.ZERO); got[q] += 1
			if lv == "near":
				for q in 2: # 팔이 시작하는 곳이 축
					var x0: float = box[q].position.x + .035; var best := Vector2.ZERO; var n := 0; var tip := Vector2(0, -9)
					for i in V.size():
						if F[i].y != q + 1: continue
						var v := Vector2(V[i].x, (Vector2(V[i].y, V[i].z) - O).dot(W))
						if V[i].x < x0: best += v; n += 1
						if v.x > tip.x or tip.y < -8: tip = v
					best /= maxi(n, 1); var L := (tip - best).length(); var a0 := (tip - best).angle(); var sw := .5
					while sw < 1.95: # 유리를 벗어나지 않는 데까지
						var e := best + Vector2.from_angle(a0 + sw + .03) * L; if -e.x > lerpf(half[0], half[1], clampf(e.y / wh, 0, 1)) - .05 or e.y > wh - .03: break
						sw += .03
					wp.append([best.x, best.y, sw, L]); rest.append(a0)
			arr[Mesh.ARRAY_TEX_UV2] = F; var o := ArrayMesh.new()
			for e in s: o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[0], [], {}, e[1] & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES))
			print(t, " ", lv, " 와이퍼 꼭짓점 ", got, " ", box); ResourceSaver.save(o, file, ResourceSaver.FLAG_COMPRESS)
		info[t].wind = [O.x, O.y, W.x, W.y]; info[t].bow = K; info[t].wipe = wp; info[t].rest = rest
		if WHIP.has(t): var at: Array = WHIP[t]; info[t].whip = [at[0], _top(near, at[0], at[1]), at[1], at[2]]
		print("   굽은 면 오차 %.4f  유리 높이 %.2f 반폭 %s  축 %s  쉬는 각 %s 안테나 %s" % [err, wh, half, wp, rest, info[t].get("whip")])
	var fa := FileAccess.open(path, FileAccess.WRITE); fa.store_string(JSON.stringify(info)); quit()
func _parts(V: PackedVector3Array, U: PackedVector2Array, I: PackedInt32Array) -> PackedInt32Array: ## 이어진 조각마다 번호
	var par := PackedInt32Array(); par.resize(V.size()); var key := {}
	for i in V.size(): par[i] = i
	var root_ := func(x: int) -> int:
		while par[x] != x: par[x] = par[par[x]]; x = par[x]
		return x
	for i in V.size():
		var k := "%d %d %d %d" % [roundi(V[i].x * 5000), roundi(V[i].y * 5000), roundi(V[i].z * 5000), int(U[i].x + .5)]
		if key.has(k): par[root_.call(i)] = root_.call(key[k])
		else: key[k] = i
	for i in range(0, I.size(), 3): par[root_.call(I[i])] = root_.call(I[i + 1]); par[root_.call(I[i + 1])] = root_.call(I[i + 2])
	for i in V.size(): par[i] = root_.call(i)
	return par
func _h(K: Array, u: float, w: float) -> float: return K[0] + K[1] * u * u + K[2] * w + K[3] * w * w + K[4] * u * u * w
func _glass(m: ArrayMesh) -> PackedVector3Array:
	var a := m.surface_get_arrays(1); var o := PackedVector3Array(); var zs := 0.0
	for i in range(0, a[12].size(), 3):
		var j: int = a[12][i]; var n: Vector3 = (a[1][j] + a[1][a[12][i + 1]] + a[1][a[12][i + 2]]) / 3; if int(a[4][j].x + .5) != 6 or n.z < .25 or absf(n.x) > .6 or a[0][j].z < 0: continue
		for q in 3: o.append(a[0][a[12][i + q]])
	return o
func _solve(A: Array) -> Array:
	var n := A.size()
	for i in n:
		var p := i; for r in range(i, n): if absf(A[r][i]) > absf(A[p][i]): p = r
		var tmp = A[i]; A[i] = A[p]; A[p] = tmp
		for r in n:
			if r == i: continue
			var f: float = A[r][i] / A[i][i]; for c in range(i, n + 1): A[r][c] -= f * A[i][c]
	var o := []; for i in n: o.append(A[i][n] / A[i][i])
	return o
func _top(m: ArrayMesh, x: float, z: float) -> float: ## 그 자리의 가장 높은 면
	var a := m.surface_get_arrays(0); var V: PackedVector3Array = a[0]; var I: PackedInt32Array = a[12]; var y := -1.0
	for i in range(0, I.size(), 3):
		var h = Geometry3D.ray_intersects_triangle(Vector3(x, 4, z), Vector3.DOWN, V[I[i]], V[I[i + 1]], V[I[i + 2]]); if h == null: continue
		y = maxf(y, h.y)
	return y
