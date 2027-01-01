extends SceneTree
## 멈칫한 화면마다 무엇을 하고 있었는지 적는다(그림 빼고): godot --headless --path . -s tests/hitch.gd -- [drive|chase|wood|walk|night|spin|spinw] [초] [몇 ms부터] [시작할 x] [z]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var what := a[0]; var sec := float(a[1]) if a.size() > 1 else 60.0; var lim := float(a[2]) if a.size() > 2 else 16.0; seed(3); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); var C = root.get_node("City"); var W = load("res://scripts/world.gd")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; for i in 3: await process_frame
	while DisplayServer.get_name() != "headless" and g.ready_k < 1 and Time.get_ticks_msec() < 120000: await process_frame # 준비 화면을 다 기다린다
	Engine.max_fps = 60; g.start(); if what == "night": g.hour = 21.0
	var o := Vector2(float(a[3]), float(a[4])) if a.size() > 4 else Vector2(-2300, -6000) if what == "wood" else Vector2.ZERO; var e = null
	for q in W.edges: if q.k == "main" and q.len > 90 and (e == null or q.at(q.len / 2)[0].distance_to(o) < e.at(e.len / 2)[0].distance_to(o)): e = q
	var l = g.cars.lane_at(e, 1.0, 40, 3.0); g.respawn(l[0] + (Vector2(-l[1].y, l[1].x) * 6 if what == "walk" else Vector2.ZERO)); g.health = 1e9; g.shops.max_hp = 1e9
	if not what in ["walk", "spin", "spinw"]:
		var c = g.cars.make("sport", l[0].x, l[0].y, atan2(l[1].x, l[1].y), "flee"); c.y = e.y_at(40); g.cars.join_lane(c); g.car = c; g.me.hidden = true; c.driver = true; c.mission = true
		physics_frame.connect(func(): c.mode = "flee"; c.hp = 100; g.cars.drive_lane(c, 1 / 60.0); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake)
	if what == "chase": g._set_stars(4)
	for i in 240: await process_frame
	while C.live.values().any(func(q): return q.job >= 0): await process_frame
	if what == "spinw": # 둘레의 모든 모양을 카메라 앞에 점만 하게 미리 그려 본다
		var box := Node3D.new(); g.cam.add_child(box); box.position = Vector3(0, 0, -2); box.scale = Vector3.ONE * .0005; var l2: Array = g.find_children("*", "GeometryInstance3D", true, false).filter(func(q): return (q is MeshInstance3D and q.mesh or q is MultiMeshInstance3D and q.multimesh) and q.global_position.distance_to(g.cam.global_position) < 900); print("미리 그릴 것 ", l2.size())
		for i in range(0, l2.size(), 30):
			var on_ := []
			for q in l2.slice(i, i + 30):
				var w: GeometryInstance3D
				if q is MeshInstance3D: w = MeshInstance3D.new(); w.mesh = q.mesh; for z in q.mesh.get_surface_count(): w.set_surface_override_material(z, q.get_surface_override_material(z))
				else: w = MultiMeshInstance3D.new(); w.multimesh = q.multimesh
				w.material_override = q.material_override; box.add_child(w); on_.append(w)
			await process_frame
			for w in on_: w.queue_free()
		for i in 30: await process_frame
	var turn := 0; var lap := {}
	var N: int = C.DOING.size(); var hist := PackedInt32Array(); hist.resize(64); var on := [true]; var spy := Thread.new()
	spy.start(func(): while on[0]: hist[C.at] += 1; OS.delay_usec(40))
	RenderingServer.frame_pre_draw.connect(func(): C.at = 26); RenderingServer.frame_post_draw.connect(func(): C.at = 27)
	var PM := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]; var pc := func() -> Array: return PM.map(func(m): return int(Performance.get_monitor(m)))
	var t0 := Time.get_ticks_msec(); var n := 0; var bad := 0; var sum := {}; var worst := []; var was := Time.get_ticks_usec()
	var all := PackedFloat32Array()
	while Time.get_ticks_msec() - t0 < sec * 1000:
		if what == "walk": g.hud.stick = Vector2(0, -1)
		if what == "chase": g.stars = 4; g.health = 1e9
		if what.begins_with("spin"): g.cam_free = 9.0; g.cam_yaw = wrapf(g.cam_yaw + TAU / 480, -PI, PI); turn += 1
		var h0 := hist.duplicate(); var p0: Array = pc.call(); var v0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED); await process_frame; var now := Time.get_ticks_usec(); n += 1; var real := (now - was) / 1000.0; was = now; all.append(real)
		if real < lim + 1000.0 / 60: continue
		if turn: var k := "%d바퀴" % (turn / 480 + 1); lap[k] = lap.get(k, []) + [roundi(real)]
		bad += 1; var tot := 0; var q := []
		for i in N: var v: int = hist[i] - h0[i]; tot += v; q.append([v, C.DOING[i]])
		q.sort_custom(func(x, y): return x[0] > y[0]); var s := ""
		for i in 3: if q[i][0] > tot * .1: s += "%s %d%% " % [q[i][1], q[i][0] * 100 / maxi(tot, 1)]
		sum[q[0][1]] = sum.get(q[0][1], 0.0) + real; worst.append([real, s, Vector2(g.px, g.pz).round(), range(5).map(func(i): return pc.call()[i] - p0[i]), (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) - v0) / 1048576.0, (Time.get_ticks_msec() - t0) / 1000.0, C.live.values().filter(func(w): return w.job >= 0).size()])
	on[0] = false; spy.wait_to_finish(); worst.sort_custom(func(x, y): return x[0] > y[0]); all.sort()
	print("%s %d화면, %.0fms 넘게 늦은 화면 %d, 중간 %.1f 느린1%% %.1f: %s" % [what, n, lim, bad, all[n / 2], all[n * 99 / 100], sum])
	for w in worst.slice(0, 14): print("  %.0fms %s %s 셰이더%s 메모리%+.1fMB %.0f초째, 만드는 조각 %d" % w)
	if turn: print("바퀴마다 ", lap)
	quit()
