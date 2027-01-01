extends SceneTree
## 겨울(1.5.9) 검사: godot --headless -s tests/snow.gd -- season|pile|save|road|ball|plow|dress|prints
var g; var C; var bad := 0
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _go.call_deferred()
func stop_from(v: float, t: String) -> float: # v로 달리다 밟으면 몇 m에 서나
	var K = g.cars; var AT: Vector2 = load("res://tests/feel.gd").get_script_constant_map().get("AT", Vector2(0, 0)); var c = K.make(t, AT.x, AT.y, PI, "player"); g.car = c;  K.list.assign([c]); g.px = AT.x; g.pz = AT.y; c.yaw = PI; c.gear = 4; c.driver = true; c.set("held", true); c.vx = 0; c.vz = -v; var z: float = c.z; var i := 0
	while c.speed() > .5 and i < 900: c.thr = 0; c.brake = 1; c.on = 0; K.step(c, 1 / 60.0); i += 1
	print("   ", t, " snow %.2f icy %.2f wet %.2f grounded %s i %d" % [Feel_().snow, Feel_().icy(c), g.weather.wet, c.grounded, i]); return absf(c.z - z)
func _go() -> void:
	DirAccess.remove_absolute("user://save.json"); C = root.get_node("City"); seed(4); g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await f(3); g.start(); g.opt.tips = false; await f(5); var W = g.weather; var a: String = OS.get_cmdline_user_args()[0]
	match a:
		"season":
			ok(not W.winter and W.cover == 0, "처음은 가을"); W.set_kind("rain", true); W.turn(true); ok(W.kind == "snow", "비가 눈으로 바뀐다"); await f(5); ok(g.weather.like() == "rain", "눈 오는 날은 비 오는 날로도 친다")
			for i in 60: W.next(); if W.kind in ["rain", "storm"]: ok(false, "겨울에 비가 왔다"); break
			W.since = g.clock - 169; await f(3); ok(not W.winter, "일주일이 지나면 가을"); ok(W.kind not in ["snow", "blizzard"], "가을에는 눈이 없다"); W.pick(1); ok(W.winter and W.cover > .8, "겨울로 고정"); W.since = g.clock - 500; await f(3); ok(W.winter, "고정하면 안 바뀐다"); W.pick(0); await f(3); W.pick(2); ok(not W.winter and W.cover == 0, "가을로 고정")
		"pile":
			W.turn(true); W.set_kind("snow"); W.left = 999; W.cover = 0; for i in 12000: W.tick(1 / 30.0); W.left = 999
			ok(W.cover > .9, "눈이 오면 쌓인다 %.2f" % W.cover); W.set_kind("clear"); for i in 20000: W.tick(1 / 30.0); W.left = 999
			ok(W.cover > .5 and W.cover < .7, "겨울에는 다 녹지 않는다 %.2f" % W.cover); ok(W.wet > .3, "녹은 눈으로 길이 젖는다 %.2f" % W.wet); W.turn(false); W.set_kind("clear"); for i in 6000: W.tick(1 / 30.0); W.left = 999
			ok(W.cover == 0 and W.wet == 0, "가을이 오면 다 녹는다 %.2f %.2f" % [W.cover, W.wet])
		"save":
			W.pick(1); W.cover = .77; g.save(); W.unpack({season = 2, winter = false, since = 1.0, cover = 0.0}); g.load_save(); ok(W.winter and W.season == 1 and absf(W.cover - .77) < .1, "저장하고 잇는다 %.2f" % W.cover); W.unpack({}); ok(W.winter, "옛 저장은 겨울부터")
		"road":
			g.set_physics_process(false); W.tick(.01); var d0 := stop_from(25, "sedan"); W.turn(true, true); W.set_kind("clear", true); W.cover = .8; W.tick(.01); var d1 := stop_from(25, "sedan"); var d2 := stop_from(25, "suv"); var s0 := stop_from(25, "police"); print("   멈추는 거리 마른 길 %.0f 눈길 %.0f SUV %.0f 경찰 %.0f" % [d0, d1, d2, s0])
			ok(d1 > d0 * 1.2 and d1 < d0 * 2.4, "눈길은 더 미끄럽다"); ok(s0 > d0, "경찰차도 미끄러진다"); var c = g.cars.list[0]; c.on = 0; c.type = "suv"; var u: float = Feel_().icy(c); c.type = "sedan"; ok(u > Feel_().icy(c), "네 바퀴 굴림이 낫다")
		"ball":
			W.turn(true, true); W.set_kind("clear", true); W.cover = .9; g.respawn(Vector2(60, 560)); g.state = "play"; await f(60); ok(g.brawl.snow_label() == "눈 뭉치기", "눈을 뭉칠 수 있다 [%s] 단추 [%s]" % [g.brawl.snow_label(), g.hud._use_name()]); var back := 0; var mad := 0
			for q in 10:
				g.people.list = g.people.list.filter(func(p): return p.kind != "ped"); var p = g.people.make("ped", g.px + 1, g.pz + 6); p.old = false; g.me.yaw = 0; await f(2); p.x = g.px; p.z = g.pz + 5; p.stop = 5; g.brawl.snow_use(); await f(4); g.brawl.shove(); await f(70); p.stop = 5; if g.brawl._back.size(): back += 1
				elif p.say_t > 0: mad += 1
				var hp: float = g.health; await f(200); if g.health < hp - 8: ok(false, "눈뭉치가 너무 아프다 %.0f" % (hp - g.health))
				g.fight.weapon = "fist"
			ok(back > 2 and back + mad >= 7, "되던진 사람 %d 화낸 사람 %d" % [back, mad]); ok(g.stars == 0, "신고당하지 않는다 %d" % g.stars)
		"plow":
			W.turn(true, true); W.set_kind("clear", true); W.cover = .9; W.plow._t = 0; var seen := 0; for i in 3600: await f(1); seen += int(W.plow.c != null); W.plow._t = minf(W.plow._t, 1)
			ok(W.plow.n > 0 and seen > 300, "제설차가 돈다 %d번 %d초" % [W.plow.n, seen / 60])
		"dress":
			W.turn(true, true); await f(3); var warm := 0; var hat := 0
			for i in 60: var p = g.people.make("ped", 0, 0); load("res://scripts/closet.gd").dress(p, "mid", 0.0, 12.0); warm += int(p.wear[0] in ["coat", "coat2", "hoodp", "jacket", "denim"] or p.job == "hard"); hat += int(p.hat == "beanie"); if p.bare: ok(false, "맨팔")
			ok(warm == 60, "모두 두꺼운 옷 %d/60" % warm); ok(hat > 15, "털모자 %d" % hat)
		"prints":
			W.turn(true, true); W.set_kind("clear", true); W.cover = .9; g.respawn(Vector2(60, 560)); g.state = "play"; await f(10); var n: int = W.prints.n; g.hud.set_process(false); for i in 200: g.hud.stick = Vector2(0, -1); await f(1)
			ok(W.prints.n > n + 4, "발자국 %d" % (W.prints.n - n)); ok(W.prints._q.size() < 4000, "그릴 것이 쌓이지 않는다 %d" % W.prints._q.size())
	print("결과 ", "모두 통과" if bad == 0 else "실패 %d" % bad); quit(bad)
func Feel_(): return load("res://scripts/feel.gd")
