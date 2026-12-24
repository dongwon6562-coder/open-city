extends SceneTree
## 넓은 도시 달리기 검사: godot --headless --path . --fixed-fps 60 -s tests/roads.gd -- cross|loop|traffic|chase
var g; var bad := 0; var C; var W; const DT := 1 / 60.0
func ok(c: bool, s: String) -> void:
	print("  ", "좋음 " if c else "실패 ", s)
	if not c: bad += 1
func frames(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func only() -> void: for c in g.cars.list.duplicate(): if c != g.car: g.cars.list.erase(c)
func pl(type: String, x: float, z: float, yaw: float, y := .5) -> void:
	if g.car: g.car.mode = "park"; g.car = null
	g.me.x = x; g.me.z = z; g.px = x; g.pz = z; C.stream(x, z, true); var c = g.cars.make(type, x, z, yaw, "park", "", y); g.me.y = c.y; g.enter_t = -1; g.car = c; c.mode = "player"; c.driver = true; g.me.hidden = true; c.own = 0
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var m: String = a[0]; seed(int(a[1]) if a.size() > 1 else 5); C = root.get_node("City"); W = load("res://scripts/world.gd"); g.auto_quality = false; await frames(3); g.start(); g.hud.visible = false
	match m:
		"cross": # 다리를 건너 섬마다 다녀오기
			g.set_physics_process(false)
			for t in [[Vector2(-20, -16), Vector2(-1000, 90)], [Vector2(-700, -170), Vector2(100, -900)], [Vector2(100, -900), Vector2(900, 0)], [Vector2(900, 0), Vector2(100, 900)]]:
				var path = W.route(t[0].x, t[0].y, t[1].x, t[1].y); var nd: Array[Vector2i] = []
				for v in path: # 길에서 교차로만 뽑는다
					var k := Vector2i(roundi((v.x + 336) / 84), roundi((v.y + 336) / 84))
					if absf(W.road(k.x) - v.x) < 1 and absf(W.road(k.y) - v.y) < 1 and (nd.is_empty() or nd[-1] != k): nd.append(k)
				var A := Vector2(W.road(nd[0].x), W.road(nd[0].y)); var B := Vector2(W.road(nd[1].x), W.road(nd[1].y)); var d := (B - A).normalized(); pl("sedan", A.x + d.x * 14 - d.y * 3.4, A.y + d.y * 14 + d.x * 3.4, atan2(d.x, d.y)); only(); var c = g.car; c.mode = "flee"; c.a = nd[0]; c.b = nd[1]; c.nxt = nd[2]; var q := 1; var top := 0.0; var lo := 9.0; var n := 0
				while n < 60 * 200 and q < nd.size() - 2:
					g.cars.drive_lane(c, DT); g.cars.step(c, DT); g.px = c.x; g.pz = c.z; top = maxf(top, c.y); lo = minf(lo, c.y); n += 1
					if c.b != nd[q]: q += 1; if c.b == nd[q] and q + 1 < nd.size(): c.nxt = nd[q + 1]
					if n % 20 == 0: C.stream(g.px, g.pz, true); await physics_frame
				ok(q >= nd.size() - 2 and top > 7, "%s → %s: 교차로 %d/%d, %.0f초, 가장 높은 곳 %.1fm, 가장 낮은 곳 %.2f, 차 %.0f%%, 자리 %s" % [W.place_name(t[0].x, t[0].y), W.place_name(t[1].x, t[1].y), q, nd.size(), n / 60.0, top, lo, c.hp / c.spec.hp * 100, Vector2(c.x, c.z)])
		"loop": # 고속도로 한 바퀴와 모든 나들목
			var L = W.ways.loop; g.set_physics_process(false)
			for dir: float in [1.0, -1.0]:
				var e = L.at(100.0); var d: Vector2 = e[1] * dir; var p: Vector2 = e[0] + Vector2(-d.y, d.x) * 4.4; pl("sport", p.x, p.y, atan2(d.x, d.y), 20.0); only(); g.car.hd = dir; var n := 0; var trav := 0.0; var ls := 100.0; var lo := 99.0; var hp: float = g.car.hp
				while n < 60 * 280 and trav < L.length():
					var s: float = g.cars._loop_s(g.car); trav += absf(wrapf(s - ls, -L.length() / 2, L.length() / 2)); ls = s; var q = L.at(s + dir * 26); var dd: Vector2 = q[1] * dir; g.car.st = clampf(g.cars._aim(g.car, q[0] + Vector2(-dd.y, dd.x) * 4.4) * 2, -1, 1); g.cars._throttle(g.car, 34, g.car.speed(), DT); g.cars.step(g.car, DT); lo = minf(lo, g.car.y); n += 1
				ok(trav >= L.length() and lo > 7, "한 바퀴 %.0fm / %.0fm %.0f초, 가장 낮은 곳 %.1f, 차 %.0f%%" % [trav, L.length(), n / 60.0, lo, g.car.hp / hp * 100])
			for q in W.JCT.size(): for k in 4:
				var w = W.ways.ramps[q][k]; var e = w.at(1.0); var d: Vector2 = e[1]; pl("sedan", e[0].x, e[0].y, atan2(d.x, d.y), e[2] + .5); only(); var hp: float = g.car.hp; var n := 0; var y0: float = g.car.y
				while n < 900:
					n += 1; var fin: bool = g.cars._follow(g.car, w, 14.0, DT); g.cars.step(g.car, DT)
					if fin: break
				var want := 0.0 if k < 2 else 8.0
				if n >= 900 or absf(g.car.y - want) > 1.0 or g.car.hp < hp - 1: ok(false, "나들목 %d 길 %d: %d초 y %.1f → %.1f 차 %.0f%%" % [q, k, n / 60, y0, g.car.y, g.car.hp / hp * 100])
			print("  나들목 길 32개 확인")
		"traffic": # 고속도로와 새 동네에서 차와 사람이 잘 다니나
			for t in [["고속도로", W.ways.loop.at(700.0)[0], 30.0], ["나들목", Vector2(W.road(13) + 12, W.road(3) + 12), .5], ["교외", Vector2(W.road(-8) + 11, W.road(-9) + 40), .5], ["공항", Vector2(W.road(14) + 11, W.road(12)), .5], ["북쪽", Vector2(W.road(3) + 11, W.road(-9) + 11), .5]]:
				g.car = null; g.cars.list.clear(); g.me.x = t[1].x; g.me.z = t[1].y; g.px = g.me.x; g.pz = g.me.z; g.me.hidden = false; g.me.y = C.ground(t[1].x, t[1].y, t[2]); C.stream(t[1].x, t[1].y, true); g.shops.max_hp = 1e9; g.health = 1e9; var mx := {}; var still := 0; var tot := 0; var fell := 0; var peds := 0
				for f in 60 * 30:
					await physics_frame
					if f % 30: continue
					g.clear_stars(); g.health = 1e9; var k := {}
					for c in g.cars.list:
						k[c.mode] = k.get(c.mode, 0) + 1; mx[c.mode] = maxi(mx.get(c.mode, 0), k[c.mode])
						if c.mode in ["traffic", "hw", "on"]:
							tot += 1; still += 1 if absf(c.speed()) < .3 else 0
							if c.y < -.3 or (not W.dry(c.x, c.z) and c.y < .3): fell += 1
					peds = maxi(peds, g.people.list.filter(func(p): return p.kind == "ped").size())
				ok(tot > 0 and fell == 0 and still < tot * .45 and (peds > 5 or t[2] > 5), "%s: 차 %s, 멈춰 있던 비율 %d%%, 떨어진 차 %d, 사람 %d, 부서진 차 %d, 내 높이 %.1f" % [t[0], mx, still * 100 / maxi(1, tot), fell, peds, g.cars.list.filter(func(c): return c.dead).size(), g.me.y])
		"sights": # 볼거리, 놀이기구, 지도에서 목적지 찍기, 가게 자리
			for i in g.sights.list.size():
				var e = g.sights.list[i]; g.respawn(e[1]); g.me.y = C.ground(e[1].x, e[1].y, 30.0 if e[3] > 0 else .5); await frames(25)
				ok(g.sights.seen(i) and Vector2(g.px, g.pz).distance_to(e[1]) < 6, "%s (%s) 밀려난 거리 %.1f" % [e[0], C.place_name(g.px, g.pz, g.me.y), Vector2(g.px, g.pz).distance_to(e[1])])
			for k in g.sights.RIDES:
				var d: Vector2 = g.sights.door(k); g.respawn(d); g.cash = 100; await frames(30); g.hud._use(); await frames(3); var top := 0.0; var was = g.cam.position; var mv := 0.0
				for f in 60 * 20: await physics_frame; top = maxf(top, g.cam.position.y); mv = maxf(mv, g.cam.position.distance_to(was)); was = g.cam.position
				var on: bool = g.sights.ride.size() > 0; g.hud._use(); await frames(10); ok(on and g.cash < 100 and top > 9 and mv < 3 and not g.me.hidden and Vector2(g.px, g.pz).distance_to(d) < 3, "%s 가장 높은 곳 %.0fm, 한 번에 움직인 거리 %.2f" % [k, top, mv])
			g.hud.mr = Rect2(20, 20, 600, 600); g.hud.mc = Vector2.ZERO; g.hud.mz = 1.0; g.respawn(Vector2(11, -170)); await frames(5); g.hud.map_tap(Vector2(520, 260)); await frames(70)
			var L := 0.0; for q in g.gps.size() - 1: L += g.gps[q].distance_to(g.gps[q + 1])
			ok(g.way_pt != null and g.gps.size() > 3, "지도에서 찍은 목적지 %s, 길 %.0fm 점 %d개" % [g.way_pt, L, g.gps.size()])
			for p in g.rooms.list: C.stream(p.at.x, p.at.y, true); ok(C.hits(p.at.x, p.at.y, .3, .5).is_empty(), "%s 자리" % p.name)
			for p in g.shops.places.slice(11, 25) + g.shops.places.slice(-5):
				C.stream(p.at.x, p.at.y, true)
				if C.hits(p.at.x, p.at.y, .3, .5).size(): print(range(20, 66).filter(func(q): return C.hits(p.at.x, W.road(W.idx(p.at.y)) + q, .5, .5).is_empty()))
				ok(C.hits(p.at.x, p.at.y, .3, .5).is_empty() and absf(p.out.x) + absf(p.out.y) > .99, "%s 자리 (%s)" % [p.name, W.place_name(p.at.x, p.at.y)])
			for q in g.SHOPS: ok(W.land(q.x, q.y) == 0.0 and C.hits(q.x, q.y, 1, .5).is_empty(), "수리점 %s" % q)
		"chase": # 고속도로에서 쫓기기
			var L = W.ways.loop; var e = L.at(900.0); var d: Vector2 = e[1]; var p: Vector2 = e[0] + Vector2(-d.y, d.x) * 4.4; pl("sport", p.x, p.y, atan2(d.x, d.y), 20.0); g.shops.max_hp = 1e9; g.health = 1e9; g.crime(4.0, "car"); var near := 1e9; var cops := 0; var low := 99.0; var nn := 0
			for f in 60 * 50:
				g.stars = maxi(g.stars, 3); g.car.hp = g.car.spec.hp; var s: float = g.cars._loop_s(g.car); var q = L.at(s + 26); var dd: Vector2 = q[1]; var an: float = g.cars._aim(g.car, q[0] + Vector2(-dd.y, dd.x) * 4.4)
				await physics_frame; g.hud.steer = clampf(an * 2, -1, 1); g.hud.gas = 1.0 if g.car.speed() < 24 else 0.0; g.hud.brake = 0.0; low = minf(low, g.car.y)
				var k := 0
				for c in g.cars.list:
					if c.mode == "police" and not c.dead and c.y > 5: k += 1; near = minf(near, Vector2(c.x - g.px, c.z - g.pz).length())
				cops = maxi(cops, k); nn += 1 if k else 0
			ok(cops > 0 and near < 25, "고속도로 위 경찰 최대 %d대, 가장 가까이 %.0fm, 쫓긴 시간 %d초, 가장 낮은 높이 %.1f" % [cops, near, nn / 60, low])
	print("실패 ", bad); quit()
