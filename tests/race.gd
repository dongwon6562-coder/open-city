extends SceneTree
## 거리를 뒤에서 만드는 일과 노는 일이 부딪히는지: -s tests/race.gd -- 초 씨앗 [겹칠 수] [bare|play]
## 조각을 쉬지 않고 여럿 겹쳐 만들고 곧바로 지운다. 메모리가 망가지면 정식판이 꺼진다 (드물게 나므로 여러 번 돌릴 것)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var sec := int(a[0]) if a.size() else 20; var n := int(a[2]) if a.size() > 2 else 3; seed(int(a[1]) if a.size() > 1 else 1)
	var City = root.get_node("City"); var W = load("res://scripts/world.gd"); var B = load("res://scripts/builder.gd"); var g = null; var bare := a.size() > 3 and a[3] == "bare"
	g = load("res://main.tscn").instantiate(); root.add_child(g); for i in 5: await physics_frame
	g.start(); g.health = 1e6; for i in 60: await physics_frame
	if bare: g.process_mode = Node.PROCESS_MODE_DISABLED
	var ks := []; for x in 110: for z in 110: if W.has_land(Vector2i(x, z)): ks.append(Vector2i(x, z))
	var jobs := []; var made := 0; var t0 := Time.get_ticks_msec(); var fr := 0
	while Time.get_ticks_msec() - t0 < sec * 1000:
		while jobs.size() < n:
			var k: Vector2i = ks[randi() % ks.size()]; var o := [null]; var lite := randf() < .5
			jobs.append([WorkerThreadPool.add_task(func() -> void: o[0] = B.make_chunk(k.x, k.y, lite), true), o])
		await physics_frame; fr += 1
		for j in jobs.duplicate():
			if WorkerThreadPool.is_task_completed(j[0]): WorkerThreadPool.wait_for_task_completion(j[0]); jobs.erase(j); made += 1; root.add_child(j[1][0].root); j[1][0].root.queue_free()
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j[0]); j[1][0].root.free()
	print("결과 모두 통과  조각 %d  화면 %d" % [made, fr]); quit()
