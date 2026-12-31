extends SceneTree
## 건물 안과 지하철 화면: godot --path . -s tests/inside.gd -- 폴더 sub (bar0, food0, home0 같은 자리 이름)
var g; var out := "/tmp/fs"
func _initialize() -> void: _run.call_deferred()
func fr(n: int, d := true) -> void:
	root.disable_3d = d
	for i in n: await process_frame
	root.disable_3d = false
func shot(n: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("shot ", n, " fps ", Engine.get_frames_per_second())
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	var a := OS.get_cmdline_user_args(); out = a[0]; var k: String = a[1]; DirAccess.make_dir_recursive_absolute(out); root.get_node("Sfx").enabled = false; g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; g.start(); g.hour = 18.2 if k != "food0" else 12.5; g.fight.weapon = "fist"; await fr(10)
	if k.begins_with("sub"):
		var S = load("res://scripts/metro.gd").stations; var s = S[0]; for q in S: if q.stop == "스크린 스퀘어": s = q
		g.respawn(s.at + s.street * 9); g.me.yaw = atan2(-s.street.x, -s.street.y); g.cam_yaw = g.me.yaw + .35; g.cam_free = 99; await fr(60); await shot("sub_out"); g.metro.enter(s); g.metro.t = 6.0; await fr(12); await shot("sub_in"); g.me.x = s.at.x - 4; g.me.z = s.at.y + 5; g.cam_yaw = PI * .22; g.cam_free = 99
		for i in 1500: await fr(1); if g.metro.state == "open" and g.metro.open > .95: break
		await shot("sub_train"); g.me.x = s.at.x + 1; g.me.z = s.at.y + 9.5; g.cam_yaw = PI / 2 - .12; await fr(20); await shot("sub_car"); 
		for i in 6000: await fr(1); if g.metro.state == "ride" and g.metro._go > 8: break
		g.cam_yaw = .5; await fr(5); await shot("sub_ride"); quit(); return
	for p in g.rooms.doors: if p.id == k:
		g.shops.homes[k] = true; g.respawn(p.at + p.out * 7); g.cam_yaw = atan2(-p.out.x, -p.out.y) + .3; g.cam_free = 99
		g.rooms.enter(p); g.cam_free = 99; g.cam_yaw += .25; await fr(20); await shot(k + "_a")
		var q: Vector2 = g.rooms.w(p, -1.0, 5.2); g.me.x = q.x; g.me.z = q.y; g.cam_yaw += PI - .5; g.cam_pitch = .2; await fr(20); await shot(k + "_b")
	quit()
