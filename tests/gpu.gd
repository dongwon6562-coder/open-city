extends SceneTree
## 무엇이 그래픽을 많이 쓰는지: 한 자리에 서서 종류마다 숨겨 보고 한 화면에 걸리는 시간을 잰다. godot --path . --rendering-method mobile -s tests/gpu.gd -- wood|town|farm|street
var g
func _initialize() -> void: _go.call_deferred()
func ms(n := 45) -> float: # 가운데값
	for i in 8: await process_frame
	var a := []; var t := Time.get_ticks_usec()
	for i in n: await process_frame; var u := Time.get_ticks_usec(); a.append((u - t) / 1000.0); t = u
	a.sort(); return a[n / 2]
func kind(q: GeometryInstance3D) -> String:
	var m = q.material_override
	if m == null:
		var me = q.multimesh.mesh if q is MultiMeshInstance3D and q.multimesh else q.mesh if q is MeshInstance3D else null
		if me and me.get_surface_count(): m = me.surface_get_material(0)
	return m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader.resource_path != "" else "그 밖"
func _go() -> void:
	var what: String = OS.get_cmdline_user_args()[0]; seed(4); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var W = load("res://scripts/world.gd"); var C = root.get_node("City")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; load("res://scripts/geo.gd").made = null; for i in 3: await process_frame
	g.start(); g.hour = 14.0; var v := Vector2.ZERO
	match what:
		"wood": for s in W.stops: if s.k == "glade" and v == Vector2.ZERO: v = s.at + Vector2(9, 0)
		"farm": for s in W.stops: if s.k == "farm" and v == Vector2.ZERO: v = s.at
		"town": v = load("res://scripts/town.gd").start
	if v != Vector2.ZERO: g.respawn(v)
	var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < 14000 and (Time.get_ticks_msec() - t < 4000 or C.live.values().any(func(q): return q.job >= 0)): await process_frame
	g.set_physics_process(false); var all := {}
	for q in root.find_children("*", "GeometryInstance3D", true, false): if q.is_visible_in_tree() and not q is Label3D: var k := kind(q); if not all.has(k): all[k] = []; all[k].append(q)
	print("종류 ", all.keys().map(func(k): return "%s %d" % [k, all[k].size()])); var b0 := await ms(80); var S := RenderingServer; var out := []; print("%s 기준 %.1fms  드로콜 %d  삼각형 %d만" % [what, b0, S.get_rendering_info(S.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), S.get_rendering_info(S.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 10000])
	for k in all:
		for q in all[k]: q.visible = false
		var d0: int = S.get_rendering_info(S.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); var m := await ms(); var dc: int = S.get_rendering_info(S.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); for q in all[k]: if is_instance_valid(q): q.visible = true
		out.append([b0 - m, "%s %d개(드로콜 %d)" % [k, all[k].size(), d0 - dc]])
	var vp := root; var set_ := func(n: String, on: Callable, off: Callable) -> void: on.call(); var m := await ms(); off.call(); out.append([b0 - m, n])
	await set_.call("[그림자]", func(): g.sun.shadow_enabled = false, func(): g.sun.shadow_enabled = true)
	await set_.call("[번짐]", func(): g.env.glow_enabled = false, func(): g.env.glow_enabled = true)
	await set_.call("[MSAA]", func(): vp.msaa_3d = 0, func(): vp.msaa_3d = 1)
	var sc := vp.scaling_3d_scale; await set_.call("[해상도 절반]", func(): vp.scaling_3d_scale = sc / 2, func(): vp.scaling_3d_scale = sc)
	await set_.call("[화질 낮은 셰이더]", func(): S.global_shader_parameter_set("detail_k", .25), func(): S.global_shader_parameter_set("detail_k", 1.0))
	var b1 := await ms(80); out.sort_custom(func(p, q): return p[0] > q[0]); print("  다시 기준 %.1fms" % b1)
	for q in out: print("  %+.1fms  %s" % q)
	quit()
