class_name Jobs
extends Node
## 부업: 배달, 길거리 레이스, 부두 싸움터, 현상금 사냥

static func r(i: float) -> float: return i * City.P - City.HALF
static func places() -> Array:
	return [
		{id = "deliver", k = "job", name = "번개배달", d = "음식을 흔들지 말고 다섯 집에 배달", at = Vector2(r(5) + 10.6, r(4) + 30)},
		{id = "race0", k = "job", name = "도심 레이스", d = "상대 세 명, 짧은 코스", at = Vector2(r(2) + 60, r(2) + 10.6)},
		{id = "race1", k = "job", name = "메이플 힐 레이스", d = "상대 세 명, 꺾는 길이 많은 코스", at = Vector2(r(1) + 60, r(0) + 10.6)},
		{id = "race2", k = "job", name = "해안 레이스", d = "상대 세 명, 도시 한 바퀴", at = Vector2(r(0) + 10.6, r(3) + 30)},
		{id = "arena", k = "job", name = "부두 싸움터", d = "끝없이 몰려오는 상대", at = Vector2(r(7) + 30, r(7) + 10.6)},
		{id = "bounty", k = "job", name = "현상금 게시판", d = "숨어 있는 무리를 찾아 쓰러뜨리기", at = Vector2(r(3) + 10.6, r(4) + 52)},
		{id = "race3", k = "job", name = "세 섬 레이스", d = "상대 세 명, 다리 셋을 건너는 긴 코스", at = Vector2(r(2) + 60, r(-4) + 10.6)},
		{id = "race4", k = "job", name = "스카이라인 레이스", d = "상대 세 명, 고층 건물 사이", at = Vector2(r(14) + 60, r(-2) + 10.6)},
		{id = "race5", k = "job", name = "오크리지 레이스", d = "상대 세 명, 주택가 골목", at = Vector2(r(-10) + 60, r(-6) + 10.6)},
		{id = "haul", k = "job", name = "루프 택배", d = "트럭으로 다른 섬 세 곳에 배달. 고속도로가 빨라요", at = Vector2(r(-5) + 30, r(8) + 10.6)},
		{id = "haul2", k = "job", name = "공항 화물", d = "트럭으로 다른 섬 세 곳에 배달. 고속도로가 빨라요", at = Vector2(r(12) + 30, r(8) + 10.6)},
	]
const TRACKS := {
	race0 = {pay = 500, nodes = [Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 5), Vector2i(2, 5), Vector2i(2, 7), Vector2i(5, 7)]},
	race1 = {pay = 700, nodes = [Vector2i(1, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(7, 1), Vector2i(7, 3), Vector2i(5, 3), Vector2i(5, 2), Vector2i(1, 2), Vector2i(1, 0)]},
	race2 = {pay = 1000, nodes = [Vector2i(0, 3), Vector2i(0, 0), Vector2i(8, 0), Vector2i(8, 8), Vector2i(0, 8), Vector2i(0, 4)]},
	race3 = {pay = 2200, nodes = [Vector2i(2, -4), Vector2i(2, 2), Vector2i(-4, 2), Vector2i(-4, 6), Vector2i(2, 6), Vector2i(2, 4), Vector2i(12, 4)]},
	race4 = {pay = 1300, nodes = [Vector2i(14, -2), Vector2i(17, -2), Vector2i(17, 2), Vector2i(14, 2), Vector2i(14, 5), Vector2i(18, 5), Vector2i(18, -2)]},
	race5 = {pay = 1300, nodes = [Vector2i(-10, -6), Vector2i(-6, -6), Vector2i(-6, -9), Vector2i(-9, -9), Vector2i(-9, -7), Vector2i(-5, -7), Vector2i(-5, -4)]},
}
const RIVALS := [["까치", "#e5b32b"], ["번개", "#1f7a8c"], ["밤톨", "#5b3b8c"]]

var game; var id := ""; var rec := {}
var foes := []; var racers: Array[Cars.Car] = []; var mine: Cars.Car = null; var count := 0.0; var t := 0.0; var step := 0; var food := 100.0; var earned := 0; var wave := 0; var rest := 0.0; var full := 1.0; var center := Vector2.ZERO; var house = null

func setup(g) -> void: game = g
func on() -> bool: return id != ""
func say(s: String) -> void: game.hud.toast(s)

func start(p: Dictionary) -> void:
	if on(): return
	if game.active >= 0: say("미션을 하는 중에는 부업을 할 수 없어요"); return
	id = p.id; game.job = {ext = true}; game.target = null; game.timer = -1; t = 0; step = 0; house = null; earned = 0; wave = 0; foes = []; racers = []; mine = null; game.hud.title(p.name); game.hud._sub = p.d; Sfx.play("star")
	match id:
		"deliver": food = 100; mine = _loan(p, "hatch", "#1f6f63"); _next_house()
		"haul", "haul2": food = 100; mine = _loan(p, "truck", "#c96a2c"); _next_haul()
		"arena": center = p.at; rest = 3; game.hud.objective = "곧 시작해요"
		"bounty": _hideout()
		_: _grid(p)

func _loan(p: Dictionary, ty: String, col: String) -> Cars.Car:
	game.shops.clear_curb(p); var q: Array = game.shops.curb(p); var c: Cars.Car = game.cars.make(ty, q[0].x, q[0].y, q[1], "park", col); c.mission = true; return c

func stop(why := "") -> void:
	if not on(): return
	id = ""; game.job = {}; game.target = null; game.timer = -1; game.hud.objective = ""; game.gps = PackedVector2Array()
	for f in foes: if not f.ko: f.gone = true
	for c in racers: if c != game.car: c.mission = false; c.mode = "traffic"; game.cars.join_lane(c)
	if mine: mine.mission = false
	mine = null; foes = []; racers = []
	if why != "": say(why)
	game._spawn_npc(); game.save()

func win(s: String, pay: int) -> void: game.cash += pay; game.hud.passed(s, pay); game.hud._title = "성공"; Sfx.play("win"); stop()
func best(k: String, v: float, low := false) -> bool:
	if rec.has(k) and (v >= rec[k] if low else v <= rec[k]): return false
	rec[k] = v; return true
func bump(v: float) -> void: if id in ["deliver", "haul", "haul2"] and game.car == mine and v > 5: food = maxf(0, food - v * (1.3 if id == "deliver" else .6)); say(("음식이 흔들렸어요! 상태 %d%%" if id == "deliver" else "짐이 부딪쳤어요! 상태 %d%%") % int(food))

# ---------- 배달 ----------
func _next_house() -> void:
	for _q in 60:
		var a := Vector2i(World.idx(game.px) + randi_range(-4, 4), World.idx(game.pz) + randi_range(-4, 4)); var v := Vector2(r(a.x) + 5.5, r(a.y) + randf_range(26, 58)); var d := v.distance_to(Vector2(game.px, game.pz))
		if not World.edge_ok(a.x, a.y, 1) or d < 140 or d > 380: continue
		game.target = v; full = 16 + d / 9.5; game.timer = full; game.gps_t = 0; return

func _deliver() -> void:
	if mine.dead: stop("배달차가 부서졌어요"); return
	if game.car != mine: game.hud.objective = "배달차에 타세요"; house = game.target if house == null else house; game.target = Vector2(mine.x, mine.z); return
	if house != null: game.target = house; house = null; game.gps_t = 0
	game.hud.objective = "배달 %d/5  ·  음식 상태 %d%%" % [step + 1, int(food)]
	if Vector2(game.px, game.pz).distance_to(game.target) < 6 and absf(mine.speed()) < 4:
		var hot: bool = game.timer > full * .4; var pay := int((60 + step * 25) * (.4 + food / 100 * .6) * (1.4 if hot else 1.0)); earned += pay; game.cash += pay; Sfx.play("coin"); step += 1; food = minf(100, food + 15)
		if step >= 5: var b := best("deliver", earned); win("배달 다섯 건, 모두 $%s%s" % [game.hud.won(earned), "  새 기록!" if b else ""], 250); return
		say("%s+$%s" % ["따끈할 때 도착!  " if hot else "배달 완료  ", game.hud.won(pay)]); _next_house()

# ---------- 다른 섬으로 가는 택배 ----------
func _next_haul() -> void:
	var here := World.region(clampi(World.idx(mine.x), World.B0, World.B1), clampi(World.idx(mine.z), World.B0, World.B1))
	for _q in 200:
		var a := Vector2i(randi_range(-11, 18), randi_range(-11, 18)); var g := World.region(a.x, a.y)
		if g < 0 or g == here or not World.edge_ok(a.x, a.y, 1) or World.district(a.x, a.y) in ["yard", "park"]: continue
		var v := Vector2(r(a.x) + 5.5, r(a.y) + 42); var p := World.route(mine.x, mine.z, v.x, v.y, true, mine.y); var L := 0.0; for i in p.size() - 1: L += p[i].distance_to(p[i + 1])
		if L < 800 or L > 2600: continue
		game.target = v; full = 25 + L / 13.5; game.timer = full; far = L; game.gps_t = 0; return
	stop("지금은 맡길 짐이 없어요")

var far := 0.0
func _haul() -> void:
	if mine.dead: stop("트럭이 부서졌어요"); return
	if game.car != mine: game.hud.objective = "트럭에 타세요"; house = game.target if house == null else house; game.target = Vector2(mine.x, mine.z); return
	if house != null: game.target = house; house = null; game.gps_t = 0
	game.hud.objective = "%s까지 배달 %d/3  ·  짐 상태 %d%%" % [World.place_name(game.target.x + 6, game.target.y), step + 1, int(food)]
	if Vector2(game.px, game.pz).distance_to(game.target) < 8 and absf(mine.speed()) < 4:
		var pay := int(far * .28 * (.4 + food / 100 * .6)); earned += pay; game.cash += pay; Sfx.play("coin"); step += 1
		if step >= 3: var b := best(id, earned); win("택배 세 건, 모두 $%s%s" % [game.hud.won(earned), "  새 기록!" if b else ""], 600); return
		say("배달 완료  +$%s" % game.hud.won(pay)); _next_haul()

# ---------- 레이스 ----------
func _pt(v: Vector2i) -> Vector2: return Vector2(City.road(v.x), City.road(v.y))
func _grid(_p: Dictionary) -> void:
	var n: Array = TRACKS[id].nodes; var a := _pt(n[0]); var d := (_pt(n[1]) - a).normalized(); var s := Vector2(-d.y, d.x); var yaw := atan2(d.x, d.y); var cs: Cars = game.cars
	for c in cs.list:
		var q := Vector2(c.x, c.z) - a
		if absf(q.dot(s)) < 9 and q.dot(d) > 0 and q.dot(d) < 75: c.gone = true
	cs.list = cs.list.filter(func(c): return not c.gone)
	var i: int = game.shops.last_car; var own: bool = i >= 0 and i < game.shops.garage.size(); var g: Dictionary = game.shops.garage[i] if own else {t = "sport", col = "#c9302c"}
	if own: var o = game.shops.out_car(i); if o: o.gone = true; cs.list.erase(o)
	for k in 4:
		var q := a + d * (46.0 - (k / 2) * 9) + s * (3.2 if k % 2 else -3.2); var c: Cars.Car
		if k == 3:
			c = cs.make(g.t, q.x, q.y, yaw, "park", g.col); mine = c
			if own: c.spec = game.shops.spec_of(g); c.hp = c.spec.hp; c.own = i
		else: c = cs.make("sport", q.x, q.y, yaw, "race", RIVALS[k][1]); c.skill = .86 + k * .04 + .03 * minf(5, rec.get(id + "_wins", 0)); racers.append(c)
		c.mission = true; c.cp = 1; c.driver = true
	mine.mode = "player"; game.car = mine; game.me.hidden = true; game.cam_yaw = yaw; game.cam_pitch = .17; game.cam_dist = 7; count = 3.6; _mark()

func _mark() -> void: var n: Array = TRACKS[id].nodes; game.target = _pt(n[mini(mine.cp, n.size() - 1)]); game.gps_t = 0
func _along(c: Cars.Car) -> float: var n: Array = TRACKS[id].nodes; return c.cp * 10000 - Vector2(c.x, c.z).distance_to(_pt(n[mini(c.cp, n.size() - 1)])) + (1e6 - c.place * 1000 if c.place else 0.0)

func _race(dt: float) -> void:
	var n: Array = TRACKS[id].nodes
	if count > 0:
		var was := ceili(count - .6); count -= dt; var now := ceili(count - .6)
		if now != was and now >= 0: game.hud._title = str(now) if now > 0 else "출발!"; game.hud._sub = ""; game.hud._title_t = 1.0; game.hud._title_c = Hud.SUNC; Sfx.play("coin" if now > 0 else "star")
		for c in racers + [mine]: c.vx = 0; c.vz = 0; c.thr = 0
		if count > .6: return
		count = 0
	t += dt
	if game.car != mine or mine.dead: stop("차에서 내려서 탈락했어요" if not mine.dead else "차가 부서졌어요"); return
	var done := 0
	for c in racers:
		if c.place: done += 1; continue
		if Vector2(c.x, c.z).distance_to(_pt(n[c.cp])) < 13: c.cp += 1; if c.cp >= n.size(): done += 1; c.place = done; c.mode = "traffic"; game.cars.join_lane(c)
	if Vector2(mine.x, mine.z).distance_to(_pt(n[mine.cp])) < 15:
		mine.cp += 1; Sfx.play("coin")
		if mine.cp >= n.size(): _finish(done + 1); return
		_mark()
	var pos := 1; for c in racers: if _along(c) > _along(mine): pos += 1
	game.hud.objective = "%d위 / 4   ·   %d/%d   ·   %.1f초" % [pos, mine.cp, n.size() - 1, t]
	if done == 3 and t > 400: stop("너무 늦었어요")

func _finish(pos: int) -> void:
	var b := best(id, snappedf(t, .1), true); var pay := int(TRACKS[id].pay * [1.0, .5, .25, 0.0][pos - 1])
	if pos == 1: rec[id + "_wins"] = rec.get(id + "_wins", 0) + 1
	var c := mine; win("%d위  %.1f초%s" % [pos, t, "  새 기록!" if b else ""], pay); game.hud._title = "우승!" if pos == 1 else "%d위" % pos; c.mode = "player"

## 상대 레이서 운전
func drive(c: Cars.Car, dt: float) -> void:
	if count > 0 or not on(): c.thr = 0; c.brake = 1; return
	var n: Array = TRACKS[id].nodes; var g := _pt(n[c.cp]); var me := Vector2(c.x, c.z); var from := _pt(n[c.cp - 1]); var d := (g - from).normalized(); var s := Vector2(-d.y, d.x); var left := me.distance_to(g); var v := c.speed(); var lane := 2.6 + (racers.find(c) - 1) * 1.6
	var tg := from + d * minf((me - from).dot(d) + 9 + absf(v) * .5, from.distance_to(g)) + s * lane
	if left < 16 and c.cp + 1 < n.size(): tg = g + (_pt(n[c.cp + 1]) - g).normalized() * 16
	if absf((me - from).dot(s)) > 9: # 도로에서 밀려났으면 돌아온다
		var e := City.edge_at(c.x, c.z); tg = Vector2(e.x, e.z) + d * 6
	for o in game.cars.list: # 앞차 비켜 가기
		if o == c: continue
		var q := Vector2(o.x, o.z) - me; var a := q.dot(d); var side := q.dot(s)
		if a > 2 and a < 9 + absf(v) * .8 and absf(side) < 2.6 and o.speed() * o.fwd().dot(d) < v - 2: tg += s * (-3.6 if (me - from).dot(s) + side > 0 else 3.6); break
	var turn := c.cp + 1 < n.size() and absf(d.dot((_pt(n[c.cp + 1]) - g).normalized())) < .5
	var gap := (_along(c) - _along(mine)) if c.cp == mine.cp else (120.0 if c.cp > mine.cp else -120.0)
	var want := 33.0 * c.skill - clampf(gap * .05, -6, 5); var an: float = game.cars._aim(c, tg)
	if turn and left < 20 + v * 1.4: want = minf(want, maxf(13.0, left * .55))
	if absf(an) > .5: want = minf(want, 11)
	c.st = clampf(an * 2.2, -1, 1); game.cars._throttle(c, want, v, dt)

# ---------- 싸움터 ----------
func _arena(dt: float) -> void:
	if Vector2(game.px, game.pz).distance_to(center) > 50: stop("싸움터를 떠났어요. %d단계까지 버텼어요" % maxi(0, wave - 1)); return
	if rest > 0:
		rest -= dt; game.hud.objective = "%d단계까지 %d초" % [wave + 1, ceili(rest)]
		if rest <= 0:
			wave += 1; var ws := ["fist"] if wave < 3 else ["fist", "bat"] if wave < 5 else ["bat", "fist", "pistol"]; var o := {w = ws, hp = 40.0 + wave * 5, skill = .85 + wave * .07, r = 9.0}
			if wave % 5 == 0: o.boss = 200.0 + wave * 20
			foes = game.fight.spawn(center + Vector2(0, 1), mini(9, 2 + wave), o); game.hud.title("%d단계" % wave); game.hud._sub = "두목이 나타났어요" if o.has("boss") else ""
		return
	var n := foes.filter(func(f): return not f.ko).size(); game.hud.objective = "%d단계   ·   남은 상대 %d명" % [wave, n]
	if n == 0:
		var pay := 60 * wave; earned += pay; game.cash += pay; game.health = minf(game.shops.max_hp, game.health + 30); rest = 6; Sfx.play("win", .7); say("%d단계 통과  +$%s%s" % [wave, game.hud.won(pay), "  새 기록!" if best("arena", wave) else ""]); game.save()

# ---------- 현상금 ----------
func _hideout() -> void:
	for _q in 60:
		var a := Vector2i(World.idx(game.px) + randi_range(-5, 5), World.idx(game.pz) + randi_range(-5, 5)); var v := Vector2(r(a.x) + 10.6, r(a.y) + randf_range(25, 60)); var d := v.distance_to(Vector2(game.px, game.pz))
		if World.region(a.x, a.y) < 0 or World.merged(a.x, a.y) >= 0 or not World.edge_ok(a.x, a.y, 1) or d < 160 or d > 420 or not City.hits(v.x, v.y, 1.0, .5).is_empty(): continue
		center = v; game.target = v; game.gps_t = 0; break

func _bounty() -> void:
	var lv: int = int(rec.get("bounty", 0)); var d := Vector2(game.px, game.pz).distance_to(center)
	if foes.is_empty():
		game.hud.objective = "%d번째 현상금: 숨은 곳으로 가세요" % (lv + 1)
		if d < 75:
			var ws := ["fist", "bat"] if lv < 2 else ["bat", "pistol", "fist"] if lv < 5 else ["pistol", "bat", "pistol"]
			foes = game.fight.spawn(center, mini(8, 3 + lv / 2), {w = ws, hp = 45.0 + lv * 4, skill = 1 + lv * .05, r = 4.0, boss = 130.0 + lv * 25, wait = true})
		return
	var n := foes.filter(func(f): return not f.ko).size(); game.hud.objective = "무리를 모두 쓰러뜨리세요  ·  남은 상대 %d명" % n
	if d > 160: stop("현상금 무리를 놓쳤어요")
	elif n == 0: rec.bounty = lv + 1; win("현상금 %d건 해결" % (lv + 1), 400 + lv * 120)
	else: game.target = null if d < 32 else center

func tick(dt: float) -> void:
	match id:
		"": pass
		"deliver": _deliver()
		"haul", "haul2": _haul()
		"arena": _arena(dt)
		"bounty": _bounty()
		_: _race(dt)
