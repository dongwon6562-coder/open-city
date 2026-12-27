extends SceneTree
## 오토바이, 보트, 정비소, 내 차 부르기 검사. 뒤에 bike, boat, shop을 붙이면 그것만
var g; var bad := 0; var C; var W
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func ride(n: String, x: float, z: float, yaw: float):
	if g.car: g.car.gone = true
	g.cars.list.clear(); var c = g.cars.make(n, x, z, yaw, "park"); c.y = C.ground(x, z) if c.spec.get("cls", "") != "boat" else W.SEA; g.me.x = x; g.me.z = z; g.me.y = c.y; g.px = x; g.pz = z; g._enter(c); return c
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); g.hud.set_process(false)
	var a := OS.get_cmdline_user_args()
	for k in ["bike", "boat", "shop"]: if a.is_empty() or k in a: await call(k)
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func road() -> Array:
	var e = null; for q in W.edges: if q.k in ["main", "hwy", "road"] and q.len > 260 and absf(q.at(q.len / 2)[0].x) < 900 and (e == null or q.len > e.len) and q.k == "main": e = q
	var E: Array = e.at(40.0); return [E[0], atan2(E[1].x, E[1].y)]
func hold(n: int, gas := 0.0, br := 0.0, st := 0.0, hand := false, nos := false) -> void:
	for i in n: g.hud.gas = gas; g.hud.brake = br; g.hud.steer = st; g.hud.hand = hand; g.hud.nos = nos; await physics_frame
func bike() -> void:
	var r := road()
	for n in ["moto", "cruiser", "scooter"]:
		var c = ride(n, r[0].x, r[0].y, r[1]); await wait(2); ok(g.car == c and not g.me.ride.is_empty() or DisplayServer.get_name() == "headless" and g.car == c, n + " 타기")
		await hold(240, 1.0); var v: float = c.speed(); ok(v > (12 if n == "scooter" else 18), "%s 4초 가속 %.0fkm/h" % [n, v * 3.6])
		await hold(40, .4, 0, .6); ok(absf(c.roll) > .12 and c.roll * -.6 != 0, "%s 기울기 %.2f, 방향 %.2f" % [n, c.roll, c.w])
		await hold(10); var stop := 0; for i in 200: await hold(1, 0, 1); stop = i; if c.speed() < 2: break
		ok(stop < 170, "%s 멈추기 %.1f초" % [n, stop / 60.0]); g.cars.list.clear(); g.car = null
	var m = ride("moto", r[0].x, r[0].y, r[1]); await hold(60, 1.0); var top := 0.0
	for i in 70: await hold(1, 1.0, 0, 0, true); top = maxf(top, m.pop)
	ok(top > .3, "앞바퀴 들기 %.2f" % top); m.vx = sin(m.yaw) * 22; m.vz = cos(m.yaw) * 22; g.thrown(16.0); ok(g.car == null and not g.me.hidden and g.me.down > 1, "세게 부딪히면 떨어짐, 체력 %.0f" % g.health); await wait(300); ok(g.me.down <= 0 and g.state == "play", "다시 일어남"); g.health = 100.0
	# 벽에 박으면 스스로 떨어지나
	m = ride("moto", r[0].x, r[0].y, r[1] + 1.2); var fell := false
	for i in 500: await hold(1, 1.0); if g.car == null: fell = true; break
	ok(fell, "벽에 세게 박으면 떨어짐 (%.0f km/h까지)" % (m.speed() * 3.6)); await hold(330); g.health = 100.0
	g.me.x = m.x + 1.2; g.me.z = m.z; g.px = g.me.x; g.pz = g.me.z; g.toggle_car(); await wait(130); ok(g.car == m and not m.down, "쓰러진 오토바이를 세워 다시 탐 %s" % [[g.car, m.down, m.dead, m.gone, m.hp, m.lock, m.mode, m.y, g.me.y, g.state, g.board, g.nearest_car() == m, g.me.down, g.nearest_car(), m in g.cars.list, Vector2(m.x - g.px, m.z - g.pz), m.vx, m.vz, g.me.inside, g.sights.ride, g.cars.list.size()]]); g.toggle_car(); await wait(3); ok(g.car == null, "내리기"); g.clear_stars()
func boat() -> void:
	var P = null; for q in W.piers: if q.name == "하버 선착장": P = q
	for n in ["jet", "speed", "fisher"]:
		var o: Vector2 = P.a + P.d * (P.L + 30); var c = ride(n, o.x, o.y, atan2(P.d.x, P.d.y)); await wait(2); ok(g.car == c, n + " 타기")
		await hold(200, 1.0); ok(c.speed() > 5 and absf(c.y - W.SEA) < 1.2, "%s 3초 %.0fkm/h" % [n, c.speed() * 3.6]); var y0: float = c.yaw; await hold(60, 1.0, 0, 1.0); ok(wrapf(c.yaw - y0, -PI, PI) < -.15, "%s 오른쪽으로 돎 %.2f" % [n, wrapf(c.yaw - y0, -PI, PI)])
		c.vx = 0; c.vz = 0; g.toggle_car(); await wait(90); ok(g.car == null and g.moves.swims(g.me), "물 한가운데에서는 물로 뛰어듦"); g.toggle_car(); await wait(60); ok(g.car == c and g.me.mo.is_empty(), "헤엄치다 다시 배에 탐 %s" % [[g.car, g.nearest_car(), g.me.mo.keys(), Vector2(c.x - g.me.x, c.z - g.me.z), c.y - g.me.y, g.enter_t, c.speed()]])
		c.x = o.x - P.d.x * 60; c.z = o.y - P.d.y * 60; c.vx = 0; c.vz = 0
		c.x = P.a.x + P.d.x * (P.L + 3); c.z = P.a.y + P.d.y * (P.L + 3); await hold(2); g.toggle_car(); await wait(20); ok(g.car == null and C.ground(g.me.x, g.me.z, g.me.y + 1) > W.SEA + .2, "%s 부두에 내림 (높이 %.1f)" % [n, g.me.y])
		await wait(10); ok(g.nearest_car() == c, "다시 탈 수 있음")
	var c = ride("speed", P.a.x + P.d.x * 60, P.a.y + P.d.y * 60, atan2(-P.d.x, -P.d.y)); await hold(500, 1.0); ok(W.land(c.x, c.z) < W.SEA + .3, "뭍으로 올라가지 않음 (땅 높이 %.1f)" % W.land(c.x, c.z)); g.car = null; g.me.hidden = false; g.me.ride = {}; g.cars.list.clear()
func shop() -> void:
	var S = g.shops; var s: Vector2 = load("res://scripts/town.gd").garages[0]; g.respawn(s); g.cash = 100000; var c = ride("sedan", s.x, s.y, 0.0); c.spec.hp; await wait(2); ok(S.bay() == "정비소", "정비소 버튼"); S.open_bay(); ok(S.tuned == c, "정비소 열림")
	for t in S.tabs(): S.set_tab(t[0]); var it: Array = S.items(); ok(it.size() > 0, "탭 %s: %d가지" % [t[1], it.size()])
	S.set_tab("fix"); S._register(); ok(S.garage.size() == 1 and c.own == 0, "내 차로 등록"); var m0: int = g.cash
	S.set_tab("rim"); S._pick("rim", 4, 700); ok(int(c.mod.rim) == 4 and g.cash == m0, "휠 미리 보기는 공짜"); S.set_tab("paint"); ok(int(c.mod.rim) == 0, "사지 않으면 되돌아감")
	S.set_tab("rim"); S._pick("rim", 4, 700); S._pick("rim", 4, 700); ok(int(c.mod.rim) == 4 and g.cash == m0 - 700, "휠 사기"); S.set_tab("paint"); S._pick_col("#1f7fd6"); S._pick_col("#1f7fd6"); ok(c.color.is_equal_approx(Color("#1f7fd6")), "색 바꾸기")
	S.set_tab("perf"); var a0: float = c.spec.acc; for k in S.TUNE: S._up(k)
	ok(c.spec.acc > a0 and c.spec.stop > 1 and int(c.mod.nos) == 1, "성능 올리기"); g.hud.close_shop(); ok(not paused and S.tuned == null, "닫기")
	var js: String = JSON.stringify(S.pack()); S.garage.clear(); S.unpack(JSON.parse_string(js)); ok(S.garage.size() == 1 and int(S.garage[0].rim) == 4 and S.garage[0].col == "#1f7fd6", "저장하고 불러오기")
	S.unpack({garage = [{t = "sport", col = "#ffffff", eng = 2.0, tire = 0.0, body = 1.0}]}); ok(S.garage.size() == 1 and int(S.garage[0].wing) == 0 and int(S.garage[0].eng) == 2, "옛 저장 파일도 읽힘")
	g.car = null; g.me.hidden = false; g.cars.list.clear(); g.cash = 1000; S.open_mine(); ok(S.items().size() == 1, "내 차 목록"); S._call(0); await wait(3); ok(S.out_car(0) != null and Vector2(S.out_car(0).x - g.px, S.out_car(0).z - g.pz).length() < 95 and g.cash == 940, "내 차 부르기"); if g.hud.shop: g.hud.close_shop()
	g.cash = 90000
	for p in S.places: if p.k in ["cars", "boat"]:
		S.open(p); for t in S.tabs(): S.set_tab(t[0]); ok(S.items().size() > 0, "%s %s" % [p.name, t[1]])
		if p.k == "boat" and p.name == "하버 마리나": S.set_tab("buy"); var n0: int = S.garage.size(); S.items()[0].f.call(); if S.garage.size() == n0: S.items()[0].f.call()
		if p.name == "하버 마리나": ok(S.garage[-1].t == "jet", "배 사기"); S.set_tab("mine"); ok(S.items()[0].n == "물수리 제트", "내 배 목록"); S.items()[0].f.call(); ok(S.out_car(S.garage.size() - 1) != null, "내 배 꺼내기")
		g.hud.shop = true; g.hud.close_shop()
