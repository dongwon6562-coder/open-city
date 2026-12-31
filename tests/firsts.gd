extends SceneTree
## 도심을 달리며 재질과 그림이 처음 화면에 들어오는 자리를 적는다(멈칫의 원인 찾기): godot --headless --path . --fixed-fps 60 -s tests/firsts.gd
var g; var W = load("res://scripts/world.gd"); var seen := {}
func _initialize() -> void: DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); _run.call_deferred()
func _mats(n: GeometryInstance3D) -> Array:
	var o := []; if n.material_override: return [n.material_override]
	var m: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null; if m == null: return o
	for s in m.get_surface_count(): var q = n.get_surface_override_material(s) if n is MeshInstance3D and n.get_surface_override_material(s) else m.surface_get_material(s); if q: o.append(q)
	return o
func _what(n: GeometryInstance3D, m: Material) -> String:
	var t := ""; if m is BaseMaterial3D: for k in ["albedo_texture", "normal_texture", "emission_texture"]: if m.get(k): t += " %s %s" % [m.get(k).resource_path.get_file() if m.get(k).resource_path else m.get(k).get_class(), m.get(k).get_size()]
	return "%s 색 %s%s 점 %d 투명 %s" % [n.name if n is MultiMeshInstance3D else n.mesh.resource_path.get_file(), m.albedo_color.to_html() if m is BaseMaterial3D else "-", t, n.multimesh.visible_instance_count if n is MultiMeshInstance3D else n.mesh.surface_get_array_len(0) if n.mesh is ArrayMesh else 0, m.transparency if m is BaseMaterial3D else "-"]
func _run() -> void:
	var C = root.get_node("City"); root.get_node("Sfx").enabled = false; g.auto_quality = false; for i in 5: await process_frame
	g.start(); g.weather.set_kind("clear", true); g.hour = 15.0; g._set_env(); var K = g.cars; g.shops.max_hp = 1e9; g.health = 1e9; var e = null
	for q in W.edges: if q.k == "main" and q.len > 200 and (e == null or q.at(q.len / 2)[0].length() < e.at(e.len / 2)[0].length()): e = q
	var l = K.lane_at(e, 1.0, 40, 3.0); g.respawn(l[0]); for i in 60: await process_frame
	var c = K.make("sport", l[0].x, l[0].y, 0, "flee"); c.y = e.y_at(40); c.yaw = atan2(l[1].x, l[1].y); g.me.x = c.x; g.me.z = c.z; g.px = c.x; g.pz = c.z; K.join_lane(c); g.car = c; g.me.hidden = true; c.driver = true; c.mission = true
	physics_frame.connect(func(): c.mode = "flee"; K.drive_lane(c, 1 / 60.0); c.mode = "player"; g.hud.steer = c.st; g.hud.gas = c.thr; g.hud.brake = c.brake)
	for f in 1100:
		await process_frame; c.hp = 100
		if f % 4: continue
		var pl: Array[Plane] = g.cam.get_frustum(); var eye: Vector3 = g.cam.global_position; var new := []
		for n: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			if not n.is_visible_in_tree(): continue
			var b: AABB = n.global_transform * n.get_aabb(); var mid := b.get_center(); var r := b.size.length() / 2; var d := eye.distance_to(mid); if n.visibility_range_end > 0 and d > n.visibility_range_end + r or n.visibility_range_begin > d + r: continue
			if n is MultiMeshInstance3D and n.multimesh.visible_instance_count == 0: continue
			var out := false
			for p in pl: # 상자의 가장 안쪽 귀퉁이까지 화면 밖인가
				if p.distance_to(b.position + b.size * Vector3(float(p.normal.x < 0), float(p.normal.y < 0), float(p.normal.z < 0))) > 0: out = true; break
			if out: continue
			for m in _mats(n):
				if seen.has(m.get_rid()): continue
				seen[m.get_rid()] = true; new.append("%s %s@%.0fm" % [m.resource_path.get_file() if m.resource_path else m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else m.get_class(), _what(n, m), d])
		if new.size() and f > 20: print("%d (%.0f, %.0f) %d개 %s" % [f, c.x, c.z, new.size(), new.slice(0, 9)])
	quit()
