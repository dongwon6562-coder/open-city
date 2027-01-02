class_name Prints extends Node
## 눈 위의 발자국과 바퀴 자국(1.5.9). 카메라 둘레 51.2m를 5cm 칸으로 그린 그림 한 장에 눌린 자리를 덧그린다. 그림은 되풀이해 쓰므로(track_map) 카메라가 움직이면 새로 들어온 줄만 지운다.
## 눈이 오면 조금씩 메워진다. 길바닥(ground, mark)이 읽는다
const N := 1024; const M := 51.2; const K := N / M; const HALF := 22.0; const SNAP := 3.2
var game; var _v: SubViewport; var _c: Node2D; var _q := []; var _o := Vector2.INF; var _t := 0.0; var _fill := 0.0; var _last := {}; var _dot: GradientTexture2D; var on := false; var n := 0
func setup(g) -> void:
	game = g; _v = SubViewport.new(); _v.size = Vector2i(N, N); _v.disable_3d = true; _v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; _v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_dot = GradientTexture2D.new(); _dot.width = 32; _dot.height = 32; _dot.fill = GradientTexture2D.FILL_RADIAL; _dot.fill_from = Vector2(.5, .5); _dot.fill_to = Vector2(1, .5); var r := Gradient.new(); r.offsets = [0.0, .55, 1.0]; r.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, .9), Color(1, 1, 1, 0)]; _dot.gradient = r
	_c = Node2D.new(); _v.add_child(_c); add_child(_v); _c.draw.connect(_paint); RenderingServer.global_shader_parameter_set("track_map", _v.get_texture())

func _paint() -> void:
	for e: Array in _q:
		match e[0]:
			"r": _c.draw_rect(e[1], e[2])
			"l": _c.draw_line(e[1], e[2], e[4], e[3], false)
			"f": _c.draw_set_transform(e[1], e[2]); _c.draw_texture_rect(_dot, e[3], false, e[4]); _c.draw_set_transform(Vector2.ZERO)
	_q.clear()

static func _m(a: float) -> float: return fposmod(a * K, N)
func _rect(x0: float, x1: float, z0: float, z1: float) -> void: ## 세상 좌표의 네모를 지운다. 그림 끝에 걸치면 나눠서
	var w := minf((x1 - x0) * K, N); var h := minf((z1 - z0) * K, N); var a := _m(x0) if w < N else 0.0; var b := _m(z0) if h < N else 0.0
	for i in [0, -N]: for j in [0, -N]: if a + i + w > 0 and b + j + h > 0: _q.append(["r", Rect2(a + i, b + j, w, h), Color.BLACK])
func foot(x: float, z: float, yaw: float, l := .36, w := .17, k := 1.0) -> void:
	var p := Vector2(_m(x), _m(z)); n += 1
	for i in [0, N, -N]: for j in [0, N, -N]:
		var q := p + Vector2(i, j); if q.x > -12 and q.x < N + 12 and q.y > -12 and q.y < N + 12: _q.append(["f", q, -yaw, Rect2(-w * K * .6, -l * K * .6, w * K * 1.2, l * K * 1.2), Color(1, 1, 1, k)])
func line(a: Vector2, b: Vector2, w: float, k: float) -> void:
	var p := Vector2(_m(a.x), _m(a.y)); var d := (b - a) * K; n += 1
	for i in [0, N, -N]: for j in [0, N, -N]:
		var q := p + Vector2(i, j); var e := q + d; if maxf(q.x, e.x) > -8 and minf(q.x, e.x) < N + 8 and maxf(q.y, e.y) > -8 and minf(q.y, e.y) < N + 8: _q.append(["l", q, e, w * K, Color(1, 1, 1, k)])

func tick(dt: float, eye: Vector3, snow: float, fall: float) -> void:
	var was := on; on = snow > .12 and game.quality > 0 and not game.me.inside
	if on != was: RenderingServer.global_shader_parameter_set("track_o", Vector3(_o.x, _o.y, float(on)) if on and _o != Vector2.INF else Vector3.ZERO)
	if not on: _last.clear(); _o = Vector2.INF if snow < .12 else _o; return
	var o := Vector2(snappedf(eye.x, SNAP), snappedf(eye.z, SNAP))
	if o != _o:
		var h := M / 2; var d := o - _o
		if _o == Vector2.INF or absf(d.x) >= M or absf(d.y) >= M: _q.clear(); _q.append(["r", Rect2(0, 0, N, N), Color.BLACK])
		else:
			if d.x > 0: _rect(_o.x + h, o.x + h, o.y - h, o.y + h)
			elif d.x < 0: _rect(o.x - h, _o.x - h, o.y - h, o.y + h)
			if d.y > 0: _rect(o.x - h, o.x + h, _o.y + h, o.y + h)
			elif d.y < 0: _rect(o.x - h, o.x + h, o.y - h, _o.y - h)
		_o = o; RenderingServer.global_shader_parameter_set("track_o", Vector3(o.x, o.y, 1))
	_t += dt; _fill += dt * fall
	if _fill > 2.5: _fill = 0; _q.append(["r", Rect2(0, 0, N, N), Color(0, 0, 0, .045)])
	var now := {}
	for p in game.people.list:
		if p.hidden or p.inside or absf(p.x - eye.x) > HALF or absf(p.z - eye.z) > HALF: continue
		var id: int = p.get_instance_id(); var s := int(floorf(p.phase / PI)); now[id] = s
		if p.down > 0 or not _last.has(id) or _last[id] == s or p.speed < .2 or p.y - World.land(p.x, p.z) > .35: continue
		var sd := .10 if s % 2 else -.10; foot(p.x + cos(p.yaw) * sd, p.z - sin(p.yaw) * sd, p.yaw)
	for c in game.cars.list:
		if absf(c.x - eye.x) > HALF or absf(c.z - eye.z) > HALF or c.spec.get("cls", "") in ["boat", "air"]: continue
		var id: int = c.get_instance_id(); var at := Vector2(c.x, c.z); var old: Array = _last.get(id, [])
		if old.size() and old[0].distance_squared_to(at) < .04: now[id] = old; continue
		now[id] = [at, c.yaw]; if old.is_empty() or old[0].distance_to(at) > 6 or not c.grounded or c.y - World.land(c.x, c.z) > .5: continue
		var bike: bool = c.spec.get("cls", "") == "bike"; var w: float = 0.0 if bike else c.spec.W * .42; var l: float = c.spec.L * .3
		for q in 2 if bike else 4:
			var u := Vector2(0.0 if bike else w * (1 if q % 2 else -1), l if q < (1 if bike else 2) else -l); line(old[0] + _turn(u, old[1]), at + _turn(u, c.yaw), .11 if bike else .22, .8)
	for b in game.animals.list: # 네발짐승과 말
		if b.gone or absf(b.x - eye.x) > HALF or absf(b.z - eye.z) > HALF: continue
		var id: int = b.get_instance_id(); var at := Vector2(b.x, b.z); var old: Vector2 = _last.get(id, at); now[id] = old; if old.distance_squared_to(at) < .2: continue
		now[id] = at; for s in [.09, -.09]: foot(b.x + cos(b.yaw) * s, b.z - sin(b.yaw) * s, b.yaw, .13, .10, .8)
	_last = now
	if _t > .07 and _q.size(): _t = 0; _c.queue_redraw(); _v.render_target_update_mode = SubViewport.UPDATE_ONCE
static func _turn(u: Vector2, yaw: float) -> Vector2: return Vector2(cos(yaw) * u.x + sin(yaw) * u.y, -sin(yaw) * u.x + cos(yaw) * u.y)
