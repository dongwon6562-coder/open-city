extends SceneTree
## 화면 확인용: xvfb-run godot --path . -s tests/shots.gd -- 출력폴더 [장면,...]
var g; var out := "/tmp/shots"; var want := []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: want = a[1].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
## 느린 컴퓨터에서는 FAST=1로 기다리는 동안 3D를 그리지 않는다
func frames(n: int) -> void:
	root.disable_3d = OS.has_environment("FAST")
	for i in n: await process_frame
	root.disable_3d = false
func shot(name: String) -> void:
	if want.size() and not name in want and name != "carz" and name != "face": return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name]); print("shot ", name, " fps ", Engine.get_frames_per_second(), " 삼각형 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " 드로콜 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func has(n: String) -> bool: return want.is_empty() or n in want
func _run() -> void:
	g.auto_quality = false; Sfx_off()
	await frames(20)
	if has("title"): await shot("title")
	g.start(); await frames(30); var T = load("res://scripts/town.gd"); var W = load("res://scripts/world.gd")
	if has("walk"): await shot("walk")
	if has("street"): var a := side(Vector2(-230, 280)); g.respawn(a[0]); g.cam_yaw = a[1]; g.cam_free = 99; await frames(40); await shot("street")
	if has("car"):
		var a := side(Vector2(280, -330), 1.5); var c = g.cars.make("sport", a[0].x, a[0].y, a[1], "park", "#c9302c"); g.me.x = c.x + 1; g.me.z = c.z; g.px = c.x; g.pz = c.z; City().stream(c.x, c.z, true); g.me.y = c.y; g.toggle_car(); g.cam_yaw = a[1] - .4; g.cam_free = 99; c.vx = sin(a[1]) * 14; c.vz = cos(a[1]) * 14; await frames(30); await shot("car")
	if "fleet" in want: # 거리 한가운데 세워 가까이 보기
		g.weather.set_kind("clear", true); g.hour = 14.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.set_process(false); g.me.hidden = true; g.people.list.clear(); g.people.draw(); g.cars.list.clear(); var q := 0; var a := side(T.start, 9.0); var o: Vector2 = a[0]; var f := Vector2(sin(a[1]), cos(a[1])); var n := Vector2(-f.y, f.x)
		for e in [["taxi", ""], ["police", ""], ["truck", "#8c2f28"], ["suv", "#1c1f24"], ["sedan", "#2f5d8a"], ["sport", "#c9302c"]]: var v := o + f * (q / 2 * 9.0) + n * (3.0 if q % 2 else -3.0); var c = g.cars.make(e[0], v.x, v.y, a[1] + PI + (.5 if q % 2 else -.5), "park", e[1]); c.dmg = Color(.9, 0, 0, 0) if q == 2 else c.dmg; q += 1
		g.cars.draw(0); g.cam.fov = 50; q = 0
		for e in [[-8.0, 0.0], [1.5, 9.0], [10.8, 18.0]]: var v: Vector2 = o + f * e[0]; var to: Vector2 = o + f * e[1]; g.cam.position = Vector3(v.x, City().ground(v.x, v.y) + 1.7, v.y); g.cam.look_at(Vector3(to.x, City().ground(to.x, to.y) + .8, to.y)); want.append("f%d" % q); await shot(want[-1]); q += 1
		quit(); return
	if "shop" in want:
		g.hour = 13.0; g._set_env(); g.cash = 5000; g.respawn(g.shops.places[0].at ); await frames(4); g.shops.open(g.shops.places[0]); g.shops._pick_wear("top", 6); g.shops.set_tab("eye"); g.shops._pick_wear("eye", 1); await shot("shop"); g.hud.close_shop()
		g.respawn(g.shops.places[7].at); await frames(3); g.shops.open(g.shops.places[7]); g.shops._buy_car("sport", 1); await shot("carz"); quit(); return
	if "jobs" in want:
		g.hour = 17.6; g.weather.set_kind("clear", true); g._set_env(); g.jobs.start(g.shops.places.filter(func(p): return p.id == "race0")[0]); await frames(60); g.jobs.count = 0; for c in g.jobs.racers + [g.jobs.mine]: c.vx = sin(c.yaw) * 9; c.vz = cos(c.yaw) * 9
		await frames(12); await shot("jobs"); g.jobs.stop(); g.toggle_car(); g.cars.list.clear(); g.car = null; g.me.hidden = false; var ar = g.shops.places.filter(func(p): return p.id == "arena")[0]; g.respawn(ar.at); g.jobs.start(ar); g.jobs.wave = 4; g.jobs.rest = .1; g.fight.give("shotgun", 20); g.fight.weapon = "shotgun"; await frames(60); g.cam_yaw = atan2(g.jobs.foes[1].x - g.px, g.jobs.foes[1].z - g.pz); await frames(3); g.fight.attack(); await frames(2); await shot("carz"); quit(); return
	if "rain" in want:
		g.hour = 14.0; g.weather.set_kind("storm", true); g._set_env(); g.respawn(side(Vector2(-230, 280))[0]); g.cam_yaw = side(Vector2(-230, 280))[1]; g.cam_free = 99
		for k in 5: var p = g.people.make("ped", g.px + 4 + k * 2.4, g.pz + (k % 3) * 1.0); p.rainy = .1; p.tx = g.px - 20; p.tz = p.z
		await frames(30); await shot("rain"); await frames(100); print("비 안정된 뒤 fps ", Engine.get_frames_per_second()); g.hour = 22.0; g._set_env(); await frames(20); await shot("carz"); quit(); return
	if "mart" in want or "gem" in want:
		var gem: bool = "gem" in want; g.hour = 14.0; g._set_env(); g.fight.give("pistol", 30); g.fight.weapon = "pistol"; var p = g.rooms.list[3 if gem else 0]; g.respawn(p.at); await frames(3); g.rooms.enter(p); g.cam_yaw += -.45; g.cam_free = 99; await frames(8); await shot("gem" if gem else "mart")
		var q: Vector2 = g.rooms.w(p, 1.6, 4.4) if not gem else g.rooms.w(p, 1.6, 3.2); g.me.x = q.x; g.me.z = q.y; g.px = q.x; g.pz = q.y; g.cam_yaw = atan2(p.clerk.x - q.x, p.clerk.y - q.y); g.rooms.threat(g.rooms.clerk); await frames(8); g.rooms.act = "till"; await shot("carz"); if OS.get_name() == "macOS": await frames(150); print("실내 안정된 뒤 fps ", Engine.get_frames_per_second())
		quit(); return
	if want.size() and (want[0] as String).begins_with("look"): # look0, look1…: 거리와 건물을 여러 자리, 여러 시각으로 (화면 표시 없이)
		var L := [[Vector2(-230, 280), 16.9, "clear", 0.0], [Vector2(20, 300), 13.0, "clear", 0.0], [Vector2(-230, 280), 13.0, "clear", 1.35], [Vector2(20, 300), 21.5, "clear", 0.0], [Vector2(-230, 280), 15.0, "cloud", 3.14], [Vector2(20, 300), 9.0, "clear", 2.6], [Vector2(-420, 60), 15.0, "clear", 0.0], [Vector2(320, -300), 14.0, "rain", 0.0]]
		for w: String in want:
			var e: Array = L[int(w.substr(4))]; var a := side(e[0]); g.weather.set_kind(e[2], true); g.hour = e[1]; g._set_env(); g.respawn(a[0]); g.cam_yaw = a[1] + e[3]; g.cam_free = 99; g.hud.visible = false; g.me.hidden = e[3] != 0.0; await frames(30); g.hour = e[1]; g._set_env(); await shot(w)
		quit(); return
	if want.size() and (want[0] as String).begins_with("ride"): # ride0 오토바이, ride1 보트, ride2 밤의 꾸민 차, ride3 정비소
		var P: Dictionary = {}; for q in W.piers: if q.name == "하버 선착장": P = q
		for w: String in want:
			g.hour = 21.5 if w == "ride2" else 15.5; g.weather.set_kind("clear", true); g._set_env(); g.hud.visible = true; var c; var a := side(Vector2(-207, -379), -5.0)
			if w == "ride1": a = [P.a + P.d * (P.L + 40), atan2(P.d.x, P.d.y) - 1.2]; g.respawn(P.a)
			elif w == "ride3": a = [T.garages[0], 1.0]; g.respawn(a[0])
			else: g.respawn(a[0])
			g.cars.list.clear(); c = g.cars.make({ride0 = "moto", ride1 = "speed", ride2 = "sport", ride3 = "sedan"}[w], a[0].x, a[0].y, a[1], "park", "#1f7fd6"); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z
			c.mod = g.shops.blank(c.type, "#1f7fd6"); c.mod.merge({fin = 3, stripe = 1, rim = 4, rimc = 2, wing = 3, low = 1, neon = 2, tint = 2, nos = 2}, true); c.lock = false; g._enter(c); g.hud.set_process(false)
			root.disable_3d = true
			for i in (130 if w != "ride3" else 6): g.hud.gas = 0.0 if w == "ride3" else .7; g.hud.steer = .7 if i > 112 else 0.0; g.hud.nos = i > 100; await physics_frame
			root.disable_3d = false; g.hud.set_process(true); if w == "ride3": g.shops.open_bay(); g.shops.set_tab("rim"); await process_frame
			await shot(w); if g.hud.shop: g.hud.close_shop()
			g.car = null; g.me.hidden = false; g.me.ride = {}
		quit(); return
	if "load" in want: # 사람 48명이 모인 거리의 무게: 있을 때와 없을 때 한 장에 걸리는 시간
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var a := side(Vector2(-230, 280)); g.weather.set_kind("clear", true); g.hour = 15.0; g._set_env(); g.respawn(a[0]); g.cam_yaw = a[1]; g.cam_free = 99; await frames(90); g.set_physics_process(false); var f := Vector2(sin(a[1]), cos(a[1])); var r := Vector2(-f.y, f.x); var o: Vector2 = a[0]; seed(5)
		g.people.list.assign([g.me]); g.people.set_process(false); g.ped_max = 0; var F = load("res://scripts/figure.gd")
		for k in 24: var v: Vector2 = o + f * (1.5 + k * .75) + r * [-1.2, .6, -.3, 1.2][k % 4]; var p = g.people.make("npc", v.x, v.y); g.people.dress(p, g.folk.souls[k * 31])
		var crowd: Array = g.people.list.duplicate()
		for v in ["혼자", "24명", "24명 단순", "24명 그림자 없이", "24명 숨김", "24명 멈춤", "24명 다시", "혼자 다시"]:
			g.people.list.assign([g.me] if v.begins_with("혼자") else crowd); F.least = 2 if v == "24명 단순" else 0
			for z in 40: g.people.draw(); await process_frame
			for b in g.people._body: for mi in b.mis: mi.cast_shadow = 0 if v == "24명 그림자 없이" else 1; mi.layers = 0 if v == "24명 숨김" else 1
			var cpu := 0; var t0 := Time.get_ticks_usec(); for z in 200: var c0 := Time.get_ticks_usec(); g.people.draw() if v != "24명 멈춤" else null; cpu += Time.get_ticks_usec() - c0; await process_frame
			print("무게 ", v, " 한 장 ", snappedf((Time.get_ticks_usec() - t0) / 200000.0, .01), "ms 계산 ", snappedf(cpu / 200000.0, .01), "ms 사람 ", g.people.list.size(), " 삼각형 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " 드로콜 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			if v == "24명": want.append("load24"); await shot("load24")
		quit(); return
	if "crowd" in want: # 사람 보기: 거리의 사람들, 주인공 뒤, 가까운 얼굴들 (crowd0~2)
		var a := side(Vector2(-230, 280)); g.weather.set_kind("clear", true); g.hour = 15.0; g._set_env(); g.respawn(a[0]); g.hud.visible = false; await frames(6); g.set_physics_process(false); g.set_process(false); g.people.set_process(false); g.people.list.assign([g.me]); var f := Vector2(sin(a[1]), cos(a[1])); var r := Vector2(-f.y, f.x); var o: Vector2 = a[0]; seed(int(OS.get_environment("SEED")))
		for k in 14: var v: Vector2 = o + f * (2.6 + k * 1.15) + r * [-1.0, .5, -.2, 1.0][k % 4]; var p = g.people.make("ped", v.x, v.y); var ss = g.folk.souls.filter(func(q): return q.fem == (k % 2 == 1))[k * 37]; g.people.dress(p, ss); p.yaw = a[1] + (PI if k % 3 else 0.0) + randf_range(-.4, .4); p.speed = 1.3 if k % 4 else 0.0; p.phase = k * 1.7; p.say_t = 9.0 if k % 4 == 0 else 0.0; p.blink = 9
		g.me.yaw = a[1]; var h: float = City().ground(o.x, o.y); var q := 0
		for e in [[-3.6, .7, 1.9, 6.0, 0.0, 1.1, 55.0], [1.2, .2, 1.65, 6.0, 0.0, 1.35, 40.0], [2.2, -1.9, 1.6, -1.0, .6, 1.2, 40.0]]:
			if OS.has_environment("VIEW") and int(OS.get_environment("VIEW")) != q: q += 1; continue
			var c: Vector2 = o + f * e[0] + r * e[1]; var t: Vector2 = o + f * e[3] + r * e[4]; g.cam.fov = e[6]; g.cam.position = Vector3(c.x, h + e[2], c.y); g.cam.look_at(Vector3(t.x, h + e[5], t.y)); g.cam.attributes = null; for z in 6: g.people.draw(); OS.delay_msec(60)
			want.append("crowd%d" % q); await shot(want[-1]); q += 1
		quit(); return
	if "talk" in want:
		g.hour = 16.0; g._set_env(); g.respawn(side(Vector2(-230, 280))[0]); g.people.list.assign([g.me]); g.cam_yaw = side(Vector2(-230, 280))[1]; g.cam_free = 99
		var a = g.people.make("ped", g.px + 3, g.pz + .4); var b = g.people.make("ped", g.px + 6, g.pz - 1.2); await frames(3); g.law.greet(a); b.call = 6.0; b.callk = .5; b.calltag = "fight"; g.law.learn(); g.law.post("shot"); await frames(8); await shot("talk"); g.respawn(g.rooms.list[0].at + Vector2(0, 2)); g.cam_yaw = PI; g._set_stars(2); g.last_seen = Vector2(g.px, g.pz + 20); await frames(20); await shot("carz"); quit(); return
	if "aim" in want or "wheel" in want: # 조준 화면, 좌우 버튼 운전과 조작 설정
		var a := side(Vector2(-230, 280)); g.hour = 15.0; g.weather.set_kind("clear", true); g._set_env(); g.respawn(a[0]); g.cam_yaw = a[1]; g.cam_free = 99; g.people.list.assign([g.me])
		if "aim" in want: g.fight.give("pistol", 40); g.fight.weapon = "pistol"; var f = g.people.make("ped", g.px + sin(a[1] - .05) * 9, g.pz + cos(a[1] - .05) * 9); f.stop = 1e9; g.hud._down(5, g.hud._pads().guard[0]); await frames(40); await shot("aim")
		else: var c = g.cars.make("sedan", a[0].x, a[0].y, a[1], "park"); c.lock = false; g._enter(c); g.opt.arrows = true; await frames(20); g.next_fm(); await frames(3); await shot("wheel"); g.hud.open_menu(); g.hud.tune = true; await frames(4); await shot("carz")
		quit(); return
	if "fight" in want:
		g.hour = 15.0; g._set_env(); g.respawn(side(Vector2(-230, 280))[0]); g.cam_yaw = side(Vector2(-230, 280))[1]; g.cam_free = 99; g.active = 0; g.si = 99; g.fight.owned = {fist = true, bat = true, pistol = true}
		var fs = g.fight.spawn(Vector2(g.px + 5, g.pz), 4, {w = ["fist", "bat", "pistol", "fist"], hp = 60.0}); g.set_physics_process(true); g.active = -1
		await frames(25); g.fight.weapon = "fist"; for k in 7: g.fight.attack(); await frames(4)
		await shot("fight"); g.fight.weapon = "pistol"; g.fight.give("pistol", 40); g.cam_yaw = side(Vector2(-230, 280))[1]; await frames(6); g.fight.attack(); await shot("carz"); await frames(100); print("싸움 안정된 뒤 fps ", Engine.get_frames_per_second()); quit(); return
	if "garage" in want:
		g.cash = 9000; g.hour = 12.0; g._set_env(); g.shops.homes.home1 = true; g.shops.garage = [{t = "sport", col = "#5b3b8c", eng = 1, tire = 0, body = 2}]; var hp = g.shops.places.filter(func(p): return p.id == "home1")[0]; g.respawn(hp.at); await frames(3); g.shops.open(hp); g.shops.set_tab("garage"); g.shops._take(0); await shot("garage"); g.hud.close_shop(); g.hud.open_menu(); await shot("carz"); quit(); return
	if has("night"):
		g.hour = 21.5; g._set_env(); if g.car: g.toggle_car()
		var a := side(Vector2(-60, -100)); g.respawn(a[0]); g.cam_yaw = a[1]; g.cam_free = 99; await frames(40); await shot("night"); await frames(150); print("밤 안정된 뒤 fps ", Engine.get_frames_per_second())
	if has("chase"):
		g.hour = 18.2; g._set_env(); if g.car: g.toggle_car()
		var a := side(Vector2(60, 200), 5.0); var c = g.cars.make("sedan", a[0].x, a[0].y, a[1], "park", "#2f5d8a"); var f := Vector2(sin(a[1]), cos(a[1])); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z; City().stream(c.x, c.z, true); g.me.y = c.y; g.enter_t = -1; g.toggle_car(); g._set_stars(3); c.vx = f.x * 15; c.vz = f.y * 15
		for k in 2: var p = g.cars.make("police", c.x - f.x * (11 + k * 7), c.z - f.y * (11 + k * 7), a[1], "police"); g.cars.join_lane(p); p.vx = f.x * 15; p.vz = f.y * 15
		g.cam_yaw = a[1] + PI + .4; g.cam_free = 99; await frames(20); await shot("chase"); await frames(150); print("추격 안정된 뒤 fps ", Engine.get_frames_per_second())
	for e in [["wild0", Vector2(-2300, -2200), 0.0, 15.0], ["wild1", Vector2(2700, -1900), 0.0, 15.0], ["wild2", Vector2(-2500, -5200), 1.2, 15.0], ["wild3", Vector2(3000, -5300), 1.0, 17.3], ["home0", Vector2(1080, -950), 0.0, 15.0], ["home1", Vector2(1080, -950), -.6, 21.0]]:
		if not e[0] in want: continue
		var a := side(e[1]); g.weather.set_kind("clear", true); g.hour = e[3]; g._set_env(); g.respawn(a[0]); g.cam_yaw = a[1] + e[2]; g.cam_free = 99; g.hud.visible = false; g.me.hidden = true; await frames(60); await shot(e[0])
	if want.has("court"): # 밤 농구장과 헬리콥터
		var c: Dictionary = load("res://scripts/world.gd").courts[1]; g.hour = 21.5; g._set_env(); g.respawn(Vector2(c.at.x - 6 * cos(c.yaw), c.at.y + 6 * sin(c.yaw))); g.cam_yaw = c.yaw - PI / 2; g.cam_free = 99; g.hud.visible = false; await frames(60)
		g.stars = 3; g.heat = 3.5; g.seen = true; g.chase._spawn(); await frames(5); g.chase.at = Vector3(g.px, g.me.y + 22, g.pz) + Vector3(sin(g.cam_yaw), 0, cos(g.cam_yaw)) * 36; g.chase.vel = Vector3.ZERO; g.chase.see = true; await frames(4); await shot("court"); g.clear_stars(); g.chase.clear(); want.erase("court")
	for k in ["camp", "glade", "orchard", "pasture", "farm"]: # 길가 자리
		if not k in want: continue
		for c in W.side: for e in W.side[c]:
			if e[2] != k or e[0].x > 0 and k == "camp": continue
			var f := Vector2(sin(e[1]), cos(e[1])); var v: Vector2 = e[0] + f * 15.0 + Vector2(f.y, -f.x) * 9.0; g.hour = 18.6 if k in ["camp", "glade"] else 15.0; g._set_env(); g.respawn(v); g.cam_yaw = atan2(e[0].x - v.x, e[0].y - v.y); g.cam_free = 99; g.hud.visible = false; g.me.hidden = true; await frames(60); await shot(k); want.erase(k)
	if has("menu"): g.hud.open_menu(); await frames(4); await shot("menu")
	quit()
## v 가까운 길의 인도 위 자리와 길 방향 [자리, 방향]. inn은 연석 안쪽으로 들어간 거리
func side(v: Vector2, inn := -2.0) -> Array:
	var q = load("res://scripts/world.gd").near(v.x, v.y); var s := clampf(q.s, minf(20, q.e.len * .3), maxf(q.e.len * .5, q.e.len - 60)); var f: Vector2 = q.e.dir(s); var p: Vector2 = q.e.at(s)[0]; return [p + Vector2(-f.y, f.x) * maxf(0, q.e.w - inn), atan2(f.x, f.y)]
func City(): return root.get_node("City")
func Sfx_off() -> void: root.get_node("Sfx").enabled = false
