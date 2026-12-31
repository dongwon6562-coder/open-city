extends "res://tests/play.gd"
## 난이도 재기: -s tests/balance.gd -- race race4 차 엔진 타이어 [씨앗] [솜씨]   (차가 -면 빌린 차)
##   fight 세기 무기 체력 조끼 [씨앗]   : 그 세기의 무리와 여섯 판
##   turf : 위험한 구역과 무장 경찰, goal : 다음 목표의 차례, pic 폴더 : 화면 사진
##   menu : 고르는 화면과 규칙 확인
func _go() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start(); await wait(3)
	match a[0]:
		"race": await _one(a)
		"fight": await _fights(a)
		"menu": await _menu()
		"turf": await _turf()
		"goal": await _goals()
		"pic": await _pic(a[1])
	quit()
func wait(n: int) -> void: for i in n: await physics_frame
var over := false; var g_len := 0
func end(s: String) -> void:
	if over: return
	over = true; physics_frame.disconnect(_tick); var w: int = g.jobs.rec.get(what + "_wins", 0); print("결과 %s 힘 %d 상대 %d 솜씨 %.2f %.0f초 %s | 상대 도착 %s 남은 거리 %s" % [what, pw, rv, hand, t, s.left(24), fin, gap.map(func(q): return g_len - q)])
var pw := 0; var rv := 0
func _one(a) -> void:
	what = a[1]; seed(int(a[5]) if a.size() > 5 else 1); hand = float(a[6]) if a.size() > 6 else 1.0
	var gi := -1; if a[2] != "-": g.shops.garage.append({t = a[2], col = "#5b3b8c", eng = int(a[3]), tire = int(a[4]), body = 1, brk = int(a[4])}); gi = 0
	var p: Dictionary = g.shops.places.filter(func(q): return q.id == what)[0]; g.respawn(p.at); await wait(3); g.jobs.pick = gi; g.jobs.start(p)
	var R = load("res://scripts/rank.gd"); pw = R.power(g.car.spec); rv = R.power(g.jobs.racers[0].spec); physics_frame.connect(_tick)
	var hp: float = g.car.hp; g_len = g.jobs.line.size() * 8
	while not over:
		await physics_frame; if OS.has_environment("HIT") and g.car and g.car.hp < hp - 1: print("부딪힘 %.0f초 %.0f→%.0f (%.0f, %.0f) 속도 %.0f" % [t, hp, g.car.hp, g.px, g.pz, g.car.speed()]); hp = g.car.hp
func _clear(o: Vector2) -> bool: # 둘레가 트인 평지인가
	var y: float = C.ground(o.x, o.y)
	for i in 16: var u := o + Vector2.from_angle(i * TAU / 16) * 19; if W.land(u.x, u.y) < 1 or absf(C.ground(u.x, u.y) - y) > 1 or C.blocked(o.x, o.y, u.x, u.y, 1.3, y, C.ground(u.x, u.y)) or C.blocked(o.x, o.y, u.x, u.y, .5, y, C.ground(u.x, u.y)): return false
	return true
func _lot() -> Vector2:
	for r in range(20, 1500, 13): for k in 24:
		var o := Vector2.from_angle(k * TAU / 24) * r; if W.sdf(o.x, o.y) < 5 or not _clear(o): continue
		g.respawn(o); await wait(20); if _clear(o): return o
	return Vector2.ZERO
func _fights(a) -> void: # 엄폐물이 없는 빈터라 진짜보다 조금 어렵다
	var n := int(a[1]); var w: String = a[2]; var gun: bool = w not in ["bat", "fist"]; var win := 0; var left := 0.0; var secs := 0.0; seed(int(a[5]) if a.size() > 5 else 1); var R = load("res://scripts/rank.gd"); var J = load("res://scripts/jobs.gd"); var F = g.fight; g.traffic_max = 0; g.ped_max = 0; var at: Vector2 = await _lot()
	for r in 6:
		g.people.list.assign([g.me]); g.cars.list.clear(); g.shops.max_hp = float(a[3]); g.respawn(at); g.health = float(a[3]); F.armor = float(a[4]); F.give(w, 400) if gun else F.give("bat"); F.weapon = w; if gun: F.mag[w] = F.WEAPONS[w].mag
		g.state = "play"; var o: Dictionary = R.foes(n, {r = 4.0}); if J.CHIEF[n] > 0: o.boss = J.CHIEF[n]
		var L: Array = F.spawn(at + Vector2(0, 15 if gun else 8), J.BAND[n], o); var t := 0; var seen = null; var st := 0
		while t < 3600 and g.state == "play" and not L.all(func(p): return p.ko or p.gone or p.kind != "foe"):
			t += 1; await physics_frame; g.clear_stars(); var ls: Array = L.filter(func(p): return not p.ko and not p.gone and p.kind == "foe"); if ls.is_empty(): continue
			ls.sort_custom(func(x, y): return Vector2(x.x - g.px, x.z - g.pz).length() < Vector2(y.x - g.px, y.z - g.pz).length()); var q = ls[0]; var l := Vector2(q.x - g.px, q.z - g.pz).length(); g.cam_yaw = lerp_angle(g.cam_yaw, atan2(q.x - g.px, q.z - g.pz), .2)
			if gun:
				if F.lock != seen: seen = F.lock; st = t
				H.guard = true; H.fire = F.lock != null and t - st > 24 and t % 60 < 34; H.stick = Vector2(sin(t * .03), -.4 if l > 10 else 0.0)
			else:
				H.stick = Vector2(0, -1) if l > 1.7 else Vector2.ZERO; var th = g.brawl.threat()
				if th != null and th.at > 0 and F.MOVES[th.atk].h - (th.ad - th.at) < .25 and g.brawl.slip <= 0 and r % 2: H.stick = Vector2.ZERO; g.do_jump(); continue # 두 판에 한 번은 피하기도 한다
				if l < 1.9 and t % 11 == 0: F.attack()
		var good: bool = g.state == "play" and t < 3600; win += int(good); secs += t / 60.0; if good: left += g.health
		H.fire = false; H.guard = false; H.stick = Vector2.ZERO; g.me.down = 0; await wait(5)
	print("결과 세기 %d 무기 %s 체력 %s 조끼 %s: %d/6 이김, 남은 체력 %.0f, 한 판 %.0f초" % [n, w, a[3], a[4], win, left / maxi(1, win), secs / 6])
func _menu() -> void:
	var S = g.shops; for id in ["race0", "race8", "bounty"]:
		var p: Dictionary = S.places.filter(func(q): return q.id == id)[0]; g.respawn(p.at); await wait(3); S.garage = [{t = "sport", col = "#5b3b8c", eng = 3, tire = 3, body = 0}, {t = "hatch", col = "#5b3b8c", eng = 0, tire = 0, body = 0}]
		S.open(p); ok(H.shop and S.items().size() > 1, id + " 고르는 화면"); for e in S.items(): print("   ", e.n, " / ", e.d, " / +$", e.gain)
		H.queue_redraw(); await process_frame; S.tap(S.items()[0]); await wait(3); ok(g.jobs.id == id and not H.shop and not paused, id + " 시작"); if id != "bounty": ok(g.car.type == "sport" and g.car.own == 0, "고른 차로 출발")
		g.jobs.stop(); if g.car: g.toggle_car()
		await wait(3); g.car = null; g.me.hidden = false
	var p0: Dictionary = S.places.filter(func(q): return q.id == "race4")[0]; var sk := []
	for w in [0, 9]: g.jobs.rec.race4_wins = w; g.respawn(p0.at); await wait(3); g.jobs.start(p0); sk.append(g.jobs.racers.map(func(c): return [c.skill, c.spec.max])); g.jobs.stop(); g.car = null; g.me.hidden = false
	ok(str(sk[0]) == str(sk[1]), "여러 번 이겨도 상대가 빨라지지 않음 %s" % [sk[0]]); g.jobs.rec.clear(); print("끝"); await wait(120)
func _turf() -> void:
	var T = g.turf; g.fight.give("smg", 300); g.traffic_max = 0
	for i in T.ZONES.size():
		var s: Vector2 = T.spots[i]; g.clear_stars(); g.respawn(s + Vector2(60, 0)); await wait(60); if T.on != i: print("   상태 ", [g.state, g.active, g.job, g.jobs.on(), g.me.inside, g.stars, T.quiet(i), s.distance_to(Vector2(g.px, g.pz)), T.on, T._t, g.clock, T._told, T._idle(), g.me.y - C.ground(g.px, g.pz), T.foes.size(), H._toast])
		ok(T.on == i and T.foes.size() >= 3, "%s: %d명, 세기 %d, 체력 %.0f" % [T.ZONES[i][0], T.foes.size(), T.ZONES[i][1], T.foes[-1].maxhp if T.foes.size() else 0.0])
		var sea: int = T.foes.filter(func(p): return W.land(p.x, p.z) < .5 or not C.hits(p.x, p.z, .3, C.ground(p.x, p.z) + .6).is_empty()).size(); ok(sea == 0, "  벽이나 물에 서지 않음 %d" % sea)
		if i > 1: g.respawn(s + Vector2(600, 0) if i != 6 else s + Vector2(0, 600)); await wait(40); ok(T.on != i, "  멀어지면 사라짐"); continue
		var c0: int = g.cash; T.foes[0].wait = false; await wait(20); ok(T.live and g.job.has("own"), "  싸움 시작 / " + H.objective)
		for p in T.foes.duplicate(): g.fight.knock_out(p, Vector2(1, 0), null)
		await wait(5); ok(g.cash - c0 == 400 and T.won(i) and T.quiet(i) and g.job.is_empty(), "  정리하면 $%d" % (g.cash - c0)); g.people.list.assign([g.me]); await wait(40); ok(T.on == -1, "  한동안 조용함"); g.clock += 80; await wait(40); ok(T.on == i and T.pay(i) == 140, "  며칠 뒤 다시 모임, 이번에는 $%d" % T.pay(i)); T.drop()
	g.respawn(Vector2(0, 0)); await wait(5); g._set_stars(3); var a = g.people.make("cop", g.px + 9, g.pz); g._set_stars(4); var b = g.people.make("cop", g.px + 9, g.pz + 2); ok(a.rank == 0 and b.rank == 3 and b.hp > a.hp, "별 넷부터 무장 경찰 %d → %d" % [a.hp, b.hp]); await wait(120); ok(b.weapon in ["smg", "rifle"], "무장 경찰의 총 " + b.weapon); g.clear_stars(); await wait(120)
func _goals() -> void:
	var S = g.shops; var n := 0
	while n < 40:
		var e: Dictionary = S.goal(); if e.is_empty(): break
		n += 1; print("   %d. %s $%d  %s" % [n, e.n, e.p, e.why]); ok(is_finite(e.at.x) and e.p > 0, "    갈 곳이 있음"); g.cash += e.p
		var k := ""; for q in S.places: if q.name == e.n: k = q.id
		if k != "": S.homes[k] = true; continue
		for w in g.fight.WEAPONS: if g.fight.WEAPONS[w].name == e.n: k = w
		if k != "": g.fight.give(k); continue
		if e.n == "내 가게 하나": g.estate.mine["bar0"] = {held = 0.0, up = {}, boost = 0.0}; continue
		if "단계" in e.n: S.garage[-1]["eng" if "엔진" in e.n else "tire"] += 1; continue
		for t in load("res://scripts/cars.gd").TYPES: if e.n.ends_with(load("res://scripts/cars.gd").TYPES[t].name): S.garage.append({t = t, col = "#5b3b8c", eng = 0, tire = 0, body = 0}); break
	ok(n > 15 and n < 40, "목표 %d개를 차례로 다 이룸" % n); await wait(60)
func _snap(d: String, n: String) -> void:
	g.cam.attributes = null; H.queue_redraw(); for q in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [d, n])
func _pic(d: String) -> void:
	DirAccess.make_dir_recursive_absolute(d); var S = g.shops; root.disable_3d = false; H.set_process(true); g.hour = 15.0; g.cash = 3400; S.homes.home0 = true; S.max_hp = 130.0; g.health = 130; g.fight.give("pistol", 60); g.fight.give("smg", 90); S.garage = [{t = "sport", col = "#5b3b8c", eng = 1, tire = 1, body = 0}, {t = "sedan", col = "#1f3f6b", eng = 0, tire = 0, body = 0}]
	for id in ["race4", "bounty"]:
		var p: Dictionary = S.places.filter(func(q): return q.id == id)[0]; g.respawn(p.at); await wait(20); S.open(p); await _snap(d, id); H.close_shop(); await wait(2)
	var T = g.turf; var s: Vector2 = T.spots[4]; g.respawn(s + Vector2(0, 40)); await wait(20)
	if T.foes.size(): var q = T.foes[0]; g.respawn(Vector2(q.x, q.z) + (Vector2(g.px, g.pz) - Vector2(q.x, q.z)).normalized() * 8 + Vector2(3, 0)); g.cam_yaw = atan2(q.x - g.px, q.z - g.pz); T._told = -1; H.toast("위험한 구역  %s  %s" % ["★★★☆", T.ZONES[4][0]]); g.cash += 50; await wait(12); g.cam_yaw = atan2(q.x - g.px, q.z - g.pz); await wait(6)
	await _snap(d, "turf"); H.open_menu(); await _snap(d, "map")
