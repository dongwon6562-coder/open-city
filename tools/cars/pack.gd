extends SceneTree
## bake.py가 구운 차를 assets/cars/*.res 그물로: CARS=/tmp/cars godot --headless --path . -s tools/cars/pack.gd (차종 하나만 더하려면 ADD=1)
func _init() -> void:
	var src := (OS.get_environment("CARS") if OS.has_environment("CARS") else "/tmp/cars") + "/"; var info := {}; var plates := {}; DirAccess.make_dir_recursive_absolute("res://assets/cars")
	for f in DirAccess.get_files_at(src):
		if f.ends_with(".json"): info[f.get_basename()] = JSON.parse_string(FileAccess.get_file_as_string(src + f)); continue
		if not f.ends_with(".v"): continue
		var n := f.get_basename()
		if n.begins_with("r_"): _ride(src, n); continue
		if n.begins_with("k_"): _kit(src, n); continue
		var v := FileAccess.get_file_as_bytes(src + f).to_float32_array(); var io := FileAccess.get_file_as_bytes(src + n + ".i").to_int32_array(); var ig := FileAccess.get_file_as_bytes(src + n + ".g").to_int32_array(); var wheel := n.begins_with("w_"); var say := n
		# 가까운 것(불투명 + 유리), 먼 것(한 장), 그림자
		var near := ArrayMesh.new(); _add(near, v, io, .003 if not wheel else .008)
		if ig.size(): _add(near, v, ig, .003)
		var far := ArrayMesh.new(); _add(far, v, _outer(v, io) + ig, .06 if not wheel else .11, 1); var mid := ArrayMesh.new(); _add(mid, v, io, .035 if not wheel else .008); if ig.size(): _add(mid, v, ig, .004)
		var tiny := ArrayMesh.new(); _add(tiny, v, _outer(v, io) + ig, -2200.0 if not wheel else -90.0, 1); var sets := {near = near, far = far, tiny = tiny}; if not wheel: sets.mid = mid
		if not wheel: var sh := ArrayMesh.new(); _add(sh, v, _outer(v, io) + ig, -1900.0, 2); sets.shadow = sh
		for k in sets: var me: ArrayMesh = sets[k]; ResourceSaver.save(me, "res://assets/cars/%s_%s.res" % [n, k], ResourceSaver.FLAG_COMPRESS); say += "  %s" % k; for s in me.get_surface_count(): say += " %d" % (me.surface_get_array_index_len(s) / 3)
		if not wheel: # 번호판 높이 (앞, 뒤)
			var lo := [9.0, 9.0]; var hi := [0.0, 0.0]
			for i in range(0, v.size(), 8): if int(v[i + 6]) == 8: var e := 0 if v[i + 2] > 0 else 1; lo[e] = minf(lo[e], v[i + 1]); hi[e] = maxf(hi[e], v[i + 1])
			plates[n] = [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2]
		print(say)
	for k in info: if plates.has(k): info[k].plate = plates[k]
	if info.is_empty(): quit(); return
	if OS.has_environment("ADD"): info.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/cars/cars.json"))) # 한 차종만 새로 구워 더할 때
	else: _mounts(info, src)
	var w := FileAccess.open("res://assets/cars/cars.json", FileAccess.WRITE); w.store_string(JSON.stringify(info)); w.close(); quit()

## 오토바이, 보트, 부속: 거리별 네 단계(차체 그물 0, 유리 1)와 그림자
func _ride(src: String, n: String) -> void:
	var v := FileAccess.get_file_as_bytes(src + n + ".v").to_float32_array(); var io := FileAccess.get_file_as_bytes(src + n + ".i").to_int32_array(); var ig := FileAccess.get_file_as_bytes(src + n + ".g").to_int32_array(); var name := n.substr(2); var say := name; var full := io.size() / 3
	var small := name.begins_with("b_") or name.ends_with("_fork") or name.begins_with("wing") or name.begins_with("roof"); var want := {near = 9e9, mid = 4500, far = 2200, tiny = 900, shadow = 900}; if small: want = {near = 9e9, far = 700, tiny = 260}
	for k in want:
		var me := ArrayMesh.new(); _add(me, v, io, .002 if k == "near" else -minf(want[k], full), 0 if k in ["near", "mid"] else 2 if k == "shadow" else 1); if ig.size() and k in ["near", "mid"]: _add(me, v, ig, .002)
		ResourceSaver.save(me, "res://assets/cars/%s_%s.res" % [name, k], ResourceSaver.FLAG_COMPRESS); say += "  %s %d" % [k, me.surface_get_array_index_len(0) / 3]
	print(say)

## 거리의 물건(street.py): 가까운 것과 먼 것
func _kit(src: String, n: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/street"); var name := n.substr(2); var v := FileAccess.get_file_as_bytes(src + n + ".v").to_float32_array(); var io := FileAccess.get_file_as_bytes(src + n + ".i").to_int32_array(); var ig := FileAccess.get_file_as_bytes(src + n + ".g").to_int32_array(); var say := name
	for k in ["near", "far"]:
		var me := ArrayMesh.new(); _add(me, v, io, .0015 if k == "near" else -maxf(300, io.size() / 3 * .16), 0 if k == "near" else 1); if ig.size(): _add(me, v, ig, .002)
		ResourceSaver.save(me, "res://assets/street/%s_%s.res" % [name, k], ResourceSaver.FLAG_COMPRESS); say += "  %s %d" % [k, me.surface_get_array_index_len(0) / 3]
	print(say)

## 날개와 지붕 짐이 놓일 자리 [y, z, 반폭]: 차체 위에서 내려다본 높이를 읽는다
const DECK := {sedan = -2.10, sport = -2.0, hatch = -1.72, taxi = -2.10, police = -2.12, suv = -2.18, van = -2.38, truck = -2.6}
const TOP := {sedan = -.25, sport = -.15, hatch = -.30, taxi = -.45, police = -.45, suv = -.6, van = -.4, truck = .1}
func _mounts(info: Dictionary, src: String) -> void:
	for t in DECK:
		var v := FileAccess.get_file_as_bytes(src + t + ".v").to_float32_array(); var e := {}
		for k in [["wing", DECK[t]], ["roof", TOP[t]]]:
			var y := 0.0; var y2 := 0.0; var w := 0.0
			for i in range(0, v.size(), 8):
				var m := int(v[i + 6]); if m > 1 and m != 6: continue
				var dz: float = v[i + 2] - k[1]; if absf(dz) > .10: continue
				if absf(v[i]) < .5: y = maxf(y, v[i + 1])
			for i in range(0, v.size(), 8): if absf(v[i + 2] - k[1]) < .10 and int(v[i + 6]) < 2 and v[i + 1] > y - .12: w = maxf(w, v[i])
			info[t][k[0]] = [snappedf(y, .001), k[1], snappedf(w, .01)]

## 멀리서는 실내와 등 속이 보이지 않는다
func _outer(v: PackedFloat32Array, ix: PackedInt32Array) -> PackedInt32Array:
	var o := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if int(v[ix[i] * 8 + 6]) in [12, 13, 14, 10, 4, 7]: continue
		o.append(ix[i]); o.append(ix[i + 1]); o.append(ix[i + 2])
	return o

func _add(me: ArrayMesh, v: PackedFloat32Array, ix: PackedInt32Array, err: float, weld := 0) -> void:
	# 쓰는 꼭짓점만 추린다
	# weld 1: 같은 자리와 재질은 하나로, 2: 자리만 보고 하나로 (그래야 더 많이 줄어든다)
	var at := {}; var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array(); var seen := {}
	for q in ix:
		var o := q * 8; var p := Vector3(v[o], v[o + 1], v[o + 2]); var k: Variant = q if weld == 0 else [p.snapped(Vector3.ONE * .002), v[o + 6]] if weld == 1 else p.snapped(Vector3.ONE * .004)
		if not at.has(k): at[k] = P.size(); P.append(p); N.append(Vector3.ZERO); U.append(Vector2(v[o + 6], v[o + 7]))
		var i: int = at[k]
		if not seen.has(q): seen[q] = 1; N[i] += Vector3(v[o + 3], v[o + 4], v[o + 5])
		I.append(i)
	for i in N.size(): N[i] = N[i].normalized() if N[i].length() > .01 else Vector3.UP
	var J := PackedInt32Array()
	for i in range(0, I.size(), 3): if I[i] != I[i + 1] and I[i + 1] != I[i + 2] and I[i] != I[i + 2]: J.append(I[i]); J.append(I[i + 1]); J.append(I[i + 2])
	I = J
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(30, 60, []); var best := I; if OS.has_environment("LODS"): prints(weld, range(im.get_surface_lod_count(0)).map(func(q): return [im.get_surface_lod_indices(0, q).size() / 3, snappedf(im.get_surface_lod_size(0, q), .0001)]))
	for q in im.get_surface_lod_count(0): if (im.get_surface_lod_size(0, q) <= err if err > 0 else im.get_surface_lod_indices(0, q).size() / 3 >= -err): best = im.get_surface_lod_indices(0, q)
	# 다시 추려서 저장
	var re := {}; var P2 := PackedVector3Array(); var N2 := PackedVector3Array(); var U2 := PackedVector2Array(); var I2 := PackedInt32Array()
	for q in best:
		if not re.has(q): re[q] = P2.size(); P2.append(P[q]); N2.append(N[q]); U2.append(U[q])
		I2.append(re[q])
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = P2; b[Mesh.ARRAY_NORMAL] = N2; b[Mesh.ARRAY_INDEX] = I2
	b[Mesh.ARRAY_TEX_UV] = U2
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
