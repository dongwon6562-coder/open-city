extends SceneTree
## 몸과 옷에 남는 흔적. grime.gd: godot --headless --path . --fixed-fps 60 -s tests/grime.gd -- fall|hit|clean|say|walk|cost (사진: look 폴더 장면)
var g; var H; var G; var Y; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func wait(n: int) -> void: for i in n: await physics_frame; g.health = maxf(g.health, 60)
func _initialize() -> void: _run.call_deferred()
func v4(v: Vector4) -> String: return "%.2f %.2f %.2f %.2f" % [v.x, v.y, v.z, v.w]
func go(at: Vector2) -> void: ## 둘레를 비우고 선다
	for p in g.people.list: if p.kind == "ped": p.gone = true
	g.ped_max = 0; g.respawn(at); await wait(40)
func find(k: int) -> Vector2: ## 바닥이 k이고 트인 자리
	var F = load("res://scripts/feel.gd"); var W = load("res://scripts/world.gd")
	for r in 400:
		var v := Vector2.from_angle(r * 2.4) * (40 + r * 7.0); if W.land(v.x, v.y) < .8 or F.ground(v.x, v.y, Y.ground(v.x, v.y)) != k or F.ground(v.x + 2, v.y, Y.ground(v.x + 2, v.y)) != k or F.ground(v.x, v.y + 2, Y.ground(v.x, v.y + 2)) != k: continue
		return v
	return Vector2.ZERO
func put(d: float, side := 0.0) -> Object:
	var f := Vector2(sin(g.cam_yaw), cos(g.cam_yaw)); var v := Vector2(g.px, g.pz) + f * d + Vector2(-f.y, f.x) * side; var p = g.street.person(v, g.cam_yaw + PI); p.did = "walk"; p.hab_t = 1e9; p.kit = false; p.job = ""; g.people._join(p); p.x = v.x; p.z = v.y; p.did = "walk"; return p
func face_open() -> void:
	var best := -1.0
	for q in 24:
		var f := Vector2.from_angle(q * TAU / 24); var l := 0.0
		while l < 16 and Y.hits(g.px + f.x * l, g.pz + f.y * l, .9, g.me.y + .6).is_empty(): l += 1.0
		if l > best: best = l; g.cam_yaw = atan2(f.x, f.y)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); seed(5); RenderingServer.render_loop_enabled = false; DirAccess.remove_absolute("user://save.json"); Y = root.get_node("City"); G = load("res://scripts/grime.gd"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.hour = 13; g.weather.set_kind("clear", true); g.folk.busy(); H = g.street.habits; H._r.seed = 7; await wait(60)
	await call(a[0]); print("끝남 실패 ", bad); quit()

func fall() -> void:
	for k in [[0, "길"], [1, "흙"], [2, "잔디"], [3, "모래"]]:
		var F = load("res://scripts/feel.gd"); var at := find([F.ROAD, F.DIRT, F.GRASS, F.SAND][k[0]]); if at == Vector2.ZERO: ok(false, k[1] + " 자리를 못 찾음"); continue
		await go(at); var me = g.me; ok(not G.any(me), "%s: 처음에는 깨끗하다" % k[1]); var f := Vector2(sin(me.yaw), cos(me.yaw)); g.people.knock(me, -f.x * 7, -f.y * 7, 1.0); me.down = 2.5; await wait(200)
		var s: Vector4 = me.soil; var top := maxf(maxf(s.x, s.y), maxf(s.z, s.w)); ok(top > .28, "%s에 넘어지면 묻는다 (앞 뒤 왼 오른 %s, 종류 %d)" % [k[1], v4(s), G.tone(me)]); ok(minf(s.x, s.y) < top * .8, "%s: 한쪽에 더 묻는다" % k[1])
	var W = g.weather; await go(Vector2(40, -200)); var side := {}
	for q in 6: # 여러 번 넘어뜨리면 쪽이 갈린다
		G.wipe(g.me); var t := q * TAU / 6; g.people.knock(g.me, sin(t) * 7, cos(t) * 7, 1.0); g.me.down = 2.0; await wait(190); var s: Vector4 = g.me.soil; side[s.max_axis_index()] = true
	ok(side.size() >= 2, "넘어지는 쪽에 따라 다른 데가 더러워진다 %s" % str(side.keys()))
func hit() -> void:
	await go(Vector2(40, -200)); face_open(); var p = put(1.4); p.hp = 200; p.maxhp = 200; await wait(5); g.me.yaw = atan2(p.x - g.px, p.z - g.pz); p.yaw = g.me.yaw + PI
	for q in 4: g.me.atk = "cross"; g.me.at = .2; p.down = 0; p.ko = false; g.fight.damage(p, 20.0, g.me)
	ok(p.stain.w > .2, "얼굴을 맞으면 피가 난다 %.2f" % p.stain.w); ok(g.me.blot.y > 0, "때린 손에 피가 묻는다 %.2f" % g.me.blot.y)
	g.me.at = 0; var q2 = put(2.0, 1.0); q2.hp = 500; q2.maxhp = 500; q2.yaw = atan2(g.px - q2.x, g.pz - q2.z); g.fight.zone = "chest"; g.fight.damage(q2, 20.0, g.me, false, true); g.fight.zone = ""
	ok(q2.gash.w > .3 and q2.gash.z > 0, "가슴을 쏘면 앞에 피가 밴다 %s" % v4(q2.gash)); var q3 = put(2.0, -1.5); q3.hp = 500; q3.yaw = atan2(q3.x - g.px, q3.z - g.pz); g.fight.zone = "gut"; g.fight.damage(q3, 20.0, g.me, false, true); g.fight.zone = ""; ok(q3.gash.z < 0, "등을 쏘면 등에 밴다 %s" % v4(q3.gash))
	g.fight.damage(g.me, 9.0, q2, false, true); ok(g.me.gash.w > 0, "내가 맞으면 나도 남는다"); g.grime.blast(Vector3(g.px + 2, g.me.y, g.pz), 9.0); ok(g.me.stain.z > .4, "터진 자리 옆에서 그을린다 %.2f" % g.me.stain.z); await wait(20)
func clean() -> void:
	await go(Vector2(40, -200)); var me = g.me; var dirt := func() -> void: me.soil = Vector4(.8, 0, .4, 0); me.stain = Vector4(.5, .5, .5, .6); me.gash = Vector4(.07, 1.3, 1, .6); me.blot = Vector4(.5, .5, .2, .5); me.gv += 1
	dirt.call(); var d: Array = g.grime.pack(); G.wipe(me); ok(not G.any(me), "씻으면 모두 지워진다"); g.grime.unpack(JSON.parse_string(JSON.stringify(d))); ok(absf(me.soil.x - .8) < .02 and absf(me.gash.w - .6) < .02 and G.tone(me) == 0 and absf(G.low(me) - .5) < .02, "저장하고 불러도 남아 있다"); g.grime.unpack([1, 2]); g.grime.unpack(null); g.grime.unpack({})
	await wait(600); ok(me.soil.x > .75, "맑은 날 그냥 서 있으면 지워지지 않는다 %.2f" % me.soil.x)
	g.weather.set_kind("storm", true) if g.weather.KINDS.has("storm") else g.weather.set_kind("rain", true); await wait(1800); ok(me.soil.x < .78 and me.soil.x > .2, "비를 30초 맞으면 조금씩 씻긴다 %.2f" % me.soil.x); g.weather.set_kind("clear", true)
	dirt.call(); g.shops.cur = {id = "x", k = "wear", out = Vector2(0, 1), at = Vector2(g.px, g.pz)}; g.shops.got["top1"] = true; g.shops.tab = "top"; g.shops._pick_wear("top", 1 if g.shops.look.top != 1 else 0); ok(me.soil == Vector4.ZERO and me.gash.w == 0, "옷을 갈아입으면 옷은 깨끗하다"); ok(me.stain.w > .5, "얼굴의 피는 남는다 %.2f" % me.stain.w)
	dirt.call(); var hm: Dictionary = g.shops.places.filter(func(e): return e.id == "home0")[0]; g.shops.cur = {id = hm.id, k = "home", name = hm.name, out = Vector2(0, 1), at = Vector2(g.px, g.pz), price = 1}; g.shops.homes[hm.id] = true; g.shops.tab = "rest"; var it: Array = g.shops.items().filter(func(e): return e.n == "씻고 갈아입기"); ok(it.size() == 1, "집에 씻기가 있다"); it[0].f.call(); ok(not G.any(me), "집에서 씻으면 깨끗하다"); ok(g.shops.items().filter(func(e): return e.n == "씻고 갈아입기").is_empty(), "깨끗하면 씻기가 없다"); g.shops.homes.erase(hm.id); g.shops.cur = {}
	dirt.call(); for q in 60: me.mo = {k = "swim"}; g.grime._t = 0; g.grime.rinse(me, .05, .12, .025); me.mo = {}
	ok(not G.any(me), "물에 15초 들어가면 모두 씻긴다"); me.soil = Vector4(.8, 0, 0, 0); me.stain = Vector4(3, 0, 0, 0); me.gv += 1; await wait(900); ok(me.soil.x < .45 and me.soak > .05, "눈은 녹아 옷을 적신다 %.2f, 젖음 %.2f" % [me.soil.x, me.soak])
func say() -> void:
	for k in [["blood", "피"], ["mud", "진흙"], ["soot", "그을음"]]:
		var heard := false; var feel := ""
		for n in 4:
			if heard: break
			await go(Vector2(36.6, 13.6)); face_open(); H._scene.clear(); H._told.clear(); H._quiet = -1.0; H._r.seed = 7 + n; G.wipe(g.me)
			if k[0] == "blood": g.me.stain.w = .8
			elif k[0] == "mud": g.me.soil = Vector4(.9, 0, 0, 0)
			else: g.me.stain.z = .8
			g.me.gv += 1; g.me.hp = 100; var p = put(5.0)
			for q in 200:
				await physics_frame; g.health = 100; if p.say_t > 0 and p.say in H.SAY[k[0]]: heard = true; feel = p.feel; break
		ok(heard, "%s: 마주 오던 사람이 한마디 한다 (%s)" % [k[1], feel])
	await go(Vector2(36.6, 13.6)); face_open(); G.wipe(g.me); g.me.stain.w = .8; g.me.gv += 1; var c = put(4.0); c.kind = "cop"; g.grime._cop = 0; var said := false
	for q in 90: await physics_frame; said = said or c.say in H.SAY.copblood
	if not said: print("  ", [c.kind, c.say, c.say_t, c.inside, c.gone, Vector2(c.x - g.px, c.z - g.pz).length(), g.grime._cop, G._blood(g.me), g.active, g.stars, g.me.down, g.car])
	ok(said and g.stars == 0, "순경이 피를 보고 묻지만 수배는 없다"); var sh = null
	for r in g.rooms.list: if r.k == "mart" and g.rooms.is_open(r): sh = r; break
	if sh: g.grime._asked = -99; g.rooms.enter(sh); await wait(5); ok(g.rooms.clerk.say in H.SAY.inblood, "점원이 한마디 한다: " + g.rooms.clerk.say); g.rooms.leave(true)
	var miss := []; var D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/voice/voice.json")) if FileAccess.file_exists("res://assets/voice/voice.json") else {}
	for k in ["blood", "mud", "soot", "inmud", "inblood", "copblood"]: for s in H.SAY[k]: if D.get("street", {}).size() and not D.street.has(s): miss.append(s)
	ok(miss.is_empty(), "목소리가 모두 있다 %s" % str(miss))
func walk() -> void:
	var F = load("res://scripts/feel.gd"); await go(find(F.GRASS)); g.weather.set_kind("rain", true); var me = g.me; await wait(600)
	for q in 2400: await physics_frame; me.speed = 5.0; me.x += .0; g.health = 100
	g.grime._walk(me, .25, .8); var l: float = G.low(me); var gg = g.grime
	for q in 120: me.speed = 5.0; gg._walk(me, .25, .8)
	ok(G.low(me) > .35, "비 오는 풀밭을 뛰면 정강이까지 진흙 %.2f (앞서 %.2f)" % [G.low(me), l]); g.weather.set_kind("clear", true); g.weather.wet = 0.0; g.weather.rain = 0.0; await go(Vector2(40, -200)); me.stain.x = .5; me.gv += 1
	for q in 400: me.speed = 4.0; g.weather.wet = 0.0; gg._walk(me, .25, 0.0)
	ok(G.low(me) < .2, "마른 길을 걸으면 떨어진다 %.2f" % G.low(me))
func cost() -> void:
	await wait(300); var t := 0; for p in g.people.list: p.soil = Vector4(.5, 0, 0, 0); p.gv += 1
	for q in 400: g.grime._t = 0; var a := Time.get_ticks_usec(); g.grime.tick(.25); t += Time.get_ticks_usec() - a
	print("사람 %d명, 한 번에 %dµs (1초에 네 번)" % [g.people.list.size(), t / 400]); ok(t / 400 < 900, "가볍다")
func look() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; var w: String = a[2]; var F = load("res://scripts/feel.gd"); var me = g.me; var L := []; var close := 2.5; var turn := .5
	match w:
		"mud": # 비 온 뒤 잔디에서 정말로 두 번 넘어진 뒤
			g.weather.wet = 1.0; await go(find(F.GRASS)); face_open()
			for q in 2: me.yaw = g.cam_yaw; g.people.knock(me, sin(me.yaw) * 7, cos(me.yaw) * 7, 1.0); me.down = 1.6; g.weather.wet = 1.0; await wait(190)
		"back": await go(find(F.GRASS)); face_open(); me.yaw = g.cam_yaw; g.people.knock(me, -sin(me.yaw) * 7, -cos(me.yaw) * 7, 1.0); me.down = 1.6; await wait(200); turn = PI - .5
		"blood": await go(Vector2(36.6, 13.6)); face_open(); me.stain.w = .75; me.gash = Vector4(.10, 1.28, 1, .6); me.blot = Vector4(.5, .6, .15, 0); me.gv += 1; for i in 3: L.append(put(4.0 + i * .5, i * 1.1 - 1.1))
		"soot": await go(Vector2(36.6, 13.6)); face_open(); g.grime.blast(Vector3(g.px + 1.5, me.y, g.pz), 9.0)
	me.yaw = g.cam_yaw; for q in 40: me.yaw = g.cam_yaw; await physics_frame
	g.set_physics_process(false); g.set_process(false); print("자리 ", g.px, " ", g.pz); var f := Vector3(sin(g.cam_yaw + turn), 0, cos(g.cam_yaw + turn)); var o := Vector3(me.x, me.y + 1.12, me.z); g.cam.global_position = o + f * close + Vector3(0, .25, 0); g.cam.look_at(o); g.cam.fov = 46; RenderingServer.render_loop_enabled = true
	for q in 3: g.people.draw(); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[1] + "/" + w + ".png"); print("찍음 ", w, " ", v4(me.soil), " | ", v4(me.stain))
