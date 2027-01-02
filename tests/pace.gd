extends SceneTree
## 자리마다 한 장 그리는 데 걸리는 시간을 잰다(그림 필요). pace.gd [장 수] [모드,모드…(lumen)] [아이폰 크기면 1002]  → "달리기 이름 fps cpu ms gpu ms 세모"
const AT := [["공원", -60, -380, 190], ["공장", 805, 560, -120], ["컨테이너", 760, 545, 90], ["솔숲", -3112, -4990, 150], ["흙길", 2098, -3876, -26], ["도심", 40, -60, 20]]
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var N := int((OS.get_cmdline_user_args() + PackedStringArray(["240"]))[0]); var C = root.get_node("City"); var W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; seed(7); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	DirAccess.remove_absolute("user://save.json")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); g.set_physics_process(false); g.hour = 12.0; g.weather.set_kind("clear", true); await process_frame
	g.process_mode = Node.PROCESS_MODE_DISABLED; var c := Camera3D.new(); root.add_child(c); c.far = 6000; c.fov = 60; c.current = true; var v := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(v, true)
	var ar := OS.get_cmdline_user_args(); var modes := ar[1].split(",") if ar.size() > 1 else PackedStringArray([""]); if ar.size() > 2: root.scaling_3d_scale = minf(2.0, float(ar[2]) / root.size.y); print("달리기 숲 크기 ", root.size, " x", snappedf(root.scaling_3d_scale, .01), " ", RenderingServer.get_current_rendering_method())
	for p in AT if ar.size() < 2 else AT.filter(func(q): return q[0] in ["공원", "도심"]):
		C.stream(p[1], p[2], true); c.global_position = Vector3(p[1], W.land(p[1], p[2]) + 2.2, p[2]); c.rotation = Vector3(-.06, deg_to_rad(p[3] + 180.0), 0)
		root.disable_3d = true; for i in 60: C.stream(p[1], p[2]); await process_frame
		root.disable_3d = false
		for mo in modes:
			if mo != "": load("res://scripts/lumen.gd").put(g.lumen, g.env, root, mo); C.set_wet(1.0 if "gloss" in mo or "비" in mo else 0.0)
			for i in mini(N, 30): await process_frame
			var t0 := Time.get_ticks_usec(); var gp := 0.0; var cp := 0.0; var n := 0
			while n < N and Time.get_ticks_usec() - t0 < 9000000: await process_frame; n += 1; gp += RenderingServer.viewport_get_measured_render_time_gpu(v); cp += RenderingServer.viewport_get_measured_render_time_cpu(v)
			print("달리기 숲 %s %s %.1ffps cpu %.1fms gpu %.1fms 세모 %dk 그리기 %d" % [p[0], mo, n * 1e6 / (Time.get_ticks_usec() - t0), cp / n, gp / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	OS.kill(OS.get_process_id())
