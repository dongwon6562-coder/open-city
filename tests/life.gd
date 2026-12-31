extends SceneTree
## 할 거리 검사: 재산(estate), 하늘과 바다의 경찰(chase), 농구와 낚시(sport), 기억(memory). 뒤에 이름을 붙이면 그것만
var g; var bad := 0; var C; var W
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4)
	var a := OS.get_cmdline_user_args()
	for k in ["estate", "chase", "hoops", "duel", "fish", "memory"]: if a.is_empty() or k in a: g.clear_stars(); g.state = "play"; g.car = null; g.me.hidden = false; g.me.down = 0.0; g.health = 100.0; await call(k) # 앞 검사에서 쓰러졌어도 새로
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func to(v: Vector2) -> void: g.respawn(v); g.me.down = 0; await wait(3)
func estate() -> void:
	var E = g.estate; var S = g.shops; var id := "bar0"; var p: Dictionary = E.place(id); var all := []; for l in [g.rooms.list, S.places]: for q in l: if E.PRICE.has(q.k): all.append(E.price(q))
	all.sort(); print("살 수 있는 가게 ", all.size(), "곳, 값 ", all[0], "~", all[-1], " 가운데 ", all[all.size() / 2]); ok(all.size() > 40, "살 수 있는 가게가 많음")
	await to(p.at + p.street); g.rooms.enter(p); await wait(3); ok(g.rooms.cur != null, "가게에 들어감"); g.me.x = p.till.x; g.me.z = p.till.y; g.px = p.till.x; g.pz = p.till.y; await wait(2); ok(g.rooms.can() == "buy", "계산대: " + g.rooms.can())
	g.rooms.use(); await process_frame; ok(S.tabs().any(func(t): return t[0] == "own"), "인수 탭"); S.set_tab("own"); g.cash = 100; S.items()[0].f.call(); ok(E.mine.is_empty(), "돈이 없으면 못 삼"); g.cash = 100000; S.items()[0].f.call(); ok(E.mine.has(id) and g.cash < 100000, "인수, 남은 돈 %d" % g.cash)
	var d0: int = E.daily(id); for k in E.UP: E._grow(id, k)
	ok(E.daily(id) > d0 * 1.5, "키우면 수입이 늘어남 %d → %d" % [d0, E.daily(id)]); g.hud.close_shop(); ok(g.rooms.can() == "buy", "내 가게 계산대"); g.rooms.start_rob(); ok(not g.rooms.robbing, "내 가게는 털지 않음"); g.rooms.leave(); await wait(70)
	E.mine[id].up.erase("boss"); E.mine[id].held = 0.0; g.clock += 24; await wait(70); var held: float = E.mine[id].held; ok(absf(held - E.daily(id)) < E.daily(id) * .1, "하루 지나면 %d 쌓임 (하루 수입 %d)" % [held, E.daily(id)]); g.clock += 24 * 10; await wait(70); ok(E.mine[id].held <= E.daily(id) * 3 + 1, "사흘 치까지만")
	var m0: int = g.cash; g.rooms.enter(p); await wait(2); ok(g.cash > m0 and E.mine[id].held < 50, "들르면 걷음 +%d" % (g.cash - m0)); g.rooms.leave(); await wait(2)
	E.mine[id].up["boss"] = true; E.mine[id].held = 500.0; g.hour = 6.9; await wait(70); m0 = g.cash; for q in 4: g.hour += .1; g.clock += .1; await wait(65)
	ok(g.cash > m0, "지배인이 아침에 보냄 +%d" % (g.cash - m0)); E.mine[id].held = 1000.0; E.mine[id].up.erase("guard")
	E.start_raid(id); await wait(5); ok(E.raid.foes.size() >= 2, "강도 %d명" % E.raid.foes.size()); m0 = g.cash; for f in E.raid.foes: g.fight.knock_out(f, Vector2.ZERO, g.me)
	await wait(5); ok(E.raid.is_empty() and g.cash > m0 and g.job.is_empty(), "막으면 보상 +%d" % (g.cash - m0)); E.start_raid(id); await to(p.at + Vector2(200, 0)); g.timer = .5; await wait(60); ok(E.raid.is_empty() and E.mine[id].held < 900, "안 가면 돈을 잃음, 남은 금고 %d" % E.mine[id].held)
	await to(p.at + p.street * 3); var q: Array = load("res://scripts/town.gd").curb(p.at); E._supply(id); await wait(2); ok(E.haul.size() > 0 and g.target != null, "재료: 창고까지 %.0fm" % g.target.distance_to(p.at))
	var c = g.cars.make("van", g.target.x, g.target.y, 0.0, "park"); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z; g._enter(c); await wait(4); ok(E.haul.get("got", false), "재료 실음"); c.x = q[0].x; c.z = q[0].y; c.vx = 0; c.vz = 0; await wait(6); ok(E.mine[id].boost > g.clock + 20, "재료 효과 %.0f시간" % (E.mine[id].boost - g.clock)); g.toggle_car(); await wait(30)
	S.homes["home0"] = true; var h: Dictionary = E.place("home0"); E.let_item("home0").f.call(); ok(E.let_.has("home0"), "세놓기"); g.clock += 24; await wait(70); ok(E.let_["home0"] >= E.rent("home0") * .9, "월세 %d" % E.let_["home0"]); await to(h.at + h.street); g.rooms.enter(h); await process_frame; ok(g.rooms.cur == null and g.hud.shop, "세놓은 집은 들어가지 않고 화면이 뜸"); S.items()[0].f.call(); ok(E.let_.is_empty(), "세입자 내보내기"); g.hud.close_shop()
	var js := JSON.stringify(S.pack()); S.unpack(JSON.parse_string(js)); ok(E.mine.has(id) and E.mine[id].up.has("sign"), "저장하고 불러오기"); g.hud.open_menu(); g.hud.wealth = true; g.hud.queue_redraw(); await process_frame; await process_frame; g.hud.close_menu()
	for k in ["cars0", "wear0", "gun0", "food0", "gem0", "boat%d" % range(W.piers.size()).filter(func(i): return W.piers[i].has("shop"))[0]]: # 가게마다 화면
		var u: Dictionary = E.place(k); await to(u.at); S.open(u if u.k != "gem" else {id = k, k = "gem", name = u.name, at = u.at, out = u.out}); await process_frame; ok(S.tabs().any(func(q): return q[0] == "own"), "인수 탭 " + k); S.set_tab("own"); ok(S.items().size() == 1 and S.items()[0].p > 0, "%s 인수 $%d" % [u.name, S.items()[0].p]); await process_frame; g.hud.close_shop()
	S.wipe(); ok(E.mine.is_empty(), "처음부터")

	E.mine = {bar0 = {held = 0.0, up = {}, boost = 0.0}}; g.stars = 0; S.cur = E.place("bar0"); E.tick(9.0); S._slept = -99.0; g.hour = 12.0; S._sleep(17.5); E.tick(9.0); var h0: float = E.mine.bar0.held; ok(h0 > 50, "자는 동안 장사 +%d" % h0); S.cur = E.place("bar0"); S._sleep(7.5); E.tick(9.0); ok(absf(E.mine.bar0.held - h0) < 5, "바로 또 자면 안 쌓임 %d" % E.mine.bar0.held)
func chase() -> void:
	var H = g.chase; var o: Vector2 = load("res://scripts/town.gd").start; await to(o); g._set_stars(3); g.seen = true; H._wait = .1; await wait(20); ok(H.on(), "별 셋이면 헬기가 뜸")
	var mn := 1e9; var hit := 0; var saw := false
	for i in 1500: await physics_frame; g.health = 100.0; g.bust = 0.0; g.heat = 3.5; if g.stars == 3 and H.on(): mn = minf(mn, Vector2(H.at.x - g.px, H.at.z - g.pz).length()); saw = saw or H.sees(); hit += int(C.solid_at(H.at.x, H.at.z, H.at.y))
	print(H.at, " ", H.vel, " ", H.st, " ", Vector3(g.px, g.me.y, g.pz), " 지붕 ", H._roof(H.at.x, H.at.z), " ", H._roof(g.px, g.pz))
	ok(mn < 45, "가까이 옴 %.0fm" % mn); ok(saw, "헬기가 나를 봄"); ok(hit == 0, "건물에 부딪히지 않음 %d" % hit); ok(H.at.y > g.me.y + 15, "높이 %.0fm" % (H.at.y - g.me.y))
	g.stars = 4; g.heat = 4.5; H._gun = 0.0; H.see = true; H.seen_t = .75; H._shoot(.01, Vector3(g.px, g.me.y, g.pz)); ok(H._warn > 0, "저격 예고")
	g.me.inside = true; await wait(130); ok(not H.sees(), "실내에서는 못 봄"); g.me.inside = false
	g.cam.look_at(H.at + Vector3(0, 1.3, 0)); g.fight.aiming = true; var h0: float = H.hp; ok(H.shot(34, 60), "총으로 맞힘 %.0f → %.0f" % [h0, H.hp]); H.hp = 5; g.cam.look_at(H.at + Vector3(0, 1.3, 0)); H.shot(34, 60); ok(H.st == "fall", "떨어짐"); g.health = 100.0
	for i in 900: await physics_frame; g.health = 100.0; g.bust = 0; if H.st == "": break
	ok(H.st == "", "땅에 떨어져 사라짐"); g.clear_stars(); for c in g.cars.list: if c.mode == "police": c.gone = true
	g.fight.aiming = false; await wait(5)
	var P = null; for q in W.piers: if q.name == "하버 선착장": P = q
	g.state = "play"; g.me.down = 0; var v: Vector2 = P.a + P.d * (P.L + 60); var c = g.cars.make("speed", v.x, v.y, atan2(P.d.x, P.d.y), "park"); c.y = W.SEA; g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; g._enter(c); await wait(3); g._set_stars(2); g.seen = true; var near := 1e9; var n := 0; var dry := 0
	for i in 1500:
		g.hud.gas = 1.0; g.hud.steer = .25; await physics_frame; g.bust = 0; g.heat = 2.5; g.stars = 2; g.health = 100.0; n = 0
		for q in g.cars.list: if q.type == "patrol" and q.mode == "police": n += 1; near = minf(near, Vector2(q.x - g.px, q.z - g.pz).length()); dry += int(W.land(q.x, q.z) > W.SEA)
	ok(n > 0, "경찰 보트 %d척" % n); ok(near < 20, "따라붙음 %.0fm" % near); ok(dry < 20, "뭍으로 올라가지 않음 %d" % dry)
	g.hud.gas = 0; g.hud.steer = 0; c.vx = 0; c.vz = 0; var b := 0.0
	for i in 900: await physics_frame; b = maxf(b, g.bust); g.health = 100.0; if g.state == "down": break
	ok(b > .3 or g.state == "down", "멈추면 붙잡음 %.2f" % b); print(g.stars)

func hoops() -> void:
	var H = g.hoops; var flat := 0.0; var blocked := 0
	for c in W.courts:
		for a in range(-3, 4): for b in range(-2, 3): var v: Vector2 = c.at + Vector2(cos(c.yaw), -sin(c.yaw)) * a * 5.1 + Vector2(sin(c.yaw), cos(c.yaw)) * b * 4.4; flat = maxf(flat, absf(W.land(v.x, v.y) - c.y)); blocked += int(W.sdf(v.x, v.y) < 1)
	ok(flat < .05 and blocked == 0, "코트 %d곳이 평평하고 길에 닿지 않음 (%.2f)" % [W.courts.size(), flat])
	var C2: Dictionary = W.courts[3]; g.hour = 14.0; await to(C2.at); await wait(60); ok(H.ct == 3 and H.mine != null, "코트를 엶"); ok(H.npc != null, "혼자 던지는 사람: " + H.pal())
	var put := func(v: Vector2) -> void: var w: Vector3 = H.out(Vector3(v.x, 0, v.y)); g.me.x = w.x; g.me.z = w.z; g.px = w.x; g.pz = w.z
	var hit := 0; var n := 0 # 물리: 넣겠다고 정한 공은 들어가고, 빗나가게 정한 공은 안 들어간다
	for q in 60:
		var b = H._ball(Vector3(randf_range(2, 10), 2.1, randf_range(-6, 6))); g.me.x = H.out(b.at).x; g.me.z = H.out(b.at).z; H._loose(b, g.me, 1.0, q % 2 == 0, "jump"); b.who = null
		for i in 200: H._step(b, 1 / 60.0); if b.hit: break
		if q % 2 == 0: hit += int(b.hit)
		else: n += int(b.hit)
		H.balls.erase(b); b.node.queue_free()
	ok(hit >= 28 and n <= 12, "넣는 공 %d/30, 빗나가는 공이 튀어 들어감 %d/30" % [hit, n])
	put.call(Vector2(H.mine.at.x, H.mine.at.z)); await wait(3); print(H.label()); H.use(); ok(H.holding(), "공을 주움"); put.call(Vector2(7, 1)); await wait(2)
	g.hud.touches[5] = {role = "punch", start = Vector2.ZERO, pos = Vector2.ZERO}; await process_frame; g.do_punch(); ok(H.shot.size() > 0 and g.me.at <= 0, "주먹 대신 던짐"); await wait(36); g.hud.touches.erase(5); await wait(3); ok(H.shot.get("up", false), "손을 떼면 던짐 t=%.2f" % H.shot.get("t", 0)); await wait(100); ok(H.mine.t > .5 and H.shot.is_empty(), "공이 날아감")
	if H.holding(): H.use()
	put.call(H.RACK + Vector2(0, .6)); await wait(3); ok(H.label() == "3점 대결", H.label()); H.use(); var t0 := 0
	while H.mode == "three" and t0 < 9000:
		t0 += 1; if H.st < 5 and H.shot.is_empty(): put.call(H._spot(H.st)); g.mv = Vector2.ZERO
		if H.holding() and H.shot.is_empty(): g.hud.touches[5] = {role = "punch", start = Vector2.ZERO, pos = Vector2.ZERO}; await process_frame; H.act()
		if H.shot.size() and H.shot.t > .60 and not H.shot.up: g.hud.touches.erase(5); await process_frame
		await physics_frame
	ok(H.mode == "" and H.pts > 5, "3점 대결 끝: %d점, 남은 시간 %.0f, 공 %d개 남음" % [H.pts, H.clock, H.balls.size()]); g.hud.touches.clear()
	await to(C2.at + Vector2(200, 0)); await wait(60); ok(H.ct == -1 and H.balls.is_empty() and g.me.hoop.is_empty(), "멀어지면 치움")

func duel() -> void:
	var H = g.hoops; var C2: Dictionary = W.courts[3]; g.hour = 14.0; await to(C2.at); await wait(60); var put := func(v: Vector2) -> void: var w: Vector3 = H.out(Vector3(v.x, 0, v.y)); g.me.x = w.x; g.me.z = w.z; g.px = w.x; g.pz = w.z
	g.cash = 1000; await wait(20); for i in 600:
		if H.foe.is_empty(): break
		await physics_frame
	for i in 400:
		if H.npc: break
		await physics_frame
	if not H.npc: print('사람 없음 ', g.hour, ' ', g.weather.rain, ' ', g.stars); return
	put.call(H.loc(H.npc) + Vector2(1.2, 0)); await wait(2); H.use(); ok(H.mode == "duel" and H.holding(), "1대1 시작"); var t0 := 0; var both := [0, 0]; var far_ := 0.0
	while H.mode == "duel" and t0 < 12000: # 내가 단순하게 움직이며 끝까지 한다
		t0 += 1; if t0 % 1500 == 0: print("  ", t0 / 60, "초 ", H.score, " 공 ", "나" if H.holding() else "상대" if H.theirs.by else "바닥", H.theirs.at, " 나 ", H.loc(g.me), H.shot, H.theirs.t, H.theirs.only == g.me, " 상대 ", H.loc(H.npc), H._ai)
		g.health = 100.0; var me: Vector2 = H.loc(g.me); var goal := Vector2(-H.RIM, 0); var want: Vector2 = me
		if H.holding() and H.shot.is_empty():
			want = goal + (me - goal).normalized() * 8.0 if not H.clear else goal + (me - goal).normalized() * 5.0
			if H.clear and me.distance_to(goal) < 5.5: g.hud.touches[5] = {role = "punch", start = Vector2.ZERO, pos = Vector2.ZERO}; await process_frame; H.act()
		elif H.theirs.by == H.npc:
			want = goal + (H.loc(H.npc) - goal) * .7
			if t0 % 30 == 0: H.act()
		elif H.theirs.by == null and H.shot.is_empty(): want = Vector2(H.theirs.at.x, H.theirs.at.z)
		if H.shot.size() and H.shot.t > .61: g.hud.touches.erase(5)
		if H.shot.is_empty(): put.call(me.move_toward(want, .07))
		await physics_frame; far_ = maxf(far_, H.loc(H.npc).length() if H.npc else 0.0)
	ok(H.mode == "" and H.score.max() >= 11, "1대1 끝: %s, %.0f초, 돈 %d" % [H.score, t0 / 60.0, g.cash]); ok(far_ < 19, "상대가 코트를 벗어나지 않음 %.1f" % far_); g.hud.touches.clear()
	await to(C2.at + Vector2(200, 0)); await wait(60); ok(H.ct == -1 and H.balls.is_empty() and g.me.hoop.is_empty(), "멀어지면 치움")

func fish() -> void:
	var O = g.outdoors; var S = g.shops; g.hour = 14.0; var v := Vector2.ZERO; g.stars = 0
	for a in 400: # 바닷가 모래밭을 찾는다
		var p := Vector2(-348, 1186) + Vector2.from_angle(a * 2.4) * sqrt(a) * 16; if W.land(p.x, p.y) < .4 or W.land(p.x, p.y) > 1.6 or W.sdf(p.x, p.y) < 8: continue
		await to(p); if O._water().size(): v = p; break
	ok(v != Vector2.ZERO, "바닷가 %s" % v); await wait(10); ok(O.shore() == "", "낚싯대가 없으면 못 던짐")
	var b: Dictionary = S.places.filter(func(p): return p.k == "boat")[0]; S.open(b); await process_frame; S.set_tab("fish"); g.cash = 9000; var l: Array = g.outdoors.gear(S); ok(l.size() == 4 and S.items().size() >= 4, "낚시 용품 %d가지" % l.size()); l[0].f.call(); g.outdoors.gear(S)[2].f.call(); ok(O.rod() == 1 and O.bait() == 1, "낚싯대와 미끼, 남은 돈 %d" % g.cash); g.hud.close_shop()
	await to(v); await wait(20); ok(g.hud._use_name() == "낚시하기", "물가: " + g.hud._use_name()); g.hud._use(); ok(O.st == "wait" and O.pier.sea, "던짐"); var c0: int = g.cash; var got := await _catch(O, 2, 5000); await wait(260); ok(got >= 2 and g.hunt.bag().size() >= 1, "%d마리, 가방 %d" % [got, g.hunt.bag().size()]); O._end()
	var o := Vector2(-348, 1186); while W.land(o.x, o.y) > -9 and o.y < 2400: o.y += 10
	var c = g.cars.make("cabin" if load("res://scripts/cars.gd").TYPES.has("cabin") else "jet", o.x, o.y, 0.0, "park"); g.me.x = o.x; g.me.z = o.y; g.px = o.x; g.pz = o.y; g._enter(c); await wait(30); c.vx = 0; c.vz = 0; await wait(20)
	ok(g.hud._use_name() == "낚시하기", "배에서: %s 깊이 %.1f" % [g.hud._use_name(), W.land(c.x, c.z)]); g.jobs.rec["rod"] = 2; g.jobs.rec["bait"] = 2; g.jobs.rec["bait2"] = 40; g.hud._use(); ok(O.boat == c and O.pier.deep, "먼바다"); got = await _catch(O, 4, 8000); ok(got >= 3, "배에서 %d마리, 도감 %d" % [got, O.kinds()]); O._end()
	g.hud.open_menu(); g.hud.book = true; await process_frame; await process_frame; g.hud.close_menu()
	for n in load("res://scripts/fish.gd").LOOK: ok(O.FISH.any(func(f): return f[0] == n) and load("res://scripts/fish.gd").mesh(n) != null, "%s 1kg=%.0fcm" % [n, load("res://scripts/fish.gd").size(n, 1.0) * 100])
func _catch(O, want: int, most: int) -> int:
	var got := 0; var was := ""
	for q in most:
		await physics_frame; g.health = 100.0
		if O.st == "bite": O.use()
		elif O.st == "reel" and q % 12 == 0 and O.tight < .72 and O.run <= 0: O.use()
		if O.st == "show" and was != "show": got += 1; print("   ", O.fish[0], " ", O.kg)
		was = O.st; if got >= want: break
	return got

func memory() -> void:
	var F = g.folk; g.hour = 14.0; g.weather.set_kind("clear", true); var o: Vector2 = load("res://scripts/town.gd").start; await to(o); await wait(60); var n: String = F.here(); ok(n != "" and F.rank(n) == 2, "동네: " + n)
	F.deed(o, "guard", 65.0); ok(F.rank(n) == 4 and F.fame() > 60, "동네 영웅"); var p = null; for q in 600:
		for e in g.people.list: if e.kind == "ped" and e.id >= 0 and not F.mem.has(e.id): p = e
		if p: break
		await physics_frame
	ok(p != null and F.like(p) > 1.5, "처음 보는 사람도 호의 %.1f" % F.like(p)); var hi := 0
	for q in 2400:
		if hi: break
		await physics_frame; if q % 90 == 0: var l: Array = g.people.list.filter(func(e): return e.kind == "ped" and e.id >= 0 and not e.inside and e.seen <= 0); if l.size(): var w = l.pick_random(); g.me.x = w.x + 2; g.me.z = w.z; g.px = g.me.x; g.pz = g.me.z
		for e in g.people.list: if e.id >= 0 and ("자랑" in e.say or "얘기 많이" in e.say or "살기 좋" in e.say): hi += 1
	ok(hi > 0, "소문을 듣고 알은체"); F.hood[F.here()] = {l = -70.0, ev = []}; ok(F.like(p) < -1.5 or F.mem.has(p.id), "나쁜 소문"); await wait(240); F.hood = {}
	# 가게
	var S = g.shops; var d: Dictionary = g.estate.place("bar0"); g.hour = 20.0; await to(d.at + d.street); g.rooms.enter(d); await wait(3); ok(not g.rooms.hostile, "처음엔 반김"); var c = g.rooms.clerk
	S.open({id = d.id, k = "bar", name = d.name, at = Vector2(g.px, g.pz), out = d.axis}); ok(S.cost(100) == 100, "제값"); F.deed(d.at, "guard", 30.0); F.feel(c, 5.0, "treat"); ok(S.cost(100) <= 80, "단골 값 %d" % S.cost(100)); await process_frame; g.hud.close_shop(); g.rooms.start_rob(); g.rooms.leave(); await wait(2); g.clear_stars(); g.law.known = {}
	g.rooms.shut.clear(); g.rooms.enter(d); await wait(2); ok(g.rooms.hostile and g.rooms.alarm > 5, "턴 가게가 알아봄"); g.me.x = d.till.x; g.me.z = d.till.y; g.px = d.till.x; g.pz = d.till.y; await wait(2); ok(g.rooms.can() == "repay", g.rooms.can()); g.cash = 5000; g.rooms.use(); ok(not g.rooms.hostile and g.cash == 4600 and g.rooms.can() == "buy", "물어내면 다시 팔아 줌"); g.rooms.leave(); await wait(2); g.clear_stars()
	# 원한
	g.hour = 14.0; await to(o); await wait(80); var id := 40; F.mem[id] = {l = -9.0, n = 2, t = g.clock - 20, w = "", y = "hit", a = false}; ok(F.revenge(id), "앙갚음"); ok(F.gang.size() == 3, "%d명" % F.gang.size())
	var f = g.people.make("ped", g.px + 3, g.pz + 3); f.id = 55; F.mem[55] = {l = 8.0, n = 3, t = g.clock, w = "", y = "help", a = true}; F.souls[55].nerve = .9; F.souls[55].old = false; for q in F.gang: q.met = false
	var fr := false; var dmg := 0.0; for q in 1500: await physics_frame; g.health = 100.0; fr = fr or f.kind == "friend"; if q % 250 == 0: print("  친구 ", f.kind, " hp", f.hp, " down", f.down, " at", f.atk, " | ", F.gang.map(func(e): return [e.kind, int(e.hp), snappedf(Vector2(e.x - f.x, e.z - f.z).length(), .1), e.ko]))
	print("  친구가 도운 뒤 남은 사람 ", F.gang.filter(func(q): return not q.ko).size()); ok(fr, "친구가 싸움을 도움"); for q in F.gang: if not q.ko: g.fight.knock_out(q, Vector2.ZERO, g.me)
	await wait(60); ok(F.gang.is_empty(), "끝남"); await wait(60); ok(f.gone or f.ko or f.kind == "ped" and not f.ally, "친구가 제자리로")
	ok(F.like(f) > 0 and not F.sorry(f), "친구에게는 사과하지 않음"); var bad = g.people.make("ped", g.px + 2, g.pz); bad.id = 60; F.mem[60] = {l = -3.5, n = 1, t = g.clock, w = "", y = "hit", a = true}; g.law.greet(bad); ok(F.mem[60].l > -2, "사과하면 풀림 %.1f" % F.mem[60].l)
	# 초대
	F.mem = {}; for e in F.souls: if F.at(e.home).distance_to(o) < 260: id = e.id; break
	F.mem[id] = {l = 7.0, n = 3, t = g.clock, w = "", y = "help", a = true}; F.away.clear(); F.invite(id); ok(F.date.size() > 0 and g.target != null, "초대"); await to(F.date.at + Vector2(1.4, 0)); var m0: int = g.cash; await wait(90); ok(F.date.is_empty() and g.target == null, "선물 (돈 %d → %d, 방탄 %d)" % [m0, g.cash, g.fight.armor])
	F.deed(o, "bag", 25.0); var js := JSON.stringify(F.pack()); F.unpack(JSON.parse_string(js)); ok(F.hood[n].l > 20 and F.hood[n].ev[0][0] == "bag" and F.mem.has(id), "저장하고 불러오기"); g.hud.open_menu(); g.hud.folks = true; g.hud.hoods = true; await process_frame; await process_frame; g.hud.hoods = false; await process_frame; await process_frame; g.hud.close_menu()
