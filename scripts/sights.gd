class_name Sights
extends Node3D
## 볼거리 도감, 과속 카메라, 놀이기구 타기

## [이름, 자리, 반지름, 최소 높이]
static func all() -> Array:
	var S := World.sites; var at := func(k: String, dx := 0.0, dz := 0.0) -> Vector2: return Vector2(S[k][0] + dx, S[k][1] + dz)
	var big := _over("bridge", Vector2(-600, 100)); var n := _over("hw", Vector2(-600, -900)); var s := _over("hw", Vector2(-300, 1000))
	return [
		["하버 파크 연못", at.call("pond"), 34.0, -99.0], ["등대", at.call("light"), 18.0, -99.0], ["부두 크레인", at.call("crane0"), 20.0, -99.0],
		["타이드 스타디움 잔디밭", at.call("stad"), 26.0, -99.0], ["시티 칼리지 도서관", at.call("college"), 34.0, -99.0], ["스크린 스퀘어", at.call("plaza"), 24.0, -99.0],
		["공항 관제탑", at.call("tower"), 24.0, -99.0], ["활주로 끝", at.call("runway", 0, -260), 40.0, -99.0], ["코랄 비치 대관람차", at.call("wheel"), 24.0, -99.0],
		["코랄 비치 모래밭", World.keep(180, 1330), 26.0, -99.0], ["오크리지 숲", Vector2(-1330, -900), 60.0, -99.0], ["아이언 베이 부두", at.call("crane2"), 26.0, -99.0],
		["코럴 산 꼭대기", _peak(), 34.0, -99.0], ["큰 다리 한가운데", Vector2(big.x, big.z), 24.0, big.y - 2], ["북쪽 고속도로 다리", Vector2(n.x, n.z), 26.0, n.y - 2], ["남쪽 고속도로 다리", Vector2(s.x, s.z), 26.0, s.y - 2]] + range(World.spots.size()).map(func(i): return [World.spots[i][0], World.lay(i)[0], World.ROOM[World.spots[i][0]] + 14.0, -99.0])

## 물 위를 건너는 길에서 v에 가장 가까운 한가운데
static func _over(k: String, v: Vector2) -> Vector3:
	var best := Vector3.ZERO; var bd := 1e9
	for w in World.ways:
		if w.e.k != k: continue
		var q := 10.0; var from := -1.0
		while q < w.length():
			var p: Vector2 = w.at(q)[0]; var wet := World.land(p.x, p.y) < -.5
			if wet and from < 0: from = q
			if from >= 0 and (not wet or q + 10 >= w.length()):
				var m: Array = w.at((from + q) / 2); var d: float = m[0].distance_to(v) - (q - from); from = -1.0; if d < bd: bd = d; best = Vector3(m[0].x, m[2], m[0].y)
			q += 10
	return best

static func _peak() -> Vector2:
	var b := Vector2(1200, -1200); for x in range(900, 1460, 10): for z in range(-1390, -960, 10): if World.land(x, z) > World.land(b.x, b.y): b = Vector2(x, z)
	return b

const RIDES := {wheel = ["대관람차", 10], coaster = ["롤러코스터", 15]}
var game; var list := []; var ride := {}; var _t := 0.0; var _was := {}; var _cam := [] ## 과속 카메라: 고속도로 위 [자리, 높이]

func setup(g) -> void:
	game = g; list = all(); var G := Geo.new()
	for w in World.ways:
		if w.k != "hw" or w.length() < 140 or _cam.size() >= 6: continue
		var e := w.at(w.length() / 2); if _cam.any(func(c): return c[0].distance_to(e[0]) < 620): continue
		var d: Vector2 = e[1]; var n := Vector2(-d.y, d.x); _cam.append([e[0], e[2]]); var y: float = e[2]
		for q: float in [1, -1]: var p: Vector2 = e[0] + n * q * 9.0; G.box(p.x, y, p.y, .22, 4.2, .22, Color("#e8c23a")); G.box(p.x, y + 4.1, p.y, .8, .55, .8, Color("#e9e6dc")); G.box(p.x - n.x * q * .42, y + 4.2, p.y - n.y * q * .42, .3, .3, .3, Color("#17191b"))
	for k in RIDES: var m: Node3D = game.make_marker(Color("#ff9ad0")); var p := door(k); m.position = Vector3(p.x, City.ground(p.x, p.y) + .05, p.y); m.visible = true; m.get_node("ring").scale = Vector3(.95, .55, .95); m.get_node("gem").visible = false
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
				if count() == list.size(): game.cash += 8000; game.hud.passed("볼거리 도감 완성", 8000)
				game.save()
	if game.car: # 과속 카메라
		for i in _cam.size():
			var d: float = me.distance_to(_cam[i][0]) + (50.0 if absf(game.car.y - _cam[i][1]) > 4 else 0.0); var was: float = _was.get(i, 99.0); _was[i] = d
			if d < 12 and was >= 12:
				var v := int(absf(game.car.speed()) * 3.6); var k := "cam%d" % i; var top: int = int(game.jobs.rec.get(k, 100))
				if v > top: game.jobs.rec[k] = v; var pay := (v - top) * 6; game.cash += pay; Sfx.play("coin"); game.hud.toast("과속 카메라 %d  시속 %dkm 새 기록  +$%d" % [i + 1, v, pay])
				elif v > 100: game.hud.toast("과속 카메라 %d  시속 %dkm  (기록 %d)" % [i + 1, v, top])

# ---------- 놀이기구 ----------
func door(k: String) -> Vector2:
	if k == "wheel": var S: Array = World.sites.wheel; return Vector2(S[0], S[1]) + Vector2(sin(S[2]), cos(S[2])) * 9
	var p := Sites.coaster()[0]; return Vector2(p.x + 5, p.z)

func near() -> String:
	if game.car or game.me.inside or game.state != "play" or game.stars > 0 or game.jobs.on(): return ""
	for k in RIDES: if door(k).distance_to(Vector2(game.px, game.pz)) < 5: return k
	return ""

func _node(k: String) -> Node3D:
	for s in City.spins:
		if s[1] == {coaster = "train", wheel = "wheel"}[k]: return s[0]
	return null

func _turn() -> float: # 관람차가 돌아간 각도
	for s in City.spins: if s[1] == "wheel": return s[2]
	return 0.0

func use() -> void:
	if ride: leave(); return
	var k := near()
	if k == "" or not _node(k): return
	if game.cash < RIDES[k][1]: game.hud.toast("표 값 $%d이 필요해요" % RIDES[k][1]); return
	game.cash -= RIDES[k][1]; Sfx.play("coin"); game.me.hidden = true; ride = {k = k, t = 0.0, q = 0}; game.cam_yaw = 0.0; game.cam_pitch = 0.05
	if k == "wheel": # 가장 아래에 있는 칸
		var best := 9.0
		for q in 20: var a := absf(angle_difference(_turn() + q * TAU / 20, -PI / 2)); if a < best: best = a; ride.q = q
	game.hud.toast("%s에 탔어요. 버튼을 누르면 내려요" % RIDES[k][0])

func leave() -> void:
	if not ride: return
	var d := door(ride.k); ride = {}; game.me.hidden = false; game.me.x = d.x; game.me.z = d.y; game.me.y = City.ground(d.x, d.y); game.me.air = false; game.px = d.x; game.pz = d.y

## 타고 있을 때의 카메라. 탔으면 true
func view(cam: Camera3D, dt: float) -> bool:
	if not ride: return false
	var n := _node(ride.k); ride.t += dt
	if not n: leave(); return false
	var f := Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); var p: Vector3
	if ride.k == "wheel": var q: float = ride.q * TAU / 20; p = n.global_transform * (Vector3(cos(q), sin(q), 0) * 27.4 + Vector3(0, 0, 1.9)) + Vector3(0, .3, 0); cam.position = p; cam.look_at(p + f)
	else:
		var T: Transform3D = n.get_child(0).transform; p = T.origin + T.basis.y * 1.75; cam.position = p; var g := T.basis * Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); cam.look_at(p + g, T.basis.y); cam.fov = lerpf(cam.fov, 78, 2 * dt); Sfx.loop("wind", .3)
	game.cam_pos = p; game.me.x = p.x; game.me.z = p.z; game.px = p.x; game.pz = p.z; return true
