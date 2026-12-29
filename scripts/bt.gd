extends Node
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	var a := Time.get_ticks_msec(); get_node("/root/Sfx").enabled = false; var g = load("res://main.tscn").instantiate(); get_tree().root.add_child(g); g.auto_quality = false; var t := Time.get_ticks_msec(); var b := t; var L := []; var n := 0
	while g.ready_k < 1 and Time.get_ticks_msec() < 200000: await get_tree().process_frame; var d := Time.get_ticks_msec() - t; t += d; n += 1; if d > 700: L.append("%.1f(%d%%)" % [d / 1000.0, int(g.ready_k * 100)])
	var r := t; g.start(); var M := []; var k := 0
	while t - r < 14000: await get_tree().process_frame; var d := Time.get_ticks_msec() - t; t += d; k += 1; if d > 200: M.append("%.2f" % (d / 1000.0))
	print("달리기 굽기=%s 엔진 %.1f 장면 %.1f 준비 %.1f 모두 %.1f초 | 준비 화면 %d장, 0.7초 넘게 멈춤 %s | 시작 뒤 14초 화면 %d장, 0.2초 넘게 %s" % [OS.has_feature("shader_baker"), a / 1000.0, (b - a) / 1000.0, (r - b) / 1000.0, r / 1000.0, n, " ".join(L), k, " ".join(M)]); get_tree().quit()
