extends SceneTree
## 멀리 옮겨 다녀도 조각과 메모리가 쌓이지 않는지: godot --headless --path . -s tests/leak.gd
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	seed(3); root.get_node("Sfx").enabled = false; var C = root.get_node("City"); var W = load("res://scripts/world.gd")
	DirAccess.remove_absolute("user://save.json")
	var g = load("res://main.tscn").instantiate(); root.add_child(g); for i in 3: await process_frame
	g.start()
	for v in [Vector2.ZERO, Vector2(620, -6720), Vector2(-2300, -6000), Vector2(2900, -1750), Vector2(150, 1160), Vector2(90, 330), Vector2(620, -6720)]:
		g.respawn(v); var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 3500: await process_frame
		print(v, " 조각 ", C.live.size(), " 자세한 ", C.live.values().filter(func(e): return e.full).size(), " 마디 ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " 메모리 %.0fMB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6), " 먼 ", C.live.keys().filter(func(k): return C._gap(k, g.px, g.pz) > C.FAR + 150).size())
	var far: int = C.live.keys().filter(func(k): return C._gap(k, g.px, g.pz) > C.FAR + 400).size(); print("실패" if far or Performance.get_monitor(Performance.OBJECT_COUNT) > 45000 else "통과"); quit()
