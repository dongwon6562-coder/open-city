class_name Fight
extends Node3D
## 싸움: 연속 공격, 막기와 받아치기, 무기, 적 AI

const WEAPONS := {
	fist = {name = "맨주먹", price = 0},
	bat = {name = "야구방망이", price = 150},
	pistol = {name = "권총", price = 600, dmg = 26.0, r = 42.0, cd = .3, mag = 12, load = 1.2, box = 36, box_price = 60, spread = .02},
	smg = {name = "기관단총", price = 2600, dmg = 14.0, r = 30.0, cd = .085, mag = 30, load = 1.5, box = 90, box_price = 95, spread = .030},
	rifle = {name = "소총", price = 3800, dmg = 62.0, r = 80.0, cd = .80, mag = 8, load = 2.0, box = 24, box_price = 110, spread = .007},
	snowball = {name = "눈뭉치", price = 0}, bottle = {name = "빈 병", price = 0}, lid = {name = "쓰레기통 뚜껑", price = 0}, plank = {name = "각목", price = 0}, chair = {name = "의자", price = 0}, club = {name = "떨어진 방망이", price = 0}, # 주워 쓰는 것(brawl.gd)
	shotgun = {name = "산탄총", price = 1400, dmg = 72.0, r = 20.0, cd = .9, mag = 6, load = 1.8, box = 18, box_price = 90, spread = .05},
}
const ORDER := ["fist", "bat", "pistol", "smg", "shotgun", "rifle"]
# d 길이, h 맞는 순간, dmg 피해, r 거리, push 밀기, ko 넘어뜨림, z 맞는 자리, ps 몸짓(brawl.gd), up 띄움, brk 막기를 깬다
const MOVES := {
	jab = {d = .3, h = .12, dmg = 11.0, r = 1.75, push = 2.0, ko = false},
	cross = {d = .34, h = .14, dmg = 13.0, r = 1.8, push = 2.5, ko = false},
	kick = {d = .56, h = .24, dmg = 22.0, r = 2.1, push = 6.0, ko = true, z = "gut"},
	bat1 = {d = .46, h = .2, dmg = 24.0, r = 2.2, push = 3.5, ko = false, z = "side"},
	bat2 = {d = .7, h = .32, dmg = 38.0, r = 2.3, push = 8.0, ko = true},
	foe_jab = {d = .85, h = .5, dmg = 9.0, r = 1.8, push = 2.0, ko = false},
	foe_kick = {d = 1.05, h = .66, dmg = 15.0, r = 2.1, push = 5.0, ko = true, z = "gut"},
	foe_bat = {d = 1.0, h = .62, dmg = 15.0, r = 2.25, push = 4.0, ko = false, z = "side"},
	hook = {d = .42, h = .17, dmg = 15.0, r = 1.8, push = 2.5, ko = false, z = "side", ps = "hook"},
	body = {d = .38, h = .15, dmg = 14.0, r = 1.8, push = 2.0, ko = false, z = "gut", ps = "body"},
	upper = {d = .6, h = .23, dmg = 23.0, r = 1.85, push = 5.0, ko = true, z = "chin", ps = "upper", up = true},
	counter = {d = .58, h = .24, dmg = 34.0, r = 2.3, push = 7.0, ko = true, z = "side", ps = "wild"},
	shove = {d = .46, h = .15, dmg = 3.0, r = 1.95, push = 8.0, ko = false, z = "push", ps = "push"},
	slash = {d = .46, h = .19, dmg = 27.0, r = 2.05, push = 3.5, ko = false, z = "side", ps = "slash"},
	heave = {d = .8, h = .36, dmg = 40.0, r = 2.2, push = 8.0, ko = true, z = "side", ps = "heave"},
	throw = {d = .46, h = .2, dmg = 0.0, r = 0.0, push = 0.0, ko = false, ps = "throw", out = true},
	foe_hook = {d = .95, h = .58, dmg = 12.0, r = 1.8, push = 3.0, ko = false, z = "side", ps = "hook"},
	foe_wild = {d = 1.35, h = .85, dmg = 20.0, r = 2.0, push = 6.0, ko = true, z = "side", ps = "wild", brk = true},
	foe_throw = {d = .95, h = .62, dmg = 0.0, r = 0.0, push = 0.0, ko = false, ps = "throw", out = true},
}
const COMBO := {fist = ["jab", "cross", "body", "kick", "jab", "hook", "body", "upper"], bat = ["bat1", "bat1", "bat2"], club = ["bat1", "bat1", "bat2"], plank = ["bat1", "bat1", "bat2"], bottle = ["slash"], lid = ["slash", "slash", "heave"], chair = ["heave"]}

var game
var weapon := "fist"; var owned := {fist = true}; var ammo := {pistol = 0, shotgun = 0, smg = 0, rifle = 0}; var mag := {pistol = 0, shotgun = 0, smg = 0, rifle = 0}; var zone := "" ## 지금 총알이 맞은 자리(gunplay.gd)
var armor := 0.0
var guard := false; var guard_t := 0.0; var combo := 0; var combo_t := 0.0; var cool := 0.0; var reload := 0.0; var lock: People.Person = null; var kos := 0
var hits_row := 0; var hits_t := 0.0; var slow := 0.0; var aiming := false; var bloom := 0.0; var mark := 0.0; var mark_ko := false; var queued := 0.0 ## 조준 중, 벌어진 조준점, 맞은 표시, 미리 누른 공격
var ride_aim := 0.0; var carlock: Cars.Car = null; var _hand := ""; var _rode := false ## 탄 채로 겨누는 남은 시간, 겨눈 경찰차, 타기 전에 들었던 무기
var _arm: Node3D; var _sleeve: StandardMaterial3D; var _palm: StandardMaterial3D ## 차창 밖으로 내민 팔
var _tr := []; var _trm: MultiMesh

func setup(g) -> void:
	game = g
	var b := Geo.new(); b.box(0, -.5, 0, 1, 1, 1, Color.WHITE)
	_trm = Geo.multi(self, b.mesh(Geo.mat({shading_mode = 0, transparency = 1, albedo_color = Color(3, 2.4, 1.2, .8)})), 24, false, false); _trm.visible_instance_count = 0

## 차, 오토바이, 배, 말을 탔나. 탄 채로는 한 손으로 쏠 수 있는 권총만 쓴다
func riding() -> bool: return game.car != null or game.saddle.on != null
func can_ride() -> bool: return riding() and weapon == "pistol" and (game.car == null or game.me.via.is_empty()) and (game.saddle.on == null or game.saddle.t >= 1)
func _swap() -> void: # 타면 권총을 들고, 내리면 들었던 것으로 돌아간다
	if riding() == _rode: return
	_rode = not _rode; ride_aim = 0; carlock = null; lock = null; queued = 0
	if _rode:
		_hand = weapon
		if owned.has("pistol") and weapon != "pistol": weapon = "pistol"; reload = 0
	elif _hand != "":
		if owned.has(_hand) and weapon != _hand: weapon = _hand; reload = 0
		_hand = ""

func is_gun(w: String) -> bool: return WEAPONS.get(w, {}).has("mag")
func in_fight() -> bool:
	for p in game.people.list: if p.kind == "foe" and not p.ko and not p.wait and p.inside == game.me.inside and Vector2(p.x - game.px, p.z - game.pz).length() < 45: return true
	return false

# ---------- 플레이어 ----------
func give(w: String, n := 0) -> void:
	owned[w] = true
	if is_gun(w):
		ammo[w] += n
		if mag[w] == 0: _refill(w)

func cycle() -> void:
	if game.brawl.holds(): game.brawl.drop(); Sfx.play("cloth", .7); game.hud.toast(WEAPONS[weapon].name); return # 주운 것은 내려놓는다
	var i := ORDER.find(weapon)
	for _q in ORDER.size():
		i = (i + 1) % ORDER.size()
		if owned.has(ORDER[i]): break
	weapon = ORDER[i]; reload = 0; combo = 0; Sfx.play("cloth", .7); game.hud.toast(WEAPONS[weapon].name)

func _refill(w: String) -> void:
	if not is_gun(w): return # 장전하던 중에 무기가 바뀌었을 때
	var n := mini(WEAPONS[w].mag - mag[w], ammo[w]); mag[w] += n; ammo[w] -= n

func attack() -> void: # 버튼을 누른 순간
	var me: People.Person = game.me
	if riding():
		if can_ride() and game.state == "play" and me.down <= 0: _fire()
		return
	if game.state != "play" or me.down > 0 or me.stag > 0 or guard: return
	if game.brawl.slip > .12: queued = .3; return
	if weapon == "snowball": game.brawl.shove(); return # 눈뭉치는 치지 않고 던진다
	if is_gun(weapon):
		if not game.cover.on.is_empty() and game.cover.peek < .75 and mag[weapon] > 0 and reload <= 0: queued = .3; return # 몸을 내민 다음에 쏜다
		_fire(); return
	if me.at > .1: queued = .3; return
	queued = 0
	for p in game.people.list: if p.kind == "thief" and p.down <= 0 and me.speed > 3 and Vector2(p.x - me.x, p.z - me.z).length() < 2.6: # 달리던 힘으로 덮쳐 넘어뜨린다
		var d := Vector2(p.x - me.x, p.z - me.z).normalized(); me.yaw = atan2(d.x, d.y); game.people.knock(p, d.x * 5, d.y * 5, .8); start_move(me, "cross"); me.struck = true; Sfx.play("hit"); game.shake = .4; return
	pick_lock(3.4)
	if lock: me.yaw = atan2(lock.x - me.x, lock.z - me.z)
	var c: Array = COMBO[weapon]
	if combo_t <= 0: combo = 0
	var ctr: bool = game.brawl.open > 0 and lock != null and not is_gun(weapon)
	if ctr: game.brawl.open = 0.0; combo = 0
	start_move(me, "counter" if ctr and weapon in ["fist", "bottle"] else c[-1] if ctr else c[combo % c.size()]); combo += 1; combo_t = .85; me.stance = 4; Sfx.play("swing", 1, 1.0 if weapon == "fist" else .7)

func pick_lock(r: float) -> void:
	var me: People.Person = game.me; var best := 1e9; lock = null; carlock = null; var on_ := riding(); var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var gun := is_gun(weapon)
	var s: Vector2 = game.hud.stick
	if not gun and s.length() > .2: f = (f * -s.y + Vector2(-f.y, f.x) * s.x).normalized()
	for p in game.people.list:
		if p == me or p.hidden or p.ko or p == game.npc or p.safe or p.ally or p.down > .8 or (p.wait and p.guardian and not gun): continue
		var d := Vector2(p.x - me.x, p.z - me.z); var l := d.length()
		if l > r or absf(p.y - me.y) > 2: continue
		var an := absf(f.angle_to(d))
		if gun and an > (([.03, .1, .2][int(game.opt.assist)] + .5 / maxf(l, 2)) if aiming else ([.16, .42, .75] if on_ else [.12, .35, .6])[int(game.opt.assist)]) or not gun and an > 1.9: continue
		var sc := l * (1 + an * (2.5 if gun else 1.0)) + (0.0 if p.kind == "foe" else 14.0 if p.kind == "ped" else 4.0) + (6.0 if p.hid else 0.0)
		if sc < best and not City.blocked(me.x, me.z, p.x, p.z, 1.3, me.y, p.y): best = sc; lock = p
	if lock or not on_ or game.stars == 0: return
	for c: Cars.Car in game.cars.list: # 탄 채로는 쫓아오는 경찰차도 겨눈다
		if c.mode not in ["police", "goon"] or c.dead or c == game.car: continue
		var d := Vector2(c.x - me.x, c.z - me.z); var l := d.length(); var an := absf(f.angle_to(d))
		if l < r and l * (1 + an * 2.5) < best and an < [.12, .3, .5][int(game.opt.assist)] and not City.blocked(me.x, me.z, c.x, c.z, 1.3, me.y, c.y): best = l * (1 + an * 2.5); carlock = c

func _fire() -> void:
	var w: Dictionary = WEAPONS[weapon]; var me: People.Person = game.me
	if cool > 0 or reload > 0: return
	if mag[weapon] <= 0:
		if ammo[weapon] > 0: reload = w.load; Sfx.play("reload")
		else: cool = .4; Sfx.play("tap", 1, .6); game.hud.toast("총알이 없어요. 무기점에서 살 수 있어요")
		return
	mag[weapon] -= 1; cool = w.cd; me.stance = 3; me.kick = 1; me.joltv += Vector3(-1.0, randf_range(-.55, .55), 0) * float(game.guns.feel(weapon).jolt)
	pick_lock(w.r); var on_ := riding(); var to := _toward()
	if on_: ride_aim = 2.5; me.ay = to; game.cam_free = maxf(game.cam_free, .6); bloom = minf(1, bloom + clampf(absf(game.car.speed() if game.car else game.saddle.on.sp) * .012, 0, .35)) # 빠를수록 많이 흔들린다
	else: me.yaw = to
	shoot(me, to + randf_range(-1, 1) * w.spread * (.35 if aiming else 1.0 + bloom), w.r, w.dmg, lock); bloom = minf(1, bloom + game.guns.feel(weapon).bloom); game.guns.fired(weapon, _muzzle(me), me.yaw)
	if not lock and not carlock and not me.inside and game.chase.shot(w.dmg, w.r): _tr.pop_back()
	if weapon == "shotgun": _spray(me, to, w.dmg)
	if weapon == "shotgun": for q in 4: _tracer(_muzzle(me), me.yaw + randf_range(-.13, .13), randf_range(8, 14))
	game.people.scare(me.x, me.z, game.guns.feel(weapon).hush)
	if me.inside: game.rooms.start_rob(true)
	if not _lawful() and not me.inside: game.law.crime(.4, "shot")

func _toward() -> float: ## 겨누는 방향
	var me: People.Person = game.me; var bs: Dictionary = game.hunt.aimed() if not lock and not carlock else {}; if bs.size(): return atan2(bs.p.x - me.x, bs.p.y - me.z)
	return atan2(lock.x - me.x, lock.z - me.z) if lock else atan2(carlock.x - me.x, carlock.z - me.z) if carlock else game.cam_yaw
func _lawful() -> bool: return game.heist.haul.st in ["halt", "flee"] and game.heist.haul._dist() < 60 or game.active >= 0 and game.story.hot() or in_fight() and (game.active >= 0 or not game.job.is_empty()) or game.crew.gang.size() > 0 or game.hunt.fair() or (lock != null and lock.kind == "thief")
## 차창: 앞이나 왼쪽은 운전석 창, 오른쪽은 조수석 창으로 팔을 내민다
func _window(c: Cars.Car, yaw: float) -> Vector3:
	var q: Array = Cars.info[c.type].seat; var s := 1.0 if angle_difference(c.yaw, yaw) > -.35 else -1.0
	return Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.bank + c.roll), Vector3(c.x, c.y + c.bob, c.z)) * Vector3(s * (c.spec.W / 2 - .06), q[1] + .56, q[2] + .24)
func _muzzle(p: People.Person, yaw := INF) -> Vector3:
	if yaw == INF: yaw = p.yaw
	var f := Vector3(sin(yaw), 0, cos(yaw))
	if p == game.me and riding(): return _window(game.car, yaw) + f * .55 if game.car and not game.car.spec.has("cls") else Vector3(p.x, p.y + (2.2 if game.saddle.on else 1.35), p.z) + f * .8
	var l: float = Gunplay.LONG[p.weapon][1] if Gunplay.LONG.has(p.weapon) else .72; return Vector3(p.x + f.x * l - f.z * .05, p.y + 1.47 * p.size, p.z + f.z * l + f.x * .05)

func _tracer(a: Vector3, yaw: float, l: float, dy := 0.0) -> void:
	if _tr.size() < 24: _tr.append([a, yaw, l, .07, dy])

## 방향 yaw로 한 발. 맞은 사람, 차, 벽 중 가장 가까운 것에 피해를 준다
func shoot(p: People.Person, yaw: float, r: float, dmg: float, aim: People.Person = null, own: Cars.Car = null) -> void:
	var f := Vector2(sin(yaw), cos(yaw)); var best := r; var who = null; var o := Vector2(p.x, p.z); var step := 0.0; var skip = game.car if p == game.me else own; var mine_ = p.cov.car if not p.cov.is_empty() else null # 탄 차와 숨은 차는 맞히지 않는다
	while step < best:
		step += .7
		if City.solid_at(o.x + f.x * step, o.y + f.y * step, p.y + 1.3): best = step; break
	for q in game.people.list:
		if absf(q.y - p.y) > 2: continue
		if q == p or q.hidden or q.ko or q.down > .8 or (p.kind == q.kind and p.kind in ["foe", "cop", "guard"]) or q.ally and p == game.me or q == game.npc or q.safe or p.ally and q.kind != "foe" and not (q.kind == "cop" and game.heist.p != null): continue
		var d := Vector2(q.x, q.z) - o; var a := d.dot(f)
		if a > .3 and a < best and absf(d.cross(f)) < (.62 if q == aim else .38):
			if Cover.shut(q, o): best = maxf(.3, a - .5); who = null # 숨은 곳에 맞는다
			else: best = a; who = q
	var bs: Dictionary = game.hunt.aimed() if p == game.me and not lock else {}; if bs.size(): var a: float = bs.p.distance_to(o); if a < best + 1.5: best = a; who = bs.b # 조준점이 가리킨 짐승
	for q in (game.animals.list if not p.inside and bs.is_empty() else []):
		var d := Vector2(q.x, q.z) - o; var a := d.dot(f)
		if a > .3 and a < best and not q.dead and absf(d.cross(f)) < Animals.SPEC[q.k][1] * .4: best = a; who = q
	for c in (game.cars.list if not p.inside else []):
		if c == skip or c == mine_ or aim and not aim.hid and not aim.cov.is_empty() and aim.cov.car == c: continue # 낮은 차 위로 내민 사람은 맞는다
		if p == game.me and aim and c.mode == "park" and c.spec.h < 1.9 and absf(c.x - o.x) < 3.4 and absf(c.z - o.y) < 3.4: continue # 코앞에 선 차 너머로 겨눠 쏜다
		var d := Vector2(c.x, c.z) - o; var a := d.dot(f); var side := absf(f.cross(c.fwd())); var w := lerpf(c.spec.W, c.spec.L, side) / 2
		if a > 1 and a - 1 < best and absf(d.cross(f)) < w: best = a - 1; who = c
	if not p.inside: game.animals.spook(p.x, p.z, 90)
	for q in game.people.list: # 총알이 스친 쪽은 고개를 숙인다
		if p == game.me and not q.sq.is_empty() and not q.ko: var d := Vector2(q.x, q.z) - o; var a := d.dot(f); if a > 1 and a < best + 2 and absf(d.cross(f)) < 1.6: game.squad.press(q)
	var m := _muzzle(p, yaw); _tracer(m, yaw, best); Lamps.fire(m)
	game.guns.flash(p.weapon, m, f)
	var h := m + Vector3(f.x, 0, f.y) * (best - .6)
	if p == game.me and game.heist.p != null: game.heist.shot(o, f)
	if p == game.me and p.inside: game.rooms.smash(h.x, h.z, 1.6); if game.rooms.cur and f.angle_to(game.rooms.cur.cam - o) < .16 and f.angle_to(game.rooms.cur.cam - o) > -.16: game.rooms.smash(game.rooms.cur.cam.x, game.rooms.cur.cam.y, 1, true)
	if who is People.Person:
		zone = game.guns.zone(p, who, best); damage(who, dmg * (clampf(1.35 - best / r, .25, 1.0) if r < 25 else 1.0) * (game.guns.scale(who, zone) if who != game.me else 1.0), p, p.weapon == "shotgun" and best < 8 or p.weapon == "rifle" and zone != "arm" and randf() < .35, true); zone = ""
	elif who is Animals.Beast: (game.hunt.shot(who, dmg, bs.z if bs.size() else "") if p == game.me else game.animals.hit(who, dmg, p.x, p.z))
	elif who is Cars.Car:
		game.cars.hurt(who, dmg * (.45 if p == game.me or who.mode != "park" else .14)); game.pursuit.shot(who, o, f, p); for q in 4: game.puff(h, Vector3(randf() - .5, randf(), randf() - .5) * 5, .1, 0, .25, Color(3, 2, .8))
		Sfx.at("ping", Vector3(who.x, who.y + .8, who.z), .7, randf_range(.9, 1.2))
		if who == game.car: game.harm(dmg * (.3 if not who.spec.has("cls") else .6))
	elif best < r: for q in (3 if dmg < 40 else 6): game.puff(h, Vector3(randf() - .5, randf(), randf() - .5) * 2, .2, .8, .5, Color(.8, .78, .72, .5))

## 산탄: 가까이에서는 옆에 선 사람도 맞는다
func _spray(p: People.Person, yaw: float, dmg: float) -> void:
	for q in game.people.list:
		if q == p or q == lock or q.kind != "foe" or q.ko or q.hidden or q.down > .8 or absf(q.y - p.y) > 1.5: continue
		var d := Vector2(q.x - p.x, q.z - p.z); var l := d.length(); if l > 9 or absf(angle_difference(yaw, atan2(d.x, d.y))) > .17 or City.blocked(p.x, p.z, q.x, q.z, 1.3, p.y, q.y): continue
		zone = "arm" if randf() < .4 else "gut"; damage(q, dmg * .45 * (1.1 - l / 12), p, false, true); zone = ""

# ---------- 공통 ----------
func start_move(p: People.Person, mv: String) -> void:
	p.atk = mv; p.ad = MOVES[mv].d; p.at = p.ad; p.struck = false

func progress(p: People.Person, dt: float) -> void:
	if p.at <= 0: return
	var m: Dictionary = MOVES[p.atk]; p.at -= dt
	if not p.struck and p == game.me and lock and not lock.gone and not is_gun(weapon): p.yaw = lerp_angle(p.yaw, atan2(lock.x - p.x, lock.z - p.z), minf(1, 14 * dt)) # 치는 동안 상대를 따라 돈다
	if p.struck or p.ad - p.at < m.h: return
	p.struck = true; var f := Vector2(sin(p.yaw), cos(p.yaw)); var hit := false
	if m.has("out"): game.brawl.release(p); return
	for q in game.people.list:
		if q == p or q.hidden or q.ko or q.down > .8 or q == game.npc or q.safe or (p.kind == "foe" and q != game.me and not q.ally) or (q.ally and p == game.me) or p.ally and q.kind != "foe" and not (q.kind == "cop" and game.heist.p != null): continue
		var d := Vector2(q.x - p.x, q.z - p.z); var l := d.length()
		if l < m.r and absf(q.y - p.y) < 1.2 and (d / maxf(l, .01)).dot(f) > .35:
			damage(q, m.dmg, p, m.ko); hit = true
			if p != game.me or m.dmg < 20 or m.has("up"): break
	if not hit and p == game.me and not p.inside: # 덤비는 짐승도 때려서 쫓는다
		for q in game.animals.list:
			if q.dead or q.gone or q.k == Animals.DOG or q.d > m.r + 1.0: continue
			var d := Vector2(q.x - p.x, q.z - p.z); if (d / maxf(d.length(), .01)).dot(f) > .3: game.animals.hit(q, m.dmg, p.x, p.z); q.by = true; q.stars = 1; Sfx.play("hit"); hit = true; if q.k == Animals.WOLF and not q.dead: q.st = "hunt"; q.mode = "back"; q.t = 1.8
			if hit: break
	if hit and p == game.me and game.brawl.holds() and m.get("z", "") != "push": game.brawl.wear()
	if not hit and p == game.me and p.inside: game.rooms.smash(p.x + f.x * .9, p.z + f.y * .9)
	elif not hit and p == game.me: # 자동차를 때리면 찌그러진다
		for c in game.cars.list: if Vector2(c.x - p.x - f.x * 1.3, c.z - p.z - f.y * 1.3).length() < 1.5: game.cars.hurt(c, m.dmg * .3); Sfx.play("bump", .8); break

func damage(v: People.Person, dmg: float, src: People.Person, heavy := false, gun := false) -> void:
	var d := Vector2(v.x - src.x, v.z - src.z).normalized(); var at := Vector3(v.x - d.x * .25, v.y + 1.25, v.z - d.y * .25)
	if v == game.me:
		if game.state != "play" or game.brawl.safe() and not gun: return
		if guard and not gun and MOVES.get(src.atk, {}).has("brk") and src.at > 0: guard = false; Sfx.play("parry", .5, .6); dmg *= .6 # 큰 주먹은 막기를 깬다. 몸을 빼서 피해야 한다
		elif guard and not gun and Vector2(sin(v.yaw), cos(v.yaw)).dot(-d) > .1:
			if guard_t < .28: game.brawl.reel(src, "off", -1.0, 1.5); slow = .25; Sfx.play("parry"); hits_row += 1; hits_t = 2.5; combo = COMBO[weapon].size() - 1 if not is_gun(weapon) else 0; combo_t = 1.4; game.puff(at, Vector3.ZERO, .7, 3, .2, Color(1.5, 2.6, 3)); return
			if weapon == "lid": game.brawl.wear(); Sfx.play("ping", .9, .8); return
			game.harm(dmg * .15); Sfx.play("hit", .5, 1.4); v.kx = d.x * 1.5; v.kz = d.y * 1.5; return
		var a := minf(armor, dmg * .7); armor -= a; game.harm(dmg - a); hits_row = 0; Sfx.play("hit", 1, .85); game.shake = minf(.7, game.shake + .25); v.at = 0
		bleed(at, d, 3); game.grime.struck(v, dmg, src, ["chest", "gut", "arm", "leg"].pick_random() if gun else MOVES.get(src.atk, {}).get("z", "head"), gun)
		if game.state != "play": return
		game.people.jar(v, d, 4.5 if not gun else 6.0, _side(src))
		if heavy: game.people.knock(v, d.x * 6, d.y * 6, .8); v.down = 1.3
		elif not gun: game.brawl.reel(v, MOVES.get(src.atk, {}).get("z", "head"), _side(src), .32); v.kx = d.x * 2.5; v.kz = d.y * 2.5; game.brawl.punch(.35, _side(src))
		return
	if not gun and game.brawl.blocks(v, src, heavy, d): return
	if src.ally and not gun: dmg *= 1.5 # 상대가 튼튼해진 만큼 부하도 세게 친다
	game.squad.hurt(v)
	game.people.jar(v, d, (clampf(3.5 + dmg * .17, 4, 10)) * (.6 if v.boss else 1.0), _side(src)); var ped := v.kind == "ped"; v.hp -= dmg
	var firm: bool = v.kind == "foe" and not gun and not heavy and v.hp > 0 and v.at > 0 and not v.struck and v.ad - v.at > MOVES[v.atk].h * .25 and v.temper != "cheap" and MOVES.get(src.atk, {}).get("z", "") != "push" # 이미 내지르는 중이면 가벼운 주먹으로는 못 끊는다
	if not firm: v.stag = .42 if not v.boss else .18; v.at = 0
	v.kx = d.x * 3; v.kz = d.y * 3; v.hurt_t = 4; v.cool = maxf(v.cool, .35)
	if src == game.me: hits_row += 1; hits_t = 2.5; mark = .25; mark_ko = v.hp <= 0; slow = slow if gun else maxf(slow, .045 if dmg < 20 else .08); Sfx.buzz(25, .6 if dmg < 20 else 1.0)
	Sfx.voice("ugh" if v.hp > 0 else "scream" if gun else "yell", v.fem, Vector3(v.x, v.y + 1.6, v.z), .8)
	bleed(at, d, 9 if gun or dmg > 30 else 4); game.grime.struck(v, dmg, src, (zone if zone else "chest") if gun else MOVES.get(src.atk, {}).get("z", "head"), gun)
	Sfx.at("hit", Vector3(v.x, v.y + 1, v.z), 1, randf_range(.88, 1.1), 7)
	if src == game.me and not _lawful():
		if v.kind == "cop": game.law.crime(1.0); game.law.shame(4)
		elif ped or v.kind == "clerk": game.law.crime(.4); game.law.shame(1.5 if v.hp > 0 else 4.0)
		if ped or v.kind == "clerk": game.folk.feel(v, -3, "hit")
		if v.inside: game.rooms.start_rob()
	var done: bool = not firm and game.brawl.hit(v, d, dmg, src, heavy, gun)
	if v.ko: pass
	elif v.hp <= 0: knock_out(v, d * 7, src)
	elif done: pass
	elif heavy and not v.boss: game.people.knock(v, d.x * 7, d.y * 7, .8); v.down = 1.8
	v.call = 0; v.hands = 0
	if v.inside and not v.ko and ped and game.rooms.cur and game.rooms.cur.k != "sub": v.hands = 1e9
	elif ped and not v.ko: # 맞은 시민은 도망가거나 맞선다
		game.people.scare(v.x, v.z, 14)
		if src == game.me and randf() < .3: v.kind = "foe"; v.grudge = 16; v.weapon = "fist"; v.flee = 0
		else: v.flee = 8; v.fx = src.x; v.fz = src.z

## 어느 손으로 쳤나: 맞은 몸이 반대쪽으로 돈다
func _side(src: People.Person) -> float: return {jab = -1.0, foe_jab = -1.0, cross = 1.0, bat1 = 1.2, bat2 = 1.4, foe_bat = 1.2, hook = -1.3, foe_hook = -1.2, body = .5, upper = .3, counter = 1.4, slash = 1.2, heave = .4, foe_wild = 1.4}.get(src.atk if src.at > 0 else "", randf_range(-.6, .6))

func knock_out(v: People.Person, push: Vector2, src = null) -> void:
	v.ko = true; v.reel = {}; if v.kind == "foe" and v.weapon in ["bat", "bottle"] and not v.gone and v.down <= 0 and v.y > .3: game.brawl.put("club" if v.weapon == "bat" else "bottle", Vector3(v.x - push.x * .06, v.y, v.z - push.y * .06)); v.weapon = "fist"
	game.people.knock(v, push.x, push.y, .9); v.down = 11; v.at = 0; v.stance = 0
	if v == lock: lock = null
	game.folk.hurt(v); game.crew.learn(v)
	if src == game.me:
		slow = .18 if not in_fight() else 0.0; kos += 1
		if v.kind in ["foe", "guard"] and v.grudge <= 0: var m := randi_range(5, 25) * (6 if v.boss else 1); game.cash += m; game.hud.toast("+$" + game.hud.won(m)); if is_gun(v.weapon): game.guns.drop(v); v.weapon = "fist"

func near_foes(r: float) -> Array: return game.people.list.filter(func(p): return p.kind == "foe" and not p.ko and Vector2(p.x - game.px, p.z - game.pz).length() < r)

func spawn(at: Vector2, n: int, o := {}) -> Array:
	var out := []
	for i in n:
		var x := at.x; var z := at.y
		for _q in 12:
			var a := TAU * i / n + randf(); var r := 1.2 + randf() * float(o.get("r", 3.0)); x = at.x + cos(a) * r; z = at.y + sin(a) * r
			if City.hits(x, z, .5, City.ground(x, z) + .6).is_empty() and World.land(x, z) > .5 and not City.blocked(at.x, at.y, x, z, 1.0): break
		var p: People.Person = game.people.make("foe", x, z); p.top = Color(["#25272d", "#33363e", "#3a2a2c"][i % 3]); p.jacket = true; p.inner = Color("#b02a2e"); p.legs = Color("#1c1e23"); p.long = i % 4 == 3; p.hp = o.get("hp", 48.0); p.maxhp = p.hp
		var ws: Array = o.get("w", ["fist"]); p.weapon = ws[i % ws.size()]; p.hp *= 1.65 if not is_gun(p.weapon) else 1.2; p.maxhp = p.hp
		p.skill = o.get("skill", 1.0); p.wait = o.get("wait", false); p.yaw = atan2(game.px - x, game.pz - z)
		if o.has("rank"): p.rank = o.rank; p.cap = o.get("cap", false); if o.has("top"): p.top = Color(o.top[i % o.top.size()])
		if o.has("boss") and i == 0: p.boss = true; p.job = "suit"; p.hp = o.boss; p.maxhp = p.hp; p.top = Color("#e6e1d6"); p.legs = Color("#e6e1d6"); p.inner = Color("#7a1c22"); p.size = 1.12; p.hair = Color("#b9b9b9"); p.long = false; p.shades = true; p.skill = 1.5
		out.append(p)
	return out

func bleed(at: Vector3, d: Vector2, n: int) -> void:
	for q in n: game.puff(at, Vector3((randf() - .5) * 2 + d.x * 1.8, randf() * 1.6 - .2, (randf() - .5) * 2 + d.y * 1.8), randf_range(.05, .13), .12, .38, Color(.42, .01, .01, .9))
	game.stain(at.x + d.x * randf() * 1.2, at.z + d.y * randf() * 1.2, randf_range(.18, .45))

# ---------- 적 AI ----------
func foe(p: People.Person, dt: float) -> void:
	p.cool -= dt * (1.7 if game.me.at > 0 and p != lock else 1.0); p.speed = 0; p.stance = 1; p.warn = maxf(0, p.warn - dt); if not p.wait and not p.met: p.met = true; game.folk.rally(p)
	if p.grudge > 0:
		p.grudge -= dt
		if p.grudge <= 0 or game.state != "play": p.kind = "ped"; p.tx = p.x; p.tz = p.z; p.stance = 0; p.grudge = 0; return
	var tg: People.Person = game.me
	for q in game.people.list: if q.ally and not q.hidden and q.down <= 0 and Vector2(q.x - p.x, q.z - p.z).length() < Vector2(tg.x - p.x, tg.z - p.z).length() * .5: tg = q
	var d := Vector2(tg.x - p.x, tg.z - p.z); var l := d.length() + .001; d /= l
	if p.wait: # 아직 눈치채지 못함
		p.stance = 0
		if (l < 13 and not p.guardian) or p.hp < p.maxhp: for q in game.people.list: if q.kind == "foe" and Vector2(q.x - p.x, q.z - p.z).length() < 25: q.wait = false; q.cool = randf_range(.4, 1.6)
		return
	if game.state != "play" or l > 90: return
	var gun := is_gun(p.weapon); var clear := not City.blocked(p.x, p.z, tg.x, tg.z, 1.3, p.y, tg.y); if p.temper == "": game.brawl.temper(p)
	if not gun and tg == game.me and game.brawl.mind(p, l, d, clear, dt): return
	if (gun or p.bared) and tg == game.me and game.guns.mind(p): return
	if gun and not p.inside and p.at <= 0 and game.squad.tick(p, tg, 8.0 * p.skill, dt): return
	p.duck = move_toward(p.duck, 0, dt * 5)
	if p.at <= 0: p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt))
	else: return
	var go := Vector2.ZERO; var sp := 4.9
	if gun and clear and l < 24:
		p.aim = true
		if l < 6: go = -d; sp = 2.4
		elif l > 17: go = d; sp = 2.6
		else: go = Vector2(-d.y, d.x) * signf(sin(p.phase0 + Time.get_ticks_msec() * .0006)); sp = 1.3
		if p.cool <= 0: p.cool = randf_range(1.5, 2.6) / p.skill; p.warn = .55; p.shot_t = .55
		if p.shot_t > 0:
			p.shot_t -= dt; go = Vector2.ZERO
			if p.shot_t <= 0:
				var mv: float = game.me.speed if not game.car else 8.0; var miss := .03 + mv * .012 + l * .0015
				p.kick = 1; p.joltv.x -= 1.4; shoot(p, atan2(d.x, d.y) + randf_range(-miss, miss) * 1.6, 30, 8.0 * p.skill * Squad.HARM.get(p.weapon, 1.0), tg); _bang(p, l); if p.weapon == "smg" and p.burst < 4: p.burst += 1; p.shot_t = .1
				else: p.burst = 0
	else:
		p.aim = false; var busy := 0
		for q in game.people.list: if q.kind == "foe" and q != p and q.token: busy += 1
		if p.token and (p.cool > 1.0 or l > 6): p.token = false
		elif not p.token and busy < 3 and l < 7 and p.cool <= 0: p.token = true
		var want := 1.35 if p.token or gun else 3.1
		if not clear or l > 14: # 건물을 돌아서 간다
			p.pt -= dt
			if p.pt <= 0: p.pt = 1.0; p.path = PackedVector2Array(game.homes.path(Vector2(p.x, p.z), Vector2(tg.x, tg.z))) if p.inside and game.rooms.cur and game.rooms.cur.has("nav") else City.route(p.x, p.z, tg.x, tg.z) if not clear else PackedVector2Array([Vector2(tg.x, tg.z)])
			p.path = City.trim(p.path, p.x, p.z, p.y); go = (p.path[0] - Vector2(p.x, p.z)).normalized() if p.path.size() else d; sp = 5.6; p.yaw = atan2(go.x, go.y)
		elif l > want + .25: go = d; sp = 5.2 if l > 5 else 3.4
		elif l < want - .5: go = -d; sp = 2.2
		elif not p.token: go = game.brawl.flank(p, d, tg); sp = 1.9
		if p.token and l < 1.9 and p.cool <= 0 and clear and tg.down <= 0:
			var mv: String = game.brawl.attack_of(p); start_move(p, mv); p.warn = MOVES[mv].h; p.cool = randf_range(.8, 1.6) / p.skill * (.55 if p.temper == "boxer" and mv == "foe_jab" and randf() < .5 else 1.0); p.yaw = atan2(d.x, d.y); return
	for q in game.people.list: # 서로 겹치지 않기
		if q != p and not q.hidden and not q.ko and absf(q.x - p.x) < .9 and absf(q.z - p.z) < .9:
			var e := Vector2(p.x - q.x, p.z - q.z); var el := e.length() + .01
			if el < .85: go += e / el * .8
	if go.length() > .05: go = go.normalized(); p.speed = sp; game.people.pace(p, sp, dt); game.people.move(p, go.x, go.y, sp, dt)

## 별 3개부터 경찰도 총을 쓴다
func cop_gun(p: People.Person, l: float, dt: float) -> bool:
	p.weapon = "pistol" if game.stars >= 3 else "fist"; p.aim = false; if p.rank: p.weapon = "smg" if p.seed < .6 else "rifle"
	if game.stars >= 3 and not game.car and not p.inside and game.state == "play" and (is_gun(weapon) or not game.cover.on.is_empty()) and game.squad.tick(p, game.me, 6.0 if not p.rank else 8.0, dt): return true
	if game.stars < 3 or game.car or l > 24 or l < 2.5 or game.state != "play" or City.blocked(p.x, p.z, game.px, game.pz, 1.3, p.y, game.me.y): return false
	p.aim = true; p.cool -= dt
	if p.cool <= 0: p.cool = randf_range(1.6, 2.6); p.warn = .5; p.shot_t = .5
	if p.shot_t > 0:
		p.shot_t -= dt
		if p.shot_t <= 0: p.kick = 1; var ms: float = .04 + game.me.speed * .015; shoot(p, atan2(game.px - p.x, game.pz - p.z) + randf_range(-ms, ms) * 1.6, 30, 6.0, game.me); _bang(p, l)
	return l < 14

func tick(dt: float) -> void:
	combo_t -= dt; cool -= dt; hits_t -= dt; slow = maxf(0, slow - dt / maxf(Engine.time_scale, .1)); mark -= dt; bloom = maxf(0, bloom - dt * 2.2); queued -= dt
	if hits_t <= 0: hits_row = 0
	game.brawl.tick(dt); game.guns.tick(dt); _swap(); var me: People.Person = game.me; me.weapon = weapon if me.mo.is_empty() else "fist"; var on_ := riding(); ride_aim -= dt
	if queued > 0 and me.at <= .1 and me.stag <= 0 and me.down <= 0: attack()
	aiming = me.mo.is_empty() and game.hud.guard and is_gun(weapon) and not on_ and me.down <= 0 and game.state == "play"
	if aiming: # 버튼을 누르고 있으면 겨눈다. 가까운 표적 쪽으로 시점이 살짝 끌린다
		me.stance = 1.0; pick_lock(WEAPONS[weapon].r)
		if lock and game.opt.assist > 0: game.cam_yaw = lerp_angle(game.cam_yaw, atan2(lock.x - me.x, lock.z - me.z), (1.6 if game.opt.assist == 1 else 3.6) * dt)
		me.yaw = lerp_angle(me.yaw, atan2(lock.x - me.x, lock.z - me.z) if lock else game.cam_yaw, minf(1, 20 * dt))
	var g: bool = game.hud.guard and not is_gun(weapon) and not game.car and me.down <= 0 and me.stag <= 0 and game.state == "play"
	guard_t = guard_t + dt if g and guard else 0.0; guard = g; me.guard = g
	if g:
		me.stance = 2; pick_lock(6.0)
		if lock: me.yaw = lerp_angle(me.yaw, atan2(lock.x - me.x, lock.z - me.z), minf(1, 14 * dt))
	me.rel = 1 - reload / float(WEAPONS[weapon].load) if reload > 0 and is_gun(weapon) else -1.0; me.pump = sin(clampf((.62 - cool) / .4, 0, 1) * PI) if weapon == "shotgun" and cool > .2 else 0.0
	if reload > 0:
		reload -= dt
		if reload <= 0: _refill(weapon)
	if is_gun(weapon) and game.hud.fire: attack()
	elif is_gun(weapon) and (not on_ or can_ride()) and Engine.get_physics_frames() % 6 == 0: pick_lock(WEAPONS[weapon].r)
	me.aim = is_gun(weapon) and me.stance > 0 and not g and not me.hid
	if on_:
		me.aim = can_ride() and ride_aim > 0
		if me.aim:
			me.ay = lerp_angle(me.ay, _toward(), minf(1, 16 * dt))
			if game.hud.fire and (lock or carlock) and game.opt.assist > 0 and not (game.car and game.opt.cabin): game.cam_yaw = lerp_angle(game.cam_yaw, _toward(), 1.8 * dt)
	if carlock and (carlock.dead or carlock.gone): carlock = null
	if lock and (lock.ko or lock.hidden or lock.gone or Vector2(lock.x - me.x, lock.z - me.z).length() > 45): lock = null
	for i in range(_tr.size() - 1, -1, -1):
		_tr[i][3] -= dt
		if _tr[i][3] <= 0: _tr.remove_at(i)
	for i in _tr.size():
		var t: Array = _tr[i]; var f := Vector3(sin(t[1]), 0, cos(t[1])); _trm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[1]) * Basis.from_scale(Vector3(.025, .025, t[2])), t[0] + f * t[2] / 2))
	_trm.visible_instance_count = _tr.size()

## 남이 쏜 총: 가까우면 날카롭고 멀면 둔하게 울린다
func _bang(p, l: float) -> void: Sfx.at(game.guns.feel(p.weapon).snd if l < 38 else "shotfar", Vector3(p.x, p.y + 1.4, p.z), .9, randf_range(.94, 1.06), 16)

## 차창 밖으로 내민 팔과 권총을 그린다
func pose() -> void:
	var c = game.car; var me: People.Person = game.me; var show_: bool = c != null and not c.spec.has("cls") and me.aim and game.state == "play"
	if _arm == null:
		if not show_: return
		_arm = Node3D.new(); add_child(_arm); _sleeve = Geo.mat({roughness = .9, vertex_color_use_as_albedo = false}); _palm = Geo.mat({roughness = .55, vertex_color_use_as_albedo = false})
		var a := Geo.new(); a.body([[-.31, .050, .052], [-.27, .054, .056], [-.14, .058, .060], [.03, .066, .066]], Color.WHITE, 2.2, 14); var b := Geo.new(); b.body([[-.235, .034, .036], [-.22, .040, .043], [-.10, .047, .049], [.0, .052, .054], [.04, .040, .042]], Color.WHITE, 2.2, 14)
		var h := Geo.new(); h.body([[-.345, .014, .022], [-.325, .029, .038], [-.28, .033, .043], [-.24, .028, .033], [-.21, .026, .029]], Color.WHITE, 2.4, 12)
		for e in [[a.mesh(_sleeve), "a"], [b.mesh(_sleeve), "b"], [h.mesh(_palm), "h"], [game.people._m.pistol.mesh, "g"]]: var i := MeshInstance3D.new(); i.mesh = e[0]; i.name = e[1]; _arm.add_child(i)
	_arm.visible = show_; if not show_: return
	_sleeve.albedo_color = me.top.darkened(.28).lerp(Color(.35, .33, .32), .15); (_arm.get_node("a") as Node3D).visible = not game.opt.cabin; _palm.albedo_color = me.skin
	var y := me.ay; var k := me.kick * me.kick; var o := _window(c, y); var f := Vector3(sin(y), .10 * k, cos(y)).normalized(); var s := 1.0 if angle_difference(c.yaw, y) > -.35 else -1.0; var L := Vector3(cos(c.yaw), 0, -sin(c.yaw)) * s # 창 쪽
	var sh := o - L * .20 - Vector3(sin(c.yaw), 0, cos(c.yaw)) * .16 - Vector3(0, .02, 0); var to := o + L * .05 + f * (.30 - .05 * k) + Vector3(0, .05, 0); var r := Figure.reach(sh, to, L * .5 - Vector3.UP, .30, .285); var fo: Transform3D = r[1]
	(_arm.get_node("a") as Node3D).global_transform = r[0]; for n in ["b", "h"]: (_arm.get_node(n) as Node3D).global_transform = fo
	var G := Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -.24 * k) * Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)); var gp := fo * Vector3(0, -.30, 0); (_arm.get_node("g") as Node3D).global_transform = Transform3D(G, gp - G * Vector3(0, -.345, -.015))
