class_name Transit
extends Node3D
## 시내버스: 노선 세 개, 정류장, 타고 내리는 사람들. 버스는 시간표대로 가상으로 돌다가, 내 근처에서는 진짜 차가 된다

const WAY := [ ## 노선이 차례로 지나는 곳
	[Vector2(-900, -210), Vector2(20, -110), Vector2(162, 311), Vector2(-36, 292), Vector2(-406, 74)],
	[Vector2(110, 320), Vector2(720, 420), Vector2(1050, 190), Vector2(800, -430), Vector2(300, -340), Vector2(20, -60)],
	[Vector2(-60, -131), Vector2(-60, -860), Vector2(20, -1200), Vector2(520, -900), Vector2(300, -340)]]
const NAMES := ["M1 크로스타운", "M2 항구 순환", "M3 업타운"]; const COL := ["#5aa9ff", "#ff5f9e", "#6fd68a"]; const HEAD := 640.0; const VAVG := 7.5; const FARE := 2
const FLOOR := .36; const DOOR := [[3.62, 4.78], [-1.32, -.12]]
## 앉는 자리 [x, z, 바닥 높이] (버스 좌표, +z가 앞, 오른쪽이 -x)
const SEATS := [[-.97, 1.45, 0.0], [.97, .66, 0.0], [.53, -.92, 0.0], [.97, 1.45, 0.0], [-.53, .66, 0.0], [.97, -1.71, 0.0], [-.97, -2.85, .41], [.53, -2.85, .41], [.97, -.13, 0.0], [-.53, -3.60, .41]]
static var routes := []; static var stops := [] ## 노선 {legs, len, stops}, 정류장 {e, s, side, v, yaw, name}
var st: Street; var game; var fleet := [] ## 버스 {r, at 노선 위의 거리, c 진짜 차}
var wait := {} ## 정류장 번호 -> 기다리는 사람들
var ride := {} ## 내가 탄 버스 {b, seat, bell}
var _t := 0.0

# ---------- 노선 ----------
## 큰길을 따라 가는 가장 짧은 길. 온 방향으로 되돌아가지 않는다. from: [길, 방향]
static func _key(e: int, d: float) -> int: return e * 2 + (1 if d > 0 else 0)
static func _path(from: Array, goal: int) -> Array:
	var dist := {}; var prev := {}; var heap := [[0.0, from[0], from[1]]]; dist[_key(from[0], from[1])] = 0.0
	while heap.size():
		var b := 0; for i in heap.size(): if heap[i][0] < heap[b][0]: b = i
		var q: Array = heap[b]; heap[b] = heap[-1]; heap.pop_back(); var k: int = _key(q[1], q[2]); if q[0] > dist[k]: continue
		var e: World.Edge = World.edges[q[1]]; var n: int = e.b if q[2] > 0 else e.a
		if n == goal:
			var o := [[q[1], q[2]]]; while prev.has(k): var pv: Array = prev[k]; o.push_front(pv); k = _key(pv[0], pv[1])
			return o
		var d0: Vector2 = -World.out_dir(e, n)
		for i: int in World.adj[n]:
			var g: World.Edge = World.edges[i]; if g == e or g.one or g.k not in ["main", "bridge", "st"] or g.w < 6.0 or g.dirt or Works.by.has(i): continue
			var c := d0.dot(World.out_dir(g, n)); if c < -.45: continue
			var w: float = q[0] + g.len * (1.0 if g.k != "st" else 2.6) + (60.0 if c < .5 else 0.0); var nd := 1.0 if g.a == n else -1.0; var kk: int = _key(i, nd)
			if w < dist.get(kk, 1e18): dist[kk] = w; prev[kk] = [q[1], q[2]]; heap.append([w, i, nd])
	return []
static func plan() -> void:
	if routes.size(): return
	Works.plan(); var hub := {} # 큰길이 만나는 교차로
	for e: World.Edge in World.edges: if e.k == "main" and not World.out(e.p[0].x, e.p[0].y): hub[e.a] = true; hub[e.b] = true
	var close := func(v: Vector2) -> int:
		var b := -1
		for n in hub: if b < 0 or World.nodes[n].distance_squared_to(v) < World.nodes[b].distance_squared_to(v): b = n
		return b
	for r in WAY.size():
		var P: Array = WAY[r].map(func(v): return close.call(v)); var first := -1
		for i: int in World.adj[P[0]]: var g: World.Edge = World.edges[i]; if g.k == "main" and not g.one and (first < 0 or World.nodes[g.other(P[0])].distance_to(WAY[r][1]) < World.nodes[World.edges[first].other(P[0])].distance_to(WAY[r][1])): first = i
		var cur := [first, 1.0 if World.edges[first].a == P[0] else -1.0]; var legs := [cur]; var ok := true
		for q in range(1, P.size() + 1):
			var o := _path(cur, P[q % P.size()]); if o.is_empty(): ok = false; break
			legs.append_array(o.slice(1)); cur = legs[-1]
		if ok and legs[-1][0] != first: # 처음 길로 이어 고리를 닫는다
			var e0: World.Edge = World.edges[first]; var o := _path(cur, e0.b if legs[0][1] > 0 else e0.a); var i := o.find([first, legs[0][1]]); ok = i > 0
			if ok: legs.append_array(o.slice(1, i))
		if not ok: push_warning("버스 노선 %d를 잇지 못했다" % r); continue
		var R := {legs = [], len = 0.0, stops = [], i = r}
		for l in legs: var e: World.Edge = World.edges[l[0]]; R.legs.append({e = e, dr = l[1], s0 = R.len}); R.len += e.len
		var last := -400.0
		for l in R.legs:
			var e: World.Edge = l.e; var a := Cars.cut_of(e, 0 if l.dr > 0 else 1) + 24; var b := e.len - Cars.cut_of(e, 1 if l.dr > 0 else 0) - 20; var q := maxf(a, last + 270 - float(l.s0)); if e.k == "bridge" or q > b or q < a: continue
			var L := Cars.lane_at(e, l.dr, q, e.w + 1.5); var v: Vector2 = L[0]; if not World.dry(v.x, v.y) or World.sdf(v.x, v.y) < .4 or not World.on_way(v.x, v.y, 90.0).is_empty(): continue
			var s: float = q if l.dr > 0 else e.len - q; var id := -1; for i in stops.size(): if stops[i].e == e and stops[i].side == l.dr and absf(stops[i].s - s) < 60: id = i; s = stops[i].s; q = s if l.dr > 0 else e.len - s
			if id < 0: id = stops.size(); stops.append({e = e, s = s, side = l.dr, v = v, d = L[1], i = id, name = World.district_name(v.x, v.y), routes = []})
			stops[id].routes.append(r); R.stops.append({at = l.s0 + q, q = q, leg = R.legs.find(l), id = id}); last = l.s0 + q
		routes.append(R)
static func near_stop(v: Vector2) -> float:
	var b := 1e9; for s in stops: b = minf(b, s.v.distance_squared_to(v))
	return sqrt(b)
## 정류장: 부딪히는 것과 자리만 (Builder가 부른다)
static func build(b: Builder, s: Dictionary) -> void:
	b._at(s.e, s.s, s.side); var S: float = s.side; b.box_col(0, S * 9.87, 4.2, .12, 2.5); b.box_col(-S * -2.05, S * 9.1, .16, 1.24, 2.5); b.circle_col(S * 3.6, S * 8.5, .1, 2.8)
	b.posts.append({k = "stop", x = 0.0, z = S * 9.13, yaw = PI if S > 0 else 0.0, stop = s.i}); b.end()

func setup() -> void:
	for r in routes: var n := maxi(1, roundi(r.len / HEAD)); for k in n: fleet.append({r = r, at = r.len * k / n, c = null, open = 0.0, want = 0.0, dwell = 0.0, next = 0, riders = [], full = false, leg = 0, done = -1})

## 노선 위의 거리 -> [길, 방향, 그 길에서 간 거리, 몇 번째 길]
func _on(r: Dictionary, at: float) -> Array:
	at = fposmod(at, r.len); var i := 0; while i < r.legs.size() - 1 and r.legs[i + 1].s0 <= at: i += 1
	return [r.legs[i].e, r.legs[i].dr, at - r.legs[i].s0, i]
func _next(b: Dictionary) -> Dictionary: ## 다음 정류장
	for s in b.r.stops: if s.at > b.at - 3 and s.at != b.done: return s
	return b.r.stops[0]

func scan() -> void:
	if game.me.inside and not ride: return
	var me := Vector2(game.px, game.pz)
	for b in fleet:
		if b.c: continue
		var L := _on(b.r, b.at); var l := Cars.lane_at(L[0], L[1], L[2], L[0].lane()); var d: float = l[0].distance_to(me); if d > 215 or d < 45 or d < 130 and game.on_screen(l[0].x, l[0].y): continue
		if L[2] < Cars.cut_of(L[0], 0 if L[1] > 0 else 1) + 7 or L[0].len - L[2] < 20 or game.cars.list.any(func(o): return absf(o.x - l[0].x) < 12 and absf(o.z - l[0].y) < 12): continue
		var c: Cars.Car = game.cars.make("bus", l[0].x, l[0].y, atan2(l[1].x, l[1].y), "traffic", "#ffffff", L[0].y_at(L[2] if L[1] > 0 else L[0].len - L[2]) + .3); c.mission = true; c.bus = b; c.e = L[0]; c.dr = L[1]; c.s = L[2] if L[1] > 0 else L[0].len - L[2]; c.cruise = .85; b.c = c; b.leg = L[3]; b.open = 0.0; b.want = 0.0; b.dwell = 0.0; b.done = -1; b.riders = []; b.full = false; c.vx = l[1].x * 5; c.vz = l[1].y * 5; game.cars._pick_next(c)
	for b in fleet: # 승객은 창 안이 보일 만큼 가까울 때만 앉힌다
		if b.c == null: continue
		var d := Vector2(b.c.x - me.x, b.c.z - me.y).length()
		if d < 62 and not b.full:
			b.full = true; for i in 3 + randi() % 3: _sit(b, null)
		elif d > 80 and b.full and b.open < .02: b.full = false; _empty(b)
	for e: Dictionary in City.posts:
		if e.k != "stop" or wait.has(e.stop) or not st.live_(Vector2(e.x, e.z), 88): continue
		wait[e.stop] = {T = Street.T3(e.x, City.ground(e.x, e.z) - .14, e.z, e.yaw), l = []}; for i in [0, 1, 1, 2, 3][randi() % 5] if game.hour > 6 and game.hour < 23 else 0: _waits(e.stop, null)
	for k in wait.keys(): if not st.live_(stops[k].v, 105): _leave_stop(k)
	for k in wait: var W: Dictionary = wait[k]; for p in W.l: st._still.append([Vector2(p.x, p.z), .32])

func _leave_stop(k: int) -> void:
	for p in wait[k].l: st.release(p)
	wait.erase(k)
## 정류장에서 기다리는 자리: 긴 의자 셋, 서 있는 자리 셋
const SPOT := [[.95, -.36, 1], [-.45, -.36, 1], [.25, .15, 0], [-1.2, .30, 0], [1.6, .28, 0]]
func _waits(k: int, p: People.Person) -> void:
	var W: Dictionary = wait[k]; var used: Array = W.l.map(func(q): return q.duty.i); var i := randi() % SPOT.size(); if W.l.size() >= 4: return
	while i in used: i = (i + 1) % SPOT.size()
	var v: Vector3 = W.T * Vector3(SPOT[i][0], 0, SPOT[i][1]); if p == null: p = st.person(Vector2(v.x, v.z), W.T.basis.get_euler().y)
	p.duty = {k = "wait", stop = k, i = i, m = ["", "tel", ""].pick_random()}; p.act = {}; p.carry = ""; W.l.append(p)
func _sit(b: Dictionary, p: People.Person) -> bool:
	var used: Array = b.riders.map(func(q): return q.duty.seat); if ride and ride.b == b: used.append(ride.seat)
	for i in SEATS.size():
		if i in used: continue
		if p == null: p = st.person(Vector2(b.c.x, b.c.z), b.c.yaw, b.c.y)
		p.duty = {k = "ride", fix = true, bus = b, seat = i, t = randf() * 9}; p.act = {}; p.carry = ""; b.riders.append(p); return true
	return false
func _drop(b: Dictionary) -> void: ## 진짜 차를 거둔다
	_empty(b); b.c = null
func _empty(b: Dictionary) -> void:
	for p in b.riders: p.gone = p.gone or p.down <= 0; p.duty = {}
	b.riders = []

# ---------- 몰기 ----------
## cars.gd가 묻는다: 다음에 갈 길
func pick(c: Cars.Car) -> void:
	var b: Dictionary = c.bus; var L: Array = b.r.legs; var i: int = b.leg
	for q in 3: if L[(i + q) % L.size()].e == c.e and L[(i + q) % L.size()].dr == c.dr: b.leg = (i + q) % L.size(); break
	var n: Dictionary = L[(b.leg + 1) % L.size()]; c.ne = n.e; c.nd = n.dr
## 정류장 앞에서 길가로 붙어 서고, 문을 닫은 뒤 떠난다 [차로, 빠르기]
func pace(c: Cars.Car, q: float, look: float, off: float) -> Array:
	var b: Dictionary = c.bus; var s := _next(b); var lim := 99.0; var L: Dictionary = b.r.legs[b.leg]; b.at = L.s0 + q; if s.leg != b.leg: return [off, 11.0 if b.open < .02 else 0.0]
	var x: float = s.q - q; var a := x - look; if x > -30: off = lerpf(off, float(c.e.w) - 1.62, smoothstep(26, 9, a) * (1 - smoothstep(-6, -24, a) * float(b.dwell <= 0)))
	if x > 0: lim = clampf(x * .55 + .3, .0, 11.0)
	if x < .9 and x > -4 and b.dwell <= 0 and b.want == 0.0 and b.open < .02: b.want = 1.0; b.dwell = 6.5 + randf() * 2; b.held = 0.0; b.stop = s; Sfx.at("busair", Vector3(c.x, c.y + 1, c.z), .55, 1.0, 5); _alight(b, s)
	if b.want > 0 or b.open > .02: lim = 0.0
	return [off, lim]

func _alight(b: Dictionary, s: Dictionary) -> void:
	for p in b.riders.duplicate(): if randf() < .3: p.duty.out = randf() * 1.6 + 1.0
	if wait.has(s.id): for p in wait[s.id].l: p.duty.go = b; p.duty.w = .9 + randf() * 1.6 + wait[s.id].l.find(p) * .7

func tick(dt: float) -> void:
	for b in fleet:
		var c: Cars.Car = b.c
		if c == null: b.at = fposmod(b.at + VAVG * dt, b.r.len); continue
		if c.gone or c.dead or c == game.car or c not in game.cars.list: # 누가 몰고 갔거나 부서졌다
			c.bus = {}; c.mission = false
			for p in b.riders:
				st.release(p); var o := _world(c, Vector3(-2.0, 0, 4.2 if randf() < .5 else -.7)); p.x = o.x; p.z = o.z; p.flee = 6; p.fx = c.x; p.fz = c.z
			b.riders = []; b.c = null; b.at = fposmod(b.at + b.r.len * .5, b.r.len); if ride and ride.b == b: _off(c)
			continue
		var far := Vector2(c.x - game.px, c.z - game.pz).length(); if far > 300 or far > 235 and not game.on_screen(c.x, c.z): c.gone = true; c.bus = {}; _drop(b); continue
		b.open = move_toward(b.open, b.want, dt * 1.1)
		if b.dwell > 0:
			b.dwell -= dt; var busy: bool = wait.has(b.stop.id) and wait[b.stop.id].l.any(func(p): return p.duty.has("in")) or b.riders.any(func(p): return p.duty.get("out", -1.0) > -1.0 and p.duty.has("out"))
			b.held += dt; if b.dwell <= 0 and busy and b.held < 16: b.dwell = .3
			elif b.dwell <= 0: b.want = 0.0; b.done = b.stop.at; b.dwell = 0.0; _shut(b); Sfx.at("busair", Vector3(c.x, c.y + 1, c.z), .4, 1.12, 5)
	for k in wait: wait[k].l = wait[k].l.filter(func(p): return not p.gone and p.duty.get("k", "") == "wait") # 놀라 달아났거나 쓰러진 사람은 뺀다
	for b in fleet: if b.riders: b.riders = b.riders.filter(func(p): return not p.gone and p.duty.get("k", "") == "ride")
	_t -= dt
	if _t <= 0:
		_t = 3.0; if wait.size() and game.hour > 6 and game.hour < 23: # 지나가던 사람이 정류장으로 온다
			var k: int = wait.keys().pick_random(); for p: People.Person in game.people.list: if st.free_(p) and Vector2(p.x, p.z).distance_to(stops[k].v) < 16: _waits(k, p); break
	if ride: _riding(dt)

## 문이 닫힐 때 아직 못 내린 사람은 다음에, 내리던 사람은 길가로
func _shut(b: Dictionary) -> void:
	for p in b.riders.duplicate():
		if p.duty.has("x"): b.riders.erase(p); st.release(p)
		else: p.duty.erase("out")

static func _T(c: Cars.Car) -> Transform3D: return Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll * .5 + c.bank), Vector3(c.x, c.y + c.bob * .5, c.z))
static func _world(c: Cars.Car, v: Vector3) -> Vector3: return _T(c) * v
func _seat(p: People.Person, c: Cars.Car, i: int) -> void:
	var s: Array = SEATS[i]; var v := _world(c, Vector3(s[0], FLOOR + s[2], s[1] - .06)); p.x = v.x; p.z = v.z; p.yaw = c.yaw; p.yaw0 = c.yaw; p.hop = v.y - p.y; p.sit = .40; p.speed = 0

## 기다리는 사람과 탄 사람 (Street.drive가 부른다)
func drive(p: People.Person, dt: float) -> bool:
	var D: Dictionary = p.duty
	if D.k == "wait":
		if not wait.has(D.stop): st.release(p); return false
		var W: Dictionary = wait[D.stop]; var s: Array = SPOT[D.i]; var v: Vector3 = W.T * Vector3(s[0], 0, s[1]); var yaw: float = W.T.basis.get_euler().y
		if D.has("go"): # 앞문으로 탄다
			var b: Dictionary = D.go; if b.c == null or b.want == 0.0 or b.riders.size() > 8: D.erase("go"); D.erase("in"); return true
			D.w -= dt; if D.w > 0 or b.open < .8: return true
			p.sit = 0; p.act = {}; D["in"] = true; var door := _world(b.c, Vector3(-1.75, 0, 4.2)); var into := _world(b.c, Vector3(-.75, 0, 4.2)); var q := Vector2(into.x - p.x, into.z - p.z).length()
			if not D.has("at"):
				if st.walk(p, Vector2(door.x, door.z), b.c.yaw - PI / 2, dt, 1.4, .25): D.at = true
			else:
				p.hop = maxf(0, (b.c.y + FLOOR - p.y) * smoothstep(1.1, .55, q)); if st.walk(p, Vector2(into.x, into.z), b.c.yaw + PI / 2, dt, 1.0, .15): W.l.erase(p); _sit(b, p)
			return true
		if not D.get("there", false): D.there = st.walk(p, Vector2(v.x, v.z), yaw, dt); return true
		p.x = v.x; p.z = v.z; p.speed = 0; p.yaw = lerp_angle(p.yaw, yaw, minf(1, 6 * dt)); p.sit = .46 if s[2] else 0.0
		if D.m == "tel": Street.ease_(p, {r = Street.h(p, -.08, -.20, .30), pr = Vector3(-.7, -.9, -.2), tel = true, fist = .7, look = Vector2(.05, -.5)}, dt)
		elif s[2]: Street.ease_(p, {r = Street.h(p, -.10, -.46, .30), l = Street.h(p, .10, -.46, .30), fist = .5, look = Vector2(-.7 if sin(Time.get_ticks_msec() * .0004 + p.phase0) > .4 else .1, -.05)}, dt)
		else: p.act = {}
		return true
	var b: Dictionary = D.bus; if b.c == null: st.release(p); return false
	if D.has("out") and b.open > .9:
		D.out -= dt
		if D.out <= -1.0 or D.out <= 0: # 가운데 문으로 내린다
			p.sit = 0; p.act = {}; if not D.has("x"): D.x = -.55; var v0 := _world(b.c, Vector3(-.55, 0, -.72)); p.x = v0.x; p.z = v0.z; D.out = -.5
			D.out = -.5; var e := _world(b.c, Vector3(-2.3, 0, -.72)); var q := Vector2(e.x - p.x, e.z - p.z).length(); p.hop = maxf(0, (b.c.y + FLOOR - p.y) * smoothstep(.75, 1.25, q))
			if st.walk(p, Vector2(e.x, e.z), b.c.yaw - PI / 2, dt, 1.15, .2): b.riders.erase(p); st.release(p)
			return true
	_seat(p, b.c, D.seat); D.t += dt
	if fmod(D.t, 23) < 12: p.act = {r = Street.h(p, -.10, -.42, .30), l = Street.h(p, .10, -.42, .30), fist = .5, w = 1.0, look = Vector2(.7 * signf(SEATS[D.seat][0]) if fmod(D.t, 9) < 4 else 0.0, -.05)}
	else: p.act = {r = Street.h(p, -.06, -.24, .30), l = Street.h(p, .06, -.30, .28), tel = true, fist = .7, w = 1.0, look = Vector2(.05, -.5)}
	return true

# ---------- 내가 타기 ----------
func label() -> String:
	if ride: return "내리기" if _can_off() else "하차 벨" if not ride.bell else ""
	var b := _boardable(); return "" if b.is_empty() else "버스 타기 $%d" % FARE
func _can_off() -> bool: return ride.b.c != null and ride.b.open > .8
func _boardable() -> Dictionary:
	if game.car or game.me.inside or game.stars > 0: return {}
	for b in fleet:
		if b.c == null or b.open < .75 or b.want == 0.0: continue
		var v := _world(b.c, Vector3(-1.9, 0, 4.2)); if Vector2(v.x - game.px, v.z - game.pz).length() < 2.3: return b
	return {}
func use() -> void:
	if ride:
		if _can_off(): _off(ride.b.c)
		elif not ride.bell: ride.bell = true; Sfx.play("busding", .7); game.hud.toast("다음 정류장에서 내려요: %s" % stops[_next(ride.b).id].name)
		return
	var b := _boardable(); if b.is_empty(): return
	if game.cash < FARE: game.hud.toast("돈이 모자라요"); return
	var used: Array = b.riders.map(func(q): return q.duty.seat); var seat := -1; for i in [3, 5, 8, 0, 1, 2, 4, 6, 7, 9]: if i not in used: seat = i; break
	if seat < 0: game.hud.toast("자리가 없어요. 다음 버스를 타세요"); return
	game.cash -= FARE; Sfx.play("coin", .6); game.hud.toast("%s  -$%d" % [NAMES[b.r.i], FARE]); ride = {b = b, seat = seat, bell = false, told = -1, t = 0.0}; b.dwell = maxf(b.dwell, 1.5)
	var me: People.Person = game.me; me.duty = {k = "ride", bus = b}; me.act = {}; game.cam_yaw = b.c.yaw; game.cam_pitch = .05; ride.last = b.c.yaw; game.fight.aiming = false; game.save()
func _off(c: Cars.Car) -> void:
	var me: People.Person = game.me; ride = {}; me.duty = {}; me.act = {}; me.sit = 0; me.hop = 0
	for v in [Vector3(-2.2, 0, -.72), Vector3(-2.2, 0, 4.2), Vector3(-2.4, 0, 1.5), Vector3(2.4, 0, 1.5), Vector3(0, 0, -6.4)]:
		var o := _world(c, v); if City.hits(o.x, o.z, .34, c.y + .6).is_empty() or v.z < -6: me.x = o.x; me.z = o.z; me.y = City.ground(o.x, o.z, c.y); break
	game.px = me.x; game.pz = me.z; me.yaw = c.yaw - PI / 2; Sfx.play("step", .6); game._was_car = false
func quit() -> void: if ride: ride = {}; game.me.duty = {}; game.me.act = {}; game.me.sit = 0; game.me.hop = 0
func _riding(dt: float) -> void:
	var b: Dictionary = ride.b; var me: People.Person = game.me; if b.c == null: quit(); return
	if me.down > 0 or game.state != "play": _off(b.c); return
	ride.t += dt; _seat(me, b.c, ride.seat); me.y = City.ground(me.x, me.z, b.c.y); me.hop = _world(b.c, Vector3(0, FLOOR + SEATS[ride.seat][2], SEATS[ride.seat][1])).y - me.y; me.act = {r = Street.h(me, -.12, -.42, .28), l = Street.h(me, .12, -.42, .28), fist = .5, w = 1.0}; game.px = me.x; game.pz = me.z
	var s := _next(b); if b.dwell <= 0 and s.at != ride.told and ride.t > 3: ride.told = s.at; game.hud.toast("다음 정류장: %s" % stops[s.id].name)
	if ride.bell and b.dwell > 0 and b.open > .8: ride.bell = false; game.hud.toast("도착했어요. 내리세요"); b.dwell = maxf(b.dwell, 6.0)
## 차 안에서 보는 눈. 버스가 돌면 같이 돈다
func view(cam: Camera3D, tn: Vector2) -> bool:
	if not ride or ride.b.c == null: return false
	var c: Cars.Car = ride.b.c; game.cam_yaw = wrapf(game.cam_yaw - tn.x + angle_difference(ride.last, c.yaw), -PI, PI); ride.last = c.yaw; game.cam_pitch = clampf(game.cam_pitch + tn.y, -.5, .7)
	var s: Array = SEATS[ride.seat]; var p := _world(c, Vector3(s[0] * .55, FLOOR + s[2] + 1.52, s[1] - .78)); var f := Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); cam.position = p; cam.look_at(p + f); cam.fov = lerpf(cam.fov, 72, .1); game.cam_pos = p; return true

# ---------- 그리기 ----------
func pose() -> void:
	var idle = null; var bd := 1e9
	for c: Cars.Car in game.cars.list:
		if c.type != "bus": continue
		var T := _T(c); var d := T.origin.distance_to(st._eye); st.put("bus", T); var b: Dictionary = c.bus; var op: float = smoothstep(0, 1, b.open) if b else 0.0; var r: int = b.r.i if b else 0
		for q in 4: var left := q % 2 == 1; var wb := Basis(Vector3.UP, (-c.steer * .5 if q < 2 else 0.0) + (0.0 if left else PI)) * Basis(Vector3.RIGHT, (c.spin if left else -c.spin) * .66); st.put("buswheel", T * Transform3D(wb, Vector3(1.09 if left else -1.09, .50, 2.5 if q < 2 else -3.2)))
		for e in DOOR: st.put("busdoor", T * Transform3D(Basis(Vector3.UP, op * 1.45), Vector3(-1.225 - op * .05, .33, e[0]))); st.put("busdoor", T * Transform3D(Basis(Vector3.UP, PI - op * 1.45), Vector3(-1.225 - op * .05, .33, e[1])))
		st.sign_("r%d" % r, T * Transform3D(Basis(Vector3.RIGHT, -.03), Vector3(0, 2.655, 5.275)), .235); st.sign_("r%d" % r, T * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-1.262, 2.46, 2.4)), .2); st.sign_("r%d" % r, T * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.46, -5.33)), .2)
		if d < bd and not c.dead and c.driver: bd = d; idle = [T * Vector3(0, .8, -4.5), clampf(.85 - absf(c.speed()) * .05, .25, .85)]
	st.sound("busidle", idle[0] if idle and bd < 80 else null, idle[1] if idle else 0.0, 4.5)
	for k in wait:
		var W: Dictionary = wait[k]; var T: Transform3D = W.T; st.put("shelter", T); st.put("stoppole", T * Street.T3(-3.6, 0, .63)); for a in 2: st.sign_("bus", T * Street.T3(-3.6, 2.60, .63 + (.018 if a else -.018), 0.0 if a else PI), .60); st.sign_("map", T * Street.T3(-3.6, 1.52, .63 + (.019 if a else -.019), 0.0 if a else PI), .44)
		for a in 2: st.sign_("ad%d" % ((k + a) % 2), T * Street.T3(-2.05 + (.074 if a else -.074), 1.42, .02, PI / 2 if a else -PI / 2), 1.72)
