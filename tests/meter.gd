extends SceneTree
## 속도 기록: 끊김을 적나, 꺼진 것을 알아보나
var g; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	root.get_node("Sfx").enabled = false; var P := "user://meter.json"; DirAccess.remove_absolute(P); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.ready_k = 1.0; var M = g.meter
	for i in 30: await process_frame
	M.clear(); M._moved = 0; for i in 600: M.step(.016)
	M.step(.5); g.weather.rain = 1.0; g.hour = 22; for i in 400: M.step(.02)
	ok(int(M.d.hn) == 1 and M.d.hitch[0][0] == 500, "끊김 %s" % [M.d.hitch]); ok(M.d.zone.size() == 2, "나눠 적기 %s" % [M.d.zone]); ok(M.d.open, "켜져 있음 표시")
	var again = load("res://scripts/meter.gd").new(); again.setup(g); ok(again.d.crash.size() == 1 and again.d.crash[0][2], "꺼진 뒤 다시 켜면 %s" % [again.d.crash]); ok(int(again.d.hn) == 1, "기록이 이어진다")
	again.d.open = true; again.notification(Node.NOTIFICATION_APPLICATION_PAUSED); var b = load("res://scripts/meter.gd").new(); b.setup(g); ok(b.d.crash.size() == 1, "홈으로 나간 것은 꺼진 것으로 세지 않는다")
	b.notification(Node.NOTIFICATION_APPLICATION_RESUMED); b._save = 0; b._mark(0); var e = load("res://scripts/meter.gd").new(); e.setup(g); ok(e.died and e.d.crash.size() == 2 and e.d.crash[1].size() == 13 and e.loop >= 1, "하던 일까지 %s" % [e.d.crash[-1]]); b = e
	b.d.crash.insert(0, ["도심", 3, true, 5, 900])
	for l in b.lines(): print("   ", l[0])
	print("끝남 실패 %d" % bad); quit(bad)
