class_name Wayside
extends Node3D
## 길가에서 할 일(주유소, 식당, 가판대, 전망 쉼터, 농장 배달)과 시골길에서 우연히 만나는 사건

const NAME := {gas = "주유소", diner = "식당", stall = "과일 가판대", view = "전망 쉼터", farm = "농가"}
const EVENTS := ["broken", "hitch", "cargo", "thief"]
var game; var scope := 0.0 ## 망원경을 들여다보는 남은 시간
var ev := {}; var cool := 40.0; var _t := 0.0; var act := 0.0; var _box: MultiMesh

func setup(g) -> void:
	game = g; var G := Geo.new(); G.box(0, 0, 0, .7, .6, .7, Color("#b08a58")); G.box(0, .25, 0, .72, .08, .72, Color("#8a6a42")); G.box(0, .55, 0, .74, .08, .74, Color("#8a6a42"))
	_box = MultiMesh.new(); _box.transform_format = MultiMesh.TRANSFORM_3D; _box.mesh = G.mesh(Geo.mat()); _box.instance_count = 6; _box.visible_instance_count = 0; var mi := MultiMeshInstance3D.new(); mi.multimesh = _box; mi.custom_aabb = AABB(Vector3(-6000, -10, -8000), Vector3(12000, 600, 12000)); add_child(mi)

func _free() -> bool: return game.active < 0 and game.job.is_empty() and not game.jobs.on() and game.stars == 0
func near() -> Dictionary:
	var me := Vector2(game.px, game.pz); if game.me.inside or not World.out(me.x, me.y): return {}
	for s in World.stops: if s.k not in ["camp", "glade"] and (s.k != "farm" and s.at.distance_squared_to(me) < (90.0 if game.car else 40.0) or s.k == "farm" and s.at.distance_squared_to(me) < 60.0): return s
	return {}

## 지금 버튼을 누르면 할 일
func label() -> String:
	if game.state != "play" or game.me.down > 0 or game.stars > 0 or game.me.inside: return ""
	if scope > 0: return "그만 보기"
	if ev.get("k", "") == "broken" and not game.car and act <= 0 and _dist() < 4.5: return "도와주기"
	var s := near(); if s.is_empty() or (game.car and absf(game.car.speed()) > 3): return ""
	match s.k:
		"gas": return ("차 수리 $60" if game.car.hp < game.car.spec.hp - 1 else "") if game.car else ("간식 $8" if game.health < game.shops.max_hp - 1 else "")
		"diner": return "식사 $15" if not game.car and game.health < game.shops.max_hp - 1 else ""
		"stall": return "과일 $5" if not game.car and game.health < game.shops.max_hp - 1 else ""
		"view": return "망원경 보기" if not game.car else ""
		"farm": return "농장 배달" if game.car and _free() else ""
	return ""

func use() -> void:
	if scope > 0: scope = 0; return
	if ev.get("k", "") == "broken" and not game.car and _dist() < 4.5: act = 3.0; game.me.yaw = atan2(ev.car.x - game.px, ev.car.z - game.pz); return
	var s := near(); if s.is_empty(): return
	match s.k:
		"gas":
			if game.car: _buy(60, "차를 고쳤어요", func(): game.car.fix())
			else: _buy(8, "간식을 먹었어요", func(): _heal(35))
		"diner": _buy(15, "따뜻한 식사로 기운을 차렸어요", func(): _heal(999); game.clock += .5; game.hour = fmod(game.hour + .5, 24))
		"stall": _buy(5, "과일이 달아요", func(): _heal(20))
		"view": _look(s)
		"farm": _deliver(s)

func _buy(n: int, s: String, f: Callable) -> void:
	if game.cash < n: game.hud.toast("돈이 모자라요"); return
	game.cash -= n; f.call(); Sfx.play("coin", .7); game.hud.toast("%s  -$%d" % [s, n]); game.save()
func _heal(n: float) -> void: game.health = minf(game.shops.max_hp, game.health + n)

func views() -> int: return World.stops.filter(func(s): return s.k == "view" and game.jobs.rec.has(_id(s))).size()
func _id(s: Dictionary) -> String: return "view_%d_%d" % [roundi(s.at.x / 10), roundi(s.at.y / 10)]
## 숲길 끝까지 걸어가면 기록이 남는다
var _tt := 0.0
func _trail(dt: float) -> void:
	_tt -= dt; if _tt > 0 or game.car or game.me.inside: return
	_tt = 1.0; var me := Vector2(game.px, game.pz); var all := World.stops.filter(func(q): return q.k == "glade")
	for s in all:
		var id := "trail_%d_%d" % [roundi(s.at.x / 10), roundi(s.at.y / 10)]; if s.at.distance_squared_to(me) > 80 or game.jobs.rec.has(id): continue
		game.jobs.best(id, 1.0); var n := 0; for k: String in game.jobs.rec: n += int(k.begins_with("trail_"))
		game.cash += 150; Sfx.play("win", .8); game.hud.toast("숲길 끝에 도착했어요 %d/%d  +$150" % [n, all.size()]); if n == all.size(): game.cash += 3000; game.hud.passed("숲길 모두 걷기", 3000)
		game.save(); return
func _look(s: Dictionary) -> void:
	scope = 12.0; game.cam_yaw = s.a + PI; game.cam_pitch = .05; var id := _id(s); if game.jobs.rec.has(id): return
	game.jobs.best(id, 1.0); var all: int = World.stops.filter(func(q): return q.k == "view").size(); var n := views(); game.cash += 100; Sfx.play("win", .8); game.hud.toast("전망 쉼터 %d/%d  +$100" % [n, all]); if n == all: game.cash += 3000; game.hud.passed("전망 쉼터 모두 찾기", 3000)
	game.save()

## 농장에서 받은 짐을 가까운 가게까지 나른다. 부딪히면 짐이 상해서 값이 줄어든다
func _deliver(s: Dictionary) -> void:
	var l: Array = World.stops.filter(func(q): return q.k in ["gas", "diner", "stall"] and q.at.distance_to(s.at) > 700 and q.at.distance_to(s.at) < 3600); if l.is_empty(): game.hud.toast("오늘은 나를 짐이 없대요"); return
	var q: Dictionary = l.pick_random(); var d: float = q.at.distance_to(s.at) * 1.3; var what: String = ["달걀", "우유", "사과", "감자"].pick_random()
	game.job = {pay = int(d * .16) + 60, car = game.car, hp = game.car.hp, done = what + " 배달을 마쳤어요"}; game.target = q.at; game.timer = 30 + d / 11; game.gps_t = 0; game.hud.objective = "%s 상자를 %s까지 조심해서 나르세요" % [what, NAME[q.k]]; Sfx.play("go", .8)

# ---------- 우연히 만나는 사건 ----------
func _dist() -> float: return Vector2(ev.at.x - game.px, ev.at.y - game.pz).length()
func start(k: String) -> bool:
	var me := Vector2(game.px, game.pz); var v := Vector2(game.car.vx, game.car.vz) if game.car else Vector2.ZERO; if v.length() < 3: v = game.car.fwd() if game.car else Vector2(sin(game.cam_yaw), cos(game.cam_yaw))
	var g := {}
	for q in 24: # 가는 쪽 앞의 길가
		var s := World.spot(me.x, me.y, 140, 330, ["main", "st"]); if s.is_empty(): continue
		if (s.p - me).normalized().dot(v.normalized()) > .35 and World.out(s.p.x, s.p.y) and World.district(s.p.x, s.p.y) == "wild" and s.e.len > 60 and World.land(s.p.x, s.p.y) > 2: g = s; break
	if g.is_empty(): return false
	var e: World.Edge = g.e; var L: Array = Cars.lane_at(e, 1.0, g.s, e.w + 1.4); var yaw := atan2(L[1].x, L[1].y); ev = {k = k, at = L[0], t = 0.0, seen = false}
	match k:
		"broken":
			var c: Cars.Car = game.cars.make(["sedan", "hatch", "truck", "suv"].pick_random(), L[0].x, L[0].y, yaw, "park"); c.mission = true; c.hp = c.spec.hp * .5; ev.car = c
			var o: Vector2 = L[0] + L[1] * (c.spec.L / 2 + 1.0); ev.who = _person(o, yaw + PI); ev.at = o
		"hitch": ev.who = _person(L[0], yaw - PI / 2); ev.who.carry = "tote"
		"cargo":
			ev.box = []; for i in 5: var b: Array = Cars.lane_at(e, 1.0, clampf(g.s + (i - 2) * 11.0, 4, e.len - 4), randf_range(-2.5, 2.5)); ev.box.append(Vector3(b[0].x, City.ground(b[0].x, b[0].y), b[0].y))
		"thief":
			var l: Array = Cars.lane_at(e, 1.0, g.s, e.lane()); var c: Cars.Car = game.cars.make(["sport", "suv", "sedan"].pick_random(), l[0].x, l[0].y, yaw, "flee"); c.mission = true; c.driver = true; game.cars.join_lane(c); ev.car = c; ev.stop = 0.0
	return true

func _person(o: Vector2, yaw: float) -> People.Person:
	var p: People.Person = game.people.make("ped", o.x, o.y); p.yaw = yaw; p.stop = 1e9; p.wave = true; p.bag = 0; p.after = false; game.people.list.append(p) if not game.people.list.has(p) else null; return p

func _over(why := "") -> void:
	if ev.has("car"): ev.car.mission = false
	if ev.has("who") and ev.who.stop > 1e8: ev.who.stop = 0.0; ev.who.wave = false
	ev = {}; act = 0; cool = randf_range(55, 130); _box.visible_instance_count = 0; if why != "": game.hud.toast(why)

func _pay(n: int, s: String) -> void: game.cash += n; Sfx.play("coin"); game.law.shame(-2); game.hud.toast("%s  +$%s" % [s, game.hud.won(n)]); game.save()

func tick(dt: float) -> void:
	_trail(dt)
	if scope > 0:
		scope -= dt; if game.hud.stick.length() > .3 or game.car: scope = 0
	var me := Vector2(game.px, game.pz)
	if ev.is_empty():
		cool -= dt; _t -= dt
		if cool <= 0 and _t <= 0:
			_t = 2.0; if game.state == "play" and _free() and not game.me.inside and World.out(me.x, me.y) and World.district(me.x, me.y) == "wild" and game.outdoors.st == "": start(EVENTS.pick_random())
		return
	ev.t += dt; if ev.has("car") and ev.k == "thief": ev.at = Vector2(ev.car.x, ev.car.z)
	var d := _dist(); if d > (520.0 if ev.k == "thief" else 430.0) or game.state != "play" or ev.t > 240: _over("놓쳤어요" if ev.seen and ev.k == "thief" and game.state == "play" else ""); return
	if ev.has("who") and (ev.who.gone or ev.who.down > 0 or ev.who.flee > 0): _over(); return
	if not ev.seen and d < (150.0 if ev.k == "thief" else 75.0):
		ev.seen = true; game.hud.toast({broken = "차가 고장 난 사람이 있어요", hitch = "차를 얻어 타려는 사람이 있어요. 옆에 세워 보세요", cargo = "트럭이 상자를 흘리고 갔어요", thief = "저 앞 %s, 도둑맞은 차예요! 세우면 보상을 받아요" % (ev.car.spec.name if ev.has("car") else "")}[ev.k]); Sfx.play("go", .5)
	match ev.k:
		"broken":
			if ev.car.dead or ev.car == game.car: _over(); return
			if randf() < dt * 9 and act <= 0 and d < 150: var f: Vector2 = ev.car.fwd() * ev.car.spec.L * .36; game.puff(Vector3(ev.car.x + f.x, ev.car.y + 1.1, ev.car.z + f.y), Vector3(randf() - .5, 1.6, randf() - .5), .35, 1.1, 1.3, Color(.75, .76, .78, .5))
			if act > 0:
				act -= dt; if d > 5.5 or game.car: act = 0
				elif act <= 0:
					_pay(randi_range(70, 160), "차를 고쳐 줬어요"); game.law.say(ev.who, "살았다! 정말 고마워요."); ev.car.fix(); ev.car.driver = true; ev.car.mode = "traffic"; ev.who.gone = true; game.cars.join_lane(ev.car); _over()
		"hitch":
			if game.car and d < 8 and absf(game.car.speed()) < 1.5 and _free(): _ride()
		"cargo":
			var n := 0
			for i in range(ev.box.size() - 1, -1, -1):
				var b: Vector3 = ev.box[i]; if me.distance_to(Vector2(b.x, b.z)) < (2.6 if game.car else 1.6): ev.box.remove_at(i); _pay(25, "상자를 주웠어요"); ev.got = ev.get("got", 0) + 1; for q in 4: game.puff(b + Vector3.UP * .4, Vector3(randf() - .5, randf(), randf() - .5) * 3, .14, .1, .5, Color("#b08a58"))
			for b in ev.box: _box.set_instance_transform(n, Transform3D(Basis(Vector3.UP, b.x), b)); n += 1
			_box.visible_instance_count = n; if n == 0: _over()
		"thief":
			var c: Cars.Car = ev.car; if c == game.car: _over(); return
			ev.stop = ev.stop + dt if absf(c.speed()) < 1.5 and d < 14 and game.car else 0.0
			if c.dead: _over("차가 부서져서 보상을 못 받아요"); return
			if c.hp < c.spec.hp * .5 or ev.stop > 2.5: c.mode = "park"; c.driver = false; c.brake = 1; var p := _person(Vector2(c.x + c.fwd().y * 1.9, c.z - c.fwd().x * 1.9), c.yaw); p.wave = false; p.stop = 0; p.flee = 9; p.fx = c.x; p.fz = c.z; _pay(350, "도둑맞은 차를 되찾았어요"); _over()

func _ride() -> void: ## 얻어 타는 사람: 가까운 마을까지
	var l := World.places.filter(func(p): return p[3] == "town" and Vector2(p[1], p[2]).distance_to(ev.at) > 600); l.sort_custom(func(a, b): return Vector2(a[1], a[2]).distance_squared_to(ev.at) < Vector2(b[1], b[2]).distance_squared_to(ev.at)); var p: Array = l[randi() % 3]
	var g := World.near(p[1], p[2]); var to := Vector2(g.x, g.z); var d: float = to.distance_to(ev.at) * 1.3; game.job = {pay = int(d * .12) + 40, car = game.car, done = "%s까지 태워다 줬어요" % p[0]}; game.target = to; game.timer = -1; game.gps_t = 0; game.hud.objective = "%s까지 태워다 주세요" % p[0]
	Sfx.play("door_in", .8); ev.who.gone = true; ev.who = null; ev.erase("who"); _over()

func draw(h: Hud, _s: Vector2) -> void:
	if act > 0: h._bar("고치는 중", 1 - act / 3.0, Hud.TEAL)

