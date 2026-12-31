extends SceneTree
## 짐승 검사: 목장(pen), 사슴(deer), 개(dog), 차와 총(harm), 사방을 돌며 쌓이지 않는지(roam). 뒤에 이름을 붙이면 그것만
var g; var bad := 0; var seen := 0; var C; var W; var A
func _initialize() -> void: _go.call_deferred()
func ok(c: bool, s: String) -> void:
	print("통과  " if c else "실패  ", s); seen += 1; if not c: bad += 1
func wait(n: int) -> void: for i in n: await physics_frame
func _go() -> void:
	root.get_node("Sfx").enabled = false; DirAccess.remove_absolute("user://save.json"); W = load("res://scripts/world.gd"); C = root.get_node("City"); root.disable_3d = true
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await wait(4); g.start(); await wait(4); A = g.animals; g.hour = 11.0
	var a := OS.get_cmdline_user_args()
	for k in ["pen", "deer", "dog", "harm", "roam"]: if a.is_empty() or k in a: await call(k)
	if seen == 0: bad = 1
	print("결과 ", "모두 통과" if bad == 0 else "%d개 실패" % bad); quit(bad)
func side(k: String, n: int) -> Array: # 도시 밖의 n번째 그것
	var i := 0
	for ck in W.side: for s in W.side[ck]: if s[2] == k: i += 1; if i == n: return s
	return []
func spot(s: Array, z: float) -> Vector2: return s[0] + Vector2(sin(s[1]), cos(s[1])) * z
func to(v: Vector2) -> void: g.respawn(v); await wait(50)
func buried() -> int: return A.list.filter(func(b): return b.d < 140 and C.hits(b.x, b.z, .12, b.y + .7).size() > 0).size()
func pen() -> void:
	var kinds := {}; var stuck := 0; var esc := 0; var moved := 0.0; var float_ := 0
	for n in [1, 9, 17, 25, 33, 41]:
		await to(spot(side("pasture", n), 26)); var l: Array = A.list.filter(func(b): return b.k < 2 and b.herd.get("pen", false)); var p := l.map(func(b): return Vector2(b.x, b.z)); for b in l: kinds[b.k] = true
		await wait(900)
		for i in l.size(): moved += p[i].distance_to(Vector2(l[i].x, l[i].z)); esc += int(not A._in(l[i].herd, l[i].x, l[i].z)); float_ += int(absf(l[i].y - C.ground(l[i].x, l[i].z)) > .35)
		stuck += buried()
	ok(kinds.size() == 2, "소와 말이 모두 있음"); ok(moved > 20, "돌아다님 %.0fm" % moved); ok(esc == 0, "울타리 밖으로 나간 것 %d" % esc); ok(stuck == 0, "벽에 낀 것 %d" % stuck); ok(float_ == 0, "땅에서 뜬 것 %d" % float_)
	A.spook(g.px, g.pz, 80); await wait(400); var l: Array = A.list.filter(func(b): return b.k < 2 and b.herd.get("pen", false)); ok(l.all(func(b): return b.d > 140 or A._in(b.herd, b.x, b.z)), "놀라도 울타리 안에 있음"); ok(buried() == 0, "놀라서 벽에 낀 것 %d" % buried()); l.sort_custom(func(p, q): return p.d < q.d)
	for n in [2, 3, 4, 5, 6, 7, 8]:
		l = A.list.filter(func(q): return q.k == 0 and q.herd.get("pen", false) and q.d < 60)
		if l.is_empty(): await to(spot(side("pasture", n), 26))
	var b = l[0]; g.me.down = 0.0; g.me.x = b.x + .5; g.me.z = b.z; g.px = g.me.x; g.pz = g.me.z; await wait(8); ok(A.label() == "쓰다듬기", "쓰다듬기 %s %.1f %s %.1f" % [b.st, b.d, [g.car, g.me.inside, g.me.down, g.stars, b.pal, b.down, b.k, b.dead], g.me.speed]); A.use(); await wait(3); ok(l.any(func(q): return q.pal > 0) and A.pets == 1, "쓰다듬음"); ok(Vector2(b.x - g.me.x, b.z - g.me.z).length() > .4, "몸을 뚫고 지나가지 않음")
func deer() -> void:
	var n := 0; var ran := 0; var sum := 0
	for a in range(-20, 21):
		for e in range(-20, 21):
			var w: Array = A.wild_at(Vector2i(a, e)); if w.is_empty() or w[0] != 2 or g.hunt.leg_of(Vector2i(a, e)) >= 0: continue
			sum += 1; if sum % 90 or n >= 3: continue
			await to(w[1] + Vector2(70, 0)); if not A.herds.has(Vector2i(a, e)): continue
			n += 1; var l: Array = A.herds[Vector2i(a, e)].l; var c: Vector2 = Vector2(l[0].x, l[0].z); n += 0; g.me.x = c.x + 5; g.me.z = c.y; g.px = g.me.x; g.pz = g.me.z; for q in 90: g.me.speed = 5.0; await physics_frame
			await wait(150); ran += int(Vector2(l[0].x, l[0].z).distance_to(c) > 12)
	ok(sum > 100, "섬에 사는 야생 무리 %d" % sum); ok(n > 0 and ran == n, "가까이 가면 달아남 %d/%d" % [ran, n])
func dog() -> void:
	var s := side("farm", 5); await to(spot(s, 19)); var l: Array = A.list.filter(func(b): return b.k == 4 and b.own == null); ok(l.size() > 0, "농가의 개"); if l.is_empty(): return
	l.sort_custom(func(p, q): return p.d < q.d); await wait(240); ok(l[0].d < 4, "다가옴 %.1fm" % l[0].d); A.use(); var o := Vector2(g.px, g.pz); g.me.x += 9; g.px = g.me.x; await wait(200); ok(l[0].d < 4, "따라옴 %.1fm" % l[0].d)
	await to(load("res://scripts/town.gd").start); var p = null
	for q in g.people.list: if q.id >= 0 and not q.inside and q.kind == "ped": p = q; break
	if p == null: ok(false, "사람이 없음"); return
	p.why = "dog"; A._walkers(); var d = A.list[-1]; ok(d.own == p, "산책 나온 개"); await wait(400); ok(d.gone or d.own != p or Vector2(d.x - p.x, d.z - p.z).length() < 2.2, "주인 곁을 걸음")
func harm() -> void:
	await to(spot(side("pasture", 9), 26)); var b = A.list.filter(func(q): return q.k < 2)[0]; g.fight.give("pistol", 60); var hp: float = b.hp; g.me.x = b.x + 8; g.me.z = b.z; g.px = g.me.x; g.pz = g.me.z; var pos := Vector2(b.x, b.z)
	g.fight.shoot(g.me, atan2(b.x - g.me.x, b.z - g.me.z), 40, 30); ok(b.hp < hp, "총에 맞음 %.0f → %.0f" % [hp, b.hp]); await wait(30); ok(b.st == "run", "달아남"); A.hit(b, 999, g.px, g.pz); await wait(60); ok(b.dead and b.fall >= 1, "쓰러짐")
	var r := RandomNumberGenerator.new(); var s := side("farm", 3); await to(spot(s, 24)); var c = g.cars.make("sedan", g.px, g.pz, 0.0, "park"); g._enter(c); await wait(2); var q = A.make(2, c.x + sin(c.yaw) * 7, c.z + cos(c.yaw) * 7, r); q.herd = {}; c.vx = sin(c.yaw) * 18; c.vz = cos(c.yaw) * 18; var h: float = c.hp; await wait(40); ok(q.dead, "차에 치인 사슴"); ok(c.hp < h, "차도 상함 %.0f" % (h - c.hp))
	var d = A.make(4, c.x + sin(c.yaw) * 5, c.z + cos(c.yaw) * 5, r); d.herd = {}; A.hit(d, 999, 0, 0); ok(not d.dead and d.down > 0, "개는 넘어지기만 함"); await wait(240); ok(d.down <= 0 and d.fall == 0, "다시 일어남")
func roam() -> void:
	var mx := 0; var t := 0; var worst := 0; for n in 24: await to(spot(side(["pasture", "farm", "glade"][n % 3], 2 + n), 25)); mx = maxi(mx, A.list.size()); for i in 30: var u := Time.get_ticks_usec(); A.tick(1 / 60.0); u = Time.get_ticks_usec() - u; t += u; worst = maxi(worst, u)
	ok(mx < 70, "한꺼번에 가장 많을 때 %d마리" % mx); ok(t / 720 < 1500, "한 번에 %.2fms, 가장 오래 %.1fms" % [t / 720000.0, worst / 1000.0]); await to(load("res://scripts/town.gd").start); await wait(60); ok(A.herds.size() < 6, "떠나면 사라짐 %d" % A.list.size())
