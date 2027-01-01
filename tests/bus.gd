extends SceneTree
## 소리 통로를 만들고 지우는 일이 소리 내는 스레드와 부딪히지 않는지: -s tests/bus.gd -- 초 [raw]
## raw는 엔진의 add_bus를 잠그지 않고 그대로 부른다(Godot 4.8에서는 드물게 메모리가 망가진다). 아니면 게임의 Sfx._bus
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var t0 := Time.get_ticks_msec(); var n := 0; var S = root.get_node("Sfx"); var raw := a.size() > 1 and a[1] == "raw"
	while Time.get_ticks_msec() - t0 < int(a[0]) * 1000:
		for i in 40:
			if raw: var b := AudioServer.bus_count; AudioServer.add_bus(b); AudioServer.set_bus_name(b, "x%d" % i); AudioServer.set_bus_send(b, "World")
			else: S._bus("x%d" % i, "World")
			n += 1
		await process_frame
		AudioServer.lock()
		for i in 40: AudioServer.remove_bus(AudioServer.bus_count - 1)
		AudioServer.unlock()
	print("결과 모두 통과  통로 %d" % n); quit()
