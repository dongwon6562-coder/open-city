extends SceneTree
## 길에서 나누는 이야기: 저절로 서는지, 밀치고 겨누면 반응하는지. chats.gd
var g; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: _run.call_deferred()
func fresh() -> Object: ## 다른 이야기를 비우고 새로 하나를 세운다
	var H = g.street.chats; for T in H.list.duplicate(): H._end(T, false)
	H._t = 1e9; for p in g.people.list: if p.kind == "ped": p.gone = true
	await wait(30); var v := Vector2(g.px, g.pz) + Vector2(sin(g.cam_yaw), cos(g.cam_yaw)) * 4.0; var a = g.street.person(v + Vector2(1, 0), 0); var b = g.street.person(v - Vector2(1, 0), 0); return H.start([a, b], v, 0.4)
func _run() -> void:
	seed(5); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.folk.busy(); var H = g.street.chats; g.respawn(Vector2(40, -200))
	var most := 0; var made := {}; var far := 0.0; var end := 0; var last := []
	for q in 2400:
		await physics_frame; g.health = 100
		if q % 20: continue
		most = maxi(most, H.list.size())
		for T in H.list:
			made[T] = true
			if T.t > 14: for p in T.who: far = maxf(far, Vector2(p.x, p.z).distance_to(T.c))
		for T in last: if T not in H.list: end += 1
		last = H.list.duplicate()
	ok(made.size() >= 2, "40초 동안 이야기 %d번, 한꺼번에 %d, 끝난 것 %d" % [made.size(), most, end]); ok(far < 1.6, "마주 선 거리 %.2fm" % far); if end == 0: # 짧은 시간이라 아직이면 머물 시간을 줄여 본다
		for T in H.list: T.stay = 0.0
		var was: Array = H.list.duplicate(); for q in 1200:
			await physics_frame; g.health = 100
			if was.any(func(T): return T not in H.list): end = 1; break
	ok(end > 0, "이야기를 마치고 헤어진다")
	var T = await fresh(); await wait(420); ok(T in H.list and T.line >= 0 and T.who.any(func(p): return p.say != ""), "가까이서 대사가 들린다: " + str(T.who.map(func(p): return p.say)))
	var a = T.who[0]; var b = T.who[1]; ok(absf(angle_difference(a.yaw, atan2(b.x - a.x, b.z - a.z))) < .6, "마주 본다")
	var d := Vector2(a.x - g.px, a.z - g.pz).normalized() # 밀치기
	for k in 3:
		g.me.x = a.x - d.x * .45; g.me.z = a.z - d.y * .45; g.px = g.me.x; g.pz = g.me.z; g.me.yaw = atan2(d.x, d.y); g.me.speed = 2.0; H._brush(.016); if k == 0: ok(T.sore > 0 and a.feel != "" and a.say != "", "밀치면 화낸다: " + a.say)
		await wait(110)
	ok(T not in H.list and (a.flee > 0 or a.kind == "foe" or a.duty.is_empty()), "세 번 밀치면 이야기를 그만둔다 (%s)" % a.kind)
	g.respawn(Vector2(36.6, 13.6)); await wait(60)
	for q in 24: # 앞이 트인 쪽을 본다(벽 속에 세우지 않게)
		var Y = root.get_node("City"); var f := Vector2.from_angle(q * TAU / 24); if [1.0, 2.5, 4.0, 5.5].all(func(l): return Y.hits(g.px + f.x * l, g.pz + f.y * l, .9, g.me.y + .5).is_empty()): g.cam_yaw = atan2(f.x, f.y); break
	T = await fresh(); await wait(200); a = T.who[0]
	for q in 24: # 막히지 않은 쪽에 선다
		var Y = root.get_node("City"); var v: Vector2 = T.c + Vector2.from_angle(q * TAU / 24) * 3.4; if [-1, 0, 1].all(func(o): var w: Vector2 = T.c + Vector2.from_angle((q + o) * TAU / 24) * 3.4; return T.who.all(func(p): return not Y.blocked(p.x, p.z, w.x, w.y, 1.3, p.y, p.y)) and Y.hits(w.x, w.y, .5, a.y + .5).is_empty()): g.me.x = v.x; g.me.z = v.y; g.px = v.x; g.pz = v.y; break
	g.cam_yaw = atan2(a.x - g.px, a.z - g.pz); g.fight.weapon = "pistol"; g.me.aim = true
	for q in 40: g.me.aim = true; H._gun = 0; H._guns(.016); await physics_frame
	ok(T not in H.list and T.who.all(func(p): return p.hands > 0 or p.flee > 0), "총을 겨누면 손을 들거나 달아난다 " + str(T.who.map(func(p): return [snappedf(p.hands, .1), snappedf(p.flee, .1)])))
	print("끝남 실패 %d" % bad); quit(bad)
