extends SceneTree
## 멀리 순간 이동한 뒤의 멈춤을 잰다(Mac에서): -s tests/jump.gd -- [near|slow|plain]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var how: String = OS.get_cmdline_user_args()[0]; seed(3); root.get_node("Sfx").enabled = false; var C = root.get_node("City"); var t0 := Time.get_ticks_msec()
	DirAccess.remove_absolute("user://save.json")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	print("켜기 ", Time.get_ticks_msec() - t0, "ms"); while load("res://scripts/geo.gd").made != null: await process_frame
	print("준비 끝 ", Time.get_ticks_msec() - t0, "ms"); g.start(); g.weather.set_kind("clear", true); g.hour = 12.0; if how == "plain": g.sun.shadow_enabled = false
	RenderingServer.frame_pre_draw.connect(func(): C.at = 26); RenderingServer.frame_post_draw.connect(func(): C.at = 27)
	for v in [Vector2.ZERO, Vector2(0, -620), Vector2(620, -6720), Vector2(-240, -450), Vector2(150, 1160), Vector2(2900, -1750), Vector2(-240, -450)]:
		g.respawn(v); var a := []; var s := Time.get_ticks_msec(); var tl := Time.get_ticks_usec(); var big := []; var p0 := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE); var done := 0
		while Time.get_ticks_msec() - s < 8000:
			await process_frame; var n := Time.get_ticks_usec(); var ms := (n - tl) / 1000.0; tl = n; a.append(ms)
			if not done and C.live.values().all(func(e): return e.job < 0) and Time.get_ticks_msec() - s > 300: done = Time.get_ticks_msec() - s
			if ms > 150: big.append("%.0f(%.1f초 cpu %.0f gpu %.0f 준비 %.0f)" % [ms, (Time.get_ticks_msec() - s) / 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.get_frame_setup_time_cpu()])
		a.sort(); print("%s %s 화면 %d장, 가운데 %.1fms, 가장 긴 %.0f, 다 부름 %dms, 셰이더 %d, 삼각형 %d, 드로콜 %d, 영상메모리 %.0fMB 멈춤 %s" % [how, v, a.size(), a[a.size() / 2], a[-1], done, Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) - p0, RenderingServer.get_rendering_info(1), RenderingServer.get_rendering_info(2), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, big])
	quit()
