extends SceneTree
## 공원 속도 재기(화면 필요, 옛 판도 됨): -s tests/park.gd -- 시각. 하버 파크 연못 둘레를 20초 동안 달리며 화면 속도를 잰다
var g; var W
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); W = load("res://scripts/world.gd"); g.auto_quality = false
	for i in 5: await process_frame
	g.start(); g.weather.set_kind("clear", true); g.hour = float(a[0]) if a.size() else 14.0; g._set_env(); g.health = 1e9; g.shops.max_hp = 1e9
	var c := Vector2(W.sites.pond[0], W.sites.pond[1]); g.respawn(c + Vector2(60, 0)); var t0 := Time.get_ticks_msec()
	var G = load("res://scripts/geo.gd")
	while Time.get_ticks_msec() - t0 < 8000 or (G.made != null and Time.get_ticks_msec() - t0 < 120000): await process_frame # 조각이 다 지어지고 재질 준비가 끝날 때까지
	print("준비 %d초" % ((Time.get_ticks_msec() - t0) / 1000)); t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000: await process_frame
	var ms := []; var off := 0; var n := 0; var slow := 0; var worst := 0; var tri := 0; var dc := 0; t0 = Time.get_ticks_usec(); var last := t0
	while last - t0 < 20000000:
		var k := (last - t0) / 20e6 * TAU; var p := c + Vector2(cos(k), sin(k)) * 62.0; g.me.x = p.x; g.me.z = p.y; g.px = p.x; g.pz = p.y; g.me.y = W.land(p.x, p.y); g.cam_yaw = -k; g.cam_free = 9
		if paused or Vector2(g.cam.global_position.x, g.cam.global_position.z).distance_to(p) > 40: off += 1
		await process_frame; var t := Time.get_ticks_usec(); n += 1; ms.append(t - last); worst = maxi(worst, t - last); slow += int(t - last > 33000); last = t
		tri = maxi(tri, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); dc = maxi(dc, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	ms.sort(); print("달리기 공원 %.1f fps, 가운데 화면 %.1fms, 33ms 넘은 화면 %d, 가장 느림 %dms, 삼각형 최대 %d, 드로콜 최대 %d" % [n * 1e6 / (last - t0), ms[ms.size() / 2] / 1000.0, slow, worst / 1000, tri, dc]); if off > n / 10: print("달리기 실패: 공원이 아닌 화면 %d/%d" % [off, n])
	quit(int(off > n / 10))
