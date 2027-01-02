extends SceneTree
## 아무 자리나 찍는 사진기(그림 필요). snap.gd 폴더 시각 자리,… [날씨] [lumen: ao+il+ssr+taa]
##   Mdt_3_4_1.5_x_z = x, z 둘레에 놓인 것(dt, fall, twig, fern, shrub 따위)의 세 번째를 4m 떨어져 1.5m 높이에서
##   자리 = L부지번호_거리_각도_높이 (부지 앞에서 각도만큼 돌아선 자리) 또는 x_z_방향_숙임_높이(모두 도 단위)
var g; var C; var W
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; seed(7)
	DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); g.set_physics_process(false); g.hud.visible = false
	g.hour = float(a[1]); g.weather.set_kind(a[3] if a.size() > 3 else "clear", true); g.state = "play"; g.hour = float(a[1]); g._set_env(); await process_frame
	if a.size() > 4 and a[4] != "-": load("res://scripts/lumen.gd").put(g.lumen, g.env, root, a[4])
	g.cam.attributes = null; root.disable_3d = true; g.process_mode = Node.PROCESS_MODE_DISABLED; var c := Camera3D.new(); root.add_child(c); c.far = 6000; c.fov = 60; c.current = true
	for t in a[2].split(","):
		var v := t.trim_prefix("L").split_floats("_", true); var at: Vector3; var to: Vector3
		if t.begins_with("L"):
			var l: Array = W.lots[int(v[0])]; var y: float = l[6]; var an: float = l[2] + deg_to_rad(v[2]); to = Vector3(l[0], y + 3, l[1]); at = Vector3(l[0] + sin(an) * v[1], 0, l[1] + cos(an) * v[1]); at.y = maxf(y, W.land(at.x, at.z)) + v[3]
		elif t.begins_with("E"): # E길_거리_옆_높이_숙임: 길 위에 서서 길을 따라 본다(거리가 음수면 거꾸로)
			var e := t.substr(1).split_floats("_", true); var G = W.edges[int(e[0])]; var q0: Vector2 = G.at(absf(e[1]))[0]; var q1: Vector2 = G.at(absf(e[1]) + signf(e[1]) * 8)[0]; var f := (q1 - q0).normalized(); var s := q0 + Vector2(-f.y, f.x) * e[2]; at = Vector3(s.x, W.land(s.x, s.y) + e[3], s.y); to = at + Vector3(f.x, -tan(deg_to_rad(e[4])), f.y)
		elif t.begins_with("M"):
			var e := t.substr(1).split("_"); C.stream(float(e[4]), float(e[5]), true); var got := []
			for i in 60: C.stream(float(e[4]), float(e[5])); await process_frame
			for k in C.live: if C.live[k] and C.live[k].full: for m in C.live[k].full.root.get_children(): if m is MultiMeshInstance3D and m.multimesh.mesh == C.shared[e[0]]: for i in m.multimesh.instance_count: got.append(m.multimesh.get_instance_transform(i).origin)
			var hub := Vector3(float(e[4]), 0, float(e[5])); got.sort_custom(func(p, q): return Vector2(p.x - hub.x, p.z - hub.z).length() < Vector2(q.x - hub.x, q.z - hub.z).length()); to = got[int(e[1])]; print("찍음 ", t, " ", to, " / ", got.size()); at = to + Vector3(.7, 0, .7) * float(e[2]); at.y = maxf(W.land(at.x, at.z), to.y) + float(e[3])
		else: at = Vector3(v[0], W.land(v[0], v[1]) + v[4], v[1]); to = at + Vector3(sin(deg_to_rad(v[2])), -tan(deg_to_rad(v[3])), cos(deg_to_rad(v[2])))
		C.stream(at.x, at.z, true); for i in 45: C.stream(at.x, at.z); await process_frame
		for i in 30: C.update_lawn(at)
		c.global_position = at; c.look_at(to); C.root.visible = true
		if g.hour > 19.6 or g.hour < 5.6: # 서 있는 불빛은 뒤에서 계산이 끝나야 켜진다
			for i in 60: load("res://scripts/lamps.gd").tick(.1, 1.0, at, -c.global_basis.z, true, [], g.weather.wet); await process_frame
		g.px = at.x; g.pz = at.z; g.snap_eye = true; g._set_env(); g._lights(.05); C.set_wet(g.weather.wet); if "lumen" in g: g.lumen.wetness(g.weather.wet, false)
		 RenderingServer.global_shader_parameter_set("rain_k", g.weather.rain) # 놀 때와 같은 밝기와 젖은 길
		root.disable_3d = false; var sets := OS.get_environment("SETS").split("|") # SETS="mo=smaa|ex=1.1 ct=1.3 hz=.002": 한 자리를 설정만 바꿔 가며 여러 장
		for si in sets.size():
			g.snap_eye = true; g._set_env(); g._lights(.05)
			for kv in sets[si].split(" ", false):
				var k := kv.get_slice("=", 0); var x := kv.get_slice("=", 1)
				match k:
					"mo": load("res://scripts/lumen.gd").put(g.lumen, g.env, root, x)
					"ex": g.env.tonemap_exposure *= float(x)
					"ct": g.env.tonemap_agx_contrast = float(x)
					"sa": g.env.adjustment_saturation = float(x)
					"am": g.env.ambient_light_energy *= float(x)
					"su": g.sun.light_energy *= float(x)
					_: g.lumen.mat.set_shader_parameter(k, float(x))
			if g.night > .2: for i in 60: load("res://scripts/lamps.gd").tick(.1, 1.0, at, -c.global_basis.z, true, [], g.weather.wet); await process_frame
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s%s.jpg" % [a[0], t, "" if si == 0 else "-%d" % si], .9)
		root.disable_3d = true
	OS.kill(OS.get_process_id()) # quit()은 순간 이동 뒤에 가끔 끝나지 않는다
