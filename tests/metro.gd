extends SceneTree
## 지하철을 오래 타고 내리며 메모리가 쌓이는지, 꺼지는지 본다: -s tests/metro.gd -- [몇 정거장] [몇 정거장마다 밖에 나가나] [씨앗] [snow]
var g; var M; var C; var top := [0, 0, 0]
func _initialize() -> void: _run.call_deferred()
func mb() -> Array:
	var f := FileAccess.open("/proc/self/statm", FileAccess.READ); var rss := int(f.get_line().split(" ")[1]) / 256 if f else 0
	return [roundi(OS.get_static_memory_usage() / 1048576.0), roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), rss]
func tick_() -> void:
	await physics_frame
	if Engine.get_physics_frames() % 15 == 0: var m := mb(); for k in 3: top[k] = maxi(top[k], m[k])
func put(x: float, z: float) -> void: g.me.x = M.cur.at.x + x; g.me.z = M.cur.at.y + z; g.me.speed = 0
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var N := int(a[0]) if a.size() else 8; var E := int(a[1]) if a.size() > 1 else 2; seed(int(a[2]) if a.size() > 2 else 1); DirAccess.remove_absolute("user://save.json"); C = root.get_node("City")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); M = g.metro; g.opt.tips = false; if "snow" in a: g.weather.turn(true, true)
	var S: Array = load("res://scripts/metro.gd").stations; g.hour = 17.5; g.respawn(S[0].at); for i in 120: await tick_()
	var first := []; var last := []; g.rooms.enter(S[0])
	for n in N:
		for i in 6000: await tick_(); if M.state == "open" and M.open > .9: break
		top = [0, 0, 0]; put(0, 9.4); var to: String = M.next.stop
		for i in 6000: await tick_(); g.health = 100; if M.cur.stop == to and M.state == "open" and M.open > .9: break
		if M.cur.stop != to: print("실패 도착 못 함 ", to, " ", M.state)
		put(0, 6.0); await tick_()
		if E and n % E == E - 1: put(-24, 2); await tick_(); g.rooms.leave(); for i in 400: await tick_()
		var m := mb(); print("역 %2d %s 게임 %d 그림 %d 앱 %d MB | 가장 클 때 %d %d %d | 물건 %d 마디 %d 떠돎 %d 사람 %d 조각 %d" % [n, to, m[0], m[1], m[2], top[0], top[1], top[2], Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), g.people.list.size(), C.live.size()])
		if n == N / 2: first = m
		last = m
		if E and n % E == E - 1: g.rooms.enter(M.at_stop(to))
	var d: int = last[0] - first[0]; print("%s 뒤 절반에 늘어난 메모리 %+dMB" % ["실패" if d > 60 else "통과", d]); quit(int(d > 60))
