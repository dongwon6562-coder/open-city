extends SceneTree
## 봇이 미션 6개를 실제 조작 입력(가속, 핸들, 이동)으로 끝까지 해본다.
## godot --headless --path . --fixed-fps 60 -s tests/bot.gd [-- 시작미션 끝미션 씨앗]
var g; var H; var C; var t := 0.0; var log_t := 0.0; var last := ""; var stuck := 0.0; var rev := 0.0; var fails := 0; var path := PackedVector2Array(); var pt := 0.0; var end := 6; var cur := 0; var worst := 0.0; var stats := {}
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); root.get_node("Sfx").enabled = false
	DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false
	seed(int(a[2]) if a.size() > 2 else 1); cur = int(a[0]) if a.size() > 0 else 0; end = int(a[1]) if a.size() > 1 else 6
	g.mi = cur; g._spawn_npc(); g.start(); if cur > 0: g.respawn(g.missions[cur].at + Vector2(0, 6))
	physics_frame.connect(_tick)
func aim(p: Vector2) -> float:
	var d := p - Vector2(g.px, g.pz); var y: float = g.car.yaw if g.car else g.me.yaw; var f := Vector2(sin(y), cos(y)); return atan2(f.x * d.y - f.y * d.x, f.dot(d))
func walk(p: Vector2) -> void:
	if C.blocked(g.px, g.pz, p.x, p.y, 1.0):
		var w: PackedVector2Array = C.trim(C.route(g.px, g.pz, p.x, p.y), g.px, g.pz); p = w[0]
	var d := (p - Vector2(g.px, g.pz)).normalized(); var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f))
	if stuck > .8: H.stick = H.stick.rotated(1.3)
	if stuck > 2: stuck = 0
func drive(p: Vector2, dt: float, stop := true) -> void:
	pt -= dt
	if pt <= 0: pt = .8; path = C.route(g.px, g.pz, p.x, p.y)
	var me := Vector2(g.px, g.pz)
	path = C.trim(path, g.px, g.pz)
	var q := path[0]; var v: float = g.car.speed(); var want := 26.0
	if path.size() == 1 or me.distance_to(p) < 25: q = p; want = clampf((me.distance_to(p) - 3) * .8, 2, 26) if stop else 24.0
	elif q.distance_to(me) < 32: want = 10
	var an := aim(q)
	if absf(an) > .6: want = 7
	H.steer = clampf(an * 2, -1, 1); H.gas = 1.0 if v < want else 0.0; H.brake = 1.0 if v > want + 2 else 0.0
	if rev > 0: rev -= dt; H.gas = 0; H.brake = 1; H.steer = -H.steer
	elif stuck > 1.5: rev = 1.4; stuck = 0
func _tick() -> void:
	var dt := 1.0 / 60; t += dt; worst = maxf(worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	if g.car == null and g.me.y < -1 or not is_finite(g.px): print("버그: 위치 이상 ", g.px, g.me.y); quit(1)
	H.stick = Vector2.ZERO; H.gas = 0; H.brake = 0; H.steer = 0
	stuck = stuck + dt if (absf(g.car.speed()) if g.car else Vector2(g.me.x, g.me.z).distance_to(stats.get("p", Vector2.ZERO)) * 60) < .7 else 0.0; stats.p = Vector2(g.me.x, g.me.z)
	if g.mi > cur: print("미션 %d 성공 (%.0f초, 돈 %d, 별 %d)" % [cur + 1, t, g.cash, g.stars]); cur = g.mi
	if cur >= end: print("통과. 프레임당 계산 평균 %.1fms, 실패 재시도 %d" % [stats.ms / stats.n, fails]); quit(0); return
	var now := Time.get_ticks_usec(); stats.n = stats.get("n", 0) + 1; stats.t0 = stats.get("t0", now); stats.ms = (now - stats.t0) / 1000.0
	log_t -= dt
	if log_t < 0 and OS.has_environment("TRACE"): log_t = float(OS.get_environment("TRACE")); print("%.0fs m%d.%d (%.0f,%.0f) v%.0f hp%.0f/%.0f 별%d 타이머%.0f 목표%s %s path%s" % [t, g.active + 1, g.si, g.px, g.pz, g.car.speed() if g.car else 0.0, g.car.hp if g.car else -1.0, g.health, g.stars, g.timer, g.target, H.objective, path.slice(0, 2)])
	if t > float(OS.get_environment("MAXT") if OS.has_environment("MAXT") else "900"): print("시간 초과: 미션 ", cur + 1, " 단계 ", g.si, " ", H.objective); quit(1); return
	if H._title == "미션 실패" and H._title_t > 3.45: H._title_t = 0; fails += 1; print("  실패: ", H._sub, " (%.0f초, 미션 %d)" % [t, cur + 1])
	if g.state != "play": return
	if g.active < 0:
		var p: Vector2 = g.missions[g.mi].at
		if g.stars > 0: _flee(dt); return
		if g.car and Vector2(g.px, g.pz).distance_to(p) < 13 and absf(g.car.speed()) < 6: g.toggle_car()
		elif g.car: drive(p, dt)
		elif Vector2(g.px, g.pz).distance_to(p) > 60 and g.nearest_car(): g.toggle_car()
		else: walk(p)
		return
	var s: Dictionary = g.step_data()
	match s.t:
		"say": g.skip_line()
		"car":
			if g.car and g.car != g.mcar: g.toggle_car()
			elif g.nearest_car() == g.mcar: g.toggle_car()
			else: walk(Vector2(g.mcar.x, g.mcar.z))
		"goto":
			if not g.car: 
				if g.nearest_car() and (not s.get("car", false) or g.nearest_car() == g.mcar): g.toggle_car()
				else: walk(g.target if s.get("car", false) else _car_near())
			else:
				if Vector2(g.px, g.pz).distance_to(s.at) < 9 and not s.has("race") and absf(g.car.speed()) < 5 and not s.get("car", false): g.toggle_car()
				else: drive(s.at, dt, not s.has("race"))
		"wreck":
			if not g.car: 
				if g.nearest_car(): g.toggle_car()
				else: walk(_car_near())
			else:
				var m := Vector2(g.mcar.x, g.mcar.z)
				if m.distance_to(Vector2(g.px, g.pz)) < 25: H.steer = clampf(aim(m) * 2, -1, 1); H.gas = 1; rev = 1.0 if stuck > 1.5 else rev; stuck = 0.0 if stuck > 1.5 else stuck
				else: drive(m, dt, false)
				if rev > 0: rev -= dt; H.gas = 0; H.brake = 1
		"lose": _flee(dt)
func _car_near() -> Vector2:
	var b := Vector2(g.px + 10, g.pz); var bd := 1e9
	for c in g.cars.list:
		var d := Vector2(c.x - g.px, c.z - g.pz).length()
		if not c.dead and c.mode in ["park", "traffic"] and d < bd: bd = d; b = Vector2(c.x, c.z)
	return b
var ft = null
func _flee(dt: float) -> void:
	if not g.car: 
		if g.nearest_car(): g.toggle_car()
		else: walk(_car_near())
		return
	if ft == null or Vector2(g.px, g.pz).distance_to(ft) < 25: 
		for _q in 30:
			ft = Vector2(C.road(randi() % 9), C.road(randi() % 9) + 30); if ft.distance_to(Vector2(g.px, g.pz)) > 200 and C.node_ok(roundi(ft.x / 84) + 4, 0): break
	drive(ft, dt, false)
