class_name Moves
extends Node
## 몸으로 누비기: 담과 차 넘기, 기어오르기, 사다리, 수영과 잠수, 떨어지기.
## 움직이는 동안 사람의 mo에 {k 종류, t 지난 시간, ...}를 적고, 자세는 act로 people.gd에 넘긴다. 플레이어와 경찰이 같이 쓴다

const FLOAT := World.SEA - 1.47 ## 물에 떠 있을 때 발의 높이
const DEEP := World.SEA - 1.25 ## 바닥이 이보다 낮으면 헤엄친다
const GRAB := 2.8 ## 뛰어서 잡을 수 있는 턱의 높이
const LUNG := 35.0 ## 숨을 참는 시간(초)
var game; var air := 1.0; var eye := false ## 남은 숨(0~1), 카메라가 물속인가
var _gasp := 0.0; var _told := {}; var _tint: ColorRect; var _roof: MultiMesh; var _see := {}; var _see_t := 0.0; var _dare := -99.0 ## 높은 데서 뛰어내리겠냐고 물은 때

func setup(g) -> void:
	game = g; var l := CanvasLayer.new(); l.layer = 0; add_child(l); _tint = ColorRect.new(); _tint.color = Color(.02, .17, .20, .12); _tint.set_anchors_preset(Control.PRESET_FULL_RECT); _tint.mouse_filter = Control.MOUSE_FILTER_IGNORE; _tint.visible = false; l.add_child(_tint)
	var q := Geo.new(); q.quad(Vector3.ZERO, Vector3(90, 0, 0), Vector3(0, 0, 90), Vector3.DOWN, Color.WHITE); var m := ShaderMaterial.new(); m.shader = load("res://scripts/under.gdshader"); m.set_shader_parameter("wave", City.tex("wave"))
	_roof = Geo.multi(self, q.mesh(m), 1, false, false); _roof.visible_instance_count = 0

func hint(k: String, s: String) -> void: if not _told.has(k): _told[k] = true; game.hud.toast(s)
static func swims_(p: People.Person) -> bool: return p.mo.get("k", "") == "swim"
static func deep(x: float, z: float, y: float) -> bool: return City.ground(x, z, y) < DEEP
func swims(p) -> bool: return p.mo.get("k", "") == "swim"
func sunk() -> bool: return swims(game.me) and game.me.y < FLOAT - .7 ## 물속에 숨었나
func busy() -> bool: return not game.me.mo.is_empty()

# ---------- 앞에 무엇이 있나 ----------
## d 쪽으로 넘거나 오를 수 있으면 {k, a, b, e 턱의 자리, i 안쪽, top 높이}를 돌려준다
func probe(p: People.Person, d: Vector2, reach := 1.0) -> Dictionary:
	var o := Vector2(p.x, p.z); var on: City.Col = City.stand(p.x, p.z, p.y) if p == game.me or p.roof else null
	if on and on.par > 0:
		var r := _over(p, d, on)
		if r: return r
	for q: float in [.3, .55, .8, 1.05, 1.3]:
		if q > reach + .32: break
		var v: Vector2 = o + d * q; var H := City.hits(v.x, v.y, .12, p.y + .5)
		if on: City.gear(on, v.x, v.y, .12, p.y + .5, H)
		for h in H:
			var k: City.Col = h[3]; var top := k.h - p.y
			if k == City._way_col or k.r > 0 or top < .42: continue
			if top > GRAB: return {}
			var face := _face(k, o); if face.is_empty() or d.dot(face.i) < .45: continue
			var e: Vector2 = o + face.i * face.d; var th: float = face.th; var i: Vector2 = face.i
			if th <= 1.7 and top <= 1.35 or th < .7 and top <= 2.3: # 건너편으로 넘는다
				var b := e + i * (th + .55); var g := _floor(p, b)
				if g < p.y + .6 and _clear(b, maxf(g, p.y - .5)): return {k = "vault" if top <= 1.35 else "climb", a = o, b = b, yb = g if g > p.y - .6 else p.y, e = e, i = i, top = k.h, th = th}
			if minf(k.hx, k.hz) < .3: continue
			var l := e + i * .5
			if City.hits(l.x, l.y, .28, k.h + .5).is_empty() and not City.solid_at(l.x, l.y, k.h + .9, false): return {k = "climb", a = o, b = l, yb = k.h, e = e, i = i, top = k.h, th = th}
			return {}
	return {}

## 옥상 난간 너머: 옆 건물 옥상이면 건너가고, 허공이면 뛰어내린다
func _over(p: People.Person, d: Vector2, k: City.Col) -> Dictionary:
	var o := Vector2(p.x, p.z); var ax := o.x - k.cx; var az := o.y - k.cz; var lx := ax * k.co - az * k.si; var lz := ax * k.si + az * k.co; var best := {}
	for s: float in [-1.0, 1.0]:
		for x in [true, false]:
			var i := Vector2(k.co, -k.si) * s if x else Vector2(k.si, k.co) * s; var gap := (k.hx - lx * s) if x else (k.hz - lz * s)
			if gap < 1.25 and d.dot(i) > .55 and (best.is_empty() or gap < best.g): best = {g = gap, i = i}
	if best.is_empty(): return {}
	var i: Vector2 = best.i; if p == game.me and p.speed > 2.2: var j := _leap_to(p, d, best.g / maxf(.55, d.dot(i))); if j: return j
	var b: Vector2 = o + i * (best.g + .75); var n := City.stand(b.x, b.y, p.y + GRAB); var g := maxf(City.ground(b.x, b.y, p.y), n.h if n else -99.0)
	if g > p.y + 1.2: return {}
	if not _clear(b, maxf(g, p.y - 1.0)): return {}
	if p == game.me and p.y - g > 5.0: # 아래가 까마득하면 한 번 묻는다
		if game.clock * 60 - _dare > 4.0: return {k = "edge"}
	return {k = "vault", a = o, b = b, yb = g if g > p.y - 1.5 else p.y - .1, e = o + i * (best.g - .3), i = i, top = k.h + k.par, th = .3}

## 달리다가 옥상 끝에서 뛸 때: 건너편에 내려설 지붕이 있으면 뛰어 건너고, 조금 높으면 턱에 매달린다. edge는 난간까지의 거리
func _leap_to(p: People.Person, d: Vector2, edge: float) -> Dictionary:
	var o := Vector2(p.x, p.z); var far := clampf(1.6 + p.speed * .72, 2.0, 6.6); var on: City.Col = City.stand(o.x, o.y, p.y); var q := edge + .7
	while q < edge + far:
		var v := o + d * q; var k := City.stand(v.x, v.y, p.y + 1.7); q += .25
		if k == null or k == on or k.host == on or k.h < p.y - 5.5: continue
		var f := _face(k, o); if f.is_empty(): continue
		if k.h > p.y + .75: # 턱을 잡고 오른다
			var l: Vector2 = v + d * .55; return {k = "leap", a = o, b = v - d * .55, yb = k.h - 1.45, i = d, top = maxf(p.y + on.par, k.h), th = q, hang = {k = "climb", b = l, yb = k.h, e = v - d * .1, i = f.i, top = k.h, th = 2.0}} if _clear(l, k.h) else {}
		for s: float in [.55, .9, 1.4]:
			var b := v + d * s; var n := City.stand(b.x, b.y, k.h + .4); var H := []; if n: City.gear(n, b.x, b.y, .3, k.h + .5, H)
			if n and absf(n.h - k.h) < .5 and H.is_empty() and _clear(b, n.h): return {k = "leap", a = o, b = b, yb = n.h, i = d, top = p.y + on.par, th = q}
		return {}
	return {}

## 네모의 어느 면을 마주 보나: 안쪽 방향, 거기까지의 거리, 두께
func _face(k: City.Col, o: Vector2) -> Dictionary:
	var ax := o.x - k.cx; var az := o.y - k.cz; var lx := ax * k.co - az * k.si; var lz := ax * k.si + az * k.co; var ox := absf(lx) - k.hx; var oz := absf(lz) - k.hz
	if ox < -.05 and oz < -.05: return {}
	if ox > oz: return {i = Vector2(k.co, -k.si) * -signf(lx), d = ox, th = k.hx * 2}
	return {i = Vector2(k.si, k.co) * -signf(lz), d = oz, th = k.hz * 2}
func _floor(p: People.Person, v: Vector2) -> float:
	var g := City.ground(v.x, v.y, p.y); var k := City.stand(v.x, v.y, p.y); return maxf(g, k.h) if k else g
func _clear(v: Vector2, y: float) -> bool: return City.hits(v.x, v.y, .3, y + .5).is_empty() and not City.solid_at(v.x, v.y, y + 1.2, false)

## 서 있거나 천천히 가는 차: 보닛과 트렁크는 미끄러지고 지붕은 딛고 넘는다
func _hood(p: People.Person, d: Vector2) -> Dictionary:
	for c in game.cars.list:
		var o := Vector2(p.x - c.x, p.z - c.z); if o.length() > 5.5 or absf(c.y - p.y) > 1.0 or c.spec.h > 1.95 or Vector2(c.vx, c.vz).length() > 2.5 or Rides.boat(c) or Rides.bike(c): continue
		var f: Vector2 = c.fwd(); var s := Vector2(-f.y, f.x); var L: float = c.spec.L / 2; var W: float = c.spec.W / 2; var a := o.dot(f); var b := o.dot(s); var da := d.dot(f); var db := d.dot(s); var t0 := -1e9; var t1 := 1e9
		for e in [[a, da, L], [b, db, W]]:
			if absf(e[1]) < .01:
				if absf(e[0]) > e[2]: t1 = -1e9
			else: var u: float = (-e[2] * signf(e[1]) - e[0]) / e[1]; var v: float = (e[2] * signf(e[1]) - e[0]) / e[1]; t0 = maxf(t0, u); t1 = minf(t1, v)
		if t1 < t0 or t0 > 1.5 or t1 < .3 or t1 - t0 > 3.0: continue
		var to := Vector2(p.x, p.z) + d * (t1 + .5); var am := absf(a + da * (t0 + t1) / 2); var top: float = c.y + c.spec.h * (.98 if am < L * .36 else .72); var g := City.ground(to.x, to.y, p.y)
		if absf(g - p.y) < .8 and _clear(to, g): return {k = "vault", a = Vector2(p.x, p.z), b = to, yb = g, e = Vector2(p.x, p.z) + d * maxf(t0, .1), i = d, top = top, th = t1 - t0, car = true}
	return {}

# ---------- 시작 ----------
## 점프를 눌렀을 때. 넘거나 오를 것이 있으면 참
func jump() -> bool:
	var me: People.Person = game.me; var d: Vector2 = game.mv.normalized() if game.mv.length() > .5 else Vector2(sin(me.yaw), cos(me.yaw)); if me.inside: return false
	var q := probe(me, d, 1.0 + me.speed * .05)
	if q.is_empty(): q = _hood(me, d)
	if q.is_empty(): return false
	if q.k == "edge": _dare = game.clock * 60; game.hud.toast("여기서 떨어지면 크게 다쳐요. 한 번 더 누르면 뛰어내려요"); return true
	begin(me, q); return true

func begin(p: People.Person, q: Dictionary) -> void:
	q.t = 0.0; q.ya = p.y; q.v = p.speed; var H: float = q.top - p.y; q.yaw = p.yaw; q.to = atan2(q.i.x, q.i.y); p.air = false; p.vy = 0; p.speed = 0; p.aim = false; p.at = 0; p.duck = 0; p.roof = true
	p.air = false; q.T = (.52 + .10 * q.th + maxf(0, H - .9) * .2) / clampf(.75 + p.speed * .06, .8, 1.2) if q.k in ["vault", "leap"] else .62 + .40 * H
	if q.k == "leap": q.T = clampf(.42 + q.a.distance_to(q.b) * .085 + maxf(0, q.ya - q.yb) * .05, .55, 1.25)
	if q.k == "vault" and p == game.me: q.T *= 1.0 if q.v > 3 else 1.2
	p.mo = q; Sfx.at("cloth", Vector3(p.x, p.y + 1, p.z), .7)
	if p == game.me: game.board = null; game.cover.leave(); Sfx.buzz(12, .4)

func enter_water(p: People.Person, v := 0.0) -> void:
	var w := {k = "swim", t = 0.0, ph = 0.0, v = Vector2.ZERO, w = 0.0, dip = clampf(v * .16, 0, 2.6), vy = 0.0}; p.air = false; p.vy = 0; p.rag = null; p.fall = 0; p.speed = 0; p.duck = 0; p.at = 0; p.aim = false; p.roof = true; p.mo = w; p.y = minf(p.y, FLOAT)
	if v > 2.5: _spray(p.x, p.z, clampf(v / 9, .3, 1.6)); Sfx.at("splash", Vector3(p.x, World.SEA, p.z), clampf(v / 10, .25, 1), randf_range(.9, 1.1))
	if p == game.me:
		game.board = null; game.cover.leave(); game.mv = Vector2.ZERO; hint("swim", "아래 화살표를 누르고 있으면 잠수, 위 화살표는 떠오르기예요")
		if v > 21: game.harm((v - 21) * 9)

func under_(p: People.Person) -> bool: return p.y < FLOAT - .35
func _spray(x: float, z: float, k: float) -> void:
	game.relics.ring(x, z, clampf(.35 + k * .8, 0, 1.3))
	for q in int(12 * k) + 2: game.puff(Vector3(x + randf_range(-.3, .3), World.SEA, z + randf_range(-.3, .3)), Vector3(randf() - .5, randf() * 1.3 + .3, randf() - .5) * 4.2 * k, .22 + .3 * k, 1.2, .55, Color(.8, .88, .92, .5))

func stop(p: People.Person) -> void: p.mo = {}; p.act = {}

## 맞거나 쓰러질 때: 물에서는 떠 있고, 벽이나 사다리에서는 떨어진다
func hit(p: People.Person) -> void:
	var w := swims(p); stop(p); if w: p.mo = {k = "float", t = 0.0}; p.rag = null

## 땅에 닿을 때의 빠르기 v로 다친다: 3m는 멀쩡, 6m는 아프고, 13m쯤이면 죽는다
func land(p: People.Person, v: float) -> void:
	if v < 9.8: return
	Sfx.at("fall", Vector3(p.x, p.y + .3, p.z), clampf(v / 16, .4, 1)); var push := Vector2(sin(p.yaw), cos(p.yaw)) * p.speed
	if p == game.me:
		game.shake = clampf(v * .05, .3, 1.1); game.harm((v - 9.8) * 10.5)
		if game.state == "play" and v > 12.5: game.people.knock(p, push.x, push.y, .8); p.vy = 0; p.down = 1.8
	elif v > 12.5: game.people.knock(p, push.x, push.y, .8); p.vy = 0

# ---------- 사다리 ----------
## 손이 닿는 사다리: [사다리, 위에서 내려가나]
func ladder(p: People.Person) -> Array:
	for l in City.ladders:
		var d := Vector2(p.x - l.at.x, p.z - l.at.z)
		if d.length() < 1.6 and absf(p.y - l.at.y) < 1.2: return [l, false]
		if absf(p.y - l.y1) < 1.0 and Vector2(p.x - l.top.x, p.z - l.top.y).length() < 1.7: return [l, true]
	return []
func label() -> String:
	if game.me.inside or game.car or not game.me.mo.is_empty() or game.me.air or game.me.down > 0: return ""
	var l := ladder(game.me); return "" if l.is_empty() else "사다리 내려가기" if l[1] else "사다리 오르기"
func use() -> void: var l := ladder(game.me); if l.size(): mount(game.me, l[0], l[1])
func mount(p: People.Person, l: Dictionary, down: bool) -> void:
	p.speed = 0; p.at = 0; p.aim = false; p.air = false; p.vy = 0; p.roof = true; Sfx.at("cloth", Vector3(p.x, p.y + 1, p.z), .6)
	p.mo = {k = "ladder", l = l, t = 0.0, h = (l.y1 - l.at.y - .2) if down else .06, from = Vector3(p.x, p.y, p.z), yaw = p.yaw, down = down, v = 0.0}
	if p == game.me: game.cover.leave(); game.mv = Vector2.ZERO; game.cam_free = 1.0; hint("ladder", "위로 밀면 오르고 아래로 당기면 내려가요. 점프를 누르면 손을 놓아요")

# ---------- 매 순간 ----------
func run(p: People.Person, dt: float) -> void:
	var m: Dictionary = p.mo; m.t += dt; p.stance = 0; p.kick = 0
	match m.k:
		"vault": _vault(p, m)
		"climb": _climb(p, m)
		"leap": _leap(p, m)
		"ladder": _ladder(p, m, dt)
		"swim": _swim(p, m, dt)
		"float": _float(p, m, dt)
		"chute": game.wings.drift(p, m, dt)

func _done(p: People.Person, m: Dictionary) -> void:
	p.x = m.b.x; p.z = m.b.y; p.y = m.yb; p.yaw = m.to; stop(p); var g: float = game.people.floor_of(p); if p.y - g > .5: p.air = true
	if p == game.me: game.mv = m.i * (clampf(m.v, 2.0, 5.5) if m.k == "vault" and m.v > .5 else 0.0); Sfx.play("step", .5)
static func _world(p: People.Person, v: Vector3) -> Vector3: return (v - Vector3(p.x, p.y, p.z)) * Basis(Vector3.UP, p.yaw) / p.size ## 세상 좌표를 몸 좌표로

func _vault(p: People.Person, m: Dictionary) -> void:
	var f := clampf(m.t / m.T, 0, 1); var s := smoothstep(0, 1, f) * .35 + f * .65; var v: Vector2 = m.a.lerp(m.b, s); p.x = v.x; p.z = v.y; p.yaw = lerp_angle(m.yaw, m.to, smoothstep(0, .3, f))
	var base := lerpf(m.ya, m.yb, smoothstep(.3, 1, f)); var up: float = maxf(m.top - .56 - lerpf(m.ya, m.yb, .5), .12); p.y = base + up * pow(sin(PI * f), .75)
	var k := sin(PI * clampf((f - .05) / .9, 0, 1)); var side := Vector2(m.i.y, -m.i.x) # 왼쪽
	var c: Vector2 = m.e + m.i * minf(.22, m.th * .5) if f < .45 or m.th < .8 else m.e + m.i * (m.th - .2); var hand := smoothstep(.0, .16, f) * (1 - smoothstep(.62, .80, f)); var g := _world(p, Vector3(c.x - side.x * .26, m.top + .03, c.y - side.y * .26))
	p.act = {lean = .55 * k, roll = -.22 * k, drop = .12 * k, twist = -.25 * k, w = maxf(hand, .02), r = g if hand > .05 else Vector3(-.3, .95, .15), l = Vector3(.42, 1.15 + .15 * k, .22), pr = Vector3(-.8, .1, -.7), pl = Vector3(.8, -.5, -.5), fist = .15, look = Vector2(0, -.12 * k),
		feet = [Vector3(-.05 + .24 * k, .66 * k, lerpf(-.05, .42, k)), Vector3(.10 + .30 * k, .74 * k, lerpf(.05, .18, k) + .22 * (1 - f) * k)], toe = .1}
	if f >= 1: _done(p, m)

## 건너뛰기: 난간을 박차고 팔을 휘저으며 날아가 무릎을 굽혀 받는다
func _leap(p: People.Person, m: Dictionary) -> void:
	var f := clampf(m.t / m.T, 0, 1); var v: Vector2 = m.a.lerp(m.b, f); p.x = v.x; p.z = v.y; p.yaw = lerp_angle(m.yaw, m.to, smoothstep(0, .2, f)); var up: float = maxf(m.top - m.ya + .12, .45 + m.T * .35); p.y = lerpf(m.ya, m.yb, f * f) + up * 4 * f * (1 - f)
	var k := sin(PI * f); var arm := sin(f * PI * 1.6); var land_ := smoothstep(.72, 1, f); var hang: bool = m.has("hang"); var rise := land_ if hang else 0.0
	p.act = {lean = .30 * k + .35 * land_ * float(not hang), drop = .22 * land_ * float(not hang), twist = .18 * arm, w = maxf(smoothstep(0, .12, f), .02), r = Vector3(-.42, lerpf(1.25 + .45 * arm, 1.75, rise), .30 + .25 * k), l = Vector3(.46, lerpf(1.45 - .40 * arm, 1.75, rise), .22 + .3 * k), pr = Vector3(-.8, -.3, -.5), pl = Vector3(.8, -.3, -.5), fist = .15, look = Vector2(0, -.18),
		feet = [Vector3(-.12, .12 + .34 * k - .1 * land_, lerpf(-.38, .34, f)), Vector3(.12, .16 + .42 * k - .1 * land_, lerpf(.45, .24, f))], toe = .1}
	if f < 1: return
	if hang: var h: Dictionary = m.hang; p.y = m.yb; p.speed = 0; h.a = Vector2(p.x, p.z); begin(p, h); return
	var v0: float = m.v; p.x = m.b.x; p.z = m.b.y; p.y = m.yb; p.yaw = m.to; stop(p); Sfx.play("step", .9); Sfx.buzz(25, .6); game.shake = maxf(game.shake, .12 + maxf(0, m.ya - m.yb) * .05); game.mv = m.i * clampf(v0, 2.0, 5.5); var drop: float = m.ya - m.yb; if drop > 3.4: land(p, 8.2 + (drop - 3.4) * 1.3)

func _climb(p: People.Person, m: Dictionary) -> void:
	var f := clampf(m.t / m.T, 0, 1); var H: float = m.top - m.ya; var g1 := .22; var g2 := .66; var stand: Vector2 = m.e - m.i * .36; var hang: float = maxf(m.ya, m.top - 2.02); p.yaw = lerp_angle(m.yaw, m.to, smoothstep(0, .16, f)); var up := smoothstep(0.0, g1, f); var pull := smoothstep(g1, g2, f); var over := smoothstep(g2 - .06, 1, f)
	var v: Vector2 = m.a.lerp(stand, up).lerp(m.b, smoothstep(.15, 1, over)); p.x = v.x; p.z = v.y; var waist: float = m.top - 1.0
	p.y = lerpf(lerpf(m.ya, hang, up), maxf(waist, m.ya), pull); p.y = lerpf(p.y, m.top if m.th > .7 else m.top - .25, smoothstep(0, .75, over))
	if m.th <= .7 and over > .75: p.y = lerpf(p.y, m.yb, smoothstep(.75, 1, over)) if m.yb > m.top - 2.4 else p.y
	var side := Vector2(m.i.y, -m.i.x); var let := 1 - smoothstep(.55, .85, over); var hs := []
	for s: float in [-1.0, 1.0]: var c: Vector2 = m.e + m.i * .07 + side * s * .23; hs.append(_world(p, Vector3(c.x, m.top + .03, c.y)))
	var a := sin(clampf((f - g1) / (g2 - g1), 0, 1) * TAU * maxf(1, roundf(H * .6))) * (1 - over); var kn := sin(PI * clampf(over * 1.05, 0, 1)); var off := smoothstep(0, .5, up)
	p.act = {lean = .10 * up + .80 * sin(PI * clampf(over, 0, 1)) + .15 * pull * (1 - over), drop = .10 * sin(PI * clampf(f / g1, 0, 1)) + .30 * kn, w = maxf(smoothstep(.02, .16, f) * let, .02), r = hs[0], l = hs[1], pr = Vector3(-.75, -.75 + pull * .5, -.55), pl = Vector3(.75, -.75 + pull * .5, -.55), fist = .22, look = Vector2(0, .45 * (1 - over)),
		feet = [Vector3(-.13, off * (.16 + .16 * a) * (1 - over) + .10 * kn, lerpf(.02, .22, off * (1 - over)) - .18 * kn), Vector3(.13, off * (.16 - .16 * a) * (1 - over) + .55 * kn, lerpf(.02, .22, off * (1 - over)) + .20 * kn)], toe = .08}
	if f >= 1: _done(p, m)

func _ladder(p: People.Person, m: Dictionary, dt: float) -> void:
	var l: Dictionary = m.l; var top: float = l.y1 - l.at.y - .2; var want := 0.0
	if p == game.me:
		var y: float = -game.hud.stick.y; want = (1.9 if not game.hud.sprint else 2.9) * y if absf(y) > .15 else 0.0
		if want < 0: want *= 1.5
		if game.jump_t > 0: game.jump_t = 0; stop(p); p.air = true; p.vy = .5; var o := Vector2(l.out.x, l.out.y); game.mv = o * 1.6; p.x += o.x * .1; p.z += o.y * .1; return
	else: want = 1.7 * (1.0 if game.me.y > p.y - 1.0 else -1.0)
	if m.t < .45: want = 0
	m.v = lerpf(m.v, want, minf(1, 9 * dt)); var was: float = m.h; m.h = clampf(m.h + m.v * dt, 0, top + .01)
	if floorf(was / .3) != floorf(m.h / .3): Sfx.at("step", Vector3(p.x, p.y + .4, p.z), .22, randf_range(1.25, 1.45))
	var at := Vector3(l.at.x + l.out.x * .36, l.at.y + m.h, l.at.z + l.out.y * .36); var k := smoothstep(0, .45, m.t); var P: Vector3 = at if k >= 1 else (m.from as Vector3).lerp(at, k) + Vector3(0, sin(PI * k) * (1.15 if m.down else .0), 0); p.x = P.x; p.y = P.y; p.z = P.z; p.yaw = lerp_angle(m.yaw, atan2(-l.out.x, -l.out.y), k); p.speed = 0
	var side := Vector2(-l.out.y, l.out.x); var hs := []; var ft := []
	for q in 2:
		var s := -1.0 if q == 0 else 1.0; var u: float = (m.h + q * .3) / .6; var n := floorf(u); var w := smoothstep(.55, 1.0, u - n); var hy: float = (n + w) * .6 - q * .3 + 1.50; var u2: float = (m.h + (1 - q) * .3) / .6; var n2 := floorf(u2); var w2 := smoothstep(.55, 1.0, u2 - n2); var fy: float = (n2 + w2) * .6 - (1 - q) * .3 + .10
		hs.append(_world(p, Vector3(l.at.x + side.x * s * -.17 + l.out.x * sin(w * PI) * .07, l.at.y + hy, l.at.z + side.y * s * -.17 + l.out.y * sin(w * PI) * .07))); ft.append(Vector3(s * .11, maxf(fy - m.h, -.05) + .05, .20 - sin(w2 * PI) * .08))
	p.act = {lean = .02, drop = .06, w = k, r = hs[0], l = hs[1], pr = Vector3(-.8, -.7, -.3), pl = Vector3(.8, -.7, -.3), fist = .85, look = Vector2(0, .35 if m.v > .1 else -.35 if m.v < -.1 else .05), feet = ft, toe = .05}
	if m.h >= top and want > 0: stop(p); begin(p, {k = "climb", a = Vector2(p.x, p.z), b = l.top, yb = l.y1, e = Vector2(l.at.x, l.at.z) - Vector2(l.out.x, l.out.y) * .22, i = -Vector2(l.out.x, l.out.y), top = l.y1 + l.par, th = .3})
	elif m.h <= 0 and m.v < 0: stop(p); p.y = l.at.y; p.air = true

# ---------- 물 ----------
func _swim(p: People.Person, m: Dictionary, dt: float) -> void:
	var mine: bool = p == game.me; var d := Vector2.ZERO; var top := 0.0; var up := 0.0
	if mine:
		var s: Vector2 = game.hud.stick; var l := minf(s.length(), 1); var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); d = (f * -s.y + Vector2(-f.y, f.x) * s.x).normalized(); if l > .12: top = lerpf(.7, 1.7, l) if not game.hud.sprint else 2.6
		up = float(game.hud.up) - float(game.hud.guard)
		if game.jump_t > 0:
			game.jump_t = 0; var q := dock(p, d if top > 0 else Vector2(sin(p.yaw), cos(p.yaw)))
			if q: begin(p, q); return
	else: var to := Vector2(game.me.x - p.x, game.me.z - p.z) if game.stars > 0 else World.keep(p.x, p.z) - Vector2(p.x, p.z); d = to.normalized(); top = 2.0 if to.length() > 1.2 else 0.0
	var v: Vector2 = m.v; v = v.move_toward(d * top, (3.4 if top > 0 else 1.6) * dt); m.v = v; var sp := v.length(); var x0 := p.x; var z0 := p.z; p.x += v.x * dt; p.z += v.y * dt
	for h in City.hits(p.x, p.z, .36, p.y + 1.3): p.x += h[0] * h[2]; p.z += h[1] * h[2]
	p.x = clampf(p.x, World.X0 + 22, World.X0 + World.SPAN - 22); p.z = clampf(p.z, World.Z0 + 22, World.Z0 + World.SPAN - 22); var bed := City.ground(p.x, p.z, p.y)
	if sp > .15: p.yaw = lerp_angle(p.yaw, atan2(v.x, v.y), minf(1, 4.5 * dt))
	if mine and under_(p): game.relics.bump(p)
	# 위아래: 뛰어든 힘으로 잠겼다가 떠오른다
	if m.dip > .02: m.vy = -m.dip * 2.2; m.dip = maxf(0, m.dip - dt * 3.5)
	else: m.vy = lerpf(m.vy, up * 1.7 if p.y < FLOAT - .02 or up < 0 else 0.0, minf(1, 4 * dt)); if mine and up == 0 and p.y > FLOAT - 1.1 or not mine: m.vy = lerpf(m.vy, 1.1, minf(1, 3 * dt))
	p.y = clampf(p.y + m.vy * dt, minf(bed + .15, FLOAT), FLOAT); var under := p.y < FLOAT - .35
	if bed > World.SEA - 1.08 and not under: stop(p); p.y = bed; if mine: game.mv = v
	if p.mo.is_empty(): return
	var was: float = m.ph; m.ph += dt * (.62 + sp * .52) if sp > .25 else dt * .55; m.w = lerpf(m.w, clampf(sp / 1.0, 0, 1) if not under else maxf(.75, clampf(sp, 0, 1)), minf(1, 3.0 * dt))
	if not under and sp > .6 and floorf(was * 2) != floorf(m.ph * 2): Sfx.at("splash", Vector3(p.x, World.SEA, p.z), .07 + sp * .03, randf_range(1.5, 1.9)); var s := 1.0 if int(m.ph * 2) % 2 else -1.0; var f := Vector2(sin(p.yaw), cos(p.yaw)); _spray(p.x + f.x * .7 + f.y * s * .25, p.z + f.y * .7 - f.x * s * .25, .22)
	if not under and sp <= .6 and floorf(was * 2) != floorf(m.ph * 2) and game.relics: game.relics.ring(p.x, p.z, .22)
	_stroke(p, m, under, sp); p.speed = 0
	if mine:
		if p.y + 1.55 < World.SEA - .15: air = maxf(0, air - dt / game.relics.lung())
		else: air = minf(1, air + dt / 3.5)
		_gasp -= dt
		if air <= 0 and _gasp <= 0: _gasp = .7; game.harm(8)

## 헤엄치는 몸: 서서 떠 있기 ↔ 자유형 ↔ 물속 개구리헤엄
func _stroke(p: People.Person, m: Dictionary, under: bool, sp: float) -> void:
	var w := smoothstep(0, 1, m.w); var ph: float = m.ph * TAU; var a := 1.43 * w - (clampf(m.vy * .28, -.5, .6) if under else 0.0) * w; var bob := sin(ph) * .035 * (1 - w); var T := Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, (1.31 if not under else .7) * w + bob, -.85 * w)); var act := {T = T, fist = .12, toe = .1, w = 1.0}
	if under:
		var c := .5 + .5 * sin(ph); var o := c * c; act.lean = -.05
		act.r = Vector3(-lerpf(.14, .62, o), lerpf(1.98, 1.20, o), lerpf(.12, .10, o)); act.l = act.r * Vector3(-1, 1, 1); act.pr = Vector3(-1, -.1, .1); act.pl = Vector3(1, -.1, .1); var kk := .5 + .5 * sin(ph + 2.2); act.feet = [Vector3(-.12 - .24 * kk * kk, .10 + .30 * kk, -.05), Vector3(.12 + .24 * kk * kk, .10 + .30 * kk, -.05)]; act.look = Vector2(0, .55 * w)
		var sh: float = sin(game.relics.shark.push_t / .45 * PI) if p == game.me and game.relics else 0.0; if sh > .01: act.r = (act.r as Vector3).lerp(Vector3(-.13, 2.0, .16), sh); act.l = (act.l as Vector3).lerp(Vector3(.13, 2.0, .16), sh)
	else:
		act.roll = 0.0; act.twist = sin(ph) * .42 * w; act.hip = sin(ph) * .16 * w; act.look = Vector2(0, lerpf(.05, .72, w)); var hs := []
		for q in 2:
			var s := -1.0 if q == 0 else 1.0; var u := ph + PI * q; var crawl := Vector3(s * (.20 + .10 * maxf(0, -sin(u))), 1.36 + .60 * cos(u), .46 * sin(u) if sin(u) > 0 else .30 * sin(u)); var tread := Vector3(s * (.46 + .14 * sin(ph * 1.6)), 1.12 + .05 * sin(ph * 1.6 + 1), .30 + .10 * cos(ph * 1.6)); hs.append(tread.lerp(crawl, w))
		act.r = hs[0]; act.l = hs[1]; act.pr = Vector3(-.9, .1 + w * .3, -.5 * w - .2); act.pl = Vector3(.9, .1 + w * .3, -.5 * w - .2); var ks := []
		for q in 2: var s := -1.0 if q == 0 else 1.0; var u := ph * 3 + PI * q; ks.append(Vector3(s * (.13 + .05 * cos(ph * 2 + q * PI) * (1 - w)), lerpf(.20 + .12 * sin(ph * 2 + q * PI), .13, w), lerpf(.10 * cos(ph * 2 + q * PI), .15 * sin(u) - .03, w)))
		act.feet = ks
	p.act = act

func _float(p: People.Person, m: Dictionary, dt: float) -> void:
	p.y = lerpf(p.y, FLOAT, minf(1, 2 * dt)); p.speed = 0; p.fall = 0; p.air = false; if p.kind != "player" and m.t > 8: p.gone = true
	if p == game.me and game.state == "play" and p.down <= 0 : enter_water(p)

## 부두나 갑판, 낮은 둑을 잡고 물에서 올라온다
func dock(p: People.Person, d: Vector2) -> Dictionary:
	if p.y < FLOAT - .5 or not World.on_way(p.x, p.z, World.SEA + 1.0, 2.0).is_empty(): return {}
	for q: float in [.4, .7, 1.0, 1.4, 1.8]:
		var v := Vector2(p.x, p.z) + d * q; var w := World.on_way(v.x, v.y, World.SEA + 1.0, 2.0); var h: float = w.y if w else -99.0
		if h < World.SEA: var k := City.stand(v.x, v.y, World.SEA + 2.0); if k and minf(k.hx, k.hz) > .5: h = k.h
		if h > World.SEA + .1:
			var b := v + d * .95
			if City.hits(b.x, b.y, .28, h + .5).is_empty(): return {k = "climb", a = Vector2(p.x, p.z), b = b, yb = h, e = v, i = d, top = h, th = 2.0}
	return {}

# ---------- 경찰 ----------
## 쫓는 경찰이 막혔을 때 넘고, 오르고, 헤엄친다. 다른 곳으로 돌아가야 하면 그 자리를 돌려준다
func chase(p: People.Person, tx: float, tz: float) -> Vector2:
	var me: People.Person = game.me; var to := Vector2(tx, tz); if p.inside: return to
	if absf(me.y - p.y) > 3.0 and p.seed < .55 and not game.car: # 옥상으로 달아나면 몇 명은 같은 사다리를 탄다
		var hi := me.y > p.y; var k: City.Col = City.stand(me.x, me.z, me.y) if hi else City.stand(p.x, p.z, p.y)
		if k: for l in City.ladders:
			if absf(l.y1 - k.h) > .3 or Vector2(l.at.x - k.cx, l.at.z - k.cz).length() > k.hx + k.hz + 1: continue
			var f: Vector2 = Vector2(l.at.x, l.at.z) + Vector2(l.out.x, l.out.y) * .6 if hi else l.top
			if Vector2(p.x, p.z).distance_to(f) < 1.6 and not game.people.list.any(func(o): return o != p and o.mo.get("k", "") == "ladder" and o.mo.l == l and absf(o.y - p.y) < 2.4): mount(p, l, not hi)
			return f
	return to
## 걷다가 막혔다: d로 가려 했지만 거의 못 갔다
func stuck(p: People.Person, d: Vector2, dt: float) -> void:
	p.jam += dt; if p.jam < .25 or p.seed > .8: return
	p.jam = 0; var q := probe(p, d, .8); if q and not (q.top - q.yb > 4.0): begin(p, q)

# ---------- 물속 화면 ----------
func tick(dt: float) -> void:
	var me: People.Person = game.me; var c: Vector3 = game.cam.global_position; var e: bool = c.y < World.SEA - .05 and swims(me)
	if not swims(me): air = minf(1, air + dt / 3.5)
	if e: _roof.set_instance_transform(0, Transform3D(Basis(), Vector3(c.x, World.SEA, c.z)))
	if e != eye: eye = e; game.relics.bed.murk(e); _tint.visible = e; _roof.visible_instance_count = int(e); Sfx.under = e; game._set_env()
	_see_t -= dt
	if _see_t <= 0 and me.mo.is_empty() and me.speed > .5 and not me.inside and not game.car:
		_see_t = .15; _see = probe(me, Vector2(sin(me.yaw), cos(me.yaw)), 1.0)
		if _see and _see.k != "edge" and _see.top - me.y > .9: hint("leap", "달리면서 점프를 누르면 옆 옥상으로 건너뛰어요") if _see.k == "leap" else hint("climb", "점프를 누르면 넘거나 기어올라요")
	elif not me.mo.is_empty() or me.speed <= .5: _see = {}
