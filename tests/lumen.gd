extends SceneTree
## 화면 단계의 빛(lumen.gd)이 화질, 비, 실내, 물속에 맞춰 켜지고 꺼지는가: godot --headless --path . --fixed-fps 60 -s tests/lumen.gd
var g; var bad := 0
func ok(c: bool, t: String) -> void: print("통과 " if c else "실패 ", t); bad += int(not c)
func par(k: String, m = null) -> float: return float((m if m else g.lumen.mat).get_shader_parameter(k))
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	root.get_node("Sfx").enabled = false; seed(3); DirAccess.remove_absolute("user://save.json"); g = load("res://main.tscn").instantiate(); root.add_child(g); g.auto_quality = false; await process_frame; g.start(); var L = g.lumen; var V := root
	for i in 5: await process_frame
	g.set_quality(2); ok(L.visible and par("taps") == 8 and V.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA, "높음: 그늘 여덟 번, 매끈한 선")
	g.set_quality(1); ok(L.visible and par("taps") == 6 and par("steps", L.leaf) == 4, "보통: 덜 더듬는다")
	g.set_quality(0); ok(not L.visible and V.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "낮음: 모두 끈다"); g.set_quality(2)
	g.weather.set_kind("clear", true); g.hour = 12.5; g._set_env(); var noon := par("haze"); g.hour = 17.8; g._set_env(); ok(par("haze") > noon * 1.5 and par("haze", L.leaf) == par("haze"), "해가 낮으면 햇살이 또렷하다(%.4f → %.4f)" % [noon, par("haze")])
	L.wetness(0.0, false); ok(not L._w.visible, "마른 길: 비침을 그리지 않는다"); L.wetness(.8, false); ok(L._w.visible, "젖은 길: 비친다"); L.wetness(.8, true); ok(not L._w.visible, "실내: 그리지 않는다")
	g.weather.set_kind("rain", true); for i in 30: await process_frame
	ok(L._w.visible == (g.weather.wet > .06 and not g.me.inside), "비가 오면 저절로 켜진다(젖음 %.2f)" % g.weather.wet)
	g.auto_quality = true; g._fps = 20.0; g._slow = 6.0; g._process(.05); ok(g.quality == 2 and par("taps") == 4 and not L._w.visible, "느리면 효과부터 덜어 낸다"); g._fps = 20.0; g._slow = 6.0; g._process(.05); ok(g.quality == 1, "그래도 느리면 화질을 낮춘다"); g.auto_quality = false; g.set_quality(2); ok(par("taps") == 8, "다시 높음")
	L.air(.5, 0.0, 0.0, true); ok(par("haze") == 0 and par("power") == 0, "물속: 햇살과 그늘을 끈다")
	print("끝남 실패 ", bad); quit(bad)
