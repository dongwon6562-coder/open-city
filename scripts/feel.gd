class_name Feel
extends Node
## 운전의 손맛(1.4.6): 바닥마다 다른 접지, 구동 방식, 하중 이동, 부딪힌 자리에 따른 고장, 그에 맞는 소리와 흙먼지. 바닥, 비, 고장은 거리의 다른 차에도(1.4.7), 구동 방식과 소리는 내가 모는 차에만 쓴다(cars.gd step이 부른다)

enum {ROAD, DIRT, GRASS, SAND}
const NAMES := ["포장길", "흙길", "잔디", "모래"]
## 바닥마다 [옆으로 버티는 힘, 구르는 저항(1초에 잃는 비율), 최고 속도, 제동, 울퉁불퉁한 정도]
const SOIL := [[1.0, 0.0, 1.0, 1.0, 0.0], [.74, .05, .90, .78, .55], [.58, .10, .76, .62, .8], [.54, .20, .64, .72, .35]]
## 차마다 구동(f 앞, r 뒤, a 네 바퀴), 제동(m/s²), 기어 바꾸는 시간, 엔진 높이, 떼었을 때 배기음
const KIND := {armor = ["r", 14.0, .34, .80, 0], hatch = ["f", 24.0, .15, 1.14, 0], sedan = ["f", 23.5, .16, 1.0, 0], sport = ["r", 29.0, .08, 1.06, 2], taxi = ["r", 21.5, .19, .95, 0], van = ["f", 19.5, .24, 1.06, 0], suv = ["a", 21.5, .18, .87, 0], truck = ["a", 19.5, .22, .96, 0], bus = ["r", 11.5, .36, .78, 0], police = ["r", 26.0, .11, .93, 1], moto = ["r", 27.0, .07, 1.0, 1], cruiser = ["r", 21.0, .16, 1.0, 1], scooter = ["r", 19.0, .05, 1.0, 0]}

static func kind(c) -> Array: return KIND.get(c.type, KIND.sedan)
static func ground(x: float, z: float, y: float) -> int:
	var d := World.sdf(x, z); if d < .5 and World.wild(x, z, 2) > 100 and not World.nearby_paved(x, z): return DIRT # 포장 안 된 시골길
	if d < .5 or d < 4.8 and World.wild(x, z, 2) < 100 or not World.on_way(x, z, y).is_empty(): return ROAD
	if World.wild(x, z, 2) > 100: return DIRT
	if World.paved(x, z): return ROAD
	if World.land(x, z) < 2.3: return SAND
	return DIRT if World.wild(x, z, 0) > 90 or World.wild(x, z, 1) > 60 else GRASS
static func soil(c) -> Array: ## 네 바퀴 굴림과 큰 바퀴는 흙에서 덜 약해진다
	var s: Array = SOIL[c.on]; if c.on == ROAD or kind(c)[0] != "a": return s
	return [lerpf(s[0], 1, .38), s[1] * .5, lerpf(s[2], 1, .5), lerpf(s[3], 1, .3), s[4]]
## 물이 고인 길을 빨리 달리면 바퀴가 뜬다
static var snow := 0.0 ## 쌓인 눈(weather.gd가 정한다)
static func icy(c) -> float: return 1 - snow * (.20 if kind(c)[0] == "a" else .31) * (.8 if c.on == ROAD else 1.0) ## 눈길: 네 바퀴 굴림은 덜 미끄러진다
static func wet(c, w: float, v: float) -> float: return icy(c) * (1 - .3 * w) * (1 - .24 * clampf((w - .45) * 2.5, 0, 1) * clampf((v - 24) / 14, 0, 1) / float(c.spec.get("grip", 1.0)))

# ---------- 부딪힌 자리에 따른 고장 ----------
static func power(c) -> float: return (1 - .42 * smoothstep(.3, 1.0, c.dmg.r)) * (.45 if c.cough > 0 else 1.0) ## 앞이 부서지면 힘이 빠지고, 많이 다치면 엔진이 쿨럭인다
static func hit(c, v: float, ff: float, rr: float) -> void: ## 앞바퀴 가까이나 옆을 맞으면 바퀴가 틀어져 그쪽으로 쏠린다. rr이 +면 오른쪽
	if v < 7 or ff < -.6 or absf(rr) < .16: return
	c.bent = clampf(c.bent + signf(rr) * (v - 6) * .022 * lerpf(.6, 1.0, absf(rr)) / sqrt(c.spec.m / 1.5), -.55, .55)

## 다른 차: 많이 다치면 엔진이 쿨럭이고, 흙길이나 젖은 길에서는 먼지와 물보라가 인다. 가까운 차만
static func ail(c, dt: float, g) -> void:
	c.cough -= dt
	if c.hp < c.spec.hp * .4 and c.thr > .3 and c.cough < -.8 and randf() < dt * .7: c.cough = randf_range(.25, .7); if absf(c.x - g.px) + absf(c.z - g.pz) < 45: Sfx.at("pop", Vector3(c.x, c.y + .6, c.z), .5, randf_range(.7, .9)); g.puff(g.feel._tail(c), Vector3(0, .8, 0), .4, 1.2, .8, Color(.12, .12, .12, .5))
	var v := absf(c.speed()); if v < 6 or not c.grounded or absf(c.x - g.px) + absf(c.z - g.pz) > 55: return
	if snow > .3: g.feel._powder(c, v, dt * .5)
	elif c.on != ROAD: g.feel._dust(c, v, dt * .5)
	elif g.weather.wet > .5 and v > 9 and randf() < dt * v * .3: g.feel._spray(c)
## 앞이 젖었거나 흙이면 조심해서 몬다. 1이면 평소대로
static func care(c, w: float) -> float: return 1 - .16 * w - .12 * snow - (.12 if c.on != ROAD else 0.0)

var game; var _said := {}; var _thr := 0.0; var _rough := 0.0; var _t := 0.0; var _bz := 0.0; var _was := 0; var _swap := 0.0
func setup(g) -> void: game = g

func tick(dt: float) -> void:
	var c: Cars.Car = game.car; _t += dt; _swap -= dt
	if c == null or c.dead or Rides.boat(c) or Wings.air(c): _thr = 0; return
	if not c.held: c.on = ground(c.x, c.z, c.y)
	var v := absf(c.speed()); var bike := Rides.bike(c); var s := soil(c); var amp: float = s[4] * clampf(v / 18, 0, 1)
	if c.grounded and amp > 0: # 울퉁불퉁한 바닥: 차체가 출렁이고 손에 잔떨림이 온다
		var n := sin(_t * (9 + v * .7)) * .6 + sin(_t * (23 + v * .9) + 1.3) * .4; c.bobv += n * amp * 5.5 * dt * (1.0 if not bike else .6); c.rollv += sin(_t * (7 + v * .5) + .7) * amp * .55 * dt
		_bz -= dt; if _bz <= 0 and v > 7: _bz = .22; Sfx.buzz(14, .16 + .2 * amp)
	# 엔진이 쿨럭인다: 튼튼함이 3분의 1 아래일 때
	c.cough -= dt
	if c.hp < c.spec.hp * .34 and c.thr > .3 and c.cough < -.5 and randf() < dt * .9: c.cough = randf_range(.16, .4); Sfx.play("pop", .5, randf_range(.7, .9)); game.puff(_tail(c), Vector3(0, .8, 0), .4, 1.2, .8, Color(.12, .12, .12, .5))
	if kind(c)[4] and _thr > .7 and c.thr < .2 and c.rpm > .62 and v > 14: # 발을 떼면 배기구가 튄다
		for q in kind(c)[4]: get_tree().create_timer(.06 + q * .11).timeout.connect(func(): Sfx.play("pop", .4, randf_range(.9, 1.2)))
	_thr = lerpf(_thr, c.thr, 1 - exp(-9 * dt)) if c.thr > _thr else maxf(c.thr, _thr - dt * 5)
	if snow > .3 and c.grounded and v > 6: _powder(c, v, dt)
	elif c.on != ROAD and c.grounded and v > 5: _dust(c, v, dt)
	elif game.weather.wet > .5 and c.on == ROAD and v > 12 and c.grounded and randf() < dt * v * .5: # 젖은 길에서는 바퀴가 물을 튀긴다
		_spray(c)
	_tell(c, v)
func _spray(c) -> void: game.puff(_tail(c) + Vector3(randf() - .5, -.15, randf() - .5), Vector3(c.vx * .35, 1.1, c.vz * .35), .6, 3.2, .55, Color(.85, .9, .95, .2))
func _tail(c) -> Vector3: var f: Vector2 = c.fwd(); return Vector3(c.x - f.x * c.spec.L * .5, c.y + .35, c.z - f.y * c.spec.L * .5)
func _powder(c, v: float, dt: float) -> void: ## 바퀴가 걷어 올린 눈가루
	if randf() > dt * (v * (.5 if c.on == ROAD else 1.6) + (16 if c.spun or c.skid else 0)): return
	var f: Vector2 = c.fwd(); var sd := 1.0 if randf() < .5 else -1.0; var o := _tail(c) + Vector3(-f.y * sd * c.spec.W * .4, -.2, f.x * sd * c.spec.W * .4)
	game.puff(o, Vector3(c.vx * .3 + randf() - .5, randf_range(.5, 1.5), c.vz * .3 + randf() - .5), .30, 2.6, .9, Color(.92, .95, 1.0, .34 if c.on == ROAD else .55))
func _dust(c, v: float, dt: float) -> void:
	if randf() > dt * (10 + v * 1.3 + (14 if c.spun else 0)): return
	var damp: float = game.weather.wet; var k := {DIRT: Color("#c9b08a"), GRASS: Color("#a8a27a"), SAND: Color("#ecdcb8")}; var col: Color = k[c.on]; var f: Vector2 = c.fwd(); var sd := 1.0 if randf() < .5 else -1.0
	var o := _tail(c) + Vector3(f.x * c.spec.L * .2 - f.y * sd * c.spec.W * .4, -.2, f.y * c.spec.L * .2 + f.x * sd * c.spec.W * .4)
	if damp > .4: game.puff(o, Vector3(c.vx * .2 - f.x * 2, randf_range(1.5, 3.4), c.vz * .2 - f.y * 2), .12, .1, .5, col.darkened(.55)) # 젖은 흙은 덩어리로 튄다
	else: col.a = (.62 if c.on != GRASS else .3); game.puff(o, Vector3(c.vx * .3 + randf() - .5, randf_range(.5, 1.3), c.vz * .3 + randf() - .5), .9, 3.4, 1.4, col)
	if c.on == GRASS and c.spun and randf() < .5: game.puff(o, Vector3(c.vx * .2 - f.x * 3, randf_range(2, 4), c.vz * .2 - f.y * 3), .09, 0, .6, Color("#4a5a26"))

## 처음 겪을 때 한 번씩 알려 준다
func _tell(c, v: float) -> void:
	if not game.opt.tips or game.hud._toast_t > 0: return
	var k := ""
	if snow > .35 and v > 9: k = "눈길이라 미끄러워요. 미리 천천히 도세요. SUV와 픽업은 덜 미끄러져요"
	if absf(c.bent) > .22 and v > 8: k = "바퀴가 틀어져 %s으로 쏠려요. 정비소에서 고치세요" % ("오른쪽" if c.bent > 0 else "왼쪽")
	elif c.dmg.r > .6 and v > 5: k = "앞이 부서져 힘이 빠졌어요. 정비소에서 고치세요"
	if k and not _said.has(k.right(12)): _said[k.right(12)] = 1; game.hud.toast(k)

## 소리: 바닥마다 다른 바퀴 소리와 덜컹거림
func sound(c) -> void:
	var v: float = absf(c.speed()) if c and not c.dead and not Rides.boat(c) and not Wings.air(c) else 0.0; var go: bool = v > 1 and c.grounded; var k := clampf(v / 24, 0, 1)
	Sfx.loop("gravel", k * (.62 if c.on == DIRT else .3 if c.on == SAND else 0.0) if go else 0.0, .75 + v * .013)
	Sfx.loop("turf", k * .5 if go and c.on in [GRASS, SAND] else 0.0, .8 + v * .012)
	Sfx.loop("rattle", clampf(maxf(absf(c.bent) * 1.2, maxf(c.dmg.r, c.dmg.g) - .45), 0, 1) * k * .55 + (soil(c)[4] * k * .16 if Feel.kind(c)[0] == "a" or c.type in ["van", "bus"] else 0.0) if go and not Rides.bike(c) else 0.0, .8 + v * .012)
