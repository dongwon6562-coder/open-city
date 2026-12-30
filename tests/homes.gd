extends SceneTree
## 보통 집, 아파트, 사무실: -s tests/homes.gd -- shot 폴더 house|flat|hall|office [시각] [몇 번째] / reach / knock / rob / hide / office / tour
var g; var H; var C; var bad := 0; var W; var out := ""
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void:
	root.disable_3d = true
	for i in n: await physics_frame
	root.disable_3d = false
func calm() -> void:
	g.homes.hid = -1; g.rooms.robbing = false; g.rooms.leave(true); g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.law.known = {}; g.fight.weapon = "fist"; g.health = 100; g.car = null; g.me.hidden = false; g.folk.out.clear()
func find(k: String, n := 0, who := "") -> Dictionary: ## 시작 자리에서 가까운 그 종류의 건물. who: in 사람 있음, no 빈집
	var o := []
	for j in W.lots.size(): if g.homes.kind(j) == ("hall" if k == "flat" else k): o.append([Vector2(W.lots[j][0], W.lots[j][1]).distance_to(Vector2(20, 40)), j])
	o.sort(); var m := 0
	for e in o:
		var p: Dictionary = g.homes.lot(e[1]); var c: int = g.homes.at_home(p).size(); if who == "in" and c == 0 or who == "no" and c > 0: continue
		if m == n: return p
		m += 1
	return {}
func pose(q: Vector2, yaw: float, pitch := .12) -> void: g.me.x = q.x; g.me.z = q.y; g.px = q.x; g.pz = q.y; g.me.yaw = yaw; g.cam_yaw = yaw; g.cam_pitch = pitch; g.cam_free = 99
func snap(n: String) -> void:
	await f(14); for q in g.people.list: if q.inside: print(n, " ", q.kind, " ", snappedf(q.x - g.px, .01), " ", snappedf(q.z - g.pz, .01), " y", q.y, " yaw", q.yaw, " sit", q.sit, " way", q.way.size(), " id", q.id)
	for i in 2: await process_frame
	g.cam.attributes = null; for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func walk(to: Vector2, limit := 900) -> bool: # 길을 찾아 스틱으로 걸어간다
	var P: Array = g.homes.path(Vector2(g.px, g.pz), to)
	for i in limit:
		if P.is_empty(): break
		var d: Vector2 = P[0] - Vector2(g.px, g.pz); if d.length() < (.35 if P.size() > 1 else .5): P.pop_front(); continue
		var q := d.normalized(); var v := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(q.dot(Vector2(-v.y, v.x)), -q.dot(v)) * .5; await physics_frame
	H.stick = Vector2.ZERO; await f(3); return Vector2(g.px, g.pz).distance_to(to) < .8
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var what: String = a[0]; seed(int(a[1]) if a.size() > 1 and what != "shot" else 1); C = root.get_node("City"); W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; g.auto_quality = false; g.start(); await f(3)
	if what != "shot": H.set_process(false)
	await call("_" + what, a); print("실패 ", bad); quit()
func _shot(a: Array) -> void:
	out = a[1]; DirAccess.make_dir_recursive_absolute(out); var k: String = a[2]; g.hour = float(a[3]) if a.size() > 3 else 16.0; var p := find(k, int(a[4]) if a.size() > 4 else 0, "in" if k in ["house", "flat"] and a.size() < 6 else ""); g.respawn(p.at + p.street * 2.0); g.me.yaw = atan2(-p.street.x, -p.street.y); g.cam_yaw = g.me.yaw; g.cam_free = 99; await f(20)
	if a.size() > 6: await snap(k + "_0"); quit(); return
	g.homes.open[p.id] = 1e9; g.homes.go(p); if k == "flat": g.homes.open[p.id + "f0"] = 1e9; p = g.homes.flat(p, 0); g.homes.go(p)
	var y: float = g.me.yaw; g.cam_free = 99; await f(10); await snap(k + "_1"); var R = g.rooms; var V: Array = {hall = [[0, 8, 0], [.7, 13, PI], [0, 2.5, .4]], office = [[1.8, 5.2, -.5], [2.4, 9.7, .9], [5.2, 12.9, -2.4], [-5.8, 10.6, 2.6], [3.1, 2.4, 1.2]]}.get(k, [[0, 1.6, .8], [1.0, 4.4, 2.6], [-1.5, 6.9, -.5], [3.0, 7.0, .3], [-3.5, 3.7, PI - .6]])
	var S := 1.0 if k in ["hall", "office"] or p.seed % 2 == 0 else -1.0
	for i in V.size(): pose(R.w(p, V[i][0] * S, V[i][1]), y - V[i][2] * S); await snap("%s_%d" % [k, i + 2])
func _reach(_a: Array) -> void: # 방의 모든 자리까지 걸어갈 길이 있나, 사람이 놓이는 자리가 가구 속이 아닌가
	for k in ["house", "hall", "office", "flat"]:
		for n in [0, 1, 2, 5]:
			var p := find(k, n * 7); calm(); g.respawn(p.at + p.street); g.hour = 11.0; g.homes.open[p.id] = 1e9; var t := Time.get_ticks_msec(); g.homes.go(p); t = Time.get_ticks_msec() - t; if k == "flat": p = g.homes.flat(p, n % 4); g.homes.open[p.id] = 1e9; g.homes.go(p)
			await f(2); var bads := []; var me := Vector2(g.px, g.pz); var L := {}; for q in p.acts: L[q] = p.acts[q]
			for i in p.nav.size(): L["nav%d" % i] = p.nav[i]
			for i in p.spots.size(): L["spot%d" % i] = p.spots[i][0]
			for i in p.bed.size(): L["bed%d" % i] = p.bed[i][1]
			t = Time.get_ticks_usec()
			for q in L:
				var P: Array = g.homes.path(me, L[q]); var v := me; var good := true
				for e in P:
					if not g.homes.clear(v, e, .24): good = false
					v = e
				if not good and not (q.begins_with("spot") and P.size() > 1): bads.append(q)
			ok(bads.is_empty(), "%s %s 방 자리 %d곳에 닿음 (길 찾기 %.1fms) %s" % [k, p.id, L.size(), (Time.get_ticks_usec() - t) / 1000.0 / L.size(), bads])
	calm(); var c := 0; for v in C.grid: for q in C.grid[v]: if q.y0 < -39 and q.h < -20: c += 1
	ok(c == 0, "나온 뒤 방의 벽이 남지 않음 (%d)" % c); ok(g.rooms.get_child_count() < 12, "나온 뒤 방 그림이 남지 않음 (%d)" % g.rooms.get_child_count())
	var n := 0; var bl := 0; var K := {}
	for j in range(0, W.lots.size(), 40):
		var kd: String = g.homes.kind(j); K[kd] = K.get(kd, 0) + 1; if kd == "": continue
		var p: Dictionary = g.homes.lot(j); n += 1; C.stream(p.at.x, p.at.y, true); if C.hits(p.at.x, p.at.y, .3, C.ground(p.at.x, p.at.y) + .5).size(): bl += 1
		if n % 20 == 0: await f(1)
		if n > 120: break
	print("  종류(40채마다 하나): ", K); ok(bl < n * .12, "문 앞이 비어 있음 (막힌 곳 %d / %d)" % [bl, n])
func _at(p: Dictionary) -> void: g.respawn(p.at + p.street * .3); calm(); g.me.x = p.at.x; g.me.z = p.at.y; await f(12)
func _knock(_a: Array) -> void:
	g.hour = 19.0; var p := find("house", 0, "in"); await _at(p); ok(H._use_name() == "문 두드리기", "모르는 집은 두드리기 (%s)" % H._use_name()); H._use(); await f(90); ok(H._use_name() == "문 따기" and H._toast.begins_with("문 안에서"), "안에서 대답함: " + H._toast)
	var id: int = g.homes.at_home(p)[0]; g.folk.mem[id] = {l = 6.0, n = 3, t = g.clock, w = "", y = "help", a = true}; g.homes.knock = {}; await f(10); H._use(); await f(90); ok(H._use_name() == "들어가기", "친한 사람은 열어 줌: " + H._toast); H._use(); await f(30)
	ok(g.rooms.cur != null and g.homes.folks.any(func(e): return e.st == "guest"), "집주인이 반김"); await f(300); ok(g.stars == 0 and g.homes.folks.all(func(e): return e.st == "guest"), "가만히 있으면 놀라지 않음")
	g.health = 50; ok(await walk(g.rooms.cur.acts.fridge) and g.rooms.can() == "fridge", "냉장고까지 걸어감 (%s)" % g.rooms.can()); H._use(); await f(180); ok(g.health > 60, "먹으면 체력이 오름 (%d)" % g.health); ok(await walk(g.rooms.cur.door), "문까지 걸어감"); H._use(); await f(5); ok(g.rooms.cur == null and g.me.y > -5, "거리로 나옴")
	p = find("hall", 0); g.hour = 14.0; await _at(p); ok(H._use_name() == "들어가기", "아파트는 바로 들어감"); H._use(); await f(5); ok(g.rooms.cur == p, "복도"); ok(await walk(p.acts.flat2) and H._use_name() == "문 두드리기", "셋째 집 앞 (%s)" % H._use_name()); H._use(); await f(90); ok(H._toast.begins_with("대답이"), "빈집: " + H._toast)
	H._use(); await f(100); ok(g.homes.bar().size() == 2, "문 따는 막대"); await f(140); ok(g.rooms.cur and g.rooms.cur.k == "flat", "집 안으로 들어감"); await walk(g.rooms.cur.door); H._use(); await f(5); ok(g.rooms.cur == p and Vector2(g.px, g.pz).distance_to(p.acts.flat2) < 1.0, "나오면 그 집 문 앞 복도"); await walk(p.door); H._use(); await f(5); ok(g.rooms.cur == null, "거리로 나옴")
func _rob(_a: Array) -> void:
	g.hour = 13.0; var p := find("house", 1, "no"); await _at(p); g.homes.open[p.id] = 1e9; g.homes.go(p); g.homes.bell = INF; await f(5); var c0: int = g.cash
	for i in p.loot.size(): ok(await walk(p.acts["loot%d" % i]) and g.rooms.can() == "loot%d" % i, "%s 앞 (%s)" % [p.loot[i].n, g.rooms.label()]); H._use(); await f(170)
	ok(g.homes.robbed.has(p.id) and g.homes.robbed[p.id].g.size() == p.loot.size(), "모두 뒤짐, 챙긴 돈 $%d" % (g.cash - c0)); ok(g.rooms.can() != "loot3", "뒤진 곳은 다시 못 뒤짐"); await walk(p.door); H._use(); await f(5); ok(g.stars == 0, "빈집을 조용히 털면 신고가 없음"); var D: Dictionary = JSON.parse_string(JSON.stringify(g.folk.pack())); g.homes.unpack(D.homes); ok(g.homes.robbed.has(p.id), "저장하고 불러와도 털린 집은 털린 집")
	# 자는 집
	g.hour = 2.0; p = find("house", 0, "in"); await _at(p); g.homes.open[p.id] = 1e9; g.homes.go(p); await f(10); var e: Dictionary = g.homes.folks[0]; ok(e.st == "sleep" and e.p.down > 1e6, "밤에는 침대에서 잠"); ok(g.folk.helpable() == null, "자는 사람에게 일으키기 단추가 없음"); await walk(p.acts.loot2, 1200); ok(e.st == "sleep", "살살 걸으면 안 깸 (소리 %.2f)" % g.homes.noise); H._use(); await f(150); ok(g.homes.robbed[p.id].g.size() == 1 and e.st == "sleep", "하나를 뒤져도 안 깸 (소리 %.2f)" % g.homes.noise); g.homes.noise = 1.1; await f(4); ok(e.st != "sleep" and e.p.down <= 0, "시끄러우면 깸"); await f(120); ok(e.st != "ok", "깨서 나를 보면 놀람: %s" % e.st)
	# 사람마다 다른 반응
	var S := {}; g.hour = 20.0
	for n in 9:
		p = find("house", n + 1, "in"); await _at(p); g.homes.open[p.id] = 1e9; g.homes.go(p); await f(3); if g.homes.folks.is_empty(): continue
		e = g.homes.folks[0]; pose(Vector2(e.p.x, e.p.z) + (p.nav[1] - Vector2(e.p.x, e.p.z)).normalized() * .9, 0); await f(60); var st: String = e.st; S[st] = S.get(st, 0) + 1
		if st == "call": await f(620); ok(g.stars > 0, "전화를 마치면 별이 생김"); print("   police ", g.homes.hunt)
		if st == "cow": ok(g.homes.stash, "겁먹은 집주인이 돈 자리를 알려 줌")
	ok(S.size() >= 2, "사람마다 다르게 반응함 %s" % S)
func _hide(_a: Array) -> void:
	g.hour = 13.0
	for t in 5:
		var p := find("house" if t % 2 == 0 else "hall", 1 + t, "no" if t % 2 == 0 else ""); await _at(p); g.homes.open[p.id] = 1e9; g.last_seen = p.at; g.law.add(2.0); g.seen = true; g.unseen = 0.0; g.homes.go(p); ok(g.homes.hunt < 14, "쫓기며 들어가면 %.0f초 뒤 경찰이 옴" % g.homes.hunt); await f(5); ok(await walk(p.acts.hide0) and g.rooms.can() == "hide0", "숨을 곳: " + g.rooms.label()); H._use(); await f(10); ok(g.homes.hid == 0 and g.me.hidden, "숨음"); var n := 0; var most := 0; var how := ""
		while n < 60 * 90:
			await f(20); n += 20; most = maxi(most, g.homes._cops().size()); g.health = 100
			if g.homes.hid < 0: how = "들킴 " + H._toast + " stars %d chance %.2f" % [g.stars, g.homes.chance()]; break
			if g.stars == 0: how = "따돌림"; break
			if g.state != "play": how = g.state; break
		ok(how != "" and most > 0, "경찰 %d명이 뒤진 끝에 %s (%.0f초)" % [most, how, n / 60.0]); calm(); g.state = "play"; g.me.hidden = false
	var p := find("house", 3, "no"); await _at(p); g.homes.open[p.id] = 1e9; g.law.add(2.0); g.seen = false; g.unseen = 5.0; g.homes.go(p); var m := 0
	while g.stars > 0 and m < 3000: await f(20); m += 20
	ok(g.stars == 0 and g.homes._cops().is_empty(), "안 들키고 들어간 집에서는 %.0f초 뒤 포기함" % (m / 60.0)); calm()
	p = find("house", 5, "no"); await _at(p); g.homes.open[p.id] = 1e9; g.law.add(1.0); g.seen = true; g.unseen = 0.0; g.homes.go(p); m = 0
	while g.state == "play" and m < 3000: await f(20); m += 20
	ok(g.state != "play", "숨지 않고 서 있으면 %.0f초 뒤 잡힘 (%s)" % [m / 60.0, g.state])
func _office(_a: Array) -> void:
	g.hour = 11.0; var p := find("office", 0); await _at(p); ok(H._use_name() == "들어가기", "낮의 사무실은 열려 있음"); H._use(); await f(200); ok(g.homes.folks.size() >= 4 and g.homes.folks.all(func(e): return e.st == "ok"), "직원 %d명, 둘러봐도 괜찮음" % g.homes.folks.size())
	ok(await walk(p.acts.coffee), "커피까지 걸어감"); H._use(); await f(140); ok(g.homes.done(92), "커피 마심"); ok(await walk(p.acts.vault) and g.rooms.can() == "vault", "금고 앞 (%s)" % g.rooms.label()); var c0: int = g.cash; H._use(); await f(700); ok(g.cash > c0 or g.homes.folks.any(func(e): return e.st != "ok"), "금고 $%d, 반응 %s" % [g.cash - c0, g.homes.folks.map(func(e): return e.st)])
	calm(); await _at(p); g.homes.go(p); await f(5); g.fight.give("pistol", 24); g.fight.weapon = "pistol"; g.rooms.start_rob(); await f(30); print("   총: ", g.homes.folks.map(func(e): return e.st)); ok(g.homes.folks.all(func(e): return e.st != "ok"), "총을 쏘면 모두 반응"); await f(500); ok(g.stars > 0 or g.state != "play", "신고됨 (별 %d)" % g.stars)
	calm(); g.state = "play"; g.hour = 22.0; p = find("office", 1); await _at(p); ok(H._use_name() == "문 따기", "밤에는 잠김"); H._use(); await f(230); ok(g.rooms.cur == p and p.dark, "불 꺼진 사무실로 들어감"); print("   밤: ", g.homes.folks.map(func(e): return [e.st, e.job])); await f(900); print("   15초 뒤: ", g.homes.folks.map(func(e): return [e.st, e.job]), " 별 ", g.stars)
func _map(a: Array) -> void: # 방의 막힌 곳을 글자로 그린다: map 0 house
	g.hour = 11.0; var p := find(a[2]); g.homes.open[p.id] = 1e9; g.homes.go(p); await f(2); var S: float = -1.0 if a[2] != "office" and p.seed % 2 else 1.0; var X: float = p.W / 2
	for r in int(p.D / .3):
		var s := ""; for c in int(p.W / .2): var q: Vector2 = g.rooms.w(p, (-X + .1 + c * .2) * S, p.D - 1.1 - r * .3); s += "#" if C.solid_at(q.x, q.y, -39.0, false) else "o" if C.hits(q.x, q.y, .28, -39.5).size() else "."
		print("%5.1f " % (p.D - 1.1 - r * .3), s)
func _dbg(_a: Array) -> void:
	g.hour = 11.0; var p := find("office"); g.homes.open[p.id] = 1e9; g.homes.go(p); await f(2); print("ped path ", g.homes.path(Vector2(g.px, g.pz), p.nav[6])); print(g.homes._adj); print(g.homes.clear(p.nav[3], p.nav[4], .3), p.nav[3], p.nav[4], p.nav[3].distance_to(p.nav[4]))
func _view(a: Array) -> void: # 사진: view 폴더 door|sleep|hid|cop|call|front|desk
	out = a[1]; DirAccess.make_dir_recursive_absolute(out); var k: String = a[2]; var night := k in ["sleep", "guard"]; g.hour = 2.0 if night else 11.0 if k == "desk" else 15.0; g.hud._toast_t = 0.0
	var p := find("office" if k in ["desk", "guard"] else "house", int(a[3]) if a.size() > 3 else 0, "in" if k != "guard" else "")
	if k == "door": g.respawn(p.at + p.street * 1.0); g.me.yaw = atan2(-p.street.x, -p.street.y); g.cam_yaw = g.me.yaw + .3; g.cam_free = 99; await f(30); await snap(k); return
	if k in ["hid", "cop"]: g.last_seen = p.at; g.law.add(2.0); g.seen = true; g.unseen = 0.0
	g.homes.open[p.id] = 1e9; g.homes.go(p); await f(3); var F: Array = g.homes.folks; var Y := atan2(-p.axis.x, -p.axis.y)
	if k in ["hid", "cop"]:
		F.clear(); g.people.list.assign([g.me]); pose(p.acts.hide0, 0); g.homes._hide(0)
		for i in 300:
			g.homes.hunt = minf(g.homes.hunt, .1); g.homes.looked = true; await f(5); var c: Array = g.homes._cops().filter(func(q): return g.homes.clear(Vector2(q.x, q.z), Vector2(g.px, g.pz)) and Vector2(q.x, q.z).distance_to(Vector2(g.px, g.pz)) > 2)
			if c.size() and i > 8: break
	elif k == "sleep": var q: Vector2 = p.bed[0][1]; pose(q, atan2(p.bed[0][0].x - p.axis.x * .8 - q.x, p.bed[0][0].y - p.axis.y * .8 - q.y), .35)
	elif k == "desk": pose(g.rooms.w(p, 2.2, 6.0), Y - 1.1); await f(20)
	else:
		var e: Dictionary = F[0]; for v in p.nav: if g.homes.clear(v, Vector2(e.p.x, e.p.z)) and v.distance_to(Vector2(e.p.x, e.p.z)) > 2.2 and v.distance_to(p.door) > 1.5: pose(v, atan2(e.p.x - v.x, e.p.z - v.y)); break
		await f(int(a[4]) if a.size() > 4 else 70); print(F.map(func(o): return o.st)); g.cam_yaw = atan2(e.p.x - g.px, e.p.z - g.pz) + .25
	await snap(k + (a[3] if a.size() > 3 else ""))
func _fps(a: Array) -> void: # 방마다 서서 재기: fps 폴더. Mac에서 쓴다. 집은 처음과 두 번째를 견준다
	out = a[1]; DirAccess.make_dir_recursive_absolute(out); H.set_process(true); var n := 0
	for k in ["street", "house", "hall", "office", "house", "flat"]:
		n += 1; g.hour = 11.0 if k == "office" else 19.5; var p := find("house" if k == "street" else k, n % 3, "in" if k in ["house", "office"] else ""); g.respawn(p.at + p.street); g.homes.open[p.id] = 1e9
		var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < 4000: await process_frame
		t = Time.get_ticks_msec()
		if k != "street":
			g.homes.go(p); if k == "flat": p = g.homes.flat(p, 0); g.homes.open[p.id] = 1e9; g.homes.go(p)
		var t1 := Time.get_ticks_msec() - t; var L := []; var was := Time.get_ticks_usec()
		for sec in 6:
			var t0 := Time.get_ticks_usec(); var worst := 0; var c := 0; var pr := 0.0; var ph := 0.0
			if sec == 3 and k != "street": pose(p.nav[1], g.me.yaw + .3)
			while Time.get_ticks_usec() - t0 < 1000000: await process_frame; var now := Time.get_ticks_usec(); worst = maxi(worst, now - was); was = now; c += 1; pr = maxf(pr, Performance.get_monitor(Performance.TIME_PROCESS)); ph = maxf(ph, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
			L.append("%d장(%dms 놀이%d 물리%d)" % [c, worst / 1000, int(pr * 1000), int(ph * 1000)])
		print("달리기 실내 ", k, " 짓기 ", t1, "ms 그리기 ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " 삼각형 ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " 파이프 ", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), " ", L); g.rooms.leave(true)
func _leak(a: Array) -> void: # 같은 집들을 드나들어도 마디와 자원이 쌓이지 않나(거리는 비우고 한 자리에서)
	var c := []; var L := []; for k in ["house", "hall", "office"]: L.append(find(k, 0))
	g.respawn(L[0].at + L[0].street); await f(1500)
	for r in 12:
		for p in L: calm(); g.homes.open[p.id] = 1e9; await _in(p, a); g.respawn(L[0].at + L[0].street); await f(3)
		calm(); await f(30); var n := 0; for q in g.get_children(): n += 1 + q.get_child_count()
		c.append([n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, .1)])
	ok(c[11][1] - c[4][1] < 60 and c[11][2] - c[4][2] < 12, "집을 드나들어도 쌓이지 않음 [게임 마디, 모든 마디, 자원, MB] %s" % [c])
func _in(p: Dictionary, a: Array) -> void:
	if a.size() > 2: await f(10); return
	g.homes.go(p); await f(10); g.rooms.leave(true)
func _draws(_a: Array) -> void: # 방마다 그리는 양(느린 컴퓨터에서도 비교할 수 있게)
	H.set_process(true)
	for k in ["house", "hall", "office"]:
		g.hour = 11.0 if k == "office" else 19.5; var p := find(k, 0, "in" if k != "hall" else ""); g.respawn(p.at + p.street); g.homes.open[p.id] = 1e9; await f(200); g.homes.go(p)
		for i in 5: await process_frame
		var R := func(m): return int(Performance.get_monitor(m))
		var vis := 0; var tr := 0; for q in root.find_children("*", "GeometryInstance3D", true, false): if q.is_visible_in_tree(): vis += 1; if q.global_position.y > -20: tr += 1
		print("그리기 ", k, " 호출 ", R.call(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " 삼각형 ", R.call(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " 보이는 것 ", vis, " 그중 땅 위 ", tr); g.rooms.leave(true)
func by_life(life: String, who := "", kinds := ["house", "flat"], n := 0) -> Dictionary: # 그런 사람이 사는 가까운 집
	var o := []; for j in W.lots.size(): if g.homes.kind(j) in ["house", "hall"]: o.append([Vector2(W.lots[j][0], W.lots[j][1]).distance_to(Vector2(20, 40)), j])
	o.sort(); var m := 0
	for e in o:
		var h: Dictionary = g.homes.lot(e[1]); var L := [h]
		if h.k == "hall":
			if not "flat" in kinds: continue
			if not h.has("flats"): h.flats = []; for i in 4: h.flats.append({no = "%dA" % i, at = h.at})
			L = []; for i in 4: L.append(g.homes.flat(h, i))
		elif not "house" in kinds: continue
		for p in L:
			if p.life != life: continue
			var c: int = g.homes.at_home(p).size(); if who == "in" and c == 0 or who == "no" and c > 0: continue
			if m == n: return p
			m += 1
	return {}
func into(p: Dictionary) -> void: calm(); g.respawn(p.at + p.street); g.homes.open[p.id] = 1e9; g.homes.go(p); await f(3)
func _lives(_a: Array) -> void: # 집 종류마다: 얼마나 있나, 모든 자리까지 걸어갈 수 있나
	var c := {}; for j in range(0, W.lots.size(), 23): if g.homes.kind(j) == "house": var p: Dictionary = g.homes.lot(j); c[p.life] = c.get(p.life, 0) + 1
	print("집 종류 ", c); g.hour = 11.0
	for k in load("res://scripts/lives.gd").ALL:
		for n in 3:
			var p := by_life(k, "", ["house"] if n < 2 else ["flat"], n * 2 if n < 2 else 0); if p.is_empty(): ok(k == "posh" and n == 2, "%s %d 없음" % [k, n]); continue
			var t := Time.get_ticks_msec(); await into(p); var bads := []; var me := Vector2(g.px, g.pz); var L := {}; for q in p.acts: L[q] = p.acts[q]
			for i in p.nav.size(): L["nav%d" % i] = p.nav[i]
			for i in p.bed.size(): L["bed%d" % i] = p.bed[i][1]
			for q in L:
				var v := me; var good := true; for e in g.homes.path(me, L[q]): good = good and g.homes.clear(v, e, .24); v = e
				if not good or v.distance_to(L[q]) > .5: bads.append(q)
			ok(bads.is_empty(), "%s %s 트임%s 뒤질 곳 %d: 못 가는 곳 %s" % [k, p.k, p.open, p.loot.size(), bads]); g.rooms.leave(true)
func _look(a: Array) -> void: # look 폴더 종류 [시각] [몇 번째]: 집 종류 사진
	out = a[1]; DirAccess.make_dir_recursive_absolute(out); g.hour = float(a[3]) if a.size() > 3 else 15.0; H.set_process(true); var p := by_life(a[2], "", ["house"], int(a[4]) if a.size() > 4 else 0); await into(p); var y: float = g.me.yaw; g.cam_free = 99; var S := 1.0 if p.seed % 2 == 0 else -1.0; var R = g.rooms
	g.hud._toast_t = 0; g.homes.bell = INF
	for v in [[.6, 5.2, 2.75], [-1.2, 4.2, -.2] if not p.open else [-.6, 4.4, .9], [-1.2, 8.6, 1.2], [1.2, 3.9, -2.6]]: pose(R.w(p, v[0] * S, v[1]), y - v[2] * S if v[1] else y); await snap("%s_%d" % [a[2], int(v[1] * 10)])
func take(p: Dictionary, k: String) -> void: ok(await walk(p.acts[k]) and g.rooms.can() == k, "%s 앞 (%s)" % [k, g.rooms.label()]); H._use(); await f(190)
func _own(_a: Array) -> void: # 집 종류마다 다른 훔칠 것과 반응
	g.hour = 11.0; g.folk.mem = {}; var p := by_life("posh", "no"); await into(p); ok(g.homes.bell < 25, "빈 부잣집은 경보기가 켜짐"); await take(p, "alarm"); ok(g.homes.bell == INF and g.stars == 0, "끄면 조용함"); g.rooms.leave(true); await into(p); ok(g.homes.bell == INF, "끈 뒤에 다시 들어가면 안 켜짐")
	p = by_life("posh", "no", ["house"], 2); await into(p); await f(60 * 26); ok(g.stars > 0 and g.homes.bell == INF, "안 끄면 경찰이 옴 (별 %d)" % g.stars)
	p = by_life("hunter", "no"); await into(p); g.fight.owned = {fist = true}; await take(p, "loot4"); ok(g.fight.owned.has("pistol") and g.fight.ammo.pistol + g.fight.mag.pistol >= 12, "총장에서 권총")
	p = by_life("kids", "no"); await into(p); var c: int = g.cash; await take(p, "loot4"); ok(g.cash - c > 0 and g.cash - c < 10, "저금통은 몇 달러 ($%d)" % (g.cash - c))
	p = by_life("artist", "no"); await into(p); c = g.cash; await take(p, "loot4"); ok(g.cash - c > 50, "그림 ($%d)" % (g.cash - c))
	var R := {}
	for k in ["old", "messy", "kids", "hunter", "posh", "plain"]:
		R[k] = {}
		for n in 9:
			g.folk.mem = {}; p = by_life(k, "in", ["house"], n); if p.is_empty(): break
			await into(p); for i in 200:
				var e: Dictionary = g.homes.folks[0] if g.homes.folks else {}; if e.is_empty() or i > 5 and e.st not in ["ok"]: break
				if e.st == "ok": e.p.yaw = atan2(g.px - e.p.x, g.pz - e.p.z); g.homes.alarm(e) if i == 40 else null
				await f(1)
			var s: String = g.homes.folks[0].st if g.homes.folks else "빈집"; R[k][s] = R[k].get(s, 0) + 1; if s == "foe" and k == "hunter": ok(g.homes.folks[0].p.weapon == "pistol", "사냥꾼은 총을 듦")
			g.rooms.leave(true)
	print("반응 ", R); ok(R.old.get("guest", 0) > 0, "손주로 아는 어르신이 있음"); ok(R.messy.get("guest", 0) > 0, "신경 안 쓰는 사람이 있음"); ok(R.kids.get("cow", 0) == 0, "아이 있는 집은 빌지 않음"); ok(R.hunter.get("foe", 0) >= R.plain.get("foe", 0), "사냥꾼은 더 덤빔")
