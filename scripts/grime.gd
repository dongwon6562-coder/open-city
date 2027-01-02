class_name Grime
extends RefCounted
## 몸과 옷에 남는 흔적: 흙, 먼지, 그을음, 피. 넘어져 땅에 닿은 쪽에만 묻고, 물과 비와 씻기로 지워진다. 그리는 쪽은 grime.gdshaderinc
## p.soil 앞/뒤/왼쪽/오른쪽, p.stain (흙의 종류 + 발과 정강이, 먼지, 그을음, 얼굴의 피), p.gash 상처 (옆, 높이, 앞뒤, 번진 정도), p.blot (튄 피, 손의 피, 마른 정도, 흙의 물기). 바뀔 때마다 p.gv가 오른다

enum {MUD, GRASS, SAND, SNOW, ROAD} ## 흙의 종류
const TINT := [Color("#54432f"), Color("#4f4a2c"), Color("#a8987c"), Color("#dfe4ea"), Color("#6a6762")]
## 맞은 자리 [옆, 높이] (기본 자세). 팔과 다리는 좌우를 고른다
const SPOT := {chest = [.07, 1.30], gut = [.06, 1.06], arm = [.30, 1.33], leg = [.10, .68]}

var game; var _t := 0.0; var _n := 0; var _hint := false; var _asked := -99.0

# ---------- 묻히기 ----------
static func _tone(p, k: int, m: float) -> void: # 새로 묻은 것이 더 많으면 그 색으로
	var low := fposmod(p.stain.x, 1.0); if m >= maxf(low, maxf(maxf(p.soil.x, p.soil.y), maxf(p.soil.z, p.soil.w))) * .8: p.stain.x = k + low
static func tone(p) -> int: return int(p.stain.x)
static func low(p) -> float: return fposmod(p.stain.x, 1.0)
static func _low(p, v: float) -> void: p.stain.x = floorf(p.stain.x) + clampf(v, 0, .97)
static func add(p, side: Vector4, k: int, wet := 0.0) -> void:
	var m := maxf(maxf(side.x, side.y), maxf(side.z, side.w)); _tone(p, k, m)
	for i in 4: p.soil[i] = maxf(p.soil[i], minf(side[i], 1))
	p.blot.w = maxf(p.blot.w, wet); p.gv += 1
## 발밑의 바닥과 가장 많이 묻는 정도 [종류, 정도, 물기]. 실내면 빈 배열
func under(p) -> Array:
	if p.inside or p.roof: return []
	var w = game.weather; var wet: float = clampf(maxf(w.wet, w.rain), 0, 1); if w.deep(p.x, p.z): return [SNOW, .85, .0]
	match Feel.ground(p.x, p.z, p.y):
		Feel.ROAD: return [MUD if wet > .5 else ROAD, .50 + .12 * wet, wet]
		Feel.SAND: return [SAND, .78, wet * .5]
		Feel.DIRT: return [MUD, .80 + .2 * wet, wet]
	return [GRASS if wet < .6 else MUD, .66 + .3 * wet, wet]
## 쓰러진 몸이 땅에 닿은 쪽. 미끄러질수록 많이 묻는다
func touch(p, r: Ragdoll, dt: float) -> void:
	if p.gt > 0: p.gt -= dt; return
	p.gt = .08; var g := under(p); if g.is_empty(): return
	var up := (r.mid(Ragdoll.SL) - r.mid(Ragdoll.HL)).normalized(); var x := (r.at[Ragdoll.HR] - r.at[Ragdoll.HL]).normalized(); var z := x.cross(up); var v := (r.at[0].distance_to(r.was[0])) * 60.0
	var m: float = g[1] * clampf(.55 + v * .14, .55, 1.0); add(p, Vector4(smoothstep(.15, .8, -z.y), smoothstep(.15, .8, z.y), smoothstep(.15, .8, x.y), smoothstep(.15, .8, -x.y)) * m, g[0], g[2])
	if g[0] in [MUD, SAND] and g[2] < .4: p.stain.y = maxf(p.stain.y, .35)
## 피가 밴다. z 맞은 자리, d 힘의 방향, gun 총알
func wound(p, z: String, d: Vector2, k: float) -> void:
	p.gv += 1; p.blot.z = 0.0; if z == "head": p.stain.w = minf(1, p.stain.w + k); return
	var s: Array = SPOT.get(z, SPOT.chest); var f := -1.0 if d.x * sin(p.yaw) + d.y * cos(p.yaw) > 0 else 1.0; var at := Vector2(s[0] * (1.0 if randf() < .5 else -1.0) + randf_range(-.02, .02), s[1] + randf_range(-.05, .05)); var g: Vector4 = p.gash
	if g.w > 0 and g.z == f and at.distance_to(Vector2(g.x, g.y)) < .09 or g.w >= .95 and p.gash2.w >= .95: p.gash.w = minf(1, g.w + k * .6); return
	if g.w <= 0: p.gash = Vector4(at.x, at.y, f, k)
	elif p.gash2.w <= 0 or p.gash2.w < g.w: p.gash2 = Vector4(at.x, at.y, f, maxf(k, p.gash2.w))
	else: p.gash = Vector4(at.x, at.y, f, maxf(k, g.w))
## 맞았다 (fight.gd, gunplay.gd). 가까이서 때린 사람에게도 튄다
func struck(v, dmg: float, src, z: String, gun: bool) -> void:
	var d := Vector2(v.x - src.x, v.z - src.z); var l := d.length(); d = d.normalized(); var blade: bool = src.atk == "slash" and not gun
	if gun: wound(v, z, d, clampf(.35 + dmg * .008, .35, .8))
	elif blade: wound(v, "gut" if randf() < .5 else "chest", d, .4)
	elif z in ["head", "chin", "side"]: wound(v, "head", d, clampf(dmg * .010, .06, .45) * (1.0 if v.hp < v.maxhp * .8 or v == game.me else .6))
	if l < (2.6 if gun else 2.0) and (gun or blade or dmg > 14 and v.stain.w > .3): src.blot.x = minf(.9, src.blot.x + (.22 if gun or blade else .07)); src.gv += 1
	if not gun and (blade or v.stain.w > .3): src.blot.y = minf(.9, src.blot.y + (.25 if blade else .10)); src.blot.z = 0; src.gv += 1
## 터진 자리 둘레는 그을음과 먼지를 뒤집어쓴다
func blast(o: Vector3, r: float) -> void:
	for p in game.people.list:
		var l := o.distance_to(Vector3(p.x, p.y + 1, p.z)); if l > r or p.inside != game.me.inside: continue
		var k := 1 - l / r; p.stain.z = maxf(p.stain.z, clampf(k * 1.3, 0, .95)); p.stain.y = maxf(p.stain.y, clampf(k * 1.6, 0, .9)); p.gv += 1
func gore(p, k := .8) -> void: p.blot.y = maxf(p.blot.y, k); p.blot.x = maxf(p.blot.x, k * .25); p.blot.z = 0; p.gv += 1 ## 짐승을 손질한 손

# ---------- 지우기 ----------
static func _blood(p) -> float: return maxf(maxf(p.stain.w, maxf(p.gash.w, p.gash2.w) * 1.1), maxf(p.blot.x, p.blot.y * .8))
static func _dirt(p) -> float: return maxf(maxf(maxf(p.soil.x, p.soil.y), maxf(p.soil.z, p.soil.w)) * (.7 if tone(p) == ROAD else .5 if tone(p) == SNOW else 1.0), maxf(low(p) * .55, p.stain.y * .7))
static func any(p) -> bool: return p.soil != Vector4.ZERO or low(p) > 0 or p.stain.y + p.stain.z + p.stain.w + p.gash.w + p.gash2.w + p.blot.x + p.blot.y > 0
static func wipe(p) -> void: p.soil = Vector4.ZERO; p.stain = Vector4.ZERO; p.gash = Vector4.ZERO; p.gash2 = Vector4.ZERO; p.blot = Vector4.ZERO; p.gv += 1 ## 깨끗이 씻는다
static func clothes(p) -> void: p.soil = Vector4.ZERO; _low(p, 0); p.gash = Vector4.ZERO; p.gash2 = Vector4.ZERO; p.stain.y = 0; p.stain.z *= .6; p.blot.x = 0; p.gv += 1 ## 옷만 빨거나 갈아입는다. 얼굴과 손은 그대로
static func rinse(p, mud: float, dust: float, blood: float) -> void:
	for i in 4: p.soil[i] = maxf(0, p.soil[i] - mud)
	_low(p, maxf(0, low(p) - mud)); p.stain.y = maxf(0, p.stain.y - dust); p.stain.z = maxf(0, p.stain.z - dust * .6); p.stain.w = maxf(0, p.stain.w - blood * 1.5); p.blot.x = maxf(0, p.blot.x - blood); p.blot.y = maxf(0, p.blot.y - blood * 1.5)
	p.gash.w = maxf(0, p.gash.w - blood); p.gash2.w = maxf(0, p.gash2.w - blood); p.gv += 1

func tick(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = .25; _n += 1; var i := 0; var rain: float = game.weather.rain
	if game.car and game.car.dead and not Rides.boat(game.car): game.me.stain.z = minf(.9, game.me.stain.z + .03); game.me.gv += 1 # 불타는 차 안
	for p in game.people.list:
		i += 1; var me: bool = p == game.me; if p.gv < 0: p.gv = 0; _born(p)
		if not p.inside and p.down <= 0 and (me and game.car == null and not game.saddle.on and p.ride.is_empty() or not me and (i + _n) % 8 == 0 and not p.hidden and p.ride.is_empty()): _walk(p, .25 if me else 2.0, rain)
		if p.gv == 0 or not any(p): continue
		if Moves.swims_(p): rinse(p, .05, .12, .025)
		elif not p.inside and rain > .15 and not p.umb and not p.roof and not p.hidden and not (me and game.car): rinse(p, .0025 * rain, .010 * rain, .0018 * rain)
		var k: int = tone(p)
		if k == SNOW and p.soil != Vector4.ZERO: p.soak = maxf(p.soak, .45 * _dirt(p)); rinse(p, .008 if not p.inside else .03, 0, 0) # 눈은 녹으며 옷을 적신다
		elif k == SAND and p.speed > .5: rinse(p, .0022, 0, 0) # 마른 모래는 걷는 동안 떨어진다
		if p.blot.z < 1 or p.blot.w > 0: var a := ceilf(p.blot.z * 16) + ceilf(p.blot.w * 16); p.blot.z = minf(1, p.blot.z + .25 / 150.0); p.blot.w = maxf(0, p.blot.w - .25 / 70.0 * (1 - rain)); if a != ceilf(p.blot.z * 16) + ceilf(p.blot.w * 16): p.gv += 1 # 피는 굳고 진흙은 마른다
		if me and not _hint and maxf(_dirt(p), _blood(p)) > .5 and game.state == "play" and game.stars == 0 and p.down <= 0: _hint = true; game.hud.toast("옷에 흔적이 남았어요. 집에서 씻거나, 빨래방이나 물에 들어가면 지워져요")
	_cop -= .25; if _cop <= 0: _cop = 1.0; _police()
var _cop := 5.0
## 피투성이인 나를 본 순경은 무슨 일인지 묻는다 (벌은 없다)
func _police() -> void:
	var me = game.me; if game.stars > 0 or game.car or me.inside or me.down > 0 or _blood(me) < .5 or game.active >= 0: return
	for p in game.people.list:
		if p.kind != "cop" or p.inside or p.down > 0 or p.say_t > 0 or Vector2(p.x - me.x, p.z - me.z).length() > 7.5 or City.blocked(p.x, p.z, me.x, me.z, 1.5, p.y, me.y): continue
		p.mate = me; game.law.say(p, game.street.habits._pick("copblood")); Mien.show(p, "doubt", 3.0); _cop = 45.0; return
## 험한 일을 하는 사람은 처음부터 조금 더럽다
func _born(p) -> void:
	if p.job != "hard" or p.kind != "ped": return
	p.stain = Vector4(MUD + .25 + .35 * fmod(p.seed * 7, 1), .25 + .4 * fmod(p.seed * 13, 1), 0, 0); if p.seed < .6: p.soil = Vector4(.45 * p.seed + .15, 0, 0, 0)
	p.gv = 1
func _walk(p, dt: float, rain: float) -> void:
	if p.speed < .7: return
	var wet: float = clampf(maxf(game.weather.wet, rain), 0, 1); if wet < .3 and not (p == game.me) and low(p) <= 0 and World.paved(p.x, p.z): return
	var g := under(p); if g.is_empty(): return
	var run: float = clampf(p.speed / 5.0, .25, 1.2); var top: float; var rate: float
	match g[0]:
		ROAD: top = 0; rate = 0
		SNOW: top = .45; rate = .05
		SAND: top = .30; rate = .03
		_:
			if Feel.ground(p.x, p.z, p.y) == Feel.ROAD: top = .32 * run; rate = .012 # 젖은 길을 뛰면 정강이에 튄다
			else: top = (.30 if g[0] == MUD else .12) + .62 * wet * run; rate = .012 + .05 * wet
	var l := low(p)
	if l < top: _tone(p, g[0], minf(l + .12, top)); _low(p, minf(top, l + rate * run * dt)); p.blot.w = maxf(p.blot.w, g[2]); p.gv += 1
	elif l > 0 and top <= 0: _low(p, maxf(0, l - .004 * dt)); p.gv += 1 # 마른 길을 걸으면 신발의 흙이 떨어진다

# ---------- 눈에 띄는 정도와 저장 ----------
static func signs(p) -> Array: ## habits.gd: 사람들이 알아볼 흔적
	var o := []; if _blood(p) > .45: o.append("blood")
	if p.stain.z > .35: o.append("soot")
	elif _dirt(p) > .5: o.append("mud")
	return o
static func tint(p) -> Color: ## 머리카락에 앉은 먼지와 그을음. a = 정도
	var d: float = p.stain.y * .55; var s: float = p.stain.z * .6; var m: float = maxf(p.soil.y, maxf(p.soil.z, p.soil.w) * .7) * .35
	if d + s + m < .02: return Color(0, 0, 0, 0)
	var c: Color = (Color("#8a8377") * d + Color("#14120f") * s * 4 + TINT[tone(p)] * m) / (d + s * 4 + m); c.a = minf(.7, maxf(d, maxf(s, m))); return c
static func hair(p) -> Color: var t := tint(p); return p.hair.lerp(Color(t.r, t.g, t.b), t.a)
func nurse() -> void: var p = game.me; p.stain.w = 0; p.gash.w *= .3; p.gash2.w *= .3; p.blot.y = 0; p.gv += 1 ## 병원에서는 상처를 닦아 준다
## 더러운 손님을 본 점원
func host(c) -> void:
	if c == null or c.ko or c.say_t > 0 or game.clock - _asked < 1.0: return
	var s := signs(game.me); if s.is_empty(): return
	_asked = game.clock; game.law.say(c, game.street.habits._pick({blood = "inblood", soot = "inmud", mud = "inmud"}[s[0]])); Mien.show(c, "doubt" if s[0] != "blood" else "fear", 3.0)
func pack() -> Array:
	var o := []
	for v: Vector4 in [game.me.soil, game.me.stain, game.me.gash, game.me.gash2, game.me.blot]: o.append_array([snappedf(v.x, .01), snappedf(v.y, .01), snappedf(v.z, .01), snappedf(v.w, .01)])
	return o
func unpack(d) -> void:
	if not d is Array or d.size() != 20: return
	var v := []; for q in 5: v.append(Vector4(float(d[q * 4]), float(d[q * 4 + 1]), float(d[q * 4 + 2]), float(d[q * 4 + 3])))
	var p = game.me; p.soil = v[0].clamp(Vector4.ZERO, Vector4.ONE); p.stain = v[1].clamp(Vector4.ZERO, Vector4(4.98, 1, 1, 1)); p.gash = v[2]; p.gash2 = v[3]; p.blot = v[4].clamp(Vector4.ZERO, Vector4.ONE); p.gv = 1
