extends SceneTree
## 거리 싸움 검사: -s tests/brawl.gd -- reel|slip|shove|item|mind|bot [씨앗], look 폴더 [장면], pose 폴더
var g; var H; var C; var F; var W; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.health = 100.0; H.fire = false; H.guard = false; H.stick = Vector2.ZERO; F.weapon = "fist"; W.fly = []; W.open = 0.0; W.slip = 0.0; g.me.stag = 0; g.me.down = 0; g.me.at = 0
func lot() -> Vector2: # 둘레가 트인 평지
	for q in 4000:
		var v := Vector2(randf_range(-900, 900), randf_range(-900, 900)); g.respawn(v); var y: float = C.ground(v.x, v.y); var fine := y > .3
		for a in 12:
			for r in [4.0, 9.0]:
				if not fine: break
				var w: Vector2 = v + Vector2.from_angle(a * PI / 6) * r; fine = C.hits(w.x, w.y, 1.2, C.ground(w.x, w.y) + .6).is_empty() and absf(C.ground(w.x, w.y) - y) < .5 and not C.blocked(v.x, v.y, w.x, w.y, 1.0)
		if fine: await f(2); return v
	return Vector2.INF
func foe(d := Vector2(0, 1.3), t := "brawler", hp := 60.0):
	var p = g.people.make("foe", g.px + d.x, g.pz + d.y); p.hp = hp; p.maxhp = hp; p.met = true; p.temper = t; p.cool = 99; p.quit = true; p.long = false; p.yaw = atan2(-d.x, -d.y); g.me.yaw = atan2(d.x, d.y); g.cam_yaw = g.me.yaw; return p
func hit(p, mv: String) -> void: F.lock = p; g.me.yaw = atan2(p.x - g.me.x, p.z - g.me.z); F.start_move(g.me, mv); await f(ceili(F.MOVES[mv].h * 60) + 4)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[1]) if a.size() > 1 and a[1].is_valid_int() else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	if a[0] == "look": RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.traffic_max = 0; g.ped_max = 0; g.start(); await f(3); F = g.fight; W = g.brawl; g.hour = 11.0
	var o: Vector2 = await lot() if a[0] != "look" else Vector2(OS.get_environment("LOT").split_floats(",")[0], OS.get_environment("LOT").split_floats(",")[1]); print("자리 ", o); ok(o != Vector2.INF, "트인 곳 찾음"); calm(); await call("_" + a[0], o, a); print("실패 ", bad); quit()

func _reel(_o, _a) -> void:
	for e in [["jab", "head"], ["hook", "side"], ["body", "gut"], ["shove", "push"]]:
		calm(); var p = foe(); await f(3); await hit(p, e[0]); ok(p.reel.get("k", "") == e[1] and p.stag > 0, "%s에 맞으면 %s (%s)" % [e[0], e[1], p.reel.get("k", "")]); await f(80); ok(p.reel.is_empty() and p.stag <= 0, "다시 추스름")
	calm(); var p = foe(Vector2(0, 1.3), "brawler", 60.0); p.hp = 21; await f(3); await hit(p, "cross"); ok(p.reel.get("k", "") == "daze", "거의 쓰러질 때 비틀거림"); await hit(p, "jab"); ok(p.ko, "한 대 더 맞고 쓰러짐")
	calm(); p = foe(); await f(3); await hit(p, "upper"); ok(p.down > 0 and not p.ko, "올려치기에 넘어짐"); await f(200); ok(p.down <= 0, "다시 일어남 (%.1f)" % p.down)
	calm(); p = foe(); p.kind = "foe"; await f(3); F.start_move(p, "foe_hook"); var h0: float = g.health; await f(40); ok(g.health < h0 and g.me.reel.get("k", "") == "side", "나도 맞은 쪽으로 돌아감 (%s)" % g.me.reel.get("k", ""))

func _slip(_o, _a) -> void:
	var p = foe(); await f(3); ok(W.can_slip() and H._pads().has("jump"), "상대 앞에서 피하기"); F.start_move(p, "foe_hook"); await f(16); var h0: float = g.health; var x0 := Vector2(g.px, g.pz); g.do_jump(); await f(10); ok(W.slip_ok and not g.me.air, "치기 직전에 피함"); await f(30); ok(g.health == h0, "안 맞음"); ok(Vector2(g.px, g.pz).distance_to(x0) > .5, "물러남 %.1fm" % Vector2(g.px, g.pz).distance_to(x0)); ok(p.reel.get("k", "") == "off", "상대가 헛치고 쏠림"); ok(W.open > 0, "받아칠 틈 %.1f초" % W.open)
	F.attack(); await f(2); ok(g.me.atk == "counter", "받아치기 (%s)" % g.me.atk); var hp: float = p.hp; await f(50); ok(p.hp < hp - 25, "세게 맞음 %.0f → %.0f (거리 %.1f)" % [hp, p.hp, Vector2(p.x - g.px, p.z - g.pz).length()])
	calm(); p = foe(); await f(3); F.start_move(p, "foe_hook"); g.do_jump(); await f(60); ok(not W.slip_ok, "너무 일찍 피하면 받아칠 틈이 없음")
	calm(); p = foe(); await f(3); H.guard = true; await f(40); F.start_move(p, "foe_jab"); h0 = g.health; await f(40); ok(h0 - g.health < 3, "막으면 조금만 아픔 %.1f" % (h0 - g.health)); p.stag = 0; p.x = g.px; p.z = g.pz + 1.3; F.start_move(p, "foe_wild"); h0 = g.health; await f(70); ok(h0 - g.health > 8, "큰 주먹은 막기를 깸 %.1f (거리 %.1f, %s)" % [h0 - g.health, Vector2(p.x - g.px, p.z - g.pz).length(), p.reel]); H.guard = false
	calm(); p = foe(Vector2(0, 20)); await f(3); g.do_jump(); await f(8); ok(g.me.air, "상대가 멀면 그냥 뛰기")

func wall() -> Array: # 벽에서 1.5m 떨어진 자리와 벽 쪽
	for q in 6000:
		var v := Vector2(randf_range(-700, 700), randf_range(-700, 700)); var y: float = World.land(v.x, v.y); if y < .5: continue
		if q % 60 == 0: g.respawn(v); await f(2)
		if v.distance_to(Vector2(g.px, g.pz)) > 120: v = Vector2(g.px, g.pz) + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if not C.hits(v.x, v.y, .8, C.ground(v.x, v.y) + .6).is_empty(): continue
		for k in 8:
			var d := Vector2.from_angle(k * PI / 4); var w := v + d * 1.5; var hh: Array = C.hits(w.x, w.y, .3, C.ground(v.x, v.y) + 1.6); var b := v - d * 2.0
			if hh.size() == 1 and hh[0].size() > 3 and hh[0][3].hx > 2 and hh[0][3].hz > 2 and hh[0][3].h > y + 4 and C.hits(b.x, b.y, .6, y + .6).is_empty() and Vector2(hh[0][0], hh[0][1]).dot(-d) > .9: return [v, d]
	return []
func _shove(o: Vector2, _a) -> void:
	var p = foe(Vector2(0, 1.4)); await f(3); ok(H._pads().has("shove"), "가까우면 밀치기 단추"); var z0 := Vector2(p.x, p.z); W.shove(); await f(40); ok(z0.distance_to(Vector2(p.x, p.z)) > .7 and p.down <= 0, "밀려남 %.1fm" % z0.distance_to(Vector2(p.x, p.z)))
	calm(); p = foe(Vector2(0, 1.3)); var b = foe(Vector2(0, 2.4)); await f(3); p.x = g.px; p.z = g.pz + 1.3; b.x = g.px; b.z = g.pz + 2.5; W.shove(); await f(20); ok(p.down > 0 and b.down > 0, "뒤에 있던 사람까지 넘어짐")
	calm(); var c = g.cars.make("sedan", g.px, g.pz + 3.2, PI / 2); c.mode = "park"; c.driver = false; p = foe(Vector2(0, 1.3)); await f(3); var ch: float = c.hp; W.shove(); await f(14); ok(p.reel.get("k", "") == "wall" and c.hp < ch, "차에 부딪힘 (%s, 차 %.0f)" % [p.reel.get("k", ""), c.hp - ch])
	var w: Array = await wall(); ok(w.size() > 0, "벽 찾음"); if w.is_empty(): return
	calm(); g.respawn(w[0] - w[1] * .8); calm(); await f(3); p = foe(w[1] * 1.2); await f(3); var hp: float = p.hp; W.shove(); await f(14); ok(p.reel.get("k", "") == "wall" and p.hp < hp - 12, "벽에 부딪힘 (%s, %.0f)" % [p.reel.get("k", ""), p.hp - hp]); await f(4); ok(not C.solid_at(p.x, p.z, p.y + 1), "벽 속으로 들어가지 않음"); await f(100); await hit(p, "kick"); ok(p.hp < hp - 40 or p.ko, "벽 앞에서 차면 더 아픔 %.0f" % (p.hp - hp))

func _item(o: Vector2, _a) -> void:
	for k in W.ITEMS: # 눈뭉치는 다치게 하지 않는다(tests/snow.gd가 본다)
		if k == "snowball": continue
		calm(); W.loose = []; W.put(k, Vector3(g.px + .5, g.me.y, g.pz + .4)); await f(2); ok(H._use_name().ends_with("집기"), H._use_name()); H._use(); await f(2); ok(F.weapon == k and W.loose.is_empty(), "%s 들었음" % k)
		var n := 0; var p = foe(Vector2(0, 1.3), "brawler", 900.0)
		while F.weapon == k and n < 30: n += 1; p.down = 0; p.rag = null; p.stag = 0; p.x = g.px; p.z = g.pz + 1.3; p.air = false; F.combo_t = 0; F.attack(); await f(58)
		ok(n == W.ITEMS[k].use and F.weapon == "fist", "%d번 치고 부서짐" % n)
		calm(); W.loose = []; W.put(k, Vector3(g.px, g.me.y, g.pz + .4)); await f(2); H._use(); p = foe(Vector2(0, 7), "brawler", 200.0); await f(3); W.shove(); await f(60); ok(p.hp < 200 and F.weapon == "fist", "던져서 맞힘 %.0f" % (p.hp - 200)); ok(W.fly.is_empty(), "날아가던 것 치움 " + k)
	calm(); W.loose = []; W.put("lid", Vector3(g.px, g.me.y, g.pz + .4)); await f(2); H._use(); var p = foe(); H.guard = true; await f(40); F.start_move(p, "foe_jab"); var h0: float = g.health; await f(40); ok(g.health == h0, "뚜껑으로 막으면 안 아픔"); H.guard = false
	F.cycle(); await f(2); ok(F.weapon == "fist" and W.loose.any(func(e): return e.k == "lid"), "무기를 바꾸면 내려놓음"); H._use(); var c = g.cars.make("sedan", g.px + 2, g.pz, 0); c.mode = "park"; c.driver = false; await f(2); g._enter(c); await f(20); ok(not W.holds(), "차에 타면 내려놓음 (%s)" % F.weapon)
	await f(150); if g.car: g.toggle_car(); await f(150)
	calm(); p = foe(Vector2(0, 8), "cheap"); p.throws = 9; p.cool = 0; var h1: float = g.health; var threw := false; for q in 400: await physics_frame; threw = threw or W.fly.size() > 0; if threw and W.fly.is_empty(): break
	print("던지기 ", p.temper, " ", p.throws, " cool ", p.cool, " l ", Vector2(p.x - g.px, p.z - g.pz).length(), " 차 ", g.car, " at ", p.at, " ", p.weapon, " ", p.ko, " me ", g.state, " ", g.me.via, " 막힘 ", C.blocked(p.x, p.z, g.px, g.pz, 1.3, p.y, g.me.y))
	ok(threw, "상대가 병을 던짐"); ok(g.health < h1, "맞으면 아픔 %.0f" % (g.health - h1))
	var got := {}; var nb := 0
	for q in 14: g.respawn(Vector2(randf_range(-600, 600), randf_range(-600, 600))); calm(); await f(50); nb += C.bins.size(); for e in W.loose: got[e.k] = got.get(e.k, 0) + 1
	ok(got.size() >= 4, "거리의 물건 %s, 쓰레기통 %d" % [got, nb]); var sunk: int = W.loose.filter(func(e): return C.solid_at(e.at.x, e.at.z, e.at.y + .3)).size(); ok(sunk == 0, "벽에 파묻힌 것 %d" % sunk)
	var rm := {}
	for r in g.rooms.list: if r.k in ["bar", "cafe", "diner"] and not rm.has(r.k): calm(); g.respawn(r.at); await f(2); g.rooms.enter(r); await f(50); rm[r.k] = W.loose.filter(func(e): return e.key and (e.key as String).begins_with("r")).size(); g.rooms.leave(true); await f(2)
	ok(rm.values().any(func(n): return n > 0), "가게 안의 물건 %s" % rm)

func _mind(o: Vector2, _a) -> void:
	var T := {}; for q in 300: var p = g.people.make("foe", g.px + 30, g.pz); W.temper(p); T[p.temper] = T.get(p.temper, 0) + 1
	ok(T.size() == 4, "성격 %s" % T); calm()
	var p = foe(Vector2(0, 1.4), "boxer", 900.0); p.cool = 99; var bl := 0; var N := 40; for q in N: p.x = g.px; p.z = g.pz + 1.4; p.stag = 0; p.down = 0; p.rag = null; p.guard = false; p.guard_t = -1; F.combo_t = 0; F.attack(); var h0: float = p.hp; await f(30); bl += int(h0 - p.hp < 3)
	ok(bl > 3 and bl < 36, "권투하는 사람은 가끔 막음 %d/%d" % [bl, N]); p.guard = true; p.guard_t = 9; p.stag = 0; await hit(p, "shove"); ok(not p.guard, "밀치면 막기가 풀림")
	calm(); var fs := []; for q in 4: var b = foe(Vector2(q * .6 - 1, 4.0)); b.cool = 5; fs.append(b)
	await f(280); var an := []; for b in fs: an.append(atan2(b.x - g.px, b.z - g.pz))
	an.sort(); var gap := 0.0; for i in 4: gap = maxf(gap, fposmod(an[(i + 1) % 4] - an[i], TAU)); ok(gap < 4.4, "둘러쌈: 가장 큰 빈틈 %.0f도" % rad_to_deg(gap))
	var quit_ := 0; for q in 30: calm(); p = foe(Vector2(0, 2), "cheap"); p.quit = false; p.hp = 15; await f(4); if p.kind == "ped": quit_ += 1; if quit_ == 1: await f(120); ok(p.down <= 0 and Vector2(p.x - g.px, p.z - g.pz).length() > 5, "겁먹고 달아남 %.0fm" % Vector2(p.x - g.px, p.z - g.pz).length())
	ok(quit_ > 8 and quit_ < 30, "겁 많은 사람이 그만둠 %d/30" % quit_)

## 봇이 단추만 눌러 싸운다: 이기는 비율과 걸리는 시간
func _bot(o: Vector2, _a) -> void:
	for style in ["누르기만", "피하기도"]:
		var win := 0; var tt := 0.0; var hp := 0.0; var R := 8; var quits := 0; var slips := 0; var swings := 0
		for r in R:
			calm(); g.respawn(o); calm(); W.loose = []; g.state = "play"; await f(3); var fs: Array = F.spawn(o + Vector2(0, 6), 3, {w = ["fist", "fist", "bat"], hp = 46.0}); var t := 0
			while t < 60 * 60 and g.state == "play" and fs.any(func(q): return not q.ko):
				t += 1; await physics_frame; for q in fs: if q.at > 0 and q.struck and not q.get_meta("c", false): q.set_meta("c", true); swings += 1
				for q in fs: if q.at <= 0: q.set_meta("c", false)
				var near: Array = F.near_foes(30).filter(func(q): return q.down <= .8); if near.is_empty(): H.stick = Vector2.ZERO; continue
				near.sort_custom(func(u, v): return Vector2(u.x - g.px, u.z - g.pz).length() < Vector2(v.x - g.px, v.z - g.pz).length()); var n = near[0]; var l := Vector2(n.x - g.px, n.z - g.pz).length(); g.cam_yaw = lerp_angle(g.cam_yaw, atan2(n.x - g.px, n.z - g.pz), .1); H.stick = Vector2(0, -1) if l > 1.7 else Vector2.ZERO
				var th = W.threat(); if style == "피하기도" and th != null and th.at > 0 and F.MOVES[th.atk].h - (th.ad - th.at) < .25 and W.slip <= 0: H.stick = Vector2.ZERO; g.do_jump(); slips += int(W.slip_ok); continue
				if l < 1.9 and t % 11 == 0: F.attack()
				if style == "피하기도" and l < 1.6 and t % 140 == 0: W.shove()
			if g.state == "play" and fs.all(func(q): return q.ko): win += 1; tt += t / 60.0; hp += g.health; quits += fs.filter(func(q): return q.kind == "ped").size()
		print("%s: %d/%d 이김, 평균 %.0f초, 남은 체력 %.0f, 달아난 사람 %d, 제때 피함 %d, 상대가 끝까지 친 것 %d" % [style, win, R, tt / maxf(win, 1), hp / maxf(win, 1), quits, slips, swings]); if style == "피하기도": ok(win >= R / 2, "피하면 셋을 이길 만함")

func snap(d: String, n: String) -> void: ## 멈춰 세우고 찍는다. 기다리는 동안은 그리지 않아서 빠르다
	g.set_physics_process(false); g.cam.attributes = null; H.queue_redraw(); RenderingServer.render_loop_enabled = true; for q in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(d + "/" + n + ".png"); RenderingServer.render_loop_enabled = false; g.set_physics_process(true)
## 장면 사진
func _look(o: Vector2, a) -> void:
	var d: String = a[1]; DirAccess.make_dir_recursive_absolute(d); g.hour = 15.0; g.weather.cloud = 0.1; g.cam_pitch = .06
	for e in [["jab", 1.2], ["hook", 1.2], ["body", 1.2], ["upper", 1.2], ["shove", 1.2], ["slip", 1.2], ["wall", 1.2], ["item", 1.2], ["throw", 5.0], ["ring", 2.0]]:
		if a.size() > 2 and not (e[0] in a[2].split(",")): continue
		calm(); g.respawn(o); calm(); await f(30); var p = foe(Vector2(0, e[1])); p.top = Color("#5a2a2c"); await f(6); g.cam_yaw = g.me.yaw + 1.25; g.cam_free = 9; await f(20); p.x = g.px; p.z = g.pz + e[1]
		match e[0]:
			"slip": F.start_move(p, "foe_hook"); await f(20); g.do_jump(); await f(9)
			"wall":
				var w: Array = await wall(); g.respawn(w[0] - w[1] * .8); calm(); await f(20); p = foe(w[1] * 1.2); g.cam_yaw = g.me.yaw + 1.2; await f(20); W.shove(); await f(int(OS.get_environment("LATE")) if OS.has_environment("LATE") else 9)
			"item", "throw": W.put("chair" if e[0] == "item" else "bottle", Vector3(g.px, g.me.y, g.pz + .3)); await f(2); W.use(); await f(4); F.lock = p; (F.attack() if e[0] == "item" else W.shove()); await f(18 if e[0] == "item" else 16)
			"ring":
				for q in 3: foe(Vector2(q * 1.5 - 1.5, 3)).cool = randf_range(.3, 1.5)
				W.put("lid", Vector3(g.px + 1, g.me.y, g.pz - 1)); W.put("chair", Vector3(g.px - 1.4, g.me.y, g.pz + .5)); W.put("plank", Vector3(g.px - 1.2, g.me.y, g.pz - 1)); W.put("bottle", Vector3(g.px + 1.4, g.me.y, g.pz + .5)); g.cam_pitch = .3; H.guard = true; await f(150)
			_: await hit(p, e[0])
		await snap(d, e[0]); print(e[0], " ", Time.get_ticks_msec())
