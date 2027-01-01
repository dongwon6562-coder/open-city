extends SceneTree
## 마구 해 보기: 지하철, 은행, 남의 집, 배, 말, 메뉴 단추, 저장과 이어 하기, 메모리 경고, 전화, 죽기까지 아무렇게나 섞어 오류(SCRIPT ERROR)를 찾는다
## godot --headless --path . --fixed-fps 60 -s tests/chaos.gd -- [씨앗] [놀이 초]. 벽시계로는 WALL 밀리초에 그친다
var g; var h; var C; var W; var K; var rng := RandomNumberGenerator.new(); var log_ := []
func _initialize() -> void: _go.call_deferred()
func touch(i: int, p: Vector2, on := true) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; h._input(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = rel; h._input(e)
func any(a: Array): return a[rng.randi() % a.size()] if a.size() else null
func did(s: String) -> void: print("%.0f %s" % [Engine.get_physics_frames() / 60.0, s])
func lift() -> void: for i in 12: touch(i, Vector2.ZERO, false)
func scene() -> float: ## 다른 곳에서 다른 일을. 머무는 시간을 돌려준다
	lift(); g.cash = any([0, 300, 50000]); g.hour = rng.randf() * 24; g.health = any([15.0, 100.0]); if rng.randf() < .5: g.weather.set_kind(any(W_()), rng.randf() < .5)
	if rng.randf() < .15: var s: int = rng.randi() % 3; g.weather.pick(s); did("계절 %d" % s)
	var k := rng.randi() % 19; var R = g.rooms; did("장면 %d" % k)
	match k:
		0, 1: var s = any(load("res://scripts/metro.gd").stations); g.respawn(s.at); await physics_frame; R.enter(s); return rng.randf_range(20, 70)
		2, 3:
			var p = any(R.doors); if p.k == "home": g.shops.homes[p.id] = true
			g.respawn(p.at); await physics_frame; g.heist.breaking = p.k == "bank" and rng.randf() < .5; R.enter(p); g.heist.breaking = false; if R.cur and p.k != "bank" and rng.randf() < .4: g.fight.weapon = "pistol"; R.start_rob()
			return rng.randf_range(10, 30)
		4: g.respawn(any(W.piers).a); return 20.0
		5: var p = any(W.piers); var o: Vector2 = p.a + p.d * (p.L + 14); var c = K.make(boat(), o.x, o.y, atan2(p.d.x, p.d.y), "park"); g.respawn(o); await physics_frame; c.lock = false; g._enter(c); return rng.randf_range(10, 30)
		6: var s = any(W.spots); g.respawn(Vector2(s[1], s[2])); return 20.0
		7:
			for q in 40: var v := Vector2(rng.randf_range(-4800, 4800), rng.randf_range(-7000, 1500)); if W.land(v.x, v.y) > 3: g.respawn(v); break
			await physics_frame; var b = g.animals.make(rng.randi() % 3, g.px + 1.5, g.pz, rng); b.herd = {}; if rng.randf() < .5: b.pal = 99.0; g.saddle.mount(b)
			return 25.0
		8:
			var p = any(g.shops.places); g.respawn(p.at); await physics_frame
			if p.k != "job" and rng.randf() < .7: g.shops.open(p)
			elif p.k == "job" and not g.jobs.on(): g.jobs.start(p)
			return rng.randf_range(15, 40)
		9: var e = any(W.edges.filter(func(q): return q.k in ["hw", "main", "road"])); var l: Array = K.lane_at(e, 1.0, e.len * .5, 0); g.respawn(l[0]); var c = K.make(any(K.TYPES.keys().filter(func(t): return not K.TYPES[t].has("cls") or K.TYPES[t].cls == "bike")), l[0].x, l[0].y, atan2(l[1].x, l[1].y), "park"); c.lock = false; g._enter(c); g._set_stars(rng.randi() % 6); g.heat = g.stars; return rng.randf_range(15, 40)
		10:
			g._set_stars(3 + rng.randi() % 3); g.heat = g.stars; for w in ["bat", "pistol", "shotgun", "smg", "rifle"]: g.fight.give(w, 60)
			g.fight.weapon = any(["fist", "bat", "pistol", "shotgun", "smg", "rifle"]); return 25.0
		11: g.save(); await physics_frame; g.load_save(); did("저장하고 이어 하기"); return 8.0
		13, 14: # 내 사업: 습격, 재료, 단골 일, 핀치 패
			var E = g.estate; var l: Array = g.rooms.list.filter(func(p): return E.has(p.id) and p.k != "home"); for q in 2: var p = any(l); if not E.mine.has(p.id): E.mine[p.id] = {held = 900.0, up = {}, boost = 0.0}
			for q in g.crew.ROSTER.keys().slice(0, rng.randi() % 4): if not g.crew.men.has(q): g.crew.men[q] = {st = "with", id = "", xp = rng.randi() % 30, owe = 0, till = 0.0}
			var id: String = any(E.mine.keys()); var p: Dictionary = E.place(id); g.respawn(p.at); await physics_frame; g.estate.drop(); g.jobs.stop()
			match rng.randi() % 5:
				0: E.start_raid(id, rng.randf() < .5)
				1: E._supply(id)
				2: if E.trade.KIND.has(p.k): g.hour = 21.0; E.trade.start(id, E.trade.KIND[p.k])
				3: g.crew.deal = "war"; g.crew._places(); g.respawn(any(g.crew.spots))
				4: g.shops.open(p) if p.k != "mart" else null
			return 30.0
		15: g.estate.drop(); g.jobs.stop(); g.story.begin(rng.randi() % g.story.list.size()); return rng.randf_range(20, 60)
		16:
			for q in 60: var v := Vector2(rng.randf_range(-4800, 4800), rng.randf_range(-7000, 1500)); if W.land(v.x, v.y) > 3 and W.district(v.x, v.y) == "wild": g.respawn(v); break
			await physics_frame; g.camp.rec()["tent"] = 1; g.camp.pitch(); if rng.randf() < .6 and g.camp.node: g.camp.start(any(["wolves", "friend", "bear", "thief"]))
			if rng.randf() < .5: g.wayside.cool = 0.0; g.wayside.start(any(["broken", "hitch", "cargo", "thief"]))
			return 30.0
		17: var o: Vector2 = any([any(W.courts).at, Vector2(any(W.sites.values().filter(func(q): return q is Array and q.size() > 1 and q[0] is float))[0], 0)]); g.hour = 15.0; g.respawn(W.courts[0].at if o.y == 0 else o); return 25.0
		_:
			g.hour = 12.0; g.heist.haul.plan(); if g.heist.haul.stops.size(): g.respawn(g.heist.haul.stops[rng.randi() % g.heist.haul.stops.size()].door)
			return 25.0
	return 10.0
## 누가, 무엇이 언제 사라져도 괜찮아야 한다: 아무나 쓰러뜨리거나 없애고, 아무 차나 부수거나 없앤다
func lose_() -> void:
	did("아무나 사라지기")
	for q in 6:
		var p = any(g.people.list); if p == null or p == g.me: continue
		match rng.randi() % 4:
			0, 1: p.gone = true
			2: p.ko = true; p.down = 1e9
			_: p.flee = 5.0; p.fx = g.px; p.fz = g.pz
	for q in 3:
		var c = any(K.list); if c == null or c == g.car: continue
		if rng.randf() < .7: c.gone = true
		else: K.hurt(c, 9999)
	for q in 3: var b = any(g.animals.list); if b and b != g.saddle.on: b.gone = true
func W_() -> Array: return ["clear", "cloud", "rain", "storm", "fog", "snow", "blizzard"]
func boat() -> String: return any(K.TYPES.keys().filter(func(t): return K.TYPES[t].get("cls", "") == "boat"))
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() else 1; rng.seed = sd; seed(sd); var secs := float(a[1]) if a.size() > 1 else 240.0; var wall := int(OS.get_environment("WALL") if OS.has_environment("WALL") else "100000"); DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); W = load("res://scripts/world.gd")
	g = load("res://main.tscn").instantiate(); root.add_child(g); h = g.hud; for i in 5: await physics_frame
	g.start(); K = g.cars; for i in 30: await physics_frame
	var t0 := Time.get_ticks_msec(); var f0 := Engine.get_physics_frames(); var hop := 0.0; var act := 0.0
	while (Engine.get_physics_frames() - f0) / 60.0 < secs and Time.get_ticks_msec() - t0 < wall:
		await physics_frame; await process_frame; hop -= 1 / 60.0; act -= 1 / 60.0; if g.state in ["down", "dead"] and rng.randf() > .002: continue
		if act > 0: continue
		act = rng.randf_range(.05, .7)
		if h.menu or h.shop:
			if h._btn.size() and rng.randf() < .93: var b = any(h._btn); b[1].call()
			else: h.close_shop() if h.shop else h.close_menu()
			continue
		if g.story.ask.size(): g.story.pick(rng.randi() % 2); continue
		if hop <= 0 and g.state == "play": hop = await scene(); continue
		var r := rng.randf()
		if r < .30:
			touch(0, Vector2.ZERO, false); var o := Vector2(200, 500); touch(0, o); drag(0, o + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20, 130), Vector2.ONE)
		elif r < .40: touch(1, Vector2(700, 250)); drag(1, Vector2(800, 250), Vector2(rng.randf_range(-300, 300), rng.randf_range(-60, 60))); touch(1, Vector2.ZERO, false)
		elif r < .55: h._use()
		elif r < .95:
			var P: Dictionary = h._pads(); var ks := P.keys(); if g.car: ks += ["gas", "gas", "gas"].filter(func(q): return P.has(q))
			if ks.is_empty(): touch(2, Vector2(640, 300)); touch(2, Vector2.ZERO, false); continue
			var i := 2 + rng.randi() % 4; touch(i, Vector2.ZERO, false); touch(i, P[any(ks)][0]); if rng.randf() < .45: touch(i, Vector2.ZERO, false)
		elif r < .965: did("메뉴"); h.open_menu()
		elif r < .975: did("메모리 경고"); g._shed = -1e9; g.meter._notification(NOTIFICATION_OS_MEMORY_WARNING)
		elif r < .985: did("전화가 와서 나갔다 오기"); for o in [g, g.meter, root.get_node("Sfx"), h]: o.notification(NOTIFICATION_APPLICATION_PAUSED); o.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); o.notification(NOTIFICATION_APPLICATION_RESUMED); o.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		elif r < .988: did("쓰러지기"); g.harm(999)
		elif r < .995: lose_()
		elif g.metro.cur and g.me.inside and g.rooms.cur and g.rooms.cur.k == "sub": g.me.x = g.metro.cur.at.x; g.me.z = g.metro.cur.at.y + 9.4
	print("끝 씨앗 %d: %.0f초 놀이" % [sd, (Engine.get_physics_frames() - f0) / 60.0]); quit()
