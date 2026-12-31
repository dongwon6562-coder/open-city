extends SceneTree
## 섬 전체 점검. godot --headless --path . --fixed-fps 60 -s tests/outskirts.gd --
##   dump 폴더 몫/몇  : 도시 밖 조각을 만들어 모양을 적는다. python3 tools/floating.py 폴더 가 떠 있는 것과 묻힌 것을 찾는다
##   road 몫/몇       : 모든 길의 두 차로를 4m마다 훑어 막는 것과 턱을 찾는다
##   trail            : 산길과 말 타고 갈 만한 곳에서 막는 것을 찾는다
##   drive 씨앗       : 도시 밖 길을 차의 두뇌로 60초씩 달려 본다. 멈추거나 길을 벗어나면 실패
##   cuts             : 흙길 지름길과 경주장을 끝까지 달리고 둔덕에서 뜨는지 본다
##   sail             : 섬 둘레 바다를 보트 크기로 한 바퀴 훑어 걸리는 것을 찾는다
##   box              : 보이는 범위가 섬 끝까지 덮는지
##   look 폴더 자리,…  : (그림) 자리에서 여덟 방향을 찍는다. 자리 = x_z
var g; var C; var W; var bad := 0
func ok(c: bool, s: String) -> void: print("통과 " if c else "실패 ", s); bad += 0 if c else 1
func _initialize() -> void: _run.call_deferred()
func _part(s: String) -> Array: var q := s.split("/"); return [int(q[0]), int(q[1])]
func _run() -> void:
	var a := OS.get_cmdline_user_args(); C = root.get_node("City"); W = load("res://scripts/world.gd"); root.get_node("Sfx").enabled = false; seed(7)
	DirAccess.remove_absolute("user://save.json")
	g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); g.set_physics_process(false); g.hud.visible = false
	match a[0]:
		"dump": _dump(a[1], _part(a[2]))
		"road": await _road(_part(a[1]))
		"trail": await _trail()
		"drive": await _drive(int(a[1]))
		"cuts": await _cuts()
		"sail": await _sail()
		"box": # 늘 움직이는 여럿 묶음은 섬 네 모서리와 바다까지 보여야 한다
			var G = load("res://scripts/geo.gd"); var n := 0
			for m in root.find_children("*", "MultiMeshInstance3D", true, false):
				for b: AABB in [m.multimesh.custom_aabb, m.custom_aabb]:
					if b.size.x > 3000: n += 1; ok(b.has_point(Vector3(W.X0 - 400, 0, W.Z0 - 400)) and b.has_point(Vector3(W.X0 + W.SPAN + 400, 0, W.Z0 + W.SPAN + 400)), "%s 넓은 범위 %s" % [m.get_parent().name, b]) if not b.has_point(Vector3(W.X0 - 400, 0, W.Z0 - 400)) else null
			ok(n >= 5 and G.ALL.has_volume(), "넓은 묶음 %d개" % n)
		"look": await _look(a[1], a[2].split(","), float(a[3]) if a.size() > 3 else 11.0)
	print("모두 통과" if bad == 0 else "실패 %d" % bad); quit(1 if bad else 0)

func _dump(dir: String, part: Array) -> void:
	var B = load("res://scripts/builder.gd"); var n := 0; var R0 := 1500.0; var known := {}
	if part[0] == 0: var f := FileAccess.open(dir + "/land.bin", FileAccess.WRITE); f.store_buffer(W.hgt.to_byte_array())
	var f := FileAccess.open("%s/c%d.bin" % [dir, part[0]], FileAccess.WRITE); var t0 := Time.get_ticks_msec()
	for cx in range(floori((W.X0 + R0) / 150.0), ceili((W.X0 + W.SPAN + R0) / 150.0)): for cz in range(floori((W.Z0 + R0) / 150.0), ceili((W.Z0 + W.SPAN + R0) / 150.0)):
		if not W.has_land(Vector2i(cx, cz)): continue
		n += 1; if n % part[1] != part[0]: continue
		var b = B.make_chunk(cx, cz, false)
		for m in b.root.get_children():
			if m is MultiMeshInstance3D:
				var me: Mesh = m.multimesh.mesh; var id := me.get_instance_id()
				if not known.has(id):
					known[id] = known.size(); var P := PackedVector3Array()
					for s in me.get_surface_count(): P.append_array(me.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
					f.store_32(3); f.store_32(known[id]); f.store_pascal_string(me.resource_path.get_file() if me.resource_path else str(me.resource_name)); f.store_32(P.size()); f.store_buffer(P.to_byte_array())
				f.store_32(2); f.store_32(known[id]); f.store_32(m.multimesh.instance_count)
				for i in m.multimesh.instance_count: var t: Transform3D = m.global_transform * m.multimesh.get_instance_transform(i) if m.is_inside_tree() else m.transform * m.multimesh.get_instance_transform(i); f.store_buffer(PackedVector3Array([t.basis.x, t.basis.y, t.basis.z, t.origin]).to_byte_array())
			elif m is MeshInstance3D and m.mesh:
				var mat = m.material_override if m.material_override else m.mesh.surface_get_material(0)
				if mat == C._mats.ground: continue
				var nm := "?"; for k in C._mats: if C._mats[k] == mat: nm = k
				for s in m.mesh.get_surface_count():
					var A: Array = m.mesh.surface_get_arrays(s); var P: PackedVector3Array = m.transform * (A[Mesh.ARRAY_VERTEX] as PackedVector3Array); var I = A[Mesh.ARRAY_INDEX]; if I == null: I = PackedInt32Array(range(P.size()))
					f.store_32(1); f.store_pascal_string(nm); f.store_32(P.size()); f.store_buffer(P.to_byte_array()); f.store_32(I.size()); f.store_buffer(PackedInt32Array(I).to_byte_array())
		f.store_32(9); f.store_32(cx + 1000); f.store_32(cz + 1000); b.root.free()
	f.store_32(0); print("조각 %d개 %d초" % [n / part[1], (Time.get_ticks_msec() - t0) / 1000])

## 차 크기로 두 차로를 훑는다. 가로등이나 표지판처럼 차가 부수고 가는 것은 뺀다
func _road(part: Array) -> void:
	var n := 0; var hit := {}; var L := 0.0
	for e in W.edges:
		if e.i % part[1] != part[0] or e.len < 12: continue
		var last := Vector2(1e9, 1e9); n += 1; L += e.len; var s := 3.0
		while s < e.len - 3:
			var q: Array = e.at(s); var d: Vector2 = e.dir(s); var r := Vector2(-d.y, d.x); var y: float = e.y_at(s)
			if last.distance_to(q[0]) > 30: C.stream(q[0].x, q[0].y, true); last = q[0]; await process_frame
			for l: float in ([-e.lane(), e.lane()] if not e.one else [0.0]):
				var v: Vector2 = q[0] + r * l; var gy: float = C.ground(v.x, v.y, y + .3)
				for h in C.hits(v.x, v.y, .95, gy + .3):
					if h[3].prop: continue
					if h[2] > .02: var k := "%d" % e.i; if not hit.has(k): hit[k] = [e, s, l, h[2], v, 0]
					if h[2] > .02: hit["%d" % e.i][5] += 1; break
				var g2: float = C.ground(v.x + d.x * 1.5, v.y + d.y * 1.5, gy + .3); var big := maxf(absf(g2 - gy) - .75, absf(gy - y) - 1.2)
				if big > 0:
					var k := "h%d" % e.i
					if not hit.has(k): hit[k] = [e, s, l, big, v, 0]
					hit[k][5] += 1; if big > hit[k][3]: hit[k] = [e, s, l, big, v, hit[k][5]]
			s += 4.0
	for k in hit.keys(): # 도심 공사장(works.gd)은 일부러 한 차로를 막는다. 길 끝의 한두 곳은 난간과 이어지는 자리
		var h: Array = hit[k]; if k[0] != "h" and not W.out(h[4].x, h[4].y) and h[3] < .8 or h[5] <= 2 and minf(h[1], h[0].len - h[1]) < 16 or h[3] < .5 and k[0] == "h": hit.erase(k)
	for k in hit: var h: Array = hit[k]; print("  %s %s길 %d번(%s%s) s %.0f/%.0f 차로 %.1f: %.2fm, (%.0f, %.0f) %s, %d곳" % ["높이" if k[0] == "h" else "막힘", "밖 " if W.out(h[4].x, h[4].y) else "도시 ", h[0].i, h[0].k, " 흙" if h[0].dirt else "", h[1], h[0].len, h[2], h[3], h[4].x, h[4].y, W.place_name(h[4].x, h[4].y), h[5]])
	ok(hit.is_empty(), "길 %d개 %.0fkm를 훑음, 걸리는 길 %d" % [n, L / 1000, hit.size()])

func _trail() -> void:
	var L := 0.0
	for T in W.trails:
		var last := Vector2(1e9, 1e9); var w := 0; var steep := 0.0; var sea := 0; var at := Vector2.ZERO
		for i in T.size() - 1:
			var m := ceili(T[i].distance_to(T[i + 1]) / 1.5); L += T[i].distance_to(T[i + 1])
			for q in m:
				var v: Vector2 = T[i].lerp(T[i + 1], float(q) / m); var v2: Vector2 = T[i].lerp(T[i + 1], float(q + 1) / m)
				if last.distance_to(v) > 30: C.stream(v.x, v.y, true); last = v; await process_frame
				var y: float = C.ground(v.x, v.y); steep = maxf(steep, absf(C.ground(v2.x, v2.y) - y) / v.distance_to(v2)); if y < 0: sea += 1
				if not C.hits(v.x, v.y, .6, y + .3).filter(func(h): return h[3].prop == null and h[2] > .05).is_empty(): w += 1; at = v
		ok(w < 1 and sea == 0 and steep < 1.1, "산길 (%.0f, %.0f) %s: 막힘 %d %s, 물 %d, 가장 가파름 %.2f" % [T[0].x, T[0].y, W.place_name(T[0].x, T[0].y), w, at if w else "", sea, steep])
	print("산길 %d개 %.1fkm" % [W.trails.size(), L / 1000])

## 자리마다 두 쪽에서 찍는다. 자리 = x_z 또는 x_z_높이
func _look(dir: String, l: PackedStringArray, far: float) -> void:
	g.hour = 12.0; g.weather.set_kind("clear", true); g.cam.attributes = null; root.disable_3d = true; g.process_mode = Node.PROCESS_MODE_DISABLED; var c := Camera3D.new(); root.add_child(c); c.far = 6000; c.fov = 60; c.current = true
	for t in l:
		var v := t.split("_"); var x := float(v[0]); var z := float(v[1]); C.stream(x, z, true); C.stream(x, z, true)
		for i in 60: C.stream(x, z); await process_frame
		var y: float = maxf(W.land(x, z), 0) + (float(v[2]) if v.size() > 2 else 1.0)
		for k in 2:
			var yaw := .7 + k * 2.1; var at := Vector3(x + sin(yaw) * far, 0, z + cos(yaw) * far); at.y = maxf(y + far * .22, W.land(at.x, at.z) + 1.6); c.global_position = at; c.look_at(Vector3(x, y, z)); C.root.visible = true; root.disable_3d = false
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [dir, t, k])
		root.disable_3d = true

func _drive(sd: int) -> void:
	seed(sd); var l: Array = W.edges.filter(func(e): return e.k in ["st", "main"] and e.len > 60 and W.out(e.p[0].x, e.p[0].y) and W.out(e.p[-1].x, e.p[-1].y)); var fixed := [1788, 1831, 1907, 1711, 1924, 1925, 1926, 1927]; var km := 0.0
	for q in 10:
		var e = W.edges[fixed[(sd * 10 + q) % fixed.size()]] if q < 4 else l.pick_random(); var dr := 1.0 if q % 2 else -1.0; var at: float = e.len * (.5 if q >= 4 else .25)
		var p = g.cars.lane_at(e, dr, at if dr > 0 else e.len - at, e.lane()); C.stream(p[0].x, p[0].y, true); var c = g.cars.make(["sedan", "suv", "truck", "sport"][q % 4], p[0].x, p[0].y, atan2(p[1].x, p[1].y), "traffic", "", e.y_at(at) + .3); g.cars.list.assign([c]); c.driver = true; c.e = e; c.s = at if dr > 0 else e.len - at; c.dr = dr; g.cars._pick_next(c); g.car = null
		var still := 0.0; var off := 0.0; var where := ""; var dist := 0.0; var hp: float = c.hp; var from: String = W.place_name(c.x, c.z)
		for n in 3600:
			g.px = c.x; g.pz = c.z; g.cars.drive_lane(c, 1 / 60.0); g.cars.step(c, 1 / 60.0); dist += absf(c.speed()) / 60; if c.gone: break
			if absf(c.speed()) < .3: still += 1 / 60.0
			if W.on_way(c.x, c.z, c.y).is_empty() and W.sdf(c.x, c.z) > .8: off += 1 / 60.0; where = "(%.0f, %.0f)" % [c.x, c.z]
			if n % 30 == 0: C.stream(c.x, c.z, true); C.update_signals(.5)
			if n % 200 == 0: await process_frame
		km += dist / 1000; ok(dist > 200 and still < 25 and off < 1.5 and hp - c.hp < 8, "%s → %s 길 %d(%s%s): %.0fm, 멈춤 %.0f초, 길 밖 %.1f초 %s, 부서짐 %.0f" % [from, W.place_name(c.x, c.z), e.i, e.k, " 흙" if e.dirt else "", dist, still, off, where, hp - c.hp])
	print("달린 거리 %.1fkm" % km)

func _sail() -> void:
	var mid := Vector2(W.X0 + W.SPAN / 2, W.Z0 + W.SPAN / 2); var n := 0; var hit := 0; var last := Vector2(1e9, 1e9); var gap := 0
	for k in 3600:
		var u := Vector2.from_angle(k * TAU / 3600); var r := 7000.0
		while r > 300 and W.land((mid + u * r).x, (mid + u * r).y) < -2.4: r -= 12
		var v := mid + u * (r + 24); n += 1
		if maxf(absf(v.x - mid.x), absf(v.y - mid.y)) > W.SPAN / 2 + 420: gap += 1; continue
		if last.distance_to(v) > 60: C.stream(v.x, v.y, true); last = v; if n % 4 == 0: await process_frame
		if W.land(v.x, v.y) > -1.2: continue
		for h in C.hits(v.x, v.y, 1.6, W.SEA + .3):
			if h[2] > .05: hit += 1; print("  걸림 (%.0f, %.0f) %.1fm %s" % [v.x, v.y, h[2], W.place_name(v.x, v.y)]); break
	ok(gap == 0, "섬 둘레에 배가 다닐 바다가 끊긴 곳 %d" % gap); print("걸린 곳 %d / %d (부두와 배는 걸리는 것이 맞다)" % [hit, n])

func _cuts() -> void:
	var J = load("res://scripts/jobs.gd")
	for c in W.cuts + W.rings:
		var P: PackedVector2Array = c.p; var j := 3; var d := (P[4] - P[3]).normalized(); C.stream(P[3].x, P[3].y, true); var k = g.cars.make("suv", P[3].x, P[3].y, atan2(d.x, d.y), "player"); g.cars.list.assign([k]); g.car = k; k.driver = true; var t := 0.0; var air := 0.0; var fly := 0.0; var hp: float = k.hp; var dirt := 0; var n := 0
		while j < P.size() - 4 and t < 200:
			while j < P.size() - 4 and P[j].distance_to(Vector2(k.x, k.z)) < 9: j += 1
			var an: float = g.cars._aim(k, P[j]); var b := absf((P[mini(j + 4, P.size() - 1)] - P[j]).angle_to(P[j] - P[j - 3])); g.px = k.x; g.pz = k.z; k.on = load("res://scripts/feel.gd").ground(k.x, k.z, k.y)
			k.st = clampf(an * 2.2, -1, 1); g.cars._throttle(k, 21.0 if b < .25 and absf(an) < .3 else 9.0, k.speed(), 1 / 60.0); g.cars.step(k, 1 / 60.0); t += 1 / 60.0; n += 1; dirt += int(k.on == 1); fly += float(not k.grounded) / 60; air = maxf(air, k.air if not k.grounded else 0.0)
			if n % 30 == 0: C.stream(k.x, k.z, true)
			if n % 200 == 0: await process_frame
		ok(j >= P.size() - 4 and hp - k.hp < 25 and dirt > n * .75 and (c.hop.is_empty() or air > .15), "%s (%.0f, %.0f) %d점 %.0f초, 흙길 %d%%, 둔덕 %d개 한 번에 가장 오래 뜬 시간 %.2f초(모두 %.1f초), 부서짐 %.0f" % ["경주장" if c in W.rings else "지름길", P[0].x, P[0].y, P.size(), t, dirt * 100 / maxi(n, 1), c.hop.size(), air, fly, hp - k.hp])
