extends SceneTree
## 살아 움직이는 자동차(carlife.gd): godot --headless --path . --fixed-fps 60 -s tests/carlife.gd -- soil|rain|wiper|sign|whip|wash|keep|cost|slots (사진: look 폴더 장면 시간)
var g; var Y; var L; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame; g.health = maxf(g.health, 60)
func _initialize() -> void: _run.call_deferred()
func own(t: String, at: Vector2, yaw := 0.0, col := "#a5231f") -> Object:
	for c in g.cars.list: if c != g.car: c.gone = true
	g.cars.list = g.cars.list.filter(func(c): return not c.gone); var c = g.cars.make(t, at.x, at.y, yaw, "player", col); c.driver = true; g._enter(c); g.enter_t = 0.0; g.me.via = {}; g.me.hidden = true; await wait(3); return c
func road(k := "st") -> Array: ## 곧은 길 위의 자리와 방향
	var W = load("res://scripts/world.gd"); var C = load("res://scripts/cars.gd"); var best: Array = []
	for e in W.edges: if e.k == k and e.len > 90 and e.len < 400: best = C.lane_at(e, 1.0, e.len * .4, e.lane()); if best[0].length() < 900: return best
	return best
func _run() -> void:
	var a := OS.get_cmdline_user_args(); seed(5); RenderingServer.render_loop_enabled = false; DirAccess.remove_absolute("user://save.json"); Y = root.get_node("City"); L = load("res://scripts/carlife.gd"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.weather.left = 1e9; await wait(20); g.ped_max = 0
	await call(a[0]); print("끝남 실패 ", bad); quit()

func soil() -> void:
	var F = load("res://scripts/feel.gd"); var r := road(); var c = await own("sedan", r[0], atan2(r[1].x, r[1].y)); var l = g.cars.life.of(c); ok(l.mud + l.dust < .05, "내 새 차는 깨끗하다 %.2f %.2f" % [l.mud, l.dust])
	for k in [[F.DIRT, 0.0, "마른 흙길"], [F.DIRT, 1.0, "젖은 흙길"], [F.SAND, 0.0, "모래"], [F.GRASS, 1.0, "젖은 잔디"]]:
		L.clean(c); c.on = k[0]; c.vx = sin(c.yaw) * 20; c.vz = cos(c.yaw) * 20; c.grounded = true; g.weather.wet = k[1]
		for i in 600: g.cars.life._soil(c, l, 1 / 60.0, g.weather) # 200m
		print("%s 200m: 진흙 %.2f 먼지 %.2f 색 %.2f 유리 %.2f" % [k[2], l.mud, l.dust, l.tone, l.grime]); ok(l.mud > .3 if k[1] > 0 else l.dust > .2, k[2] + "을 달리면 묻는다"); ok(l.mud + l.dust < 1.5, "한 번에 다 덮이지 않는다")
func rain() -> void:
	var r := road(); var c = await own("sedan", r[0], atan2(r[1].x, r[1].y)); var l = g.cars.life.of(c); l.mud = .9; l.dust = .8; l.grime = .7; g.weather.set_kind("rain", true); g.weather.left = 1e9; await wait(1200)
	print("비 20초: 진흙 %.2f 먼지 %.2f 유리 %.2f 빗물 %.2f 닦임 %.2f" % [l.mud, l.dust, l.grime, l.beads, l.fan]); ok(l.dust < .7 and l.mud > .7, "비가 먼지부터 씻는다"); ok(l.beads > .9 and l.fan > .9, "빗물이 맺히고 와이퍼가 닦는다"); ok(l.ph > 0, "와이퍼가 움직인다")
	g.weather.set_kind("clear", true); g.weather.left = 1e9; await wait(240); ok(l.ph == 0, "비가 그치면 제자리에 눕는다")
func wiper() -> void: ## 와이퍼가 유리를 벗어나지 않는가: 셰이더와 같은 셈
	var I: Dictionary = load("res://scripts/cars.gd").info
	for t in load("res://scripts/cars.gd").KINDS:
		var q: Dictionary = I[t]; ok(q.has("wipe") and q.wipe[0][2] > 1.5 and q.wipe[1][2] > 1.1, "%s 와이퍼가 쓸고 지나가는 각 %.2f %.2f" % [t, q.wipe[0][2], q.wipe[1][2]])
		var m: ArrayMesh = load("res://assets/cars/%s_near.res" % t); var F: PackedVector2Array = m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]; var n := [0, 0]; for v in F: if v.y > .5: n[int(v.y) - 1] += 1
		ok(n[0] > 60 and n[1] > 60, "%s 와이퍼 꼭짓점 %s" % [t, n])
func sign() -> void:
	var C = g.cars; var t := 0; var right := 0; var wrong := 0; var seen := {}; var r := road(); await own("sedan", r[0], atan2(r[1].x, r[1].y)); var yaw := {}; var want := {}
	g.respawn(Vector2(0, 0)) if not g.car else null
	for i in 5400:
		await physics_frame; g.health = 100
		for c in C.list:
			if c == g.car or c.mode != "traffic" or not c.li or c.bus: continue
			if c.leg == 1 and not want.has(c): want[c] = [c.yaw, c.li.sig]
			elif c.leg == 0 and want.has(c) and want[c].size() < 3: want[c].append(i)
			elif want.has(c) and want[c].size() > 2 and i > want[c][2] + 90:
				var d := angle_difference(want[c][0], c.yaw); t += 1
				if absf(d) > .7:
					if want[c][1] == (-1 if d > 0 else 1): right += 1
					else: wrong += 1
				elif want[c][1] != 0: seen[c] = d
				want.erase(c)
	print("교차로 지난 차 %d, 꺾으며 맞게 켬 %d, 틀림 %d, 곧게 가며 켬 %d" % [t, right, wrong, seen.size()]); ok(right > 2 and wrong <= right / 8, "다른 차들이 꺾기 전에 그쪽 깜빡이를 켠다"); ok(seen.size() <= t / 6 + 1, "곧게 갈 때는 켜지 않는다")
func whip() -> void:
	var r := road(); var c = await own("truck", r[0], atan2(r[1].x, r[1].y)); var l = g.cars.life.of(c); await wait(120); var still: float = l.bend.length(); g.hud.gas = 1.0; var top := 0.0
	for i in 90: await physics_frame; top = maxf(top, l.bend.length())
	g.hud.gas = 0.0; g.hud.brake = 1.0; var b := 0.0; for i in 60: await physics_frame; b = maxf(b, l.bend.length())
	g.hud.brake = 0.0; await wait(400); print("서 있을 때 %.3f 가속 %.3f 제동 %.3f 그 뒤 %.3f" % [still, top, b, l.bend.length()]); ok(still < .03 and l.bend.length() < .05, "서 있으면 잔잔하다"); ok(top > .02 and b > .03, "밟거나 서면 휜다"); ok(maxf(top, b) < .5, "지나치게 꺾이지 않는다")
func stop_() -> Dictionary:
	var W = load("res://scripts/world.gd"); var n := 0; var o := {}
	for s in W.stops: if s.k == "gas": n += 1; if o.is_empty() or s.c.length() < o.c.length(): o = s
	print("주유소 ", n, " 가까운 곳 ", o.c); return o
func wash() -> void:
	var s := stop_(); var v: Vector2 = L.bay_at(s); g.respawn(v + Vector2(0, 14)); await wait(150); var c = await own("suv", v, s.a); var l = g.cars.life.of(c); l.mud = .8; l.dust = .7; l.grime = .6; c.mod.dirt = [1, 1, 0, 1]; g.cash = 100; await wait(60)
	ok(Vector2(c.x, c.z).distance_to(v) < .8, "차가 세차장 안에 선다 (기둥에 밀리지 않음) %.2f" % Vector2(c.x, c.z).distance_to(v)); ok(g.cars.life.label() == "세차 $12" and g.hud._act_label() == "세차 $12" if g.hud.has_method("_act_label") else g.cars.life.label() == "세차 $12", "단추 이름 " + g.cars.life.label())
	g.cars.life.use(); ok(g.cash == 88, "값을 낸다"); g.hud.gas = 1.0; await wait(200); ok(l.foam > .5 and Vector2(c.x, c.z).distance_to(v) < 1, "거품이 덮이고 차는 서 있다"); g.hud.gas = 0.0; await wait(400); ok(l.mud + l.dust + l.grime + l.foam < .02 and g.cars.life.wash.is_empty(), "깨끗해진다 %.2f" % (l.mud + l.dust))
	l.mud = .5; g.cars.life.use(); await wait(60); g.cars.life.use(); ok(g.cars.life.wash.is_empty() and l.mud > .4, "그만두면 그대로다")
func keep() -> void:
	var r := road(); var c = await own("sedan", r[0], atan2(r[1].x, r[1].y)); g.shops.garage.append(g.shops.blank("sedan", "#a5231f")); c.own = 0; c.mod = g.shops.garage[0]; var l = g.cars.life.of(c); l.mud = .6; l.dust = .5; l.grime = .4; await wait(80); g.save(); var d = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	ok(g.shops.garage[0].get("dirt", []) == [.6, .5, l.tone, .4] or absf(g.shops.garage[0].dirt[0] - .6) < .02, "차고에 적힌다 %s" % str(g.shops.garage[0].get("dirt"))); var c2 = g.cars.make("sedan", r[0].x + 9, r[0].y, 0.0); c2.own = 0; c2.mod = g.shops.garage[0]; c2.li = null; ok(absf(g.cars.life.of(c2).mud - .6) < .02, "다시 꺼내도 더럽다"); ok(d is Dictionary, "저장된다")
	g.shops.tuned = null; g.car = c; g.shops.open_bay(); await wait(5); ok(g.shops.tuned == c, "더러운 차로 정비소가 열린다"); g.hud.close_shop(); await wait(5)
func shop() -> void:
	var r := road(); var c = await own("sedan", r[0], atan2(r[1].x, r[1].y)); var l = g.cars.life.of(c); l.mud = .6; l.grime = .5; g.cash = 500; g.shops.open_bay(); await wait(5); var it: Array = g.shops._tune_items().filter(func(q): return q.n == "손세차"); ok(it.size() == 1 and it[0].p == 20, "정비소에 손세차가 있다"); it[0].f.call(); ok(l.mud + l.grime < .01 and g.cash == 480, "닦이고 값을 낸다"); g.hud.close_shop(); await wait(90); ok(l.mud < .01, "닫아도 깨끗하다")
	c.own = 0; g.cars.life.blink(c); var top := 0.0; var low := 9.0; for i in 40: await physics_frame; top = maxf(top, minf(l.l, l.r)); if i > 12: low = minf(low, l.l)
	ok(top > .8 and low < .3, "내 차를 잠그면 깜빡인다 %.2f %.2f" % [top, low]); l.mud = .8; l.dust = .8; ok("dirty" in g.street.habits.marks(), "더러운 차가 눈에 띈다")
func slots() -> void:
	await wait(1500); var s := {}; var n := 0; for c in g.cars.list: if c.li: n += 1; s[c.li.no] = true
	ok(s.size() == n, "차마다 칸이 다르다 %d/%d" % [s.size(), n])
func cost() -> void:
	await wait(600); var u := Time.get_ticks_usec(); for i in 200: g.cars.life.tick(1 / 60.0)
	var a := (Time.get_ticks_usec() - u) / 200.0; u = Time.get_ticks_usec(); for i in 200: g.cars.life.finish()
	print("차 %d대: tick %.0fµs, 표 보내기 %.0fµs" % [g.cars.list.size(), a, (Time.get_ticks_usec() - u) / 200.0])

## 사진: 폴더 장면
func look() -> void:
	var a := OS.get_cmdline_user_args(); var k: String = a[2]; var r := road("main"); var t: String = a[3] if a.size() > 3 else "sedan"; var at: Vector2 = r[0]; var yaw := atan2(r[1].x, r[1].y); var s := {}
	if k.begins_with("wash"): root.disable_3d = true; s = stop_(); at = L.bay_at(s); yaw = s.a; g.respawn(at + Vector2(0, 14)); for q in 10: await wait(20)
	else: g.respawn(at + Vector2(3, 0)); await wait(200)
	var c = await own(t, at, yaw, "#8a1c18" if k != "dust" else "#16181b"); var l = g.cars.life.of(c); var eye := Vector3(2.9, 1.5, 4.3); var aim := Vector3(0, .7, 0); g.cash = 500
	match k:
		"mud": l.mud = .85; l.dust = .5; l.grime = .6; l.fan = 1
		"mud2": l.mud = .4; l.dust = .25; l.grime = .3; eye = Vector3(3.6, 1.1, .4)
		"dust": l.mud = .1; l.dust = .9; l.grime = .9; l.note = 1; eye = Vector3(-2.0, 1.6, -4.4)
		"clean": pass
		"rain", "cabin": g.weather.set_kind("rain", true); g.weather.left = 1e9; l.mud = .2; l.grime = .5; eye = Vector3(.9, 1.5, 3.2); aim = Vector3(0, 1.1, .6)
		"sign": g.hour = 20.5; l.sig = -1; eye = Vector3(2.6, 1.3, -4.4)
		"sign2": l.sig = -1; eye = Vector3(2.9, 1.2, 4.4)
		"snow": g.weather.turn(true, true); g.weather.set_kind("snow", true); g.weather.left = 1e9; l.dust = .6; l.ice = 1; eye = Vector3(2.0, 1.7, 3.6)
		"wash1", "wash2": l.mud = .8; l.dust = .6; l.grime = .6; eye = Vector3(5.6, 2.0, 7.4); aim = Vector3(0, 1.2, 0)
	if k == "cabin": g.opt.cabin = true
	print("자리 잡음")
	await wait(150 if k != "snow" else 320); if k.begins_with("wash"): g.cars.life.use(); await wait(190 if k == "wash1" else 300)
	g.hud.visible = false; g.cam.attributes = null
	if k in ["mud", "mud2", "dust"]: l.beads = 0
	if k.begins_with("sign"): for i in 200:
		l.sig = -1; l.straight = 9.0; l.keep = 0; await physics_frame
		if l.l > .9: break
	var T := Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.x, c.y, c.z)); var cam: Camera3D = g.cam
	for i in 6:
		await process_frame; if k != "cabin": cam.global_position = T * eye; cam.look_at(T * aim); cam.fov = 48
		if i == 2: RenderingServer.render_loop_enabled = true; root.disable_3d = false
		await RenderingServer.frame_post_draw if i >= 2 else process_frame
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[1], k, t]); print("찍음 ", k, " ", l.mud, " ", l.ph, " ", l.l, " ", l.fan)
