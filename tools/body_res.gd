extends SceneTree
## tools/raw/body의 몸을 assets/body/*.res 로 바꾼다 (멀리서는 자동으로 단순해진다): godot --headless --path . -s tools/body_res.gd
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/body")
	for k in ["hood", "tee", "coat", "hair", "hairl", "part", "buzz", "curl", "bun", "bob"]:
		var dir := ProjectSettings.globalize_path("res://tools/raw/body/"); var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + k + ".json")); var f := FileAccess.open(dir + k + ".bin", FileAccess.READ); var n := int(info.v)
		var fl := func(c: int) -> PackedFloat32Array: return f.get_buffer(n * c * 4).to_float32_array()
		var a := []; a.resize(Mesh.ARRAY_MAX); var p: PackedFloat32Array = fl.call(3); var nn: PackedFloat32Array = fl.call(3); var c: PackedFloat32Array = fl.call(4); var u: PackedFloat32Array = fl.call(2)
		var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
		for i in n:
			P.append(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])); N.append(Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2])); C.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])); U.append(Vector2(u[i * 2], p[i * 3 + 2])); U2.append(Vector2(p[i * 3], p[i * 3 + 1]))
		a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_TEX_UV2] = U2 # 천 무늬는 기본 자세의 자리로 입힌다
		if info.skin: a[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = fl.call(4)
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(info.t) * 12).to_int32_array()
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60, 25, []); print(k, " 정점 ", n, " 단계 ", im.get_surface_lod_count(0)); ResourceSaver.save(im.get_mesh(), "res://assets/body/%s.res" % k, ResourceSaver.FLAG_COMPRESS)
	quit()
