class_name Camp
extends Node3D
## 야영: 숲에 텐트를 치고, 불가에 앉아 굽고, 자고, 밤손님을 맞는다. 길가 야영장의 모닥불도 같은 불가로 쓴다
## 저장(game.jobs.rec): tent 있음, camp [x, z, 방향], meal [무엇, 언제까지(game.clock)], guest 손님이 다녀간 날

const COOK := 3.4 ## 한 면이 익는 시간(초)
const TALE := ["여기 숲에서는 바람을 마주 보고 걸어야 해요. 사슴은 눈보다 코가 좋거든요", "늑대를 만나면 불가로 가세요. 불 앞에서는 함부로 못 덤벼요", "곰이 으르렁대면 뛰지 마세요. 천천히 물러나면 대개 그냥 가요", "해 뜰 때와 해 질 때 물고기가 제일 잘 물어요", "비가 오면 메기가 물가로 나와요", "토끼는 권총으로 잡아야 가죽이 성해요"]
var game; var node: Node3D = null; var at := Vector2.INF; var yaw := 0.0; var fire := []; var sat := false; var seat := {} ## 내 텐트, 앉은 자리 {f 불 자리, p 앉은 곳, y}
var cook := {}; var guest := {}; var _still := 0.0; var _ask := 0.0; var _warm := 0.0; var _food: MeshInstance3D; var _stool: Array[MeshInstance3D] = []; var _first := true; var _spot := ""; var _st := 0.0; var _fm := {}

func setup(g) -> void:
	game = g; var S := Geo.new(); for q in 14: # 통나무 걸상
		var a := q * TAU / 14; var b := (q + 1) * TAU / 14; var v := Vector3(cos(a) * .21, 0, sin(a) * .21); var w := Vector3(cos(b) * .21, 0, sin(b) * .21); var up := Vector3(0, .36, 0); var c := Color("#5a4432").darkened(.12 * (q % 3)); S.tri(v - up * .3, v + up, w + up, c); S.tri(v - up * .3, w + up, w - up * .3, c); S.tri(up, w + up, v + up, Color("#b8966a").darkened(.05 * (q % 2)))
	var sm := S.mesh(Geo.mat()); for i in 2: var m := MeshInstance3D.new(); m.mesh = sm; m.visible = false; add_child(m); _stool.append(m)
	_food = MeshInstance3D.new(); _food.visible = false; add_child(_food)
func rec() -> Dictionary: return game.jobs.rec
func busy() -> bool: return sat or cook.size() > 0

# ---------- 든든함 ----------
func meal() -> String: var m = rec().get("meal"); return m[0] if m is Array and m.size() == 2 and float(m[1]) > game.clock else ""
func tough() -> float: return .82 if meal() == "meat" else 1.0 ## 고기: 덜 다친다
func heals() -> float: return 1.0 if meal() != "" else .6 ## 든든하면 체력이 끝까지 저절로 찬다

# ---------- 텐트 ----------
static func _tent() -> Mesh:
	var g := Geo.new(); var c := Color("#7d7a52"); var w := 1.15; var h := 1.42; var L := 1.35; var N := 6
	var P := func(s: float, i: int, j: int) -> Vector3: var t := i / float(N); var k := j / 8.0; return Vector3(s * w * t, h * (1 - t) - sin(t * PI) * .07 - (.05 * sin(k * PI)) * (1 - t), lerpf(-L, L, k) * (1 + .06 * t))
	for s: float in [-1, 1]: for i in N: for j in 8: # 살짝 처진 천
		var a: Vector3 = P.call(s, i, j); var b: Vector3 = P.call(s, i + 1, j); var d: Vector3 = P.call(s, i, j + 1); var e: Vector3 = P.call(s, i + 1, j + 1); var k := c.darkened(.05 * (j % 2) + .10 * float(i == N - 1)); var q := c.darkened(.55)
		if s > 0: g.tri(a, e, b, k); g.tri(a, d, e, k); g.tri(a, b, e, q); g.tri(a, e, d, q)
		else: g.tri(a, b, e, k); g.tri(a, e, d, k); g.tri(a, e, b, q); g.tri(a, d, e, q)
	var bk := [Vector3(-w, 0, -L * 1.06), Vector3(0, h, -L), Vector3(w, 0, -L * 1.06)]; g.tri(bk[0], bk[1], bk[2], c.darkened(.2)); g.tri(bk[2], bk[1], bk[0], c.darkened(.6))
	for s: float in [-1, 1]: # 걷어 올린 문, 말뚝과 줄
		var t := Vector3(0, h, L); var a := Vector3(s * w, 0, L * 1.06); var m := Vector3(s * w * .55, .45, L * 1.12); g.tri(t, m, a, c.lightened(.08)); g.tri(t, a, m, c.darkened(.2))
		for z: float in [-L, L]: var p := Vector3(s * w * .98, .03, z); var q := Vector3(s * (w + .62), .0, z * 1.12); g.box(q.x, -.05, q.z, .035, .16, .035, Color("#c9a56a")); var up := Vector3(0, .008, 0); g.tri(p - up, p + up, q + up, Color("#d8d0ba")); g.tri(p + up, p - up, q + up, Color("#d8d0ba"))
	for z: float in [-L, L]: g.box(0, 0, z, .04, h + .10, .04, Color("#7a5a3a"))
	g.box(0, .02, 0, 1.5, .03, 2.3, Color("#4a4636")); g.box(-.28, .05, -.05, .62, .10, 1.85, Color("#8a3a2e")); g.box(-.28, .15, -.82, .5, .09, .3, Color("#d8cfb8")); g.box(.55, .05, -.5, .42, .30, .36, Color("#5a4a30")) # 담요, 베개, 배낭
	return g.mesh(Geo.mat())
static func _hearth() -> Mesh:
	var g := Geo.new(); for q in 11: var a := q * TAU / 11; g.ball(Vector3(cos(a) * .52, .05, sin(a) * .52), Vector3(.20, .16, .19), Color("#77736a").darkened(.07 * (q % 3)), 7)
	for q in 4: var a := q * PI / 4; g.box(cos(a) * .08, .04 + q * .05, sin(a) * .08, .62 if q % 2 else .11, .10, .11 if q % 2 else .62, Color("#2f2722"))
	for s: float in [-1, 1]: g.box(s * .62, 0, 0, .035, .92, .035, Color("#6a4c30")) # 꼬챙이 받침
	g.box(0, .88, 0, 1.36, .03, .03, Color("#8a6a44")); return g.mesh(Geo.mat())
func _ok(v: Vector2, y: float, r: float) -> bool:
	if absf(World.land(v.x, v.y) - y) > .55 or World.land(v.x, v.y) < 1.2 or World.sdf(v.x, v.y) < 9: return false
	return City.hits(v.x, v.y, r, y + .6).is_empty() and not City.solid_at(v.x, v.y, y + .8, false)
## 지금 선 곳 앞에 텐트를 칠 수 있나 [방향] 또는 []
func _room() -> Array:
	var me := Vector2(game.px, game.pz); var y := World.land(me.x, me.y)
	for q in 12:
		var a: float = game.me.yaw + ((q + 1) / 2) * (1 if q % 2 else -1) * TAU / 12; var u := Vector2(sin(a), cos(a)); if _ok(me + u * 1.6, y, .6) and _ok(me + u * 4.6, y, 1.3) and _ok(me + u * 5.8, y, .8): return [a]
	return []
## 숲에서 가만히 서 있으면 나오는 단추
func spot() -> String: return _spot
func _seek() -> void:
	_spot = ""; if not rec().has("tent") or _still < 1.0 or sat or not game.hunt.wild() or game.car or game.saddle.on or game.stars > 0 or game.jobs.on() or game.active >= 0 or not game.job.is_empty() or game.fight.aiming or game.me.down > 0 or not game.me.mo.is_empty() or game.outdoors.on(): return
	if absf(game.me.y - World.land(game.px, game.pz)) > .4 or game.outdoors.fires.any(func(f): return f[3] and f[0].distance_to(Vector2(game.px, game.pz)) < 25) or game.animals.list.any(func(b): return b.d < 45 and not b.dead and Hunt.prey(b)): return
	if _room().size(): _spot = "야영하기"
func pitch() -> void:
	var r := _room(); if r.is_empty(): return
	var u := Vector2(sin(r[0]), cos(r[0])); strike(); var v := Vector2(game.px, game.pz) + u * 1.6; _build(v, r[0]); rec()["camp"] = [snappedf(v.x, .01), snappedf(v.y, .01), snappedf(r[0], .001)]; game.hud.fade = 1.6; game.clock += .5; game.hour = fposmod(game.hour + .5, 24); Sfx.play("cloth", .9, .7); game.hud.toast("텐트를 치고 불을 피웠어요. 불가에 앉으면 굽거나 잘 수 있어요"); _spot = ""; _still = 0; game.save()
func _build(v: Vector2, a: float) -> void:
	at = v; yaw = a; node = Node3D.new(); add_child(node); var u := Vector2(sin(a), cos(a)); var y := World.land(v.x, v.y); var h := MeshInstance3D.new(); h.mesh = _hearth(); h.position = Vector3(v.x, y, v.y); h.rotation.y = a; node.add_child(h)
	var t := v + u * 3.2; var ty := minf(World.land(t.x, t.y), minf(World.land(t.x + u.x, t.y + u.y), World.land(t.x - u.x, t.y - u.y))); var m := MeshInstance3D.new(); m.mesh = _tent(); m.position = Vector3(t.x, ty, t.y); m.rotation.y = a + PI; m.visibility_range_end = 260; node.add_child(m)
	fire = game.outdoors.light(v); City.stream(game.px, game.pz)
func strike() -> void:
	if node: node.queue_free(); node = null; game.outdoors.fires.erase(fire); fire[2].queue_free(); fire = []; at = Vector2.INF; rec().erase("camp")

# ---------- 불가 ----------
func _fire() -> Array: ## 앉을 수 있는 가까운 모닥불
	if game.car or game.me.inside or game.state != "play" or game.stars > 0 or game.jobs.on() or game.me.down > 0 or game.saddle.on or not game.me.mo.is_empty(): return []
	var me := Vector2(game.px, game.pz); for f in game.outdoors.fires: if f[3] and f[0].distance_to(me) < 3.6: return f
	return []
func label() -> String:
	if cook.size(): return "뒤집기" if cook.side == 0 else "꺼내기"
	if guest.get("k", "") == "friend" and guest.p.duty.get("sat", false) and Vector2(guest.p.x - game.px, guest.p.z - game.pz).length() < 4.5 and not guest.get("told", false): return "이야기하기"
	if sat: return "야영"
	return "불가에 앉기" if _fire().size() and guest.get("k", "") not in ["wolves", "bear", "thief"] else ""
func use() -> void:
	if cook.size(): _flip(); return
	if label() == "이야기하기": _chat(); return
	if not sat: _sit(); return
	_menu()
func _sit() -> void:
	var f := _fire(); if f.is_empty(): return
	var me := Vector2(game.px, game.pz); var u: Vector2 = (me - f[0]).normalized(); if u == Vector2.ZERO: u = Vector2.RIGHT
	for q in 12: var d := u.rotated(((q + 1) / 2) * (1 if q % 2 else -1) * .5); var p: Vector2 = f[0] + d * 1.55; if City.hits(p.x, p.y, .3, City.ground(p.x, p.y) + .5).is_empty() or q == 11: u = d; break
	var v: Vector2 = f[0] + u * 1.55; sat = true; _ask = .9; seat = {f = f[0], p = v, y = City.ground(v.x, v.y), yaw = atan2(-u.x, -u.y)}; game.mv = Vector2.ZERO; game.fight.weapon = "fist"
	_stool[0].visible = true; _stool[0].position = Vector3(v.x, seat.y, v.y); game.cam_yaw = seat.yaw + .7; game.cam_free = 2.0; Sfx.play("cloth", .5)
func stand() -> void:
	if not sat: return
	sat = false; cook = {}; _food.visible = false; game.me.sit = 0.0; game.me.act = {}; var u: Vector2 = (seat.p - seat.f).normalized(); game.me.x = seat.p.x + u.x * .3; game.me.z = seat.p.y + u.y * .3; _stool[0].visible = false; seat = {}; _still = 0
func _raw(t: String) -> Array: return game.hunt.bag().filter(func(e): return e.t == t)
func night() -> bool: return game.hour > 18 or game.hour < 5
func _menu() -> void:
	var o := []; var m := _raw("meat").size(); var f := _raw("fish").size()
	if m + f > 0: o.append(["굽기  %d" % (m + f), func(): _pick() if m and f else _cook(_raw("meat")[0] if m else _raw("fish")[0])])
	o.append(["아침까지 자기" if night() else "밤까지 쉬기", _sleep]); if own(): o.append(["텐트 걷기", func(): stand(); strike(); game.hud.fade = 1.4; Sfx.play("cloth", .9, .7); game.save()])
	o.append(["일어나기", stand]); game.story.put_ask("야영", "%d시  ·  %s%s" % [int(game.hour), Weather.NAMES[game.weather.kind], "" if m + f else "  ·  고기나 물고기를 잡아 오면 구워 먹을 수 있어요"], o, Color("#ff9a45"))
func own() -> bool: return node != null and seat.get("f", Vector2.INF) == at
func _pick() -> void: # 물고기는 가장 값싼 것부터 굽는다
	var f := _raw("fish"); f.sort_custom(func(a, b): return game.hunt.price(a) < game.hunt.price(b)); game.story.put_ask("무엇을 구울까요?", "", [["고기", _cook.bind(_raw("meat")[0])], [game.hunt.named(f[0]), _cook.bind(f[0])], ["그만두기", func(): pass]], Color("#ff9a45"))

# ---------- 굽기 ----------
func _cook(e: Dictionary) -> void:
	cook = {e = e, t = 0.0, side = 0, n = 0, col = 0.0}; game.hunt.bag().erase(e); _food.mesh = Fish.mesh(e.k) if e.t == "fish" else _steak(); _food.visible = true; _food.scale = Vector3.ONE; Sfx.play("cloth", .5, 1.3)
func _steak() -> Mesh:
	if not _fm.has("steak"): var g := Geo.new(); g.ball(Vector3.ZERO, Vector3(.17, .12, .26), Color("#a4483c"), 14); g.ball(Vector3(.03, .02, .05), Vector3(.15, .11, .18), Color("#b65a48"), 12); g.ball(Vector3(-.03, .03, -.07), Vector3(.12, .07, .12), Color("#dcc0a4"), 10); _fm.steak = g.mesh(Geo.mat({roughness = .5}))
	return _fm.steak
static func grade(k: float) -> int: return 2 if k > .60 and k < .80 else 1 if k > .42 and k < .93 else 0
func _flip() -> void:
	var g := grade(cook.t / COOK); cook.n += g; Sfx.play("parry" if g == 2 else "cloth", .45, 1.5 if g == 2 else 1.0); cook.say = ["아직 덜 익었어요" if cook.t / COOK < .5 else "조금 탔어요", "괜찮아요", "딱 좋아요!"][g]; cook.said = 1.2
	if cook.side == 0: cook.side = 1; cook.t = 0.0; return
	_eat()
func _eat() -> void:
	var e: Dictionary = cook.e; var n: int = cook.n; cook = {}; _food.visible = false; var h: float = [25.0, 45.0, 999.0][0 if n < 2 else 1 if n < 4 else 2]; var hrs: float = [2.0, 6.0, 12.0][0 if n < 2 else 1 if n < 4 else 2]; game.health = minf(game.shops.max_hp, game.health + h)
	rec()["meal"] = [e.t, game.clock + hrs]; Sfx.play("win" if n >= 4 else "coin", .6); if n >= 4: rec()["chef"] = int(rec().get("chef", 0)) + 1
	game.hud.toast("%s %d시간 동안 %s" % ["완벽하게 구웠어요!" if n >= 4 else "맛있게 먹었어요." if n >= 2 else "좀 탔지만 먹었어요.", int(hrs), "덜 다치고 체력이 끝까지 차요" if e.t == "meat" else "체력이 끝까지 저절로 차요"]); _ask = 1.6; game.save()

# ---------- 자기와 밤손님 ----------
func _sleep() -> void:
	var nt := night(); var day := int((game.clock + 6.0) / 24.0); var wake := 6.5 if nt else 20.0; var ev := ""
	if nt and World.district(game.px, game.pz) == "wild" and int(rec().get("guest", -1)) != day and randf() < .6: ev = who()
	if ev != "": rec()["guest"] = day; wake = fposmod(randf_range(24.6, 27.0), 24.0)
	if ev != "" and (game.hour < 5 and game.hour > wake - .3): wake = fposmod(game.hour + .8, 24)
	game.clock += fposmod(wake - game.hour, 24.0); game.hour = wake; game.health = game.shops.max_hp; if ev == "": game.weather.next()
	stand(); game.hud.fade = 2.4; game.snap_eye = true; game._set_env()
	if ev == "": game.hud.toast("해가 뜰 때까지 잤어요. 저장했어요" if nt else "모닥불 옆에서 밤을 맞았어요. 저장했어요"); game.save(); return
	start(ev)
func who() -> String: ## 오늘 밤 찾아올 손님
	var l := ["wolves", "friend"]; if _raw("meat").size() + _raw("fish").size() > 0: l.append("bear")
	if game.cash > 60 or _raw("pelt").size() > 0: l.append("thief")
	return l.pick_random()
func _ring_spot(r: float, a0 := INF) -> Vector2:
	var c := Vector2(game.px, game.pz); for q in 24: var a := (randf() * TAU if a0 == INF else a0 + randf_range(-.5, .5)) + q * .3; var v := c + Vector2.from_angle(a) * r; if World.land(v.x, v.y) > 1.0 and City.hits(v.x, v.y, .8, World.land(v.x, v.y) + .7).is_empty() and not City.solid_at(v.x, v.y, World.land(v.x, v.y) + .8, false): return v
	return Vector2.INF
func start(k: String) -> void:
	var r := RandomNumberGenerator.new(); r.randomize(); guest = {k = k, t = 0.0}
	match k:
		"wolves":
			var h := {c = Vector2(game.px, game.pz), a = 0.0, w = 26.0, d = 26.0, l = [], pen = false}; var a := randf() * TAU
			for q in 3: var v := _ring_spot(24, a + q * 1.1); if v != Vector2.INF: var b: Animals.Beast = game.animals.make(Animals.WOLF, v.x, v.y, r); b.herd = h; h.l.append(b)
			if h.l.is_empty(): guest = {}; return
			game.animals.herds[Vector2i(at if node else Vector2(game.px, game.pz)) + Vector2i(80000, 0)] = h; guest.l = h.l; for b in h.l: game.hunt._mode(b, "stalk"); b.t = randf_range(5, 8)
			game.hud.toast("늑대 울음에 잠이 깼어요. 불가를 떠나지 마세요")
		"bear":
			var v := _ring_spot(22); if v == Vector2.INF: guest = {}; return
			var b: Animals.Beast = game.animals.make(Animals.BEAR, v.x, v.y, r); b.herd = {}; b.st = "hunt"; b.mode = "beg"; b.t = 30.0; guest.b = b; Sfx.at("growl", Vector3(v.x, b.y + 1, v.y), .8, .85, 14); game.hud.toast("곰이 고기 냄새를 맡고 왔어요. 가만히 있으면 먹을 것만 가져가요")
		"thief":
			var v := _ring_spot(4.5); if v == Vector2.INF: guest = {}; return
			var p := _visitor(v); p.top = Color("#26282c"); p.hat = "beanie"; p.hatc = Color("#1c1d20"); p.carry = "tote"; guest.p = p; var l := _raw("pelt"); l.sort_custom(func(a, b): return game.hunt.price(a) > game.hunt.price(b))
			if l.size(): guest.e = l[0]; game.hunt.bag().erase(l[0]); game.hud.toast("도둑이에요! %s을 들고 달아나요" % game.hunt.named(l[0]))
			else: guest.cash = clampi(game.cash / 8, 40, 400); game.cash -= guest.cash; game.hud.toast("도둑이에요! 돈 $%s을 들고 달아나요" % game.hud.won(guest.cash))
			game.law.say(p, "이런, 깼네!"); Sfx.play("cloth", .8)
		"friend":
			var v := _ring_spot(20); if v == Vector2.INF: guest = {}; return
			var p := _visitor(v); p.top = Color(["#6a4a34", "#4a5a3a", "#5a3a3a"].pick_random()); p.jacket = true; p.inner = Color("#cfc4a8"); p.kit = true; p.kitc = Color("#5a4a30"); guest.p = p; guest.f = _near_fire(); game.hud.toast("누가 불빛을 보고 걸어와요"); game.law.say(p, "불 좀 같이 쬐어도 될까요?"); p.say_t = 5
func _near_fire() -> Vector2:
	var best := Vector2(game.px, game.pz); var bd := 1e9; for f in game.outdoors.fires: var d: float = f[0].distance_to(Vector2(game.px, game.pz)); if f[3] and d < bd: bd = d; best = f[0]
	return best
func _visitor(v: Vector2) -> People.Person: var p: People.Person = game.street.person(v, 0.0); p.duty = {k = "camp", fix = true, sat = false}; p.walk = 1.4; return p
## 손님을 움직인다(street.gd drive에서)
func drive(p: People.Person, dt: float) -> bool:
	var me := Vector2(game.px, game.pz); var v := Vector2(p.x, p.z)
	if guest.get("p") != p: # 볼일을 마치고 걸어 나간다
		p.sit = 0; p.act = {}; var u := (v - me).normalized(); if p.duty.get("sat", false): p.duty.sat = false; _stool[1].visible = false
		p.speed = 1.5; People.pace(p, 1.5, dt); p.yaw = lerp_angle(p.yaw, atan2(u.x, u.y), minf(1, 4 * dt)); game.people.move(p, sin(p.yaw), cos(p.yaw), 1.5, dt); if v.distance_to(me) > 55: p.gone = true
		return true
	if guest.k == "thief":
		var u := (v - me).normalized(); if guest.t < .35: p.speed = 0; return true
		var sp := 5.15 if guest.t < 14 else 4.5; p.yaw = lerp_angle(p.yaw, atan2(u.x, u.y) + sin(guest.t * .7) * .4, minf(1, 6 * dt)); p.speed = sp; People.pace(p, sp, dt); var o := v; game.people.move(p, sin(p.yaw), cos(p.yaw), sp, dt); if Vector2(p.x, p.z).distance_to(o) < sp * dt * .4: p.yaw += dt * 5
		return true
	var f: Vector2 = guest.f; var s: Vector2 = f + (guest.get("sd", (v - f).normalized())) * 1.6
	if not p.duty.sat:
		if not guest.has("sd"): guest.sd = (v - f).normalized() if (v - f).normalized().dot((me - f).normalized()) < .5 else (v - f).normalized().rotated(1.6); return true
		var u := s - v; var l := u.length(); var sp := 1.45; p.speed = sp; People.pace(p, sp, dt); p.yaw = lerp_angle(p.yaw, atan2(u.x, u.y), minf(1, 6 * dt)); game.people.move(p, u.x / maxf(l, .01), u.y / maxf(l, .01), minf(sp, l / maxf(dt, .001)), dt); guest.w = guest.get("w", 0.0) + dt
		if l < .25 or guest.w > 26: p.duty.sat = true; p.x = s.x; p.z = s.y; _stool[1].visible = true; _stool[1].position = Vector3(s.x, City.ground(s.x, s.y), s.y); game.law.say(p, "고마워요. 밤공기가 차네요"); p.say_t = 4
		return true
	p.speed = 0; p.x = s.x; p.z = s.y; p.y = City.ground(s.x, s.y); p.sit = .40; p.yaw = atan2(f.x - s.x, f.y - s.y); warm(p, dt); return true
## 불가에 앉아 손을 쬐는 자세
func warm(p: People.Person, dt: float) -> void:
	var t: float = Time.get_ticks_msec() * .001 + p.seed * 20; var up := smoothstep(-.2, .4, sin(t * .35)); var a := {look = Vector2(sin(t * .23) * .3, .16), lean = .22 + .02 * sin(t * 1.3), r = Vector3(-.14, .78 + .16 * up, .34 + .16 * up), l = Vector3(.14, .78 + .16 * up, .34 + .16 * up), pr = Vector3(-.6, -.6, -.2), pl = Vector3(.6, -.6, -.2), fist = .2}
	if p == game.me and cook.size(): a.r = Vector3(-.10, .92, .55); a.l = Vector3(.16, .74, .36); a.fist = .8
	Street.ease_(p, a, dt, 5.0)
func _chat() -> void:
	var p: People.Person = guest.p; guest.told = true; var o := []; var fd := _raw("meat") + _raw("fish"); if fd.size(): o.append(["먹을 것 나누기", _share.bind(p, fd[0])])
	o.append(["숲 이야기 듣기", _tell.bind(p, false)]); o.append(["조용히 불만 쬐기", func(): game.law.say(p, "그래요. 불이 참 좋네요"); guest.end = 14.0]); Sfx.voice("talk", p.fem, Vector3(p.x, p.y + 1.2, p.z), .7); game.story.put_ask("나그네", "낡은 옷을 입은 사람이 불 건너편에 앉아 있어요", o, Color("#ff9a45"))
func _share(p: People.Person, e: Dictionary) -> void:
	game.hunt.bag().erase(e); game.folk.feel(p, 3, "gift"); var u := randf()
	if u < .45: var n := randi_range(60, 160); game.cash += n; Sfx.play("coin"); game.hud.toast("나그네가 고맙다며 $%d을 쥐여 줬어요" % n)
	elif u < .75: rec()["bait2"] = int(rec().get("bait2", 0)) + 10; rec()["bait"] = 2; Sfx.play("coin"); game.hud.toast("나그네가 살아 있는 미끼 10개를 줬어요")
	else: rec()["scent"] = maxf(game.clock, float(rec().get("scent", 0.0))) + 24.0; Sfx.play("coin"); game.hud.toast("나그네가 냄새 지우는 풀가루를 발라 줬어요. 하루 동안 가요")
	_tell(p, true)
func _tell(p: People.Person, warm_: bool) -> void:
	var l := range(Hunt.LEG.size()).filter(func(i): return not rec().has("legr%d" % i) and not rec().has("leg%d" % i)); var s: String = TALE.pick_random(); guest.end = 16.0
	if l.size() and (warm_ or randf() < .5): var i: int = l.pick_random(); rec()["legr%d" % i] = 1; s = "%s 이야기 들어 봤어요? %s. 지도에 표시해 줄게요" % [Hunt.LEG[i][0], game.hunt.when(i)]
	game.law.say(p, s); p.say_t = 9.0; Sfx.voice("talk", p.fem, Vector3(p.x, p.y + 1.2, p.z), .7); game.save()
## 먹을 것을 찾아온 곰(hunt.gd mind에서): 불가를 어슬렁거리다가 자루를 물고 간다
func beg(b: Animals.Beast, dt: float, me: Vector2) -> float:
	var l := b.d; if game.me.speed > 2.6 and l < 16 or l < 2.6 or b.hurt > 0: game.hunt._mode(b, "charge"); guest.angry = true; return 0.0
	var c: Vector2 = guest.get("f", _near_fire()) if guest.get("b") == b else me; var to := c + (Vector2(b.x, b.z) - c).normalized() * 3.4 - Vector2(b.x, b.z); b.yaw = rotate_toward(b.yaw, atan2(to.x, to.y), dt * 1.6)
	if to.length() > 1.0 and b.t > 9: return 1.1
	if b.t > 9: b.t = 9.0
	if b.t < 1.0:
		var fd := (_raw("meat") + _raw("fish")).slice(0, 4); for e in fd: game.hunt.bag().erase(e)
		game.hud.toast("곰이 먹을 것 %d개를 물고 갔어요" % fd.size() if fd.size() else "곰이 킁킁대다 돌아갔어요"); game.hunt._leave(b, me); b.sp = 1.0
	b.graze = move_toward(b.graze, 1.0, dt); return 0.0
func _over(s := "") -> void: guest = {}; if s != "": game.hud.toast(s)

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	if _first: _first = false; var c = rec().get("camp"); if c is Array and c.size() == 3 and node == null: _build(Vector2(float(c[0]), float(c[1])), float(c[2]))
	var me: People.Person = game.me; var v := Vector2(game.px, game.pz); _still = _still + dt if me.speed < .1 and game.hud.stick.length() < .1 else 0.0; _st -= dt; if _st <= 0: _st = .4; _seek()
	var bf := []; var bd := 42.0; for f in game.outdoors.fires: if f[3]: var d: float = f[0].distance_to(v); if d < bd: bd = d; bf = f
	Sfx.campfire(bf[1][0] if bf.size() else Vector3.ZERO, bf.size() > 0 and not me.inside)
	if node and not sat and not game.car and not me.inside and at.distance_to(v) < 7: # 텐트는 통과하지 못한다
		var u := Vector2(sin(yaw), cos(yaw)); var q := v - (at + u * 3.2); var a := q.dot(u); var s := q.dot(Vector2(u.y, -u.x)); var ds := (1.35 - absf(s)) * (1 if s >= 0 else -1); var da := (1.7 - absf(a)) * (1 if a >= 0 else -1)
		if absf(a) < 1.7 and absf(s) < 1.35: if absf(ds) < absf(da): da = 0.0
		if absf(a) < 1.7 and absf(s) < 1.35: if da != 0.0: ds = 0.0
		if absf(a) < 1.7 and absf(s) < 1.35: me.x += u.y * ds + u.x * da; me.z += u.y * da - u.x * ds
	if sat: _sitting(dt, me)
	_guests(dt, v)
func _sitting(dt: float, me: People.Person) -> void:
	if me.down > 0 or game.stars > 0 or game.car or game.state != "play" or game.hud.stick.length() > .45 and cook.is_empty() and _ask < .3: stand(); return
	me.x = seat.p.x; me.z = seat.p.y; me.y = seat.y; me.yaw = seat.yaw; me.speed = 0; me.sit = .40; game.px = me.x; game.pz = me.z; warm(me, dt)
	if _ask > 0: _ask -= dt; if _ask <= 0 and cook.is_empty() and not game.story.held() and guest.is_empty(): _menu(); return
	if cook.size():
		cook.t += dt; cook.said = cook.get("said", 0.0) - dt; cook.col = minf(1, cook.col + dt / COOK * .5); var f: Vector2 = seat.f; var y := City.ground(f.x, f.y); var u := Vector2(cos(seat.yaw), -sin(seat.yaw)); var L := 1.0 if cook.e.t != "fish" else minf(Fish.size(cook.e.k, cook.e.kg), .8)
		_food.transform = Transform3D((Basis(Vector3.UP, atan2(u.x, u.y)) * Basis(Vector3.BACK, PI * cook.side + sin(cook.t * 2) * .08)).scaled(Vector3.ONE * L), Vector3(f.x, y + .92, f.y)); var m: Material = _food.mesh.surface_get_material(0); if m is StandardMaterial3D: m.albedo_color = Color.WHITE.lerp(Color(.30, .17, .10), clampf(cook.col * .75 + maxf(0, cook.t / COOK - .85) * 1.2, 0, 1))
		if fmod(cook.t, .5) < dt: game.puff(Vector3(f.x, y + 1.0, f.y), Vector3(randf() - .5, 1.2, randf() - .5) * .5, .16, .5, 1.1, Color(.7, .7, .7, .22))
		if cook.t > COOK: _flip()
	elif guest.is_empty() and game.hour > 19 and _raws_ok(): # 불가에 앉아 있으면 나그네가 올 때가 있다
		_warm += dt; if _warm > 14: _warm = -200.0; var day := int((game.clock + 6.0) / 24.0); if int(rec().get("guest", -1)) != day and randf() < .7: rec()["guest"] = day; start("friend")
func _raws_ok() -> bool: return World.district(game.px, game.pz) == "wild"
func _guests(dt: float, v: Vector2) -> void:
	if guest.is_empty(): return
	guest.t += dt; if game.state != "play": _clear(); return
	match guest.k:
		"wolves":
			var l: Array = guest.l.filter(func(b): return not b.dead and not b.gone and b.st == "hunt"); if l.is_empty() and guest.t > 2: _over("늑대들이 물러갔어요. 다시 자도 돼요"); game.save()
		"bear": if guest.b.dead or guest.b.gone or guest.b.st == "run" or guest.t > 60: _over(); game.save()
		"thief":
			var p: People.Person = guest.p; var d := Vector2(p.x, p.z).distance_to(v)
			if d < 1.5 and guest.t > .6 and p.down <= 0 and me_fast(): var u := (Vector2(p.x, p.z) - v).normalized(); game.people.knock(p, u.x * 5, u.y * 5, .8); Sfx.play("hit")
			if p.down > 0 or p.ko or p.hands > 0 or p.gone and d < 60:
				if guest.has("e"): game.hunt.put(guest.e)
				game.cash += int(guest.get("cash", 0)); Sfx.play("win", .7); p.carry = ""; _over("도둑에게서 되찾았어요"); game.save()
			elif d > 70 or p.gone: p.gone = true; _over("도둑을 놓쳤어요"); game.save()
		"friend":
			if guest.p.gone or guest.p.down > 0 or guest.p.flee > 0: _stool[1].visible = false; guest = {}; return
			if guest.has("end"): guest["end"] -= dt
			if guest.get("end", 1.0) <= 0 or guest.t > 110 or v.distance_to(guest.f) > 40: game.law.say(guest.p, "잘 쉬었어요. 살펴 가요"); guest = {}
func me_fast() -> bool: return game.me.speed > 2.5 or game.me.at > 0
func _clear() -> void:
	if guest.has("p"): guest.p.gone = true
	_stool[1].visible = false; guest = {}; stand()

# ---------- 화면 ----------
func draw(h: Hud, s: Vector2) -> void:
	var m := meal(); if m != "" and not game.me.inside and h.line == "": var t := "든든함 %d시간" % ceili(float(rec().meal[1]) - game.clock); h._t(h.txt, Vector2(h.ins.x + 8, h.ins.y + 226), t, 16, Color("#ffc98a"))
	if cook.is_empty(): return
	var w := 340.0; var x := s.x / 2 - w / 2; var y := s.y - h.ins.w - 72; var k := clampf(cook.t / COOK, 0, 1); h._box(Rect2(x - 18, y - 42, w + 36, 84), Color(Hud.INK, .74), 16)
	h._t(h.txt, Vector2(s.x / 2, y - 14), cook.say if cook.get("said", 0.0) > 0 else ("노란 칸에서 뒤집으세요" if cook.side == 0 else "노란 칸에서 꺼내세요"), 20, Hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	h._box(Rect2(x, y, w, 20), Color(Hud.PAPER, .18), 8); h._box(Rect2(x + w * .42, y, w * .51, 20), Color("#c98a4a"), 6); h._box(Rect2(x + w * .60, y, w * .20, 20), Hud.SUNC, 6); h._box(Rect2(x + w * k - 3, y - 6, 6, 32), Hud.PAPER, 3)
