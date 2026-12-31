extends SceneTree
## 넓은 도시 확인: godot --path . -s tests/world.gd -- 출력폴더 장면,장면 [시각]
## 출력폴더가 "-" 이면 그리지 않고 조각마다 만드는 시간과 길 찾기만 잰다
var g; var W = load("res://scripts/world.gd")
## 이름 -> [카메라 자리(y는 땅 위 높이), 바라보는 곳]. 길 위 장면은 _road가 만든다
func _views() -> Dictionary:
	var T = load("res://scripts/town.gd"); var S = W.sites
	return {
		car00 = _cars(Vector2(280, -330), 0), car01 = _cars(Vector2(280, -330), 0), car02 = _cars(Vector2(280, -330), 0), car03 = _cars(Vector2(280, -330), 0), car10 = _cars(Vector2(280, -330), 1), car11 = _cars(Vector2(280, -330), 1), car12 = _cars(Vector2(280, -330), 1), car13 = _cars(Vector2(280, -330), 1), car20 = _cars(Vector2(280, -330), 2), car21 = _cars(Vector2(280, -330), 2), car22 = _cars(Vector2(280, -330), 2), car23 = _cars(Vector2(280, -330), 2), lawn = [Vector3(-30, 1.8, -260), Vector3(-60, 2.5, -300)], woods = [Vector3(700, 1.8, -900), Vector3(740, 4, -930)], face1 = _face(Vector2(-230, 280)), face2 = _face(T.start), face3 = _face(Vector2(80, 60)),
		start = _road(T.start, 1.0, 5.5, 2.2), old = _road(Vector2(-230, 280), 1.0, 4.0, 1.8), row = _road(Vector2(280, -330), 1.0, 4.0, 1.8), sub = _road(Vector2(-1050, -900), 1.0, 4.0, 2.0), mid = _road(Vector2(-900, -200), 1.0, 4.0, 1.8), fact = _road(Vector2(720, 420), 1.0, 4.0, 2.0), hill = _road(Vector2(1080, -950), 1.0, 4.0, 2.4), beach = _road(Vector2(150, 1130), 1.0, 4.0, 1.8), plaza = _road(Vector2(S.plaza[0], S.plaza[1] + 30), -1.0, -14.0, 2.2),
		hw = _hw(0), hw2 = _hw(1), ramp = _hw(2), span = _span(1.0, 0.0), onspan = _span(0.0, 3.0), college = [Vector3(S.college[0] - 50, 9, S.college[1] + 95), Vector3(S.college[0], 9, S.college[1])], pond = [Vector3(S.pond[0] + 36, 3, S.pond[1] + 40), Vector3(S.pond[0] - 6, 1, S.pond[1])], light = [Vector3(S.light[0] - 40, 6, S.light[1] + 26), Vector3(S.light[0], 12, S.light[1])], crane = [Vector3(S.crane0[0] + 46, 5, S.crane0[1] - 40), Vector3(S.crane0[0], 14, S.crane0[1])],
		fun = [Vector3(330, 6, 1160), Vector3(400, 16, 1250)], stad = [Vector3(S.stad[0] + 120, 16, S.stad[1] - 80), Vector3(S.stad[0], 6, S.stad[1])], air = [Vector3(S.tower[0] + 70, 8, S.tower[1] + 40), Vector3(S.term[0], 8, S.term[1])],
		gun1 = _door("gun1"), haul = _door("haul"), arena = _door("arena"), home3 = _door("home3"), home1 = _door("home1"), home4 = _door("home4"),
		sky = [Vector3(-560, 60, 560), Vector3(40, 60, 60)], sky2 = [Vector3(1200, 25, -1180), Vector3(0, 0, -100)], sky3 = [Vector3(60, 160, 980), Vector3(20, 20, 0)], coast = _road(Vector2(-1400, -330), 1.0, 4.0, 2.2), coast2 = _road(Vector2(1400, -600), 1.0, 4.0, 2.2), coast3 = _road(Vector2(-1235, 560), -1.0, -4.0, 2.2), hwend = _road(Vector2(-1290, 1290), 1.0, 20.0, 3.0), hwend2 = [Vector3(1330, 7, 455), Vector3(1430, 3, 425)],
		isle1 = [Vector3(-1300, 260, 1700), Vector3(-300, 0, 0)], isle2 = [Vector3(300, 300, -1750), Vector3(0, 0, -300)], nspan = [Vector3(-560, 12, -1400), Vector3(300, 14, -1445)]}
func _door(id: String) -> Array: # 가게 앞 길 건너에서
	for p in g.shops.places: if p.id == id: var v: Vector2 = p.at + p.out * 11 + Vector2(-p.out.y, p.out.x) * 5; return [Vector3(v.x, 2.2, v.y), Vector3(p.at.x, 2, p.at.y)]
	return []
func _cars(v: Vector2, k := 0) -> Array: # 차를 가까이: 앞, 뒤, 옆
	var q = W.near(v.x, v.y); var a: Array = q.e.at(q.s); var f: Vector2 = a[1]; var n := Vector2(-f.y, f.x); var c: Vector2 = a[0]
	var p: Vector2 = [c + f * 5.4 + n * 3.4, c - f * 5.4 + n * 3.4, c + n * 5.6][k]; return [Vector3(p.x, 1.5, p.y), Vector3(c.x + n.x * .5, .75, c.y + n.y * .5)]
func _face(v: Vector2) -> Array: # 길 건너 건물 벽을 비스듬히
	var q = W.near(v.x, v.y); var a: Array = q.e.at(q.s); var n := Vector2(-a[1].y, a[1].x); var c: Vector2 = a[0] - n * q.e.w * .6; var t: Vector2 = a[0] + n * (q.e.w + 6) + a[1] * 9; return [Vector3(c.x, 2.0, c.y), Vector3(t.x, 5.5, t.y)]
func _road(v: Vector2, dr: float, back: float, h: float) -> Array:
	var q = W.near(v.x, v.y); var a: Array = q.e.at(clampf(q.s - back, 0, q.e.len)); var b: Array = q.e.at(clampf(q.s + 45 * dr, 0, q.e.len)); var n: Vector2 = Vector2(-a[1].y, a[1].x) * q.e.w * .4; return [Vector3(a[0].x + n.x, h, a[0].y + n.y), Vector3(b[0].x, h + 1, b[0].y)]
func _hw(k: int) -> Array:
	var l = W.ways.filter(func(w): return w.k == ("hw" if k < 2 else "ramp") and w.length() > 120); l.sort_custom(func(a, b): return a.at(a.length() / 2)[0].length() < b.at(b.length() / 2)[0].length()); var w = l[k * 3 % l.size()]
	var a: Array = w.at(w.length() * .5); var b: Array = w.at(minf(w.length() * .5 + 80, w.length())); var n: Vector2 = Vector2(-a[1].y, a[1].x) * (4.4 if k < 2 else 0.0); return [Vector3(a[0].x + n.x, a[2] + 2.4 - W.land(a[0].x + n.x, a[0].y + n.y), a[0].y + n.y), Vector3(b[0].x, b[2] + 2 - W.land(b[0].x, b[0].y), b[0].y)]
func _span(side: float, lat: float) -> Array:
	var c: Vector3 = load("res://scripts/sights.gd")._over("bridge", Vector2(-600, 100)); var w = W.near(c.x, c.z, c.y, true).e.way; var a: Array = w.at(w.length() * .22); var b: Array = w.at(w.length() * .8); var n: Vector2 = Vector2(-a[1].y, a[1].x)
	if side: return [Vector3(a[0].x + n.x * 90, 9 - W.land(a[0].x + n.x * 90, a[0].y + n.y * 90), a[0].y + n.y * 90), Vector3(b[0].x, 20 - W.land(b[0].x, b[0].y), b[0].y)]
	return [Vector3(a[0].x + n.x * lat, a[2] + 2.2 - W.land(a[0].x, a[0].y), a[0].y + n.y * lat), Vector3(b[0].x, b[2] + 4 - W.land(b[0].x, b[0].y), b[0].y)]
## 한 가지씩 빼고 달려서 무엇이 화면을 멈추는지 찾는다: 다섯 번째 값. nolamp(가로등과 전조등 빛) noglow nosky noshade small(작은 화면) noppl nocar nohud dark(밤인데 불빛 끔) lit(낮인데 불빛 켬)
func _without(a: Array) -> void:
	if a.has("nolamp"): RenderingServer.frame_pre_draw.connect(func(): RenderingServer.global_shader_parameter_set("lamp_o", Vector4.ZERO))
	if a.has("noglow"): g.env.glow_enabled = false
	if a.has("nosky"): g.env.background_mode = Environment.BG_COLOR; g.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; g.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if a.has("noshade"): g.sun.shadow_enabled = false
	if a.has("small"): root.scaling_3d_scale = .3
	if a.has("noppl"): g.people.visible = false
	if a.has("nocar"): g.cars.visible = false
	if a.has("nohud"): g.hud.hide()
	for e in [["env13", 13.0], ["env21", 21.0]]: # 빛과 하늘만 그 시각으로 붙박는다. 사람과 가게는 원래 시각대로
		if a.has(e[0]): var h: float = g.hour; g.hour = e[1]; g._set_env(); g.hour = h; g._env_t = 1e9
	if a.has("dark"): RenderingServer.frame_pre_draw.connect(func(): root.get_node("City").set_night(0.0)) # 밤인데 불빛은 끔
	if a.has("lit"): RenderingServer.frame_pre_draw.connect(func(): root.get_node("City").set_night(1.0)) # 낮인데 불빛은 켬
func a_dir(a: Array) -> Vector2: return a[1]
func frames(n: int) -> void: for i in n: await process_frame
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var C = root.get_node("City"); g.auto_quality = false
	await frames(5); g.start(); g.weather.set_kind(a[3] if a.size() > 3 else "clear", true); g.weather.tick(.01); if a.has("norain"): g.weather._drops.layers = 0
	g.hour = float(a[2]) if a.size() > 2 else 15.0; g._set_env()
	if out == "-":
		var B = load("res://scripts/builder.gd"); var W = load("res://scripts/world.gd"); var worst := {}; var tot := {}; var n := 0
		for x in 20: for z in 20:
			if not W.has_land(Vector2i(x, z)): continue
			n += 1
			for lt in [true, false]:
				var t := Time.get_ticks_usec(); var b = B.make_chunk(x, z, lt); var ms := (Time.get_ticks_usec() - t) / 1000.0; tot[lt] = tot.get(lt, 0.0) + ms; if ms > worst.get(lt, [0.0])[0]: worst[lt] = [ms, x, z, b.cols.size()]
				b.root.free()
		print("조각 ", n, " 평균 간단 %.1fms 자세히 %.1fms 가장 느린 것 " % [tot[true] / n, tot[false] / n], worst); var t := Time.get_ticks_usec()
		for q in 100: W.route(randf_range(-1400, 1400), randf_range(-1400, 1400), randf_range(-1400, 1400), randf_range(-1400, 1400), q % 2 == 0)
		print("길 찾기 평균 %.1fms" % ((Time.get_ticks_usec() - t) / 100000.0)); quit(); return
	DirAccess.make_dir_recursive_absolute(out); g.hud.visible = false; var V := _views()
	if a[1].begins_with("menu"): # 큰 지도 화면
		g.respawn(load("res://scripts/town.gd").start); g.way_pt = Vector2(800, -300); g.gps_t = 0; await frames(8); g.hud.visible = true; g.hud.open_menu(); if a[1] == "menu1": g.hud.mz = 1.0; g.hud.mc = Vector2.ZERO
		await frames(6); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, a[1]]); quit(); return
	if a[1] in ["loop", "town", "wood", "burb", "port", "farm"]: # 실제로 달리면서 프레임 시간을 잰다 (Mac에서 속도 확인)
		_without(a); var vp_ := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp_, true)
		var K = g.cars; g.hud.visible = not a.has("nohud"); g.shops.max_hp = 1e9; g.health = 1e9; var ts: Array[float] = []; var e = null
		var o0: Vector2 = {wood = Vector2(-2300, -6000), burb = Vector2(-1650, -700), port = Vector2(620, -6720), farm = Vector2(2900, -1750)}.get(a[1], Vector2.ZERO)
		for q in W.edges: if q.k == ("hw" if a[1] == "loop" else "main") and q.len > (200 if a[1] in ["loop", "town"] else 90) and (e == null or q.at(q.len / 2)[0].distance_to(o0) < e.at(e.len / 2)[0].distance_to(o0)): e = q
		var l = K.lane_at(e, 1.0, 40, 3.0); g.respawn(l[0]); await frames(30); var c = K.make("sport", l[0].x, l[0].y, 0, "flee"); var gone := 0.0; var idle := 0.0; var was_ := []; c.x = l[0].x; c.z = l[0].y; c.y = e.y_at(40); c.yaw = atan2(l[1].x, l[1].y); g.me.x = c.x; g.me.z = c.z; g.me.y = c.y; g.px = c.x; g.pz = c.z; K.join_lane(c); g.car = c; g.me.hidden = true; c.driver = true; c.mission = true; var t0 := Time.get_ticks_msec(); var tl := Time.get_ticks_usec(); var tri := 0; var dc := 0
		physics_frame.connect(func(): c.mode = "flee"; K.drive_lane(c, 1 / 60.0); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake) # 화면이 조작값을 지우므로 물리 계산 바로 앞에서 넣는다
		var hist := PackedInt32Array(); hist.resize(4096); var hn := [0]; var on := [true]; RenderingServer.frame_pre_draw.connect(func(): C.at = 26); RenderingServer.frame_post_draw.connect(func(): C.at = 27)
		var spy := Thread.new(); spy.start(func(): while on[0]: hist[hn[0] & 4095] = C.at; hn[0] += 1; OS.delay_msec(4)) # 멈칫한 동안 무엇을 하고 있었는지 엿본다
		while Time.get_ticks_msec() - t0 < 34000:
			await process_frame
			var now := Time.get_ticks_usec(); var dt := (now - tl) / 1e6; tl = now; c.hp = 100; gone += absf(c.speed()) * dt; idle = idle + dt if absf(c.speed()) < 1 else 0.0;
			if idle > 2: idle = 0.0; var j = K.lane_at(c.e, c.dr, minf(c.s + 40, c.e.len - 5), 3.0); c.x = j[0].x; c.z = j[0].y; c.yaw = atan2(j[1].x, j[1].y); c.y = C.ground(c.x, c.z, c.y) # 막히면 앞으로 옮긴다
			var now_: Array = [Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.OBJECT_NODE_COUNT, Performance.RENDER_TEXTURE_MEM_USED, Performance.RENDER_BUFFER_MEM_USED].map(func(q_): return Performance.get_monitor(q_)); now_.append_array([C.ver, c.hp, g.people.list.size(), K.list.size(), g.fight.get("shots") if g.fight.get("shots") is int else 0])
			if Time.get_ticks_msec() - t0 > 1000 and dt > .06: print("  멈칫 %.0fms gpu%.0f/%.0f %.1f초 (%.0f, %.0f) 속도 %.0f 변화[그리기, 표면, 메시, 특수, 노드, 텍스처KB, 버퍼KB, 조각, 차hp, 사람, 차] %s" % [dt * 1000, RenderingServer.viewport_get_measured_render_time_gpu(vp_), RenderingServer.viewport_get_measured_render_time_cpu(vp_), (Time.get_ticks_msec() - t0) / 1000.0, c.x, c.z, c.speed(), range(11).map(func(q_): return snappedf((now_[q_] - was_[q_]) / (1024.0 if q_ in [5, 6] else 1.0), .1)) if was_ else []])
			var cnt := {}; for h_ in mini(hn[0], 4096): cnt[C.DOING[hist[h_]]] = cnt.get(C.DOING[hist[h_]], 0) + 1
			if Time.get_ticks_msec() - t0 > 1000 and dt > .06: print("     하던 일 ", cnt, " 만들던 조각 ", C.live.keys().filter(func(k_): return C.live[k_].job >= 0))
			hn[0] = 0
			was_ = now_
			if Time.get_ticks_msec() - t0 > 4000: ts.append(dt * 1000); tri = maxi(tri, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); dc = maxi(dc, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		on[0] = false; spy.wait_to_finish(); var sum := 0.0; for t in ts: sum += t
		ts.sort(); print("달리기 %s %.0fm 평균 %.0ffps, 느린 1%% %.1fms, 가장 느림 %.1fms, 33ms 넘은 프레임 %d/%d, 삼각형 최대 %d, 드로콜 최대 %d" % [a[1], gone, 1000.0 * ts.size() / sum, ts[int(ts.size() * .99)], ts[-1], ts.filter(func(t): return t > 33.4).size(), ts.size(), tri, dc])
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, a[1]]); quit(); return
	g.set_physics_process(false); g.set_process(false); g.cars.set_process(false); g.me.hidden = true; g.shops.max_hp = 1e9; g.health = 1e9; g.people.draw(); g.cam.fov = 62
	for k: String in a[1].split(","):
		var p: Vector3 = V[k][0]; var to: Vector3 = V[k][1]; p.y += W.land(p.x, p.z); to.y += W.land(to.x, to.z); root.disable_3d = true; C.stream(p.x, p.z, true)
		var idle := 0
		for q in 9000: # 조각이 다 올 때까지. 화면은 그리지 않는다
			C.stream(p.x, p.z); await process_frame
			idle = idle + 1 if C.live.values().all(func(e): return e.job < 0) else 0
			if idle > 12: break
		g.me.x = p.x; g.me.z = p.z; g.me.y = C.ground(p.x, p.z, p.y); g.px = p.x; g.pz = p.z; g.cam.position = p; g.cam.look_at(to); g.cars.list.clear(); g.people.list.assign([g.me])
		for q in 600: g.cars.tick(1 / 60.0); g.people.tick(1 / 60.0); C.update_signals(1 / 60.0) # 차와 사람이 돌아다니게
		if k.begins_with("car"):
			g.cars.list.clear(); g.people.list.assign([g.me]); var q = W.near(280, -330); var i := 0
			for t in [["sedan", "sport"], ["taxi", "suv"], ["truck", "hatch"], ["police", "van"]][int(k[4])]:
				var at: Array = q.e.at(q.s); var n: Vector2 = Vector2(-a_dir(at).y, a_dir(at).x) * float([1.3, -1.6][i]); var c = g.cars.make(t, at[0].x + n.x, at[0].y + n.y, atan2(a_dir(at).x, a_dir(at).y), "park"); c.y = W.land(c.x, c.z); i += 1
		g.cars.draw(g.night); g.people.draw(); for q in 8: C.update_lawn(p)
		root.disable_3d = false; g.cam.position = p; g.cam.look_at(to); g.cam_pos = p; await frames(4); await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, k]); print("shot ", k, " fps ", Engine.get_frames_per_second(), " 삼각형 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " 드로콜 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
