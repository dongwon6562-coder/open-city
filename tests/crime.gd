extends SceneTree
## 신고, 추적, 가게 강도, 차 훔치기 검사: -s tests/crime.gd -- law|rob0~4|loud|car [씨앗]
var g; var H; var C; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: # 사람과 차를 비우고 별을 지운다
	g.rooms.robbing = false; g.rooms.leave(true); g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.law.known = {}; g.law.sus = 0; g.law.rep = 0; g.fight.weapon = "fist"; g.health = 100; g.car = null; g.me.hidden = false
func walk(p: Vector2, limit := 420) -> bool: # 스틱으로 걸어간다
	var side := 0.0; var last := Vector2.ZERO
	for i in limit:
		var d := p - Vector2(g.px, g.pz)
		if d.length() < .5: H.stick = Vector2.ZERO; await f(2); return true
		if i % 20 == 0: side = (1.2 if side <= 0 else -1.2) if last.distance_to(Vector2(g.px, g.pz)) < .3 and i else 0.0; last = Vector2(g.px, g.pz)
		var q := d.normalized().rotated(side); var v := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(q.dot(Vector2(-v.y, v.x)), -q.dot(v)); await physics_frame
	H.stick = Vector2.ZERO; return false
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var what: String = a[0]; seed(int(a[1]) if a.size() > 1 else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start(); await f(3)
	var R = g.rooms; var L = g.law; var o: Vector2 = g.shops.places[10].at + g.shops.places[10].out * 2.0; var w; var c0: int
	if what.begins_with("rob"): await _rob(R.list[int(what.right(1))])
	elif what == "loud": await _loud()
	elif what == "car": await _car(o)
	if what != "law": print("실패 ", bad); quit(); return
	for p in R.list:
		g.respawn(p.at); await f(1)
		ok(C.hits(p.at.x, p.at.y, .3, C.ground(p.at.x, p.at.y) + .5).is_empty(), "%s 문 앞이 비어 있음" % p.name)
		ok(range(4, 14).any(func(m): return C.solid_at(p.at.x - p.street.x * m, p.at.y - p.street.y * m, C.ground(p.at.x, p.at.y) + 2.0)), "%s 뒤에 건물이 있음" % p.name)
		for q in g.shops.places: if q.at.distance_to(p.at) < 6: ok(false, "%s 문이 %s와 겹침" % [p.name, q.name])
	var F: Vector2 = load("res://scripts/town.gd").fence; C.stream(F.x, F.y, true); ok(C.hits(F.x, F.y, 2, C.ground(F.x, F.y) + .5).is_empty(), "장물 창고 자리가 비어 있음")
	# 목격자
	g.respawn(o); calm()
	g.crime(1.0); await f(500); ok(g.stars == 0, "아무도 못 보면 수배되지 않음")
	calm(); w = g.people.make("ped", g.px + 6, g.pz); w.tx = w.x; w.tz = w.z; g.crime(.6); ok(g.stars == 0 and w.call > 0, "본 사람이 신고 전화를 검"); await f(700); ok(g.stars == 1 and L.known.has("wear"), "막지 않으면 별이 오르고 옷이 알려짐")
	calm(); g.respawn(o); calm(); w = g.people.make("ped", g.px + 2, g.pz); w.tx = w.x; w.tz = w.z; g.crime(.6); w.flee = 0; g.fight.give("pistol", 24); g.fight.weapon = "pistol"
	for i in 8: if w.call > 0: L.threaten(w)
	await f(600); ok(g.stars == 0 and w.call <= 0, "위협하면 신고를 멈춤")
	# 옷으로 알아보기
	calm(); g.respawn(o); calm(); L.learn(); var cop = g.people.make("cop", g.px + 8, g.pz); await f(200); ok(g.stars > 0, "경찰이 아는 옷이면 알아봄")
	calm(); g.respawn(o); calm(); L.learn(); g.me.top = Color("#123456"); cop = g.people.make("cop", g.px + 8, g.pz); await f(200); ok(g.stars == 0, "옷을 바꾸면 못 알아봄")
	calm(); L.learn(); g.me.top = Color("#654321"); await f(40); ok(not L.known.has("wear"), "안 보이는 곳에서 갈아입으면 단서가 지워짐")
	# 추적 벗어나기
	calm(); g.respawn(o); calm(); g.last_seen = o; g.unseen = 0; L.add(1.0); g.respawn(load("res://scripts/world.gd").spot(o.x, o.y, 165, 190).p); g.heat = 1.0; g._set_stars(1); g.last_seen = o; var n := 0
	while g.stars > 0 and n < 3000: g.cars.list.clear(); await f(1); n += 1
	ok(g.stars == 0, "수색 구역 밖에서 %.0f초 뒤 추적이 풀림" % (n / 60.0))
	# 시민
	calm(); g.respawn(o); calm(); w = g.people.make("ped", g.px, g.pz + 2); g.cam_yaw = 0; await f(2); ok(H._pads().has("talk"), "가까운 시민에게 인사와 위협 버튼이 나옴"); L.greet(L.near_ped()); ok(w.say != "", "인사하면 대답함"); g.fight.weapon = "pistol"; c0 = g.cash
	for i in 30: if not w.robbed and w.kind == "ped": L.threaten(w)
	ok(g.cash > c0 or w.kind == "foe", "위협하면 돈을 주거나 덤빔")
	print("실패 ", bad); quit()
func _rob(p: Dictionary) -> void: # 조용히 털기
	var R = g.rooms; var L = g.law; var c0 := 0
	g.respawn(p.at); calm(); g.respawn(p.at); await f(3); ok(H._use_name() == "들어가기", "%s 들어가기 버튼" % p.name); H._use(); await f(5); ok(R.cur == p and g.me.y < -30, "안으로 들어감"); g.health = 100
	for q in g.people.list: if q.guardian: q.gone = true; g.people.list.erase(q); break
	if not p.gem: ok(await walk(p.till) and R.can() == "buy", "계산대에서 물건 사기"); H._use(); ok(H.shop, "편의점 진열대"); H.close_shop(); await f(2)
	var path: Array = [Vector2(1.6 if not p.gem else 0.0, 6.6), Vector2(-.9, 7.0), Vector2(-.9, 8.6)]; g.fight.weapon = "pistol"; c0 = g.cash
	var s: Vector2 = R.w(p, .9, 0.0); await walk(s); s = R.w(p, 1.7 if not p.gem else 0.0, 3.4); await walk(s)
	ok(await walk(R.w(p, path[0].x if not p.gem else .0, 6.4)) and await walk(R.w(p, -.9, 6.6)) and await walk(R.w(p, -.9, 8.4)), "뒷방까지 걸어감 (%.1f, %.1f)" % [g.px - p.at.x, g.pz - p.at.y])
	ok(await walk(p.box + (R.w(p, 1, 0) - p.at) * .6), "경보 상자까지"); H._use(); await f(200); ok(R.wire, "경보 끊기"); g.fight.attack(); g.rooms.smash(p.cam.x, p.cam.y, 1, true); ok(not R.cam_ok, "CCTV 부수기")
	await walk(R.w(p, -.9, 8.4)); await walk(R.w(p, 2.6, 8.4)); ok(await walk(p.safe), "금고까지"); H._use(); await f(2)
	if R._ran: R._ran.way = []; R._ran.hands = 1e9; R._ran.stop = 1e9; R._ran = null # 달아나는 손님은 세운 것으로 친다. 따로 보는 검사는 loud
	await f(700); ok(R.safe_p >= 1, "금고 열기")
	await walk(R.w(p, -.9, 8.4)); await walk(R.w(p, -.9, 6.4)); ok(await walk(R.w(p, 1.7 if not p.gem else .6, 5.6)) and await walk(p.till), "계산대로 돌아옴"); if R.clerk: L.threaten(R.clerk)
	H._use(); await f(300); ok(R.cash_p >= 1, "계산대 털기"); L.threaten(R.clerk); ok(R.code, "점원에게 금고 번호 듣기")
	if p.gem: R.smash(p.cases[1].x, p.cases[1].y); ok(p.broken.size() == 1, "진열장 깨기")
	await walk(R.w(p, 1.7 if not p.gem else .0, 3.0)); await walk(R.w(p, .9, .6)); ok(await walk(p.door) and R.can() == "exit", "문으로 나옴"); H._use(); await f(20); ok(R.cur == null and g.me.y > -1 and g.stars == 0, "흔적 없이 나오면 수배 없음, 번 돈 %d" % (g.cash - c0)); ok(R.is_shut(p), "털린 가게는 닫힘")
func _loud() -> void:
	var R = g.rooms
	# 시끄럽게 털기
	var p0 = R.list[0]; R.shut = {}; calm(); g.respawn(p0.at); await f(2); R.enter(p0); g.fight.weapon = "pistol"; R.start_rob(); await f(420); ok(g.stars >= 2, "점원을 놔두면 경보로 별 %d개" % g.stars); var came := false
	for i in 1500: came = came or g.people.list.any(func(q): return q.kind == "cop" and q.inside); if g.state == "play" and not came: await f(1)
	ok(came, "경찰이 가게 안으로 들어옴")
	var held := 0
	while g.state != "down" and held < 1500: held += 1; await f(1)
	ok(g.state == "down", "안에서 버티면 붙잡힘 (%.0f초)" % (held / 60.0))
	for i in 600: if g.state == "down": await f(1)
	ok(g.state == "play" and R.cur == null and g.me.y > -1, "다시 시작하면 바깥")
	var S := {}
	for n in 14: # 손님마다 다른 반응
		calm(); var p = R.list[[0, 1, 2, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 16][n]]; R.shut = {}; g.hour = 19.0; g.respawn(p.at); await f(2); R.enter(p); await f(2); g.fight.weapon = "pistol"; R.start_rob(); await f(12)
		if R._ran and not S.has("세움") and n % 2: var q = R._ran; g.me.x = q.x + .8; g.me.z = q.z + .8; for i in 6: g.me.stance = 3.0; await f(1)
		for q in g.people.list: if q.inside and q.kind == "ped" and q != g.me: var k := "웅크림" if not q.fright.is_empty() else "달아남" if q.way.size() else "손 들기"; S[k] = S.get(k, 0) + 1
		if R._ran and not S.has("신고"): R.wire = false; await f(500); S["신고"] = R.alarm; ok(R.alarm > 0 or g.stars > 0, "달아난 손님이 신고함")
	ok(S.size() >= 3, "손님마다 다르게 반응함 %s" % S)
func _car(o: Vector2) -> void:
	var L = g.law; var c0 := 0
	# 잠긴 차와 장물
	calm(); g.respawn(o); calm(); var car = g.cars.make("sport", g.px + 2, g.pz + 1, 0, "park"); car.lock = true; g.toggle_car(); ok(g.car == null and g.brk == car, "잠긴 차는 바로 못 탐"); await f(80); ok(g.car == car and car.alarm > 0, "유리를 깨면 경보가 울림")
	calm(); g.respawn(o); calm(); g.pick = true; car = g.cars.make("sport", g.px + 2, g.pz + 1, 0, "park"); car.lock = true; g.toggle_car(); await f(130); ok(g.car == car and car.alarm == 0, "만능 열쇠는 조용히 염")
	var F: Vector2 = load("res://scripts/town.gd").fence; car.x = F.x; car.z = F.y; car.y = C.ground(F.x, F.y); car.vx = 0; car.vz = 0; c0 = g.cash; await f(90); ok(g.car == null and g.cash > c0, "장물 창고에 차 팔기 +%d" % (g.cash - c0))
	L.rep = 55.0; g.save(); L.rep = 0; g.pick = false; g.load_save(); ok(L.level() == 3 and g.pick, "평판과 열쇠가 저장됨")
