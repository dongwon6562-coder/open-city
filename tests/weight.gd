extends SceneTree
## 사람 48명을 움직이는 데 드는 계산 시간(그림 빼고): godot --headless --path . -s tests/weight.gd
class Fake extends Node3D:
	var me = null; var peek := 0.0; var cam: Camera3D; var stars := 0; var px := 0.0; var pz := 9.0; var ped_max := 0
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var g := Fake.new(); root.add_child(g); var pp = load("res://scripts/people.gd").new(); g.add_child(pp); pp.setup(g); g.cam = Camera3D.new(); g.add_child(g.cam); g.cam.position = Vector3(0, 1.6, 0); seed(4)
	for k in 48: var p = pp.make("ped", (k % 6 - 3) * 1.2, -2.0 - k); p.speed = 1.3; p.phase = k
	for i in 400: pp.draw()
	for r in 3:
		var t := Time.get_ticks_usec(); for i in 60: for p in pp.list: p.phase += .1
		for i in 60: pp.draw()
		print("48명 한 번 그리기 준비 ", (Time.get_ticks_usec() - t) / 60000.0, "ms")
	quit()
