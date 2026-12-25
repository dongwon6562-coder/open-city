extends SceneTree
## 들어가는 곳을 모두 돌며 길이 막히지 않았는지, 할 일이 되는지 본다: godot --headless --path . --fixed-fps 60 -s tests/rooms.gd -- [종류…]
var g; var bad := 0
func ok(b: bool, s: String) -> void:
	if not b: bad += 1; print("  실패  ", s)
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _go.call_deferred()
func free_(p: Dictionary, u: float, v: float) -> bool: var c: Vector2 = g.rooms.w(p, u, v); return root.get_node("City").hits(c.x, c.y, .3, -39.5).is_empty()
## 문에서 걸어서 닿는 칸 (0.25m)
func reach(p: Dictionary) -> Dictionary:
	var s := .25; var seen := {}; var q := [Vector2i(0, 6)]; seen[q[0]] = true
	while q.size():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d; if seen.has(n) or absf(n.x * s) > p.W / 2 or n.y * s < -1 or n.y * s > p.D - 1 or not free_(p, n.x * s, n.y * s): continue
			seen[n] = true; q.append(n)
	return seen
func near(p: Dictionary, seen: Dictionary, at: Vector2, r: float) -> bool:
	var d: Vector2 = at - p.at; var u := d.dot(p.side); var v := -d.dot(p.axis); for c in seen: if Vector2(c.x * .25 - u, c.y * .25 - v).length() < r: return true
	return false
func _go() -> void:
	var t0 := Time.get_ticks_msec(); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); await wait(3); var R = g.rooms; var want := OS.get_cmdline_user_args(); var seen := {}; var n := 0; var slow := 0
	for p in R.doors:
		if want.size() and p.k not in want: continue
		if p.k == "home": g.shops.homes[p.id] = true
		seen[p.k] = seen.get(p.k, 0) + 1; if seen[p.k] > (4 if want.is_empty() else 99): continue
		g.hour = 13.0; g.cash = 5000; g.health = 60; g.respawn(p.at + p.street * 2); g.stars = 0; await wait(1); g.px = p.at.x; g.pz = p.at.y; g.me.x = p.at.x; g.me.z = p.at.y; await wait(1); var t := Time.get_ticks_msec(); var nd: Dictionary = R.near_door(); ok(nd.get("id", "") == p.id, "%s 문 앞에서 못 들어감 (%s)" % [p.id, nd.get("id", "없음")]); R.enter(p); slow = maxi(slow, Time.get_ticks_msec() - t); await wait(2); n += 1
		if R.cur == null: ok(false, p.id + " 안으로 못 들어감"); continue
		var S := reach(p); ok(S.size() > 200, "%s 걸을 곳이 좁음 %d칸" % [p.id, S.size()]); ok(near(p, S, p.door, .8), p.id + " 문까지 막힘")
		for k in p.acts: ok(near(p, S, p.acts[k], 1.0), "%s %s 자리에 못 감" % [p.id, k])
		if p.till.x < 1e5: ok(near(p, S, p.till, 1.1), p.id + " 계산대에 못 감")
		if p.safe.x < 1e5: ok(near(p, S, p.safe, 1.2), p.id + " 금고에 못 감"); ok(near(p, S, p.box, 1.1), p.id + " 경보 상자에 못 감")
		for q in p.seats: if q[2] == 0.0: ok(near(p, S, q[0], .5), "%s 서 있는 손님 자리가 막힘 %s" % [p.id, q[0] - p.at])
		if seen[p.k] == 1:
			for k in p.acts:
				if not R.cur: R.enter(p)
				g.me.x = p.acts[k].x; g.me.z = p.acts[k].y; g.px = g.me.x; g.pz = g.me.z; await wait(1); var c: String = R.can(); ok(c == k or p.k == "clinic", "%s %s 할 수 없음 (%s)" % [p.id, k, c]); var hp: float = g.health; var mx: float = g.shops.max_hp; var cash: int = g.cash; g.law.known = {wear = {k = "x", t = 99.0}}
				R.use(); await wait(2)
				match k:
					"wash": await wait(260); ok(not g.law.known.has("wear") and g.cash == cash - 8, "옷 빨기")
					"lift": await wait(380); ok(g.shops.max_hp == mx + 3, "운동으로 튼튼해짐")
					"read": var h: float = g.hour; await wait(260); ok(fposmod(g.hour - h, 24) > .9, "책 읽기")
					"room": ok(g.cash == cash - 90 and g.health >= g.shops.max_hp, "호텔에서 묵기")
					"gift": ok(g.cash == cash - 50, "헌금")
					"play": ok(R.act == "stop", "오락 시작"); R.act_p = 1.0; R.use(); ok(g.cash == cash - 1 + 10, "오락 이기기 %d" % (g.cash - cash))
					"hair": g.shops.set_tab("cut"); var I: Array = g.shops.items(); I[2].f.call(); g.shops.items()[2].f.call(); ok(g.shops.look.cut == 2 and g.me.style == "buzz", "머리 자르기"); g.hud.close_shop()
					"buy": ok(g.shops.items().size() >= 3, "카페 메뉴"); g.health = 50; g.shops.items()[2].f.call(); ok(g.health > 60, "먹기"); g.hud.close_shop()
				g.hud.close_shop(); await wait(1)
		if R.cur: R.leave(); await wait(1)
	print("방 %d곳  종류 %s  들어갈 때 가장 오래 %dms  실패 %d  %.1f초" % [n, seen, slow, bad, (Time.get_ticks_msec() - t0) / 1000.0]); quit(1 if bad else 0)
