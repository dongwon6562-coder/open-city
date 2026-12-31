extends SceneTree
## 밤의 불빛: 가로등, 가게, 전광판, 자동차가 칸에 제대로 적히는지, 낮과 실내에서는 꺼지는지, 얼마나 걸리는지
var bad := 0
func ok(v: bool, s: String) -> void: print("통과 " if v else "실패 ", s); bad += 0 if v else 1
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	DirAccess.remove_absolute("user://save.json")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); root.get_node("Sfx").enabled = false; for q in 12: await process_frame
	g.start(); var L = load("res://scripts/lamps.gd"); g.weather.set_kind("clear", true)
	for v: Vector2 in [Vector2(40, 60), Vector2(-104, -214), Vector2(-20, -60)]:
		g.hour = 22.0; g._set_env(); g.respawn(v)
		for q in 900:
			await process_frame; OS.delay_msec(2)
			if q > 60 and L._ver == root.get_node("City").ver and L.o.distance_to(v) < 400: break
		var st := 0; var mv := 0; var half: int = L._cell.size() / 3
		for q in half: st += int(L._cell[q] > 0); mv += int(L._cell[half + q] > 0)
		var c := Vector2i((Vector2(g.px, g.pz) - L.o) / 8.0); ok(c.x > 12 and c.y > 12 and c.x < 36 and c.y < 36, "%s 내가 격자 가운데쯤에 있음 %s" % [v, c])
		ok(L._n > 40 and st > 400, "서 있는 불빛 %d개, 칸 %d, 넘침 %d, 뒤에서 %dms" % [L._n - 1, st, L.dropped, L.took]); ok(mv > 10, "움직이는 불빛 칸 %d" % mv); ok(L._was["lamp_o"].z > .9, "켜짐")
		var top := 0.0; for q in L._data: ok(is_finite(q), "수가 아님") if not is_finite(q) else null; top = maxf(top, absf(q))
		ok(L.bright > 300, "가게 앞 밝은 칸 %d" % L.bright)
		var dyn := []; var t0 := Time.get_ticks_usec(); for q in 100: dyn.clear(); g.cars.lights(dyn, 1.0)
		var t1 := Time.get_ticks_usec(); for q in 100: L.tick(.016, 1.0, g.cam.global_position, -g.cam.global_basis.z, true, dyn, 1.0)
		print("  차 불빛 모으기 %.2fms, 넣기 %.2fms (비 올 때, 움직이는 불빛 %d)" % [(t1 - t0) / 1e5, (Time.get_ticks_usec() - t1) / 1e5, dyn.size()])
	g.hour = 13.0; g._set_env(); for q in 5: await process_frame
	ok(L._was["lamp_o"].z < .01, "낮에는 꺼짐"); g.hour = 22.0; g._set_env(); g.me.inside = true; g._lights(.016); ok(L._was["lamp_o"].z < .01, "실내에서는 꺼짐"); g.me.inside = false
	print("끝남 실패 %d" % bad); quit()
