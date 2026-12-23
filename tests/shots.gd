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
	if want.size() and not name in want: return
	await frames(3); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name]); print("shot ", name, " fps ", Engine.get_frames_per_second())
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
		for t in ["hatch", "sedan", "sport", "taxi", "van", "truck", "police"]: g.cars.make(t, City().HALF + 14, -20.0 - i * 4, -.9, "park").mission = true; i += 1
		if g.car: g.toggle_car()
		g.respawn(Vector2(City().HALF + 5, -32)); g.cam_yaw = PI / 2; g.cam_pitch = .35; g.cam_free = 99; await frames(30); await shot("types")
	if has("night"):
		g.hour = 21.5; g._set_env(); if g.car: g.toggle_car()
		g.respawn(Vector2(City().road(2) + 25, City().road(5) + 10)); g.cam_yaw = -PI / 2 + .2; g.cam_free = 99; await frames(40); await shot("night")
	if has("chase"):
		g.hour = 18.2; g._set_env(); if g.car: g.toggle_car()
		var c = g.cars.make("sedan", City().road(5) + 3.4, 100, PI, "park", "#2f5d8a"); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z; g.toggle_car(); g._set_stars(3); c.vz = -15
		for k in 2: var p = g.cars.make("police", c.x - 3 + k * 5, c.z + 11 + k * 5, PI, "police"); p.a = Vector2i(5, 6); p.b = Vector2i(5, 5); p.vz = -15
		g.cam_yaw = .3; g.cam_free = 99; await frames(20); await shot("chase")
	if has("menu"): g.hud.open_menu(); await frames(4); await shot("menu")
	quit()
func City(): return root.get_node("City")
func Sfx_off() -> void: root.get_node("Sfx").enabled = false
