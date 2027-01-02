extends SceneTree
## 거리의 사람이 저마다 다르게 놀라고, 멈추고, 돌아서는지. react.gd, people.gd: godot --headless --path . --fixed-fps 60 -s tests/react.gd -- shot|bump|walk
var g; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame; g.health = 100
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	seed(5); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.folk.busy(); g.respawn(Vector2(40, -200)); await wait(240)
	match OS.get_cmdline_user_args()[0]:
		"shot": await shot()
		"bump": await bump()
		"walk": await walk()
	print("끝남 실패 ", bad); quit()
func shot() -> void:
	var seen := {}; var runs := []; var stuck := 0; var most := 0.0
	for q in 4:
		g.respawn([Vector2(40, -200), Vector2(0, -60), Vector2(0, -170), Vector2(40, -200)][q]); await wait(300); var L: Array = g.people.list.filter(func(p): return p.kind == "ped" and not p.inside and p.stop < 1000 and p.call <= 0 and Vector2(p.x - g.px, p.z - g.pz).length() < 32); g.people.scare(g.px, g.pz, 32.0); var at := {}
		for t in 420:
			await physics_frame; g.health = 100; g.stars = 0
			for p in L:
				if p.fright and p.fright.has("x"): seen[p.fright.k] = seen.get(p.fright.k, {}); seen[p.fright.k][p] = true; at[p] = t
				if p.flee > 0 and p.fright.is_empty(): most = maxf(most, p.speed); if not runs.has(snappedf(p.go, .5)): runs.append(snappedf(p.go, .5))
		stuck += L.filter(func(p): return not p.gone and not p.fright.is_empty()).size(); print("  사람 ", L.size(), " 끝난 때 ", at.values().max() if at else -1)
	var n := {}; for k in seen: n[k] = seen[k].size()
	ok(n.size() >= 4, "총소리에 하는 짓 " + str(n)); ok(stuck == 0, "7초 안에 모두 제정신 (남은 %d)" % stuck); ok(most < 6.5 and runs.size() >= 4, "달아나는 빠르기 여러 가지 %s" % str(runs))
	await wait(600); var act: int = g.people.list.filter(func(p): return p.kind == "ped" and p.hab.is_empty() and p.duty.is_empty() and not p.act.is_empty() and p.flee <= 0 and p.fright.is_empty()).size(); var dk: int = g.people.list.filter(func(p): return p.kind == "ped" and p.hab.is_empty() and p.duck > .3).size(); ok(act == 0 and dk == 0, "자세가 남은 사람 %d, 웅크린 채 남은 사람 %d" % [act, dk])
func bump() -> void:
	var n := {}; var gone := 0
	for q in 24:
		for p in g.people.list: if p.kind != "player" and Vector2(p.x - g.px, p.z - g.pz).length() < 9: p.gone = true
		var p = g.people.make("ped", g.px + sin(g.me.yaw) * .4, g.pz + cos(g.me.yaw) * .4); p.old = q % 6 == 0; p.yaw = q; g.people.list.append(p) if not g.people.list.has(p) else null; g.me.speed = 2.0; g.street.chats._brush(1 / 60.0)
		var k: String = p.fright.get("k", ""); n[k] = n.get(k, 0) + 1; g.me.speed = 0; await wait(20); var y0: float = p.yaw; await wait(150); if p.fright.is_empty() and p.stop <= 0: gone += 1
	ok(n.size() >= 4 and not n.has(""), "부딪힌 사람이 하는 짓 " + str(n)); ok(gone >= 20, "다시 제 갈 길로 %d/24" % gone)
func walk() -> void:
	var jerk := 0; var spin := 0; var rest := 0; var n := 0; var last := {}; var moved := {}; var idle := 0
	for t in 1800:
		await physics_frame; g.health = 100
		for p in g.people.list:
			if p.kind != "ped" or p.inside or not p.duty.is_empty() or p.flee > 0 or p.hidden or p.down > 0 or p.call > 0 or p.stag > 0: last.erase(p); continue
			if last.has(p):
				n += 1; if absf(p.speed - last[p][0]) > .25: jerk += 1
				if absf(angle_difference(p.yaw, last[p][1])) > .16: spin += 1
				if last[p][2] <= 0 and p.stop > 0: rest += 1
				if p.speed < .1 and p.stop <= 0: idle += 1
				moved[p] = moved.get(p, 0.0) + Vector2(p.x, p.z).distance_to(last[p][3])
			last[p] = [p.speed, p.yaw, p.stop, Vector2(p.x, p.z)]
	ok(jerk < n / 500, "걸음이 갑자기 바뀐 때 %d / %d" % [jerk, n]); ok(spin < n / 500, "휙 돈 때 %d" % spin); ok(rest > 0, "걷다가 멈춘 때 %d" % rest); ok(idle < n / 12, "까닭 없이 서 있는 때 %d" % idle); print("  사람 ", moved.size())
