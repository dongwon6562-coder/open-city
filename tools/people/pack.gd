extends SceneTree
## tools/people/bake.py가 구운 숫자를 assets/people/*.res 그물과 people.json으로: MHOUT=/tmp/mh/bake godot --headless --path . -s tools/people/pack.gd
const SPAN := [.02, .04, .024, .016, .016, .016, .02, .016] ## 표정마다 가장 큰 움직임(m). expr.gdshaderinc와 같아야 한다
static func three(f: PackedFloat32Array, i: int, span: float) -> float:
	var v := 0.0; var g := 1.0 if span < 1 else 8.0 # 법선은 성기게 적어 파일을 줄인다
	for j in 3: v += float(clampi(roundi(f[i + j] / span * 127 / g) * int(g), -127, 127) + 127) * pow(256.0, j)
	return v
func _init() -> void:
	var src := OS.get_environment("MHOUT") if OS.has_environment("MHOUT") else "/tmp/mh/bake"; src += "/"; var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "meta.json")); var by := {}; var tot := 0
	var only := OS.get_environment("ONLY"); var rx := RegEx.create_from_string(only) # ONLY=이름: 그 그물(과 소품)만 담고 people.json은 그대로 둔다
	for q in m.meta: if only == "" or rx.search(q.name): by.get_or_add([q.name, int(q.lod)], []).append(q)
	var size := {}
	for k in by:
		var me := ArrayMesh.new()
		for q in by[k]:
			var n := int(q.n); var nc := int(q.nc); var f := FileAccess.get_file_as_bytes(src + q.f + ".v").to_float32_array(); var b := FileAccess.get_file_as_bytes(src + q.f + ".b").to_int32_array(); var st := 15 + nc; var a := []; a.resize(Mesh.ARRAY_MAX); var hair := nc == 1
			var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var C := PackedColorArray(); var W := PackedFloat32Array(); var big := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; var cu := [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
			for i in n:
				var o := i * st; P.append(Vector3(f[o], f[o + 1], f[o + 2])); N.append(Vector3(f[o + 3], f[o + 4], f[o + 5]).normalized()); U.append(Vector2(f[o + 6], f[o + 7])); if hair: U2.append(Vector2(f[o + 8], f[o + 10])); continue
				C.append(Color8(int(f[o + 8]), int(f[o + 9]), roundi(f[o + 10] * 255), 128 if fmod(f[o + 9], 1.0) > .2 else 255)); for j in 4: W.append(f[o + 11 + nc + j])
				if nc == 6:
					U2.append(Vector2(f[o + 15], f[o + 16])); var z: PackedByteArray = cu[0]; var e := z.size(); z.resize(e + 8); for j in 4: z.encode_half(e + j * 2, f[o + 11 + j])
				else:
					# 얼굴: 살집, 두피, 수염 / 표정 여덟 가지의 움직임 / 표정 여섯 가지의 법선. 세 숫자를 실수 하나에 담는다
					for j in 4: cu[0].append(clampi(roundi(f[o + 11 + j] / (.05 if j == 0 else 1.0) * 127), -127, 127) & 255)
					for g in 8: big[g / 4].append(three(f, o + 15 + g * 3, SPAN[g]))
					for g in 4: big[2].append(three(f, o + 39 + g * 3, 1.0))
					U2.append(Vector2(three(f, o + 51, 1.0), three(f, o + 54, 1.0)))
			a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(src + q.f + ".i").to_int32_array(); var fl := 0
			if hair: a[Mesh.ARRAY_TEX_UV2] = U2; fl = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
			else:
				a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = W; a[Mesh.ARRAY_CUSTOM0] = cu[0]
				if nc == 6: fl = Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT; a[Mesh.ARRAY_TEX_UV2] = U2
				else:
					fl = Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT; a[Mesh.ARRAY_TEX_UV2] = U2
					for g in 3: a[Mesh.ARRAY_CUSTOM1 + g] = big[g]; fl |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT + g * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
		var to := "res://assets/people/%s_%d.res" % k; ResourceSaver.save(me, to, ResourceSaver.FLAG_COMPRESS); var z := FileAccess.get_file_as_bytes(to).size(); tot += z; size[k[1]] = size.get(k[1], 0) + z
	# 모자와 안경: 머리에 붙는 소품
	var gj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "gear.json"))
	for k: String in gj:
		var a := []; a.resize(Mesh.ARRAY_MAX); var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var g: Array = gj[k]
		var full := g.size() > 4; for i in g[0].size() / 3: P.append(Vector3(g[0][i * 3], g[0][i * 3 + 1], g[0][i * 3 + 2])); N.append(Vector3(g[1][i * 3], g[1][i * 3 + 1], g[1][i * 3 + 2])); C.append(Color(g[2][i * 3], g[2][i * 3 + 1], g[2][i * 3 + 2]) if full else Color(g[2][i], g[2][i], g[2][i]))
		var ix := PackedInt32Array(); for i in range(0, g[3].size(), 3): ix.append_array([int(g[3][i]), int(g[3][i + 2]), int(g[3][i + 1])])
		a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = ix
		if full: # 배낭: 색 대신 UV2 = (재질 번호 + 그늘 * .9, 바느질 골)
			var U := PackedVector2Array(); var U2 := PackedVector2Array(); for i in P.size(): U.append(Vector2(g[4][i * 2], g[4][i * 2 + 1])); U2.append(Vector2(roundf(C[i].g * 16) + clampf(C[i].r, 0, 1) * .9, C[i].b))
			C.fill(Color.WHITE); a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2
		var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); ResourceSaver.save(me, "res://assets/people/gear_%s.res" % k, ResourceSaver.FLAG_COMPRESS)
	if only != "": print("그물 ", by.size(), "개만"); quit(); return
	var out := {rigs = m.rigs, faces = m.faces, layers = m.layers, tone = JSON.parse_string(FileAccess.get_file_as_string(src + "skin.json"))}; var w := FileAccess.open("res://assets/people/people.json", FileAccess.WRITE); w.store_string(JSON.stringify(out)); w.close()
	print("그물 ", by.size(), "개 ", tot / 1048576.0, "MB ", size); quit()
