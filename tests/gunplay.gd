extends SceneTree
## 총싸움의 손맛(gunplay.gd) 검사: -s tests/gunplay.gd -- zone|arms|quit|drop|bot 무기 씨앗|look 폴더 장면
var g; var H; var F; var G; var C; var bad := 0
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void: print("통과  " if c else "실패  ", s); bad += 0 if c else 1
func f(n: int) -> void: for i in n: await physics_frame
func calm() -> void: g.people.list.assign([g.me]); g.cars.list.clear(); g.clear_stars(); g.heat = 0.0; g.health = 100.0; H.fire = false; H.guard = false; H.stick = Vector2.ZERO; F.lock = null; F.reload = 0; F.cool = 0; g.me.down = 0; g.me.stag = 0; G.drops = []
func clear(o: Vector2, r: float) -> bool: # 둘레가 트였나 (둘레가 지어진 다음에 볼 것)
	var W = load("res://scripts/world.gd"); var y: float = C.ground(o.x, o.y)
	for i in 24:
		var u := o + Vector2.from_angle(i * TAU / 24) * r; if W.land(u.x, u.y) < 1 or absf(C.ground(u.x, u.y) - y) > 1 or C.blocked(o.x, o.y, u.x, u.y, 1.3, y, C.ground(u.x, u.y)) or C.blocked(o.x, o.y, u.x, u.y, .5, y, C.ground(u.x, u.y)): return false
	return true
func lot() -> Vector2: # 트인 평지로 간다
	if OS.has_environment("LOT"): var q := OS.get_environment("LOT").split_floats(","); g.respawn(Vector2(q[0], q[1])); return Vector2(q[0], q[1])
	var W = load("res://scripts/world.gd"); var tries := 0
	for r in range(20, 1500, 13):
		for a in 24:
			var o := Vector2.from_angle(a * TAU / 24) * r; if W.sdf(o.x, o.y) < 5 or not clear(o, 19): continue
			g.respawn(o); await f(20); tries += 1
			if clear(o, 19): print("자리 ", o, " ", tries, "번째"); return o
	return Vector2.ZERO
func foe(d: Vector2, w := "pistol", hp := 900.0):
	var p = g.people.make("foe", g.px + d.x, g.pz + d.y); p.y = g.me.y; p.weapon = w; p.hp = hp; p.maxhp = hp; p.wait = false; p.cool = 99; p.temper = "brawler"; p.yaw = atan2(-d.x, -d.y); return p
func hold(w: String) -> void: F.give(w, 400); F.weapon = w; F.mag[w] = F.WEAPONS[w].mag; F.cool = 0; F.reload = 0
func _go() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); seed(int(a[2]) if a.size() > 2 and a[0] == "bot" else 1); root.disable_3d = a[0] != "look"
	g = load("res://main.tscn").instantiate(); root.add_child(g); H = g.hud; H.set_process(false); g.auto_quality = false; g.start(); F = g.fight; G = g.guns; await f(4); var o := await lot(); await f(20); calm(); g.hour = 14.0
	await call("_" + a[0], o, a); print("실패 ", bad); quit(mini(bad, 100))
func _zone(_o, _a) -> void: # 겨눈 높이에 따라 맞는 자리, 자리마다 반응
	for e in [[1.62, "head"], [1.25, "chest"], [.62, "leg"]]:
		calm(); hold("rifle"); var p = foe(Vector2(0, 12)); F.lock = p; F.aiming = true; F.bloom = 0; G.ah = e[0]; var n := {}
		for i in 200: var z: String = G.zone(g.me, p, 12.0); n[z] = n.get(z, 0) + 1
		ok(n.get(e[1], 0) > 130, "높이 %.2f %s" % [e[0], n])
	for z in ["head", "chest", "gut", "arm", "leg"]:
		calm(); var p = foe(Vector2(0, 8)); await f(2); F.zone = z; F.damage(p, 20 * G.scale(p, z), g.me, false, true); F.zone = ""; await f(2); ok(not p.reel.is_empty() and p.stag > .2, "%s: %s %.0f" % [z, p.reel.get("k", ""), p.hp - 900]); if z == "leg": ok(p.lame > 10, "절뚝임")
	calm(); var q = foe(Vector2(0, 8), "pistol", 48.0); F.zone = "head"; F.damage(q, 26 * G.scale(q, "head"), g.me, false, true); F.zone = ""; ok(q.ko, "머리는 권총 한 발")
	calm(); hold("pistol"); H.guard = true; q = foe(Vector2(0, 10)); q.wait = true; q.guardian = true; g.cam_yaw = 0; await f(30); ok(F.aiming and F.lock == q, "겨눔 %s %s 자세 %.1f 거리 %s 막힘 %s" % [F.aiming, F.lock, g.me.stance, Vector2(q.x - g.px, q.z - g.pz), C.blocked(g.px, g.pz, q.x, q.z, 1.3, g.me.y, q.y)]); var h0: float = G.ah; g.look(Vector2(0, -20)) if g.has_method("look") else null; G.drag -= .08; await f(20); ok(G.ah > h0 + .2, "시점을 올리면 겨눈 자리도 올라감 %.2f → %.2f" % [h0, G.ah]); H.guard = false
	calm(); hold("shotgun"); q = foe(Vector2(0, 4)); var q2 = foe(Vector2(.55, 4.2)); for v in [q, q2]: v.wait = true; v.guardian = true
	g.cam_yaw = 0; g.me.yaw = 0; F.lock = q; await f(2); F._fire(); await f(2); ok(q.hp < 850 and q2.hp < 890, "산탄은 옆 사람도 %.0f %.0f" % [q.hp - 900, q2.hp - 900])
func _arms(_o, _a) -> void: # 총마다 쏘는 빠르기, 튀는 정도와 되돌아옴, 장전
	for w in G.FEEL:
		calm(); hold(w); g.cam_pitch = .2; g.cam_yaw = 0; await f(5); var p0: float = g.cam_pitch; var m: int = F.mag[w]; H.fire = true; await f(60); var top: float = p0 - g.cam_pitch; var n: int = m - F.mag[w]; H.fire = false; await f(90); var left: float = p0 - g.cam_pitch
		ok(n >= 1 and top > .01 and left < top * .7, "%s 1초에 %d발, %.3f 튀고 %.3f 남음, 탄피 %d" % [w, n, top, left, G._brass.size()]); F.mag[w] = 0; F._fire(); ok(F.reload > 0, "장전"); await f(150); ok(F.mag[w] == F.WEAPONS[w].mag, "장전 끝"); g.clear_stars()
	F.weapon = "pistol"; for i in 6: F.cycle(); print("고르기 ", F.weapon)
	g.shops.open(g.shops.places.filter(func(p): return p.k == "gun")[0]); await process_frame; ok(g.shops.items().size() >= 9, "무기점 물건 %d" % g.shops.items().size()); H.close_shop()
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.shops.pack())); g.shops.wipe(); ok(not F.owned.has("rifle"), "지움"); g.shops.unpack(d); ok(F.owned.has("rifle") and F.owned.has("smg") and F.mag.rifle > 0, "저장했다 불러옴")
	d.ammo.erase("smg"); d.mag.erase("smg"); d.guns = ["fist", "pistol"]; g.shops.wipe(); g.shops.unpack(d); ok(F.mag.smg == 0 and not F.owned.has("smg"), "옛 저장도 읽음")
func _quit(_o, _a) -> void: # 다친 총잡이가 항복한다
	var n := 0; var kept := true
	for i in 24:
		calm(); hold("pistol"); var p = foe(Vector2(0, 9), "pistol", 60.0); p.cool = 3; await f(2); p.hp = 18; await f(8)
		if p.ko and p.kind == "ped": n += 1; if p.hands <= 0 or G.drops.is_empty(): kept = false
		if i == 23 or n == 1 and p.ko: await f(200); ok(p.hands > 0 and Vector2(p.x - g.px, p.z - g.pz).length() < 11 or not p.ko, "손 들고 그 자리에"); ok(p.duck > .6 or not p.ko, "무릎 꿇음 %.2f" % p.duck); if p.ko: await f(330); ok(p.duck < .1 and p.flee > 0 or p.gone, "그다음 달아남")
	ok(n > 5 and n < 22, "24명 중 %d명 항복" % n); ok(kept, "총을 버리고 손을 듦")
	calm(); g.active = 0; var b = foe(Vector2(0, 9), "pistol", 60.0); b.hp = 10; g.active = 0; var r: bool = G.mind(b); g.active = -1; ok(not r, "미션 상대는 항복하지 않음")
func _drop(_o, _a) -> void: # 떨어뜨린 총 줍기, 팔을 맞아 놓치기
	for w in G.FEEL:
		calm(); F.owned.erase(w); F.ammo[w] = 0; F.mag[w] = 0; var p = foe(Vector2(0, 6), w, 20.0); F.zone = "chest"; F.damage(p, 60, g.me, false, true); F.zone = ""; ok(p.ko and G.drops.size() == 1, "%s 떨어뜨림" % w); if G.drops.is_empty(): continue
		G.drops[0].at = Vector3(g.px, g.me.y, g.pz); await f(3); ok(F.owned.has(w) and F.ammo[w] + F.mag[w] > 0 and G.drops.is_empty(), "주움 %d발" % (F.ammo[w] + F.mag[w]))
	var n := 0
	for i in 60: calm(); var p = foe(Vector2(0, 8)); F.zone = "arm"; F.damage(p, 10, g.me, false, true); F.zone = ""; n += int(p.weapon == "fist")
	ok(n > 8 and n < 40, "팔을 맞은 60명 중 %d명이 총을 놓침" % n)
func _bot(o: Vector2, a) -> void: # 셋과 쏘고 맞는 봇: 이긴 판과 남은 체력
	var w: String = a[1]; var win := 0; var left := 0.0; var secs := 0.0; var out := 0
	for r in 6:
		g.respawn(o); calm(); hold(w); g.state = "play"; F.spawn(o + Vector2(0, 15), 3, {w = ["pistol", "smg", "pistol"], hp = 60.0, skill = 1.0}); await f(5); var L: Array = g.people.list.filter(func(p): return p.kind == "foe"); var t := 0; var seen = null; var st := 0
		while t < 3000 and g.state == "play" and not L.all(func(p): return p.ko or p.gone):
			t += 1; var ls := L.filter(func(p): return not p.ko and not p.gone); if ls.size(): ls.sort_custom(func(x, y): return Vector2(x.x - g.px, x.z - g.pz).length() < Vector2(y.x - g.px, y.z - g.pz).length()); g.cam_yaw = lerp_angle(g.cam_yaw, atan2(ls[0].x - g.px, ls[0].z - g.pz), .2)
			if F.lock != seen: seen = F.lock; st = t
			H.guard = true; H.fire = F.lock != null and t - st > 24 and t % 60 < 34; H.stick = Vector2(sin(t * .03), -.4 if ls.size() and Vector2(ls[0].x - g.px, ls[0].z - g.pz).length() > 10 else 0.0); await physics_frame
		var won := L.all(func(p): return p.ko or p.gone); win += int(won); left += g.health if won else 0.0; secs += t / 60.0; out += L.filter(func(p): return p.kind == "ped").size(); H.fire = false; H.guard = false; await f(5)
	for q in g.people.list: if q.kind == "foe": print("남은 상대 ", [q.ko, q.hp, q.weapon, Vector2(q.x - g.px, q.z - g.pz), q.sq.get("st", ""), q.down, q.wait, C.blocked(g.px, g.pz, q.x, q.z, 1.3, g.me.y, q.y)])
	print("봇 %s: %d/6 이김, 남은 체력 %.0f, 한 판 %.0f초, 항복 %d명" % [w, win, left / maxi(win, 1), secs / 6, out])
func _look(o: Vector2, a) -> void:
	var V := root.get_viewport_rid(); DirAccess.make_dir_recursive_absolute(a[1])
	for e in [["pistol", "chest"], ["smg", "arm"], ["shotgun", "gut"], ["rifle", "leg"], ["give", ""], ["dropped", ""]]:
		if not (e[0] in a[2].split(",")): continue
		RenderingServer.render_loop_enabled = false; calm(); g.respawn(o); calm(); await f(30); var gun: String = e[0] if G.FEEL.has(e[0]) else "pistol"; hold(gun); var p = foe(Vector2(0, 4.2)); p.top = Color("#5a2a2c"); g.cam_yaw = .12; g.cam_pitch = .1; H.guard = true; await f(40); p.x = g.px; p.z = g.pz + 4.2
		if e[1]: F._fire(); p.stag = 0; F.zone = e[1]; F.damage(p, 12, g.me, false, true); F.zone = ""; await f(5)
		elif e[0] == "give": G.surrender(p); await f(40)
		else: H.guard = false; for i in 4: G.drops.append({k = G.FEEL.keys()[i], at = Vector3(g.px - .75 + i * .5, g.me.y, g.pz + 1.9), yaw = .2 + i * .1, n = 5, t = 60.0})
		if e[0] == "dropped": g.people.list.assign([g.me]); g.cam_pitch = .5; await f(20)
		if g.cam.attributes: g.cam.attributes = null # 준비 화면이 끝나기 전의 흐림을 지운다
		RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[1], e[0]])
