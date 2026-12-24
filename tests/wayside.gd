extends SceneTree
## 길가 가게와 우연한 사건을 사람처럼 해 본다: wayside.gd [stops|events]
var g; var W; var C; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _run.call_deferred()
func car_at(v: Vector2, yaw: float, type := "sedan"):
	g.respawn(v); g.cars.list.clear(); var c = g.cars.make(type, v.x, v.y, yaw, "park"); g._enter(c); return c
func _run() -> void:
	seed(7); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); W = load("res://scripts/world.gd"); C = root.get_node("City"); var Y = g.wayside; g.hour = 13.0; g.auto_quality = false; g.cash = 500; await wait(5)
	if "events" in OS.get_cmdline_user_args(): await events(Y)
	else: await places(Y)
	print("끝남 실패 %d" % bad); quit(bad)

func places(Y) -> void:
	var by := func(k: String): return W.stops.filter(func(s): return s.k == k)
	for k in ["gas", "diner", "stall", "view"]:
		var n := 0; var l: Array = by.call(k)
		for s in l.slice(0, 5): # 길에서 걸어서 닿나
			var e: Dictionary = W.near(s.at.x, s.at.y); g.respawn(Vector2(e.x, e.z)); await wait(3); g.health = 30; Y.scope = 0
			for q in 500:
				var d: Vector2 = s.at - Vector2(g.px, g.pz); if d.length() < 1.2: break
				g.people.move(g.me, d.normalized().x, d.normalized().y, 5.0, 1 / 60.0); g.px = g.me.x; g.pz = g.me.z; await physics_frame
			if Y.label() != "": n += 1
		ok(n >= mini(5, l.size()) - 1, "%s %d곳, 걸어서 쓸 수 있는 곳 %d/5 (%s)" % [k, l.size(), n, Y.label()]); var c0: int = g.cash; var h0: float = g.health; Y.use(); await wait(3); ok(g.cash != c0 and (k == "view" or g.health > h0), "%s 쓰기 $%d → $%d, 체력 %.0f" % [k, c0, g.cash, g.health])
	Y.scope = 0; var s: Dictionary = by.call("gas")[0]; var c = car_at(s.at, s.a); c.hp = 30; await wait(3); ok(Y.label().begins_with("차 수리"), "차로 주유소에 서면 " + Y.label()); Y.use(); ok(c.hp > 90, "차 수리")
	var f: Dictionary = by.call("farm")[8]; c = car_at(f.at, f.a); await wait(3); ok(Y.label() == "농장 배달", "농가에서 " + Y.label()); Y.use(); ok(not g.job.is_empty(), "배달 시작: " + g.hud.objective); var pay: int = g.job.pay; c.hp -= 20; await wait(3); ok(g.job.pay < pay, "부딪히면 값이 줄어듦 %d → %d" % [pay, g.job.pay])
	var to: Vector2 = g.target; c.x = to.x; c.z = to.y; c.y = C.ground(to.x, to.y); c.vx = 0; c.vz = 0; g.px = to.x; g.pz = to.y; C.stream(to.x, to.y, true); var m0: int = g.cash; await wait(4); ok(g.job.is_empty() and g.cash > m0, "배달 끝 +$%d" % (g.cash - m0))

func events(Y) -> void:
	var road: Array = W.edges.filter(func(e): return e.k == "main" and e.len > 300 and W.out(e.at(e.len / 2)[0].x, e.at(e.len / 2)[0].y) and W.district(e.at(e.len / 2)[0].x, e.at(e.len / 2)[0].y) == "wild")
	for k in ["broken", "hitch", "cargo", "thief"]:
		var on := false; var c = null
		for q in 12:
			var e = road.pick_random(); var a: Array = e.at(e.len * .4); c = car_at(a[0], atan2(a[1].x, a[1].y)); await wait(2); Y.ev = {}; if Y.start(k): on = true; break
		ok(on, k + " 나타남"); if not on: continue
		var m0: int = g.cash; var at: Vector2 = Y.ev.at
		match k:
			"broken":
				g.respawn(at + Vector2(2, 0)); await wait(20); ok(Y.label() == "도와주기", "가까이 가면 " + Y.label()); Y.use(); await wait(200); ok(g.cash > m0 and Y.ev.is_empty(), "고쳐 주고 +$%d" % (g.cash - m0))
			"hitch":
				c.x = at.x + 2; c.z = at.y; c.y = C.ground(c.x, c.z); c.vx = 0; c.vz = 0; await wait(6); ok(g.job.has("car"), "태움: " + g.hud.objective); var to: Vector2 = g.target; c.x = to.x; c.z = to.y; C.stream(to.x, to.y, true); c.y = C.ground(to.x, to.y); await wait(4); ok(g.cash > m0 and g.job.is_empty(), "내려 주고 +$%d" % (g.cash - m0))
			"cargo":
				for b in Y.ev.box.duplicate(): c.x = b.x; c.z = b.z; c.y = b.y; await wait(3)
				ok(g.cash - m0 == 125 and Y.ev.is_empty(), "상자 줍기 +$%d" % (g.cash - m0))
			"thief":
				var t = Y.ev.car; await wait(120); ok(absf(t.speed()) > 5, "도둑이 달아남 %.0fm/s" % t.speed()); c.x = t.x + 6; c.z = t.z; await wait(3); t.hp = t.spec.hp * .4; await wait(3); ok(g.cash - m0 == 350 and t.mode == "park", "세우고 +$%d" % (g.cash - m0))
