class_name Outdoors
extends Node3D
## 도시 밖에서 할 일: 부두 낚시, 모닥불에서 쉬기, 온천

## [이름, 가장 가벼운 것 kg, 가장 무거운 것, kg값, 드문 정도(클수록 흔함), 사는 물(0 호수, 1 바다), 밤에만, 먼바다에서만(배를 타고)]
const FISH := [["블루길", .1, .6, 9, 10, 0, false], ["배스", .5, 4.5, 16, 7, 0, false], ["무지개송어", .4, 3.5, 24, 6, 0, false], ["메기", 1.5, 14.0, 12, 4, 0, true], ["민물 강꼬치고기", 2.0, 16.0, 22, 2, 0, false], ["황금 송어", .8, 4.0, 160, .4, 0, false], ["잉어", 1.0, 14.0, 8, 6, 0, false], ["철갑상어", 12.0, 90.0, 14, .5, 0, false],
	["고등어", .2, 1.4, 12, 10, 1, false], ["줄무늬농어", 1.0, 18.0, 15, 6, 1, false], ["넙치", .8, 11.0, 20, 5, 1, false], ["대구", 2.0, 24.0, 11, 4, 1, false], ["붕장어", .6, 5.0, 26, 4, 1, true], ["참다랑어", 40.0, 260.0, 7, .5, 1, false], ["붉돔", .6, 9.0, 28, 4, 1, false], ["방어", 3.0, 34.0, 13, 5, 1, false, true], ["청새치", 60.0, 380.0, 9, 1.0, 1, false, true], ["청상아리", 50.0, 320.0, 8, 1.2, 1, true, true]]
## 낚싯대 [이름, 설명, 값, 줄이 팽팽해지는 정도]와 미끼 [이름, 설명, 열 개 값, 기다리는 시간, 귀한 것이 물 가능성]
const RODS := [["대나무 낚싯대", "부두에서 빌려 써요", 0, 1.0], ["카본 낚싯대", "물가 어디서나, 내 배에서도 던져요. 줄이 덜 끊어져요", 450, .78], ["빅게임 릴", "다랑어와 청새치도 버티는 굵은 줄이에요", 2600, .5]]
const BAITS := [["지렁이", "", 0, 1.0, 1.0], ["반짝이 루어", "더 빨리 물어요", 25, .5, 1.6], ["살아 있는 미끼", "크고 귀한 물고기가 잘 물어요", 60, .8, 2.4]]
const JUNK := ["낡은 장화", "젖은 신문지", "녹슨 깡통"]
var game; var st := "" ## "" 아님, wait 기다림, bite 입질, reel 감는 중
var t := 0.0; var pier := {}; var fish := []; var kg := 0.0; var line := 0.0; var tight := 0.0; var run := 0.0; var pull := 0.0; var home := Vector2.ZERO; var fires := [] ## [자리, 불빛, 불꽃]
var _fish: MeshInstance3D; var _wet: Array = []; var _wet_t := 0; var _leap := 0.0; var _show_t := 0.0; var boat = null; var last := [] ## 보여 줄 물고기, 물가 찾기, 뛰어오르기, 낚시하는 배
var _rod: MeshInstance3D; var _cord: MeshInstance3D; var _bob: MeshInstance3D; var _cm := ImmediateMesh.new(); var _float := Vector3.ZERO

func setup(g) -> void:
	game = g; var G := Geo.new(); for q in 5: G.box(0, q * .5, 0, .034 - q * .005, .5, .034 - q * .005, Color("#c98f3a") if q else Color("#22262a"))
	_rod = MeshInstance3D.new(); _rod.mesh = G.mesh(Geo.mat()); add_child(_rod); _cord = MeshInstance3D.new(); _cord.mesh = _cm; _cord.material_override = Geo.mat({albedo_color = Color("#e8ecee"), shading_mode = 0}); add_child(_cord)
	var B := Geo.new(); B.ball(Vector3(0, .03, 0), Vector3(.09, .09, .09), Color("#e23c2e"), 8); B.box(0, .1, 0, .02, .2, .02, Color("#f4f0e4")); _bob = MeshInstance3D.new(); _bob.mesh = B.mesh(Geo.mat()); add_child(_bob); _fish = MeshInstance3D.new(); _fish.visible = false; add_child(_fish); _show(false)
	var F := Geo.new(); for q in 5: var a := q * TAU / 5; var o := Vector3(cos(a), 0, sin(a)) * .22; F.tri(o + Vector3(-.16, 0, 0), o + Vector3(.16, 0, 0), Vector3(o.x * .3, 1.0 - q % 2 * .3, o.z * .3), Color(1.0, .62, .18)); F.tri(o + Vector3(0, 0, -.16), o + Vector3(0, 0, .16), Vector3(o.x * .2, .8 - q % 2 * .2, o.z * .2), Color(1.0, .8, .32))
	var fm := F.mesh(Geo.mat({shading_mode = 0, vertex_color_use_as_albedo = true, cull_mode = 2}))
	for i in World.spots.size():
		if World.spots[i][0] not in ["캠핑장", "온천"]: continue
		var v: Vector2 = World.lay(i)[0]; var y := World.land(v.x, v.y); var camp: bool = World.spots[i][0] == "캠핑장"; var l := OmniLight3D.new(); var f := MeshInstance3D.new()
		if camp: f.mesh = fm; f.position = Vector3(v.x, y + .12, v.y); f.visibility_range_end = 260; add_child(f); l.position = Vector3(v.x, y + 1.3, v.y); l.light_color = Color("#ff9a45"); l.omni_range = 15; l.distance_fade_enabled = true; l.distance_fade_begin = 90; add_child(l)
		else: l.free(); l = null; v = _pool(i)
		fires.append([v, l, f, camp])
	for q in World.stops: # 길가 야영장과 숲길 끝
		if q.k not in ["camp", "glade"]: continue
		var y := World.land(q.c.x, q.c.y); var l := OmniLight3D.new(); var f := MeshInstance3D.new(); f.mesh = fm; f.position = Vector3(q.c.x, y + .12, q.c.y); f.visibility_range_end = 220; add_child(f); l.position = f.position + Vector3.UP * 1.2; l.light_color = Color("#ff9a45"); l.omni_range = 13; l.distance_fade_enabled = true; l.distance_fade_begin = 80; l.visible = false; add_child(l); fires.append([q.c, l, f, true])

static func _pool(i: int) -> Vector2: var L := World.lay(i); var a: float = L[1]; return L[0] + Vector2(-5 * cos(a) + -2 * sin(a), 5 * sin(a) + -2 * cos(a)) # 큰 탕의 자리
func _show(on: bool) -> void: _rod.visible = on; _cord.visible = on; _bob.visible = on
func on() -> bool: return st != ""

## 지금 버튼을 누르면 할 일
func label() -> String:
	match st:
		"wait": return "거두기"
		"bite": return "챔질!"
		"reel": return "감기"
		"show": return "놓아주기"
	if game.car or game.me.inside or game.state != "play" or game.stars > 0 or game.jobs.on() or game.me.down > 0: return ""
	if not _pier().is_empty(): return "낚시하기"
	for f in fires: if f[0].distance_to(Vector2(game.px, game.pz)) < (3.6 if f[3] else 6.5): return "불가에서 쉬기" if f[3] else "온천 하기"
	return ""

## 물가나 멈춘 배에서 던질 수 있나. 다른 버튼이 없을 때만 나온다
func shore() -> String:
	if rod() < 1 or st != "" or game.me.inside or game.state != "play" or game.stars > 0 or game.jobs.on() or game.active >= 0 or game.me.down > 0 or game.hoops.playing(): return ""
	if game.car: return "낚시하기" if Rides.boat(game.car) and absf(game.car.speed()) < 1.5 and World.land(game.car.x, game.car.z) < -1.2 else ""
	_wet_t -= 1; if _wet_t <= 0: _wet_t = 12; _wet = _water()
	return "낚시하기" if _wet.size() else ""
func _water() -> Array:
	var me := Vector2(game.px, game.pz); var y0: float = game.me.y; if y0 > World.SEA + 3.4: return []
	for q in 12:
		var a: float = game.me.yaw + ((q + 1) / 2) * (1 if q % 2 else -1) * TAU / 12; var u := Vector2(sin(a), cos(a)); var p := me + u * 6.5; var o := me + u * 11.0
		if World.land(p.x, p.y) < World.SEA - .3 and World.land(o.x, o.y) < World.SEA - .6 and City.hits(p.x, p.y, .5, y0 + .8).is_empty(): return [u]
	return []
static func lake(v: Vector2) -> bool:
	for l in World.lakes: if absf(v.x - l[1][0]) < 1600 and Geometry2D.is_point_in_polygon(v, _poly(l)): return true
	return false
static var _pl := {}
static func _poly(l: Array) -> PackedVector2Array:
	if not _pl.has(l[0]):
		var P := PackedVector2Array(); for i in l[1].size() / 2: P.append(Vector2(l[1][i * 2], l[1][i * 2 + 1]))
		_pl[l[0]] = P
	return _pl[l[0]]
func rod() -> int: return int(game.jobs.rec.get("rod", 0))
func bait() -> int: var k := int(game.jobs.rec.get("bait", 0)); return k if k and game.jobs.rec.get("bait%d" % k, 0) > 0 else 0
## 보트 가게의 낚시 용품
func gear(S: Shops) -> Array:
	var o := []; var rec: Dictionary = game.jobs.rec
	for i in RODS.size(): var R: Array = RODS[i]; if i: o.append({n = R[0], d = "가지고 있어요" if rod() >= i else R[1], p = -1 if rod() >= i else R[2], on = rod() == i, f = func(): if rod() < i and S.pay(R[2]): rec["rod"] = i; S.note = "이제 물가 어디서나 낚시할 수 있어요"})
	for i in BAITS.size():
		var B: Array = BAITS[i]; var n := int(rec.get("bait%d" % i, 0))
		if i: o.append({n = B[0] + " 10개", d = "%s. 지금 %d개" % [B[1], n], p = B[2], on = bait() == i, f = func(): if S.pay(B[2]): rec["bait%d" % i] = n + 10; rec["bait"] = i})
	return o

func _pier() -> Dictionary:
	var me := Vector2(game.px, game.pz)
	for p in World.piers:
		var q: Vector2 = me - p.a; var s: float = q.dot(p.d); if s > p.L - 9 and s < p.L + 2 and absf(q.x * p.d.y - q.y * p.d.x) < 2.4 and game.me.y < p.y + 1.5: return p
	return {}

func use() -> void:
	match st:
		"wait": _end("낚싯대를 거뒀어요"); return
		"show": _show_t = 0; return
		"bite": st = "reel"; line = 14.0; tight = .35; run = 0; t = 1.0; Sfx.play("splash", .7); return
		"reel": line -= 1.25 if run <= 0 else .35; tight += (.1 if run <= 0 else .24) * clampf(.8 + kg / 30, .8, 1.5) * RODS[rod()][3] * (1.0 + maxf(0, kg - 60) / 260); Sfx.play("tap", .5, 1.3); return
	pier = _pier(); boat = null
	if pier.is_empty() and shore() != "":
		if game.car: boat = game.car; var f: Vector2 = boat.fwd(); pier = {d = Vector2(-f.y, f.x), sea = not lake(Vector2(boat.x, boat.z)), deep = World.land(boat.x, boat.z) < -5.0}
		else: pier = {d = _water()[0], sea = not lake(Vector2(game.px, game.pz) + _water()[0] * 11.0)}
	if pier.is_empty():
		for f in fires: if f[0].distance_to(Vector2(game.px, game.pz)) < 7: _rest(f[3]); return
		return
	st = "wait"; home = Vector2(game.px, game.pz); game.me.speed = 0; game.mv = Vector2.ZERO; if not boat: game.me.yaw = atan2(pier.d.x, pier.d.y); game.me.rod = true
	_cast()

func _cast() -> void:
	var bt: Array = BAITS[bait()]; t = randf_range(4, 11) * bt[3]; if bait(): game.jobs.rec["bait%d" % bait()] -= 1
	var o: Vector2 = home + pier.d.rotated(randf_range(-.3, .3)) * randf_range(9, 13); _float = Vector3(o.x, World.SEA, o.y); Sfx.play("splash", .4); _show(true); fish = []
	var pool := []; var sum := 0.0; var night: bool = game.hour > 20 or game.hour < 5.5
	for f in FISH: if (f[5] == 1) == pier.sea and (night or not f[6]) and (f.size() < 8 or pier.get("deep", false)): sum += f[4] * (bt[4] if f[4] < 5 else 1.0) * (.45 if pier.get("deep", false) and f.size() < 8 and f[4] > 5 else 1.0); pool.append([sum, f])
	var r := randf() * sum * 1.08; for p in pool: if r < p[0]: fish = p[1]; break
	if fish: _fish.mesh = Fish.mesh(fish[0]); kg = snappedf(lerpf(fish[1], fish[2], pow(randf(), 2.6 if bait() < 2 else 1.8)), .1)

func _end(why := "") -> void:
	st = ""; _show(false); _fish.visible = false; _leap = 0; game.me.rod = false; game.me.hoop = {}; boat = null; if why != "": game.hud.toast(why)

func _land() -> void:
	Sfx.play("splash", .8)
	if fish.is_empty(): game.hud.toast(JUNK.pick_random() + "을 건졌어요" if randf() < .5 else "헌 장화 한 짝을 건졌어요"); st = "wait"; _cast(); return
	var k: String = "fish_" + fish[0]; var pay := maxi(3, int(kg * fish[3])); var first: bool = not game.jobs.rec.has(k); var b: bool = game.jobs.best(k, kg); game.cash += pay; Sfx.play("win" if first else "coin"); var n := kinds()
	game.hud.toast("%s %.1fkg  +$%s%s" % [fish[0], kg, game.hud.won(pay), "   새 물고기 %d/%d" % [n, FISH.size()] if first else "   내 최고 기록!" if b else ""])
	if first and n == FISH.size(): game.cash += 5000; game.hud.passed("물고기 도감 완성", 5000)
	game.save(); st = "show"; _show_t = 3.4; _leap = 0; _show(false); game.me.rod = false; if not boat: game.cam_yaw = game.me.yaw + 2.7; game.cam_free = 3.0
func kinds() -> int: return FISH.filter(func(f): return game.jobs.rec.has("fish_" + f[0])).size()

func _rest(camp: bool) -> void:
	if not camp: game.health = game.shops.max_hp; game.clock += 1; game.hour = fposmod(game.hour + 1, 24); game._set_env(); game.save(); Sfx.play("splash", .5); game.hud.toast("온천에 몸을 담갔어요. 한 시간이 지나고 체력이 가득 찼어요"); return
	var h := 6.5 if game.hour > 18 or game.hour < 5 else 20.0; game.clock += fposmod(h - game.hour, 24.0); game.hour = h; game.health = game.shops.max_hp; game.weather.next(); game._set_env(); game.save(); game.hud.toast("해가 뜰 때까지 쉬었어요. 저장했어요" if h < 12 else "모닥불 옆에서 밤을 맞았어요. 저장했어요")

func tick(dt: float) -> void:
	var now := Time.get_ticks_msec() * .001
	for f in fires: if f[3] and f[0].distance_squared_to(Vector2(game.px, game.pz)) < 70000: f[2].scale = Vector3(1, .85 + .2 * sin(now * 11) + .12 * sin(now * 17), 1); f[2].rotation.y = now * .8; f[1].light_energy = 1.5 + .3 * sin(now * 13) + .2 * sin(now * 7.3); f[1].visible = true
	if st == "": return
	var me := Vector2(game.px, game.pz)
	if boat: if game.car == boat and absf(boat.speed()) < 2.5 and boat.thr < .2: home = me
	if game.car != boat or game.me.down > 0 or game.stars > 0 or me.distance_to(home) > 1.6 or game.state != "play": _end("낚시를 그만뒀어요" if game.state == "play" else ""); return
	t -= dt; var dip := sin(now * 2) * .03
	match st:
		"show": # 잡은 물고기를 두 손으로 들어 보인다
			_show_t -= dt; var L := Fish.size(fish[0], kg); var y: float = game.me.yaw; var f3 := Vector3(sin(y), 0, cos(y)); var sd := Vector3(cos(y), 0, -sin(y)); var at := Vector3(game.px, game.me.y + 1.12 + .02 * sin(now * 2), game.pz) + f3 * (.36 + minf(L * .06, .1)); var S := minf(L, 1.7)
			if boat: f3 = Vector3(pier.d.x, 0, pier.d.y); sd = Vector3(-f3.z, 0, f3.x); at = Vector3(boat.x, boat.y + 1.5, boat.z) + f3 * (boat.spec.W * .5 + .5); S = minf(L, 2.6)
			else: game.me.hoop = {m = "two", at = at - Vector3(0, .07, 0)}
			_fish.visible = true; _fish.transform = Transform3D(Basis(f3, .16 * sin(now * 9) * clampf(_show_t - 1.6, 0, 1)) * Basis(-f3, Vector3.UP, sd).scaled(Vector3.ONE * S), at)
			if _show_t <= 0: st = "wait"; _fish.visible = false; game.me.hoop = {}; if not boat: game.me.rod = true
			if st == "wait": _cast()
			if st == "show": return
		"wait":
			if t < 1.2 and t > .9: dip = -.08 # 살짝 건드린다
			if t <= 0: st = "bite"; t = 1.5; Sfx.play("splash", .5)
		"bite": dip = -.22 + sin(now * 30) * .05; if t <= 0: st = "wait"; game.hud.toast("놓쳤어요. 찌가 쑥 들어가면 바로 누르세요"); _cast()
		"reel":
			if t <= 0:
				if run > 0: t = randf_range(1.2, 2.6); run = 0
				else: run = 1; t = randf_range(.7, 1.5) + minf(kg / 60, 1); Sfx.play("splash", .5); if fish and kg > 1.5 and randf() < .6: _leap = .95
			var w := clampf(.5 + kg / 25, .5, 1.6); line += (1.5 * w if run > 0 else .25) * dt; tight = clampf(tight - .34 * dt + (.16 * w * dt if run > 0 else 0.0), 0, 1.2); dip = -.25
			var c: Vector2 = home + pier.d * clampf(line, 1.5, 22); _float.x = lerpf(_float.x, c.x + sin(now * 2.2) * (1.6 if run > 0 else .4), 3 * dt); _float.z = lerpf(_float.z, c.y + cos(now * 1.7) * (1.6 if run > 0 else .4), 3 * dt)
			if tight >= 1.0: game.hud.toast("줄이 끊어졌어요! 물고기가 달아날 때는 쉬세요"); Sfx.play("parry", .5); st = "wait"; _cast()
			elif line > 24: game.hud.toast("너무 멀리 달아났어요"); st = "wait"; _cast()
			elif line <= 1.0: _land()
	if st == "": return
	_leap = maxf(0, _leap - dt); _fish.visible = _leap > 0 # 큰 물고기는 물 위로 뛰어오른다
	if _leap > 0: var k := 1 - _leap / .95; var S := minf(Fish.size(fish[0], kg), 2.8); var a := lerpf(-1.15, 1.15, k); var y1 := atan2(pier.d.y, -pier.d.x); _fish.transform = Transform3D((Basis(Vector3.UP, y1) * Basis(Vector3.RIGHT, a) * Basis(Vector3.BACK, sin(now * 26) * .35)).scaled(Vector3.ONE * S), Vector3(_float.x, World.SEA + sin(k * PI) * (.5 + S * .55) - .3 * S, _float.z) + Vector3(cos(y1 - PI / 2), 0, -sin(y1 - PI / 2)) * (k - .5) * 1.6)
	if _leap > 0 and _leap - dt <= .04: Sfx.play("splash", .8)
	# 낚싯대와 줄
	var g: Transform3D = game.me.grip; if boat: g = Transform3D(Basis(), Vector3(boat.x, boat.y + 1.0, boat.z) + Vector3(pier.d.x, 0, pier.d.y) * boat.spec.W * .42)
	var bend := .95 - (.3 if st == "reel" else 0.0); var y: float = game.me.yaw if not boat else atan2(pier.d.x, pier.d.y); var d := Vector3(sin(y) * cos(bend), sin(bend), cos(y) * cos(bend)); var right := d.cross(Vector3.UP).normalized()
	_rod.transform = Transform3D(Basis(right, d, right.cross(d)), g.origin); var tip := g.origin + d * 2.45; _bob.position = _float + Vector3(0, dip + World.SEA * 0, 0); var e := _bob.position + Vector3(0, .15, 0)
	_cm.clear_surfaces(); _cm.surface_begin(Mesh.PRIMITIVE_LINE_STRIP); for q in 13: var k := q / 12.0; _cm.surface_add_vertex(tip.lerp(e, k) - Vector3(0, sin(k * PI) * (.7 if st == "wait" else .12), 0))
	_cm.surface_end()

## 화면에 그릴 것: 물고기까지의 거리와 줄의 팽팽함
func draw(h: Hud, s: Vector2) -> void:
	if st == "bite": h._t(h.big, Vector2(s.x / 2, s.y * .4), "입질!", 64, Hud.SUNC, HORIZONTAL_ALIGNMENT_CENTER)
	if st == "wait" and rod(): h._t(h.txt, Vector2(s.x / 2, s.y - h.ins.w - 30), BAITS[bait()][0] + (" %d개" % game.jobs.rec.get("bait%d" % bait(), 0) if bait() else ""), 20, Color(Hud.PAPER, .85), HORIZONTAL_ALIGNMENT_CENTER)
	if st != "reel": return
	var w := 320.0; var x := s.x / 2 - w / 2; var y := s.y - h.ins.w - 66; h._box(Rect2(x - 18, y - 40, w + 36, 92), Color(Hud.INK, .72), 16)
	h._t(h.txt, Vector2(x, y - 14), "달아나요! 잠깐 쉬세요" if run > 0 else "지금 감으세요", 20, Hud.RED if run > 0 else Hud.PAPER, 0, -1, false); h._t(h.txt, Vector2(x + w, y - 14), "%.0fm" % maxf(line, 0), 20, Hud.PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
	h._box(Rect2(x, y, w, 12), Color(Hud.PAPER, .2), 6); h._box(Rect2(x, y, maxf(12, w * minf(tight, 1)), 12), Hud.RED if tight > .75 else Hud.SUNC if tight > .45 else Hud.TEAL, 6)
	h._box(Rect2(x, y + 24, w, 8), Color(Hud.PAPER, .2), 4); h._box(Rect2(x, y + 24, maxf(8, w * clampf(1 - line / 24, 0, 1)), 8), Hud.PAPER, 4)
