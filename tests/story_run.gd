extends RefCounted
## tests/story.gd의 본문. 단추와 스틱만으로 미션을 스스로 깬다. 먼 길은 가까이까지 옮긴다(first는 끝까지 운전한다)
var g; var t0: SceneTree; var S: Story; var H: Hud; var bad := 0; var god := true; var path := PackedVector2Array(); var pt := 0.0; var stuck := 0.0; var rev := 0.0; var was := Vector2.ZERO; var fast := true; var log := []; var spot := {}
func ok(n: String, v: bool, more := "") -> void: print("  ", "통과" if v else "실패", "  ", n, "  ", more); bad += int(not v)
func f(n := 1) -> void: for i in n: await t0.physics_frame
func me() -> Vector2: return Vector2(g.px, g.pz)
func run(tree: SceneTree, game) -> void:
	t0 = tree; g = game; S = g.story; H = g.hud; await f(5); H.set_process(false); g.auto_quality = false; g.start(); await f(20); g.traffic_max = 6; g.ped_max = 8; var a := OS.get_cmdline_user_args(); var k: String = a[0] if a.size() else "first"
	god = not "real" in a; g.weather.set_kind("clear", true); await call("_" + k); print("story ", k, " 실패 ", bad); tree.quit(bad)

# ---------- 몸 놀리기 ----------
func go_stick(p: Vector2, turn := 0.0) -> void:
	var d := (p - me()).normalized().rotated(turn); var v := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); H.stick = Vector2(d.dot(Vector2(-v.y, v.x)), -d.dot(v))
func walk(p: Vector2, r := 1.0, limit := 1500) -> bool:
	var side := 0.0; var last := me()
	for i in limit:
		if S.held() or me().distance_to(p) < r: H.stick = Vector2.ZERO; return true
		if g.me.down > 0: await f(); continue
		if i % 20 == 0: side = (1.2 if side <= 0 else -1.2) if last.distance_to(me()) < .3 and i else 0.0; last = me()
		var q := p; if City.blocked(g.px, g.pz, p.x, p.y, 1.0, g.me.y) and g.me.y < World.land(g.px, g.pz) + 2: var w := City.trim(City.route(g.px, g.pz, p.x, p.y), g.px, g.pz); q = w[0] if w.size() else p
		go_stick(q, side); await f()
	H.stick = Vector2.ZERO; return me().distance_to(p) < r
func drive(p: Vector2, keep := 0.0, ram := false) -> void:
	pt -= 1 / 60.0; if pt <= 0: pt = .8; path = City.route(g.px, g.pz, p.x, p.y, false, g.me.y)
	var v: float = g.car.speed(); var l := me().distance_to(p); var best := 0; for k in path.size(): if path[k].distance_to(me()) < path[best].distance_to(me()): best = k
	var line := path.slice(best + 1) if best + 1 < path.size() else PackedVector2Array([p]); var q := line[-1]; var look := 8 + absf(v) * .5; for k in line.size(): if line[k].distance_to(me()) > look: q = line[k]; break
	var want := 20.0; var run_ := me().distance_to(line[0])
	for k in range(1, line.size() - 1): run_ += line[k].distance_to(line[k - 1]); var bend := absf((line[k] - line[k - 1]).angle_to(line[k + 1] - line[k])); if run_ < 80 and bend > .15: want = minf(want, sqrt(pow(clampf(4.5 / bend, 6, 30), 2) + 12 * maxf(0, run_ - 8)))
	if l < 25: q = p; want = 30.0 if ram else clampf((l - 3) * .8, 2, 20)
	else: var hd := (q - me()).normalized(); q += Vector2(-hd.y, hd.x) * 3.0
	if keep > 0 and l < keep: want = clampf((l - keep * .6) * .7, 0, 20)
	if ram and l < 60 and not City.blocked(g.px, g.pz, p.x, p.y, 1.0): q = p; want = 34.0
	var d := q - me(); var y: float = g.car.yaw; var fw := Vector2(sin(y), cos(y)); var an := atan2(fw.x * d.y - fw.y * d.x, fw.dot(d)); if absf(an) > .6: want = minf(want, 8)
	H.steer = clampf(an * 2, -1, 1); H.gas = 1.0 if v < want else 0.0; H.brake = 1.0 if v > want + 2 else 0.0; stuck = stuck + 1 / 60.0 if want > 3 and absf(v) < .6 else 0.0
	if rev > 0: rev -= 1 / 60.0; H.gas = 0; H.brake = 1; H.steer = -H.steer
	elif stuck > 1.5: rev = 1.4; stuck = 0
func warp(v: Vector2) -> void: ## 탄 차째로 가까운 길 위로
	if g.car: var q := Town.curb(v); S._room(q[0]); g.car.x = q[0].x; g.car.z = q[0].y; g.car.yaw = q[1]; g.car.vx = 0; g.car.vz = 0; g.px = q[0].x; g.pz = q[0].y; City.stream(g.px, g.pz, true); g.car.y = City.ground(g.px, g.pz) + .3; await f(20)
	else: var hp: float = g.health; g.respawn(v); g.health = hp; await f(5)

# ---------- 할 일마다 ----------
func play(i: int, end := "war", stop := "") -> bool: ## 미션 하나. stop이면 그 할 일이 시작될 때 멈춘다
	g.clear_stars(); if S.on(): ok("이미 미션 중", false); return false
	if g.car: g.toggle_car(); await f(40)
	g.respawn(S.list[i].at + Vector2(4, 4)); await f(30); await walk(S.list[i].at, 2.4); H.stick = Vector2.ZERO; await f(3); ok("%s: 시작 단추" % S.list[i].name, H._use_name() == "미션 시작", H._use_name() + " 거리 %.1f" % me().distance_to(S.list[i].at)); H._use(); if not S.on(): S.begin(i)
	return await on_(i, end, stop)
func on_(_i: int, end := "war", stop := "") -> bool:
	var n := 0; var last := -1; var frames := 0
	while S.on() and n < 6000:
		if S.b.k == "grab" and not S.alarm and OS.get_cmdline_user_args().size() > 1 and n % 6 == 0: print("   ", me().round(), " ", S.watch.map(func(w): return [Vector2(w.p.x, w.p.z).round(), snappedf(w.sus, .01)]))
		n += 1; if S.ask.size() and S.ask.t == "미션 실패": ok("실패하지 않는다", false, S.ask.s + " / " + str(S.b.k)); return false
		if S.bi != last: last = S.bi; frames = Engine.get_physics_frames(); if S.b.k == stop: return true
		if Engine.get_physics_frames() - frames > 60 * 200: ok("막히지 않는다", false, "%s %s 자리 %s 높이 %.1f 움직임 %s 목표 %s 상태 %s %s" % [S.b.k, H.objective, me(), g.me.y, g.me.mo.get("k", ""), g.target, g.state, S.watch.map(func(w): return [w.p.ko, w.p.gone, w.p.kind])]); return false
		if god: g.health = 100.0
		if S.ask.size(): S.pick(0 if end == "deal" else 1); await f(); continue
		if S.talk.size(): await f(22); g.skip_line(); await f(2); continue
		if has_method("do_" + S.b.k): await call("do_" + S.b.k)
		else: await f(5)
	if S.on(): print('   멈춘 곳 ', n, ' ', S.b.get('k'), ' ', me(), ' ', S.ask, ' 들킴 ', S.alarm, ' 가까움 ', S.near_it)
	return not S.on()
func do_call() -> void: await f(20); g.skip_line()
func do_talk() -> void:
	if g.car: g.toggle_car(); await f(60)
	if g.target == null: await f(); return
	if me().distance_to(g.target) > 60: await warp(g.target + Vector2(5, 0))
	await walk(g.target, 2.6, 300); await f(3)
func do_car() -> void:
	var c: Cars.Car = S.rides[S.b.key]; if Rides.boat(c): await walk(P("pier"), 1.5, 600); await warp(Vector2(c.x, c.z)); g.me.x = c.x + 2.5; g.me.z = c.z; await f(2)
	else: await walk(Vector2(c.x, c.z), 3.2, 500)
	for i in 240:
		if g.car == c: break
		if i % 40 == 0 and not g.board: g.toggle_car()
		await f()
	if g.car != c: print("   차에 못 탐 ", me(), " ", Vector2(c.x, c.z), " 가까운 차 ", g.nearest_car()); g._enter(c)
	await f(20)
func P(k: String) -> Vector2: return S.pos(k)
func do_go() -> void:
	var v := P(S.b.at); var boat: bool = g.car and Rides.boat(g.car)
	if boat:
		var foot: bool = S.b.has("foot"); g.car.x = v.x + 12; g.car.z = v.y; g.px = v.x + 12; g.pz = v.y; await f(30)
		if foot: g.toggle_car(); await f(5); await warp(v)
		return
	if S.b.has("car"):
		if fast: await warp(v + Vector2(30, 20))
		for i in 2400:
			if S.b.k != "go": break
			drive(v); await f()
		H.gas = 0; H.brake = 0; H.steer = 0; return
	if g.car: g.toggle_car(); await f(50)
	if me().distance_to(v) > 60: await warp(v + (me() - v).normalized() * S.b.r * 1.6)
	await walk(v, S.b.r * .8, 600); await f(5)
func do_fight() -> void: await brawl(S.men)
func brawl(L: Array) -> void:
	if g.car: g.toggle_car(); await f(50)
	var q = null; for p in L: if not p.ko and not p.gone and (q == null or me().distance_to(Vector2(p.x, p.z)) < me().distance_to(Vector2(q.x, q.z))): q = p
	if q == null: await f(); return
	var gun: bool = g.fight.owned.has("pistol"); g.fight.weapon = "pistol" if gun else "fist"; if gun: g.fight.ammo.pistol = 60
	var v := Vector2(q.x, q.z); g.cam_yaw = atan2(v.x - g.px, v.y - g.pz)
	if S.watch.size() and (me().distance_to(v) > 14 or City.blocked(g.px, g.pz, v.x, v.y, 1.2)): await sneak(v)
	elif me().distance_to(v) > (14.0 if gun else 1.6) or City.blocked(g.px, g.pz, v.x, v.y, 1.2):
		var was := me(); await walk(v, 13.0 if gun else 1.5, 12)
		if was.distance_to(me()) < .1: await walk(me() + (v - me()).normalized().rotated([1.4, -1.4].pick_random()) * 5, .5, 50) # 밴처럼 낮은 것에 막히면 돌아간다
	else: H.stick = Vector2.ZERO; g.do_punch(); await f(12)
func do_hunt() -> void:
	for i in 60: if S.b.k == "hunt" and g.car and not S.ask.size(): drive(P("shop")); await f()
	if S.b.k == "hunt" and not g.car: await do_car_(S.rides[S.b.car])
func do_car_(c: Cars.Car) -> void: await walk(Vector2(c.x, c.z), 3.2, 500); g.enter_t = 0; g._enter(c); await f(20)
func do_tail() -> void:
	var c: Cars.Car = S.rides.sedan; g.clear_stars(); if me().distance_to(Vector2(c.x, c.z)) > 100: await warp(Vector2(c.x, c.z) - c.fwd() * 40); g.car.yaw = c.yaw
	for i in 60: if S.b.k == "tail" and not S.ask.size(): drive(Vector2(c.x, c.z), 30.0); await f()
func do_chase() -> void:
	var c: Cars.Car = S.rides.sedan; g.clear_stars(); g.car.hp = g.car.spec.hp; if me().distance_to(Vector2(c.x, c.z)) > 90: await warp(Vector2(c.x, c.z) - c.fwd() * 25); g.car.yaw = c.yaw
	for i in 60: if S.b.k == "chase" and not S.ask.size(): drive(Vector2(c.x, c.z), 0.0, true); await f()
	H.gas = 0; H.steer = 0
func do_lose() -> void: await f(120); g.clear_stars()
func do_leave() -> void:
	if S.alarm and S.watch.any(func(w): return not w.p.ko): await brawl(S.watch.map(func(w): return w.p)); return
	await sneak(P("gate") + Vector2(-21, 6))
var loud := false
func do_grab() -> void:
	if S.b.at == "trunk": await _dive(); return
	if loud and not S.alarm: S.watch[0].p.hp -= 5; await f(3); ok("맞으면 모두 알아챈다", S.alarm)
	if S.alarm:
		await brawl(S.watch.map(func(w): return w.p))
		if S.watch.all(func(w): return w.p.ko): await sneak(P("desk"))
	else: await sneak(P("desk"))
	if S.near_it: ok("챙기기 단추", H._use_name() == S.b.label, H._use_name()); H._use()
func _dive() -> void:
	if g.car: g.toggle_car(); await f(20)
	ok("배에서 물로", g.moves.swims(g.me), str(g.me.mo.get("k", ""))); var v := P("trunk"); ok("상자까지의 거리", me().distance_to(v) < 40, "%.0fm 깊이 %.1f" % [me().distance_to(v), World.land(v.x, v.y)]); var n := 0
	while not S.near_it and n < 2400 and S.on(): # 헤엄쳐 가서 잠수한다
		n += 1; g.cam_yaw = atan2(v.x - g.px, v.y - g.pz); var l := me().distance_to(v); H.stick = Vector2(0, -clampf(l / 2, 0, 1)); H.guard = l < 14; g.health = 100; await f()
	H.guard = false; H.stick = Vector2.ZERO; ok("헤엄쳐서 상자에 닿는다", S.near_it, "%.0f초 남은 숨 %.2f" % [n / 60.0, g.moves.air]); if S.near_it: ok("챙기기 단추", H._use_name() == S.b.label, H._use_name()); H._use(); await f(3)

## 경비의 눈길을 피해 가는 길: 칸마다 지금 보이는지와 가까운지를 값으로 매긴다
func hide_() -> bool: ## 의심받으면 사람처럼 가까운 가려진 자리로 물러난다
	var w = null; for e in S.watch: if not e.p.ko and e.sus > .2 and (w == null or e.sus > w.sus): w = e
	if w == null or S.alarm: return false
	var o := Vector2(w.p.x, w.p.z); var best := Vector2.INF; var at := me()
	for r in [1.5, 3.0, 4.5, 6.0, 8.0]:
		for k in 16:
			var q: Vector2 = at + Vector2.from_angle(k * TAU / 16) * r
			if best == Vector2.INF and City.hits(q.x, q.y, .5, City.ground(q.x, q.y) + .6).is_empty() and City.blocked(o.x, o.y, q.x, q.y, 1.3) and not City.blocked(at.x, at.y, q.x, q.y, .6): best = q
	if best == Vector2.INF: return false
	for i in 40:
		if S.held() or me().distance_to(best) < .3: break
		go_stick(best); H.stick *= .6; await f()
	H.stick = Vector2.ZERO; await f(30); return true
func sneak(v: Vector2) -> void:
	if await hide_(): return
	var A := AStarGrid2D.new(); var c := 1.5; var o := P("yard") - Vector2(66, 54); A.region = Rect2i(0, 0, 80, 72); A.cell_size = Vector2.ONE; A.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; A.update()
	for n in 80 * 72:
		var i := n / 72; var j := n % 72; var q := o + Vector2(i, j) * c; if not City.hits(q.x, q.y, .5, City.ground(q.x, q.y) + .6).is_empty(): A.set_point_solid(Vector2i(i, j)); continue
		var w := 1.0
		for e in S.watch:
			var p = e.p; if p.ko: continue
			var d := q - Vector2(p.x, p.z); var l := d.length(); if l < 6: w += (6 - l) * 6
			if l < 16.5 and absf(Vector2(sin(p.yaw), cos(p.yaw)).angle_to(d)) < .95 and not City.blocked(p.x, p.z, q.x, q.y, 1.3): w += (18 - l) * 3
			var g2: Vector2 = e.w[e.i]; var h2 := (g2 - Vector2(p.x, p.z)); if h2.length() > 1: var o2 := Vector2(p.x, p.z) + h2.limit_length(3.5); var d2 := q - o2; var l2 := d2.length(); if l2 < 14 and absf(h2.angle_to(d2)) < .8 and not City.blocked(o2.x, o2.y, q.x, q.y, 1.3): w += (15 - l2) * 1.5
		A.set_point_weight_scale(Vector2i(i, j), w)
	var cell := func(q: Vector2) -> Vector2i: var k := Vector2i(((q - o) / c).round()).clamp(Vector2i.ZERO, Vector2i(79, 71)); return k
	var a: Vector2i = cell.call(me()); var z: Vector2i = cell.call(v); A.set_point_solid(a, false); A.set_point_solid(z, false); var L := A.get_id_path(a, z, true); if L.size() < 2: go_stick(v); H.stick *= .45; await f(10); H.stick = Vector2.ZERO; return
	var next_ := o + Vector2(L[1]) * c; var cost: float = A.get_point_weight_scale(L[1])
	for i in 14:
		if S.held() or S.near_it: break
		if cost > 9 and A.get_point_weight_scale(a) < cost: H.stick = Vector2.ZERO # 지나갈 때까지 기다린다
		else: go_stick(next_); H.stick *= .45 if cost > 1.5 or S.watch.any(func(w): return me().distance_to(Vector2(w.p.x, w.p.z)) < 9) else .6
		await f()
	H.stick = Vector2.ZERO
func do_roof() -> void:
	var r := S.roof(S.b.i); if r.is_empty(): await f(); return
	if g.me.y < r.k.h - 6 and g.me.mo.is_empty(): await walk(Vector2(r.l.at.x, r.l.at.z), 1.2, 400); ok("사다리 단추", H._use_name() == "사다리 오르기", H._use_name()); H._use(); H.stick = Vector2(0, -1); await f(60)
	if g.me.mo.get("k", "") == "ladder":
		for i in 900:
			if g.me.mo.is_empty(): break
			H.stick = Vector2(0, -1); await f()
	H.stick = Vector2.ZERO; if S.b.k != "roof" or not S.b.has("out"): return
	var k: City.Col = City.stand(g.px, g.pz, g.me.y + .3); if k == null: await f(); return
	var best := []
	for n in 36:
		var a := n / 9; var q := n % 9; var i := Vector2(k.co, -k.si) if a < 2 else Vector2(k.si, k.co); if a % 2: i = -i
		var j := Vector2(-i.y, i.x); var hi: float = k.hx if a < 2 else k.hz; var hj: float = k.hz if a < 2 else k.hx; var v := Vector2(k.cx, k.cz) + i * (hi - .62) + j * hj * (q - 4) * .2; var v0 := v - i * 3.6; if City.stand(v0.x, v0.y, k.h) != k or not g.relics._open(k, v0, v): continue
		var P0 := [g.me.x, g.me.z, g.me.speed]; g.me.x = v.x; g.me.z = v.y; g.me.speed = 5.5; var e: Dictionary = g.moves._leap_to(g.me, i, .62); g.me.x = P0[0]; g.me.z = P0[1]; g.me.speed = P0[2]
		if e and City.stand(e.b.x, e.b.y, e.yb + .4) == r.k and (best.is_empty() or absf(q - 4) < absf(best[2] - 4)): best = [v0, i, q, v]
	if best.is_empty(): ok("건너뛸 자리", false, str(S.b.i)); await f(200); return
	for t in 500:
		if me().distance_to(best[0]) < .7: break
		var side := 1.1 if t % 90 > 60 else 0.0; go_stick(best[0], side); await f()
	g.cam_yaw = atan2(best[1].x, best[1].y); g.me.yaw = g.cam_yaw; H.stick = Vector2(0, -1); H.sprint = true
	for t in 160:
		if (me() - best[3]).dot(best[1]) > -.35 and g.me.mo.is_empty(): g.do_jump()
		await f(); if City.stand(g.px, g.pz, g.me.y + .3) == r.k and g.me.mo.is_empty(): break
	H.stick = Vector2.ZERO; H.sprint = false; await f(20)
func do_down() -> void:
	var r := S.roof(S.b.i); if g.me.mo.is_empty() and g.me.y > r.k.h - 1:
		for t in 400:
			if H._use_name() == "사다리 내려가기": break
			go_stick(r.l.top, [0.0, 1.3, 0.0, -1.3][t / 45 % 4]); await f()
		ok("내려가기 단추", H._use_name() == "사다리 내려가기", H._use_name()); H.stick = Vector2(0, 1); H._use(); await f(30)
	H.stick = Vector2(0, 1); await f(30); H.stick = Vector2.ZERO

# ---------- 검사 ----------
func passed(id: String, want: Array) -> void: ok("%s 끝냄" % id, S.done.has(id), "도전 %s 걸린 시간 %.0f초 돈 %d" % [S.done.get(id, {}).get("b", []), S.done.get(id, {}).get("t", 0), g.cash]); for k in want: ok("  도전 " + k, S.done.get(id, {}).get("b", []).has(k))
func upto(i: int) -> void:
	for q in i: S.done[S.list[q].id] = {n = 1, t = 99.0, b = []}
	g.mi = i; S.host(); await f(2)
func _first() -> void:
	ok("사람이 서 있다", g.npc != null and Vector2(g.npc.x, g.npc.z).distance_to(S.list[0].at) < 1); await f(700); ok("전화가 온다", S.heard.has("first") and H.line != "", H.speaker + ": " + H.line); fast = false; await play(0); passed("first", []); ok("다음 미션", g.mi == 1 and g.npc != null and Vector2(g.npc.x, g.npc.z).distance_to(S.list[1].at) < 1)
func _tail() -> void: await upto(1); await play(1); passed("tail", ["hid"])
func _yard() -> void: await upto(2); await play(2); passed("yard", []); print("   숨기 도전 ", S.done.yard.b if S.done.has("yard") else "못 끝냄") # 로봇은 절반쯤 들키지 않는다(1.3.0, 8번 중 4번). 들켜도 끝까지 가야 한다
func _loud() -> void: await upto(2); loud = true; await play(2); passed("yard", []); ok("도전은 실패", S.done.yard.b.is_empty())
func _roof() -> void: await upto(3); await play(3); passed("roof", ["swift"])
func _river() -> void: await upto(4); await play(4); passed("river", ["breath"]); ok("결말", S.done.river.end == "war" and g.shops.garage.size() == 1); ok("모두 끝나면 사람이 없다", g.npc == null and g.mi == 5); await f(60 * 25); ok("뒷이야기 전화", S.heard.has("river+"), "별 %d 일 %s 남은 %.1f 싸움 %s" % [g.stars, g.job, S.ring_t, g.fight.in_fight()])
func _deal() -> void: await upto(4); var c: int = g.cash; await play(4, "deal"); passed("river", []); ok("돈을 받는다", g.cash - c >= 20000 and S.done.river.end == "deal", str(g.cash - c)); ok("총싸움이 없다", not g.fight.in_fight())
## 모든 중간 자리에서 실패하고 다시 한다. 죽음, 체포, 차 부서짐
func _retry() -> void:
	var n := 0
	for i in S.list.size():
		if S.on(): S.quit()
		await upto(i); var B: Array = S.list[i].beats
		for q in B.size():
			if not B[q].has("cp") and q > 0: continue
			if S.on(): S.quit(); await f(2)
			g.clear_stars(); g.state = "play"; g.respawn(S.list[i].at + Vector2(3, 3)); await f(8); S.begin(i); S.end_talk(); if B[q].has("on"): S.flags[B[q].on] = true
			for k in range(q): if B[k].k in ["cast", "car", "set", "men", "watch", "give"]: await _lay_only(B[k]) # 앞에서 놓인 것들
			S.end_talk(); if S.rides.has(B[q].get("car", "-")): var c: Cars.Car = S.rides[B[q].car]; if not g.car: g.enter_t = 0; g._enter(c)
			S.bi = q - 1; S.next(); await f(6); var a := S.shot(q); var cp: Dictionary = S.cp.duplicate(true); ok("%s %d %s: 저장됨" % [S.list[i].id, q, B[q].k], int(cp.get("i", -1)) >= q, str(cp.get("i", -1))); n += 1
			var why: String = ["down", "bust", "fail"][n % 3]
			if S.ask.size(): S.ask = {}; t0.paused = false
			if S.talk.size(): S.end_talk()
			if why == "fail": S.fail("검사")
			else:
				g.go_down("쓰러졌다" if why == "down" else "체포됐다")
				for w in 260:
					if S.ask.size(): break
					await f()
			ok("  물어본다", S.ask.size() > 0 and t0.paused, why); if S.ask.is_empty(): continue
			S.pick(0); await f(3); var at := Vector2(cp.me[0], cp.me[2]); ok("  같은 자리에서 다시", S.on() and S.bi >= q and (S.ask.size() > 0 or not t0.paused) and me().distance_to(at) < 8 and g.health > 90 and g.state == "play", "%d %s %.1fm" % [S.bi, S.b.get("k", ""), me().distance_to(at)])
			ok("  사람과 차가 같다", S.cast.size() == a.cast.size() and S.rides.size() == a.rides.size() - int(a.rides.has("own")) and (g.car != null) == (a.car != ""), "%s %s / %s %s 차 %s" % [S.cast.keys(), S.rides.keys(), a.cast.keys(), a.rides.keys(), a.car])
	S.fail("끝"); S.pick(1); await f(3); ok("그만두면 사람이 돌아온다", not S.on() and g.npc != null and not t0.paused); var left := 0; for p in g.people.list: if p.safe and p != g.npc and not p.gone: left += 1
	ok("남은 사람이 없다", left == 0, str(left)); ok("막힌 벽이 없다", S._cols.is_empty() and S._kit == null)
func _lay_only(e: Dictionary) -> void: S.bi = -1; S.b = e; S.only = true; S.enter(); S.only = false; await f(1)
func _save() -> void:
	await upto(1); await play(1, "war", "tail"); g.save(); var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json")); ok("하던 미션이 저장됨", d.story.cp.get("id", "") == "tail", str(d.story.cp.get("i", -1))); var c := S.cp.duplicate(true); S.clear(true); S.unpack(d.story); ok("끝낸 미션", g.mi == 1 and S.done.has("first")); S.resume(); ok("이어서 할지 묻는다", S.ask.size() == 4 and t0.paused); S.pick(0); await f(10); ok("이어서 한다", S.on() and S.b.k == "tail" and g.car != null and g.car.mission, "%s %s" % [S.b.get("k", ""), g.car]); ok("같은 자리", me().distance_to(Vector2(c.me[0], c.me[2])) < 6); S.quit(); await f(3); S.unpack({}); ok("처음부터", g.mi == 0 and S.done.is_empty())
	S.unpack({done = {first = {n = 1, t = 9.0, b = []}}, cp = {id = "없는 미션", i = 3}}); S.resume(); ok("없는 미션은 건너뛴다", S.ask.is_empty() and g.mi == 1); H._reset(); H._reset(); ok("처음부터 다시 시작하면 첫 미션이 열림", g.mi == 0 and S.on() and S.m_().id == "first" and g.cash == 0); S.quit(); await f(3)
	S.begin(0, true); S.end_talk(); g.jobs.start(g.shops.places.filter(func(p): return p.id == "arena")[0]); ok("미션 중에는 부업을 못 한다", not g.jobs.on()); S.quit()
## 미션을 모두 뺐을 때도 게임이 그대로 돈다
func _empty() -> void:
	S.list = []; g.missions = []; if g.npc: g.npc.gone = true; g.npc = null
	S.host(); await f(300); g.save(); g.load_save(); ok("사람이 없다", g.npc == null and H._use_name() != "미션 시작"); g.jobs.start(g.shops.places.filter(func(p): return p.id == "deliver")[0]); await f(100); ok("부업이 열린다", g.jobs.on()); g.jobs.stop(); g.health = 0; g.go_down("쓰러졌다"); await f(300); ok("쓰러지면 병원", g.state == "play" and g.health > 50)
	var c = g.cars.make("taxi", g.px + 3, g.pz, 0, "park"); g.enter_t = 0; g._enter(c); await f(20); ok("택시 일이 열린다", g.job.size() > 0)
func _text() -> void:
	var n := 0; var w := 0.0
	for m in S.list:
		for b in m.beats:
			for l in b.get("lines", []): var s: String = l if l is String else l[1]; n += 1; if S.rows(H.txt, s, 27, 790).size() > 2 or S.rows(H.txt, s, 25, 684).size() > 2: ok("대사가 두 줄을 넘지 않는다", false, s)
			if b.has("text"): w = maxf(w, H.txt.get_string_size(b.text, 0, -1, 24).x)
	ok("대사 %d줄" % n, n > 60); ok("목표 글의 너비", w < 620, str(w)); for v in [Vector2(724, 452), Vector2(747, 438)]: ok("창고 마당이 비었다", City.hits(v.x, v.y, .4, 7).is_empty())
	var D := P("dock"); S.b = {}; g.respawn(Vector2(730, 455)); await f(60); S._lay("yard"); var L: Array = S.list[2].beats.filter(func(b): return b.k == "watch")[0].men
	for e in L: for i in e[1].size(): var a: Vector2 = e[1][i]; var z: Vector2 = e[1][(i + 1) % e[1].size()]; ok("경비가 걷는 길 %s" % a, not City.solid_at(a.x, a.y, City.ground(a.x, a.y) + 1) and City.hits(a.x, a.y, .4, City.ground(a.x, a.y) + .6).is_empty() and not City.blocked(a.x, a.y, z.x, z.y, .8))
	S._unset(); g.respawn(D); await f(60); for v in [Vector2(373, 97), Vector2(371.4, 99.5), Vector2(369.5, 94), Vector2(375.5, 101.5), Vector2(370, 104), Vector2(368.6, 88.5), P("pier")]: ok("선착장이 비었다 %s" % v, City.hits(v.x, v.y, .4, City.ground(v.x, v.y) + .6).is_empty() and World.land(v.x, v.y) > .5, "%.1f" % World.land(v.x, v.y))
	print("  강까지 물길 "); var o: Vector2 = P("berth"); var z := P("river"); var A := AStarGrid2D.new(); A.region = Rect2i(0, 0, 150, 200); A.update(); var tl := Vector2(100, -950); 
	for i in 150: for j in 200: if World.land(tl.x + i * 6, tl.y + j * 6) > World.SEA - 1.2: A.set_point_solid(Vector2i(i, j))
	var way := A.get_id_path(Vector2i((o - tl) / 6), Vector2i((z - tl) / 6)); ok("배로 갈 수 있다", way.size() > 10, "%dm" % (way.size() * 6))

## 처음 켠 사람의 첫 3분: 대사를 건너뛰지 않고 듣고, 차에 타고, 뒤쫓는 차를 만난다
func _open() -> void:
	S.opening(); await f(2); ok("바로 첫 미션이 열린다", S.on() and S.talk.size() > 0 or S.on(), str(S.b.get("k", ""))); var t1 := -1.0; var t2 := -1.0; var n := 0; var hit := 0; var low := 1.0; var last: float = 0.0
	while n < 60 * 170 and S.on() and S.b.k != "fight":
		n += 1
		if S.talk.size(): await f(); continue
		if S.b.k == "talk" and me().distance_to(g.target if g.target else me()) > 2.6: await walk(g.target, 2.6, 60); continue
		if S.b.k == "car": var k0 := Engine.get_physics_frames(); await do_car(); n += Engine.get_physics_frames() - k0
		if g.car == null: await f(); continue
		if t1 < 0 and absf(g.car.speed()) > 5: t1 = n / 60.0
		if S.st.has("cars") and t2 < 0: t2 = n / 60.0; last = g.car.hp; print("   뒤쫓는 차 ", S.st.cars.size(), " 거리 ", S.st.cars.map(func(c): return int(me().distance_to(Vector2(c.x, c.z)))))
		if g.car.hit_t > .1 and S.st.has("cars"): hit += 1
		if S.b.k == "hunt" and n % 300 == 0 and S.st.has("cars"): print("   %d초 %.0fkm/h 내구 %.2f 거리 %s" % [n / 60, g.car.speed() * 3.6, g.car.hp / g.car.spec.hp, S.st.cars.map(func(c): return "%d%s%s" % [me().distance_to(Vector2(c.x, c.z)), "" if c.driver and not c.dead else "x", c.slot])])
		low = minf(low, g.car.hp / g.car.spec.hp); if S.ask.size(): ok("실패하지 않는다", false, S.ask.s); return
		drive(P("shop")); await f()
	ok("40초 안에 운전", t1 > 0 and t1 < 40, "%.0f초" % t1); ok("90초 안에 추격", t2 > 0 and t2 < 90, "%.0f초" % t2); ok("정비소까지 감", S.on() and S.b.k == "fight", "%.0f초, 부딪힌 화면 %d, 밴 내구 %.2f" % [n / 60.0, hit, low])
