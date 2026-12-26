extends SceneTree
## 켤 때 어디서 오래 멈추는지: godot --path . --rendering-method mobile -s tests/boot.gd -- base|nowarm|nosky|noshade|noglow|low. 0.12초 넘은 화면을 때와 함께 적는다
const KEYS := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var how: String = OS.get_cmdline_user_args()[0]; var geo = load("res://scripts/geo.gd"); var t0 := Time.get_ticks_msec(); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	printerr("엔진 켜짐 %.1f초" % (t0 / 1000.0)); var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; printerr("장면 만듦 %.1f초" % (Time.get_ticks_msec() / 1000.0))
	match how:
		"nowarm": geo.made = null
		"nosky": g.env.background_mode = Environment.BG_COLOR; g.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; g.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		"noshade": g.sun.shadow_enabled = false
		"noglow": g.env.glow_enabled = false
		"lowshow": root.scaling_3d_scale = .3
		"low": root.scaling_3d_scale = .3
	var tl := Time.get_ticks_usec(); var n := 0; var was := [0, 0, 0, 0]; var bad := 0; var warm := 0; var played := false; var begin := Time.get_ticks_msec(); var slow := 0.0; var late := 0.0
	while Time.get_ticks_msec() - begin < 22000:
		await process_frame
		var now := Time.get_ticks_usec(); var dt := (now - tl) / 1e6; tl = now; n += 1
		if geo.made == null and warm == 0: warm = n; printerr("준비 끝: %d번째 화면, %.1f초" % [n, (Time.get_ticks_msec() - begin) / 1000.0])
		if not played and Time.get_ticks_msec() - begin > 5000 and (g.ready_k >= 1 or Time.get_ticks_msec() - begin > 15000): played = true; printerr("시작 누름 %.1f초" % ((Time.get_ticks_msec() - begin) / 1000.0)); g.start()
		if how == "lowshow" and g.ready_k >= 1 and root.scaling_3d_scale < .5: root.scaling_3d_scale = .85
		if dt > .12:
			bad += 1; slow += dt; late += dt if played else 0.0; var k := KEYS.map(func(q): return int(Performance.get_monitor(q))); printerr("  %d번째 %.2f초 (때 %.1f) 파이프라인 %s 불빛 %d 조각 %d" % [n, dt, (Time.get_ticks_msec() - begin) / 1000.0, str(range(4).map(func(i): return k[i] - was[i])), g.lit, root.get_node("City").live.size()]); was = k
	printerr("부팅 %s: 화면 %d장, 0.12초 넘은 것 %d번 모두 %.1f초, 시작 뒤 %.1f초" % [how, n, bad, slow, late]); quit()
