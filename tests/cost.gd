extends SceneTree
## 한 화면을 계산하는 데 드는 시간을 일마다 나눠 잰다(그림 빼고): godot --headless --path . -s tests/cost.gd -- [stand|walk|drive|chase|farm]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var what: String = OS.get_cmdline_user_args()[0]; seed(3); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); var C = root.get_node("City"); var W = load("res://scripts/world.gd")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; for i in 3: await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0 # 쉬는 시간 없이
	g.start(); var o := Vector2(-2300, -6000) if what == "wood" else Vector2(2900, -1750) if what == "farm" else Vector2.ZERO; var e = null
	for q in W.edges: if q.k == "main" and q.len > 90 and (e == null or q.at(q.len / 2)[0].distance_to(o) < e.at(e.len / 2)[0].distance_to(o)): e = q
	var l = g.cars.lane_at(e, 1.0, 40, 3.0); g.respawn(l[0] + (Vector2(-l[1].y, l[1].x) * 6 if what in ["stand", "walk"] else Vector2.ZERO)); g.health = 1e9; g.shops.max_hp = 1e9
	if what in ["drive", "chase", "wood"]:
		var c = g.cars.make("sport", l[0].x, l[0].y, atan2(l[1].x, l[1].y), "flee"); c.y = e.y_at(40); g.cars.join_lane(c); g.car = c; g.me.hidden = true; c.driver = true; c.mission = true
		physics_frame.connect(func(): c.mode = "flee"; c.hp = 100; g.cars.drive_lane(c, 1 / 60.0); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake)
	if what == "chase": g._set_stars(4)
	for i in 600: await process_frame
	while C.live.values().any(func(q): return q.job >= 0): await process_frame
	var hist := PackedInt32Array(); hist.resize(64); var on := [true]; var spy := Thread.new()
	spy.start(func(): while on[0]: hist[C.at] += 1; OS.delay_usec(50))
	RenderingServer.frame_pre_draw.connect(func(): C.at = 26); RenderingServer.frame_post_draw.connect(func(): C.at = 27)
	var a := []; var t0 := Time.get_ticks_usec()
	for i in 900:
		if what == "walk": g.hud.stick = Vector2(0, -1)
		var u := Time.get_ticks_usec(); await process_frame; a.append((Time.get_ticks_usec() - u) / 1000.0)
	on[0] = false; spy.wait_to_finish(); var tot := 0; for v in hist: tot += v
	var per := (Time.get_ticks_usec() - t0) / 900000.0; a.sort(); var o2 := []; for i in C.DOING.size(): o2.append([hist[i] * per / tot, C.DOING[i]])
	o2.sort_custom(func(x, y): return x[0] > y[0]); print("%s 한 화면 %.2fms (느린 1%% %.1f) 사람 %d 차 %d 가로등 %d: %s" % [what, per, a[891], g.people.list.size(), g.cars.list.size(), C.lamp_props.size(), ", ".join(o2.slice(0, 13).map(func(q): return "%s %.2f" % [q[1], q[0]]))]); quit()
