extends SceneTree
## 화면 확인용: xvfb-run godot --path . -s tests/shots.gd -- 출력폴더 [장면,...]
var g; var out := "/tmp/shots"; var want := []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: want = a[1].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func shot(name: String) -> void:
	if want.size() and not name in want and name != "carz" and name != "face": return
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name]); print("shot ", name, " fps ", Engine.get_frames_per_second(), " 삼각형 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " 드로콜 ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func has(n: String) -> bool: return want.is_empty() or n in want
func _run() -> void:
	g.auto_quality = false; Sfx_off()
	await frames(20)
	if has("title"): await shot("title")
	g.start(); await frames(30)
	if has("walk"): await shot("walk")
	if has("street"):
		g.respawn(Vector2(City().road(3) + 30, City().road(2) + 10)); g.cam_yaw = PI / 2; g.cam_free = 99; await frames(40); await shot("street")
	if has("car"):
		var c = g.cars.make("sport", City().road(2) + 3.4, City().road(5) - 20, PI, "park", "#c9302c"); g.me.x = c.x + 2; g.me.z = c.z; g.px = c.x + 2; g.pz = c.z; g.toggle_car(); g.cam_yaw = PI - .5; g.cam_free = 99; c.vz = -14; await frames(30); await shot("car")
	if has("types"):
		g.hour = 10.0; g._set_env(); var i := 0
		for t in ["hatch", "sedan", "sport", "taxi", "van", "suv", "truck", "police"]: g.cars.make(t, City().HALF + 14, -20.0 - i * 4, -.9, "park").mission = true; i += 1
		if g.car: g.toggle_car()
		g.respawn(Vector2(City().HALF + 5, -32)); g.cam_yaw = PI / 2; g.cam_pitch = .35; g.cam_free = 99; await frames(30); await shot("types")
	if "ny" in want or "sky" in want: # 동네별 건물
		var C = City(); g.hour = 15.5; g.weather.set_kind("clear", true); g._set_env(); g.respawn(Vector2(C.road(5) + 30, C.road(5) + 11)); await frames(12); g.set_physics_process(false); g.set_process(false); g.hud.visible = false; g.cam.fov = 62
		var L := [[Vector3(C.road(6) + 14, 2, C.road(3)), Vector3(C.road(6) + 34, 10, C.road(3) + 14)], [Vector3(C.road(3) + 20, 1.9, C.road(1) + 1), Vector3(C.road(3) + 44, 5, C.road(1) + 20)], [Vector3(C.road(1) - 3, 1.9, C.road(5) + 6), Vector3(C.road(1) + 14, 7, C.road(5) + 40)], [Vector3(C.road(5) + 1, 1.9, C.road(6) - 8), Vector3(C.road(5) - 12, 30, C.road(5) - 60)]] if "ny" in want else [[Vector3(C.HALF + 150, 60, 200), Vector3(0, 40, 0)], [Vector3(-40, 55, 330), Vector3(20, 40, 0)], [Vector3(C.road(5) + 42, 34, C.road(1) + 70), Vector3(C.road(5) + 42, 8, C.road(1) - 30)], [Vector3(C.road(6) + 80, 40, C.road(2) - 40), Vector3(C.road(6) + 30, 12, C.road(3) + 40)]]
		for e in L: g.cam.position = e[0]; g.cam.look_at(e[1]); want.append("n%d" % want.size()); await shot(want[-1])
		quit(); return
	if "curb" in want: # 거리 물건: 교차로, 우체통과 소화전 쪽
		var C = City(); g.hour = 10.0; g.weather.set_kind("clear", true); g._set_env(); g.respawn(Vector2(C.road(5) + 30, C.road(5) + 11)); await frames(12); g.set_physics_process(false); g.set_process(false); g.hud.visible = false; g.cam.fov = 60
		for e in [[Vector3(C.road(5) + 13, 1.8, C.road(5) + 21), Vector3(C.road(5) + 3, 4, C.road(5) - 9)], [Vector3(C.road(5) + 74, 1.7, C.road(5) + 11.5), Vector3(C.road(5) + 62, .9, C.road(5) + 8)], [Vector3(C.road(5) + 34, 1.7, C.road(5) + 11.5), Vector3(C.road(5) + 20, 1.2, C.road(5) + 8.5)], [Vector3(C.road(2) + 9.5, 1.7, C.road(6) + 10), Vector3(C.road(2) + 9, 3, C.road(6) + 50)]]: g.cam.position = e[0]; g.cam.look_at(e[1]); want.append("curb%d" % want.size()); await shot(want[-1])
		quit(); return
	if "props" in want or "night6" in want: # 지하철 입구, 수레, 김, 밤거리
		var C = City(); var nt := "night6" in want; g.start(); g.weather.set_kind("clear", true); g.hour = 21.5 if nt else 11.0; g._set_env(); g.hud.visible = false; await frames(6); g.set_physics_process(false); g.set_process(false); g.me.hidden = true; g.people.draw(); g.cam.fov = 60; var q := 0
		var L := [[Vector3(C.road(5) + 1, 1.8, C.road(6) - 8), Vector3(C.road(5) - 8, 26, C.road(5) - 60)], [Vector3(C.HALF + 150, 40, 200), Vector3(0, 50, 0)], [Vector3(C.road(6) + 10, 1.8, C.road(3) - 2), Vector3(C.road(6) + 34, 7, C.road(3) + 14)]]
		if not nt: L = []; for e in C.subs.slice(2, 4) + C.carts.slice(1, 3): L.append([Vector3(e.x, 1.9, e.y) + (Vector3(4.6, 0, 3.4)), Vector3(e.x, .9, e.y)])
		for e in L: C.update_steam(e[0], 9.0); g.cam.position = e[0]; g.cam.look_at(e[1]); want.append("p%d" % (q + (10 if nt else 0))); await shot(want[-1]); q += 1
		quit(); return
	if "wreck" in want: # 찌그러진 차
		var C = City(); g.start(); g.weather.set_kind("clear", true); g.hour = 14.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.set_process(false); g.me.hidden = true; g.people.list.clear(); g.people.draw(); g.cars.list.clear(); var x: float = C.road(5); var z: float = C.road(6) - 14; var q := 0
		for e in [["sedan", "#2f5d8a", Color(.95, 0, 0, 0)], ["taxi", "", Color(.45, 0, .8, 0)], ["truck", "#8c2f28", Color(.7, 0, 0, .5)], ["sport", "#c9302c", Color(0, .9, 0, .4)]]: var c = g.cars.make(e[0], x + (-3.0 if q % 2 else 3.0), z - q / 2 * 9.0, (.6 if q % 2 else -.6) if q < 3 else 2.6, "park", e[1]); c.dmg = e[2]; q += 1
		g.cars.draw(0); g.cam.fov = 46; q = 0
		for e in [[Vector3(x + 1, 1.7, z + 6), Vector3(x + 3, .7, z)], [Vector3(x - 1, 1.7, z + 6), Vector3(x - 3, .7, z)], [Vector3(x + 1, 1.7, z - 2.5), Vector3(x + 3, .8, z - 9)], [Vector3(x - 1, 1.7, z - 3), Vector3(x - 3, .7, z - 9)]]: g.cam.position = e[0]; g.cam.look_at(e[1]); want.append("w%d" % q); await shot(want[-1]); q += 1
		quit(); return
	if "fleet" in want: # 거리 한가운데 세워 가까이 보기
		var C = City(); g.start(); g.weather.set_kind("clear", true); g.hour = 14.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.set_process(false); g.me.hidden = true; g.people.list.clear(); g.people.draw(); g.cars.list.clear(); var q := 0; var x: float = C.road(5); var z: float = C.road(6) - 14
		for e in [["taxi", ""], ["police", ""], ["truck", "#8c2f28"], ["suv", "#1c1f24"], ["sedan", "#2f5d8a"], ["sport", "#c9302c"]]: g.cars.make(e[0], x + (-3.0 if q % 2 else 3.0), z - q / 2 * 9.0, .5 if q % 2 else -.5, "park", e[1]); q += 1
		g.cars.draw(0); g.cam.fov = 50; q = 0
		for e in [[Vector3(x, 1.7, z + 8), Vector3(x, .8, z)], [Vector3(x + .5, 1.7, z - 1.5), Vector3(x, .8, z - 9)], [Vector3(x, 1.6, z - 10.8), Vector3(x, .7, z - 18)], [Vector3(x - 7, 2.2, z - 16.5), Vector3(x - 1, .8, z - 10)]]: g.cam.position = e[0]; g.cam.look_at(e[1]); want.append("f%d" % q); await shot(want[-1]); q += 1
		quit(); return
	if "cars" in want:
		g.hour = 15.0; g._set_env(); g.hud.visible = false; g.start(); g.set_physics_process(false); g.me.hidden = true; g.people.list.clear(); g.people.draw(); g.cars.list.clear(); var ii := 0
		for t in ["hatch", "sedan", "sport", "taxi", "van", "suv", "truck", "police"]: g.cars.make(t, City().HALF + 14 + (ii % 2) * 1.5, -20.0 - ii * 3.6, -2.2 if ii < 4 else -.7); ii += 1
		g.cars.draw(0); g.cam.position = Vector3(City().HALF + 3.5, 3.4, -31); g.cam.fov = 78; g.cam.look_at(Vector3(City().HALF + 16, .3, -31)); await shot("cars"); g.cam.fov = 40; g.cam.position = Vector3(City().HALF + 8, 1.7, -24.5); g.cam.look_at(Vector3(City().HALF + 14, .6, -27)); await shot("carz"); quit(); return
	if "shop" in want:
		g.hour = 13.0; g._set_env(); g.cash = 5000; g.respawn(g.shops.places[0].at + Vector2(0, 1)); await frames(4); g.hud._down(3, g.hud._pads().shop[0]); g.shops._pick_wear("top", 6); g.shops.set_tab("eye"); g.shops._pick_wear("eye", 1); await shot("shop"); g.hud.close_shop()
		g.respawn(g.shops.places[7].at); await frames(3); g.shops.open(g.shops.places[7]); g.shops._buy_car("sport", 1); await shot("carz"); quit(); return
	if "jobs" in want:
		g.hour = 17.6; g.weather.set_kind("clear", true); g._set_env(); g.jobs.start(g.shops.places.filter(func(p): return p.id == "race0")[0]); await frames(60); g.jobs.count = 0; for c in g.jobs.racers + [g.jobs.mine]: c.vx = sin(c.yaw) * 9; c.vz = cos(c.yaw) * 9
		await frames(12); await shot("jobs"); g.jobs.stop(); g.toggle_car(); g.cars.list.clear(); g.car = null; g.me.hidden = false; var ar = g.shops.places.filter(func(p): return p.id == "arena")[0]; g.respawn(ar.at); g.jobs.start(ar); g.jobs.wave = 4; g.jobs.rest = .1; g.fight.give("shotgun", 20); g.fight.weapon = "shotgun"; await frames(60); g.cam_yaw = atan2(g.jobs.foes[1].x - g.px, g.jobs.foes[1].z - g.pz); await frames(3); g.fight.attack(); await frames(2); await shot("carz"); quit(); return
	if "rain" in want:
		g.hour = 14.0; g.weather.set_kind("storm", true); g._set_env(); g.respawn(Vector2(City().road(2) + 30, City().road(3) + 9.6)); g.cam_yaw = PI / 2 + .3; g.cam_free = 99
		for k in 5: var p = g.people.make("ped", g.px + 4 + k * 2.4, g.pz + (k % 3) * 1.0); p.rainy = .1; p.tx = g.px - 20; p.tz = p.z
		await frames(30); await shot("rain"); await frames(100); print("비 안정된 뒤 fps ", Engine.get_frames_per_second()); g.hour = 22.0; g._set_env(); await frames(20); await shot("carz"); quit(); return
	if "mart" in want or "gem" in want:
		var gem: bool = "gem" in want; g.hour = 14.0; g._set_env(); g.fight.give("pistol", 30); g.fight.weapon = "pistol"; var p = g.rooms.list[3 if gem else 0]; g.respawn(p.at); await frames(3); g.rooms.enter(p); g.cam_yaw += -.45; g.cam_free = 99; await frames(8); await shot("gem" if gem else "mart")
		var q: Vector2 = g.rooms.w(p, 1.6, 4.4) if not gem else g.rooms.w(p, 1.6, 3.2); g.me.x = q.x; g.me.z = q.y; g.px = q.x; g.pz = q.y; g.cam_yaw = atan2(p.clerk.x - q.x, p.clerk.y - q.y); g.rooms.threat(g.rooms.clerk); await frames(8); g.rooms.act = "till"; await shot("carz"); if OS.get_name() == "macOS": await frames(150); print("실내 안정된 뒤 fps ", Engine.get_frames_per_second())
		quit(); return
	if "talk" in want:
		g.hour = 16.0; g._set_env(); g.respawn(Vector2(City().road(2) + 30, City().road(3) + 10.6)); g.people.list.assign([g.me]); g.cam_yaw = PI / 2; g.cam_free = 99
		var a = g.people.make("ped", g.px + 3, g.pz + .4); var b = g.people.make("ped", g.px + 6, g.pz - 1.2); await frames(3); g.law.greet(a); b.call = 6.0; b.callk = .5; b.calltag = "fight"; g.law.learn(); g.law.post("shot"); await frames(8); await shot("talk"); g.respawn(g.rooms.list[0].at + Vector2(0, 2)); g.cam_yaw = PI; g._set_stars(2); g.last_seen = Vector2(g.px, g.pz + 20); await frames(20); await shot("carz"); quit(); return
	if "fog" in want: g.hour = 8.0; g.weather.set_kind("fog", true); g._set_env(); await frames(20); await shot("fog")
	if "fight" in want:
		g.hour = 15.0; g._set_env(); g.respawn(Vector2(City().road(2) + 40, City().road(3) + 11)); g.cam_yaw = PI / 2; g.cam_free = 99; g.active = 0; g.si = 99; g.fight.owned = {fist = true, bat = true, pistol = true}
		var fs = g.fight.spawn(Vector2(g.px + 5, g.pz), 4, {w = ["fist", "bat", "pistol", "fist"], hp = 60.0}); g.set_physics_process(true); g.active = -1
		await frames(25); g.fight.weapon = "fist"; for k in 7: g.fight.attack(); await frames(4)
		await shot("fight"); g.fight.weapon = "pistol"; g.fight.give("pistol", 40); g.cam_yaw = PI / 2; await frames(6); g.fight.attack(); await shot("carz"); await frames(100); print("싸움 안정된 뒤 fps ", Engine.get_frames_per_second()); quit(); return
	if "garage" in want:
		g.cash = 9000; g.hour = 12.0; g._set_env(); g.shops.homes.home1 = true; g.shops.garage = [{t = "sport", col = "#5b3b8c", eng = 1, tire = 0, body = 2}]; var hp = g.shops.places.filter(func(p): return p.id == "home1")[0]; g.respawn(hp.at); await frames(3); g.shops.open(hp); g.shops.set_tab("garage"); g.shops._take(0); await shot("garage"); g.hud.close_shop(); g.hud.open_menu(); await shot("carz"); quit(); return
	if "face" in want:
		g.hour = 15.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.people.list.clear(); g.cars.list.clear(); g.cars.draw(0); var hx: float = City().HALF + 13
		for k in 6: var p = g.people.make(["player", "ped", "ped", "cop", "ped", "player"][k], hx, -30 + k * .85); p.yaw = -PI / 2 + (.35 if k < 5 else 3.0); p.long = k == 2; p.jacket = k in [1, 4]; p.speed = 0; p.phase = 0
		g.people.draw(); g.cam.position = Vector3(hx - 4.2, 1.5, -27.9); g.cam.fov = 38; g.cam.look_at(Vector3(hx, .92, -27.9)); await shot("face"); quit(); return
	if "heads" in want: # 얼굴 가까이: 표정과 머리 모양
		seed(7); g.hour = 15.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.set_process(false); g.people.list.clear(); g.cars.list.clear(); g.cars.draw(0); var ex: float = City().HALF + 13
		for k in 10: var p = g.people.make("player" if k == 0 else "ped", ex + (k / 5) * 1.5, -30 + (k % 5) * .62 + (k / 5) * .31); p.y += (k / 5) * .32; p.yaw = -PI / 2 + [.0, .5, -.4, .2, -.2][k % 5]; p.speed = 0; p.hello = 2.0 if k == 1 else 0.0; p.flee = 2.0 if k == 2 else 0.0; p.stance = 2.0 if k == 3 else 0.0; p.say_t = 2.0 if k == 4 else 0.0; p.blink = 3
		g.px = ex - 50; g.cam.position = Vector3(ex - 3.4, 1.75, -28.75); g.cam.fov = 21; g.cam.look_at(Vector3(ex, 1.7, -28.75))
		for q in 30: g.people.draw(); await frames(1)
		for p in g.people.list: p.blink = 3
		g.people.draw(); await shot("heads"); g.cam.position = Vector3(ex - 1.6, 1.72, -29.72); g.cam.fov = 17; g.cam.look_at(Vector3(ex, 1.69, -29.72)); g.people.draw(); await shot("heads2"); quit(); return
	if "poses" in want: # 동작별 몸 모양
		g.hour = 15.0; g._set_env(); g.hud.visible = false; g.set_physics_process(false); g.people.list.clear(); g.cars.list.clear(); g.cars.draw(0); var px: float = City().HALF + 13
		for k in 9:
			var p = g.people.make("ped", px, -32 + k * 1.05); p.yaw = -PI / 2 + .6; p.speed = 0; p.phase = 0; p.jacket = k % 3 == 1; p.bare = k % 3 == 2; p.long = k == 1
			match k:
				0: p.speed = 1.4; p.phase = 1.4
				1: p.speed = 1.4; p.phase = 4.0
				2: p.speed = 5.5; p.phase = 1.2
				3: p.speed = 5.5; p.phase = 2.6
				4: p.atk = "cross"; p.ad = .5; p.at = .5 * (1 - g.fight.MOVES.cross.h / .5); p.stance = 2
				5: p.guard = true; p.stance = 2
				6: p.aim = true; p.weapon = "pistol"; p.stance = 2
				7: p.hands = 5
				8: p.fall = 1.0; p.down = 2
		for q in 40: g.people.draw()
		g.people.draw(); g.cam.position = Vector3(px - 7.2, 1.7, -27.8); g.cam.fov = 34; g.cam.look_at(Vector3(px, .9, -27.8)); await shot("poses"); quit(); return
	if has("night"):
		g.hour = 21.5; g._set_env(); if g.car: g.toggle_car()
		g.respawn(Vector2(City().road(2) + 25, City().road(5) + 10)); g.cam_yaw = -PI / 2 + .2; g.cam_free = 99; await frames(40); await shot("night"); await frames(150); print("밤 안정된 뒤 fps ", Engine.get_frames_per_second())
	if has("chase"):
		g.hour = 18.2; g._set_env(); if g.car: g.toggle_car()
		var c = g.cars.make("sedan", City().road(5) + 3.4, 100, PI, "park", "#2f5d8a"); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z; g.toggle_car(); g._set_stars(3); c.vz = -15
		for k in 2: var p = g.cars.make("police", c.x - 3 + k * 5, c.z + 11 + k * 5, PI, "police"); p.a = Vector2i(5, 6); p.b = Vector2i(5, 5); p.vz = -15
		g.cam_yaw = .3; g.cam_free = 99; await frames(20); await shot("chase"); await frames(150); print("추격 안정된 뒤 fps ", Engine.get_frames_per_second())
	if has("menu"): g.hud.open_menu(); await frames(4); await shot("menu")
	quit()
func City(): return root.get_node("City")
func Sfx_off() -> void: root.get_node("Sfx").enabled = false
