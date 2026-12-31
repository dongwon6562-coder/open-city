extends SceneTree
var W = load("res://scripts/world.gd")
## 봇이 부업과 싸움, 가게를 해본다: -s tests/play.gd -- deliver|race0|race1|race2|arena|bounty|shops [씨앗]
var g; var H; var C; var t := 0.0; var what := ""; var stuck := 0.0; var rev := 0.0; var pt := 0.0; var path := PackedVector2Array(); var lp := Vector2.ZERO; var saw := 0.0; var worst := 0.0; var went := false; var title := ""; var fin := []; var rc := []; var gap := []; var hand := 1.0 ## 운전 솜씨
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); what = a[0]; seed(int(a[1]) if a.size() > 1 else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start()
	if what == "shops": _shops(); return
	for p in g.shops.places: if p.id == what: g.respawn(p.at); g.fight.give("bat"); g.fight.weapon = "bat"; if what == "bounty": g.fight.give("pistol", 90)
	await physics_frame; await physics_frame; var n: Dictionary = g.shops.near(); if n.is_empty(): print("실패: 가게 앞이 아님"); quit(1); return
	if what == "bounty": g.jobs.lvl = int(a[2]) if a.size() > 2 else 1
	g.jobs.start(n); physics_frame.connect(_tick)
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s)
func press(n: String) -> void:
	H._btn.clear()
	for e in g.shops.items(): if e.n.begins_with(n): e.f.call(); return
	print("실패  항목 없음: ", n)
func _shops() -> void:
	for p in g.shops.places: C.stream(p.at.x, p.at.y, true); ok(C.hits(p.at.x, p.at.y, .3, C.ground(p.at.x, p.at.y) + .5).is_empty(), "%s 자리가 비어 있음" % p.name)
	g.cash = 40000; var P = {}; for p in g.shops.places: P[p.id] = p
	var go := func(id: String): g.respawn(P[id].at); g.shops.open(P[id]); 
	go.call("wear0"); press("가죽 재킷"); ok(g.cash == 40000, "입어 보기는 무료"); press("가죽 재킷"); ok(g.cash == 39760 and g.me.jacket, "옷 사기"); H.close_shop()
	go.call("gun0"); press("권총"); press("권총 총알"); press("방탄조끼"); ok(g.fight.owned.has("pistol") and g.fight.armor == 100 and g.fight.ammo.pistol + g.fight.mag.pistol == 72, "총, 총알, 조끼 사기"); H.close_shop()
	go.call("food0"); g.health = 30; press("더블 치즈버거 세트"); ok(g.health == 100, "버거 먹기"); press("비타민 주스"); ok(g.shops.max_hp == 110, "비타민 주스"); H.close_shop()
	go.call("cars0"); press("라온 세단"); press("라온 세단"); ok(g.shops.garage.size() == 1 and g.shops.out_car(0) != null, "차 사기"); H.close_shop(); ok(g.shops.out_car(0) != null, "산 차가 가게 앞에 남음")
	go.call("home1"); press("메이플 힐 아파트"); ok(g.shops.homes.has("home1"), "집 사기"); g.shops.set_tab("garage"); press("라온 세단"); g.shops.set_tab("rest"); press("밤까지"); ok(absf(g.hour - 21.5) < .1 and not H.shop and not paused, "집에서 쉬기")
	var c0: int = g.cash; g.save(); g.shops.wipe(); g.cash = 0; g.load_save(); ok(g.cash == c0 and g.shops.garage.size() == 1 and g.shops.look.top == 6 and g.fight.owned.has("pistol") and g.shops.homes.has("home1"), "모두 저장되고 불러와짐"); quit()
func aim(p: Vector2) -> float:
	var d := p - Vector2(g.px, g.pz); var y: float = g.car.yaw; var f := Vector2(sin(y), cos(y)); return atan2(f.x * d.y - f.y * d.x, f.dot(d))
func walk(p: Vector2) -> void:
	if C.blocked(g.px, g.pz, p.x, p.y, 1.0, g.me.y): p = C.trim(C.route(g.px, g.pz, p.x, p.y), g.px, g.pz)[0]
	var d := (p - Vector2(g.px, g.pz)).normalized(); var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f))
	if stuck > .8: H.stick = H.stick.rotated(1.3)
	if stuck > 2: stuck = 0
func drive(p: Vector2, dt: float, stop: bool) -> void:
	pt -= dt
	if pt <= 0: pt = .8; path = C.route(g.px, g.pz, p.x, p.y, what.begins_with("haul"), g.me.y)
	var me := Vector2(g.px, g.pz); var v: float = g.car.speed(); var l := me.distance_to(p); var line := PackedVector2Array()
	if not stop: # 레이스: 코스를 따라간다
		var J = g.jobs; for k in 14: line.append(J.pt(J.mine.s + 8 + k * 8))
	else:
		var best := 0; for k in path.size(): if path[k].distance_to(me) < path[best].distance_to(me): best = k
		line = path.slice(best + 1) if best + 1 < path.size() else PackedVector2Array([p])
	var q := line[-1]; var look := 8 + absf(v) * .5
	for k in line.size(): if line[k].distance_to(me) > look: q = line[k]; break
	var hold: float = sqrt(g.car.spec.gp * float(g.car.spec.get("grip", 1.0)) / 34.0) * hand if not stop else 1.0; var want: float = g.car.spec.max * .95 * hand if not stop else 22.0; var run := me.distance_to(line[0])
	for k in range(1, line.size() - 1): # 굽은 곳 앞에서 줄인다
		run += line[k].distance_to(line[k - 1]); if run > 100: break
		var bend := absf((line[k] - line[k - 1]).angle_to(line[k + 1] - line[k])); if bend > .15: want = minf(want, sqrt(pow(clampf(4.5 * hold / bend, 7, 50), 2) + 2 * 6 * maxf(0, run - 8)))
	if stop and l < 25: q = p; want = clampf((l - 3) * .8, 2, 26)
	elif stop: var hd := (q - me).normalized(); q += Vector2(-hd.y, hd.x) * 3.0 # 오른쪽 차로로
	var an := aim(q)
	if absf(an) > .6: want = 8
	H.steer = clampf(an * 2, -1, 1); H.gas = 1.0 if v < want else 0.0; H.brake = 1.0 if v > want + 2 else 0.0
	if rev > 0: rev -= dt; H.gas = 0; H.brake = 1; H.steer = -H.steer
	elif stuck > 1.5: rev = 1.4; stuck = 0
func end(s: String) -> void: print("상대 위치 ", gap, " 코스 ", g.jobs.line.size() * 8); print("%s  %s (%.0f초, 번 돈 %d, 체력 %d, 쓰러뜨림 %d) %s, 가장 느린 프레임 %.1fms" % [what, s, t, g.cash, g.health, g.fight.kos, H._sub, worst], " 상대 도착 ", fin); quit()
func _tick() -> void:
	var dt := 1.0 / 60; t += dt; if t > 8: worst = maxf(worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
	var st0: Vector2 = H.stick
	H.stick = Vector2.ZERO; H.gas = 0; H.brake = 0; H.steer = 0; H.fire = false; H.guard = false
	if OS.has_environment("TRACE") and Engine.get_physics_frames() % 600 == 0: print("%.0f초 (%.0f,%.0f) 목표 %s %s 스틱%s 충돌%s 적 %d 차 %s" % [t, g.px, g.pz, g.target, H.objective, st0, C.hits(g.px, g.pz, .6, .5).map(func(h): return [h[0], h[1], h[3].x0, h[3].x1, h[3].z0, h[3].z1]), g.jobs.foes.filter(func(f): return not f.ko).size(), g.car != null])
	var me := Vector2(g.px, g.pz); stuck = stuck + dt if me.distance_to(lp) * 60 < .7 else 0.0; lp = me
	if not is_finite(g.px): end("버그: 위치 이상"); return
	if g.state == "down": end("쓰러짐, 단계 %d" % g.jobs.wave); return
	if g.jobs.racers.size(): rc = g.jobs.racers; gap = rc.map(func(c): return int(c.s))
	for c in rc: if c.place and fin.size() < c.place: fin.append("%.0f" % t)
	if not g.jobs.on(): end("끝남: %s | %s" % [H._title, H._toast]); return
	if t > (420 if not what.begins_with("haul") else 700): end("시간 끝: " + H.objective); return
	if g.jobs.wave > 6: end("싸움터 6단계 통과"); return
	var fs: Array = g.fight.near_foes(40.0)
	if fs.size():
		if g.car: g.toggle_car(); return
		fs.sort_custom(func(a, b): return Vector2(a.x, a.z).distance_to(me) < Vector2(b.x, b.z).distance_to(me)); var f = fs[0]; var l := Vector2(f.x, f.z).distance_to(me)
		if what == "bounty" and g.fight.ammo.pistol + g.fight.mag.pistol > 0:
			g.fight.weapon = "pistol"; g.cam_yaw = atan2(f.x - g.px, f.z - g.pz); H.fire = true
			if l > 25 or g.fight.lock == null: walk(Vector2(f.x, f.z))
			return
		if g.fight.weapon == "pistol": g.fight.weapon = "bat"
		if f.warn > 0 and f.warn < .2 and l < 2.2 and f.weapon != "pistol": H.guard = true
		elif l < 2: g.fight.attack()
		else: walk(Vector2(f.x, f.z))
		return
	if g.jobs.mine and not g.car:
		if g.nearest_car() == g.jobs.mine: g.toggle_car()
		else: walk(Vector2(g.jobs.mine.x, g.jobs.mine.z))
	elif g.target != null:
		if g.car: 
			if what == "bounty" and me.distance_to(g.target) < 12: g.toggle_car()
			else: drive(g.target, dt, not what.begins_with("race"))
		else: walk(g.target)
