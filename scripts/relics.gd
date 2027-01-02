class_name Relics
extends Node3D
## 찾아다닐 거리: 바다에 가라앉은 것들과 거기서 건지는 물건, 옥상에 숨은 지도 조각, 옥상에서 쉬는 사람들과 소문, 그 기록.
## 기록은 game.jobs.rec에: wr번호(찾음) mk번호(소문으로 들음) rel번호(보물을 건짐) map번호(지도 조각) haul_이름(가진 물건 수) got_이름(지금까지 건진 수) tank(산소통)

## 이름, 자리, 모양, 방향, 기울기(좌우, 앞뒤), 보물, 값, 보물 자리(모양의 좌표, y는 바닥에서), 소문
const WRECKS := [
	{n = "작은 어선", at = Vector2(16, 1312), k = "trawler", yaw = .7, roll = .28, pitch = -.04, r = "어선의 종", pay = 1800, item = "bell", hold = Vector3(3.9, 0, 2.4), tip = "코랄 비치 앞바다에 어선이 가라앉아 있대요"},
	{n = "수상 비행기", at = Vector2(359, 428), k = "plane", yaw = 2.1, roll = -.16, pitch = .10, r = "조종사의 나침반", pay = 2600, item = "compass", hold = Vector3(1.9, 0, 3.6), tip = "강 하류에 작은 비행기가 떨어졌는데 아무도 못 찾았대요"},
	{n = "짐배와 컨테이너", at = Vector2(-287, 633), k = "barge", yaw = -.5, roll = .10, pitch = .02, r = "뜯지 않은 상자", pay = 3200, item = "chest", hold = Vector3(-6.0, 0, 6.6), tip = "폭풍에 짐배가 뒤집혀서 컨테이너가 바닥에 흩어졌대요"},
	{n = "돛 세 개짜리 배", at = Vector2(-738, 668), k = "galleon", yaw = .35, roll = -.20, pitch = .03, r = "선장의 상자", pay = 30000, item = "vault", hold = Vector3(-.2, .42, -1.9), tip = ""},
	{n = "예인선", at = Vector2(496, -383), k = "tug", yaw = -1.2, roll = -.34, pitch = .06, r = "놋쇠 뱃종", pay = 2200, item = "bell", hold = Vector3(-4.0, 0, -1.5), tip = "동쪽 강에 예인선이 가라앉아서 아직 그대로래요"},
	{n = "버려진 차들", at = Vector2(284, -827), k = "cars", yaw = .4, roll = 0.0, pitch = 0.0, r = "돈 가방", pay = 4000, item = "chest", hold = Vector3(.9, 0, 4.4), tip = "누가 밤마다 강에 차를 밀어 넣었대요. 트렁크도 안 비우고요"},
	{n = "오래된 어선", at = Vector2(-773, 1224), k = "trawler", yaw = 2.6, roll = -.42, pitch = .08, r = "옛 잠수 투구", pay = 3600, item = "helmet", hold = Vector3(-4.2, 0, -3.0), tip = "남서쪽 바다에서 그물이 자꾸 뭔가에 걸린대요"},
	{n = "작은 돛배", at = Vector2(1508, 259), k = "sloop", yaw = -.9, roll = .30, pitch = -.03, r = "은화 자루", pay = 5200, item = "coins", hold = Vector3(3.6, 0, -1.0), tip = "동쪽 끝 바다에 돛배가 하나 가라앉아 있대요"}]
const VAULT := 3
## 지도 조각이 숨은 건물의 사다리 자리
const MAPS: Array[Vector2] = [Vector2(-114.7, 157.9), Vector2(-427.7, 139.7), Vector2(-211.7, 500.2), Vector2(736.1, -300.3), Vector2(-843.9, 1.5), Vector2(-734.4, -517.7), Vector2(613.9, -735.3), Vector2(923.8, -650.9), Vector2(-1062.8, -446.0), Vector2(1164.7, -422.7), Vector2(-1337.5, 105.4), Vector2(-1343.3, -285.5)]
## 건지는 물건: [이름, 값, 드문 정도(클수록 흔함)]
const HAUL := {bottle = ["유리병", 15, 30], plate = ["사기 접시", 60, 20], watch = ["손목시계", 75, 14], anchor = ["작은 닻", 90, 12], compass = ["나침반", 130, 8], coins = ["은화", 160, 7], bell = ["청동 종", 220, 4], helmet = ["잠수 투구", 480, 1]}
const TANK := 1200; const REACH := 2.0; const SEE := 52.0
var shark: Shark; var game; var bed: Seabed; var _w := []; var _busy := {}; var _got := {}; var _t := 0.0; var _items := {}; var _took := {}; var _glint: MultiMesh; var _near := {}; var _tins := {}; var _roofs := {}; var _hear := {}; var _rings := []; var _was := 0; var day := 0

func setup(g) -> void:
	game = g; bed = Seabed.new(); add_child(bed); bed.setup(g); shark = Shark.new(); add_child(shark); shark.setup(g); day = randi() % 100000
	for i in WRECKS.size(): _w.append({n = null, T = pose(i), D = {}})
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_texture = _spark(); m.disable_fog = true; q.material = m; _glint = bed._multi(q, 12, false); _glint.visible_instance_count = 0

static func _spark() -> Texture2D:
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for x in 64: for y in 64: var v := Vector2(x - 31.5, y - 31.5) / 32.0; var a := absf(v.x); var b := absf(v.y); var k := exp(-v.length() * 9) * .8 + exp(-a * 38 - b * 5) + exp(-b * 38 - a * 5); im.set_pixel(x, y, Color(1, .95, .78, clampf(k * clampf(1.1 - v.length(), 0, 1), 0, 1)))
	return ImageTexture.create_from_image(im)

func rec() -> Dictionary: return game.jobs.rec
func has(k: String) -> bool: return rec().has(k)
func count(k: String, n: int) -> int:
	var c := 0
	for i in n: c += int(has("%s%d" % [k, i]))
	return c
func maps() -> int: return count("map", MAPS.size())
func known(i: int) -> bool: return has("wr%d" % i) or has("mk%d" % i) or i == VAULT and maps() == MAPS.size()

# ---------- 가라앉은 것 ----------
static func pose(i: int) -> Transform3D:
	var e: Dictionary = WRECKS[i]; var v: Vector2 = e.at; var y := 0.0; for q in 6: var o: Vector2 = v + Vector2.from_angle(q * TAU / 6) * 3.5; y += World.land(o.x, o.y) / 6
	return Transform3D(Basis(Vector3.UP, e.yaw) * Basis(Vector3.BACK, e.roll) * Basis(Vector3.RIGHT, e.pitch), Vector3(v.x, y - (.15 if e.k == "cars" else .55), v.y))
static func hold(i: int) -> Vector3:
	var e: Dictionary = WRECKS[i]; var h: Vector3 = e.hold; if h.y > 0: return pose(i) * h
	var w: Vector3 = Transform3D(Basis(Vector3.UP, e.yaw), Vector3(e.at.x, 0, e.at.y)) * h; w.y = World.land(w.x, w.z); return w
func near_wreck(x: float, z: float) -> bool:
	for e: Dictionary in WRECKS: if absf(e.at.x - x) < 13 and absf(e.at.y - z) < 13: return true
	return false

static func _build(k: String, out: Array) -> void: out[0] = Wrecks.form(k); out[1] = Wrecks.cells(out[0] as Mesh) ## 일꾼 스레드에서. 같이 쓰는 목록에는 메인이 담는다
func _wrecks() -> void:
	var me := Vector2(game.px, game.pz)
	for i in WRECKS.size():
		var e: Dictionary = WRECKS[i]; var W: Dictionary = _w[i]; var d := me.distance_to(e.at)
		if d < 260 and W.D.is_empty():
			if not _busy.has(e.k): Wrecks.mat(); _got[e.k] = [null, null]; _busy[e.k] = WorkerThreadPool.add_task(_build.bind(String(e.k), _got[e.k]))
			elif _busy[e.k] is int and WorkerThreadPool.is_task_completed(_busy[e.k]): WorkerThreadPool.wait_for_task_completion(_busy[e.k]); _busy[e.k] = true; Wrecks.keep(e.k, _got[e.k][0], _got[e.k][1]); _got.erase(e.k)
			if _busy[e.k] is bool: W.D = Wrecks.solid(e.k); W.n = MeshInstance3D.new(); W.n.mesh = Wrecks.mesh(e.k); W.n.transform = W.T; W.n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(W.n); W.n.visible = false
		if W.n: W.n.visible = d < SEE and game.moves.eye
		if not has("wr%d" % i) and d < 17 and game.moves.sunk():
			rec()["wr%d" % i] = 1; game.cash += 200; Sfx.play("go"); game.hud.toast("가라앉은 배 %d/%d: %s  +$200" % [count("wr", WRECKS.size()), WRECKS.size(), e.n])
func _exit_tree() -> void: for k in _busy: if _busy[k] is int: WorkerThreadPool.wait_for_task_completion(_busy[k])

## 헤엄치는 사람을 배의 판과 바닥 바위에서 밀어낸다
func bump(p: People.Person) -> void:
	if p.y > Moves.FLOAT - .2: return
	for i in WRECKS.size():
		var W: Dictionary = _w[i]; if W.D.is_empty() or absf(p.x - WRECKS[i].at.x) > 21 or absf(p.z - WRECKS[i].at.y) > 21: continue
		var o := Vector3(p.x, p.y + .75, p.z); var a: Vector3 = W.T.affine_inverse() * o; var b := Wrecks.push(W.D, a, .62); if a == b: continue
		var w: Vector3 = W.T * b; p.x = w.x; p.z = w.z; p.y = clampf(w.y - .75, World.land(w.x, w.z) + .1, Moves.FLOAT)

# ---------- 건지기 ----------
static func pick(r: float) -> String:
	var sum := 0.0; for k in HAUL: sum += HAUL[k][2]
	var v := r * sum; for k: String in HAUL: v -= HAUL[k][2]; if v <= 0: return k
	return "bottle"
## 둘레 40m 안에 있어야 할 물건: 열쇠 -> [모양, 자리]
func _want() -> Dictionary:
	var o := {}; var me := Vector2(game.px, game.pz)
	for i in WRECKS.size():
		var e: Dictionary = WRECKS[i]; if me.distance_to(e.at) > 60: continue
		if not has("rel%d" % i): o["r%d" % i] = [e.item, hold(i)]
		for q in 4:
			var id := "c%d_%d" % [i, q]; if _took.has(id): continue
			for t in 8:
				var a := Seabed.hash_(i, q, day + t) * TAU; var r := 4.5 + 6.5 * Seabed.hash_(q, i, day + t * 3); var w := Vector3(e.at.x + cos(a) * r, 0, e.at.y + sin(a) * r); w.y = World.land(w.x, w.z); var l: Vector3 = _w[i].T.affine_inverse() * (w + Vector3.UP * .5)
				if Wrecks.push(_w[i].D, l, .7) == l: o[id] = [pick(Seabed.hash_(i + 9, q, day)), w]; break
	var c := Vector2i((me / 34.0).floor())
	for x in range(-1, 2): for z in range(-1, 2):
		var a := c.x + x; var b := c.y + z; var id := "f%d_%d" % [a, b]; if _took.has(id) or Seabed.hash_(a, b, day) > .34: continue
		var v := Vector2(a + Seabed.hash_(a, b, day + 1), b + Seabed.hash_(a, b, day + 2)) * 34.0; var y := World.land(v.x, v.y); if y > World.SEA - 3.0 or near_wreck(v.x, v.y): continue
		o[id] = [pick(Seabed.hash_(a, b, day + 3) * .93), Vector3(v.x, y, v.y)]
	return o
func _spread() -> void:
	var want := _want() if game.moves.swims(game.me) else {}
	for id in _items.keys(): if not want.has(id): _items[id].n.queue_free(); _items.erase(id)
	for id: String in want:
		if _items.has(id): continue
		var n := MeshInstance3D.new(); n.mesh = Wrecks.mesh(want[id][0]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s := 1.0 if id[0] == "r" else 1.25; var yaw := float(hash(id) % 628) / 100; n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2 - .12 if want[id][0] == "bottle" else .16), want[id][1] + Vector3.UP * (.05 if want[id][0] == "bottle" else .0)).scaled_local(Vector3.ONE * s); add_child(n); _items[id] = {k = want[id][0], at = want[id][1], n = n}

func take() -> void:
	var it: Dictionary = _near; if it.is_empty(): return
	var id: String = it.id
	if id == "r%d" % VAULT and maps() < MAPS.size(): Sfx.play("tap", .8, .7); game.hud.toast("번호 자물쇠가 달려 있어요. 번호는 옥상에 흩어진 지도 조각에 (%d/%d)" % [maps(), MAPS.size()]); return
	if id[0] == "r":
		var i := int(id.substr(1)); var e: Dictionary = WRECKS[i]; rec()["rel%d" % i] = 1; game.cash += e.pay; Sfx.play("go"); game.hud.passed("%s을 건졌어요" % e.r if _coda(e.r) else "%s를 건졌어요" % e.r, e.pay); _done()
	else:
		_took[id] = 1; rec()["haul_" + it.k] = int(rec().get("haul_" + it.k, 0)) + 1; rec()["got_" + it.k] = int(rec().get("got_" + it.k, 0)) + 1; Sfx.play("coin"); Sfx.buzz(20, .5); game.hud.toast("%s 건짐. 보트 가게에서 $%d" % [HAUL[it.k][0], HAUL[it.k][1]])
	it.n.queue_free(); _items.erase(id); _near = {}; game.save()
static func _coda(s: String) -> bool: return (s.unicode_at(s.length() - 1) - 0xAC00) % 28 != 0
func finished() -> bool: return maps() == MAPS.size() and count("rel", WRECKS.size()) == WRECKS.size()
func _done() -> void: if finished() and not has("relic_all"): rec()["relic_all"] = 1; game.cash += 50000; _later = 4.5 ## 다 모으면 큰 보상. 앞의 알림이 지나간 뒤에 보여 준다
var _later := 0.0

func worth() -> int:
	var s := 0; for k in HAUL: s += int(rec().get("haul_" + k, 0)) * int(HAUL[k][1])
	return s
func held() -> int:
	var s := 0; for k in HAUL: s += int(rec().get("haul_" + k, 0))
	return s
## 보트 가게: 건진 물건 팔기와 산소통
func gear(S: Shops) -> Array:
	var o := [{n = "건진 물건 %d개 팔기" % held(), d = "모두 $%s에 사 줘요" % game.hud.won(worth()) if held() else "바다 밑에서 주운 물건을 사 줘요", p = -1, on = false, f = _sold.bind(S)}]
	o.append({n = "산소통", d = "가지고 있어요" if has("tank") else "숨이 2분까지 이어져요", p = -1 if has("tank") else TANK, on = has("tank"), f = _tank.bind(S)})
	return o
func _sold(S: Shops) -> void:
	var w := worth(); if w > 0: sell(); S.note = "$%s을 받았어요" % game.hud.won(w)
func _tank(S: Shops) -> void: if not has("tank") and S.pay(TANK): rec()["tank"] = 1; S.note = "이제 2분까지 잠수할 수 있어요"
func sell() -> void: game.cash += worth(); Sfx.play("coin"); for k in HAUL: rec().erase("haul_" + k)
func lung() -> float: return 120.0 if has("tank") else Moves.LUNG

# ---------- 옥상 ----------
## 사다리 l로 오르는 옥상의 바닥
func roof_of(l: Dictionary) -> City.Col: return City.stand(l.top.x, l.top.y, l.y1 + .3)
## a에서 b까지 옥상 위로 막힘없이 걸어갈 수 있나
func _open(k: City.Col, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / .6)
	for q in range(2, n + 1):
		var v := a.lerp(b, float(q) / n); var H := []; City.gear(k, v.x, v.y, .42, k.h + .4, H); if H.size() or City.stand(v.x, v.y, k.h + .3) != k: return false
	return true
## 옥상에서 사다리와 떨어진 빈 자리
func nook(l: Dictionary, k: City.Col, far := 1.0) -> Vector3:
	var best := Vector3.ZERO; var bd := -1e9
	for a: float in [-.8, -.45, 0.0, .45, .8]:
		for b: float in [-.8, -.45, 0.0, .45, .8]:
			var lx := a * (k.hx - 1.1); var lz := b * (k.hz - 1.1); var v := Vector2(k.cx + lx * k.co + lz * k.si, k.cz - lx * k.si + lz * k.co); var H := []; City.gear(k, v.x, v.y, .75, k.h + .4, H); if H.size(): continue
			if City.stand(v.x, v.y, k.h + .3) != k: continue
			var d: float = v.distance_to(l.top); var s := -absf(d - 13.0 * far) - (0.0 if _open(k, l.top, v) else 60.0); if s > bd: bd = s; best = Vector3(v.x, k.h, v.y)
	return best
func _roof_things() -> void:
	var me := Vector2(game.px, game.pz); var live := {}; var near := []
	for l in City.ladders:
		var v := Vector2(l.at.x, l.at.z); var d := me.distance_to(v); if d > 130: continue
		for i in MAPS.size():
			if has("map%d" % i) or MAPS[i].distance_to(v) > 3.0: continue
			live[i] = 1; if _tins.has(i): continue
			var k := roof_of(l); if k == null: continue
			var at := nook(l, k); if at == Vector3.ZERO: continue
			var n := MeshInstance3D.new(); n.mesh = Wrecks.mesh("tin"); n.position = at; n.rotation.y = i * 1.7; n.scale = Vector3.ONE * 1.5; add_child(n); _tins[i] = {n = n, at = at}
		var id := Vector2i(v.round()); if Seabed.hash_(id.x, id.y, 5) < .42 and d < 90: near.append([d, id, l])
	for i in _tins.keys(): if not live.has(i): _tins[i].n.queue_free(); _tins.erase(i)
	near.sort_custom(func(a, b): return a[0] < b[0]); var keep := {}
	for e in near.slice(0, 3): keep[e[1]] = 1; if not _roofs.has(e[1]) and game.hour > 7 and game.hour < 23.5 and not game.me.inside: _camp(e[1], e[2])
	for id in _roofs.keys():
		if not keep.has(id) and me.distance_to(Vector2(id)) > 100 or not _roofs[id].p.any(func(p): return not p.gone) and me.distance_to(Vector2(id)) > 60: _strike(id)
## 옥상 쉼터: 의자, 화분, 아이스박스와 한두 사람
func _camp(id: Vector2i, l: Dictionary) -> void:
	var k := roof_of(l); if k == null or minf(k.hx, k.hz) < 4.0: return
	var at := nook(l, k, .55); if at == Vector3.ZERO: return
	var yaw := Seabed.hash_(id.x, id.y, 6) * TAU; var two := Seabed.hash_(id.x, id.y, 7) > .4; var n := MeshInstance3D.new(); n.mesh = _den(); n.transform = Transform3D(Basis(Vector3.UP, yaw), at); n.visibility_range_end = 140; add_child(n); var L := []
	for q in (2 if two else 1): var o: Vector3 = n.transform * Vector3(-.75 + q * 1.5, 0, 0); var p: People.Person = game.street.person(Vector2(o.x, o.z), yaw + (.35 if q == 0 else -.35), at.y); p.y = at.y; p.roof = true; p.duty = {k = "roof", fix = true, id = id, home = o}; p.sit = .40; L.append(p)
	_roofs[id] = {n = n, p = L}
func _strike(id: Vector2i) -> void:
	_roofs[id].n.queue_free()
	for p in _roofs[id].p: if p.duty.get("k", "") == "roof": p.gone = true
	_roofs.erase(id)
static var _den_: Mesh
static func _den() -> Mesh:
	if _den_: return _den_
	var g := Geo.new()
	for q: float in [-.75, .75]: # 접는 의자
		var c := Color("#2f6a6c") if q < 0 else Color("#b8512f"); g.box(q, .38, 0, .50, .035, .46, c); g.box(q, .48, -.25, .50, .42, .03, c); for x: float in [-.25, .25]: g.box(q + x, 0, .20, .025, .60, .025, Color("#a9adad")); g.box(q + x, 0, -.24, .025, .92, .025, Color("#a9adad")); g.box(q + x, .60, -.02, .05, .03, .48, Color("#2a2c2c"))
	g.box(0, 0, .15, .46, .30, .30, Color("#c2392e")); g.box(0, .30, .15, .48, .05, .32, Color("#ece9e0")); g.box(.05, .35, .17, .065, .12, .065, Color("#cfd4d2"))
	for e in [[-1.7, -.3, .8], [-1.75, .35, .6], [1.7, -.1, .95]]: # 화분
		var k0 := g.p.size(); g.body([[0, .13, .13], [.24, .19, .19], [.27, .20, .20]], Color("#9a5434"), 2, 12); for i in range(k0, g.p.size()): g.p[i] += Vector3(e[0], 0, e[1])
		for q in 14: var a := q * 2.4; var h: float = .27 + float(e[2]) * (.3 + .7 * fposmod(q * .37, 1)); var o := Vector3(e[0], .24, e[1]); var d := Vector3(cos(a), 0, sin(a)); g.tri(o - d.cross(Vector3.UP) * .03, o + d.cross(Vector3.UP) * .03, o + d * (.10 + .16 * fposmod(q * .61, 1)) + Vector3.UP * (h - .24), Color("#4d7a35").lerp(Color("#8aa24a"), fposmod(q * .29, 1))); g.tri(o + d.cross(Vector3.UP) * .03, o - d.cross(Vector3.UP) * .03, o + d * (.10 + .16 * fposmod(q * .61, 1)) + Vector3.UP * (h - .24), Color("#4d7a35"))
	_den_ = g.mesh(Geo.mat()); return _den_

## 옥상에 앉은 사람(street.gd drive에서). false면 보통 사람처럼 움직인다
func rest(p: People.Person, dt: float) -> bool:
	p.speed = 0; p.sit = .40; p.x = p.duty.home.x; p.z = p.duty.home.z; p.y = p.duty.home.y; var me: People.Person = game.me; var t: float = game.clock * 60 + p.seed * 50; var d := Vector2(me.x - p.x, me.z - p.z); var look := Vector2(sin(t * .13) * .5, -.05)
	if d.length() < 9 and absf(me.y - p.y) < 2: look = Vector2(clampf(angle_difference(p.yaw, atan2(d.x, d.y)), -1.1, 1.1), 0)
	var a := {look = look, lean = -.10, r = Vector3(-.17, .63, .30), l = Vector3(.17, .63, .30), pr = Vector3(-.8, -.4, -.4), pl = Vector3(.8, -.4, -.4), fist = .25}
	if sin(t * .21) > .55: a.r = Street.mouth(p) + Vector3(-.03, -.52, .06) if sin(t * .21) > .8 else Vector3(-.2, .85, .32)
	Street.ease_(p, a, dt, 5.0); return true
## 가까이 앉은 사람: 아직 못 들은 소문이 있으면 이야기를 들려준다
func teller() -> People.Person:
	var me: People.Person = game.me; if me.inside or game.car or me.mo or game.stars > 0: return null
	for id in _roofs: for p in _roofs[id].p: if not p.gone and p.duty.get("k", "") == "roof" and Vector2(p.x - me.x, p.z - me.z).length() < 2.4 and absf(p.y - me.y) < 1.2 and not _hear.has(p.duty.id): return p
	return null
func tell(p: People.Person) -> void: _say(p); game.hud._toast_t = 5.5
func _say(p: People.Person) -> void:
	_hear[p.duty.id] = 1; p.say_t = 3.0; var me := Vector2(game.px, game.pz); var best := -1; var bd := 1e9
	for i in WRECKS.size(): if i != VAULT and not known(i) and me.distance_to(WRECKS[i].at) < bd: bd = me.distance_to(WRECKS[i].at); best = i
	if best >= 0: rec()["mk%d" % best] = 1; game.hud.toast("“%s” 지도에 표시했어요" % WRECKS[best].tip); return
	var m := -1; bd = 1e9; for i in MAPS.size(): if not has("map%d" % i) and me.distance_to(MAPS[i]) < bd: bd = me.distance_to(MAPS[i]); m = i
	if m >= 0: rec()["mm%d" % m] = 1; game.hud.toast("“저쪽 건물 옥상에 웬 양철통이 있던데요.” 지도에 표시했어요")
	else: game.hud.toast("“여기 올라오면 도시가 다 내 것 같아요.”")

func label() -> String:
	if game.car or game.me.inside or game.state != "play": return ""
	if game.moves.swims(game.me): return "" if _near.is_empty() else "열기" if _near.k in ["vault", "chest"] else "건지기"
	return "이야기 듣기" if teller() else ""
func use() -> void:
	if game.moves.swims(game.me): take()
	else: var p := teller(); if p: tell(p)

# ---------- 물결과 젖은 옷 ----------
## 물 위에 퍼지는 고리 하나
func ring(x: float, z: float, k: float) -> void:
	_rings.push_front([x, z, 0.0, k]); if _rings.size() > 10: _rings.pop_back()
func _water(dt: float) -> void:
	var A := PackedVector4Array(); for r in _rings: r[2] += dt; A.append(Vector4(r[0], r[1], r[2], r[3]))
	while _rings.size() and _rings[-1][2] > 3.2: _rings.pop_back()
	if A.size() or _was: A.resize(10); City.sea_mat.set_shader_parameter("ring", A); City.sea_mat.set_shader_parameter("rings", _rings.size())
	_was = _rings.size()
	for p: People.Person in game.people.list:
		if Moves.swims_(p): p.soak = 1.0
		elif p.soak > 0: p.soak = maxf(0, p.soak - dt / 90.0)

func tick(dt: float) -> void:
	_t -= dt; var me: People.Person = game.me; var m := game.moves as Moves
	if _t <= 0: _t = .25; _wrecks(); _spread(); _roof_things()
	bed.tick(dt); shark.tick(dt); _water(dt); _near = {}; var bd := REACH; var n := 0; var c: Vector3 = game.cam.global_position
	if m.swims(me):
		var o := Vector3(me.x, me.y + .6, me.z) + Vector3(sin(me.yaw), 0, cos(me.yaw)) * .5
		for id: String in _items:
			var it: Dictionary = _items[id]; var d: float = o.distance_to(it.at + Vector3.UP * .15); if d < bd: bd = d; _near = it; it.id = id
			var e: float = c.distance_to(it.at); if m.eye and n < 12 and e < 20: var s := pow(maxf(0, sin(game.clock * 150 + it.at.x)), 6.0) * .7 + .12; _glint.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * s * (.35 + e * .035)), it.at + (c - it.at).normalized() * .3 + Vector3.UP * .22)); n += 1
	_glint.visible_instance_count = n
	for i in _tins: if absf(_tins[i].at.y - me.y) < 1.3 and Vector2(_tins[i].at.x - me.x, _tins[i].at.z - me.z).length() < 1.3 and not game.car:
		rec()["map%d" % i] = 1; _tins[i].n.queue_free(); _tins.erase(i); game.cash += 500; Sfx.play("go"); Sfx.buzz(30, .6); var k := maps(); game.hud.toast("지도 조각 %d/%d  +$500" % [k, MAPS.size()] if k < MAPS.size() else "지도가 완성됐어요! 큰 돛배의 자리와 상자 번호를 알아냈어요"); _done(); game.save(); break
	if _later > 0: _later -= dt; if _later <= 0: game.hud.passed("바다와 옥상의 비밀을 모두 찾았어요", 50000)
