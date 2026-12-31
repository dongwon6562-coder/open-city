extends SceneTree
## 운전감 검사: -s tests/feel.gd -- table(차마다 가속, 제동, 돌기를 길 종류마다 잰다. 옛 판도 됨)|traits|ground|dent|look 폴더
var g; var K; var C; var W; var bad := 0; const DT := 1 / 60.0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); seed(1)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.hud.set_process(false); g.auto_quality = false; g.start(); await f(3); K = g.cars; await call("t_" + a[0], a); print("실패 ", bad); quit(bad)

const AT := Vector2(760, 300) ## 넓은 부두. 차를 이 자리에 붙들어 두고 달리게 한다
func car(t: String, v := 0.0, on := 0, wet := 0.0):
	g.weather.wet = wet; var c = K.make(t, AT.x, AT.y, PI, "player"); K.list.assign([c]); g.car = c; c.driver = true; c.vz = -v; c.gear = 4 if v > 25 else 2; if on: c.set("on", on); c.set("held", true)
	return c
func go(c, thr: float, br: float, st: float, hand := false) -> void: c.thr = thr; c.brake = br; c.st = st; c.hand = hand; K.step(c, DT); c.x = AT.x; c.z = AT.y
func vel(c) -> float: return Vector2(c.vx, c.vz).length()
## [0→100km/h 초, 최고 km/h, 100→0 거리 m, 72km/h에서 끝까지 꺾었을 때 옆힘 m/s², 차가 옆으로 미끄러진 각도(도)]
func run(t: String, on := 0, wet := 0.0) -> Array:
	var c = car(t, 0, on, wet); var n := 0; var t100 := -1.0
	while n < 2400: go(c, 1, 0, 0); n += 1; if t100 < 0 and c.speed() > 27.8: t100 = n * DT
	var top: float = c.speed(); c = car(t, 27.8, on, wet); var d := 0.0; n = 0
	while c.speed() > .3 and n < 900: go(c, 0, 1, 0); d += c.speed() * DT; n += 1
	c = car(t, 20, on, wet); var lat := 0.0; var ang := 0.0; var dir := Vector2(c.vx, c.vz)
	for q in 90:
		go(c, .55, 0, 1); var nd := Vector2(c.vx, c.vz)
		if q > 30: lat = maxf(lat, absf(dir.angle_to(nd)) / DT * nd.length()); ang = maxf(ang, absf(rad_to_deg(nd.angle_to(c.fwd()))))
		dir = nd
	return [t100, top * 3.6, d, lat, ang]
func t_table(a) -> void:
	g.set_physics_process(false)
	for t in K.TYPES: if K.TYPES[t].get("cls", "") != "boat": for s in [["마른 길", 0, 0.0], ["젖은 길", 0, 1.0]] + ([["흙길", 1, 0.0], ["잔디", 2, 0.0], ["모래", 3, 0.0]] if a.size() < 2 else []): var r := run(t, s[1], s[2]); print("%s %s | %.1f | %.0f | %.1f | %.1f | %.1f" % [t, s[0], r[0], r[1], r[2], r[3], r[4]])
func t_traits(_a) -> void: # 구동 방식에 따라 밟았을 때 성격이 다르다
	g.set_physics_process(false); var F = load("res://scripts/feel.gd"); var res := {}
	for t in ["sedan", "sport"]:
		for thr in [0.35, 1.0]:
			var c = car(t, 20); var y0: float = c.yaw; var ang := 0.0
			for q in 45: go(c, thr, 0, 1); ang = maxf(ang, absf(rad_to_deg(Vector2(c.vx, c.vz).angle_to(c.fwd()))))
			res[t + str(int(thr))] = [absf(angle_difference(y0, c.yaw)), ang, c.speed()]
	print(res); ok(res.sedan1[0] < res.sedan0[0] * .93, "앞바퀴 굴림은 밟으면 덜 돌아감"); ok(res.sport1[1] >= res.sport0[1] + 1, "뒷바퀴 굴림은 밟으면 뒤가 더 흐름")
	var sp := 0; var sd := 0; var c2 = car("sport", 0, 2); for q in 60: go(c2, 1, 0, 0); sp += int(c2.spun)
	c2 = car("suv", 0, 2); for q in 60: go(c2, 1, 0, 0); sd += int(c2.spun)
	ok(sp > 20 and sd < 5, "잔디에서 스포츠카는 헛돌고 SUV는 안 헛돔 %d %d" % [sp, sd]); print(F.SOIL.size())
func t_ground(_a) -> void: # 진짜 지도에서 바닥 알아보기
	var F = load("res://scripts/feel.gd"); var bad_ := 0; var n := 0; var kinds := {}
	for e in W.edges: for u in [.3, .5, .7]: var p: Vector2 = e.at(e.len * u)[0]; n += 1; var k: int = F.ground(p.x, p.y, e.y_at(e.len * u) + .2); if k != int(e.dirt and e.way == null): bad_ += 1; kinds[e.k] = kinds.get(e.k, 0) + 1
	print("길 자리 %d 가운데 바닥이 다르게 나온 곳 %d %s" % [n, bad_, kinds]); ok(bad_ < n * .02, "포장길은 포장길, 흙길은 흙길")
	var cnt := [0, 0, 0, 0]; var eg := [null, null, null, null]
	for x in range(-4500, 4500, 60): for z in range(-4500, 4500, 60): if W.land(x, z) > .6: var k2: int = F.ground(x, z, W.land(x, z)); cnt[k2] += 1; eg[k2] = Vector2(x, z)
	print("땅 전체 ", cnt, " 보기 ", eg); ok(cnt.min() > 20, "네 가지 바닥이 다 있음")
	var t0 := Time.get_ticks_usec(); for i in 2000: F.ground(i * 2.0 - 2000, 100, 5)
	var us := (Time.get_ticks_usec() - t0) / 2000.0; ok(us < 60, "한 번에 %.1f마이크로초" % us)
func t_dent(_a) -> void: # 부딪힌 자리에 따라 달라지고, 고치면 돌아온다
	g.set_physics_process(false); var F = load("res://scripts/feel.gd")
	for side in [1.0, -1.0]:
		var c = car("sedan", 16); var r: Vector2 = Vector2(-c.fwd().y, c.fwd().x) * side; var n: Vector2 = -(c.fwd() * .8 + r * .6); K._dent(c, 20, null, n.x, n.y); var y0: float = c.yaw; for q in 60: go(c, .4, 0, 0)
		var turn := angle_difference(y0, c.yaw); print("%s 앞 부딪힘: 틀어짐 %.2f 1초에 %+.3f 돎, 앞 %.2f" % ["오른쪽" if side > 0 else "왼쪽", c.bent, turn, c.dmg.r]); ok(signf(turn) == -side and absf(turn) > .04 and absf(turn) < .35, "맞은 쪽으로 쏠림")
		var held_ := 0.0; c.bent = .55 * side; for q in 120: go(c, .5, 0, clampf(c.w * 2.5, -1, 1)); held_ = absf(c.w)
		ok(held_ < .12, "핸들로 버틸 수 있음 %.2f" % held_); c.fix(); ok(c.bent == 0, "고치면 돌아옴")
	var top := []
	for d in [0.0, .5, 1.0]:
		var c = car("sedan"); c.dmg.r = d; var t := 0.0; while c.speed() < 20 and t < 20: go(c, 1, 0, 0); t += DT
		top.append(t)
	print("앞 부서짐 0, .5, 1일 때 72km/h까지 ", top); ok(top[0] < top[1] and top[1] < top[2] and top[2] < 9, "부서질수록 느리지만 달릴 수는 있음")
	g.set_physics_process(true); g.clear_stars(); var cc = car("sedan", 12); cc.hp = cc.spec.hp * .2; var cough := 0
	for q in 600: cc.x = AT.x; cc.z = AT.y; g.hud.gas = 1.0; await physics_frame; cough += int(cc.cough > 0)
	ok(cough > 20 and cough < 300, "많이 다치면 엔진이 쿨럭임 %d/600" % cough)
func t_look(a) -> void: # 사진: look 폴더 dirt,grass,sand,wet
	DirAccess.make_dir_recursive_absolute(a[1]); var F = load("res://scripts/feel.gd")
	for k in a[2].split(","):
		var want: int = {dirt = 1, grass = 2, sand = 3, wet = 0}[k]; var at := Vector2.ZERO; var yaw := 0.0
		if want == 0:
			for e in W.edges:
				var m: Vector2 = e.at(e.len / 2)[0]
				if e.k == "main" and e.len > 150 and absf(m.x) < 300 and absf(m.y) < 500: var l = e.at(e.len * .2); at = l[0]; yaw = atan2(l[1].x, l[1].y); break
		else:
			for i in 60000: # 곧게 50m가 같은 바닥이고 평평한 곳
				var p := Vector2(randf_range(-3500, 3500), randf_range(-3500, 3500)); if W.land(p.x, p.y) < .8 or F.ground(p.x, p.y, W.land(p.x, p.y)) != want: continue
				yaw = randf() * TAU; var good := true; var h: float = W.land(p.x, p.y)
				for q in 9: var u := p + Vector2(sin(yaw), cos(yaw)) * q * 6.0; good = good and F.ground(u.x, u.y, W.land(u.x, u.y)) == want and absf(W.land(u.x, u.y) - h) < 2.5
				if good: at = p; break
		RenderingServer.render_loop_enabled = false; g.weather.wet = 1.0 if k == "wet" else 0.0; g.respawn(at); C.stream(at.x, at.y, true); await f(40); g.people.list.assign([g.me]); K.list.clear()
		var c = K.make("suv" if k != "wet" else "sport", at.x, at.y, yaw, "park"); c.lock = false; g.me.x = c.x + 2; g.me.z = c.z; g.px = g.me.x; g.pz = g.me.z; g.toggle_car(); await f(90); c.x = at.x; c.z = at.y; c.yaw = yaw; c.vx = sin(yaw) * 14; c.vz = cos(yaw) * 14; g.cam_yaw = yaw + .5; g.cam_free = 9
		if k == "wet": g.weather.wet = 1.0
		for q in 70: c.thr = 1; g.hud.gas = 1.0; g.hud.steer = .35 if q > 40 else 0.0; await physics_frame
		if g.cam.attributes: g.cam.attributes = null
		print(k, " ", at, " 바닥 ", c.on, " 속도 ", c.speed(), " 헛돎 ", c.spun, " 차 ", Vector3(c.x, c.y, c.z), " 땅 ", W.land(c.x, c.z), " 화면 ", g.cam.global_position, " 입자 ", g._fx.size(), " 다침 ", c.hp); RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[1], k])
func t_far(_a) -> void: # 멀리 가도 차와 사람 그림의 범위가 따라온다
	for p in [Vector2(1638, -3370), Vector2(-3432, 1025), Vector2(20, 60)]:
		g.respawn(p); await f(60); var c = K.make("suv", g.px + 3, g.pz, 0, "park"); await f(5); var v := Vector3(c.x, c.y, c.z); var m: MultiMesh = K._mm.suv[0][0]; ok(m.custom_aabb.has_point(v) and g._fxm.custom_aabb.has_point(v) and g.people._blob.custom_aabb.has_point(v), "%s에서 그려지는 범위 안" % p)

## 다른 차(경찰차, 거리의 차)도 바닥과 비와 고장을 탄다
func t_others(_a) -> void:
	g.set_physics_process(false); g.px = AT.x + 8; g.pz = AT.y; var r := {}
	for m in ["police", "traffic", "race"]: for s in [["dry", 0, 0.0, 0.0], ["wet", 0, 1.0, 0.0], ["dirt", 1, 0.0, 0.0], ["broken", 0, 0.0, 1.0]]:
		var ty: String = {police = "police", traffic = "sedan", race = "sport"}[m]; var one := func(v: float): var c = car(ty, v, s[1], s[2]); c.mode = m; c.dmg.r = s[3]; g.car = null; return c
		var c = one.call(0.0); var t := 0.0; while c.speed() < 20 and t < 20: go(c, 1, 0, 0); t += DT
		c = one.call(27.8); var d := 0.0; while c.speed() > .3 and d < 300: go(c, 0, 1, 0); d += c.speed() * DT
		c = one.call(20.0); var ang := 0.0; for q in 60: go(c, .5, 0, 1); ang = maxf(ang, absf(rad_to_deg(Vector2(c.vx, c.vz).angle_to(c.fwd()))))
		r[m + s[0]] = [t, d, ang]; print("%s %s: 72km/h까지 %.1f초, 100에서 멈추기 %.0fm, 미끄러진 각도 %.0f도" % [m, s[0], t, d, ang])
	for m in ["police", "traffic", "race"]: ok(r[m + "wet"][1] > r[m + "dry"][1] * (1.08 if m != "race" else 1.03) and r[m + "wet"][2] > r[m + "dry"][2] + (2 if m != "race" else .5) and r[m + "dirt"][1] > r[m + "dry"][1] * 1.08 and r[m + "broken"][0] > r[m + "dry"][0] * 1.2, m + " 비와 흙길에서 미끄러지고 부서지면 느림")
