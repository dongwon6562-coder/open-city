extends SceneTree
## 오래 켜 두기: 섬 곳곳을 차로 달리며 날씨와 밤낮을 바꾸고 추격도 섞어, 메모리가 계속 느는지와 꺼지는지 본다. soak.gd [바퀴] [한 자리 초]
var g; var K; var W
func _initialize() -> void: _run.call_deferred()
func mb() -> Array:
	var o := []; OS.execute("ps", ["-o", "rss=", "-p", str(OS.get_process_id())], o); return [roundi(OS.get_static_memory_usage() / 1048576.0), roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), int(str(o[0]).strip_edges()) / 1024 if o else 0, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var N := int(a[0]) if a.size() else 3; var T := float(a[1]) if a.size() > 1 else 8.0; seed(11); root.get_node("Sfx").enabled = false; W = load("res://scripts/world.gd"); DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); K = g.cars; var first := []; var last := []
	var at := []; for v in [Vector2(40, -60), Vector2(620, -6720), Vector2(-2300, -6000), Vector2(2900, -1750), Vector2(150, 1160), Vector2(-3100, -4900), Vector2(800, 540), Vector2(-600, 300)]:
		var b = null; for e in W.edges: if e.k in ["st", "main", "road", "dirt", "hw"] and e.len > 90 and (b == null or e.at(e.len / 2)[0].distance_squared_to(v) < b.at(b.len / 2)[0].distance_squared_to(v)): b = e
		at.append(b)
	for r in N:
		for i in at.size():
			var l = K.lane_at(at[i], 1.0, 30, 0); g.weather.set_kind(["clear", "rain"][(i + r) % 2], true); g.hour = [13.0, 22.0, 18.5][(i + r) % 3]; g.clear_stars(); g.respawn(l[0]); var c = K.make("sedan", l[0].x, l[0].y, atan2(l[1].x, l[1].y)); c.lock = false; g._enter(c); g.enter_t = 0; K.join_lane(c); if i % 3 == 0: g.heat = 4.5; g._set_stars(4)
			var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < T * 1000:
				if g.car == c: c.mode = "flee"; K.drive_lane(c, 1 / 60.0); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake; g.health = 100; c.hp = c.spec.hp; g.bust = 0
				await process_frame
			var m := mb(); if r == mini(1, N - 1): first.append(m)
			if r == N - 1: last.append(m)
			print("달리기 추격 %d-%d 게임 %dMB 그림 %dMB 앱 %dMB 물건 %d 마디 %d" % [r, i, m[0], m[1], m[2], m[3], m[4]])
	var s := [0, 0, 0, 0, 0]; for i in first.size(): for k in 5: s[k] += (last[i][k] - first[i][k]) / float(first.size())
	print("%s 두 바퀴째와 마지막 바퀴의 차이(자리 평균): 게임 %+.0fMB 그림 %+.0fMB 앱 %+.0fMB 물건 %+.0f 마디 %+.0f" % ["실패" if s[0] > 40 or s[1] > 60 else "통과", s[0], s[1], s[2], s[3], s[4]]); OS.kill(OS.get_process_id())
