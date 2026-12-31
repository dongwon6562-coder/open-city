extends "res://tests/hunt.gd"
## 밤 숲의 속도(그림 필요): 빈 숲, 야영과 모닥불, 늑대 다섯과 빛나는 발자국까지. "달리기 숲 이름 fps"
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true; seed(11); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); A = g.animals; H = g.hunt; K = g.camp; g.weather.set_kind("clear", true); g.hour = 22.0
	var v := flat(); await to(v, 60); clean(); g.hud.fade = 0; root.disable_3d = false; await _time("빈 숲")
	K._build(Vector2(g.px, g.pz) + Vector2(1.7, 0), PI / 2); K._sit(); K._ask = 99.0; await _time("야영")
	var h := {c = v, a = 0.0, w = 20.0, d = 20.0, l = [], pen = false}
	for q in 5: var b = beast(7, 7.0 + q, g.cam_yaw + PI); b.x += (q - 2) * 2.0; b.herd = h; h.l.append(b); b.st = "rest"; b.t = 99.0; b.wary = -9
	for q in 60: H.drop(v + Vector2(q % 10 - 5, q / 10 - 3) * 1.3, .2)
	await _time("야영과 늑대 다섯"); OS.kill(OS.get_process_id())
func _time(n: String) -> void:
	for i in 40: await process_frame
	var t0 := Time.get_ticks_usec(); var l := t0; var worst := 0
	for i in 240: await process_frame; var t := Time.get_ticks_usec(); worst = maxi(worst, t - l); l = t
	print("달리기 숲 %s %.1f fps, 가장 느림 %dms" % [n, 240e6 / (l - t0), worst / 1000])
