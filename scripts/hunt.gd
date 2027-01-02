class_name Hunt
extends Node3D
## 사냥: 바람과 발자국, 짐승이 나를 알아채는 정도, 맞힌 자리, 손질, 가방, 드문 큰 짐승. 짐승의 몸과 무리는 animals.gd
## 가방(rec.bag)과 기록은 game.jobs.rec에 함께 저장된다. 가방 한 칸 {t: pelt·meat·fish, k, s 별, kg}

const GAME := { ## 이름, 별 셋 가죽 값, 고기 덩이, 몸무게, 깨끗한 총, 한 발로 어려워 더 쏴도 되는 수, 발자국 [모양, 크기, 보폭]
	deer = {n = "사슴", p = 120, m = 2, kg = [42, 78], gun = ["rifle", "pistol"], more = 0, foot = [0, .17, .62]}, stag = {n = "수사슴", p = 170, m = 3, kg = [70, 130], gun = ["rifle"], more = 0, foot = [0, .20, .68]},
	bear = {n = "곰", p = 480, m = 5, kg = [150, 340], gun = ["rifle", "shotgun"], more = 3, foot = [1, .34, .75]}, boar = {n = "멧돼지", p = 150, m = 3, kg = [60, 150], gun = ["rifle", "shotgun"], more = 1, foot = [0, .15, .5]},
	wolf = {n = "늑대", p = 150, m = 1, kg = [32, 58], gun = ["rifle", "pistol"], more = 0, foot = [1, .19, .66]}, rabbit = {n = "토끼", p = 35, m = 1, kg = [1.2, 2.6], gun = ["pistol"], more = 0, foot = [3, .30, .75]}, horse = {n = "들말", p = 0, m = 0, kg = [300, 400], gun = [], more = 0, foot = [2, .21, .8]}}
const STAR := [0.0, .2, .5, 1.0]
const ZONE := {head = ["머리", 3.2], heart = ["급소", 2.8], body = ["몸통", .8], leg = ["다리", .5]}
const MEAT := 12; const MEAT_P := 9
## 드문 큰 짐승 [이름, 짐승, 나오는 시각, 날씨(빈 것은 아무 때나), 몸 크기, 체력, 값, 둘레, 때를 알려 주는 말]
const LEG := [["흰 사슴 고스트", 3, 4.5, 8.5, ["fog", "clear", "cloud"], 1.24, 240.0, 2200, Vector2(-1500, -3700), "눈처럼 흰 털이 나무껍질에 걸려 있어요. 이슬이 마르지 않은 새벽에 다니는 것 같아요"],
	["늙은 곰 올드 모스", 5, 16.0, 20.5, [], 1.32, 900.0, 4200, Vector2(-3400, -4600), "발톱 자국이 내 키보다 높이 나 있어요. 해 질 무렵에 먹이를 찾는 것 같아요"],
	["외눈 늑대 애시", 7, 21.0, 4.5, [], 1.36, 260.0, 3000, Vector2(2600, -5900), "재처럼 검은 털이에요. 다른 늑대들이 이 길을 피해 다녀요. 깊은 밤에만 나올 거예요"],
	["왕멧돼지 러스티", 6, 0.0, 24.0, ["rain", "storm"], 1.42, 520.0, 2600, Vector2(1900, -2300), "진흙 목욕을 한 구덩이예요. 비가 와서 땅이 질어지면 다시 올 것 같아요"]]
const PACKS := [[6, "작은 자루", 0], [12, "사냥 배낭", 240], [22, "큰 사냥 배낭", 950]]
const DIRS := ["북", "북동", "동", "남동", "남", "남서", "서", "북서"]

var game; var wind := Vector2.RIGHT; var gust := .5; var trails := {}; var drops := [] ## 바람이 부는 쪽과 세기, 칸마다 발자국 길, 핏자국 [자리, 크기]
var act := 0.0; var _of: Animals.Beast = null; var _t := 0.0; var _mt := 0.0; var _mm: MultiMesh; var _tm: ShaderMaterial; var _at := Vector2.INF; var _dirty := true; var _aim := {}; var _aim_f := -1; var _near := false; var _low := false; var legs := []; var _call := 20.0; var _hint := 0.0; var full_t := 0.0

func setup(g) -> void:
	game = g; var q := QuadMesh.new(); q.size = Vector2.ONE; q.orientation = PlaneMesh.FACE_Y; var m := ShaderMaterial.new(); m.shader = load("res://scripts/track.gdshader"); m.render_priority = 1
	_mm = MultiMesh.new(); _mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_custom_data = true; _mm.mesh = q; _mm.instance_count = 360; _mm.visible_instance_count = 0; var mi := MultiMeshInstance3D.new(); mi.multimesh = _mm; mi.material_override = m; _tm = m; mi.custom_aabb = Geo.ALL; mi.cast_shadow = 0; add_child(mi)
	for i in LEG.size(): legs.append(_lair(i))
func rec() -> Dictionary: return game.jobs.rec
static func info(b: Animals.Beast) -> Dictionary: return GAME.get(Animals.KIND[b.k], {})
static func prey(b: Animals.Beast) -> bool: return b.k in [Animals.DEER, Animals.STAG] or b.k > Animals.DOG
## 숲에 나와 걷는 중인가
func wild() -> bool: return game.state == "play" and not game.me.inside and World.out(game.px, game.pz) and World.district(game.px, game.pz) == "wild"
## 여기서 쏘는 것은 사냥이다: 가까이 다른 사람이 없는 들과 숲
func fair() -> bool: return wild() and game.stars == 0 and not game.people.list.any(func(p): return p != game.me and not p.ko and not p.ally and p.kind != "foe" and absf(p.x - game.px) < 40 and absf(p.z - game.pz) < 40)

# ---------- 드문 큰 짐승 ----------
## 큰 짐승이 사는 칸: 정한 자리에서 가장 가까운, 사슴이 살 만한 숲
func _lair(i: int) -> Vector2i:
	var c := Vector2i((LEG[i][8] / 260.0).floor())
	for r in 12: for a in range(-r, r + 1): for e in range(-r, r + 1):
		if maxi(absi(a), absi(e)) != r: continue
		var w := Animals.wild_at(c + Vector2i(a, e)); if w.size() and w[0] != Animals.HORSE and c + Vector2i(a, e) not in legs: return c + Vector2i(a, e)
	return c
func leg_of(c: Vector2i) -> int: return legs.find(c)
func leg_time(i: int) -> bool: var L: Array = LEG[i]; var h: float = game.hour; return (h >= L[2] and h < L[3] if L[2] < L[3] else h >= L[2] or h < L[3]) and (L[4].is_empty() or game.weather.like() in L[4] or game.weather.kind in L[4])
func leg_ready(i: int) -> bool: return not rec().has("leg%d" % i) and int(rec().get("legc%d" % i, 0)) >= 3 and leg_time(i)
func leg_at(i: int) -> Vector2: return Animals.wild_at(legs[i])[1]
func leg_make(i: int, h: Dictionary, r: RandomNumberGenerator) -> void:
	var L: Array = LEG[i]; var v: Vector2 = h.c; var b: Animals.Beast = game.animals.make(L[1], v.x, v.y, r); b.leg = i; b.size = L[5]; b.hp = L[6]; b.col = [Color(.62, .60, .56, .4), Color(.035, .026, .020, .4), Color(.016, .016, .018, .4), Color(.115, .045, .018, .4)][i]; b.herd = h; h.l.append(b)
	game.hud.toast("%s의 기척이 느껴져요. 바람을 등지지 말고 천천히 다가가세요" % LEG[i][0]); Sfx.play("bugle" if i == 0 else "howl" if i == 2 else "growl", .35, .8)

# ---------- 바람과 눈치 ----------
func _breeze() -> void:
	var c: float = game.clock; var a := c * .31 + sin(c * .83) * .9 + sin(c * .27) * 1.4; wind = Vector2(cos(a), sin(a)); gust = clampf(.42 + .22 * sin(c * 1.9) + .3 * game.weather.rain + (.2 if game.weather.like() == "storm" else -.15 if game.weather.kind == "fog" else 0.0), .15, 1.0)
## 내 냄새가 이 짐승에게 닿는 거리. 바람이 나에게서 짐승 쪽으로 불면 멀리 간다
func smell(to: Vector2) -> float: return lerpf(5.0, 30.0 + 34.0 * gust, smoothstep(.35, .92, to.normalized().dot(wind))) * (.35 if game.clock < float(rec().get("scent", -1.0)) else 1.0)
func reach(b: Animals.Beast, me: Vector2, v: float) -> Array: ## 알아채는 거리와 까닭
	var to := me - Vector2(b.x, b.z); var l := maxf(to.length(), .01); var duck: bool = game.me.duck > .35; var fr := Vector2(sin(b.yaw), cos(b.yaw)).dot(to / l); var dim: float = 1.0 - .3 * game.night - .3 * maxf(game.weather.rain, game.weather.fog)
	var see: float = (44.0 if v > 4 else 30.0 if v > 2.3 else 20.0 if v > .4 else 12.0) * lerpf(.5, 1.25, (fr + 1) / 2) * (.55 if duck else 1.0) * dim
	var hear: float = (42.0 if v > 4 else 25.0 if v > 2.3 else 12.0 if v > .4 else 2.0) * (.45 if duck else 1.0) * (1 - .5 * game.weather.rain)
	var sm := smell(-to); var r := maxf(see, maxf(hear, sm)); if b.k == Animals.BEAR: r = maxf(see * .8, maxf(hear * .8, sm * 1.15))
	return [r, "냄새" if sm >= see and sm >= hear else "소리" if hear >= see else "모습"]
func sense(b: Animals.Beast, dt: float, me: Vector2) -> void:
	var v: float = absf(game.car.speed()) if game.car else game.saddle.on.sp * .5 if game.saddle.on else game.me.speed
	if b.st == "run" or b.st == "hunt": b.wary = .7; return
	if game.car:
		if b.d < (62.0 if v > 6 else 30.0): b.wary = 1.0
	else:
		var R := reach(b, me, v); b.why = R[1]
		if b.d < R[0]: b.wary += dt * (.22 + 1.6 * (1 - b.d / R[0]) + (3.0 if b.d < 5 else 0.0))
		else: b.wary = maxf(0, b.wary - dt * .13)
	if b.wary >= 1: _alarm(b, me)
	elif b.wary > .3 and b.st not in ["look", "run", "hunt"]: b.st = "look"; b.t = randf_range(2, 4)
func _alarm(b: Animals.Beast, me: Vector2) -> void:
	b.wary = .8
	match b.k:
		Animals.BEAR: _mode(b, "charge" if b.d < 9 or b.hurt > 0 else "warn")
		Animals.BOAR: if b.d < 18 and not game.car and (b.pat > .5 or b.leg >= 0): _mode(b, "charge") 
		Animals.WOLF: if _bold() and not game.car: for o in b.herd.get("l", [b]): if not o.dead: _mode(o, "stalk")
	if b.st != "hunt": 
		if b.d < 70 and not game.car and _hint <= 0: _hint = 9.0; game.hud.toast({"냄새": "바람이 냄새를 실어 갔어요. 바람을 마주 보고 다가가세요", "소리": "발소리를 들었어요. 조이스틱을 살살 밀면 몸을 낮춰요", "모습": "들켰어요. 뒤쪽에서 몸을 낮추고 다가가세요"}[b.why])
		game.animals.spook(b.x, b.z, 26 if b.herd.is_empty() else 1.0); game.animals._run(b, me.x, me.y); for o in b.herd.get("l", []): if not o.dead and o.st != "run": game.animals._run(o, me.x, me.y)
func _bold() -> bool: return game.hour > 19.5 or game.hour < 5.5
func fire_near(v: Vector2, r := 9.0) -> bool: return game.outdoors.fires.any(func(f): return f[3] and f[0].distance_to(v) < r)

# ---------- 덤비는 짐승 ----------
func _mode(b: Animals.Beast, m: String) -> void:
	if b.st == "hunt" and b.mode == m: return
	if b.st != "hunt": b.tries = 0
	b.st = "hunt"; b.mode = m; b.t = {warn = 7.0, charge = 5.0, past = 1.1, stalk = randf_range(1.5, 4.5), back = 1.6, beg = 30.0}[m]
	var at := Vector3(b.x, b.y + .8, b.z)
	if m == "warn": Sfx.at("growl", at, 1, .95, 12); game.hud.toast("곰이 경고하고 있어요. 뛰지 말고 천천히 물러나세요")
	elif m == "charge" and b.k == Animals.BEAR: Sfx.at("growl", at, 1, 1.1, 14)
	elif m == "charge" and b.k == Animals.BOAR: Sfx.at("growl", at, .8, 1.9, 9)
	elif m == "stalk" and b.tries == 0 and b.bark <= 0: b.bark = 20.0; Sfx.at("howl", at, .9, randf_range(.95, 1.08), 26); if _hint <= 0: _hint = 12.0; game.hud.toast("늑대들이 둘러싸고 있어요! 불 가까이에서는 잘 덤비지 못해요")
const BITE := {5: [38.0, 1.0], 6: [22.0, .8], 7: [13.0, 0.0]} ## 다치는 정도, 넘어지는 힘
func mind(b: Animals.Beast, dt: float, me: Vector2) -> float: ## 걷고 싶은 빠르기
	var S: Array = Animals.SPEC[b.k]; var to := me - Vector2(b.x, b.z); var l := maxf(to.length(), .01); var ya := atan2(to.x, to.y); var safe: bool = game.car != null or game.me.inside or game.moves.swims(game.me) or not game.me.mo.is_empty() or game.me.y > b.y + 1.8 or game.state != "play"
	if safe or l > 75 or b.hp < Animals.SPEC[b.k][5] * (.22 if b.leg < 0 else .06): _leave(b, me); return S[4]
	match b.mode:
		"beg": return game.camp.beg(b, dt, me)
		"warn":
			b.yaw = lerp_angle(b.yaw, ya, minf(1, dt * 4)); if l < 10 or game.me.speed > 4 and l < 24: _mode(b, "charge")
			elif b.t <= 0: _leave(b, me)
			return 0.0
		"charge":
			b.yaw = rotate_toward(b.yaw, ya, dt * (5.5 if b.k == Animals.WOLF else 3.4 if l > 6 else 1.7)); var fr := cos(angle_difference(b.yaw, ya))
			if l < S[1] * b.size * .5 + .75 and fr > .35: _bite(b, to / l)
			elif b.t <= 0 or fr < -.2 and l < 5: b.tries += 1; _mode(b, "past")
			return S[4] * (.93 if b.k != Animals.WOLF else .85)
		"past": # 지나쳐 달려갔다가 돌아선다
			if b.t <= 0:
				if b.tries >= (2 if b.k == Animals.BOAR else 4) or b.k == Animals.BEAR and game.me.down > 0 and randf() < .7: _leave(b, me)
				else: _mode(b, "charge" if b.k != Animals.WOLF else "back")
			return S[4] * .8
		"back": b.yaw = rotate_toward(b.yaw, ya + PI, dt * 5); if b.t <= 0: _mode(b, "stalk"); b.t = randf_range(2, 5); return S[4] * .7
		"stalk": # 거리를 두고 빙 돌다가 한 마리씩 달려든다
			var pack: Array = b.herd.get("l", [b]).filter(func(o): return not o.dead and not o.gone); var all: int = b.herd.get("l", [b]).size()
			if pack.size() * 2 <= all and all > 1: for o in pack: _leave(o, me)
			var lit := fire_near(me); var R := 14.0 if lit else 9.0; b.yaw = rotate_toward(b.yaw, ya + b.side * (PI / 2 + clampf((R - l) * .16, -1.0, .9)), dt * 4)
			if b.t <= 0: b.t = randf_range(2.5, 5.5); if l < R + 5 and not pack.any(func(o): return o.mode == "charge") and randf() < (.18 if lit else .8): _mode(b, "charge"); b.t = 2.6
			return 3.0 if l < R + 6 else S[4] * .6
	return 0.0
func _leave(b: Animals.Beast, me: Vector2) -> void: b.st = "walk"; b.wary = 0.0; game.animals._run(b, me.x, me.y); b.t = 7.0
func _bite(b: Animals.Beast, d: Vector2) -> void:
	var B: Array = BITE[b.k]; var me: People.Person = game.me; b.tries += 1; b.mode = "past"; b.t = 1.0 if b.k != Animals.WOLF else .4; if me.down > 0: return
	var k: float = 1.0 + .3 * float(b.leg >= 0); Sfx.at("growl", Vector3(b.x, b.y + .8, b.z), .9, {5: 1.0, 6: 1.9, 7: 1.6}[b.k], 9); Sfx.play("hit", .9, .8); game.shake = maxf(game.shake, .5)
	if game.saddle.on: game.saddle.drop(3.0)
	if game.fight.guard and b.k == Animals.WOLF: game.harm(B[0] * .3); return
	game.harm(B[0] * k); game.fight.bleed(Vector3(me.x, me.y + 1.0, me.z), d, 2); game.grime.wound(me, ["arm", "leg", "gut"].pick_random(), d, .5)
	if B[1] > 0 and game.state == "play": game.people.knock(me, d.x * 7 * B[1], d.y * 7 * B[1], .8); me.down = minf(me.down, 1.7)
## 다친 짐승이 달아날지 덤빌지
func angry(b: Animals.Beast) -> void:
	if b.dead or b.d > 60 or game.car: return
	if b.k == Animals.BEAR and randf() < .75 or b.k == Animals.BOAR and randf() < .6: b.st = "walk"; _mode(b, "charge"); b.t = 7.0
	elif b.k == Animals.WOLF and _bold(): b.st = "walk"; _mode(b, "stalk")

# ---------- 겨누기와 맞힌 자리 ----------
## 화면 가운데가 가리키는 짐승 {b, t 몸 앞뒤(m), h 높이, p 맞을 자리, z 부위}. 조준선은 사람 어깨가 아니라 카메라에서 나간다
func aimed() -> Dictionary:
	var fr := Engine.get_physics_frames(); if fr == _aim_f: return _aim
	_aim_f = fr; _aim = {}; if not game.fight.aiming or game.me.inside or not _near: return _aim
	var c: Vector3 = game.cam_pos; var o := Vector2(c.x, c.z); var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var best := 1e9; var as_: float = [.0, .006, .011][int(game.opt.assist)]; var r: float = Fight.WEAPONS[game.fight.weapon].r * 1.15 + 3
	for b in game.animals.list:
		if b.dead or b.gone or b.d > r or not prey(b): continue
		var d := Vector2(b.x, b.z) - o; var a := d.dot(f); if a < 1.5 or a > best: continue
		var S: Array = Animals.SPEC[b.k]; var pv: PackedVector2Array = game.animals.piv[b.k]; var u := Vector2(sin(b.yaw), cos(b.yaw)); var L: float = S[1] * .55; var hz: float = pv[7].y + .12; var tall: float = S[8]; var pad: float = (.05 + a * as_) / b.size; var x := f.cross(u)
		var off := -d.cross(f); var t: float = (-f.cross(d) / x if absf(x) > .28 else (L if f.dot(u) < 0 else -L) + off * signf(x) * .3) / b.size; var h: float = (c.y - tan(game.cam_pitch) * a - b.y) / b.size
		if absf(x) <= .28 and absf(off) > S[2] * b.size + pad: continue
		var top: float = maxf(pv[7].x + .16, tall * 1.2) if t > L * .5 else tall * 1.2
		if t < -L - pad or t > hz + pad or h < -pad or h > top + pad: continue
		t = clampf(t, -L, hz); h = clampf(h, .05, top); var low: bool = b.graze > .5
		var z := "head" if t > pv[7].y - .05 and (low or h > pv[7].x - .22 * tall) else "leg" if h < tall * .47 else "heart" if t > L * .02 and (h < tall * 1.12 or t > L * .8) else "body"
		if City.blocked(game.me.x, game.me.z, b.x, b.z, 1.3, game.me.y, b.y): continue
		best = a; _aim = {b = b, t = t, h = h, z = z, p = Vector2(b.x, b.z) + u * t * b.size}
	return _aim
## 내 총에 맞은 짐승. z가 빈 것은 겨누지 않고 쏜 것
func shot(b: Animals.Beast, dmg: float, z: String) -> void:
	var g := info(b); var o := Vector2(game.px, game.pz); if z == "": z = "body" if randf() < .75 else "leg"
	if g.is_empty() or not prey(b): game.animals.hit(b, dmg, o.x, o.y); return
	if b.shots == 0: b.stars = 3; if game.fight.weapon not in g.gun: b.stars -= 1
	b.shots += 1; if z in ["body", "leg"] or b.shots > 1 + g.more: b.stars -= 1
	b.stars = clampi(b.stars, 1, 3); b.zone = z; b.by = true; var k: float = ZONE[z][1]; if z == "leg": b.lame = .6
	if z == "body": b.lame = minf(b.lame, .8)
	b.hurt += maxf(.3, (b.hp - dmg * k) / {body = 18.0, leg = 40.0, heart = 26.0, head = 40.0}[z])
	game.fight.mark = .22; game.fight.mark_ko = dmg * k >= b.hp; var d := (Vector2(b.x, b.z) - o).normalized(); game.fight.bleed(Vector3(b.x, b.y + Animals.SPEC[b.k][8] * .7 * b.size, b.z) - Vector3(d.x, 0, d.y) * .2, d, 2); drop(Vector2(b.x, b.z), .3)
	game.animals.hit(b, dmg * k, o.x, o.y); if not b.dead: angry(b); if b.st == "run": b.t += 3.0; if b.d < 90: game.hud.toast("%s에 맞았어요. 핏자국을 따라가세요" % ZONE[z][0])
func drop(v: Vector2, s: float) -> void: drops.append([v, s, randf()]); _dirty = true; if drops.size() > 90: drops.pop_front()

# ---------- 발자국 ----------
func _trail(c: Vector2i) -> Dictionary: ## 이 칸에 사는 무리가 지나온 길. 씨앗이 정해져 있어 늘 같은 길이다
	var w := Animals.wild_at(c); if w.is_empty(): return {}
	var i := leg_of(c); var k: int = LEG[i][1] if i >= 0 else w[0]; var v: Vector2 = w[1]; var r := RandomNumberGenerator.new(); r.seed = hash(c) + 5; var n := 44 if i < 0 else 58; var P := PackedVector2Array(); var a0 := r.randf() * TAU
	for q in 7: # 막다른 쪽이면 다른 쪽에서 온 것으로 한다
		var l := _path(v, a0 + q * .9, n, r); if l.size() > P.size(): P = l
		if P.size() > n * .8: break
	P.reverse(); if P.size() < 14: return {}
	var cl := [2, P.size() / 2, P.size() - 8] if i >= 0 else range(3, P.size() - 6, 12)
	return {k = k, n = w[2] if i < 0 else 1, p = P, clue = cl, got = -1, hot = 0.0, leg = i, v = v}
func _path(v: Vector2, a: float, n: int, r: RandomNumberGenerator) -> PackedVector2Array:
	var P := PackedVector2Array([v]); var p := v; var bend := r.randf_range(-.02, .02)
	for q in n:
		a += bend + r.randf_range(-.16, .16); var nx := Vector2.INF
		for e in [0.0, .5, -.5, 1.0, -1.0, 1.6, -1.6]: # 물과 벽을 돌아간다
			var u := p + Vector2.from_angle(a + e) * 4; if World.land(u.x, u.y) > 1.2 and absf(World.land(u.x, u.y) - World.land(p.x, p.y)) < 3.4 and World.district(u.x, u.y) == "wild" and not City.solid_at(u.x, u.y, World.land(u.x, u.y) + .5, false): nx = u; a += e; break
		if nx == Vector2.INF: break
		p = nx; P.append(p)
	return P
func _alive(T: Dictionary) -> bool: # 늑대는 밤에만, 큰 짐승은 잡기 전까지만 흔적이 있다
	return T.size() > 0 and (T.k != Animals.WOLF or T.leg >= 0 or _bold()) and (T.leg < 0 or not rec().has("leg%d" % T.leg))
func _scan(me: Vector2) -> void:
	var c := Vector2i((me / 260.0).floor()); if not wild(): if trails.size() and not World.out(me.x, me.y): trails.clear(); _dirty = true
	for k in trails.keys(): if absi(k.x - c.x) > 2 or absi(k.y - c.y) > 2: trails.erase(k); _dirty = true
	if not World.out(me.x, me.y): return
	var n := 0
	for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]: # 가까운 칸부터, 한 번에 둘씩
		var k := c + o; if trails.has(k) or n > 1: continue
		trails[k] = _trail(k); n += 1; _dirty = true
	# 달아난 무리는 새 발자국을 남긴다
	for k in trails:
		var T: Dictionary = trails[k]; var h: Dictionary = game.animals.herds.get(k, {}); if T.is_empty() or h.is_empty() or h.l.is_empty(): continue
		var b: Animals.Beast = h.l[0]; for o in h.l: if o.hurt > 0 and not o.dead: b = o; break
		var v := Vector2(b.x, b.z); if not b.gone and v.distance_to(T.p[-1]) > 14 and v.distance_to(T.p[-1]) < 90: var p0: Vector2 = T.p[-1]; var m := ceili(p0.distance_to(v) / 4); for q in m: T.p.append(p0.lerp(v, (q + 1.0) / m))
		var over: int = T.p.size() - 150; if over > 0: T.p = T.p.slice(over); T.clue = Array(T.clue).map(func(q): return q - over)
		_dirty = _dirty or b.st == "run"
func clue() -> Array: ## 지금 살펴볼 수 있는 흔적 [칸, 몇 번째]
	if game.car or game.me.inside or game.me.down > 0 or game.saddle.on: return []
	var me := Vector2(game.px, game.pz); for k in trails: var T: Dictionary = trails[k]; if _alive(T): for i in T.clue.size(): if i > T.got and T.clue[i] >= 0 and T.p[mini(T.clue[i], T.p.size() - 1)].distance_to(me) < 2.4: return [k, i]
	return []
func _look(k: Vector2i, i: int) -> void:
	var T: Dictionary = trails[k]; T.got = i; T.hot = 100.0; _dirty = true; Sfx.play("grass", .6); game.me.duck = .7; var v: Vector2 = T.p[-1]; var d := v - Vector2(game.px, game.pz); var dir: String = DIRS[posmod(roundi(atan2(d.x, -d.y) / (TAU / 8)), 8)]
	if T.leg >= 0:
		var L: Array = LEG[T.leg]; var key := "legc%d" % T.leg; var n := maxi(int(rec().get(key, 0)), i + 1); rec()[key] = n; rec()["legr%d" % T.leg] = 1; Sfx.play("go", .5)
		game.hud.toast(L[9] if i < 2 else "%s가 가까이 있어요. %s쪽이에요" % [L[0], dir] if leg_time(T.leg) else "%s의 잠자리예요. 지금은 비어 있어요. %s" % [L[0], when(T.leg)]); game.save(); return
	var g: Dictionary = GAME[Animals.KIND[T.k]]; game.hud.toast("%s %s. %s쪽으로 갔어요. 빛나는 발자국을 따라가세요" % [g.n, "%d마리" % T.n if T.n > 1 else "한 마리", dir])
	if not rec().has("saw_" + Animals.KIND[T.k]): rec()["saw_" + Animals.KIND[T.k]] = 1
func when(i: int) -> String: return ["새벽에, 비가 오지 않을 때 나와요", "해 질 무렵에 나와요", "깊은 밤에 나와요", "비 오는 날에 나와요"][i]
func _draw_tracks(me: Vector2) -> void:
	_dirty = false; _at = me; var n := 0; var R := 31.0; var all := _mm.instance_count
	for q in range(drops.size() - 1, -1, -1):
		var e: Array = drops[q]; if n >= 80 or e[0].distance_to(me) > R: continue
		_mm.set_instance_transform(n, _flat(e[0], e[2] * TAU, e[1] * 2.9, e[1] * 2.9, .035)); _mm.set_instance_custom_data(n, Color(5, 0, e[2])); n += 1
	for k in trails:
		var T: Dictionary = trails[k]; if not _alive(T): continue
		var F: Array = GAME[Animals.KIND[T.k]].foot; var hot := minf(1, T.hot * .1); var big: float = F[1] * (1.35 if T.leg >= 0 else 1.0) * (1.35 + .5 * hot); var P: PackedVector2Array = T.p; var done := 0.0
		for i in P.size() - 1:
			var a := P[i]; var b := P[i + 1]; var L := a.distance_to(b); if a.distance_to(me) > R or L < .1: continue
			var u := (b - a) / L; var sd := Vector2(-u.y, u.x); var m := int(L / F[2])
			for q in m:
				if n >= all: break
				var e := fposmod(sin(i * 91.7 + q * 13.3) * 4375.5, 1.0); var p := a + u * (q + .5) * L / m + sd * ((.13 if q % 2 else -.13) * (big / .2) + (e - .5) * .12); if F[0] == 3: p = a + u * (q + .5) * L / m
				_mm.set_instance_transform(n, _flat(p, atan2(u.x, u.y) + (e - .5) * .3, big * 1.3, big * 1.8, .03)); _mm.set_instance_custom_data(n, Color(F[0], hot if i >= (T.clue[T.got] if T.got >= 0 and T.got < T.clue.size() else 0) else hot * .3, e)); n += 1
		for i in T.clue.size():
			var j: int = T.clue[i]; if n >= all or j < 0 or j >= P.size() or P[j].distance_to(me) > R: continue
			_mm.set_instance_transform(n, _flat(P[j], j * 1.7, 1.7, 1.7, .025)); _mm.set_instance_custom_data(n, Color(4, .55 if i > T.got else 0.0, fposmod(j * .37, 1))); n += 1
	_mm.visible_instance_count = n
func _flat(p: Vector2, yaw: float, w: float, l: float, up: float) -> Transform3D:
	var y := World.land(p.x, p.y); var nx := World.land(p.x + .5, p.y) - y; var nz := World.land(p.x, p.y + .5) - y; var N := Vector3(-nx * 2, 1, -nz * 2).normalized(); var f := Vector3(sin(yaw), 0, cos(yaw)); f = (f - N * f.dot(N)).normalized(); return Transform3D(Basis(N.cross(f) * w, N, -f * l), Vector3(p.x, y + up, p.y))

# ---------- 손질과 가방 ----------
func carcass() -> Animals.Beast:
	if not _near or game.car or game.saddle.on or game.me.inside or game.me.down > 0 or act > 0: return null
	for b in game.animals.list: if b.dead and not b.gone and b.d < 2.6 and prey(b) and b.fall >= 1: return b
	return null
func label() -> String:
	if game.state != "play" or game.stars > 0: return ""
	if carcass() != null: return "손질하기"
	return "흔적 살피기" if clue().size() else ""
func use() -> void:
	var b := carcass()
	if b != null: act = 2.4; _of = b; game.me.yaw = atan2(b.x - game.px, b.z - game.pz); game.mv = Vector2.ZERO; Sfx.play("cloth", .8, .8); return
	var c := clue(); if c.size(): _look(c[0], c[1])
func bag() -> Array:
	if not rec().get("bag") is Array: rec()["bag"] = []
	return rec()["bag"]
func cap() -> int: return PACKS[clampi(int(rec().get("pack", 0)), 0, 2)][0]
static func slot(e: Dictionary) -> int: return 0 if e.t == "meat" else 2 if e.t == "leg" or str(e.k) == "bear" else 1
func used() -> int: return bag().reduce(func(a, e): return a + slot(e), 0)
func meats() -> int: return bag().filter(func(e): return e.t == "meat").size()
func room(e: Dictionary) -> bool: return meats() < MEAT if e.t == "meat" else used() + slot(e) <= cap()
func price(e: Dictionary) -> int:
	match e.t:
		"meat": return MEAT_P
		"leg": return LEG[int(e.k)][7]
		"fish": return game.outdoors.worth(e)
	return maxi(2, int(GAME[e.k].p * STAR[clampi(int(e.s), 1, 3)]))
func named(e: Dictionary) -> String:
	match e.t:
		"meat": return GAME[e.k].n + " 고기"
		"leg": return LEG[int(e.k)][0] + "의 가죽"
		"fish": return "%s %.1fkg" % [e.k, e.kg]
	return "%s 가죽 %s" % [GAME[e.k].n, "★★★".substr(0, clampi(int(e.s), 1, 3))]
func put(e: Dictionary) -> bool:
	if room(e): bag().append(e); return true
	if e.t == "meat": return false
	# 꽉 찼으면 더 값싼 것 하나를 버리고 넣는다
	var l := bag().filter(func(q): return q.t != "meat" and slot(q) >= slot(e)); l.sort_custom(func(a, b): return price(a) < price(b))
	if l.size() and price(l[0]) < price(e): bag().erase(l[0]); bag().append(e); full_t = 5.0; return true
	return false
func _skin() -> void:
	var b := _of; _of = null; if b == null or b.gone: return
	var g := info(b); var k: String = Animals.KIND[b.k]; b.gone = true; var s := clampi(b.stars, 1, 3) if b.by else 1; var kg: float = lerpf(g.kg[0], g.kg[1], clampf(inverse_lerp(.8, 1.08, b.size), 0, 1)) * (b.size * b.size if b.leg >= 0 else 1.0); kg = snappedf(kg, .1)
	var e := {t = "pelt", k = k, s = s, kg = kg}; if b.leg >= 0: e = {t = "leg", k = b.leg, s = 3, kg = kg}
	var first: bool = not rec().has("hunt_" + k); var n := int(rec().get("hunt_" + k, 0)) + 1; rec()["hunt_" + k] = n; game.jobs.best("hkg_" + k, kg); game.jobs.best("hst_" + k, s)
	var ok := put(e); var m := 0; for q in int(g.m): m += int(put({t = "meat", k = k, s = 0, kg = 1.0}))
	if b.leg >= 0: rec()["leg%d" % b.leg] = 1; game.hud.passed(LEG[b.leg][0], LEG[b.leg][7]); game.hud.toast("전설로 남을 사냥이에요. 가죽은 사냥용품점에서 $%s에 사요" % game.hud.won(LEG[b.leg][7]))
	else: Sfx.play("win" if first or s == 3 else "coin", .7); game.hud.toast(("%s  $%d%s" % [named(e), price(e), ", 고기 %d덩이" % m if m else ""] if ok else "가방이 꽉 차서 가죽을 두고 가요. 가게에서 팔고 오세요") + ("   첫 %s!" % g.n if first else ""))
	game.grime.gore(game.me); _dirty = true; game.save()

# ---------- 가게 ----------
## 팔 수 있는 것들. only = 고기와 물고기만 사는 곳(식당)
func sales(S: Shops, only := false) -> Array:
	var B := bag().filter(func(e): return not only or e.t in ["meat", "fish"]); var o := []; var sum: int = B.reduce(func(a, e): return a + price(e), 0)
	if B.is_empty(): return [{n = "팔 것이 없어요", d = "잡은 고기와 물고기를 가져오면 사요" if only else "사냥한 가죽과 고기, 잡은 물고기를 사요", p = -1, f = func(): S.note = "숲과 물가에서 잡아 오면 사 줄게요"}]
	o.append({n = "모두 팔기  +$%s" % game.hud.won(sum), d = "%d개를 한꺼번에 팔아요" % B.size(), p = -1, f = _sell.bind(B, S)})
	var seen := {}
	for e in B: var n := named(e); if not seen.has(n): seen[n] = [e, 0]
	for e in B: seen[named(e)][1] += 1
	for n in seen: var e: Dictionary = seen[n][0]; o.append({n = n + (" ×%d" % seen[n][1] if seen[n][1] > 1 else ""), d = "하나에 $%s" % game.hud.won(price(e)), p = -1, f = _sell.bind([e], S)})
	return o
func _sell(l: Array, S: Shops) -> void:
	var sum := 0
	for e in l: sum += price(e); bag().erase(e)
	game.cash += sum; Sfx.play("coin"); S.note = "$%s 받았어요" % game.hud.won(sum); game.save()
func gear(S: Shops) -> Array:
	var o := []; var R := rec(); var pk := int(R.get("pack", 0)); var sc := bool(R.get("scope", 0)); var tn := bool(R.get("tent", 0)); var left := maxf(0, float(R.get("scent", -1.0)) - game.clock)
	o.append({n = "소총 조준경", d = "가지고 있어요" if sc else "소총으로 겨누면 멀리 있는 짐승이 크게 보여요", p = -1 if sc else 380, on = sc, f = func(): if not sc and S.pay(380): R["scope"] = 1})
	for i in [1, 2]: o.append({n = PACKS[i][1], d = "가지고 있어요" if pk >= i else "가죽과 물고기를 %d칸까지 담아요. 지금 %d칸" % [PACKS[i][0], cap()], p = -1 if pk >= i else PACKS[i][2], on = pk == i, f = func(): if pk < i and S.pay(PACKS[i][2]): R["pack"] = i})
	o.append({n = "냄새 지우는 풀가루", d = "반나절 동안 바람에 냄새가 덜 실려요" + (". 지금 %d시간 남음" % ceili(left) if left > 0 else ""), p = 20, on = left > 0, f = func(): if S.pay(20): R["scent"] = game.clock + 12.0})
	o.append({n = "텐트와 야영 도구", d = "가지고 있어요. 숲에서 멈춰 서면 '야영하기'가 나와요" if tn else "숲 어디서나 텐트를 치고 불을 피워요", p = -1 if tn else 260, on = tn, f = func(): if not tn and S.pay(260): R["tent"] = 1; S.note = "숲에서 멈춰 서면 '야영하기'가 나와요"})
	for i in LEG.size():
		if R.has("leg%d" % i): continue
		var kn := R.has("legr%d" % i); o.append({n = "소문: " + LEG[i][0] if kn else "큰 짐승 소문 듣기", d = when(i) + ". 지도에 표시했어요" if kn else "이 숲에 전설 같은 짐승이 있대요", p = -1 if kn else 40, on = kn, f = func(): if not kn and S.pay(40): R["legr%d" % i] = 1; S.note = "%s. %s" % [LEG[i][0], when(i)]})
		if not kn: break
	return o

# ---------- 매 순간 ----------
func low() -> bool: return _low ## 몸을 낮추고 있나
func zoom() -> float: return (17.0 if rec().has("scope") else 34.0) if game.fight.weapon == "rifle" and wild() else 47.0
func tick(dt: float) -> void:
	_t -= dt; _mt -= dt; _hint -= dt; full_t -= dt; var me := Vector2(game.px, game.pz)
	if act > 0:
		act -= dt; game.me.duck = move_toward(game.me.duck, .85, dt * 9); game.me.speed = 0; game.mv = Vector2.ZERO; if act < 1.1 and _of != null: game.hud.fade = maxf(game.hud.fade, 1.15)
		if game.me.down > 0 or game.state != "play": act = 0; _of = null
		elif act <= .5 and _of != null: _skin()
	if _t <= 0:
		_t = .5; _breeze(); _scan(me); var L: Array = game.animals.list; _near = false; var stalk := false
		for b in L: if prey(b) and not b.gone and b.d < 130: _near = true; stalk = stalk or b.d < 78 and not b.dead and b.st != "run"
		_low = stalk and wild() and not game.car and not game.saddle.on and game.stars == 0 and game.me.mo.is_empty()
		for k in trails: if trails[k].get("hot", 0.0) > 0: trails[k].hot -= .5
		_calls(me)
	if _low and game.me.down <= 0 and not game.hud.sprint and game.hud.stick.length() < .52 and game.cover.on.is_empty() and not L_foes(): game.me.duck = move_toward(game.me.duck, .6, dt * 9)
	for b in game.animals.list: # 다친 짐승은 피를 흘리며 힘이 빠진다
		if b.hurt <= 0 or b.dead or b.gone: continue
		b.hp -= b.hurt * dt; b.acc2 += b.sp * dt; if b.acc2 > 2.4: b.acc2 = 0; drop(Vector2(b.x, b.z) + Vector2(randf() - .5, randf() - .5) * .4, randf_range(.10, .24))
		if b.hp <= 0: b.dead = true; b.st = "dead"; b.sp = 0; Sfx.at("fall", Vector3(b.x, b.y + .5, b.z), 1, .75)
	if _mm.visible_instance_count > 0: _tm.set_shader_parameter("me", Vector3(me.x, 0, me.y))
	if _mt <= 0: _mt = .35; if _dirty or me.distance_to(_at) > 4: if trails.size() + drops.size() > 0 or _mm.visible_instance_count > 0: _draw_tracks(me)
func L_foes() -> bool: return game.fight.in_fight()
func _calls(me: Vector2) -> void: ## 멀리서 들리는 짐승 소리
	_call -= .5; if _call > 0 or not wild(): return
	_call = randf_range(35, 95); var a := randf() * TAU; var at := Vector3(me.x + cos(a) * 70, game.me.y + 3, me.y + sin(a) * 70); var h: float = game.hour
	if h > 20.5 or h < 4.5: Sfx.at("howl" if randf() < .6 or not Outdoors.lake(me + Vector2.from_angle(a) * 120) else "loon", at, .5, randf_range(.92, 1.05), 24)
	elif h < 8.5 or h > 17: Sfx.at("bugle", at, .4, randf_range(.9, 1.0), 22)

# ---------- 화면 ----------
func glass(h: Hud, s: Vector2) -> void: ## 조준경 둘레
	if game.peek < .5 or not rec().has("scope") or game.car: return
	var R := s.y * .47; var al: float = (game.peek - .5) * 2; h.draw_arc(s / 2, R + s.x * .4, 0, TAU, 96, Color(.01, .01, .012, .96 * al), s.x * .8, true); h.draw_arc(s / 2, R - 5, 0, TAU, 96, Color(0, 0, 0, .35 * al), 12, true)
	for q in 4: var u := Vector2.from_angle(q * PI / 2); h.draw_line(s / 2 + u * R * .30, s / 2 + u * R, Color(0, 0, 0, .75 * al), 3); h.draw_line(s / 2 + u * 34, s / 2 + u * R * .30, Color(0, 0, 0, .7 * al), 1.4)
func draw(h: Hud, s: Vector2) -> void:
	if not wild() or game.story.held(): return
	var gun: bool = game.fight.is_gun(game.fight.weapon); var hot := false; var me := Vector2(game.px, game.pz)
	for k in trails:
		var T: Dictionary = trails[k]; if not _alive(T): continue
		hot = hot or T.hot > 0
		if game.car: continue
		for i in T.clue.size(): # 가까운 흔적 자리
			var j: int = T.clue[i]; if i <= T.got or j < 0 or j >= T.p.size(): continue
			var p: Vector2 = T.p[j]; var l := p.distance_to(me); if l > 26 or l < 1.5: continue
			var w := Vector3(p.x, World.land(p.x, p.y) + .35, p.y); if game.cam.is_position_behind(w): continue
			var v: Vector2 = game.cam.unproject_position(w); var al := clampf((26 - l) / 8, 0, 1) * .9; var col := Color(Hud.SUNC if T.leg >= 0 else Hud.PAPER, al); h.disc(v, 13, Color(Hud.INK, .5 * al), true); h.disc(v + Vector2(0, 3), 4.2, col, true); for q in 3: h.disc(v + Vector2((q - 1) * 5.5, -4.5 - (1 - absi(q - 1)) * 2), 2.3, col, true)
	if game.car: return
	var near_ := false
	if _near:
		for b in game.animals.list:
			if b.dead or b.gone or b.d > 85 or not prey(b): continue
			near_ = true; if b.wary < .06 or b.st == "run": continue
			var w := Vector3(b.x, b.y + game.animals.piv[b.k][7].x * b.size + .55, b.z); if game.cam.is_position_behind(w): continue
			var v: Vector2 = game.cam.unproject_position(w); var k := clampf(b.wary, 0, 1); var c: Color = Hud.RED if b.st == "hunt" or k > .75 else Hud.SUNC if k > .35 else Hud.PAPER; h.ring(v, 9, 0, TAU, 20, Color(Hud.INK, .55), 5, true); h.ring(v, 9, -PI / 2, -PI / 2 + TAU * (1.0 if b.st == "hunt" else maxf(.04, k)), 20, c, 3.5, true)
	if gun and game.fight.aiming and aimed().size() and _aim.has("z"):
		var z: String = _aim.z; h._t(h.txt, s / 2 + Vector2(0, 46), "%s · %s" % [info(_aim.b).n, ZONE[z][0]], 18, Hud.SUNC if z in ["heart", "head"] else Hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	if near_ or hot or gun and game.me.aim: # 바람: 화살표는 바람이 부는 쪽, 화면 위쪽이 내가 보는 쪽
		var y: float = h.ins.y + (56 if h.objective != "" else 6); var c := Vector2(s.x / 2 - 62, y + 19); h._box(Rect2(s.x / 2 - 86, y, 172, 38), Color(Hud.INK, .55), 19); var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var a := f.angle_to(wind); var u := Vector2(sin(a), -cos(a)) # cam_yaw가 커지면 왼쪽으로 돈다
		var back := f.dot(wind); var col: Color = Hud.RED if back > .4 else Hud.TEAL if back < -.4 else Hud.PAPER; var n := Vector2(-u.y, u.x); h.strip(PackedVector2Array([c - u * 10, c + u * 10]), col, 3.5, true); h.strip(PackedVector2Array([c + u * 3 + n * 6, c + u * 10, c + u * 3 - n * 6]), col, 3.5, true)
		h._t(h.txt, Vector2(s.x / 2 - 42, y + 26), "맞바람 · 좋아요" if back < -.4 else "등바람 · 들켜요" if back > .4 else "옆바람", 17, col, 0, -1, false)
## 작은 지도: 살펴본 발자국 길
func radar(h: Hud, tr: Callable, c: Vector2, R: float) -> void:
	for k in trails:
		var T: Dictionary = trails[k]; if T.get("hot", 0.0) <= 0 or not _alive(T): continue
		for i in range(maxi(0, T.clue[T.got] if T.got < T.clue.size() else 0), T.p.size(), 2): var v: Vector2 = tr.call(T.p[i].x, T.p[i].y); if v.length() < R - 5: h.disc(c + v, 2.2, Hud.SUNC, true, -1, true)
