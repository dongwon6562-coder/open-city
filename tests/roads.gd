extends SceneTree
## 넓은 도시 달리기 검사: godot --headless --path . --fixed-fps 60 -s tests/roads.gd -- drive|hw|race|traffic|sights|doors|chase [씨앗]
var g; var bad := 0; var C; var W; const DT := 1 / 60.0
func ok(c: bool, s: String) -> void:
	print("  ", "좋음 " if c else "실패 ", s)
	if not c: bad += 1
func frames(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func only() -> void: for c in g.cars.list.duplicate(): if c != g.car: g.cars.list.erase(c)
func pl(type: String, x: float, z: float, yaw: float, y := -999.0) -> void:
	if g.car: g.car.mode = "park"; g.car = null
	g.me.x = x; g.me.z = z; g.px = x; g.pz = z; C.stream(x, z, true); var c = g.cars.make(type, x, z, yaw, "park", "", y); g.me.y = c.y; g.enter_t = -1; g.car = c; c.mode = "player"; c.driver = true; g.me.hidden = true; c.own = 0
## 길 e의 s 자리에 놓고 차의 운전 두뇌로 달린다
func put(type: String, e, s: float, dr: float) -> void:
	var l = g.cars.lane_at(e, dr, s if dr > 0 else e.len - s, e.lane() if e.k != "hw" else 6.1); pl(type, l[0].x, l[0].y, atan2(l[1].x, l[1].y), e.y_at(s) + .3); only(); g.car.e = e; g.car.s = s; g.car.dr = dr; g.cars._pick_next(g.car)
func where() -> String: return "%s (%.0f, %.0f)" % [C.place_name(g.car.x, g.car.z, g.car.y), g.car.x, g.car.z]
## n초 달리며 재기 [달린 거리, 길을 벗어난 시간, 멈춘 시간, 다친 정도, 지난 길 종류]
func cruise(sec: float, flee := false) -> Array:
	var c = g.car; var dist := 0.0; var off := 0.0; var still := 0.0; var hp: float = c.hp; var kinds := {}; var n := 0; var worst := 0.0; var at := ""
	while n < sec * 60:
		c.mode = "flee" if flee else "traffic"; g.cars.drive_lane(c, DT); g.cars.step(c, DT); g.px = c.x; g.pz = c.z; dist += absf(c.speed()) * DT; n += 1; kinds[c.e.k] = 1
		if c.gone: break
		var d: float = W.sdf(c.x, c.z) if W.on_way(c.x, c.z, c.y).is_empty() else -1.0
		if d > .6: off += DT; if d > worst: worst = d; at = where()
		if absf(c.speed()) < .3: still += DT
		if n % 30 == 0: C.stream(g.px, g.pz, true); C.update_signals(.5)
		if n % 200 == 0: await physics_frame
	c.mode = "player"; return [dist, off, still, (hp - c.hp) / c.spec.hp * 100, kinds.keys(), worst, at, n / 60.0]
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var m: String = a[0]; seed(int(a[1]) if a.size() > 1 else 5); C = root.get_node("City"); W = load("res://scripts/world.gd"); g.auto_quality = false; await frames(3); g.start(); g.hud.visible = false; var J = load("res://scripts/jobs.gd")
	if a.has("rain"): g.weather.set_kind("rain", true); g.weather.wet = 1.0
	match m:
		"drive", "flee": # 아무 길에서나 시작해서 달리기
			g.set_physics_process(false)
			for q in 8:
				var e = W.edges.pick_random()
				while e.k in ["ramp", "hw"] or e.len < 60 or maxf(absf(e.at(e.len / 2)[0].x), absf(e.at(e.len / 2)[0].y)) > 1440: e = W.edges.pick_random()
				put(["sedan", "truck", "sport", "van"][q % 4], e, e.len / 2, 1.0 if q % 2 else -1.0); var from := where(); var r: Array = await cruise(70, m == "flee")
				ok(r[0] > 200 and r[1] < 1.5 and r[2] < 30 and r[3] < 8, "%s → %s: %.0fm, 길 밖 %.1f초(가장 멀리 %.1fm %s), 멈춤 %.0f초, 부서짐 %.0f%%, %s" % [from, where(), r[0], r[1], r[5], r[6], r[2], r[3], r[4]])
		"hw": # 고속도로와 나들목 모두
			g.set_physics_process(false); var n := 0; var c := -1
			for e in W.edges:
				if e.k not in ["ramp", "hw"]: continue
				c += 1; if c % 4 != (int(a[1]) if a.size() > 1 else 0): continue
				if W.adj[e.b].size() < 2 or e.len < 30: continue
				n += 1; put("sedan", e, minf(8, e.len * .3) if e.k == "ramp" else maxf(5, e.len - 90), 1.0); var y0: float = g.car.y; var first = e; var sec := 0.0; var bad0 := 0.0; var hp := 0.0
				while sec < 45 and g.car.e == first and not g.car.gone: var r: Array = await cruise(1); sec += 1; bad0 += r[1]; hp += r[3]
				var r2: Array = await cruise(5); ok(sec < 45 and bad0 + r2[1] < .8 and hp + r2[3] < 4, "%s %d %s: %d초, 높이 %.1f → %.1f, 길 밖 %.1f, 부서짐 %.0f%%, 다음 %s" % [e.k, e.i, where(), sec, y0, g.car.y, bad0 + r2[1], hp + r2[3], g.car.e.k])
			print("  %d개 확인" % n)
		"race": # 레이스 길 모양
			for k in J.TRACKS:
				var l: PackedVector2Array = J.course(k); var turn := 0.0; var off := 0.0; var at := Vector2.ZERO
				for i in range(2, l.size() - 2):
					var t := absf((l[i] - l[i - 2]).angle_to(l[i + 2] - l[i])); if t > turn: turn = t; at = l[i]
					if W.on_way(l[i].x, l[i].y, 90).is_empty(): off = maxf(off, W.sdf(l[i].x, l[i].y) if not J.TRACKS[k].has("ring") else float(W.land(l[i].x, l[i].y) < 1 or W.wild(l[i].x, l[i].y, 2) < 100))
				ok(turn < 2.2 and off <= 0 and l.size() > 80, "%s %.0fm 가장 급한 굽이 %.0f도 %s 길 밖 %.1f" % [k, l.size() * 8, rad_to_deg(turn), at, off])
		"traffic": # 여러 동네에서 차와 사람이 잘 다니나
			var hw = null
			for w in W.ways: if w.k == "hw" and (hw == null or w.length() > hw.length()): hw = w
			var T := [["고속도로", hw.at(hw.length() / 2)[0], hw.at(hw.length() / 2)[2]], ["다운타운", Vector2(90, 330), -999.0], ["교외", Vector2(-1050, -900), -999.0], ["벨포드", Vector2(280, -330), -999.0], ["코랄 비치", Vector2(150, 1160), -999.0], ["린던", Vector2(800, -420), -999.0]]; var pick := int(a[1]) if a.size() > 1 else 0
			for t in [T[pick], T[pick + 3]]:
				var at: Vector2 = t[1]; if t[2] < -900: var nr = W.near(at.x, at.y); var nd: Vector2 = nr.e.dir(nr.s); at = Vector2(nr.x, nr.z) + Vector2(-nd.y, nd.x) * (nr.e.w + 2)
				g.car = null; g.cars.list.clear(); g.people.list.assign([g.me]); g.me.x = at.x; g.me.z = at.y; g.px = at.x; g.pz = at.y; g.me.hidden = false; g.me.y = C.ground(at.x, at.y, t[2]); C.stream(at.x, at.y, true); g.shops.max_hp = 1e9; g.health = 1e9; var mx := {}; var still := 0; var tot := 0; var fell := 0; var peds := 0; var off := 0; var road := 0; var pn := 0; var stuck := 0
				for f in 60 * 40:
					await physics_frame
					if f % 30: continue
					g.clear_stars(); g.health = 1e9; var k := {}
					for c in g.cars.list:
						k[c.mode] = k.get(c.mode, 0) + 1; mx[c.mode] = maxi(mx.get(c.mode, 0), k[c.mode])
						if c.mode == "traffic":
							tot += 1; still += 1 if absf(c.speed()) < .3 else 0
							if W.on_way(c.x, c.z, c.y).is_empty(): if c.y < .2: fell += 1
							if W.on_way(c.x, c.z, c.y).is_empty() and W.sdf(c.x, c.z) > .8: off += 1
					var pp: Array = g.people.list.filter(func(p): return p.kind == "ped" and not p.duty.has("bus")); peds = maxi(peds, pp.size())
					for p in pp: pn += 1; road += 1 if W.on_way(p.x, p.z, p.y).is_empty() and W.sdf(p.x, p.z) < -.5 else 0; stuck += 1 if p.sv < .2 else 0
				ok(tot > 0 and fell == 0 and off <= tot * .02 and still < tot * .45 and (peds > 5 or t[2] > 5) and road <= pn * .2, "%s: 차 %s, 멈춰 있던 비율 %d%%, 떨어진 차 %d, 길 밖 %d/%d, 사람 %d, 차도 위 %d%%, 부서진 차 %d, 내 높이 %.1f" % [t[0], mx, still * 100 / maxi(1, tot), fell, off, tot, peds, road * 100 / maxi(1, pn), g.cars.list.filter(func(c): return c.dead).size(), g.me.y])
		"sights": # 볼거리, 놀이기구, 지도에서 목적지 찍기
			for i in g.sights.list.size():
				var e = g.sights.list[i]; g.respawn(e[1]); g.me.x = e[1].x; g.me.z = e[1].y; g.px = e[1].x; g.pz = e[1].y; C.stream(g.px, g.pz, true); g.me.y = C.ground(e[1].x, e[1].y, e[3] + 3 if e[3] > -90 else -999.0); await frames(25) # respawn은 물과 다리를 피하므로 그 자리로 다시 옮긴다
				ok(g.sights.seen(i) and Vector2(g.px, g.pz).distance_to(e[1]) < 9, "%s (%s) 밀려난 거리 %.1f 높이 %.1f" % [e[0], C.place_name(g.px, g.pz, g.me.y), Vector2(g.px, g.pz).distance_to(e[1]), g.me.y])
			for k in g.sights.RIDES:
				var d: Vector2 = g.sights.door(k); g.respawn(d); g.cash = 100; await frames(30); g.hud._use(); await frames(3); var top := 0.0; var was = g.cam.position; var mv := 0.0
				for f in 60 * 20: await physics_frame; top = maxf(top, g.cam.position.y); mv = maxf(mv, g.cam.position.distance_to(was)); was = g.cam.position
				var on: bool = g.sights.ride.size() > 0; g.hud._use(); await frames(10); ok(on and g.cash < 100 and top > 9 and mv < 3 and not g.me.hidden and Vector2(g.px, g.pz).distance_to(d) < 3, "%s 가장 높은 곳 %.0fm, 한 번에 움직인 거리 %.2f" % [k, top, mv])
			g.hud.mr = Rect2(20, 20, 600, 600); g.hud.mc = Vector2.ZERO; g.hud.mz = 1.0; g.respawn(Vector2(20, 40)); await frames(5); g.hud.map_tap(Vector2(500, 200)); await frames(70)
			var L := 0.0; for q in g.gps.size() - 1: L += g.gps[q].distance_to(g.gps[q + 1])
			ok(g.way_pt != null and g.gps.size() > 3, "지도에서 찍은 목적지 %s, 길 %.0fm 점 %d개" % [g.way_pt, L, g.gps.size()]); ok(g.sights._cam.size() >= 5, "과속 카메라 %d개" % g.sights._cam.size())
		"doors": # 가게와 수리점 자리
			for p in g.rooms.list + g.shops.places:
				if p.get("k", "") == "boat": continue # 부두 위에 있다
				C.stream(p.at.x, p.at.y, true); var y: float = C.ground(p.at.x, p.at.y); var cb: Array = load("res://scripts/town.gd").curb(p.at); var far: float = cb[0].distance_to(p.at)
				ok(C.hits(p.at.x, p.at.y, .3, y + .5).is_empty() and far < 22 and y > .5 and p.at.distance_to(p.get("near", p.at)) < 520 and (p.get("kinds", [""])[0] == "fact" or range(1, 15).any(func(q): return C.solid_at(p.at.x - (p.get("street", p.out)).x * q, p.at.y - (p.get("street", p.out)).y * q, y + 1.5))), "%s (%s) 높이 %.1f, 길까지 %.0fm, 바라던 곳에서 %.0fm, 막는 것 %s" % [p.name, W.place_name(p.at.x, p.at.y), y, far, p.at.distance_to(p.get("near", p.at)), C.hits(p.at.x, p.at.y, .3, y + .5).size()])
			var T = load("res://scripts/town.gd")
			for q in T.garages + [T.start, T.fence, T.hospital, T.police]: C.stream(q.x, q.y, true); ok((W.sdf(q.x, q.y) < 0) == (q in T.garages + [T.fence]) and C.hits(q.x, q.y, .9, W.land(q.x, q.y) + .5).is_empty(), "길가 자리 %s %s" % [q, W.place_name(q.x, q.y)])
		"chase": # 쫓기기: 인자 0은 시내, 1은 고속도로
			var up: bool = a.size() > 1 and a[1] == "1"; var e = null
			for q in W.edges: if q.k == ("hw" if up else "main") and q.len > 200 and (e == null or q.at(q.len / 2)[0].length() < e.at(e.len / 2)[0].length()): e = q
			put("sport", e, 60, 1.0); g.shops.max_hp = 1e9; g.health = 1e9; g.crime(4.0, "car"); var near := 1e9; var cops := 0; var lost := 0; var nn := 0; var gone := 0
			for f in 60 * 45:
				g.stars = maxi(g.stars, 3); g.car.hp = g.car.spec.hp; var c = g.car; c.mode = "flee"; g.cars.drive_lane(c, DT); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake; await physics_frame
				if g.state != "play": break
				var k := 0
				for o in g.cars.list:
					if o.mode != "police" or o.dead: continue
					var d := Vector2(o.x - g.px, o.z - g.pz).length(); if d < 80: k += 1; near = minf(near, d)
					if W.on_way(o.x, o.z, o.y).is_empty() and W.sdf(o.x, o.z) > 6: lost += 1
				cops = maxi(cops, k); nn += 1 if k else 0
			ok(cops > 0 and near < 25 and nn > 600, "가까운 경찰 최대 %d대, 가장 가까이 %.0fm, 쫓긴 시간 %d초, 경찰이 길 밖에 있던 시간 %.0f초, 상태 %s" % [cops, near, nn / 60, lost / 60.0, g.state])
	print("실패 ", bad); quit()
