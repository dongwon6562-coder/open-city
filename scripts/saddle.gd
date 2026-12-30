class_name Saddle
extends Node3D
## 말 타기: 올라타서 걷고, 빠르게 걷고, 달리고, 울타리를 뛰어넘고, 내린다. 탄 적이 있는 말은 부르면 온다
## 안장과 굴레 그물은 tools/animals/tack.gd, 말의 다리는 animal.gdshader, 탄 사람의 자세는 pose()

const UP := 1.15; const OFF := .85 ## 올라타고 내리는 시간
const TOP := [1.7, 4.4, 9.2, 13.0] ## 걷기, 빠른 걸음, 달리기, 힘껏 달리기 (m/s)
const SEAT := 1.63 ## 앉았을 때 엉덩이 관절의 높이
const FEET := [[.25, .42], [.75, .56], [.0, .0], [.5, .12]] ## 발마다 땅에 닿는 순간 [걷기, 달리기]
var game; var on: Animals.Beast = null; var mine: Animals.Beast = null ## 지금 탄 말, 마지막으로 탄 말
var t := 1.0; var out := false; var side := 1.0; var vy := 0.0; var air := false; var told := false; var jumps := 0
var _tack: MeshInstance3D; var _head: MeshInstance3D; var _rein := ImmediateMesh.new(); var _ph := 0.0; var _lean := 0.0; var _bank := 0.0; var _from := 0.0; var _call := 0.0; var _puff := 0.0; var _leap := 0.0 ## 뛰어넘는 동안 지키는 속도

func setup(g) -> void:
	game = g; var m := Geo.mat({roughness = .62, metallic_specular = .4, vertex_color_is_srgb = true})
	_tack = MeshInstance3D.new(); _tack.mesh = load("res://assets/animals/saddle.res"); _head = MeshInstance3D.new(); _head.mesh = load("res://assets/animals/bridle.res")
	for q in [_tack, _head]: q.material_override = m; q.visible = false; add_child(q)
	var r := MeshInstance3D.new(); r.mesh = _rein; r.material_override = Geo.mat({albedo_color = Color("#2c1a0d"), roughness = .7, cull_mode = 2}); r.custom_aabb = AABB(Vector3(-6500, -100, -6500), Vector3(13000, 700, 13000)); add_child(r)

# ---------- 타고 내리기 ----------
func label() -> String:
	if on or game.state != "play" or game.car or game.me.inside or game.me.down > 0: return ""
	var b := near(); if b != null: return "타기"
	return "말 부르기" if mine != null and not mine.dead and not mine.gone and mine.d > 7 and mine.d < 160 and _call <= 0 else ""
func near() -> Animals.Beast: ## 목장 말과 내 말은 바로, 들말은 쓰다듬어 준 다음에 탈 수 있다
	if game.me.speed > 6.6 or game.me.air: return null
	var best: Animals.Beast = null; var bd := 2.3
	for b in game.animals.list:
		if b.k == Animals.HORSE and b.d < bd and not b.dead and b.down <= 0 and absf(b.y - game.me.y) < 1.2 and (b == mine or b.pal > 0 or b.herd.get("pen", false) and b.st != "run"): bd = b.d; best = b
	return best
func use() -> void:
	var b := near()
	if b != null: mount(b)
	elif mine != null: _call = 4.0; mine.st = "heel"; mine.t = 60.0; mine.graze = 0; Sfx.at("neigh", Vector3(mine.x, mine.y + 1.7, mine.z), .8, randf_range(.95, 1.05), 16); game.hud.toast("말이 달려오고 있어요")
func mount(b: Animals.Beast) -> void:
	var me: People.Person = game.me; if mine != b: _free(mine)
	on = b; mine = b; b.herd.get("l", []).erase(b); b.herd = {}; b.own = null; b.st = "ridden"; b.sp = 0; b.pal = 1e6; t = 0; out = false; air = false; vy = 0; _ph = b.ph
	var v := Vector2(me.x - b.x, me.z - b.z); side = 1.0 if v.x * cos(b.yaw) - v.y * sin(b.yaw) > 0 else -1.0 # 서 있던 쪽에서 오른다
	me.speed = 0; game.mv = Vector2.ZERO; game.board = null; me.at = 0; me.via = {}; me.wave = false; game.fight.lock = null; _from = Vector2(me.x, me.z).distance_to(_stand(b, side)); game.cam_free = 0.0; Sfx.play("cloth", .7, .85); if randf() < .4: Sfx.at("neigh", Vector3(b.x, b.y + 1.7, b.z), .5, 1.05, 12)
	if not told: told = true; game.hud.toast("왼쪽 스틱으로 몰아요. 점프를 누르면 울타리를 뛰어넘어요")
func _free(b: Animals.Beast) -> void: # 놓아준 말은 그 자리 둘레에서 산다
	if b != null and not b.gone: b.herd = {c = Vector2(b.x, b.z), a = 0.0, w = 20.0, d = 20.0, l = [b], pen = false}; game.animals.herds[Vector2i(b.x, b.z) + Vector2i(90000, 0)] = b.herd; b.pal = minf(b.pal, 60.0)
func _stand(b: Animals.Beast, s: float) -> Vector2: return Vector2(b.x + cos(b.yaw) * .78 * s * b.size, b.z - sin(b.yaw) * .78 * s * b.size)
func toggle() -> void: ## 내리기. 달리는 중에는 뛰어내린다
	if on == null or t < 1 or air: return
	if on.sp > 6.0: var v := on.sp; drop(v * .45, false); return
	for s: float in [1.0, -1.0]:
		var v := _stand(on, s); if City.hits(v.x, v.y, .3, on.y + .5).size() or absf(City.ground(v.x, v.y, on.y + .3) - on.y) > .9: continue
		side = s; t = 0; out = true; on.sp = 0; Sfx.play("cloth", .6, .9); return
	game.hud.toast("여기는 좁아서 내릴 수 없어요")
func _end() -> void: # 땅에 섰다
	var me: People.Person = game.me; var b := on; var v := _stand(b, side); on = null; me.ride = {}; _place(v, b); me.y = City.ground(me.x, me.z, b.y + .3); me.yaw = b.yaw - PI / 2 * side; me.yaw0 = me.yaw; me.sv = 0; b.st = "wait"; b.t = 9e9; b.pal = 1e6; game.px = me.x; game.pz = me.z; Sfx.play("step", .5)
## 떨어진다. hurt가 참이면 다친다
func drop(v: float, hurt := true) -> void:
	if on == null: return
	var b := on; var me: People.Person = game.me; var f := Vector2(sin(b.yaw), cos(b.yaw)); clear(); _place(Vector2(b.x + cos(b.yaw) * .5, b.z - sin(b.yaw) * .5), b); me.y = b.y + .6; me.yaw = b.yaw; game.mv = Vector2.ZERO; game.px = me.x; game.pz = me.z
	if me.down <= 0: game.people.knock(me, f.x * v, f.y * v, .9); me.down = clampf(1.2 + v * .1, 1.3, 2.8)
	game.shake = maxf(game.shake, .5); Sfx.at("fall", Vector3(me.x, me.y, me.z), .8)
	if hurt: game.harm(clampf(v * 1.4, 3, 25)); if game.state == "down": me.down = 99
	if not b.dead: b.st = "wait"; b.t = 9e9; game.animals._run(b, me.x, me.z)
func _place(v: Vector2, b: Animals.Beast) -> void: # 벽 속에 떨어지지 않게
	for _i in 3: for q in City.hits(v.x, v.y, .32, b.y + .5): v += Vector2(q[0], q[1]) * q[2]
	if City.hits(v.x, v.y, .3, b.y + .5).size() or City.solid_at(v.x, v.y, b.y + .9, false): v = Vector2(b.x, b.z)
	game.me.x = v.x; game.me.z = v.y
func clear() -> void: ## 상태만 비운다 (다시 태어날 때, 쓰러질 때)
	if on == null: return
	if not on.dead: on.st = "wait"; on.t = 9e9
	on.sp = 0; on = null; t = 1; air = false; game.me.ride = {}

# ---------- 몰기 ----------
func jump() -> void:
	if on == null or t < 1 or air: return
	_leap = maxf(on.sp, 4.6); vy = 6.4; air = true; jumps += 1; Sfx.at("hoof", Vector3(on.x, on.y, on.z), .9, .8, 6); Sfx.play("cloth", .5)
func tick(dt: float) -> void: ## 매 순간. 탄 동안에는 사람 대신 말이 움직인다
	_call -= dt; if mine != null and mine.gone: mine = null
	if on == null: return
	var b := on; var me: People.Person = game.me
	if b.dead or b.down > 0: drop(maxf(b.sp, 2.0)); return
	if me.down > 0 or game.state == "down": var hit_: bool = game.state != "down"; clear(); if hit_: b.st = "wait"; game.animals._run(b, me.x, me.z)
	if on == null: return
	if t < 1:
		t = minf(1, t + dt / (OFF if out else UP)); if t >= 1 and out: _end(); return
	var s: Vector2 = game.hud.stick if game.state == "play" and t >= 1 else Vector2.ZERO; var l := minf(s.length(), 1); var want := 0.0; var y := b.yaw
	if l > .12:
		var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var d := f * -s.y + Vector2(-f.y, f.x) * s.x; y = atan2(d.x, d.y); var u := (l - .12) / .88
		want = TOP[0] if u < .35 else lerpf(TOP[1] * .8, TOP[1], (u - .35) / .25) if u < .6 else lerpf(TOP[1], TOP[2], (u - .6) / .3) if u < .9 else TOP[2]; if game.hud.sprint: want = TOP[3]
	var da := angle_difference(b.yaw, y); if absf(da) > 1.0: want = minf(want, lerpf(4.0, 1.2, clampf(absf(da) - 1.0, 0, 1))) # 크게 돌 때는 속도를 줄인다
	if World.land(b.x, b.z) < .15 and b.y < .4: want = minf(want, 1.6) # 얕은 물
	if not air:
		var rate := lerpf(2.7, 1.45, clampf(b.sp / TOP[3], 0, 1)); var tw := clampf(da * 3.2, -rate, rate); if l <= .12: tw = 0.0
		b.yaw = wrapf(b.yaw + tw * dt, -PI, PI); _bank = lerpf(_bank, clampf(-tw * b.sp * .013, -.16, .16), minf(1, dt * 5)); b.sp = move_toward(b.sp, want, dt * (5.2 if want > b.sp else 8.5 if l > .12 else 7.0))
	else:
		vy -= 14 * dt; b.y += vy * dt; b.sp = move_toward(b.sp, _leap, dt * 30)
	_move(b, dt); if on == null: return
	var gy := City.ground(b.x, b.z, b.y + .4)
	if air and vy < 0 and b.y <= gy:
		air = false; b.y = gy; var hard := -vy; vy = 0; game.shake = maxf(game.shake, .12); for q in 2: Sfx.at("hoof", Vector3(b.x, gy, b.z), .9, .75 + q * .1, 6)
		if hard > 11: game.animals.hit(b, (hard - 11) * 25, b.x, b.z); drop(5.0)
	elif not air and gy < b.y - .75: air = true; vy = 0; _leap = b.sp # 둑에서 뛰어내린다
	if on == null: return
	me.x = b.x; me.z = b.z; me.y = b.y; me.yaw = b.yaw; me.speed = 0; me.air = false; _lean = lerpf(_lean, clampf(b.sp / TOP[3], 0, 1), minf(1, dt * 4)); _steps(b, dt); _trample(b)
func _move(b: Animals.Beast, dt: float) -> void:
	var f := Vector2(sin(b.yaw), cos(b.yaw)); var x0 := b.x; var z0 := b.z; b.x += f.x * b.sp * dt; b.z += f.y * b.sp * dt; var hit_ := 0.0
	for o: float in [.72, -.55, .08]: # 가슴, 엉덩이, 배
		for q in City.hits(b.x + f.x * o * b.size, b.z + f.y * o * b.size, .34, b.y + .45):
			b.x += q[0] * q[2]; b.z += q[1] * q[2]; if o > 0: hit_ = maxf(hit_, -(q[0] * f.x + q[1] * f.y))
	if City.solid_at(b.x, b.z, b.y + .9, false) and not City.solid_at(x0, z0, b.y + .9, false): b.x = x0; b.z = z0; b.sp = minf(b.sp, 1.0) # 두 벽 사이에 끼어 밀려 들어갈 때
	var p := Vector2(b.x, b.z) + f * .8
	if City.ground(p.x, p.y, b.y + .4) < -.35 or absf(p.x) > World.SPAN / 2 - 26 or absf(p.y) > World.SPAN / 2 - 26: # 깊은 물 앞에서 멈춘다
		b.x = x0; b.z = z0; b.sp = minf(b.sp, .8) if b.sp < 7 else b.sp * .5; return
	for c: Cars.Car in game.cars.list: # 서 있는 차는 벽과 같다. 달려오는 차는 animals가 본다
		if absf(c.x - b.x) > 6 or absf(c.z - b.z) > 6 or absf(c.y - b.y) > 1.6: continue
		var cf: Vector2 = c.fwd()
		for o: float in [.8, -.6]:
			var v := Vector2(b.x + f.x * o - c.x, b.z + f.y * o - c.z); var a := v.dot(cf); var s := v.x * cf.y - v.y * cf.x; var L: float = c.spec.L / 2 + .32 - absf(a); var W: float = c.spec.W / 2 + .32 - absf(s); if L <= 0 or W <= 0: continue
			var n := cf * signf(a) if L < W else Vector2(cf.y, -cf.x) * signf(s); if Vector2(c.vx, c.vz).dot(n) > 2.5: break
			b.x += n.x * minf(L, W); b.z += n.y * minf(L, W); if o > 0: hit_ = maxf(hit_, -n.dot(f))
	if hit_ > .55: # 부딪히면 선다. 힘껏 달리다 정면으로 들이받으면 떨어진다
		var v := b.sp; b.sp = minf(b.sp, 1.0)
		if v > 8.5 and hit_ > .8 and not air: Sfx.at("neigh", Vector3(b.x, b.y + 1.7, b.z), .8, 1.1, 14); drop(v * .5)
	elif hit_ > .1: b.sp = move_toward(b.sp, 0, dt * 14 * hit_)
func _steps(b: Animals.Beast, dt: float) -> void: # 발이 땅에 닿을 때마다 발굽 소리와 흙먼지
	var run := smoothstep(.42, .62, b.amp); var hard := World.paved(b.x, b.z) or b.y > World.land(b.x, b.z) + .4; var d := fposmod(b.ph - _ph, 1.0); _ph = b.ph; _puff -= dt
	if air or b.sp < .3 or d <= 0 or d > .5: return
	for q in 4:
		var k := fposmod(b.ph + lerpf(FEET[q][0], FEET[q][1], run), 1.0)
		if k < d:
			Sfx.at("hoof", Vector3(b.x, b.y, b.z), clampf(.16 + b.sp * .045, .2, .7) * (1.0 if hard else .75), randf_range(.95, 1.08) * (1.18 if hard else .8), 5)
			if not hard and b.sp > 6 and _puff <= 0 and game.weather.wet < .3: _puff = .09; var f := Vector2(sin(b.yaw), cos(b.yaw)); game.puff(Vector3(b.x - f.x * .5 + randf_range(-.2, .2), b.y + .1, b.z - f.y * .5), Vector3(-f.x * 1.2, .5, -f.y * 1.2), .8, .35, .9, Color(.50, .42, .31, .30))
func _trample(b: Animals.Beast) -> void: # 달리는 말에 치인 사람
	if b.sp < 4.5: return
	var f := Vector2(sin(b.yaw), cos(b.yaw))
	for p: People.Person in game.people.list:
		if p == game.me or p.inside or p.hidden or p.down > 0 or absf(p.y - b.y) > 1.4: continue
		var v := Vector2(p.x - b.x, p.z - b.z); if v.length_squared() > 2.2 or absf(v.x * f.y - v.y * f.x) > .62 or v.dot(f) < -.6: continue
		game.people.knock(p, f.x * b.sp, f.y * b.sp, .7); p.down = 3.0; b.sp *= .75; Sfx.voice("yell", p.fem, Vector3(p.x, p.y + 1.5, p.z), .8); Sfx.at("fall", Vector3(p.x, p.y + .5, p.z)); game.people.scare(p.x, p.z, 10); game.crime(1.0, "fight")

# ---------- 그리기 ----------
## 말의 몸이 놓인 자리. 셰이더가 흔드는 만큼을 함께 더한다
static func body(b: Animals.Beast, bank := 0.0) -> Transform3D:
	var A := b.amp; var run := smoothstep(.42, .62, A); var u := b.ph * TAU; var h := (absf(sin(u)) * .02 + run * sin(u + 1.0) * .05) * float(Animals.SPEC[b.k][8]) * smoothstep(.05, .5, A)
	return Transform3D((Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, -b.tilt) * Basis(Vector3.BACK, bank)).scaled_local(Vector3.ONE * b.size), Vector3(b.x, b.y, b.z)) * Transform3D(Basis(), Vector3(0, h, 0))
static func _turn(c: Vector2, a: float) -> Transform3D: # animal.gdshader의 turn()과 같은 회전
	var o := Vector3(0, c.x, c.y); return Transform3D(Basis(Vector3.RIGHT, -a), o) * Transform3D(Basis(), -o)
## 굽힌 목과 머리: 셰이더와 같은 셈 (t는 셰이더의 시간)
static func skull(b: Animals.Beast, piv: PackedVector2Array) -> Transform3D:
	var A := b.amp; var run := smoothstep(.42, .62, A); var tm := fmod(Time.get_ticks_msec() * .001, 3600.0) * (.6 + b.col.a) + fposmod(b.pat, 1.0) * 40.0; var g := b.graze; var S: Array = Animals.SPEC[b.k]
	var nod := sin(b.ph * TAU * 2) * .05 * smoothstep(.05, .3, A) + sin(tm * .7) * .03 + g * sin(tm * 5.0) * .02; return _turn(piv[6], -(g * float(S[6]) + nod - run * .18)) * _turn(piv[7], -(g * float(S[7]) + nod))
## 탄 사람의 자리와 손발. people.draw가 읽는다
func pose() -> void:
	_rein.clear_surfaces(); var b := on if on != null else mine; var show_: bool = b != null and not b.gone and not b.dead and not game.me.inside and b.d < 90; _tack.visible = show_; _head.visible = show_ and b.d < 40; if not show_: return
	var T := body(b, _bank if on else 0.0); _tack.transform = T; var piv: PackedVector2Array = game.animals.piv[b.k]; var K := T * skull(b, piv); _head.transform = K
	var hands := [T * Vector3(.05, 1.80, .30), T * Vector3(-.05, 1.80, .30)]
	if on:
		var run := smoothstep(.42, .62, b.amp); var u := b.ph * TAU; var up := .06 * _lean * run if not air else .12; var post := absf(sin(u)) * .05 * smoothstep(3.0, 4.5, b.sp) * (1 - run); var lean := .03 + .34 * _lean * run + (.25 if air else 0.0) + .03 * sin(u + .6) * run; var z := b.size
		var hz := .30 + .10 * _lean; var hy := 1.76 + .02 * sin(u * 2) * smoothstep(0, .3, b.amp); var q := {horse = true, lean = lean, seat = [0.0, (SEAT + up + post) * z, (-.07 + up * .5) * z], foot = [.375 * z, .74 * z, .10 * z], hand = [.055, hy * z, hz * z]}
		var R := Transform3D(T.basis.orthonormalized(), T.origin)
		if t < 1: _climb(q, R, z)
		game.me.ride = {T = R * q.get("at", Transform3D()), F = Transform3D(), q = q}
		if t >= 1: for s in 2: hands[s] = R * Vector3((.055 if s == 0 else -.055) * z, (hy - .02) * z, (hz + .02) * z)
	_reins(K, hands)
## 올라타기: 등자에 발을 걸고, 몸을 띄워, 반대쪽 다리를 엉덩이 위로 넘긴다. 내릴 때는 거꾸로
func _climb(q: Dictionary, R: Transform3D, z: float) -> void:
	var k := 1 - t if out else t; var s := side; var step_ := smoothstep(.02, .24, k); var rise := smoothstep(.22, .62, k); var swing := smoothstep(.45, .88, k); var sit := smoothstep(.72, 1.0, k); var turn := smoothstep(.40, .92, k)
	var gap := .78 + (maxf(0, _from - .1) * (1 - smoothstep(0, .2, k)) if not out else 0.0); var hip := Vector3(s * lerpf(gap, lerpf(.36, 0, swing), rise) * z, lerpf(.97, lerpf(1.76, SEAT, sit), rise) * z, lerpf(.02, -.07, k) * z); var yaw := lerpf(-PI / 2 * s, 0, turn); var at := Transform3D(Basis(Vector3.UP, yaw), Vector3(hip.x, 0, hip.z)); q.at = at; var inv := at.affine_inverse(); q.seat = [0.0, hip.y, 0.0]; q.lean = lerpf(.12, q.lean, sit) + sin(rise * PI) * .35
	var iron := Vector3(s * .375, .74, .10) * z; var far := Vector3(-s * .375, .74, .10) * z; var a := Vector3(s * (gap + .02), .02, .16).lerp(iron / z, step_) * z + Vector3(0, sin(step_ * PI) * .10, 0)
	var over := Vector3(s * (gap - .02), 0, -.12) * z; var hi := Vector3(s * .12, 1.86, -.50) * z; var c := over.lerp(hi, smoothstep(.0, .55, swing)) if swing < .55 else hi.lerp(far, smoothstep(.55, 1.0, swing)); if swing <= 0: c = over + Vector3(0, rise * .55, 0)
	else: c.y = maxf(c.y, over.y + rise * .55)
	q.feet = [inv * c, inv * a] if s > 0 else [inv * a, inv * c]
	var horn := Vector3(0, 1.80, .17) * z; var back := Vector3(s * .12, 1.72, -.20) * z; var rein := [Vector3(.055, 1.76, .30) * z, Vector3(-.055, 1.76, .30) * z]; var g := smoothstep(.0, .18, k)
	var lo := Vector3(s * gap, .85, .1) * z; var h0 := lo.lerp(horn.lerp(rein[0 if s > 0 else 1], sit), g); var h1 := lo.lerp(back.lerp(rein[1 if s > 0 else 0], smoothstep(.5, .85, k)), g); q.hands = [inv * h1, inv * h0] if s > 0 else [inv * h0, inv * h1]
func _reins(K: Transform3D, hands: Array) -> void:
	if game.animals.cam_far(hands[0]) > 30: return
	_rein.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 2:
		var a := K * Vector3(.060 if s == 0 else -.060, 1.655, 1.40); var b: Vector3 = hands[s]; var side_ := K.basis.x.normalized() * .012; var up := Vector3.UP * .009; var pr := a; var sag := .10 if on and t >= 1 else .16
		for i in range(1, 11):
			var k := i / 10.0; var n := a.lerp(b, k) - Vector3.UP * sag * sin(k * PI) + side_ * (4.0 if s == 0 else -4.0) * sin(k * PI)
			for w in [pr - up, n - up, n + up, pr - up, n + up, pr + up]: _rein.surface_set_normal(Vector3.UP); _rein.surface_add_vertex(w)
			pr = n
	_rein.surface_end()
