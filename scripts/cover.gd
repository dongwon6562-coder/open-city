class_name Cover
extends Node
## 엄폐: 벽, 담, 서 있는 차 뒤에 숨는다. 겨누거나 쏘면 몸을 내밀고, 놓으면 다시 숨는다.
## 면 하나 = {at 면의 가운데, n 면이 보는 쪽(사람이 서는 쪽), t 면을 따라가는 쪽, half 반길이, low 낮은가, car 차}

const OFF := .46
var game; var on := {}; var s := 0.0; var peek := 0.0; var side := 1.0
var _want := false; var _leave := 0.0; var _hold := 0.0; var _near := {}; var _nt := 0.0; var _was := Vector2.ZERO; var _idle := 0.0

static func shut(q: People.Person, from: Vector2) -> bool: ## from에서 쏜 총알을 숨은 곳이 막아 주나
	return q.hid and not q.cov.is_empty() and (from - Vector2(q.x, q.z)).normalized().dot(q.cov.n) < -.2

static func _faces(c: Vector2, u: Vector2, hu: float, v: Vector2, hv: float, low: bool, car, out: Array) -> void:
	for e in [[u, hu, v, hv], [-u, hu, v, hv], [v, hv, u, hu], [-v, hv, u, hu]]:
		if e[3] > .34: out.append({at = c + e[0] * e[1], n = e[0], t = e[2], half = e[3], low = low, car = car})

## 둘레의 숨을 수 있는 면들
func around(x: float, z: float, y: float, r: float) -> Array:
	var out := []
	if not game.me.inside:
		for c: Cars.Car in game.cars.list:
			if c == game.car or c.spec.has("cls") or absf(c.x - x) > r + 3 or absf(c.z - z) > r + 3 or absf(c.y - y) > 1.2 or Vector2(c.vx, c.vz).length() > .8: continue
			var f: Vector2 = c.fwd(); _faces(Vector2(c.x, c.z), f, c.spec.L / 2, Vector2(f.y, -f.x), c.spec.W / 2, c.spec.h < 1.6, c, out)
	var seen := {}; var G: float = City.CELL
	for a in range(floori((x - r) / G), floori((x + r) / G) + 1):
		for b in range(floori((z - r) / G), floori((z + r) / G) + 1):
			for k: City.Col in City.grid.get(Vector2i(a, b), []):
				if k.off or k.r > 0 or k.x0 > x + r or k.x1 < x - r or k.z0 > z + r or k.z1 < z - r or k.y0 > y + .4 or seen.has(k): continue
				seen[k] = true; var top := k.h - y
				if top > .75: _faces(Vector2(k.cx, k.cz), Vector2(k.co, -k.si), k.hx, Vector2(k.si, k.co), k.hz, top < 1.28, null, out)
	return out

static func stand(F: Dictionary, k: float) -> Vector2: return F.at + F.t * k + F.n * OFF
func room(v: Vector2, y: float) -> bool: return City.hits(v.x, v.y, .3, y + .5).is_empty() and not City.solid_at(v.x, v.y, y + .9, false)
func reach(F: Dictionary) -> float: return maxf(0, F.half - (.35 if F.low else .15))
## 높은 벽의 끝으로 몸을 내밀 수 있나
func open(F: Dictionary, sd: float, y: float) -> bool: var v := stand(F, sd * (F.half + .5)); var w: Vector2 = F.at + F.t * sd * (F.half + .6) - F.n * .8; return room(v, y) and not City.solid_at(w.x, w.y, y + 1.3, false)

func find() -> Dictionary: ## 플레이어 앞의 숨을 자리
	var me: People.Person = game.me; var o := Vector2(me.x, me.z); var f := Vector2(sin(me.yaw), cos(me.yaw)); var best := 1e9; var b := {}
	for F in around(o.x, o.y, me.y, 2.2):
		var d: Vector2 = o - F.at; var dn: float = d.dot(F.n); var dt: float = d.dot(F.t)
		if dn < -.1 or dn > 1.7 or absf(dt) > F.half + .4: continue
		var sc: float = dn + maxf(0, absf(dt) - F.half) + (1 + f.dot(F.n)) * .5
		if sc < best and room(stand(F, clampf(dt, -reach(F), reach(F))), me.y): best = sc; b = F
	return b
func can() -> bool: ## 숨기 버튼을 보일까 (0.15초마다 새로 찾는다)
	if not on.is_empty(): return true
	if game.car or game.saddle.on or game.state != "play" or game.me.down > 0 or game.me.air or game.sights.ride or not (game.fight.is_gun(game.fight.weapon) or game.stars > 1 or game.fight.in_fight()): return false
	if Time.get_ticks_msec() > _nt: _nt = Time.get_ticks_msec() + 150; _near = find()
	return not _near.is_empty()

func toggle() -> void:
	if not on.is_empty(): leave(); return
	var F := find(); if F.is_empty(): return
	var me: People.Person = game.me; on = F; s = clampf((Vector2(me.x, me.z) - F.at).dot(F.t), -reach(F), reach(F)); side = 1.0 if s >= 0 else -1.0; peek = 0; _leave = 0; _hold = 0; _idle = 0; game.board = null; me.guard = false
	if F.car: _was = Vector2(F.car.x, F.car.z)
	Sfx.play("cloth", .9, .8); Sfx.buzz(20, .4)
func leave() -> void:
	if on.is_empty(): return
	on = {}; peek = 0; game.me.hid = false; game.me.cov = {}; game.mv = Vector2.ZERO
func shoulder() -> float: ## 카메라가 어느 어깨 너머로 볼까
	if on.is_empty() or on.low: return 1.0
	return 1.0 if on.t.dot(Vector2(-cos(game.cam_yaw), sin(game.cam_yaw))) * side > 0 else -1.0

func tick(dt: float) -> void: ## 숨어 있는 동안 _walk 대신 부른다
	var me: People.Person = game.me; var F := on; var H = game.hud; var C = F.car
	if game.car or game.saddle.on or me.down > 0 or me.air or C and (C.gone or C == game.car or Vector2(C.x, C.z).distance_to(_was) > .5): leave(); return
	var st: Vector2 = H.stick; var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var d := f * -st.y + Vector2(-f.y, f.x) * st.x; var gun: bool = game.fight.is_gun(game.fight.weapon)
	_leave = _leave + dt if d.dot(F.n) > .5 or H.sprint and d.length() > .5 and absf(d.dot(F.t)) < .7 else 0.0
	if _leave > .14: leave(); return
	_hold = maxf(0, _hold - dt); if gun and (H.fire or game.fight.queued > 0): _hold = .4
	var can_: bool = game.fight.mag.get(game.fight.weapon, 0) > 0 and game.fight.reload <= 0
	_want = gun and can_ and (game.fight.aiming or _hold > 0); var L := reach(F); var off := 0.0; var al := d.dot(F.t)
	if _want and not F.low: # 가까운 모서리로 가서 옆으로 내민다. 모서리가 멀거나 막혔으면 벽에서 떨어진다
		var a := 1.0 if s >= 0 else -1.0
		if not open(F, a, me.y): a = -a
		if not open(F, a, me.y) or L - a * s > 2.4: leave(); return
		side = a; s = move_toward(s, a * L, 5.0 * dt); if absf(s - a * L) < .2: off = a * (.62 + .15)
	elif not _want and absf(al) > .2 and me.stag <= 0: s = clampf(s + al * 2.3 * dt, -L, L); side = signf(al)
	peek = move_toward(peek, 1.0 if _want and (F.low or off != 0) else 0.0, dt * 6.5); var to: Vector2 = stand(F, s) + F.t * off * peek; var o := Vector2(me.x, me.z); var v: Vector2 = (to - o).limit_length(5.0 * dt)
	if v != Vector2.ZERO and City.solid_at(o.x + v.x, o.y + v.y, me.y + .9, false) and not City.solid_at(o.x, o.y, me.y + .9, false): v = Vector2.ZERO; s = clampf((o - F.at).dot(F.t), -L, L) # 벽을 따라가다 맞붙은 옆 건물 속으로 들어가지 않게
	me.x += v.x; me.z += v.y; me.speed = v.length() / maxf(dt, .001) if v.length() > .004 else 0.0; if me.speed > .05: game.people.pace(me, me.speed, dt)
	game.mv = Vector2.ZERO; me.cov = F; me.hid = peek < .5; me.duck = move_toward(me.duck, 1.0 - peek if F.low else .15 * (1 - peek), dt * 6.5)
	if me.hid: me.stance = 0; me.yaw = lerp_angle(me.yaw, atan2(-F.n.x, -F.n.y) if F.low else atan2(F.n.x, F.n.y), minf(1, 12 * dt))
	_idle = _idle + dt if me.hid else 0.0
	if gun and _idle > .7 and game.fight.reload <= 0 and game.fight.mag[game.fight.weapon] < Fight.WEAPONS[game.fight.weapon].mag * .5 and game.fight.ammo[game.fight.weapon] > 0: game.fight.reload = Fight.WEAPONS[game.fight.weapon].load; Sfx.play("reload") # 숨은 동안 알아서 갈아 끼운다
