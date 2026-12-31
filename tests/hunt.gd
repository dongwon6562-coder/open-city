extends SceneTree
## 사냥, 야영, 낚시 때 검사: live, trail, sneak, aim, skin, fierce, legend, camp, cook, guest, bite. 뒤에 이름을 붙이면 그것만
var g; var bad := 0; var seen := 0; var C; var W; var A; var H; var K
const ALL := ["live", "trail", "sneak", "aim", "skin", "fierce", "legend", "camp", "cook", "guest", "bite"]
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); seen += 1; if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true; seed(11)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); A = g.animals; H = g.hunt; K = g.camp; g.hour = 11.0; g.weather.set_kind("clear", true)
	var a := OS.get_cmdline_user_args()
	for k in ALL: if a.is_empty() or k in a: await call(k)
	if seen == 0: bad = 1
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func to(v: Vector2, n := 40) -> void: g.respawn(v); await wait(n)
func at(v: Vector2) -> void: g.me.x = v.x; g.me.z = v.y; g.me.y = C.ground(v.x, v.y); g.px = v.x; g.pz = v.y
func cells(k: int) -> Array: # 그 짐승이 사는 칸
	var o := []
	for a in range(-20, 21): for e in range(-20, 21): var c := Vector2i(a, e); var w: Array = A.wild_at(c); if w.size() and w[0] == k and H.leg_of(c) < 0: o.append(c)
	return o
func beast(k: int, far: float, yaw := 0.0): # 내 앞 far m에 하나 세운다
	var r := RandomNumberGenerator.new(); r.seed = 4; var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); var b = A.make(k, g.px + f.x * far, g.pz + f.y * far, r); b.herd = {}; b.yaw = yaw; b.graze = 0.0; b.d = far; b.size = 1.0; return b
func flat() -> Vector2: # 트인 평지
	for c in cells(2) + cells(8):
		var v: Vector2 = A.wild_at(c)[1]; var y: float = W.land(v.x, v.y); var fine := true
		for q in 16: var u := v + Vector2.from_angle(q * TAU / 16) * (12 if q % 2 else 25); if absf(W.land(u.x, u.y) - y) > 1.6: fine = false
		if fine: return v
	return Vector2.ZERO
func clean() -> void: for b in A.list: b.gone = true

func live() -> void:
	var n := {}; for k in [1, 2, 5, 6, 7, 8]: n[A.KIND[k]] = cells(k).size()
	print("  사는 칸 ", n); ok(n.deer > 60 and n.rabbit > 15 and n.boar > 10 and n.wolf > 6 and n.bear > 6, "짐승마다 사는 곳이 있음")
	var got := {}
	for k in [2, 5, 6, 7, 8]:
		g.hour = 23.0 if k == 7 else 11.0; var c: Vector2i = cells(k)[2]; var v: Vector2 = A.wild_at(c)[1]; await to(v + Vector2(80, 0), 90); got[k] = A.herds.has(c) and A.herds[c].l.size() > 0
	ok(got.values().all(func(q): return q), "가까이 가면 나타남 %s" % got); g.hour = 11.0; var w: Vector2i = cells(7)[3]; await to(A.wild_at(w)[1] + Vector2(80, 0), 60); ok(not A.herds.has(w), "낮에는 늑대가 없음")
func trail() -> void:
	var c: Vector2i = cells(2)[4]; await to(A.wild_at(c)[1] + Vector2(20, 0), 160); var n: int = H.trails.values().filter(func(T): return T.size() > 0).size(); ok(n > 0, "발자국 길 %d" % n)
	var T: Dictionary = H.trails.get(c, {}); ok(T.size() > 0 and T.p.size() > 20, "길이 %d" % T.get("p", []).size()); if T.is_empty(): return
	clean(); at(T.p[T.clue[0]]); g.car = null; await wait(40); ok(H.label() == "흔적 살피기" and g.hud._use_name() == "흔적 살피기", "흔적 단추 %s" % g.hud._use_name()); g.hud._use(); await wait(40); ok(T.got == 0 and T.hot > 0 and H._mm.visible_instance_count > 20, "살펴보니 빛남, 찍힌 발자국 %d" % H._mm.visible_instance_count)
	var u := 0; for q in 60: var t := Time.get_ticks_usec(); H._draw_tracks(Vector2(g.px, g.pz)); u = maxi(u, Time.get_ticks_usec() - t)
	ok(u < 6000, "발자국 찍기 %.1fms" % (u / 1000.0)); var wet := 0; for T2 in H.trails.values(): for p in T2.get("p", []): wet += int(W.land(p.x, p.y) < .5)
	ok(wet == 0, "물 위에 찍히지 않음")
func _creep(from: Vector2, b, run_: bool) -> float: # 다가가다가 들키는 거리
	at(from); var v := Vector2(b.x, b.z); g.cam_yaw = atan2(v.x - from.x, v.y - from.y); b.wary = 0.0; b.st = "graze"; b.t = 99.0; b.graze = 1.0
	for i in 3600:
		g.hud.touches[1] = {role = "stick", start = Vector2(200, 500), pos = Vector2(200, 500 - (90 if run_ else 34))}; b.x = v.x; b.z = v.y; g.cam_yaw = atan2(v.x - g.px, v.y - g.pz); await physics_frame
		if b.st == "run" or b.st == "hunt": break
		if v.distance_to(Vector2(g.px, g.pz)) < 6: break
	g.hud.touches.clear(); return v.distance_to(Vector2(g.px, g.pz))
func sneak() -> void:
	var v := flat(); await to(v, 60); clean(); await wait(3); var b = beast(2, 1.0); b.x = v.x; b.z = v.y; var d := {}; H.set_process(false)
	for m in ["앞바람", "등바람", "달리기"]: # 바람을 고정하고 45m 밖에서 다가간다
		H._t = 1e9; H.gust = .5; H.wind = Vector2(-1, 0) if m != "등바람" else Vector2(1, 0); H._low = m != "달리기"; H._near = true; b.yaw = -PI / 2 if false else PI / 2; d[m] = await _creep(v - Vector2(45, 0), b, m == "달리기"); print("  ", m, " %.1fm %s 몸 낮춤 %.2f" % [d[m], b.why, g.me.duck])
	H._t = 0; ok(d["앞바람"] < 11, "맞바람에 몸을 낮추면 뒤로 아주 가까이 %.1fm" % d["앞바람"]); ok(d["등바람"] > 20, "등바람이면 멀리서 들킴 %.1fm" % d["등바람"]); ok(d["달리기"] > 20, "뛰면 들킴 %.1fm" % d["달리기"])
func _look_at(b, t: float, h: float) -> void: # 짐승의 그 자리를 화면 가운데에 놓는다
	for i in 26:
		var u := Vector2(sin(b.yaw), cos(b.yaw)); var p := Vector3(b.x + u.x * t, b.y + h, b.z + u.y * t); var c: Vector3 = g.cam_pos; var o := p - c; g.cam_yaw = atan2(o.x, o.z); g.cam_pitch = -atan2(o.y, Vector2(o.x, o.z).length()); g.cam_free = 1.0; g._turn = Vector2.ZERO; await physics_frame
func aim() -> void:
	var v := flat(); await to(v, 60); clean(); await wait(3); g.fight.give("rifle", 90); g.fight.weapon = "rifle"; g.opt.assist = 1; g.cam_yaw = .4
	for k in [2, 3, 5, 6, 7, 8]:
		var S: Array = A.SPEC[k]; var pv: PackedVector2Array = A.piv[k]; var got := {}
		for e in [["head", pv[7].y + .05, pv[7].x + .03], ["heart", S[1] * .22, S[8] * .75], ["body", -S[1] * .3, S[8] * .8], ["leg", S[1] * .2, S[8] * .2]]:
			var b = beast(k, 22.0, g.cam_yaw + PI / 2); b.st = "rest"; b.t = 99.0; g.hud.touches[4] = {role = "guard", start = Vector2.ZERO, pos = Vector2.ZERO}; H._near = true; H._t = 9.0; b.wary = -50.0
			await _look_at(b, e[1], e[2]); var q: Dictionary = H.aimed(); got[e[0]] = q.get("z", "없음"); b.gone = true; await wait(1)
		ok(got.keys().all(func(z): return got[z] == z), "%s 겨눈 자리 %s" % [A.KIND[k], got])
	var b = beast(2, 30.0, g.cam_yaw + PI / 2); b.st = "rest"; b.t = 99.0; b.wary = -50.0; b.pat = 0.0; H._near = true; H._t = 9.0; await _look_at(b, .2, A.SPEC[2][8] * .75); g.fight.cool = 0; g.fight.mag.rifle = 5; g.fight._fire(); ok(b.dead and b.stars == 3 and b.by, "급소 한 발 %s 별 %d" % [b.dead, b.stars]); b.gone = true
	b = beast(2, 30.0, g.cam_yaw + PI / 2); b.st = "rest"; b.t = 99.0; b.wary = -50.0; H._near = true; H._t = 9.0; await _look_at(b, -.28, A.SPEC[2][8] * .8); g.fight.cool = 0; g.fight._fire(); ok(not b.dead and b.hurt > 0 and b.st == "run" and b.stars == 2, "몸통은 다쳐 달아남 %.0f %s 별 %d" % [b.hp, b.st, b.stars]); H._t = 0; var t := 0; while not b.dead and t < 3600: t += 1; await physics_frame
	ok(b.dead and H.drops.size() > 3, "%.0f초 뒤 %.0fm 밖에 쓰러짐, 핏자국 %d" % [t / 60.0, b.d, H.drops.size()]); g.hud.touches.clear(); ok(g.stars == 0, "숲에서 쏴도 수배가 없음")
func skin() -> void:
	var v := flat(); await to(v, 60); clean(); g.jobs.rec["bag"] = []; g.fight.weapon = "fist"; await wait(40)
	for k in [2, 8, 5, 6]:
		var b = beast(k, 1.6, 1.0); b.by = true; b.stars = 3; A.hit(b, 9999, g.px, g.pz); await wait(50); H._near = true; ok(H.label() == "손질하기", "%s 손질 단추 %s" % [A.KIND[k], H.label()]); g.hud._use(); await wait(170); ok(b.gone and H.act <= 0 and g.jobs.rec.has("hunt_" + A.KIND[k]), "손질함, 가방 %d/%d 고기 %d" % [H.used(), H.cap(), H.meats()])
	for i in 9: H.put({t = "pelt", k = "rabbit", s = 1, kg = 1.0})
	ok(H.used() <= H.cap() and H.bag().any(func(e): return e.k == "bear"), "칸을 넘지 않고 값진 것이 남음 %d/%d" % [H.used(), H.cap()]); var S = g.shops; var p: Dictionary = S.places.filter(func(q): return q.id == "gun4")[0]; S.open(p); await process_frame; ok(S.tabs().any(func(q): return q[0] == "sell"), "사냥용품점 칸 %s" % [S.tabs()]); S.set_tab("sell"); var c0: int = g.cash; var want := 0; for e in H.bag(): want += H.price(e)
	S.tap(S.items()[0]); ok(g.cash - c0 == want and H.bag().is_empty(), "모두 팔기 +%d" % (g.cash - c0)); S.set_tab("hunt"); g.cash = 5000; for q in 3: for e in S.items(): S.tap(e)
	ok(g.jobs.rec.has("tent") and g.jobs.rec.has("scope") and H.cap() == 22 and g.jobs.rec.has("legr0"), "장비 사기, 남은 돈 %d" % g.cash); g.hud.close_shop()
	H.put({t = "fish", k = "배스", s = 0, kg = 2.0}); p = S.places.filter(func(q): return q.k == "food")[0]; S.open(p); await process_frame; ok(S.items().any(func(e): return "팔기" in e.n), "식당에서 물고기 팔기"); g.hud.close_shop()
func fierce() -> void:
	var v := flat(); g.shops.max_hp = 200.0
	for k in [5, 6]:
		await to(v, 60); clean(); await wait(3); g.health = 200.0; g.hour = 11.0; var b = beast(k, 14.0, 0.0); H._mode(b, "charge"); var hit := 0; var t := 0; var last: float = g.health
		while t < 1500 and b.st == "hunt": t += 1; await physics_frame; hit += int(g.health < last - 5); last = g.health; g.health = maxf(g.health, 60)
		ok(hit > 0 and b.st != "hunt", "%s이 덤빔: %d번 받힘, %.0f초 뒤 떠남" % [A.KIND[k], hit, t / 60.0])
	await to(v, 60); clean(); await wait(3); var b = beast(5, 20.0, 0.0); H._mode(b, "warn"); g.health = 200.0; g.hud.stick = Vector2.ZERO; await wait(600); ok(b.st != "hunt" and g.health > 150, "곰이 경고할 때 가만있으면 떠남 %s" % b.st)
	for lit in [false, true]:
		await to(v, 60); clean(); await wait(3); g.hour = 23.0; g.health = 200.0; var h := {c = v, a = 0.0, w = 20.0, d = 20.0, l = [], pen = false}; var r := RandomNumberGenerator.new(); r.seed = 2
		if lit: g.outdoors.light(v + Vector2(1.6, 0))
		for q in 3: var u := v + Vector2.from_angle(q * 2.1) * 18; var w = A.make(7, u.x, u.y, r); w.herd = h; h.l.append(w)
		A.herds[Vector2i(70000, 0)] = h; for w in h.l: H._mode(w, "stalk")
		var bites := 0; var last := 200.0; for i in 1800: await physics_frame; bites += int(g.health < last - 3); last = g.health; g.health = maxf(g.health, 80.0); last = g.health
		print("  늑대 셋 30초 ", "불 옆" if lit else "맨몸", " 물린 수 ", bites, " ", h.l.map(func(w): return "%s %.0f" % [w.mode, w.d])); if lit: ok(bites <= 4, "불 옆에서는 덜 덤빔 %d" % bites)
		else:
			ok(bites >= 1, "늑대가 덤빔 %d" % bites); h.l[0].hp = 1; A.hit(h.l[0], 50, v.x, v.y); A.hit(h.l[1], 500, v.x, v.y); await wait(400); ok(h.l[2].st != "hunt", "둘이 쓰러지면 달아남")
	g.outdoors.fires.pop_back(); g.hour = 11.0
func legend() -> void:
	ok(H.legs.size() == 4 and H.legs.all(func(c): return A.wild_at(c).size() > 0), "큰 짐승이 사는 자리 %s" % [H.legs.map(func(c): return A.wild_at(c)[1])]); g.jobs.rec["bag"] = []
	for i in 4:
		g.hour = [6.0, 18.0, 23.0, 12.0][i]; g.weather.set_kind(["clear", "clear", "clear", "rain"][i], true); var c: Vector2i = H.legs[i]; var v: Vector2 = A.wild_at(c)[1]; g.jobs.rec["legc%d" % i] = 0; await to(v + Vector2(90, 0), 200); var T: Dictionary = H.trails.get(c, {}); ok(T.size() > 0 and T.clue.size() == 3 and not A.herds.has(c), "%s의 흔적 %d걸음, 살피기 전에는 없음" % [H.LEG[i][0], T.get("p", []).size() * 4]); if T.is_empty(): continue
		for q in 3: at(T.p[T.clue[q]]); C.stream(g.px, g.pz, true); await wait(35); if H.clue().size(): H.use()
		ok(int(g.jobs.rec["legc%d" % i]) == 3, "흔적 셋을 살핌"); await to(v + Vector2(100, 0), 120); g.hour = [6.0, 18.0, 23.0, 12.0][i]; ok(A.herds.has(c) and A.herds[c].l[0].leg == i, "나타남"); if not A.herds.has(c): continue
		var b = A.herds[c].l[0]; b.by = true; A.hit(b, 9999, 0, 0); at(Vector2(b.x + 1.5, b.z)); await wait(60); H._near = true; H.use(); await wait(170); ok(g.jobs.rec.has("leg%d" % i) and H.bag().any(func(e): return e.t == "leg" and int(e.k) == i), "잡음, 가죽 $%d" % H.LEG[i][7]); g.jobs.rec["bag"] = []
	g.weather.set_kind("clear", true); g.hour = 11.0
func camp() -> void:
	var v := flat(); await to(v, 60); clean(); g.jobs.rec["tent"] = 1; await wait(120); ok(g.hud._use_name() == "야영하기", "야영 단추 %s" % g.hud._use_name()); g.hud._use(); await wait(20); ok(K.node != null and g.jobs.rec.has("camp"), "텐트를 침"); if K.node == null: return
	await wait(20); ok(K.label() == "불가에 앉기", "불가 단추 " + K.label()); g.hud._use(); await wait(5); ok(K.sat, "앉음"); K._ask = 0; K._menu(); var o: Array = g.story.ask.o.map(func(e): return e[0]); ok(o.has("밤까지 쉬기") and o.has("텐트 걷기"), "야영 메뉴 %s" % [o]); g.story.pick(o.find("밤까지 쉬기")); await wait(5); ok(absf(g.hour - 20) < .2 and not K.sat, "밤까지 쉼 %.1f시" % g.hour)
	g.save(); var d: Dictionary = load("res://scripts/keep.gd").load_("user://save.json"); ok(d.shops.rec.has("camp"), "텐트가 저장됨"); at(K.at + Vector2(sin(K.yaw), cos(K.yaw)) * 3.2); await wait(5); ok(Vector2(g.px, g.pz).distance_to(K.at + Vector2(sin(K.yaw), cos(K.yaw)) * 3.2) > 1.2, "텐트 속을 지나지 않음"); K.strike(); ok(K.node == null and not g.jobs.rec.has("camp"), "걷음")
func cook() -> void:
	var v := flat(); await to(v, 60); clean(); K._build(Vector2(g.px, g.pz) + Vector2(1.7, 0), 1.0); await wait(3); g.health = 60.0
	for how in [.7, .2]:
		g.jobs.rec["bag"] = [{t = "meat", k = "deer", s = 0, kg = 1.0}, {t = "fish", k = "배스", s = 0, kg = 2.0}]; K._sit(); K._ask = 0; K._cook(H.bag()[0 if how > .5 else 1]); ok(K.label() == "뒤집기", "굽기 시작")
		for q in 2:
			while K.cook.size() and K.cook.t < K.COOK * how: await physics_frame
			K.use()
		var m: Array = g.jobs.rec.meal; ok(H.bag().size() == 1 and K.meal() == ("meat" if how > .5 else "fish"), "구워 먹음 %s %.0f시간, 체력 %.0f" % [m[0], m[1] - g.clock, g.health]); ok((m[1] - g.clock > 11) == (how > .5), "잘 구울수록 오래 감"); K.stand(); await wait(2); g.health = 60.0
	g.jobs.rec["meal"] = ["meat", g.clock + 5]; var h0: float = g.health; g.harm(10); ok(absf(h0 - g.health - 8.2) < .1, "고기를 먹으면 덜 다침 %.1f" % (h0 - g.health)); g.hurt_t = 0; await wait(900); ok(g.health > g.shops.max_hp - 1, "체력이 끝까지 참 %.0f" % g.health); K.strike(); g.jobs.rec.erase("meal"); g.jobs.rec["bag"] = []
func guest() -> void:
	var v := flat(); g.shops.max_hp = 200.0; g.cash = 1000
	for k in ["friend", "thief", "bear", "wolves"]:
		await to(v, 40); clean(); if K.node == null: K._build(Vector2(g.px, g.pz) + Vector2(1.7, 0), 1.0)
		await wait(3); g.hour = 23.0; g.health = 200.0; g.jobs.rec["bag"] = [{t = "pelt", k = "deer", s = 3, kg = 1.0}, {t = "meat", k = "deer", s = 0, kg = 1.0}]; g.hud.stick = Vector2.ZERO; K.start(k); ok(K.guest.get("k", "") == k, "손님 " + k)
		match k:
			"friend":
				var t := 0; while K.guest.size() and not K.guest.p.duty.sat and t < 1900: t += 1; await physics_frame
				ok(t < 1900 and K.guest.size() > 0, "나그네가 와서 앉음 %.0f초" % (t / 60.0)); if K.guest.is_empty(): continue
				at(Vector2(K.guest.p.x + 1.4, K.guest.p.z)); await wait(3); ok(K.label() == "이야기하기", "말 걸기 " + K.label()); var p = K.guest.p; K.use(); g.story.pick(0); await wait(5); ok(p.say_t > 0 and H.meats() == 0, "나눠 먹고 이야기: " + p.say); K.guest.end = 0; await wait(2500); ok(p.gone and K.guest.is_empty(), "떠남 %s" % p.gone)
			"thief":
				ok(not H.bag().any(func(e): return e.t == "pelt"), "가죽을 훔침"); var p = K.guest.p; await wait(120); ok(Vector2(p.x - g.px, p.z - g.pz).length() > 6, "달아남 %.0fm" % Vector2(p.x - g.px, p.z - g.pz).length()); at(Vector2(p.x - .8, p.z)); g.me.speed = 5.0; K._guests(.02, Vector2(g.px, g.pz)); await wait(3); ok(H.bag().any(func(e): return e.t == "pelt") and K.guest.is_empty(), "붙잡아 되찾음")
			"bear": var t := 0; while K.guest.size() and t < 3300: t += 1; await physics_frame
			"wolves": var bites := 0; for i in 900: await physics_frame; g.health = 200.0
		if k == "bear": ok(H.meats() == 0 and g.health > 190 and K.guest.is_empty(), "곰이 먹을 것만 가져감 %d 체력 %.0f" % [H.meats(), g.health])
		if k == "wolves": ok(K.guest.size() > 0, "늑대가 맴돎"); for b in K.guest.get("l", []): A.hit(b, 999, 0, 0)
	await wait(5); ok(K.guest.is_empty(), "늑대를 물리침"); K.strike(); clean(); g.hour = 11.0
	var c := {}; for i in 40: g.jobs.rec["bag"] = [{t = "meat", k = "deer", s = 0, kg = 1.0}]; c[K.who()] = true
	ok(c.size() == 4, "손님 종류 %s" % [c.keys()]); g.jobs.rec["bag"] = []
func bite() -> void:
	var O = g.outdoors; var never := []; var tot := {}
	for f in O.FISH:
		var n := 0
		for h in 24: for w in ["clear", "cloud", "rain", "storm", "fog"]: for p in (["미러 호", "이글 호", "소금 호"] if f[5] == 0 else ["북쪽 바다", "도시 앞바다", "바다"]): g.hour = h + .5; g.weather.kind = w; n += int(O.bites(f, p))
		tot[f[0]] = n; if n == 0 or O.hint(f) == "": never.append(f[0])
	ok(never.is_empty(), "모두 무는 때가 있음 %s" % [never]); print("  ", O.FISH.map(func(f): return f[0] + ": " + O.hint(f)))
	var least := 99; for h in 24: for w in ["clear", "cloud", "rain", "storm", "fog"]: for p in ["미러 호", "이글 호", "소금 호", "북쪽 바다", "도시 앞바다", "바다"]: g.hour = h + .5; g.weather.kind = w; least = mini(least, O.FISH.filter(func(f): return (f[5] == 1) == ("바다" in p) and f.size() < 8 and O.bites(f, p)).size())
	ok(least >= 1, "언제 어디서나 무는 물고기가 있음: 가장 적을 때 %d가지" % least); g.weather.set_kind("clear", true); g.hour = 11.0
