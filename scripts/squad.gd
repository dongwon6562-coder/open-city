class_name Squad
extends Node
## 총을 든 경찰과 악당의 머리: 차나 벽 뒤에 숨고, 번갈아 내밀어 쏘고, 한 명이 돌아가는 동안 나머지가 엄호한다
## p.sq = {st 하는 일(think go hide peek), t 남은 시간, spot 자리, n 내민 횟수, ban 숨을 곳이 없어 그냥 싸우는 시간}

## 총마다 한 발의 피해 배수, 한 번 내밀 때 쏘는 수, 발 사이
const HARM := {smg = .42, shotgun = 1.5, rifle = 1.7}
const SHOTS := {smg = [5, 7], shotgun = [1, 2], rifle = [1, 1]}
const GAP := {smg = .10, shotgun = .85, rifle = .9}
const SAY := {flank = ["엄호해! 옆으로 돈다!", "내가 돌아갈게!", "왼쪽 막아, 돌아간다!"], hide = ["숨어!", "엄폐해!"], load = ["장전!", "탄창 간다!"]}
var game; var _frame := -1

func _count(st: String, but: People.Person) -> int:
	var n := 0
	for q in game.people.list: if q != but and not q.ko and q.down <= 0 and q.sq.get("st", "") == st: n += 1
	return n
func drop(p: People.Person, dt := 1.0) -> bool: p.hid = false; p.cov = {}; p.duck = move_toward(p.duck, 0, dt * 5); return false
func _say(p: People.Person, k: String) -> void: if randf() < .6: p.say = SAY[k].pick_random(); p.say_t = 1.8

## true면 여기서 다 정했다. false면 전처럼 트인 곳에서 싸운다
func tick(p: People.Person, tg: People.Person, dmg: float, dt: float) -> bool:
	if p.sq.is_empty(): p.sq = {st = "think", t = randf() * .3, spot = {}, n = 0, ban = 0.0, path = PackedVector2Array(), pt = 0.0, tm = 0.0, lost = 0.0, shots = 0, flank = false, last = Vector2.ZERO, dodge = 0.0, cl = false, ct = 0.0}
	var q := p.sq; var o := Vector2(p.x, p.z); var T := Vector2(tg.x, tg.z); var l := o.distance_to(T); q.t -= dt; q.ban -= dt
	if not p.inside and City.solid_at(o.x, o.y, p.y + .9, false): o = City.way_out(o.x, o.y, p.y); p.x = o.x; p.z = o.y; q.st = "think"; q.spot = {}; q.t = 0.0 # 차에 밀리거나 거리가 바뀌어 벽 속에 남았을 때
	if q.ban > 0 or l > 48 or l < 3.0: q.st = "think"; q.spot = {}; return drop(p, dt)
	p.speed = 0; p.aim = false; p.weapon = p.weapon if game.fight.is_gun(p.weapon) else "pistol"
	if q.st == "think":
		drop(p, dt); p.yaw = lerp_angle(p.yaw, atan2(T.x - o.x, T.y - o.y), minf(1, 9 * dt))
		if q.t > 0 or _frame == Engine.get_physics_frames(): return true
		_frame = Engine.get_physics_frames(); q.spot = best(p, T, q.flank)
		if q.spot.is_empty():
			if q.flank: q.flank = false; q.t = .1; return true
			q.ban = randf_range(2.5, 4.0); return false
		q.st = "go"; q.tm = 0.0; q.pt = 0.0; q.last = o; q.dodge = 0.0; q.path = PackedVector2Array(); return true
	var S: Dictionary = q.spot; var F: Dictionary = S.F
	if F.car and (F.car.gone or F.car == game.car or Vector2(F.car.x, F.car.z).distance_to(S.was) > .7) or (T - (S.at as Vector2)).normalized().dot(F.n) > -.12: q.st = "think"; q.t = randf_range(0, .25); q.flank = false; return drop(p, dt) or true # 숨은 곳이 더는 막아 주지 않는다
	if q.st == "go":
		drop(p, dt); q.tm += dt; var to: Vector2 = S.at - o
		if to.length() < .4: q.st = "hide"; q.t = randf_range(.4, 1.1); q.flank = false; q.lost = 0.0; return true
		if q.tm > 9: q.ban = 2.0; return false
		q.pt -= dt; q.dodge -= dt
		if q.pt <= 0:
			q.pt = .8; if o.distance_to(q.last) < .6 and q.tm > .7: q.dodge = .45; q.side = 1.0 if randf() < .5 else -1.0
			q.last = o; q.path = PackedVector2Array() if not City.blocked(o.x, o.y, S.at.x, S.at.y, .7, p.y, p.y) else City.route(o.x, o.y, S.at.x, S.at.y)
		q.path = City.trim(q.path, o.x, o.y, p.y) if q.path.size() else q.path; var go: Vector2 = (q.path[0] - o).normalized() if q.path.size() > 1 else to.normalized()
		if q.dodge > 0: go = go.rotated(1.25 * q.side)
		p.yaw = lerp_angle(p.yaw, atan2(go.x, go.y), minf(1, 11 * dt)); p.speed = 5.6; game.people.pace(p, 5.6, dt); game.people.move(p, go.x, go.y, 5.6, dt); return true
	# 자리에 있다: 높은 벽이면 모서리 밖으로 한 발 나온다
	var out: bool = q.st == "peek"; var at: Vector2 = S.out if out else S.at; var v := at - o
	if v.length() > .06: var sp := minf(3.4, v.length() / dt); p.speed = sp; game.people.pace(p, sp, dt); v = v.normalized(); game.people.move(p, v.x, v.y, sp, dt)
	p.cov = F; p.duck = move_toward(p.duck, 1.0 if F.low and not out else 0.0, dt * 5.5); p.hid = not out if F.low else not out and v.length() < .3 or not out; p.aim = out
	p.yaw = lerp_angle(p.yaw, atan2(T.x - o.x, T.y - o.y), minf(1, 10 * dt)); q.ct -= dt
	if q.ct <= 0: q.ct = .25; q.cl = not City.blocked(S.out.x, S.out.y, T.x, T.y, 1.3, p.y, tg.y); q.lost = 0.0 if q.cl else q.lost + .25
	var moving := _count("go", p)
	if q.st == "hide":
		if q.t > 0: return true
		if q.lost > 3.0 or l > 32: q.st = "think"; q.t = 0.0; q.flank = randf() < .5; return true # 안 보이면 다가간다
		if q.n >= 2 and moving == 0 and randf() < .45: q.n = 0; q.flank = true; q.st = "think"; q.t = 0.0; _say(p, "flank"); return true
		if not q.cl or _count("peek", p) >= (3 if moving else 2): q.t = randf_range(.2, .5); return true
		q.st = "peek"; q.t = .55; p.warn = .5; var sn: Array = SHOTS.get(p.weapon, [2, 3]); q.shots = randi_range(sn[0], sn[1]); return true
	if q.t > 0: return true
	if q.cl and q.shots > 0:
		var miss: float = .036 + (tg.speed if not (tg == game.me and game.car) else 8.0) * .011 + l * .0013; p.kick = 1; p.joltv.x -= 1.4; game.fight.shoot(p, atan2(T.x - p.x, T.y - p.z) + randf_range(-miss, miss) * 1.6, 34, dmg * HARM.get(p.weapon, 1.0), tg); game.fight._bang(p, l); q.shots -= 1; q.t = randf_range(.22, .34) if not GAP.has(p.weapon) else GAP[p.weapon]; return true
	q.st = "hide"; q.n += 1; q.t = randf_range(1.1, 2.4) / p.skill * (.55 if moving else 1.0); if randf() < .15: _say(p, "load")
	return true

## 총알이 스치면 고개를 더 오래 숙인다
func press(p: People.Person) -> void:
	if p.sq.get("st", "") == "hide": p.sq.t = maxf(p.sq.t, randf_range(.4, .9))
func hurt(p: People.Person) -> void:
	if p.sq.get("st", "") == "peek": p.sq.st = "hide"; p.sq.t = randf_range(.9, 1.6) * (1.0 if p.hp > p.maxhp * .5 else 1.7) # 많이 다치면 더 오래 숨는다

func best(p: People.Person, T: Vector2, flank: bool) -> Dictionary:
	var o := Vector2(p.x, p.z); var bs := 1e9; var b := {}; var cur := (o - T).angle(); var taken := []
	for q in game.people.list: if q != p and not q.ko and q.sq.has("spot") and not q.sq.spot.is_empty(): taken.append(q.sq.spot.at)
	for F in game.cover.around(o.x, o.y, p.y, 24.0 if flank else 17.0):
		var to: Vector2 = T - F.at; var dl := to.length()
		if dl < 6 or dl > 30 or F.n.dot(to / dl) > -.4: continue
		var L: float = game.cover.reach(F)
		for k in ([clampf((o - F.at).dot(F.t), -L, L), 0.0] if F.low else [L, -L]):
			var at := Cover.stand(F, k); var sc := o.distance_to(at) + absf(dl - 13) * .7 + (0.0 if F.low else 2.0)
			if flank:
				var ad := absf(angle_difference(cur, (at - T).angle()))
				if ad < .7: continue
				sc -= ad * 7
			if sc >= bs or taken.any(func(u): return u.distance_to(at) < 1.7) or not game.cover.room(at, p.y) or absf(City.ground(at.x, at.y, p.y) - p.y) > 1.5: continue
			var out: Vector2 = at
			if not F.low:
				if not game.cover.open(F, signf(k) if k else 1.0, p.y): continue
				out = at + F.t * (signf(k) if k else 1.0) * .8
			if City.blocked(out.x, out.y, T.x, T.y, 1.3, p.y): continue
			if City.blocked(o.x, o.y, at.x, at.y, .7, p.y): sc += 9; if sc >= bs: continue
			bs = sc; b = {F = F, at = at, out = out, was = Vector2(F.car.x, F.car.z) if F.car else Vector2.ZERO}
	return b

## 별 3개부터 쫓아오는 경찰차에서도 쏜다. 탄 사람을 쫓을 때만, 두 발씩
var _gun: People.Person = null
func cars(dt: float) -> void:
	if game.stars < 3 or game.state != "play" or not game.fight.riding(): return
	if _gun == null: _gun = People.Person.new(); _gun.kind = "cop"; _gun.weapon = "pistol"
	for c: Cars.Car in game.cars.list:
		if c.mode != "police" or c.dead or not c.driver or c.officer: continue
		var d := Vector2(game.px - c.x, game.pz - c.z); var l := d.length()
		if l > 28 or l < 4 or absf(game.me.y - c.y) > 2: continue
		c.gun_t -= dt; if c.gun_t > 0: continue
		if City.blocked(c.x, c.z, game.px, game.pz, 1.3, c.y, game.me.y): c.gun_t = .5; continue
		if c.burst <= 0: c.burst = 2
		c.burst -= 1; c.gun_t = .3 if c.burst > 0 else randf_range(2.4, 4.0); var f := c.fwd(); var s := 1.0 if d.cross(f) > 0 else -1.0
		_gun.x = c.x + f.y * s * (c.spec.W / 2) + f.x * .4; _gun.z = c.z - f.x * s * (c.spec.W / 2) + f.y * .4; _gun.y = c.y - .3 if not c.spec.has("cls") else c.y; _gun.yaw = atan2(d.x, d.y); var miss := .035 + l * .0016
		game.fight.shoot(_gun, _gun.yaw + randf_range(-miss, miss) * 1.6, 32, 6.0, game.me, c); game.fight._bang(_gun, l)
