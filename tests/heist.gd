extends SceneTree
## 은행 털기: -s tests/heist.gd -- place / case / quiet / caught / loud / tools / crew / carry / save / bank / shop / bot 번호 씨앗
var g; var H; var C; var W; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func bank(i: int) -> Dictionary: return g.rooms.list.filter(func(q): return q.k == "bank")[i]
func at(v: Vector2) -> void: g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; g.me.speed = 0; g.mv = Vector2.ZERO
func face(v: Vector2) -> void: g.me.yaw = atan2(v.x - g.px, v.y - g.pz); g.cam_yaw = g.me.yaw; g.cam_free = 99
func clean() -> void:
	if g.rooms.cur: g.rooms.leave(true)
	if g.car: g.car = null
	g.people.list.assign([g.me]); g.cars.list.clear(); g.crew.body.clear(); g.clear_stars(); g.heat = 0.0; g.law.known = {}; g.fight.weapon = "fist"; g.health = 100; g.me.down = 0; g.me.ko = false; g.state = "play"; H.carry = {}; H._out = []; g.job = {}; g.target = null; H.masked = false; g.rooms.grudge = {}; g.hud.touches.clear(); g.hud.stick = Vector2.ZERO; for k in H.rec: H.rec[k].last = -1e6
func day(i: int) -> Dictionary:
	clean(); var b := bank(i); g.hour = 11.0; g.respawn(b.at + b.street * 2); g.state = "play"; await f(2); at(b.at); await f(1); g.hud._use(); await f(2); if H.p == null: print("  못 들어감: ", g.hud._use_name(), " ", g.rooms.near_door().get("id"), " ", g.hud._toast, " ", g.state)
	return b
func dark(i: int) -> Dictionary: clean(); var b := bank(i); H.note_(i).see.back = true; g.hour = 23.0; g.respawn(b.rear); g.state = "play"; await f(3); at(b.rear); await f(1); g.hud._use(); await f(240); return b
func do(want: String, n := 400) -> bool: # 단추를 누르고 끝날 때까지
	var c: String = H.can(); if not c.begins_with(want): print("  지금 할 수 있는 일: ", c, " (바란 것 ", want, ")"); return false
	H.use_in(); for i in n: await physics_frame; if H.act == "": break
	return true
func walk(to: Vector2, sp := .42, limit := 1500, near := .5) -> bool: # 스틱으로 걷는다
	var P: Array = g.homes.path(Vector2(g.px, g.pz), to); var last := Vector2(g.px, g.pz)
	for i in limit:
		if H.p == null or P.is_empty(): break
		var d: Vector2 = P[0] - Vector2(g.px, g.pz); if d.length() < (.3 if P.size() > 1 else near): P.pop_front(); continue
		g.cam_yaw = atan2(d.x, d.y); g.cam_free = 9; g.hud.stick = Vector2(0, -sp); await physics_frame
		if i % 90 == 89:
			if last.distance_to(Vector2(g.px, g.pz)) < .3: P = g.homes.path(Vector2(g.px, g.pz), to)
			last = Vector2(g.px, g.pz)
	g.hud.stick = Vector2.ZERO; await f(6); return Vector2(g.px, g.pz).distance_to(to) < near + .4
func danger(v: Vector2, ahead: float) -> bool: # 그 자리에 ahead초 뒤에 서 있으면 보일까
	if H.cams: for i in H.eyes.size(): var e = H.eyes[i]; var d: Vector2 = v - e.at; if not e.dead and d.length() < 6.8 and absf(angle_difference(H.aim_at(i, H._t + ahead), atan2(d.x, d.y))) < .37 and g.homes.clear(e.at, v): return true
	for e in H.men: if e.st != "out": var o := Vector2(e.q.x, e.q.z); var d: Vector2 = v - o; if d.length() < 8.5 and absf(angle_difference(e.q.yaw, atan2(d.x, d.y))) < .95 and g.homes.clear(o, v, 0.0, .95): return true
	return false
func hold(_v: Vector2) -> bool: # 한 프레임 동안 보이는 적을 쏜다
	if H.p == null: return false
	var t = null; var r := 13.0
	for q in g.people.list:
		if q.ko or q.gone or q.down > 0 or not (q.kind == "cop" or H.men.any(func(e): return e.q == q and e.st == "hot")): continue
		var o := Vector2(q.x, q.z); var l := o.distance_to(Vector2(g.px, g.pz)); if l < r and g.homes.clear(o, Vector2(g.px, g.pz)): r = l; t = q
	g.hud.guard = t != null; g.hud.fire = t != null and Engine.get_physics_frames() % 40 < 28
	if t: g.cam_yaw = lerp_angle(g.cam_yaw, atan2(t.x - g.px, t.z - g.pz), .2); g.cam_free = 9; g.hud.stick = Vector2.ZERO
	if H.can() == "fix": H.use_in()
	if H.can() == "vault": H._tool("code" if H.code else "drill")
	if OS.has_environment("LOG") and Engine.get_physics_frames() % 60 == 0: print("   ", snappedf(H._t, .1), " 체력 ", int(g.health), " ", g.state, " 쓰러짐 ", g.me.down, " 적 ", [t.kind, int(t.hp), snappedf(r, .1)] if t else [], " 별 ", g.stars, " 잡힘 ", snappedf(g.bust, .1), " 알약 ", g.fight.ammo.get("rifle", 0) if "ammo" in g.fight else 0, " 경비 ", H.men.map(func(e): return [e.st, int(e.q.hp)]), " 겨눔 ", g.fight.aiming, " 표적 ", g.fight.lock.kind if g.fight.lock else "-", " 시점 ", snappedf(angle_difference(g.cam_yaw, atan2(t.x - g.px, t.z - g.pz)), .01) if t else 0, [t.hidden, t.safe, t.ally, t.wait, snappedf(t.y - g.me.y, .1), C.blocked(g.px, g.pz, t.x, t.z, 1.3, g.me.y, t.y)] if t else [], " 빗나감각 ", snappedf(angle_difference(g.me.yaw, atan2(t.x - g.px, t.z - g.pz)), .01) if t else 0, " 탄 ", g.fight.mag.get("rifle", -1) if "mag" in g.fight else -1, " 장전 ", snappedf(g.fight.reload, .1), " 손든 ", t.hands if t else 0, " 잠금 ", H.lock, " 드릴 ", H.drill)
	await physics_frame; return t != null
func go(to: Vector2) -> void: # 적이 보이면 멈춰 쏘고 아니면 뛴다
	var P: Array = g.homes.path(Vector2(g.px, g.pz), to)
	for i in 60 * 45:
		if H.p == null: return
		if await hold(to): continue
		var me := Vector2(g.px, g.pz); while P.size() and me.distance_to(P[0]) < .35: P.pop_front()
		if P.is_empty(): break
		if i % 90 == 89: P = g.homes.path(me, to)
		var d: Vector2 = P[0] - me; g.cam_yaw = atan2(d.x, d.y); g.cam_free = 9; g.hud.stick = Vector2(0, -.75 if me.distance_to(P[0]) > 1 else -.45)
	g.hud.stick = Vector2.ZERO; g.hud.fire = false; g.hud.guard = false
func covered(v: Vector2) -> bool: # 카메라가 한 바퀴 도는 동안 한 번도 안 비추는 자리
	if H.cams:
		for k in 28:
			if danger(v, k * .5): return false
	return not danger(v, 0.0)
func clear_run(P: Array, me: Vector2) -> bool: # 다음 숨을 자리까지 가는 동안 안 보이나
	var t := 0.0; var o := me; var seen := 0.0
	for q in P:
		var n := maxi(1, int(o.distance_to(q) / .4))
		for k in range(1, n + 1):
			var v: Vector2 = o.lerp(q, float(k) / n); t += o.distance_to(q) / n / 1.8
			if danger(v, t): seen += o.distance_to(q) / n / 1.8; if seen > .5: return false
			if t > .8 and seen < .5 and covered(v): return true
		o = q
	return true
func sneak(to: Vector2, careful: bool) -> bool:
	var P: Array = g.homes.path(Vector2(g.px, g.pz), to); var safe := Vector2(g.px, g.pz); var run := not careful; var back := false
	for i in 60 * 80:
		if H.p == null or H.mode != "sneak": return false
		if H.can() == "grab": H.use_in(); await f(5); continue
		var me := Vector2(g.px, g.pz)
		if not back and (P.is_empty() or me.distance_to(to) < .45): break
		if careful and i % 6 == 0:
			if covered(me): safe = me; back = false
			if not back: P = g.homes.path(me, to); run = clear_run(P, me)
			if not run and not back and danger(me, .4) and me.distance_to(safe) > .3: back = true; P = g.homes.path(me, safe)
		for e in H.men: # 등을 보이고 가까이 있는 경비는 뒤에서 재운다
			var o := Vector2(e.q.x, e.q.z); var m2: Vector2 = me - o
			if careful and e.st != "out" and m2.length() < 4.5 and absf(angle_difference(e.q.yaw, atan2(m2.x, m2.y))) > 1.7 and g.homes.clear(me, o): P = g.homes.path(me, o); run = true; back = false; break
		var d := Vector2.ZERO
		while not P.is_empty():
			d = P[0] - me
			if d.length() < .3: P.pop_front()
			else: break
		if back and P.is_empty(): back = false
		if not P.is_empty() and (run or back): g.cam_yaw = atan2(d.x, d.y); g.cam_free = 9; g.hud.stick = Vector2(0, -.5)
		else: g.hud.stick = Vector2.ZERO
		if i % 60 == 0 and OS.has_environment("LOG"): var r: Vector2 = me - H.p.at; print("   ", snappedf(H._t, .1), " u%.1f v%.1f" % [r.dot(H.p.side) * H.p.m, -r.dot(H.p.axis)], " 카메라 ", H.eyes.map(func(e): return snappedf(e.k, .01)), " 경비 ", H.men.map(func(e): return [e.st, snappedf(e.k, .01), snappedf(Vector2(e.q.x, e.q.z).distance_to(me), .1)]), " 가기 ", run, back)
		await physics_frame
	if OS.has_environment("LOG") and H.p:
		var pr := func(v): var r: Vector2 = v - H.p.at; return "u%.1f v%.1f" % [r.dot(H.p.side) * H.p.m, -r.dot(H.p.axis)]
		print("   도착 ", pr.call(Vector2(g.px, g.pz)), " 목표 ", pr.call(to), " 길 ", P.map(pr))
	g.hud.stick = Vector2.ZERO; await f(10); return H.p != null and Vector2(g.px, g.pz).distance_to(to) < 1.0
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true; var a := OS.get_cmdline_user_args(); seed(int(a[2]) if a.size() > 2 else 3)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await f(3); g.start(); await f(3); H = g.heist; g.opt.tips = false; g.weather.set_kind("clear", true)
	match a[0]:
		"place":
			for i in 3:
				var b := bank(i); g.respawn(b.at + b.street * 6); await f(30); ok(b.lot == load("res://scripts/bank.gd").LIST[i][4], "%s 자리 %s" % [b.name, b.at.round()])
				ok(C.hits(b.at.x, b.at.y, .3, C.ground(b.at.x, b.at.y) + .5).is_empty(), "정문 앞이 비어 있다"); ok(C.hits(b.rear.x, b.rear.y, .3, C.ground(b.rear.x, b.rear.y) + .5).is_empty(), "뒷문 앞이 비어 있다"); ok(absf(C.ground(b.rear.x, b.rear.y) - W.lots[b.lot][6]) < 1.2, "뒷문 앞 땅 높이 %.2f" % (C.ground(b.rear.x, b.rear.y) - W.lots[b.lot][6]))
				var P: PackedVector2Array = C.route(b.rear.x, b.rear.y, b.at.x, b.at.y); ok(P.size() > 0, "뒷문에서 정문까지 길 %d점" % P.size()); var o: Vector2 = b.at + b.street * 9; ok(C.route(b.at.x, b.at.y, o.x, o.y).size() < 5, "정문에서 길로 나간다")
				b = await day(i); ok(H.p != null and H.mode == "visit", "낮에 손님으로 들어간다"); H._open("staff"); H._open("gate"); H._open("vault"); g.homes._link(99); var seen := {0: 1}; var q := [0]
				while q.size(): var k: int = q.pop_back(); for m in g.homes._adj[k]: if not seen.has(m): seen[m] = 1; q.append(m)
				ok(seen.size() == b.nav.size(), "걸을 점이 모두 이어진다 %d/%d" % [seen.size(), b.nav.size()]); for k in b.nav.size(): if not seen.has(k): print("   끊긴 점 ", k)
				for s in b.spots: ok(C.hits(s[2].x, s[2].y, .28, -39.5).is_empty(), "돈다발 앞에 설 수 있다") if not C.hits(s[2].x, s[2].y, .28, -39.5).is_empty() else null
				for t in [b.desk, b.console, b.vault, b.back, b.teller, b.tillat[0], b.tillat[1], b.tillat[2]]: if not C.hits(t.x, t.y, .28, -39.5).is_empty(): ok(false, "설 수 없는 자리 %s" % ((t - b.at)))
				g.rooms.leave(); await f(3); ok(not g.me.inside and Vector2(g.px, g.pz).distance_to(b.at) < 3, "정문으로 나온다")
		"case":
			var b := await day(0); H.note_(0).see = {}; await f(60); H.men[0].face = 0.0; for e in H.men: e.q.yaw = atan2(b.axis.x, b.axis.y)
			for e in [["s_cam", H.w(6.6, .5), H.eyes[0].at], ["s_vault", H.w(4.6, 6.0), b.vault]]:
				at(e[1]); face(e[2]); await f(3); for m in H.men: m.t = 9.0; m.face = atan2(e[1].x - m.q.x, e[1].y - m.q.z) + PI
				await f(60); await do(e[0]); ok(H.knows(e[0].substr(2)), e[0])
			var q = H.men[0].q; var gp := Vector2(q.x, q.z); at(gp - b.axis * 2.5); face(gp); await f(40); await do("s_guard"); ok(H.knows("guard"), "경비 살피기")
			H.note_(0).see.erase("cam"); at(H.w(6.6, .5)); H.men[0].t = 99.0
			for k in 6:
				if H.p == null: break
				face(H.eyes[0].at); H.men[0].face = atan2(g.px - q.x, g.pz - q.z); await f(4); if H.p == null: break
				if H.can() == "s_cam": H.use_in(); await f(150); H.act = ""
			await f(20); ok(H.p == null, "경비가 보는 데서 오래 살피면 쫓겨난다")
			clean(); g.hour = 13.0; g.respawn(b.rear); g.state = "play"; await f(4); at(b.rear); await f(2); ok(H.label() == "뒷문 살피기", H.label()); g.hud._use(); await f(200); ok(H.knows_out(0), "뒷문 살피기"); ok(H.label() == "잠긴 뒷문", H.label())
		"quiet":
			for i in 3:
				var b := await dark(i); ok(H.mode == "sneak" and H.men.size() == i + 1, "밤에 뒷문으로 들어간다. 경비 %d" % H.men.size()); H.kit = {steth = 1, bag = 1}; H.note_(i).see = {cam = 1, vault = 1, guard = 1, back = 1}
				for e in H.men:
					for t in 400: # 등 뒤로 붙는다
						if e.st == "out": break
						var y: float = e.q.yaw; at(Vector2(e.q.x, e.q.z) - Vector2(sin(y), cos(y)) * 1.0); if H.can() == "grab": H.use_in()
						for o in H.men: o.k = 0.0
						for o in H.eyes: o.k = 0.0
						H.noise = 0.0; await physics_frame
				ok(H.men.all(func(e): return e.st == "out"), "경비를 모두 재웠다"); H.radio = {}
				for o in H.eyes: o.dead = true
				ok(H.mode == "sneak", "아직 조용하다"); at(b.vault); face(b.vault - b.axis); await f(4); ok(H.can() == "vault", H.can()); H.use_in(); await f(2)
				for t in 3000:
					if H.dial.is_empty(): break
					if absf(pingpong(H.dial.t, 1.0) - H.dial.z) < .05: H.use_in()
					await physics_frame
				ok(H.opened("vault"), "청진기로 열었다"); await f(180)
				for s in b.spots.size(): at(b.spots[s][2]); await f(2); if H.can().begins_with("cash"): await do("cash")
				ok(H.got == 10, "가방에 10개 %d" % H.got); ok(not H.dyed, "염색 폭탄은 피한다"); at(b.back); await f(3); ok(H.can() == "out", H.can()); H.use_in(); await f(4); ok(Vector2(g.px, g.pz).distance_to(b.rear) < 1.5 and g.stars == 0 and H.carry.get("ghost", false), "뒷문으로 조용히 나온다"); ok(H.resting(i), "은행이 쉰다"); var c0: int = g.cash
				at(load("res://scripts/town.gd").fence); C.stream(g.px, g.pz, true); await f(5); ok(H.label() == "몫 나누기", H.label()); g.hud._use(); await f(3); print("   받은 돈 $", g.cash - c0); ok(g.cash - c0 > [7000, 16000, 36000][i], "몫을 받았다"); ok(g.job.is_empty() and g.target == null, "일이 끝났다")
		"caught":
			var b := await dark(1); for e in H.men: e.st = "gone"; e.q.gone = true
			H.men = []; at(H.eyes[3].at + Vector2(sin(H.eyes[3].base), cos(H.eyes[3].base)) * 3.0); for t in 1500: await physics_frame; if H.mode == "loud": break
			ok(H.mode == "loud" and g.stars >= 3, "카메라에 잡히면 경찰을 부른다 별 %d" % g.stars); at(b.nav[1]); g.health = 1e5; g.me.hp = 1e5; for t in 2600: await physics_frame; g.bust = 0; if H.waves > 0 and g.homes._cops().size() > 1: break
			ok(g.homes._cops().size() > 1, "경찰이 들어온다 %d" % g.homes._cops().size()); at(b.nav[34]); await f(500); g.bust = 0; var l := 1e9; for q in g.homes._cops(): l = minf(l, Vector2(q.x, q.z).distance_to(Vector2(g.px, g.pz))); ok(l < 14, "나를 찾아온다 %.1f" % l)
			b = await dark(0); var e: Dictionary = H.men[0]; for t in 120: at(Vector2(e.q.x, e.q.z) + Vector2(sin(e.q.yaw), cos(e.q.yaw)) * 2.0); await physics_frame; if e.st == "hot": break
			ok(e.st == "hot", "경비 앞에 서면 들킨다"); ok(H.radio.size() > 0, "무전까지 시간이 있다"); g.fight.knock_out(e.q, Vector2.ZERO, g.me); await f(5); ok(H.radio.is_empty() and H.mode == "sneak", "무전을 막으면 조용하다")
		"loud":
			var b := await day(1); g.fight.give("pistol", 60); g.fight.weapon = "pistol"; at(b.nav[1]); await f(5); g.health = 1e5; H.threat(H._seen.boss); await f(3); ok(H.mode == "loud", "강도가 된다"); ok(H.code, "지점장이 번호를 말한다"); ok(g.people.list.filter(func(q): return q.inside and q.kind == "clerk").all(func(q): return q.hands > 0), "은행원이 손을 든다")
			for e in H.men: if e.st == "hot": g.fight.knock_out(e.q, Vector2.ZERO, g.me)
			await f(4); ok(H.radio.is_empty(), "무전을 막았다"); at(b.gate - b.axis * -.8); await f(3); await do("gate"); ok(H.opened("gate"), "창구 문"); at(b.vault); await f(3); H.use_in(); await f(2); ok(H.lock > 0, "시간 잠금"); await f(60 * 41); g.health = 1e5; ok(H.opened("vault"), "금고가 열린다"); print("   겁 %.2f 경보 %.1f 별 %d 경찰 %d" % [H.calm, H.alarm, g.stars, g.homes._cops().size()])
			at(b.spots[8][2]); await f(3); await do("cash"); ok(H.got == 1, "돈을 담는다"); at(b.door); await f(3); H.use_in(); await f(5); ok(g.stars >= 2 and H.carry.size() > 0, "나오면 경찰이 쫓는다 별 %d" % g.stars); g.clear_stars(); await f(5); ok(g.target != null, "장물 창고로 안내한다"); g.go_down("체포됐다"); g.wake(); await f(4); ok(H.carry.is_empty() and g.job.is_empty(), "잡히면 돈가방을 잃는다")
		"tools":
			var b := await dark(2); for e in H.men: e.q.gone = true
			H.men = []; for o in H.eyes: o.dead = true
			H.kit = {drill = 1}; at(b.vault); await f(3); H.use_in(); await f(3); ok(H.drill.size() > 0, "드릴을 건다"); var jam := 0
			for t in 6000:
				await physics_frame; if H.opened("vault"): break
				if H.drill.get("jam", false) and H.act == "" and H.can() == "fix": jam += 1; H.use_in()
			ok(H.opened("vault") and jam > 0, "드릴로 열었다. 걸림 %d번 %.0f초" % [jam, H._t])
			b = await dark(0); for e in H.men: e.q.gone = true
			H.men = []; for o in H.eyes: o.dead = true
			H.kit = {boom = 1}; at(b.vault); await f(3); H.use_in(); await f(190); ok(H.fuse > 0, "폭약을 붙였다"); at(b.nav[14]); g.health = 100; await f(260); ok(H.opened("vault") and H.mode == "loud" and g.health > 50, "터졌다. 체력 %d" % g.health); ok(H.kit.boom == 0, "폭약은 한 번 쓴다")
		"crew":
			for k in ["gus", "nina", "abe"]: pass
			var L: Array = load("res://scripts/crew.gd").ROSTER.keys().slice(0, 3); for k in L: g.crew.men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}
			var b := await dark(1); ok(g.crew.body.values().filter(func(q): return q.inside).size() == 3, "부하 셋이 따라 들어온다"); for e in H.men: e.q.gone = true
			H.men = []; for o in H.eyes: o.dead = true
			H._open("staff"); await walk(b.vault); await f(60); var far := 0.0; for q in g.crew.body.values(): far = maxf(far, Vector2(q.x, q.z).distance_to(Vector2(g.px, g.pz))); ok(far < 5, "부하가 금고까지 따라온다 %.1f" % far); H._open("vault"); await f(1500); print("   부하가 담은 수 ", H.hand); ok(H.hands() >= 9, "부하가 돈을 담는다")
			at(b.back); await f(30); H.use_in(); await f(20); ok(H.carry.get("who", []).size() == 3, "함께 나온다"); ok(g.crew.body.values().filter(func(q): return not q.inside and not q.gone).size() >= 2, "부하가 밖에 있다 %d" % g.crew.body.size())
			b = await day(1); g.fight.give("pistol", 60); g.fight.weapon = "pistol"; at(b.nav[1]); await f(3); g.health = 1e5; H.loud(); await f(900); ok(g.crew.body.values().any(func(q): return q.inside), "낮에는 정문으로 들어온다"); print("   경비 ", H.men.map(func(e): return [e.st, int(e.q.hp)]), " 무전 ", H.radio, " 별 ", g.stars)
		"save":
			clean(); H.kit = {drill = 1, boom = 2}; H.saved = 1234.0; H.carry = {n = 1, sum = 5000, ghost = false, who = [], own = 5, car = null}; H.note_(2).see.cam = true; g.save(); H.unpack({}); ok(H.carry.is_empty() and H.kit.is_empty(), "비운다"); g.load_save(); ok(H.carry.get("sum", 0) == 5000 and H.kit.get("boom", 0) == 2 and int(H.saved) == 1234 and H.note_(2).see.has("cam"), "저장에서 되살린다"); await f(30); ok(g.job.has("own") and g.target != null, "이어서 창고로 간다")
		"bank":
			var b := await day(2); g.cash = 7000; at(b.teller); await f(3); ok(H.can() == "bank", H.can()); H.use_in(); await f(3); ok(g.hud.shop, "창구 화면"); g.shops.tap(g.shops.items()[2]); ok(int(H.saved) == 5000 and g.cash == 2000, "맡긴다"); g.shops.set_tab("out"); g.shops.tap(g.shops.items()[1]); ok(int(H.saved) == 4500, "찾는다"); g.hud.close_shop(); g.clock += 48; await f(3); ok(H.saved > 4530, "이자 $%d" % int(H.saved)); ok(g.me.inside, "창구에서 나와도 은행 안"); g.go_down("쓰러졌다"); g.wake(); ok(H.saved > 4530, "쓰러져도 그대로")
		"shop":
			clean(); g.cash = 9000; at(load("res://scripts/town.gd").fence); C.stream(g.px, g.pz, true); await f(4); ok(H.label() == "은행 털 준비하기", H.label()); g.hud._use(); await f(3); ok(g.hud.shop and g.shops.items().size() == 4, "계획 화면"); g.shops.tap(g.shops.items()[0]); ok(g.way_pt != null, "지도에 표시"); g.shops.set_tab("gear"); for i in 7: g.shops.tap(g.shops.items()[i])
			ok(H.kit.size() == 7 and g.cash == 9000 - 3200, "장비를 샀다 $%d" % g.cash); g.shops.tap(g.shops.items()[0]); ok(g.cash == 5800, "두 번 사지 않는다"); g.hud.close_shop(); var b := await day(0); H.loud(); await f(3); ok(H.masked and g.me.shades, "변장한다"); H.got = 3; at(b.door); await f(2); g.rooms.leave(); await f(6); ok(H.carry.get("car") != null, "달아날 차가 있다"); g.clear_stars(); g.unseen = 5; for i in 300: await physics_frame; g.unseen = 5
			ok(not H.masked, "변장을 벗는다")
		"raid": # 낮에 힘으로: raid 은행 씨앗 부하수. 진짜 체력으로 끝까지
			clean(); var L: Array = load("res://scripts/crew.gd").ROSTER.keys().slice(0, int(a[3])); for k in L: g.crew.men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}
			var b := await day(int(a[1])); H.kit = {bag = 1, drill = 1}; H.note_(int(a[1])).see = {cam = 1, vault = 1, guard = 1, back = 1}; g.fight.give("rifle", 240); g.fight.weapon = "rifle"; g.health = 100
			await go(b.nav[1]); for e in H.men: face(Vector2(e.q.x, e.q.z))
			H.loud(); if H._seen.has("boss") and is_instance_valid(H._seen.boss): H.threat(H._seen.boss)
			await go(b.gate + b.axis * .7); if H.can() == "gate": await do("gate")
			print("  창구 문 ", H.opened("gate"), " ", snappedf(H._t, 1), "초 체력 ", int(g.health)); await go(b.staff - b.axis * -.2); if H.can() == "staff": await do("staff")
			await go(b.vault + b.axis * .1); print("  금고 앞 ", snappedf(H._t, 1), "초 체력 ", int(g.health), " ", H.can())
			for t in 60 * 70:
				if H.p == null or H.opened("vault"): break
				await hold(b.vault)
			print("  금고 열림 ", H.p != null and H.opened("vault"), " ", snappedf(H._t, 1), "초 체력 ", int(g.health), " 별 ", g.stars, " 경찰 ", g.homes._cops().size())
			for s in b.spots.size():
				if H.p == null or H.got >= 10: break
				if H._pile(b.spots[s][2], 1.0) >= 0: await go(b.spots[s][2]); if H.p and H.can().begins_with("cash"): await do("cash")
			var n: int = H.got; if H.p: print("  담음 ", n, " ", snappedf(H._t, 1), "초 체력 ", int(g.health)); await go(b.back)
			var hp: float = g.health; if H.p and H.can() == "out": H.use_in(); await f(5)
			print("습격 ", a[1], " 씨앗 ", a[2], " 부하 ", a[3], " 담은 수 ", n, "+", H.hand, " 체력 ", int(hp), " 별 ", g.stars, " 나옴 ", H.p == null and H.carry.size() > 0, " ", snappedf(H._t, 1), "초 물결 ", H.waves)
		"map": # 카메라가 비추는 자리: + 가끔 X 자주 # 막힘
			var b := await dark(int(a[1]))
			for vv in range(32, -1, -1):
				var line := "%4.1f " % (vv * .5)
				for uu in range(-18, 19):
					var v: Vector2 = b.at + b.side * (uu * .5 * b.m) - b.axis * (vv * .5); var n := 0
					if not g.homes.clear(v, v + Vector2(.05, .05), .22): line += "#"; continue
					for i in H.eyes.size():
						var e = H.eyes[i]; var d: Vector2 = v - e.at
						if d.length() < 6.8 and g.homes.clear(e.at, v): for k in 28: if absf(angle_difference(H.aim_at(i, k * .5), atan2(d.x, d.y))) < .31: n += 1
					line += "." if n == 0 else ("+" if n < 10 else "X")
				print(line)
			for e in H.men: var o := Vector2(e.q.x, e.q.z); var v: Vector2 = b.back; print("  ", e.st, " 뒷문이 보이나 ", g.homes.clear(o, v), " ", g.homes.clear(o, v, 0, .95)); for k in 20: var x: Vector2 = o.lerp(v, k / 19.0) - b.at; printraw(" [%.1f %.1f %s]" % [x.dot(b.side) * b.m, -x.dot(b.axis), C.solid_at(x.x + b.at.x, x.y + b.at.y, 1.45 + 0.0 + load("res://scripts/rooms.gd").FLOOR, false)])
			print("")
		"bot": # 진짜 조작만으로 밤에 턴다. 씨앗을 바꿔 여러 번
			var b := await dark(int(a[1])); H.kit = {steth = 1, bag = 1}; H.note_(int(a[1])).see = {cam = 1, vault = 1, guard = 1, back = 1}; H.men.map(func(e): return e.st); var ok1: bool = await sneak(b.console, true); if H.can() == "cams": await do("cams")
			print("  카메라 ", H.cams, " 상태 ", H.mode, " ", snappedf(H._t, 1), "초")
			for t in 60 * 45: # 경비실에서 순찰이 지나가 등을 보이거나 멀어지기를 기다린다
				var q = H.men[0].q; var v := Vector2(q.x, q.z); var d: float = v.distance_to(Vector2(g.px, g.pz)); if H.men[0].st != "beat" or d > 11 or d < 4.5 and absf(angle_difference(q.yaw, atan2(g.px - v.x, g.pz - v.y))) > 1.8: break
				await physics_frame
			await sneak(b.staff + b.axis * -.9, true); if H.can() == "staff": await do("staff")
			await sneak(b.vault, true); if H.can() == "vault": H.use_in()
			for t in 3000:
				if H.dial.is_empty(): break
				if absf(pingpong(H.dial.t, 1.0) - H.dial.z) < .06 + randf() * .04: H.use_in()
				await physics_frame
			await f(150); for s in b.spots.size(): if H.got < 10 and H.p: await sneak(b.spots[s][2], false); if H.can().begins_with("cash"): await do("cash")
			if H.p: await sneak(b.back, true); await f(3)
			var n: int = H.got; if H.can() == "out": H.use_in(); await f(5)
			print("봇 ", a[1], " 씨앗 ", a[2], ok1, " 담은 수 ", n, " 들킴 ", H.mode == "loud" or not H.carry.get("ghost", false), " 별 ", g.stars, " 나옴 ", H.p == null, " ", snappedf(H._t, 1), "초")
	print("끝  실패 ", bad); OS.kill(OS.get_process_id())
