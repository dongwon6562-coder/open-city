extends SceneTree
## 현금 수송차: -s tests/truck.gd -- route / loop / load / ambush / spike / shot / boom / drive / lost / shop / save / bot 씨앗 [ram|spike|bank]
var g; var A; var H; var C; var W; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func at(v: Vector2) -> void: g.moves.stop(g.me); g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; g.me.y = C.ground(v.x, v.y, A.c.y + .6) if A and A.c else C.ground(v.x, v.y); g.me.speed = 0; g.mv = Vector2.ZERO
func at2() -> Vector2: return Vector2(g.px, g.pz)
func clean() -> void:
	if g.car: g.toggle_car(); g.car = null; g.me.hidden = false
	A.clear(); A.rec = {last = -1e6, n = 0, best = 0}; g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.law.known = {}; g.health = 100; g.me.down = 0; g.me.ko = false; g.state = "play"; H.carry = {}; H.kit = {}; g.job = {}; g.target = null; g.hour = 11.0
## 수송차를 길의 v 자리에 놓고 나는 그 뒤에
func put(v: float, back := 16.0) -> void:
	A.plan(); var L: Array = A._on(v); var l: Array = load("res://scripts/cars.gd").lane_at(L[0], L[1], L[2], L[0].lane()); g.respawn(l[0] - l[1] * back); g.state = "play"; g.hour = 11.0; await f(3); A.put(L, l); at(l[0] - l[1] * back); await f(2)
func mid() -> float: # 은행 사이 곧고 긴 길
	var b := 0.0; var bl := 0.0
	for l in A.legs: if l.e.len > bl and l.e.len < 400 and l.e.k != "hw": bl = l.e.len; b = l.s0 + l.e.len * .35
	return b
func beat() -> void: # 경비를 쓰러뜨린 셈
	for p in A.men: if is_instance_valid(p): g.fight.knock_out(p, Vector2(.1, 0), null)
func rear() -> void: at(A._world(0, -4.0)); await f(2)
func press(want: String, n := 300) -> bool:
	g.moves.stop(g.me); if g.hud._use_name() != want: print("   단추: '", g.hud._use_name(), "' (바란 것 ", want, ") ", A.label(), " 일 ", g.job, g.active, g.jobs.on(), " mo ", g.me.mo.size(), " 차 ", g.car != null, " ", A.st, " want ", A.want, " ", A._local(at2()) if A.c else "", " story ", g.story.label(), " down ", g.me.down, g.state, " kit ", H.kit); return false
	g.hud._use(); for i in n: await physics_frame; if A.act == "": break
	return true
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true; var a := OS.get_cmdline_user_args(); var m: String = a[0] if a.size() else "route"
	seed(int(a[1]) if a.size() > 1 else 1); g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await f(3); g.start(); await f(3); H = g.heist; A = H.haul; g.opt.tips = false; g.weather.set_kind("clear", true); g.traffic_max = 12
	match m:
		"route":
			var t := Time.get_ticks_msec(); A.plan(); print("   길 셈 ", Time.get_ticks_msec() - t, "ms, 길이 ", roundi(A.length), "m, 길 ", A.legs.size()); ok(A.legs.size() > 3 and A.stops.size() == 3, "은행 세 곳을 잇는다")
			for q in H.list(): var n_ = W.near(q.at.x, q.at.y); print("   은행 ", q.n, " ", q.at.round(), " ", n_.e.k, " 길이 ", roundi(n_.e.len), " 일방 ", n_.e.one, " 폭 ", n_.e.w, " ", W.district_name(q.at.x, q.at.y))
			var bad_ := 0; for i in A.legs.size(): var p: Dictionary = A.legs[i]; var n: Dictionary = A.legs[(i + 1) % A.legs.size()]; var e: int = p.e.b if p.dr > 0 else p.e.a; if e != (n.e.a if n.dr > 0 else n.e.b): bad_ += 1
			ok(bad_ == 0, "길이 모두 이어진다 %d" % bad_)
			for s in A.stops: var L: Dictionary = A.legs[s.leg]; var l: Array = load("res://scripts/cars.gd").lane_at(L.e, L.dr, s.q, L.e.w); ok(l[0].distance_to(s.door) < 26, "은행 %d 앞 %.0fm" % [s.n, l[0].distance_to(s.door)])
			g.hour = 11.0; ok(A.out(), "낮에는 나온다"); g.hour = 22.0; ok(not A.out(), "밤에는 없다")
		"loop": # 차로 따라다니며 한 은행에 서는지, 막히지 않는지
			var i := int(a[1]) if a.size() > 1 else 0; clean(); A.plan(); var s: Dictionary = A.stops[i % 3]; await put(s.at - 150); var got := false; var t := 0.0; var still := 0.0
			while t < 75 and A.c: await f(6); t += .1; at(Vector2(A.c.x, A.c.z) - A.c.fwd() * 30); g.me.hidden = true; got = got or A.st == "load"; still = still + .1 if A.st == "run" and absf(A.c.speed()) < .5 else 0.0
			ok(got, "은행 앞에 섰다"); ok(A.c != null and A.st == "run", "다시 떠났다 (%s, %.0f초)" % [A.st, t]); ok(still < 12, "막히지 않았다 %.0f" % still)
		"load":
			clean(); A.plan(); var s: Dictionary = A.stops[int(a[1]) % 3 if a.size() > 1 else 0]; await put(s.at - 40, 30); for i in 1200: await physics_frame; if A.st == "load" and A.open_ > .9: break
			ok(A.st == "load" and A.men.size() == 2, "경비 둘이 내렸다"); await f(400); at(A._world(0, -5.0)); await f(60); ok(A.st == "load", "처음엔 말로만"); await f(200); ok(A.st == "halt" and A.radio > 0, "비키지 않으면 총을 뽑는다 %s 별 %d" % [A.st, g.stars]); g.health = 100; beat(); await rear(); g.health = 100; var go: bool = await press("돈가방 담기", 900); ok(go and H.carry.get("own", 0) == 6 and H.carry.sum == 7200, "열린 문에서 여섯 다발 %s" % [H.carry])
		"ambush":
			clean(); A.plan(); await put(mid()); var c = A.c; var my = g.cars.make("suv", g.px, g.pz, c.yaw); g._enter(my); await f(2); var n := 0
			for i in 12: A.ram(c, 12.0); n += 1; await f(20); if A.st == "halt": break
			ok(A.st == "halt", "들이받아 세웠다 %d번" % n); ok(A.radio > 0, "무전 %.0f초" % A.radio); ok(A.men.size() == 2, "경비가 내린다"); g.car = null; g.me.hidden = false; await f(120); g.me.down = 0; await rear(); g.me.down = 0; ok(A.label() == "잠긴 뒷문", "문 %s %s 별 %d 체력 %d %s %s" % [A.label(), g.hud._use_name(), g.stars, g.health, g.state, g.me.down]); beat(); await f(2); var q = A.men[0]; at(Vector2(q.x, q.z)); await f(1); g.health = 100
			ok(await press("열쇠 찾기") and A.key, "열쇠"); await rear(); ok(await press("뒷문 열기"), "연다"); await f(50); ok(A.open_ > .9 and A.radio < 9, "열렸다 별 %d" % g.stars); H.kit.bag = 1; g.health = 100; ok(await press("돈가방 담기", 900) and A.left == 0 and H.carry.sum == 12000, "열 다발 %s" % [H.carry]); await f(5); ok(g.job.has("own"), "일이 걸렸다 " + g.hud.objective)
			g.clear_stars(); g.heat = 0; A.clear(); var c0: int = g.cash; at(load("res://scripts/town.gd").fence); C.stream(g.px, g.pz, true); await f(5); g.hud._use(); await f(3); ok(g.cash - c0 == 12000, "몫 $%d  %s" % [g.cash - c0, g.hud._title]); ok(A.resting() and not A.out(), "이틀 쉰다")
		"spike":
			clean(); A.plan(); await put(mid(), 20); H.kit = {spike = 2}; var c = A.c; var o: Vector2 = Vector2(c.x, c.z) + c.fwd() * 45; at(o); await f(2); ok(await press("못판 깔기", 1), "깐다"); at(o + Vector2(c.fwd().y, -c.fwd().x) * 14); for i in 900:
				await physics_frame; if A.st == "halt": break
				if i % 100 == 0: print("   ", A._local(o).round(), " v ", snappedf(c.speed(), .1), " ", A.st, " ", g.pursuit.strips.map(func(q): return [q.k, q.past, q.y, c.y, q.half, q.at.round()]))
			ok(load("res://scripts/pursuit.gd").count(c) >= 2, "터진 바퀴 %d" % load("res://scripts/pursuit.gd").count(c)); ok(A.st in ["flee", "halt"], A.st); ok(H.kit.spike == 1, "하나 썼다"); for i in 900: await physics_frame; if A.st == "halt": break
			ok(A.st == "flee" and A.grit < 65, "앞바퀴 둘, 느려졌다 %s 힘 %.0f" % [A.st, A.grit])
		"shot":
			clean(); A.plan(); await put(mid(), 12); g.fight.give("rifle", 90); g.fight.weapon = "rifle"; var n := 0; var c = A.c
			for i in 60: var d: Vector2 = Vector2(c.x, c.z) - at2(); g.fight.shoot(g.me, atan2(d.x, d.y), 60, 40.0); n += 1; at(Vector2(c.x, c.z) - c.fwd() * 10 + Vector2(c.fwd().y, -c.fwd().x) * 5); g.health = 100; await f(12); if A.st == "halt": break
			ok(A.st == "halt", "소총 %d발, 바퀴 %d개" % [n, load("res://scripts/pursuit.gd").count(c)])
		"boom":
			clean(); A.plan(); await put(mid()); H.kit = {boom = 1}; A.alarm(); A._halt(); beat(); await f(90); await rear(); ok(await press("폭약 붙이기"), "붙인다"); at(A._world(0, -14)); await f(330); ok(A.open_ > .9 and A.left == 7 and not H.kit.boom, "남은 다발 %d" % A.left); ok(g.health > 90, "떨어져 있으면 안 다친다 %d" % g.health)
		"drive":
			clean(); A.plan(); await put(mid()); g._enter(A.c); ok(g.car == null, "달리는 수송차에는 못 탄다 " + g.hud._toast); A.alarm(); A._halt(); beat(); await f(60); g._enter(A.c); await f(10); ok(g.car == A.c, "멈춘 뒤에는 탄다"); g.law.add(2.0); g.unseen = 5.0; await f(5); ok(g.unseen < .5 and g.stars > 0, "추적 장치 %.1f" % g.unseen); g.hud.stick = Vector2(0, -1); await f(60); ok(A.c != null and A.st == "halt", "몰고 가도 그대로"); g.toggle_car(); await f(40); A.key = true; await rear(); ok(await press("뒷문 열기"), "내려서 연다")
		"lost":
			clean(); A.plan(); await put(mid()); A.alarm(); at(Vector2(A.c.x, A.c.z) + Vector2(430, 0)); await f(5); ok(A.c == null and A.resting(), "놓치면 사라지고 쉰다"); ok(A.rec.last + A.REST - g.clock < 15, "%.0f시간 뒤" % (A.rec.last + A.REST - g.clock))
			clean(); await put(mid()); A.alarm(); A._halt(); g.estate.drop(); await f(3); ok(A.c == null, "쓰러지면 정리")
			clean(); await put(mid()); A.alarm(); A.c.hp = 0; A.c.dead = true; await f(3); ok(A.left == 0 and A.label() == "", "불타면 돈도 탄다")
		"shop":
			clean(); g.respawn(load("res://scripts/town.gd").fence); g.state = "play"; await f(5); g.cash = 2000; ok(H.label() == "은행 털 준비하기", H.label()); g.hud._use(); await f(3); g.shops.tab = "truck"; var l: Array = g.shops.list() if g.shops.has_method("list") else A.shop(g.shops); print("   ", l.map(func(e): return e.n)); var s0: int = g.cash; A.shop(g.shops)[1].f.call(); A.shop(g.shops)[2].f.call(); ok(g.cash == s0 - 500 and A.known() and H.kit.get("spike", 0) == 1, "정보와 못판 $%d %s" % [s0 - g.cash, H.kit])
		"save":
			clean(); A.rec = {last = g.clock, n = 2, best = 9000}; A.tip = g.clock + 5; H.carry = {n = 3, sum = 8400, ghost = false, who = [], own = 6}; var d = JSON.parse_string(JSON.stringify(H.pack())); H.carry = {}; A.rec = {}; H.unpack(d); ok(H.carry.sum == 8400 and H.carry.n == 3 and A.rec.n == 2 and A.resting(), "저장 %s %s" % [H.carry, A.rec])
		"bot": await bot(int(a[1]) if a.size() > 1 else 1, a[2] if a.size() > 2 else "ram")
	print("끝 ", m, " 실패 ", bad); quit(1 if bad else 0)

## 사람처럼 한 판: 쫓아가 세우고(또는 못판, 은행 앞) 싸우고 담고 따돌린다. 장비: 권총(기본) 또는 STRONG=1이면 소총과 조끼
func bot(s: int, kind: String) -> void:
	clean(); var K = g.cars; var strong := OS.has_environment("STRONG"); g.fight.give("pistol", 96); g.fight.weapon = "pistol"; g.traffic_max = 15; g.cash = 0
	if strong: g.fight.give("rifle", 120); g.fight.weapon = "rifle"; g.fight.armor = 100; g.shops.max_hp = 150; g.health = 150; H.kit.bag = 1
	A.plan(); var v := fposmod(s * 773.0, A.length); if kind == "bank": v = A.stops[s % 3].at - 45
	await put(v, 45.0); var mc = K.make("sedan" if not strong else "sport", g.px, g.pz, A.c.yaw, "park", "", A.c.y + .5); var path := PackedVector2Array(); var t := 0.0; var t_halt := -1.0; var t_take := -1.0; var t_end := -1.0; var low := 999.0; var hits := 0; var g0: float = A.grit; var ph := "chase"; var pt := 0.0; var esc := 0.0
	if kind == "spike": H.kit.spike = 3
	if kind != "bank": g._enter(mc)
	var ch := 999.0; var jam := {t = 0, side = 0.0, at = Vector2.ZERO}
	var walk := func(to: Vector2) -> float:
		var me := at2(); pt -= 1 / 60.0; if pt <= 0 or path.is_empty(): pt = .6; path = C.route(me.x, me.y, to.x, to.y, false, g.me.y, g.me.y) if C.blocked(me.x, me.y, to.x, to.y, 1.0, g.me.y, g.me.y) else PackedVector2Array([to])
		path = C.trim(path, me.x, me.y, g.me.y); var q: Vector2 = path[0] if path.size() else to; var d := q - me; jam.t += 1; if jam.t % 40 == 0: jam.side = (1.2 if randf() < .5 else -1.2) if jam.at.distance_to(me) < .5 else 0.0; jam.at = me
		d = d.rotated(jam.side); g.cam_yaw = atan2(d.x, d.y); g.cam_free = 9; g.hud.stick = Vector2(0, -1.0 if me.distance_to(to) > 1.2 else -.45); return me.distance_to(to)
	while t < 125:
		await physics_frame; t += 1 / 60.0; low = minf(low, g.health); g.hud.stick = Vector2.ZERO; g.hud.fire = false; g.hud.guard = false; g.hud.gas = 0.0; g.hud.brake = 0.0; g.hud.steer = 0.0
		if ph != "chase" and OS.has_environment("CARLOG") and mc.hp < ch - .5: print("   차- ", ph, " ", roundi(t), " ", snappedf(ch - mc.hp, .1), " hit_t ", mc.hit_t > .1, " v ", Vector2(mc.vx, mc.vz).length(), " 총 ", g.hud.fire, " 가까운 차 ", K.list.filter(func(o): return o != mc and Vector2(o.x - mc.x, o.z - mc.z).length() < 7).map(func(o): return [o.type, o.mode, roundi(o.speed())]))
		ch = mc.hp
		if ph in ["car", "escape"] and H.carry.is_empty(): print("   돈 사라짐 ", roundi(t), " ", ph, " 일 ", g.job, " ", g.state, " A ", A.st, " left ", A.left, " 알림 ", g.hud._toast, " 차 ", g.car.type if g.car else "-", " 별 ", g.stars); break
		if A.grit < g0: hits += 1; g0 = A.grit
		if g.state == "down": print("   쓰러짐 ", ph, " ", roundi(t), "초 ", g.down_why); break
		if g.fight.mag.has(g.fight.weapon) and g.fight.mag[g.fight.weapon] <= 0 and g.fight.ammo[g.fight.weapon] <= 0: g.fight.give(g.fight.weapon, 24)
		if A.st == "halt" and t_halt < 0: t_halt = t; ph = "fight"; print("   내 차 ", roundi(mc.hp), "/", mc.spec.hp)
		if ph in ["fight", "loot", "car"] and g.car == null and g.me.down <= 0:
			var tg = null; var r := 30.0 if ph == "fight" else 15.0
			for q in g.people.list: if q.kind in ["foe", "cop"] and not q.ko and not q.gone and not q.hidden and q.down <= 0: var l := at2().distance_to(Vector2(q.x, q.z)) * (1.0 if q.kind == "foe" else 1.3); if l < r and not C.blocked(g.px, g.pz, q.x, q.z, 1.3, g.me.y, q.y): r = l; tg = q
			if tg: g.hud.guard = true; g.hud.fire = Engine.get_physics_frames() % 30 < 22; g.cam_yaw = lerp_angle(g.cam_yaw, atan2(tg.x - g.px, tg.z - g.pz), .18); g.cam_free = 9; A.act = A.act; continue
		match ph:
			"chase":
				if A.c == null: print("   놓침 ", roundi(t), "초"); break
				var T := Vector2(A.c.x, A.c.z)
				if kind == "bank":
					if A.st == "load" and A.open_ > .9 and t > 8: g.hud.guard = true; g.cam_yaw = atan2(T.x - g.px, T.y - g.pz); g.cam_free = 9; if at2().distance_to(T) > 11: g.hud.guard = false; walk.call(T)
					continue
				if kind == "spike" and g.car and H.kit.spike == 3 and t > 1: # 앞질러 놓고 내려 깐다
					var o: Vector2 = T + A.c.fwd() * 55; var n = W.near(o.x, o.y, A.c.y, true); var p: Vector2 = n.e.at(n.s)[0]; g.toggle_car(); await f(3); g.me.via = {}; at(p); g.moves.stop(g.me); await f(1); g.hud._use(); mc.x = p.x + 12; mc.z = p.y + 6; at(p + Vector2(9, 5)); continue
				if g.car == null:
					if kind == "spike" and A.st == "flee" or t > 25: g._enter(mc)
					continue
				var d := T - at2(); var l := d.length(); pt -= 1 / 60.0; var to := T + Vector2(A.c.vx, A.c.vz) * clampf(l / 40, 0, .7)
				if l > 26 and C.blocked(g.px, g.pz, T.x, T.y, 1.2, g.car.y, A.c.y):
					if pt <= 0 or path.is_empty(): pt = 1.0; path = C.route(g.px, g.pz, T.x, T.y, true, g.car.y, A.c.y)
					path = C.trim(path, g.px, g.pz, g.car.y); if path.size(): to = path[0]
				var an: float = K._aim(g.car, to); var want := 38.0 if absf(an) < .5 else 11.0; K._throttle(g.car, want, g.car.speed(), 1 / 60.0); g.hud.steer = clampf(an * 2.0, -1, 1) * (-1.0 if g.car.rev > 0 else 1.0); g.hud.gas = g.car.thr; g.hud.brake = g.car.brake
			"fight":
				if g.car:
					if absf(g.car.speed()) > 3: g.hud.brake = 1.0
					elif g.enter_t <= 0: g.toggle_car()
					continue
				if A.men.any(func(q): return is_instance_valid(q) and not q.ko and not q.gone): var q = A.men.filter(func(q): return is_instance_valid(q) and not q.ko and not q.gone)[0]; walk.call(Vector2(q.x, q.z)); continue
				ph = "loot"
			"loot":
				if A.c == null: print("   수송차가 사라짐"); break
				if A.act != "": continue
				if A.left < 1 or H.carry.get("own", 0) >= H.cap(): ph = "car"; t_take = t; continue
				var goal: Vector2 = A._world(0, -4.1); if not A.key and A.open_ < .1: var ko: Array = A._fell.values(); ko.sort_custom(func(a, b): return a.distance_to(at2()) < b.distance_to(at2())); if ko.is_empty(): print("   열쇠 없음"); break
				else: goal = ko[0]
				if A.label() in ["열쇠 찾기", "뒷문 열기", "돈가방 담기"]: A.use()
				else: # 차 옆이면 뒤 모서리를 돌아간다
					var me_: Vector2 = A._local(at2()); var gl: Vector2 = A._local(goal); if me_.y > -3.6 and me_.y < 4 and absf(me_.x) < 6 and (absf(gl.x) < 1.4 or me_.x * gl.x < 0): goal = A._world(signf(me_.x) * 2.2, -4.6) if absf(me_.x) > 1.6 else goal
					walk.call(goal)
			"car":
				if mc.dead or mc.gone or mc.hp < 15: print("   내 차가 부서져 다른 차로 (체력 %.0f)" % mc.hp); var q: Vector2 = load("res://scripts/town.gd").curb(at2() + Vector2(24, 8))[0]; mc = K.make("sedan", q.x, q.y, 0.0, "park", "", g.me.y + .5)
				if g.car: ph = "escape"; K.join_lane(g.car); continue
				if walk.call(Vector2(mc.x, mc.z)) < 3.4 and g.enter_t <= 0: g._enter(mc)
			"escape":
				esc += 1 / 60.0; if g.stars == 0: t_end = t; break
				if g.car == null: ph = "car"; continue
				var m = g.car; m.mode = "flee"; K.drive_lane(m, 1 / 60.0); m.mode = "player"; g.hud.steer = m.st; g.hud.gas = m.thr; g.hud.brake = m.brake
		if OS.has_environment("LOG") and int(t * 60) % 180 == 0: print("   ", roundi(t), " ", ph, " ", A.st, " 거리 ", roundi(A._dist()) if A.c else -1, " 힘 ", roundi(A.grit), " 바퀴 ", load("res://scripts/pursuit.gd").count(A.c) if A.c else 0, " 수송차 v", roundi(A.c.speed()) if A.c else 0, " 나 v", roundi(g.car.speed()) if g.car else 0, " 체력 ", roundi(g.health), " 별 ", g.stars, " 다발 ", H.carry.get("own", 0), " ", A.label(), " ", A.act, " 열쇠 ", A.key, " y", snappedf(g.me.y - A.c.y, .1) if A.c else 0, " 벽 ", C.solid_at(g.px, g.pz, g.me.y + .9, false), " 막대 ", g.hud.stick.length(), " ", snappedf(A.open_, .1), " ", A._local(at2()).round() if A.c else "", " ", A._fell.values().map(func(v): return roundi(v.distance_to(at2()))), " 표적 ", g.fight.lock.kind + str(roundi(Vector2(g.fight.lock.x, g.fight.lock.z).distance_to(at2()))) if g.fight.lock else "", " 경비 ", A.men.map(func(q): return [int(q.hp), roundi(Vector2(q.x, q.z).distance_to(at2())), C.blocked(g.px, g.pz, q.x, q.z, 1.3)] if is_instance_valid(q) else 0), " 경찰 ", g.people.list.filter(func(q): return q.kind == "cop" and not q.ko).size(), " mo ", g.me.mo.size(), " down ", snappedf(g.me.down, .1))
	print("@ %s %d %s: 세움 %.0f초(닿음 %d) 담음 %.0f초 따돌림 %.0f초 끝 %s 체력 %.0f 최저 %.0f 별 %d 돈 $%d" % [kind, s, "강" if strong else "약", t_halt, hits, t_take, t_end, ph, g.health, low, g.stars, H.carry.get("sum", 0)])
