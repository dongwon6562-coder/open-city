class_name Armored extends Node3D
## 현금 수송차: 낮에 은행 세 곳을 도는 장갑차. 멀리서는 자리만 셈하고 내 근처에서는 진짜 차가 된다(transit.gd와 같은 방식).
## 공격하면 달아난다 → 들이받기, 바퀴 쏘기, 못판, 길 막기로 세운다 → 경비 둘을 물리친다 → 열쇠나 폭약으로 뒷문 → 돈가방 → 경찰을 따돌리고 장물 창고(heist.gd의 carry)

const HOURS := [8.0, 20.0]; const REST := 48.0; const VAVG := 8.5; const WAIT := 30.0
const STACKS := 10; const WORTH := 1200; const TIP := 300
const TAKE := .55 ## 다발 하나를 담는 시간
var game; var rec := {last = -1e6, n = 0, best = 0}; var tip := -1e6 ## 산 정보가 끝나는 때
var c: Cars.Car = null; var st := "" ## "" 멀리, run 도는 중, load 은행 앞, flee 달아남, halt 멈춤
var legs := []; var stops := []; var length := 0.0; var at := 0.0; var leg := 0; var done := -1
var grit := 100.0; var men := []; var key := false; var open_ := 0.0; var want := 0.0; var left := STACKS; var paid := false
var radio := -1.0; var _fell := {}; var _flats := 0 ## 경찰이 오기까지 남은 시간, 쓰러진 경비의 자리
var act := ""; var act_p := 0.0; var fuse := -1.0
var _t := 0.0; var _stay := 0.0; var _jam := 0.0; var _far := 0.0; var _shot := 3.0; var _gun: People.Person = null; var _told := {}; var _pals := {}; var _pal_t := 0.0
var _bay: Node3D; var _leaf := []; var _cash := []

func setup(g) -> void:
	game = g; at = randf() * 4000.0; _build()

# ---------- 도는 길 ----------
func plan() -> void:
	if legs.size(): return
	Works.plan(); var P := []
	for q in game.heist.list(): # 은행 쪽 길가로 지나가는 방향
		var g := World.near(q.at.x, q.at.y); var e: World.Edge = g.e; var d := 1.0; if not e.one and Cars.lane_at(e, -1.0, e.len - g.s, e.w)[0].distance_to(q.at) < Cars.lane_at(e, 1.0, g.s, e.w)[0].distance_to(q.at): d = -1.0
		P.append({e = e, dr = d, q = clampf(g.s if d > 0 else e.len - g.s, Cars.cut_of(e, 0 if d > 0 else 1) + 9, e.len - Cars.cut_of(e, 1 if d > 0 else 0) - 7), n = q.n, door = q.at, i = World.edges.find(e)})
	var L := []; for k in P.size():
		var A: Dictionary = P[k]; var B: Dictionary = P[(k + 1) % P.size()]; L.append([A.i, A.dr, k]); var e: World.Edge = B.e
		var o := _path([A.i, A.dr], [B.i, B.dr]); if o.is_empty(): push_warning("수송차 길을 잇지 못했다 %d" % k); legs = []; return
		for q in o.slice(1, -1): L.append([q[0], q[1], -1])
	for l in L:
		var e: World.Edge = World.edges[l[0]]; if l[2] >= 0: stops.append({leg = legs.size(), q = P[l[2]].q, at = length + P[l[2]].q, door = P[l[2]].door, n = P[l[2]].n})
		legs.append({e = e, dr = l[1], s0 = length}); length += e.len
	at = fposmod(at, length)
## from [길, 방향]에서 goal까지: 일방통행을 지키고 되돌아가지 않는 가장 짧은 길
static func _path(from: Array, goal: Array) -> Array:
	var gk := Transit._key(goal[0], goal[1]); var s0 := Transit._key(from[0], from[1]); var dist := {s0: 0.0}; var prev := {}; var heap := [[0.0, from[0], from[1]]]
	while heap.size():
		var b := 0; for i in heap.size(): if heap[i][0] < heap[b][0]: b = i
		var q: Array = heap[b]; heap[b] = heap[-1]; heap.pop_back(); var k: int = Transit._key(q[1], q[2]); if q[0] > dist[k]: continue
		if k == gk and prev.has(k):
			var o := [[q[1], q[2]]]; while prev.has(k): var pv: Array = prev[k]; o.push_front(pv); k = Transit._key(pv[0], pv[1]); if k == s0: break
			return o
		var e: World.Edge = World.edges[q[1]]; var n: int = e.b if q[2] > 0 else e.a; var d0: Vector2 = -World.out_dir(e, n)
		for i: int in World.adj[n]:
			var g: World.Edge = World.edges[i]; if g == e or g.one and g.a != n or g.k not in ["main", "bridge", "st"] or g.w < 4.5 or g.dirt or Works.by.has(i): continue
			var c := d0.dot(World.out_dir(g, n)); if c < -.6: continue
			var w: float = q[0] + g.len * (1.0 if g.k != "st" else 1.4) + (40.0 if c < .5 else 0.0); var nd := 1.0 if g.a == n else -1.0; var kk: int = Transit._key(i, nd)
			if w < dist.get(kk, 1e18): dist[kk] = w; prev[kk] = [q[1], q[2]]; heap.append([w, i, nd])
	return []
func _on(v: float) -> Array:
	v = fposmod(v, length); var i := 0; while i < legs.size() - 1 and legs[i + 1].s0 <= v: i += 1
	return [legs[i].e, legs[i].dr, v - legs[i].s0, i]
func pos() -> Vector2:
	if c: return Vector2(c.x, c.z)
	if legs.is_empty(): return Vector2.INF
	var L := _on(at); return Cars.lane_at(L[0], L[1], L[2], L[0].lane())[0]
func resting() -> bool: return game.clock < rec.last + REST and game.clock >= rec.last - 1.0
func out() -> bool: return c != null or game.hour >= HOURS[0] and game.hour < HOURS[1] and not resting() and legs.size() > 0 ## 지금 길에 나와 있나
func known() -> bool: return out() and (game.clock < tip or c != null and (st in ["flee", "halt"] or _dist() < 110)) ## 지도에 보이나
func _dist() -> float: return Vector2(c.x - game.px, c.z - game.pz).length()
func _local(v: Vector2) -> Vector2: var f: Vector2 = c.fwd(); var d := v - Vector2(c.x, c.z); return Vector2(d.x * f.y - d.y * f.x, d.dot(f)) ## [왼쪽, 앞]
func _world(s: float, a: float) -> Vector2: var f: Vector2 = c.fwd(); return Vector2(c.x + f.x * a + f.y * s, c.z + f.y * a - f.x * s)
func _free() -> bool: return game.active < 0 and not game.jobs.on() and (game.job.is_empty() or game.job.has("own") and game.heist.carry.get("n", -1) == 3) and (game.heist.carry.is_empty() or game.heist.carry.n == 3)

func pick(car: Cars.Car) -> bool: # 길 끝에서 다음 길 (cars._pick_next)
	if car != c or st not in ["run", "load"]: return false
	for q in 3: var i := (leg + q) % legs.size(); if legs[i].e == c.e and legs[i].dr == c.dr: leg = i; break
	var n: Dictionary = legs[(leg + 1) % legs.size()]; c.ne = n.e; c.nd = n.dr; return true
func pace(car: Cars.Car, q: float, look: float, off: float) -> Array: # [차로, 빠르기]
	if car != c or st not in ["run", "load"]: return [off, 99.0]
	var lim := 99.0; at = legs[leg].s0 + q
	for s in stops:
		if s.leg != leg: continue
		var x: float = s.q - q; if x < -30: continue
		off = lerpf(off, float(c.e.w) - 1.55, smoothstep(26, 9, x - look) * (1 - smoothstep(-6, -24, x - look) * float(done == s.n)))
		if done == s.n: continue
		if x > 0: lim = clampf(x * .55 + .3, 0, 11)
		if x < 1.2 and x > -5 and st == "run": _park(s)
	if st == "load": lim = 0.0
	return [off, lim]

func _make() -> void: # 내 둘레의 보이지 않는 곳이면 진짜 차로
	var L := _on(at); var e: World.Edge = L[0]; var l := Cars.lane_at(e, L[1], L[2], e.lane()); var me := Vector2(game.px, game.pz); var d: float = l[0].distance_to(me)
	if d > 230 or d < 60 or d < 150 and game.on_screen(l[0].x, l[0].y) or game.me.inside: return
	if L[2] < Cars.cut_of(e, 0 if L[1] > 0 else 1) + 7 or e.len - L[2] < 20 or game.cars.list.any(func(o): return absf(o.x - l[0].x) < 11 and absf(o.z - l[0].y) < 11): return
	put(L, l)
func put(L: Array, l: Array) -> void:
	var e: World.Edge = L[0]; var s: float = L[2] if L[1] > 0 else e.len - L[2]; clear(); c = game.cars.make("armor", l[0].x, l[0].y, atan2(l[1].x, l[1].y), "traffic", "", e.y_at(s) + .3)
	c.mission = true; c.e = e; c.dr = L[1]; c.s = s; c.cruise = .9; c.lane = 6.1; leg = L[3]; st = "run"; done = -1; c.vx = l[1].x * 6; c.vz = l[1].y * 6; game.cars._pick_next(c)
func clear() -> void: # 차와 경비를 치우고 처음으로
	if c and c != game.car: c.gone = true
	for p in men: if is_instance_valid(p) and not p.ko: p.gone = true
	c = null; st = ""; men = []; grit = 100.0; key = false; open_ = 0.0; want = 0.0; left = STACKS; paid = false; act = ""; fuse = -1.0; _jam = 0.0; _far = 0.0; _stay = 0.0; radio = -1.0; _fell = {}; _flats = 0; _pals = {}; _bay.visible = false; game.cars.skin_of("armor").set_shader_parameter("bay", 0.0)
	game.cars.list = game.cars.list.filter(func(o): return not o.gone)

# ---------- 은행 앞: 경비 둘이 돈가방을 나른다 ----------
func _guards(wait: bool) -> void:
	for i in 2:
		var s := 1.0 if i else -1.0; var v := _world(s * 1.95, .8); var p: People.Person = game.fight.spawn(v, 1, {w = [["shotgun", "pistol"][i]], hp = 62.0, skill = 1.12, r = .1, wait = wait})[0]; p.x = v.x; p.z = v.y; p.y = City.ground(v.x, v.y, c.y + .5)
		game.homes._guardify(p); p.hp = 115.0; p.maxhp = p.hp; p.top = Color("#20362b"); p.inner = Color("#2b3d33"); p.legs = Color("#1b1e1c"); p.rank = 3; p.guardian = true; p.long = false; p.cool = .7 + i * .6; p.yaw = c.yaw + PI / 2 * s; men.append(p); game.cars.ride_in(p, c, s, true, i * .15)
func _park(s: Dictionary) -> void:
	st = "load"; done = s.n; _stay = WAIT; want = 1.0; _guards(true); men[0].duty.stay = _world(1.5, -4.6); men[1].duty.go = s.door; Sfx.at("busair", Vector3(c.x, c.y + 1, c.z), .5, .9, 5)
func _loading(dt: float) -> void:
	_stay -= dt; var me := Vector2(game.px, game.pz); var back := _stay < 7.0
	for i in men.size():
		var p: People.Person = men[i]; if not is_instance_valid(p) or p.gone: continue
		if p.ko or not p.wait or p.hp < p.maxhp: alarm(); return
		if p.via.size(): continue
		var v := Vector2(p.x, p.z); var l := v.distance_to(me); var to: Vector2 = _world(1.9 if i else -1.9, .8) if back else p.duty.stay if i == 0 else p.duty.go if p.duty.get("out", true) else _world(-.5, -4.3)
		var d := to - v; if d.length() > .5: d = d.normalized(); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 8 * dt)); p.speed = 1.5; game.people.pace(p, 1.5, dt); game.people.move(p, d.x, d.y, 1.5, dt)
		else:
			p.speed = 0
			if back: p.gone = true; continue
			if i == 1: p.duty.rest = p.duty.get("rest", 2.0) - dt; if p.duty.rest < 0: p.duty.rest = 2.0; p.duty.out = not p.duty.get("out", true)
			if i == 0: p.yaw = lerp_angle(p.yaw, atan2(me.x - v.x, me.y - v.y) if l < 14 else c.yaw + PI + sin(_t * .5) * .9, minf(1, 4 * dt))
		if game.state != "play" or game.me.inside: continue
		if l < 16 and game.fight.aiming and game.fight.is_gun(game.fight.weapon): alarm(); return
		if l < 3.6 and not game.car or i == 0 and _local(me).y < -2.6 and l < 7 and not game.car: _near(p, dt)
	if back: want = 0.0
	if _stay <= 0 and open_ < .05: men = men.filter(func(p): return is_instance_valid(p) and not p.gone); for p in men: p.gone = true
	if _stay <= 0 and open_ < .05: men = []; st = "run"
var _warn := 0.0
func _near(p: People.Person, dt: float) -> void: # 뒷문에 다가서면 한 번 으르고, 그래도 있으면 총을 뽑는다
	if _warn <= 0: p.say = "물러서세요! 차에서 떨어져요!"; p.say_t = 2.4
	_warn += dt * 2; if _warn > 5.0: alarm()

# ---------- 공격 ----------
func _mine(q: Cars.Car) -> bool: return q == c and st in ["run", "load", "flee"]
func ram(q: Cars.Car, v: float) -> void:
	if not _mine(q): return
	grit -= clampf((v - 2.0) * 2.6, 4.0, 30.0) * (1.0 + .5 * float(game.car.spec.m > 2.0)); alarm()
func bullet(q: Cars.Car) -> void:
	if not _mine(q): return
	grit -= {pistol = .7, smg = .6, shotgun = 1.6, rifle = 2.2}.get(game.fight.weapon, .6); alarm()
func alarm() -> void: # 무전으로 경찰을 부르고 달아난다. 경찰은 조금 뒤에 온다
	if st not in ["run", "load"]: return
	radio = 20.0 if st == "load" else 45.0; Sfx.at("hornlong", Vector3(c.x, c.y + 1, c.z), 1.0, .8, 16)
	if st == "load": # 문이 열린 채로 걸렸다. 기사는 안에 숨고 경비가 막아선다
		st = "halt"; want = 1.0; paid = true; rec.last = game.clock; _freeze(); for p in men: if is_instance_valid(p): p.wait = false; p.guardian = false; p.duty = {}; p.cool = randf_range(.5, 1.2)
		game.hud.toast("경비를 물리치고 뒷문에서 돈을 담으세요"); return
	st = "flee"; c.mode = "flee"; c.cruise = 1.05; game.cars._pick_next(c); game.hud.toast("수송차가 달아나요. 들이받거나 바퀴를 쏴서 세우세요")
func _call() -> void: # 무전을 들은 경찰이 온다
	radio = -1.0; game.law.learn(); game.law.add(maxf(0, 2.05 - game.heat)); game.law.post("rob"); game.last_seen = Vector2(game.px, game.pz); game.unseen = 0; game.hud.toast("무전을 들은 경찰이 와요")
func _freeze() -> void: c.mode = "park"; c.driver = false; c.thr = 0; c.st = 0; c.brake = 1.0; c.hand = true; c.lock = false
func _halt() -> void:
	st = "halt"; _freeze(); c.hp = maxf(c.hp, 520.0); _guards(false); for p in men: p.guardian = false
	men[0].say = "강도다! 차에서 떨어져!"; men[0].say_t = 2.2; game.hud.toast("수송차가 멈췄어요. 경비를 조심하세요")
func _fleeing(dt: float) -> void:
	c.hp = maxf(c.hp, 260.0); var d := _dist(); var v := absf(c.speed()); var flats := Pursuit.count(c); if flats > _flats: grit -= 20.0 * (flats - _flats); _flats = flats
	c.cruise = 1.05 - .18 * flats
	_jam = _jam + dt if v < 1.5 else maxf(0, _jam - dt * .7); if grit <= 0 or flats >= 3 or _jam > 4.5: _halt(); return
	if game.car and d < 7.5: # 붙어서 밀어붙이기
		var q := _local(Vector2(game.px, game.pz)); if absf(q.x) < (c.spec.W + game.car.spec.W) / 2 + .55 and absf(q.y) < (c.spec.L + game.car.spec.L) / 2 + .7: grit -= dt * 3.5
	_far = _far + dt if d > 260 else 0.0
	if _far > 9 or d > 420: game.hud.toast("수송차를 놓쳤어요. 내일 다시 나와요"); rec.last = game.clock - REST + 14.0; clear(); game.save(); return
	_shot -= dt; if _shot > 0 or d > 30 or d < 4 or game.state != "play" or game.me.inside: return
	if City.blocked(c.x, c.z, game.px, game.pz, 1.6, c.y, game.me.y): _shot = .5; return
	if _gun == null: _gun = People.Person.new(); _gun.kind = "foe"; _gun.weapon = "pistol"
	c.burst = c.burst - 1 if c.burst > 0 else 1; _shot = .3 if c.burst > 0 else randf_range(2.6, 4.2); var s := signf(_local(Vector2(game.px, game.pz)).x); var g := _world(s * 1.15, -.76); _gun.x = g.x; _gun.z = g.y; _gun.y = c.y + .4; _gun.yaw = atan2(game.px - g.x, game.pz - g.y); var miss := .05 + d * .002
	game.fight.shoot(_gun, _gun.yaw + randf_range(-miss, miss) * 1.6, 32, 6.0, game.me, c); game.fight._bang(_gun, d)

# ---------- 뒷문과 돈 ----------
func _spot() -> String: # 지금 선 자리에서 할 수 있는 일
	if c == null or st != "halt" or game.car or game.me.inside or game.state != "play" or game.me.down > 0 or not _free(): return ""
	var me := Vector2(game.px, game.pz); var l := _local(me); var rear := l.y < -2.9 and l.y > -5.2 and absf(l.x) < 1.6
	if open_ > .9: return ("full" if int(game.heist.carry.get("own", 0)) >= game.heist.cap() else "take") if rear and left > 0 else ""
	if fuse > 0 or want > 0: return ""
	if not key: for v in _fell.values(): if v.distance_to(me) < 1.7: return "key"
	if rear: return "open" if key else "boom" if game.heist.kit.get("boom", 0) else "shut"
	return ""
func label() -> String:
	if act != "": return ""
	var k := _spot(); if k != "": return {take = "돈가방 담기", key = "열쇠 찾기", open = "뒷문 열기", boom = "폭약 붙이기", shut = "잠긴 뒷문", full = "가방이 가득"}[k]
	return "못판 깔기" if _lane().size() else ""
func _lane() -> Dictionary: # 못판을 깔 만한 길 위인가
	if game.heist.kit.get("spike", 0) < 1 or c == null or st not in ["run", "flee"] or game.car or game.me.inside or game.state != "play" or _dist() > 260: return {}
	var g := World.near(game.px, game.pz, game.me.y, true); var a: Array = g.e.at(g.s); return g if absf((Vector2(game.px, game.pz) - a[0]).cross(a[1])) < g.e.w + .6 else {}
func use() -> void:
	var k := _spot()
	match k:
		"": var g := _lane(); if g.size(): _spikes(g)
		"shut": game.hud.toast("쓰러진 경비에게 열쇠가 있어요" if _fell.size() else "경비가 열쇠를 가지고 있어요. 폭약으로도 열려요")
		"full": game.hud.toast("가방이 가득 찼어요" + ("" if game.heist.cap() > 6 else ". 큰 돈가방은 장물 창고에서 팔아요"))
		_: act = k; act_p = 0.0; Sfx.play("cloth", .5)
func _spikes(g: Dictionary) -> void:
	var a: Array = g.e.at(g.s); var d: Vector2 = a[1]; var s: Dictionary = game.pursuit.lay(a[0], Vector2(-d.y, d.x), g.e.w - .3); s.mine = true; s.y = game.me.y; game.heist.kit.spike -= 1; Sfx.play("door_out", .6, 1.3); game.hud.toast("못판을 깔았어요. 밟으면 바퀴가 터져요")
func _doing(dt: float) -> void:
	if _spot() != act: act = ""; return
	act_p += dt / {key = 1.8, open = 1.4, boom = 1.6, take = TAKE}[act]; var v := Vector2(c.x - game.px, c.z - game.pz); if act != "key": game.me.yaw = lerp_angle(game.me.yaw, atan2(v.x, v.y), minf(1, 6 * dt))
	if act_p < 1: return
	act_p = 0.0
	match act:
		"key": key = true; act = ""; Sfx.play("coin", .7); game.hud.toast("뒷문 열쇠를 찾았어요")
		"open": act = ""; _unlock()
		"boom": act = ""; fuse = 4.0; game.heist.kit.boom -= 1; game.hud.toast("물러서세요!")
		"take": _take(); game.heist.carry.own += 1; if left < 1 or game.heist.carry.own >= game.heist.cap(): act = ""; game.hud.toast("돈을 다 챙겼어요. 경찰을 따돌리세요" if left < 1 else "가방이 가득 찼어요. 경찰을 따돌리세요")
func _take() -> void:
	left -= 1; var H: Heist = game.heist; if H.carry.is_empty(): H.carry = {n = 3, sum = 0, ghost = false, who = H.with_me(), own = 0}
	H.carry.sum += WORTH; Sfx.play("cloth", .8); Sfx.play("coin", .35)
func _unlock() -> void:
	if radio > 0: radio = minf(radio, 8.0)
	want = 1.0; rec.last = game.clock; Sfx.at("shopdoor", Vector3(c.x, c.y + 1.4, c.z), .9, .7); if paid: return
	paid = true; game.hud.toast("뒷문이 열렸어요. 돈을 담으세요")
func _blast() -> void:
	var v := _world(0, -3.5); var o := Vector3(v.x, c.y + 1.4, v.y); Sfx.at("boom", o, 1.0, 1.0, 30); game.grime.blast(o, 7.0); game.shake = 1.0; left = maxi(1, left - 3); _unlock(); open_ = 1.0
	for k in 26: game.puff(o, Vector3(randf() - .5, randf() * .8, randf() - .5) * 9, .5, 3.0, .9, Color(.25, .23, .21, .6) if k % 3 else Color(3.5, 1.6, .4))
	for p in game.people.list: var d := Vector2(p.x, p.z).distance_to(v); if d < 4.5 and p.down <= 0 and not p.hidden: (game.harm(46.0 * (1 - d / 5.5)) if p == game.me else null); game.people.knock(p, (p.x - v.x) / (d + .1) * 6, (p.z - v.y) / (d + .1) * 6, .9)
func _crew(dt: float) -> void: # 함께 온 부하도 세 다발씩 나른다
	_pal_t -= dt; if _pal_t > 0 or left < 1 or game.heist.carry.is_empty(): return
	_pal_t = .8
	for k in game.crew.body: var p = game.crew.body[k]; if _pals.get(k, 0) < Heist.HAND and not p.ko and Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) < 11: _pals[k] = _pals.get(k, 0) + 1; _take(); return

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	_t += dt; _warn = maxf(0, _warn - dt * .5)
	if game.state == "title": return
	if c == null:
		if legs.size(): at = fposmod(at + VAVG * dt, length)
		if fmod(_t, .4) < dt and game.hour >= HOURS[0] and game.hour < HOURS[1] and not resting() and game.active < 0: (plan() if legs.is_empty() else _make())
		return
	if c not in game.cars.list: c.gone = true
	if c.gone: _lost(); return
	if st == "halt" and left > 0 and not c.dead and c != game.car: c.hp = maxf(c.hp, 320.0) # 두꺼운 철판: 세워 둔 동안 빗나간 총알과 경찰차에 타 버리지 않는다
	if c.dead and left > 0 and st != "": left = 0; act = ""; fuse = -1.0; rec.last = game.clock; game.hud.toast("돈이 모두 타 버렸어요"); if st != "halt": st = "halt"; _freeze()
	for i in men.size(): if not _fell.has(i) and is_instance_valid(men[i]) and men[i].ko: _fell[i] = Vector2(men[i].x, men[i].z)
	if radio > 0: radio -= dt; if radio <= 0: _call()
	open_ = move_toward(open_, want, dt * 1.6); var d := _dist()
	match st:
		"run":
			if c.flat and d < 110: alarm(); return
			if d > 320 or d > 240 and not game.on_screen(c.x, c.z): clear(); return
		"load": _loading(dt)
		"flee": _fleeing(dt)
		"halt":
			if c != game.car and c.mode == "park": c.brake = 1.0; c.hand = true; if absf(c.speed()) < .6: c.vx = 0; c.vz = 0
			if fuse > 0: fuse -= dt; Sfx.play("tap", .5, 1.6) if int(fuse * 3) != int((fuse + dt) * 3) else null; if fuse <= 0: _blast()
			if open_ > .9: _crew(dt)
			if c == game.car and game.stars > 0 and left > 0 and not c.dead: game.last_seen = Vector2(game.px, game.pz); game.unseen = 0; _tell("track", "수송차에는 추적 장치가 있어요. 돈을 꺼내 다른 차로 달아나세요")
			if d > 260 and not game.on_screen(c.x, c.z): _lost(); return
	if c == null: return
	if act != "": _doing(dt)
	if st == "run" and d < 70 and _free() and game.stars == 0: _tell("see", "현금 수송차예요. 쫓아가서 세우면 돈을 빼앗을 수 있어요")
	_show()
func _tell(k: String, s: String) -> void: if not _told.has(k): _told[k] = true; game.hud.toast(s)
func _lost() -> void:
	if not paid: rec.last = game.clock - REST + 14.0
	clear()
func drop() -> void: if c and st in ["flee", "halt"]: _lost() ## 쓰러지거나 잡혔다
func bar() -> Array:
	if act != "": return [{key = "열쇠 찾는 중", open = "뒷문 여는 중", boom = "폭약 붙이는 중", take = "담는 중  %d/%d" % [int(game.heist.carry.get("own", 0)), game.heist.cap()]}[act], act_p]
	if fuse > 0: return ["폭발 %d" % ceili(fuse), fuse / 4.0, true]
	if st == "flee" and _dist() < 120: return [("경찰까지 %d초  ·  " % ceili(radio) if radio > 0 else "") + "수송차가 버티는 힘" + ("  ·  바퀴 %d개 터짐" % Pursuit.count(c) if c.flat else ""), clampf(grit / 100.0, 0, 1), grit < 35]
	if st == "halt" and radio > 0: return ["경찰 도착까지 %d초" % ceili(radio), 1.0 - radio / 45.0, radio < 10]
	return []

# ---------- 장물 창고 화면 ----------
func shop(S: Shops) -> Array:
	plan(); var o := []; var on: bool = out(); var when := "%d시간 뒤에 다시 나와요" % ceili(rec.last + REST - game.clock) if resting() else "낮 8시부터 저녁 8시까지 은행 세 곳을 돌아요" if not on else "지금 돌고 있어요. 저녁 8시에 들어가요"
	o.append({n = "%s  현금 수송차  $%s" % [Rank.stars(3), game.hud.won(STACKS * WORTH)], d = when, p = -1, f = func(): pass})
	var has: bool = game.clock < tip and on; o.append({n = "지금 어디 있는지 알아보기", d = "지도에 수송차가 보여요" if has else "오늘 수송차가 들어갈 때까지 지도에 보여요", p = -1 if has or not on else TIP, on = has, f = func(): if not has and on and S.pay(TIP): tip = game.clock + HOURS[1] - game.hour; S.note = "지도에 수송차를 표시했어요"})
	var n: int = game.heist.kit.get("spike", 0); o.append({n = "못판" + (" ×%d" % n if n else ""), d = "수송차 앞길에서 깔면 바퀴가 터져요. 세 개까지", p = 200 if n < 3 else -1, on = n > 0, f = func(): if n < 3 and S.pay(200): game.heist.kit.spike = n + 1})
	o.append({n = "세우는 법", d = "들이받기, 바퀴 쏘기, 앞을 막기. 은행 앞에 서 있을 때는 뒷문이 열려 있어요", p = -1, f = func(): pass}); return o

# ---------- 모양: 열린 뒷문과 짐칸 ----------
func _build() -> void:
	_bay = Node3D.new(); add_child(_bay); _bay.visible = false; var g := Geo.new(); var w := Color("#3d413f"); var dk := Color("#1d201f"); var z0 := -3.10; var z1 := -.5; var zm := (z0 + z1) / 2; var l := z1 - z0
	g.box(0, .80, zm, 1.74, .04, l, dk); g.box(0, 2.46, zm, 1.74, .04, l, w); g.box(.87, .84, zm, .03, 1.64, l, w); g.box(-.87, .84, zm, .03, 1.64, l, w); g.box(0, .84, z1, 1.74, 1.64, .03, w.darkened(.15))
	for s in [1.0, -1.0]: g.box(s * .69, .84, -1.92, .36, .20, 1.14, w) # 바퀴집
	for s in [1.0, -1.0]: for y in [1.30, 1.78]: g.box(s * .66, y, zm + .15, .38, .03, l - .4, dk); g.box(s * .475, y + .03, zm + .15, .02, .07, l - .4, dk) # 선반
	var m := MeshInstance3D.new(); m.mesh = g.mesh(Geo.mat({roughness = .6})); _bay.add_child(m)
	var L := Geo.new(); L.box(0, 2.43, zm, .10, .02, 1.3, Color.WHITE); var lm := MeshInstance3D.new(); lm.mesh = L.mesh(Geo.mat({shading_mode = 0, albedo_color = Color(1.5, 1.45, 1.3)})); _bay.add_child(lm)
	for s in [1.0, -1.0]: # 문 두 짝. 경첩이 바깥쪽
		var d := Geo.new(); d.box(-s * .435, 0, 0, .86, 1.70, .07, Color("#868b87")); d.box(-s * .435, .06, .045, .76, 1.56, .03, w); d.box(-s * .44, 1.14, -.04, .40, .26, .02, Color("#0b0c0c")); d.box(-s * .70, .05, -.06, .035, 1.6, .035, Color("#c9ced0")); d.box(-s * .78, .48, -.06, .05, .05, .05, Color("#1a1b1b"))
		var n := MeshInstance3D.new(); n.mesh = d.mesh(Geo.mat({roughness = .45, metallic = .1})); n.position = Vector3(s * .875, .80, -3.13); _bay.add_child(n); _leaf.append(n)
	var p := Geo.new() # 돈가방: 배가 부른 자루와 손잡이
	p.box(0, 0, 0, .30, .20, .50, Color("#6d6349")); p.box(0, .03, 0, .34, .13, .46, Color("#7a6f53")); p.box(0, .20, 0, .05, .03, .44, Color("#20261f")); p.box(.06, .22, 0, .015, .05, .20, Color("#16191a")); p.box(.172, .06, 0, .004, .06, .16, Color("#d9d3bd")); var bm := p.mesh(Geo.mat({roughness = .9}))
	for i in STACKS: var n := MeshInstance3D.new(); n.mesh = bm; var s := 1.0 if i % 2 else -1.0; n.position = [Vector3(s * .66, 1.33, -2.45 + (i / 2) * .62), Vector3(s * .66, 1.81, -2.45 + (i / 2 - 3) * .7)][0 if i < 6 else 1]; n.rotation.y = (i % 3 - 1) * .1; _bay.add_child(n); _cash.append(n)
func _show() -> void:
	var on := open_ > .01; _bay.visible = on and _dist() < 90; game.cars.skin_of("armor").set_shader_parameter("bay", 1.0 if on else 0.0); if not on: return
	_bay.global_transform = Transit._T(c); var a := smoothstep(0, 1, open_) * 1.9; _leaf[0].rotation.y = a; _leaf[1].rotation.y = -a; for i in STACKS: _cash[i].visible = i >= STACKS - left

func pack() -> Dictionary: var d := rec.duplicate(); d.tip = tip; return d
func unpack(d: Dictionary) -> void: clear(); act = ""; rec = {last = float(d.get("last", -1e6)), n = int(d.get("n", 0)), best = int(d.get("best", 0))}; tip = float(d.get("tip", -1e6))
