extends SceneTree
## 물속 속도: godot --path . -s tests/dive.gd -- [시각]. 가라앉은 세 곳 둘레를 헤엄치며 화면 시간을 잰다
var g
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); for i in 5: await process_frame
	g.auto_quality = false; g.start(); g.weather.set_kind("clear", true); g.hour = float(a[0]) if a.size() else 13.0; g._set_env()
	for i: int in [0, 3, 1]:
		var W = load("res://scripts/world.gd"); var at: Vector2 = g.relics.WRECKS[i].at; g.respawn(at + Vector2(14, 0)); for q in 40: await process_frame
		g.me.x = at.x + 14; g.me.z = at.y; g.px = g.me.x; g.pz = g.me.z; g.moves.enter_water(g.me); g.me.mo.dip = 0.0; g.me.y = W.land(g.me.x, g.me.z) + 2.5
		var ts: Array[float] = []; var t0 := Time.get_ticks_msec(); var tl := Time.get_ticks_usec(); var tri := 0; var dc := 0; var eye := 0
		while Time.get_ticks_msec() - t0 < 14000:
			await process_frame; var now := Time.get_ticks_usec(); var dt := (now - tl) / 1000.0; tl = now; g.moves.air = 1.0; g.health = 100.0; g.stars = 0
			var to := at - Vector2(g.me.x, g.me.z); g.cam_yaw = atan2(to.x, to.y) + (1.35 if to.length() < 15 else .5); g.hud.stick = Vector2(0, -1); var h: float = g.me.y - W.land(g.me.x, g.me.z); g.hud.up = h < 2.0; g.hud.guard = h > 3.2
			if Time.get_ticks_msec() - t0 > 3000: ts.append(dt); eye += int(g.moves.eye); tri = maxi(tri, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); dc = maxi(dc, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var sum := 0.0; for t in ts: sum += t
		ts.sort(); print("달리기 물속 %s 평균 %.0ffps, 느린 1%% %.1fms, 가장 느림 %.1fms, 33ms 넘은 프레임 %d/%d, 삼각형 최대 %d, 드로콜 최대 %d, 잠김 %d%%" % [g.relics.WRECKS[i].n, 1000.0 * ts.size() / sum, ts[int(ts.size() * .99)], ts[-1], ts.filter(func(t): return t > 33.4).size(), ts.size(), tri, dc, eye * 100 / ts.size()])
	quit()
