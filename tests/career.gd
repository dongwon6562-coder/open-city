extends "res://tests/play.gd"
## 돈 없이 시작해 부업, 가게, 부하, 근거지, 두목까지 한 판을 이어서 해 본다: -s tests/career.gd -- [씨앗]
var over := false; var mins := 0.0; var fails := 0; var lost := 0
func say(s: String) -> void: print("%5.0f분  $%-7d %s" % [mins, g.cash, s])
func end(s: String) -> void:
	if not over: over = true; physics_frame.disconnect(_tick); mins += t / 60.0; say("%s %s%s" % [what, s.left(30), "" if "끝남: 성공" in s or "우승" in s else "  (%s)" % H._toast])
func hop(v: Vector2) -> void: ## 걷거나 차로 간 셈 친다. 그동안 시간이 흐른다
	var d: float = v.distance_to(Vector2(g.px, g.pz)); var m := (20 + d / 13.0) / 60.0; mins += m; g.clock += m; g.hour = fmod(g.hour + m, 24.0); g.estate._raid_t -= m * 60; if g.car: g.toggle_car()
	g.car = null; g.me.hidden = false; g.state = "play"; g.clear_stars(); g.me.down = 0; if g.rooms.cur: g.rooms.leave(true)
	g.respawn(v); await wait(70)
func wait(n: int) -> void: for i in n: await physics_frame
func job(k: String) -> void:
	what = k; t = 0.0; over = false; stuck = 0; rev = 0; rc = []; fin = []; H._title = ""; path = PackedVector2Array()
	for p in g.shops.places: if p.id == k:
		await hop(p.at); if g.job.size(): return
		if "pistol" in g.fight.owned: g.fight.weapon = "bat"
		g.jobs.lvl = 1 if not "pistol" in g.fight.owned else 2; g.jobs.start(p); if not g.jobs.on(): say("시작 못 함 " + H._toast); fails += 1; return
	physics_frame.connect(_tick)
	while not over: await physics_frame
	if g.jobs.on(): g.jobs.stop()
	H.stick = Vector2.ZERO; H.fire = false; H.gas = 0; H.steer = 0; H.brake = 0; H.guard = false; await wait(20)
	if g.state == "down": await wait(260)
	g.health = maxf(g.health, 60)
func brawl(lim: float) -> String: ## 총이나 방망이로 가까운 적부터
	var tt := 0.0; stuck = 0
	while tt < lim:
		await physics_frame; tt += 1 / 60.0; mins += 1 / 3600.0; H.stick = Vector2.ZERO; H.fire = false; H.guard = false; var me := Vector2(g.px, g.pz); stuck = stuck + 1 / 60.0 if me.distance_to(lp) * 60 < .7 else 0.0; lp = me
		if g.state == "down": H.fire = false; await wait(260); return "졌음"
		if g.job.is_empty() and (g.crew.gang.is_empty() or g.crew.deal == "done") and g.estate.raid.is_empty(): return "이김"
		var fs: Array = g.fight.near_foes(70.0)
		if g.crew.gang.size(): fs = g.crew.gang.foes.filter(func(q): return not q.ko and not q.gone)
		if fs.is_empty(): if g.target != null: walk(g.target)
		if fs.is_empty(): continue
		fs.sort_custom(func(p, q): return Vector2(p.x, p.z).distance_to(me) < Vector2(q.x, q.z).distance_to(me)); var f = fs[0]; var l := Vector2(f.x, f.z).distance_to(me)
		if g.fight.owned.has("pistol") and g.fight.ammo.pistol + g.fight.mag.pistol > 0:
			g.fight.weapon = "pistol"; g.cam_yaw = atan2(f.x - g.px, f.z - g.pz); H.fire = l < 30
			if l > 22 or g.fight.lock == null: walk(Vector2(f.x, f.z))
		elif l < 2: g.fight.weapon = "bat" if g.fight.owned.has("bat") else "fist"; g.fight.attack()
		else: walk(Vector2(f.x, f.z))
	return "시간 끝"
func shop(id: String, tab: String, names: Array) -> void:
	var p := {}; for q in g.shops.places + g.rooms.list: if q.id == id: p = q
	await hop(p.at + p.get("street", p.get("out", Vector2.ZERO)) * 1.5); g.estate.collect(id); g.shops.open({id = p.id, k = "food" if p.k == "mart" else p.k, name = p.name, at = p.at, out = p.get("out", p.get("axis", Vector2(0, 1)))})
	if tab != "": g.shops.set_tab(tab)
	for n in names:
		for e in g.shops.items(): if e != null and e.n.contains(n): e.f.call(); break
	H.close_shop(); await wait(3)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0]) if a.size() else 1); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start(); await wait(5); var E = g.estate; var B = g.crew
	var L := ["deliver", "race1", "race5", "race2", "bounty", "race0", "deliver", "bounty"]; var n := 0; var all: Array = g.rooms.list + g.shops.places; all = all.filter(func(p): return E.PRICE.has(p.k) and Vector2(p.at).length() < 1500); all.sort_custom(func(p, q): return E.price(p) < E.price(q))
	say("시작, 살 수 있는 가게 %d곳" % all.size())
	while n < 40 and B.deal != "done":
		await job(L[n % L.size()]); n += 1
		if E.raid.size(): var id: String = E.raid.id; await hop(E.place(id).at + E.place(id).get("street", E.place(id).get("out")) * 25); say("습격 %s: %s" % [E.place(id).name, await brawl(80)])
		if not g.fight.owned.has("pistol") and g.cash > 900: await shop("gun0", "", ["권총", "방탄조끼"]); say("권총과 조끼")
		if g.shops.garage.is_empty() and g.cash > 4400: g.cash -= 3900; g.shops.garage.append({t = "sedan", col = "#1f3f6b", eng = 1, tire = 0, body = 0}); g.shops.last_car = 0; say("라온 세단과 엔진 1단계")
		if g.shops.garage.size() == 1 and g.cash > 17000: g.cash -= 14600; g.shops.garage.append({t = "sport", col = "#5b3b8c", eng = 2, tire = 1, body = 0}); g.shops.last_car = 1; L.append_array(["race4", "race7"]); say("제트 GT와 손보기")
		var next = null; for p in all: if not E.mine.has(p.id): next = p; break
		if next and g.cash > E.price(next) + 400: await shop(next.id, "own", ["인수하기"]); say("가게 %d번째 %s, 하루 $%d" % [E.mine.size(), next.name, E.per_day()])
		if E.mine.size(): for id in E.mine: E.collect(id)
		if B.deal == "" and E.mine.size() and mins > 40: B.demand()
		if B.deal == "ask": B.settle("war"); say("핀치 패와 전쟁")
		if B.deal == "war" and B.men.size() < 2 and g.cash > 1500: await shop("bar0", "crew", ["일당", "일당"]); say("부하 %s" % [B.men.keys()])
		if B.deal == "war" and B.men.size() and g.fight.owned.has("pistol") and g.cash > 500 and g.job.is_empty():
			await shop("gun0", "", ["방탄조끼", "권총 총알", "권총 총알"]); g.health = g.shops.max_hp; var i: int = B.open_lairs()[0]; var s: Vector2 = B.spots[i]; var e: Dictionary = W.near(s.x, s.y + 45); await hop(Vector2(e.x, e.z)); if B.gang.is_empty(): say("근거지 %d에 아무도 없음" % i); fails += 1; continue
			var c0: int = g.cash; var r: String = await brawl(120); say("근거지 %d: %s 체력 %d (돈 %+d) 부하 %s" % [i, r, g.health, g.cash - c0, B.men.values().map(func(m): return m.st)]); lost += int(r != "이김"); B.drop(); if g.job.size(): E._clear()
	say("끝남: %s, 가게 %d곳 하루 $%d, 진 싸움 %d, 이상 %d" % [B.deal, E.mine.size(), E.per_day(), lost, fails]); quit()
