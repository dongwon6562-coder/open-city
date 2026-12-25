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
	for k in ["estate", "chase"]: if a.is_empty() or k in a: await call(k)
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
		var u: Dictionary = E.place(k); await to(u.at); S.open(u if u.k != "gem" else {id = k, k = "gem", name = u.name, at = u.at, out = u.out}); await process_frame; S.set_tab("own"); ok(S.items().size() == 1 and S.items()[0].p > 0, "%s 인수 $%d" % [u.name, S.items()[0].p]); await process_frame; g.hud.close_shop()
	S.wipe(); ok(E.mine.is_empty(), "처음부터")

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
