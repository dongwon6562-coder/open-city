class_name Hud
extends Ink
## 화면 표시와 터치 조작. 전부 직접 그린다.

const INK := Color("#10151c")
const PAPER := Color("#fbf3e1")
const SUNC := Color("#ffc22e")
const RED := Color("#e8502f")
const TEAL := Color("#3fe0c0")

var game
var big: Font; var txt: Font
var stick := Vector2.ZERO; var steer := 0.0; var gas := 0.0; var brake := 0.0; var hand := false; var sprint := false; var guard := false; var fire := false; var nos := false
var objective := ""; var speaker := ""; var line := ""; var name_t := 0.0; var more_t := 0.0 ## 잘 안 쓰는 단추(경적, 라디오, 시점)를 펼쳐 둔 시간
var _toast := ""; var _toast_t := 0.0; var _title := ""; var _sub := ""; var _title_t := 0.0; var _title_c := PAPER
var touches := {} # index -> {role, start, pos}
var map_tex: Texture2D; var land_tex: Texture2D ## 도시 지도와 10km 전체 지도
var menu := false; var shop := false; var fade := 0.0; var confirm := false
var ins := Vector4(28, 20, 28, 20) # 왼, 위, 오른, 아래
var _btn := [] # 메뉴 버튼 [Rect2, Callable]
var _knob := Vector2.ZERO; var _base := Vector2.ZERO
var _vig: GradientTexture2D; var _side: GradientTexture2D

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	big = load("res://assets/font/BlackHanSans-Regular.ttf"); txt = load("res://assets/font/GothicA1-Bold.ttf")
	map_tex = City.draw_map(); land_tex = load("res://assets/map_big.png")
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
func passed(s: String, pay: int) -> void: _title = "미션 성공"; _sub = "%s  +$%s" % [s, won(pay)]; _title_t = 4.0; _title_c = SUNC
func failed(s: String) -> void: _title = "미션 실패"; _sub = s; _title_t = 3.5; _title_c = RED
func obj(s: String) -> String: var u := s.unicode_at(s.length() - 1); return s + ("을" if u >= 0xAC00 and u < 0xD7A4 and (u - 0xAC00) % 28 else "를")
func won(n: int) -> String: return comma(n)
func comma(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length(): o += ("," if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return o

# ---------- 배치 ----------
func sz() -> Vector2: return get_viewport_rect().size
func _pads() -> Dictionary: # 이름 -> [중심, 반지름]
	if game.sights.ride or game.street.transit.ride: return {shop = [Vector2(sz().x - ins.z - 90, sz().y - ins.w - 120), 60.0]}
	var s := sz(); var r := s.x - ins.z; var b := s.y - ins.w
	if Wings.air(game.car):
		return {gas = [Vector2(r - 84, b - 232), 70.0], brake = [Vector2(r - 84, b - 78), 62.0], car = [Vector2(r - 226, b - 70), 50.0], more = [Vector2(r - 226, b - 172), 28.0]}.merged({radio = [Vector2(r - 306, b - 220), 34.0], view = [Vector2(r - 226, b - 254), 34.0]} if more_t > 0 else {})
	if game.car:
		var o := {}; if int(game.car.mod.get("nos", 0)) > 0: o.nos = [Vector2(r - 372, b - 72), 42.0]
		if game.fight.can_ride(): o.punch = [Vector2(r - 78, b - 372), 54.0]
		if _use_name() != "": o.shop = [Vector2(r - 206, b - 330), 54.0]
		return o.merged({gas = [Vector2(r - 78, b - 92), 74.0], brake = [Vector2(r - 236, b - 66), 58.0], hand = [Vector2(r - 214, b - 206), 50.0], car = [Vector2(r - 70, b - 258), 48.0], more = [Vector2(r - 330, b - 176), 28.0]}).merged({horn = [Vector2(r - 330, b - 256), 38.0], radio = [Vector2(r - 414, b - 226), 34.0], view = [Vector2(r - 424, b - 142), 34.0]} if more_t > 0 else {}).merged(_arrows())
	if game.me.mo: # 물속, 사다리, 넘는 중
		var o := {jump = [Vector2(r - 86, b - 214), 60.0]} if game.moves.swims(game.me) else {jump = [Vector2(r - 86, b - 84), 60.0]} if game.me.mo.k == "ladder" or game.me.mo.k == "chute" else {}
		if game.moves.swims(game.me): o.guard = [Vector2(r - 86, b - 76), 60.0]; if game.nearest_car(): o.car = [Vector2(r - 226, b - 120), 56.0]
		if _use_name() != "": o.shop = [Vector2(r - 230, b - 250), 58.0]
		return o
	if game.saddle.on: return {jump = [Vector2(r - 86, b - 84), 66.0], car = [Vector2(r - 90, b - 236), 52.0]}.merged({punch = [Vector2(r - 232, b - 70), 58.0]} if game.fight.can_ride() else {})
	var d := {punch = [Vector2(r - 86, b - 84), 66.0], jump = [Vector2(r - 226, b - 62), 54.0]}
	d.guard = [Vector2(r - 74, b - 226), 48.0]
	if game.fight.owned.size() > 1: d.weapon = [Vector2(r - 336, b - 56), 42.0]
	if game.cover.can(): d.cover = [Vector2(r - 318, b - 322), 44.0]
	if _use_name() != "": d.shop = [Vector2(r - 330, b - 178), 56.0]
	if game.brawl.holds() or not game.fight.is_gun(game.fight.weapon) and game.brawl.pick(2.1) != null: d.shove = [Vector2(r - 206, b - 316), 50.0]
	elif game.folk.helpable(): d.help = [Vector2(r - 206, b - 300), 52.0]
	elif game.law.near_ped():
		if game.heist.mode != "loud": d.talk = [Vector2(r - 196, b - 318), 42.0]
		if game.fight.weapon != "fist": d.threat = [Vector2(r - 86, b - 334), 42.0]
	if game.state == "play" and game.nearest_car(): d.car = [Vector2(r - 196, b - 196), 58.0]
	return d
func _arrows() -> Dictionary: ## 운전을 좌우 버튼으로 할 때
	if not game.opt.arrows: return {}
	var b := sz().y - ins.w; return {left = [Vector2(ins.x + 82, b - 96), 72.0], right = [Vector2(ins.x + 256, b - 96), 72.0]}
func _pause_at() -> Vector2: return Vector2(sz().x - ins.z - 28, ins.y + 28)
func _map_c() -> Vector2: return Vector2(ins.x + 88, ins.y + 88)

# ---------- 입력 ----------
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		var t: Dictionary = touches[e.index]
		if t.role == "map": _map_drag(e.index, e.position, e.relative); return
		t.pos = e.position
		if t.role == "spin":
			if shop: game.shops.spin -= e.relative.x * .008; game.shops.pitch = clampf(game.shops.pitch + e.relative.y * .004, -.4, 1.2); game.shops.preview()
			return
		if t.role == "look": game.look(e.relative)
		elif t.role in ["punch", "guard", "jump", "gas", "brake", "hand", "nos"]: # 버튼을 누른 채 끌면 시점도 돈다
			if t.get("far", false) or e.position.distance_to(t.start) > (30.0 if game.car else 14.0): t.far = true; game.look(e.relative * (.7 if game.car else 1.0))
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER: if game.state == "title": (game.start_new() if game.fresh else game.start())
			KEY_E, KEY_F: if not menu: game.toggle_car()
			KEY_SPACE: if not game.car: game.do_jump()
			KEY_J: game.do_punch()
			KEY_Q: game.fight.cycle()
			KEY_G: game.brawl.shove()
			KEY_C: if game.cover.can(): game.cover.toggle()
			KEY_B: if not menu and not shop: _use()
			KEY_H: if game.folk.helpable(): game.folk.help(game.folk.helpable())
			KEY_T: if game.law.near_ped(): game.law.greet(game.law.near_ped())
			KEY_Y: if game.law.near_ped(): game.law.threaten(game.law.near_ped())
			KEY_ESCAPE: close_shop() if shop else close_menu() if menu else open_menu()
			KEY_N: game.skip_line()

func _down(i: int, p: Vector2) -> void:
	if game.story.talk.size(): game.skip_line(); return
	if menu or shop or game.state == "title" or game.story.ask.size():
		for b in _btn:
			if b[0].has_point(p): Sfx.play("tap"); b[1].call(); return
		if game.story.ask.size(): return
		if shop and p.x < sz().x * .47: touches[i] = {role = "spin", start = p, pos = p}; return
		if menu and mr.has_point(p): touches[i] = {role = "map", start = p, pos = p, far = 0.0}; _pinch = 0.0
		return
	if p.distance_to(_pause_at()) < 44 or p.distance_to(_map_c()) < 88: open_menu(); return
	var pads := _pads()
	for k in pads:
		if p.distance_to(pads[k][0]) < pads[k][1] + 14:
			touches[i] = {role = k, start = p, pos = p}; Sfx.buzz(8, .35)
			match k:
				"car": game.toggle_car()
				"punch": game.do_punch()
				"jump": game.do_jump()
				"shove": game.brawl.shove()
				"cover": game.cover.toggle()
				"weapon": game.fight.cycle()
				"shop": touches.erase(i); _use()
				"help": if game.folk.helpable(): game.folk.help(game.folk.helpable())
				"talk": game.law.greet(game.law.near_ped())
				"threat": game.law.threaten(game.law.near_ped())
				"more": more_t = 0.0 if more_t > 0 else 6.0
				"horn": more_t = 6.0; game.shops.honk(3 if not game.car or Rides.boat(game.car) else int(game.car.mod.get("horn", 0))); game.people.scare(game.px, game.pz, 9)
				"radio": more_t = 6.0; game.next_fm()
				"view": game.opt.cabin = not game.opt.cabin; game.cam_turn = 0.0; game.cam_free = 0.0; game.save()
			return
	if line != "" and Rect2(sz().x / 2 - 380, sz().y - ins.w - 130, 760, 130).has_point(p): game.skip_line(); return
	if p.x < sz().x * .42:
		for k in touches: if touches[k].role == "stick": return
		touches[i] = {role = "stick", start = p, pos = p}
	else: touches[i] = {role = "look", start = p, pos = p}

func _use() -> void:
	if game.story.label() != "": game.story.use(); return
	if game.car:
		if game.outdoors.on(): game.outdoors.use()
		elif game.shops.bay() != "": game.shops.open_bay()
		elif game.outdoors.shore() != "": game.outdoors.use()
		return
	if game.street.transit.ride: game.street.use(); return
	if game.sights.ride or game.sights.near() != "": game.sights.use(); return
	if game.relics.shark.can_push(): game.relics.shark.push(); return
	if game.ties.label() != "": game.ties.use(); return
	if game.camp.label() != "": game.camp.use(); return
	if game.hunt.label() != "": game.hunt.use(); return
	if game.outdoors.label() != "": game.outdoors.use(); return
	if game.hoops.label() != "": game.hoops.use(); return
	if game.moves.label() != "": game.moves.use(); return
	if game.relics.label() != "": game.relics.use(); return
	if game.moves.swims(game.me): return
	if game.brawl.label() != "": game.brawl.use(); return
	if game.heist.label() != "": game.heist.use(); return
	if game.cars.life.label() != "": game.cars.life.use(); return
	if game.wayside.label() != "": game.wayside.use(); return
	if game.animals.label() != "": game.animals.use(); return
	if game.street.label() != "": game.street.use(); return
	if game.saddle.near() != null and game.saddle.label() != "": game.saddle.use(); return
	if game.rooms.cur: game.rooms.use()
	elif not game.rooms.near_door().is_empty(): game.rooms.enter(game.rooms.near_door())
	elif not game.shops.near().is_empty(): game.shops.open(game.shops.near())
	elif game.outdoors.shore() != "": game.outdoors.use()
	elif game.saddle.label() != "": game.saddle.use()
	elif game.homes.label() != "": game.homes.use()
	elif game.camp.spot() != "": game.camp.pitch()
	elif game.brawl.snow_label() != "": game.brawl.snow_use()
func _use_name() -> String:
	if game.story.label() != "": return game.story.label()
	if game.car: return game.outdoors.label() if game.outdoors.on() else game.shops.bay() if game.shops.bay() != "" else game.outdoors.shore()
	if game.street.transit.ride: return game.street.label()
	if game.sights.ride: return "내리기"
	if game.sights.near() != "": return "타기 $%d" % Sights.RIDES[game.sights.near()][1]
	if game.relics.shark.can_push(): return "밀쳐내기"
	if game.ties.label() != "": return game.ties.label()
	if game.camp.label() != "": return game.camp.label()
	if game.hunt.label() != "": return game.hunt.label()
	if game.outdoors.label() != "": return game.outdoors.label()
	if game.hoops.label() != "": return game.hoops.label()
	if game.moves.label() != "": return game.moves.label()
	if game.relics.label() != "": return game.relics.label()
	if not game.me.mo.is_empty(): return ""
	if game.brawl.label() != "": return game.brawl.label()
	if game.heist.label() != "": return game.heist.label()
	if game.cars.life.label() != "": return game.cars.life.label()
	if game.wayside.label() != "": return game.wayside.label()
	if game.saddle.on: return ""
	if game.animals.label() != "": return game.animals.label()
	if game.street.label() != "": return game.street.label()
	if game.saddle.near() != null and game.saddle.label() != "": return game.saddle.label()
	if game.rooms.cur: return game.rooms.label()
	if not game.rooms.near_door().is_empty(): return "들어가기"
	var np: Dictionary = game.shops.near(); return (game.outdoors.shore() if game.outdoors.shore() != "" else game.saddle.label() if game.saddle.label() != "" else game.homes.label() if game.homes.label() != "" else game.camp.spot() if game.camp.spot() != "" else game.brawl.snow_label()) if np.is_empty() else "시작" if np.k == "job" else "들어가기"

func _up(i: int) -> void:
	if touches.has(i) and touches[i].role == "map" and menu and touches.size() == 1 and touches[i].far < 12: map_tap(touches[i].pos)
	touches.erase(i)
func _map_drag(i: int, p: Vector2, rel: Vector2) -> void:
	var t: Dictionary = touches[i]; t.pos = p; t.far += rel.length(); var ks := touches.keys().filter(func(q): return touches[q].role == "map")
	if ks.size() >= 2: # 두 손가락으로 확대
		var a: Vector2 = touches[ks[0]].pos; var b: Vector2 = touches[ks[1]].pos; var d := a.distance_to(b); if _pinch > 0: map_zoom(d / _pinch, (a + b) / 2)
		_pinch = d; for q in ks: touches[q].far = 99.0
	else: mc -= rel / mr.size.x * _span(); _map_fit()

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT: touches.clear()

func _process(dt: float) -> void:
	_toast_t -= dt; _title_t -= dt; name_t -= dt; more_t -= dt
	if menu or shop or game.state == "title" or game.story.held(): stick = Vector2.ZERO; sprint = false; fire = false; guard = false; steer = 0.0; gas = 0.0; queue_redraw(); return
	var s := Vector2.ZERO; var g := 0.0; var b := 0.0; var h := false; var ns := false; var held := false; var gd := false; var fr := false; var ju := false; var run := false; var ax := 0.0
	for k in touches:
		var t: Dictionary = touches[k]
		match t.role:
			"stick":
				held = true; var d: Vector2 = t.pos - t.start
				var L := 74.0; var far := 74.0 if game.car else 122.0 # 걸을 때 원 밖까지 밀면 전력질주
				if d.length() > far: t.start = t.pos - d.normalized() * far; d = d.normalized() * far
				run = not game.car and d.length() > 104; s = d.limit_length(L) / L; _base = t.start; _knob = t.pos
			"gas": g = 1
			"left": ax -= 1
			"right": ax += 1
			"brake": b = 1
			"hand": h = true
			"nos": ns = true
			"guard": gd = true
			"punch": fr = true
			"jump": ju = true
	if fr and game.car and gas > .3 and g == 0 and b == 0: g = 1 # 가스에서 엄지를 떼어 쏘는 동안 달리던 힘을 지킨다
	if not held: _base = Vector2(ins.x + 128, sz().y - ins.w - 122); _knob = _base
	var kx := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var ky := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	if kx or ky: s = Vector2(kx, ky).normalized() * (.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	up = ju or Input.is_physical_key_pressed(KEY_SPACE); stick = s; guard = gd or Input.is_physical_key_pressed(KEY_K); fire = fr or Input.is_physical_key_pressed(KEY_J)
	sprint = run or Input.is_physical_key_pressed(KEY_CTRL)
	var a := clampf((absf(s.x) - .07) / .88, 0, 1); steer = signf(s.x) * pow(a, 1.45) if kx == 0 else kx # 조금 밀면 살살, 끝까지 밀면 확
	if ax != 0: steer = ax
	if Wings.air(game.car): ky = float(Input.is_physical_key_pressed(KEY_CTRL)) - float(Input.is_physical_key_pressed(KEY_SPACE))
	gas = move_toward(gas, maxf(g, float(ky < 0)), dt * (5.0 if g > 0 or ky < 0 else 9.0)); brake = move_toward(brake, maxf(b, float(ky > 0)), dt * 8.0); nos = ns or Input.is_physical_key_pressed(KEY_SHIFT); hand = h or Input.is_physical_key_pressed(KEY_SPACE)

# ---------- 메뉴 ----------
func open_shop() -> void: shop = true; touches.clear(); stick = Vector2.ZERO; Sfx.quiet(); get_tree().paused = true; queue_redraw()
func close_shop() -> void: shop = false; get_tree().paused = false; game.shops.close(); queue_redraw()
func open_menu() -> void:
	if game.state == "title" or shop or game.story.held(): return
	menu = true; confirm = false; folks = false; wealth = false; gang = false; tune = false; book = false; game_ = false; meter = false; todo = false; story = false; mc = Vector2(game.px, game.pz); _map_fit(); touches.clear(); stick = Vector2.ZERO; Sfx.quiet(); get_tree().paused = true; game.save(); queue_redraw()
func close_menu() -> void: menu = false; get_tree().paused = false; queue_redraw()

# ---------- 그리기 도구 ----------
var up := false ## 위로 단추를 누르고 있나
var probe = null ## 검사용: 그린 글자를 여기에 모은다 (tests/press.gd)
func _t(f: Font, p: Vector2, s: String, size: int, c := PAPER, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, sh := true) -> void:
	if probe != null: probe.append([f, p, s, size, al, w])
	if al == HORIZONTAL_ALIGNMENT_CENTER and w < 0: w = 1200; p.x -= 600
	elif al == HORIZONTAL_ALIGNMENT_RIGHT and w < 0: w = 900; p.x -= 900
	if sh: draw_string_outline(f, p, s, al, w, size, maxi(4, size / 6), Color(INK, .75))
	draw_string(f, p, s, al, w, size, c)

func _box(r: Rect2, c: Color, rad := 14) -> void:
	box(r, c, rad)

func _pad(k: String, c: Vector2, r: float) -> void:
	var on := false
	for t in touches: if touches[t].role == k: on = true
	var acc: Color = SUNC if k in ["gas", "car", "shop"] else PAPER
	disc(c, r, Color(acc, .92) if on else Color(INK, .46), true, -1, true)
	ring(c, r - 1.5, 0, TAU, 48, Color(acc, .9), 3, true)
	var ic := INK if on else acc; var s := r / 60
	match k:
		"gas": for q in 2: strip(PackedVector2Array([c + Vector2(-20, 2 + q * 20 - 8) * s, c + Vector2(0, -18 + q * 20 - 8) * s, c + Vector2(20, 2 + q * 20 - 8) * s]), ic, 8 * s, true)
		"brake": strip(PackedVector2Array([c + Vector2(-20, -8) * s, c + Vector2(0, 12) * s, c + Vector2(20, -8) * s]), ic, 8 * s, true)
		"hand": # 드리프트
			for q in 2:
				var pts := PackedVector2Array(); for a in 9: pts.append(c + Vector2(-20 + a * 5, sin(a * .8) * 9 - 9 + q * 18) * s)
				strip(pts, ic, 6 * s, true)
		"car":
			if game.car or game.saddle.on: _box(Rect2(c + Vector2(-20, -22) * s, Vector2(22, 44) * s), Color(ic, .5), 4); draw_line(c + Vector2(-4, 0) * s, c + Vector2(24, 0) * s, ic, 6 * s, true); strip(PackedVector2Array([c + Vector2(14, -11) * s, c + Vector2(25, 0) * s, c + Vector2(14, 11) * s]), ic, 6 * s, true)
			else:
				poly(PackedVector2Array([c + Vector2(-17, -4) * s, c + Vector2(-10, -20) * s, c + Vector2(10, -20) * s, c + Vector2(17, -4) * s]), ic); _box(Rect2(c + Vector2(-26, -5) * s, Vector2(52, 20) * s), ic, 6)
				for q in [-15, 15]: disc(c + Vector2(q, 16) * s, 7 * s, ic); disc(c + Vector2(q, 16) * s, 3 * s, INK)
		"nos": # 불꽃
			var fl := PackedVector2Array(); for v in [Vector2(0, -26), Vector2(9, -10), Vector2(17, 3), Vector2(14, 17), Vector2(0, 25), Vector2(-14, 17), Vector2(-17, 3), Vector2(-7, -5)]: fl.append(c + v * s)
			poly(fl, ic); disc(c + Vector2(0, 11) * s, 7 * s, INK if not on else SUNC); ring(c, r + 5, -PI / 2, -PI / 2 + TAU * maxf(.01, game.car.nos if game.car else 0.0), 40, TEAL, 5, true)
		"more": for q in 3: disc(c + Vector2((q - 1) * 20, 0) * s, 6 * s, ic)
		"view": # 눈
			var up := PackedVector2Array(); var dn := PackedVector2Array(); for q in 13: var x := -24.0 + q * 4; var y := 15.0 * cos(x / 24 * PI / 2); up.append(c + Vector2(x, -y) * s); dn.append(c + Vector2(x, y) * s)
			strip(up, ic, 5 * s, true); strip(dn, ic, 5 * s, true); disc(c, 8 * s, ic)
		"horn": poly(PackedVector2Array([c + Vector2(-20, -7) * s, c + Vector2(-6, -7) * s, c + Vector2(12, -20) * s, c + Vector2(12, 20) * s, c + Vector2(-6, 7) * s, c + Vector2(-20, 7) * s]), ic); ring(c + Vector2(12, 0) * s, 14 * s, -.8, .8, 10, ic, 4 * s, true)
		"radio": draw_line(c + Vector2(-6, 16) * s, c + Vector2(-6, -18) * s, ic, 5 * s, true); draw_line(c + Vector2(-6, -18) * s, c + Vector2(18, -24) * s, ic, 7 * s, true); draw_line(c + Vector2(18, -24) * s, c + Vector2(18, 10) * s, ic, 5 * s, true); disc(c + Vector2(-14, 16) * s, 9 * s, ic); disc(c + Vector2(10, 11) * s, 9 * s, ic)
		"left", "right":
			var q := -1.0 if k == "left" else 1.0; strip(PackedVector2Array([c + Vector2(-9 * q, -20) * s, c + Vector2(11 * q, 0) * s, c + Vector2(-9 * q, 20) * s]), ic, 9 * s, true)
		"guard" when game.me.mo: draw_line(c + Vector2(0, -20) * s, c + Vector2(0, 16) * s, ic, 8 * s, true); strip(PackedVector2Array([c + Vector2(-16, 4) * s, c + Vector2(0, 20) * s, c + Vector2(16, 4) * s]), ic, 8 * s, true)
		"guard" when game.fight.is_gun(game.fight.weapon): # 조준
			ring(c, 17 * s, 0, TAU, 32, ic, 4 * s, true); for q in 4: var v := Vector2.from_angle(q * PI / 2); draw_line(c + v * 9 * s, c + v * 26 * s, ic, 4 * s, true)
		"cover": # 벽 뒤에 웅크린 사람
			draw_line(c + Vector2(13, -22) * s, c + Vector2(13, 22) * s, ic, 9 * s, true); disc(c + Vector2(-6, -9) * s, 7 * s, ic); strip(PackedVector2Array([c + Vector2(-9, 2) * s, c + Vector2(-13, 14) * s, c + Vector2(0, 12) * s, c + Vector2(-2, 22) * s]), ic, 7 * s, true)
		"jump": draw_line(c + Vector2(0, 20) * s, c + Vector2(0, -16) * s, ic, 8 * s, true); strip(PackedVector2Array([c + Vector2(-16, -4) * s, c + Vector2(0, -20) * s, c + Vector2(16, -4) * s]), ic, 8 * s, true)
		"shop" when game.shops.near().get("k", "") == "job": poly(PackedVector2Array([c + Vector2(-13, -20) * s, c + Vector2(20, 0) * s, c + Vector2(-13, 20) * s]), ic)
		"shop" when _use_name() in ["낚시하기", "거두기", "챔질!", "감기", "놓아주기"]: # 낚싯바늘
			draw_line(c + Vector2(6, -22) * s, c + Vector2(6, 8) * s, ic, 6 * s, true); ring(c + Vector2(-5, 8) * s, 11 * s, 0, PI, 16, ic, 6 * s, true); draw_line(c + Vector2(-16, 8) * s, c + Vector2(-16, -2) * s, ic, 5 * s, true); draw_line(c + Vector2(-16, -3) * s, c + Vector2(-9, 5) * s, ic, 4 * s, true); disc(c + Vector2(6, -22) * s, 5 * s, ic, true, -1, true)
		"shop" when game.hoops.label() != "": # 농구공
			disc(c, 21 * s, ic, true, -1, true); for q in [Vector2(1, 0), Vector2(0, 1)]: draw_line(c - q * 21 * s, c + q * 21 * s, INK, 2.5 * s, true)
			for q in [-1.0, 1.0]: ring(c + Vector2(q * 26, 0) * s, 17 * s, PI / 2 - 1.0 + (PI if q > 0 else 0.0) - PI / 2 , PI / 2 + 1.0 + (PI if q > 0 else 0.0) - PI / 2, 14, INK, 2.5 * s, true)
		"shop" when _use_name().begins_with("사다리"): # 사다리
			for x: float in [-9.0, 9.0]: draw_line(c + Vector2(x, -20) * s, c + Vector2(x, 20) * s, ic, 4.5 * s, true)
			for y: float in [-13.0, -4.5, 4.0, 12.5]: draw_line(c + Vector2(-9, y) * s, c + Vector2(9, y) * s, ic, 4 * s, true)
		"shop" when game.street.transit.ride or _use_name().begins_with("버스"): # 버스
			_box(Rect2(c + Vector2(-17, -21) * s, Vector2(34, 38) * s), ic, 7); _box(Rect2(c + Vector2(-12, -14) * s, Vector2(24, 14) * s), INK, 3); for q in [-1.0, 1.0]: disc(c + Vector2(q * 10, 9) * s, 3.5 * s, INK, true, -1, true); _box(Rect2(c + Vector2(q * 11 - 4, 14) * s, Vector2(8, 9) * s), ic, 2)
		"shop" when game.car: # 스패너
			draw_line(c + Vector2(-13, 13) * s, c + Vector2(6, -6) * s, ic, 8 * s, true); ring(c + Vector2(11, -11) * s, 9 * s, -.1, 4.8, 20, ic, 6.5 * s, true); disc(c + Vector2(-14, 14) * s, 6 * s, ic, true, -1, true)
		"shop":
			_box(Rect2(c + Vector2(-20, -8) * s, Vector2(40, 32) * s), ic, 6); ring(c + Vector2(0, -8) * s, 11 * s, PI, TAU, 14, ic, 5 * s, true)
		"help": # 내민 손
			for q in 4: draw_line(c + Vector2(-13 + q * 8, -2) * s, c + Vector2(-15 + q * 9, -20 + absf(q - 1.4) * 4) * s, ic, 6.5 * s, true)
			draw_line(c + Vector2(12, 8) * s, c + Vector2(24, -4) * s, ic, 7 * s, true); _box(Rect2(c + Vector2(-17, -5) * s, Vector2(32, 26) * s), ic, 9)
		"talk":
			_box(Rect2(c + Vector2(-20, -17) * s, Vector2(40, 27) * s), ic, 9); poly(PackedVector2Array([c + Vector2(-10, 8) * s, c + Vector2(4, 8) * s, c + Vector2(-13, 22) * s]), ic)
			for q in 3: disc(c + Vector2(-9 + q * 9, -3) * s, 3 * s, INK if not on else SUNC)
		"threat": draw_line(c + Vector2(0, -22) * s, c + Vector2(0, 5) * s, ic, 9 * s, true); disc(c + Vector2(0, 19) * s, 5.5 * s, ic)
		"guard":
			var sp := PackedVector2Array(); for v in [Vector2(0, -24), Vector2(20, -15), Vector2(18, 6), Vector2(0, 25), Vector2(-18, 6), Vector2(-20, -15)]: sp.append(c + v * s)
			poly(sp, ic); draw_line(c + Vector2(0, -15) * s, c + Vector2(0, 15) * s, INK if not on else SUNC, 3 * s, true)
		"shove" when not game.brawl.holds(): # 미는 두 손
			for q in [-1.0, 1.0]: _box(Rect2(c + Vector2(q * 13 - 8, -4) * s, Vector2(16, 20) * s), ic, 5); for w in 3: draw_line(c + Vector2(q * 13 - 5 + w * 5, -3) * s, c + Vector2(q * 13 - 5 + w * 5, -19) * s, ic, 4 * s, true)
		"shove": # 던지기: 손을 떠난 물건과 자국
			disc(c + Vector2(13, -11) * s, 9 * s, ic); for q in 3: draw_line(c + Vector2(-22 + q * 5, 16 - q * 13) * s, c + Vector2(-2 + q * 3, 4 - q * 9) * s, ic, 4 * s, true)
		"weapon": _gun_icon(game.fight.weapon, c, s * 1.1, ic)
		"punch" when game.fight.weapon != "fist": _gun_icon(game.fight.weapon, c, s, ic)
		"punch":
			_box(Rect2(c + Vector2(-22, -16) * s, Vector2(40, 30) * s), ic, 10)
			for q in 3: draw_line(c + Vector2(-11 + q * 10, -15) * s, c + Vector2(-11 + q * 10, 0) * s, INK if not on else SUNC, 2.5 * s, true)
			_box(Rect2(c + Vector2(-14, 2) * s, Vector2(26, 11) * s), INK if not on else SUNC, 5); _box(Rect2(c + Vector2(-13, 3.5) * s, Vector2(24, 8) * s), ic, 4)

func _gun_icon(w: String, c: Vector2, s: float, ic: Color) -> void:
	match w:
		"bat": draw_line(c + Vector2(-20, 18) * s, c + Vector2(-4, 4) * s, ic, 5 * s, true); draw_line(c + Vector2(-4, 4) * s, c + Vector2(20, -18) * s, ic, 11 * s, true)
		"pistol": _box(Rect2(c + Vector2(-22, -14) * s, Vector2(44, 13) * s), ic, 3); poly(PackedVector2Array([c + Vector2(-19, -3) * s, c + Vector2(-5, -3) * s, c + Vector2(-10, 20) * s, c + Vector2(-24, 20) * s]), ic); ring(c + Vector2(2, 2) * s, 7 * s, 0, PI, 10, ic, 3 * s, true)
		"shotgun": draw_line(c + Vector2(-6, 0) * s, c + Vector2(28, -12) * s, ic, 5 * s, true); draw_line(c + Vector2(-26, 13) * s, c + Vector2(-6, 2) * s, ic, 11 * s, true); draw_line(c + Vector2(6, 2) * s, c + Vector2(17, -2) * s, ic, 8 * s, true)
		"smg": _box(Rect2(c + Vector2(-14, -12) * s, Vector2(32, 11) * s), ic, 2); draw_line(c + Vector2(16, -8) * s, c + Vector2(27, -8) * s, ic, 4 * s, true); draw_line(c + Vector2(-27, -8) * s, c + Vector2(-12, -8) * s, ic, 3.5 * s, true); draw_line(c + Vector2(-27, -12) * s, c + Vector2(-27, 3) * s, ic, 4 * s, true); draw_line(c + Vector2(-4, -3) * s, c + Vector2(-8, 13) * s, ic, 7 * s, true); draw_line(c + Vector2(10, -3) * s, c + Vector2(14, 20) * s, ic, 6 * s, true)
		"rifle": draw_line(c + Vector2(-2, -1) * s, c + Vector2(30, -13) * s, ic, 3.5 * s, true); draw_line(c + Vector2(-27, 13) * s, c + Vector2(-5, 2) * s, ic, 10 * s, true); draw_line(c + Vector2(-5, 2) * s, c + Vector2(15, -5) * s, ic, 7 * s, true); draw_line(c + Vector2(-7, -8) * s, c + Vector2(11, -15) * s, ic, 5.5 * s, true)
		"club", "plank": draw_line(c + Vector2(-20, 18) * s, c + Vector2(20, -18) * s, ic, 8 * s, true)
		"bottle": _box(Rect2(c + Vector2(-8, -4) * s, Vector2(16, 27) * s), ic, 4); _box(Rect2(c + Vector2(-3.5, -22) * s, Vector2(7, 20) * s), ic, 2)
		"lid": ring(c, 19 * s, 0, TAU, 24, ic, 5 * s, true); _box(Rect2(c + Vector2(-8, -3) * s, Vector2(16, 6) * s), ic, 2)
		"chair": draw_line(c + Vector2(-13, -22) * s, c + Vector2(-13, 22) * s, ic, 5 * s, true); draw_line(c + Vector2(-13, 3) * s, c + Vector2(14, 3) * s, ic, 6 * s, true); draw_line(c + Vector2(13, 3) * s, c + Vector2(13, 22) * s, ic, 5 * s, true); draw_line(c + Vector2(-13, -13) * s, c + Vector2(-13, -12) * s, ic, 9 * s, true)
		_: _box(Rect2(c + Vector2(-16, -13) * s, Vector2(32, 26) * s), ic, 9)

## 조준점: 쏘면 벌어지고, 맞으면 X가 겹친다
func _cross(s: Vector2) -> void:
	var f: Fight = game.fight
	var on := f.riding()
	if not f.is_gun(f.weapon) or not (game.me.aim if on else f.aiming or game.me.stance > 0): return
	var c := s / 2
	if on:
		var y: float = game.me.ay; var w := Vector3(game.px + sin(y) * 30, game.me.y + 1.5, game.pz + cos(y) * 30); if f.carlock: w = Vector3(f.carlock.x, f.carlock.y + .9, f.carlock.z)
		if game.cam.is_position_behind(w): return
		c = game.cam.unproject_position(w)
	var bs: Dictionary = game.hunt.aimed() if not on and not f.lock else {}
	if f.lock: c = game.cam.unproject_position(Vector3(f.lock.x, f.lock.y + (game.guns.aim_y() if not on and f.aiming else 1.25) * f.lock.size - f.lock.duck * .5, f.lock.z))
	var k: float = 9 + f.bloom * 26; var col := RED if f.lock and f.lock.kind == "foe" or f.carlock or bs.size() else PAPER
	for q in 4: var v := Vector2.from_angle(q * PI / 2); draw_line(c + v * k, c + v * (k + 11), Color(INK, .7), 5, true); draw_line(c + v * k, c + v * (k + 10), col, 2.5, true)
	if f.mark > 0: for q in 4: var v := Vector2.from_angle(q * PI / 2 + PI / 4); draw_line(c + v * 7, c + v * (17 if game.guns.head_t <= 0 else 25), Color(RED if f.mark_ko else SUNC if game.guns.head_t > 0 else PAPER, clampf(f.mark * 5, 0, 1)), 4 if game.guns.head_t <= 0 else 6, true)

## 머리 위 표시: 체력, 공격 예고, 조준
func _fighters() -> void:
	for p in game.people.list:
		if p.hidden or p.ko or p == game.me: continue
		var l := Vector2(p.x - game.px, p.z - game.pz).length()
		if l > 45 or not (p.kind == "foe" or p.hurt_t > 0 or p.warn > 0 or p == game.fight.lock): continue
		var h := Vector3(p.x, p.y + 1.98 * p.size, p.z)
		if game.cam.is_position_behind(h): continue
		var v: Vector2 = game.cam.unproject_position(h); var w := clampf(300 / maxf(l, 4), 26, 60)
		if (p.kind == "foe" and not p.wait and p.grudge <= 0) or p.hurt_t > 0: _box(Rect2(v.x - w / 2 - 2, v.y - 10, w + 4, 9), Color(INK, .7), 4); var k := clampf(p.hp / p.maxhp, 0, 1); if k > .06: _box(Rect2(v.x - w / 2, v.y - 8, w * k, 5), RED if p.kind == "foe" else PAPER, 2)
		if p.warn > 0: _t(big, v + Vector2(0, -18), "!!" if Fight.MOVES.get(p.atk, {}).has("brk") and p.at > 0 else "!", 46, RED, HORIZONTAL_ALIGNMENT_CENTER)
		if p == game.fight.lock and not game.fight.is_gun(game.fight.weapon):
			var m: Vector2 = game.cam.unproject_position(Vector3(p.x, p.y + 1.1, p.z)); var rr := clampf(260 / maxf(l, 3), 16, 60)
			for q in 4: ring(m, rr, q * PI / 2 + .35, q * PI / 2 + 1.2, 8, RED if p.kind == "foe" else PAPER, 3, true)
	pass
func _ammo() -> void:
	var f = game.fight
	var pd := _pads()
	if pd.has("shop"): _tag(pd.shop[0] + Vector2(0, -68), _use_name(), 19)
	if pd.has("talk"): for e in [["talk", "인사"], ["threat", "위협"]]: if pd.has(e[0]): _tag(pd[e[0]][0] + Vector2(0, -52), e[1], 17)
	if pd.has("shove"): _tag(pd.shove[0] + Vector2(0, -60), "던지기" if game.brawl.holds() else "밀치기", 17)
	if pd.has("jump") and game.brawl.can_slip(): _tag(pd.jump[0] + Vector2(0, -64), "피하기", 17)
	if pd.has("cover"): _tag(pd.cover[0] + Vector2(0, -54), "숨기" if game.cover.on.is_empty() else "나가기", 17)
	_law_marks()
	if pd.has("punch") and f.is_gun(f.weapon):
		var c: Vector2 = pd.punch[0]; _t(txt, c + Vector2(0, 58 if pd.punch[1] > 60 else 48), "장전 중" if f.reload > 0 else "%d / %d" % [f.mag[f.weapon], f.ammo[f.weapon]], 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if game.brawl.open > 0 and game.brawl.slip_ok: _t(big, Vector2(sz().x * .5, sz().y * .24), "받아치기!", 40, Color(SUNC, clampf(game.brawl.open, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	if f.hits_row > 2: _t(big, Vector2(sz().x * .72, sz().y * .37), "%d연속" % f.hits_row, 40, Color(SUNC, clampf(f.hits_t, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)

func _law_marks() -> void:
	for p in game.people.list:
		if p.hidden or p.down > 0 or p.inside != game.me.inside: continue
		var h := Vector3(p.x, p.y + 2.05 * p.size, p.z)
		if p == game.me or not (p.call > 0 or p.say_t > 0 and p.say != "") or game.cam.is_position_behind(h) or Vector2(p.x - game.px, p.z - game.pz).length() > 40: continue
		var v: Vector2 = game.cam.unproject_position(h)
		if p.call > 0:
			_box(Rect2(v.x - 46, v.y - 34, 92, 28), Color(RED, .9), 10); _t(txt, v + Vector2(0, -13), "신고 %d초" % ceili(p.call), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
		else:
			var w := txt.get_string_size(p.say, 0, -1, 19).x + 26; _box(Rect2(v.x - w / 2, v.y - 38, w, 32), Color(PAPER, .94), 12); _t(txt, v + Vector2(0, -15), p.say, 19, INK, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	for p in game.people.list: # 아는 사람의 이름
		if p.id < 0 or p.hidden or p.inside != game.me.inside or p.say_t > 0 or p.call > 0 or not game.folk.mem.get(p.id, {}).get("a", false): continue
		var d := Vector2(p.x - game.px, p.z - game.pz).length(); var h := Vector3(p.x, p.y + 1.95 * p.size, p.z); if d > 11 or game.cam.is_position_behind(h): continue
		var lk: float = game.folk.like(p); _t(txt, game.cam.unproject_position(h) + Vector2(0, -8), game.folk.souls[p.id].name, 16, Color(TEAL if lk >= 1 else RED if lk <= -3 else PAPER, clampf((11 - d) / 3, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	# 경찰이 아는 것: 옷, 차 (지금 모습과 같으면 빨강)
	var x := sz().x - ins.z - 70; var y := ins.y + 138; var n := 0
	for e in [["wear", "옷", game.law.match_wear()], ["car", "차", game.law.match_car()]]:
		if not game.law.known.has(e[0]): continue
		var c := Vector2(x - 12 - n * 40, y); disc(c, 17, Color(INK, .7), true, -1, true); ring(c, 17, 0, TAU, 24, RED if e[2] else Color(PAPER, .5), 3, true); _t(txt, c + Vector2(0, 7), e[1], 19, RED if e[2] else Color(PAPER, .7), HORIZONTAL_ALIGNMENT_CENTER, -1, false); n += 1
	if n: _t(txt, Vector2(x - 2 - n * 40, y + 7), "경찰이 아는 것", 16, Color(PAPER, .85), HORIZONTAL_ALIGNMENT_RIGHT)
	if game.law.sus > .05: _bar("경찰이 쳐다보고 있어요", game.law.sus, SUNC)
	var R: Rooms = game.rooms
	var hb: Array = game.homes.bar(); var hh: Array = game.heist.bar(); game.heist.draw(self)
	if hh: _bar(hh[0], hh[1], RED if hh.size() > 2 and hh[2] else TEAL)
	elif hb: _bar(hb[0], hb[1], TEAL if hb[0] != "소리" else RED if hb[1] > .7 else SUNC)
	elif R.cur and R.act != "": _bar(Rooms.LABEL[R.act], R.act_p, TEAL)
	elif game.brk: _bar("차 문 여는 중", 1 - game.brk_t / (1.9 if game.pick else .8), TEAL)
	if R.cur and R.robbing:
		var al: String = "울림" if R.alarm == 0 or game.stars > 0 else "%d초" % ceili(R.alarm) if R.alarm > 0 else "끊음" if R.wire else "조용함"
		var s := "경보 %s  ·  CCTV %s  ·  챙긴 돈 $%s" % [al, "켜짐" if R.cam_ok else "부숨", won(R.took)]; var z := sz(); var w := txt.get_string_size(s, 0, -1, 22).x + 44
		_box(Rect2(z.x / 2 - w / 2, ins.y + 4, w, 44), Color(INK, .68), 22); _t(txt, Vector2(z.x / 2, ins.y + 34), s, 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if game.law.pop_t > 0 and game.law.feed.size() and line == "":
		var al := clampf(game.law.pop_t, 0, 1); var s: String = game.law.feed[0]; var w := txt.get_string_size(s, 0, -1, 17).x + 28
		_box(Rect2(ins.x, ins.y + 236, w, 34), Color(INK, .62 * al), 12); _t(txt, Vector2(ins.x + 14, ins.y + 259), s, 17, Color(PAPER, al), 0, -1, false)

func _bar(s: String, k: float, col: Color) -> void:
	var z := sz(); _box(Rect2(z.x / 2 - 120, z.y * .62, 240, 14), Color(INK, .7), 7); _box(Rect2(z.x / 2 - 120, z.y * .62, maxf(14, 240 * clampf(k, 0, 1)), 14), col, 7); _tag(Vector2(z.x / 2, z.y * .62 - 14), s, 21)

func _tag(at: Vector2, s: String, n: int) -> void: # 밝은 벽 앞에서도 읽히는 이름표
	var w := txt.get_string_size(s, 0, -1, n).x + 18; _box(Rect2(at.x - w / 2, at.y - n - 2, w, n + 10), Color(INK, .6), 9); _t(txt, at, s, n, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)

func _star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array(); for i in 10: p.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * .45))
	poly(p, col)

func _draw() -> void:
	if not game or not game.me: return
	_btn.clear(); if probe != null: probe.clear()
	if game.state == "title": _draw_title(); return
	if shop: _draw_shop(); _draw_toast(); return
	if menu: _draw_menu(); _draw_toast(); return
	var s := sz(); game.homes.draw(self)
	if game.story.ask.size(): game.story.panel(self, s); return
	if game.story.talk.size():
		game.story.bars(self, s); if fade > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(INK, fade)); fade = maxf(0, fade - .05)
		return
	if game.hurt_t > 2.5 or game.health < 35: draw_texture_rect(_vig, Rect2(Vector2.ZERO, s), false, Color(1, 1, 1, clampf(1 - game.health / game.shops.max_hp, .25, 1)))
	_fighters(); _minimap()
	# 오른쪽 위: 수배, 돈, 시각
	var rx := s.x - ins.z - 70
	for i in 5:
		var on: bool = i < game.stars; var bl: bool = on and game.unseen > .5 and (Time.get_ticks_msec() / 250) % 2 == 0
		_star(Vector2(rx - 8 - i * 32, ins.y + 24), 16, Color(INK, .5)); if on and not bl: _star(Vector2(rx - 8 - i * 32, ins.y + 24), 13, SUNC)
	_t(txt, Vector2(rx + 6, ins.y + 78), "$" + won(game.cash), 30, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	_t(txt, Vector2(rx + 6, ins.y + 106), "%s  %02d:%02d" % [Weather.NAMES[game.weather.kind], int(game.hour), int(fmod(game.hour, 1) * 60)], 18, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	_goal(Vector2(rx + 6, ins.y + 118))
	var ps: String = game.pursuit.status(); if ps != "": _t(txt, Vector2(rx + 6, ins.y + 134), ps, 20, SUNC, HORIZONTAL_ALIGNMENT_RIGHT)
	var pp := _pause_at(); disc(pp, 26, Color(INK, .5), true, -1, true); for q in [-7, 7]: _box(Rect2(pp.x + q - 3.5, pp.y - 11, 7, 22), PAPER, 2)
	# 목표
	if objective != "" and line == "":
		var w := txt.get_string_size(objective, 0, -1, 24).x + 44; _box(Rect2(s.x / 2 - w / 2, ins.y + 4, w, 44), Color(INK, .68), 22); _t(txt, Vector2(s.x / 2, ins.y + 34), objective, 24, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if game.timer >= 0: _t(big, Vector2(s.x / 2, ins.y + 96), "%d:%02d" % [int(game.timer) / 60, int(game.timer) % 60], 42, RED if game.timer < 10 else SUNC, HORIZONTAL_ALIGNMENT_CENTER)
	# 조작
	game.hunt.glass(self, s)
	if not (game.car and game.opt.arrows and not Wings.air(game.car)): disc(_base, 84, Color(INK, .3), true, -1, true); ring(_base, 82, 0, TAU, 48, Color(SUNC, .95) if sprint else Color(PAPER, .55), 5 if sprint else 3, true)
	if game.car and (not game.opt.arrows or Wings.air(game.car)): for q in [-1, 1]: strip(PackedVector2Array([_base + Vector2(q * 52, -12), _base + Vector2(q * 65, 0), _base + Vector2(q * 52, 12)]), Color(PAPER, .8), 5, true)
	if not (game.car and game.opt.arrows and not Wings.air(game.car)): disc(_knob, 36, Color(SUNC if sprint else PAPER, .85), true, -1, true)
	_cross(s)
	var pads := _pads(); for k in pads: _pad(k, pads[k][0], pads[k][1])
	_ammo(); game.chase.draw(self); game.outdoors.draw(self, s); game.hunt.draw(self, s); game.camp.draw(self, s); game.hoops.draw(self, s); game.wayside.draw(self, s); game.story.draw(self, s)
	if game.car and not game.outdoors.on():
		var c = game.car; var x := s.x / 2; var y := s.y - ins.w - 22
		if line == "":
			_t(big, Vector2(x, y), str(int(absf(c.speed()) * 3.6)), 54, PAPER, HORIZONTAL_ALIGNMENT_CENTER); _t(txt, Vector2(x + 86, y), "km/h", 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			if Wings.air(c): _t(big, Vector2(x - 168, y), str(int(game.wings.high())), 40, PAPER, HORIZONTAL_ALIGNMENT_CENTER); _t(txt, Vector2(x - 100, y), "m 높이", 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			_box(Rect2(x - 70, y + 10, 140, 8), Color(INK, .6), 4); var k: float = c.hp / c.spec.hp; if k > .03: _box(Rect2(x - 70, y + 10, 140 * k, 8), RED if k < .35 else PAPER, 4)
		if name_t > 0 and line == "": _t(big, Vector2(x, y - 62), c.spec.name, 28, Color(SUNC, clampf(name_t, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	if game.bust > .05:
		_box(Rect2(s.x / 2 - 120, s.y * .62, 240, 14), Color(INK, .7), 7); _box(Rect2(s.x / 2 - 120, s.y * .62, maxf(14, 240 * game.bust), 14), RED, 7); _t(txt, Vector2(s.x / 2, s.y * .62 - 10), "체포되는 중! 달아나세요", 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if line != "":
		var bw := 740.0 if not game.car else 560.0; var L: Array = game.story.rows(txt, line, 25, bw - 56); var bh := 74 + L.size() * 34; var r := Rect2(s.x / 2 - bw / 2, s.y - ins.w - 10 - bh, bw, bh); _box(r, Color(INK, .84), 18); _t(big, r.position + Vector2(28, 38), speaker, 24, SUNC, 0, -1, false); for i in L.size(): _t(txt, r.position + Vector2(28, 78 + i * 34), L[i], 25, PAPER, 0, 700, false)
	if game.guide.show_t > 0 and _toast_t <= 0 and _title_t <= 0: # 도움말
		var al := clampf(minf(game.guide.show_t, Guide.LONG - game.guide.show_t) * 4, 0, 1); var w := txt.get_string_size(game.guide.text, 0, -1, 20).x + 116; var r0 := Rect2(s.x / 2 - w / 2, s.y * .26, w, 44); _box(r0, Color(INK, .78 * al), 22); _box(Rect2(r0.position + Vector2(8, 8), Vector2(66, 28)), Color(SUNC, al), 14); _t(txt, r0.position + Vector2(41, 28), "도움말", 16, Color(INK, al), HORIZONTAL_ALIGNMENT_CENTER, -1, false); _t(txt, r0.position + Vector2(88, 29), game.guide.text, 20, Color(PAPER, al), 0, -1, false)
	_draw_toast()
	if _title_t > 0 and game.state == "play":
		var al := clampf(_title_t, 0, 1); _t(big, Vector2(s.x / 2, s.y * .45), _title, 76, Color(_title_c, al), HORIZONTAL_ALIGNMENT_CENTER); _t(txt, Vector2(s.x / 2, s.y * .45 + 40), _sub, 26, Color(PAPER, al), HORIZONTAL_ALIGNMENT_CENTER)
	if game.state == "down":
		draw_rect(Rect2(Vector2.ZERO, s), Color(INK, clampf((3.6 - game.down_t) * .35, 0, .8))); _t(big, Vector2(s.x / 2, s.y * .52), game.down_why, 110, RED, HORIZONTAL_ALIGNMENT_CENTER)
	if fade > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(INK, fade)); fade = maxf(0, fade - .05)

func _draw_toast() -> void: # 짧은 알림. 메뉴와 가게 위에도 보인다
	if _toast_t <= 0: return
	var s := sz(); var al := clampf(_toast_t * 2, 0, 1); var n := 22; var hi := menu or shop; var mid := Vector2(s.x / 2, s.y * .26); var most := s.x - 40
	if menu: mid = Vector2(mr.get_center().x - 32, mr.end.y - 56); most = mr.size.x - 84
	elif shop: most = s.x * .47 - ins.x - 24; mid = Vector2(ins.x + most / 2, s.y - ins.w - 60)
	var w := txt.get_string_size(_toast, 0, -1, n).x + 40
	while w > most and n > 13: n -= 1; w = txt.get_string_size(_toast, 0, -1, n).x + 40
	_box(Rect2(mid.x - w / 2, mid.y, w, 42), Color(SUNC if hi else INK, al * (1.0 if hi else .72)), 21); _t(txt, mid + Vector2(0, 29), _toast, n, Color(INK if hi else PAPER, al), HORIZONTAL_ALIGNMENT_CENTER, -1, false)

## 다음에 살 것과 모은 돈. 돈이 들어오거나 미션이 끝났을 때 잠깐 보인다
var goal_t := 0.0; var _cash := -1
func _goal(p: Vector2) -> void:
	if _cash >= 0 and game.cash > _cash: goal_t = 7.0
	_cash = game.cash; goal_t -= get_process_delta_time(); if goal_t <= 0 or game.stars > 0 or game.active >= 0 and _title_t <= 0 or line != "": return
	var g: Dictionary = game.shops.goal(); if g.is_empty(): return
	var a := clampf(minf(goal_t, 1.0) * 1.5, 0, 1); var w := maxf(230.0, txt.get_string_size(g.why, 0, -1, 14).x); var k := clampf(float(game.cash) / g.p, 0, 1); _box(Rect2(p.x - w - 10, p.y, w + 20, 62 + (22 if g.why else 0)), Color(INK, .62 * a), 12); _t(txt, Vector2(p.x, p.y + 68), g.why, 14, Color(PAPER, .8 * a), HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
	_t(txt, Vector2(p.x, p.y + 24), ("살 수 있어요: " if k >= 1 else "다음 목표: ") + g.n, 17, Color(SUNC if k >= 1 else PAPER, a), HORIZONTAL_ALIGNMENT_RIGHT, -1, false); _box(Rect2(p.x - w, p.y + 38, w, 9), Color(PAPER, .2 * a), 4); if k > .03: _box(Rect2(p.x - w, p.y + 38, w * k, 9), Color(SUNC, a), 4)

func _blip(p: Vector2, col: Color, r := 7.0) -> void: disc(p, r + 2, INK, true, -1, true); disc(p, r, col, true, -1, true)

func _sign(p: Vector2, s: String, col: Color) -> void:
	disc(p, 13, INK, true, -1, true); disc(p, 11, col, true, -1, true); _t(txt, p + Vector2(0, 5), s, 14, INK, HORIZONTAL_ALIGNMENT_CENTER, -1, false)

## 작은 지도에 그릴 가게와 역. 가까운 것만 반 초마다 추려 둔다
var _marks := []; var _mark_t := 0; var _mark_o := Vector2.ZERO
func _near_marks() -> void:
	_mark_t = 30; _mark_o = Vector2(game.px, game.pz); var o := []
	for q in game.rooms.list: o.append([q.at, Color(Rooms.MARK[q.k][1]), 5.0])
	for q in Metro.stations: o.append([q.at, Color(Metro.LINES[q.lines[0]].col).lightened(.25), 6.0])
	o.append([Town.fence, Color("#ffb03a"), 5.0])
	for q in Town.garages: o.append([q, Color("#5aa9ff"), 5.0])
	for q in game.shops.places: o.append([q.at, Color(Shops.KIND[q.k][1]), 5.0])
	for p in City.pickups: if not p.got: o.append([Vector2(p.x, p.z), Color("#ff7a3a"), 3.0])
	for i in game.sights.list.size(): if not game.sights.seen(i): o.append([game.sights.list[i][1], Color(PAPER, .8), 4.0])
	for q in World.courts: o.append([q.at, Color("#ff8a3a"), 5.0])
	for i in Turf.ZONES.size(): if not game.turf.quiet(i): o.append([game.turf.spots[i], Color(Rank.COL[Turf.ZONES[i][1]]), 7.0])
	_marks = o.filter(func(e): return e[0].distance_to(_mark_o) < 260)

func _minimap() -> void:
	var c := _map_c(); var R := 84.0; var zoom := 2.3 if game.story.watch.size() and not game.car else .95 if not game.car else maxf(.55, .85 - absf(game.car.speed()) * .008); var yaw: float = game.cam_yaw
	var tr := func(x: float, z: float) -> Vector2: return (Vector2(x - game.px, z - game.pz).rotated(yaw - PI) * zoom)
	disc(c, R + 4, INK, true, -1, true)
	var pts := PackedVector2Array(); var uv := PackedVector2Array(); var town: bool = maxf(absf(game.px), absf(game.pz)) < City.MAP_OFF - 175; var full := City.MAP_OFF * 2 if town else World.SPAN; var o := Vector2.ONE * -City.MAP_OFF if town else Vector2(World.X0, World.Z0)
	for i in 40:
		var v := Vector2.from_angle(TAU * i / 40) * R; pts.append(c + v); var w := (v / zoom).rotated(PI - yaw) + Vector2(game.px, game.pz); uv.append((w - o) / full)
	poly(pts, Color.WHITE, uv, map_tex if town else land_tex)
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
	if game.stars > 0 and not game.seen: # 수색 구역
		var zc: Vector2 = tr.call(game.last_seen.x, game.last_seen.y); var zr: float = game.law.zone() * zoom
		for i in 48:
			var za := zc + Vector2.from_angle(TAU * i / 48) * zr; var zb := zc + Vector2.from_angle(TAU * (i + 1) / 48) * zr
			if za.length() < R and zb.length() < R: draw_line(c + za, c + zb, RED, 3, true)
	_mark_t -= 1
	if _mark_t <= 0 or _mark_o.distance_to(Vector2(game.px, game.pz)) > 60: _near_marks()
	for q in _marks: put.call(q[0].x, q[0].y, q[1], q[2], false)
	if game.folk.bag.size(): var bp: People.Person = game.folk.bag.v if game.folk.bag.got else game.folk.bag.t; put.call(bp.x, bp.z, TEAL if game.folk.bag.got else RED, 7.0, true)
	for p in game.people.list: if p.kind == "friend": put.call(p.x, p.z, TEAL, 4.5, false)
	for p in game.people.list: if p.kind == "foe" and not p.ko and p.grudge <= 0: put.call(p.x, p.z, RED, 4.5, false)
	if game.stars > 0: for k in game.cars.list: if k.mode == "police" and not k.dead: put.call(k.x, k.z, Color("#3c78ff") if (Time.get_ticks_msec() / 200) % 2 else RED, 5.0, false)
	if game.heist.haul.known(): var hv: Vector2 = game.heist.haul.pos(); put.call(hv.x, hv.y, Color("#8fe07a"), 7.0, true)
	if game.chase.on(): put.call(game.chase.at.x, game.chase.at.z, Color("#3c78ff") if (Time.get_ticks_msec() / 200) % 2 else RED, 7.0, true)
	for q in game.jobs.racers: if not q.place: put.call(q.x, q.z, RED, 5.0, true)
	game.story.radar(self, tr, c, R)
	if game.active < 0 and not game.jobs.on() and game.mi < game.missions.size(): put.call(game.missions[game.mi].at.x, game.missions[game.mi].at.y, SUNC, 8.0, true)
	if game.target != null: put.call(game.target.x, game.target.y, TEAL, 8.0, true)
	elif game.way_pt != null: put.call(game.way_pt.x, game.way_pt.y, Color("#d86bff"), 8.0, true)
	var f := Vector2(0, -1).rotated(yaw - game.me.yaw); var sd := f.orthogonal(); poly(PackedVector2Array([c + f * 13, c - f * 9 + sd * 9, c - f * 4, c - f * 9 - sd * 9]), PAPER)
	ring(c, R + 6, PI * .5, PI * .5 + TAU * clampf(game.health / game.shops.max_hp, 0, 1), 32, Color("#7fd46a") if game.health > 35 else RED, 5, true)
	if game.moves.air < .995: ring(c, R + 19, PI * .5, PI * .5 + TAU * game.moves.air, 32, Color("#7fd3ff") if game.moves.air > .25 or (Time.get_ticks_msec() / 250) % 2 else RED, 5, true) # 남은 숨
	if game.fight.armor > 1: ring(c, R + 12, PI * .5, PI * .5 + TAU * game.fight.armor / 100, 32, Color("#5aa9ff"), 4, true)
	_t(txt, Vector2(c.x, c.y + R + 36), City.place_name(game.px, game.pz, game.me.y), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)

func _button(r: Rect2, s: String, f: Callable, on := false) -> void:
	_box(r, SUNC if on else Color(PAPER, .14), 12); _t(txt, Vector2(r.get_center().x, r.get_center().y + 8), s, 22, INK if on else PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false); _btn.append([r, f])

func _draw_title() -> void:
	var s := sz(); var x := ins.x + 50
	if game.ready_k < 1: draw_rect(Rect2(Vector2.ZERO, s), Color("#141a22"))
	draw_texture_rect(_side, Rect2(0, 0, s.x * .62, s.y), false)
	_t(big, Vector2(x, s.y * .45), "open-city", 150, SUNC, 0, -1, false)
	_t(txt, Vector2(x + 6, s.y * .45 + 74), "밤에도 잠들지 않는 항구 도시를 마음대로 누벼라", 27, PAPER, 0, -1, false)
	var r := Rect2(x, s.y * .62, 280, 76)
	if game.ready_k < 1: # 그래픽을 준비하는 동안. 다 되면 시작 버튼으로 바뀐다
		_t(txt, Vector2(x + 6, r.position.y + 26), "도시를 준비하는 중  %d%%" % int(game.ready_k * 100), 24, PAPER, 0, -1, false); _box(Rect2(x + 4, r.position.y + 44, 280, 12), Color(PAPER, .18), 6); _box(Rect2(x + 4, r.position.y + 44, maxf(12, 280 * game.ready_k), 12), SUNC, 6)
		if not game.meter.d.has("boot"): _t(txt, Vector2(x + 6, r.position.y + 88), "업데이트 뒤 처음 켤 때는 더 오래 걸려요", 18, Color(PAPER, .65), 0, -1, false)
		return
	_box(r, RED, 16); _t(big, Vector2(r.get_center().x, r.get_center().y + 13), "이어하기" if game.cash > 0 else "시작하기", 36, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false); _btn.append([r.grow(20), game.start_new if game.fresh else game.start])

func _draw_shop() -> void:
	var s := sz(); var S: Shops = game.shops; var x := s.x * .47; var w := s.x - ins.z - x; var y := ins.y
	draw_set_transform(Vector2(s.x, 0), 0, Vector2(-1, 1)); draw_texture_rect(_side, Rect2(0, 0, s.x * .66, s.y), false); draw_set_transform(Vector2.ZERO)
	_t(big, Vector2(x, y + 40), S.cur.name, 40, Color(Shops.KIND[S.cur.k][1]).lightened(.3), 0, -1, false); _t(txt, Vector2(x + w - 70, y + 38), "$" + won(game.cash), 26, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
	var cr := Rect2(x + w - 54, y, 54, 54); _box(cr, Color(PAPER, .16), 14); for q in [-1, 1]: draw_line(cr.get_center() + Vector2(-12, -12 * q), cr.get_center() + Vector2(12, 12 * q), PAPER, 5, true)
	_btn.append([cr.grow(10), close_shop]); y += 66
	var tb := S.tabs()
	if tb.size():
		var tw := (w - 6 * (tb.size() - 1)) / tb.size()
		for q in tb.size():
			var tr := Rect2(x + q * (tw + 6), y, tw, 48); var on: bool = S.tab == tb[q][0]; _box(tr, SUNC if on else Color(PAPER, .12), 12); _t(txt, tr.get_center() + Vector2(0, 7), tb[q][1], 19 if tb.size() > 6 else 21, INK if on else PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false); _btn.append([tr, S.set_tab.bind(tb[q][0])])
		y += 60
	if S.cur.k == "job": _t(txt, Vector2(x, y + 12), S.cur.d, 19, Color(PAPER, .8), 0, -1, false); if game.jobs.TRACKS.has(S.cur.id): _t(txt, Vector2(x, y + 40), Rank.label(game.jobs.TRACKS[S.cur.id].rank), 21, Color(Rank.COL[game.jobs.TRACKS[S.cur.id].rank]), 0, -1, false); y += 26
	if S.cur.k == "job": y += 28
	var li := S.items(); var foot := 54.0; li = li.filter(func(e): return e != null)
	if li.size() and li[0].has("sw"): # 색판
		var n := 5; var g := (w - 12.0 * (n - 1)) / n; var gh := minf(g * .62, (s.y - ins.w - foot - y) / ceilf(li.size() / float(n)) - 12)
		for i in li.size():
			var e: Dictionary = li[i]; var rr := Rect2(x + (i % n) * (g + 12), y + (i / n) * (gh + 12), g, gh); if e.sel or e.on: _box(rr.grow(5), SUNC if e.sel else PAPER, 16)
			_box(rr, Color(e.sw), 12); if e.on: var cc := rr.get_center(); strip(PackedVector2Array([cc + Vector2(-12, 0), cc + Vector2(-3, 10), cc + Vector2(13, -11)]), INK if Color(e.sw).get_luminance() > .4 else PAPER, 5, true)
			_btn.append([rr.grow(5), e.f])
		_t(txt, Vector2(x, s.y - ins.w - 24), S.note if S.note != "" else "왼쪽 화면을 밀면 차가 돌아가요", 20, SUNC, 0, -1, false); return
	var per := maxi(1, int((s.y - ins.w - foot - y) / 78)); var pages := maxi(1, ceili(float(li.size()) / per)); S.page = clampi(S.page, 0, pages - 1)
	for q in per:
		var i := S.page * per + q
		if i >= li.size(): break
		var e: Dictionary = li[i]; var on: bool = e.get("on", false); var sel: bool = e.get("sel", false); var rr := Rect2(x, y + q * 78, w, 70)
		_box(rr, Color(SUNC, .26) if sel else Color(PAPER, .2) if on else Color(PAPER, .1), 14)
		if sel: draw_rect(Rect2(rr.position + Vector2(0, 14), Vector2(5, 42)), SUNC)
		var ix := 22.0; if e.get("tint", "") != "": disc(rr.position + Vector2(36, 35), 17, Color(PAPER, .5), true, -1, true); disc(rr.position + Vector2(36, 35), 15, Color(e.tint), true, -1, true); ix = 66
		_t(txt, rr.position + Vector2(ix, 32 if e.d != "" else 43), e.n, 24, PAPER, 0, -1, false); _t(txt, rr.position + Vector2(ix, 57), e.d, 17, Color(PAPER, .72), 0, -1, false)
		if e.has("bar"): for b in 3: _box(Rect2(rr.position + Vector2(w * .52 + b * 34, 20), Vector2(28, 8)), SUNC if b < e.bar else Color(PAPER, .2), 4)
		var cp: int = S.cost(int(e.p)); if cp != e.p and e.p > 0: _t(txt, rr.position + Vector2(w - 20, 62), "%d%% %s" % [absi(roundi((float(cp) / e.p - 1) * 100)), "할인" if cp < e.p else "비싸게"], 14, TEAL if cp < e.p else RED, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		if e.has("gain"): _t(txt, rr.position + Vector2(w - 20, 32), "+$" + won(e.gain), 23, SUNC, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		if e.p >= 0: _t(txt, rr.position + Vector2(w - 20, 44 if cp == e.p else 38), "$" + won(cp) if cp > 0 else "무료", 23, SUNC if game.cash >= cp else RED, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		elif on: strip(PackedVector2Array([rr.position + Vector2(w - 44, 35), rr.position + Vector2(w - 35, 45), rr.position + Vector2(w - 18, 24)]), TEAL, 5, true)
		_btn.append([rr, S.tap.bind(e)])
	var by := s.y - ins.w - 24
	if S.note != "": _t(txt, Vector2(x, by), S.note, 20, SUNC, 0, -1, false)
	if pages > 1:
		_t(txt, Vector2(x + w - 74, by), "%d / %d" % [S.page + 1, pages], 19, PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
		for q in [-1, 1]: var br := Rect2(x + w - (148 if q < 0 else 50), by - 32, 48, 48); _box(br, Color(PAPER, .16), 12); var bc := br.get_center(); strip(PackedVector2Array([bc + Vector2(-6 * q, -10), bc + Vector2(6 * q, 0), bc + Vector2(-6 * q, 10)]), PAPER, 5, true); _btn.append([br, func(): S.page = posmod(S.page + q, pages)])

# ---------- 큰 지도 ----------
var mr := Rect2(); var mz := 7.0; var mc := Vector2.ZERO; var _pinch := 0.0 ## 화면 자리, 확대, 가운데 (도시 좌표)
var _areas := []
func _span() -> float: return World.SPAN / mz
func map_to(p: Vector2) -> Vector2: return mc + (p - mr.get_center()) / mr.size.x * _span()
func map_zoom(k: float, at := Vector2.INF) -> void:
	if at == Vector2.INF: at = mr.get_center()
	var w := map_to(at); mz = clampf(mz * k, 1.0, 30.0); mc += w - map_to(at); _map_fit()
func _map_fit() -> void: var l := Vector2.ONE * (World.SPAN - _span()) / 2; mc = mc.clamp(World.MID - l, World.MID + l)
func map_tap(p: Vector2) -> void: # 눌러서 목적지를 찍는다. 찍은 곳을 다시 누르면 지운다
	var w := map_to(p); if game.way_pt != null and game.way_pt.distance_to(w) < 26 / mr.size.x * _span(): game.way_pt = null; game.gps = PackedVector2Array(); Sfx.play("tap"); return
	var best := 24 / mr.size.x * _span(); var at := World.keep(w.x, w.y)
	for q in game.shops.places + game.rooms.list + Metro.stations: if q.at.distance_to(w) < best: best = q.at.distance_to(w); at = q.at
	for q in World.piers: if q.a.distance_to(w) < best: best = q.a.distance_to(w); at = q.a
	game.way_pt = at; Sfx.play("coin", .6); if game.target == null: game.gps = City.route(game.px, game.pz, at.x, at.y, true, game.me.y); game.gps_far = true

func _map_areas() -> void: # 동네 이름이 놓일 자리: 같은 동네 블록들의 가운데
	_areas.append(["오픈시티", Vector2(-50, -150), 30])
	for q in World.spots: _areas.append([q[0], Vector2(q[1], q[2]), 6])
	for p in World.places:
		if p[3] in ["wild", "town"]: _areas.append([p[0], Vector2(p[1], p[2]), 25 if p[3] == "town" else 24])
		else: _areas.append([p[0], Vector2(p[1], p[2]), 20 if p[0] in ["다운타운", "미드타운", "올드 마켓", "메이플 힐", "이스트 피어", "린던", "웨스트게이트", "오크리지", "아이언 베이", "코랄 비치", "코럴 하이츠"] else 5])
	for p in World.parks:
		var c := Vector2.ZERO; var n: int = p[1].size() / 2; for i in n: c += Vector2(p[1][i * 2], p[1][i * 2 + 1]) / n
		_areas.append([p[0], c, 5])

func _draw_map(r: Rect2) -> void:
	mr = r; if _areas.is_empty(): _map_areas()
	var k := r.size.x / _span(); var tl := mc - Vector2.ONE * _span() / 2; var ts := Vector2(land_tex.get_size()); draw_texture_rect_region(land_tex, r, Rect2((tl - Vector2(World.X0, World.Z0)) / World.SPAN * ts, ts / mz))
	var see := Rect2(tl, Vector2.ONE * _span()).intersection(Rect2(-1500, -1500, 3000, 3000)) # 도시는 더 자세한 그림을 겹친다
	if mz > 2.6 and see.has_area(): var u := map_tex.get_width() / (City.MAP_OFF * 2); draw_texture_rect_region(map_tex, Rect2(r.position + (see.position - tl) * k, see.size * k), Rect2((see.position + Vector2.ONE * City.MAP_OFF) * u, see.size * u))
	draw_rect(r, Color(PAPER, .35), false, 2)
	var at := func(v: Vector2) -> Vector2: return r.position + (v - tl) * k
	var on := func(v: Vector2) -> bool: return r.grow(-12).has_point(at.call(v))
	for i in game.gps.size() - 1:
		var a: Vector2 = at.call(game.gps[i]); var b: Vector2 = at.call(game.gps[i + 1]); var c := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
		for l in c: strip(l, Color("#a43bd8"), 5, true)
	var small := mz < 6.0
	var put := func(v: Vector2, s: String, c: Color) -> void:
		if mz < 3.0 or not on.call(v): return
		if small: _blip(at.call(v), c, 3.5)
		else: _sign(at.call(v), s, c)
	for q in Town.garages: put.call(q, "수", Color("#5aa9ff"))
	for L in Metro.LINES: for i in L.st.size() - 1 if mz > 3.0 else 0: # 지하철 노선
		var a: Vector2 = at.call(Metro.at_stop(L.st[i]).at); var b: Vector2 = at.call(Metro.at_stop(L.st[i + 1]).at)
		for l in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])): draw_dashed_line(l[0], l[1], Color(L.col, .75), 3, 9)
	for q in game.rooms.list: put.call(q.at, Rooms.MARK[q.k][0], Color(Rooms.MARK[q.k][1]))
	var edge := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	if mz > 3.6: for R in Transit.routes: # 버스 노선과 정류장
		for l in R.legs:
			var P := PackedVector2Array(); for v in l.e.p: P.append(at.call(v))
			for u in Geometry2D.intersect_polyline_with_polygon(P, edge): strip(u, Color(Color(Transit.COL[R.i]).darkened(.15), .8), 3.5, true)
		for q in R.stops: if on.call(Transit.stops[q.id].v): disc(at.call(Transit.stops[q.id].v), 4.0, Color(Transit.COL[R.i]), true, -1, true)
	for q in Metro.stations: put.call(q.at, "M", Color(Metro.LINES[q.lines[0]].col).lightened(.25))
	if game.heist.haul.known(): put.call(game.heist.haul.pos(), "수", Color("#8fe07a"))
	put.call(Town.fence, "장", Color("#ffb03a")); for q in World.piers: put.call(q.a, "낚", Color("#6fd3e8"))
	for q in World.courts: put.call(q.at, "농", Color("#ff8a3a"))
	for q in game.outdoors.fires: put.call(q[0], ("텐" if q[0] == game.camp.at else "불") if q[3] else "온", Color("#ff9a55"))
	for i in Hunt.LEG.size(): if game.jobs.rec.has("legr%d" % i) and not game.jobs.rec.has("leg%d" % i): put.call(game.hunt.leg_at(i), "전", SUNC)
	for q in World.stops:
		if q.k in ["gas", "diner"]: put.call(q.c, "주" if q.k == "gas" else "식", Color("#ffd15a") if q.k == "gas" else Color("#ff8f7a"))
		elif q.k == "view": put.call(q.c, "망", Color("#b9e07a") if game.jobs.rec.has(game.wayside._id(q)) else Color("#f2efe6"))
	for i in Relics.WRECKS.size(): # 가라앉은 배와 옥상의 지도 조각
		if on.call(Relics.WRECKS[i].at) and (game.relics.known(i) or game.relics.has("wr%d" % i)): _blip(at.call(Relics.WRECKS[i].at), SUNC if game.relics.has("rel%d" % i) else Color("#6fd3e8"), 7) if small else _sign(at.call(Relics.WRECKS[i].at), "배", SUNC if game.relics.has("rel%d" % i) else Color("#6fd3e8"))
	for i in Relics.MAPS.size(): if game.relics.has("mm%d" % i) and not game.relics.has("map%d" % i): put.call(Relics.MAPS[i], "?", Color("#d8c49a"))
	for q in game.shops.places: put.call(q.at, Shops.KIND[q.k][0], Color(Shops.KIND[q.k][1]))
	if game.ties.nook.size(): put.call(game.ties.nook.at, "숨", TEAL)
	if game.ties.stash.size(): put.call(game.ties.stash.at, "$", SUNC)
	for i in game.crew.open_lairs(): put.call(game.crew.spots[i], "적%d" % Crew.LAIR[i][0], RED)
	for i in Turf.ZONES.size(): put.call(game.turf.spots[i], "위%d" % Turf.ZONES[i][1], Color(PAPER, .5) if game.turf.quiet(i) else Color(Rank.COL[Turf.ZONES[i][1]]))
	for id in game.estate.mine: put.call(game.estate.place(id).at, "내", SUNC)
	for id in game.shops.homes: put.call(game.estate.place(id).at, "집", SUNC)
	for i in game.sights.list.size():
		var e: Array = game.sights.list[i]; if on.call(e[1]): var p: Vector2 = at.call(e[1]); var h := 5.0 if small else 9.0; poly(PackedVector2Array([p + Vector2(0, -h - 2), p + Vector2(h + 2, 0), p + Vector2(0, h + 2), p + Vector2(-h - 2, 0)]), INK); poly(PackedVector2Array([p + Vector2(0, -h), p + Vector2(h, 0), p + Vector2(0, h), p + Vector2(-h, 0)]), SUNC if game.sights.seen(i) else Color(PAPER, .75))
	if not small: for p in City.pickups: if not p.got and on.call(Vector2(p.x, p.z)): _blip(at.call(Vector2(p.x, p.z)), Color("#ff7a3a"), 3)
	for e in _areas: if (e[2] >= 24 if mz < 3.0 else e[2] < 30 and (e[2] >= 14 or mz > 5.0)) and (e[2] != 24 or mz > 1.5) and on.call(e[1]): _t(big, at.call(e[1]) - Vector2(0, 30 if e[2] == 25 and mz > 6 else 0), e[0], 15 if mz < 3.0 else 17 if small else 21, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if game.active < 0 and game.mi < game.missions.size(): _blip(at.call(game.missions[game.mi].at), SUNC, 10)
	if game.target != null and on.call(game.target): _blip(at.call(game.target), TEAL, 10)
	if game.way_pt != null and on.call(game.way_pt): var p: Vector2 = at.call(game.way_pt); draw_line(p, p + Vector2(0, -26), INK, 6); draw_line(p, p + Vector2(0, -26), PAPER, 3); _blip(p + Vector2(0, -30), Color("#d86bff"), 9)
	var me := Vector2(game.px, game.pz)
	if on.call(me): var c: Vector2 = at.call(me); var f := Vector2(sin(game.me.yaw), cos(game.me.yaw)); var sd := f.orthogonal(); poly(PackedVector2Array([c + f * 17, c - f * 12 + sd * 12, c - f * 5, c - f * 12 - sd * 12]), INK); poly(PackedVector2Array([c + f * 13, c - f * 9 + sd * 9, c - f * 4, c - f * 9 - sd * 9]), PAPER)
	for e in [["+", 0, func(): map_zoom(1.6)], ["-", 1, func(): map_zoom(1 / 1.6)], ["o", 2, func(): mc = Vector2(game.px, game.pz); mz = maxf(mz, 7.0); _map_fit()]]:
		var br := Rect2(r.end.x - 58, r.end.y - 176 + e[1] * 58, 50, 50); _box(br, Color(INK, .8), 12); var c := br.get_center(); _btn.append([br, e[2]])
		if e[0] == "o": ring(c, 10, 0, TAU, 24, PAPER, 3, true); disc(c, 4, PAPER)
		else:
			draw_line(c - Vector2(11, 0), c + Vector2(11, 0), PAPER, 4)
			if e[0] == "+": draw_line(c - Vector2(0, 11), c + Vector2(0, 11), PAPER, 4)
	_t(txt, r.position + Vector2(14, 28), "누르면 목적지  ·  볼거리 %d/%d  ·  전망 쉼터 %d" % [game.sights.count(), game.sights.list.size(), game.wayside.views()], 17, PAPER, 0, -1, true)

func _draw_menu() -> void:
	var s := sz(); draw_rect(Rect2(Vector2.ZERO, s), Color(INK, .88)); var m := minf(s.y - ins.y - ins.w - 20, 660.0); var o := Vector2(ins.x + 10, (s.y - m) / 2); _draw_map(Rect2(o, Vector2(m, m)))
	var x := o.x + m + 44; var w := s.x - ins.z - x - 10; var y := o.y; var h := (w - 14) / 2
	_t(big, Vector2(x, y + 38), "일시정지", 44, SUNC, 0, -1, false)
	_t(txt, Vector2(x, y + 76), "부표 %d/20   $%s   평판: %s" % [game.found(), won(game.cash), Law.REP[game.law.level()]], 21, PAPER, 0, -1, false)
	if folks: _folks(x, y + 100, w, m); return
	if gang: _crew(x, y + 100, w, m); return
	if wealth: _wealth(x, y + 100, w, m); return
	if tune: _tune(x, y + 100, w, m); return
	if book: _book(x, y + 100, w, m); return
	if meter: _meter(x, y + 100, w, m); return
	if todo: _todo(x, y + 100, w, m); return
	if story: game.story.page(self, x, y + 100, w, m); return
	_button(Rect2(x, y + 100, h, 62), "계속하기", close_menu, true); _button(Rect2(x + h + 14, y + 100, h, 62), "내 차 %d대" % game.shops.garage.size(), func(): close_menu(); game.shops.open_mine())
	_button(Rect2(x, y + 176, h, 54), "소리 켜짐" if Sfx.enabled else "소리 꺼짐", func(): Sfx.enabled = not Sfx.enabled; Sfx.quiet())
	_button(Rect2(x + h + 14, y + 176, h, 54), "라디오 켜짐" if game.opt.radio else "라디오 꺼짐", func(): game.opt.radio = not game.opt.radio; Sfx.fm = 1 if game.opt.radio else 0)
	_button(Rect2(x, y + 244, h, 54), "화질 " + ("자동" if game.auto_quality else ["낮음", "보통", "높음"][game.quality]), _cycle_quality)
	_button(Rect2(x + h + 14, y + 244, h, 54), "조작 설정", func(): tune = true)
	if game.active >= 0 or game.jobs.on() or game.job.has("own"): _button(Rect2(x, y + 312, w, 54), "그만두기", func(): close_menu(); (game.jobs.stop("그만뒀어요") if game.jobs.on() else game.estate.drop() if game.job.has("own") else game.story.quit()))
	else:
		var t := (w - 24) / 3; _button(Rect2(x, y + 312, t, 54), "아는 사람 %d" % game.folk.known().size(), func(): folks = true); _button(Rect2(x + t + 12, y + 312, t, 54), "재산 %d" % (game.shops.homes.size() + game.estate.mine.size()), func(): wealth = true)
		_button(Rect2(x + t * 2 + 24, y + 312, t, 54), "기록", func(): book = true)
	var gl: Dictionary = game.shops.goal(); if not gl.is_empty(): _button(Rect2(x, y + 440, w, 40), "목표: %s  $%s/$%s" % [gl.n, won(mini(game.cash, gl.p)), won(gl.p)], func(): close_menu(); _goto(gl.at))
	_button(Rect2(x, y + 378, h if game.missions.size() else w, 54), "할 거리 찾기", func(): todo = true)
	if game.missions.size(): _button(Rect2(x + h + 14, y + 378, h, 54), "이야기 %d/%d" % [game.story.done.size(), game.missions.size()], func(): story = true)
	if game.law.feed.size(): _t(txt, Vector2(x, y + 508), "소문", 19, SUNC, 0, -1, false)
	for i in mini(3, game.law.feed.size()): _t(txt, Vector2(x, y + 532 + i * 25), game.law.feed[i], 16, Color(PAPER, .85), 0, w, false)
	_button(Rect2(x, y + m - 60, w, 50), "정말 지울까요? 한 번 더 누르면 처음부터" if confirm else "처음부터 다시 시작", _reset)

var todo := false; var story := false
## 할 거리: 누르면 가장 가까운 곳까지 길을 그려 준다. 다시 누르면 그다음 가까운 곳
func _todo(x: float, y: float, w: float, m: float) -> void:
	var L: Array = game.guide.things(); var hh := minf(52, (m - 215) / L.size()); var me := Vector2(game.px, game.pz); _t(txt, Vector2(x, y + 18), "누르면 가까운 곳으로 길을 안내해요. 또 누르면 다음 곳", 17, Color(PAPER, .75), 0, w, false)
	for i in L.size():
		var e: Array = L[i]; var rr := Rect2(x, y + 32 + i * hh, w, hh - 6); var on: bool = game.guide._last == e[0] and game.way_pt != null; _box(rr, Color(PAPER, .2 if on else .1), 10); disc(rr.position + Vector2(20, rr.size.y / 2), 7, Color(e[3]), true, -1, true); var c := rr.position + Vector2(38, rr.size.y / 2 + 7)
		_t(txt, c, e[0], 19, PAPER, 0, w * .4, false); _t(txt, c + Vector2(w * .40, 0), e[1], 15, Color(PAPER, .65), 0, w * .33, false); var o: Array = game.guide.near(e[2])
		var d: float = me.distance_to(game.way_pt) if on else me.distance_to(o[0]) if o.size() else 0.0; _t(txt, rr.position + Vector2(w - 14, rr.size.y / 2 + 7), ("%.1fkm" % (d / 1000) if d > 950 else "%dm" % (roundi(d / 10) * 10)) if o.size() else "모두 끝냄", 17, SUNC, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		if o.size(): _btn.append([rr, func(): game.guide.go(e[0], e[2])])
	_button(Rect2(x, y + m - 160, w * .5, 50), "돌아가기", func(): todo = false, true)

var tune := false
## 조작 설정: 누를 때마다 다음 값으로 바뀐다
const CREDIT := "소리: Nicholas A. Judy, muted.io, USC Cinema, Still North Media, Piotrek Zyla, marc0, Peter Stets, dsithomson  ·  음악: Loyalty Freak Music, HoliznaCC0, John Bartmann  ·  목소리: Kokoro-82M (Apache 2.0)  ·  사람: MakeHuman  ·  재질, 나무, 가구: Poly Haven"
func _tune(x: float, y: float, w: float, _m: float) -> void:
	_button(Rect2(x + w - 190, y - 62, 190, 46), "계절: " + ["저절로", "겨울", "가을"][game.weather.season], func(): game.weather.pick((game.weather.season + 1) % 3))
	var o: Dictionary = game.opt
	var pct := func(v: float) -> String: return "%d%%" % roundi(v * 100)
	var up := func(v: float) -> float: return .4 if v >= 1.95 else snappedf(v + .2, .2)
	var L := [["시점 속도", pct.call(game.sens), func(): game.sens = up.call(game.sens)], ["조준할 때 속도", pct.call(o.aim), func(): o.aim = up.call(o.aim)],
		["위아래 뒤집기", "켜짐" if o.flip else "꺼짐", func(): o.flip = not o.flip], ["조준 도움", ["꺼짐", "약하게", "세게"][int(o.assist)], func(): o.assist = (int(o.assist) + 1) % 3],
		["운전 방식", "좌우 버튼" if o.arrows else "스틱", func(): o.arrows = not o.arrows], ["시점이 차를 따라가기", "켜짐" if o.follow else "꺼짐", func(): o.follow = not o.follow],
		["진동", "켜짐" if Sfx.haptic else "꺼짐", func(): Sfx.haptic = not Sfx.haptic; Sfx.buzz(40, .7)], ["도움말", "켜짐" if o.tips else "꺼짐", func(): o.tips = not o.tips],
		["비행기 떠오르기", "막대를 위로" if o.stickup else "막대를 아래로 당기기", func(): o.stickup = not o.stickup]]
	for i in L.size(): _button(Rect2(x, y + i * 45, w, 41), L[i][0] + "   " + L[i][1], L[i][2])
	_button(Rect2(x, y + L.size() * 45 + 6, w * .5, 50), "돌아가기", func(): tune = false; game.save(), true); _button(Rect2(x + w * .55, y + L.size() * 45 + 6, w * .45, 50), "속도 기록", func(): tune = false; meter = true)
	var cr: Array = game.story.rows(txt, CREDIT, 13, w); for i in cr.size(): _t(txt, Vector2(x, y + L.size() * 45 + 78 + i * 18), cr[i], 13, Color(PAPER, .6), 0, -1, false)

func _wipe_meter() -> void:
	if _wipe: game.meter.clear()
	_wipe = not _wipe
var meter := false; var _wipe := false
## 아이폰에서 잰 속도와 끊긴 곳. 이 화면을 캡처해서 보내면 된다
func _meter(x: float, y: float, w: float, m: float) -> void:
	var L: Array = game.meter.lines(); var hh := minf(30, (m - 175) / L.size())
	for i in L.size(): _t(txt, Vector2(x, y + 18 + i * hh), L[i][0], 17, {sun = SUNC, dim = Color(PAPER, .7), red = RED}.get(L[i][1], PAPER), 0, w, false)
	_button(Rect2(x, y + m - 160, w * .5, 50), "돌아가기", func(): meter = false; _wipe = false; tune = true, true); _button(Rect2(x + w * .55, y + m - 160, w * .45, 50), "한 번 더 누르면 지움" if _wipe else "기록 지우기", _wipe_meter)

var gang := false; var _cut := ""
func _crew(x: float, y: float, w: float, m: float) -> void: ## 내 부하
	var C: Crew = game.crew; _t(txt, Vector2(x, y + 22), "하루 일당 $%s   ·   %s" % [won(C.wages()), {pay = "핀치 패에게 수입의 %d%%를 내는 중" % roundi(C.cut() * 100), war = "핀치 패와 싸우는 중 %d/4" % C.lairs.size(), done = "핀치 패를 몰아냈어요", ask = "핀치 패가 답을 기다려요"}.get(C.deal, "아침 7시에 줘요")], 19, SUNC, 0, w, false)
	if C.men.is_empty(): _t(txt, Vector2(x, y + 70), "아직 부하가 없어요.", 22, PAPER, 0, -1, false); _t(txt, Vector2(x, y + 102), "술집 계산대의 '사람'에서 구할 수 있어요", 18, Color(PAPER, .7), 0, -1, false)
	var i := 0
	for k in C.men:
		var q: Dictionary = C.men[k]; var o := Vector2(x, y + 38 + i * 112); var n := C.tier(k); _box(Rect2(o, Vector2(w, 104)), Color(PAPER, .1), 12); i += 1
		_t(txt, o + Vector2(16, 27), "%s  ·  %s" % [Crew.spec(k)[0], Crew.TIER[n]], 21, PAPER, 0, -1, false)
		_t(txt, o + Vector2(w - 16, 27), "병원에 있어요" if q.st == "hurt" else "따라다니는 중" if q.st == "with" else game.estate.place(q.id).get("name", "") + " 지키는 중", 17, TEAL if q.st != "hurt" else RED, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		_t(txt, o + Vector2(16, 50), Crew.spec(k)[2] if q.owe == 0 else "일당이 밀렸어요. 내일도 못 주면 떠나요", 15, Color(PAPER, .7) if q.owe == 0 else RED, 0, w - 32, false)
		var h := (w - 44) / 2; _button(Rect2(o + Vector2(16, 60), Vector2(h, 38)), "따라와" if q.st == "post" else "가까운 내 가게로", func(): _send(k))
		_button(Rect2(o + Vector2(28 + h, 60), Vector2(h, 38)), "정말 내보낼까요?" if _cut == k else "내보내기", func(): _let_go(k))
	_button(Rect2(x, y + m - 160, w * .5, 50), "돌아가기", _crew_back, true)
func _send(k: String) -> void:
	_cut = ""; if game.crew.men[k].st == "post": game.crew.order(k, "with"); return
	var b := ""; var bd := 1e9; for id in game.estate.mine: var d: float = game.estate.place(id).at.distance_to(Vector2(game.px, game.pz)); if d < bd: bd = d; b = id
	if b == "": toast("지킬 가게가 아직 없어요")
	else: game.crew.order(k, "post", b)
func _crew_back() -> void: gang = false; _cut = ""
func _let_go(k: String) -> void:
	if _cut == k: _cut = ""; game.crew.fire(k)
	else: _cut = k
var wealth := false; var _wp := 0
func _wealth(x: float, y: float, w: float, m: float) -> void: ## 내 가게와 집
	var E: Estate = game.estate; var l: Array = E.mine.keys() + game.shops.homes.keys(); var per := int((m - 210) / 66); var pages := maxi(1, ceili(float(l.size()) / per)); _wp = clampi(_wp, 0, pages - 1)
	if l.is_empty(): _t(txt, Vector2(x, y + 40), "아직 산 가게나 집이 없어요.", 22, PAPER, 0, -1, false); _t(txt, Vector2(x, y + 72), "가게 계산대에서 '인수'를 누르면 살 수 있어요", 18, Color(PAPER, .7), 0, -1, false)
	else: _t(txt, Vector2(x, y + 22), "하루 수입 $%s   ·   쌓인 돈 $%s" % [won(E.per_day()), won(E.total())], 20, SUNC, 0, -1, false)
	for q in per:
		var i := _wp * per + q; if i >= l.size(): break
		var id: String = l[i]; var p := E.place(id); var shop_: bool = E.mine.has(id); var rr := Rect2(x, y + 38 + q * 66, w, 60); _box(rr, Color(PAPER, .1), 12); var held := int(E.mine[id].held if shop_ else E.let_.get(id, 0.0)); var full: bool = shop_ and held >= int(E.daily(id) * Estate.FULL) - 1
		_t(txt, rr.position + Vector2(16, 26), p.name, 20, PAPER, 0, -1, false); _t(txt, rr.position + Vector2(16, 49), ("금고가 가득 찼어요. 들러서 걷으세요" if full else "하루 $%s" % won(E.daily(id))) if shop_ else "세놓음 · 하루 $%s" % won(E.rent(id)) if E.let_.has(id) else "내가 사는 집", 16, RED if full else Color(PAPER, .7), 0, -1, false)
		if held > 0: _t(txt, rr.position + Vector2(w - 16, 37), "$" + won(held), 20, SUNC, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		_btn.append([rr, _goto.bind(p.at)])
	var by := y + m - 160; _button(Rect2(x, by, w * .5, 50), "돌아가기", func(): wealth = false, true); _button(Rect2(x + w * .52, by, w * (.22 if pages > 1 else .48), 50), "부하 %d" % game.crew.men.size(), func(): gang = true)
	if pages > 1: _button(Rect2(x + w * .76, by, w * .24, 50), "%d / %d" % [_wp + 1, pages], func(): _wp = (_wp + 1) % pages)

var book := false; var game_ := false; var _bp := 0
## 물고기 도감과 농구 기록
var finds := false
## 수집: 가라앉은 배, 지도 조각, 건진 물건
func _finds(x: float, y: float, w: float, m: float) -> void:
	var R: Relics = game.relics; var W := Relics.WRECKS; var hh := minf(44, (m - 345) / 8.0); _t(txt, Vector2(x, y + 20), "가라앉은 배 %d/%d   ·   보물 %d/%d" % [R.count("wr", W.size()), W.size(), R.count("rel", W.size()), W.size()], 20, SUNC, 0, -1, false)
	for i in W.size():
		var e: Dictionary = W[i]; var rr := Rect2(x, y + 32 + i * hh, w, hh - 6); var got := R.has("rel%d" % i); var saw := R.has("wr%d" % i); var kn := R.known(i); _box(rr, Color(PAPER, .1), 9); var c := rr.position + Vector2(22, rr.size.y / 2)
		if got: disc(c, 8, SUNC, true, -1, true)
		else: ring(c, 7, 0, TAU, 20, Color(PAPER, .75 if kn else .3), 2.5, true)
		_t(txt, c + Vector2(20, 6), e.n if saw or kn else "???", 17, PAPER if saw or kn else Color(PAPER, .45), 0, w * .4, false)
		_t(txt, rr.position + Vector2(w - 14, rr.size.y / 2 + 6), e.r + " 건짐" if got else ("상자를 열려면 지도가 필요해요" if i == Relics.VAULT and R.maps() < Relics.MAPS.size() else "보물이 아직 남아 있어요") if saw else "소문을 들었어요" if R.has("mk%d" % i) else "지도로 자리를 알아냈어요" if kn else "", 15, Color(PAPER, .75), HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		if kn or saw: _btn.append([rr, _goto.bind(e.at)])
	var yy := y + 32 + 8 * hh + 22; _t(txt, Vector2(x, yy), "옥상의 지도 조각 %d/%d" % [R.maps(), Relics.MAPS.size()], 18, SUNC, 0, -1, false); var cw := w / 12.0
	for i in 12: var rr := Rect2(x + i * cw, yy + 10, cw - 5, 30); var got := R.has("map%d" % i); _box(rr, Color("#d8c49a") if got else Color(PAPER, .1), 5); if got: draw_dashed_line(rr.position + Vector2(5, 22 - (i * 7) % 12), rr.end - Vector2(5, 8 + (i * 5) % 14), Color("#8a2a20"), 2.5, 5)
	yy += 64; _t(txt, Vector2(x, yy), "건진 물건 %d개, 팔면 $%s" % [R.held(), won(R.worth())], 18, SUNC, 0, -1, false); var n := 0
	for k: String in Relics.HAUL: var g := int(R.rec().get("got_" + k, 0)); _t(txt, Vector2(x + (n % 4) * w / 4, yy + 26 + (n / 4) * 24), "%s %d" % [Relics.HAUL[k][0], g] if g else "???", 15, Color(PAPER, .85 if g else .4), 0, w / 4 - 6, false); n += 1
	var by := y + m - 160; _button(Rect2(x, by, w * .5, 50), "돌아가기", func(): book = false; finds = false, true); _button(Rect2(x + w * .55, by, w * .45, 50), "물고기", func(): finds = false)

func _book(x: float, y: float, w: float, m: float) -> void:
	if finds: _finds(x, y, w, m); return
	if game_: _hunts(x, y, w, m); return
	var rec: Dictionary = game.jobs.rec; var F: Array = Outdoors.FISH; var cw := (w - 16) / 3; var ch := minf(74, (m - 260) / 5.0); _t(txt, Vector2(x, y + 20), "물고기 도감 %d/%d" % [game.outdoors.kinds(), F.size()], 20, SUNC, 0, -1, false); _button(Rect2(x + w - 150, y - 8, 150, 36), "%d / 2" % (_bp + 1), func(): _bp = 1 - _bp)
	for j in 15:
		var i := _bp * 15 + j; if i >= F.size(): break
		var r := Rect2(x + (j % 3) * (cw + 8), y + 36 + (j / 3) * ch, cw, ch - 7); var n: String = F[i][0]; var has: bool = rec.has("fish_" + n); var king: bool = i >= Outdoors.KING; _box(r, Color(SUNC if king else PAPER, .13 if king else .1), 10); var L: Array = Fish.LOOK[n]; var c := r.position + Vector2(38, r.size.y / 2); var hl := 26.0; var hh: float = clampf(L[1] * 34, 4, 15)
		var up := PackedVector2Array(); var dn := PackedVector2Array(); for q in 11: var t := q / 10.0; var k: float = Fish._at(Fish.PROF, t) * hh; up.append(c + Vector2(hl - t * hl * 1.7, -k)); dn.append(c + Vector2(hl - t * hl * 1.7, k * .9))
		dn.reverse(); var tail := PackedVector2Array([c + Vector2(-hl * .62, 0), c + Vector2(-hl, -hh * .8), c + Vector2(-hl * .86, 0), c + Vector2(-hl, hh * .8)]); var cl := Color(L[4]) if has else Color(PAPER, .16)
		poly(up + dn, cl); poly(tail, Color(L[7]).lightened(.15) if has else cl)
		if has: strip(up, Color(L[3]), 4, true); disc(c + Vector2(hl * .72, -hh * .22), 2.2, INK, true, -1, true)
		_t(txt, r.position + Vector2(74, r.size.y / 2 - 3), n if has else "???", 16, PAPER if has else Color(PAPER, .5), 0, cw - 78, false); _t(txt, r.position + Vector2(74, r.size.y / 2 + 17), "%.1fkg  %.0fcm" % [rec["fish_" + n], Fish.size(n, rec["fish_" + n]) * 100] if has else Outdoors.hint(F[i]), 14, Color(PAPER, .7), 0, cw - 78, false)
	var by := y + m - 160; _t(txt, Vector2(x, by - 14), "농구: 3점 대결 최고 %d점  ·  1대1 %d승  ·  연속 골 %d개" % [int(rec.get("hoop3", 0)), int(rec.get("hoop_w", 0)), int(rec.get("hoop_row", 0))], 17, PAPER, 0, w, false)
	_button(Rect2(x, by, w * .4, 50), "돌아가기", func(): book = false, true); _button(Rect2(x + w * .42, by, w * .28, 50), "사냥", func(): game_ = true); _button(Rect2(x + w * .72, by, w * .28, 50), "수집", func(): finds = true)
## 사냥 도감: 짐승마다 잡은 수와 가장 큰 것, 드문 큰 짐승, 가방
func _hunts(x: float, y: float, w: float, m: float) -> void:
	var H: Hunt = game.hunt; var R: Dictionary = game.jobs.rec; var K := ["deer", "stag", "rabbit", "boar", "wolf", "bear"]; var cw := (w - 16) / 3; var ch := minf(78, (m - 270) / 5.2); _t(txt, Vector2(x, y + 20), "사냥 기록", 20, SUNC, 0, -1, false)
	for i in K.size():
		var k: String = K[i]; var r := Rect2(x + (i % 3) * (cw + 8), y + 32 + (i / 3) * ch, cw, ch - 8); var n := int(R.get("hunt_" + k, 0)); var kn: bool = n > 0 or R.has("saw_" + k); _box(r, Color(PAPER, .1), 10); _t(txt, r.position + Vector2(14, r.size.y / 2 - 3), Hunt.GAME[k].n if kn else "???", 18, PAPER if kn else Color(PAPER, .5), 0, -1, false)
		_t(txt, r.position + Vector2(cw - 12, r.size.y / 2 - 3), "★★★".substr(0, int(R.get("hst_" + k, 0))), 16, SUNC, HORIZONTAL_ALIGNMENT_RIGHT, -1, false); _t(txt, r.position + Vector2(14, r.size.y / 2 + 18), "%d마리 · 가장 큰 것 %.0fkg" % [n, R.get("hkg_" + k, 0.0)] if n else "가죽 $%d까지" % Hunt.GAME[k].p, 14, Color(PAPER, .7), 0, cw - 20, false)
	var yy := y + 32 + 2 * ch + 18; _t(txt, Vector2(x, yy), "전설의 짐승", 18, SUNC, 0, -1, false); var lh := minf(38, ch * .55)
	for i in Hunt.LEG.size():
		var L: Array = Hunt.LEG[i]; var r := Rect2(x + (i % 2) * (w / 2 + 4), yy + 10 + (i / 2) * (lh + 6), w / 2 - 4, lh); var got: bool = R.has("leg%d" % i); var kn: bool = got or R.has("legr%d" % i); _box(r, Color(SUNC, .15), 9); _t(txt, r.position + Vector2(12, lh / 2 + 6), L[0] if kn else "???", 16, PAPER if kn else Color(PAPER, .5), 0, -1, false)
		_t(txt, r.position + Vector2(r.size.x - 10, lh / 2 + 6), "잡음" if got else "%s · 흔적 %d/3" % [["새벽", "해 질 무렵", "깊은 밤", "비 오는 날"][i], mini(3, int(R.get("legc%d" % i, 0)))] if kn else "소문을 못 들음", 14, SUNC if got else Color(PAPER, .75), HORIZONTAL_ALIGNMENT_RIGHT, -1, false); if kn and not got: _btn.append([r, _goto.bind(H.leg_at(i))])
	yy += 26 + 2 * (lh + 6) + 8; var B := H.bag(); var names := {}; for e in B: var nm := H.named(e) if e.t != "fish" else str(e.k); names[nm] = names.get(nm, 0) + 1
	_t(txt, Vector2(x, yy), "가방 %d/%d   ·   고기 %d/%d   ·   팔면 $%s" % [H.used(), H.cap(), H.meats(), Hunt.MEAT, won(B.reduce(func(a, e): return a + H.price(e), 0))], 18, SUNC, 0, -1, false); var j := 0
	for nm in names: if j < 9: _t(txt, Vector2(x + (j % 3) * w / 3, yy + 24 + (j / 3) * 21), nm + (" ×%d" % names[nm] if names[nm] > 1 else ""), 15, Color(PAPER, .85), 0, w / 3 - 8, false); j += 1
	if B.is_empty(): _t(txt, Vector2(x, yy + 24), "비어 있어요. 숲에서 발자국을 찾아보세요", 15, Color(PAPER, .7), 0, -1, false)
	var by := y + m - 160; _button(Rect2(x, by, w * .5, 50), "돌아가기", func(): book = false; game_ = false, true); _button(Rect2(x + w * .55, by, w * .45, 50), "물고기", func(): game_ = false)

var folks := false; var _fp := 0; var hoods := false
const RANKC := ["#ff5a4a", "#ff9a6a", "#f2efe6", "#7fe0c8", "#ffd35a"]
func _hoods(x: float, y: float, w: float, m: float) -> void: ## 동네마다 도는 내 소문
	var F: Folk = game.folk; var l := F.hood.keys(); l.sort_custom(func(a, b): return absf(F.hood[a].l) > absf(F.hood[b].l)); var here := F.here(); if here != "": l.erase(here); l.push_front(here)
	var per := int((m - 170) / 66); for q in mini(per, l.size()):
		var n: String = l[q]; var h: Dictionary = F.hood.get(n, {l = 0.0, ev = []}); var r := F.rank(n); var rr := Rect2(x, y + q * 66, w, 60); _box(rr, Color(PAPER, .16 if n == here else .1), 12); var c := Color(RANKC[r])
		_t(txt, rr.position + Vector2(16, 26), n + ("  (지금 여기)" if n == here else ""), 20, PAPER, 0, -1, false); _t(txt, rr.position + Vector2(16, 49), "“" + Folk.TALK[h.ev[0][0]] + "”" if h.ev.size() and Folk.TALK.has(h.ev[0][0]) else "아직 도는 소문이 없어요", 15, Color(PAPER, .7), 0, w - 30, false)
		_t(txt, rr.position + Vector2(w - 16, 26), Folk.NAME[r], 18, c, HORIZONTAL_ALIGNMENT_RIGHT, -1, false); var bx := rr.position + Vector2(w - 116, 54); draw_line(bx, bx + Vector2(100, 0), Color(PAPER, .2), 3); draw_line(bx + Vector2(50, 0), bx + Vector2(50 + h.l * .5, 0), c, 4)
	var by := y + m - 160; _button(Rect2(x, by, w * .5, 50), "돌아가기", func(): folks = false; hoods = false, true); _button(Rect2(x + w * .55, by, w * .45, 50), "아는 사람", func(): hoods = false)
func _folks(x: float, y: float, w: float, m: float) -> void: ## 나를 아는 사람들
	if hoods: _hoods(x, y, w, m); return
	var F: Folk = game.folk; var l := F.known(); var per := int((m - 170) / 66); var pages := maxi(1, ceili(float(l.size()) / per)); _fp = clampi(_fp, 0, pages - 1)
	if l.is_empty(): _t(txt, Vector2(x, y + 40), "아직 아는 사람이 없어요.", 22, PAPER, 0, -1, false); _t(txt, Vector2(x, y + 72), "거리에서 말풍선 버튼을 눌러 인사해 보세요", 18, Color(PAPER, .7), 0, -1, false)
	for q in per:
		var i := _fp * per + q; if i >= l.size(): break
		var id: int = l[i]; var s: Folk.Soul = F.souls[id]; var k: float = F.mem[id].l; var c := TEAL if k >= 1 else RED if k <= -2 else PAPER; var rr := Rect2(x, y + q * 66, w, 60); _box(rr, Color(PAPER, .1), 12)
		_t(txt, rr.position + Vector2(16, 26), (s.name + "  ·  " + s.job) if F.mem[id].a else "이름 모르는 사람", 20, PAPER, 0, -1, false); _t(txt, rr.position + Vector2(16, 49), (F.doing(id) if F.mem[id].a else "나를 무서워해요" if k < 0 else "나를 알아봐요") + ("  ·  " + game.ties.why(id) if game.ties.why(id) != "" else ""), 16, Color(PAPER, .7), 0, -1, false)
		_t(txt, rr.position + Vector2(w - 16, 37), "든든한 친구" if k >= 6 else "친한 사이" if k >= 3 else "아는 사이" if k > -2 else "사이가 나쁨" if k > -6 else "원수", 18, c, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		if k <= -3: _btn.append([rr, _goto.bind(F._door_of(s))]) # 원한 있는 사람은 집으로 찾아가 사과할 수 있다
		elif F.mem[id].a: _btn.append([rr, _find.bind(id)])
	var by := y + m - 160; var t3 := (w - 20) / 3; _button(Rect2(x, by, t3, 50), "돌아가기", func(): folks = false, true); _button(Rect2(x + t3 + 10, by, t3, 50), "동네 평판", func(): hoods = true)
	if pages > 1: _button(Rect2(x + t3 * 2 + 20, by, t3, 50), "다음 %d/%d" % [_fp + 1, pages], func(): _fp = (_fp + 1) % pages)
func _find(id: int) -> void: _goto(game.folk.where(id))
func _goto(v: Vector2) -> void:
	game.way_pt = v; mc = v; _map_fit(); Sfx.play("coin", .6); if game.target == null: game.gps = City.route(game.px, game.pz, v.x, v.y, true, game.me.y); game.gps_far = true

func _cycle_quality() -> void:
	if game.auto_quality: game.auto_quality = false; game.set_quality(2)
	elif game.quality > 0: game.set_quality(game.quality - 1)
	else: game.auto_quality = true; game.set_quality(2)

func _reset() -> void:
	if not confirm: confirm = true; return
	close_menu(); game.reset_save(); game.story.opening()
