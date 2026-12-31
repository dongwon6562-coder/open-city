extends SceneTree
## sculpt.py가 빚은 동물을 그물로: AN=/tmp/an godot --headless --path . -s tools/animals/pack.gd (먼저 raw.py로 풀어 둔다)
## 꼭짓점마다: UV (긴 털, 맨살), UV2 (발굽과 코, 눈 1 뿔 2), CUSTOM0 다리(위, 아래, 발, 번호), CUSTOM1 (목, 머리, 꼬리, 귀)
func _init() -> void:
	var src := (OS.get_environment("AN") if OS.has_environment("AN") else "/tmp/an") + "/"
	for n in (OS.get_cmdline_user_args() if OS.get_cmdline_user_args().size() else PackedStringArray(["cow", "horse", "deer", "stag", "dog", "bear", "boar", "wolf", "rabbit"])):
		var say := "%-6s" % n; var K := .25 if n == "rabbit" else 1.0
		for L in 3:
			var v := FileAccess.get_file_as_bytes(src + "%s%d.v" % [n, L]).to_float32_array(); var ix := FileAccess.get_file_as_bytes(src + "%s%d.i" % [n, L]).to_int32_array(); var m := v.size() / 15
			var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var A := PackedFloat32Array(); var B := PackedFloat32Array()
			for i in m:
				var o := i * 15; P.append(Vector3(v[o], v[o + 1], v[o + 2]) * K); N.append(Vector3(v[o + 3], v[o + 4], v[o + 5])); var c := int(v[o + 6]); U.append(Vector2(float(c == 4), float(c == 3))); U2.append(Vector2(float(c == 1), float(c == 2) + 2.0 * float(c == 5)))
				for q in 4: A.append(v[o + 7 + q]); B.append(v[o + 11 + q])
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2; a[Mesh.ARRAY_CUSTOM0] = A; a[Mesh.ARRAY_CUSTOM1] = B
			for i in range(0, ix.size(), 3): var t := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t # Godot은 시계 방향이 앞면
			a[Mesh.ARRAY_INDEX] = ix; var me := ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
			var pv := FileAccess.get_file_as_bytes(src + n + ".p").to_float32_array(); for i in pv.size(): pv[i] *= K
			if L == 0: me.set_meta("piv", pv)
			ResourceSaver.save(me, "res://assets/animals/%s%d.res" % [n, L], ResourceSaver.FLAG_COMPRESS); say += " %d" % (ix.size() / 3)
		print(say)
	quit()
