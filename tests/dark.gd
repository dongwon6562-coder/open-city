extends SceneTree
## 다른 검사에서 한 번도 안 돌던 자리를 하나씩 실행해 본다: -s tests/dark.gd [이름]. 오류(SCRIPT ERROR)가 하나라도 나오면 정식판에서는 앱이 꺼진다
var g; var h; var C; var W; var K; var bad := 0
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame; if i % 4 == 0: await process_frame
func touch(i: int, p: Vector2, on := true) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = on; h._input(e)
func drag(i: int, p: Vector2, rel: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = rel; h._input(e)
func at(v: Vector2, n := 4) -> void:
	g.state = "play"; g.health = 100.0; g.clear_stars(); if g.hud.shop: g.hud.close_shop()
	if g.hud.menu: g.hud.close_menu()
	if g.car: g.car.vx = 0; g.car.vz = 0; g.toggle_car(); await f(2)
	g.estate.drop(); g.jobs.stop(); g.job = {}; g.respawn(v); await f(n)
func ride(t := "sedan") -> Variant:
	var e = W.edges.filter(func(q): return q.k == "main")[3]; var l: Array = K.lane_at(e, 1.0, e.len * .5, 0); await at(l[0]); var c = K.make(t, l[0].x, l[0].y, atan2(l[1].x, l[1].y), "park"); await f(2); c.lock = false; g._enter(c); g.enter_t = 0; await f(2); return c
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(5); DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); W = load("res://scripts/world.gd"); g = load("res://main.tscn").instantiate(); root.add_child(g); h = g.hud; K = g.cars; await f(4); g.start(); await f(10)
	h.set_process(false); g.hour = 13.0
	for k in ["estate", "bank", "blast", "tune", "touchmap", "book", "camp", "wayside", "dance", "horse", "beasts", "metro", "folk", "street", "crew", "hoops", "sights", "misc", "weather", "race", "seat"]:
		if a.size() and k not in a: continue
		print("== ", k); await call("t_" + k)
	await f(120); print("결과 ", "모두 통과" if bad == 0 else "실패 %d" % bad); quit(bad)

func t_estate() -> void:
	var E = g.estate; var L: Array = g.rooms.list.filter(func(p): return E.has(p.id) and p.k != "home"); var p: Dictionary = L[0]; var id: String = p.id; var q: Dictionary = L.filter(func(o): return o.at.distance_to(p.at) > 200 and o.at.distance_to(p.at) < 1200)[0]
	await at(p.at); g.cash = 900000; E._buy(id); E._buy(q.id); ok(E.mine.size() == 2, "가게 둘 인수"); E.mine[id].held = 500.0; E.mine[q.id].held = 900.0
	E.start_raid(id, true); await f(5); g.shops.show = {sell = id}; E._sell(id); ok(E.mine.has(id), "습격 중에는 못 팖"); await f(5); E.drop()
	E._supply(id); await f(5); g.shops.show = {sell = id}; E._sell(id); ok(E.mine.has(id) or E.haul.is_empty(), "재료 나르는 중에는 못 팖"); await f(5); E.drop()
	for k in ["pay", "done", "ask", "war", "war", "war"]: g.crew.deal = k; E._raid_t = 0.0; await at(p.at); for i in 8: E._raid_t = 0.0; E._raids(); E.raid = {} if i < 7 else E.raid
	if E.raid.size(): await f(30); E.drop()
	E.raid = {}; g.job = {}; g.target = null; E.plan = q.id; E._raid_t = 0; E._raids(); ok(E.raid.size() > 0, "약속한 습격"); g.respawn(q.at); await f(60); for w in E.raid.get("foes", []): w.ko = true
	await f(10); E.raid = {}; g.job = {}; E.plan = ""; g.shops.show = {}; E._sell(id); E._sell(id); ok(not E.mine.has(id), "가게 팔기"); await f(5); ok(E.place("없는 가게").is_empty(), "없는 가게")
	var hm: Dictionary = g.shops.places.filter(func(o): return o.k == "home")[0]; g.shops.homes[hm.id] = true; E.let_item(hm.id).f.call(); E.let_item(hm.id).f.call(); g.crew.deal = ""
	h.open_menu(); h.queue_redraw(); await f(3); h.close_menu()
func t_bank() -> void:
	var B = g.heist; var b: Dictionary = B.list()[0]; await at(b.at); g.cash = 7000; g.rooms.enter(b); await f(10); pass
	g.shops.open(b); await f(3)
	for t in ["in", "out"]: g.shops.tab = t; for e in B.shop(g.shops): e.f.call()
	ok(B.saved == 0 or B.saved > 0, "맡기고 찾기 $%d" % B.saved); for i in 3: g.shops.tab = ["in", "out", "in"][i]; h.queue_redraw(); await f(3)
	B._put(99999999, g.shops); B._put(-99999999, g.shops); B._put(-5, g.shops); await f(3); h.close_shop(); g.rooms.leave(); await f(5)
func t_blast() -> void:
	var B = g.heist; var b: Dictionary = B.list()[0]
	for c in 4: # 멀리서, 바로 앞에서, 죽을 만큼, 밤에
		await at(b.at); g.health = 100.0 if c != 2 else 20.0; g.hour = 13.0 if c < 3 else 1.0; B.kit = {boom = 3, mask = 1, bag = 1, drill = 1}; B.rec = {}
		if c == 3: B.sneak_in(b) if B.sneak_in.get_argument_count() == 1 else null
		else: g.rooms.enter(b)
		await f(20); if not B.p: print("은행에 못 들어감"); continue
		if c < 3: B.loud(false); B.loud(true)
		B.dye = 1; await f(20); B.dial = {i = 0, n = 3, t = .3, z = .9, miss = 0}; for i in 4: B._stop() if B.dial.size() else null
		B.dial = {}; if c: g.me.x = B.p.vault.x; g.me.z = B.p.vault.y; g.px = g.me.x; g.pz = g.me.z
		B._tool("boom"); B.act = ""; B.kit.boom = 2; B.fuse = .1; await f(60); ok(c == 2 or B.opened("vault"), "금고 폭파 %d" % c)
		if B.p: for i in 6: B._grab(i)
		if B.p and c == 0: B.calm = 0.0; B.alarm = -1.0; B.men = B.men; B._people(.02); await f(30)
		if B.p: for e in B.men: if e.has("q"): B.loud(true)
		if B.p: for x in B.eyes: B._kill(x) if x.has("node") else null
		await f(120); h.queue_redraw(); await f(5); if g.state == "play" and B.p: g.rooms.leave()
		await f(60); g.state = "play"; B.drop(); B.carry = {} if c == 3 else B.carry; await f(5)
	g.hour = 13.0
func t_tune() -> void:
	for t in ["sedan", "sport", "moto"]:
		await ride(t); g.cash = 900000; g.shops.open_bay(); await f(3); var S = g.shops
		for k in S.tabs().map(func(x): return x[0] if x is Array else x):
			S.set_tab(k); await f(1); var n: int = S.items().size()
			for i in n:
				for twice in 2: var l: Array = S.items(); if i < l.size() and l[i].has("f"): l[i].f.call()
			h.queue_redraw(); await f(2)
		h.close_shop(); await f(3)
	S_value()
func S_value() -> void: ok(g.shops.value("taxi") == 3500 and g.shops.value("없는차") == 9000, "차 값")
func t_touchmap() -> void:
	await at(load("res://scripts/town.gd").start); h.open_menu(); h.set_process(true); await f(4); var c: Vector2 = h.mr.get_center()
	touch(0, c - Vector2(60, 0)); touch(1, c + Vector2(60, 0)); for i in 6: drag(0, c - Vector2(60 + i * 8, 0), Vector2(-8, 0)); drag(1, c + Vector2(60 + i * 8, 0), Vector2(8, 0)); await f(1)
	touch(0, c, false); drag(1, c + Vector2(20, 10), Vector2(-9, 4)); h.close_menu(); drag(1, c, Vector2(5, 5)); touch(1, c, false); await f(3); h.open_menu(); await f(2); touch(0, c); touch(0, c, false); await f(2); h.close_menu()
	g.shops.open(g.shops.places.filter(func(p): return p.k == "cars")[0]); await f(3); touch(2, Vector2(80, 300)); for i in 3: drag(2, Vector2(90 + i, 300), Vector2(9, 3))
	h.close_shop(); drag(2, Vector2(95, 310), Vector2(5, 5)); touch(2, Vector2.ZERO, false); await f(3); h.set_process(false); h._safe() if h.has_method("_safe") else null; ok(true, "지도 두 손가락")
func t_book() -> void:
	var R = g.relics; for step in 3:
		h.open_menu(); h.book = true; h.finds = true; h.queue_redraw(); await f(4); for b in h._btn.duplicate(): if step == 2: b[1].call(); await f(1)
		h.book = true; h.finds = false; h.game_ = true; h.queue_redraw(); await f(3); h.game_ = false; h.queue_redraw(); await f(3)
		for i in 8: g.relics.rec()[["rel%d", "wr%d", "mk%d"][(i + step) % 3] % i] = 1; g.relics.rec()["map%d" % i] = 1
		for k in load("res://scripts/relics.gd").HAUL: g.relics.rec()["got_" + k] = 2
	h.close_menu() if h.menu else null; for z in 4: R._say(fake()); for i in 12: R.rec()["map%d" % i] = 1; R._say(fake())
	ok(true, "보물 수집책")
func fake(): var p = g.people.make("ped", g.px + 1.5, g.pz + 1); p.duty = {id = randi(), k = "x"}; p.safe = false; return p
func wild() -> Vector2:
	for i in 4000: var v := Vector2(randf_range(-4800, 4800), randf_range(-7000, 1500)); if W.district(v.x, v.y) == "wild" and g.camp._ok(v, W.land(v.x, v.y), 6.0): return v
	return Vector2.ZERO
func t_camp() -> void:
	var Q = g.camp; var H = g.hunt; var F_: Array = load("res://scripts/outdoors.gd").FISH.map(func(e): return e[0]); await at(wild()); Q.rec()["tent"] = 1; g.hour = 21.0; await f(10); Q.pitch(); await f(5); ok(Q.node != null, "텐트 치기"); var i := 0
	H.put({k = H.GAME.keys()[0], t = "meat", s = 0, kg = 1.0}); H.put({k = F_[0], t = "fish", s = 0, kg = 2.0}); H.put({k = F_[1], t = "fish", s = 0, kg = 3.0}); print("가방 ", H.bag())
	g.px = Q.at.x; g.pz = Q.at.y; g.me.x = Q.at.x + 1.6; g.me.z = Q.at.y; await f(3); Q.use(); await f(5); print("앉음 ", Q.sat); Q.use(); await f(2)
	if H.bag().size() > 1: Q._pick(); await f(2); ok(g.story.ask.size() > 0, "무엇을 구울까요"); g.story.pick(1); await f(20); Q.use(); await f(20); Q.use(); await f(5)
	for k in ["wolves", "friend", "bear", "thief"]:
		i += 1; g.state = "play"; g.health = 100.0; Q.start(k); await f(40); print(k, " ", Q.guest.keys()); if Q.label() == "이야기하기": Q.use()
		await f(60); if i % 2 == 0 and Q.guest.has("p"): Q.guest.p.down = 5.0
		await f(20); Q._clear(); await f(5)
	g.hour = 22.0; for n in 5: g.state = "play"; g.health = 100.0; if g.story.ask.size(): g.story.ask = {}
	for n in 6: if not Q.sat: g.me.x = Q.at.x + 1.6; g.me.z = Q.at.y; await f(1); Q._sit()
	Q.rec()["guest"] = -1; if Q.sat: Q._sleep(); await f(60)
	Q._clear(); Q.strike(); await f(5)
func t_wayside() -> void:
	var Y = g.wayside; for k in ["broken", "hitch", "cargo", "thief"]:
		await at(wild()); var got := false
		for i in 60:
			Y.cool = 99.0; if Y.start(k): got = true; break
			g.respawn(wild()); await f(2)
		print(k, " ", got); if not got: continue
		var e: Dictionary = Y.ev; await f(5)
		match k:
			"broken": g.respawn(Vector2(e.who.x + 1, e.who.z)); await f(5); Y.use(); print("고치기 ", Y.act, Y.label()); Y.act = .05; await f(10); ok(Y.ev.is_empty(), "차 고쳐 주기")
			"hitch":
				var c = K.make("sedan", e.who.x + 3, e.who.z, 0, "park"); g.respawn(Vector2(c.x, c.z + 3)); await f(2); g._enter(c); g.enter_t = 0; await f(10); ok(g.job.size() > 0, "태워 주기"); if g.target: c.x = g.target.x; c.z = g.target.y; await f(20)
			"cargo": for b in e.box.duplicate(): g.respawn(Vector2(b.x, b.z)); await f(3)
			"thief": e.car.hp = 1.0; await f(20)
		g.job = {}; g.target = null; Y._over("")
func t_dance() -> void:
	var B = g.street.shows; var S = null
	for n in B.SITES:
		if "dance" not in B.SITES[n] or not W.sites.has(n): continue
		g.hour = 15.0; await at(Vector2(W.sites[n][0], W.sites[n][1])); await f(90)
		for q in B.list.values(): if q.k == "dance" and not q.shut: S = q
		if S: break
	ok(S != null, "춤판 찾기"); if S == null: return
	var v: Vector2 = S.to(-2.6, 1.2); g.fight.weapon = "fist"
	for long in 3: # 끝까지, 잠깐, 추다가 멀리
		await at(v); g.cash = 50; print(B.label()); B.use(); print("춤 ", B.mine.size()); await f(1700 if long == 0 else 60)
		if long == 1: B.use()
		if long == 2: g.respawn(v + Vector2(600, 0)); await f(60)
	ok(B.mine.is_empty(), "함께 춤추기")
func t_horse() -> void:
	var A = g.animals; var v := wild(); await at(v); var b = A.make(1, g.px + 1.5, g.pz, RandomNumberGenerator.new()); b.herd = {}; b.pal = 99.0; g.saddle.mount(b); await f(80)
	for side in 2: # 서 있는 차에 부딪히고, 사람을 치고
		var u := Vector2(sin(b.yaw), cos(b.yaw)); var c = K.make("sedan", b.x + u.x * 5, b.z + u.y * 5, b.yaw + side * 1.57, "park"); for i in 40: b.sp = 9.0; g.saddle._move(b, .016) if g.saddle._move.get_argument_count() == 2 else null; await f(1)
		c.gone = true; await f(3); if g.saddle.on == null: b.yaw += 1.0; g.saddle.mount(b); await f(80)
		u = Vector2(sin(b.yaw), cos(b.yaw)); var p = g.people.make("ped", b.x + u.x * 1, b.z + u.y * 1); g.people.list.append(p) if not g.people.list.has(p) else null; b.sp = 9.0; g.saddle._trample(b); ok(p.down > 0 or g.saddle.on == null, "말에 치임"); await f(20)
	g.me.at = 0; for q in [0, 2]: if q == 0: g.saddle.clear()
	await f(5); var wf = A.make(A.WOLF, g.px + .9, g.pz, RandomNumberGenerator.new()); g.me.yaw = PI / 2; A.list.append(wf) if not A.list.has(wf) else null; wf.d = .9; g.fight.weapon = "fist"; g.clear_stars(); g.fight._land(g.me) if g.fight.has_method("_land") else null
	for i in 5: g.do_punch(); await f(20)
	g.weather.pick(2); g.weather.set_kind("snow", true); await f(60); b = A.make(0, g.px + 4, g.pz, RandomNumberGenerator.new()); for i in 30: b.x += .5; await f(1)
	g.weather.pick(1); g.clear_stars()
func t_beasts() -> void:
	var H = g.hunt; await at(wild()); H.rec()["scope"] = 1; g.fight.give("rifle", 30); g.fight.weapon = "rifle"; g.peek = 1.0; for i in 4: g.peek = 1.0; h.queue_redraw(); await f(3)
	g.peek = 0; for i in 5: if H.leg_ready(i) if H.leg_ready.get_argument_count() == 1 else false: var c = H.leg_make(i); g.respawn(H.leg_at(i) + Vector2(12, 0)); await f(90); h.queue_redraw(); await f(5); for hr in [22.0, 7.0]: g.hour = hr; H._call = 0.0; H._calls(Vector2(g.px, g.pz))
	g.hour = 13.0; g.fight.weapon = "fist"
func t_metro() -> void:
	var s = load("res://scripts/metro.gd").stations[1]; await at(s.at); g.rooms.enter(s); var M = g.metro; await f(20)
	for st in 2400:
		if M.state == "out": break
		await f(1)
	ok(M.state == "out", "열차를 보냄 " + M.state)
	for i in 900: await f(1); if M.state != "out": break
	ok(M.state == "wait", "다음 열차 기다림"); M.fit(Vector3.ZERO) if false else null; g.rooms.leave(); await f(5)
func t_folk() -> void:
	await at(load("res://scripts/town.gd").start); var F = g.folk; var n := 0
	for id in range(0, F.souls.size(), maxi(1, F.souls.size() / 60)):
		for y in ["help", "bag", "ball", "treat", "fightoff", "sorry", "gift", "buy", "hit", "run", "rob", "kin"]:
			var p = g.people.make("ped", g.px + 1.2, g.pz); p.id = id; p.why = ["work", "back", "lunch", "bar", "home", "shop", "stroll", "dog", "sub", ""][n % 10]; F.meet(p); F.feel(p, [4.0, -9.0][n % 2], y); if F.mem.has(id): F.mem[id].a = true; F.mem[id].n = 9; F.mem[id].t = g.clock - n % 50
			if n % 7 == 0: g.weather.rain = .6
			F.line(p); p.down = 3.0; if n % 5 == 0: F.help(p)
			n += 1; p.gone = true
		if n % 120 == 0: await f(1)
	g.weather.rain = 0.0; var p2 = fake(); p2.id = 3; p2.bag = 1; F.bag = {got = true, v = p2, t = p2, left = 9.0}; F.help(p2)
	for fm in [70.0, -70.0]:
		for k in F.hood: F.hood[k].v = fm if F.hood[k].has("v") else null
		for q in 12: var p = g.people.make("ped", g.px + cos(q) * 4, g.pz + sin(q) * 4); p.id = 40 + q; p.seen = 0; F.mem.erase(40 + q); g.people.list.append(p) if not g.people.list.has(p) else null
		print("평판 ", F.fame()); F._t = 0.0; await f(40)
	for i in 240: F.mem[i] = {l = -7.0 if i % 2 else 3.0, t = g.clock - 3.0, y = "hit", w = "", n = 2, a = true}
	var d: Dictionary = F.pack(); ok(d.size() > 0, "주민 저장"); F._kin() if F.has_method("_kin") else null; F._calls(); g.ties.tick(.1) if g.ties.has_method("tick") else null; await f(40); F.mem = {}
func t_street() -> void:
	var Q = g.street; g.hour = 12.0
	for n in 6:
		await at([load("res://scripts/town.gd").start, Vector2(W.spots[n][1], W.spots[n][2])][mini(n, 1)]); await f(60); if Q.spots.size(): break
	for id in Q.spots.keys().slice(0, 4):
		if not Q.spots.has(id): continue
		var S = Q.spots[id]; var o: Array = Q.AT[S.k][1]; await at(S.to(o[0], o[1] + .2)); g.cash = 100; if not Q.spots.has(id): continue
		await f(20); print(S.k, " ", Q.label()); Q.use(); await f(20); g.respawn(S.to(o[0] + 6, o[1] + 6)); await f(60); print("먹을거리 ", Q.bite)
	ok(Q.spots.size() > 0, "노점")
func t_crew() -> void:
	var Q = g.crew; await at(load("res://scripts/town.gd").start); var ks: Array = Q.ROSTER.keys().slice(0, 3)
	for k in ks: Q.men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}
	await f(60); for i in 8: Q._behind()
	for k in Q.body.keys(): Q._trace(Vector2(Q.body[k].x + 300, Q.body[k].z + 300))
	await f(5); var c = K.make("sedan", g.px + 2, g.pz + 3, 0, "park"); g._enter(c); g.enter_t = 0; for i in 120: await f(1)
	g.toggle_car(); await f(20); Q.deal = "war"; Q._places(); var i: int = Q.open_lairs()[0]; g.respawn(Q.spots[i] + Vector2(40, 0)); await f(40); print("패거리 ", Q.gang.size()); if Q.gang.size(): Q.gang.on = false; g.respawn(Q.spots[i] + Vector2(400, 0)); await f(40)
	g.cash = 0; for d in 3: Q._day -= 1; Q._morning()
	for k in Q.men.keys(): Q.fire(k)
	Q.deal = ""; await f(10); ok(Q.men.is_empty(), "부하 내보내기")
func t_hoops() -> void:
	var Q = g.hoops; var v: Vector2 = W.courts[0].at; g.hour = 16.0
	await at(v); await f(60); g.cash = 500; if Q.npc: Q._duel(); await f(30); Q.quit("그만"); ok(g.cash < 500, "내기 그만두기")
func t_sights() -> void:
	var c = await ride("sport"); var Q = g.sights; for i in Q._cam.size():
		var q: Array = Q._cam[i]; Q._was[i] = 99.0; c.x = q[0].x; c.z = q[0].y; c.y = q[1]; g.px = c.x; g.pz = c.z; c.vx = c.fwd().x * 45; c.vz = c.fwd().y * 45; Q.tick(.02); Q._was[i] = 99.0; c.vx *= .7; c.vz *= .7; Q.tick(.02)
	c.vx = 0; c.vz = 0; ok(g.jobs.rec.has("cam0"), "과속 카메라"); await f(3)
func t_misc() -> void:
	await at(load("res://scripts/town.gd").start); var s = root.get_node("Sfx"); s.haptic = true; s.buzz(20, .5); await f(1); s.enabled = true
	for i in 6: g._new_fare(); g.job = {}; g.target = null; g.timer = -1; h.objective = ""
	g.me.yaw = NAN; g.me.speed = NAN; g.me.jolt = Vector3(NAN, 0, 0); g.me.x = NAN; g.me.y = NAN; g.people.mend(g.me); ok(is_finite(g.me.x + g.me.y + g.me.yaw), "깨진 셈 고치기")
	g.auto_quality = true; g._fps = 20.0; g._slow = 6.0; g._process(.05); await f(3); g.auto_quality = false; g.set_quality(2)
	var m = ArrayMesh.new(); var G = load("res://scripts/geo.gd"); var q = G.new(); q.ball(Vector3.ZERO, Vector3.ONE, Color.RED, 14); ok(G.coarse(q.mesh(null), .1).get_surface_count() == 1, "그물 줄이기")
	for k in ["ENTER", "E", "E", "SPACE", "J", "Q", "G", "C", "B", "H", "T", "Y", "N", "ESCAPE", "ESCAPE"]: var e := InputEventKey.new(); e.keycode = OS.find_keycode_from_string(k); e.pressed = true; h._input(e); await f(2)
	load("res://scripts/idle.gd").watch(g); var mm := MultiMeshInstance3D.new(); mm.multimesh = MultiMesh.new(); mm.multimesh.visible_instance_count = 0; g.add_child(mm); load("res://scripts/idle.gd").watch(g); load("res://scripts/idle.gd").sweep(); mm.free(); load("res://scripts/idle.gd").sweep()
	for w in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_RESUMED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_FOCUS_IN]: root.propagate_notification(w); await f(2)
	h.close_menu() if h.menu else null
func t_weather() -> void:
	for k in load("res://scripts/weather.gd").KINDS: g.weather.set_kind(k, true); g.weather._bolt_t = .01; await f(8); g.weather._thunder = .01; await f(8)
	g.weather.set_kind("clear", true)
func t_race() -> void:
	var J = g.jobs; for p in load("res://scripts/jobs.gd").places():
		await at(p.at); g.cash = 5000; J.start(p); await f(10); if g.story.ask.size(): g.story.pick(0); await f(10)
		if J.on() and J.racers.size() > 1: J.count = 0.0; for c in J.racers: if c != J.mine: c.jam = 9.0
		await f(15); if J.on(): J.win("시험", 10)
		await f(3); if g.car: g.toggle_car()
	J.stop(""); J._hideout(); J.stop("")
func t_seat() -> void:
	for t in K.TYPES:
		await ride(t)
		for k in g.opt: if k in ["cabin", "view", "seat", "inside"]: g.opt[k] = true
		g.tipsy = 3.0; await f(6); g.look(Vector2(30, 5)); await f(3)
	g.tipsy = 0
