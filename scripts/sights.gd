class_name Sights
extends Node3D
## 볼거리 도감, 과속 카메라, 놀이기구 타기

static func r(k: float) -> float: return k * 84.0 - 336.0
## [이름, 자리, 반지름, 최소 높이]
static func all() -> Array:
	var hw := World.ways.loop
	return [
		["하버 파크 연못", Vector2(38, 58), 12.0, -9.0], ["등대", Vector2(-384, 372), 16.0, -9.0], ["부두 크레인", Vector2(370, 190), 14.0, -9.0],
		["타이드 스타디움 잔디밭", Vector2(r(-6), r(6)), 24.0, -9.0], ["시티 칼리지 도서관", Vector2(r(3) + 42, r(-5) + 24), 14.0, -9.0], ["스크린 스퀘어", Vector2(r(16), r(0)), 20.0, -9.0],
		["공항 관제탑", Vector2(r(15) + 42, r(10) + 42), 22.0, -9.0], ["활주로 끝", Vector2(r(18) - 14, r(9) + 44), 20.0, -9.0], ["코랄 비치 대관람차", Vector2(r(2), r(17) + 14), 16.0, -9.0],
		["코랄 비치 모래밭", Vector2(r(4), r(19) + 30), 22.0, -9.0], ["오크리지 연못", Vector2(r(-10) + 21, r(-10)), 14.0, -9.0], ["아이언 베이 굴뚝", Vector2(r(-7) + 34, r(12) + 34), 34.0, -9.0],
		["유니언 타워즈", Vector2(r(4), r(-7)), 18.0, -9.0], ["붉은 현수교 한가운데", Vector2(r(-3) + 126, r(2)), 24.0, 5.0], ["북쪽 고속도로 다리", Vector2(r(-3) + 126, r(-8)), 26.0, 12.0], ["남쪽 고속도로 다리", Vector2(r(8) + 126, r(13)), 26.0, 12.0]]

const CAMS := [500.0, 1500.0, 2700.0, 3900.0, 5000.0, 6200.0] ## 과속 카메라: 고속도로 고리의 거리
const RIDES := {wheel = ["대관람차", 10], coaster = ["롤러코스터", 15]}
var game; var list := []; var ride := {}; var _t := 0.0; var _was := {}; var _cam := PackedVector2Array()

func setup(g) -> void:
	game = g; list = all(); var G := Geo.new(); var L := World.ways.loop
	for s in CAMS:
		var e := L.at(s); var d: Vector2 = e[1]; var n := Vector2(-d.y, d.x); _cam.append(e[0]); var y: float = e[2]
		for q: float in [1, -1]: var p: Vector2 = e[0] + n * q * 9.0; G.box(p.x, y, p.y, .22, 4.2, .22, Color("#e8c23a")); G.box(p.x, y + 4.1, p.y, .8, .55, .8, Color("#e9e6dc")); G.box(p.x - n.x * q * .42, y + 4.2, p.y - n.y * q * .42, .3, .3, .3, Color("#17191b"))
	for k in RIDES: var m: Node3D = game.make_marker(Color("#ff9ad0")); var p := door(k); m.position = Vector3(p.x, .16, p.y); m.visible = true; m.get_node("ring").scale = Vector3(.95, .55, .95); m.get_node("gem").visible = false
	var mi := MeshInstance3D.new(); mi.mesh = G.mesh(Geo.mat()); mi.visibility_range_end = 260; add_child(mi)

func seen(i: int) -> bool: return game.jobs.rec.has("see%d" % i)
func count() -> int:
	var n := 0; for i in list.size(): n += 1 if seen(i) else 0
	return n

func tick(dt: float) -> void:
	_t -= dt; var me := Vector2(game.px, game.pz)
	if _t <= 0:
		_t = .3
		for i in list.size():
			var e: Array = list[i]
			if not seen(i) and me.distance_to(e[1]) < e[2] and game.me.y > e[3] and not game.me.inside:
				game.jobs.rec["see%d" % i] = 1; game.cash += 150; Sfx.play("star"); game.hud.toast("볼거리 %d/%d: %s  +$150" % [count(), list.size(), e[0]])
				if count() == list.size(): game.cash += 8000; game.hud.passed("도시 도감 완성", 8000)
				game.save()
	if game.car and game.car.y > 6: # 과속 카메라
		for i in CAMS.size():
			var d := me.distance_to(_cam[i]); var was: float = _was.get(i, 99.0); _was[i] = d
			if d < 12 and was >= 12:
				var v := int(absf(game.car.speed()) * 3.6); var k := "cam%d" % i; var top: int = int(game.jobs.rec.get(k, 100))
				if v > top: game.jobs.rec[k] = v; var pay := (v - top) * 6; game.cash += pay; Sfx.play("coin"); game.hud.toast("과속 카메라 %d  시속 %dkm 새 기록  +$%d" % [i + 1, v, pay])
				elif v > 100: game.hud.toast("과속 카메라 %d  시속 %dkm  (기록 %d)" % [i + 1, v, top])

# ---------- 놀이기구 ----------
func door(k: String) -> Vector2:
	if k == "wheel": return Vector2(r(2), r(17) + 9)
	var p := Sites.coaster()[0]; return Vector2(p.x + 4, p.z)

func near() -> String:
	if game.car or game.me.inside or game.state != "play" or game.stars > 0 or game.jobs.on(): return ""
	for k in RIDES: if door(k).distance_to(Vector2(game.px, game.pz)) < 5: return k
	return ""

func _node(k: String) -> Node3D:
	for s in City.spins:
		if k == "coaster" and s[1] is String: return s[0]
		if k == "wheel" and s[1] is Vector3 and s[1] == Vector3.BACK: return s[0]
	return null

func use() -> void:
	if ride: leave(); return
	var k := near()
	if k == "" or not _node(k): return
	if game.cash < RIDES[k][1]: game.hud.toast("표 값 $%d이 필요해요" % RIDES[k][1]); return
	game.cash -= RIDES[k][1]; Sfx.play("coin"); game.me.hidden = true; ride = {k = k, t = 0.0, q = 0}; game.cam_yaw = 0.0; game.cam_pitch = 0.05
	if k == "wheel": # 가장 아래에 있는 칸
		var best := 9.0
		for q in 20: var a := absf(angle_difference(_node(k).rotation.z + q * TAU / 20, -PI / 2)); if a < best: best = a; ride.q = q
	game.hud.toast("%s에 탔어요. 버튼을 누르면 내려요" % RIDES[k][0])

func leave() -> void:
	if not ride: return
	var d := door(ride.k); ride = {}; game.me.hidden = false; game.me.x = d.x; game.me.z = d.y; game.me.y = .15; game.me.air = false; game.px = d.x; game.pz = d.y

## 타고 있을 때의 카메라. 탔으면 true
func view(cam: Camera3D, dt: float) -> bool:
	if not ride: return false
	var n := _node(ride.k); ride.t += dt
	if not n: leave(); return false
	var f := Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); var p: Vector3
	if ride.k == "wheel": var a: float = n.rotation.z + ride.q * TAU / 20; p = n.position + Vector3(cos(a), sin(a), 0) * 27.4 + Vector3(0, .3, 1.9); cam.position = p; cam.look_at(p + f)
	else:
		var T: Transform3D = n.get_child(0).transform; p = T.origin + T.basis.y * 1.75; cam.position = p; var g := T.basis * Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); cam.look_at(p + g, T.basis.y); cam.fov = lerpf(cam.fov, 78, 2 * dt); Sfx.loop("wind", .3)
	game.cam_pos = p; game.me.x = p.x; game.me.z = p.z; game.px = p.x; game.pz = p.z; return true
