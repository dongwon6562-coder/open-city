extends SceneTree
## 벽 속에 들어가지 않는지: 건물이 맞붙은 구석으로 사람을 밀고, 벽에 숨어 미끄러지고, 벽 속에 넣어 두면 나오는지 본다
var g; var C; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	seed(4); C = root.get_node("City"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.start(); for i in 20: await physics_frame
	var inn := {me = 0, foe = 0, cover = 0}; var n := {me = 0, foe = 0, cover = 0}; var out := 0; var put := 0; var where := []
	for spot: Vector2 in [Vector2(-296, 385), Vector2(40, -200), Vector2(-250, 300), Vector2(300, 100), Vector2(-600, -300)]:
		C.stream(spot.x, spot.y, true); g.px = spot.x; g.pz = spot.y; g.me.x = spot.x; g.me.z = spot.y; g.me.y = C.ground(spot.x, spot.y)
		var foe = g.people.make("foe", spot.x, spot.y); var F := {}
		for a in range(-2, 3): for b in range(-2, 3): for k in C.grid.get(Vector2i(floori(spot.x / C.CELL) + a, floori(spot.y / C.CELL) + b), []): if k.r <= 0 and not k.off and k.h - k.y0 > 2.5: F[k] = true
		var L := F.keys(); L.shuffle()
		for k in L.slice(0, 60):
			for who in [g.me, foe]:
				var v := Vector2.ZERO; var y := 0.0; var free := false
				for q in 12:
					var s := 1.0 if randf() < .5 else -1.0; var lx: float = s * (k.hx + .6) if q % 2 else randf_range(-k.hx, k.hx); var lz: float = randf_range(-k.hz, k.hz) if q % 2 else s * (k.hz + .6)
					v = Vector2(k.cx + lx * k.co + lz * k.si, k.cz - lx * k.si + lz * k.co); y = C.ground(v.x, v.y); free = not C.solid_at(v.x, v.y, y + .9, false); if free: break
				if not free: continue
				who.x = v.x; who.z = v.y; who.y = y; var key := "me" if who == g.me else "foe"; var d := (Vector2(k.cx, k.cz) - v).normalized().rotated(randf_range(-1.4, 1.4))
				for q in 90:
					if q % 30 == 29: d = d.rotated(randf_range(-.8, .8))
					g.people.move(who, d.x, d.y, 5.6, 1 / 60.0); who.y = g.people.floor_of(who); n[key] += 1
					if C.solid_at(who.x, who.z, who.y + .9, false): inn[key] += 1; where.append(Vector2(who.x, who.z)); break
			var c := Vector2(k.cx, k.cz); g.me.y = C.ground(c.x, c.y); if C.solid_at(c.x, c.y, g.me.y + .9, false) and minf(k.hx, k.hz) < 9: put += 1; g.me.x = c.x; g.me.z = c.y; g.people.move(g.me, 1, 0, 2, 1 / 60.0); out += 0 if C.solid_at(g.me.x, g.me.z, g.me.y + .9, false) else 1
		for F2 in g.cover.around(spot.x, spot.y, C.ground(spot.x, spot.y), 40): # 벽에 붙어 끝까지 미끄러지기
			if F2.car: continue
			var v: Vector2 = g.cover.stand(F2, 0.0); var y: float = C.ground(v.x, v.y); if not g.cover.room(v, y): continue
			for s: float in [-1.0, 1.0]:
				g.me.x = v.x; g.me.z = v.y; g.me.y = y; g.me.down = 0; g.me.air = false; g.cover.on = F2; g.cover.s = 0.0; g.cover.peek = 0; g.cover._leave = 0; var f: Vector2 = F2.t * s; g.cam_yaw = atan2(f.x, f.y); g.hud.stick = Vector2(0, -1); n.cover += 1
				for q in 240: g.cover.tick(1 / 60.0)
				if C.solid_at(g.me.x, g.me.z, g.me.y + .9, false): inn.cover += 1; where.append(Vector2(g.me.x, g.me.z))
				g.hud.stick = Vector2.ZERO; g.cover.leave()
		foe.gone = true
	print(n, inn, " 넣은 것 ", put, " 나온 것 ", out, " ", where.slice(0, 6)); ok(n.foe > 3000 and inn.foe == 0, "총 든 사람이 벽 속에 안 들어간다"); ok(inn.me == 0, "내가 벽 속에 안 들어간다"); ok(n.cover > 20 and inn.cover == 0, "숨어서 미끄러져도 벽 속에 안 들어간다"); ok(put > 10 and out >= put * .95, "벽 속에 있으면 나온다"); print("끝남 실패 %d" % bad); quit(bad)
