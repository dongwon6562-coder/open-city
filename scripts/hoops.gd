class_name Hoops
extends Node3D
## 길거리 농구장: 혼자 던지기, 3점 대결, 동네 사람과 1대1.
## 공의 자리와 빠르기는 코트에서 본 좌표(x 길이, y 바닥에서의 높이, z 폭)로 셈한다

const RIM := 11.43; const UP := 3.05; const HOLE := .2286; const R := .12; const BOARD := 11.84; const G := 9.8
const TINT := [["#2f6f8f", "#b5482e"], ["#3f7a4e", "#2b4f86"], ["#7d4a86", "#d08a2e"], ["#b0532f", "#2f5a63"], ["#355c9a", "#7a8f3a"], ["#6b7076", "#a83a32"]]
const RACK := Vector2(-3.4, -8.1) ## 3점 대결을 시작하는 공 받침
const SPOTS := [-1.40, -.72, 0.0, .72, 1.40]
class Ball:
	var at := Vector3(0, R, 0); var v := Vector3.ZERO; var by: People.Person = null; var roll := Basis(); var axis := Vector3.RIGHT; var node: MeshInstance3D
	var t := 0.0; var shot := false; var hit := false; var three := false; var who: People.Person = null; var only: People.Person = null; var money := false; var spare := false; var sure := false ## 던진 뒤 시간, 림으로 가는 중, 막 들어감, 3점선 밖에서 던짐, 던진 사람, 잡을 수 있는 사람, 두 배 공, 3점 대결의 공

var game; var ct := -1; var C: Dictionary = {}; var npc: People.Person = null; var mine: Ball = null; var theirs: Ball = null; var balls: Array[Ball] = []
var mode := "" ## "" 자유, three, duel
var shot := {} ## 내가 던지는 중 {t, k(jump lay dunk), g 골대 ±1, a 떠난 자리, off}
var foe := {} ## 상대의 던지는 중
var score := [0, 0]; var clear := true; var bet := 100; var st := 0; var left := 0; var clock := 0.0; var pts := 0; var good := 0 ## 3점 대결: 자리, 남은 공, 시간, 점수, 연속 성공
var _t := 0.0; var _ai := {}; var _cool := 0.0; var _hand := 0.0; var _still := 0.0; var _ph := 0.0; var _ph2 := 0.0; var _seen := Vector3.ZERO; var _say := ""; var _say_t := 0.0; var _perfect := 0.0
var _nets := []; var _lamps: Array[OmniLight3D] = []; var _ring: Node3D; var _bm: Mesh; var _glow: StandardMaterial3D; var _wait := 0.0

func setup(g) -> void:
	game = g; var sm := func(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://scripts/%s.gdshader" % n); return m
	var cm: ShaderMaterial = sm.call("court"); cm.set_shader_parameter("tar", load("res://assets/tex/asphalt.png")); cm.set_shader_parameter("tar_n", load("res://assets/tex/asphalt_n.png"))
	_bm = SphereMesh.new(); _bm.radius = R; _bm.height = R * 2; _bm.radial_segments = 20; _bm.rings = 10; _bm.material = sm.call("ball")
	_glow = StandardMaterial3D.new(); _glow.albedo_color = Color("#e9e6da"); _glow.emission_enabled = true; _glow.emission = Color("#ffe9bd"); _glow.emission_energy_multiplier = 0.0
	var slab := Geo.new(); slab.box(0, -.4, 0, 31.4, .43, 18.4, Color.WHITE); var floor_ := slab.mesh(cm); var gear := _gear(); var net := _net(sm.call("net")); var wire := _wire(sm.call("wire")); var heads := Geo.new()
	for s: float in [-1.0, 1.0]: for w: float in [-1.0, 1.0]: heads.box(s * 7.6, 6.32, w * 8.75, .62, .05, .26, Color.WHITE)
	var hd := heads.mesh(_glow)
	if Geo.made != null: for m: Mesh in [floor_, gear, wire, hd, net, _bm]: Geo.made.append([m, false, m == gear or m == _bm])
	for i in World.courts.size():
		var c: Dictionary = World.courts[i]; var T := Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.at.x, c.y, c.at.y)); var add := func(m: Mesh, far: float, sh := false) -> MeshInstance3D:
			var n := MeshInstance3D.new(); n.mesh = m; n.transform = T; n.visibility_range_end = far; n.cast_shadow = 1 if sh else 0; add_child(n); return n
		var f: MeshInstance3D = add.call(floor_, 420.0); var tn: Array = TINT[i % TINT.size()]; for q in 2: f.set_instance_shader_parameter(["paint", "key"][q], Color(tn[q]))
		add.call(gear, 260.0, true); (add.call(wire, 130.0) as MeshInstance3D).layers = 2; add.call(hd, 260.0); var two := []
		for s: float in [-1.0, 1.0]: var n: MeshInstance3D = add.call(net, 60.0); n.position += T.basis * Vector3(s * RIM, UP, 0); two.append(n)
		_nets.append(two)
	for i in 2: var l := OmniLight3D.new(); l.omni_range = 20; l.light_color = Color("#ffe6b8"); l.light_energy = 0; l.light_cull_mask = 0xFFFFD; l.visible = false; add_child(l); _lamps.append(l)
	_ring = g.make_marker(Color("#ffb03a")); _ring.visible = false

# ---------- 모양 ----------
static func _gear() -> Mesh:
	var g := Geo.new(); var steel := Color("#6f777b"); var dark := Color("#2c3134")
	for s: float in [-1.0, 1.0]:
		g.body([[0, .17, .17, s * 14.0, 0], [.05, .17, .17, s * 14.0, 0], [.06, .075, .075, s * 14.0, 0], [2.7, .068, .068, s * 14.0, 0]], steel, 2, 12)
		var a := Vector3(s * 14.0, 2.68, 0); for q in 5: var b := Vector3(s * (14.0 - [.12, .42, .9, 1.5, 2.12][q]), [3.0, 3.24, 3.38, 3.43, 3.43][q], 0); Builder._rod(g, a, b, .062, steel); a = b
		for w: float in [-1.0, 1.0]: Builder._rod(g, Vector3(s * 13.1, 3.36, 0), Vector3(s * 11.9, 2.98, w * .42), .022, dark)
		g.box(s * 11.87, 2.9, 0, .05, 1.05, 1.8, Color("#d9dcd8")); var x := s * 11.842; var red := Color("#b23425")
		for w: float in [-1.0, 1.0]: g.box(x, 2.9, w * .875, .006, 1.05, .05, red); g.box(x, 3.17, w * .28, .006, .42, .05, red); g.box(x, [3.90, 2.9][int(w > 0)], 0, .006, .05, 1.8, red); g.box(x, [3.56, 3.13][int(w > 0)], 0, .006, .05, .61, red)
		g.box(s * 11.77, 3.0, 0, .14, .07, .2, Color("#c4501c")); var o := Vector3(s * RIM, UP, 0)
		for q in 22: var u := q * TAU / 22; var w := (q + 1) * TAU / 22; Builder._rod(g, o + Vector3(cos(u), 0, sin(u)) * HOLE, o + Vector3(cos(w), 0, sin(w)) * HOLE, .0105, Color("#d8571d"))
	for s: float in [-1.0, 1.0]: for w: float in [-1.0, 1.0]: # 조명
		g.body([[0, .09, .09, s * 7.6, w * 9.3], [6.4, .05, .05, s * 7.6, w * 9.3]], dark, 2, 8); Builder._rod(g, Vector3(s * 7.6, 6.4, w * 9.3), Vector3(s * 7.6, 6.42, w * 8.6), .035, dark); g.box(s * 7.6, 6.37, w * 8.75, .7, .09, .32, dark)
	# 철망 기둥과 가로대. 길 쪽 두 군데가 트여 있다
	for q in 9: var x := -15.4 + q * 3.85; g.body([[0, .032, .032, x, -9.0], [3.3, .032, .032, x, -9.0]], steel, 2, 6); if q not in [3, 5]: g.body([[0, .032, .032, x, 9.0], [1.25, .032, .032, x, 9.0]], steel, 2, 6)
	for s: float in [-1.0, 1.0]:
		for q in 4: g.body([[0, .032, .032, s * 15.4, -4.5 + q * 4.5], [3.3, .032, .032, s * 15.4, -4.5 + q * 4.5]], steel, 2, 6)
		Builder._rod(g, Vector3(s * 15.4, 3.28, -9), Vector3(s * 15.4, 3.28, 9), .024, steel); Builder._rod(g, Vector3(s * 15.4, 1.22, 9), Vector3(s * 3.85, 1.22, 9), .024, steel)
	Builder._rod(g, Vector3(-15.4, 3.28, -9), Vector3(15.4, 3.28, -9), .024, steel)
	for x: float in [3.2, 6.4]: # 긴 나무 의자
		for q in 3: g.box(x, .43, -8.45 + q * .13, 2.2, .04, .11, Color("#8a6a44"))
		for e: float in [-.85, .85]: g.box(x + e, 0, -8.32, .06, .43, .36, dark)
	for y: float in [.35, .85]: for w: float in [-.13, .13]: Builder._rod(g, Vector3(RACK.x - .85, y, RACK.y - .3 + w), Vector3(RACK.x + .85, y, RACK.y - .3 + w), .014, steel)
	for x: float in [-.85, .85]: for w: float in [-.2, .2]: Builder._rod(g, Vector3(RACK.x + x, 0, RACK.y - .3 + w), Vector3(RACK.x + x, 1.05, RACK.y - .3 + w), .018, dark)
	g.body([[0, .24, .24, 9.2, -8.4], [.8, .28, .28, 9.2, -8.4], [.82, .24, .24, 9.2, -8.4]], Color("#3f5a4a"), 2, 12)
	return g.mesh(Geo.mat({roughness = .55, metallic_specular = .4}))
static func _net(m: Material) -> Mesh:
	var g := Geo.new(); var rad := [.225, .205, .17, .145, .135, .15]; var n := 12
	for k in 5: for q in n: for d: int in [0, 1]:
		var a := (q + k * .5) * TAU / n; var b := a + (.5 if d else -.5) * TAU / n; var p := Vector3(cos(a) * rad[k], -k * .088, sin(a) * rad[k]); var e := Vector3(cos(b) * rad[k + 1], -(k + 1) * .088, sin(b) * rad[k + 1]); var w := (e - p).cross(p).normalized() * .0055; var i := g.p.size()
		for v in [[p - w, k], [p + w, k], [e + w, k + 1], [e - w, k + 1]]: g.p.append(v[0]); g.n.append(Vector3(cos(a), 0, sin(a))); g.u.append(Vector2(0, v[1] / 5.0)); g.c.append(Color.WHITE); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		g.i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return g.mesh(m)
static func _wire(m: Material) -> Mesh:
	var g := Geo.new()
	for e in [[Vector2(-15.4, -9), Vector2(15.4, -9), 3.28], [Vector2(-15.4, -9), Vector2(-15.4, 9), 3.28], [Vector2(15.4, -9), Vector2(15.4, 9), 3.28], [Vector2(-15.4, 9), Vector2(-3.85, 9), 1.22], [Vector2(3.85, 9), Vector2(15.4, 9), 1.22]]:
		var a: Vector2 = e[0]; var b: Vector2 = e[1]; var L := a.distance_to(b); var i := g.p.size(); var n := Vector3(-(b - a).y, 0, (b - a).x).normalized()
		for v in [[a, .04, 0.0], [b, .04, L], [b, e[2], L], [a, e[2], 0.0]]: g.p.append(Vector3(v[0].x, v[1], v[0].y)); g.n.append(n); g.u.append(Vector2(v[2], v[1])); g.c.append(Color.WHITE); g.t.append_array([1.0, 0.0, 0.0, 1.0])
		g.i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return g.mesh(m)
## 부딪히는 것 (builder가 조각을 만들 때 부른다)
static func solid(b: Builder) -> void:
	for s: float in [-1.0, 1.0]: b.circle_col(s * 14.0, 0, .2, 4.0); b.box_col(s * 15.4, 0, .1, 18.0, 3.4); b.box_col(s * 9.6, 9.0, 11.5, .1, 1.4); for w: float in [-1.0, 1.0]: b.circle_col(s * 7.6, w * 9.3, .12, 6.0)
	b.box_col(0, -9.0, 30.8, .1, 3.4); b.box_col(4.8, -8.32, 5.4, .4, .6); b.box_col(RACK.x, RACK.y - .3, 1.8, .45, 1.1)

# ---------- 자리 ----------
func loc(p) -> Vector2: return World.on_court(C, p.x, p.z)
func out(v: Vector3) -> Vector3: return Vector3(C.at.x, C.y + .03, C.at.y) + Basis(Vector3.UP, C.yaw) * v
func into(v: Vector3) -> Vector3: return Basis(Vector3.UP, -C.yaw) * (v - Vector3(C.at.x, C.y + .03, C.at.y))
static func far(v: Vector2, g: float) -> float: return v.distance_to(Vector2(g * RIM, 0))
static func beyond(v: Vector2, g: float) -> bool: return absf(v.y) > 6.1 if v.x * g > 8.54 else far(v, g) > 6.75
func side() -> float: return -1.0 if mode == "duel" else 1.0 if mode == "three" else (1.0 if loc(game.me).x >= 0 else -1.0)
func busy() -> bool: return shot.size() > 0
func playing() -> bool: return mode != ""

# ---------- 열고 닫기 ----------
func _ball(at: Vector3) -> Ball:
	var b := Ball.new(); b.at = at; b.node = MeshInstance3D.new(); b.node.mesh = _bm; add_child(b.node); balls.append(b); return b
func _open(i: int) -> void:
	ct = i; C = World.courts[i]; mine = _ball(Vector3(8.6, R, 1.8)); npc = null; theirs = null; _wait = .3
	for q in 2: _lamps[q].position = out(Vector3([-7.0, 7.0][q], 6.0, 0))
func _close() -> void:
	if mode != "": quit("")
	for b in balls: b.node.queue_free()
	balls = []; if npc: _free(npc)
	for p: People.Person in game.people.list: p.hoop = {}; p.hop = 0
	npc = null; mine = null; theirs = null; ct = -1; shot = {}; foe = {}; for l in _lamps: l.visible = false
func _free(p: People.Person) -> void: p.hoop = {}; p.hop = 0; p.kind = "ped"; p.e = null; p.did = ""; p.gone = Vector2(p.x - game.px, p.z - game.pz).length() > 45

## 코트에서 혼자 던지고 있는 동네 사람
func _regular() -> void:
	if npc or game.hour < 7.5 or game.hour > 23 or game.weather.rain > .3 or game.stars > 0: return
	var v3 := out(Vector3(-7.5, 0, 1.5)); var v := Vector2(v3.x, v3.z); var l: Array = game.folk.visitors({at = C.at}, 6).filter(func(q): return not game.folk.souls[q].old and game.folk.like(_who(q)) > -3)
	if l.size(): npc = game.folk.body(l[0], "npc", v); game.folk.out[l[0]] = npc
	else: npc = game.people.make("npc", v.x, v.y)
	npc.y = C.y; npc.umb = false; npc.carry = ""; theirs = _ball(Vector3(-7.5, 1, 1.5)); theirs.by = npc; _ai = {to = Vector2(-6, 3), t = 0.0}
func _who(id: int) -> People.Person: var p := People.Person.new(); p.id = id; return p
func pal() -> String: return game.folk.souls[npc.id].name if npc and npc.id >= 0 else "동네 친구"

# ---------- 버튼 ----------
func holding() -> bool: return balls.any(func(b): return b.by == game.me)
func held() -> Ball:
	for b in balls: if b.by == game.me: return b
	return null
func _can() -> bool: return ct >= 0 and not game.car and not game.me.inside and game.state == "play" and game.stars == 0 and game.me.down <= 0 and not game.jobs.on() and game.active < 0
func label() -> String:
	if not _can(): return ""
	if mode != "": return "그만하기"
	var me := loc(game.me); if absf(me.x) > 15.5 or absf(me.y) > 9.2: return ""
	if npc and foe.is_empty() and Vector2(npc.x - game.px, npc.z - game.pz).length() < 2.3: return "1대1  $%d" % bet
	if me.distance_to(RACK) < 1.7: return "3점 대결"
	if holding(): return "공 내려놓기"
	if mine and mine.by == null and Vector2(mine.at.x, mine.at.z).distance_to(me) < 1.9: return "공 줍기"
	return ""
func use() -> void:
	var l := label()
	if l == "그만하기": quit("그만뒀어요" if mode == "three" else "경기를 포기했어요")
	elif l == "3점 대결": _three()
	elif l == "공 내려놓기": var b := held(); b.by = null; b.v = Vector3(0, -1, 0); game.me.hoop = {}
	elif l == "공 줍기": _take(mine, game.me)
	elif l != "": _duel()

## 공을 쥐었거나 경기 중이면 주먹 대신 던지기와 막기
func act() -> bool:
	if not _can() or mode == "" and not holding(): return false
	if shot.size() or _hand > 0: return true
	if held(): _shoot()
	elif mode == "duel": _defend()
	return true

func _take(b: Ball, p: People.Person) -> void:
	b.by = p; b.shot = false; b.only = null; b.v = Vector3.ZERO; b.hit = false; if p == game.me: Sfx.play("cloth", .4); _still = 0
	else: _ai = {to = Vector2(INF, 0), t = 0.0}

func _shoot() -> void:
	var g := side(); var me := loc(game.me); var d: float = far(me, g)
	if mode == "duel" and not clear: game.hud.toast("먼저 공을 3점선 밖으로 가지고 나가세요"); return
	if mode == "three" and me.distance_to(_spot(st)) > 1.6: game.hud.toast("표시된 자리에서 던지세요"); return
	var sp: float = game.me.speed; shot = {t = 0.0, k = "dunk" if d < 3.6 and d > .9 and sp > 3.2 and me.x * g < RIM + .2 else "lay" if d < 1.9 else "jump", g = g, a = me, d = d, up = false}
	game.mv = Vector2.ZERO; game.me.speed = 0; var h := out(Vector3(g * RIM, 0, 0)); game.me.yaw = atan2(h.x - game.px, h.z - game.pz); Sfx.play("cloth", .5)

func _defend() -> void: # 상대 공 뺏기와 막기
	var d := Vector2(npc.x - game.px, npc.z - game.pz); if _cool > 0 or theirs.by != npc: return
	_cool = .9; game.me.yaw = atan2(d.x, d.y)
	if foe.size(): # 뛰어올라 막는다
		_hand = .45; Sfx.play("swing", .6); if d.length() < 1.9 and foe.t > .08 and foe.t < .62 and foe.k != "dunk" and randf() < .62: foe = {}; npc.hop = 0; theirs.by = null; theirs.at.y = 2.5; var f := loc(npc).direction_to(Vector2(-3, 0)).rotated(randf_range(-.8, .8)) * 3.5; theirs.v = Vector3(f.x, 1.5, f.y); Sfx.play("hit", .5); _tell("블록!"); clear = false
		return
	_hand = .3; if d.length() < 1.45 and randf() < .34: _take(theirs, game.me); clear = false; Sfx.play("hit", .4); _tell("공을 뺏었어요!")
	else: Sfx.play("swing", .4)
func _tell(s: String) -> void: _say = s; _say_t = 1.2

# ---------- 3점 대결 ----------
func _spot(i: int) -> Vector2: var a: float = SPOTS[mini(i, 4)]; return Vector2(11.0, signf(a) * 6.6) if absf(a) > 1.3 else Vector2(RIM, 0) + Vector2(-cos(a), sin(a)) * 7.05
func _three() -> void:
	mode = "three"; st = 0; left = 5; clock = 70.0; pts = 0; good = 0; _wait = 0.0; if held(): held().by = null
	Sfx.play("go"); game.hud.toast("다섯 자리에서 다섯 개씩! 자리마다 마지막 공은 2점이에요")
func _next_ball() -> void:
	var b := _ball(Vector3.ZERO); b.spare = true; b.money = left == 1; b.node.set_instance_shader_parameter("money", 1.0 if b.money else 0.0); _take(b, game.me)
func _three_end() -> void:
	mode = ""; _ring.visible = false; var new: bool = game.jobs.best("hoop3", pts); var pay := 600 if pts >= 22 else 300 if pts >= 16 else 120 if pts >= 10 else 0; game.cash += pay
	if pay: game.hud.passed("3점 대결 %d점" % pts, pay); game.hud._title = "신기록!" if new else "잘했어요"; Sfx.play("win")
	else: game.hud.failed("%d점. 10점부터 상금이 있어요" % pts); game.hud._title = "아쉬워요"; Sfx.play("fail")
	game.save()

# ---------- 1대1 ----------
func _duel() -> void:
	if game.cash < bet: game.hud.toast("$%d가 있어야 해요" % bet); return
	mode = "duel"; score = [0, 0]; clear = false; foe = {}; if held(): held().by = null
	_take(theirs, game.me); npc.hoop = {}; game.folk.meet(npc); game.law.say(npc, ["좋아, 11점 먼저야!", "살살 할게요!", "공은 그쪽 먼저."].pick_random()); Sfx.play("go"); game.hud.toast("11점 먼저! 안쪽은 1점, 3점선 밖은 2점이에요")
func _won(me: bool) -> void:
	mode = ""; game.cash += bet if me else -bet; var n: int = int(game.jobs.rec.get("hoop_w", 0)) + (1 if me else 0); game.jobs.rec["hoop_w"] = n; var s := "%d : %d" % score
	if me: game.hud.passed("%s  %s" % [pal(), s], bet); game.hud._title = "승리!"; Sfx.play("win"); game.law.say(npc, ["잘하네요! 다음엔 안 져요.", "와, 어디서 배웠어요?"].pick_random())
	else: game.hud.failed("%s에게 %s  -$%d" % [pal(), s, bet]); game.hud._title = "패배"; Sfx.play("fail"); game.law.say(npc, ["좋은 경기였어요!", "한 판 더 할래요?"].pick_random())
	game.folk.feel(npc, 1.5, "ball"); game.folk.deed(C.at, "ball", 3.0); bet = mini(1000, bet * 2) if me else 100; theirs.only = null; foe = {}; shot = {}; _ai = {to = Vector2(INF, 0), t = 0.0}; game.save()
func quit(why: String) -> void:
	if mode == "duel" and why != "": game.cash = maxi(0, game.cash - bet); bet = 100
	if theirs: theirs.only = null
	mode = ""; _ring.visible = false; shot = {}; game.me.hoop = {}; game.me.hop = 0; if why != "": game.hud.toast(why)

# ---------- 던지기 ----------
## 들어갈 가능성: 거리, 얼마나 어긋났나(0 딱 맞음), 가까이 붙은 수비
static func chance(d: float, err: float, guard: float) -> float: return clampf((lerpf(.96, .70, clampf((d - 1) / 6, 0, 1)) if d < 7 else maxf(.08, .64 - (d - 7) * .055)) + (.36 if err <= 0 else 0.0), 0, 1) * (1 - .92 * minf(err, 1)) * (1 - .5 * guard)
func _guard(a: People.Person, b) -> float: return 0.0 if b == null or mode != "duel" else clampf((1.95 - Vector2(a.x - b.x, a.z - b.z).length()) / 1.2, 0, 1)
func _loose(b: Ball, p: People.Person, g: float, ok: bool, k: String) -> void:
	b.by = null; b.shot = true; b.hit = false; b.t = 0; b.who = p; b.sure = ok; b.only = null; b.three = beyond(loc(p), g); var o := Vector3(g * RIM, UP, 0)
	if k == "dunk": b.at = o + Vector3(0, .16, 0) if ok else o + Vector3(-g * .2, .2, .06); b.v = Vector3(0, -5.5, 0) if ok else Vector3(-g * 1.5, 3.5, randf_range(-2, 2)); return
	var d := Vector2(o.x - b.at.x, o.z - b.at.z); var f := d.normalized()
	if not ok: # 짧거나 길거나 옆으로 빗나가 림을 맞고 튄다
		var e: Vector2 = f * float([-1.0, 1.0, 1.0].pick_random() * randf_range(.21, .36)) if randf() < .7 else f.orthogonal() * float([-1.0, 1.0].pick_random() * randf_range(.2, .32)); o.x += e.x; o.z += e.y
	else: o.x += randf_range(-.05, .05); o.z += randf_range(-.05, .05)
	var top := maxf(b.at.y, UP) + .45 + d.length() * .16; var vy := sqrt(2 * G * (top - b.at.y)); var T := vy / G + sqrt(2 * (top - UP) / G); b.v = Vector3((o.x - b.at.x) / T, vy, (o.z - b.at.z) / T); b.axis = Basis(Vector3.UP, C.yaw) * Vector3(-f.y, 0, f.x)

## 던지는 몸짓. 몸을 띄우고 공을 이마 위로 올린다. 손을 떠나면 true
func _motion(p: People.Person, b: Ball, s: Dictionary, go: bool) -> bool:
	var f := Vector3(sin(p.yaw), 0, cos(p.yaw)); var foot := Vector3(p.x, p.y, p.z)
	if s.k == "dunk":
		var k := clampf(s.t / .52, 0, 1); var l: Vector2 = (s.a as Vector2).lerp(Vector2(s.g * (RIM - .52), signf(s.a.y) * minf(absf(s.a.y), .1)), k * k * (3 - 2 * k)); var w := out(Vector3(l.x, 0, l.y)); p.x = w.x; p.z = w.z
		p.hop = 1.02 * sin(minf(s.t / .52, 1.0) * PI / 2) if s.t < .62 else maxf(0, 1.02 - 4.9 * pow(s.t - .62, 2) * 1.6); p.hoop = {m = "up", at = foot + f * .34 + Vector3(0, 2.12 + p.hop, 0) - Vector3(0, .9 * (1 - k), 0)}; p.speed = 0; return s.t >= .55
	var rise := clampf(s.t / .4, 0, 1); var hi := .42 if s.k == "jump" else .5; p.hop = hi * sin(clampf((s.t - .22) / .76, 0, 1) * PI); var from := foot + f * .36 + Vector3(0, 1.1, 0); var to := foot + f * .24 + Vector3(0, 2.08 + p.hop, 0); p.hoop = {m = "up", at = from.lerp(to, rise * rise * (3 - 2 * rise))}; return go

func _mine_shot(dt: float) -> void:
	var b := held(); var me: People.Person = game.me; shot.t += dt
	if shot.up: # 떠난 뒤 착지까지
		_motion(me, null, shot, false); me.hoop.off = true; if shot.t > (1.0 if shot.k != "dunk" else 1.05): shot = {}; me.hoop = {}; me.hop = 0
		return
	if b == null: shot = {}; me.hop = 0; me.hoop = {}; return
	var go: bool = shot.t > .46 if shot.k == "lay" else shot.t > .06 and not game.hud.fire and not Input.is_physical_key_pressed(KEY_SPACE) or shot.t > .95
	if _motion(me, b, shot, go):
		var err := 0.0; var g := _guard(me, npc)
		if shot.k == "jump": err = maxf(0, absf(shot.t - .62) - window(shot.d)) / .26; _perfect = 1.0 if err <= 0 else 0.0
		b.at = into(me.hoop.at); var ok := randf() < (.97 - .45 * g if shot.k == "dunk" else chance(shot.d, err, g)); if err <= 0 and g < .15 and shot.k == "jump" and shot.d < 9: ok = true
		_loose(b, me, shot.g, ok, shot.k); shot.up = true; if shot.k == "dunk": Sfx.play("parry" if not ok else "hit", .8, .7); game.shake = .25; Sfx.buzz(40, .6)
		if mode == "three": left -= 1; if left == 0: st += 1; left = 5; _wait = .4
	if npc and mode == "duel" and shot.size() and not shot.up and shot.t > .3 and not shot.get("dared", false): # 상대가 막으러 뛴다
		shot.dared = true; var d := Vector2(npc.x - me.x, npc.z - me.z).length(); if d < 1.9: _ai.jump = .5
		if d < 1.35 and shot.k != "dunk" and randf() < .16: b.by = null; b.at = into(me.hoop.at); b.v = Vector3(randf_range(1, 4), 1.0, randf_range(-3, 3)); shot = {}; me.hop = 0; me.hoop = {}; clear = false; Sfx.play("hit", .6); _tell("막혔어요!")
static func window(d: float) -> float: return lerpf(.085, .042, clampf(d / 9, 0, 1))

# ---------- 공 ----------
func _step(b: Ball, dt: float) -> void:
	var n := clampi(ceili(dt / .004), 1, 12); var h := dt / n; b.t += dt; b.node.basis = Basis(b.axis, -b.v.length() * dt * (2.0 if b.shot else 7.0)) * b.node.basis
	for _q in n:
		var y0 := b.at.y; b.v.y -= G * h; b.at += b.v * h
		if b.at.y < R:
			b.sure = false
			b.at.y = R
			if b.v.y < -.5: _thud(b, clampf(-b.v.y * .13, .08, .8)); b.v = Vector3(b.v.x * .84, -b.v.y * .74, b.v.z * .84); b.shot = false; b.axis = Basis(Vector3.UP, C.yaw) * Vector3(b.v.z, .001, -b.v.x).normalized()
			else: b.v.y = 0; b.v.x *= exp(-.9 * h); b.v.z *= exp(-.9 * h)
		for e in [[0, 15.2], [2, 8.85]]: if absf(b.at[e[0]]) > e[1]: b.at[e[0]] = signf(b.at[e[0]]) * e[1]; b.v[e[0]] *= -.45 # 철망
		var g := signf(b.at.x); var dx := absf(b.at.x) - BOARD - .025
		if not b.sure and absf(dx) < R + .025 and absf(b.at.z) < .95 and b.at.y > 2.86 and b.at.y < 4.0 and b.v.x * g * signf(dx) < 0: b.at.x = g * (BOARD + .025 + signf(dx) * (R + .025)); b.v.x *= -.62; _clank(b, .5, .75)
		var o := Vector2(b.at.x - g * RIM, b.at.z); var L := maxf(o.length(), .001); var e := Vector3(b.at.x - o.x + o.x / L * HOLE, UP, o.y / L * HOLE); var d := b.at - e
		if d.length() < R + .011 and not b.sure: var m := d.normalized(); b.at = e + m * (R + .012); var vn := b.v.dot(m); if vn < 0: b.v -= m * vn * 1.52; _clank(b, clampf(-vn * .16, .1, .8), 1.0)
		if y0 >= UP - .02 and b.at.y < UP - .02 and L < HOLE - .02 and not b.hit and b.v.y < 0: b.hit = true; b.sure = false; b.v = Vector3(b.v.x * .3, b.v.y * .55, b.v.z * .3); _in(b, g)
func _thud(b: Ball, v: float) -> void: Sfx.at("ball", out(b.at), v, randf_range(.94, 1.06))
func _clank(b: Ball, v: float, p: float) -> void: if v > .12: Sfx.at("rim", out(b.at), v, p * randf_range(.95, 1.05))

func _in(b: Ball, g: float) -> void:
	Sfx.at("swish", out(b.at), .9); _nets[ct][int(g > 0)].set_meta("sw", 1.0); var me: bool = b.who == game.me; b.shot = false
	if mode == "three" and me: var v := 2 if b.money else 1; pts += v; good += 1; _tell("+%d" % v if good < 3 else "+%d  %d연속!" % [v, good]); Sfx.play("coin", .5)
	elif mode == "duel" and b == theirs and g < 0:
		score[0 if me else 1] += 2 if b.three else 1; b.only = npc if me else game.me; clear = false; _tell(("%d점!" if me else "실점 %d") % (2 if b.three else 1)); if me: Sfx.play("coin", .5)
		if score.max() >= 11: _won(score[0] >= 11)
	elif me: good += 1; _tell("골인!" if good < 3 else "%d연속!" % good); if good > int(game.jobs.rec.get("hoop_row", 0)): game.jobs.rec["hoop_row"] = good

# ---------- 상대 ----------
func _go(p: People.Person, to: Vector2, sp: float, dt: float, face := INF) -> bool:
	var w := out(Vector3(to.x, 0, to.y)); var d := Vector2(w.x - p.x, w.z - p.z); var l := d.length(); if l < .12: p.speed = 0; if face != INF: p.yaw = lerp_angle(p.yaw, face, minf(1, 9 * dt))
	if l < .12: return true
	d /= l; sp = minf(sp, l * 5 + .4); p.speed = sp; People.pace(p, sp, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y) if face == INF else face, minf(1, 10 * dt)); game.people.move(p, d.x, d.y, sp, dt); return false
func _aim(p: People.Person, v: Vector2) -> float: var w := out(Vector3(v.x, 0, v.y)); return atan2(w.x - p.x, w.z - p.z)

func _npc(dt: float) -> void:
	var p := npc; var me := loc(p); var g := -1.0; var goal := Vector2(g * RIM, 0); _ai.t = _ai.get("t", 0.0) + dt
	if _ai.get("jump", 0.0) > 0: _ai.jump -= dt; p.hop = .45 * sin((.5 - _ai.jump) / .5 * PI); p.hoop = {m = "wide"} if _ai.jump <= 0 else {m = "up", at = Vector3(p.x, p.y + 2.25 + p.hop, p.z) + Vector3(sin(p.yaw), 0, cos(p.yaw)) * .35}; p.speed = 0; if _ai.jump <= 0: p.hop = 0
	if _ai.get("jump", 0.0) > 0: return
	if foe.size():
		foe.t += dt; p.speed = 0
		if foe.up:
			_motion(p, null, foe, false); p.hoop.off = true; if foe.t > 1.0: foe = {}; p.hoop = {}; p.hop = 0
		elif theirs.by != p: foe = {}; p.hoop = {}; p.hop = 0
		elif _motion(p, theirs, foe, foe.t > (.46 if foe.k == "lay" else .6)): var q := chance(foe.d, 0.0 if randf() < .18 else .12, _guard(p, game.me)) * (.82 + minf(.18, int(game.jobs.rec.get("hoop_w", 0)) * .02)); theirs.at = into(p.hoop.at); _loose(theirs, p, g, randf() < q, foe.k); foe.up = true
		return
	if theirs.by == p: # 공격, 또는 혼자 연습
		var duel := mode == "duel"
		if not _ai.has("plan") or not _ai.to.is_finite():
			if duel and not clear: _ai.plan = "out"; var a := clampf(atan2(me.y, me.x + RIM), -1.0, 1.0); _ai.to = goal + Vector2(cos(a), sin(a)) * 7.6
			else: var r: float = [7.3, 7.3, 4.8, 4.2, 1.5, 1.5, 1.5].pick_random(); var a := randf_range(-1.1, 1.1); _ai.plan = "shoot"; _ai.to = goal + Vector2(cos(a), sin(a)) * r
			_ai.t = 0.0
		if duel and not clear and beyond(me, g): clear = true; _ai.erase("plan"); return
		var sp := (5.0 if _ai.plan == "out" or far(_ai.to, g) > 2 else 5.8) if duel else 2.3; var to: Vector2 = _ai.to
		if duel: # 앞을 막으면 옆으로 돈다
			var w := loc(game.me) - me; var f := (to - me).normalized(); if w.length() < 1.5 and w.dot(f) > .4: sp *= .6; to = me + f.rotated(signf(w.cross(f) + .001) * 1.1) * 2.0
		var there := _go(p, to, sp, dt)
		if there or _ai.t > (3.6 if duel else 8.0):
			if _ai.plan == "out": _ai.erase("plan"); return
			p.speed = 0; p.yaw = lerp_angle(p.yaw, _aim(p, goal), minf(1, 12 * dt)); _ai.hold = _ai.get("hold", 0.0) + dt
			if _ai.hold > (.12 if duel else .7): var d: float = far(me, g); foe = {t = 0.0, k = "lay" if d < 2 else "jump", g = g, a = me, d = d, up = false}; _ai = {to = Vector2(INF, 0), t = 0.0}; p.yaw = _aim(p, goal)
		return
	if theirs.by == null: # 공을 쫓는다
		var b := Vector2(theirs.at.x, theirs.at.z); var no: bool = theirs.only == game.me
		if mode == "" and Vector2(p.x - game.px, p.z - game.pz).length() < 2.4 and theirs.at.y < R + .1 and b.distance_to(me) > 3: _go(p, me, 0, dt, atan2(game.px - p.x, game.pz - p.z)); return
		if theirs.shot and theirs.t < .5: p.speed = 0; return
		var t := b + Vector2(theirs.v.x, theirs.v.z) * .35; _go(p, t if not no else goal + Vector2(4.5, 0), (6.0 if mode == "duel" else 3.0) if not no else 3.0, dt, INF if not no else _aim(p, loc(game.me)))
		if not no and b.distance_to(me) < .85 and theirs.at.y < 2.3 and theirs.t > .45:
			_ai.erase("plan"); if mode == "duel" and theirs.who != p: clear = false
			_take(theirs, p)
		return
	# 수비: 나와 골대 사이에 선다. 내 움직임을 조금 늦게 읽는다
	var m3 := into(Vector3(game.px, 0, game.pz)); _seen = _seen.lerp(m3, 1 - exp(-5.5 * dt)) if _seen.distance_to(m3) < 4 else m3; var ms := Vector2(_seen.x, _seen.z); var gap := 1.15 if far(ms, g) < 8.2 else 2.2; var to := ms.move_toward(goal, minf(gap, far(ms, g) * .5)); p.hoop = {m = "wide"}; _go(p, to, 5.7, dt, atan2(game.px - p.x, game.pz - p.z))
	_still = _still + dt if game.me.speed < 1 and shot.is_empty() else 0.0
	if _still > 2.2 and Vector2(p.x - game.px, p.z - game.pz).length() < 1.6 and randf() < .5 * dt: _take(theirs, p); clear = false; _tell("공을 뺏겼어요!"); Sfx.play("hit", .4)

# ---------- 돌리기 ----------
func tick(dt: float) -> void:
	_t -= dt; _cool -= dt; _say_t -= dt; _perfect = maxf(0, _perfect - dt * 1.5)
	if _t <= 0:
		_t = .5; var me := Vector2(game.px, game.pz); var i := -1; for q in World.courts.size(): if World.courts[q].at.distance_to(me) < (75.0 if q == ct else 60.0): i = q
		if game.metro and game.me.inside: i = -1
		if i != ct:
			if ct >= 0: _close()
			if i >= 0: _open(i)
		var lit: bool = ct >= 0 and (game.hour > 18.5 or game.hour < 6); _glow.emission_energy_multiplier = 2.4 if game.hour > 18.5 or game.hour < 6 else 0.0; for l in _lamps: l.visible = lit; l.light_energy = 6.0
		if ct >= 0:
			_regular()
			if npc and mode == "" and (npc.gone or npc.kind != "npc" or npc.down > 0 or npc.flee > 0 or game.stars > 0): var b := theirs; balls.erase(b); b.node.queue_free(); if npc.kind == "npc": _free(npc); npc.flee = 6; npc.fx = game.px; npc.fz = game.pz
			if npc and (npc.kind != "npc" or npc.gone): npc = null; theirs = null; foe = {}
	if ct < 0: return
	var P: People.Person = game.me; var mp := loc(P)
	if holding() and (not _can() or absf(mp.x) > 17 or absf(mp.y) > 11): var b := held(); b.by = null; b.v = Vector3.ZERO; P.hoop = {}; P.hop = 0; shot = {}
	if mode != "" and (not _can() or mp.length() > 20 or mode == "duel" and (npc == null or npc.down > 0)): quit("코트를 떠나서 경기가 끝났어요")
	if shot.size(): _mine_shot(dt)
	elif _hand > 0:
		_hand -= dt; P.hoop = {m = "up", at = Vector3(P.x, P.y + 2.2 + P.hop, P.z) + Vector3(sin(P.yaw), 0, cos(P.yaw)) * .4}; P.hop = .4 * sin(clampf(_hand / .45, 0, 1) * PI); if _hand <= 0: P.hop = 0; P.hoop = {}
	elif holding(): _ph = _dribble(P, held(), _ph, dt)
	elif mode == "duel" and theirs.by == npc and P.speed < 2.5 and Vector2(npc.x - P.x, npc.z - P.z).length() < 4: P.hoop = {m = "wide"}
	elif P.hoop.size(): P.hoop = {}
	if npc:
		_npc(dt); if theirs and theirs.by == npc and foe.is_empty(): _ph2 = _dribble(npc, theirs, _ph2, dt)
		elif foe.is_empty() and npc.hoop.get("m", "") == "drib": npc.hoop = {}
		var d := Vector2(npc.x - P.x, npc.z - P.z); if d.length() < .62 and d.length() > .01 and npc.hop < .3: var k := (.62 - d.length()) * .5; d = d.normalized() * k; npc.x += d.x; npc.z += d.y; P.x -= d.x; P.z -= d.y # 몸싸움
	for b in balls.duplicate():
		if b.by == null: _step(b, dt); b.node.position = out(b.at)
		else: b.node.position = b.by.hoop.get("at", b.node.position); b.at = into(b.node.position)
		if b.spare and b.by == null and b.t > 3.2: balls.erase(b); b.node.queue_free()
	match mode:
		"duel":
			if theirs.by == null and theirs.only != npc and shot.is_empty() and theirs.t > .45 and Vector2(theirs.at.x, theirs.at.z).distance_to(mp) < 1.0 and theirs.at.y < 2.4 + float(P.air) * .8: if theirs.who != P or theirs.only == P: clear = false
			if theirs.by == null and theirs.only != npc and shot.is_empty() and theirs.t > .45 and Vector2(theirs.at.x, theirs.at.z).distance_to(mp) < 1.0 and theirs.at.y < 2.4 + float(P.air) * .8: _take(theirs, P)
			if theirs.by == P and not clear and beyond(mp, -1.0): clear = true
		"three":
			clock -= dt; _wait -= dt; _ring.visible = st < 5; if st < 5: var s := _spot(st); _ring.position = out(Vector3(s.x, 0, s.y))
			if st < 5 and clock > 0 and not holding() and shot.is_empty() and _wait <= 0 and mp.distance_to(_spot(st)) < 1.2: _next_ball()
			if (st >= 5 or clock <= 0) and shot.is_empty() and not balls.any(func(b): return b.spare and b.by == null and b.shot): if held(): var h := held(); balls.erase(h); h.node.queue_free(); P.hoop = {}
			if (st >= 5 or clock <= 0) and shot.is_empty() and not balls.any(func(b): return b.spare and b.by == null and b.shot): _three_end()
	for n in _nets[ct]: var k: float = n.get_meta("sw", 0.0); if k > 0: k = maxf(0, k - dt * 2.2); n.set_meta("sw", k); n.set_instance_shader_parameter("sw", k)

## 튀기는 공: 손과 바닥 사이를 오간다
func _dribble(p: People.Person, b: Ball, ph: float, dt: float) -> float:
	var was := ph; ph += dt * (1.75 + p.speed * .13); var f := fposmod(ph, 1.0); var y := R + (.92 - R) * (1 - 4 * (f - .5) * (f - .5)) # 손에서 떠나 바닥을 치고 올라온다
	if floorf(was) != floorf(ph): Sfx.at("ball", Vector3(p.x, p.y, p.z), .32, randf_range(.95, 1.08))
	var F := Vector2(sin(p.yaw), cos(p.yaw)); var ah := .38 + p.speed * .05; p.hoop = {m = "drib", at = Vector3(p.x + F.x * ah - F.y * .27, p.y + .03 + y, p.z + F.y * ah + F.x * .27)}; b.node.basis = Basis(Vector3(F.y, 0, -F.x), dt * 6) * b.node.basis; return ph

# ---------- 화면 ----------
func draw(h: Hud, s: Vector2) -> void:
	if ct < 0: return
	if mode == "duel":
		var w := 400.0; var y := h.ins.y + 8; h._box(Rect2(s.x / 2 - w / 2, y, w, 58), Color(Hud.INK, .72), 16); h._t(h.big, Vector2(s.x / 2, y + 42), "%d : %d" % score, 36, Hud.SUNC, HORIZONTAL_ALIGNMENT_CENTER, -1, false); h._t(h.txt, Vector2(s.x / 2 - 60, y + 37), "나", 20, Hud.PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, false); h._t(h.txt, Vector2(s.x / 2 + 60, y + 37), pal(), 20, Hud.PAPER, 0, -1, false)
		var tip := "공을 3점선 밖으로 가지고 나가세요" if theirs.by == game.me and not clear else "%s의 공이에요" % pal() if theirs.only == npc else "공을 잡으세요" if theirs.only == game.me else ""
		if tip != "": h._t(h.txt, Vector2(s.x / 2, y + 84), tip, 20, Hud.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	elif mode == "three":
		var w := 460.0; var y := h.ins.y + 8; h._box(Rect2(s.x / 2 - w / 2, y, w, 58), Color(Hud.INK, .72), 16); h._t(h.big, Vector2(s.x / 2, y + 42), "%d점" % pts, 36, Hud.SUNC, HORIZONTAL_ALIGNMENT_CENTER, -1, false); h._t(h.big, Vector2(s.x / 2 - 90, y + 40), "%02d" % ceili(maxf(clock, 0)), 28, Hud.RED if clock < 10 else Hud.PAPER, HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
		for q in 5: h.draw_circle(Vector2(s.x / 2 + 82 + q * 26, y + 30), 9, (Hud.TEAL if q == 4 else Color("#e07a35")) if q >= 5 - left and st < 5 else Color(Hud.PAPER, .2), true, -1, true)
	if _say_t > 0: h._t(h.big, Vector2(s.x / 2, s.y * .3), _say, 46, Color(Hud.SUNC, clampf(_say_t * 2, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER)
	if shot.size() and shot.k == "jump" and not (shot.up and shot.t > .95) or _perfect > 0: # 타이밍 막대: 초록에서 손을 뗀다
		var c := Vector3(game.px, game.me.y + 2.1, game.pz); if game.cam.is_position_behind(c): return
		var p: Vector2 = game.cam.unproject_position(c) + Vector2(74, -20); var H := 150.0; h._box(Rect2(p, Vector2(18, H)), Color(Hud.INK, .75), 9); var w := window(shot.get("d", 6.0)); h._box(Rect2(p.x, p.y + H * (1 - (.62 + w) / .95), 18, H * w * 2 / .95), Color("#58d06a"), 4)
		if shot.size(): if not shot.up: _fill = shot.t
		var k := clampf(_fill / .95, 0, 1); h.draw_circle(Vector2(p.x + 9, p.y + H * (1 - k)), 11, Hud.PAPER, true, -1, true); if _perfect > 0: h._t(h.big, p + Vector2(40, H * .4), "완벽!", 26, Color("#58d06a"))
var _fill := 0.0
