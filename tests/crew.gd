extends SceneTree
## 부하와 핀치 패 검사: hire, follow, ride, fight, raid, lair, save
var g; var bad := 0; var C; var W; var Tn; var B
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); Tn = load("res://scripts/town.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); B = g.crew
	var a := OS.get_cmdline_user_args()
	for k in ["hire", "follow", "ride", "fight", "raid", "lair", "trade", "save"]: if a.is_empty() or k in a: fresh(); await call(k)
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func fresh() -> void: g.clear_stars(); g.state = "play"; g.health = 100.0; g.estate.wipe(); g.job = {}; g.cash = 200000; for p in g.people.list: if p.kind == "foe": p.gone = true
func to(v: Vector2) -> void: g.respawn(v); g.me.down = 0; await wait(3)
func add(k: String, st := "with", id := "") -> void: B.men[k] = {st = st, id = id, xp = 0, owe = 0, till = 0.0}
func hire() -> void:
	var E = g.estate; var p: Dictionary = E.place("bar0"); await to(p.at + p.street * 2); g.shops.open(p); await process_frame
	ok(g.shops.tabs().any(func(t): return t[0] == "crew"), "술집의 사람 탭"); g.shops.set_tab("crew"); var l: Array = g.shops.items(); print(l.map(func(q): return q.n)); var m0: int = g.cash; l[0].f.call(); ok(B.men.size() == 1 and g.cash < m0, "한 명 구함 -%d" % (m0 - g.cash)); await process_frame
	E._buy("bar0"); g.shops.set_tab("own"); print(g.shops.items().map(func(q): return q.n)); await process_frame; g.shops.set_tab("crew"); ok(g.shops.items().size() == 3, "내 술집에는 세 명"); g.hud.close_shop(); await wait(120); ok(B.body.size() == 1, "밖에서 기다림")
	m0 = g.cash; E.mine["food0"] = {held = 0.0, up = {}, boost = 0.0}; g.clock += 24; await wait(90); ok(g.cash < m0 and B.deal == "ask", "일당 -%d, 핀치 패의 요구" % (m0 - g.cash)); var d0: int = E.daily("bar0"); B.settle("pay"); ok(E.daily("bar0") < d0, "보호비를 내면 수입이 줆 %d → %d" % [d0, E.daily("bar0")])
	g.cash = 0; for i in 2: g.clock += 24; E.mine["bar0"].held = 0.0; await wait(90)
	ok(B.men.is_empty(), "일당을 이틀 못 주면 떠남"); add("gus"); g.hud.open_menu(); g.hud.gang = true; g.hud.queue_redraw(); await process_frame; await process_frame; ok(g.hud.gang, "부하 화면"); g.hud.close_menu()
func follow() -> void:
	await to(Tn.start); add("bruno"); add("may"); await wait(60); ok(B.body.size() == 2, "두 명이 나옴")
	var far := 0.0; var fs := 0; var n := 0 # 길을 따라 걷고 달린다
	var path: PackedVector2Array = C.route(g.px, g.pz, g.px + 260, g.pz + 160, false, g.me.y); var i := 0; print("길 ", path.size())
	for t in 3600:
		if i >= path.size(): break
		var d: Vector2 = path[i] - Vector2(g.px, g.pz); if d.length() < 1.5: i += 1; continue
		d = d.normalized() * 5.2 / 60.0; g.me.x += d.x; g.me.z += d.y; g.me.yaw = atan2(d.x, d.y); g.me.speed = 5.2; await physics_frame
		for k in B.body: var l := Vector2(B.body[k].x - g.px, B.body[k].z - g.pz).length(); far = maxf(far, l); fs += int(l > 12); n += 1
	ok(n > 500 and float(fs) / maxi(n, 1) < .1, "따라옴: 가장 멀 때 %.0fm, 12m 넘게 떨어진 때 %.0f%%" % [far, 100.0 * fs / maxi(n, 1)]); await wait(200)
	for k in B.body: var l := Vector2(B.body[k].x - g.px, B.body[k].z - g.pz).length(); ok(l < 5 and l > .7, "멈추면 곁에 섬 %.1fm" % l)
func ride() -> void:
	await to(Tn.start); add("eddie"); add("dana"); await wait(60); var q: Array = Tn.curb(Vector2(g.px, g.pz)); var c = g.cars.make("sedan", q[0].x, q[0].y, q[1], "park"); g._enter(c); await wait(240); ok(B.aboard().size() == 2, "차에 함께 탐 %d" % B.aboard().size())
	c.hp = 40.0; for i in 300: g.hud.gas = 1.0; await physics_frame
	g.hud.gas = 0.0; ok(c.hp > 41 or c.hp < 40, "달리며 고침 %.0f" % c.hp); c.vx = 0; c.vz = 0; await wait(5); g.toggle_car(); await wait(150); print("차 ", g.car, " ", g.state, " ", g.enter_t, " ", c.dead, " ", W.land(c.x, c.z), " ", c.hp, " ", B._odd()); ok(g.car == null and B.aboard().is_empty(), "함께 내림"); for k in B.body: ok(Vector2(B.body[k].x - g.px, B.body[k].z - g.pz).length() < 9 and C.hits(B.body[k].x, B.body[k].z, .3, B.body[k].y + .6).is_empty(), "내린 자리 " + k)
func fight() -> void:
	await to(Tn.start); add("bruno"); add("theo"); await wait(60); var fs: Array = g.fight.spawn(Vector2(g.px, g.pz) + Vector2(0, 9), 4, {w = ["fist", "bat"]}); var hp := 100.0
	for i in 1800: await physics_frame; hp = minf(hp, g.health); g.health = maxf(g.health, 30); if fs.all(func(f): return f.ko or f.gone): break
	ok(fs.all(func(f): return f.ko or f.gone), "부하 둘이 넷을 쓰러뜨림, 내 체력 %.0f" % hp); ok(B.men.values().any(func(m): return m.xp > 0), "경험 %s" % [B.men.values().map(func(m): return m.xp)]); ok(g.stars == 0, "별 없음")
	if B.body.size(): var k: String = B.body.keys()[0]; g.fight.knock_out(B.body[k], Vector2.ZERO); await wait(40); ok(B.men[k].st == "hurt", "쓰러지면 병원"); g.clock += 11; await wait(60); ok(B.men[k].st == "with" and B.body.has(k), "나아서 돌아옴")
func raid() -> void:
	var E = g.estate; var p: Dictionary = E.place("bar0"); E.mine["bar0"] = {held = 1000.0, up = {}, boost = 0.0}; B.deal = "war"; add("bruno", "post", "bar0"); add("theo", "post", "bar0"); await to(p.at + p.street * 30 if W.land(p.at.x + p.street.x * 30, p.at.y + p.street.y * 30) > .5 else p.at + p.street * 6); await wait(60); ok(B.body.size() == 2, "가게 앞에 서 있음")
	E.start_raid("bar0", true); await wait(10); var fs: Array = E.raid.get("foes", []).duplicate(); ok(fs.size() >= 5, "핀치 패 %d명" % fs.size()); for i in 3000: await physics_frame; g.health = 100.0; if E.raid.is_empty(): break
	for q in fs: if not q.ko: print("남은 상대 ", [q.hp, q.weapon, Vector2(q.x - g.px, q.z - g.pz), q.y - g.me.y, q.sq.get("st", ""), q.down, q.wait, q.gone, q.token, q.cool, q.temper, q.lame, C.blocked(g.px, g.pz, q.x, q.z, 1.3, g.me.y, q.y)])
	ok(E.raid.is_empty() and fs.size() > 0, "습격 끝, 쓰러진 상대 %d/%d, 남은 부하 %d" % [fs.filter(func(f): return f.ko).size(), fs.size(), B.body.size()]); print(B.men)
	E.drop(); add("bruno", "post", "bar0"); add("theo", "post", "bar0"); B._bodies(Vector2(9999, 0)); var win := 0; await to(p.at + Vector2(300, 0))
	for i in 20: E.mine["bar0"].held = 1000.0; E.start_raid("bar0", true); g.timer = .5; await wait(3); win += int(E.mine["bar0"].held == 1000.0)
	ok(win > 5 and win < 20, "내가 안 가도 20번 중 %d번 막음" % win)
func lair() -> void:
	B.settle("war"); var l: Array = B.open_lairs(); ok(l.size() == 3, "근거지 셋"); print(B.spots); var mn := 1e9; for a in B.spots: for b in B.spots: if a != b: mn = minf(mn, a.distance_to(b))
	ok(mn > 200, "서로 떨어짐 %.0fm" % mn); g.estate.mine["bar0"] = {held = 0.0, up = {}, boost = 0.0}; var d0: int = g.estate.daily("bar0")
	for i in 4:
		var s: Vector2 = B.spots[i]; await to(s + Vector2(0, 40) if W.land(s.x, s.y + 40) > .5 else s + Vector2(0, -40)); await wait(40); ok(B.gang.size() > 0 and B.gang.foes.all(func(f): return W.land(f.x, f.z) > .5 and C.hits(f.x, f.z, .3, f.y + .6).is_empty()), "근거지 %d: %d명" % [i, B.gang.foes.size() if B.gang else 0])
		if B.gang.is_empty(): continue
		var c0: int = g.cash; var fs: Array = B.gang.foes; g.fight.damage(fs[0], 5.0, g.me); await wait(40); ok(g.job.has("own"), "싸움이 시작됨"); for w in 3:
			if B.gang.size(): for f in B.gang.foes.duplicate(): if not f.ko: g.fight.knock_out(f, Vector2.ZERO, g.me)
			await wait(5)
		ok(B.lairs.has(i) and g.job.is_empty() and g.cash > c0, "무너뜨림 +%d" % (g.cash - c0)); ok(g.stars == 0, "별 없음")
	ok(B.deal == "done" and g.estate.daily("bar0") > d0 * 1.3, "수입 %d → %d" % [d0, g.estate.daily("bar0")])
func trade() -> void:
	var E = g.estate; var X = E.trade; print(X.WANT.keys().filter(func(k): return not load("res://scripts/cars.gd").TYPES.has(k)))
	for id in ["cars0", "food0", "bar0"]: E.mine[id] = {held = 0.0, up = {}, boost = 0.0}
	var p: Dictionary = E.place("cars0"); await to(p.at + p.get("street", p.out) * 2); var d0: int = E.daily("cars0"); print(X.items("cars0", "cars")); X.start("cars0", "cars"); await wait(3); ok(X.on() and g.hud.objective != "", g.hud.objective)
	var q: Array = Tn.curb(p.at); var c = g.cars.make(X.cur.type, q[0].x, q[0].y, q[1], "park"); g._enter(c); g.clear_stars(); await wait(10); g.clear_stars(); await wait(60); ok(not X.on() and X.fame.get("cars0", 0) == 1 and g.car == null, "차를 넘김"); ok(E.daily("cars0") > d0, "단골 수입 %d → %d" % [d0, E.daily("cars0")]); ok(X.items("cars0", "cars")[0].get("on", false), "오늘은 끝")
	await wait(60); p = E.place("food0"); await to(p.at + p.get("street", p.out) * 2); X.start("food0", "food"); await wait(2); var c0: int = g.cash
	for i in 3: ok(g.target != null and W.land(g.target.x, g.target.y) > .5, "배달 %d" % (i + 1)); var v: Vector2 = g.target; g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; g.me.y = C.ground(v.x, v.y); await wait(4)
	ok(X.fame.get("food0", 0) == 1 and g.cash > c0 + 300, "배달 +%d" % (g.cash - c0)); X.last = {}; X.start("food0", "food"); await wait(2); g.timer = .05; await wait(5); ok(not X.on() and g.job.is_empty(), "늦으면 취소")
	p = E.place("bar0"); await to(p.at + p.street * 3); g.hour = 21.0; X.start("bar0", "bar"); add("gus"); var seen := 0
	for i in 3000:
		await physics_frame; g.health = 100.0; seen = maxi(seen, X.cur.get("foes", []).size())
		if not X.on(): break
		if i % 200 == 199: for f in X.cur.foes: g.fight.knock_out(f, Vector2.ZERO, g.me)
	ok(X.fame.get("bar0", 0) == 1 and seen >= 3, "밤 가게 보기, 많을 때 %d명" % seen); ok(g.stars == 0, "별 없음")
func save() -> void:
	g.estate.mine["bar0"] = {held = 10.0, up = {}, boost = 0.0}; add("dana", "post", "bar0"); B.men.dana.xp = 12; B.deal = "war"; B.lairs[1] = true; g.estate.trade.fame["bar0"] = 3; g.clock = 77.0; g.save(); g.estate.wipe(); g.clock = 0; ok(B.men.is_empty(), "지움"); g.load_save()
	ok(B.men.has("dana") and B.men.dana.xp == 12 and B.tier("dana") == 2 and B.lairs.has(1) and B.deal == "war" and g.clock == 77.0 and g.estate.trade.fame["bar0"] == 3, "저장하고 불러오기 " + str(B.men))
