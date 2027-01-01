class_name Plow extends Node3D
## 제설차(1.5.9): 눈이 쌓이면 주황 픽업 한 대가 앞에 삽날을 달고 큰길을 천천히 돌며 눈을 밀어낸다. 다른 차와 똑같이 달리고, 뒤로는 길바닥이 드러난다(prints.gd)
var game; var c = null; var _t := 12.0; var _m: MeshInstance3D; var _was := Vector2.INF; var _lamp: MeshInstance3D; var n := 0
func setup(g) -> void:
	game = g; var b := Geo.new(); var Y := Color("#e2a313"); var D := Color("#2a2c2e"); var W := 2.5
	var arc := []; for i in 8: var a := lerpf(-.95, .85, i / 7.0); arc.append(Vector2(.46 - cos(a) * .46, .42 + sin(a) * .50)) # 안으로 휜 삽날의 옆모습 (앞뒤, 높이)
	for i in 7:
		var p: Vector2 = arc[i]; var q: Vector2 = arc[i + 1]; var k := Y.darkened(.25 * (1 - i / 6.0)) if i else Color("#8d9296")
		for s in [0.0, -.05]:
			var a := Vector3(-W / 2, p.y, -p.x + s); var e := Vector3(W / 2, p.y, -p.x + s); var f := Vector3(W / 2, q.y, -q.x + s); var h := Vector3(-W / 2, q.y, -q.x + s)
			if s == 0.0: b.tri(a, e, f, k); b.tri(a, f, h, k)
			else: b.tri(a, f, e, k.darkened(.3)); b.tri(a, h, f, k.darkened(.3))
	for x in [-.9, -.3, .3, .9]: b.box(x, .10, -.26, .05, .74, .12, D) # 뒤를 받치는 살
	b.box(0, .34, -.62, .5, .14, .8, D); b.box(-.42, .30, -.66, .10, .10, .72, D); b.box(.42, .30, -.66, .10, .10, .72, D)
	for x in [-1.22, 1.22]: b.box(x, .9, -.1, .025, .55, .025, Color("#d8491c")) # 폭을 알리는 깃대
	_m = MeshInstance3D.new(); _m.mesh = b.mesh(City._sm("matte2", {rough = .5, spec = .4})); add_child(_m)
	var l := Geo.new(); l.ball(Vector3.ZERO, Vector3(.13, .10, .13), Color("#ffb020")); _lamp = MeshInstance3D.new(); _lamp.mesh = l.mesh(Geo.mat({shading_mode = 0})); add_child(_lamp); visible = false
func clear() -> void: Sfx.loop("plow", 0.0); c = null; visible = false; _was = Vector2.INF
func tick(dt: float) -> void:
	if c != null and (not is_instance_valid(c) or c.gone or c.dead or c == game.car or c.mode != "traffic" or c not in game.cars.list): clear()
	if c == null:
		_t -= dt; if _t > 0 or not game.weather.winter or game.weather.cover < .3 or game.me.inside or game.state != "play": return
		_t = randf_range(14, 30); c = game.cars.spawn_road("truck", "traffic", 80.0, 170.0, ["st", "main"]); if c == null: return
		c.color = Color("#d9731a"); c.cruise = .5; n += 1; visible = true; _was = Vector2.INF
	var f: Vector2 = c.fwd(); c.cruise = minf(c.cruise, .55); var d: float = Vector2(c.x - game.px, c.z - game.pz).length(); if d > 260: c.gone = true; clear(); return
	var tip: Vector2 = Vector2(c.x, c.z) + f * (c.spec.L * .5 + .42); transform = Transform3D(Basis(Vector3.UP, c.yaw), Vector3(tip.x, c.y + .02, tip.y)); _m.rotation.y = .38; _lamp.position = Vector3(0, c.spec.h + .10, -c.spec.L * .5 - .5)
	_lamp.visible = fmod(Time.get_ticks_msec() * .001, .7) < .35; var v: float = absf(c.speed())
	if d < 24 and _was != Vector2.INF and _was.distance_to(tip) < 5: if _was.distance_to(tip) > .25: game.weather.prints.line(_was, tip, 2.4, 1.0); _was = tip
	elif _was == Vector2.INF or d >= 24: _was = tip
	if d < 24 and _was.distance_to(tip) > 5: _was = tip
	if v > 2 and d < 60 and randf() < dt * v * 2.2: var r := Vector2(-f.y, f.x); game.puff(Vector3(tip.x + r.x * 1.1, c.y + .3, tip.y + r.y * 1.1), Vector3(r.x * 2.6 + f.x * v * .5, 1.4, r.y * 2.6 + f.y * v * .5), .28, 1.6, .8, Color(.92, .95, 1.0, .6))
	Sfx.loop("plow", clampf(1 - d / 42, 0, 1) * clampf(v / 5, 0, 1) * .5)
