extends RefCounted
## tests/care.gd가 게임을 띄운 뒤에 부르는 본문(이름을 그대로 쓰려면 오토로드 뒤에 읽어야 한다)
var g; var t0: SceneTree; var bad := 0
func ok(n: String, v: bool, more := "") -> void: print("  ", "통과" if v else "실패", " ", n, " ", more); bad += int(not v)
func frames(n: int) -> void: for i in n: await t0.process_frame
func run(tree: SceneTree, game) -> void:
	t0 = tree; g = game
	await frames(5); g.start(); g.jobs.rec = {}; await frames(20); var a := OS.get_cmdline_user_args(); var k: String = a[0] if a.size() else "shark"
	await call(k); print("care ", k, " 실패 ", bad); tree.quit(bad)
func deep() -> void:
	var at := Vector2.ZERO
	for r in range(200, 3000, 60): for q in 24: var v := Vector2(0, 1100) + Vector2.from_angle(q * TAU / 24) * r; if at == Vector2.ZERO and World.land(v.x, v.y) < World.SEA - 9 and not g.relics.near_wreck(v.x, v.y): at = v
	g.respawn(at); await frames(30); g.me.x = at.x; g.me.z = at.y; g.px = at.x; g.pz = at.y; g.moves.enter_water(g.me); g.health = 100.0; g.me.mo.dip = 0.0
func shark() -> void:
	await deep(); var S: Shark = g.relics.shark; g.set_physics_process(false); g.set_process(false); var was: float = g.health
	# 저절로 나타나는 때: 20분을 헤엄칠 때 몇 번
	var seen := 0; for q in 12000: S.tick(.1); if S.st != "" and S.cool < 100: seen += 1; S.st = ""; S.cool = 250.0; S.swum = 0.0
	ok("20분에 나타난 횟수", seen >= 1 and seen <= 6, str(seen))
	g.health = 100.0; S.come(); var log := {}; var t := 0.0
	while S.st != "" and t < 90: t += .02; S.tick(.02); log[S.st] = 1; g.me.x = g.px; g.me.z = g.pz
	ok("가만히 있으면 두 번 물고 떠난다", S.bites == 2 and log.has("rush"), "물림 %d, %.0f초, 체력 %.0f" % [S.bites, t, g.health]); ok("혼자서는 죽지 않는다", g.health > 20)
	g.health = 100.0; S.st = ""; S.come(); t = 0; var pushes := 0
	while S.st != "" and t < 90: t += .02; S.tick(.02); if S.can_push(): S.push(); pushes += 1
	ok("제때 밀치면 다치지 않고 쫓아낸다", g.health > 99 and pushes >= 1 and S.st == "", "밀침 %d, %.0f초" % [pushes, t])
	S.st = ""; S.come(); g.moves.stop(g.me); t = 0; while S.st != "" and t < 30: t += .02; S.tick(.02)
	ok("물에서 나오면 떠난다", S.st == "" and g.health > 99, "%.0f초" % t); ok("기록이 남는다", int(g.relics.rec().get("shark", 0)) == pushes)
	S.st = ""; await deep(); S.come(); S.st = "rush"; S._hit = false; S.p = S._me() + Vector3(2.6, 0, 0); S.v = Vector3(-3, 0, 0); ok("밀쳐내기 단추가 뜬다", g.hud._use_name() == "밀쳐내기", g.hud._use_name()); g.hud._use(); ok("단추로 밀친다", S.shoved == 1)
func tips() -> void:
	var G: Guide = g.guide; g.set_process(false); g.set_physics_process(false); g.hud._toast_t = 0; g.hud._title_t = 0; var got := []
	for q in 400: G.tick(.1); g.hud._toast_t = 0; if G.show_t > 0 and (got.is_empty() or got[-1] != G.text): got.append(G.text)
	ok("처음에 걷기 안내", got.size() > 0 and got[0] == Guide.TIPS.walk, str(got.size())); var n: int = got.size(); G._play = 80; G._wait = 0
	for q in 1200: G.tick(.1); g.hud._toast_t = 0; if G.show_t > 0 and got[-1] != G.text: got.append(G.text)
	var u := {}; for s in got: u[s] = 1
	ok("같은 말을 되풀이하지 않는다", u.size() == got.size(), "%d가지" % got.size()); ok("서 있기만 해도 쏟아지지 않는다", got.size() <= 5)
	for e: Array in [["fish", World.piers[0].a], ["court", World.courts[0].at], ["metro", Metro.stations[0].at], ["sea", Vector2.INF]]:
		g.jobs.rec = {"tip_walk": 1, "tip_menu": 1, "tip_car": 1, "tip_shop": 1, "tip_job": 1}; var v: Vector2 = e[1]; if v == Vector2.INF: v = World.keep(Relics.WRECKS[0].at.x, Relics.WRECKS[0].at.y)
		var hit := false; g.respawn(v); await frames(4)
		for q in 24: var o := v + Vector2.from_angle(q * 2.4) * q * .35; g.me.x = o.x; g.me.z = o.y; g.px = o.x; g.pz = o.y; g.me.y = City.ground(o.x, o.y); if G.want() == e[0]: hit = true
		ok("도움말 " + e[0], hit)
	g.opt.tips = false; G.show_t = 0; G._wait = 0; g.jobs.rec = {}; for q in 50: G.tick(.1)
	ok("끄면 안 나온다", G.show_t <= 0)
	for k: String in Guide.TIPS: var w: float = g.hud.txt.get_string_size(Guide.TIPS[k], 0, -1, 20).x + 116; if w > 1000: ok("글 길이 " + k, false, str(w))
func map() -> void:
	var G: Guide = g.guide; var u0 := Time.get_ticks_usec(); var L := G.things(); print("  목록 만들기 %.1fms" % ((Time.get_ticks_usec() - u0) / 1000.0))
	for e: Array in L:
		ok(e[0], e[2].size() > 0, "%d곳, %s" % [e[2].size(), e[1]]); if e[2].is_empty(): continue
		G.go(e[0], e[2]); var a = g.way_pt; ok("  길 안내", a != null and a.distance_to(G.near(e[2])[0]) < 60 , str(a)); G.go(e[0], e[2]); if e[2].size() > 1: ok("  다음 곳", g.way_pt != null and g.way_pt != a)
## 같은 곳들을 여러 바퀴 돌면(바다 밑, 도시, 지도, 상어) 메모리와 물체 수가 계속 느는지
func soak() -> void:
	var L := []; var W := [0, 3, 5]; var M := [Vector2(60, 60), Vector2(200, 320)]
	var laps := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 14
	var only: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	for lap in laps:
		if only == "town": W = []
		if only == "sea": M = []
		for i: int in W:
			var at: Vector2 = Relics.WRECKS[i].at; g.respawn(at + Vector2(9, 0)); await frames(12); g.me.x = at.x + 9; g.me.z = at.y; g.px = g.me.x; g.pz = g.me.z; g.moves.enter_water(g.me); g.me.mo.dip = 0.0; g.me.y = World.land(g.me.x, g.me.z) + 2; g.health = 100.0; g.moves.air = 1.0; g.relics.shark.come(); await _look(25); g.moves.stop(g.me)
		for v: Vector2 in M: g.respawn(v); await _look(25)
		g.hud.open_menu(); g.hud.todo = true; g.hud.queue_redraw(); await frames(2); g.hud.menu = false; g.get_tree().paused = false; await frames(3)
		var left: int = City._old.size(); for q in 400: if City._old.size() or City._soon.size(): await frames(1)
		if lap in [2, laps - 1]: _census()
		L.append([Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]); print("  바퀴 %d 물체 %d 자원 %d 노드 %d 메모리 %.0fMB 지울 것 %d 조각 %d 사람 %d 차 %d 떠도는 노드 %d" % [lap, L[-1][0], Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), L[-1][1], L[-1][2], left, City.live.size(), g.people.list.size(), g.cars.list.size(), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	_held()
	ok("물체가 쌓이지 않는다", L[-1][0] < L[laps / 2][0] * 1.12); ok("메모리가 쌓이지 않는다", L[-1][2] < L[laps / 2][2] * 1.05 + 5)
var _was := {}
func _census() -> void: # 늘어난 물체가 어디에 달려 있는지
	var n := {}; var todo := [g.get_tree().root]
	while todo.size():
		var q: Node = todo.pop_back(); var k := "%s/%s" % [str(g.get_path_to(q.get_parent())).left(40) if q.get_parent() and q.get_parent().get_child_count() < 4000 and not str(q.get_parent().name).begins_with("@") else str(q.get_parent().get_class()) if q.get_parent() else "", q.get_class()]; n[k] = n.get(k, 0) + 1; todo.append_array(q.get_children())
	if _was.size(): for k in n: if n[k] - _was.get(k, 0) > 15: print("  늘어남 ", k, " ", _was.get(k, 0), " → ", n[k])
	_was = n
## 약한 참조로 지켜본다: 게임 목록에서 빠졌는데도 살아 있으면 서로를 붙잡고 있는 것
var _w := {}
func _look(n: int) -> void:
	for q in n:
		await t0.process_frame
		for e: Array in [["사람", g.people.list], ["차", g.cars.list], ["조각", City.live.values().map(func(e): return e.full)], ["먼 조각", City.live.values().map(func(e): return e.lite)]]:
			for o in e[1]: if o is RefCounted: var i: int = o.get_instance_id(); if not _w.has(i): _w[i] = [e[0], weakref(o)]
func _held() -> void:
	var now := {}; for L: Array in [g.people.list, g.cars.list]: for o in L: now[o.get_instance_id()] = 1
	for e in City.live.values(): for b in [e.full, e.lite]: if b: now[b.get_instance_id()] = 1
	var n := {}; var all := {}; var ex := {}
	for i in _w: all[_w[i][0]] = all.get(_w[i][0], 0) + 1; var o = _w[i][1].get_ref(); if o and not now.has(i): n[_w[i][0]] = n.get(_w[i][0], 0) + 1; ex[_w[i][0]] = [o.get_reference_count(), o]
	var oc := {}; for i in Node.get_orphan_node_ids(): var o: Node = instance_from_id(i); if o and o.get_parent() == null: var k := "%s 자식 %d %s" % [o.get_class(), o.get_child_count(), str(o.get_script().resource_path) if o.get_script() else ""]; oc[k] = oc.get(k, 0) + 1
	for k in oc: if oc[k] > 2: print("  떠도는 ", k, " ", oc[k])
	print("  본 것 ", all, " 빠졌는데 살아 있는 것 ", n); for k in ex: print("   ", k, " 참조 ", ex[k][0])
