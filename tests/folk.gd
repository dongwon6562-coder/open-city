extends SceneTree
## 주민, 기억, 건물 안, 지하철 검사: -s tests/folk.gd -- day|mem|rooms|metro|snatch [씨앗]
var g; var C; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: g.rooms.robbing = false; g.rooms.leave(true); g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.law.known = {}; g.law.rep = 0; g.health = 100
func walk(p: Vector2, limit := 500) -> bool:
	var side := 0.0; var last := Vector2.ZERO
	for i in limit:
		var d: Vector2 = p - Vector2(g.px, g.pz)
		if d.length() < .5: g.hud.stick = Vector2.ZERO; await f(2); return true
		if i % 20 == 0: side = (1.2 if side <= 0 else -1.2) if last.distance_to(Vector2(g.px, g.pz)) < .3 and i else 0.0; last = Vector2(g.px, g.pz)
		var q := d.normalized().rotated(side); var v := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); g.hud.stick = Vector2(q.dot(Vector2(-v.y, v.x)), -q.dot(v)); await physics_frame
	g.hud.stick = Vector2.ZERO; return false
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1]) if a.size() > 1 else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	var t0 := Time.get_ticks_msec(); g = load("res://main.tscn").instantiate(); root.add_child(g); print("시작 ", Time.get_ticks_msec() - t0, "ms  주민 ", g.folk.souls.size(), "명  들어가는 곳 ", g.rooms.doors.size(), "  역 ", load("res://scripts/metro.gd").stations.size())
	g.hud.set_process(false); g.auto_quality = false; g.start(); await f(3); await call(a[0]); print("실패 ", bad); quit()

func day() -> void:
	var F = g.folk; var spots := {downtown = Vector2(60, 330), market = Vector2(-240, 290), maple = Vector2(-60, -860), oakridge = Vector2(-1040, -840), linden = Vector2(820, -420), beach = Vector2(120, 1150)}
	for h in [3.0, 7.5, 12.3, 17.5, 21.0]: # 시각마다 어디에 있나
		var home := 0; var work := 0; var out := 0; var other := 0
		for s in F.souls: var n: Array = F.now(s, h); if n[0] >= 0: out += 1
		for s in F.souls:
			var n: Array = F.now(s, h)
			if n[0] >= 0: continue
			if n[2] == s.home: home += 1
			elif n[2] == s.work: work += 1
			else: other += 1
		print("%4.1f시  집 %d  일터 %d  가게나 공원 %d  길 위 %d" % [h, home, work, other, out])
		if h == 3.0: ok(home > F.souls.size() * .75, "새벽엔 대부분 집에 있음")
		if h == 12.3: ok(work > F.souls.size() * .3, "낮엔 많이 일터에 있음")
	for k in (spots.keys().slice(0, 3) if OS.get_cmdline_user_args().size() < 3 else spots.keys().slice(3)):
		var s: String = k + ": "
		for h in [3.0, 8.0, 13.0, 18.0, 22.0]:
			calm(); g.respawn(load("res://scripts/town.gd").walk(spots[k])); g.hour = h; F._was = Vector2(1e6, 0); await f(600); var n: int = g.people.list.filter(func(p): return p.kind == "ped").size(); s += "%d시 %d명  " % [h, n]
			if h == 13.0 or h == 18.0: ok(n >= (5 if k in ["maple", "oakridge", "beach"] else 9), "%s %d시 거리에 사람이 있음 (%d)" % [k, h, n])
			if h == 3.0: ok(n < 14, "%s 새벽은 한산함 (%d)" % [k, n])
		print(s)
func arrive() -> void:
	var F = g.folk; var spots := {downtown = Vector2(60, 330)}
	calm(); g.respawn(load("res://scripts/town.gd").walk(spots.downtown)); g.hour = 8.0; var seen := {}; var lost := 0; var got := 0
	for i in 5400:
		await physics_frame
		if i % 30 == 0:
			g.hour = 8.0
			for p in g.people.list: if p.id >= 0 and p.dest >= 0 and not seen.has(p): seen[p] = true
			for p in seen.keys():
				if p.gone: if Vector2(p.x, p.z).distance_to(F.at(p.dest)) < 2.5: got += 1
				if p.gone: seen.erase(p)
				elif p.goal.is_empty() and seen[p]: seen[p] = false; lost += 1
	print("90초 동안 문에 도착 ", got, "명, 길 잃음 ", lost); ok(got >= 3, "주민이 문까지 걸어가 들어감"); ok(lost <= got, "길 잃는 사람이 적음")

func mem() -> void:
	var F = g.folk; var o: Vector2 = load("res://scripts/town.gd").walk(Vector2(-240, 290)); g.respawn(o); calm()
	var id := 40; var p = F.body(id, "ped", o + Vector2(2, 0)); var q = F.body(id, "ped", o + Vector2(-2, 0)); ok(p.top == q.top and p.skin == q.skin and p.style == q.style, "같은 주민은 늘 같은 모습"); q.gone = true; g.people.list.erase(q)
	g.law.greet(p); ok(F.souls[id].name in p.say and F.mem[id].a, "처음 인사하면 이름을 알려 줌: " + p.say); g.law.greet(p); print("  다시: ", p.say); ok(F.known().has(id), "아는 사람 목록에 들어감")
	p.down = 5; p.air = false; ok(F.helpable() == p, "쓰러지면 도울 수 있음"); F.help(p); ok(F.like(p) > 4, "도우면 좋아함 (%.1f)" % F.like(p)); await f(60)
	g.people.list.erase(p); p = F.body(id, "ped", o + Vector2(3, 0)); await f(40); ok(p.say_t > 0 and p.hello > 0, "다시 만나면 먼저 반김: %s (멈춤 %.1f 도망 %.1f 본 %.1f 거리 %.1f 막힘 %s)" % [p.say, p.stop, p.flee, p.seen, Vector2(p.x - g.px, p.z - g.pz).length(), C.blocked(p.x, p.z, g.px, g.pz, 1.3, p.y, g.me.y)]); g.crime(.6); ok(p.call <= 0, "친한 사람은 신고하지 않음")
	calm(); id = 90; p = F.body(id, "ped", o + Vector2(2, 0)); g.fight.damage(p, 5, g.me); ok(F.like(p) <= -3, "때리면 기억함"); calm(); p = F.body(id, "ped", o + Vector2(4, 0)); await f(40); ok(p.say_t > 0 and (p.flee > 0 or p.kind == "foe" or p.call > 0), "다시 만나면 겁내거나 덤빔: " + p.say)
	g.save(); var before: Dictionary = F.mem.duplicate(true); F.mem = {}; g.load_save(); ok(F.mem.size() == before.size() and F.mem[40].a and absf(F.mem[40].l - before[40].l) < .01, "저장하고 불러와도 기억함")

func snatch() -> void:
	var F = g.folk; var o: Vector2 = load("res://scripts/town.gd").walk(Vector2(-240, 290)); g.respawn(o); calm(); g.hour = 13.0; await f(300); F._snatch = 0
	for i in 1200: await physics_frame; g.cam_yaw += .01; if F.bag.size(): break
	ok(F.bag.size() > 0, "날치기가 일어남"); if F.bag.is_empty(): return
	var t = F.bag.t; var v = F.bag.v; for i in 300: await physics_frame; if t.bag == 2: break
	ok(t.bag == 2 and v.bag == 1, "가방을 뺏음"); var a := Vector2(t.x, t.z); var far := 0.0; var tr := ""
	for i in 360:
		await physics_frame; far = maxf(far, a.distance_to(Vector2(t.x, t.z))); if i % 30 == 0: tr += "(%.0f,%.0f %s) " % [t.x - a.x, t.z - a.y, t.did]
	print("  ", tr); ok(far > 9, "도둑이 달아남")
	g.me.x = t.x + .8; g.me.z = t.z; g.px = g.me.x; g.pz = g.me.z; g.fight.weapon = "fist"
	for i in 900: await physics_frame; if i % 12 == 0: g.me.x = t.x + .8; g.me.z = t.z; g.me.speed = 6; g.fight.attack(); if F.bag.get("got", false) or F.bag.is_empty(): break
	print("  ", F.bag.size(), " ", t.kind, " 넘어짐 ", t.down, " ", t.hp, " 버림 ", t.gone, " ", g.hud._toast); ok(F.bag.get("got", false), "넘어뜨리면 가방을 되찾음"); ok(g.stars == 0, "도둑을 때려도 수배되지 않음"); await f(60)
	g.me.x = v.x + 1; g.me.z = v.z; g.px = g.me.x; g.pz = g.me.z; await f(5); var c0: int = g.cash; ok(F.helpable() == v, "주인에게 돌려줄 수 있음"); if F.helpable(): F.help(v); ok(g.cash > c0 and F.like(v) >= 5, "사례금을 받고 친해짐")

func rooms() -> void:
	var R = g.rooms; g.cash = 100000; g.hour = 13.0; for i in 9: g.shops.homes["home%d" % i] = true
	var part := OS.get_cmdline_user_args(); var i0 := int(part[2]) if part.size() > 2 else 0
	for p in R.doors.slice(i0, i0 + (999 if part.size() > 3 else 16 if part.size() > 2 else 99)):
		if part.size() > 3 and p.k != part[3]: continue
		calm(); g.hour = 13.0; g.respawn(p.at); await f(2); var nd: Dictionary = R.near_door(); if nd.get("id", "") != p.id: ok(false, "%s 문 앞에서 들어갈 수 없음 (%s)" % [p.name, nd.get("name", "없음")]); continue
		var t0 := Time.get_ticks_msec(); R.enter(p); var ms := Time.get_ticks_msec() - t0; await f(20); if R.cur != p: ok(false, p.name + " 안으로 못 들어감"); continue
		var s := "%s  짓기 %dms  손님 %d" % [p.name, ms, R.guests.size()]
		for k in p.acts: if not await walk(p.acts[k]): ok(false, "%s: %s 자리에 못 감" % [p.name, k])
		if load("res://scripts/furnish.gd").has_back(p.k):
			if not await walk(p.till): ok(false, p.name + ": 계산대에 못 감")
			elif not p.gem:
				if R.can() != "buy": ok(false, "%s: 살 수 없음 (%s)" % [p.name, R.can()])
				else:
					R.use(); if g.shops.items().is_empty(): ok(false, p.name + " 물건이 없음")
					g.hud.close_shop()
			await walk(R.w(p, 1.4, 6.7)); await walk(R.w(p, -.9, 6.7)); await walk(R.w(p, -.9, 8.3)) # 뒷방 문을 지나
			if not await walk(p.safe, 900): ok(false, p.name + ": 금고에 못 감")
			await walk(R.w(p, -.9, 8.3)); await walk(R.w(p, -.9, 6.7))
			if p.k == "bar": await walk(R.w(p, -.75, 4.2)); await walk(R.w(p, -.4, 1.4)) # 바는 카운터 바깥으로 돈다
			else: await walk(R.w(p, 1.4, 6.7)); await walk(p.till); await walk(p.aisle)
		for e in p.seats: if p.k != "church" and C.hits(e[0].x, e[0].y, .12, R.FLOOR + .9).size(): ok(false, "%s 자리가 가구와 겹침 %s" % [p.name, R.w(p, 0, 0) - e[0]])
		await f(900 if p.k in ["bar", "food"] else 30)
		if not await walk(p.door, 900): ok(false, p.name + ": 문으로 못 나감")
		R.use(); await f(3); if R.cur or g.me.inside: ok(false, p.name + " 밖으로 못 나감")
		else: print("통과  ", s)

func metro() -> void:
	var M = g.metro; var S: Array = load("res://scripts/metro.gd").stations; g.hour = 18.0
	for s in S:
		C.stream(s.at.x, s.at.y, true); await f(1); ok(C.hits(s.at.x, s.at.y, .3, C.ground(s.at.x, s.at.y) + .5).is_empty(), "%s (%s) 문 앞이 비어 있음" % [s.name, load("res://scripts/world.gd").district_name(s.at.x, s.at.y)])
	calm(); var s0: Dictionary = S[0]; g.respawn(s0.at); await f(3); ok(g.rooms.near_door().get("id", "") == s0.id, "역 문 앞"); g.rooms.enter(g.rooms.near_door()); await f(30); ok(g.rooms.cur.k == "sub" and M.crowd.size() > 0, "승강장으로 내려감, 기다리는 사람 %d" % M.crowd.size())
	for trip in 3:
		var from: String = M.cur.stop; ok(await walk(M.cur.at + Vector2(0, 7.0), 900), "승강장 앞까지 걸음")
		for i in 6000: await physics_frame; if M.state == "open" and M.open > .9: break
		var to: String = M.next.stop; ok(await walk(M.cur.at + Vector2(0, 9.4), 240) and M.aboard, "열차에 탐: %s → %s (%s)" % [from, to, M.LINES[M.line].name]); print("  열차 안 ", M.crowd.filter(func(p): return M._in(p)).size(), "명")
		var i0 := 0; var top := 0.0
		for i in 3600:
			await physics_frame; i0 = i; if i == 300: print("  달리는 동안 열차 안 ", M.crowd.filter(func(p): return M._in(p)).size(), "명")
			top = maxf(top, M.v); if not M.aboard or M.cur.stop == to and M.state == "open" and M.open > .9: break
		ok(M.cur.stop == to and M.aboard, "%s에 도착, %.0f초, 빠르기 %.0f" % [to, i0 / 60.0, top]); ok(await walk(M.cur.at + Vector2(0, 6.8), 300) and not M.aboard, "내림")
	ok(await walk(M.cur.at + Vector2(-24, 2.0), 1200), "계단까지 걸음"); ok(g.rooms.can() == "up", "나갈 수 있음"); var e: Dictionary = M.cur; g.rooms.use(); await f(3); ok(not g.me.inside and Vector2(g.px, g.pz).distance_to(e.at) < 6, "다른 동네 땅 위로 나옴: " + e.name)
	# 경찰 따돌리기
	calm(); g.respawn(s0.at); await f(2); g.rooms.enter(s0); g._set_stars(2); for i in 9000: await physics_frame; if M.state == "open" and M.open > .9: break
	await walk(M.cur.at + Vector2(0, 7.2), 200); await walk(M.cur.at + Vector2(0, 9.4), 240); for i in 6000: await physics_frame; if g.stars == 0: break
	ok(g.stars == 0, "지하철로 경찰을 따돌림")
