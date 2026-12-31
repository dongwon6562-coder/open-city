class_name Jobs
extends Node
## 부업: 배달, 길거리 레이스, 부두 싸움터, 현상금 사냥

static func places() -> Array:
	return Town.seat([
		{id = "deliver", k = "job", name = "번개배달", d = "음식을 흔들지 말고 다섯 집에 배달", near = Vector2(200, 320)},
		{id = "race0", k = "job", name = "도심 레이스", d = "상대 세 명, 짧은 코스", near = Vector2(140, 200)},
		{id = "race1", k = "job", name = "메이플 힐 레이스", d = "상대 세 명, 꺾는 길이 많은 코스", near = Vector2(20, -860), kinds = ["row"]},
		{id = "race2", k = "job", name = "해안 레이스", d = "상대 세 명, 바닷가 놀이공원 둘레", near = Vector2(60, 1130)},
		{id = "arena", k = "job", name = "부두 싸움터", d = "끝없이 몰려오는 상대", near = Vector2(640, 520), kinds = ["fact"]},
		{id = "bounty", k = "job", name = "현상금 게시판", d = "상대의 세기를 골라 숨은 무리를 쓰러뜨리기", near = Vector2(-190, 240)},
		{id = "race3", k = "job", name = "큰 다리 레이스", d = "상대 세 명, 다리 셋을 건너는 긴 코스", near = Vector2(-180, 60)},
		{id = "race4", k = "job", name = "린던 레이스", d = "상대 세 명, 길고 빠른 큰길", near = Vector2(760, -360)},
		{id = "race5", k = "job", name = "오크리지 레이스", d = "상대 세 명, 주택가 골목", near = Vector2(-1020, -880), kinds = ["sub"]},
		{id = "haul", k = "job", name = "루프 택배", d = "트럭으로 다른 섬 세 곳에 배달. 고속도로가 빨라요", near = Vector2(-860, 800), kinds = ["fact"]},
		{id = "haul2", k = "job", name = "공항 화물", d = "트럭으로 다른 섬 세 곳에 배달. 고속도로가 빨라요", near = Vector2(880, 640), kinds = ["fact"]},
		{id = "race6", k = "job", name = "블랙손 산길 레이스", d = "항구에서 산 위까지 오르는 굽잇길", near = Vector2(-3500, -6240), kinds = Shops.VILLAGE},
		{id = "race7", k = "job", name = "솔트 해안 레이스", d = "바다를 끼고 달리는 빠른 길", near = Vector2(4160, -200), kinds = Shops.VILLAGE},
		{id = "race8", k = "job", name = "레드록 레이스", d = "붉은 황무지에서 항구 도시 포트 그레이슨까지", near = Vector2(2820, -4940), kinds = Shops.VILLAGE},
		{id = "race9", k = "job", name = "서쪽 숲 흙길 레이스", d = "포장 안 된 숲길. SUV가 유리해요", near = Vector2(-3450, -2650), kinds = Shops.VILLAGE},
		{id = "race10", k = "job", name = "블랙손 산허리 랠리", d = "산비탈을 도는 흙길 한 바퀴. 둔덕에서 뛰어올라요", near = Vector2(-3851, -5896), kinds = Shops.VILLAGE},
		{id = "race11", k = "job", name = "레드록 랠리", d = "붉은 황무지를 도는 흙길. 뒤가 많이 흘러요", near = Vector2(2627, -5103), kinds = Shops.VILLAGE},
		{id = "race12", k = "job", name = "서쪽 숲 랠리", d = "짧고 굽이진 흙길 한 바퀴", near = Vector2(-3200, -265), kinds = Shops.VILLAGE},
	])
## 지나갈 곳들. 그 사이는 길 찾기가 진짜 도로로 잇는다
const TRACKS := {
	race0 = {rank = 1, pay = 500, via = [Vector2(140, 200), Vector2(260, -40), Vector2(20, -200), Vector2(-180, 60), Vector2(-60, 330), Vector2(180, 420)]},
	race1 = {rank = 1, pay = 600, via = [Vector2(20, -860), Vector2(260, -960), Vector2(120, -1180), Vector2(-160, -1060), Vector2(-240, -800), Vector2(20, -720)]},
	race2 = {rank = 2, pay = 1100, via = [Vector2(60, 1130), Vector2(-240, 1180), Vector2(60, 1230), Vector2(400, 1130), Vector2(560, 1220), Vector2(150, 1100)]},
	race3 = {rank = 4, pay = 5000, via = [Vector2(-180, 60), Vector2(-880, 60), Vector2(-960, -420), Vector2(-820, 180), Vector2(-200, 260), Vector2(300, 100), Vector2(760, 160)]},
	race4 = {rank = 3, pay = 2200, via = [Vector2(760, -360), Vector2(1050, -300), Vector2(1080, 60), Vector2(800, 180), Vector2(680, -120), Vector2(860, -560)]},
	race5 = {rank = 2, pay = 1000, via = [Vector2(-1020, -880), Vector2(-820, -960), Vector2(-900, -1200), Vector2(-1120, -1080), Vector2(-1160, -780), Vector2(-900, -700)]},
	race6 = {rank = 3, pay = 2600, via = [Vector2(-3150, -6400), Vector2(-2300, -5950), Vector2(-2000, -5300), Vector2(-1980, -4900)]},
	race7 = {rank = 3, pay = 2400, via = [Vector2(4180, -330), Vector2(4380, -1200), Vector2(3520, -2850)]},
	race8 = {rank = 4, pay = 5500, via = [Vector2(2780, -4960), Vector2(1750, -5730), Vector2(1240, -6450), Vector2(984, -6581)]},
	race9 = {rank = 2, pay = 1300, via = [Vector2(-3480, -2620), Vector2(-3350, -2220), Vector2(-3170, -1680), Vector2(-3642, -881)]},
	race10 = {rank = 3, pay = 2600, ring = 0}, race11 = {rank = 2, pay = 1300, ring = 1}, race12 = {rank = 1, pay = 700, ring = 2}, # 도로가 아니라 흙길 경주장을 돈다
}
const RIVALS := [["맥스", "#e5b32b"], ["대시", "#1f7a8c"], ["록시", "#5b3b8c"]]

var game; var id := ""; var rec := {}
var foes := []; var racers: Array[Cars.Car] = []; var mine: Cars.Car = null; var count := 0.0; var t := 0.0; var step := 0; var food := 100.0; var earned := 0; var wave := 0; var rest := 0.0; var full := 1.0; var center := Vector2.ZERO; var house = null; var target_y := -999.0
var line := PackedVector2Array(); var ls := PackedFloat32Array(); var cps := PackedFloat32Array() ## 레이스 길: 점, 거리, 통과할 곳의 거리

func setup(g) -> void: game = g
func fresh() -> void: for k in rec.keys(): if (k.begins_with("race") and not k.ends_with("_wins")) or k.begins_with("cam") or k.begins_with("haul"): rec.erase(k)
func on() -> bool: return id != ""
func say(s: String) -> void: game.hud.toast(s)

## 고르고 시작하는 일(레이스, 현상금)이면 고를 것들. 빈 목록이면 바로 시작한다
var pick := -2; var lvl := 1 ## 고른 차(-1 빌린 차, -2 마지막에 탄 차), 현상금의 세기
const MUD := 5.2 ## 흙길 굽이를 도는 빠르기
const REWARD := [0, 600, 1300, 3000, 7000]; const BAND := [0, 3, 4, 6, 7]; const CHIEF := [0.0, 0.0, 150.0, 280.0, 480.0]
func offers(p: Dictionary) -> Array:
	var o := []
	if p.id == "bounty":
		for n in range(1, 5): o.append({n = "%s %d명  %s" % [Rank.FOE[n].who, BAND[n], Rank.stars(n)], d = Rank.advice(game, n), p = -1, gain = REWARD[n], f = _pick.bind(p, -2, n)})
	elif TRACKS.has(p.id):
		var T: Dictionary = TRACKS[p.id]; var need := Rank.power(rival(T.rank)); var L := []
		for i in game.shops.garage.size(): if not Cars.TYPES[game.shops.garage[i].t].has("cls"): L.append(i)
		L.sort_custom(func(a, b): return Rank.power(game.shops.spec_of(game.shops.garage[a])) > Rank.power(game.shops.spec_of(game.shops.garage[b]))); L.append(-1)
		for i in L:
			var g: Dictionary = game.shops.garage[i] if i >= 0 else lent(); var w := Rank.power(game.shops.spec_of(g)); var gap := w - need
			o.append({n = "%s%s 타고 출발" % ["빌린 " if i < 0 else "내 ", Cars.TYPES[g.t].name], d = "차의 힘 %d, 상대 %d. %s" % [w, need, "흙길은 차보다 솜씨예요" if T.has("ring") else "내 차가 훨씬 빨라요" if gap > 12 else "이길 만해요" if gap > -6 else "운전을 아주 잘해야 이겨요" if gap > -16 else "이 차로는 이기기 어려워요"], p = -1, gain = T.pay, f = _pick.bind(p, i, 1)})
	return o
func _pick(p: Dictionary, car: int, n: int) -> void: pick = car; lvl = n; game.hud.close_shop(); start(p)
func dirt_of(k: String) -> bool: return TRACKS.get(k, {}).has("ring") or k == "race9"
func lent() -> Dictionary: return {t = "suv" if dirt_of(game.shops.cur.get("id", id)) else "sedan", col = "#c9302c", eng = 0, tire = 0, body = 0}
func rival(n: int) -> Dictionary: var R: Dictionary = Rank.RACER[n]; var d := dirt_of(game.shops.cur.get("id", id)); return game.shops.spec_of({t = R.dirt if d else R.car, eng = R.mud[0] if d else R.eng, tire = R.mud[0] if d else R.tire, body = 2})

func start(p: Dictionary) -> void:
	if on(): return
	if game.active >= 0: say("미션을 하는 중에는 부업을 할 수 없어요"); return
	if not game.job.is_empty(): say("지금 하는 일을 먼저 끝내세요"); return
	id = p.id; game.job = {ext = true}; game.target = null; game.timer = -1; t = 0; step = 0; house = null; earned = 0; wave = 0; foes = []; racers = []; mine = null; game.hud.title(p.name); game.hud._sub = p.d; Sfx.play("go")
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
		var g := World.spot(game.px, game.pz, 140, 380)
		if g.is_empty(): continue
		var v: Vector2 = g.p + g.n * (g.e.w - 1.6); var L := _len(World.route(game.px, game.pz, v.x, v.y, false, game.me.y))
		if L > 750: continue
		game.target = v; full = 19 + L / 11.0; game.timer = full; game.gps_t = 0; return

static func _len(p: PackedVector2Array) -> float:
	var L := 0.0; for i in p.size() - 1: L += p[i].distance_to(p[i + 1])
	return L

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
	var here := World.region(mine.x, mine.z)
	for _q in 60:
		var g := World.spot(mine.x, mine.z, 450, 2200)
		if g.is_empty() or World.region(g.p.x, g.p.y) == here: continue
		var v: Vector2 = g.p + g.n * (g.e.w - 1.8); var way := World.route(mine.x, mine.z, v.x, v.y, true, mine.y); var L := _len(way)
		if way.size() < 3: continue # 길을 못 찾은 곳
		if L < 800 or L > 3000: continue
		game.target = v; full = 35 + L / 11.5; game.timer = full; far = L; game.gps_t = 0; return
	stop("지금은 맡길 짐이 없어요")

var far := 0.0
func _haul() -> void:
	if mine.dead: stop("트럭이 부서졌어요"); return
	if game.car != mine: game.hud.objective = "트럭에 타세요"; house = game.target if house == null else house; game.target = Vector2(mine.x, mine.z); return
	if house != null: game.target = house; house = null; game.gps_t = 0
	game.hud.objective = "%s까지 배달 %d/3  ·  짐 상태 %d%%" % [World.place_name(game.target.x, game.target.y), step + 1, int(food)]
	if Vector2(game.px, game.pz).distance_to(game.target) < 8 and absf(mine.speed()) < 4:
		var pay := int(far * .42 * (.4 + food / 100 * .6)); earned += pay; game.cash += pay; Sfx.play("coin"); step += 1
		if step >= 3: var b := best(id, earned); win("택배 세 건, 모두 $%s%s" % [game.hud.won(earned), "  새 기록!" if b else ""], 600); return
		say("배달 완료  +$%s" % game.hud.won(pay)); _next_haul()

# ---------- 레이스 ----------
## 지나갈 곳들을 도로로 이어 레이스 길을 만든다
func dirt() -> bool: return TRACKS.get(id, {}).has("ring")
func ahead() -> PackedVector2Array: ## 다음 통과점까지의 길
	var o := PackedVector2Array(); if mine == null: return o
	var q := mine.s; var z := cps[mini(mine.cp, cps.size() - 1)]; while q < z: o.append(pt(q)); q += 8.0
	o.append(pt(z)); return o
static func course(k: String) -> PackedVector2Array:
	if TRACKS[k].has("ring"):
		var P: PackedVector2Array = World.rings[TRACKS[k].ring].p; var o := PackedVector2Array([P[0]]); var l := 8.0
		for i in P.size() - 1:
			var a := P[i]; var b := P[i + 1]; var L := a.distance_to(b); var at := l
			while at < L: o.append(a.lerp(b, at / L)); at += 8.0
			l = at - L
		return o
	var via: Array = TRACKS[k].via; var ns := []
	for v in via:
		var best := -1; var bd := 1e9
		for n in World.nodes.size():
			var d: float = World.nodes[n].distance_to(v); if d < bd and n not in ns and World.adj[n].filter(func(e): return World.edges[e].k in ["st", "main"]).size() > 2: bd = d; best = n
		ns.append(best)
	var raw := PackedVector2Array(); var prev := -1
	for i in ns.size() - 1:
		var q := World.trip(ns[i], ns[i + 1], prev)
		for j in q:
			var e: World.Edge = World.edges[j[0]]; var o := PackedVector2Array(); World._stretch(o, e, 0.0 if j[1] == e.b else e.len, e.len if j[1] == e.b else 0.0)
			if raw.is_empty(): raw.append(World.nodes[ns[0]])
			raw.append_array(o); prev = j[0]
	var out := PackedVector2Array([raw[0]]); var left := 8.0 # 8m마다 한 점
	for i in raw.size() - 1:
		var a := raw[i]; var b := raw[i + 1]; var L := a.distance_to(b); var at := left
		while at < L: out.append(a.lerp(b, at / L)); at += 8.0
		left = at - L
	for _k in 2: # 모퉁이를 부드럽게
		var c := out.duplicate(); for i in range(1, out.size() - 1): c[i] = (out[i - 1] + out[i] * 2 + out[i + 1]) / 4
		out = c
	return out

func pt(q: float) -> Vector2: var f := clampf(q / 8.0, 0, line.size() - 1.001); return line[int(f)].lerp(line[int(f) + 1], f - int(f))
func way(q: float) -> Vector2: return (pt(q + 4) - pt(q - 4)).normalized()
func _track(c: Cars.Car) -> void: # 레이스 길 위의 거리
	var v := Vector2(c.x, c.z); var b := c.s; var bd := 1e9; var q := c.s - 24
	while q < c.s + 48:
		var d := pt(q).distance_to(v); q += 4
		if d < bd: bd = d; b = q - 4
	c.s = clampf(b + (v - pt(b)).dot(way(b)), 0, (line.size() - 1) * 8.0)

func _grid(_p: Dictionary) -> void:
	line = course(id); cps = PackedFloat32Array([0]); var L := (line.size() - 1) * 8.0; var k0 := maxi(3, roundi((L - 50) / 190)); for q in k0: cps.append(50 + (L - 58) * (q + 1) / k0)
	var a := pt(0); var d := way(24); var s := Vector2(-d.y, d.x); var yaw := atan2(d.x, d.y); var cs: Cars = game.cars
	for c in cs.list:
		var q := Vector2(c.x, c.z) - a
		if absf(q.dot(s)) < 11 and q.dot(d) > -12 and q.dot(d) < 75: c.gone = true
	cs.list = cs.list.filter(func(c): return not c.gone)
	var i: int = game.shops.last_car if pick == -2 else pick; var own: bool = i >= 0 and i < game.shops.garage.size() and not Cars.TYPES[game.shops.garage[i].t].has("cls"); var g: Dictionary = game.shops.garage[i] if own else lent(); pick = -2
	var R: Dictionary = Rank.RACER[TRACKS[id].rank]; var rs := rival(TRACKS[id].rank)
	if own: var o = game.shops.out_car(i); if o: o.gone = true; cs.list.erase(o)
	for k in 4:
		var at := 34.0 - (k / 2) * 9; d = way(at); s = Vector2(-d.y, d.x); yaw = atan2(d.x, d.y); var q := pt(at) + s * (2.0 if k % 2 else -2.0); var c: Cars.Car
		if k == 3:
			c = cs.make(g.t, q.x, q.y, yaw, "park", g.col); mine = c
			if own: c.mod = g; c.spec = game.shops.spec_of(g); c.hp = c.spec.hp; c.own = i
		else: c = cs.make(R.dirt if dirt_of(id) else R.car, q.x, q.y, yaw, "race", RIVALS[k][1]); c.spec = rs; c.hp = rs.hp * 3; c.skill = (R.mud[1] if dirt_of(id) else R.skill) - .05 + k * .05; racers.append(c)
		c.mission = true; c.cp = 1; c.s = at; c.driver = true
	mine.mode = "player"; game.car = mine; game.me.hidden = true; game.cam_yaw = yaw; game.cam_pitch = .17; game.cam_dist = 7; count = 3.6; _mark()

func _mark() -> void: game.target = pt(cps[mini(mine.cp, cps.size() - 1)]); game.gps_t = 0
func _along(c: Cars.Car) -> float: return c.s + (1e6 - c.place * 1000 if c.place else 0.0)

func _race(dt: float) -> void:
	target_y = mine.y
	if count > 0:
		var was := ceili(count - .6); count -= dt; var now := ceili(count - .6)
		if now != was and now >= 0: game.hud._title = str(now) if now > 0 else "출발!"; game.hud._sub = ""; game.hud._title_t = 1.0; game.hud._title_c = Hud.SUNC; Sfx.play("coin" if now > 0 else "go")
		for c in racers + [mine]: c.vx = 0; c.vz = 0; c.thr = 0
		if count > .6: return
		count = 0
	t += dt
	if game.car != mine or mine.dead: stop("차에서 내려서 탈락했어요" if not mine.dead else "차가 부서졌어요"); return
	var done := 0
	for c in racers:
		if c.place: done += 1; continue
		_track(c); if c.s >= cps[-1] - 5: done += 1; c.place = done; c.mode = "traffic"; game.cars.join_lane(c)
	_track(mine)
	if Vector2(mine.x, mine.z).distance_to(pt(cps[mine.cp])) < 16:
		mine.s = maxf(mine.s, cps[mine.cp] - 8)
		mine.cp += 1; Sfx.play("coin")
		if mine.cp >= cps.size(): _finish(done + 1); return
		_mark()
	var pos := 1; for c in racers: if _along(c) > _along(mine): pos += 1
	game.hud.objective = "%d위 / 4   ·   %d/%d   ·   %.1f초" % [pos, mine.cp, cps.size() - 1, t]
	if done == 3 and t > 600: stop("너무 늦었어요")

var _nth := 1
func _again(pos: int) -> float: ## 같은 코스를 하루에 여러 번 돌면 상금이 준다 (다른 코스는 그대로)
	var d: int = game.estate.today(); var k := "day:" + id; var o: Array = rec.get(k, [-1, 0]); _nth = int(o[1]) + 1 if int(o[0]) == d else 1
	if pos < 4: rec[k] = [d, _nth]
	return [1.0, .5, .25][mini(_nth, 3) - 1]
func _finish(pos: int) -> void:
	var b := best(id, snappedf(t, .1), true); var pay := int(TRACKS[id].pay * [1.0, .5, .25, 0.0][pos - 1] * _again(pos))
	if pos == 1: rec[id + "_wins"] = rec.get(id + "_wins", 0) + 1
	var c := mine; win("%d위  %.1f초%s%s" % [pos, t, "  새 기록!" if b else "", "  오늘 %d번째라 상금이 줄었어요" % _nth if _nth > 1 and pay > 0 else ""], pay); game.hud._title = "우승!" if pos == 1 else "%d위" % pos; c.mode = "player"

## 상대 레이서 운전
func drive(c: Cars.Car, dt: float) -> void:
	if count > 0 or not on(): c.thr = 0; c.brake = 1; return
	if absf(c.speed()) < 2.0 or pt(c.s).distance_to(Vector2(c.x, c.z)) > 28: c.jam += dt
	else: c.jam = maxf(0, c.jam - dt * 2)
	if c.jam > 3.0: # 굽잇길에서 벗어나 끼이면 길 위로 되돌린다
		var h := way(c.s); var p := pt(c.s); c.jam = 0; c.x = p.x; c.z = p.y; c.y = World.land(p.x, p.y) + .3; c.yaw = atan2(h.x, h.y); c.vx = h.x * 4; c.vz = h.y * 4
	var v := c.speed(); var me := Vector2(c.x, c.z); var a := c.s + 8 + absf(v) * .5; var d := way(a); var lane := 1.6 + (racers.find(c) - 1) * 1.5 if not dirt() else (racers.find(c) - 1) * 1.1; var tg := pt(a) + Vector2(-d.y, d.x) * lane; var here := way(c.s); var s := Vector2(-here.y, here.x)
	for o in game.cars.list: # 앞차 비켜 가기
		if o == c or absf(o.y - c.y) > 3: continue
		var q := Vector2(o.x, o.z) - me; var f := q.dot(here); var side := q.dot(s)
		if f > 2 and f < 9 + absf(v) * .8 and absf(side) < 2.6 and o.speed() * o.fwd().dot(here) < v - 2: tg += s * (-3.4 if (me - pt(c.s)).dot(s) + side > 0 else 3.4); break
	var gap := c.s - mine.s; var want: float = c.spec.max * .93 * c.skill - clampf(gap * .02, 0, 2); var hold: float = c.skill * sqrt(c.spec.gp * float(c.spec.get("grip", 1.0)) / 34.0); var an: float = game.cars._aim(c, tg)
	for k in 6: # 앞의 굽은 정도를 보고 미리 줄인다
		var q := c.s + k * 12.0; var bend := absf(way(q - 6).angle_to(way(q + 10))); if bend > .12: want = minf(want, sqrt(pow(clampf((4.6 if not dirt() else MUD) * hold / bend, 8, 50), 2) + 2 * 7.5 * k * 12))
	if absf(an) > .5: want = minf(want, 10)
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
		var pay := 35 * wave; earned += pay; game.cash += pay; game.health = minf(game.shops.max_hp, game.health + 30); rest = 6; Sfx.play("win", .7); say("%d단계 통과  +$%s%s" % [wave, game.hud.won(pay), "  새 기록!" if best("arena", wave) else ""]); game.save()

# ---------- 현상금 ----------
func _hideout() -> void:
	for _q in 900:
		var l: Array = World.lots.pick_random(); var f := Vector2(sin(l[2]), cos(l[2])); var v: Vector2 = Vector2(l[0], l[1]) + f * (l[4] / 2 + 1.6); var d: float = v.distance_to(Vector2(game.px, game.pz))
		if d < 160 or d > 420 or World.land(v.x, v.y) < 1 or not City.hits(v.x, v.y, 1.0, World.land(v.x, v.y) + .5).is_empty(): continue
		center = v; game.target = v; game.gps_t = 0; return
	stop("지금은 붙은 현상금이 없어요")

func _bounty() -> void: # 상대의 세기는 고른 대로다. 몇 건을 해결했든 같다
	var d := Vector2(game.px, game.pz).distance_to(center)
	if foes.is_empty():
		game.hud.objective = "%s 현상금: 숨은 곳으로 가세요" % Rank.FOE[lvl].who
		if d < 75:
			var o := Rank.foes(lvl, {r = 4.0, wait = true}); if CHIEF[lvl] > 0: o.boss = CHIEF[lvl]
			foes = game.fight.spawn(center, BAND[lvl], o)
		return
	var n := foes.filter(func(f): return not f.ko).size(); game.hud.objective = "무리를 모두 쓰러뜨리세요  ·  남은 상대 %d명" % n
	if d > 160: stop("현상금 무리를 놓쳤어요")
	elif n == 0: rec.bounty = int(rec.get("bounty", 0)) + 1; win("%s 현상금 해결" % Rank.FOE[lvl].who, REWARD[lvl])
	else: game.target = null if d < 32 else center

func tick(dt: float) -> void:
	match id:
		"": pass
		"deliver": _deliver()
		"haul", "haul2": _haul()
		"arena": _arena(dt)
		"bounty": _bounty()
		_: _race(dt)
