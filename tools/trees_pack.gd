extends SceneTree
## tools/trees.py가 만든 숫자(out/trees.json)를 게임 그물로 묶는다: assets/trees/이름.res (겉면 0 줄기, 1 잎판), 이름_far.res
func _init() -> void:
	var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PH") + "/out/trees.json")); var row := 0
	for n: String in D:
		var t: Dictionary = D[n]; var me := ArrayMesh.new(); var V := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
		for q in range(0, t.V.size(), 3): V.append(Vector3(t.V[q], t.V[q + 1], t.V[q + 2])); N.append(Vector3(t.N[q], t.N[q + 1], t.N[q + 2]))
		for q in range(0, t.I.size(), 3): I.append(t.I[q]); I.append(t.I[q + 2]); I.append(t.I[q + 1])
		_put(me, V, N, PackedVector2Array(), PackedColorArray(), I)
		V = PackedVector3Array(); N = V.duplicate(); I = PackedInt32Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var mid := Vector3(t.mid[0], t.mid[1], t.mid[2]); var sq := Vector3(.55, 1.6, .55) if t.fir else Vector3.ONE
		for c: Array in t.cards:
			var o := Vector3(c[0], c[1], c[2]); var r := Vector3(c[3], c[4], c[5]); var u := Vector3(c[6], c[7], c[8]); var k := V.size()
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := o + r * e.x + u * e.y; var d := (p - mid) / sq / float(t.rad); V.append(p); U.append(Vector2(c[9] + (e.x * .5 + .5) * c[11], (row + c[10] + (.5 - e.y * .5) * c[12]) / 4.0))
				var a := (p - mid) * (Vector3(1, .5, 1) if t.fir else Vector3.ONE); N.append((a.normalized() * .85 + Vector3.UP * .4).normalized()); var s := clampf(.34 + .5 * minf(d.length(), 1.15) + .14 * clampf(d.y, -1, 1), .3, 1.0); C.append(Color(s, s, s, 1))
			for q in [0, 2, 1, 0, 3, 2]: I.append(k + q)
		_put(me, V, N, U, C, I); ResourceSaver.save(me, "res://assets/trees/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
		# 먼 나무: 늘 카메라를 보는 판 하나(셰이더가 돌린다)
		var f := ArrayMesh.new(); var w: float = t.W / 2; var h: float = t.H; var y := Color(row / 4.0, 0, 0)
		_put(f, [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, h, 0), Vector3(-w, h, 0)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], [], [0, 2, 1, 0, 3, 2], [Vector2(row, 0), Vector2(row, 0), Vector2(row, 0), Vector2(row, 0)])
		f.custom_aabb = AABB(Vector3(-w, 0, -w), Vector3(w * 2, h, w * 2)); ResourceSaver.save(f, "res://assets/trees/%s_far.res" % n, ResourceSaver.FLAG_COMPRESS); row += 1; print(n, " ", me.surface_get_array_index_len(0) / 3, " + ", I.size() / 3)
	D = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PH") + "/out/plants.json"))
	for n: String in D: # 풀, 덤불, 바위
		var t: Dictionary = D[n]; var me := ArrayMesh.new(); var V := PackedVector3Array(); var N := V.duplicate(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array()
		for q in t.C.size(): V.append(Vector3(t.V[q * 3], t.V[q * 3 + 1], t.V[q * 3 + 2])); N.append(Vector3(t.N[q * 3], t.N[q * 3 + 1], t.N[q * 3 + 2])); U.append(Vector2(t.U[q * 2], t.U[q * 2 + 1])); C.append(Color(t.C[q], t.C[q], t.C[q]))
		for q in t.I: I.append(q)
		_put(me, V, N, U, C, I); ResourceSaver.save(me, "res://assets/trees/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	quit()
func _put(me: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, c: PackedColorArray, i: PackedInt32Array, u2 := PackedVector2Array()) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = i
	if u.size(): a[Mesh.ARRAY_TEX_UV] = u
	if u2.size(): a[Mesh.ARRAY_TEX_UV2] = u2
	if c.size(): a[Mesh.ARRAY_COLOR] = c
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
