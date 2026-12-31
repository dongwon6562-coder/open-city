extends SceneTree
## 낚시, 모닥불, 온천, 의원에서 깨어나기를 사람처럼 해 본다: outdoors.gd
var g; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await process_frame
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	seed(5); root.get_node("Sfx").enabled = false; g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); var W = load("res://scripts/world.gd"); var O = g.outdoors; g.hour = 14.0
	for i in [0, 4]:
		var p: Dictionary = W.piers[i]; var a: Vector2 = p.a - p.d * 3; g.respawn(a); await wait(40); g.cam_yaw = atan2(p.d.x, p.d.y)
		for q in 900: # 부두 끝까지 걷는다
			g.people.move(g.me, p.d.x, p.d.y, 5.0, 1 / 60.0); await process_frame
			if O.label() == "낚시하기": break
		ok(O.label() == "낚시하기", "%s 끝까지 걸어감 y=%.2f" % [p.name, g.me.y]); await wait(20); O.use(); ok(O.st == "wait", "낚시 시작"); var got := 0; var was := ""
		for q in 60 * 100:
			await process_frame
			if O.st == "bite": O.use()
			elif O.st == "reel" and q % 12 == 0 and O.tight < .72 and O.run <= 0: O.use()
			if O.st == "show" and was != "show": got += 1
			was = O.st
			if got >= 3: break
		ok(got >= 2, "물고기 %d마리 종류 %d" % [got, O.kinds()]); O._end()
	var C = root.get_node("City")
	for f in O.fires:
		var to: Vector2 = f[0] + Vector2(3, 0) # 바위나 의자가 없는 쪽에 선다
		for k in 8:
			var v: Vector2 = f[0] + Vector2.from_angle(k * TAU / 8) * 3; C.stream(v.x, v.y, true)
			if C.hits(v.x, v.y, .34, C.ground(v.x, v.y) + .5).is_empty() and not C.solid_at(v.x, v.y, C.ground(v.x, v.y) + .9, false): to = v; break
		g.respawn(to); await wait(20); var h: float = g.hour; g.health = 40; var K = g.camp; ok(O.label() != "" or K.label() == "불가에 앉기", "쉬는 곳 " + O.label() + K.label())
		if f[3]: K.use(); await wait(3); K.guest = {}; g.jobs.rec["guest"] = int((g.clock + 6) / 24); K._sleep()
		else: O.use()
		await wait(5); ok(g.health > 90 and g.hour != h, "쉬고 나서 %.1f시" % g.hour)
	g.respawn(Vector2(620, -6720)); await wait(10); var at: Vector2 = g._nearest(load("res://scripts/town.gd").hospital, "clinic"); ok(at.distance_to(Vector2(620, -6720)) < 400, "가까운 의원 %s" % at)
	print("끝남 실패 %d" % bad); quit()
