class_name Rings
extends Node3D
## 하늘 고리: 공중에 뜬 고리를 차례로 지나며 시간을 잰다. 파란 첫 고리를 지나면 바로 시작한다

const R := 16.0
## 이름, 처음 받는 돈, 땅에서의 높이, 고리 자리
const LOOPS := [
	["하버 하늘길", 2500, 75.0, [Vector2(-36, -430), Vector2(-300, -620), Vector2(-560, -300), Vector2(-620, 60), Vector2(-420, 480), Vector2(0, 760), Vector2(420, 520), Vector2(620, 120), Vector2(420, -260), Vector2(120, -420)]],
	["섬 일주", 9000, 120.0, [Vector2(1400, 300), Vector2(2400, -700), Vector2(3600, -900), Vector2(3700, -2600), Vector2(2950, -4300), Vector2(1500, -5900), Vector2(-700, -6300), Vector2(-2600, -5300), Vector2(-3500, -3500), Vector2(-3200, -1200), Vector2(-1500, 0), Vector2(1100, 760)]],
	["블랙손 골짜기", 4500, 42.0, [Vector2(-3480, -6000), Vector2(-3150, -6400), Vector2(-2700, -6150), Vector2(-2300, -5950), Vector2(-2100, -5600), Vector2(-2000, -5300), Vector2(-1980, -4900), Vector2(-1700, -4450), Vector2(-1480, -3900), Vector2(-1480, -3130)]]]
var game; var run := -1; var at := 0; var t := 0.0; var _pts := []; var _ring: Array[MeshInstance3D] = []; var _mats: Array[StandardMaterial3D] = []; var _off := 0.0; var _rest := 0.0

func setup(g) -> void:
	game = g; var m := TorusMesh.new(); m.inner_radius = R - .7; m.outer_radius = R + .3; m.rings = 40; m.ring_segments = 8
	for c: Color in [Color("#ffc22e"), Color(1, 1, 1, .4), Color("#4fc3ff")]: _mats.append(Geo.mat({shading_mode = 0, transparency = 1, albedo_color = c, disable_fog = true}))
	for i in 3: var n := MeshInstance3D.new(); n.mesh = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false; add_child(n); _ring.append(n)
	for L: Array in LOOPS:
		var l := []
		for v: Vector2 in L[3]: l.append(spot(v, L[2]))
		_pts.append(l)

## 고리가 놓일 높이: 땅과 둘레 건물보다 넉넉히 위
static func spot(v: Vector2, up: float) -> Vector3:
	var y := maxf(World.land(v.x, v.y), World.SEA) + up
	for a in 8: var q := v + Vector2.from_angle(a * TAU / 8) * 60; y = maxf(y, World.land(q.x, q.y) + up * .7)
	for e in City.sky.tall: if Vector2(e.x, e.z).distance_to(v) < 46: y = maxf(y, e.y + R + 14)
	return Vector3(v.x, y, v.y)

static func par(l: Array) -> float:
	var s := 6.0
	for i in l.size() - 1: s += (l[i] as Vector3).distance_to(l[i + 1]) / 38.0
	return s
func starts() -> Array: return _pts.map(func(l: Array) -> Vector2: return Vector2(l[0].x, l[0].z))
func done() -> int: return range(LOOPS.size()).filter(func(i: int) -> bool: return game.jobs.rec.has("sky%d" % i)).size()

func tick(dt: float) -> void:
	var c: Cars.Car = game.car; var up: bool = game.wings.aloft(); _rest -= dt
	if run < 0:
		for i in 3: var p: Vector3 = _pts[i][0]; var see: bool = up and _rest <= 0 and p.distance_to(game.cam.global_position) < 2600; _ring[i].visible = see; if see: _put(i, 2, p, _pts[i][1] - p)
		if not up or _rest > 0 or game.stars > 0 or game.active >= 0 or not game.job.is_empty() or game.jobs.on(): return
		for i in 3: if (_pts[i][0] as Vector3).distance_to(Vector3(c.x, c.y + 1, c.z)) < R: _begin(i); return
		return
	var l: Array = _pts[run]; t += dt; _off = 0.0 if up else _off + dt
	if _off > 6 or t > par(l) * 3 or game.stars > 0 or game.state != "play": _end("하늘 고리를 그만뒀어요"); return
	_ring[0].visible = true; _put(0, 0, l[at], (l[at + 1] if at + 1 < l.size() else l[at] * 2 - l[at - 1]) - l[at - 1]); _ring[1].visible = at + 1 < l.size(); _ring[2].visible = false
	if at + 1 < l.size(): _put(1, 1, l[at + 1], l[at + 1] - l[at])
	if up and (l[at] as Vector3).distance_to(Vector3(c.x, c.y + 1, c.z)) < R + 1:
		at += 1; Sfx.play("coin", .8, 1.0 + at * .03); Sfx.buzz(30, .5)
		if at >= l.size(): _win(); return
		game.target = Vector2(l[at].x, l[at].z); game.gps_t = 0; game.hud.toast("고리 %d/%d   %.1f초" % [at, l.size(), t])

func _put(i: int, m: int, p: Vector3, d: Vector3) -> void:
	_ring[i].material_override = _mats[m]; var y := Vector3(d.x, 0, d.z).normalized(); var x := Vector3.UP.cross(y); _ring[i].global_transform = Transform3D(Basis(x, y, x.cross(y)), p)
func _begin(i: int) -> void:
	run = i; at = 1; t = 0; _off = 0; game.job = {own = true}; game.target = Vector2(_pts[i][1].x, _pts[i][1].z); game.gps_t = 0; Sfx.play("go"); var k := "sky%d" % i; var r: float = game.jobs.rec.get(k, 0.0)
	game.hud.toast("%s 시작! 금빛 고리를 차례로 지나요. %s" % [LOOPS[i][0], "내 기록 %.1f초" % r if r > 0 else "목표 %d초" % int(par(_pts[i]))]); game.hud.objective = "금빛 고리를 차례로 지나가세요"
func _end(why := "") -> void:
	run = -1; _rest = 12.0; game.job = {}; game.target = null; game.gps = PackedVector2Array(); game.hud.objective = ""; if why != "": game.hud.toast(why)
func _win() -> void:
	var i := run; var k := "sky%d" % i; var first: bool = not game.jobs.rec.has(k); var old: float = game.jobs.rec.get(k, INF); var fast := t <= par(_pts[i]); var pay := int(LOOPS[i][1] * (1.0 if first else .4 if t < old else .15) * (1.25 if fast else 1.0)); var s := t
	_end(); game.cash += pay; game.jobs.rec[k] = minf(old, s); game.hud.passed("%s %.1f초%s" % [LOOPS[i][0], s, " 새 기록!" if s < old and not first else ""], pay); game.hud._title = "성공"; Sfx.play("win"); game.save()
