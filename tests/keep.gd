extends SceneTree
## 진행 지키기: 꺼졌다 켜면 그 자리에서 타던 것까지 이어지나, 쓰다 꺼져도 저장이 살아 있나
const S := "user://save.json"
var g; var bad := 0; var K; var C; var W
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func _initialize() -> void: _run.call_deferred()
func boot(now := []) -> void: ## 앱이 갑자기 꺼졌다 켜진 것처럼 새로 연다
	if g: g.meter._away = true; g.free(); await process_frame
	if now: var M := FileAccess.open("user://meter.json", FileAccess.WRITE); M.store_string(JSON.stringify({v = "1", zone = {}, loop = 1, open = true, now = now, crash = []})); M.close()
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); g.ready_k = 1.0; await wait(3)
func wait(n: int) -> void: for i in n: await physics_frame
func far(x: float, z: float) -> float: return Vector2(g.px - x, g.pz - z).length()
func _run() -> void:
	root.get_node("Sfx").enabled = false; C = root.get_node("City"); W = load("res://scripts/world.gd"); K = load("res://scripts/keep.gd"); for e in ["", ".new", ".old"]: DirAccess.remove_absolute(S + e)
	DirAccess.remove_absolute("user://meter.json"); await boot(); g.cash = 500; g.fresh = false
	var t: Vector2 = load("res://scripts/town.gd").walk(Vector2(420, -300)); g.respawn(t); await wait(70); var t0 := Time.get_ticks_usec(); g.save(); print("   저장 %.2fms, %d바이트" % [(Time.get_ticks_usec() - t0) / 1000.0, FileAccess.get_file_as_string(S).length()])
	await boot(); ok(far(t.x, t.y) < 2.5 and g.cash == 500, "걷다가 %.1fm" % far(t.x, t.y))
	# 차: 시골길, 내 차
	var sp: Dictionary = {}; for i in 200: sp = W.spot(3000, 1500, 100, 1500); if not sp.is_empty(): break
	g.respawn(sp.p); g.shops.garage.append(g.shops.blank("sport", "#224466")); g.shops.garage[-1].eng = 2; var c = g.cars.make("sport", sp.p.x, sp.p.y, 1.0, "park", "#224466"); c.own = g.shops.garage.size() - 1; c.mod = g.shops.garage[c.own]; c.spec = g.shops.spec_of(c.mod); g._enter(c); g.enter_t = 0; await wait(90); c.hp = 50; g.keep.note(); g.save(); var a := Vector2(g.px, g.pz); var mx: float = c.spec.max
	await boot(); await wait(60); ok(g.car != null and g.car.type == "sport" and g.car.own == 0 and absf(g.car.spec.max - mx) < .01 and g.car.hp <= 51 and far(a.x, a.y) < 3, "내 차로 달리다가 %s %.1fm" % [g.car, far(a.x, a.y)])
	g.toggle_car(); await wait(90); ok(g.car == null and not g.me.hidden, "내릴 수 있다")
	# 훔친 오토바이
	for k in g.cars.TYPES: if g.cars.TYPES[k].get("cls", "") == "bike":
		g.respawn(sp.p); c = g.cars.make(k, sp.p.x, sp.p.y, 1.0, "park"); g._enter(c); g.enter_t = 0; await wait(80); g.save(); var col: Color = c.color; await boot(); ok(g.car != null and g.car.type == k and g.car.color.is_equal_approx(col) and g.stars == 0, "오토바이 %s" % k); break
	# 보트
	for k in g.cars.TYPES: if g.cars.TYPES[k].get("cls", "") == "boat":
		g.respawn(sp.p); var b := Vector2(0, 0); for i in 4000: b = Vector2(randf_range(-4500, 4500), randf_range(-4500, 2000)); if W.land(b.x, b.y) < -4: break
		c = g.cars.make(k, b.x, b.y, 1.0, "park"); g.me.x = b.x; g.me.z = b.y; g.px = b.x; g.pz = b.y; g._enter(c); g.enter_t = 0; await wait(80); g.save(); a = Vector2(g.px, g.pz); await boot(); await wait(60); ok(g.car != null and g.car.type == k and far(a.x, a.y) < 6 and not g.me.mo, "보트 %s %.1fm" % [k, far(a.x, a.y)]); break
	# 말
	g.respawn(sp.p); await wait(5); var r := RandomNumberGenerator.new(); var h = g.animals.make(load("res://scripts/animals.gd").HORSE, g.px + 1.2, g.pz, r); g.saddle.mount(h); await wait(150); g.keep.note(); g.save(); a = Vector2(g.px, g.pz); await boot(); await wait(30); ok(far(a.x, a.y) < 3 and g.saddle.mine != null and g.saddle.label() == "타기", "말 %.1fm '%s'" % [far(a.x, a.y), g.saddle.label()])
	# 물속에서는 물에 들기 전 자리
	g.respawn(sp.p); await wait(70); var land: Dictionary = g.keep.at.duplicate(); for i in 4000: a = Vector2(randf_range(-4500, 4500), randf_range(-4500, 2000)); if W.land(a.x, a.y) < -4: break
	g.me.x = a.x; g.me.z = a.y; g.px = a.x; g.pz = a.y; g.me.y = -.4; g.moves.enter_water(g.me, 3.0); await wait(130); ok(Vector2(g.keep.at.x - land.x, g.keep.at.z - land.z).length() < 1, "헤엄치는 동안에는 뭍 자리를 지킨다")
	# 20초마다 스스로 저장
	g.respawn(t); g.cash = 777; g.keep._save = .1; await wait(80); ok(K.load_(S).cash == 777, "스스로 저장한다")
	# 쓰다가 꺼진 파일
	var good := FileAccess.get_file_as_string(S); g.save(); var f := FileAccess.open(S, FileAccess.WRITE); f.store_string(good.left(200)); f.close(); ok(int(K.load_(S).get("cash", 0)) == 777, "깨진 저장은 바로 앞의 것으로"); DirAccess.remove_absolute(S); ok(K.load_(S).is_empty(), "지운 저장은 되살리지 않는다")
	f = FileAccess.open(S + ".new", FileAccess.WRITE); f.store_string("{"); f.close(); ok(int(K.load_(S).get("cash", 0)) == 777, "이름을 바꾸다 꺼져도 남는다")
	for q in [{}, {x = 1}, {x = 9e9, z = 0, y = 0}, {x = NAN, z = 0, y = 0}, "글", null]: g.keep.unpack(q); ok(g.keep.at.is_empty(), "이상한 자리 %s" % [q])
	# 켜자마자 두 번 잇달아 꺼지면 처음 자리
	g.keep.at = {}; g.respawn(sp.p); await wait(70); g.save(); await boot(g.meter._now("운전")); ok(g.meter.loop == 2 and far(sp.p.x, sp.p.y) > 500, "잇달아 꺼진 자리는 피한다")
	g.reset_save(); ok(K.load_(S).at.is_empty(), "처음부터를 고르면 자리도 지운다")
	print("끝남 실패 %d" % bad); quit(bad)
