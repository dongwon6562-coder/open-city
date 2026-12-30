extends SceneTree
## 핀치 패 근거지 네 곳을 봇이 진짜로 싸워 본다: -s tests/gang.gd -- 부하수 무기 [씨앗] [근거지]
var g; var H; var C; var W = load("res://scripts/world.gd"); var lp := Vector2.ZERO; var stuck := 0.0
func _initialize() -> void: _go.call_deferred()
func walk(p: Vector2) -> void:
	if C.blocked(g.px, g.pz, p.x, p.y, 1.0, g.me.y): p = C.trim(C.route(g.px, g.pz, p.x, p.y), g.px, g.pz)[0]
	var d := (p - Vector2(g.px, g.pz)).normalized(); var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f))
	if stuck > .8: H.stick = H.stick.rotated(1.3)
	if stuck > 2: stuck = 0
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var men := int(a[0]); var gun: String = a[1]; seed(int(a[2]) if a.size() > 2 else 1)
	C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start(); g.cash = 20000
	for i in 4: await physics_frame
	g.estate.mine["bar0"] = {held = 0.0, up = {}, boost = 0.0}; g.crew.settle("war"); var out := []
	for i in 4:
		if a.size() > 3 and int(a[3]) != i: continue
		if i == 3: for q in 3: g.crew.lairs[q] = true
		g.crew.men.clear(); for k in ["bruno", "dana", "theo"].slice(0, men): g.crew.men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}
		g.fight.give("bat"); g.fight.armor = 100; g.fight.ammo.pistol = 0; if gun != "bat": g.fight.give(gun, 60)
		g.fight.weapon = gun; g.health = 100.0; g.state = "play"; g.clear_stars()
		var s: Vector2 = g.crew.spots[i] if g.crew.spots.size() else Vector2.ZERO
		if g.crew.spots.is_empty(): g.crew.open_lairs(); s = g.crew.spots[i]
		g.respawn(Vector2(W.near(s.x, s.y + 45).x, W.near(s.x, s.y + 45).z)); var t := 0.0; var res := "시간 끝"; var n0 := 0
		while t < 150:
			await physics_frame; t += 1 / 60.0; H.stick = Vector2.ZERO; H.fire = false; H.guard = false; var me := Vector2(g.px, g.pz)
			stuck = stuck + 1 / 60.0 if me.distance_to(lp) * 60 < .7 else 0.0; lp = me
			if g.state == "down": res = "졌음"; break
			if g.crew.lairs.has(i) and i != 3 or g.crew.deal == "done": res = "이김"; break
			if g.crew.gang.is_empty(): walk(s); continue
			var fs: Array = g.crew.gang.foes.filter(func(f): return not f.ko and not f.gone); n0 = maxi(n0, fs.size()); if fs.is_empty(): continue
			fs.sort_custom(func(p, q): return Vector2(p.x, p.z).distance_to(me) < Vector2(q.x, q.z).distance_to(me)); var f = fs[0]; var l := Vector2(f.x, f.z).distance_to(me)
			if gun != "bat" and g.fight.ammo[gun] + g.fight.mag[gun] > 0:
				g.fight.weapon = gun; g.cam_yaw = atan2(f.x - g.px, f.z - g.pz); H.fire = l < 30
				if l > 22 or g.fight.lock == null: walk(Vector2(f.x, f.z))
			else:
				g.fight.weapon = "bat"
				if f.warn > 0 and f.warn < .2 and l < 2.2 and f.weapon != "pistol": H.guard = true
				elif l < 2: g.fight.attack()
				else: walk(Vector2(f.x, f.z))
		out.append("%d번 %s %d명 %.0f초 체력 %.0f 조끼 %.0f 별 %d" % [i, res, n0, t, g.health, g.fight.armor, g.stars]); g.crew.drop(); g.estate._clear(); g.health = 100.0; g.state = "play"; g.me.down = 0
	print("끝남 부하 %d %s: " % [men, gun], out); quit()
