extends SceneTree
## 무엇이 삼각형과 드로콜을 많이 쓰는지: godot --path . --rendering-method mobile --resolution 320x148 -s tests/tris.gd
func _initialize() -> void: _go.call_deferred()
func info() -> Array:
	for i in 2: await process_frame
	return [RenderingServer.get_rendering_info(1), RenderingServer.get_rendering_info(2)]
func _go() -> void:
	DirAccess.remove_absolute("user://save.json")
	seed(3); root.get_node("Sfx").enabled = false; var C = root.get_node("City"); var W = load("res://scripts/world.gd"); var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame
	g.start(); g.weather.set_kind("clear", true); g.hour = 12.0; g.hud.visible = false
	var e = null
	for q in W.edges: if q.k == "main" and q.len > 200 and (e == null or q.at(q.len / 2)[0].length() < e.at(e.len / 2)[0].length()): e = q
	var l = g.cars.lane_at(e, 1.0, 40, 8.0); g.respawn(l[0]); g.cam_yaw = atan2(l[1].x, l[1].y)
	for i in 400:
		await process_frame
		if i > 30 and C.live.size() > 100 and C.live.values().all(func(q): return q.job < 0): break
	for i in 10: await process_frame
	var a: Array = await info(); print("모두 삼각형 %d 드로콜 %d 조각 %d 사람 %d 차 %d" % [a[0], a[1], C.live.size(), g.people.list.size(), g.cars.list.size()]); g.set_physics_process(false); a = await info()
	var b: Array
	if OS.get_cmdline_user_args().has("shade"): # 그림자에 드는 것만
		g.sun.shadow_enabled = false; var c0: Array = await info(); g.sun.shadow_enabled = true; a = await info(); a = [a[0] - c0[0], a[1] - c0[1]]; print("그림자 모두 ", a)
		var sets := {사람 = [g.people], 차 = [g.cars], 먼조각 = [], 가까운조각 = [], 고속도로 = [C._deck.root], 낮은땅 = [C.root.get_node("low")]}
		for k in C.live:
			if C.live[k].lite and C.live[k].lite.root.visible: sets["먼조각"].append(C.live[k].lite.root)
			if C.live[k].full: sets["가까운조각"].append(C.live[k].full.root)
		for nm in sets:
			for m in sets[nm]: m.visible = false
			g.sun.shadow_enabled = false; c0 = await info(); g.sun.shadow_enabled = true; b = await info(); b = [b[0] - c0[0], b[1] - c0[1]]; print("  ", nm, " ", a[0] - b[0], " ", a[1] - b[1]); a = b
		quit(); return
	g.sun.shadow_enabled = false; b = await info(); print("그림자: ", a[0] - b[0], " ", a[1] - b[1]); a = b
	for n in [["사람", g.people], ["차", g.cars]]: n[1].visible = false; b = await info(); print(n[0], ": ", a[0] - b[0], " ", a[1] - b[1]); a = b
	for k in C.live:
		if C.live[k].lite: C.live[k].lite.root.set_meta("v", C.live[k].lite.root.visible); C.live[k].lite.root.visible = false
	b = await info(); print("먼 조각: ", a[0] - b[0], " ", a[1] - b[1]); a = b
	C._lawn.visible_instance_count = 0; b = await info(); print("풀: ", a[0] - b[0], " ", a[1] - b[1]); a = b
	var by := {}
	for k in C.live:
		if not C.live[k].full: continue
		for m in C.live[k].full.root.get_children():
			var nm := "기타"
			if m is MultiMeshInstance3D: nm = "여럿:" + str(m.multimesh.mesh.get_instance_id()) + " x%d" % (m.multimesh.mesh.surface_get_array_index_len(0) / 3 if m.multimesh.mesh is ArrayMesh else 0)
			elif m is MeshInstance3D: var mt = m.material_override if m.material_override else m.mesh.surface_get_material(0); nm = str(C._mats.find_key(mt))
			if not by.has(nm): by[nm] = []
			by[nm].append(m)
	var o := []
	for nm in by:
		for m in by[nm]: m.visible = false
	for nm in by:
		if by[nm].is_empty(): continue
	b = await info(); print("가까운 조각: ", a[0] - b[0], " ", a[1] - b[1], " 남은 것 ", b); a = b
	for nm in by:
		for m in by[nm]: m.visible = true
		b = await info(); o.append([b[0] - a[0], b[1] - a[1], nm, by[nm].size()]); a = b
	o.sort_custom(func(x, y): return x[0] > y[0]); for q in o.slice(0, 22): print("   ", q)
	quit()
