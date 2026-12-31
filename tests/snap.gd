extends SceneTree
## 아무 자리나 찍는 사진기(그림 필요). snap.gd 폴더 시각 자리,… [날씨]
##   자리 = L부지번호_거리_각도_높이 (부지 앞에서 각도만큼 돌아선 자리) 또는 x_z_방향_숙임_높이(모두 도 단위)
var g; var C; var W
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; seed(7)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); g.set_physics_process(false); g.hud.visible = false
	g.hour = float(a[1]); g.weather.set_kind(a[3] if a.size() > 3 else "clear", true); g.state = "play"; g.hour = float(a[1]); g._set_env(); await process_frame
	g.cam.attributes = null; root.disable_3d = true; g.process_mode = Node.PROCESS_MODE_DISABLED; var c := Camera3D.new(); root.add_child(c); c.far = 6000; c.fov = 60; c.current = true
	for t in a[2].split(","):
		var v := t.trim_prefix("L").split_floats("_"); var at: Vector3; var to: Vector3
		if t.begins_with("L"):
			var l: Array = W.lots[int(v[0])]; var y: float = l[6]; var an: float = l[2] + deg_to_rad(v[2]); to = Vector3(l[0], y + 3, l[1]); at = Vector3(l[0] + sin(an) * v[1], 0, l[1] + cos(an) * v[1]); at.y = maxf(y, W.land(at.x, at.z)) + v[3]
		else: at = Vector3(v[0], W.land(v[0], v[1]) + v[4], v[1]); to = at + Vector3(sin(deg_to_rad(v[2])), -tan(deg_to_rad(v[3])), cos(deg_to_rad(v[2])))
		C.stream(at.x, at.z, true); for i in 45: C.stream(at.x, at.z); await process_frame
		for i in 30: C.update_lawn(at)
		c.global_position = at; c.look_at(to); C.root.visible = true
		if g.hour > 19.6 or g.hour < 5.6: # 서 있는 불빛은 뒤에서 계산이 끝나야 켜진다
			for i in 60: load("res://scripts/lamps.gd").tick(.1, 1.0, at, -c.global_basis.z, true, [], g.weather.wet); await process_frame
		root.disable_3d = false; for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], t], .9); root.disable_3d = true
	OS.kill(OS.get_process_id()) # quit()은 순간 이동 뒤에 가끔 끝나지 않는다
