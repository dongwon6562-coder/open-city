class_name Hud
extends Control
## 화면 표시와 터치 조작. 전부 직접 그린다.

const INK := Color("#10151c")
const PAPER := Color("#fbf3e1")
const SUNC := Color("#ffc22e")
const RED := Color("#e8502f")
const TEAL := Color("#3fe0c0")

var game
var big: Font; var txt: Font
var stick := Vector2.ZERO; var steer := 0.0; var gas := 0.0; var brake := 0.0; var hand := false; var radio := true
var objective := ""; var speaker := ""; var line := ""; var name_t := 0.0
var _toast := ""; var _toast_t := 0.0; var _title := ""; var _sub := ""; var _title_t := 0.0; var _title_c := PAPER
var touches := {} # index -> {role, start, pos}
var map_tex: Texture2D
var menu := false; var confirm := false
var ins := Vector4(28, 20, 28, 20) # 왼, 위, 오른, 아래
var _btn := [] # 메뉴 버튼 [Rect2, Callable]
var _knob := Vector2.ZERO; var _base := Vector2.ZERO
var _disc := StyleBoxFlat.new(); var _vig: GradientTexture2D; var _side: GradientTexture2D

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	big = load("res://assets/font/BlackHanSans-Regular.ttf"); txt = load("res://assets/font/GothicA1-Bold.ttf")
	map_tex = City.draw_map()
	_vig = GradientTexture2D.new(); _vig.fill = GradientTexture2D.FILL_RADIAL; _vig.fill_from = Vector2(.5, .5); _vig.fill_to = Vector2(1.05, 1.05); _vig.gradient = Gradient.new(); _vig.gradient.offsets = PackedFloat32Array([.45, 1]); _vig.gradient.colors = PackedColorArray([Color(.8, .1, .05, 0), Color(.8, .1, .05, .75)])
	_side = GradientTexture2D.new(); _side.gradient = Gradient.new(); _side.gradient.colors = PackedColorArray([Color(INK, .85), Color(INK, 0)])
	_safe(); get_viewport().size_changed.connect(_safe)

func _safe() -> void:
	var win := Vector2(DisplayServer.window_get_size()); var k := get_viewport_rect().size.x / maxf(win.x, 1)
	if not OS.has_feature("mobile"): return
	var r := DisplayServer.get_display_safe_area()
	ins = Vector4(maxf(28, r.position.x * k), maxf(16, r.position.y * k), maxf(28, (win.x - r.end.x) * k), maxf(20, (win.y - r.end.y) * k))

func toast(s: String) -> void: _toast = s; _toast_t = 3.2
func title(s: String) -> void: _title = s; _sub = "새 미션"; _title_t = 3.0; _title_c = SUNC
func passed(s: String, pay: int) -> void: _title = "미션 성공"; _sub = "%s  +₩%s" % [s, won(pay)]; _title_t = 4.0; _title_c = SUNC
func failed(s: String) -> void: _title = "미션 실패"; _sub = s; _title_t = 3.5; _title_c = RED
func won(n: int) -> String: return comma(n * 1000) if n else "0"
func comma(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length(): o += ("," if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return o

# ---------- 배치 ----------
func sz() -> Vector2: return get_viewport_rect().size
func _pads() -> Dictionary: # 이름 -> [중심, 반지름]
	var s := sz(); var r := s.x - ins.z; var b := s.y - ins.w
	if game.car: return {gas = [Vector2(r - 78, b - 92), 74.0], brake = [Vector2(r - 236, b - 66), 58.0], hand = [Vector2(r - 214, b - 206), 50.0], car = [Vector2(r - 70, b - 258), 48.0], horn = [Vector2(r - 330, b - 176), 38.0]}
	var d := {punch = [Vector2(r - 86, b - 84), 66.0], jump = [Vector2(r - 226, b - 62), 54.0]}
	if game.state == "play" and game.nearest_car(): d.car = [Vector2(r - 196, b - 196), 58.0]
	return d
func _pause_at() -> Vector2: return Vector2(sz().x - ins.z - 28, ins.y + 28)
func _map_c() -> Vector2: return Vector2(ins.x + 88, ins.y + 88)

# ---------- 입력 ----------
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		var t: Dictionary = touches[e.index]
		if t.role == "look": game.look(e.relative)
		t.pos = e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER: if game.state == "title": game.start()
			KEY_E, KEY_F: if not menu: game.toggle_car()
			KEY_SPACE: if not game.car: game.do_jump()
			KEY_J: game.do_punch()
			KEY_ESCAPE: close_menu() if menu else open_menu()
			KEY_N: game.skip_line()

func _down(i: int, p: Vector2) -> void:
	if menu or game.state == "title":
		for b in _btn:
			if b[0].has_point(p): Sfx.play("tap"); b[1].call(); return
		return
	if p.distance_to(_pause_at()) < 44 or p.distance_to(_map_c()) < 88: open_menu(); return
	var pads := _pads()
	for k in pads:
		if p.distance_to(pads[k][0]) < pads[k][1] + 14:
			touches[i] = {role = k, start = p, pos = p}
			match k:
				"car": game.toggle_car()
				"punch": game.do_punch()
				"jump": game.do_jump()
				"horn": Sfx.play("horn", .6); game.people.scare(game.px, game.pz, 9)
			return
	if line != "" and Rect2(sz().x / 2 - 380, sz().y - ins.w - 130, 760, 130).has_point(p): game.skip_line(); return
	if p.x < sz().x * .42:
		for k in touches: if touches[k].role == "stick": return
		touches[i] = {role = "stick", start = p, pos = p}
	else: touches[i] = {role = "look", start = p, pos = p}

func _up(i: int) -> void: touches.erase(i)

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT: touches.clear()

func _process(dt: float) -> void:
	_toast_t -= dt; _title_t -= dt; name_t -= dt
	if menu or game.state == "title": queue_redraw(); return
	var s := Vector2.ZERO; var g := 0.0; var b := 0.0; var h := false; var held := false
	for k in touches:
		var t: Dictionary = touches[k]
		match t.role:
			"stick":
				held = true; var d: Vector2 = t.pos - t.start
				if d.length() > 74: t.start = t.pos - d.normalized() * 74; d = d.normalized() * 74
				s = d / 74; _base = t.start; _knob = t.pos
			"gas": g = 1
			"brake": b = 1
			"hand": h = true
	if not held: _base = Vector2(ins.x + 128, sz().y - ins.w - 122); _knob = _base
	var kx := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var ky := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	if kx or ky: s = Vector2(kx, ky).normalized() * (.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	stick = s
	var a := absf(s.x); steer = signf(s.x) * clampf((a - .08) / .8, 0, 1) if kx == 0 else kx
	gas = maxf(g, float(ky < 0)); brake = maxf(b, float(ky > 0)); hand = h or Input.is_physical_key_pressed(KEY_SPACE)

# ---------- 메뉴 ----------
func open_menu() -> void:
	if game.state == "title": return
	menu = true; confirm = false; touches.clear(); stick = Vector2.ZERO; Sfx.quiet(); get_tree().paused = true; game.save(); queue_redraw()
func close_menu() -> void: menu = false; get_tree().paused = false; queue_redraw()

# ---------- 그리기 도구 ----------
func _t(f: Font, p: Vector2, s: String, size: int, c := PAPER, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, sh := true) -> void:
	if al == HORIZONTAL_ALIGNMENT_CENTER and w < 0: w = 1200; p.x -= 600
	elif al == HORIZONTAL_ALIGNMENT_RIGHT and w < 0: w = 900; p.x -= 900
	if sh: draw_string_outline(f, p, s, al, w, size, maxi(4, size / 6), Color(INK, .75))
	draw_string(f, p, s, al, w, size, c)

func _box(r: Rect2, c: Color, rad := 14) -> void:
	_disc.bg_color = c; _disc.set_corner_radius_all(rad); draw_style_box(_disc, r)

func _pad(k: String, c: Vector2, r: float) -> void:
	var on := false
	for t in touches: if touches[t].role == k: on = true
	var acc: Color = SUNC if k in ["gas", "car"] else PAPER
	draw_circle(c, r, Color(acc, .92) if on else Color(INK, .46), true, -1, true)
	draw_arc(c, r - 1.5, 0, TAU, 48, Color(acc, .9), 3, true)
	var ic := INK if on else acc; var s := r / 60
	match k:
		"gas": for q in 2: draw_polyline(PackedVector2Array([c + Vector2(-20, 2 + q * 20 - 8) * s, c + Vector2(0, -18 + q * 20 - 8) * s, c + Vector2(20, 2 + q * 20 - 8) * s]), ic, 8 * s, true)
		"brake": draw_polyline(PackedVector2Array([c + Vector2(-20, -8) * s, c + Vector2(0, 12) * s, c + Vector2(20, -8) * s]), ic, 8 * s, true)
		"hand": # 드리프트
			for q in 2:
				var pts := PackedVector2Array(); for a in 9: pts.append(c + Vector2(-20 + a * 5, sin(a * .8) * 9 - 9 + q * 18) * s)
				draw_polyline(pts, ic, 6 * s, true)
		"car":
			if game.car: _box(Rect2(c + Vector2(-20, -22) * s, Vector2(22, 44) * s), Color(ic, .5), 4); draw_line(c + Vector2(-4, 0) * s, c + Vector2(24, 0) * s, ic, 6 * s, true); draw_polyline(PackedVector2Array([c + Vector2(14, -11) * s, c + Vector2(25, 0) * s, c + Vector2(14, 11) * s]), ic, 6 * s, true)
			else:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -4) * s, c + Vector2(-10, -20) * s, c + Vector2(10, -20) * s, c + Vector2(17, -4) * s]), ic); _box(Rect2(c + Vector2(-26, -5) * s, Vector2(52, 20) * s), ic, 6)
				for q in [-15, 15]: draw_circle(c + Vector2(q, 16) * s, 7 * s, ic); draw_circle(c + Vector2(q, 16) * s, 3 * s, INK)
		"horn": draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -7) * s, c + Vector2(-6, -7) * s, c + Vector2(12, -20) * s, c + Vector2(12, 20) * s, c + Vector2(-6, 7) * s, c + Vector2(-20, 7) * s]), ic); draw_arc(c + Vector2(12, 0) * s, 14 * s, -.8, .8, 10, ic, 4 * s, true)
		"jump": draw_line(c + Vector2(0, 20) * s, c + Vector2(0, -16) * s, ic, 8 * s, true); draw_polyline(PackedVector2Array([c + Vector2(-16, -4) * s, c + Vector2(0, -20) * s, c + Vector2(16, -4) * s]), ic, 8 * s, true)
		"punch":
			_box(Rect2(c + Vector2(-22, -16) * s, Vector2(40, 30) * s), ic, 10)
			for q in 3: draw_line(c + Vector2(-11 + q * 10, -15) * s, c + Vector2(-11 + q * 10, 0) * s, INK if not on else SUNC, 2.5 * s, true)
			_box(Rect2(c + Vector2(-14, 2) * s, Vector2(26, 11) * s), INK if not on else SUNC, 5); _box(Rect2(c + Vector2(-13, 3.5) * s, Vector2(24, 8) * s), ic, 4)

func _star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array(); for i in 10: p.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * .45))
	draw_colored_polygon(p, col)

func _draw() -> void:
	if not game or not game.me: return
	_btn.clear()
	if game.state == "title": _draw_title(); return
	var s := sz()
	if game.hurt_t > 2.5 or game.health < 35: draw_texture_rect(_vig, Rect2(Vector2.ZERO, s), false, Color(1, 1, 1, clampf(1 - game.health / 100, .25, 1)))
	_minimap()
	# 오른쪽 위: 수배, 돈, 시각
	var rx := s.x - ins.z - 70
	for i in 5:
		var on: bool = i < game.stars; var bl: bool = on and game.unseen > .5 and (Time.get_ticks_msec() / 250) % 2 == 0
		_star(Vector2(rx - 8 - i * 32, ins.y + 24), 16, Color(INK, .5)); if on and not bl: _star(Vector2(rx - 8 - i * 32, ins.y + 24), 13, SUNC)
	_t(txt, Vector2(rx + 6, ins.y + 78), "₩" + won(game.cash), 30, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	_t(txt, Vector2(rx + 6, ins.y + 106), "%02d:%02d" % [int(game.hour), int(fmod(game.hour, 1) * 60)], 18, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	var pp := _pause_at(); draw_circle(pp, 26, Color(INK, .5), true, -1, true); for q in [-7, 7]: _box(Rect2(pp.x + q - 3.5, pp.y - 11, 7, 22), PAPER, 2)
	# 목표
	if objective != "" and line == "":
		var w := txt.get_string_size(objective, 0, -1, 24).x + 44; _box(Rect2(s.x / 2 - w / 2, ins.y + 4, w, 44), Color(INK, .68), 22); _t(txt, Vector2(s.x / 2, ins.y + 34), objective, 24, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if game.timer >= 0: _t(big, Vector2(s.x / 2, ins.y + 96), "%d:%02d" % [int(game.timer) / 60, int(game.timer) % 60], 42, RED if game.timer < 10 else SUNC, HORIZONTAL_ALIGNMENT_CENTER)
	# 조작
	draw_circle(_base, 84, Color(INK, .3), true, -1, true); draw_arc(_base, 82, 0, TAU, 48, Color(PAPER, .55), 3, true)
	if game.car: for q in [-1, 1]: draw_polyline(PackedVector2Array([_base + Vector2(q * 52, -12), _base + Vector2(q * 65, 0), _base + Vector2(q * 52, 12)]), Color(PAPER, .8), 5, true)
	draw_circle(_knob, 36, Color(PAPER, .85), true, -1, true)
	var pads := _pads(); for k in pads: _pad(k, pads[k][0], pads[k][1])
	if game.car:
		var c = game.car; var x := s.x / 2; var y := s.y - ins.w - 22
		if line == "":
			_t(big, Vector2(x, y), str(int(absf(c.speed()) * 3.6)), 54, PAPER, HORIZONTAL_ALIGNMENT_CENTER); _t(txt, Vector2(x + 86, y), "km/h", 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			_box(Rect2(x - 70, y + 10, 140, 8), Color(INK, .6), 4); var k: float = c.hp / c.spec.hp; if k > .03: _box(Rect2(x - 70, y + 10, 140 * k, 8), RED if k < .35 else PAPER, 4)
		if name_t > 0 and line == "": _t(big, Vector2(x, y - 62), c.spec.name, 28, Color(SUNC, clampf(name_t, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	if game.bust > .05:
		_box(Rect2(s.x / 2 - 120, s.y * .62, 240, 14), Color(INK, .7), 7); _box(Rect2(s.x / 2 - 120, s.y * .62, maxf(14, 240 * game.bust), 14), RED, 7); _t(txt, Vector2(s.x / 2, s.y * .62 - 10), "체포되는 중! 달아나세요", 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if line != "":
		var r := Rect2(s.x / 2 - 370, s.y - ins.w - 118, 740, 108); _box(r, Color(INK, .84), 18); _t(big, r.position + Vector2(28, 38), speaker, 24, SUNC, 0, -1, false); _t(txt, r.position + Vector2(28, 78), line, 25, PAPER, 0, 684, false)
	if _toast_t > 0:
		var al := clampf(_toast_t * 2, 0, 1); var w := txt.get_string_size(_toast, 0, -1, 22).x + 40; _box(Rect2(s.x / 2 - w / 2, s.y * .26, w, 42), Color(INK, .72 * al), 21); _t(txt, Vector2(s.x / 2, s.y * .26 + 29), _toast, 22, Color(PAPER, al), HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if _title_t > 0 and game.state == "play":
		var al := clampf(_title_t, 0, 1); _t(big, Vector2(s.x / 2, s.y * .45), _title, 76, Color(_title_c, al), HORIZONTAL_ALIGNMENT_CENTER); _t(txt, Vector2(s.x / 2, s.y * .45 + 40), _sub, 26, Color(PAPER, al), HORIZONTAL_ALIGNMENT_CENTER)
	if game.state == "down":
		draw_rect(Rect2(Vector2.ZERO, s), Color(INK, clampf((3.6 - game.down_t) * .35, 0, .8))); _t(big, Vector2(s.x / 2, s.y * .52), game.down_why, 110, RED, HORIZONTAL_ALIGNMENT_CENTER)
	if menu: _draw_menu()

func _blip(p: Vector2, col: Color, r := 7.0) -> void: draw_circle(p, r + 2, INK, true, -1, true); draw_circle(p, r, col, true, -1, true)

func _minimap() -> void:
	var c := _map_c(); var R := 84.0; var zoom := .95 if not game.car else maxf(.55, .85 - absf(game.car.speed()) * .008); var yaw: float = game.cam_yaw
	var tr := func(x: float, z: float) -> Vector2: return (Vector2(x - game.px, z - game.pz).rotated(yaw - PI) * zoom)
	draw_circle(c, R + 4, INK, true, -1, true)
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var full := City.MAP_OFF * 2
	for i in 40:
		var v := Vector2.from_angle(TAU * i / 40) * R; pts.append(c + v); var w := (v / zoom).rotated(PI - yaw) + Vector2(game.px, game.pz); uv.append((w + Vector2.ONE * City.MAP_OFF) / full)
	draw_colored_polygon(pts, Color.WHITE, uv, map_tex)
	for i in game.gps.size() - 1:
		var a: Vector2 = tr.call(game.gps[i].x, game.gps[i].y); var b: Vector2 = tr.call(game.gps[i + 1].x, game.gps[i + 1].y)
		var q := Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, R); var q2 := Geometry2D.segment_intersects_circle(b, a, Vector2.ZERO, R)
		if a.length() > R and q < 0: continue
		var a2 := a if a.length() <= R else a.lerp(b, q); var b2 := b if b.length() <= R else b.lerp(a, maxf(q2, 0)); draw_line(c + a2, c + b2, Color("#a43bd8"), 6, true)
	var put := func(x: float, z: float, col: Color, r: float, edge: bool):
		var v: Vector2 = tr.call(x, z)
		if v.length() > R - 6: if not edge: return
		else: v = v.normalized() * (R - 4)
		_blip(c + v, col, r)
	for q in game.SHOPS: put.call(q.x, q.y, Color("#5aa9ff"), 5.0, false)
	for p in City.pickups: if not p.got: put.call(p.x, p.z, Color("#ff7a3a"), 3.0, false)
	if game.stars > 0: for k in game.cars.list: if k.mode == "police" and not k.dead: put.call(k.x, k.z, Color("#3c78ff") if (Time.get_ticks_msec() / 200) % 2 else RED, 5.0, false)
	if game.active < 0 and game.mi < game.missions.size(): put.call(game.missions[game.mi].at.x, game.missions[game.mi].at.y, SUNC, 8.0, true)
	if game.target != null: put.call(game.target.x, game.target.y, TEAL, 8.0, true)
	var f := Vector2(0, -1).rotated(yaw - game.me.yaw); var sd := f.orthogonal(); draw_colored_polygon(PackedVector2Array([c + f * 13, c - f * 9 + sd * 9, c - f * 4, c - f * 9 - sd * 9]), PAPER)
	draw_arc(c, R + 6, PI * .5, PI * .5 + TAU * clampf(game.health / 100, 0, 1), 60, Color("#7fd46a") if game.health > 35 else RED, 5, true)
	_t(txt, Vector2(c.x, c.y + R + 32), City.place_name(game.px, game.pz), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)

func _button(r: Rect2, s: String, f: Callable, on := false) -> void:
	_box(r, SUNC if on else Color(PAPER, .14), 12); _t(txt, Vector2(r.get_center().x, r.get_center().y + 8), s, 22, INK if on else PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false); _btn.append([r, f])

func _draw_title() -> void:
	var s := sz(); var x := ins.x + 50
	draw_texture_rect(_side, Rect2(0, 0, s.x * .62, s.y), false)
	_t(big, Vector2(x, s.y * .45), "open-city", 150, SUNC, 0, -1, false)
	_t(txt, Vector2(x + 6, s.y * .45 + 74), "안개 낀 항구 도시에서 사라진 형을 찾아라", 27, PAPER, 0, -1, false)
	var r := Rect2(x, s.y * .62, 280, 76); _box(r, RED, 16); _t(big, Vector2(r.get_center().x, r.get_center().y + 13), "이어하기" if game.mi > 0 or game.cash > 0 else "시작하기", 36, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false); _btn.append([r.grow(20), game.start])

func _draw_menu() -> void:
	var s := sz(); draw_rect(Rect2(Vector2.ZERO, s), Color(INK, .88)); var m := minf(s.y - ins.y - ins.w - 20, 660.0); var o := Vector2(ins.x + 10, (s.y - m) / 2); var k := m / (City.MAP_OFF * 2)
	draw_texture_rect(map_tex, Rect2(o, Vector2(m, m)), false)
	var at := func(x: float, z: float) -> Vector2: return o + Vector2(x + City.MAP_OFF, z + City.MAP_OFF) * k
	for i in game.gps.size() - 1: draw_line(at.call(game.gps[i].x, game.gps[i].y), at.call(game.gps[i + 1].x, game.gps[i + 1].y), Color("#a43bd8"), 5, true)
	for q in game.SHOPS: _blip(at.call(q.x, q.y), Color("#5aa9ff"), 7)
	for p in City.pickups: if not p.got: _blip(at.call(p.x, p.z), Color("#ff7a3a"), 3)
	if game.active < 0 and game.mi < game.missions.size(): _blip(at.call(game.missions[game.mi].at.x, game.missions[game.mi].at.y), SUNC, 10)
	if game.target != null: _blip(at.call(game.target.x, game.target.y), TEAL, 10)
	for l in [["중앙로", 60, -105], ["윗마을", 0, -252], ["등대시장", -210, 126], ["동부항", 252, 210], ["안개공원", 0, 0], ["새길동", 250, -40]]: _t(big, at.call(l[1], l[2]), l[0], 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_blip(at.call(game.px, game.pz), PAPER, 8)
	var x := o.x + m + 44; var w := s.x - ins.z - x - 10; var y := o.y; var h := (w - 14) / 2
	_t(big, Vector2(x, y + 38), "일시정지", 44, SUNC, 0, -1, false)
	_t(txt, Vector2(x, y + 76), "미션 %d/%d   부표 %d/20   ₩%s" % [game.mi, game.missions.size(), game.found(), won(game.cash)], 21, PAPER, 0, -1, false)
	_button(Rect2(x, y + 100, w, 62), "계속하기", close_menu, true)
	_button(Rect2(x, y + 176, h, 54), "소리 켜짐" if Sfx.enabled else "소리 꺼짐", func(): Sfx.enabled = not Sfx.enabled; Sfx.quiet())
	_button(Rect2(x + h + 14, y + 176, h, 54), "라디오 켜짐" if radio else "라디오 꺼짐", func(): radio = not radio)
	_button(Rect2(x, y + 244, h, 54), "화질 " + ("자동" if game.auto_quality else ["낮음", "보통", "높음"][game.quality]), _cycle_quality)
	_button(Rect2(x + h + 14, y + 244, h, 54), "시점 속도 " + {.6: "느림", 1.0: "보통", 1.6: "빠름"}.get(game.sens, "보통"), func(): game.sens = {.6: 1.0, 1.0: 1.6, 1.6: .6}.get(game.sens, 1.0))
	if game.active >= 0: _button(Rect2(x, y + 312, w, 54), "미션 그만두기", func(): close_menu(); game.fail("미션을 그만뒀어요"))
	var tips := ["왼쪽 화면을 끌면 이동과 핸들, 오른쪽 빈 곳을 끌면 시점", "파란 표시 정비소에서 수리하면 수배도 풀려요 (₩100,000)", "경찰 눈에 안 띄고 버티면 별이 사라져요"]
	for i in 3: _t(txt, Vector2(x, y + 408 + i * 30), tips[i], 18, Color(PAPER, .85), 0, w, false)
	_button(Rect2(x, y + m - 60, w, 50), "정말 지울까요? 한 번 더 누르면 처음부터" if confirm else "처음부터 다시 시작", _reset)

func _cycle_quality() -> void:
	if game.auto_quality: game.auto_quality = false; game.set_quality(2)
	elif game.quality > 0: game.set_quality(game.quality - 1)
	else: game.auto_quality = true; game.set_quality(2)

func _reset() -> void:
	if not confirm: confirm = true; return
	close_menu(); game.reset_save(); toast("처음부터 시작해요")
