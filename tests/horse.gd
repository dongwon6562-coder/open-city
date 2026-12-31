extends SceneTree
## 말 타기 검사: 목장 말(ranch), 들말 길들이기(wild), 떨어지기와 다시 태어나기(fall), 섬을 멋대로 달리기(roam). 뒤에 이름을 붙이면 그것만
var g; var bad := 0; var seen := 0; var C; var W; var A; var S
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); seen += 1; if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); A = g.animals; S = g.saddle; g.hour = 11.0
	var a := OS.get_cmdline_user_args()
	for k in ["ranch", "wild", "fall", "roam"]: if a.is_empty() or k in a: await call(k)
	if seen == 0: bad = 1
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func stick(d: Vector2, n: int, l := 1.0, each := Callable()) -> void: # 세상의 방향 d로 스틱을 민다
	for i in n:
		var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); var e := d.normalized() * l; g.hud.stick = Vector2(e.dot(Vector2(-f.y, f.x)), -e.dot(f)); if each.is_valid(): each.call()
		await physics_frame
	g.hud.stick = Vector2.ZERO
func stand(x: float, z: float) -> void: g.me.x = x; g.me.z = z; g.px = x; g.pz = z; g.me.y = C.ground(x, z); await wait(3)
func pasture() -> Array: # 말이 있는 목장
	var i := 0
	for ck in W.side: for s in W.side[ck]:
		if s[2] != "pasture": continue
		i += 1; if i % 5: continue
		g.respawn(s[0] + Vector2(sin(s[1]), cos(s[1])) * 26); await wait(40); var l: Array = A.list.filter(func(b): return b.k == 1 and b.herd.get("pen", false)); if l.size(): return [s, l[0]]
	return []
func climb() -> Object:
	var q := await pasture(); var b = q[1]
	for k in 12: if b.st == "run": await wait(60) # 놀란 말은 가라앉은 다음에 탄다
	await stand(b.x + cos(b.yaw) * 1.1, b.z - sin(b.yaw) * 1.1); if S.label() != "타기": print("이름표 ", S.label()); return null
	g.hud._use(); await wait(90); return b
func ranch() -> void:
	var q := await pasture(); ok(q.size() == 2, "말이 있는 목장"); var b = q[1]; var h: Dictionary = b.herd; await stand(b.x + cos(b.yaw) * 1.1, b.z - sin(b.yaw) * 1.1); ok(g.hud._use_name() == "타기", "단추 이름 %s" % g.hud._use_name()); g.hud._use(); await wait(20); ok(S.on == b and S.t < 1, "오르는 중"); await wait(70); ok(S.t >= 1 and g.hud._pads().size() == 2, "올라탐, 단추 %s" % [g.hud._pads().keys()])
	ok(not h.l.has(b), "무리에서 빠짐"); var c: Vector2 = h.c - Vector2(b.x, b.z); await stick(c, 60, .3); ok(b.sp > 1 and b.sp < 2.2, "걷기 %.1fm/s" % b.sp)
	var y0: float = g.me.ride.T.origin.y - b.y; ok(absf(g.me.x - b.x) < .01 and absf(y0) < .3, "사람이 말 위에 있음")
	# 울타리를 향해 달려가 뛰어넘는다
	var inside: Vector2 = h.c; await stick(inside - Vector2(b.x, b.z), 100, .5); var d := Vector2(cos(h.a), -sin(h.a)); var top := [0.0, 0.0]; b.x = inside.x; b.z = inside.y; b.y = C.ground(b.x, b.z); b.yaw = atan2(d.x, d.y); b.sp = 7.0
	var each := func() -> void:
		top[1] = maxf(top[1], b.sp); if S.air: top[0] = maxf(top[0], b.y - C.ground(b.x, b.z))
		elif S.on and not C.hits(b.x + d.x * 2.6, b.z + d.y * 2.6, .3, b.y + .45).is_empty() and A._in(h, b.x, b.z): S.jump()
	await stick(d, 170, 1.0, each)
	ok(S.on == b, "그대로 타고 있음"); ok(not A._in(h, b.x, b.z), "울타리를 넘어감 (뛴 높이 %.1fm)" % top[0]); ok(top[1] > 8, "달리기 %.1fm/s" % top[1]); ok(C.hits(b.x, b.z, .15, b.y + .6).is_empty(), "벽에 끼지 않음")
	await wait(120); ok(b.sp < .1, "스틱을 놓으면 섬"); g.toggle_car(); await wait(70); ok(S.on == null and g.me.ride.is_empty() and Vector2(g.me.x - b.x, g.me.z - b.z).length() < 1.4, "내림"); ok(g.nearest_car() != null or S.label() == "타기", "다시 탈 수 있음")
	var p := Vector2(g.px, g.pz) + Vector2(20, 0); await stand(p.x, p.y); await wait(30); ok(S.label() == "말 부르기", "부르기 단추 %s" % S.label()); S.use(); await wait(420); ok(b.d < 4.5, "불러서 옴 %.1fm" % b.d)
func wild() -> void:
	for a in range(-20, 21):
		for e in range(-20, 21):
			var w: Array = A.wild_at(Vector2i(a, e)); if w.is_empty() or w[0] != 1: continue
			g.respawn(w[1] + Vector2(70, 0)); await wait(50); if not A.herds.has(Vector2i(a, e)) or A.herds[Vector2i(a, e)].l.is_empty(): continue
			var b = A.herds[Vector2i(a, e)].l[0]; await stand(b.x + 14, b.z); g.me.speed = 5.0; await wait(1); g.me.speed = 5.0; A._sense(b, .02, Vector2(g.px, g.pz)); b.d = 14; g.me.speed = 5.0; A._sense(b, .02, Vector2(g.px, g.pz)); ok(b.st == "run", "뛰어가면 달아남")
			await wait(500); await stand(b.x + 1.0, b.z); await wait(10); ok(b.st != "run", "천천히 가면 그대로 있음 %s" % b.st); ok(S.near() == null and A.label() == "쓰다듬기", "먼저 쓰다듬어야 함 %s" % A.label()); g.hud._use(); await wait(4); ok(g.hud._use_name() == "타기", "마음을 연 말 %s" % g.hud._use_name()); g.hud._use(); await wait(80); ok(S.on == b, "들말에 올라탐"); S.clear(); return
	ok(false, "들말이 없음")
func fall() -> void:
	var b = await climb(); ok(b != null, "올라탐"); if b == null: return
	g.people.knock(g.me, 3, 0); g.me.down = 2.0; await wait(3); ok(S.on == null and g.me.ride.is_empty() and g.me.rag != null, "맞으면 떨어짐"); await wait(300); ok(g.me.down <= 0 and g.state == "play", "일어남"); b = await climb(); var h0: float = g.health; b.sp = 12.0; S.drop(8.0); await wait(3); ok(g.health < h0, "떨어지면 다침"); await wait(260)
	b = await climb(); A.hit(b, 999, b.x + 3, b.z); await wait(3); ok(S.on == null and b.dead, "말이 죽으면 떨어짐"); await wait(260); ok(S.near() != b, "죽은 말은 못 탐")
	b = await climb(); g.harm(999); await wait(4); ok(S.on == null and g.state == "down", "쓰러짐"); await wait(300); ok(g.state == "play" and g.me.ride.is_empty() and not g.me.hidden, "다시 태어남")
	b = await climb(); var o: Vector2 = Vector2(W.near(b.x, b.z).x, W.near(b.x, b.z).z); b.x = o.x; b.z = o.y; b.y = C.ground(o.x, o.y); await wait(3); var c = g.cars.make("sedan", b.x + sin(b.yaw) * 1.0, b.z - 5.0, 0.0, "park"); c.x = b.x; for i in 60:
		if S.on: c.vz = 16.0; c.vx = 0.0
		await physics_frame
	await wait(2); ok(S.on == null, "차에 치이면 떨어짐"); g.respawn(load("res://scripts/town.gd").start); await wait(30); ok(S.on == null and g.state == "play", "도시로 돌아감")
func roam() -> void:
	var b = await climb(); if b == null: ok(false, "못 탐"); return
	var r := RandomNumberGenerator.new(); r.seed = 7; var wet := 0; var stuck := 0; var fell := 0; var far := 0.0; var t := 0; var d := Vector2.RIGHT; var sky := 0; var p := Vector2(b.x, b.z)
	var hop := func() -> void:
		if S.on and not S.air and (r.randf() < .01 or C.hits(b.x + sin(b.yaw) * 1.7, b.z + cos(b.yaw) * 1.7, .3, b.y + .45).size()): S.jump()
	for i in 60:
		d = d.rotated(r.randf_range(-.9, .9)); g.hud.sprint = false
		await stick(d, 45, r.randf_range(.5, 1.0), hop)
		if S.on == null: fell += 1; await wait(260); b = await climb(); if b == null: ok(false, "다시 못 탐"); return
		if S.on == null: continue
		p = Vector2(b.x, b.z) if i == 0 else p; far += Vector2(b.x, b.z).distance_to(p); p = Vector2(b.x, b.z); var gy: float = C.ground(b.x, b.z, b.y + .4); wet += int(gy < -.6); sky += int(not S.air and absf(b.y - gy) > .5); stuck += int(C.hits(b.x, b.z, .1, b.y + .6).size() > 0)
	ok(far > 200, "돌아다닌 거리 %.0fm, 떨어진 횟수 %d" % [far, fell]); ok(wet == 0, "물속 %d" % wet); ok(sky == 0, "공중에 뜬 것 %d" % sky); ok(stuck <= 1, "벽에 낀 것 %d" % stuck)
