extends SceneTree
## 놀다가 새로 준비하는 셰이더(파이프라인) 수를 센다. 놀이 중에 생기면 그 순간 멈칫한다: godot --path . --rendering-method mobile -s tests/pipes.gd -- fx|place|town
const KEYS := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
var g; var C; var W; var was := [0, 0, 0, 0]; var total := 0
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func fr(n: int) -> void: for i in n: await process_frame
func step(nm: String) -> void:
	await fr(3); var now := KEYS.map(func(k): return int(Performance.get_monitor(k))); var d := range(4).map(func(i): return now[i] - was[i]); was = now
	if nm != "": total += d[0] + d[1] + d[2]; print("준비 %-10s 메시 %d 표면 %d 그리기 %d 특수 %d" % ([nm] + d))
func go(v: Vector2) -> void: g.respawn(v); g.cam_yaw = 0; await fr(1)
func _run() -> void:
	C = root.get_node("City"); W = load("res://scripts/world.gd"); g.auto_quality = false; root.get_node("Sfx").enabled = false; await fr(3)
	while load("res://scripts/geo.gd").made != null: await fr(1)
	await step(""); var t0 := Time.get_ticks_msec(); print("첫 화면까지 ", was); g.start(); g.hud.visible = false; g.weather.set_kind("clear", true); await go(load("res://scripts/town.gd").start); await step("시작")
	match OS.get_cmdline_user_args()[0]:
		"fx":
			var p := Vector3(g.px, g.me.y + 1, g.pz + 3)
			g.puff(p, Vector3.UP, .3, 0, 2, Color.WHITE); await step("연기")
			for i in 8: g._skid.set_instance_transform(i, Transform3D(Basis(), p))
			await step("바퀴 자국"); g.stain(p.x, p.z, 1); await step("얼룩")
			var c = g.cars.make("police", g.px + 3, g.pz + 6, 0, "park"); c.y = g.me.y; await step("경찰차"); g.cars.hurt(c, 80); await step("부서진 차")
			for t in ["truck", "sport", "van", "taxi", "suv", "hatch"]: g.cars.make(t, g.px - 3, g.pz + 6, 0, "park").y = g.me.y; await step(t)
			g.fight.give("pistol", 60); g.fight.weapon = "pistol"; g.fight.attack(); await step("총")
			g.weather.set_kind("rain", true); await step("비"); g.hour = 22.0; g._set_env(); await step("밤")
		"place":
			for q in ["gas", "diner", "view", "farm"]:
				for s in W.stops: if s.k == q: await go(s.c + Vector2(0, -20)); break
				await step(q)
		"life": # 헬리콥터, 농구장, 물고기, 소문난 동네
			g.hour = 22.5; await fr(2); await step("밤"); g.stars = 3; g.heat = 3.5; g.seen = true; g.chase._spawn(); await fr(12); g.chase.at = Vector3(g.px, g.me.y + 24, g.pz + 30); g.chase.see = true; g.cam_yaw = 0; await step("헬기"); g.clear_stars(); g.chase.clear()
			await go(Vector2(W.COURTS[1][1], W.COURTS[1][2])); await fr(30); await step("농구장"); g.hoops.use(); await fr(20); await step("공")
			for k in load("res://scripts/fish.gd").LOOK: var m := MeshInstance3D.new(); m.mesh = load("res://scripts/fish.gd").mesh(k); g.add_child(m); m.position = Vector3(g.px, g.me.y + 1, g.pz + 3); await fr(1)
			await step("물고기")
		"town":
			for v in [Vector2(620, -6720), Vector2(-2300, -6000), Vector2(2900, -1750), Vector2(150, 1160), Vector2(90, 330)]: await go(v); await step(str(v))
	print("놀다가 생긴 준비 ", total, "  ", (Time.get_ticks_msec() - t0) / 1000, "초"); quit()
