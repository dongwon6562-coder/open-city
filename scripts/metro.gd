class_name Metro
extends Node3D
## 지하철: 땅 위의 역 건물, 승강장, 열차. 승강장과 열차는 한 벌뿐이고, 탄 역의 땅속(DEEP)으로 옮겨 다닌다.
## 열차에 타면 열차는 제자리에 있고 승강장과 굴이 뒤로 지나간다. 굴 한가운데에서 나를 다음 역 밑으로 옮긴다.

const DEEP := -70.0
const LINES := [
	{name = "1호선", col = "#2f9a5a", st = ["노스포인트", "메이플 힐", "스크린 스퀘어", "다운타운", "코랄 비치"]},
	{name = "2호선", col = "#e07b24", st = ["오크리지", "웨스트게이트", "올드 마켓", "스크린 스퀘어", "벨포드", "린던", "코럴 하이츠"]},
	{name = "3호선", col = "#3a78c9", st = ["아이언 베이", "브릭야드", "올드 마켓", "다운타운", "이스트 피어", "캐너리"]}]
const NEAR := {"노스포인트" = Vector2(20, -1200), "메이플 힐" = Vector2(-60, -860), "스크린 스퀘어" = Vector2(20, -110), "다운타운" = Vector2(110, 320), "코랄 비치" = Vector2(130, 1160), "오크리지" = Vector2(-1040, -840), "웨스트게이트" = Vector2(-900, -210), "올드 마켓" = Vector2(-240, 260),
	"벨포드" = Vector2(300, -340), "린던" = Vector2(800, -430), "코럴 하이츠" = Vector2(1060, -860), "아이언 베이" = Vector2(-880, 850), "브릭야드" = Vector2(-850, 190), "이스트 피어" = Vector2(720, 420), "캐너리" = Vector2(1050, 190)}
static var stations := []; static var lots := {} ## 건물 번호 -> 역

## 역 자리를 고른다. 도시를 짓기 전에 불러서 그 자리에 건물 대신 역을 세운다
static func plan() -> void:
	if stations.size(): return
	var l := []; for n in NEAR: l.append({id = "sub_" + n, k = "sub", name = n + "역", stop = n, near = NEAR[n], gem = false, acts = {}, seats = []})
	stations = Town.seat(l)
	for s in stations: lots[s.lot] = s; s.lines = range(LINES.size()).filter(func(i): return s.stop in LINES[i].st)
static func at_stop(n: String) -> Dictionary:
	for s in stations: if s.stop == n: return s
	return {}

# ---------- 땅 위의 역 건물 (Builder의 지역 좌표, +z가 길) ----------
static func house(b: Builder, j: int, w: float, d: float) -> void:
	var s: Dictionary = lots[j]; var lt := b.lite; var g := b._b("far" if lt else "plain", 0, 0); var W := minf(w - .6, 9.0); var D := minf(d - 1.0, 8.0); var z0 := d / 2 - .3; var zc := z0 - D / 2; var gn := Color("#3d8a6c"); var brick := Color("#8a4a38")
	if not lt: _top(g, 0, 3.74, zc, W + .5, D + .5, Color("#cfcabb"))
	b.base(w, d, Color("#a8a49a")); g.box(0, .16, zc - D * .32, W, 3.6, D * .36, brick); g.box(0, 3.76, zc, W + .5, .34, D + .5, gn); g.box(0, 4.1, zc, W * .72, .5, D * .6, gn.darkened(.15)); b.box_col(0, zc - D * .32, W, D * .36, 4.0)
	if lt: return
	for sx: int in [-1, 1]: # 기둥과 옆 유리
		for q in 2: g.box(sx * W * .5 - sx * .12, .16, zc + D * (.46 - q * .5), .2, 3.6, .2, gn)
		g.box(sx * (W * .5 - .12), .16, zc + D * .2, .06, 1.1, D * .5, gn.lightened(.08))
		b.box_col(sx * (W * .5 - .12), zc + D * .2, .2, D * .52, 3.6)
	g.box(0, .165, zc + D * .1, W * .5, .02, D * .44, Color("#0b0c0d")); for q in 7: g.box(0, .19, zc + D * .3 - q * D * .062, W * .48, .012, D * .03, Color("#a9a59b").darkened(q * .13)) # 내려가는 계단
	for sx: int in [-1, 1]: g.box(sx * W * .26, .16, zc + D * .1, .1, 1.0, D * .44, gn)
	g.box(0, 3.0, z0 + .02, W, .72, .12, Color("#121416")); var n: int = s.lines.size()
	for i in n: g.box(-W * .5 + .5 + i * .62, 3.14, z0 + .1, .46, .46, .03, Color(LINES[s.lines[i]].col))
	b._b("sign", 0, zc).box(0, 3.62, zc + D * .3, W * .7, .06, .3, Color(1.3, 1.25, 1.1)); b._b("sign", 0, zc).box(0, 2.6, zc - D * .13, W * .5, .5, .05, Color("#f4efe2")) # 처마 밑 등과 안내판
	for sx: int in [-1, 1]: b._b("sign", sx * W * .5, z0).ball(Vector3(sx * W * .5 - sx * .1, 2.72, z0 + .24), Vector3(.2, .2, .2), Color("#8fe0a8"), 10)

# ---------- 승강장과 열차 ----------
var game; var cur := {}; var _plat: Node3D; var _train: Node3D; var _tube: Node3D; var _doors: Array[Node3D] = []; var _names: Array[Label3D] = []; var _sign: Label3D; var _in_sign: Label3D; var _stripe: StandardMaterial3D; var _light: Array[OmniLight3D] = []
var state := "wait"; var t := 0.0; var tx := 0.0; var off := 0.0; var open := 0.0; var line := 0; var dir := 1; var turn := 0; var aboard := false; var v := 0.0; var half := false; var next := {}; var crowd := []; var exit_at = null
const PL := 30.0 ## 승강장 길이의 절반
const CARS := 3; const CL := 17.0
const DOORS := [-22.6, -17.0, -11.4, -5.6, 0.0, 5.6, 11.4, 17.0, 22.6]
const PILLARS := [-24.5, -17.5, -10.5, -3.5, 3.5, 10.5, 17.5, 24.5]

func setup(g) -> void:
	game = g; plan(); var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	for s in stations:
		s.street = s.out; s.axis = Vector2(0, 1); s.side = Vector2(1, 0); s.cam = Vector2(1e6, 0); s.till = s.cam; s.safe = s.cam; s.box = s.cam; s.door = s.cam
		var n: Node3D = game.make_marker(Color(LINES[s.lines[0]].col)); n.position = Vector3(s.at.x, City.ground(s.at.x, s.at.y) + .05, s.at.y); n.visible = true; n.get_node("ring").scale = Vector3(.95, .55, .95); n.get_node("gem").visible = false; s.node = n
		var l := Label3D.new(); l.text = s.name; l.font = font; l.font_size = 72; l.pixel_size = .0045; l.outline_size = 18; l.modulate = Color(LINES[s.lines[0]].col).lightened(.5); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 2.5; l.visibility_range_end = 60; n.add_child(l)

func near_door() -> Dictionary:
	var me := Vector2(game.px, game.pz)
	for s in stations: if absf(s.at.x - me.x) < 2.4 and absf(s.at.y - me.y) < 2.4: exit_at = null; return s
	for q in City.subs: if q.distance_to(me) < 2.6: # 길가의 작은 입구는 가장 가까운 역으로 이어진다
		var b: Dictionary = stations[0]; for s in stations: if s.at.distance_to(me) < b.at.distance_to(me): b = s
		exit_at = me; return b
	return {}

func _box(g: Geo, x: float, y: float, z: float, w: float, h: float, d: float, c: Color) -> void: g.box(x, y, z, w, h, d, c)
static func _top(g: Geo, x: float, y: float, z: float, w: float, d: float, c: Color) -> void: g.quad(Vector3(x, y, z), Vector3(w / 2, 0, 0), Vector3(0, 0, d / 2), Vector3.DOWN, c) ## 아래에서 보이는 천장
func _node(parts: Array) -> Node3D:
	var n := Node3D.new(); add_child(n)
	for e in parts: if e[0].p.size(): var m := MeshInstance3D.new(); m.mesh = e[0].mesh(e[1]); m.cast_shadow = 0; n.add_child(m)
	return n

func _make() -> void:
	var mt := Geo.mat({roughness = .55, metallic_specular = .4}); var lm := Geo.mat({shading_mode = 0}); var glm := Geo.mat({transparency = 1, roughness = .08, metallic_specular = .8}); var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf"); var rg := RandomNumberGenerator.new(); rg.seed = 4
	# 승강장
	var g := Geo.new(); var lit := Geo.new(); var tile := Color("#dcd8cc"); var fl := Color("#8f8c86")
	for a in 30: for b in 4: _box(g, -29 + a * 2.0, -.1, 1.0 + b * 1.85, 1.97, .1, 1.82, fl.darkened(.05 * ((a + b) % 2) + rg.randf() * .03))
	_box(g, 0, -.14, 3.8, 60, .05, 7.7, fl.darkened(.4)); _box(g, 0, -.1, 7.82, 60, .12, .4, Color("#d8b02a")); _box(g, 0, -1.3, 8.0, 60, 1.2, .1, Color("#4a4844"))
	_box(g, 0, -1.4, 9.7, 76, .1, 3.6, Color("#3a3834")); for q in 60: _box(g, -36 + q * 1.22, -1.3, 9.6, .28, .12, 2.4, Color("#2a231d"))
	for s in [-1, 1]: _box(g, 0, -1.18, 9.6 + s * .72, 76, .14, .08, Color("#a8a49c"))
	for z: float in [-.1, 11.5]:
		var fz := .06 if z < 1 else -.06; _box(g, 0, -1.4, z, 60, 5.0, .2, tile); for q in 5: _box(g, 0, .55 * q, z + fz * 1.8, 60, .02, .02, tile.darkened(.25))
		for q in 60: _box(g, -29.5 + q, -1.0 if z > 1 else 0.0, z + fz * 1.8, .02, 3.4, .02, tile.darkened(.18))
		_box(g, 0, 2.3, z + fz * 2.2, 60, .36, .03, Color("#2f6f5a")); _box(g, 0, 0 if z < 1 else -1.0, z + fz * 2.2, 60, .16, .04, Color("#3a3a38"))
	for q in 10: _top(g, -27 + q * 6.0, 3.4, 5.7, 5.9, 12.0, Color("#77736a").darkened(.06 * (q % 2)))
	_top(g, 0, 3.41, 5.7, 60, 12.0, Color("#33312d"))
	for s in [-1, 1]: _top(g, s * 34, 2.9, 9.7, 8, 4, Color("#151412"))
	_box(g, 0, 3.4, 5.7, 60, .1, 12.0, Color("#6a675f")); for q in 13: _box(g, -30 + q * 5.0, 3.1, 5.7, .3, .32, 11.6, Color("#4f5a54"))
	for q in 10: _box(lit, -27 + q * 6.0, 3.28, 3.0, 3.6, .05, .3, Color(1.35, 1.35, 1.25)); _box(lit, -27 + q * 6.0, 3.28, 6.9, 3.6, .05, .2, Color(1.2, 1.2, 1.1))
	for x: float in PILLARS: _box(g, x, 0, 6.2, .34, 3.4, .34, Color("#2f6f5a")); _box(g, x, 0, 6.2, .5, .2, .5, Color("#24483c")); _box(g, x, 3.1, 6.2, .56, .3, .56, Color("#24483c"))
	for q in 5: # 벤치와 광고판
		var x := -14.0 + q * 9.0; _box(g, x, .42, .6, 2.4, .07, .5, Color("#8a6240")); for s in [-1, 1]: _box(g, x + s * 1.0, 0, .6, .08, .42, .45, Color("#4a4e54"))
		_box(g, x + 4.2, .9, .06, 2.6, 1.3, .05, Color("#2a2a28")); var c := Color.from_hsv(rg.randf(), .5, .8); _box(g, x + 4.2, .97, .1, 2.45, 1.16, .02, c); _box(g, x + 3.7, 1.1, .115, 1.0, .5, .01, c.lightened(.5)); _box(g, x + 4.6, 1.75, .115, 1.4, .16, .01, Color("#f4efe2")); _box(g, x + 4.6, 1.5, .115, 1.0, .08, .01, Color("#f4efe2"))
	_box(g, 9.0, 0, .5, .5, .8, .5, Color("#4a6a58")); _box(g, 9.0, .8, .5, .54, .06, .54, Color("#2f463b"))
	for q in 12: _box(g, -25.9 - q * .3, 0, 1.5, .3, .17 * (q + 1), 2.8, Color("#9a968c").darkened(.05 * (q % 2)))
	for z: float in [.12, 2.95]: _box(g, -27.6, .9, z, 3.6, .06, .06, Color("#c9c4b6")); _box(g, -25.8, 0, z, .07, 1.0, .07, Color("#c9c4b6"))
	_box(lit, -26.2, 2.62, 1.5, .06, .34, 1.2, Color(.3, 1.3, .6)) # 나가는 곳
	for s in [-1, 1]: _box(g, s * 30.1, 0, 3.9, .2, 3.4, 8.2, tile.darkened(.1)); _box(g, s * 30.1, 2.75, 9.8, .3, .8, 3.8, Color("#23211f")); _box(g, s * 34, -1.4, 7.95, 8, 4.8, .1, Color("#1d1b19")); _box(g, s * 34, -1.4, 11.6, 8, 4.8, .1, Color("#1d1b19")); _box(g, s * 38, -1.4, 9.7, .1, 4.8, 4, Color("#050505")); _box(g, s * 34, 2.75, 9.7, 8, .1, 4, Color("#151412"))
	_plat = _node([[g, mt], [lit, lm]])
	for x: float in [-18, 0, 18]: for z: float in [.14, 11.3]:
		var l := Label3D.new(); l.font = font; l.font_size = 96; l.pixel_size = .0052; l.outline_size = 0; l.modulate = Color("#f4efe2"); l.position = Vector3(x, 2.48 if z < 1 else 2.0, z); l.rotation.y = 0.0 if z < 1 else PI; _plat.add_child(l); _names.append(l)
		if z > 1: var bg := Geo.new(); _box(bg, x, 1.66, 11.38, 5.4, .72, .03, Color("#15181a")); var m := MeshInstance3D.new(); m.mesh = bg.mesh(mt); _plat.add_child(m)
	_sign = Label3D.new(); _sign.font = font; _sign.font_size = 64; _sign.pixel_size = .0045; _sign.outline_size = 0; _sign.modulate = Color("#ffd98f"); _sign.position = Vector3(-8, 2.72, 5.9); _plat.add_child(_sign); var sb := Geo.new(); _box(sb, -8, 2.5, 5.85, 5.4, .46, .06, Color("#101214")); var sm := MeshInstance3D.new(); sm.mesh = sb.mesh(mt); _plat.add_child(sm); _sign.double_sided = true
	# 열차: 칸 세 개가 이어져 있다. 승강장 쪽(z-)으로 문이 열린다
	g = Geo.new(); lit = Geo.new(); var gl := Geo.new(); var st := Geo.new(); var steel := Color("#b9bec2"); var in_ := Color("#d8d6cf"); var Z0 := 8.15; var Z1 := 11.0; var zc := (Z0 + Z1) / 2
	var X := CARS * CL / 2; _box(g, 0, -.55, zc, X * 2, .5, 2.5, Color("#2a2c2e")); _box(g, 0, -.06, zc, X * 2, .06, Z1 - Z0, Color("#5c5a57")); _box(g, 0, 2.5, zc, X * 2, .14, Z1 - Z0, steel.darkened(.1)); _top(g, 0, 2.38, zc, X * 2 - .1, Z1 - Z0 - .1, in_.lightened(.1))
	for q in 30: _box(g, -X + .85 + q * 1.7, 2.35, zc, .03, .03, Z1 - Z0 - .1, in_.darkened(.2))
	for q in 9: _box(g, -X + 2.8 + q * 5.6, -.95, zc, 1.9, .5, 1.6, Color("#1d1e20"))
	for e: Array in [[Z0, 1.0], [Z1, -1.0]]:
		var z: float = e[0]; var s: float = e[1]; var x := -X; var cuts := []
		for dx: float in DOORS: cuts.append([dx - .68, dx + .68])
		cuts.append([X, X])
		for c: Array in cuts: # 문 사이의 벽: 아래판, 창, 위판
			var a: float = x; var b: float = c[0]; var m := (a + b) / 2; var w := b - a
			_box(g, m, 0, z, w, .95, .09, steel); _box(st, m, .72, z - s * .052, w, .12, .01, Color.WHITE); _box(g, m, 1.95, z, w, .55, .09, steel); _box(g, m, 0, z + s * .05, w - .02, .95, .02, in_); _box(g, m, 1.95, z + s * .05, w - .02, .42, .02, in_)
			var n := maxi(1, roundi(w / 1.5)); for q in n + 1: _box(g, a + w * q / n, .95, z, .1, 1.0, .08, steel)
			_box(gl, m, .95, z, w, 1.0, .02, Color(.55, .65, .7, .22)); if w > 1.6: _box(g, m, .4, z + s * .3, w - .24, .1, .5, Color("#c9772c")); _box(g, m, .5, z + s * .09, w - .24, .5, .08, Color("#d88a3a")); _box(g, m, 0, z + s * .22, w - .3, .4, .3, Color("#6a6d70"))
			for q in mini(3, int(w / 1.2)): _box(lit, a + (q + .5) * w / mini(3, int(w / 1.2)), 2.02, z + s * .063, .9, .26, .01, Color.from_hsv(rg.randf(), .35, .95))
			x = c[1]
		for dx: float in DOORS: _box(g, dx, 2.1, z, 1.4, .4, .09, steel); if s < 0: _box(g, dx, 0, z, 1.36, 1.0, .07, steel.lightened(.1)); _box(g, dx, 1.75, z, 1.36, .36, .07, steel.lightened(.1)); _box(gl, dx, 1.0, z, 1.3, .75, .02, Color(.55, .65, .7, .22)); _box(g, dx, 1.0, z, .08, .8, .07, steel)
	for s in [-1, 1]: _box(g, s * X, 0, zc, .1, 2.5, Z1 - Z0, steel); _box(st, s * (X + .055), 1.6, zc, .01, .5, 1.6, Color.WHITE); for q in 2: _box(lit, s * (X + .06), .5, zc + (q * 2 - 1) * .9, .02, .16, .3, Color(2.6, 2.4, 1.9) if s > 0 else Color(2.4, .2, .1))
	for c in CARS - 1: var x := -X + CL * (c + 1); for s in [-1, 1]: _box(g, x, 0, zc + s * 1.05, .5, 2.4, .75, Color("#3a3c3f"))
	for q in 17: _box(lit, -X + 1.5 + q * 3.0, 2.33, zc, 2.2, .03, .26, Color(1.45, 1.45, 1.4))
	for dx: float in DOORS: _box(g, dx, 0, zc, .05, 2.4, .05, Color("#dfe3e6"))
	for s in [-1, 1]: _box(g, 0, 1.95, zc + s * .62, X * 2 - .4, .035, .035, Color("#dfe3e6")); for q in 50: _box(g, -X + .8 + q * 1.0, 1.72, zc + s * .62, .1, .2, .03, Color("#e8e6e0"))
	_stripe = Geo.mat({roughness = .5, vertex_color_use_as_albedo = false}); _train = _node([[g, mt], [lit, lm], [gl, glm], [st, _stripe]])
	var dg := Geo.new(); _box(dg, 0, 0, 0, .67, 1.0, .06, steel.lightened(.1)); _box(dg, 0, 1.75, 0, .67, .36, .06, steel.lightened(.1)); for s in [-1, 1]: _box(dg, s * .29, 1.0, 0, .09, .75, .06, steel.lightened(.1))
	var dm := dg.mesh(mt); for dx: float in DOORS: for s in [-1, 1]: var m := MeshInstance3D.new(); m.mesh = dm; m.position = Vector3(dx + s * .34, 0, Z0 - .01); m.set_meta("x", dx + s * .34); m.set_meta("s", s); _train.add_child(m); _doors.append(m)
	_in_sign = Label3D.new(); _in_sign.font = font; _in_sign.font_size = 56; _in_sign.pixel_size = .0032; _in_sign.outline_size = 0; _in_sign.modulate = Color("#ffb347"); _in_sign.rotation.y = -PI / 2; _train.add_child(_in_sign)
	# 굴: 10m마다 되풀이된다
	g = Geo.new(); lit = Geo.new(); for q in 16: var x := -80.0 + q * 10; _top(g, x + 5, 3.5, 9.7, 10, 4, Color("#2a2825")); _box(g, x + 5, -1.4, 7.7, 10, 5.0, .1, Color("#3a3733")); _box(g, x + 5, -1.4, 11.7, 10, 5.0, .1, Color("#3a3733")); for z: float in [7.8, 11.55]: _box(g, x, -1.4, z, .5, 5.0, .16, Color("#55504a")); _box(lit, x + 5, 1.75, z, .7, .16, .06, Color(2.2, 1.7, 1.0)); _box(g, x + 5, 1.1, z, 10, .08, .06, Color("#23211f")); _box(g, x + 5, .8, z, 10, .05, .05, Color("#6a5a3a"))
	_tube = _node([[g, mt], [lit, lm]])
	for q in 4: var l := OmniLight3D.new(); l.omni_range = 11; l.light_energy = 1.0; l.light_color = Color("#fff3df"); add_child(l); _light.append(l)

# ---------- 드나들기 ----------
func place() -> void: # 한 벌뿐인 세트를 지금 역 밑에 놓는다
	position = Vector3(cur.at.x, DEEP, cur.at.y); for l in _names: l.text = cur.stop
func enter(s: Dictionary) -> void:
	if not _plat: _make()
	game.rooms.cur = s; cur = s; visible = true; aboard = false; state = "wait"; t = randf_range(2, 5); tx = 200; off = 0; open = 0; half = false; crowd = []; turn = randi() % 6; place(); _pick()
	var me: People.Person = game.me; me.inside = true; me.base = DEEP; me.x = s.at.x - 24.0; me.z = s.at.y + 2.6; me.y = DEEP; me.yaw = PI / 2; game.px = me.x; game.pz = me.z; game.cam_yaw = PI * .36; game.cam_pitch = .16; game.cam_dist = 2.8
	for q in clampi(int({7: 9, 8: 11, 9: 8, 17: 10, 18: 11, 19: 8}.get(int(game.hour), 5 if game.hour > 6 and game.hour < 23 else 2)), 1, 11): _come(randf_range(-20, 24), randf_range(1.6, 7.0), true)
	Sfx.play("shopdoor", .5); game.hud.fade = 1; game.cam.far = 120.0; game._set_env(); game.hud.toast("%s  ·  %s" % [s.name, " ".join(s.lines.map(func(i): return LINES[i].name))])
func leave() -> void:
	visible = false; crowd = []; aboard = false; game.me.base = Rooms.FLOOR; Sfx.loop("night", 0.0)

func _pick() -> void: # 다음에 올 열차: 이 역의 노선과 방향을 돌아가며
	var o := []; for i in cur.lines: for d in [1, -1]: var k: int = LINES[i].st.find(cur.stop) + d; if k >= 0 and k < LINES[i].st.size(): o.append([i, d])
	turn += 1; var e: Array = o[turn % o.size()]; line = e[0]; dir = e[1]; _show()
func _show() -> void:
	var L: Array = LINES[line].st; var k: int = L.find(cur.stop) + dir
	if k < 0 or k >= L.size(): dir = -dir; k = L.find(cur.stop) + dir
	next = at_stop(L[k]); _stripe.albedo_color = Color(LINES[line].col); _sign.text = "%s  %s 방면" % [LINES[line].name, L[-1] if dir > 0 else L[0]]; _in_sign.text = "%s\n다음 %s" % [LINES[line].name, next.name]

func _come(x: float, z: float, stand := false) -> People.Person:
	var ids: Array = game.folk.visitors(cur, 1); var a := Vector2(cur.at.x + x, cur.at.y + z); var p: People.Person = game.folk.body(ids[0], "ped", a) if ids.size() else game.people.make("ped", a.x, a.y)
	if ids.size(): game.folk.out[ids[0]] = p
	p.inside = true; p.base = DEEP; p.y = DEEP; p.why = "sub"; p.yaw = randf_range(-.6, .6) if stand else 0.0; crowd.append(p); return p
static func rush(h: float) -> float: return maxf(0, 1 - absf(h - 8) / 2) + maxf(0, 1 - absf(h - 18) / 2) ## 출퇴근 시간
func _loc(p) -> Vector2: return Vector2(p.x - cur.at.x, p.z - cur.at.y)
func _in(p) -> bool: return p.z - cur.at.y > 8.05

func fit(q: Vector3) -> Vector3: # 카메라를 승강장이나 열차 안에 둔다
	var x: float = q.x - cur.at.x; var z: float = q.z - cur.at.y; var y := clampf(q.y, DEEP + .4, DEEP + (3.0 if not aboard else 2.25))
	if aboard: x = clampf(x, -25.2, 25.2); z = clampf(z, 8.35, 10.8)
	else: x = clampf(x, -29.6, 29.6); z = clampf(z, .3, 10.9 if state in ["wait", "out"] and absf(tx) > 60 else 7.9)
	return Vector3(cur.at.x + x, y, cur.at.y + z)

func can() -> String:
	var a := _loc(game.me); return "up" if not aboard and a.x < -23.0 and a.y < 3.6 else ""

func _shift(n: Node3D, x: float) -> void: n.position.x = x

## 나를 승강장이나 열차 안에 붙잡아 둔다. 문이 열려 있으면 드나들 수 있다
func _hold(p) -> void:
	var a := _loc(p); var gate := false
	if open > .6 and state == "open": for d: float in DOORS: if absf(a.x - d - tx) < .52: gate = true
	if gate: a.y = clampf(a.y, .4, 10.4)
	elif a.y > 8.05: a.y = clampf(a.y, 8.85, 10.3)
	else: a.y = clampf(a.y, .45, 7.7)
	if a.y > 8.05: a.x = clampf(a.x, tx - 25.0, tx + 25.0)
	else:
		a.x = clampf(a.x, -25.6 if a.y < 3.1 else -29.4, 29.4)
		for x: float in PILLARS: var d := a - Vector2(x, 6.2); if d.length() < .5: a = Vector2(x, 6.2) + d.normalized() * .5
	p.x = cur.at.x + a.x; p.z = cur.at.y + a.y

func tick(dt: float) -> void:
	var me: People.Person = game.me; t -= dt; _hold(me); aboard = _in(me); game.px = me.x; game.pz = me.z
	for p in crowd: if p.flee > 0: _hold(p)
	crowd = crowd.filter(func(p): return not p.gone); if game.stars > 0: game.seen = false
	match state:
		"wait": if t <= 0:
			state = "in"; t = 8.0; tx = -70.4 * dir; Sfx.play("pass", .5, .7)
			for q in int(randf_range(2, 5) * (1.0 + rush(game.hour))): # 타고 온 승객
				var s := -1 if randf() < .5 else 1; var c := _come(tx + DOORS[randi() % 8] + randf_range(1.6, 3.8), 9.57 + s * .3); c.yaw = 0.0 if s < 0 else PI
				if randf() < .65: c.z = cur.at.y + (8.72 if s < 0 else 10.43); c.sit = .5
		"in":
			var was := tx; tx = -.5 * 2.2 * t * t * dir if t > 0 else 0.0; for p in crowd: if _in(p): p.x += tx - was
			v = 2.2 * maxf(t, 0)
			if t <= 0: state = "open"; t = 9.0; v = 0; Sfx.play("shopdoor", .5, .8); _swap()
		"open":
			open = minf(1, open + dt * 1.6) if t > 1.0 else maxf(0, open - dt * 1.6)
			if t <= 0 and open <= 0:
				if aboard: state = "ride"; _go = 0.0; off = 0; v = 0; half = false; t = 0; game.hud.toast("다음 역은 %s이에요" % next.name)
				else: state = "out"; t = 0
				Sfx.play("start", .3, .6)
		"out": # 열차가 떠난다
			v = minf(18, v + 1.8 * dt); var m := v * dt * dir; tx += m; for p in crowd: if _in(p): p.x += m
			if absf(tx) > 90: for p in crowd: if _in(p): p.gone = true
			if absf(tx) > 90: state = "wait"; t = randf_range(5, 9); v = 0; _pick(); for q in 1 + randi() % 3: var c := _come(-24.5, 1.5); c.way = [Vector2(cur.at.x + randf_range(-18, 22), cur.at.y + randf_range(4.5, 7.2)), randf_range(-.5, .5)]
		"ride": _ride(dt)
	for d in _doors: d.position.x = d.get_meta("x") + d.get_meta("s") * open * .62
	_shift(_train, tx); _shift(_plat, off); _tube.visible = state == "ride" or absf(off) > 20; _tube.position.x = fposmod(off, 10.0); _train.visible = absf(tx) < 80; _plat.visible = absf(off) < 90; _in_sign.position = Vector3(24.9, 2.12, 9.57); _in_sign.rotation.y = -PI / 2
	var lx: float = me.x - cur.at.x; for q in 4: _light[q].position = Vector3(clampf(lx, -24, 24) + (q % 2 * 2 - 1) * 5.0, 2.2, 9.6 if q < 2 and (aboard or state != "wait") else 3.6)
	Sfx.loop("night", 0.0)
	if state == "ride" or state in ["in", "out"]: game.shake = maxf(game.shake, .012 * minf(v, 12) / 12 * (1.0 if aboard else .3))
	if game.stars > 0 and Vector2(me.x, me.z).distance_to(game.last_seen) > 260: game.unseen += dt * 1.5; if game.unseen > 6 + game.stars * 2: game.clear_stars(); game.law.post("escape"); game.hud.toast("지하철로 경찰을 따돌렸어요")

## 문이 열리면 몇 명이 내리고 몇 명이 탄다
func _swap() -> void:
	for p in crowd:
		if p.down > 0 or p.stop > 100 or p.flee > 0: continue
		var a := _loc(p); var d: float = DOORS[0]; for x: float in DOORS: if absf(x - a.x) < absf(d - a.x): d = x
		var o: Vector2 = cur.at; var side := randf_range(-.3, .3)
		if _in(p) and randf() < .55: pass
		elif _in(p): p.sit = 0.0; p.way = [o + Vector2(d, 9.4), o + Vector2(d + side, 6.9), o + Vector2(-23.5, 4.2), o + Vector2(-24.6, 1.5), "out"]
		elif randf() < .6: var x := clampf(d + randf_range(-2.2, 2.2), -24, 24); p.way = [o + Vector2(d + side, 7.5), o + Vector2(d + side, 9.4), o + Vector2(x, 9.2 if randf() < .5 else 9.95), randf() * TAU]

## 타고 간다: 승강장이 뒤로 멀어지고, 굴 한가운데에서 다음 역 밑으로 옮겨진다
func _ride(dt: float) -> void:
	const A := 1.5; const TOP := 17.0; const T := 9.0 ## 빨라지기, 가장 빠르게, 절반까지 걸리는 때
	_go += dt
	if not half:
		v = minf(TOP, _go * A); off -= v * dt * dir
		for p in crowd: if not _in(p): p.x -= v * dt * dir; if absf(off) > 60: p.gone = true
		if _go >= T and absf(off) > 95: half = true; _cross(); _rest = 0.0; off = 0.0
	else:
		_rest += dt; var left := T - _rest; v = minf(TOP, maxf(0, left) * A); var far := 0.0; var tt := maxf(0, left); far = .5 * A * tt * tt if tt * A <= TOP else TOP * tt - TOP * TOP / (2 * A); off = far * dir
		if left <= 0: state = "open"; t = 10.0; off = 0; v = 0; half = false; _go = 0.0; Sfx.play("shopdoor", .5, .8); game.hud.toast("%s에 도착했어요" % cur.name); game.save(); _show(); _swap()
var _go := 0.0; var _rest := 0.0
func _cross() -> void:
	var d: Vector2 = next.at - cur.at; var me: People.Person = game.me
	for p in crowd: if not p.gone: p.x += d.x; p.z += d.y
	me.x += d.x; me.z += d.y; game.px = me.x; game.pz = me.z; game.cam_pos += Vector3(d.x, 0, d.y); cur = next; game.rooms.cur = cur; exit_at = null; place()
	for q in randi_range(3, 7): var p := _come(randf_range(-20, 24), randf_range(3.0, 7.0), true); p.x += 0.0
