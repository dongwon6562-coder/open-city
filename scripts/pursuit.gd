class_name Pursuit extends Node3D
## 추격전: 터지는 바퀴, 도로의 못판, 밀어 돌리기와 포위, 겁먹은 운전자, 파편, 충돌에 흔들리는 화면, 숨어서 따돌리기
## 바퀴 번호는 cars.gd가 그리는 차례와 같다: 0 앞 오른쪽, 1 앞 왼쪽, 2 뒤 오른쪽, 3 뒤 왼쪽

const NAMES := ["ram", "side", "front", "rear", "rear2", "rear3", "rear4"]
var game; var strips := []; var bits := []; var _mm: MultiMesh; var _plate: MultiMesh; var _nail: MultiMesh; var hot := []; var _hot: MultiMesh

func setup(g) -> void:
	game = g; var b := Geo.new(); b.box(0, -.5, 0, 1, 1, 1, Color.WHITE); _mm = Geo.multi(self, b.mesh(Geo.mat({roughness = .6})), 72, true, false)
	var p := Geo.new(); p.box(0, 0, 0, .46, .025, .30, Color("#1b1c1e")); p.box(0, .025, 0, .46, .008, .05, Color("#d8b13a")); _plate = Geo.multi(self, p.mesh(Geo.mat({roughness = .7})), 60, false, false)
	var n := Geo.new()
	for q in 6: var o := Vector3(-.19 + q * .076, .028, .07 if q % 2 else -.07); for k in 3: var u := Vector3(sin(k * TAU / 3), 0, cos(k * TAU / 3)) * .012; var w := Vector3(sin((k + 1) * TAU / 3), 0, cos((k + 1) * TAU / 3)) * .012; n.tri(o + u, o + w, o + Vector3(0, .05, 0), Color("#c9ced4"))
	_nail = Geo.multi(self, n.mesh(Geo.mat({roughness = .35, metallic = .6, metallic_specular = .5, cull_mode = 2})), 60, false, false)
	_hot = Geo.multi(self, b.mesh(Geo.mat({shading_mode = 0, blend_mode = 1, transparency = 1})), 96, true, false)
	for m in [_mm, _plate, _nail, _hot]: m.visible_instance_count = 0

func clear() -> void: strips.clear(); bits.clear(); hot.clear(); slow = 0; kick = Vector3.ZERO; kickv = Vector3.ZERO; hid = 0

func tick(dt: float) -> void:
	stopped = stopped + dt if game.car and absf(game.car.speed()) < 4 else 0.0; _strips(dt); _tactics(dt); _hide(dt); _near_miss(dt); _bits(dt); _sparks(dt)
	slow = maxf(0, slow - dt / maxf(Engine.time_scale, .1)); _slow_wait -= dt; _spun -= dt
	for c: Cars.Car in game.cars.list:
		if c.flat and c.grounded and not c.dead and absf(c.speed()) > 9 and randf() < dt * absf(c.speed()) * .9 and absf(c.x - game.px) < 60 and absf(c.z - game.pz) < 60: # 휠이 바닥을 긁는다
			for q in 4: if c.flat >> q & 1: var w := wheel(c, q); spark(Vector3(w.x, c.y + .04, w.y), Vector3(c.vx * .5, 1.2, c.vz * .5), 2, 3.0)

# ---------- 바퀴 ----------
static func wheel(c, q: int) -> Vector2:
	var f: Vector2 = c.fwd(); var i: Dictionary = Cars.info.get(c.type, {}); var a: float = (i.get("zf", c.spec.L * .3) if q < 2 else i.get("zr", -c.spec.L * .3)); var s: float = i.get("track", c.spec.W * .43) * (1.0 if q % 2 else -1.0)
	return Vector2(c.x + f.x * a + f.y * s, c.z + f.y * a - f.x * s)
static func count(c) -> int: return (c.flat & 1) + (c.flat >> 1 & 1) + (c.flat >> 2 & 1) + (c.flat >> 3 & 1)
## 터진 쪽으로 쏠리는 정도. 오른쪽이 터지면 +
static func pull(c) -> float: return (c.flat & 1) * .15 - (c.flat >> 1 & 1) * .15 + (c.flat >> 2 & 1) * .06 - (c.flat >> 3 & 1) * .06

## 터진 쪽으로 기운 차체 [옆, 앞뒤]
static func lean(c) -> Vector2: return Vector2(((c.flat & 1) + (c.flat >> 2 & 1) - (c.flat >> 1 & 1) - (c.flat >> 3 & 1)) * .017, ((c.flat & 1) + (c.flat >> 1 & 1) - (c.flat >> 2 & 1) - (c.flat >> 3 & 1)) * .009)

func pop(c, q: int) -> bool:
	if c.spec.has("cls") or c.spec.has("big") or c.flat >> q & 1: return false
	c.flat |= 1 << q; c.slip = maxf(c.slip, .35); var w := wheel(c, q); var o := Vector3(w.x, c.y + .3, w.y); Sfx.at("burst", o, 1.0, randf_range(.92, 1.08), 14)
	for k in 7: game.puff(o, Vector3(randf() - .5, randf() * .7, randf() - .5) * 5 + Vector3(c.vx, 0, c.vz) * .5, .35, 1.6, .6, Color(.5, .5, .5, .4))
	_bit(o, Vector3(c.vx, 3, c.vz) * .6, Vector3(.24, .03, .2), Color("#141414")); _bit(o, Vector3(c.vx, 5, c.vz) * .5, Vector3(.3, .03, .12), Color("#141414"))
	if c == game.car: jolt(randf() - .5, randf() - .5, 7); Sfx.buzz(90, .9); game.hud.toast("%s 바퀴가 터졌어요. %s으로 쏠려요" % [["앞 오른쪽", "앞 왼쪽", "뒤 오른쪽", "뒤 왼쪽"][q], "왼쪽" if q % 2 else "오른쪽"])
	elif c.mode == "traffic" and not c.mission: c.panic = maxf(c.panic, 3.0); c.nerve = 2
	return true

## 총알이 차에 맞았다. 바퀴 가까이에 맞으면 터지기도 하고, 운전자가 맞거나 겁먹기도 한다
func shot(c, o: Vector2, f: Vector2, by) -> void:
	var mine: bool = by == game.me; var best := -1; var bd := .75
	if not c.spec.has("cls") and not c.spec.has("big"):
		for q in 4: # 쏜 사람 쪽에서 보이는 바퀴만
			var d := wheel(c, q) - o; if d.dot(f) > Vector2(c.x - o.x, c.z - o.y).dot(f) + .5: continue
			var off := absf(d.cross(f)); if off < bd: bd = off; best = q
	if best >= 0 and (mine or c == game.car and game.stars >= 3) and randf() < (.34 if c.type != "armor" else .15) * (1.0 if mine else .2): pop(c, best)
	if mine and c.type == "armor": game.heist.haul.bullet(c)
	if not mine or c.mission and c.mode != "goon" or not c.driver or c == game.car or c.spec.has("big"): return
	if c.mode in ["traffic", "police", "goon"] and not c.spec.has("cls") and c.slump <= 0 and c.officer == null and randf() < .07: # 핸들 위로 쓰러진다
		c.slump = 3.2; c.side = 1.0 if randf() < .5 else -1.0; Sfx.at("hornlong", Vector3(c.x, c.y + .8, c.z), .9); (game.crime(.6 if c.mode == "traffic" else 1.0, "shot") if c.mode != "goon" else null); return
	if c.mode == "traffic": scare(c, .9)

# ---------- 겁먹은 운전자 ----------
## 놀란 운전자는 달아나거나(0), 그대로 얼어붙거나(1), 핸들을 놓친다(2)
func scare(c, odds := .8) -> void:
	if c.mode != "traffic" or c.mission or c.bus or not c.driver or c.dead or c.panic > 0 or randf() > odds: return
	c.panic = randf_range(4.0, 8.0); var r := randf(); c.nerve = 0 if r < .5 else 1 if r < .75 else 2; c.side = 1.0 if randf() < .5 else -1.0
	if randf() < .45: Sfx.at("horn", Vector3(c.x, c.y + .6, c.z), .7, randf_range(.85, 1.1), 9)
func fright(x: float, z: float, r: float) -> void:
	for c in game.cars.list: if c.mode == "traffic" and Vector2(c.x - x, c.z - z).length() < r: scare(c, .6)

## 길을 따라가는 차의 [옆으로 비키는 거리(+ 오른쪽), 속도 배수]
func nerves(c, dt: float) -> Vector2:
	if c.panic > 0:
		c.panic -= dt; var a: float = c.panic * 2.6 + c.get_instance_id() % 7
		match c.nerve:
			0: return Vector2(sin(a) * .9, 1.75)
			1: return Vector2(0, 0)
			_: return Vector2(c.side * 2.6 * clampf(c.panic * .5, 0, 1), .75 if c.panic > 1.4 else 0.0)
	if c.flat and c.mode == "traffic": return Vector2(1.0, .3) # 갓길 쪽으로 천천히
	if game.stars > 0 and game.car and c.mode == "traffic" and not c.bus and c.e and c.e.k != "hw" and c.get_instance_id() % 4: # 사이렌이 다가오면 오른쪽으로 붙어 비켜 준다
		var v := Vector2(game.car.vx, game.car.vz); var sp := v.length(); if sp < 11: return Vector2(0, 1)
		var d := Vector2(c.x - game.px, c.z - game.pz); var a := d.dot(v / sp)
		if a > 4 and a < 55 and absf(d.cross(v / sp)) < 9: return Vector2(.9, .45)
	return Vector2(0, 1)

# ---------- 못판 ----------
## at 한가운데, r 길을 가로지르는 방향, half 반쪽 길이, from 던지는 쪽(+1이면 r 쪽)
func lay(at: Vector2, r: Vector2, half: float, from := 1.0) -> Dictionary:
	if strips.size() >= 3: strips.pop_front()
	var s := {at = at, r = r, half = half, from = from, y = City.ground(at.x, at.y), k = 0.0, t = 0.0, past = -1.0}; strips.append(s); return s
func _strips(dt: float) -> void:
	var n := 0
	for i in range(strips.size() - 1, -1, -1):
		var s: Dictionary = strips[i]; s.t += dt; var f := Vector2(s.r.y, -s.r.x)
		var near := Vector2(game.px, game.pz).distance_to(s.at)
		if s.past >= 0: s.past += dt
		if s.has("mine"): # 내가 깐 것은 차가 밟고 지나거나 오래되면 걷는다
			s.k = minf(1, s.k + dt * 1.8) if s.past < 1.2 else s.k - dt * 2.0; if s.t > 240 and s.past < 0: s.past = 2.0
			if s.past > 1.2 and s.k <= 0: strips.remove_at(i); continue
		elif game.stars == 0 and s.past < 0 or s.t > 40: s.past = maxf(s.past, 0)
		if s.has("mine"): pass
		elif s.past > .45: s.k -= dt * 2.6 # 경찰이 줄을 당겨 걷는다
		elif near < 75 or s.k > 0: s.k = minf(1, s.k + dt * 1.8) # 내가 다가올 때 던져 편다
		if s.past > .45 and s.k <= 0 and not s.has("mine"): strips.remove_at(i); continue
		if s.k > .15:
			for c: Cars.Car in game.cars.list:
				if absf(c.x - s.at.x) > 14 or absf(c.z - s.at.y) > 14 or absf(c.y - s.y) > 1.5 or not c.grounded: continue
				for q in 4:
					var w: Vector2 = wheel(c, q) - s.at; var a: float = w.dot(f); var b: float = a - Vector2(c.vx, c.vz).dot(f) * dt
					if a * b > 0 and absf(a) > .12: continue
					if (c == game.car or s.has("mine") and c.type == "armor") and s.past < 0: s.past = 0
					if _on(s, w.dot(s.r)) and (c.type != "armor" or q < 2): (cars_bike(c) if c.spec.has("cls") else pop(c, q))
	for s in strips:
		if s.k > .5 and randf() < dt * 40: # 양쪽 끝의 붉은 불꽃 신호: 멀리서도 못판 자리가 보인다
			for q in [1.0, -1.0]: var e: Vector2 = s.at + s.r * (s.half + .15) * q; game.puff(Vector3(e.x, City.ground(e.x, e.y, s.y + .5) + .16, e.y), Vector3(randf() - .5, .8, randf() - .5) * .5, .5, .3, .16, Color(4, .5, .3)); if randf() < .3: game.puff(Vector3(e.x, s.y + .3, e.y), Vector3(.3, 1.5, 0), .25, .7, 1.2, Color(.8, .6, .6, .22))
		var B := Basis(Vector3(s.r.x, 0, s.r.y), Vector3.UP, Vector3(-s.r.y, 0, s.r.x)); var m: int = int(s.half * 2 / .5)
		for q in m:
			if n >= 60: break
			var u: float = s.half * s.from * (1 - 2 * (q + .5) / m * s.k); var p: Vector2 = s.at + s.r * u; var T := Transform3D(B * Basis(Vector3.UP, (.24 if q % 2 else -.24) * s.k), Vector3(p.x, City.ground(p.x, p.y, s.y + .5) + .02, p.y)); _plate.set_instance_transform(n, T); _nail.set_instance_transform(n, T); n += 1
	_plate.visible_instance_count = n; _nail.visible_instance_count = n
func _on(s: Dictionary, u: float) -> bool: var a: float = s.half * s.from; var b: float = a * (1 - 2 * s.k); return u > minf(a, b) - .1 and u < maxf(a, b) + .1
func cars_bike(c) -> void: if c.spec.cls == "bike" and not c.down and absf(c.speed()) > 6: Sfx.at("burst", Vector3(c.x, c.y + .3, c.z), 1.0, 1.1, 14); game.cars.rides.topple(c, 7.0)

# ---------- 경찰차의 작전 ----------
## 별이 하나면 뒤만 쫓고, 둘이면 옆을 밀어 돌리고, 셋부터 나눠서 앞, 옆, 뒤를 막는다
var _plan_t := 0.0
func _tactics(dt: float) -> void:
	_plan_t -= dt; if _plan_t > 0: return
	_plan_t = .3; var free := []
	for c in game.cars.list:
		var goon: bool = c.mode == "goon"; if (c.mode != "police" or c.type != "police") and not goon: continue
		var ok: bool = game.car != null and (game.stars > 0 or goon) and not c.dead and c.driver and c.hold <= 0 and c.officer == null and c.slump <= 0 and absf(c.y - game.car.y) < 3.5 and Vector2(c.x - game.px, c.z - game.pz).length() < 75
		if ok: free.append(c)
		else: c.slot = ""
	var want: Array = ["ram", "side", "rear"] if game.stars == 0 else ["rear", "rear2", "rear3"] if game.stars < 2 else ["ram", "rear", "rear2", "rear3"] if game.stars < 3 else NAMES
	for k in want:
		if free.is_empty(): break
		var p := spot(k); var best = null; var bd := 1e9
		for c in free: var d := Vector2(c.x, c.z).distance_to(p) - (9.0 if c.slot == k else 0.0); if d < bd: bd = d; best = c
		best.slot = k; free.erase(best)
	for c in free: c.slot = "rear4"

func _run() -> Vector2: var v := Vector2(game.car.vx, game.car.vz); return v.normalized() if v.length() > 3 else game.car.fwd()
func spot(k: String) -> Vector2:
	var p := Vector2(game.px, game.pz); var f := _run(); var r := Vector2(-f.y, f.x)
	match k:
		"ram": return p - f * 1.9 + r * 2.5 * _hand
		"side": return p + f * .6 - r * 2.6 * _hand
		"front": return p + f * 10.5
		"rear2": return p - f * 12.5 + r * 2.4
		"rear3": return p - f * 12.5 - r * 2.4
		"rear4": return p - f * 19
	return p - f * 6.8
var _hand := 1.0 ## 밀어 돌리는 차가 서는 쪽
## 바로 보이는 거리에서 경찰차 c가 겨냥할 자리와 속도 [자리, 속도]
func tactic(c, dt: float) -> Array:
	var p := Vector2(game.px, game.pz); var f := _run(); var r := Vector2(-f.y, f.x); var v := Vector2(game.car.vx, game.car.vz); var ps := v.length(); var d := Vector2(c.x, c.z) - p; var a := d.dot(f); var b := d.dot(r); var k: String = c.slot if c.slot != "" else "rear"
	c.pit -= dt
	if k == "ram":
		if c.pit <= 0 and absf(b) > .6: _hand = signf(b)
		if c.pit > 5.0: return [p + f * (ps * .35 + 2.5) - r * _hand * 3.2, ps + 4.5] # 뒷바퀴 옆을 밀며 꺾는다
		if c.pit <= 0 and a > -3.6 and a < -.5 and absf(b) < 3.4 and absf(b) > 1.5 and ps > 10 and c.fwd().dot(f) > .93: c.pit = 6.3
	var t := spot(k); var gap := (t - Vector2(c.x, c.z)).dot(f); var want := ps + clampf(gap * .85, -9, 13)
	if k == "front" and a > 5 and absf(b) < 4: want = maxf(ps * .68, 3) # 앞을 막고 속도를 줄인다
	elif k == "front" and a > -6 and absf(b) < 2.6: t += r * (3.0 if b >= 0 else -3.0) # 옆으로 돌아서 앞지른다
	return [t + v * .25 + f * clampf(8 - absf(gap), 3, 8), want]

## 뒷바퀴 옆을 밀린 차는 뒤가 흘러 돈다. 경찰도 나도 똑같다
func nudge(a, b, p: float, nx: float, nz: float, v: float) -> void:
	if p > -.5 or a.spec.has("cls") or b.spec.has("cls") or a.spec.has("big") or a.slip > 0: return
	var f: Vector2 = a.fwd(); var side := nx * -f.y + nz * f.x; var sp := absf(a.speed())
	if a == game.car and _spun > 0: return # 돌아간 뒤에는 자세를 잡을 틈을 준다
	if absf(side) < .62 or v < .9 or sp < 9 or absf(b.speed()) < 6: return
	a.slip = .95; a.w += signf(side) * clampf(1.1 + v * .22, 1.2, 2.2) # 뒤가 밀려난 쪽의 반대로 앞이 돈다
	if a == game.car: _spun = 7.0; jolt(nx, nz, 8); Sfx.play("swish", .5, .6)
	elif b == game.car: wrecked(a)

# ---------- 화면 ----------
var kick := Vector3.ZERO; var kickv := Vector3.ZERO; var tilt := 0.0; var slow := 0.0; var _slow_wait := 0.0
func jolt(nx: float, nz: float, v: float) -> void: kickv += Vector3(nx, .12, nz) * minf(v, 22) * .34; tilt = clampf(tilt + (nx * cos(game.cam_yaw) - nz * sin(game.cam_yaw)) * v * .006, -.12, .12)
## 화면이 부딪힌 쪽으로 밀렸다 돌아오고, 아주 빠를 때는 잘게 떤다
func view(cam: Camera3D, dt: float) -> void:
	var h := minf(dt, .033); kickv += (-kick * 150 - kickv * 15) * h; kick = (kick + kickv * h).limit_length(.8); tilt = lerpf(tilt, 0, 1 - exp(-6 * dt)); if not game.car: return
	var s := clampf((absf(game.car.speed()) - 27) / 20, 0, 1) * (1.0 if game.car.grounded else .2) + (.5 if game.car.flat and absf(game.car.speed()) > 8 else 0.0); var t := Time.get_ticks_msec() * .001; var k := .35 if game.opt.cabin else 1.0
	cam.position += kick * k + Vector3(sin(t * 47) * .5 + sin(t * 31), sin(t * 53) + sin(t * 37 + 1) * .6, 0) * .011 * s * k; cam.rotate_object_local(Vector3.BACK, tilt * k + sin(t * 29) * .0016 * s)
## 내가 경찰차를 돌려세우거나 부수면 잠깐 느려진다
func wrecked(c) -> void:
	if _slow_wait > 0 or not game.on_screen(c.x, c.z) or Vector2(c.x - game.px, c.z - game.pz).length() > 26: return
	slow = .4; _slow_wait = 14.0
var _spun := 0.0; var _pass := {}
func _near_miss(dt: float) -> void: # 스쳐 지나가는 차의 바람 소리
	for k in _pass.keys(): _pass[k] -= dt; if _pass[k] <= 0: _pass.erase(k)
	if not game.car or absf(game.car.speed()) < 12: return
	for c in game.cars.list:
		if c == game.car or absf(c.x - game.px) > 4.5 or absf(c.z - game.pz) > 4.5 or _pass.has(c.get_instance_id()): continue
		var v := Vector2(c.vx - game.car.vx, c.vz - game.car.vz).length(); if v > 17 and c.hit_t <= 0: _pass[c.get_instance_id()] = 1.5; Sfx.at("swish", Vector3(c.x, c.y + .8, c.z), clampf(v / 45, .3, .9), .5 + v * .004, 7)

# ---------- 파편 ----------
func _bit(o: Vector3, v: Vector3, size: Vector3, col: Color) -> void:
	if bits.size() >= 72: bits.pop_front()
	bits.append({p = o, v = v, s = size, c = col, a = Vector3(randf() - .5, randf() - .5, randf() - .5).normalized(), w = randf_range(5, 16), q = randf() * TAU, t = randf_range(3.5, 7.0), g = City.ground(o.x, o.z, o.y)})
func debris(c, v: float, nx: float, nz: float) -> void:
	if v < 7 or Vector2(c.x - game.px, c.z - game.pz).length() > 45: return
	var f: Vector2 = c.fwd(); var n := Vector2(nx, nz); var out: float = absf(n.dot(f)) * c.spec.L * .48 + absf(n.cross(f)) * c.spec.W * .48; var o := Vector3(c.x - nx * out, c.y + .5, c.z - nz * out)
	for q in mini(9, int(v * .55)): var k := randf(); _bit(o + Vector3(randf() - .5, randf() * .5 - .2, randf() - .5), Vector3(c.vx * .5 + nx * 2 + (randf() - .5) * 7, randf_range(1.5, 5), c.vz * .5 + nz * 2 + (randf() - .5) * 7), Vector3(randf_range(.05, .26), randf_range(.012, .03), randf_range(.05, .18)), c.color.darkened(.15) if k < .4 else Color("#17181a") if k < .8 else Color("#c9ced2"))
	if v > 12: for q in 5: game.puff(o, Vector3(randf() - .5, randf() * .5, randf() - .5) * 3 + Vector3(c.vx, 0, c.vz) * .3, .6, 2.0, .9, Color(.62, .6, .56, .32))
func _bits(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]; b.t -= dt; if b.t <= 0: bits.remove_at(i); continue
		if b.v == Vector3.ZERO: continue
		b.v.y -= 15 * dt; b.p += b.v * dt; b.q += b.w * dt
		if b.p.y < b.g + .02:
			b.p.y = b.g + .02
			if b.v.length() < 1.6: b.v = Vector3.ZERO; b.a = Vector3.UP
			else: b.v = Vector3(b.v.x * .6, absf(b.v.y) * .34, b.v.z * .6); b.w *= .6
	for i in bits.size(): var b: Dictionary = bits[i]; _mm.set_instance_transform(i, Transform3D(Basis(b.a, b.q).scaled_local(b.s * minf(1, b.t * 2)), b.p)); _mm.set_instance_color(i, b.c)
	_mm.visible_instance_count = bits.size()

## 불똥: 날아가는 쪽으로 길게 늘어난 가는 빛. 떨어지고 튄다
func spark(o: Vector3, v: Vector3, n: int, wide := 7.0) -> void:
	for q in n:
		if hot.size() >= 96: return
		hot.append([o, v + Vector3(randf() - .5, randf() * .7, randf() - .5) * wide, randf_range(.18, .6), o.y - .5 if o.y > City.ground(o.x, o.z, o.y) + .5 else City.ground(o.x, o.z, o.y)])
func _sparks(dt: float) -> void:
	for i in range(hot.size() - 1, -1, -1):
		var h: Array = hot[i]; h[2] -= dt; if h[2] <= 0: hot.remove_at(i); continue
		h[1].y -= 11 * dt; h[0] += h[1] * dt
		if h[0].y < h[3] + .02: h[0].y = h[3] + .02; h[1] = Vector3(h[1].x * .6, absf(h[1].y) * .4, h[1].z * .6)
	for i in hot.size():
		var h: Array = hot[i]; var v: Vector3 = h[1]; var l := v.length(); var B := Basis.looking_at(v / maxf(l, .01), Vector3.UP if absf(v.y) < l * .98 else Vector3.RIGHT) if l > .05 else Basis(); var k := clampf(h[2] * 4, 0, 1)
		_hot.set_instance_transform(i, Transform3D(B.scaled_local(Vector3(.016, .016, clampf(l * .035, .03, .4))), h[0])); _hot.set_instance_color(i, Color(1, .35 + .45 * k, .1 + .3 * k) * (1 + 3 * k))
	_hot.visible_instance_count = hot.size()

# ---------- 숨기 ----------
var stopped := 0.0; var hid := 0.0; var _said := ""
## 경찰이 아는 모습과 다른 차나 옷으로 갈아탔나 (안 보이는 곳에서 바꾼 뒤 다시 들키기 전까지)
func disguised() -> bool:
	if game.stars == 0 or game.seen or game.law.known.is_empty(): return false
	return not game.law.match_car() and game.car.type != "police" if game.car else game.law.known.has("wear") and not game.law.match_wear()
func hidden() -> bool: return hid > 1.0
## 경찰차가 나를 알아보는 거리. 숨었거나 모르는 차면 코앞까지 와야 안다. 그래도 과속하면 들킨다
func sight(base: float) -> float:
	var v: float = absf(game.car.speed()) if game.car else game.me.speed
	if hidden(): return base * .22
	if disguised(): return base * (.27 if v < (17.0 if game.car else 4.0) else .7)
	return base
func _hide(dt: float) -> void:
	var still: bool = absf(game.car.speed()) < .8 if game.car else game.me.speed < .4 and not game.me.mo
	if game.stars == 0 or game.seen or not still or game.state != "play" or game.rooms.cur or game.me.inside or game.car and Rides.boat(game.car) or not off_road(): hid = 0
	else: hid += dt
	if game.car: game.car.hush = hid > .8
	var k := "" if game.stars == 0 or game.seen else "hid" if hidden() else "new" if disguised() else ""
	if k != "" and k != _said: game.hud.toast("시동과 불을 끄고 숨었어요. 지나갈 때까지 기다리세요" if k == "hid" and game.car else "숨었어요. 움직이지 마세요" if k == "hid" else "경찰이 아직 이 차를 몰라요. 천천히 빠져나가세요" if game.car else "경찰이 아직 이 옷차림을 몰라요")
	if k != "" or game.stars == 0: _said = k
func off_road() -> bool:
	var n := World.near(game.px, game.pz, game.me.y); if n.is_empty(): return true
	var a: Array = n.e.at(n.s); return Vector2(game.px, game.pz).distance_to(a[0]) > n.e.w + 4.5
## 화면 위 별 아래에 보이는 말
func status() -> String: return "" if game.stars == 0 or game.seen else "숨는 중" if hidden() else "못 알아보는 중" if disguised() else "놓친 중" if game.unseen > 1 else ""
