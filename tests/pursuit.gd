extends SceneTree
## 추격전 검사: -s tests/pursuit.gd -- tyre|spike|chase 별 [차] [씨앗]|hide|nerves|fps(화면 필요, 옛 판도 됨)
var g; var K; var C; var P; var W = load("res://scripts/world.gd"); var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: g.people.list.assign([g.me]); K.list.clear(); g.clear_stars(); g.law.known = {}; g.health = 100; g.car = null; g.me.hidden = false; (P.clear() if P else null)
func ride(t: String, at: Vector2, yaw: float): # 차를 만들어 탄다
	g.respawn(at); calm(); var m = K.make(t, at.x, at.y, yaw, "park"); m.lock = false; g.me.x = m.x + 2; g.me.z = m.z; g.px = g.me.x; g.pz = g.me.z; g.toggle_car(); await f(90); m.x = at.x; m.z = at.y; m.yaw = yaw; return m
func long_edge(): # 도심의 길고 곧은 큰길
	var e = null
	for q in W.edges: if q.k == "main" and q.len > 150 and absf(q.at(q.len / 2)[0].x) < 300 and absf(q.at(q.len / 2)[0].y) < 500 and (e == null or q.len > e.len): e = q
	return e
func _go() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); seed(int(a[3]) if a.size() > 3 else 1)
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.hud.set_process(false); g.auto_quality = false
	while a[0] == "fps" and g.ready_k < 1 and Time.get_ticks_msec() < 120000: await process_frame # 진짜처럼 준비 화면을 다 기다린다. 건너뛰면 셰이더 준비가 달리는 중에 겹쳐 1~2초씩 멈춘다
	if a[0] == "fps": print("달리기 준비 %.1f초, 도시를 그린 뒤 %.1f초, 셰이더 밀림 %s" % [Time.get_ticks_msec() / 1000.0, (Time.get_ticks_msec() - g.get("_shown")) / 1000.0, root.get_node("City").get("rush")])
	g.start(); await f(3); K = g.cars; P = g.get("pursuit")
	await call("t_" + a[0], a); print("실패 ", bad); quit(bad)

func t_tyre(_a) -> void: # 터진 바퀴
	g.set_physics_process(false); var res := []
	for flat in [0, 1, 2, 3, 15]: # 넓은 부두에서 곧게 달린다
		var c = K.make("sedan", 760, 300, PI, "player"); K.list.assign([c]); c.flat = flat; c.vz = -18; var yaw0: float = c.yaw; var top := 0.0
		for q in 60: c.thr = .5; c.st = 0; c.x = 760; c.z = 300; K.step(c, 1 / 60.0)
		var turn := angle_difference(yaw0, c.yaw); c.yaw = PI; c.vx = 0; c.vz = -18; c.w = 0
		for q in 900: c.thr = 1; c.st = 0; c.w = 0; c.yaw = PI; c.vx = 0; c.x = 760; c.z = 300; K.step(c, 1 / 60.0); top = maxf(top, c.speed())
		res.append([turn, top]); print("바퀴 %2d: 1초에 %+.2f 돌고 최고 %.0fkm/h" % [flat, turn, top * 3.6])
	ok(absf(res[0][0]) < .02, "멀쩡하면 곧게 감"); ok(res[1][0] < -.08 and res[2][0] > .08, "터진 쪽으로 쏠림"); ok(res[4][1] < res[1][1] and res[1][1] < res[0][1], "많이 터질수록 느림"); ok(res[4][1] > 12, "다 터져도 움직임")
	var d = K.make("sedan", 760, 300, PI, "player"); d.flat = 5; d.fix(); ok(d.flat == 0, "수리하면 새 바퀴")
	var n := 0; g.me.x = 760; g.me.z = 312; for q in 60: d.flat = 0; P.shot(d, Vector2(759, 312), Vector2(0, -1), g.me); n += int(d.flat > 0)
	ok(n > 8 and n < 40, "바퀴를 쏘면 가끔 터짐 (60발에 %d번)" % n)

func t_spike(_a) -> void:
	var e = long_edge(); var i := 0
	for lane in [0.0, 1.0]: # 못판 위로, 그리고 빈 끝으로
		var l0 = e.at(20); var m = await ride("sedan", l0[0], atan2(l0[1].x, l0[1].y)); g.heat = 3; g._set_stars(3); var l = e.at(110); var u: Vector2 = l[1]; var r := Vector2(-u.y, u.x); var half := maxf(e.w - 1.35, 2.2); P.lay(l[0] + r * (e.w - half), r, half, 1.0)
		var off: float = 0.0 if lane == 0.0 else -(e.w - 1.1); var seen := 0.0
		for q in 420:
			var s := 25.0 + q * .33; if s > e.len - 20: break
			var v = e.at(s); var side := Vector2(-v[1].y, v[1].x) * off; m.x = v[0].x + side.x; m.z = v[0].y + side.y; m.y = C.ground(m.x, m.z); m.yaw = atan2(v[1].x, v[1].y); m.vx = v[1].x * 20; m.vz = v[1].y * 20; g.stars = 3; g.health = 100; K.list = K.list.filter(func(c): return c == m); if P.strips.size(): seen = maxf(seen, P.strips[0].k)
			await physics_frame
		if lane == 0.0: ok(m.flat > 0, "못판을 밟으면 터짐 (%d개)" % P.count(m)); ok(seen > .9, "다가가면 펴짐"); ok(P.strips.is_empty(), "지나가면 걷음")
		else: ok(m.flat == 0, "끝으로 비키면 안 터짐")
	var got := 0; var K0: int = K._blocks
	for q in 60: K.list = K.list.filter(func(c): return c == g.car); g.stars = 4; g.seen = true; var v = e.at(20 + fmod(q * 7.0, e.len - 40)); g.car.x = v[0].x; g.car.z = v[0].y; g.px = v[0].x; g.pz = v[0].y; g.car.vx = v[1].x * 20; g.car.vz = v[1].y * 20; P.strips.clear(); K._roadblock(); got += P.strips.size()
	ok(got > 3, "길막이가 못판과 차벽을 번갈아 씀 (%d/%d)" % [got, K._blocks - K0])

func t_chase(a) -> void: # 저절로 도망치는 차를 쫓게 하고 센다
	var s := int(a[1]); var e = long_edge(); var l = e.at(20); var m = await ride(a[2] if a.size() > 2 else "sedan", l[0], atan2(l[1].x, l[1].y)); K.join_lane(m); g.heat = s + .5; g._set_stars(s); var slot := {}; var spins := 0; var was := 0.0; var close := 0.0; var box := 0.0; var hits := 0; var wh := 0.0; var pops := 0; var cop := 0; var go := 0.0; var fl := 0
	for q in 3600:
		if g.car != m: break
		m.mode = "flee"; K.drive_lane(m, 1 / 60.0); m.mode = "player"; g.hud.steer = m.st; g.hud.gas = m.thr; g.hud.brake = m.brake; g.stars = s; g.heat = s + .5; g.health = 100; m.hp = maxf(m.hp, m.spec.hp * .6); g.bust = 0; if q % 600 == 0: m.flat = 0; fl = 0
		await physics_frame
		if m.slip > was + .5: spins += 1
		was = m.slip; if m.hit_t > wh + .05: hits += 1
		wh = m.hit_t; go += absf(m.speed()); var n := 0
		if P.count(m) > fl: pops += P.count(m) - fl; fl = P.count(m)
		for c in K.list: if c.mode == "police" and not c.dead: cop += int(c.slip > .9); if c.slot != "": slot[c.slot] = slot.get(c.slot, 0) + 1; if Vector2(c.x - m.x, c.z - m.z).length() < 14: n += 1
		if q % 300 == 0 and OS.has_environment("LOOK"):
			var o := []; for c in K.list: if c.mode == "police": o.append("%dm %.0f/%.0f %s%s%s" % [Vector2(c.x - m.x, c.z - m.z).length(), c.speed(), c.thr * 10, c.slot, " 못감%.1f" % c.stuck if c.stuck > .1 else "", " 뒤로" if c.rev > 0 else " 막" if c.hold > 0 else " 내림" if c.officer else ""])
			print("%2d초 나 %.0f 봄%s 놓침%.0f | %s" % [q / 60, m.speed(), g.seen, g.unseen, "; ".join(o)])
		close += int(n > 0); box += int(n > 2)
	print("별 %d: 평균 %.0fkm/h, 가까이 %.0f%%, 셋 이상 둘러쌈 %.0f%%, 부딪힘 %d, 내가 돌아감 %d, 경찰이 돌아감 %d, 터짐 %d, 자리 %s" % [s, go / 3600 * 3.6, close / 36, box / 36, hits, spins, cop, pops, slot])
	ok(close > 700, "경찰이 따라붙음"); if s >= 3: ok(slot.size() >= 3, "자리를 나눔")

func t_nerves(_a) -> void:
	var e = long_edge(); g.respawn(e.at(e.len / 2)[0] + Vector2(6, 0)); calm(); var kinds := {}; var moved := 0
	for q in 14: var l = K.lane_at(e, 1.0 if q % 2 else -1.0, 20 + q * 13, e.lane()); if 20 + q * 13 < e.len - 20: var c = K.make("sedan", l[0].x, l[0].y, atan2(l[1].x, l[1].y), "traffic"); K.join_lane(c)
	await f(60); g.people.scare(g.px, g.pz, 90)
	for c in K.list: if c.panic > 0: kinds[c.nerve] = 1
	ok(kinds.size() >= 2, "겁먹는 모습이 여러 가지 %s" % [kinds.keys()]); var fast := 0.0
	for q in 300: await physics_frame; for c in K.list: fast = maxf(fast, absf(c.speed()) if c.panic > 0 else 0.0)
	ok(fast > 13, "달아나는 차가 빨라짐 (%.0fkm/h)" % (fast * 3.6)); var c = K.make("sedan", g.px + 8, g.pz, 0, "traffic"); K.join_lane(c); c.slump = 3.2; c.side = 1; await f(260); ok(not c.driver and c.mode == "park" or c.gone, "쓰러진 운전자의 차는 멈춤")

func t_hide(_a) -> void:
	var e = long_edge(); var o: Vector2 = e.at(60)[0]; var m = await ride("sedan", o, 0); g.heat = 2; g._set_stars(2); g.seen = true; g.law.learn(); ok(g.law.match_car(), "경찰이 차를 앎"); g.seen = false; g.last_seen = o
	ok(P.sight(55.0) == 55.0, "아는 차는 멀리서도 알아봄"); m.color = Color("#123456"); m.vx = 0; m.vz = 0; ok(P.disguised() and P.sight(55.0) < 16, "색이 바뀌면 가까이 와야 앎"); m.yaw = PI / 2; m.vx = 25; ok(P.sight(55.0) > 30, "과속하면 들킴"); m.vx = 0
	# 골목: 길에서 떨어진 빈 땅
	var at := Vector2.INF
	for q in 4000: var v := o + Vector2(randf_range(-200, 200), randf_range(-200, 200)); g.px = v.x; g.pz = v.y; if C.ground(v.x, v.y) > 1.0 and P.off_road() and C.hits(v.x, v.y, 3.0, C.ground(v.x, v.y) + .5).is_empty() and not C.solid_at(v.x, v.y, C.ground(v.x, v.y) + 1.0): at = v; break
	ok(at != Vector2.INF, "숨을 골목이 있음"); m = await ride("sedan", at, 0); K.list.assign([m]); g.heat = 2; g._set_stars(2); g.last_seen = o; g.law.known = {}
	for q in 130: K.list.assign([m]); g.chase.clear(); m.vx = 0; m.vz = 0; await physics_frame
	ok(P.hidden() and m.hush, "멈추면 시동을 끄고 숨음"); ok(P.status() == "숨는 중", "화면에 보임"); var n := 0
	while g.stars > 0 and n < 2400: K.list.assign([m]); g.chase.clear(); await physics_frame; n += 1
	ok(g.stars == 0, "숨어서 %.0f초 뒤 풀림" % (n / 60.0)); await f(3); ok(not m.hush, "풀리면 시동이 다시 걸림")
	# 정비소에서 색 바꾸기
	g.heat = 2; g._set_stars(2); g.seen = false; g.cash = 1000; m.flat = 3; g.shops.open_bay(); g.shops._repair(); ok(g.stars == 0 and m.flat == 0, "정비소에서 색을 바꾸면 풀림")

func t_fps(_a) -> void: # 별 넷으로 도심을 달아나며 화면 속도를 잰다
	var e = long_edge(); var l = e.at(20); var m = await ride("sedan", l[0], atan2(l[1].x, l[1].y)); K.join_lane(m); for q in 200: await process_frame
	g.heat = 4.5; g._set_stars(4); var t0 := Time.get_ticks_usec(); var last := t0; var n := 0; var slow := []; var cops := 0; var big := []; var PM := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]; var pc := PM.map(func(k): return int(Performance.get_monitor(k))); var sum := pc.duplicate()
	while last - t0 < 45000000 and g.car == m:
		m.mode = "flee"; K.drive_lane(m, 1 / 60.0); m.mode = "player"; g.hud.steer = m.st; g.hud.gas = m.thr; g.hud.brake = m.brake; g.stars = 4; g.heat = 4.5; g.health = 100; m.hp = m.spec.hp; g.bust = 0; g.seen = true
		if n % 600 == 0 and m.get("flat"): m.fix()
		await process_frame; var now := Time.get_ticks_usec(); n += 1; if now - last > 50000: slow.append((now - last) / 1000); if now - last > 180000: big.append("%.1f초에 %dms(파이프라인 화면·모양·표면·그리기·특화 %s, 자리 %d,%d, 도는 시간 %.0f, %s, 부르기 %d, 짓는 조각 %d)" % [(now - t0) / 1e6, (now - last) / 1000, range(5).map(func(k): return int(Performance.get_monitor(PM[k])) - pc[k]), g.px, g.pz, g.clock, C.DOING[clampi(C.at, 0, C.DOING.size() - 1)], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), C.live.values().filter(func(e): return e.job >= 0).size()])
		last = now; pc = PM.map(func(k): return int(Performance.get_monitor(k))); cops += K.list.filter(func(c): return c.mode == "police").size()
	print("달리기 추격 %.1f fps, 경찰차 평균 %.1f대, 0.05초 넘은 화면 %d, 가장 느림 %dms" % [n * 1e6 / (last - t0), float(cops) / n, slow.size(), slow.max() if slow else 0]); print("달리기 파이프라인 모두 ", range(5).map(func(k): return pc[k] - sum[k])); print("달리기 멈칫 ", big.slice(0, 10))
func t_cost(a) -> void: # 추격 때 놀이 계산에 드는 시간: cost [별]
	var e = long_edge(); var l = e.at(20); var m = await ride("sedan", l[0], atan2(l[1].x, l[1].y)); K.join_lane(m); for q in 120: await physics_frame
	var st := int(a[1]) if a.size() > 1 else 4; var P1 := []; var P2 := []; var n := 0; g.heat = st + .5; g._set_stars(st)
	while n < 1500 and g.car == m:
		m.mode = "flee"; K.drive_lane(m, 1 / 60.0); m.mode = "player"; g.hud.steer = m.st; g.hud.gas = m.thr; g.hud.brake = m.brake; g.stars = st; g.heat = st + .5; g.health = 100; m.hp = m.spec.hp; g.bust = 0; g.seen = st > 0
		await physics_frame; await process_frame; n += 1; P1.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000); P2.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
	P1.sort(); P2.sort(); print("계산 별%d: 화면 중간 %.1f 95%% %.1fms, 놀이 중간 %.1f 95%% %.1fms, 차 %d 사람 %d" % [st, P1[n / 2], P1[n * 19 / 20], P2[n / 2], P2[n * 19 / 20], K.list.size(), g.people.list.size()])
func t_why(_a) -> void: # 추격 중에 하나씩 빼 가며 무엇이 느린지 잰다(화면 필요)
	var e = long_edge(); var l = e.at(20); var m = await ride("sedan", l[0], atan2(l[1].x, l[1].y)); K.join_lane(m); var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); g.hud.set_process(true)
	physics_frame.connect(func(): if g.car == m: m.mode = "flee"; K.drive_lane(m, 1 / 60.0); m.mode = "player"; g.hud.steer = m.st; g.hud.gas = m.thr; g.hud.brake = m.brake; g.stars = 4; g.heat = 4.5; g.health = 100; m.hp = m.spec.hp; g.bust = 0; g.seen = true; m.flat = 0)
	g.heat = 4.5; g._set_stars(4); for q in 1200: await physics_frame
	var modes := ["그대로", "작은 화면", "그림자 빼고", "차 빼고", "사람 빼고", "HUD 빼고", "빛 번짐 빼고", "불빛 빼고", "계산 멈춤"]; var R := {}; var lamp := [false]
	RenderingServer.frame_pre_draw.connect(func(): if lamp[0]: RenderingServer.global_shader_parameter_set("lamp_o", Vector4.ZERO))
	for round in 3:
		for k in modes:
			g.set_quality(2); g.cars.visible = true; g.people.visible = true; g.hud.visible = true; lamp[0] = false; g.set_physics_process(true)
			match k:
				"작은 화면": root.scaling_3d_scale = .3
				"그림자 빼고": g.sun.shadow_enabled = false
				"차 빼고": g.cars.visible = false
				"사람 빼고": g.people.visible = false
				"HUD 빼고": g.hud.visible = false
				"빛 번짐 빼고": g.env.glow_enabled = false
				"불빛 빼고": lamp[0] = true
				"계산 멈춤": g.set_physics_process(false)
			for q in 12: await process_frame
			var t0 := Time.get_ticks_usec(); var was := t0; var r: Array = R.get_or_add(k, [0, 0.0, 0.0, 0.0, 0.0, 0, []])
			while was - t0 < 3000000:
				await process_frame; var now := Time.get_ticks_usec(); r[6].append((now - was) / 1000.0); was = now; r[0] += 1; r[1] += RenderingServer.viewport_get_measured_render_time_cpu(vp); r[2] += RenderingServer.viewport_get_measured_render_time_gpu(vp); r[3] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000; r[4] += RenderingServer.get_frame_setup_time_cpu(); r[5] += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for k in R: var r: Array = R[k]; var n := float(r[0]); r[6].sort(); print("달리기 %s: %.1ffps 중간 %.1fms 느린5%% %.1fms, 그리기CPU %.1f GPU %.1f 준비 %.1f 놀이 %.1fms 호출 %d" % [k, n / 9.0, r[6][n / 2], r[6][int(n * .95)], r[1] / n, r[2] / n, r[4] / n, r[3] / n, r[5] / n])
