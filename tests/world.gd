extends SceneTree
## 넓은 도시 확인: godot --path . -s tests/world.gd -- 출력폴더 장면,장면 [시각]
## 출력폴더가 "-" 이면 그리지 않고 조각마다 만드는 시간과 길 찾기만 잰다
var g; var P := 84.0
func rd(k: float) -> float: return k * P - 336.0
func _views() -> Dictionary:
	return {
		sub = [Vector3(rd(-8) + 60, 7, rd(-9) - 4), Vector3(rd(-8) + 20, 2, rd(-9) + 24)], sub2 = [Vector3(rd(-9), 1.8, rd(-8) + 14), Vector3(rd(-9) + 12, 4, rd(-8) + 70)],
		plaza = [Vector3(rd(16), 2, rd(0) + 6), Vector3(rd(16) + 8, 18, rd(0) - 70)], fact = [Vector3(rd(-7), 9, rd(12)), Vector3(rd(-7) + 40, 8, rd(12) + 46)], civic = [Vector3(rd(3) + 42, 5, rd(-4) - 6), Vector3(rd(3) + 42, 12, rd(-5))],
		stad = [Vector3(rd(-6) + 4, 3, rd(6) + 30), Vector3(rd(-6) - 6, 12, rd(6) - 40)], stad2 = [Vector3(rd(-5) + 14, 26, rd(7) + 40), Vector3(rd(-6), 6, rd(6))], green = [Vector3(rd(-6) + 12, 4, rd(1) - 14), Vector3(rd(-5), 1, rd(0))],
		air = [Vector3(rd(15) + 90, 8, rd(12) - 30), Vector3(rd(14) + 70, 5, rd(14))], air2 = [Vector3(rd(18), 14, rd(10)), Vector3(rd(18) - 20, 0, rd(14))], fun = [Vector3(rd(4), 9, rd(15) + 10), Vector3(rd(3), 14, rd(17))], fun2 = [Vector3(rd(7) + 10, 22, rd(15)), Vector3(rd(5), 6, rd(17) + 40)],
		hw = [Vector3(rd(13) + 3, 10.2, rd(4) + 40), Vector3(rd(13) - 2, 9, rd(3))], ramp = [Vector3(rd(13) + 40, 14, rd(3) + 40), Vector3(rd(13), 4, rd(3) - 40)], under = [Vector3(rd(13) + 5, 1.8, rd(5) + 20), Vector3(rd(13), 4, rd(4))], corner = [Vector3(rd(12) - 30, 22, rd(12) - 20), Vector3(rd(13) - 20, 8, rd(13) - 20)],
		span = [Vector3(rd(-3) + 30, 9, rd(2) + 60), Vector3(rd(-1), 14, rd(2))], onspan = [Vector3(rd(-3) + 30, 4.5, rd(2) + 3), Vector3(rd(0), 12, rd(2))], river = [Vector3(rd(0) - 50, 3, rd(3)), Vector3(rd(-3), 14, rd(1))], beach = [Vector3(rd(2), 4, rd(19) + 30), Vector3(rd(4), 3, rd(19) + 24)],
		sky = [Vector3(rd(4), 150, rd(12)), Vector3(rd(4), 20, rd(0))], sky2 = [Vector3(rd(-2), 220, rd(-2)), Vector3(rd(8), 0, rd(8))], sky3 = [Vector3(rd(9), 90, rd(4)), Vector3(rd(15), 20, rd(0))], hwz = [Vector3(rd(-2), 12, rd(-8) + 3), Vector3(rd(1), 18, rd(-8))]}
func frames(n: int) -> void: for i in n: await process_frame
func _initialize() -> void: g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var C = root.get_node("City"); g.auto_quality = false
	await frames(5); g.start(); g.weather.set_kind("clear", true); g.hour = float(a[2]) if a.size() > 2 else 15.0; g._set_env()
	if out == "-":
		var B = load("res://scripts/builder.gd"); var W = load("res://scripts/world.gd"); var worst := {}; var tot := {}; var n := 0
		for x in range(-6, 10): for z in range(-6, 10):
			if not W.has_land(Vector2i(x, z)): continue
			n += 1
			for lt in [true, false]:
				var t := Time.get_ticks_usec(); var b = B.make_chunk(x, z, lt); var ms := (Time.get_ticks_usec() - t) / 1000.0; tot[lt] = tot.get(lt, 0.0) + ms; if ms > worst.get(lt, [0.0])[0]: worst[lt] = [ms, x, z, b.cols.size()]
				b.root.free()
		print("조각 ", n, " 평균 간단 %.1fms 자세히 %.1fms 가장 느린 것 " % [tot[true] / n, tot[false] / n], worst); var t := Time.get_ticks_usec()
		for q in 100: W.route(randf_range(-1200, 1200), randf_range(-1200, 1200), randf_range(-1200, 1200), randf_range(-1200, 1200), q % 2 == 0)
		print("길 찾기 평균 %.1fms" % ((Time.get_ticks_usec() - t) / 100000.0)); quit(); return
	DirAccess.make_dir_recursive_absolute(out); g.hud.visible = false; var V := _views()
	if a[1].begins_with("menu"): # 큰 지도 화면
		g.respawn(Vector2(11, -170)); g.way_pt = Vector2(700, 300); g.gps_t = 0; await frames(8); g.hud.visible = true; g.hud.open_menu(); if a[1] == "menu1": g.hud.mz = 1.0; g.hud.mc = Vector2.ZERO
		await frames(6); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, a[1]]); quit(); return
	if a[1] in ["loop", "town"]: # 실제로 달리면서 프레임 시간을 잰다 (Mac에서 속도 확인)
		var L = load("res://scripts/world.gd").ways.loop; g.hud.visible = true; g.shops.max_hp = 1e9; g.health = 1e9; var ts: Array[float] = []; var s := 900.0; var t0 := Time.get_ticks_msec(); var tl := Time.get_ticks_usec(); var tri := 0; var dc := 0
		while Time.get_ticks_msec() - t0 < 34000:
			await process_frame
			var now := Time.get_ticks_usec(); var dt := (now - tl) / 1e6; tl = now; s += 34.0 * minf(dt, .1)
			var p: Vector2; var d: Vector2; var y := 20.0
			if a[1] == "loop": var q = L.at(s); d = q[1]; p = q[0] + Vector2(-d.y, d.x) * 4.4
			else: d = Vector2(0, 1); p = Vector2(rd(14) - 4, rd(-11) + fmod(s - 900.0, 1500.0)); y = .5
			g.me.x = p.x; g.me.z = p.y; g.me.y = y; g.cam_yaw = atan2(d.x, d.y)
			if Time.get_ticks_msec() - t0 > 4000: ts.append(dt * 1000); tri = maxi(tri, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); dc = maxi(dc, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var sum := 0.0; for t in ts: sum += t
		ts.sort(); print("달리기 %s 평균 %.0ffps, 느린 1%% %.1fms, 가장 느림 %.1fms, 33ms 넘은 프레임 %d/%d, 삼각형 최대 %d, 드로콜 최대 %d" % [a[1], 1000.0 * ts.size() / sum, ts[int(ts.size() * .99)], ts[-1], ts.filter(func(t): return t > 33.4).size(), ts.size(), tri, dc])
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, a[1]]); quit(); return
	g.set_physics_process(false); g.set_process(false); g.me.hidden = true; g.people.draw(); g.cam.fov = 62
	for k: String in a[1].split(","):
		var p: Vector3 = V[k][0]; root.disable_3d = true; C.stream(p.x, p.z, true)
		var idle := 0
		for q in 9000: # 조각이 다 올 때까지. 화면은 그리지 않는다
			C.stream(p.x, p.z); await process_frame
			idle = idle + 1 if C.live.values().all(func(e): return e.job < 0) else 0
			if idle > 12: break
		root.disable_3d = false; g.cam.position = p; g.cam.look_at(V[k][1]); g.cam_pos = p; await frames(4); await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, k]); print("shot ", k, " fps ", Engine.get_frames_per_second(), " 삼각형 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " 드로콜 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
