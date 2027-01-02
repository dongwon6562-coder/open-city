class_name Street
extends Node3D
## 거리의 삶: 노점과 줄 서는 손님, 거리 공연(buskers.gd), 공사장(works.gd). 물건 그림은 tools/cars/street.py가 굽는다(assets/street)

const FOOD := {dog = ["핫도그", 3, 25.0, "hotdog"], coffee = ["커피", 2, 15.0, "cup"], fruit = ["사과", 1, 12.0, "apple"]}
const OPEN := {dog = [9.5, 23.5], coffee = [5.5, 17.0], fruit = [7.0, 20.0]}
## 수레 좌표(+z가 손님 쪽): 상인 [x, z, 높이, 몸 방향], 손님 [x, z], 줄이 늘어서는 쪽
const AT := {dog = [[.06, -.68, 0.0, 0.0], [.1, .82], 1.0], coffee = [[.46, -.02, .34, 0.0], [.46, 1.28], 1.0], fruit = [[1.52, -.02, 0.0, -.42], [1.02, 1.12], -1.0]}
const NEAR := 88.0; const FAR := 104.0
const SIGN := {dog = [0, 0, 768, 128], coffee = [0, 128, 768, 128], fruit = [0, 256, 768, 96], stop = [778, 14, 236, 228], slow = [778, 268, 236, 228], work = [2, 354, 252, 252], lane = [258, 354, 252, 252], closed = [512, 356, 256, 128], tips = [512, 488, 256, 120], bus = [0, 608, 256, 352], map = [256, 608, 256, 392], ad0 = [512, 608, 256, 416], ad1 = [768, 608, 256, 416], r0 = [768, 488, 256, 40], r1 = [768, 528, 256, 40], r2 = [768, 568, 256, 40]}

var game; var spots := {} ## 지금 살아 있는 자리: 자리 이름 -> Spot
var shows: Buskers; var works: Works; var transit: Transit; var bite := {} ## 내가 먹는 중 {k, t}
var chats: Chats; var habits: Habits; var _clock := 0.0; var _t := 0.0; var _ver := -1; var _still := [] ## 길에 서 있는 것들 [자리, 반지름]
var _mm := {}; var _n := {}; var _eye := Vector3.ZERO; var _planes: Array[Plane] = []; var _node := {}; var _loops := {}

class Spot:
	var k := ""; var T := Transform3D(); var yaw := 0.0; var seed := 0; var who: People.Person = null; var line: Array[People.Person] = []; var step := 0; var t := 0.0; var mine := false; var next := 0.0; var item := Transform3D(); var show := false; var shut := false; var d := {}
	func to(x: float, z: float) -> Vector2: var v := T * Vector3(x, 0, z); return Vector2(v.x, v.z)

func setup(g) -> void:
	game = g; var m := ShaderMaterial.new(); m.shader = load("res://scripts/kit.gdshader"); var gl := ShaderMaterial.new(); gl.shader = load("res://scripts/carglass.gdshader")
	var many := {cone = 72, drum = 48, stick = 8, barrier = 16, hotdog = 24, cup = 24, apple = 24, shelter = 16, stoppole = 16, jackham = 6, shovel = 8, paddle = 8, buswheel = 32, busdoor = 32}
	for f in ResourceLoader.list_directory("res://assets/street"):
		if not f.ends_with("_near.res") or f.trim_suffix("_near.res") in City.shared.kit: continue
		var k := f.trim_suffix("_near.res"); _mm[k] = []
		for e in ["near", "far"]:
			var a: ArrayMesh = load("res://assets/street/%s_%s.res" % [k, e]); a.surface_set_material(0, m); if a.get_surface_count() > 1: a.surface_set_material(1, gl)
			var mm := Geo.multi(self, a, many.get(k, 6), true, k not in ["hotdog", "cup", "apple"] and (e == "near" or k in ["bus", "shelter", "dogcart", "coffeecart", "fruitstand", "digbase", "dighouse"])); _wide(mm)
			_mm[k].append(mm)
	var tx: Texture2D = load("res://assets/street/signs.png"); var sm := Geo.mat({roughness = .5, metallic_specular = .35, albedo_texture = tx, transparency = 2, alpha_scissor_threshold = .5}); var lit := Geo.mat({roughness = .3, albedo_texture = tx, emission_enabled = true, emission_texture = tx, emission_energy_multiplier = .55})
	for k: String in SIGN: # 세로 1m짜리 표지. 앞은 +z
		var r: Array = SIGN[k]; var q := Geo.new(); var w: float = float(r[2]) / float(r[3]); q.quad(Vector3.ZERO, Vector3(w / 2, 0, 0), Vector3(0, .5, 0), Vector3.BACK, Color.WHITE, Vector4(r[0] / 1024.0, 1 - (r[1] + r[3]) / 1024.0, (r[0] + r[2]) / 1024.0, 1 - r[1] / 1024.0)); _mm["s_" + k] = [Geo.multi(self, q.mesh(lit if k.begins_with("ad") or k.begins_with("r") else sm), 16, true, false)]; _wide(_mm["s_" + k][0])
	var pit := Geo.new(); for i in 14: var a := TAU * i / 14; var b := TAU * (i + 1) / 14; var ra := .9 + .16 * sin(i * 2.7); var rb := .9 + .16 * sin(((i + 1) % 14) * 2.7); pit.tri(Vector3(cos(b) * rb, 0, sin(b) * rb), Vector3(cos(a) * ra, 0, sin(a) * ra), Vector3.ZERO, Color(.4, .4, .4))
	for i in pit.u.size(): pit.u[i] = Vector2(6, .25)
	_mm.pit = [Geo.multi(self, pit.mesh(m), 4, true, false)]; _wide(_mm.pit[0])
	for c in get_children(): if c is MultiMeshInstance3D: _node[c.multimesh] = c; c.visible = false; c.multimesh.visible_instance_count = 0
	for k in _mm: _n[k] = [0, 0]
	chats = Chats.new(); chats.st = self; chats.game = g; habits = Habits.new(); habits.st = self; habits.game = g
	shows = Buskers.new(); shows.st = self; shows.game = g; add_child(shows); works = Works.new(); works.st = self; works.game = g; add_child(works); works.setup(); transit = Transit.new(); transit.st = self; transit.game = g; add_child(transit); transit.setup()

func _wide(mm: MultiMesh) -> void: mm.custom_aabb = Geo.ALL

## 물건 하나를 이번 화면에 그린다
func put(k: String, T: Transform3D, c := Color(1, 1, 1, .7)) -> void:
	if T.origin.distance_squared_to(_eye) > 196: # 화면 밖의 먼 물건은 건너뛴다 (가까운 것은 그림자가 보일 수 있다)
		var r := 6.5 if k == "bus" else 3.0
		for pl in _planes: if pl.distance_to(T.origin) > r: return
	var L: Array = _mm[k]; var i := 1 if L.size() > 1 and T.origin.distance_squared_to(_eye) > 420 else 0; var m: MultiMesh = L[i]; var n: int = _n[k][i]
	if n < m.instance_count: m.set_instance_transform(n, T); m.set_instance_color(n, c); _n[k][i] = n + 1
func sign_(k: String, T: Transform3D, h: float) -> void: put("s_" + k, T.scaled_local(Vector3.ONE * h))
static func T3(x: float, y: float, z: float, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))

## 되풀이되는 소리 하나. 자리가 없으면 끈다
func sound(id: String, at, vol := 1.0, unit := 6.0) -> AudioStreamPlayer3D:
	if not _loops.has(id):
		if at == null: return null
		var q: AudioStreamPlayer3D = Sfx._loop3(unit, unit * 18); q.stream = Sfx._rec(id, true); _loops[id] = q; Sfx.loops["st_" + id] = q
	var p: AudioStreamPlayer3D = _loops[id]
	if at == null or not Sfx.enabled:
		if p.playing: p.stop()
		return p
	p.position = at; p.volume_db = linear_to_db(maxf(vol, .001)); if not p.playing: p.play(randf() * p.stream.get_length())
	return p

# ---------- 몸 ----------
## 어깨와 입의 높이 (몸의 좌표)
static var _dim := {}
static func dim(p: People.Person) -> Array:
	if not _dim.has(p.long):
		var R: Figure.Rig = Figure.rigs["f" if p.long else "m"]; var c := R.hip + R.waist.y + R.chest.y; _dim[p.long] = [c + R.clav[0].y + R.arm[0].y, c + R.neck.y + R.head.y + R.eye[0].y - .075, R.neck.z + R.head.z + R.eye[0].z]
	return _dim[p.long]
## 어깨 높이에서 잰 손 자리
static func h(p: People.Person, x: float, y: float, z: float) -> Vector3: return Vector3(x, dim(p)[0] + y, z)
static func mouth(p: People.Person) -> Vector3: var d := dim(p); return Vector3(-.045, d[1] - .035, d[2] + .075)
## 손을 부드럽게 옮긴다
static func ease_(p: People.Person, a: Dictionary, dt: float, k := 9.0) -> void:
	var f := 1 - exp(-k * dt); var o := p.act
	for q in ["r", "l"]: if a.has(q) and o.has(q): a[q] = (o[q] as Vector3).lerp(a[q], f)
	for q in ["lean", "twist", "drop", "hx", "roll", "hip", "tilt"]: a[q] = lerpf(o.get(q, 0.0), a.get(q, 0.0), f)
	if a.has("look"): a.look = (o.get("look", p.hd) as Vector2).lerp(a.look, f)
	a.w = minf(1, o.get("w", 0.0) + dt * 4); p.act = a
## 손에 쥔 물건의 자리: 손바닥 안
static func palm(p: People.Person, q: int) -> Vector3: return p.hand[q] * Vector3(0, -.085, .025)
func person(at: Vector2, yaw: float, y := -999.0) -> People.Person:
	var p: People.Person = game.people.make("ped", at.x, at.y, y); p.yaw = yaw; p.yaw0 = yaw; p.carry = ""; p.umb = false; p.seed = randf(); return p
func release(p: People.Person) -> void:
	if p == null: return
	p.duty = {}; p.act = {}; p.sit = 0; p.hop = 0; p.e = null; p.goal = {}; p.did = ""
## 자리로 걸어간다. 닿으면 true
func walk(p: People.Person, to: Vector2, yaw: float, dt: float, sp := 1.35, near := .12) -> bool:
	var d := to - Vector2(p.x, p.z); var l := d.length()
	if l > near:
		d /= l; var v := minf(sp, l * 3.2 + .25); p.speed = v; People.pace(p, v, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y) if l > .5 else yaw, minf(1, 8 * dt)); p.x += d.x * minf(v * dt, l); p.z += d.y * minf(v * dt, l); return false
	p.speed = 0; p.yaw = lerp_angle(p.yaw, yaw, minf(1, 6 * dt)); return true

# ---------- 매 순간 ----------
## 거리에서 맡은 일이 있는 사람을 움직인다. false면 보통 보행자처럼 움직인다
func drive(p: People.Person, dt: float) -> bool:
	var S = p.duty.get("spot"); p.umb = false
	if p.flee > 0 or p.call > 0 or p.kind != "ped":
		if p.duty.k == "chat": chats.leave(p); return false
		p.sit = 0; p.hop = 0
		if not p.duty.has("fix"): release(p)
		elif S: S.shut = true
		else: p.duty.erase("fix"); p.act = {}
		return false
	if p.duty.has("fix") and S and S.shut: p.act = {}; p.sit = 0; p.hop = 0; return p.duty.get("hold", false)
	if p.stop > 0 and p.stop < 1000 and p.duty.k not in ["eat", "ride"]: p.stop -= dt; p.speed = 0; return true
	match p.duty.k:
		"roof": return game.relics.rest(p, dt)
		"camp": return game.camp.drive(p, dt)
		"vend": _vend(p, S, dt)
		"line": return _in_line(p, S, dt)
		"eat": return _eat(p, dt)
		"wait", "ride": return transit.drive(p, dt)
		"show", "crowd": return shows.drive(p, dt)
		"work": works.act(p, dt)
		"chat": return chats.drive(p, dt)
	return true

func live_(v: Vector2, r: float) -> bool: return not game.me.inside and v.distance_to(Vector2(game.px, game.pz)) < r

func tick(dt: float) -> void:
	_t -= dt
	if _t <= 0: _t = .25; _scan()
	for id in spots: _serve(spots[id], dt)
	shows.tick(dt); works.tick(dt); transit.tick(dt); _clock += dt; chats.tick(dt); habits.tick(dt); _me(dt)

func _scan() -> void:
	for e: Dictionary in City.posts:
		if not FOOD.has(e.k): continue
		var id := Vector2i(roundi(e.x), roundi(e.z)); if spots.has(id) or not live_(Vector2(e.x, e.z), NEAR): continue
		var S := Spot.new(); S.k = e.k; S.yaw = e.yaw; S.seed = e.seed; S.T = T3(e.x, City.ground(e.x, e.z), e.z, e.yaw); spots[id] = S; _open(S)
	for id in spots.keys():
		var S: Spot = spots[id]; if not live_(Vector2(S.T.origin.x, S.T.origin.z), FAR): _close(S); spots.erase(id)
	_still = []
	for id in spots:
		var S: Spot = spots[id]; _still.append([S.to(0, .2), .95])
		for p in S.line: _still.append([Vector2(p.x, p.z), .32])
	shows.scan(); works.scan(); transit.scan()
	for p: People.Person in game.people.list: if p.duty.get("k", "") in ["crowd", "chat"] and p.speed < .1: _still.append([Vector2(p.x, p.z), .32])

## 앞에 서 있는 사람과 수레를 비켜 간다
func dodge(p: People.Person, d: Vector2) -> Vector2:
	var o := Vector2(p.x, p.z)
	for e in _still:
		var v: Vector2 = e[0] - o; if absf(v.x) > 2.4 or absf(v.y) > 2.4: continue
		var a := v.dot(d); var s := d.cross(v); var r: float = e[1] + .42
		if a > -.1 and a < 1.7 and absf(s) < r: return (d + Vector2(-d.y, d.x) * (-1.0 if s > 0 else 1.0) * (1 - absf(s) / r) * 1.5).normalized()
	return d

# ---------- 노점 ----------
func _on(S: Spot) -> bool: var o: Array = OPEN[S.k]; return game.hour > o[0] and game.hour < o[1]
func _open(S: Spot) -> void:
	S.next = randf_range(3, 9); S.shut = not _on(S); if S.shut: return
	var a: Array = AT[S.k][0]; var p := person(S.to(a[0], a[1]), S.yaw + a[3]); S.who = p; p.duty = {k = "vend", fix = true, spot = S}; p.jacket = false; p.cut = Vector4(p.cut.x, 0, 0, 0); p.shades = false
	p.hat = "ball"; p.hatc = Color({dog = "#a8231c", coffee = "#2b2420", fruit = "#2d5a36"}[S.k]); p.top = Color({dog = "#e9e4d8", coffee = "#3a2c25", fruit = "#4c7a52"}[S.k]); p.bare = S.k != "dog"; p.stop = 0
	for i in [0, 1, 1, 2, 2, 3][S.seed % 6]: _queue(S, null)
func _close(S: Spot) -> void:
	if S.who: S.who.gone = S.who.gone or S.who.down <= 0; S.who.duty = {}
	for p in S.line: release(p)
	S.line = []
func _place(S: Spot, i: int) -> Vector2: var c: Array = AT[S.k][1]; return S.to(c[0] + AT[S.k][2] * (.88 * i + (.12 if i else 0.0)), c[1] + (.05 if i % 2 else -.02) - .10 * minf(i, 2))
## 줄에 선다. p가 없으면 새 사람을 세운다
func _queue(S: Spot, p: People.Person) -> void:
	var i := S.line.size(); if p == null: p = person(_place(S, i), S.yaw + PI)
	p.carry = ""; p.duty = {k = "line", spot = S}; p.act = {}; S.line.append(p)

func _in_line(p: People.Person, S: Spot, dt: float) -> bool:
	var i := S.line.find(p); if i < 0 or S.shut: release(p); return false
	var me_first: bool = S.mine and i == 0 # 내가 먼저 사면 한 걸음 물러선다
	var yaw: float = S.yaw + PI + AT[S.k][0][3] if i == 0 else S.yaw + PI + float(AT[S.k][2]) * .75
	var there := walk(p, _place(S, i) + (S.to(.0, .5) - S.to(0, 0) if me_first else Vector2.ZERO), yaw, dt); p.duty.there = there
	if i > 0 or not there or S.step < 1: if p.act and i == 0: p.act = {}
	if i == 0 and there and not S.mine:
		if S.step == 1 and S.t < 1.6: p.say_t = maxf(p.say_t, .05) # 주문하는 중
		elif S.step == 3: ease_(p, {r = h(p, -.10, -.18, .50 if S.t > .25 else .3), lean = .16, look = Vector2(0, -.15), fist = .5}, dt)
		else: p.act = {}
	return true

func _vend(p: People.Person, S: Spot, dt: float) -> void:
	var a: Array = AT[S.k][0]; var o := S.to(a[0], a[1]); p.x = o.x; p.z = o.y; p.hop = a[2] / p.size; p.speed = 0; p.yaw = lerp_angle(p.yaw, S.yaw + a[3], minf(1, 6 * dt)); var tm := Time.get_ticks_msec() * .001 + S.seed; var A := {}
	match S.step:
		0, 1: # 기다리며 손질하거나, 주문을 듣는다
			var w := sin(tm * .35) > .2
			if S.k == "dog": A = {r = h(p, -.34 + .09 * sin(tm * 1.7), -.38 + .03 * maxf(0, sin(tm * 3.4)), .44), l = h(p, .22, -.44, .36), lean = .14, look = Vector2(.12, -.45)} if w else {r = h(p, -.24, -.46, .34), l = h(p, .24, -.46, .34), lean = .07}
			elif S.k == "coffee": A = {r = h(p, -.2 + .12 * sin(tm * 2.2), -.44, .40), l = h(p, .22, -.46, .34), lean = .12, look = Vector2(0, -.4)} if w else {r = h(p, -.22, -.46, .32), l = h(p, .22, -.46, .32), lean = .05}
			elif w: A = {r = h(p, -.42 + .06 * sin(tm * 1.9), -.42, .34), l = h(p, -.16, -.46, .38), lean = .16, twist = -.35, look = Vector2(-.4, -.4)}
			if S.step == 1 and A: A.look = Vector2(0, .02)
			A.fist = .7
		2: # 만든다
			var q := S.t
			match S.k:
				"dog": A = {r = h(p, -.38, -.36 + .05 * absf(sin(q * 5)), .46) if q < 1.1 else h(p, .10 + .03 * sin(q * 9), -.36, .44), l = h(p, .32, -.38, .42) if q < 1.1 else h(p, .14, -.37, .44), lean = .18, look = Vector2(.2 if q < 1.1 else -.1, -.5), fist = .8}
				"coffee": A = {r = h(p, -.36, -.28, -.02) if q < 1.3 else h(p, -.05, -.34, .40), l = h(p, -.16, -.30, .06) if q < 1.3 else h(p, .08, -.34, .40), twist = -.9 if q < 1.3 else 0.0, lean = .1, look = Vector2(-.6 if q < 1.3 else 0.0, -.35), fist = .7}
				"fruit": A = {r = h(p, -.40, -.40, .40) if q < .9 else h(p, -.08, -.28, .34), l = h(p, .08, -.32, .32), lean = .2 if q < .9 else .05, twist = -.35 if q < .9 else 0.0, look = Vector2(-.35, -.45), fist = .6}
		3: A = {r = h(p, -.10, -.16, .53), l = h(p, .22, -.44, .34), lean = .26, look = Vector2(0, -.05), fist = .55} # 건넨다
	ease_(p, A, dt)

## 손님을 차례로 맞는다: 0 비었다, 1 주문, 2 만들기, 3 건네기
func _serve(S: Spot, dt: float) -> void:
	if S.who and (S.who.gone or S.who.down > 0 or S.who.kind != "ped"): S.shut = true
	S.line = S.line.filter(func(p): return not p.gone and p.down <= 0 and p.duty.get("spot") == S)
	if S.shut:
		if S.who == null and _on(S) and not game.on_screen(S.T.origin.x, S.T.origin.z): _open(S)
		return
	S.t += dt; var o := Vector3(S.T.origin.x, S.T.origin.y + 1, S.T.origin.z); var first: People.Person = S.line[0] if S.line.size() else null
	match S.step:
		0:
			if S.mine or first and first.duty.get("there", false): S.step = 1; S.t = 0.0 if not S.mine else 1.4
		1: if S.t > 1.9: S.step = 2; S.t = 0; Sfx.at("tap", o, .25)
		2:
			if S.k == "coffee" and S.t > .3 and S.t - dt <= .3: Sfx.at("busair", o, .10, 1.7, 4)
			if S.t > (1.5 if S.mine else 2.4): S.step = 3; S.t = 0
		3:
			if S.t > .75 and S.t - dt <= .75: Sfx.at("coin", o, .22, 1.1, 4)
			if S.t > .9:
				S.step = 0; S.t = 0
				if S.mine and S.who: S.who.hello = 0.0
				if S.mine: S.mine = false; bite = {k = S.k, t = 0.0, left = FOOD[S.k][2]}
				elif first: S.line.pop_front(); first.duty = {k = "eat", f = S.k, t = randf_range(0, 2)}; first.e = null; first.did = ""; first.act = {}; if game.folk: _leave(first)
	if S.mine and Vector2(game.px, game.pz).distance_to(S.to(AT[S.k][1][0], AT[S.k][1][1])) > 3.2: # 돈만 내고 떠났다
		S.mine = false; S.step = 0; bite = {k = S.k, t = 0.0, left = FOOD[S.k][2]}
	S.next -= dt
	if S.next <= 0:
		S.next = randf_range(3, 9); if S.line.size() > 1 + S.seed % 3 or game.weather.rain > .5 or not _on(S): return
		var c := _place(S, S.line.size())
		for p: People.Person in game.people.list:
			if free_(p) and Vector2(p.x, p.z).distance_to(c) < 13: _queue(S, p); return
func _leave(p: People.Person) -> void: # 온 쪽이나 반대쪽으로 다시 걷는다
	game.people._join(p)
## 지나가던 사람 가운데 붙잡아도 되는 사람
func free_(p: People.Person) -> bool: return p.kind == "ped" and p.duty.is_empty() and not p.inside and p.flee <= 0 and p.stop <= 0 and p.down <= 0 and p.call <= 0 and p.hands <= 0 and p.did == "walk" and p.bag == 0 and not p.after and not p.hidden and game.folk.date.get("p") != p

## 먹으면서 걷는다. 다 먹으면 보통 사람으로 돌아간다
func _eat(p: People.Person, dt: float) -> bool:
	p.duty.t += dt; if p.duty.t > 26: p.duty = {}; p.act = {}; return false
	bite_(p, p.duty.t, dt); return false
func bite_(p: People.Person, t: float, dt: float) -> void:
	var u := fmod(t, 3.4); var up := u > .9 and u < 2.0; ease_(p, {r = mouth(p) if up else h(p, -.15, -.24, .28), pr = Vector3(-.75, -.8, -.1), fist = .55}, dt, 7)
	p.act.erase("lean"); p.act.erase("twist"); if p.speed < 3.5: return
	p.act.w = .6

## 내 손의 먹을거리
func _me(dt: float) -> void:
	var me: People.Person = game.me
	if bite.is_empty():
		if me.act and me.mo.is_empty() and not shows.mine and not transit.ride and not game.camp.sat: me.act = {}
		return
	if game.car or game.state != "play" or me.inside or me.down > 0 or transit.ride or bite.t > 11 or game.saddle.on or game.sights.ride: game.health = minf(game.shops.max_hp, game.health + bite.left); bite = {}; me.act = {}; return
	bite.t += dt; var n := minf(bite.left, FOOD[bite.k][2] / 9.0 * dt); bite.left -= n; game.health = minf(game.shops.max_hp, game.health + n)
	if not me.mo.is_empty(): return
	if game.fight.weapon != "fist" or me.aim or me.stance > 0: me.act = {}; return
	bite_(me, bite.t, dt)

func near() -> Spot:
	if game.me.inside or game.car: return null
	var me := Vector2(game.px, game.pz)
	for id in spots: var S: Spot = spots[id]; if not S.shut and S.who and me.distance_to(S.to(AT[S.k][1][0], AT[S.k][1][1] + .3)) < 1.7: return S
	return null
func label() -> String:
	if game.state != "play" or game.me.down > 0 or game.stars > 0 or game.me.inside or game.car: return ""
	if transit.label() != "" or transit.ride: return transit.label()
	var S := near(); if S: return "" if S.mine or bite else "%s $%d" % [FOOD[S.k][0], FOOD[S.k][1]]
	return shows.label()
func use() -> void:
	if transit.ride or transit.label() != "": transit.use(); return
	var S := near(); if S == null: shows.use(); return
	var f: Array = FOOD[S.k]; if S.mine or bite: return
	if game.cash < f[1]: game.hud.toast("돈이 모자라요"); return
	game.cash -= f[1]; S.mine = true; if S.step != 3: S.step = 0
	game.me.yaw = S.yaw + PI; Sfx.play("coin", .6); game.law.say(S.who, {dog = ["금방 나와요!", "겨자 듬뿍이죠?", "뜨거우니 조심해요!"], coffee = ["방금 내린 거예요.", "뜨거워요, 조심!", "오늘도 좋은 하루 돼요."], fruit = ["제일 잘 익은 걸로 줄게요.", "오늘 들어온 거예요.", "하나 먹어 봐요, 달아요."]}[S.k].pick_random()); game.hud.toast("%s  -$%d" % [f[0], f[1]]); game.save()

# ---------- 그리기 ----------
## 사람을 그린 바로 뒤에 부른다: 손에 든 것은 손을 따라간다
func pose() -> void:
	_eye = game.cam.global_position; _planes = game.cam.get_frustum(); for k in _n: _n[k][0] = 0; _n[k][1] = 0
	var snd = null; var sd := 1e9
	for id in spots:
		var S: Spot = spots[id]; var T := S.T; var up := Transform3D(Basis(), Vector3(0, .02, 0)); T = T * up
		match S.k:
			"dog": put("dogcart", T); sign_("dog", T * T3(0, .66, .385), .24)
			"coffee": put("coffeecart", T); sign_("coffee", T * T3(0, .66, .70), .30)
			"fruit": put("fruitstand", T)
		if S.k == "fruit": sign_("fruit", T * T3(0, 2.18, .875), .22)
		if S.shut: continue
		var dd := T.origin.distance_squared_to(_eye); if S.k == "dog" and dd < sd: sd = dd; snd = T.origin + Vector3.UP
		if S.who and (S.step == 3 or S.step == 2 and S.t > 1.2): # 만드는 중인 것, 건네는 것
			var v := palm(S.who, 0); if S.step == 3 and S.t > .55: v = v.lerp(palm(game.me if S.mine else S.line[0], 0), smoothstep(.55, .9, S.t)) if S.line.size() or S.mine else v
			_food(S.k, v, S.yaw)
	sound("grill", snd if sd < 700 else null, .32, 2.2)
	for p: People.Person in game.people.list: if p.duty.get("k", "") == "eat" and p.act and p.flee <= 0 and p.duty.t < 24: _food(p.duty.f, palm(p, 0), p.yaw)
	for p: People.Person in game.people.list: if p.act.get("held", "") == "cup" and p.act.get("w", 1.0) > .35: var v: Vector3 = p.hand[0] * Vector3(.042, -.078, .0); var B := Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, -p.act.get("tip", 0.0)); put("cup", Transform3D(B, v + B * Vector3(0, -.05, 0)))
	for d: Dictionary in habits.drops: if d.k == "cup": put("cup", Transform3D(Basis(Vector3.UP, d.yaw) * Basis(Vector3.RIGHT, PI / 2 if d.on else d.t * 7), d.at))
	if bite and game.me.act: _food(bite.k, palm(game.me, 0), game.me.yaw)
	shows.pose(); works.pose(); transit.pose()
	for k in _mm: for i in _mm[k].size():
		var c: int = _n[k][i]; if _mm[k][i].visible_instance_count == c: continue
		_mm[k][i].visible_instance_count = c; _node[_mm[k][i]].visible = c > 0 # 없는 물건은 그리기 목록에서도 뺀다
func _food(k: String, v: Vector3, yaw: float) -> void:
	match k:
		"dog": put("hotdog", Transform3D(Basis(Vector3.UP, yaw + .5) * Basis(Vector3.RIGHT, -.15), v + Vector3(0, .02, 0)))
		"coffee": put("cup", T3(v.x, v.y - .05, v.z, yaw))
		"fruit": put("apple", T3(v.x, v.y - .03, v.z, yaw))
