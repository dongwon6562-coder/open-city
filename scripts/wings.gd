class_name Wings
extends Node3D
## 하늘을 나는 탈것: 헬리콥터와 경비행기의 움직임, 도는 날개, 세워 둔 곳, 떨어짐, 낙하산

const AIR := ["chop", "prop"]
const TOP := 560.0 ## 더 높이는 못 오른다
## 부딪힘을 보는 공들 [앞, 옆, 위, 반지름, 날개인가]
const BODY := {
	chop = [[1.9, 0.0, 1.2, .8, false], [-.5, 0.0, 1.3, .9, false], [-3.6, 0.0, 1.8, .4, false], [-6.5, 0.0, 2.0, .5, true], [0.0, 0.0, 2.9, 4.7, true]],
	prop = [[2.3, 0.0, 1.2, .6, false], [0.0, 0.0, 1.4, .7, false], [-4.4, 0.0, 1.9, .7, false], [.2, 4.5, 2.3, .8, true], [.2, -4.5, 2.3, .8, true], [.2, 2.4, 2.2, .8, true], [.2, -2.4, 2.2, .8, true]]}
var game; var _rot := {}; var _rn := {}; var _disc: MultiMesh; var _dn := 0; var _sail: MeshInstance3D; var _line: MeshInstance3D; var _dust := 0.0; var _told := {}; var hoops: Rings

static func air(c) -> bool: return c != null and c.spec.get("cls", "") == "air"
static func heli(c) -> bool: return c != null and c.type == "chop"
## 지금 하늘을 날고 있나
func aloft() -> bool: return air(game.car) and not game.car.grounded
## 발밑에서 얼마나 높이 있나
func high() -> float: return maxf(0, game.me.y - maxf(World.land(game.px, game.pz), World.SEA))

func setup(g, skin: Callable) -> void:
	game = g; var K: Cars = game.cars
	for t: String in AIR:
		_rot[t] = []
		for k: String in (["rotor", "tail"] if t == "chop" else ["rotor"]): var a: ArrayMesh = load("res://assets/cars/%s_%s_near.res" % [t, k]); a.surface_set_material(0, K._skin[t]); var m: MultiMesh = K._many(a, 12); _rot[t].append(m)
		_rn[t] = 0
	var d := Geo.new(); d.flat(0, 0, 0, 10.2, 10.2, Color.WHITE); var dm := ShaderMaterial.new(); dm.shader = load("res://scripts/rotor.gdshader"); _disc = Geo.multi(self, d.mesh(dm), 16, false, false)
	_make_chute(); hoops = Rings.new(); add_child(hoops); hoops.setup(game)

# ---------- 바닥 ----------
## y 바로 아래에서 내려앉을 수 있는 가장 높은 면: 땅, 다리, 옥상, 헬기장, 물
static func floor_at(x: float, z: float, y: float) -> float:
	var g := maxf(City.ground(x, z, y + .5), World.SEA); var k: City.Col = City.stand(x, z, y + .3); if k: g = maxf(g, k.h)
	for p: Dictionary in pads(): if absf(x - p.at.x) < 8.0 and absf(z - p.at.y) < 8.0 and p.y < y + 1.0: g = maxf(g, p.y)
	return g
static func wet(x: float, z: float, y: float) -> bool: return y < World.SEA + .6 and World.land(x, z) < World.SEA - .2

static var _pads := []
## 바닥에 H를 그린 헬기장 {at, y}
static func pads() -> Array:
	if _pads.is_empty(): for k: String in World.sites: if k.begins_with("heli"): var s: Array = World.sites[k]; _pads.append({at = Vector2(float(s[0]), float(s[1])), y = float(s[3]), yaw = float(s[2])})
	return _pads

# ---------- 움직임 ----------
func step(c: Cars.Car, dt: float) -> void:
	var live: bool = not c.dead and c == game.car; c.hit_t -= dt; c.skid = false; c.bank = 0; c.dive = 0; c.bob = 0; c.on = Feel.ROAD
	if not live: c.thr = 0; c.brake = 0; c.st = 0; c.push = 0
	c.rot = move_toward(c.rot, 1.0 if live else 0.0, dt * (.36 if live else .12)); c.spin += c.rot * dt * (34.0 if heli(c) else 46.0); c.steer = lerpf(c.steer, c.st, minf(1, 6 * dt))
	c.rpm = lerpf(c.rpm, c.rot * (.62 + .30 * c.thr - .12 * c.brake), minf(1, 4 * dt))
	if c.dead: c.burn += dt
	var g := floor_at(c.x, c.z, c.y); c.agl = c.y - g
	if heli(c): _heli(c, g, live, dt)
	else: _plane(c, g, live, dt)
	_hits(c)
	if c.gone: return
	var e := 60.0; var hx := clampf(c.x, World.X0 + e, World.X0 + World.SPAN - e); var hz := clampf(c.z, World.Z0 + e, World.Z0 + World.SPAN - e)
	if hx != c.x or hz != c.z:
		c.x = hx; c.z = hz; var to := Vector2(World.MID.x - c.x, World.MID.y - c.z).normalized(); c.yaw = lerp_angle(c.yaw, atan2(to.x, to.y), minf(1, 1.6 * dt)); if c == game.car and game.hud._toast_t <= 0: game.hud.toast("더 나가면 큰 바다예요. 섬 쪽으로 돌아가요")
	if c.hp < c.spec.hp * .4 and randf() < dt * 16: game.puff(Vector3(c.x, c.y + 2, c.z), Vector3(c.vx * .3 + randf() - .5, 1, c.vz * .3 + randf() - .5), .7, 1.6, 1.4, Color(.1, .1, .1, .55))

func _heli(c: Cars.Car, g: float, live: bool, dt: float) -> void:
	var s: Dictionary = c.spec; var f := c.fwd(); var r := Vector2(-f.y, f.x); var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var power := c.rot > .8 and not c.dead
	if c.grounded:
		c.vy = 0; c.w = lerpf(c.w, 0.0, minf(1, 8 * dt)); var k := exp(-(7.0 if absf(vf) + absf(vr) < 3 else 2.4) * dt); c.vx *= k; c.vz *= k; c.pitch = lerpf(c.pitch, 0.0, minf(1, 6 * dt)); c.roll = lerpf(c.roll, 0.0, minf(1, 6 * dt)); c.x += c.vx * dt; c.z += c.vz * dt
		if absf(c.vx) + absf(c.vz) < .05: c.vx = 0; c.vz = 0
		if c.y - g > .5: c.grounded = false
		else: c.y = lerpf(c.y, g, minf(1, 12 * dt))
		if live and power and c.thr > .25: c.grounded = false; c.vy = .8; c.y += .06; _say("heli", "왼쪽 막대로 앞뒤로 기울이고 좌우로 돌아요. 오른쪽 위 화살표는 위로, 아래 화살표는 아래로")
		return
	var want := 0.0; var wy := 0.0; var bite := 1.0
	if power:
		want = c.push * (s.max if c.push > 0 else 15.0); wy = c.thr * s.climb - c.brake * s.sink; if c.brake > 0 and c.thr < .1: wy = maxf(wy, -(c.agl * .75 + .9)) # 땅이 가까우면 저절로 살살 내려앉는다
		if c.y > TOP: wy = minf(wy, (TOP - c.y) * .5)
		c.vy = lerpf(c.vy, wy, 1 - exp(-2.4 * dt)); var tw := -c.steer * lerpf(1.35, .62, clampf(absf(vf) / s.max, 0, 1)); c.w = lerpf(c.w, tw, minf(1, 3.4 * dt))
	else: # 힘이 끊기면 날개가 헛돌며 떨어진다
		c.vy = maxf(c.vy - 8.0 * dt, -24.0 if c.dead else -11.0); want = vf * .9; bite = .2; c.w = lerpf(c.w, 3.2 if c.dead else 0.0, minf(1, .8 * dt))
	var acc := clampf((want - vf) * .9, -8.5, 9.5) * bite; vf += acc * dt; vr -= vr * (1.5 if power else .2) * dt
	c.vx = f.x * vf + r.x * vr; c.vz = f.y * vf + r.y * vr; c.yaw += c.w * dt; c.x += c.vx * dt; c.z += c.vz * dt; c.y += c.vy * dt
	var t: float = game.clock * 60.0; var sway: float = .012 * (1 + 2.0 * game.weather.gust()) # 바람에 조금씩 흔들린다
	c.pitch = lerpf(c.pitch, clampf(vf * .0042 + acc * .026, -.34, .42) + sin(t * 1.3) * sway if power else .25, minf(1, 2.6 * dt)); c.roll = lerpf(c.roll, clampf(-c.w * absf(vf) * .018 - c.w * .05, -.62, .62) * signf(vf + .01) + sin(t * .9 + 1) * sway if power else sin(c.burn * 3) * .3, minf(1, 2.6 * dt))
	if c.y <= g: _touch(c, g)
	elif power and c.agl < 9.0: _blow(c, g, dt)

func _plane(c: Cars.Car, g: float, live: bool, dt: float) -> void:
	var s: Dictionary = c.spec; var f := c.fwd(); var power := c.rot > .6 and not c.dead; var v := c.aspd; var pull := -c.push; var acc: float = s.acc
	if c.grounded:
		v = c.vx * f.x + c.vz * f.y; v += (acc * c.thr * (1 if power else 0) * (1 - v / s.max) - (v * .05 + (1.2 if absf(v) > .3 else v * 4) * signf(v)) * (1.0 if c.thr < .1 else .2)) * dt
		if c.brake > 0: v = maxf(-2.5, v - (10.0 if v > 0 else 2.0) * c.brake * dt) if power or v > 0 else v
		if not live: v = move_toward(v, 0, 5 * dt)
		if absf(v) < .04 and c.thr < .1 and c.brake < .1: v = 0
		c.w = lerpf(c.w, -c.steer * clampf(v / 5.0, -1, 1) * .95 / (1 + absf(v) * .045), minf(1, 6 * dt)); c.yaw += c.w * dt; f = c.fwd(); c.vx = f.x * v; c.vz = f.y * v; c.x += c.vx * dt; c.z += c.vz * dt
		var a := floor_at(c.x + f.x * 2.0, c.z + f.y * 2.0, c.y + .5); var b := floor_at(c.x - f.x * 2.0, c.z - f.y * 2.0, c.y + .5); var lie := -atan((a - b) / 4.0) if absf(a - b) < 2.5 else 0.0; var up := .17 * clampf(pull * 1.4, 0, 1) * smoothstep(s.stall * .55, s.stall, v)
		if v > 6 and not World.paved(c.x, c.z) and c == game.car: game.shake = maxf(game.shake, minf(.16, v * .006))
		c.pitch = lerpf(c.pitch, lie - up, minf(1, 7 * dt)); c.roll = lerpf(c.roll, 0.0, minf(1, 7 * dt)); c.aspd = v; c.vy = 0; if wet(c.x, c.z, c.y): _ditch(c); return
		if v > 8 and a > c.y + 1.3: _boom(c) if v > 17 else _stop(c, v); return
		if c.y - g > .6 and v > 3: c.grounded = false; c.vy = 0; return
		c.y = lerpf(c.y, g, minf(1, 14 * dt)); if live and v > s.stall * 1.08 and (pull > .2 or v > s.stall * 1.55): c.grounded = false; c.vy = 1.2; c.y += .05; c.pitch = minf(c.pitch, -.10)
		elif live and c.thr > .5 and v > 4: _say("prop", "속도가 붙으면 왼쪽 막대를 아래로 당겨 떠올라요. 오른쪽 위 화살표는 엔진, 아래 화살표는 속도 줄이기")
		return
	# 하늘에서: 막대를 당기면 코를 들고, 좌우로 밀면 기울여 돈다. 놓으면 저절로 수평을 잡는다
	var hold := clampf(v / s.stall, .15, 1.0); var nose: float = (.50 * pull if pull > 0 else .62 * pull); var weak := clampf((s.stall * 1.12 - v) / (s.stall * .5), 0, 1); nose = lerpf(nose, -.42, weak)
	if c.y > TOP: nose = minf(nose, (TOP - c.y) * .03)
	if c.agl < 7.0 and nose < -.05 and not c.dead and c.brake > .1: nose = maxf(nose, -.03 - c.agl * .018) # 내려앉기 직전에는 코를 살짝 든다
	if not power: nose = minf(nose, -.10)
	if c.dead: nose = -.75
	var bank := (c.steer * 1.02 if not c.dead else .9); var k := 1 - exp(-2.3 * hold * dt); c.pitch = lerpf(c.pitch, -nose, k); c.roll = lerpf(c.roll, bank, 1 - exp(-2.7 * hold * dt)) # 오른쪽으로 밀면 오른쪽 날개가 내려간다
	c.w = lerpf(c.w, -9.8 * tan(clampf(c.roll, -1.1, 1.1)) / maxf(v, 16.0) * 1.55, minf(1, 3 * dt)); c.yaw += c.w * dt; f = c.fwd(); var p := -c.pitch; var push := (1.0 if c.thr > .1 else .0 if c.brake > .1 else .46) if power else 0.0
	v += (acc * push - acc * v * v / (s.max * s.max) - c.brake * v * .10 - 9.8 * sin(p) * .75) * dt; v = clampf(v, 4.0, s.max * 1.35); c.aspd = v
	var sink := maxf(0, s.stall * 1.05 - v) * .62 + absf(sin(c.roll)) * .9; c.vx = f.x * cos(p) * v; c.vz = f.y * cos(p) * v; c.vy = lerpf(c.vy, sin(p) * v - sink, minf(1, 4 * dt)); c.x += c.vx * dt; c.z += c.vz * dt; c.y += c.vy * dt
	if live and weak > .25 and c.agl > 8 and game.hud._toast_t <= 0: game.hud.toast("속도가 모자라요! 막대를 놓고 엔진을 올리세요")
	if c.y <= g: _touch(c, g)

# ---------- 내려앉기와 부딪힘 ----------
func _touch(c: Cars.Car, g: float) -> void:
	if wet(c.x, c.z, g): _ditch(c); return
	var n := World.normal(c.x, c.z) if absf(g - World.land(c.x, c.z)) < .3 else Vector3.UP; var iv := -Vector3(c.vx, c.vy, c.vz).dot(n); var hv := Vector2(c.vx, c.vz).length(); c.y = g; c.grounded = true
	var bad := 0.0; var kind := heli(c)
	if c.dead: _boom(c); return
	if kind: bad = maxf(0, iv - 4.5) * 9.0 + maxf(0, hv - 12.0) * 4.0
	else: bad = maxf(0, iv - 4.2) * 10.0 + maxf(0, absf(c.roll) - .32) * 110.0 + maxf(0, c.pitch - .16) * 160.0 + (maxf(0, hv - 34.0) * 1.0 if World.soil(c.x, c.z, 3) > 120 else 0.0)
	var feel := clampf(iv * .10, .1, 1.0); c.vy = 0; if kind: c.air = 0
	if c == game.car: game.shake = maxf(game.shake, feel * .6); Sfx.play("bump", clampf(iv * .16, .25, 1.0), .85); Sfx.buzz(int(20 + iv * 8), clampf(iv / 9, .2, 1))
	if not kind and bad < 12: Sfx.play("skid", .3) if Sfx.one.has("skid") else null; _score(c, iv)
	if bad >= 90: _boom(c); return
	if bad > 2: Sfx.at("crunch", Vector3(c.x, c.y + .6, c.z), clampf(bad / 50, .3, 1), 1.0, 14); game.sparks(c, 8.0); _hurt(c, bad); if c.gone: return
	if kind and bad < 2 and c == game.car and not _told.has("down"): _told.down = true; game.hud.toast("잘 내려앉았어요. 그대로 내리면 돼요")

func _score(c: Cars.Car, iv: float) -> void: ## 부드럽게 내려앉으면 알아준다
	var long := c.air > 15.0; c.air = 0; if c != game.car or not long: return
	if iv < 2.2: game.hud.toast("부드러운 착륙이에요!"); Sfx.play("coin", .5)
func _hurt(c: Cars.Car, d: float) -> void:
	game.cars.hurt(c, d)
	if c == game.car: game.harm(maxf(0, d - 20) * .35)
func _stop(c: Cars.Car, v: float) -> void:
	var f := c.fwd(); c.x -= f.x * .4; c.z -= f.y * .4; c.vx *= -.2; c.vz *= -.2; c.aspd = 0
	if c.hit_t <= 0: c.hit_t = .4; Sfx.at("crash", Vector3(c.x, c.y + .8, c.z), .9); _hurt(c, v * 3.0)

func _hits(c: Cars.Car) -> void:
	var f := c.fwd(); var r := Vector2(f.y, -f.x); var v3 := Vector3(c.vx, c.vy, c.vz)
	for q: Array in BODY[c.type]:
		if q[4] and (c.rot < .25 if heli(c) else false): continue
		var a: float = q[0]; var b: float = q[1]; var y: float = c.y + float(q[2]) - sin(c.pitch) * a + sin(c.roll) * b; var x := c.x + f.x * a + r.x * b; var z := c.z + f.y * a + r.y * b
		for h in City.hits(x, z, q[3], y):
			var k: City.Col = h[3]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if k.prop: if v3.length() > 4: City.break_prop(k, c.vx, c.vz); _bang(c, 4.0 if not q[4] else 9.0); continue
			if k.h - y < .5 and c.vy <= 0 and not q[4] and k.r <= 0: continue # 옥상 모서리에 내려앉는 중이다
			c.x += h[0] * minf(h[2], .6); c.z += h[1] * minf(h[2], .6)
			if vn >= 0: continue
			c.vx -= h[0] * vn * 1.35; c.vz -= h[1] * vn * 1.35; c.w = clampf(c.w + (1.0 if randf() < .5 else -1.0) * minf(1.2, -vn * .08), -2.5, 2.5)
			var d: float = (-vn - 1.0) * (5.5 if heli(c) else 7.0) + (7.0 if q[4] else 0.0)
			if not heli(c): c.aspd *= .5
			if -vn > (22.0 if heli(c) else 17.0): _boom(c); return
			_bang(c, d); if c.gone: return
func _bang(c: Cars.Car, d: float) -> void:
	if c.hit_t > 0 or d <= 0: return
	c.hit_t = .25; Sfx.at("crash", Vector3(c.x, c.y + 1.2, c.z), clampf(d / 40, .3, 1), randf_range(.95, 1.1), 14); game.sparks(c, 9.0); if c == game.car: game.bump(minf(13, d * .35))
	_hurt(c, d)

## 물에 내리면 가라앉는다. 타고 있었으면 헤엄쳐 나온다
func _ditch(c: Cars.Car) -> void:
	var v := Vector3(c.vx, c.vy, c.vz).length(); var at := Vector3(c.x, World.SEA, c.z); game.splash(c.x, c.z); Sfx.at("splash", at, 1.0, .7, 26); for q in 16: game.puff(at + Vector3(randf() - .5, 0, randf() - .5) * 5, Vector3(randf() - .5, randf() * 1.6 + .4, randf() - .5) * 7, .7, 2.0, 1.1, Color(.85, .92, .95, .5))
	if c == game.car: leave(c, Vector3(c.x, World.SEA, c.z)); game.moves.enter_water(game.me, minf(v * .3, 7.0)); game.hud.toast("물에 빠졌어요. 가까운 뭍으로 헤엄쳐 가세요"); if v > 16: game.harm((v - 16) * 3.0)
	c.gone = true; c.dead = true

func _boom(c: Cars.Car) -> void:
	if c.gone: return
	c.gone = true; c.dead = true; var at := Vector3(c.x, c.y + 1, c.z); var mine: bool = c == game.car
	for i in 26: game.puff(at, Vector3(randf() - .5, randf(), randf() - .5) * 14, 2.0, 3.0, 1.0, Color(3, 1.3, .3, .9))
	for i in 14: game.puff(at + Vector3.UP, Vector3(randf() - .5, randf() + .4, randf() - .5) * 5, 2.4, 2.4, 3.2, Color(.07, .07, .07, .7))
	Sfx.at("crunch", at, 1.0, .7, 30); Sfx.at("boom", at, 1.0, .6, 30); game.people.scare(c.x, c.z, 60); var d := at.distance_to(Vector3(game.px, game.me.y, game.pz)); game.shake = clampf(1.6 - d * .02, 0, 1.2)
	game.grime.blast(at, 10.0)
	if mine: leave(c, Vector3(c.x, floor_at(c.x, c.z, c.y + 2), c.z)); game.harm(400)
	elif d < 9: game.harm(70 - d * 5)
	for p: People.Person in game.people.list: if p != game.me and not p.inside and p.down <= 0 and Vector2(p.x - c.x, p.z - c.z).length() < 7: game.people.knock(p, (p.x - c.x) * 2, (p.z - c.z) * 2, 1.4); if mine: game.law.crime(.8, "kill")

## 타고 있던 사람을 그 자리에 내려놓는다 (땅, 물, 공중 모두)
func leave(c: Cars.Car, at: Vector3) -> void:
	var me: People.Person = game.me; c.mode = "park"; c.driver = false; c.thr = 0; c.brake = 0; c.st = 0; c.push = 0; game.car = null
	me.ride = {}; me.via = {}; me.hidden = false; me.x = at.x; me.y = at.y; me.z = at.z; me.yaw = c.yaw; me.roof = true; me.vy = 0; me.speed = 0; game.px = me.x; game.pz = me.z; game.mv = Vector2.ZERO; game.enter_t = .4

## 내리기 단추. 땅이면 false를 돌려주어 보통 차처럼 내리고, 하늘이면 뛰어내린다
func get_off() -> bool:
	var c: Cars.Car = game.car; if c.grounded: return false
	if c.agl < 3.0: game.hud.toast("조금만 더 내려가서 내리세요"); return true
	var f := c.fwd(); var v := Vector3(c.vx, c.vy, c.vz); leave(c, Vector3(c.x + f.y * 2.4, c.y - .4, c.z - f.x * 2.4)); game.me.mo = {k = "chute", t = 0.0, v = v * .8, open = 0.0, low = c.agl < 26.0}; Sfx.play("cloth", 1.0); game.cam_free = 1.0
	_say("chute", "낙하산을 펴려면 위 화살표를 누르세요. 안 눌러도 땅 가까이에서 저절로 펴져요"); return true

# ---------- 낙하산 ----------
func falling() -> bool: return game.me.mo.get("k", "") == "chute"
func drift(p: People.Person, m: Dictionary, dt: float) -> void:
	var s: Vector2 = game.hud.stick; var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var d := (f * -s.y + Vector2(-f.y, f.x) * s.x).limit_length(1); var v: Vector3 = m.v; var g := floor_at(p.x, p.z, p.y + .2); var up := p.y - g
	if m.open <= 0 and (game.jump_t > 0 or game.hud.up or up < 48.0 and m.t > .35): m.open = .001; game.jump_t = 0; Sfx.play("cloth", 1.0, .6); Sfx.play("swing", .8, .5); Sfx.buzz(60, .7); game.shake = .5
	if m.open > 0:
		m.open = minf(1, m.open + dt * 1.5); var flare: bool = game.hud.up and up < 9.0; var fall := lerpf(-28.0, -5.6 if not flare else -2.4, smoothstep(0, .8, m.open)); var go := d * 8.5 + f * 3.0; v.y = lerpf(v.y, fall, minf(1, 3.5 * dt)); v.x = lerpf(v.x, go.x, minf(1, 1.3 * dt)); v.z = lerpf(v.z, go.y, minf(1, 1.3 * dt)); p.yaw = lerp_angle(p.yaw, atan2(v.x, v.z), minf(1, 1.6 * dt))
	else: v.y = maxf(v.y - 13.0 * dt, -46.0); v.x = lerpf(v.x, d.x * 16, minf(1, .9 * dt)); v.z = lerpf(v.z, d.y * 16, minf(1, .9 * dt)); if Vector2(v.x, v.z).length() > 2: p.yaw = lerp_angle(p.yaw, atan2(v.x, v.z), minf(1, 2 * dt))
	m.v = v; p.x += v.x * dt; p.y += v.y * dt; p.z += v.z * dt; p.speed = 0; p.air = false; p.vy = 0
	for h in City.hits(p.x, p.z, .5, p.y + 1.0): if (h[3] as City.Col).h > p.y + .5: p.x += h[0] * h[2]; p.z += h[1] * h[2]; var vn: float = v.x * h[0] + v.z * h[1]; if vn < 0: m.v.x -= h[0] * vn * 1.2; m.v.z -= h[1] * vn * 1.2
	p.x = clampf(p.x, World.X0 + 40, World.X0 + World.SPAN - 40); p.z = clampf(p.z, World.Z0 + 40, World.Z0 + World.SPAN - 40)
	var o: float = smoothstep(0, 1, m.open); var t: float = m.t; var sw := sin(t * 1.7) * .07; var lie := (1 - o) * minf(1, t * 2.2) # 펴기 전에는 엎드려 날고, 펴면 매달린다
	var hr := Vector3(-.62, 1.52, .22).lerp(Vector3(-.30, 2.06, .10), o); p.act = {T = Transform3D(Basis(Vector3.RIGHT, 1.35 * lie + sw * .6) * Basis(Vector3.BACK, sw), Vector3(0, .9 * lie, 0)), w = 1.0, r = hr, l = hr * Vector3(-1, 1, 1), pr = Vector3(-1, -.1, -.2), pl = Vector3(1, -.1, -.2), fist = lerpf(.1, .9, o), feet = [Vector3(-.22 + .10 * o, .18 + .10 * sin(t * 2.0) * o, -.22 * lie + .10 * o), Vector3(.22 - .10 * o, .18 - .08 * sin(t * 2.0) * o, -.22 * lie + .06 * o)], toe = .4 * lie, look = Vector2(0, .5 * lie - .1 * o)}
	if p.y > g + .05: return
	p.y = g; game.moves.stop(p); _sail.visible = false; _line.visible = false
	if wet(p.x, p.z, g): game.moves.enter_water(p, minf(-v.y * .4, 6.0)); return
	p.roof = true; p.air = false; game.mv = Vector2(v.x, v.z).limit_length(3.0); game.moves.land(p, -v.y if m.open < .6 else minf(-v.y, 9.0)); Sfx.play("step", 1.0, .8); if m.open > .6: game.shake = .25

func _make_chute() -> void: # 바람을 안은 네모 낙하산과 줄. 원점은 어깨 위
	var g := Geo.new(); var l := Geo.new(); var n := 9; var at := func(i: int, j: int, k: float) -> Vector3: var a := (i / float(n) - .5) * 1.75; var u := j / 4.0; return Vector3(sin(a) * 4.6, 2.6 + cos(a) * 3.0 + sin(u * PI) * .34 * k + k * .12 + (.10 * k if i % 2 else 0.0), (.5 - u) * 2.3)
	for i in n:
		var c := Color("#d8482c") if i % 3 == 1 else Color("#f0ece2") if i % 3 == 0 else Color("#23364f")
		for j in 4: g.patch(at.call(i, j, 1), at.call(i + 1, j, 1), at.call(i + 1, j + 1, 1), at.call(i, j + 1, 1), c); g.patch(at.call(i, j + 1, 0), at.call(i + 1, j + 1, 0), at.call(i + 1, j, 0), at.call(i, j, 0), c.darkened(.25))
		g.patch(at.call(i, 0, 0), at.call(i + 1, 0, 0), at.call(i + 1, 0, 1), at.call(i, 0, 1), c.darkened(.55))
	for i in range(0, n + 1, 1): for j: int in [0, 2, 4]: var a: Vector3 = at.call(i, j, 0); var b := Vector3(.30 if i * 2 > n else -.30, 0, 0); var w := Vector3(.008, 0, 0); l.patch(a - w, a + w, b + w, b - w, Color("#2a2c30")); l.patch(b - w, b + w, a + w, a - w, Color("#2a2c30"))
	_sail = MeshInstance3D.new(); _sail.mesh = g.mesh(Geo.mat({roughness = .8, cull_mode = 2})); add_child(_sail); _sail.visible = false; _line = MeshInstance3D.new(); _line.mesh = l.mesh(Geo.mat({roughness = .9, cull_mode = 2})); _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_line); _line.visible = false

# ---------- 그리기 ----------
func begin() -> void: _dn = 0; for t in _rn: _rn[t] = 0
func draw(c: Cars.Car, T: Transform3D, pk: Color, col: Color, away: float) -> void:
	var t := c.type; var i: int = _rn[t]; if i >= 12: return
	var q: Dictionary = Cars.info[t]; _rn[t] = i + 1; var h: Array = q.hub; var hp := Vector3(h[0], h[1], h[2]); var P := [T * Transform3D(Basis(Vector3.UP, c.spin), hp)] if heli(c) else [T * Transform3D(Basis(Vector3.BACK, c.spin), hp)]
	if heli(c): var e: Array = q.fan; P.append(T * Transform3D(Basis(Vector3.RIGHT, c.spin * 1.7), Vector3(e[0], e[1], e[2])))
	for k in P.size(): var m: MultiMesh = _rot[t][k]; m.set_instance_transform(i, P[k]); m.set_instance_custom_data(i, pk); m.set_instance_color(i, col)
	if c.rot < .35 or _dn >= 16 or away > 300: return
	var D := Transform3D(Basis(Vector3.UP, c.spin * .13), hp + Vector3(0, .03, 0)) if heli(c) else Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, c.spin * .11) * Basis.from_scale(Vector3(.19, 1, .19)), hp + Vector3(0, 0, .06)); _disc.set_instance_transform(_dn, T * D); _dn += 1
func finish() -> void:
	for t in _rot: for m: MultiMesh in _rot[t]: m.visible_instance_count = _rn[t]
	_disc.visible_instance_count = _dn
	var on: bool = falling() and game.me.mo.open > 0; _sail.visible = on; _line.visible = on; if not on: return
	var p: People.Person = game.me; var o := smoothstep(0, 1, float(p.mo.open)); var t: float = p.mo.t; var sw := sin(t * 1.7) * .07; var B := Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, sw * .6) * Basis(Vector3.BACK, sw); var at := Vector3(p.x, p.y, p.z) + B * Vector3(0, 1.45, 0); var S := Transform3D(B * Basis.from_scale(Vector3(lerpf(.12, 1, o), lerpf(.55, 1, o), lerpf(.3, 1, o))), at); _sail.transform = S; _line.transform = S

## 땅 가까이에서 날개 바람에 먼지나 물이 인다
func _blow(c: Cars.Car, g: float, dt: float) -> void:
	_dust -= dt; if _dust > 0: return
	_dust = .035; var k := 1 - c.agl / 9.0; var a := randf() * TAU; var r := randf_range(2.5, 5.0); var sea := wet(c.x, c.z, g); var v := Vector2(cos(a), sin(a)); game.puff(Vector3(c.x + v.x * r, g + .25, c.z + v.y * r), Vector3(v.x * 7, .7, v.y * 7) * (.5 + k), .5 + k * .5, 2.2, .8, Color(.86, .92, .95, .30 * k) if sea else Color(.62, .57, .48, .26 * k) if not World.paved(c.x, c.z) else Color(.6, .6, .6, .12 * k))
	if c == game.car and randf() < .1: game.people.scare(c.x, c.z, 12)

func _say(k: String, s: String) -> void: if not _told.has(k): _told[k] = true; game.hud.toast(s)

# ---------- 세워 둔 곳 ----------
## 공항, 시골 비행장, 도심 헬기장 [자리, 방향, 종류]
var stands := []; var _mt := 0.0
func _find() -> void:
	var w: Array = World.sites.runway; var o := Vector2(float(w[0]), float(w[1])); stands = [[o + Vector2(-50, 170), PI / 2, "prop"], [o + Vector2(-62, -170), PI / 2, "prop"], [o + Vector2(-90, 125), PI / 2, "chop"]]
	for p: Dictionary in pads(): stands.append([p.at, p.yaw, "chop"])
	for i in World.spots.size():
		if World.spots[i][0] != "경비행장": continue
		var L: Array = World.lay(i); var f := Vector2(sin(L[1]), cos(L[1])); var s := Vector2(f.y, -f.x); stands.append([L[0] + f * 17.0 + s * 6.0, float(L[1]) + PI / 2, "prop"]); stands.append([L[0] + f * 18.0 + s * 25.0, float(L[1]), "chop"])
func tick(dt: float) -> void:
	var c: Cars.Car = game.car; if aloft(): c.air += dt
	var up := high() if aloft() or falling() else 0.0; City.lift = up; game.cam.far = lerpf(3600.0, 7500.0, clampf(up / 120.0, 0, 1)) # 높이 오를수록 멀리 보인다
	hoops.tick(dt); _mt -= dt; if _mt > 0: return
	_mt = 1.1; if stands.is_empty(): _find()
	var here := Vector2(game.px, game.pz); var K: Cars = game.cars
	for m: Array in stands:
		var d: float = m[0].distance_to(here); if d > 380 or (d < 45 and game.on_screen(m[0].x, m[0].y)) or K.list.any(func(q): return absf(q.x - m[0].x) < 9 and absf(q.z - m[0].y) < 9): continue
		if m.size() > 3 and Time.get_ticks_msec() < m[3]: continue
		if m.size() < 4: m.append(0)
		m[3] = Time.get_ticks_msec() + 90000; var n := K.make(m[2], m[0].x, m[0].y, m[1], "park"); n.y = floor_at(n.x, n.z, n.y + 1.0); n.lock = true; n.driver = false
