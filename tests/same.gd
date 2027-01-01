extends SceneTree
## 거리 조각이 옛 코드와 똑같이 만들어지는지: -s tests/same.gd -- 몇칸마다 나머지 > 파일. 두 판의 결과를 diff로 비교한다
func _initialize() -> void: _go.call_deferred()
func _sum(n: Node) -> Array:
	var h := [n.get_class()]; if n is Node3D: h.append(n.transform)
	if n is MeshInstance3D and n.mesh is ArrayMesh: for i in n.mesh.get_surface_count(): h.append(hash(n.mesh.surface_get_arrays(i)))
	if n is MultiMeshInstance3D: var m: MultiMesh = n.multimesh; h.append([m.instance_count, m.custom_aabb, hash(m.buffer), range(0, m.instance_count, 7).map(func(i): return [m.get_instance_transform(i), m.get_instance_color(i) if m.use_colors else 0])])
	for c in n.get_children(): h.append(hash(_sum(c)))
	return h
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var W = load("res://scripts/world.gd"); var B = load("res://scripts/builder.gd"); var n := 0
	var g = load("res://main.tscn").instantiate(); root.add_child(g); for i in 3: await physics_frame
	for x in 130: for z in 130:
		if (x * 131 + z) % int(a[0]) != int(a[1]) or not W.has_land(Vector2i(x, z)): continue
		for lite in [false, true]:
			var b = B.make_chunk(x, z, lite); n += 1
			print("@ %d %d %s %d %d %d %d %d" % [x, z, lite, hash(_sum(b.root)), hash(str(b.cols.map(func(c): return c if c is Array else str(c).left(3)))), b.posts.size(), hash(str(b.park_spots)), b.lamp_props.size()]); b.root.free()
	if a[1] == "0": for k in load("res://scripts/relics.gd").WRECKS: print("@ 배 %s %d" % [k.k, hash(load("res://scripts/wrecks.gd").solid(k.k))]); var m = load("res://scripts/wrecks.gd").mesh(k.k); print("@ 배 ", hash(m.surface_get_arrays(0)))
	print("결과 모두 통과 %d" % n); quit()
