extends SceneTree
## 엔진의 "처음 실행" 부딪힘을 일부러 낸다 (Godot 4.8의 gdscript_vm.cpp OPCODE_OPERATOR). 정식판에서 꺼지면 엔진에 고장이 있는 것이다: -- 번 스레드수(1이면 멀쩡해야 한다)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var n := int(OS.get_cmdline_user_args()[0]); var w := int(OS.get_cmdline_user_args()[1]); var body := ""
	for i in 60: body += "\tx = x + b\n\ty = y + c\n\tif x.length() > 200: x = b\n\tif y.size() > 40: y = c\n"
	for i in n:
		var s := GDScript.new(); s.source_code = "extends RefCounted\nstatic func go(b, c):\n\tvar x = b\n\tvar y = c\n" + body + "\treturn x.length() + y.size()\n"; s.reload()
		var g := WorkerThreadPool.add_group_task(func(_k): s.go("abcdefgh" + str(_k), [1, 2, "세" + str(_k)]), 4, w, true); WorkerThreadPool.wait_for_group_task_completion(g)
	print("결과 모두 통과 %d" % n); quit()
