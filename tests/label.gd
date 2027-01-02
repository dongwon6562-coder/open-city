extends SceneTree
## 일꾼 스레드에서 글자 간판(Label3D)을 만드는 것이 위험한지 본다. Label3D는 글자를 바꾸는 순간 "나중에 그려라"를 메인 스레드에 맡겨서, 만드는 중인 것을 메인이 함께 만진다. 정식판에서 69만 개를 만들어도 꺼지지는 않았지만 ThreadSanitizer는 부딪힘 20건을 잡았다. 그래서 게임은 메인에서만 만든다(builder.gd write): -- 초 (두 번째 인수가 있으면 메인에서만 만든다)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var end := Time.get_ticks_msec() + int(OS.get_cmdline_user_args()[0]) * 1000; var safe := OS.get_cmdline_user_args().size() > 1; var n := 0; var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	while Time.get_ticks_msec() < end:
		var outs := []; var jobs := []
		for w in 3:
			var out := []; outs.append(out)
			if safe: _make(out, font)
			else: jobs.append(WorkerThreadPool.add_task(_make.bind(out, font)))
		while jobs.any(func(j: int) -> bool: return not WorkerThreadPool.is_task_completed(j)): await process_frame
		for j: int in jobs: WorkerThreadPool.wait_for_task_completion(j)
		for o: Array in outs: for t: Label3D in o: root.add_child(t); t.queue_free()
		await process_frame; n += 120
	print("결과 모두 통과: 간판 %d개" % n); quit()
func _make(out: Array, font: Font) -> void:
	for i in 40:
		var t := Label3D.new(); t.text = "HARBOR FREIGHT %d" % i; t.font = font; t.font_size = 96; t.pixel_size = .01; t.outline_size = 0; t.shaded = true; t.double_sided = false; t.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		t.modulate = Color("#cfc8b6"); t.visibility_range_end = 160; out.append(t)
