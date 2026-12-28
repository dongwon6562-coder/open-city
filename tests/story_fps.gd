extends SceneTree
## 미션 장면의 속도: godot --path . -s tests/story_fps.gd -- [yard|roof|talk ...]. talk은 첫 미션의 대화 장면. 밤 창고와 옥상 총격에서 천천히 둘러보며 화면 시간을 잰다
var g
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _run() -> void:
	for i in 5: await process_frame
	g.auto_quality = false; g.start(); g.weather.set_kind("clear", true)
	for n in OS.get_cmdline_user_args():
		var S = g.story; var mi: int = {yard = 2, roof = 3, talk = 0}[n]; S.quit(); if n == "talk": g.hour = 15.0; g._set_env(); g.respawn(S.list[0].at)
		for q in 120: await process_frame
		S.begin(mi); if n != "talk": S.end_talk()
		var L: Array = S.list[mi].beats
		for k in L.size(): if (n == "roof" and L[k].k == "guns") or (n == "yard" and L[k].k == "set"): S.bi = k - 1; break
		if n != "talk": g.respawn(Vector2(716, 455) if n == "yard" else Vector2(-212, 500)); S.next(); g.hour = 23.0; g._set_env()
		for q in 60: await process_frame
		if S.ask.size(): S.pick(1)
		var ts: Array[float] = []; var t0 := Time.get_ticks_msec(); var tl := Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 14000:
			await process_frame; var now := Time.get_ticks_usec(); var dt := (now - tl) / 1000.0; tl = now; g.health = 100.0; g.cam_yaw += .008
			if n == "talk" and S.talk.is_empty(): S.quit(); S.begin(0)
			elif n != "talk" and S.held(): S.end_talk()
			if Time.get_ticks_msec() - t0 > 3000: ts.append(dt)
		var sum := 0.0; for t in ts: sum += t
		ts.sort(); print("달리기 미션 %s(%s, 사람 %d) 평균 %.0ffps, 느린 1%% %.1fms, 가장 느림 %.1fms" % [n, S.b.get("k", "없음") if S.on() else "끝", g.people.list.size(), 1000.0 * ts.size() / sum, ts[int(ts.size() * .99)], ts[-1]])
	quit()
