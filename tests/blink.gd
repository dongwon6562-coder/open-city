extends SceneTree
## 새까만 화면이 섞여 나오는지 본다(그림 필요). 길마다 카메라를 조금씩 움직이며 모든 화면을 꺼내 밝기를 잰다: blink.gd [길마다 장 수] [시작 길] [몇 길]
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args() + PackedStringArray(["60", "0", "4"]); var N := int(a[0]); if OS.get_cmdline_user_args().size() < 3: a = PackedStringArray(["60", "0", "4"])
	var C = root.get_node("City"); var W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; seed(7); DirAccess.remove_absolute("user://save.json"); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); g.set_physics_process(false); g.hud.visible = false; g.weather.set_kind("clear", true); g.state = "play"
	g.process_mode = Node.PROCESS_MODE_DISABLED; var c := Camera3D.new(); root.add_child(c); c.far = 6000; c.fov = 60; c.current = true
	var L := [9, 142, 424, 12, 19, 243, 365, 619]; var bad := 0; var all := 0; var t0 := Time.get_ticks_msec()
	for k in range(int(a[1]), mini(L.size(), int(a[1]) + int(a[2]))):
		var e = W.edges[L[k]]; var q0: Vector2 = e.at(30)[0]; var q1: Vector2 = e.at(38)[0]; var f := (q1 - q0).normalized(); g.hour = [13.0, 17.5, 9.0, 13.0][k % 4]; g.px = q0.x; g.pz = q0.y; g.snap_eye = true; g._set_env(); g._lights(.05); C.set_wet(float(k % 2)); if "lumen" in g: g.lumen.wetness(float(k % 2), false)
		C.stream(q0.x, q0.y, true); root.disable_3d = true
		for i in 45: C.stream(q0.x, q0.y); await process_frame
		root.disable_3d = false; var seen := []
		for i in N:
			var s := q0 + f * (i * .05) + Vector2(-f.y, f.x) * 4.0; c.global_position = Vector3(s.x, W.land(s.x, s.y) + 1.7, s.y); c.look_at(c.global_position + Vector3(f.x, .03, f.y).rotated(Vector3.UP, sin(i * .11) * .6)); await process_frame; await RenderingServer.frame_post_draw
			var m := root.get_texture().get_image(); m.resize(16, 9, Image.INTERPOLATE_LANCZOS); var v := 0.0; for x in 16: for y in 9: v += m.get_pixel(x, y).v / 144.0
			all += 1; if v < .03: bad += 1; seen.append(i)
		print("통과 두 길 %d: 까만 화면 %s (모두 %d장)" % [L[k], seen, N] if seen.is_empty() else "실패 두 길 %d: 까만 화면 %s (모두 %d장)" % [L[k], seen, N])
	print("무게 까만 화면 %d / %d, %.0f초" % [bad, all, (Time.get_ticks_msec() - t0) / 1000.0]); OS.kill(OS.get_process_id())
