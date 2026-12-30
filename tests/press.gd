extends SceneTree
## 단추를 하나하나 눌러 본다: shops 가게마다 탭과 물건, menu 메뉴와 그 안의 화면. 반응이 없는 단추, 화면 밖 글자, 겹친 글자를 적는다. small 작은 폰 화면으로
var g; var H; var S; var bad := {}; var n := 0
func _initialize() -> void: _go.call_deferred()
func wait(k: int) -> void: for i in k: await process_frame
func rep(k: String, s: String) -> void:
	var t := k + "  " + s; if bad.has(t): return
	bad[t] = 1; print(t)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720) if "small" in a else Vector2i(1561, 720)
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); H = g.hud; S = g.shops; H.probe = []
	if "small" not in a: H.ins = Vector4(108, 16, 108, 38)
	for k in ["shops", "menu", "rooms"]: if k in a: await call(k)
	print("누른 단추 %d, 찾은 것 %d" % [n, bad.size()]); print("결과 끝남"); quit()
func look(where: String) -> String: ## 다시 그리고 글자를 살핀다. 화면에 있는 글자를 이어 돌려준다
	H.queue_redraw(); await wait(2); var R := []; var out := ""; var sz: Vector2 = H.sz(); var seen := {}
	for q in H.probe:
		var key := "%s%s" % [q[1], q[2]]; if seen.has(key) or q[2] == "": continue
		seen[key] = 1; out += q[2] + "|"; var full: float = q[0].get_string_size(q[2], 0, -1, q[3]).x; var w: float = full
		if q[5] > 0 and full > q[5] + 1: rep("잘림", "%s: %s (%d > %d)" % [where, q[2], full, q[5]]); w = q[5]
		var x: float = q[1].x; if q[4] == HORIZONTAL_ALIGNMENT_CENTER: x = x - w / 2 if q[5] < 0 else x + (q[5] - w) / 2
		elif q[4] == HORIZONTAL_ALIGNMENT_RIGHT: x = x - w if q[5] < 0 else x + q[5] - w
		var r := Rect2(x, q[1].y - q[3] * .72, w, q[3] * .8)
		if r.position.x < 0 or r.end.x > sz.x or r.end.y > sz.y or r.position.y < 0: rep("화면밖", "%s: %s %s" % [where, q[2], r])
		if H.menu and H.mr.has_point(r.get_center()): continue
		for o in R: if o[0].grow(-1.5).intersects(r): rep("겹침", "%s: %s / %s" % [where, o[1], q[2]])
		R.append([r, q[2]])
	for b in H._btn: # 단추 글자가 단추보다 넓은가
		for o in R: if b[0].has_point(o[0].get_center()) and (o[0].position.x < b[0].position.x or o[0].end.x > b[0].end.x): rep("넘침", "%s: %s" % [where, o[1]])
	return out + "%s%s%s%s" % [H.mc, H.mz, S.show, S.look]
func label(r: Rect2) -> String:
	for q in H.probe:
		var x: float = q[1].x; if q[4] == HORIZONTAL_ALIGNMENT_RIGHT: continue
		if r.has_point(Vector2(x, q[1].y - 4)): return q[2]
	return "그림단추 %s" % r.position
func press(i: int, where: String, now: String) -> String:
	if i >= H._btn.size(): return now
	var b: Array = H._btn[i]; var l := label(b[0]); var c0: int = g.cash; H._toast = ""; H._toast_t = 0; if H.shop: S.note = ""; now = await look(where)
	n += 1; print("  > ", where, " / ", l); b[1].call()
	var t := await look(where + " / " + l); if g.cash < 0: rep("빚", where + " / " + l)
	if t == now and g.cash == c0 and (H._toast == "" or H._toast_t <= 0) and (H.shop or H.menu): rep("반응 없음", where + " / " + l)
	return t
func shops() -> void:
	var one := {}; for p in S.places: if not one.has(p.k) and S.KIND.has(p.k) and p.k != "job": one[p.k] = p
	for p in g.rooms.list: if p.k in ["bar", "cafe", "barber"] and not one.has(p.k): one[p.k] = {id = p.id, k = p.k, name = p.name, at = p.at, out = p.axis}
	one["mine"] = {k = "mine"}; one["bay"] = {k = "bay", bay = 1}
	print(one.keys())
	for round in 3:
		for k in one:
			g.cash = 0 if round == 0 else 3000000; g.state = "play"; g.job = {}
			if k in ["home"] and round > 0: S.homes[one[k].get("id", "")] = true
			await visit(one[k], ["돈 0", "부자", "부자 다시"][round])
func enter(p: Dictionary) -> void:
	if p.has("at"): S.open(p)
	elif p.has("bay"):
		if not g.car or g.car.gone: var c = g.cars.make("sedan", g.px + 3, g.pz, 0, "park"); g.cars.list.append(c); g.car = c; g.me.hidden = true; c.driver = true
		S.open_bay()
	else: S.open_mine()
func visit(p: Dictionary, tag: String) -> void:
	g.respawn(p.at if p.has("at") else Vector2(0, 0)); await wait(2); g.health = 60.0; enter(p); await look(p.k); if not H.shop: rep("안 열림", p.k + " " + tag); return
	var tb: Array = S.tabs(); for ti in maxi(1, tb.size()):
		if not H.shop: enter(p); await look(p.k)
		if tb.size(): S.set_tab(tb[ti][0])
		var where: String = "%s %s %s" % [tag, p.k, tb[ti][1] if tb.size() else ""]; var pages := 1
		var pg := 0
		while pg < 12:
			S.page = pg; var now := await look(where); if S.page != pg: break
			var skip := 1 + tb.size(); var m: int = H._btn.size()
			for i in range(skip, m):
				if g.state == "title": g.state = "play"
				if not H.shop: enter(p); if tb.size(): S.set_tab(tb[ti][0])
				S.page = pg; now = await look(where); await press(i, where, now)
				if tb.size() and S.tab != tb[ti][0]: S.set_tab(tb[ti][0])
			pg += 1
			if not H.shop: enter(p); if tb.size(): S.set_tab(tb[ti][0])
	if H.shop: H.close_shop()
	if H.menu: H.close_menu()
	if p.has("bay"): g.car = null; g.me.hidden = false; g.cars.list.clear()
	await wait(2)
func menu() -> void:
	for round in 3:
		if round == 1: # 가진 것이 많을 때
			g.cash = 98765432; for p in S.places: if p.k == "home": S.homes[p.id] = true
			for p in g.estate.list() if g.estate.has_method("list") else []: g.estate.mine[p.id] = {held = 900.0, up = {}, boost = 0.0}
			for k in ["bruno", "dana", "eddie"]: g.crew.men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}
			for i in 12: g.folk.mem[g.folk.souls[i * 40].id] = {l = [6.0, -6.0, 2.0][i % 3], n = 3, t = g.clock, w = "", y = ["help", "hit"][i % 2], a = true}
			for i in 5: S.garage.append(S.blank(["sport", "sedan"][i % 2], "#aa3333"))
		if round == 2: for p in S.places: if p.id == "deliver": g.jobs.start(p)
		await sub("", "메뉴 %d" % round)
		for f in ["folks", "wealth", "gang", "tune", "book", "meter", "todo", "story"]: await sub(f, "%s %d" % [f, round])
func sub(f: String, where: String) -> void:
	var i := 0
	while i < 40:
		if H.shop: H.close_shop()
		if not H.menu: H.open_menu()
		if not H.menu: rep("안 열림", where); return
		for q in ["folks", "wealth", "gang", "tune", "book", "meter", "todo", "story"]: H.set(q, q == f)
		var now := await look(where); if i >= H._btn.size(): break
		if label(H._btn[i][0]).contains("처음부터"): i += 1; continue
		await press(i, where, now); i += 1
	if H.menu: H.close_menu()
func rooms() -> void: ## 모든 방: 들어가지는가, 할 일 자리에 설 수 있는가, 누르면 반응이 있는가
	var R = g.rooms; var kinds := {}; var i0 := 0; var a := OS.get_cmdline_user_args(); if a.size() > 1 and a[1].is_valid_int(): i0 = int(a[1])
	for i in range(i0, R.list.size(), 3):
		var p: Dictionary = R.list[i]; if p.k == "sub": continue
		kinds[p.k] = 1; g.state = "play"; g.clear_stars(); g.hour = 14.0 if p.k != "bar" else 20.0; g.respawn(p.at + p.street * 2); g.me.down = 0; await phys(2)
		var w: String = p.k + " " + p.id
		if R.near_door().is_empty(): rep("문이 안 잡힘", w)
		R.enter(p); await phys(3); if R.cur != p: rep("못 들어감", w + " " + H._toast); continue
		for rich in [0, 100000]:
			for act in ["exit"] + p.acts.keys():
				if act == "exit": continue
				if R.cur != p: R.enter(p); await phys(2)
				var at: Vector2 = p.acts[act]; g.me.x = at.x; g.me.z = at.y; g.px = at.x; g.pz = at.y; await phys(12); var off: float = Vector2(g.me.x, g.me.z).distance_to(at)
				if off > 1.2: rep("자리가 막힘", "%s %s %.1fm" % [w, act, off])
				if R.can() != act: rep("버튼이 다름", "%s %s 대신 %s" % [w, act, R.can()])
				if H._use_name() == "": rep("이름 없음", w + " " + act)
				g.cash = rich; g.health = 50.0; g.law.rep = 10; H._toast = ""; var c0: int = g.cash; var st := str([R.act, g.hour, H.shop]); R.use(); n += 1; await phys(3)
				if g.cash < 0: rep("빚", w + " " + act)
				if H._toast == "" and g.cash == c0 and st == str([R.act, g.hour, H.shop]) and R.cur == p: rep("반응 없음", "%s %s 돈 %d" % [w, act, rich])
				if H.shop: H.close_shop()
				R.act = ""; g.state = "play"
		if R.cur != p: R.enter(p); await phys(2)
		g.me.x = p.door.x; g.me.z = p.door.y; await phys(3); if R.can() != "exit": rep("나가기 없음", w + " " + R.can())
		else: R.use(); await phys(3); if R.cur: rep("못 나감", w)
	print(kinds.keys())
func phys(k: int) -> void: for i in k: await physics_frame
