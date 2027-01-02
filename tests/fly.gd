extends SceneTree
## 하늘 나는 탈것 검사: -s tests/fly.gd -- [heli|plane|jump|shop|chase|keep|cross]. 인자가 없으면 모두(cross 빼고)
var g; var C; var bad := 0
func _initialize() -> void: _run.call_deferred()
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func say(t: String, c) -> void: print("  %-10s 자리 %.0f,%.1f,%.0f 높이 %.1f 속도 %.1f vy %.1f 기울기 %.2f/%.2f hp %.0f" % [t, c.x, c.y, c.z, c.agl, Vector2(c.vx, c.vz).length(), c.vy, c.pitch, c.roll, c.hp])
func sim(c, sec: float, ctl: Callable) -> void:
	for i in int(sec * 60): ctl.call(i / 60.0); g.cars.step(c, 1 / 60.0); if c.gone: return
func put(t: String, x: float, z: float, yaw: float):
	var c = g.cars.make(t, x, z, yaw, "player"); g.cars.list.assign([c]); C.stream(x, z, true); c.y = g.wings.floor_at(x, z, c.y + 1); g.car = c; g.px = x; g.pz = z; g.me.x = x; g.me.z = z; g.me.y = c.y; g.me.hidden = true; return c
## 진짜 게임이 도는 채로 몇 초 (단추와 막대를 누른 것처럼)
func live(sec: float, stick := Vector2.ZERO, gas := false, brake := false) -> void:
	for i in int(sec * 60): g.hud.stick = stick; g.hud.gas = gas; g.hud.brake = brake; g.health = maxf(g.health, 50); await physics_frame
func _run() -> void:
	DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); C = root.get_node("City"); g.hud.set_process(false); g.auto_quality = false; g.start(); g.weather.set_kind("clear", true); g.health = 1e6
	while DisplayServer.get_name() != "headless" and g.ready_k < 1 and Time.get_ticks_msec() < 120000: await process_frame # 준비 화면을 다 기다린다
	for i in 5: await process_frame
	var a := OS.get_cmdline_user_args(); var all: Array = Array(a) if a.size() else ["heli", "plane", "jump", "shop", "chase", "keep", "hoops", "roof"]
	for k: String in all: print("== ", k); await call("_" + k)
	print("실패 ", bad); quit(mini(bad, 100))
func still(on: bool) -> void: g.set_physics_process(not on); g.set_process(not on)
func _heli() -> void:
	still(true); var p: Dictionary = g.wings.pads()[0]; var c = put("chop", p.at.x, p.at.y, p.yaw)
	ok(C.hits(p.at.x, p.at.y, 7.5, p.y + 1).is_empty(), "헬기장 둘레 7.5m에 걸리는 것이 없음"); sim(c, 4, func(_t): c.thr = 0); sim(c, 12, func(_t): c.thr = 1); ok(c.agl > 60, "헬기가 12초에 %.0fm 오름" % c.agl)
	sim(c, 8, func(_t): c.thr = 0; c.push = 0); var y0: float = c.y; sim(c, 3, func(_t): pass); ok(absf(c.y - y0) < .5 and Vector2(c.vx, c.vz).length() < .5, "놓으면 제자리에 뜸")
	c.y = 330; sim(c, 10, func(_t): c.push = 1); ok(c.speed() > 40, "앞으로 기울이면 빨라짐 %.0f" % c.speed()); sim(c, 4, func(_t): c.st = 1); ok(c.roll > .1, "도는 쪽으로 기욺")
	c.x = p.at.x; c.z = p.at.y; c.vx = 0; c.vz = 0; c.push = 0; c.st = 0; c.y = 70; sim(c, 3, func(_t): pass); c.x = p.at.x; c.z = p.at.y; sim(c, 20, func(_t): c.brake = 1); say("내려앉음", c); ok(c.grounded and c.hp >= c.spec.hp * .99 and absf(c.y - p.y) < .2, "헬기장에 다치지 않고 내려앉음")
	var roof = null
	for v in C.grid: for q in C.grid[v]: if q.r <= 0 and not q.prop and q.h > 25 and minf(q.hx, q.hz) > 7 and is_same(C.stand(q.cx, q.cz, q.h + .1), q) and C.hits(q.cx, q.cz, 6.5, q.h + 3).is_empty(): roof = q; break
	if roof: print("  지붕 ", roof.cx, " ", roof.cz, " 높이 ", roof.y0, "~", roof.h, " 반 ", roof.hx, " ", roof.hz)
	if roof:
		c = put("chop", roof.cx, roof.cz, 0); c.y = roof.h + 20; c.grounded = false; c.rot = 1; sim(c, 15, func(_t): c.brake = 1); say("옥상", c); ok(c.grounded and c.y > 20 and c.hp > c.spec.hp * .7, "옥상에 내려앉음 (%.0fm)" % c.y)
	c = put("chop", -20, -262, 0); c.x = World.X0 + 300; c.z = World.MID.y; c.y = 40; c.grounded = false; c.rot = 1; sim(c, 30, func(_t): c.brake = 1); ok(c.gone and g.car == null, "바다에 내리면 가라앉음"); g.moves.stop(g.me); still(false)
func _plane() -> void:
	still(true); var w: Array = World.sites.runway; var c = put("prop", w[0], w[1] + 210, PI); sim(c, 3, func(_t): c.brake = 1); var z0: float = c.z; var i := 0
	while c.grounded and i < 2400: c.thr = 1; c.brake = 0; c.push = -.6 if c.aspd > 25 else 0.0; g.cars.step(c, 1 / 60.0); i += 1
	ok(not c.grounded and absf(c.z - z0) < 330, "활주로 %.0fm 달려 떠오름 (%.1f초)" % [absf(c.z - z0), i / 60.0]); sim(c, 12, func(_t): c.push = -.5); ok(c.agl > 60, "비행기가 오름"); sim(c, 8, func(_t): c.push = 0; c.st = .0; c.thr = 0); ok(absf(c.vy) < 3, "놓으면 수평으로 낢")
	var a0: float = c.yaw; sim(c, 6, func(_t): c.st = 1); ok(absf(c.yaw - a0) > 1.0 and c.roll > .5, "6초에 %.0f도 돎" % rad_to_deg(c.yaw - a0)); sim(c, 3, func(_t): c.st = 0); sim(c, 8, func(_t): c.brake = 1); sim(c, 4, func(_t): c.thr = 1; c.brake = 0); ok(c.aspd > 30, "느려져도 엔진을 올리면 되살아남")
	c.x = w[0]; c.z = w[1] + 420; c.yaw = PI; c.y = 33.2; c.vy = 0; c.aspd = 34; c.roll = 0; c.w = 0; c.pitch = 0
	sim(c, 60, func(_t): c.thr = 0; c.brake = 1 if c.aspd > 29 or c.grounded else 0; c.push = 0.0 if c.grounded else clampf((-2.6 - c.vy) * -.25, -.6, .6) if c.agl > 5 else clampf((-.9 - c.vy) * -.35, -.6, .4)); say("착륙", c); ok(c.grounded and c.hp > c.spec.hp * .95 and c.speed() < 2.6 and absf(c.z - w[1]) < 240, "활주로에 내려앉아 멈춤")
	c.x = w[0]; c.z = w[1]; c.y = 120; c.grounded = false; c.aspd = 50; c.brake = 0; sim(c, 20, func(_t): c.brake = 0; c.push = 1); ok(c.gone and g.car == null, "땅에 꽂히면 터짐"); still(false); g.health = 1e6; g.state = "play"
func _jump() -> void:
	var c = put("chop", -36, -306, 0); c.y = 330; c.grounded = false; c.rot = 1; await live(1.0); ok(g.car == c and g.wings.aloft() and C.lift > 200, "하늘에 떠 있음 %.0fm" % g.wings.high())
	g.toggle_car(); ok(g.car == null and g.wings.falling(), "하늘에서 내리면 뛰어내림"); var v := 0.0; var t := 0; var h0: float = g.me.y; var op := -1.0
	while g.wings.falling() and t < 60 * 90: g.hud.stick = Vector2(0, -.5); await physics_frame; t += 1; v = maxf(v, -g.me.mo.v.y) if g.wings.falling() else v; if op < 0 and g.wings.falling() and g.me.mo.open > 0: op = g.me.y
	print("  %.0fm에서 %.0fm에 폈고 %.1f초 걸려 내려옴, 가장 빠를 때 %.0fm/s, 체력 %.0f" % [h0, op, t / 60.0, v, g.health]); ok(not g.wings.falling() and v > 25 and op > 0, "낙하산을 펴고 내려옴"); await live(2.0); ok(g.state == "play" and absf(g.me.y - C.ground(g.px, g.pz, g.me.y + .5)) < 30, "내려와서 움직일 수 있음 높이 %.1f" % g.me.y)
func _shop() -> void:
	for id in ["air0", "air1", "air2"]:
		var p = null; for q in g.shops.places: if q.id == id: p = q
		if p == null: ok(false, id + " 없음"); continue
		if g.car: g.car = null
		g.cars.list.clear(); g.respawn(p.at); await live(.5); g.respawn(p.at); g.me.y = C.ground(p.at.x, p.at.y, 200); g.cash = 200000; g.clear_stars(); await live(.2); ok(C.hits(p.at.x, p.at.y, .4, g.me.y + .5).is_empty(), id + " 앞에 설 수 있음"); ok(not g.shops.near().is_empty() and g.shops.near().id == id, id + " 가게가 보임")
		g.shops.open(p); var n: int = g.shops.garage.size(); g.shops._buy_car(p.sell[-1], g.shops.value(p.sell[-1])); g.shops._buy_car(p.sell[-1], g.shops.value(p.sell[-1])); ok(g.shops.garage.size() == n + 1, "%s에서 %s 삼 $%d" % [id, p.sell[-1], g.shops.value(p.sell[-1])]); g.shops.set_tab("mine"); ok(g.shops.items().size() == n + 1 or id == "air1", "내 것 목록 %d" % g.shops.items().size()); g.shops.items()[0].f.call(); g.hud.close_shop(); await live(.3)
		var c = null; for q in g.cars.list: if q.own >= 0 and g.wings.air(q): c = q
		ok(c != null, id + " 산 것이 서 있음"); if c == null: continue
		var h: Array = C.hits(c.x, c.z, 5.2, c.y + 1.5); ok(h.is_empty(), "%s 둘레에 걸리는 것 %d개" % [id, h.size()]); g.me.x = c.x + 2.4; g.me.z = c.z; g.px = g.me.x; g.pz = g.me.z; g.toggle_car(); await live(2.5); ok(g.car == c, id + " 탐")
	g.shops.open_mine(); g.shops.items()[0].f.call(); ok(g.shops.note != "", "불러오기는 안내만: " + g.shops.note); g.hud.close_shop()
func _chase() -> void:
	var c = put("chop", -36, -306, 0); c.y = 150; c.grounded = false; c.rot = 1; g.clear_stars(); await live(.5); g.stars = 4; g.heat = 4.0; g.seen = true; g.unseen = 0; g.last_seen = Vector2(g.px, g.pz)
	for i in 30: await live(1.0, Vector2(0, -.3)); if g.chase.has_method("up") and g.chase.up(): break
	var hy = []; for n in ["y", "pos", "at", "p"]: if n in g.chase: hy.append([n, g.chase.get(n)])
	print("  별 %d, 체포 %.2f, 본다 %s, 헬기 %s, 내 높이 %.0f" % [g.stars, g.bust, g.seen, hy, g.me.y]); ok(g.state == "play" and g.bust == 0, "하늘에서는 체포되지 않음"); g.clear_stars(); g.chase.clear()
func _keep() -> void:
	var c = put("chop", -36, -306, 0); g.keep.at = {}; c.rot = 1; c.grounded = true; await live(.5); g.keep.note(); ok(g.keep.at.has("car") and g.keep.at.car.t == "chop", "땅에 선 헬기는 저장됨"); var at0: Dictionary = g.keep.at.duplicate(true)
	await live(6.0, Vector2.ZERO, true); g.keep.note(); ok(not c.grounded and g.keep.at == at0, "날고 있으면 그 전 자리가 남음"); g.car = null; g.cars.list.clear(); ok(g.keep.place() and g.car != null and g.car.type == "chop", "다시 켜면 헬기에 탄 채 시작"); await live(1.0); ok(g.car.grounded and g.car.hp > 50, "그 자리에 서 있음")
## 고리마다 둘레가 비었는지, 차례로 지나면 돈과 기록이 남는지
func _hoops() -> void:
	var H = g.wings.hoops; g.clear_stars()
	for i in 3:
		var l: Array = H._pts[i]; var low := 1e9; for p in l: low = minf(low, p.y - World.land(p.x, p.z))
		ok(low > 35 and l.all(func(p): return p.y < 540), "%s 고리 %d개, 목표 %d초, 가장 낮은 높이 %.0fm" % [H.LOOPS[i][0], l.size(), H.par(l), low])
		for p in l: C.stream(p.x, p.z, true); if not C.hits(p.x, p.z, 15, p.y - 15).is_empty(): ok(false, "고리에 건물이 걸림 %s" % p)
	var c = put("chop", -36, -306, 0); c.grounded = false; c.rot = 1; c.y = 100; var m: int = g.cash; H._rest = 0
	for p in H._pts[0]: c.x = p.x; c.y = p.y - 1; c.z = p.z; await live(.1)
	ok(H.run < 0 and g.cash > m and g.jobs.rec.has("sky0") and g.target == null, "고리를 다 지나면 $%d" % (g.cash - m))
## 섬을 가로질러 날며 한 프레임이 얼마나 걸리는지
func _cross() -> void:
	var c = put("prop", 0, 900, PI); c.y = 160; c.grounded = false; c.rot = 1; c.aspd = 60; var T := []; var was := Time.get_ticks_usec(); var miss := 0
	for i in 60 * 60: g.hud.stick = Vector2(0, clampf((c.y - 180 - maxf(0, World.land(c.x, c.z))) * -.02, -.5, .5)); g.hud.gas = true; await physics_frame; var n := Time.get_ticks_usec(); T.append((n - was) / 1000.0); was = n
	for k in C.live: if C.live[k].full == null and C.live[k].lite == null and C._gap(k, c.x, c.z) < 800: miss += 1
	T.sort(); print("  자리 %.0f,%.0f,%.0f 프레임 가운데 %.1f, 99%% %.1f, 99.9%% %.1f, 최대 %.1fms, 빈 조각 %d" % [c.x, c.y, c.z, T[T.size() / 2], T[int(T.size() * .99)], T[int(T.size() * .999)], T[-1], miss]); ok(not c.gone and miss < 12, "섬을 가로질러 낢")
## 옥상에 내려서 내리고, 다시 타고, 땅에 떨어져 터지면 쓰러지는지
func _roof() -> void:
	var c = put("chop", 124, -189.5, 0); var h: float = g.wings.floor_at(124, -189.5, 200); c.y = h + 1.0; c.grounded = false; c.rot = 1; await live(2.5, Vector2.ZERO, false, true); ok(c.grounded and absf(c.y - h) < .3, "옥상 %.0fm에 내려앉음" % h)
	g.toggle_car(); await live(2.0); ok(g.car == null and absf(g.me.y - h) < .5, "내리면 옥상에 섬 (%.1f)" % g.me.y); ok(g.nearest_car() == c, "옥상에서 헬기가 보임"); g.toggle_car(); await live(3.5); ok(g.car == c, "다시 탐"); await live(5.0, Vector2.ZERO, true); say("다시", c); print("  탄 것 ", g.car, " 땅에 ", c.grounded, " 죽음 ", c.dead, " 없어짐 ", c.gone, " 체력 ", g.health); ok(g.wings.aloft() and c.y > h + 8, "다시 뜸 %.0fm" % c.y)
	g.health = 100.0; c.y = h + 60; c.vx = 0; c.vz = 0; c.hp = 0; g.cars.hurt(c, 1); for i in 60 * 14: await physics_frame; if g.car == null: break
	say("떨어짐", c); print("  체력 ", g.health, " 차 ", g.car); ok(g.car == null and g.state != "play", "떨어져 터지면 쓰러짐 (%s)" % g.state); for i in 60 * 12: await physics_frame; if g.state == "play": break
	ok(g.state == "play" and g.me.y < 60, "병원 앞에서 다시 시작")
## 진짜로 그리며 날 때 몇 장이나 그리는지(Mac에서): 도심 위 헬기, 섬을 가로지르는 비행기, 다시 내려와 헬기장
func _draw() -> void:
	Engine.max_fps = 60; g.hud.visible = true
	for e in [["도심 낮게", "chop", Vector2(-36, -306), 70.0, 0.0, 30], ["도심 높게", "chop", Vector2(-36, -306), 230.0, 0.0, 25], ["섬 가로질러", "prop", Vector2(1400, 600), 160.0, -2.6, 50]]:
		var c = put(e[1], e[2].x, e[2].y, e[4]); c.y += e[3]; c.grounded = false; c.rot = 1; c.aspd = 60; var h: float = e[3]; for i in 120: await process_frame
		var T := PackedFloat32Array(); var was := Time.get_ticks_usec(); var t0 := Time.get_ticks_msec(); var dc := 0; var tri := 0
		while Time.get_ticks_msec() - t0 < e[5] * (150 if OS.has_environment("SHORT") else 1000):
			var y: float = World.land(c.x, c.z) + h; g.hud.gas = c.y < y - 2 or e[1] == "prop"; g.hud.brake = e[1] == "chop" and c.y > y + 2; g.hud.stick = Vector2(sin((Time.get_ticks_msec() - t0) * .0004) * .5, -.7 if e[1] == "chop" else clampf((y - c.y) * .02, -.4, .5)); g.health = 1e6; c.hp = 150; await process_frame
			var n := Time.get_ticks_usec(); T.append((n - was) / 1000.0); was = n; dc = maxi(dc, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); tri = maxi(tri, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); if c.gone or g.car != c: break
		var S := T.duplicate(); S.sort(); var sum := 0.0; for v in T: sum += v
		print("무게 %s %.1ffps 99%% %.0f 최대 %.0fms 0.1초넘음 %d 그리기 %d 삼각형 %dk%s" % [e[0], T.size() * 1000.0 / sum, S[int(S.size() * .99)], S[-1], Array(S).filter(func(v): return v > 100).size(), dc, tri / 1000, " 부딪힘" if c.gone or g.car != c else ""])
func _night() -> void: g.hour = 22.0; await _draw() # 밤에 나는 속도
