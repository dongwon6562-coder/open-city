class_name Shark
extends Node3D
## 깊은 바다의 상어 한 마리. 오래 헤엄치면 드물게 나타나 둘레를 돌다가 달려든다. 달려들 때 밀쳐내거나, 뭍이나 배로 올라가거나, 옆으로 비키면 피한다

const LONG := 3.3; const DEEP := 5.0; const BITE := 26.0 ## 몸길이(m), 나타나는 깊이, 한 번 물렸을 때 다치는 정도
var game; var st := ""; var p := Vector3.ZERO; var v := Vector3.ZERO ## st: 없음 "", 돌기 "ring", 달려들기 "rush", 떠나기 "flee"
var cool := 45.0; var swum := 0.0; var bites := 0; var shoved := 0; var push_t := 0.0; var _t := 0.0; var _a := 0.0; var _s := 1.0; var _ph := 0.0; var _mm: MultiMesh; var _hit := false; var _roll := 0.0

func setup(g) -> void:
	game = g; _mm = MultiMesh.new(); _mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_custom_data = true; _mm.mesh = body(); _mm.instance_count = 1; _mm.visible_instance_count = 0; _mm.custom_aabb = AABB(Vector3(-6000, -60, -6000), Vector3(12000, 120, 12000))
	if Geo.made != null: Geo.made.append([_mm.mesh, false, false])
	var i := MultiMeshInstance3D.new(); i.multimesh = _mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)

## 길이가 1인 몸(머리가 +z): 뾰족한 주둥이, 아가미 다섯 줄, 세모난 등지느러미, 넓은 가슴지느러미, 초승달 꼬리
static func body() -> Mesh:
	const H := [[0, .004], [.03, .022], [.08, .042], [.16, .066], [.28, .086], [.42, .090], [.58, .070], [.74, .038], [.86, .017], [.94, .013], [1, .012]]
	var g := Geo.new(); var N := 92; var S := 28; var back := Color("#4a5a66"); var belly := Color("#d9dcd8")
	for r in N + 1:
		var t := r * .005 if r < 58 else lerpf(.29, 1.0, (r - 58) / 34.0); var h := Fish._at(H, t); var w := h * lerpf(1.02, .72, smoothstep(.2, .8, t)); if t > .84: w = h * lerpf(.72, 1.5, smoothstep(.84, .92, t)) # 꼬리 앞은 옆으로 납작하다
		var up := (Fish._at(H, minf(t + .01, 1)) - Fish._at(H, maxf(t - .01, 0))) / .02 * -1.0
		for q in S:
			var a := q * TAU / S; var s := sin(a); var c := cos(a); var e := smoothstep(-.30, -.12, s + .05 * sin(t * 60.0)); var col := belly.lerp(back.lerp(back.darkened(.35), smoothstep(.2, 1.0, s)), e)
			for k in 5: if absf(t - (.200 + k * .020)) < .0026 and absf(s - .05) < .5: col = col.darkened(.5)
			if t > .05 and t < .125 and absf(s + .62) < .1: col = col.lerp(Color("#2a1f20"), .8) # 입
			g.p.append(Vector3(c * w, s * h * (1.0 if s > 0 else .86), .5 - t * .9)); g.n.append(Vector3(c / maxf(w, .003), s / maxf(h, .003), -up * 0.0).normalized() + Vector3(0, 0, -up * .6)); g.u.append(Vector2.ZERO); g.c.append(col); g.t.append_array([1.0, 0.0, 0.0, 1.0]); g.n[-1] = g.n[-1].normalized()
	for r in N: for q in S: var a := r * S + q; var b := r * S + (q + 1) % S; g.i.append_array([a, b, a + S, b, b + S, a + S])
	# 지느러미: 앞선과 뒷선 사이를 채우고 가운데가 조금 두껍다. o 밑동 앞, e 밑동 뒤, tip 끝, th 두께 방향
	var fin := func(o: Vector3, e: Vector3, tip: Vector3, sweep: Vector3, th: Vector3, c0: Color, c1: Color) -> void:
		var n := 7
		for sd: float in [1.0, -1.0]:
			var P: Array[Vector3] = []; var Q: Array[Vector3] = []; var M: Array[Vector3] = []
			for i in n + 1: var k := float(i) / n; P.append(o.lerp(tip, k) + sweep * sin(k * PI) * .5); Q.append(e.lerp(tip, k) + sweep * sin(k * PI)); M.append(P[i].lerp(Q[i], .35) + th * sd * (1.0 - k * .85))
			for i in n:
				var cl := (c0 if sd > 0 else c1).darkened(.10 * i / n)
				for T: Array in [[P[i], M[i], M[i + 1]], [P[i], M[i + 1], P[i + 1]], [M[i], Q[i], Q[i + 1]], [M[i], Q[i + 1], M[i + 1]]]:
					var nn: Vector3 = (T[1] - T[0]).cross(T[2] - T[0]); if nn.dot(th * sd) < 0: g.tri(T[0], T[1], T[2], cl)
					else: g.tri(T[0], T[2], T[1], cl)
	fin.call(Vector3(0, .080, .13), Vector3(0, .078, .01), Vector3(0, .205, -.03), Vector3(0, 0, .035), Vector3(.007, 0, 0), back, back)
	fin.call(Vector3(0, .030, -.21), Vector3(0, .022, -.24), Vector3(0, .046, -.265), Vector3(0, 0, .006), Vector3(.003, 0, 0), back, back)
	fin.call(Vector3(0, -.024, -.20), Vector3(0, -.018, -.23), Vector3(0, -.044, -.255), Vector3(0, 0, .006), Vector3(.003, 0, 0), belly, belly)
	for x: float in [1.0, -1.0]:
		fin.call(Vector3(.060 * x, -.040, .22), Vector3(.058 * x, -.045, .12), Vector3(.245 * x, -.105, .06), Vector3(0, 0, .035), Vector3(0, .008, 0), back, belly)
		fin.call(Vector3(.030 * x, -.045, -.10), Vector3(.022 * x, -.038, -.15), Vector3(.075 * x, -.078, -.17), Vector3(0, 0, .010), Vector3(0, .004, 0), back, belly)
		var c := Vector3(.0455 * x, .014, .405); g.ball(c, Vector3(.005, .0075, .0075), Color("#08090a"), 8)
	fin.call(Vector3(0, .012, -.375), Vector3(0, -.002, -.405), Vector3(0, .170, -.50), Vector3(0, 0, .030), Vector3(.006, 0, 0), back, back)
	fin.call(Vector3(0, -.012, -.375), Vector3(0, .002, -.405), Vector3(0, -.115, -.465), Vector3(0, 0, .022), Vector3(.006, 0, 0), back, back)
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/shoal.gdshader"); return g.mesh(m)

# ---------- 움직임 ----------
func mouth() -> Vector3: return p + v.normalized() * LONG * .42
func _me() -> Vector3: var q: People.Person = game.me; return Vector3(q.x, q.y + .75, q.z)
## 지금 밀쳐낼 수 있나: 달려드는 입이 코앞에 왔을 때
func can_push() -> bool: return st == "rush" and not _hit and mouth().distance_to(_me()) < 4.2
func push() -> void:
	if not can_push(): return
	_hit = true; push_t = .45; shoved += 1; game.shake = .5; Sfx.play("hit", .7, .6); Sfx.buzz(45, .8); game.relics.rec()["shark"] = int(game.relics.rec().get("shark", 0)) + 1
	var a := (p - _me()).normalized(); v = a * 6.0 + Vector3.UP; if shoved >= 2 or randf() < .45: _leave(); game.hud.toast("상어를 쫓아냈어요")
	else: _ring(); game.hud.toast("밀쳐냈어요! 아직 가지 않았어요")
func come() -> void:
	var c := _me(); var a := randf() * TAU
	for q in 12: # 깊은 쪽에서 온다
		var o := Vector2(c.x, c.z) + Vector2.from_angle(a + q * .52) * 24; if World.land(o.x, o.y) < World.SEA - DEEP + 1: a += q * .52; break
	p = c + Vector3(cos(a), 0, sin(a)) * 24; p.y = _lane(p, c.y); v = (c - p).normalized() * 2; bites = 0; shoved = 0; _s = 1.0 if randf() < .5 else -1.0; _ring(); _t += 3
	Sfx.play("thunder", .35, .5); Sfx.buzz(80, .5); game.hud.toast("상어가 다가와요! 뭍이나 배로 나가거나, 달려들 때 “밀쳐내기”를 눌러요"); game.hud._toast_t = 5.0
func _ring() -> void: st = "ring"; _t = randf_range(4.5, 8.0); var c := _me(); _a = atan2(p.z - c.z, p.x - c.x)
func _leave() -> void: st = "flee"; _t = 9.0; cool = randf_range(200, 320); swum = 0
## 헤엄칠 높이: 사람과 같은 깊이로, 바닥과 가라앉은 배 위로. 사람이 물 위에 있으면 등지느러미가 물 밖으로 나온다
func _lane(q: Vector3, y: float) -> float: var bed := World.land(q.x, q.z) + (4.6 if game.relics.near_wreck(q.x, q.z) and st != "rush" else .7); return clampf(y, minf(bed, World.SEA - .42), World.SEA - .42)
func tick(dt: float) -> void:
	push_t = maxf(0, push_t - dt); var me: People.Person = game.me; var wet: bool = game.moves.swims(me) and game.state == "play"
	if st == "":
		if not wet or World.land(me.x, me.z) > World.SEA - DEEP: return
		swum += dt; cool -= dt; _t -= dt; if swum > 25 and cool <= 0 and _t <= 0: _t = 5.0; if randf() < .16: come()
		return
	var c := _me(); var to := Vector3.ZERO; var top := 2.4; var turn := 1.6; _t -= dt; var d := p.distance_to(c)
	if st != "flee" and (not wet or World.land(me.x, me.z) > World.SEA - 2.0): _leave()
	match st:
		"ring":
			var r := lerpf(6.5, 10.0, clampf(_t / 8.0, 0, 1)); _a += _s * 2.5 / r * dt; to = c + Vector3(cos(_a), 0, sin(_a)) * r; to.y = c.y; top = clampf(p.distance_to(to) * 1.2, 2.2, 5.5); turn = 2.4
			if _t <= 0 and d < 14: st = "rush"; _t = 4.0; _hit = false; Sfx.play("swing", .6, .45); Sfx.buzz(60, .6)
		"rush":
			to = c; top = 7.0 if v.normalized().dot((c - p).normalized()) > .85 else 2.0; turn = 2.0 if d > 3 else .4 # 몸을 돌린 다음 빨라진다
			if not _hit and mouth().distance_to(c) < 1.0:
				_hit = true; bites += 1; game.harm(BITE); game.shake = 1.1; Sfx.play("hit", 1.0, .5); game.relics.bed.burst(c, 16); var n := Vector2(v.x, v.z).normalized() * 2.2; if me.mo.has("v"): me.mo.v = n
			if _t <= 0 or (_hit or v.dot(c - p) < 0) and d > 5:
				if bites >= 2: _leave()
				else: _ring()
		"flee": to = p + (p - c).normalized() * 10; to.y = World.SEA - 6; top = 6.0; turn = 2.5
	to.y = _lane(p, to.y); var w := (to - p).normalized(); if w.length() < .5: w = v.normalized()
	var h := v.normalized(); var ang := h.angle_to(w); if ang > .001: var ax := h.cross(w); if ax.length() > .001: h = h.rotated(ax.normalized(), minf(ang, turn * dt)); _roll = lerpf(_roll, clampf(-ax.y * 2.0, -.5, .5), minf(1, 3 * dt))
	v = h * move_toward(v.length(), top, (6.0 if st == "rush" else 3.5) * dt); p += v * dt; p.y = lerpf(p.y, _lane(p, p.y), minf(1, 6 * dt))
	if World.land(p.x, p.z) > World.SEA - 1.0 or st == "flee" and (_t <= 0 or d > 36): st = ""; _t = 0; _mm.visible_instance_count = 0; if cool <= 0: cool = 120.0
	if st == "": return
	if p.y > World.SEA - .6 and fmod(game.clock * 60, .5) < dt: game.relics.ring(p.x, p.z, .35)
	_ph += dt * (1.6 + v.length() * 1.5); var f := v; f.y = clampf(f.y, -v.length() * .5, v.length() * .5); var b := Basis.looking_at(-f.normalized()) * Basis(Vector3.BACK, _roll)
	_mm.visible_instance_count = 1; _mm.set_instance_custom_data(0, Color(fposmod(_ph / TAU, 1.0), 0, 0, 0)); _mm.set_instance_transform(0, Transform3D(b.scaled_local(Vector3.ONE * LONG), p))
