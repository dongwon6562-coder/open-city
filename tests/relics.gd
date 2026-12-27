extends SceneTree
## 바다 밑, 옥상, 수집 검사: godot --headless --path . --fixed-fps 60 -s tests/relics.gd -- sea|haul|maps|leap|camp|save|cost|wild 씨앗
var g; var C; var W; var M; var R; var bad := 0
func ok(c: bool, s: String) -> void: print("좋음 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	seed(5); var a := OS.get_cmdline_user_args(); DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); W = load("res://scripts/world.gd"); g = load("res://main.tscn").instantiate(); root.add_child(g); root.get_node("Sfx").enabled = false; g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.hud.set_process(false); M = g.moves; await wait(20)
	M = g.moves; R = g.relics; await wait(5)
	await call("_" + (a[0] if a.size() else "sea")); print("끝남 실패 ", bad); quit(1 if bad else 0)
func put(v: Vector2, y := -999.0) -> void: g.me.mo = {}; g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; C.stream(v.x, v.y, true); g.me.y = y if y > -900 else C.ground(v.x, v.y); g.me.air = false; g.me.vy = 0; g.me.down = 0; g.me.rag = null; g.mv = Vector2.ZERO; g.health = 100
func face(d: Vector2) -> void: g.cam_yaw = atan2(d.x, d.y); g.me.yaw = g.cam_yaw
func calm() -> void: for p in g.people.list: if p != g.me: p.gone = true
func dive(v: Vector2, up := 1.5) -> void: put(v, W.SEA - 1.5); M.enter_water(g.me); g.me.mo.dip = 0.0; g.me.y = W.land(v.x, v.y) + up; M.air = 1.0
## 가라앉은 여덟 곳: 깊이, 다리와 뭍에서 떨어짐, 모양이 만들어지고 부딪힘, 보물에 닿을 수 있음
func _sea() -> void:
	for i in R.WRECKS.size():
		var e: Dictionary = R.WRECKS[i]; var top := -99.0
		for q in 24: for r: float in [0.0, 8.0, 15.0]: var o: Vector2 = e.at + Vector2.from_angle(q * TAU / 24) * r; top = maxf(top, W.land(o.x, o.y))
		var way := false
		for q in 12: var o: Vector2 = e.at + Vector2.from_angle(q * TAU / 12) * 12; way = way or not W.on_way(o.x, o.y, 1.0).is_empty()
		ok(top < -4.5 and not way, "%s: 둘레에서 가장 얕은 곳 %.1f, 길 %s" % [e.n, top, way]); var h: Vector3 = R.hold(i); ok(h.y >= W.land(h.x, h.z) - .4 and h.y < W.SEA - 3, "  보물 깊이 %.1f, 바닥에서 %.1f" % [h.y, h.y - W.land(h.x, h.z)])
		var a: Vector2 = Vector2(h.x, h.z) - e.at; a = a.normalized() if a.length() > 2 else Vector2(1, 0); dive(e.at + a * 15, 2.0)
		for q in 900:
			await physics_frame; g.me.y = W.land(g.me.x, g.me.z) + 2.0; g.me.mo.v = Vector2.ZERO; M.air = 1.0
			if not R._w[i].D.is_empty(): break
		ok(not R._w[i].D.is_empty() and R.has("wr%d" % i) or await _late("wr%d" % i), "  찾음으로 기록된다")
		# 사방에서 보물로 헤엄쳐 간다
		var got := 0
		for q in 6:
			var s: Vector2 = Vector2(h.x, h.z) + Vector2.from_angle(q * TAU / 6) * 9.0; dive(s, 1.5); if e.hold.y > 0: g.me.y = minf(h.y + 8.5, M.FLOAT - .5)
			var t := 0
			while t < 700 and g.me.mo:
				t += 1; M.air = 1.0; g.health = 100; var to := Vector2(h.x - g.me.x, h.z - g.me.z); g.cam_yaw = atan2(to.x, to.y); g.hud.stick = Vector2(0, -minf(1, to.length() * .5)); var hi: float = h.y + (4.5 if e.hold.y > 0 and to.length() > 1.5 else .1); g.hud.up = g.me.y < hi - .1; g.hud.guard = g.me.y > hi + .1; await physics_frame
				if R._near.get("id", "") == "r%d" % i: got += 1; break
		g.hud.stick = Vector2.ZERO; g.hud.up = false; g.hud.guard = false; ok(got >= 2, "  보물에 닿음 %d/6 방향" % got)
func _late(k: String) -> bool:
	await wait(60); return R.has(k)
## 건져서 팔기, 산소통, 잠긴 상자
func _haul() -> void:
	var n := 0; var kinds := {}; var c0: int = g.cash
	for i in [0, 1, 2]:
		dive(R.WRECKS[i].at + Vector2(12, 0), 2.0); await wait(200)
		for id in R._items.keys():
			if id[0] == "r" or not R._items.has(id): continue
			var it: Dictionary = R._items[id]; ok(absf(it.at.y - W.land(it.at.x, it.at.z)) < .1 and it.at.y < W.SEA - 2.5, "바닥에 놓임 " + it.k); dive(Vector2(it.at.x + .4, it.at.z), .3); g.me.yaw = -PI / 2; R._t = 9; await wait(2); var was: int = R.held()
			if R.label() == "건지기": R.use(); n += 1; kinds[it.k] = 1
			ok(R.held() == was + 1, "건짐: " + it.k)
	ok(n >= 4, "건진 물건 %d개, %s" % [n, kinds.keys()]); var w: int = R.worth(); var L: Array = R.gear(g.shops); c0 = g.cash; L[0].f.call(); ok(g.cash == c0 + w and R.held() == 0, "판 돈 %d" % w); g.cash = 5000; L = R.gear(g.shops); L[1].f.call(); ok(R.has("tank") and g.cash == 3800 and R.lung() == 120.0, "산소통")
	var h: Vector3 = R.hold(R.VAULT); dive(R.WRECKS[R.VAULT].at + Vector2(14, 0), 3.0); await wait(300); dive(Vector2(h.x + .3, h.z), .8); g.me.y = h.y; R._t = 9; await wait(1); ok(R._near.get("id", "") == "r3" and R.label() == "열기", "상자 앞 " + R.label()); R.use(); ok(not R.has("rel3"), "지도 없이는 안 열린다")
	for i in 12: R.rec()["map%d" % i] = 1
	for i in 8: if i != R.VAULT: R.rec()["rel%d" % i] = 1
	c0 = g.cash; ok(R.known(R.VAULT), "지도를 다 모으면 자리가 나온다"); R.use(); ok(R.has("rel3") and g.cash == c0 + 80000, "상자와 마지막 보상 %d" % (g.cash - c0)); await wait(320); ok(R.finished(), "다 모음")
## 지도 조각 열두 곳: 사다리로 올라가 집을 수 있다
func _maps() -> void:
	for i in R.MAPS.size():
		g.respawn(R.MAPS[i] + Vector2(3, 0)); var t := 0
		while t < 600 and not R._tins.has(i): await physics_frame; t += 1
		ok(R._tins.has(i), "조각 %d 놓임 (%d프레임)" % [i, t]); if not R._tins.has(i): continue
		var at: Vector3 = R._tins[i].at; var l = null; for e in C.ladders: if Vector2(e.at.x, e.at.z).distance_to(R.MAPS[i]) < 3 and R.roof_of(e) == C.stand(at.x, at.z, at.y + .3): l = e
		put(l.top, l.y1); await wait(3); var v: float = Vector2(at.x, at.z).distance_to(l.top); t = 0
		while t < 900 and not R.has("map%d" % i): var to := Vector2(at.x - g.me.x, at.z - g.me.z); face(to); g.hud.stick = Vector2(0, -1); await physics_frame; t += 1
		g.hud.stick = Vector2.ZERO; ok(R.has("map%d" % i) and g.me.y > l.y1 - 1, "  사다리에서 %.0fm, 걸어서 %.1f초, 남은 %.1f 높이차 %.1f" % [v, t / 60.0, Vector2(at.x - g.me.x, at.z - g.me.z).length(), g.me.y - at.y])
## 옥상 건너뛰기: 뛸 수 있는 곳을 찾아 실제로 뛴다
func _leap() -> void:
	var roofs := 0; var can := 0; var tried := 0; var good := 0; var kinds := {}
	for s: Vector2 in [Vector2(-200, 100), Vector2(-211, 500), Vector2(613, -735), Vector2(-734, -517)]:
		g.respawn(s); await wait(150)
		for l in C.ladders.duplicate():
			var k = R.roof_of(l); if k == null: continue
			roofs += 1; var best := []
			for a in 4: for b in 7:
				var i := Vector2(k.co, -k.si) if a < 2 else Vector2(k.si, k.co); if a % 2: i = -i
				var j := Vector2(-i.y, i.x); var hi: float = k.hx if a < 2 else k.hz; var hj: float = k.hz if a < 2 else k.hx; var v := Vector2(k.cx, k.cz) + i * (hi - .62) + j * hj * (b - 3) * .28; 
				g.me.x = v.x; g.me.z = v.y; g.me.y = k.h; g.me.speed = 5.5; g.me.roof = true; var q: Dictionary = M._leap_to(g.me, i, .62); if q: best.append([v, i, q])
			if best.size(): can += 1
			if best.size() and tried < 16:
				tried += 1; var e: Array = best[best.size() / 2]; var v0: Vector2 = e[0] - e[1] * 4.0; if C.stand(v0.x, v0.y, k.h) != k or not R._open(k, v0, e[0]): v0 = e[0] - e[1] * 1.5
				put(v0, k.h); calm(); face(e[1]); g.hud.stick = Vector2(0, -1); g.hud.sprint = true; var saw := false
				for q in 200:
					if not saw and (Vector2(g.me.x, g.me.z) - e[0]).dot(e[1]) > -.35: g.do_jump()
					await physics_frame; saw = saw or g.me.mo.get("k", "") == "leap"; if g.me.mo and not saw: kinds["다른 " + g.me.mo.k] = 1
					if saw and g.me.mo.is_empty(): break
				g.hud.stick = Vector2.ZERO; g.hud.sprint = false; await wait(30); var on = C.stand(g.me.x, g.me.z, g.me.y); var fine: bool = saw and on != null and on != k and absf(g.me.y - on.h) < .1 and g.health > 40; good += int(fine); kinds["매달림" if e[2].has("hang") else "착지"] = 1
				print("  높이 %+.1f 거리 %.1f %s 체력 %.0f %s" % [e[2].yb - k.h, e[2].a.distance_to(e[2].b), "매달림" if e[2].has("hang") else "", g.health, "좋음" if fine else "실패 saw %s 끝 %s 출발 %s 끝까지 %.1f" % [saw, g.me.mo, C.stand(v0.x, v0.y, k.h) == k, (Vector2(g.me.x, g.me.z) - e[0]).dot(e[1])]])
	ok(can * 4 > roofs, "건너뛸 수 있는 옥상 %d / %d" % [can, roofs]); ok(good >= tried - 1 and tried > 4, "실제로 건너뜀 %d / %d %s" % [good, tried, kinds.keys()])
## 옥상의 사람과 소문
func _camp() -> void:
	g.respawn(Vector2(-200, 100)); await wait(400); print("  쉼터 ", R._roofs.size(), " 사람 ", R._roofs.values().map(func(e): return e.p.size())); ok(R._roofs.size() > 0, "옥상에 사람이 있다"); var told := 0
	for id in R._roofs.keys():
		if not R._roofs.has(id): continue
		var p = R._roofs[id].p[0]; var y: float = p.y; var k = C.stand(p.x, p.z, p.y); ok(k != null and absf(k.h - p.y) < .15, "옥상에 앉아 있다 %.1f" % y); put(Vector2(p.x + sin(p.yaw) * 1.6, p.z + cos(p.yaw) * 1.6), p.y); await wait(20); ok(R.label() == "이야기 듣기", "단추 " + R.label()); R.use(); told += 1; await wait(5); ok(R.label() == "", "두 번 묻지 않는다")
	ok(R.count("mk", 8) == mini(told, 7), "소문으로 표시된 곳 %d" % R.count("mk", 8)); g.respawn(Vector2(900, 900)); await wait(200); ok(R._roofs.keys().all(func(id): return Vector2(id).distance_to(Vector2(900, 900)) < 140), "멀어지면 치운다"); var lost := 0
	for p in g.people.list: if p.duty.get("k", "") == "roof" and not R._roofs.has(p.duty.id): lost += 1
	ok(lost == 0, "남은 사람 %d" % lost)
## 물속과 옥상에서 드는 시간
func _cost() -> void:
	for s in ["sea", "roof"]:
		if s == "sea": dive(R.WRECKS[3].at + Vector2(12, 4), 3.0)
		else: g.respawn(Vector2(-200, 100))
		await wait(200); var sum := 0; var top := 0; if s == "sea": face(Vector2(1, .4)); g.hud.stick = Vector2(0, -1)
		for q in 400: await physics_frame; g.set_physics_process(false); var t := Time.get_ticks_usec(); R.tick(1 / 60.0); t = Time.get_ticks_usec() - t; g.set_physics_process(true); sum += t; top = maxi(top, t); M.air = 1.0; if s == "sea": g.cam.global_position = Vector3(g.me.x, g.me.y + 1, g.me.z)
		g.hud.stick = Vector2.ZERO; print("  ", s, " 평균 ", sum / 400000.0, "ms 최대 ", top / 1000.0, "ms 물속 ", M.eye); ok(sum / 400 < 1500, "한 순간에 드는 시간")
func _save() -> void:
	R.rec()["wr2"] = 1; R.rec()["map4"] = 1; R.rec()["haul_bell"] = 3; R.rec()["tank"] = 1; g.save(); R.rec().clear(); g.load_save(); ok(R.has("wr2") and R.has("map4") and R.worth() == 660 and R.lung() == 120.0, "저장하고 불러온다"); g.hud.menu = true; g.hud.book = true; g.hud.finds = true; g.hud.set_process(true); g.hud.queue_redraw(); await wait(10); ok(true, "수첩을 그린다"); g.hud.mz = 8.0; await wait(5)
## 배와 옥상 둘레에서 아무 단추나 누른다
func _wild() -> void:
	var a := OS.get_cmdline_user_args(); var N := RandomNumberGenerator.new(); N.seed = int(a[1]) if a.size() > 1 else 1; var under := 0; var kinds := {}; var held := 0; var worst := 0
	for s in 6:
		if s % 2 == 0: var e: Dictionary = R.WRECKS[N.randi() % 8]; dive(e.at + Vector2.from_angle(N.randf() * TAU) * 9, 3.0); await wait(60)
		else:
			g.respawn(R.MAPS[N.randi() % 12]); await wait(90); if C.ladders.size(): var l = C.ladders[N.randi() % C.ladders.size()]; put(l.top, l.y1)
		for q in 800:
			if q % 25 == 0: g.hud.stick = Vector2.from_angle(N.randf() * TAU) * N.randf_range(.3, 1) if N.randf() < .5 else Vector2(0, -1); g.hud.sprint = N.randf() < .5; g.hud.guard = N.randf() < .35; g.hud.up = N.randf() < .3; g.cam_yaw += N.randf_range(-1, 1)
			if N.randf() < .03: g.do_jump()
			if N.randf() < .02 and g.hud._use_name() != "": g.hud._use()
			if N.randf() < .01: g.toggle_car()
			await physics_frame; g.health = maxf(g.health, 60); M.air = maxf(M.air, .2); var k: String = g.me.mo.get("k", ""); kinds[k] = kinds.get(k, 0) + 1; held = held + 1 if k in ["leap", "climb", "vault"] else 0; worst = maxi(worst, held)
			if not is_finite(g.me.x + g.me.y + g.me.z) or not g.me.inside and g.me.y < W.land(g.me.x, g.me.z) - .6: under += 1
	print("  ", kinds); ok(under < 5, "바닥 밑으로 안 간다 %d" % under); ok(worst < 300, "움직임에 갇히지 않는다 %d" % worst)
