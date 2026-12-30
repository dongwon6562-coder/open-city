class_name React
## 놀라거나 부딪힌 사람이 저마다 다르게 움직이기. p.fright = {k 무엇을, t 남은 시간, d 알아차릴 때까지, x z 놀란 곳, on 시작했나}
## 총소리: run 움찔하고 달아남, duck 머리를 감싸고 주저앉음, freeze 얼어붙음, back 손을 들고 뒷걸음, look 멀리서 돌아보고 휴대폰으로 찍음
## 부딪힘: mad 돌아서서 따짐, sorry 비켜서며 사과, wob 휘청, shrug 툭툭 털고 감

const SORRY := ["아, 미안해요.", "죄송해요, 못 봤어요."]
const WOB := ["아이고, 조심해요."]
const SHRUG := ["…괜찮아요."]
const LOOK := ["방금 총소리였어?"]
const DUCK := ["다들 엎드려요!"]
const FREEZE := ["어떡해, 어떡해…"]

## 겁 없음 0~1. 주민은 명부의 성격, 뜨내기는 생김새 씨앗
static func nerve(p, game) -> float:
	if p.id >= 0 and game.folk and p.id < game.folk.souls.size(): return game.folk.souls[p.id].nerve
	return fmod(p.seed * 71.3, 1.0)
## 달아나는 빠르기: 나이와 사람마다
static func rush(p) -> float: return (2.5 if p.old else 4.2) + fmod(p.seed * 43.7, 1.0) * (.7 if p.old else 1.3)

static func scare(p, x: float, z: float, game) -> void:
	var l := Vector2(p.x - x, p.z - z).length(); var again: bool = p.flee > 0 or not p.fright.is_empty() and p.fright.has("x")
	if again and not (p.fright.get("k", "") in ["look", "back"] and l < 11): p.flee = maxf(p.flee, randf_range(3, 6)); p.fx = x; p.fz = z; return # 이미 겁먹은 사람은 하던 대로
	p.flee = randf_range(4, 8); p.fx = x; p.fz = z; if p.call > 0 or p.hands > 0: return
	if p.stop < 1000: p.stop = 0.0
	var n := nerve(p, game); var r := randf(); var k := "run"
	if again: k = "run"
	elif p.old: k = "duck" if r < .3 else "freeze" if r < .65 else "run"
	elif n > .78: k = "look" if l > 11 else "back" if r < .7 else "run"
	elif n < .32: k = "duck" if r < .5 else "freeze" if r < .75 else "run"
	elif l > 16 and r < .4: k = "look"
	else: k = "duck" if r < .16 else "freeze" if r < .26 else "back" if r < .36 and l < 10 else "run"
	p.fright = {k = k, t = {run = randf_range(.22, .45), duck = randf_range(1.8, 3.6), freeze = randf_range(1.2, 2.4), back = randf_range(1.4, 2.4), look = randf_range(2.6, 5.0)}[k], d = .05 + l / 170.0 + randf() * .18, x = x, z = z, on = false, s = p.seed}

static func bump(p, d: Vector2, hard: float, game) -> String:
	var n := nerve(p, game); var k := "wob" if p.old or hard > 4.4 and n < .6 else "mad" if n > .66 or p.pushed > 1 and n > .35 else "sorry" if n < .36 else "shrug"
	p.fright = {k = k, t = {wob = 1.5, mad = 1.9, sorry = 1.3, shrug = 1.2}[k], d = 0.0, on = false, dx = d.x, dz = d.y, s = p.seed}; p.stop = maxf(p.stop, p.fright.t) if p.stop < 1000 else p.stop; return k

## 한 걸음. true면 이 사람은 지금 다른 일을 하지 않는다
static func drive(p, dt: float, P) -> bool:
	var f: Dictionary = p.fright; var game = P.game
	if p.call > 0 or p.hands > 0 or p.sit > 0 or not p.duty.is_empty() or f.has("x") and p.flee <= 0: done(p); return false
	if f.d > 0:
		f.d -= dt; p.go = maxf(0, p.go - 3 * dt); p.speed = p.go
		if f.d > 0: P.pace(p, p.go, dt); P.move(p, sin(p.yaw), cos(p.yaw), p.go, dt); return true
	if not f.on: _begin(p, f, game)
	f.t -= dt; f.a = f.get("a", 0.0) + dt; p.umb = false; if p.stop > 0 and p.stop < 1000: p.stop = maxf(0, p.stop - dt)
	var to: Vector2 = Vector2(f.x - p.x, f.z - p.z) if f.has("x") else Vector2(game.px - p.x, game.pz - p.z); var at := atan2(to.x, to.y); var t: float = f.a; var go := 0.0; var H := Vector3.ZERO; var A := {}
	var sh := sin(t * 31 + p.phase0) * .004 # 떨림
	match f.k:
		"run": A = _hands(p, Vector3(-.16, -.10, .24), Vector3(.18, -.16, .22), .1, .16)
		"duck":
			p.duck = move_toward(p.duck, .86, dt * 4.5); var w := smoothstep(0.0, 1.0, p.duck); A = _hands(p, Vector3(-.10, .20 - .68 * w + sh, .02 + .36 * w), Vector3(.10, .22 - .68 * w - sh, .03 + .36 * w), .3, .30); A.pr = Vector3(-.6, -.6, .8); A.pl = Vector3(.6, -.6, .8); A.look = Vector2(.35 * sin(t * 1.9 + p.phase0), -.45)
		"freeze": A = _hands(p, Vector3(-.055, -.05 + sh, .20), Vector3(.075, -.09 - sh, .19), .25, -.03); A.look = Vector2(clampf(angle_difference(p.yaw, at), -1.1, 1.1), 0); p.yaw = lerp_angle(p.yaw, at, minf(1, 1.2 * dt))
		"back":
			p.yaw = lerp_angle(p.yaw, at, minf(1, 5 * dt)); go = 1.05 if absf(angle_difference(p.yaw, at)) < .7 else 0.0; A = _hands(p, Vector3(-.20, -.06 + sh, .33), Vector3(.21, -.09 - sh, .30), -.1, -.06); A.look = Vector2(0, 0)
		"look":
			if t > .35: p.yaw = lerp_angle(p.yaw, at, minf(1, 3.2 * dt))
			A = _hands(p, Vector3(-.17, -.50, .06), Vector3(.17, -.50, .06), .45, .03); A.look = Vector2(clampf(angle_difference(p.yaw, at), -1.1, 1.1), .05)
			if t > 1.0 and f.s > .45 and p.carry == "": A.r = Street.h(p, -.06, .11 + sh * .5, .42); A.tel = true; A.pr = Vector3(-.6, -.9, -.2) # 휴대폰으로 찍는다
			elif t < 1.6 and p.carry == "": A.r = Street.h(p, -.05, .235, .13); A.pr = Vector3(-1, -.1, .3); A.fist = .05 # 손으로 해를 가리고 본다
		"mad":
			p.yaw = lerp_angle(p.yaw, at, minf(1, 7 * dt)); var c := maxf(0, sin(t * 7.5)); A = _hands(p, Vector3(-.30, -.16 - .06 * c, .30), Vector3(.30, -.18 - .05 * c, .28), .05, .07)
			if f.s > .5: A = _hands(p, Vector3(-.12, -.10 - .05 * c, .42), Vector3(.17, -.50, .06), .6, .09)
			A.look = Vector2(0, 0)
		"sorry":
			p.yaw = lerp_angle(p.yaw, at, minf(1, 4 * dt)); go = .8 if t < .45 else 0.0; A = _hands(p, Vector3(-.13, -.17, .27), Vector3(.14, -.19, .25), 0.0, .06 + .10 * sin(clampf(t - .4, 0, .6) / .6 * PI)); A.look = Vector2(clampf(angle_difference(p.yaw, at), -1.1, 1.1), -.08)
		"wob": A = _hands(p, Vector3(.02, -.16, .17), Vector3(.36, -.24 + .05 * sin(t * 8), .16) if t < .6 else Vector3(.17, -.48, .08), .15, .16 * exp(-t * 1.5)); A.look = Vector2(clampf(angle_difference(p.yaw, at), -1.1, 1.1), 0); A.roll = .10 * sin(t * 6) * exp(-t * 2.2)
		"shrug": A = _hands(p, Vector3(.13, -.20 + .05 * sin(t * 13), .20) if t < .75 else Vector3(-.17, -.50, .06), Vector3(.21, -.42, .10), .2, .02); A.look = Vector2(clampf(angle_difference(p.yaw, at), -1.1, 1.1), 0) if t < .8 else Vector2.ZERO
	if p.carry != "": A.l = Street.h(p, .17, -.50, .06)
	if f.k != "run" or t < .35: Street.ease_(p, A, dt, 11.0 if f.k in ["run", "duck", "freeze"] else 7.5)
	p.go = move_toward(p.go, go, 4 * dt); p.speed = p.go
	if p.go > .02: var b := (-to).normalized(); P.pace(p, -p.go, dt); P.move(p, b.x, b.y, p.go, dt) # 뒷걸음
	if f.t <= 0:
		if f.k == "look": p.flee = 0.0 if nerve(p, game) > .5 else 2.0; p.was = maxf(p.was, .1) # 겁 없는 사람은 가던 길을 간다
		done(p)
	return true
static func done(p) -> void:
	p.fright = {}
	if p.duty.is_empty(): p.act = {}
static func _hands(p, r: Vector3, l: Vector3, fist: float, lean: float) -> Dictionary: return {r = Street.h(p, r.x, r.y, r.z), l = Street.h(p, l.x, l.y, l.z), pr = Vector3(-.75, -.7, -.3), pl = Vector3(.75, -.7, -.3), fist = fist, lean = lean}
static func _begin(p, f: Dictionary, game) -> void:
	f.on = true; var s: Array = {duck = DUCK, freeze = FREEZE, look = LOOK, sorry = SORRY, wob = WOB, shrug = SHRUG}.get(f.k, [])
	if f.has("x"): # 소리에 몸이 먼저 움츠러든다
		p.joltv += Vector3(randf_range(2.2, 4.2), randf_range(-1.6, 1.6), randf_range(-1, 1)) * (.5 if f.k == "look" else 1.0); Mien.show(p, {run = "shock", duck = "fear", freeze = "shock", back = "fear", look = "shock"}[f.k], f.t if f.k != "look" else .9)
		if s and randf() < .3 and p.say_t <= 0 and Vector2(p.x - game.px, p.z - game.pz).length() < 16 and not game.people.list.any(func(q): return q.say_t > 0): game.law.say(p, s.pick_random())
	else: Mien.show(p, {mad = "angry", sorry = "doubt", wob = "pain", shrug = "doubt"}[f.k], f.t)
