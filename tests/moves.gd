extends SceneTree
## 몸으로 누비기 검사: godot --headless --path . --fixed-fps 60 -s tests/moves.gd -- wall|roof|swim|cops
var g; var C; var W; var M; var bad := 0
func ok(c: bool, s: String) -> void: print("좋음 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	seed(5); var a := OS.get_cmdline_user_args(); DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); W = load("res://scripts/world.gd"); g = load("res://main.tscn").instantiate(); root.add_child(g); root.get_node("Sfx").enabled = false; g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.hud.set_process(false); M = g.moves; await wait(20)
	await call("_" + (a[0] if a.size() else "wall")); print("끝남 실패 ", bad); quit(1 if bad else 0)
func put(v: Vector2, y := -999.0) -> void: g.me.mo = {}; g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; C.stream(v.x, v.y, true); g.me.y = y if y > -900 else C.ground(v.x, v.y); g.me.air = false; g.me.vy = 0; g.me.down = 0; g.me.rag = null; g.mv = Vector2.ZERO; g.health = 100
func face(d: Vector2) -> void: g.cam_yaw = atan2(d.x, d.y); g.me.yaw = g.cam_yaw
func calm() -> void: for p in g.people.list: if p != g.me: p.gone = true
## 여러 높이의 네모를 넘고 오른다
func _wall() -> void:
	var o := Vector2(40, 60); put(o); await wait(30); var w := {}
	for e in W.edges: if e.k == "main" and e.len > 200 and (w.is_empty() or e.at(e.len / 2)[0].length() < w.d): w = {e = e, d = e.at(e.len / 2)[0].length()}
	var s: float = w.e.len / 2; var P: Vector2 = w.e.at(s)[0]; var d: Vector2 = w.e.dir(s); put(P); await wait(40); g.cars.list = g.cars.list.filter(func(c): return Vector2(c.x, c.z).distance_to(P) > 40)
	for t in [[.7, .5, "vault"], [1.1, .3, "vault"], [1.3, 1.2, "vault"], [1.0, 4.0, "climb"], [1.8, 3.0, "climb"], [2.7, 4.0, "climb"], [2.1, .2, "climb"]]:
		var y: float = C.ground(P.x + d.x * 2, P.y + d.y * 2); var c: Vector2 = P + d * (1.6 + t[1] / 2); var k = C.Col.rect(c.x, c.y, 3.0, t[1], atan2(d.x, d.y), y - 3, y + t[0]); C._add_col(k); put(P); face(d); calm(); g.hud.stick = Vector2(0, -1); await wait(8); var saw := ""; var most: float = 0.0
		for q in 200:
			if q % 6 == 0 and saw == "": g.do_jump()
			await physics_frame; if g.me.mo: saw = g.me.mo.k; most = maxf(most, g.me.y - y)
			if saw != "" and g.me.mo.is_empty(): break
		g.hud.stick = Vector2.ZERO; await wait(20); var at: Vector2 = Vector2(g.me.x, g.me.z) - P; var up: float = g.me.y - C.ground(g.me.x, g.me.z); ok(saw == t[2] and (absf(up - t[0]) < .1 if t[1] > 2 else up < .1 and at.dot(d) > 1.6 + t[1]), "높이 %.1f 두께 %.1f: %s, 지나간 거리 %.1f, 선 높이 %.2f" % [t[0], t[1], saw, at.dot(d), up])
		k.off = true
	var car = g.cars.make("sedan", P.x + d.x * 3, P.y + d.y * 3, atan2(d.y, -d.x), "park"); put(P); face(d); g.hud.stick = Vector2(0, -1); var saw2 := false
	for q in 160:
		if not saw2 and q % 5 == 0: g.do_jump()
		await physics_frame; saw2 = saw2 or not g.me.mo.is_empty()
		if saw2 and g.me.mo.is_empty(): break
	g.hud.stick = Vector2.ZERO; ok(saw2 and (Vector2(g.me.x, g.me.z) - P).dot(d) > 3.8, "차를 넘는다 %.1fm" % (Vector2(g.me.x, g.me.z) - P).dot(d)); car.gone = true
	for h in [3.0, 6.0, 9.0, 20.0]: put(P); g.state = "play"; g.me.y += h; g.me.air = true; await wait(150); print("  %.0fm에서 떨어짐: 체력 %.0f %s" % [h, g.health, g.state]); ok(g.health > 95 if h < 4 else g.health < 85 and g.state == "play" if h < 10 else g.state == "down", "떨어진 높이만큼 다친다 %.0fm" % h)
## 사다리로 옥상에 올라갔다가 내려온다
func _roof() -> void:
	put(Vector2(-200, 100)); await wait(60); var n := 0; print("  사다리 ", C.ladders.size(), "개"); ok(C.ladders.size() > 5, "둘레에 사다리가 있다")
	for l in C.ladders.duplicate():
		if n >= 6: break
		n += 1; calm(); var o: Vector2 = l.out; var f := Vector2(l.at.x, l.at.z) + o * .7; put(f, l.at.y); face(-o); await wait(3); ok(M.label() == "사다리 오르기", "단추: " + M.label()); M.use(); g.hud.stick = Vector2(0, -1); var t := 0
		while t < 1500 and (g.me.mo or g.me.y < l.y1 - 1): await physics_frame; t += 1; g.health = 100
		g.hud.stick = Vector2.ZERO; await wait(10); ok(absf(g.me.y - l.y1) < .1, "%.0fm 옥상까지 %.1f초, 높이 차이 %.2f" % [l.y1 - l.at.y, t / 60.0, g.me.y - l.y1]); var k = C.stand(g.me.x, g.me.z, g.me.y); if not k: continue
		var out := 0; for q in 900: # 옥상을 마구 뛰어도 저절로 떨어지지 않는다
			if q % 40 == 0: g.hud.stick = Vector2.from_angle(randf() * TAU)
			await physics_frame; if g.me.y < l.y1 - .5: out += 1
		ok(out == 0, "난간 안에 머문다"); g.hud.stick = Vector2.ZERO; put(l.top, l.y1); await wait(5); ok(M.label() == "사다리 내려가기", "단추: " + M.label()); M.use(); g.hud.stick = Vector2(0, 1); t = 0
		while t < 1500 and (g.me.mo or g.me.air): await physics_frame; t += 1
		g.hud.stick = Vector2.ZERO; ok(g.me.y < l.at.y + .4 and g.health > 95, "내려오기 %.1f초" % (t / 60.0))
## 해변에서 들어가 헤엄치고 잠수하고 나온다
func _swim() -> void:
	var P: Vector2 = W.keep(180, 1330); var d := Vector2.ZERO
	for q in 24: var v := Vector2.from_angle(q * TAU / 24); if W.land(P.x + v.x * 60, P.y + v.y * 60) < -4: d = v; break
	put(P); face(d); await wait(20); calm(); g.hud.stick = Vector2(0, -1); var t := 0
	while t < 3000 and not M.swims(g.me): await physics_frame; t += 1
	ok(M.swims(g.me), "걸어서 물에 들어가면 헤엄친다 %.1f초" % (t / 60.0)); var a := Vector2(g.me.x, g.me.z); await wait(300); ok(g.me.act.has("T"), "헤엄치는 몸짓"); var v := a.distance_to(Vector2(g.me.x, g.me.z)) / 5; ok(v > 1.2 and v < 2.2, "헤엄 %.1fm/s" % v); g.hud.sprint = true; await wait(300); g.hud.sprint = false
	g.hud.stick = Vector2.ZERO; g.hud.guard = true; await wait(240); ok(M.sunk() and M.air < .95, "잠수: 깊이 %.1f, 숨 %.2f" % [W.SEA - g.me.y, M.air]); g.stars = 2; g.seen = true; g.law._pursuit(.016); ok(not g.seen, "물속은 안 보인다"); g.clear_stars(); await wait(2400); ok(g.health < 100 and g.state == "play" or g.state == "down", "숨이 다하면 아프다 체력 %.0f" % g.health); g.hud.guard = false; g.health = 100
	if g.state != "play": g.state = "play"; g.me.mo = {k = "swim", t = 0.0, ph = 0.0, v = Vector2.ZERO, w = 0.0, dip = 0.0, vy = 0.0}; g.me.down = 0
	await wait(400); ok(not M.sunk() and M.air > .9, "떠오른다 숨 %.2f" % M.air); face(-d); g.hud.stick = Vector2(0, -1); t = 0
	while t < 4000 and (M.swims(g.me) or g.me.y < 0): await physics_frame; t += 1
	g.hud.stick = Vector2.ZERO; ok(g.me.mo.is_empty() and g.me.y > -.2, "뭍으로 걸어 나온다 %.1f초" % (t / 60.0))
	var n := 0
	for i in W.piers: # 부두
		if n > 2: break
		var w = i.w; var m := 1; var x: Vector2 = w.p[1] - i.d * 3; var s: Vector2 = (w.p[m] - w.p[m - 1]).normalized(); var r := Vector2(-s.y, s.x); var o: Vector2 = x + r * (w.hw + 1.6); if W.land(o.x, o.y) > -1.7: print("  얕음 ", W.land(o.x, o.y)); continue
		n += 1; put(o, W.SEA - 1.6); await wait(40); ok(M.swims(g.me), "부두 옆 물"); face(-r); g.do_jump(); await wait(200); ok(g.me.mo.is_empty() and g.me.y > .2, "부두로 올라온다 높이 %.1f (%.1f)" % [g.me.y, w.h[m]])
		put(x, w.h[m]); face(r); g.hud.stick = Vector2(0, -1); for q in 120: await physics_frame; if q % 10 == 0 and g.me.mo.is_empty(): g.do_jump()
		g.hud.stick = Vector2.ZERO; await wait(60); print("  부두에서 뛰어들기: 헤엄 ", M.swims(g.me))
	ok(n > 0, "부두 %d곳" % n); var b = null; for c in g.cars.list: if load("res://scripts/rides.gd").boat(c): b = c
	g.go_down("쓰러졌다"); await wait(300); ok(g.state == "play" and g.me.mo.is_empty() and g.me.y > 0, "쓰러지면 병원에서 깬다")
## 경찰: 담을 넘고, 사다리를 타고, 물로 따라온다
func _cops() -> void:
	put(Vector2(-200, 100)); await wait(60); calm(); await wait(5); var l = C.ladders[0]; put(l.top, l.y1); g.stars = 2; g.heat = 2; var o: Vector2 = l.out; var cs := []
	for q in 4: var p = g.people.make("cop", l.at.x + o.x * (4 + q), l.at.z + o.y * (4 + q)); p.seed = .1 + q * .25; g.people.list.append(p) if p not in g.people.list else null; cs.append(p)
	var up := 0; var lad := {}
	for q in 2400: await physics_frame; g.health = 100; g.stars = 2; g.unseen = 0; g.bust = 0; g.state = "play"; for p in cs: if p.mo.get("k", "") == "ladder": lad[p] = 1
	for p in cs: up += int(p.y > l.y1 - .5)
	ok(lad.size() > 0 and up > 0 and up < 4, "사다리를 탄 경찰 %d, 옥상까지 온 경찰 %d / 4" % [lad.size(), up])
	var P: Vector2 = W.keep(180, 1330); var d := Vector2.ZERO
	for q in 24: var v := Vector2.from_angle(q * TAU / 24); if W.land(P.x + v.x * 60, P.y + v.y * 60) < -4: d = v; break
	calm(); var far := 20.0; while W.land(P.x + d.x * far, P.y + d.y * far) > -2.5: far += 2
	print("  물가에서 ", far); put(P + d * far, W.SEA - 1.6); await wait(20); cs = []
	for q in 4: var p = g.people.make("cop", P.x + d.y * q * 2, P.y - d.x * q * 2); p.seed = .1 + q * .25; g.people.list.append(p) if p not in g.people.list else null; cs.append(p)
	var sw := {}
	for q in 1800: await physics_frame; g.health = 100; g.stars = 2; g.unseen = 0; g.bust = 0; g.state = "play"; for p in cs: if M.swims(p): sw[p] = 1
	ok(sw.size() > 0 and sw.size() < 4, "물로 들어온 경찰 %d / 4" % sw.size()); var near := 1e9; for p in cs: near = minf(near, Vector2(p.x - g.px, p.z - g.pz).length())
	print("  가장 가까운 경찰 %.1fm" % near); g.clear_stars(); await wait(1500); for p in sw: ok(p.gone or p not in g.people.list or not M.swims(p), "추격이 끝나면 뭍으로")
## 물가와 사다리 둘레에서 아무 단추나 누른다: moves.gd -- wild 씨앗
func _wild() -> void:
	var a := OS.get_cmdline_user_args(); var R := RandomNumberGenerator.new(); R.seed = int(a[1]) if a.size() > 1 else 1; var kinds := {}; var stuck := 0; var under := 0; var last := ""; var held := 0
	var spots := [Vector2(-200, 100), Vector2(180, 1330), W.piers[R.randi() % W.piers.size()].a, Vector2(R.randf_range(-600, 600), R.randf_range(-900, 900)), Vector2(-200, 100)]
	for s: Vector2 in spots:
		g.respawn(s); await wait(40)
		if C.ladders.size() and R.randf() < .7: var l = C.ladders[R.randi() % C.ladders.size()]; put(Vector2(l.at.x, l.at.z) + l.out * .8, l.at.y); M.use()
		if s == spots[1] or s == spots[2]: put(W.piers[R.randi() % W.piers.size()].w.p[1] + Vector2.from_angle(R.randf() * TAU) * 6, W.SEA - 1.5)
		if R.randf() < .5: g.stars = 2; g.heat = 2
		for q in 900:
			if q % 25 == 0: g.hud.stick = Vector2.from_angle(R.randf() * TAU) * R.randf_range(.3, 1) if R.randf() < .5 else Vector2(0, -1 if R.randf() < .8 else 1); g.hud.sprint = R.randf() < .4; g.hud.guard = R.randf() < .3; g.hud.up = R.randf() < .3; g.cam_yaw += R.randf_range(-1, 1)
			if R.randf() < .012: g.do_jump()
			if R.randf() < .01: g.toggle_car()
			if R.randf() < .02: g.do_punch()
			if R.randf() < .02: M.use() if M.label() != "" else null
			if R.randf() < .004: g.people.knock(g.me, 2, 1, 1.0)
			await physics_frame; var k: String = g.me.mo.get("k", ""); kinds[k] = kinds.get(k, 0) + 1; held = held + 1 if k == last and k in ["vault", "climb"] else 0; last = k
			if held > 240: stuck += 1
			if not is_finite(g.me.x + g.me.y + g.me.z) or g.me.y < -20: under += 1
			if k == "" and not g.car and not g.me.inside and g.state == "play" and g.me.y < C.ground(g.me.x, g.me.z, g.me.y) - .4: under += 1
			if k != "" and g.car: stuck += 1
	print("  ", kinds, " 체력 ", g.health, " ", g.state); ok(stuck == 0, "움직임에 갇히지 않는다 %d" % stuck); ok(under < 5, "땅 밑으로 안 간다 %d" % under)
