extends SceneTree
## 시골 화면: godot --path . -s tests/country.gd -- farm|mount|peak|lake|town|s0~12|p0~9|x가로,세로,방향 [출력폴더]
var g
const V := {farm = [2700, -2000, 60, .6, -.35], mount = [-900, -3300, 60, 3.9, -.02], peak = [-2280, -4650, 30, 2.6, -.2], red = [2160, -5000, 12, 1.4, -.05], lake = [-300, -3400, 40, 2.6, -.2], inter = [790, -3140, 45, 3.9, -.45], jn = [375, -6573, 34, 1.2, -.9], fork = [560, -2440, 40, 3.3, -.45], join = [560, -1620, 30, 3.6, -.3], town = [620, -6500, 70, 3.3, -.45], road = [-4150, -1900, 6, 3.2, -.05], climb = [-1900, -4300, 25, 3.6, -.3], over = [0, 1800, 1500, 3.14, -.35], edge = [1500, -700, 40, 1.6, -.25], air = [0, 900, 700, 3.14, -.45], wood = [-2600, -1950, 6, 5.0, 0.0]}
func _initialize() -> void: _run.call_deferred()
## s3 = 세 번째 이름난 곳, p1 = 첫 번째 부두를 길 쪽에서 본다
func _spot(W, k: String) -> Array:
	var i := int(k.substr(1)); var o: Vector2; var yaw: float; var d := 34.0
	if k[0] == "x": var c := k.substr(1).split(","); o = Vector2(float(c[0]), float(c[1])); yaw = float(c[2]) + .5; d = 26.0
	elif k[0] == "p": o = W.piers[i].a; yaw = atan2(W.piers[i].d.x, W.piers[i].d.y) + 2.4; d = 22.0; o += W.piers[i].d * 12
	else: o = W._lay[i][0]; yaw = W._lay[i][1] + .5; d = {11: 190.0, 9: 90.0, 10: 80.0}.get(i, 34.0)
	return [o.x + sin(yaw) * d, o.y + cos(yaw) * d, d * .36 + 1.4, yaw + PI, -.3]
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	var k: String = OS.get_cmdline_user_args()[0]; var W0 = load("res://scripts/world.gd"); var v: Array = V[k] if V.has(k) else _spot(W0, k); root.get_node("Sfx").enabled = false; g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; g.start(); g.hour = 15.0; g.weather.set_kind("clear", true); root.disable_3d = true
	var e: Dictionary = load("res://scripts/world.gd").near(v[0], v[1]); g.respawn(Vector2(e.x, e.z)); 
	for i in 150: await process_frame
	g.process_mode = Node.PROCESS_MODE_DISABLED; g.hud.visible = false; root.disable_3d = false; var W = load("res://scripts/world.gd"); var p := Vector2(v[0], v[1]) if v[2] > 13 or not V.has(k) else Vector2(e.x, e.z)
	var c := Camera3D.new(); root.add_child(c); c.far = 9000; c.fov = 62; c.global_position = Vector3(p.x, maxf(W.land(p.x, p.y), 0.0) + v[2], p.y); c.look_at(c.global_position + Vector3(sin(v[3]) * cos(v[4]), sin(v[4]), cos(v[3]) * cos(v[4]))); c.current = true
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_0.png" % [OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "/tmp/fs", k]); quit()
