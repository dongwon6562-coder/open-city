extends SceneTree
## 운전 검사: -s tests/drive.gd. 차마다 가속, 제동, 코너 미끄러짐과 찌그러짐, 경찰 길막이를 본다
var g; var bad := 0
func _initialize() -> void: _run.call_deferred()
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.hud.set_process(false); g.auto_quality = false; g.start(); g.set_physics_process(false); var K = g.cars; var C = root.get_node("City"); g.weather.set_kind("clear", true); K.list.clear(); g.people.list.assign([g.me]); var res := {}; var W = load("res://scripts/world.gd"); var R: Array = W.sites.runway; var X: float = R[0]; var Z: float = R[1]; C.stream(X, Z, true)
	for t in g.cars.TYPES.keys().filter(func(k): return not g.cars.TYPES[k].has("cls")):
		var c = K.make(t, X, Z + 240, PI, "player"); K.list.assign([c]); var dt := 1 / 60.0; var tm := 0.0; var gears := {}
		var top: float = minf(25.0, K.TYPES[t].max * .9) # 버스는 90km/h까지 못 낸다
		while c.speed() < top and tm < 20: c.thr = 1; K.step(c, dt); tm += dt; gears[c.gear] = 1; c.x = X; if c.z < Z - 230: c.z += 440
		var z0: float = c.z; var bt := 0.0; c.vx = 0; c.vz = -25; c.z = Z + 100
		z0 = c.z; while c.speed() > .5 and bt < 9: c.thr = 0; c.brake = 1; K.step(c, dt); bt += dt
		var stop: float = absf(c.z - z0); c.brake = 0; c.yaw = PI; c.w = 0; c.vx = 0; c.vz = -20; var slip := 0.0; var roll := 0.0
		c.x = X; c.z = Z # 넓은 부두에서 돌기
		for q in 70: c.thr = .6; c.st = 1; K.step(c, dt); var f: Vector2 = c.fwd(); slip = maxf(slip, absf(c.vx * -f.y + c.vz * f.x)); roll = maxf(roll, absf(c.roll))
		res[t] = [tm, stop, slip, roll]; print("%-7s 0-90km/h %.1f초  제동 %.0fm  옆으로 %.1fm/s  기울기 %.3f  기어 %d개" % [t, tm, stop, slip, roll, gears.size()])
		ok(tm < ({bus = 14, armor = 17}.get(t, 9)) and stop < 28 and gears.size() >= 3, t + " 달리고 멈추기")
	ok(res.sport[0] < res.van[0] and res.van[3] > res.sport[3] * 1.4, "스포츠카는 빠르고 밴은 더 출렁인다")
	var a = K.make("van", X, Z, 0, "player"); var b = K.make("hatch", X, Z + 5.2, 0, "player"); K.list.assign([a, b]); a.vz = 18
	for q in 20: for c in [a, b]: K.step(c, 1 / 60.0)
	K.collide_pairs(); a.z = b.z - 4.4; a.vz = 18; b.vz = 0; a.hit_t = 0; b.hit_t = 0; K.collide_pairs(); ok(a.dmg.r > .1 and b.dmg.g > .1, "들이받으면 앞과 뒤가 찌그러짐"); a.fix(); ok(a.dmg.r == 0, "수리하면 펴짐")
	# 길막이
	var e = null
	for q in W.edges: if q.k == "main" and q.len > 150 and absf(q.at(q.len / 2)[0].x) < 300 and absf(q.at(q.len / 2)[0].y) < 500 and (e == null or q.len > e.len): e = q
	var S: Vector2 = e.at(20)[0]; g.set_physics_process(true); K.list.clear(); g.respawn(S); var m = K.make("sport", S.x, S.y, 0, "park"); m.lock = false; g.me.x = m.x + 2; g.me.z = m.z; g.px = g.me.x; g.pz = g.me.z; g.toggle_car(); K._block_t = 0; var made := false; g._set_stars(4); var roles := {}; var at := 20.0
	for q in 1500:
		if g.car: at = 20 + fmod(q / 3.0, e.len - 40); var v = e.at(at); m.x = v[0].x; m.z = v[0].y; m.y = C.ground(m.x, m.z); m.vx = v[1].x * 20; m.vz = v[1].y * 20; m.yaw = atan2(v[1].x, v[1].y); m.hp = 999; g.health = 100
		g.stars = 4; g.unseen = 0; g.seen = true; await physics_frame
		for c in K.list: if c.mode == "police": roles[c.role % 3] = 1; if c.hold > 0: made = true
	ok(made, "경찰이 길을 막음"); ok(roles.size() == 3, "경찰마다 역할이 다름"); print("실패 ", bad); quit(bad)
