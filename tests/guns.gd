extends SceneTree
## 총격전 검사: -s tests/guns.gd -- ride|cover|squad [씨앗]
var g; var H; var C; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s)
	if not c: bad += 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.health = 100.0; H.fire = false; H.guard = false; H.stick = Vector2.ZERO; H.gas = 0.0; H.brake = 0.0
func car(t: String, x: float, z: float, yaw := 0.0):
	var c = g.cars.make(t, x, z, yaw); c.mode = "park"; c.driver = false; return c
func lot() -> Vector2: # 둘레가 트인 평지
	for q in 4000:
		var v := Vector2(randf_range(-900, 900), randf_range(-900, 900)); g.respawn(v); var y: float = C.ground(v.x, v.y); var fine := y > .3
		for a in 12:
			for r in [6.0, 14.0, 24.0]:
				if not fine: break
				var w: Vector2 = v + Vector2.from_angle(a * PI / 6) * r; fine = C.hits(w.x, w.y, 1.2, C.ground(w.x, w.y) + .6).is_empty() and absf(C.ground(w.x, w.y) - y) < .8 and not C.blocked(v.x, v.y, w.x, w.y, 1.0)
		if fine: await f(2); return v
	return Vector2.INF
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var what: String = a[0]; seed(int(a[1]) if a.size() > 1 else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.traffic_max = 0; g.ped_max = 0; g.start(); await f(3)
	var F = g.fight; F.give("pistol", 60); F.give("shotgun", 20); var o: Vector2 = await lot(); ok(o != Vector2.INF, "트인 곳 찾음"); calm(); g.respawn(o); await f(2)
	await call("_" + what, o, F); print("실패 ", bad); quit()

func _ride(o: Vector2, F) -> void:
	for t in ["sedan", "suv", "moto"]:
		if not g.cars.TYPES.has(t): print("없는 차 ", t); continue
		calm(); g.respawn(o); F.weapon = "shotgun"; F.mag.pistol = 12; var c = car(t, o.x + 2, o.y); await f(2); g._enter(c); await f(150)
		ok(g.car == c and F.weapon == "pistol" and H._pads().has("punch"), t + ": 타면 권총을 들고 쏘기 단추가 나옴")
		for e in [[0.0, "앞"], [1.6, "왼쪽"], [-1.6, "오른쪽"], [2.8, "뒤"]]:
			var y: float = c.yaw + e[0]; g.people.list.assign([g.me]); var p = g.people.make("foe", c.x + sin(y) * 13, c.z + cos(y) * 13); p.hp = 200.0; p.wait = true; p.guardian = true; p.weapon = "fist"; g.cam_yaw = y + .15; g._turn = Vector2.ZERO; F.mag.pistol = 12; var hp: float = c.hp
			H.fire = true; await f(70); H.fire = false; ok(p.hp < 200 and c.hp >= hp and g.me.aim, "%s: %s 사람을 맞힘 (%d 남음), 내 차는 멀쩡" % [t, e[1], p.hp]); await f(10)
		g.people.list.assign([g.me]); var w = car("police", c.x + 1, c.z - 15); w.mode = "police"; w.driver = true; g._set_stars(3); g.cam_yaw = atan2(w.x - c.x, w.z - c.z); g._turn = Vector2.ZERO; F.mag.pistol = 12; H.fire = true; var whp: float = w.hp; await f(20); ok(F.carlock == w or w.hp < whp, t + ": 경찰차를 겨눔"); await f(60); H.fire = false; ok(w.hp < whp, t + ": 경찰차가 맞음"); calm()
		g.respawn(o) if false else g.toggle_car(); await f(120); ok(g.car == null and F.weapon == "shotgun", t + ": 내리면 들었던 산탄총으로 돌아감")
	calm(); g.respawn(o); await f(2); var b = g.animals.make(g.animals.HORSE, o.x + 1.5, o.y, RandomNumberGenerator.new()); b.pal = 1e6
	g.saddle.mount(b); await f(90); ok(F.can_ride(), "말: 권총을 듦"); var p = g.people.make("foe", o.x + 12, o.y); p.wait = true; p.guardian = true; p.hp = 200.0; g.cam_yaw = PI / 2; F.mag.pistol = 12; H.fire = true; await f(60); H.fire = false; ok(p.hp < 200 and not b.dead and g.saddle.on == b, "말: 사람을 맞히고 말은 멀쩡")

func _cover(o: Vector2, F) -> void:
	F.weapon = "pistol"; var K = g.cover; var c = car("sedan", o.x, o.y + 1.8, PI / 2); await f(5); g.me.yaw = 0.0; g.cam_yaw = 0.0; ok(K.can(), "차 옆에서 숨기 단추가 나옴"); K.toggle(); await f(40)
	ok(not K.on.is_empty() and g.me.hid and g.me.duck > .8 and K.on.car == c, "차 뒤에 웅크림")
	var p = g.people.make("foe", o.x + .5, o.y + 14); p.weapon = "pistol"; p.wait = true; p.guardian = true; p.hp = 300.0; var y := atan2(g.px - p.x, g.pz - p.z)
	var hp: float = g.health; var chp: float = c.hp; for q in 5: F.shoot(p, y, 34, 10, g.me); await f(1)
	ok(g.health == hp and c.hp < chp, "숨으면 총알이 차에 맞음"); H.fire = true; await f(60); ok(p.hp < 300 and not g.me.hid, "내밀어 쏘아 맞힘"); F.shoot(p, y, 34, 10, g.me); ok(g.health < hp, "내밀고 있으면 맞음"); H.fire = false; await f(70); ok(g.me.hid, "놓으면 다시 숨음")
	var s0: float = K.s; H.stick = Vector2(1, 0); await f(40); ok(absf(K.s - s0) > .5, "스틱으로 차를 따라 움직임"); H.stick = Vector2(0, 1); await f(30); ok(K.on.is_empty() and not g.me.hid, "뒤로 밀면 나옴"); H.stick = Vector2.ZERO; await f(30); ok(g.me.duck < .05, "일어섬")
	F.mag.pistol = 3; F.ammo.pistol = 30; calm(); g.respawn(o); c = car("sedan", o.x, o.y + 1.8, PI / 2); await f(3); g.me.yaw = 0.0; F.weapon = "pistol"; K.toggle(); await f(190); ok(F.mag.pistol == 12, "숨어 있으면 알아서 장전")
	c.x += 1.5; await f(3); ok(K.on.is_empty(), "차가 떠나면 엄폐가 풀림")
	# 도시의 벽: 높은 벽 모서리에서 옆으로 내민다
	var high := 0; var good := 0; var low := 0; var stuck := 0
	for q in 60:
		var v := Vector2(randf_range(-700, 700), randf_range(-700, 700)); g.respawn(v); calm(); await f(1); v = Vector2(g.px, g.pz); var best := {}
		for e in K.around(v.x, v.y, g.me.y, 14.0): if K.room(K.stand(e, 0.0), g.me.y) and absf(C.ground(K.stand(e, 0).x, K.stand(e, 0).y, g.me.y) - g.me.y) < .3: best = e; break
		if best.is_empty(): continue
		var w: Vector2 = K.stand(best, 0.0) + best.n * .3; g.me.x = w.x; g.me.z = w.y; g.me.yaw = atan2(-best.n.x, -best.n.y); g.cam_yaw = g.me.yaw; F.weapon = "pistol"; F.mag.pistol = 12; F.reload = 0; await f(1); K.toggle(); await f(20)
		if K.on.is_empty(): continue
		if K.on.low: low += 1
		else: high += 1
		H.guard = true; await f(60); if K.peek > .9 or K.on.is_empty(): good += 1
		H.guard = false; await f(20); if C.solid_at(g.px, g.pz, g.me.y + .9, false): stuck += 1
		K.leave()
	print("높은 벽 ", high, " 낮은 벽 ", low, " 내밀거나 풀림 ", good); ok(high + low > 12 and good == high + low and stuck == 0, "도시의 벽에서 숨고 내밈, 벽에 끼지 않음 (%d)" % stuck)

func _squad(o: Vector2, F) -> void:
	for kind in ["foe", "cop"]:
		calm(); g.respawn(o); F.weapon = "pistol"; for e in [[-6, 13], [0, 15], [7, 12], [13, 1], [-13, 2]]: car("sedan", o.x + e[0], o.y + e[1], PI / 2 if absf(e[0]) < 10 else 0.0)
		if kind == "cop": g._set_stars(3); g.heat = 3.0
		var ps := []; for q in 4:
			var p = g.people.make(kind, o.x - 6 + q * 4, o.y + 22); p.weapon = "pistol"; p.hp = 60.0; ps.append(p)
			if kind == "cop": var c = car("police", o.x + 30, o.y + 30); c.mode = "police"; c.officer = p; p.car = c
		g.cam_yaw = 0.0; var hidn := {}; var peek := 0; var most := 0; var flank := 0; var shots := 0; var side := 0.0; var a0 := {}; var hurt := 0.0; g.health = 100.0
		for i in 2400:
			hurt += 100.0 - minf(100.0, g.health); g.health = 100.0; g.state = "play"; await physics_frame; var n := 0
			if g.me.down > 0: g.me.down = 0.0
			for p in ps:
				if p.sq.is_empty(): continue
				if p.hid: hidn[p] = true
				if p.sq.st == "peek": n += 1
				if p.sq.flank and p.sq.st == "go": flank += 1
				if p.kick > .95: shots += 1
				var an := Vector2(p.x - g.px, p.z - g.pz).angle(); if not a0.has(p): a0[p] = an
				side = maxf(side, absf(angle_difference(a0[p], an)))
				if C.solid_at(p.x, p.z, p.y + .9, false): ok(false, "%s가 벽 속에 있음" % kind)
			most = maxi(most, n); if n: peek += 1
		print(kind, " 숨은 사람 ", hidn.size(), " 내민 순간 ", peek, " 한 번에 ", most, " 돌아간 순간 ", flank, " 옆으로 ", rad_to_deg(side), " 총 ", shots, " 40초 동안 가만히 서서 다친 양 ", hurt)
		ok(hidn.size() == 4, kind + ": 넷 다 숨음"); ok(most <= 3 and peek > 200, kind + ": 번갈아 내밈"); ok(flank > 0 and side > .7, kind + ": 옆으로 돌아옴"); ok(shots > 10, kind + ": 쏨")
	calm(); g.respawn(o); var c = car("sedan", o.x + 2, o.y); await f(2); g._enter(c); await f(120); g._set_stars(3); var w = car("police", c.x + 6, c.z - 14); w.mode = "police"; w.driver = true; var hp: float = c.hp; var h0: float = g.health; for q in 900: w.x = c.x + 4; w.z = c.z - 17; w.vx = 0; w.vz = 0; await physics_frame
	print("경찰차 총에 차 ", hp - c.hp, " 몸 ", h0 - g.health); ok(c.hp < hp, "경찰차에서도 쏨")
