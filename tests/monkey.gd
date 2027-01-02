extends SceneTree
## 아무 버튼이나 누르며 오래 놀아 보고 이상한 일을 찾는다: godot --headless --path . --fixed-fps 60 -s tests/monkey.gd -- [씨앗] [놀이 초] [horse: 말을 자주 태운다 | guns: 총을 들고 경찰과 싸운다 | air: 헬기와 비행기를 태운다]
var g; var h; var C; var W; var rng := RandomNumberGenerator.new(); var seen := {}; var last := []; var slow := []; var _ms := []
func _initialize() -> void: _go.call_deferred()
func touch(i: int, p: Vector2, on := true) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; h._input(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = rel; h._input(e)
func did(s: String) -> void: last.append(s); if last.size() > 6: last.pop_front()
func odd(k: String, more := "") -> void:
	seen[k] = seen.get(k, 0) + 1
	if seen[k] <= 2: print("이상  %s  %s  %.1f초 자리 (%.1f, %.1f, %.1f) 차 %s 방 %s  한 일 %s" % [k, more, Engine.get_physics_frames() / 60.0, g.px, g.me.y, g.pz, g.car.type if g.car else "-", g.rooms.cur != null, last])
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() else 1; rng.seed = sd; seed(sd); var secs := float(a[1]) if a.size() > 1 else 240.0
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); W = load("res://scripts/world.gd")
	g = load("res://main.tscn").instantiate(); root.add_child(g); h = g.hud; g.auto_quality = false; for i in 5: await physics_frame
	g.start(); g.cash = 30000; for w in ["bat", "pistol"]: g.fight.give(w, 90)
	var n0 := 0; var still := 0.0; var at := Vector2.ZERO; var act := 0.0; var hop := 0.0; var wait := 0.0; var t0 := Time.get_ticks_msec(); var f0 := Engine.get_physics_frames()
	while (Engine.get_physics_frames() - f0) / 60.0 < secs and Time.get_ticks_msec() - t0 < int(OS.get_environment("WALL") if OS.has_environment("WALL") else "100000"):
		var u := Time.get_ticks_usec(); var pv := Vector2(g.px, g.pz); await physics_frame; await process_frame; var ms := (Time.get_ticks_usec() - u) / 1000.0
		if ms > 120 and hop < 19.5: slow.append("%.0fms %s 옮김 %.0fm" % [ms, last.slice(-2), pv.distance_to(Vector2(g.px, g.pz))])
		var dt := 1 / 60.0; act -= dt; hop -= dt
		_ms.append(ms)
		if _ms.size() >= 18000: # 5분마다 상태 (오래 돌릴 때)
			_ms.sort(); var P := func(k: int) -> int: return int(Performance.get_monitor(k))
			print("상태 %d분  평균 %.1fms  95%% %.1fms  메모리 %dMB  물건 %d  노드 %d  떠도는 노드 %d  사람 %d  차 %d  돈 %d" % [(Engine.get_physics_frames() - f0) / 3600, _ms.reduce(func(q, w): return q + w) / _ms.size(), _ms[int(_ms.size() * .95)], P.call(Performance.MEMORY_STATIC) / 1048576, P.call(Performance.OBJECT_COUNT), P.call(Performance.OBJECT_NODE_COUNT), P.call(Performance.OBJECT_ORPHAN_NODE_COUNT), g.people.list.size(), g.cars.list.size(), g.cash]); _ms.clear()
		if h.shop:
			var it: Array = g.shops.items().filter(func(e): return e.f != null); wait += dt
			if wait > .6 or it.is_empty(): wait = 0; did("가게 닫기"); h.close_shop()
			elif rng.randf() < .2: var e = it[rng.randi() % it.size()]; did("가게 " + e.n); e.f.call()
			continue
		if g.story.ask.size(): var pk := rng.randi() % 2; did("물음 %s %d" % [g.story.ask.t, pk]); g.story.pick(pk); continue
		if a.size() > 2 and a[2] == "story" and not g.story.on() and rng.randf() < .01: var mn := rng.randi() % 5; did("미션 %d" % mn); g.clear_stars(); g.story.begin(mn, true); if g.story.on() and rng.randf() < .7: g.story.end_talk(); g.story.bi = rng.randi() % (g.story.m_().beats.size() - 1); g.story.next()
		if h.menu: if rng.randf() < .1: h.close_menu()
		if h.menu: continue
		if hop <= 0 and g.state == "play": # 다른 곳으로
			hop = rng.randf_range(14, 24); for i in 12: touch(i, Vector2.ZERO, false)
			var k := rng.randi() % 5; var p: Vector2
			match k:
				0: p = g.rooms.list[rng.randi() % g.rooms.list.size()].at
				1: p = g.shops.places[rng.randi() % g.shops.places.size()].at
				2: p = W.stops[rng.randi() % W.stops.size()].c
				3: var s = C.subs[rng.randi() % C.subs.size()] if C.subs.size() else null; p = Vector2(s.x, s.z) if s is Vector3 or s is Dictionary and s.has("x") else W.edges[rng.randi() % W.edges.size()].at(5.0)[0]
				4: var e = W.edges[rng.randi() % W.edges.size()]; p = e.at(e.len * rng.randf())[0]
			did("이동%d" % k); g.respawn(p); at = p; g.hour = rng.randf() * 24; if rng.randf() < .3: g.weather.set_kind(["clear", "rain", "fog"][rng.randi() % 3], true)
			if not C.hits(g.px, g.pz, .3, g.me.y + .5).is_empty(): odd("옮긴 자리가 막혀 있음", str(k))
			if rng.randf() < .5: var c = g.cars.make(["sedan", "sport", "truck", "taxi", "van"][rng.randi() % 5], g.px + 3, g.pz, rng.randf() * TAU, "park"); c.y = C.ground(c.x, c.z)
			if a.has("guns"):
				g.health = 100.0; g.fight.give("pistol", 60); if not g.car and not g.saddle.on: g.fight.weapon = "pistol"
				if not g.me.inside: g._set_stars(3 + rng.randi() % 2); g.heat = g.stars
				if not g.me.inside: for q in 6:
					var v := Vector2(g.px + rng.randf_range(-14, 14), g.pz + rng.randf_range(-14, 14)); var y: float = C.ground(v.x, v.y, g.me.y); if C.hits(v.x, v.y, .4, y + .5).size() or C.solid_at(v.x, v.y, y + .9, false) or C.blocked(g.px, g.pz, v.x, v.y, 1.0, g.me.y, y): continue
					g.people.make(["foe", "cop"][q % 2], v.x, v.y).weapon = "pistol"
			if a.has("air") and not g.car and not g.me.inside and not g.saddle.on:
				var t: String = ["chop", "chop", "prop"][rng.randi() % 3]; var c = g.cars.make(t, g.px, g.pz, rng.randf() * TAU, "player"); g.car = c; g.me.hidden = true; c.driver = true; c.y = C.ground(g.px, g.pz) + [60.0, 150.0, 330.0][rng.randi() % 3]; c.grounded = false; c.rot = 1.0; c.aspd = 50.0; c.vx = c.fwd().x * 30; c.vz = c.fwd().y * 30; did("하늘 " + t); if rng.randf() < .3: g._set_stars(3)
			if a.has("horse") and C.hits(g.px + 1.2, g.pz, .8, g.me.y + .5).is_empty(): await physics_frame; var b = g.animals.make(1, g.px + 1.2, g.pz, rng); b.herd = {}; b.pal = 99.0; b.d = 1.2; if rng.randf() < .8: g.saddle.mount(b)
			still = 0; continue
		if act <= 0 and g.state == "play":
			act = rng.randf_range(.1, .9); var r := rng.randf()
			if r < .4:
				touch(0, Vector2.ZERO, false); var o := Vector2(200, 500); touch(0, o)
				if rng.randf() < .85: drag(0, o + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20, 130), Vector2.ONE)
			elif r < .5:
				touch(1, Vector2(700, 250)); drag(1, Vector2(800, 250), Vector2(rng.randf_range(-300, 300), rng.randf_range(-60, 60))); touch(1, Vector2.ZERO, false)
			else:
				var P: Dictionary = h._pads(); var ks := P.keys(); if g.car: ks += ["gas", "gas", "gas"]
				if ks.is_empty(): did("화면 누르기"); touch(2, Vector2(640, 300)); touch(2, Vector2.ZERO, false); continue # 대화 장면
				if ks.has("shop"): ks += ["shop", "shop"]
				var k: String = ks[rng.randi() % ks.size()]; did(k); var i := 2 + rng.randi() % 4; touch(i, Vector2.ZERO, false); touch(i, P[k][0])
				if rng.randf() < .45: touch(i, Vector2.ZERO, false)
			if rng.randf() < .01 and not h.shop: did("메뉴"); h.open_menu()
		# 있을 수 없는 일
		var m = g.me; if not (is_finite(g.px) and is_finite(g.pz) and is_finite(m.y) and is_finite(g.cam.position.x) and is_finite(g.cam_yaw)): odd("숫자가 아님"); break
		if g.saddle.on and (g.car or m.inside or m.hidden or m.via or absf(m.y - g.saddle.on.y) > 1.5): odd("말 위에서 이상함", str([g.car != null, m.inside, m.hidden, m.via, m.y - g.saddle.on.y]))
		if not g.saddle.on and m.ride and not g.car: odd("내렸는데 탄 자세")
		if m.hid and (g.cover.on.is_empty() or g.car or g.saddle.on): odd("숨지 않았는데 숨은 자세")
		for p in g.people.list: if not p.sq.is_empty() and p.down <= 0 and not p.inside and C.solid_at(p.x, p.z, p.y + .9, false): odd("총 든 사람이 벽 속", "%s %s %.1f %.1f" % [p.kind, p.sq.st, p.x, p.z])
		if m.hidden and not g.car and not g.sights.ride and not g.metro.cur: odd("차 없이 안 보임")
		if g.car and (g.car.y < W.SEA - 6 or g.car.y < C.ground(g.car.x, g.car.z, g.car.y) - 1.5): odd("차가 땅 밑", "%.1f / %.1f" % [g.car.y, C.ground(g.car.x, g.car.z, g.car.y)])
		if not g.car and not m.inside and not g.sights.ride and m.y < C.ground(g.px, g.pz, m.y) - 1.0: odd("사람이 땅 밑", "%.1f / %.1f" % [m.y, C.ground(g.px, g.pz, m.y)])
		if not m.inside and g.state == "play" and not g.sights.ride and not g.car and C.solid_at(g.px, g.pz, m.y + .9): odd("벽 속에 있음", str((C.grid.get(Vector2i(floori(g.px / C.CELL), floori(g.pz / C.CELL)), []) as Array).filter(func(k): return k.r <= 0 and m.y + .9 < k.h and m.y + .9 > k.y0 and absf(g.px - k.cx) < 12 and absf(g.pz - k.cz) < 12).map(func(k): return [k.cx, k.cz, k.hx, k.hz, k.y0, k.h, "공중" if m.air else ""])))
		if g.health <= 0 and g.state == "play": odd("체력 0인데 멀쩡함")
		if g.car and not g.cars.list.has(g.car): odd("없어진 차를 타고 있음")
		if paused and not h.menu and not h.shop: odd("이유 없이 멈춤")
		if g.people.list.size() > 90 or g.cars.list.size() > 60: odd("너무 많음", "%d명 %d대" % [g.people.list.size(), g.cars.list.size()])
		if h.stick.length() > .6 and not g.car and g.state == "play" and m.down <= 0 and not g.sights.ride and at.distance_to(Vector2(g.px, g.pz)) < .5 and not g.fight.guard: still += dt
		else: still = 0; at = Vector2(g.px, g.pz)
		if still > 6: odd("갇힘", "공중 %s" % m.air); still = 0
	print("끝 씨앗 %d: %.0f초 놀이, 마디 %d, 사람 %d, 차 %d, 이상 %s, 느린 화면 %d %s" % [sd, (Engine.get_physics_frames() - f0) / 60.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), g.people.list.size(), g.cars.list.size(), seen, slow.size(), slow.slice(0, 5)]); quit()
