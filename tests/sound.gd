extends SceneTree
## 소리 검사: 장면마다 게임이 실제로 섞어 내보내는 소리를 파일로 녹음한다. godot --headless --path . --fixed-fps 60 -s tests/sound.gd -- 출력폴더 drive,town,...
var g; var C; var W; var out := ""; var rec: AudioEffectRecord
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func wait(s: float, f := Callable()) -> void: ## 소리는 실제 시간으로 흐른다
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000:
		if f.is_valid(): f.call((Time.get_ticks_msec() - t0) / 1000.0)
		await physics_frame
func put(x: float, z: float, hour := 14.0) -> void:
	if g.car: g.car.mode = "park"; g.car = null; g.me.hidden = false
	g.hour = hour; g.me.x = x; g.me.z = z; g.px = x; g.pz = z; C.stream(x, z, true); g.me.y = C.ground(x, z)
func ride(type: String, e, s: float) -> void:
	var l = g.cars.lane_at(e, 1.0, s, e.lane()); put(l[0].x, l[0].y); var c = g.cars.make(type, l[0].x, l[0].y, atan2(l[1].x, l[1].y), "player"); c.driver = true; g.me.hidden = true; g.car = c; c.e = e; c.s = s; c.dr = 1.0; g.cars._pick_next(c)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; C = root.get_node("City"); W = load("res://scripts/world.gd"); var S = root.get_node("Sfx"); Engine.max_fps = 60; g.auto_quality = false
	rec = AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec); for i in 3: await physics_frame
	seed(4); g.start(); S.enabled = true; S.fm = 0; g.weather.set_kind("clear", true); var road = null
	for e in W.edges: if e.k == "main" and maxf(absf(e.at(0)[0].x), absf(e.at(0)[0].y)) < 1000 and (road == null or e.len > road.len): road = e
	for k: String in a[1].split(","):
		var kind := k.split("_")
		match kind[0]:
			"town": put(90, 330); await wait(1.5)
			"old": put(-250, 300); await wait(1.5)
			"sub": put(-1050, -900); await wait(1.5)
			"night": put(-1050, -900, 23.0); await wait(1.5)
			"beach": put(150, 1200); await wait(1.5)
			"field", "cric": put(-1700, -3200, 14.0 if kind[0] == "field" else 23.0); await wait(3)
			"panic":
				put(90, 330); await wait(6.0); var pp = g.people.list.filter(func(p): return p.kind == "ped" and not p.hidden and not p.inside); if pp.size(): g.me.x = pp[0].x + 4; g.me.z = pp[0].z; g.px = g.me.x; g.pz = g.me.z; await wait(.3)
				g.people.scare(g.px, g.pz, 40); print("지르는 사람 ", g.people._cry.size())
			"fm", "idle": ride("sedan", road, 20.0); S.fm = 1 if kind[0] == "fm" else 0; await wait(3)
			"shot", "walk", "rain", "horn": put(90, 330); await wait(1.0)
			"drive": ride(kind[1] if kind.size() > 1 else "sedan", road, 20.0)
		if kind[0] == "rain": g.weather.set_kind("storm", true)
		rec.set_recording_active(true)
		match kind[0]:
			"drive": await wait(12, func(t): g.hud.gas = 1.0 if t > 1.5 and t < 8 else 0.0; g.hud.brake = 1.0 if t > 9.5 else 0.0)
			"shot": await wait(7, func(t): if int(t * 60) % 60 == 1: S.play(["shot", "boom", "reload", "ping", "hit", "glass", "crash"][mini(6, int(t))]))
			"walk": await wait(6, func(_t): g.hud.stick = Vector2(0, -1))
			"horn": await wait(4, func(t): if int(t * 60) % 90 == 1: S.at("horn", Vector3(g.px + 12, g.me.y + 1, g.pz), .7))
			_: await wait(8)
		rec.set_recording_active(false); var r = rec.get_recording(); g.hud.stick = Vector2.ZERO; g.hud.gas = 0; g.hud.brake = 0
		if r: r.save_to_wav(out + "/" + k + ".wav")
		var on := []; for q in S.loops: if S.loops[q].playing: on.append("%s %.0fdB x%.2f" % [q, S.loops[q].volume_db, S.loops[q].pitch_scale])
		print(k, " | ", ", ".join(on)); if kind[0] == "rain": g.weather.set_kind("clear", true)
	quit()
