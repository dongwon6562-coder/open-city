extends SceneTree
## 사람들의 잔버릇과 반응. habits.gd: godot --headless --path . --fixed-fps 60 -s tests/habits.gd -- idle|drop|car|body|me|near (사진: look 폴더 장면)
var g; var H; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame; g.health = maxf(g.health, 60)
func _initialize() -> void: _run.call_deferred()
func peds(r := 60.0) -> Array: return g.people.list.filter(func(p): return p.kind == "ped" and not p.inside and Vector2(p.x - g.px, p.z - g.pz).length() < r)
func clear_() -> void: ## 둘레를 비우고 잔버릇도 멈춘다
	for p in g.people.list: if p.kind == "ped": p.gone = true
	g.ped_max = 0; var Y = root.get_node("City"); g.respawn(Vector2(36.6, 13.6)); await wait(30)
	var best := -1.0
	for q in 24: # 앞이 트인 쪽을 본다
		var f := Vector2.from_angle(q * TAU / 24); var l := 0.0
		while l < 16 and Y.hits(g.px + f.x * l, g.pz + f.y * l, .9, g.me.y + .6).is_empty(): l += 1.0
		if l > best: best = l; g.cam_yaw = atan2(f.x, f.y)
	H._scene.clear(); H._told.clear(); H._quiet = -1.0; await wait(20)
## 내 앞 d미터에 나를 보고 걷는 사람
func put(d: float, side := 0.0, yaw := 0.0) -> Object:
	var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); var v := Vector2(g.px, g.pz) + f * d + Vector2(-f.y, f.x) * side; var p = g.street.person(v, g.cam_yaw + PI + yaw); p.did = "walk"; p.hab_t = 1e9; p.kit = false; g.people._join(p); p.x = v.x; p.z = v.y; p.did = "walk"; return p
func _run() -> void:
	var a := OS.get_cmdline_user_args(); seed(5); RenderingServer.render_loop_enabled = a[0] != "look"; root.get_node("Sfx").enabled = a[0] != "idle"; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.folk.busy(); H = g.street.habits; H._r.seed = 7; g.respawn(Vector2(40, -200)); await wait(120)
	await call(a[0]); print("끝남 실패 ", bad); quit()

func idle() -> void:
	var made := {}; var n := 0; var hab := 0; var stand := 0; var most := 0.0; var odd := []
	for q in 5400:
		await physics_frame; g.health = 100
		if q == 2700: g.respawn(Vector2(0, -60))
		if q % 15: continue
		for p in peds():
			if p.duty: continue
			n += 1; if p.hab.is_empty(): continue
			hab += 1; var k: String = p.hab.k; made[k] = made.get(k, {}); made[k][p] = true; stand += int(k in H.STAND); most = maxf(most, p.hab.t)
			if p.hab.t > p.hab.d + .1 or p.duty and p.hab.t > .1 and p.act.has("held") and p.duty.get("k", "") != "eat": odd.append(k)
	var l := []; for k in made: l.append("%s %d" % [k, made[k].size()])
	ok(made.size() >= 8, "90초 동안 잔버릇 %d가지: %s" % [made.size(), ", ".join(l)]); ok(hab > n * .3 and hab < n * .85, "걷는 사람 가운데 잔버릇 %d%%, 서 있는 사람 %d%%" % [hab * 100 / maxi(1, n), stand * 100 / maxi(1, n)]); ok(odd.is_empty(), "끝날 때 끝난다 (가장 긴 %.0f초) %s" % [most, odd.slice(0, 5)])
func drop() -> void:
	await clear_(); var p = put(3.0); H.start(p, "text"); await wait(40); ok(p.act.get("held", "") == "tel", "폰을 든다"); H._r.seed = 3; var got := false
	for q in 12: # 밀치면 놓친다
		if p.hab.get("k", "") != "text": p.fright = {}; p.stop = 0; p.say_t = 0; H.start(p, "text"); p.brush = 0; await wait(10)
		if H.bumped(p, 3.0): got = true; break
	ok(got and H.drops.size() == 1 and p.say != "" and p.hab.k == "pick", "밀치면 폰을 떨어뜨리고 말한다: " + p.say); await wait(75); ok(H.drops.is_empty() or H.drops[0].on, "땅에 닿는다"); await wait(120); ok(H.drops.is_empty() and p.hab.get("k", "") != "pick", "주워서 다시 걷는다 (%s)" % p.hab.get("k", ""))
	var c = put(4.0, 1.0); H.start(c, "cup"); await wait(40); ok(c.act.get("held", "") == "cup", "커피를 든다"); g.people.scare(g.px, g.pz, 20); await wait(50); ok(H.drops.any(func(d): return d.k == "cup") and c.hab.is_empty(), "총소리에 컵을 놓치고 달아난다"); g.people.list.erase(c)
	var b = put(5.0, .5); var bin := Vector2(b.x + sin(b.yaw) * 1.5, b.z + cos(b.yaw) * 1.5); root.get_node("City").bins.append(bin); H.start(b, "cup"); b.hab.t = 15.0; await wait(90); ok(b.hab.is_empty(), "다 마신 컵을 쓰레기통에 버린다"); root.get_node("City").bins.erase(bin)
func car() -> void:
	for k in ["sport", "wreck", "horse", "fly"]:
		await clear_(); var L := []; for i in 6: L.append(put(6.0 + i, i - 2.5))
		if k == "horse": g.saddle.on = g.animals.list[0] if g.animals.list.size() else null
		var M = {sport = "sport", wreck = "sedan", fly = "chop"}.get(k, ""); var real: Callable
		if M == "": H.set_meta("x", 1)
		else:
			var c = g.cars.make(M, g.px, g.pz, g.cam_yaw); if k == "wreck": c.dmg.r = .8
			if k == "fly": c.agl = 20; c.grounded = false; c.agl = 20; c.y += 20
			g.car = c
		if k == "horse" and g.saddle.on == null: print("말 없음, 건너뜀"); continue
		await wait(8); ok(k in H.marks(), "%s: 눈에 띈다 %s" % [k, H.marks()]); H._quiet = -1.0; var said := ""; var n := 0; var film := 0
		for q in 12: # 눈에 띄는 동안 여러 번 살핀다
			H._me(); for p in L: if p.say != "" and p.say_t > 0: said = p.say
		for p in L: n += int(p.hab.get("k", "") == "see"); film += int(p.hab.get("film", false))
		ok(n > 0, "%s: 쳐다보는 사람 %d, 찍는 사람 %d, 말 '%s'" % [k, n, film, said]); g.saddle.on = null
		if g.car: var c = g.car; g.car = null; c.gone = true; g.cars.list.erase(c)
		await wait(30)
func body() -> void:
	await clear_(); var v = put(5.0); var L := []; for i in 6: L.append(put(10.0 + i * .7, i - 2.5))
	g.people.knock(v, 1, 1); v.down = 20; v.ko = true; var most := 0; var said := ""
	for q in 400:
		await physics_frame; most = maxi(most, L.filter(func(p): return p.hab.get("k", "") == "see").size()); for p in L: if p.say != "" and p.say_t > 0: said = p.say
	ok(most > 0, "쓰러진 사람 둘레에 구경꾼 %d명, '%s'" % [most, said]); await clear_(); L = []; for i in 6: L.append(put(9.0 + i, i - 2.5))
	H.note("crash", g.px, g.me.y + .6, g.pz); most = 0
	for q in 240: await physics_frame; most = maxi(most, L.filter(func(p): return p.hab.get("k", "") == "see").size())
	ok(most > 0, "사고를 쳐다보는 사람 %d명" % most)
func me() -> void:
	for k in ["wet", "hurt", "armed", "run", "coat"]:
		await clear_(); g.health = 100; g.me.soak = 0; g.fight.weapon = "fist"; g.me.speed = 0; g.me.jacket = false; g.me.bare = true
		var said := ""; var L := []; for i in 4: L.append(put(2.4 + i * .4, i * .8 - 1.2))
		if k == "wet": g.me.soak = 1.0
		if k == "hurt": g.health = 20
		if k == "armed": g.fight.weapon = "pistol"
		if k == "run": g.me.speed = 6.0
		for q in 8: await physics_frame; g.me.speed = 6.0 if k == "run" else 0.0; g.health = 20 if k == "hurt" else 100
		ok(k in H.marks(), "%s: %s" % [k, H.marks()])
		for q in 30:
			for p in L: p.aware = 0
			H._told.clear(); H._quiet = -1.0; H._me(); for p in L: if p.say != "" and p.say_t > 0: said = p.say
			if said: break
		ok(said != "", "%s: '%s'" % [k, said]); g.health = 100; g.fight.weapon = "fist"; g.me.speed = 0
func near() -> void:
	await clear_(); var c = g.cars.make("sedan", g.px, g.pz, g.cam_yaw); g.car = c; var f: Vector2 = c.fwd(); c.vx = f.x * 15; c.vz = f.y * 15; var L := []; for i in 5: L.append(put(4.0 + i * 1.5, 1.0))
	for p in L: c.x = p.x + 2.4; c.z = p.z; H._near(.016)
	ok(L.any(func(p): return p.miss > 0), "스친 차를 알아챈다 %d명" % L.filter(func(p): return p.miss > 0).size()); c.vx = 0; c.vz = 0; c.x = g.px; c.z = g.pz; var n := 0; var said := ""
	for q in 200:
		await physics_frame; n = maxi(n, L.filter(func(p): return p.hab.get("k", "") == "shout").size()); for p in L: if p.say != "" and p.say_t > 0: said = p.say
	ok(n > 0, "주먹을 흔드는 사람 %d명, '%s'" % [n, said])

## 사진: look 폴더 장면,… (walk 거리의 잔버릇, car 내 스포츠카, body 구경꾼, drop 폰을 떨어뜨린 사람)
func look() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false
	for w: String in a[2].split(","):
		await clear_(); var L := []; var ks := ["text", "call", "cup", "text", "selfie", "photo"]; var eye := 3.4; var far := 6.0
		match w:
			"walk": for i in 6: var p = put(4.6 + (i % 2) * 1.3 + i * .35, i * .95 - 2.4); p.hab_t = 0; H.start(p, ks[i]); L.append(p)
			"car":
				for i in 7: L.append(put(6.6 + (i % 2) * 1.0, i * 1.05 - 3.1))
				var c = g.cars.make("sport", g.px + sin(g.cam_yaw) * 3.4, g.pz + cos(g.cam_yaw) * 3.4, g.cam_yaw + PI / 2, "player", "#b3261e"); g.car = c; for q in 8: H._me()
			"body": var v = put(4.6); g.people.knock(v, .4, .2); v.down = 30; v.ko = true; for i in 7: L.append(put(6.8 + (i % 2) * 1.1, i * 1.1 - 3.3))
			"drop": for i in 3: var p = put(3.6, i * 1.1 - 1.1); H.start(p, ["text", "cup", "text"][i]); L.append(p)
		for q in (100 if w != "body" else 190):
			if w == "drop" and q == 50: for p in L: p.hab.t = 5; H._r.seed = 2; H.bumped(p, 3.0)
			if w == "walk": for p in L: p.go = 1.2 if p.hab.get("k", "") not in H.STAND else 0.0
			if w == "car" and g.car: g.car.vx = 0; g.car.vz = 0
			await physics_frame
			if w == "drop" and q in [62, 80]: await _snap(a[1], w + str(q), 2.2, 4.4)
		await _snap(a[1], w, 2.0, 7.0); if g.car: var c = g.car; g.car = null; g.cars.list.erase(c)
func _snap(d: String, n: String, e: float, to: float) -> void:
	g.set_physics_process(false); g.set_process(false); var f := Vector3(sin(g.cam_yaw), 0, cos(g.cam_yaw)); var o := Vector3(g.px, g.me.y + 1.55, g.pz); g.cam.global_position = o - f * (1.0 - .0 * e); g.cam.look_at(o + f * to - Vector3(0, .35, 0)); g.cam.fov = 48; g.me.hidden = true; g.people.draw(); g.street.pose(); RenderingServer.render_loop_enabled = true
	for q in 3: g.people.draw(); g.street.pose(); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(d + "/" + n + ".png"); print("찍음 ", n); RenderingServer.render_loop_enabled = false; g.me.hidden = false; g.set_physics_process(true); g.set_process(true)
