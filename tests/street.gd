extends SceneTree
## 거리의 삶을 사람처럼 해 본다: street.gd [bus|steal|works|shop|show]
var g; var W; var C; var bad := 0; var X; var Z
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	seed(7); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); W = load("res://scripts/world.gd"); C = root.get_node("City"); X = load("res://scripts/transit.gd"); Z = load("res://scripts/works.gd"); g.hour = 12; g.weather.rain = 0.0
	var a := OS.get_cmdline_user_args(); await call(a[0] if a else "bus"); print("끝남 실패 %d" % bad); quit(bad)
func near(k: String) -> Dictionary:
	for e in C.posts: if e.k == k: return e
	return {}
## 정류장에 서서 버스가 오길 기다린다
func board(i: int) -> Dictionary:
	var T = g.street.transit; var s: Dictionary = X.stops[i]; g.respawn(s.v + Vector2(-s.d.y, s.d.x) * 3.2); await wait(40); var r: Dictionary = X.routes[s.routes[0]]; var at := 0.0
	for q in r.stops: if q.id == i: at = q.at
	var b: Dictionary = T.fleet.filter(func(f): return f.r == r)[0]; if b.c: b.c.gone = true; b.c.bus = {}; T._drop(b)
	b.at = fposmod(at - 150, r.len)
	for q in 3600:
		await physics_frame; g.health = 100
		if q % 180 == 0: print("  %ds 버스 %s 거리 %d 문 %.1f 속도 %.1f" % [q / 60, "실제" if b.c else "가상", int(at - b.at), b.open, b.c.speed() if b.c else 0.0])
		if b.c and b.open > .85 and b.stop.id == i: return b
	return {}
func bus() -> void:
	var T = g.street.transit; ok(X.routes.size() == 3, "노선 %d개, 정류장 %d곳, 버스 %d대" % [X.routes.size(), X.stops.size(), T.fleet.size()]); g.cash = 50
	var a := OS.get_cmdline_user_args()
	for i in [int(a[1]) if a.size() > 1 else 10]:
		var b := await board(i); ok(not b.is_empty(), "정류장 %d(%s)에 버스가 서서 문을 연다" % [i, X.stops[i].name]); if b.is_empty(): continue
		var c = b.c; var gap: float = Vector2(c.x - X.stops[i].v.x, c.z - X.stops[i].v.y).length(); ok(gap < 9, "정류장에서 %.1fm" % gap); var d: Vector3 = X._world(c, Vector3(-1.9, 0, 4.2)); g.me.x = d.x; g.me.z = d.z; g.px = d.x; g.pz = d.z; await wait(2)
		ok(T.label().begins_with("버스 타기"), "앞문에서 '%s'" % T.label()); var m: int = g.cash; g.street.use(); await wait(5); ok(not T.ride.is_empty() and g.cash == m - 2, "탔다 $%d, 승객 %d" % [g.cash, b.riders.size()]); if T.ride.is_empty(): continue
		var p0 := Vector2(g.px, g.pz); for q in 1800:
			await physics_frame; if q % 120 == 0 and b.dwell > 0: print("  정차 ", snappedf(b.dwell, .1), " 기다린 ", snappedf(b.held, .1), " 타는 중 ", g.street.transit.wait.get(i, {l = []}).l.filter(func(p): return p.duty.has("in")).map(func(p): return [p.duty.has("at"), X._T(c).affine_inverse() * Vector3(p.x, p.y, p.z)]), " 내리는 중 ", b.riders.filter(func(p): return p.duty.has("out")).map(func(p): return [p.duty.out, X._T(c).affine_inverse() * Vector3(p.x, p.y, p.z)]))
			if Vector2(g.px, g.pz).distance_to(p0) > 25: break
		ok(T.ride.has("b") and Vector2(g.px, g.pz).distance_to(p0) > 25, "실려 간다 %dm" % Vector2(g.px, g.pz).distance_to(p0)); g.street.use(); ok(T.ride.get("bell", false), "벨"); var off := false
		for q in 5400:
			await physics_frame; if T.label() == "내리기": off = true; break
			if q % 600 == 0: print("  ", q / 60, "초 속도 ", snappedf(c.speed(), .1), " 다음 ", T._next(b).at - b.at)
		ok(off, "다음 정류장에서 문이 열린다"); g.street.use(); await wait(20); ok(T.ride.is_empty() and g.me.duty.is_empty() and C.hits(g.px, g.pz, .3, g.me.y + .6).is_empty(), "내렸다"); var y: float = g.me.y; await wait(60); ok(absf(g.me.y - y) < .6 and g.me.hop < .1, "길 위에 선다")
func steal() -> void:
	var T = g.street.transit; var b := await board(10); ok(not b.is_empty(), "버스가 왔다"); if b.is_empty(): return
	var c = b.c; var n: int = b.riders.size(); g._enter(c); await wait(3); ok(g.car == c, "버스를 몬다, 승객 %d" % n); await wait(30); ok(c.bus.is_empty() and b.c == null, "노선에서 빠진다"); var p0 := Vector2(c.x, c.z)
	for q in 240: c.vx = c.fwd().x * 8; c.vz = c.fwd().y * 8; await physics_frame
	ok(Vector2(c.x, c.z).distance_to(p0) > 12 and not is_nan(c.x), "움직인다 %dm" % Vector2(c.x, c.z).distance_to(p0)); g.toggle_car(); await wait(90); ok(g.car == null, "내린다"); ok(g.people.list.all(func(p): return not is_same(p.duty.get("bus"), b)), "승객이 모두 내렸다")
func works() -> void:
	ok(Z.zones.size() >= 8, "공사장 %d곳" % Z.zones.size())
	var ar := OS.get_cmdline_user_args(); var z0 := int(ar[1]) if ar.size() > 1 else 0
	for z in Z.zones.slice(z0, z0 + 1):
		var v: Vector2 = z.v; g.respawn(v + Vector2(24, 24)); await wait(120); var slow := {}; var through := {}; var hit := 0; var most := 0.0; var in_ := {}
		for q in 3600:
			await physics_frame; g.health = 100
			if q % 20: continue
			for c in g.cars.list:
				if c.mode != "traffic" or c.e != z.e: continue
				var o: Vector2 = Vector2(c.x, c.z) - v; var w: Array = z.e.at(z.s); var side: float = o.cross(w[1]) * signf((v - w[0]).cross(w[1]))
				if absf(o.dot(w[1])) < 8 and side > 1.0: hit += 1; if c not in through: print('    침범 ', o.dot(w[1]), ' ', side, ' ', c.dr, ' ', c.type)
				var a: float = (Vector2(c.x, c.z) - v).length(); if a < 45: slow[c] = slow.get(c, 0) + (20 if absf(c.speed()) < .5 else 0); in_[c] = true
				elif in_.has(c): through[c] = true
		for c in slow: most = maxf(most, slow[c] / 60.0)
		print("  ", v.round(), " 지나감 ", through.size(), "/", in_.size(), " 가장 오래 섬 ", most, "초 구역 침범 ", hit); ok(hit < 4 and most < 45, "차가 비켜 간다")
func shop() -> void:
	for k in ["dog", "coffee", "fruit"]:
		var done := false
		for i in 30:
			var v: Vector2 = [Vector2(0, -60), Vector2(20, -110), Vector2(110, 320), Vector2(-240, 260), Vector2(300, -340), Vector2(720, 420)][i % 6] + Vector2.from_angle(i) * i * 5; g.respawn(v); await wait(12)
			for e in C.posts:
				if e.k != k: continue
				g.respawn(Vector2(e.x, e.z) + Vector2(sin(e.yaw), cos(e.yaw)) * 1.5); await wait(60); if g.street.label() == "": continue
				g.cash = 50; g.health = 40; print("  ", g.street.label()); g.street.use(); await wait(600); ok(g.cash < 50 and g.health > 40, "%s 사 먹기 $%d 체력 %d" % [k, g.cash, g.health]); done = true; break
			if done: break
		ok(done, k + " 찾음")
func show() -> void:
	var S = g.street.shows; g.hour = 16; var seen := {}
	for v in [Vector2(0, -60), Vector2(20, -110), Vector2(-60, -131), Vector2(110, 320), Vector2(-240, 260), Vector2(300, -340), Vector2(720, 420)]:
		g.respawn(v); await wait(150)
		for k in S.list.keys():
			if not S.list.has(k): continue
			var P = S.list[k]; if seen.has(P.k): continue
			var to: Vector3 = P.T * Vector3(0, 0, 1.9); g.respawn(Vector2(to.x, to.z)); await wait(700); if g.street.label() == "": print("  이름표 없음 ", k); continue
			seen[P.k] = true; g.cash = 60; print("  ", k, " ", P.k, " ", g.street.label(), " 구경꾼 ", P.line.size()); ok(P.line.size() > 0, "구경꾼이 모인다"); g.street.use(); await wait(30); ok(g.cash == 55 or not S.mine.is_empty(), "%s: $%d %s" % [P.k, g.cash, "춤" if S.mine else ""])
			if S.mine: await wait(840); ok(true, "춤춘 뒤 $%d" % g.cash)
			for p in P.line: if p.duty: p.flee = 6; p.fx = g.px; p.fz = g.pz
			await wait(60)
	ok(seen.size() >= 2, "공연 종류 %s" % [seen.keys()])
## 노점, 공연, 정류장 옆에서 총소리가 나면 흩어지고, 조용해지면 다시 일한다. 밤에는 닫는다
func scare() -> void:
	var S = g.street
	for v in [Vector2(0, -60), Vector2(0, -170), X.stops[10].v]:
		g.hour = 13; g.respawn(v + Vector2(3, 3)); await wait(420); var L: Array = g.people.list.filter(func(p): return p.duty.get("k", "ride") != "ride" and Vector2(p.x - g.px, p.z - g.pz).length() < 38); var n := L.size(); g.people.scare(g.px, g.pz, 40.0); await wait(120); var m: int = L.filter(func(p): return not p.duty.is_empty() and p.flee <= 0).size()
		await wait(1200); var k: int = g.people.list.filter(func(p): return not p.duty.is_empty()).size(); ok(m == 0, "%s 일하던 사람 %d → 총소리 뒤 %d → 20초 뒤 %d" % [v.round(), n, m, k])
		g.hour = 1; await wait(300); print("  밤 1시: 일하는 사람 ", g.people.list.filter(func(p): return p.duty.get("k", "") in ["vend", "show", "crowd", "wait"]).size())
