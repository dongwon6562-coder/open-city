class_name People
extends Node3D
## 사람: 모양과 동작, 보행자 AI, 경찰관 AI

class Person:
	var kind := "ped" # player, ped, cop, npc
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var vy := 0.0
	var speed := 0.0; var phase := 0.0; var hidden := false; var gone := false
	var tx := 0.0; var tz := 0.0; var flee := 0.0; var fx := 0.0; var fz := 0.0
	var e: World.Edge = null; var en := 0; var q := 1.0; var s := 0.0; var did := ""; var was := 0.0 ## 걷는 길, 지나온 교차로, 그쪽에서 본 옆, 길 위의 거리, 하던 일
	var down := 0.0; var fall := 0.0; var kx := 0.0; var kz := 0.0; var punch := 0.0; var air := false; var walk := 1.4; var hp := 60.0; var car = null; var wave := false
	var top := Color.WHITE; var legs := Color.WHITE; var skin := Color.WHITE; var hair := Color.WHITE; var size := 1.0; var cap := false; var jacket := false; var kit := false; var bare := false; var shades := false; var specs := false; var hat := ""; var umb := false; var rainy := 1.0; var umbc := Color.WHITE; var inner := Color.WHITE; var kitc := Color.WHITE; var hatc := Color.WHITE; var shoes := Color("#23211f")

	var long := false: ## 긴 머리 여성인가
		set(v): long = v; fem = v; style = "hairl" if v else "hair"
	var fem := false; var style := "hair"; var shape := Vector4.ZERO; var beard := 0.0; var iris := 0.0; var cheer := 0.0; var mood := Vector4.ZERO; var mood2 := Vector4.ZERO; var feel := ""; var feel_t := 0.0; var mate: Person = null; var nod := 0.0; var pushed := 0; var brush := 0.0; var gaze := Vector2.ZERO; var blink := randf() * 4; var hd := Vector2.ZERO # 얼굴
	var sv := 0.0; var yaw0 := 0.0; var bank := 0.0 # 동작
	var fright := {}; var go := 0.0; var toward := INF; var rest := randf_range(12, 70); var gk := Vector4(1, 1, 0, 0) ## 놀라거나 부딪혀서 하는 짓(react.gd), 지금 실제로 걷는 빠르기, 서서 돌아볼 쪽, 다음에 잠깐 멈출 때까지, 걸음새(보폭, 팔, 들썩임, 구부정함)
	var acc := 0.0; var turn := 0.0; var still := 0.0; var pose := 0; var pw := 0.0; var from := Vector3.INF; var hs := Vector3.ZERO; var hv := Vector3.ZERO ## 속도를 바꾸는 중(몸이 기운다), 도는 빠르기, 서 있은 시간, 서 있는 자세와 그 정도, 지난 자리, 머리카락 쏠림과 그 빠르기
	var ft := [[Vector2(1e6, 0), 0.0, -1.0, Vector2.ZERO, 0.0], [Vector2(1e6, 0), 0.0, -1.0, Vector2.ZERO, 0.0]] ## 땅을 디딘 두 발: 자리, 방향, 옮기는 중(0~1, 아니면 -1), 옮기기 전 자리와 방향
	var duck := 0.0; var hid := false; var cov := {}; var sq := {}; var ay := 0.0 ## 웅크린 정도, 숨었나, 숨은 면, 총 든 사람의 할 일, 타고 겨누는 방향
	var ride := {} ## 오토바이나 배에 탔으면 그 자리 {T, F, q}
	var via := {} ## 차에 타거나 내리는 중 (cars.gd의 ride_in)
	var rag: Ragdoll = null; var rise := 0.0; var jt := PackedVector3Array(); var jt_t := -9 ## 쓰러지는 몸, 일어나는 중(1 → 0), 지난 화면의 관절 자리
	var aw := 0.0; var rel := -1.0; var pump := 0.0; var aq := {}; var aqt := -9 ## 총을 든 정도, 장전 진행(-1이면 아님), 펌프 당김, 부드럽게 따라가는 팔
	var cs := Vector3.ZERO; var cv := Vector3.ZERO ## 옷자락의 쏠림과 그 빠르기
	var jolt := Vector3.ZERO; var joltv := Vector3.ZERO ## 맞은 충격으로 몸이 흔들린다 (숙임, 비틂, 기울기)
	var lip := {} ## 하는 말의 입 모양 (voice.gd)
	var hoop := {}; var hop := 0.0 ## 농구: {m 자세(drib, two, up, wide), at 공의 자리}, 뛰어오른 높이
	var vox: AudioStreamPlayer3D; var vox_k := ""; var vox_s := ""; var vox_t := 0.0; var groan := 1.0 ## 지금 내는 목소리와 남은 시간, 다음에 앓을 때까지
	var duty := {}; var act := {}; var hand := [Transform3D(), Transform3D(), Transform3D()] ## 거리에서 맡은 일(street.gd가 움직인다), 그 몸짓 {r l 손 자리, pr pl 팔꿈치 쪽, lean twist drop hx roll, look, fist}, 두 손목과 가슴의 자리
	var mo := {}; var roof := false; var wet := false; var jam := 0.0; var soak := 0.0 ## 넘고 오르고 헤엄치는 중(moves.gd), 지붕도 딛는가, 막혀 있은 시간
	var rod := false; var grip := Transform3D() ## 낚싯대를 들었나, 오른손의 자리
	var slot := -1; var face := ""; var mane := ""; var seed := randf(); var old := false; var job := ""; var wear := ["", ""]; var outfit := []; var worn := [] ## 그리는 자리, 정해 둔 얼굴과 머리, 생김새 씨앗, 나이, 일옷, 고른 부품
	var hab := {}; var hab_t := 0.0; var aware := 0.0; var miss := 0.0 ## 잔버릇(habits.gd), 다음 잔버릇 때, 다시 알아볼 때, 차가 스친 뒤
	var soil := Vector4.ZERO; var stain := Vector4.ZERO; var gash := Vector4.ZERO; var gash2 := Vector4.ZERO; var blot := Vector4.ZERO; var gv := -1 ## 몸과 옷에 남은 흔적 (grime.gd), 바뀐 횟수
	var ln := 0.0; var lnv := 0.0; var sv0 := 0.0; var puff := 0.0 ## 빨라지고 느려질 때 몸이 쏠린 만큼(용수철), 지난 빠르기, 숨이 찬 정도
	var safe := false; var inside := false; var hands := 0.0; var stop := 0.0; var call := 0.0; var callk := 0.0; var calltag := ""; var callcar := ""; var callwear := ""; var say := ""; var say_t := 0.0; var hello := 0.0; var met := false; var robbed := false; var after := false; var guardian := false
	# 주민: 명부 번호(-1은 뜨내기), 나온 까닭, 가는 자리, 앞으로 걸을 길, 문이 있는 길 위의 자리
	var id := -1; var why := ""; var dest := -1; var plan := []; var goal := {}; var seen := 0.0; var tries := 0; var base := Rooms.FLOOR; var sit := 0.0; var way := []; var cut := Vector4.ZERO; var skirt := Color.WHITE; var carry := ""; var carryc := Color.WHITE; var bag := 0 ## 1 가방을 뺏긴 사람, 2 가방을 든 도둑
	# 싸움
	var maxhp := 60.0; var atk := ""; var at := 0.0; var ad := 1.0; var struck := false; var stag := 0.0; var stance := 0.0; var guard := false; var aim := false; var kick := 0.0; var weapon := "fist"
	var rank := 0 ## 세기(rank.gd)
	var ko := false; var boss := false; var ally := false; var wait := false; var token := false; var cool := 0.0; var warn := 0.0; var shot_t := 0.0; var skill := 1.0; var grudge := 0.0; var hurt_t := 0.0; var phase0 := randf() * 6
	var path := PackedVector2Array(); var pt := 0.0; var follow = null
	var reel := {}; var dodge := 0.0; var dodge_s := 0.0; var temper := ""; var throws := 0; var quit := false; var held := ""; var guard_t := 0.0; var dazed := false; var lame := 0.0; var bared := false; var gave := false; var burst := 0 ## 싸움(brawl.gd): 휘청임, 피하는 중과 그 옆, 성격, 던질 병, 그만둘지 정했나, 던지기 전 무기, 막는 시간, 정신을 못 차렸나

var list: Array[Person] = []
var game
var _m := {}
var _tick := 0
var step := -1.0 ## 검사용: 한 장면의 길이를 정한다
var _body := [] ## 한 사람 = 뼈대 하나 + 얼굴, 윗옷, 아래옷, 머리카락 그물
var _blob: MultiMesh ## 발밑 그늘
var _t := 0.0
const CAP := 48
const TOPS := ["#c9543c", "#2f6f7d", "#e4d6b8", "#39434d", "#8a9a5b", "#d99a3a", "#6b4a68", "#f0efe9", "#44638a", "#b7776a"]
const LEGS := ["#2b3440", "#4a4f57", "#3b5270", "#6d5b48", "#1f2226", "#8b8778"]
const SKIN := ["#e8bd98", "#dcae86", "#c99468", "#f0cbaa", "#a87550", "#8a5c40", "#6e4834"]
const INNER := ["#efece4", "#d8d4c8", "#2b2f36", "#9fb4bd", "#c98f74"]
const HAIR := ["#1c1816", "#2a201b", "#3a2a20", "#15161a", "#6b4a30", "#8d8d8d", "#8a5a34", "#c98f45"]

func setup(g) -> void:
	game = g
	var w := Color.WHITE; var d1 := w.darkened(.16)
	var cloth := Geo.mat({roughness = .88, metallic_specular = .25, rim_enabled = true, rim = .25, rim_tint = .6}); var skin := Geo.mat({roughness = .55, metallic_specular = .35, rim_enabled = true, rim = .2, rim_tint = .7}); var hm := Geo.mat({roughness = .5, metallic_specular = .45})
	var cap := Geo.new(); cap.body([[.165, .094, .114], [.2, .094, .113], [.215, .108, .124], [.262, .104, .12, 0, .006], [.285, .06, .07]], w, 2.2, 16); cap.body([[.163, .078, .06, 0, .108], [.176, .08, .062, 0, .1]], Color("#15181c"), 2.2, 14); cap.ball(Vector3(0, .235, .124), Vector3(.018, .02, .008), Color(1.0, 3.6, 2.6), 8)
	var ball := Geo.new(); ball.body([[.17, .092, .112], [.21, .093, .114], [.255, .08, .098], [.285, .04, .05]], w, 2.1, 16, 2); ball.body([[.17, .075, .065, 0, .125], [.182, .076, .066, 0, .118]], d1, 2.2, 14)
	var beanie := Geo.new(); beanie.body([[.172, .094, .114], [.214, .095, .115]], d1, 2.1, 16); beanie.body([[.214, .091, .111], [.26, .085, .102], [.302, .05, .06], [.316, .015, .02]], w, 2.1, 16, 2)
	var hard := Geo.new(); hard.body([[.168, .118, .138, 0, .006], [.176, .117, .137, 0, .006], [.18, .104, .124], [.225, .101, .121], [.262, .084, .102], [.288, .05, .062], [.296, .012, .015]], w, 2.1, 18, 2); hard.body([[.165, .085, .075, 0, .105], [.176, .085, .075, 0, .1]], w, 2.2, 14) # 안전모
	for q in [-1, 0, 1]: hard.body([[.2, .010, .118, q * .036, 0], [.268, .010, .092, q * .034, 0], [.302 - absf(q) * .012, .008, .03, q * .03, 0]], d1.lightened(.1), 2.4, 8)
	var shades := Geo.new(); for sd in [-1, 1]: shades.body([[.118, .02, .006, sd * .033, .102], [.137, .027, .007, sd * .034, .103], [.155, .026, .006, sd * .034, .102]], Color("#0c0e11"), 3, 12); shades.box(sd * .076, .143, .05, .005, .008, .1, Color("#0c0e11"))
	shades.box(0, .146, .103, .02, .006, .006, Color("#0c0e11"))
	# 손에 드는 것: 팔뚝은 아래(-Y)로 뻗어 있다
	var bat := Geo.new(); var bp := [[.0, .014], [.1, .014], [.3, .019], [.55, .031], [.72, .034], [.76, .02]]; var br := []
	for e in bp:
		var ring := PackedVector3Array(); for q in 10: var a := TAU * q / 10; ring.append(Vector3(cos(a) * e[1], -.31 + sin(a) * e[1], -.09 + e[0]))
		br.append(ring)
	bat.loft(br, Color("#c08a4e")); bat.box(0, -.33, -.02, .034, .04, .16, Color("#2a2523"))
	var umb := Geo.new(); umb.body([[0, .008, .008], [.95, .008, .008]], Color("#2b2e33"), 2, 6)
	for q in 8:
		var a := TAU * q / 8; var b := TAU * (q + 1) / 8; var A := Vector3(cos(a) * .58, .78, sin(a) * .58); var B := Vector3(cos(b) * .58, .78, sin(b) * .58); var A2 := Vector3(cos(a) * .34, .92, sin(a) * .34); var B2 := Vector3(cos(b) * .34, .92, sin(b) * .34); var tint := w if q % 2 else w.darkened(.12)
		umb.patch(B, A, A2, B2, tint); umb.tri(B2, A2, Vector3(0, .98, 0), tint)
	var hold := Geo.mat({roughness = .45, metallic_specular = .5}); var steel := Geo.mat({roughness = .38, metallic_specular = .6}); var uc := Geo.mat({roughness = .5, metallic_specular = .4, cull_mode = 2})
	var sh := Geo.new(); sh.flat(0, 0, 0, 1, 1, Color(0, 0, 0, .7))
	var helm := Geo.new(); Figure.helmet(helm, w)
	var case := Geo.new(); case.box(0, -.4, 0, .1, .28, .4, w); case.box(0, -.12, 0, .025, .02, .14, d1); for s in [-1, 1]: case.box(0, -.12, s * .065, .025, .06, .02, d1); case.box(s * .052, -.2, .1, .006, .035, .03, Color("#c9b070")); case.box(s * .052, -.2, -.1, .006, .035, .03, Color("#c9b070"))
	var tote := Geo.new(); tote.body([[-.5, .055, .13], [-.46, .065, .15], [-.22, .05, .16], [-.2, .046, .155]], w, 3.2, 14, 2); for s in [-1, 1]: for z in [-1, 1]: tote.box(s * .035, -.21, z * .07, .008, .2, .018, d1)
	for s in [-1, 1]: tote.box(s * .035, -.02, 0, .008, .012, .15, d1)
	var paper := Geo.new(); paper.box(0, -.42, 0, .14, .3, .26, w); paper.box(0, -.119, 0, .13, .002, .25, w.darkened(.6)); for s in [-1, 1]: paper.box(s * .06, -.12, -.05, .006, .1, .006, d1); paper.box(s * .06, -.12, .05, .006, .1, .006, d1); paper.box(s * .06, -.024, 0, .006, .006, .1, d1); paper.box(s * .0705, -.33, 0, .001, .1, .12, w.darkened(.35))

	var tel := Geo.new(); tel.box(0, -.355, .02, .072, .15, .009, Color("#15171b")); tel.box(0, -.355, .0240, .068, .142, .002, Color("#0c0d10")); var scr := Geo.new(); scr.box(0, -.355, .0262, .062, .132, .0012, Color("#8fb4d6")) # 켜진 화면은 밤에도 밝다
	for e in [["tel", tel, 1, hold], ["scr", scr, 1, Geo.mat({shading_mode = 0})], ["case", case, 1, hold], ["tote", tote, 1, cloth], ["paper", paper, 1, cloth], ["cap", cap, 1, cloth], ["helm", helm, 1, hold], ["ball", ball, 1, cloth], ["beanie", beanie, 1, cloth], ["hard", hard, 1, hold], ["shades", shades, 1, hm], ["bat", bat, 1, hold], ["umb", umb, 1, uc]] + Gunplay.meshes(steel) + Brawl.meshes(bat, hold):
		_m[e[0]] = Geo.multi(self, e[1].mesh(e[3]), CAP * e[2], true, e[0] not in ["shades", "pistol", "tel", "scr"])
	for e in [["cloche", cloth], ["fedora", cloth], ["specs", hm]]: # 구워 둔 모자와 안경
		var gm: ArrayMesh = load("res://assets/people/gear_%s.res" % e[0]).duplicate(); gm.surface_set_material(0, e[1]); _m[e[0]] = Geo.multi(self, gm, CAP, true, e[0] != "specs")
	var bagm := ShaderMaterial.new(); bagm.shader = load("res://scripts/rucksack.gdshader"); var bagg: ArrayMesh = load("res://assets/people/gear_kit.res").duplicate(); bagg.surface_set_material(0, bagm); _m.kit = Geo.multi(self, bagg, CAP, true) # 배낭(tools/people/rucksack.py)
	Figure.boot()
	for i in CAP:
		var sk2 := RenderingServer.skeleton_create(); RenderingServer.skeleton_allocate_data(sk2, Figure.N); var mis: Array[MeshInstance3D] = []
		for k in 4: var mi := MeshInstance3D.new(); mi.visible = false; mi.custom_aabb = AABB(Vector3(-1.2, -.3, -1.2), Vector3(2.4, 2.6, 2.4)); mi.cast_shadow = 0; add_child(mi); mis.append(mi)
		var shs: Array[MeshInstance3D] = [] # 그림자는 한 단계 거친 그물이 던진다
		for k in 4: var mi := MeshInstance3D.new(); mi.visible = false; mi.custom_aabb = AABB(Vector3(-1.2, -.3, -1.2), Vector3(2.4, 2.6, 2.4)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(mi); shs.append(mi)
		_body.append({mis = mis, shs = shs, dim = false, sk = sk2, names = ["", "", "", ""], lod = -1})
	_blob = Geo.multi(self, sh.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, render_priority = -1})), CAP, false, false)

func make(kind: String, x: float, z: float, y := -999.0) -> Person:
	var p := Person.new(); p.kind = kind; p.x = x; p.z = z; p.y = City.ground(x, z, y); p.yaw = randf() * TAU; p.phase = randf() * 6
	p.top = Color(TOPS[randi() % TOPS.size()]); p.legs = Color(LEGS[randi() % LEGS.size()]); p.skin = Color(SKIN[randi() % SKIN.size()]); p.hair = Color(HAIR[randi() % HAIR.size()])
	p.long = randf() < .48; p.size = randf_range(.94, 1.02) if p.long else randf_range(.95, 1.05); p.style = ["hairl", "bob", "bun", "curl", "hairl"].pick_random() if p.long else ["hair", "part", "buzz", "curl", "hair"].pick_random()
	p.shape = Vector4(randf_range(-1, 1), randf_range(-.8, 1), randf_range(-1, 1), 0); p.beard = 0.0 if p.long else [0.0, .12, .3, .3, .85].pick_random(); p.iris = randf_range(.6, 1) if p.skin.v > .85 and randf() < .45 else randf() * .15; p.cheer = randf_range(-.3, .5)
	if p.skin.v < .7: p.hair = Color(HAIR[[0, 1, 2, 3, 5].pick_random()]); p.iris = 0 # 피부색에 어울리는 머리색
	if p.style == "curl" and randf() < .7: p.skin = Color(SKIN.slice(4).pick_random()); p.hair = Color(HAIR[randi() % 2]); p.iris = 0
	p.jacket = randf() < .5; p.bare = kind == "ped" and not p.long; p.umbc = Color(TOPS[randi() % TOPS.size()]); p.rainy = randf(); p.inner = Color(INNER[randi() % INNER.size()]); p.walk = randf_range(1.2, 1.7)
	var st := randf(); p.cut = Vector4(clampf(randfn(.08, .5), -1, 1.25), 0, 0, 0)
	if st < .5: p.cut.y = [1, 1, 2, 3, 3, 4, 5].pick_random() if not p.jacket else 2 if st < .12 else 0
	if p.cut.y > 0: p.inner = Color(["#efece4", "#1d2026", "#d8a03a", "#b8322c", "#24406e", "#e4d6b8"].filter(func(q): return absf(Color(q).v - p.top.v) > .25).pick_random())
	if p.long and randf() < .38: p.cut.w = 1; p.cut.z = .62; p.skirt = Color([p.top.to_html(false), "#23262c", "#6b3a42", "#c9b48c", "#38506e", "#7a8a5a"].pick_random())
	elif not p.jacket and randf() < .22: p.cut.z = .47
	if kind == "cop": p.cut = Vector4(.35, 0, 0, 0); p.top = Color("#3f6f9f"); p.legs = Color("#1d2530"); p.cap = true; p.long = false; p.jacket = false; p.size = 1.03; p.beard = .2; if game.stars >= 4: p.rank = 3; p.hp = 110; p.maxhp = 110; p.skill = 1.3; p.top = Color("#1b2026"); p.jacket = true; p.inner = Color("#14171b") # 별이 넷이면 무장 경찰
	if kind == "player": p.cut = Vector4.ZERO; p.cheer = .3; p.top = Color("#b3682f"); p.legs = Color("#26303c"); p.skin = Color("#e2b48c"); p.hair = Color("#17140f"); p.long = false; p.jacket = false; p.size = 1.02; p.shape = Vector4(.1, -.1, 0, 0); p.beard = .22; p.iris = .1; p.cheer = 0; p.style = "hair"; p.kit = true; p.hp = 100
	list.append(p); return p

# ---------- 보행자 ----------
## 길모퉁이: 길 e의 n번 교차로 쪽 끝, 교차로에서 나가는 방향의 오른쪽(q 1)이나 왼쪽(q -1) 인도
static func corner(e: World.Edge, n: int, q: float) -> Vector2:
	var at := minf((e.sa if n == e.a else e.sb) + 1.6, e.len * .45); var s := at if n == e.a else e.len - at; var f := e.dir(s) * (1.0 if n == e.a else -1.0); return e.at(s)[0] + Vector2(-f.y, f.x) * q * _side(e)
static func _side(e: World.Edge) -> float: return e.w + (2.5 if e.k != "bridge" else .75)

## 모퉁이 다음에 갈 곳: 길을 따라 걷거나, 옆 길 모퉁이로 돌거나, 차가 빨간불일 때 건넌다
func _next(p: Person) -> void:
	if not p.e: _join(p); return
	if p.did == "enter": _arrive(p); return
	var e: World.Edge = p.e; var n: int = p.en; var r := randf(); var came := p.did; p.did = "turn"
	if p.goal.size(): # 갈 곳이 있으면 다음 길이 나올 때까지 교차로를 돌아간다
		if p.plan.size() and p.plan[0] == e.i: p.plan.pop_front(); p.tries = 0; p.did = "walk"; p.s = e.sa + 1.6 if n == e.a else e.len - e.sb - 1.6; return
		p.tries += 1
		if p.plan.is_empty() or p.tries > 14: p.goal = {}; p.plan = []
		elif came == "turn":
			if World.sig[n] and City.green(e.pa if n == e.a else e.pb): p.did = came; p.stop = .5; p.tries -= 1; return # 빨간불이 될 때까지 기다린다
			r = 1.0; came = "go"
		else: r = .6; came = "go"
	if r < .5 and came != "walk" or came == "cross" and r < .8: p.did = "walk"; p.s = e.sa + 1.6 if n == e.a else e.len - e.sb - 1.6; return
	if came == "go" and r == 1.0 or r > .72 and came not in ["cross", "go"] and (not World.sig[n] or not City.green(e.pa if n == e.a else e.pb)) and e.k == "st" or World.adj[n].size() < 2: p.q = -p.q; p.did = "cross"
	else:
		var l: Array = World.adj[n]; var i := l.find(e.i)
		for _k in l.size():
			i = posmod(i + (1 if p.q > 0 else -1), l.size())
			if World.edges[l[i]].k not in ["hw", "ramp"]: break
		p.e = World.edges[l[i]]; p.q = -p.q
	var c := corner(p.e, n, p.q)
	if World.land(c.x, c.y) < .5 and p.e.k != "bridge": p.e = e; p.did = "walk"; c = corner(e, n, p.q)
	p.tx = c.x; p.tz = c.y

## 가장 가까운 길가로 들어간다
func _join(p: Person) -> void:
	var g := World.near(p.x, p.z, p.y); p.e = g.e; p.s = g.s; var f: Vector2 = g.e.dir(g.s); p.en = g.e.a if randf() < .5 else g.e.b; p.q = (1.0 if Vector2(p.x - g.x, p.z - g.z).dot(Vector2(-f.y, f.x)) > 0 else -1.0) * (1.0 if p.en == g.e.a else -1.0); p.did = "walk"

## 길가를 따라 조금 앞의 자리를 목표로 잡는다. 끝에 닿으면 모퉁이에 선다
func _along(p: Person) -> void:
	var e: World.Edge = p.e; var d := 1.0 if p.en == e.a else -1.0; var here := e.at(p.s); p.s = clampf(p.s + clampf((Vector2(p.x, p.z) - here[0]).dot(here[1]), -4, 4), 0, e.len)
	var end := e.len - e.sb - 1.6 if d > 0 else e.sa + 1.6
	if p.goal.size() and p.plan.is_empty() and p.goal.e == e and (p.goal.s - p.s) * d < 1.2: p.did = "enter"; p.tx = p.goal.at.x; p.tz = p.goal.at.y; return
	if (end - p.s) * d < .8: p.en = e.other(p.en) if e.a != e.b else p.en; p.q = -p.q; p.did = "end"; _next(p); return
	var t := p.s + d * minf(4, absf(end - p.s)); var f := e.dir(t) * d; var v: Vector2 = e.at(t)[0] + Vector2(-f.y, f.x) * p.q * _side(e); p.tx = v.x; p.tz = v.y

## 집이나 가게 문까지 갈 길을 정한다
func send(p: Person, to: Vector2) -> bool:
	var a := World.near(p.x, p.z); var b := World.near(to.x, to.y); if a.e.k in ["hw", "ramp"] or b.e.k in ["hw", "ramp"]: return false
	p.goal = {e = b.e, s = b.s, at = to}; p.plan = []; p.e = a.e; p.s = a.s; p.did = "walk"; p.was = 0.0; var fwd: bool = b.s > a.s
	if a.e != b.e:
		var q := World.path(a, b, false); if q.is_empty(): return false
		fwd = q[0][1] == a.e.b; for i in range(1, q.size()): p.plan.append(q[i][0])
		p.plan.append(b.e.i)
	p.en = a.e.a if fwd else a.e.b; var f: Vector2 = a.e.dir(a.s) * (1.0 if fwd else -1.0); p.q = 1.0 if Vector2(p.x - a.x, p.z - a.z).dot(Vector2(-f.y, f.x)) > 0 else -1.0
	var v: Vector2 = a.e.at(a.s)[0] + Vector2(-f.y, f.x) * p.q * _side(a.e); p.tx = v.x; p.tz = v.y; return true
## 문 앞에 닿았다: 안으로 들어간다
func _arrive(p: Person) -> void: p.gone = true

## 주민의 나이와 일에 맞는 차림. 씨앗이 정해져 있어 늘 같다
func dress(p: Person, s: Folk.Soul) -> void:
	p.seed = randf(); p.old = s.old; p.job = "suit" if s.job in Folk.SUIT else "hard" if s.job in Folk.HARD else ""
	p.long = s.fem; p.size = randf_range(.94, 1.02) if s.fem else randf_range(.95, 1.05); p.style = ["hairl", "bob", "bun", "curl", "hairl"].pick_random() if s.fem else ["hair", "part", "buzz", "curl", "hair"].pick_random()
	if s.fem: p.beard = 0.0
	if p.style == "curl" and p.skin.v > .75: p.hair = Color(HAIR[4 + randi() % 4])
	if s.old: p.hair = Color(["#b9b6b0", "#d8d5cd", "#8d8d8d"].pick_random()); p.walk = randf_range(.95, 1.2); p.style = "bob" if s.fem else ["part", "buzz", "hair"].pick_random()
	p.bare = not p.jacket and randf() < .5
	if s.old and randf() < .7: p.cut.w = 0; p.cut.z = 0
	if randf() < .3: p.carry = "tote" if s.fem else ["paper", "tote"].pick_random(); p.carryc = Color(["#c9b48c", "#6b4a30", "#23262c", "#8a5a34", "#b7776a", "#d8cfb8"].pick_random())
	if s.job in Folk.SUIT or s.job in Folk.HARD or s.job in ["간호사", "치과 의사", "요리사", "제빵사", "튀김집 직원"]: p.cut.y = 0; p.cut.z = 0; p.cut.w = 0
	if s.job in Folk.SUIT and s.fem and randf() < .5: p.cut.w = 1; p.cut.z = .62; p.skirt = Color("#23272f")
	if s.job in Folk.SUIT and randf() < .6: p.carry = "case"; p.carryc = Color(["#3a2618", "#1c1a19", "#5c3a22"].pick_random())
	if s.job in Folk.SUIT: p.jacket = true; p.bare = false; p.top = Color(["#23272f", "#2f3a4d", "#4a4640", "#5a4a3c", "#6a6d72"].pick_random()); p.inner = Color(["#efece4", "#dfe6ea", "#e8dccb"].pick_random()); p.legs = p.top.darkened(.12); p.shoes = Color("#1d1713")
	elif s.job in Folk.HARD: p.jacket = false; p.bare = randf() < .4; p.top = Color(["#e0701f", "#c8b32a", "#3f5a78", "#5b6a4a"].pick_random()); p.legs = Color(["#3b4a5e", "#4a4038"].pick_random()); p.shoes = Color("#6b4a2a"); p.hat = "beanie" if randf() < .3 else "ball" if randf() < .5 else ""; p.hatc = Color(["#d8a21f", "#33383f", "#7a2f28"].pick_random())
	elif s.job in ["간호사", "치과 의사"]: p.jacket = false; p.bare = true; p.top = Color("#6fa9b8"); p.legs = Color("#5d94a3"); p.shoes = Color("#e9e6de")
	elif s.job in ["요리사", "제빵사", "튀김집 직원"]: p.jacket = false; p.bare = true; p.top = Color("#ece8dd"); p.legs = Color("#33363c")
	elif randf() < .16: p.hat = ["ball", "beanie"].pick_random(); p.hatc = Color(TOPS.pick_random())
	if randf() < .1 and p.hat == "": p.shades = true

const RISE := 1.15 ## 일어나는 데 걸리는 시간
## 넘어뜨린다. car: 자동차에 치여 다리부터 떠오른다
func knock(p: Person, vx: float, vz: float, f := 1.0, car := false) -> void:
	if p.down > 0 and not p.ko: return
	if p.mo: game.moves.hit(p)
	p.at = 0; p.stag = 0; p.down = 5 + randf() * 3; p.kx = vx * .55 * f; p.kz = vz * .55 * f; p.vy = 2.5 * f; p.air = true; p.fall = 0; p.rise = 0
	if p.mo: p.air = false; p.vy = 0; return
	if p.rag == null and _rags() < 7: _limp(p, Vector3(p.kx, 0, p.kz), car)
func _rags() -> int: return list.reduce(func(n: int, p: Person) -> int: return n + int(p.rag != null and not p.rag.calm()), 0)
func _limp(p: Person, push: Vector3, car: bool) -> void:
	var R: Figure.Rig = Figure.rigs["f" if p.long else "m"]; var j := p.jt
	if j.size() != 13 or _tick - p.jt_t > 3 or j[0].distance_to(Vector3(p.x, p.y + 1, p.z)) > 1.3: # 그리지 않던 사람은 서 있는 자세에서
		var B := Transform3D(Basis(Vector3.UP, p.yaw).scaled(Vector3.ONE * p.size), Vector3(p.x, p.y, p.z)); j = Ragdoll.joints(R); for i in 13: j[i] = B * (j[i] + Vector3(0, 0, .03 if i in [9, 10] else 0.0))
	var v := Vector3(sin(p.yaw), 0, cos(p.yaw)) * p.speed; if car: v = Vector3.UP * minf(.9 + push.length() * .28, 4.2)
	else: v = v * .8 + Vector3.UP * .35
	p.rag = Ragdoll.new(R, p.size, j, v, push * (1.0 if car else .85), car, p.ko)

var _cry := [] ## 곧 소리를 지를 사람 [남은 시간, 사람]
func scare(x: float, z: float, r: float) -> void:
	if not game.me.inside: game.pursuit.fright(x, z, r * .7)
	var n := 0
	for p in list:
		if n < 2 and p.flee <= 0 and p.kind == "ped" and p.inside == game.me.inside and p.down <= 0 and not p.hidden and Vector2(p.x - x, p.z - z).length() < minf(r, 26) and randf() < .7 and _cry.size() < 3: _cry.append([.12 + n * .45 + randf() * .3, p]); n += 1
		if p.kind == "ped" and p.inside == game.me.inside and p.hands <= 0 and p.stop < 1000 and Vector2(p.x - x, p.z - z).length() < r and not p.duty.has("bus"): React.scare(p, x, z, game)

## 쓰러진 몸을 한 걸음 계산하고, 사람의 자리를 골반에 맞춘다
func _fallen(p: Person, dt: float) -> void:
	var r := p.rag; r.limp = r.limp or p.ko or p.down > 50
	if p.rise > 0 or p.down < RISE and not p.ko:
		if p.rise <= 0:
			if r.age < 3.5 and (not r.hit or r.at[0].distance_to(r.was[0]) > .02): p.down = maxf(p.down, RISE); return _follow(p, dt) # 아직 구르는 중이면 멈춘 뒤에 일어난다
			var d := r.mid(Ragdoll.HL) - r.mid(Ragdoll.SL); if not r.face_up(): d = -d
			if Vector2(d.x, d.z).length() > .1: p.yaw = atan2(d.x, d.z); p.yaw0 = p.yaw
			game.grime.touch(p, r) # 누웠다 일어나는 쪽
		p.rise = clampf(p.down / RISE, .001, 1); p.air = false; return
	_follow(p, dt)
func _follow(p: Person, dt: float) -> void:
	var r := p.rag; r.step(func(x: float, z: float) -> float: return p.base if p.inside else City.ground(x, z, p.y), func(x: float, z: float, rr: float, y: float) -> Array: return City.hits(x, z, rr, y), dt)
	if r.calm(): p.air = false; return
	if r.hit: game.grime.touch(p, r)
	var c := r.mid(Ragdoll.HL)
	if Vector2(c.x - p.x, c.z - p.z).length() > 2.5: p.rag = null; return # 다른 곳으로 옮겨졌다
	var q := Vector2(c.x, c.z) if p.inside or p == game.me else City.keep(c.x, c.z, p.y); var off := Vector3(q.x - c.x, 0, q.y - c.z)
	if off.length() > .01: for i in 13: r.at[i] += off; r.was[i] += off * .8
	p.x = q.x; p.z = q.y; p.air = not r.hit; p.vy = 0; var g := floor_of(p); p.y = g if g > p.y - .6 else maxf(g, c.y - .9)

func _via(p: Person, dt: float) -> void:
	var v := p.via; v.t += dt
	if not v.shut and v.t > v.end - .12: v.shut = true; if is_instance_valid(v.c): Sfx.at("door_in" if not v.out else "door_out", Vector3(v.c.x, v.c.y + .8, v.c.z), .8)
	if v.t >= v.end or not is_instance_valid(v.c) or p.rag:
		p.via = {}
		if p == game.me and game.car: Sfx.play("start", .5)
## 타고 내리는 몸의 자리: 문 앞에 섰다가 몸을 돌려 자리에 앉는다. 조수석 쪽으로 타면 옆자리로 옮겨 앉는다
func _seat_at(p: Person, k: float) -> Transform3D:
	var v := p.via; var c = v.c; var q: Dictionary = Cars.info[c.type]; var d: Array = Doors.P[c.type]; var C := Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.x, c.y, c.z)); var s: float = v.side; var t: float = v.t
	var sx: float = lerpf(s * q.seat[0], q.seat[0], smoothstep(.74, .95, t) if not v.out else 0.0); var go := smoothstep(0, .8, k); var seat := Vector3(sx, 0, q.seat[2] - .02); var stand := Vector3(s * (d[4] + .40), 0, q.seat[2] + .22)
	var a := C * stand; var ay := lerp_angle(c.yaw - s * 1.35, c.yaw - s * .3, smoothstep(.0, .5, k))
	if v.out: var f := 1 - smoothstep(.0, .55, k); a = a.lerp(Vector3(p.x, p.y, p.z), f); ay = lerp_angle(c.yaw + s * .9, p.yaw, f)
	else: var f := smoothstep(0.0, .22, t); a = Vector3(v.x, v.y, v.z).lerp(a, f); ay = lerp_angle(v.yaw, ay, f)
	return Transform3D(Basis(Vector3.UP, lerp_angle(ay, c.yaw, smoothstep(.45, 1.0, k))), a.lerp(C * seat, go))

## 맞은 쪽으로 몸이 튄다: d 힘의 방향, k 세기, tw 비트는 쪽
func jar(p: Person, d: Vector2, k: float, tw := 0.0) -> void:
	var f := d.x * sin(p.yaw) + d.y * cos(p.yaw); var s := d.x * cos(p.yaw) - d.y * sin(p.yaw); p.joltv += Vector3(f * k * 1.7, tw * k * 1.3 + s * k * .7, -s * k * 1.4)

## 나아간 거리만큼 걸음을 돌린다 (걷기 한 바퀴 1.4m, 달리기 2.7m)
static func pace(p: Person, sp: float, dt: float) -> void: p.phase += TAU * sp * dt / (stride(sp) * p.gk.x) * (1.0 if p.lame <= 0 or p.kind == "player" else .6)

func move(p: Person, dx: float, dz: float, sp: float, dt: float) -> void:
	if p.lame > 0 and p != game.me: sp *= .5 # 다리를 다쳤다
	var x0 := p.x; var z0 := p.z; p.x += dx * sp * dt; p.z += dz * sp * dt
	var H := City.hits(p.x, p.z, .34, p.y + .5)
	for h in H: p.x += h[0] * h[2]; p.z += h[1] * h[2]
	if p.inside: return
	var mine: bool = p == game.me
	if (mine or p.roof) and not p.air: # 옥상: 난간을 넘지 않고, 물탱크와 계단실에 막힌다
		var on := City.stand(x0, z0, p.y); if on and on.host: on = on.host
		if on and on.par > 0 and absf(p.y - on.h) < .6: var v := City.fence(on, Vector2(p.x, p.z)); p.x = v.x; p.z = v.y
		if on and on.kids: var G := []; City.gear(on, p.x, p.z, .34, p.y + .5, G); for h in G: p.x += h[0] * h[2]; p.z += h[1] * h[2]
	if (p == game.me or not H.is_empty()) and City.solid_at(p.x, p.z, p.y + .9, false): # 좁은 틈에서 한 벽이 다른 벽 속으로 밀어 넣을 때
		if not City.solid_at(x0, z0, p.y + .9, false): p.x = x0; p.z = z0
		else: var o := City.way_out(x0, z0, p.y); p.x = o.x; p.z = o.y # 이미 벽 속이면 가장 가까운 트인 곳으로
	if mine or p.wet: p.x = clampf(p.x, World.X0 + 22, World.X0 + World.SPAN - 22); p.z = clampf(p.z, World.Z0 + 22, World.Z0 + World.SPAN - 22); return # 나와 나를 쫓는 경찰은 물에도 들어간다
	var q := City.keep(p.x, p.z, p.y); p.x = q.x; p.z = q.y

func _exit_tree() -> void: for b in _body: RenderingServer.free_rid(b.sk)

func floor_of(p: Person) -> float:
	if p.inside: return p.base
	var g := City.ground(p.x, p.z, p.y)
	if p.kind == "player" or p.roof: var k := City.stand(p.x, p.z, p.y); if k: return maxf(g, k.h)
	return g

var _beat := 0
func tick(dt1: float) -> void:
	var dt := dt1; _beat += 1; var turn_ := 0
	Throat.tick(game, dt)
	for e in _cry:
		e[0] -= dt
		if e[0] <= 0 and is_instance_valid(e[1]) and e[1].down <= 0 and not e[1].hidden: Sfx.voice("scream" if randf() < .55 else "yell", e[1].fem, Vector3(e[1].x, e[1].y + 1.6, e[1].z), .85)
	_cry = _cry.filter(func(e): return e[0] > 0)
	_manage(dt)
	for p in list:
		turn_ += 1; dt = dt1
		if p.kind == "ped" and p.down <= 0 and p.mo.is_empty() and not p.air and not p.inside and p.stag <= 0 and maxf(absf(p.x - game.px), absf(p.z - game.pz)) > 32: # 멀리 있는 사람은 두 번에 한 번, 두 배로 움직인다
			if (_beat + turn_) % 2: continue
			dt = dt1 * 2
		if p.via: _via(p, dt)
		if p.hidden: continue
		if p.mo and p.down > 0 and p.mo.k != "float": game.moves.hit(p)
		if p.mo and (p.down <= 0 or p.mo.k == "float"): game.moves.run(p, dt); p.down = maxf(0, p.down - dt); p.say_t -= dt; p.hurt_t -= dt; continue
		var g := floor_of(p)
		if (p.kind == "player" or p.roof or p.wet) and not p.inside and p.y < World.SEA - 1.12 and g < Moves.DEEP:
			var out_ := p.down > 50; game.moves.enter_water(p, maxf(-p.vy, 0))
			if out_: p.mo = {k = "float", t = 0.0}
			else: p.down = 0
		if p.mo: continue
		if p.rag: pass
		elif p.air:
			p.vy -= 14 * dt; p.y += p.vy * dt
			if p.y <= g:
				if p == game.me and p.down <= 0: Sfx.play("snow" if not p.inside and game.weather.deep(p.x, p.z) else "step" if p.inside or World.paved(p.x, p.z) else "grass", clampf(-p.vy * .13, .3, 1), .85); Sfx.play("cloth", .3); game.mv *= .7; if p.vy < -8: Sfx.buzz(40, .5)
				var v1 := -p.vy; p.y = g; p.air = false; p.vy = 0; if p.kind == "player" or p.roof: game.moves.land(p, v1)
		else:
			if p.y - g > .5: p.air = true; p.vy = 0
			else: p.y = lerpf(p.y, g, minf(1, 15 * dt))
		p.stance = maxf(0, p.stance - dt); p.lame = maxf(0, p.lame - dt); p.kick = maxf(0, p.kick - dt * (6 if p.weapon != "smg" else 11)); p.hurt_t -= dt
		game.fight.progress(p, dt)
		if not p.inside and not p.duty.has("bus") and not p.duty.has("in"): _cars(p)
		p.say_t -= dt; p.hello = maxf(0, p.hello - dt); p.feel_t -= dt
		if p.feel_t <= 0: p.feel = ""
		p.hands = maxf(0, p.hands - dt)
		if p.after and p.hands <= 0: p.after = false; p.flee = 7; p.fx = game.px; p.fz = game.pz
		if p.down > 0:
			p.fall = minf(1, p.fall + dt * 4); p.speed = 0; p.down -= dt
			if p.rag: _fallen(p, dt)
			else: move(p, p.kx, p.kz, 1, dt); var k := exp(-3.0 * dt); p.kx *= k; p.kz *= k
			if p.ko:
				if p.down < 0 and p.kind != "player": p.gone = true
				continue
			if p.down <= 0:
				p.fall = 0
				if p.bag == 1: p.stop = 1e9; p.hands = 0; continue # 가방을 뺏긴 사람은 그 자리에서 기다린다
				if p.kind == "ped": p.flee = 6; p.fx = game.px; p.fz = game.pz
			elif p.down < .7: p.fall = p.down / .7
			continue
		if p.rag: p.rag = null; p.reel = {}
		p.rise = 0
		if p.stag > 0:
			p.stag -= dt; move(p, p.kx, p.kz, 1, dt); var k2 := exp(-7.0 * dt); p.kx *= k2; p.kz *= k2; p.speed = 0; if p.stag <= 0: p.reel = {}
			continue
		if p.toward != INF: # 말을 걸면 돌아선다
			face(p, p.toward, dt, 4.2); if absf(angle_difference(p.yaw, p.toward)) < .04 or p.speed > .5 or p.flee > 0: p.toward = INF
		match p.kind:
			"foe": game.fight.foe(p, dt)
			"ally": _ally(p, dt)
			"crew": game.crew.act(p, dt)
			"ped": _ped(p, dt)
			"cop": _cop(p, dt)
			"thief": game.folk.thief(p, dt)
			"friend": game.folk.friend(p, dt)

func _cars(p: Person) -> void:
	if p.safe: return
	for c in game.cars.list:
		var dx: float = p.x - c.x; var dz: float = p.z - c.z
		var far: float = 4.0 if c.spec.L < 7 else 6.4; if absf(dx) > far or absf(dz) > far or p.y > c.y + 1.3 or p.y < c.y - 2.4: continue
		var f: Vector2 = c.fwd(); var a := dx * f.x + dz * f.y; var b := -dx * f.y + dz * f.x; var L: float = c.spec.L / 2 + .32; var W: float = c.spec.W / 2 + .32
		if absf(a) > L or absf(b) > W: continue
		var v: float = Vector2(c.vx, c.vz).length()
		if v > 4.5 and p.down <= 0:
			knock(p, c.vx, c.vz, 1.0, true); Sfx.voice("yell", p.fem, Vector3(p.x, p.y + 1.5, p.z), .8); Sfx.at("fall", Vector3(p.x, p.y + .5, p.z), 1, randf_range(.9, 1.1)); game.run_over(p, c, v); continue
		if W - absf(b) < L - absf(a): var s := signf(b) * (W - absf(b)); p.x += -f.y * s; p.z += f.x * s
		else: var s := signf(a) * (L - absf(a)); p.x += f.x * s; p.z += f.y * s
		if City.solid_at(p.x, p.z, p.y + .9, false): p.x = c.x + dx; p.z = c.z + dz # 차가 벽 속으로 밀어 넣지 않게

## 실내에서 정해진 자리들을 차례로 걷는다. 끝에 닿으면 선다(또는 나간다)
func _indoor(p: Person, dt: float) -> void:
	p.speed = 0
	if p.way.is_empty(): return
	var t = p.way[0]
	if t is String: p.gone = t == "out"; p.way.pop_front(); return
	if t is Dictionary: p.sit = t.sit; p.way.pop_front(); return
	if t is float:
		p.yaw = lerp_angle(p.yaw, t, minf(1, 8 * dt))
		if absf(angle_difference(p.yaw, t)) < .08: p.way.pop_front()
	else:
		var d: Vector2 = t - Vector2(p.x, p.z); var l := d.length(); if l < .12: p.way.pop_front(); return
		d /= l; var sp := minf(p.walk, l / dt); p.speed = p.walk; pace(p, p.walk, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); p.x += d.x * sp * dt; p.z += d.y * sp * dt

func _ped(p: Person, dt: float) -> void:
	if p.hab and (p.duty or p.fright or p.flee > 0 or p.call > 0 or p.hands > 0 or p.stop > 0 or p.inside): game.street.habits.stop(p, p.flee > 0 or not p.fright.is_empty())
	if p.duty and game.street.drive(p, dt): return
	if p.fright and React.drive(p, dt, self): return
	if p.hab and game.street.habits.drive(p, dt): return
	if p.duck > 0 and not (p.gave and p.hands > 0): p.duck = move_toward(p.duck, .16 if p.flee > 0 and React.nerve(p, game) < .4 else 0.0, dt * 2.2) # 겁 많은 사람은 몸을 숙이고 달아난다
	if p.stop > 0:
		p.stop -= dt; p.go = maxf(0, p.go - 3.4 * dt) if not p.inside else 0.0; p.speed = p.go; p.umb = false
		if p.go > .05: pace(p, p.go, dt); move(p, sin(p.yaw), cos(p.yaw), p.go, dt) # 한두 걸음 더 디디며 선다
		if not p.inside or p.stop > 0: return
	if game.law.calling(p, dt): return
	if p.inside and p.flee <= 0: _indoor(p, dt); return
	var wr: float = game.weather.rain; p.umb = wr > .2 and p.rainy < .7 and p.flee <= 0
	var dx: float; var dz: float; var sp := p.walk * (1 + .12 * p.cheer) if wr < .3 or p.umb else 2.6 if p.old else 3.4
	if p.hab: sp *= p.hab.sp
	if p.flee > 0: p.flee -= dt; dx = p.x - p.fx; dz = p.z - p.fz; sp = React.rush(p)
	else:
		if not p.inside:
			if p.was > 0 and p.goal.size(): if not send(p, p.goal.at): p.goal = {} # 도망친 뒤에는 다시 길을 찾는다
			if not p.e or p.was > 0 and p.goal.is_empty(): _join(p)
			if p.did == "walk": _along(p)
			elif Vector2(p.tx - p.x, p.tz - p.z).length() < .9: _next(p)
		dx = p.tx - p.x; dz = p.tz - p.z
		for c in game.cars.list: # 달려오는 차 피하기
			if absf(c.x - p.x) < 14 and absf(c.z - p.z) < 14 and absf(c.y - p.y) < 6:
				var v := Vector2(c.vx, c.vz)
				if v.length() > 11:
					var rel := Vector2(p.x - c.x, p.z - c.z); var a := rel.dot(v.normalized())
					if a > 0 and a < 14 and absf(rel.cross(v.normalized())) < 2.2: p.flee = 1.6; p.fx = c.x; p.fz = c.z; break
	var d := sqrt(dx * dx + dz * dz) + .001; dx /= d; dz /= d
	if p.flee <= 0 and not p.inside: var dv: Vector2 = game.street.dodge(p, Vector2(dx, dz)); dx = dv.x; dz = dv.y
	var ty := atan2(dx, dz); var da := absf(angle_difference(p.yaw, ty)); face(p, ty, dt, 9.0 if p.flee > 0 else 2.6 if p.old else 3.6) # 크게 돌 때는 걸음을 늦추고, 뒤돌 때는 선 채로 돈다
	var full := sp; sp *= clampf(1.45 - da * .75, 0, 1); p.go = move_toward(p.go, sp, (9.0 if p.flee > 0 else 4.5 if p.go > sp else 2.4) * dt); sp = p.go; p.speed = sp; pace(p, sp, dt)
	if p.flee <= 0 and not p.inside and p.did == "walk" and p.duty.is_empty() and p.hab.is_empty() and not p.umb and wr < .2 and p.bag == 0: # 가끔 멈춰서 휴대폰을 보거나 둘러본다
		p.rest -= dt; if p.rest <= 0: p.rest = randf_range(35, 130); p.stop = randf_range(2.5, 6.0); return
	p.was = p.flee; var ox := p.x; var oz := p.z; move(p, dx, dz, sp, dt)
	if p.flee <= 0 and sp > full * .5 and Vector2(p.x - ox, p.z - oz).length() < sp * dt * .3: p.x += -dz * dt * 2; p.z += dx * dt * 2

## 함께 다니는 사람: 플레이어를 따라오고, 차에 타면 같이 탄다
func _ally(p: Person, dt: float) -> void:
	var d := Vector2(game.px - p.x, game.pz - p.z); var l := d.length() + .001; d /= l; p.speed = 0
	if game.car:
		if l < 4.5: p.hidden = true
	if l > 2.2:
		var sp := 6.4 if l > 4 else 2.0; p.speed = sp; pace(p, sp, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); move(p, d.x, d.y, sp, dt)

func _cop(p: Person, dt: float) -> void:
	if p.inside and game.homes.search(p, dt): return
	var tx: float = game.px; var tz: float = game.pz; var c = p.car
	if c == null:
		if game.stars == 0 and not p.wet: p.speed = 0; return
	elif p.inside != game.me.inside: p.speed = 0; return
	var back: bool = c != null and (game.stars == 0 or c.dead or Vector2(tx - p.x, tz - p.z).length() > 45 or (game.car and absf(game.car.speed()) > 9))
	if back and c and not c.dead:
		tx = c.x; tz = c.z
		if Vector2(tx - p.x, tz - p.z).length() < 2.6: p.gone = true; c.officer = null; return
	if p.wet and World.land(p.x, p.z) > .5 and not game.moves.swims(game.me): p.wet = false
	if p.wet and game.stars == 0: var o := World.keep(p.x, p.z); tx = o.x; tz = o.y; back = true
	var after := false # 총을 쏘려고 멈추지 않고 사다리나 물로 쫓는다
	if not back:
		var nt: Vector2 = game.moves.chase(p, tx, tz); if p.mo: return
		after = nt != Vector2(tx, tz) or game.moves.swims(game.me) and p.seed < .5; tx = nt.x; tz = nt.y
	var d := Vector2(tx - p.x, tz - p.z); var l := d.length() + .001; d /= l
	p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); p.speed = 0
	if not back and not after and game.fight.cop_gun(p, l, dt): return
	p.hid = false; p.duck = move_toward(p.duck, 0, dt * 5)
	if l > 1.3:
		p.speed = 5.4; pace(p, 5.4, dt); var x0 := p.x; var z0 := p.z; move(p, d.x, d.y, 5.4, dt)
		if Vector2(p.x - x0, p.z - z0).dot(d) < 5.4 * dt * .35: game.moves.stuck(p, d, dt)
		else: p.jam = 0
	if after and l < 45 and p.y < World.SEA + 2.2 and game.moves.swims(game.me): p.wet = true # 몇 명은 물로 따라 들어온다

func _manage(dt: float) -> void:
	_t -= dt
	if _t > 0: return
	_t = .2
	var n := 0; var busy := 0
	for p in list:
		var d := Vector2(p.x - game.px, p.z - game.pz).length()
		if p.inside: continue
		if p.kind == "ped":
			if p.duty.has("fix"): busy += 1; continue
			n += 1
			if p.bag == 0 and d > 110 or p.bag == 0 and (d > 60 and not game.on_screen(p.x, p.z)): p.gone = true
		if p.kind == "cop" and d > 160 and p.car: p.gone = true; p.car.officer = null
	list = list.filter(func(q): return not q.gone)
	if not game.folk: return
	var want: int = roundi(game.ped_max * game.folk.busy()); want -= mini(busy * 2 / 3, want / 3) # 상인과 공연하는 사람이 있으면 지나가는 사람을 조금 줄인다
	if n >= want: return
	for _q in (want - n if game.folk.moved() else 3 if n < want / 2 else 1): if not game.folk.spawn_one(): game.folk.errand()

# ---------- 그리기 ----------
var _n := {}
func _put(k: String, t: Transform3D, c := Color.WHITE) -> void:
	var i: int = _n[k]; var m: MultiMesh = _m[k]
	if i >= m.instance_count: return
	m.set_instance_transform(i, t); m.set_instance_color(i, c); _n[k] = i + 1
	if k == "tel": _m.scr.set_instance_transform(i, t); _m.scr.set_instance_color(i, Color.WHITE); _n.scr = i + 1
	if _rec != null: _rec.append([k, t, c])
var drops := [] ## 길에 떨어진 폰 (habits.gd)
func palm_(p: Person) -> Vector3: return p.hand[0] * Vector3(0, -.085, .025) if p.hand[0].origin != Vector3.ZERO else Vector3(p.x, p.y + 1.1, p.z)
var _rec = null ## 먼 사람이 이번에 든 물건들. 자세를 건너뛰는 화면에서 다시 놓는다


static func _rot(a: Vector3, r: float) -> Basis: return Basis(a, r)

## 걸음 한 바퀴에서 발목의 자리 [앞뒤, 높이, 발끝 기울기]. 딛는 동안은 몸이 나아간 만큼 뒤로 밀려서 발이 미끄러지지 않는다
static func gait(u: float, run: float, L: float) -> Vector3:
	var on := lerpf(.62, .36, run); var tr := on * L; var fr := tr * lerpf(.46, .36, run); var k := clampf(L / 1.4, .45, 1.1); var lift := lerpf(.06 * k, .1, run); var push := lerpf(.6 * k, .85, run); var toe := .34 * k * (1 - run * .75); var back := fr - tr + .13 * (1 - cos(push)) + .08 * sin(push); u = fposmod(u, 1.0)
	if u < on: # 디딘 발은 땅에 붙어 있다: 몸이 나아간 만큼만 뒤로 가고, 뒤꿈치가 들리면 발볼을 축으로 구른다
		var t := u / on; var a := smoothstep(.52, 1.0, t) * push
		return Vector3(fr - tr * t + .13 * (1 - cos(a)) + .08 * sin(a), smoothstep(.52, 1.0, t) * lift, a - toe * (1 - smoothstep(0.0, .22, t)))
	var w := (u - on) / (1 - on); var e := w * w * (3 - 2 * w)
	return Vector3(lerpf(back, fr, e) + sin(w * PI) * .03, lift * (1 - w) + sin(pow(w, .75) * PI) * lerpf(.055 * k, .3, run), lerpf(push, -toe, smoothstep(0.0, .7, w)) + sin(w * PI) * .35 * run)
## 정해진 빠르기 안에서 돌아선다 (한 번에 휙 돌지 않는다)
static func face(p: Person, yaw: float, dt: float, rate: float, k := 8.0) -> void: p.yaw += clampf(angle_difference(p.yaw, yaw) * minf(1, k * dt), -rate * dt, rate * dt)
## 나이와 기분에 따른 걸음새 [보폭, 팔 흔들기, 들썩임, 구부정함]
static func manner(p: Person) -> Vector4:
	var g := Vector4(.94 + .13 * fmod(p.seed * 13.7, 1.0), 1.0, 0.0, 0.0); if p.kind == "player": return Vector4(1, 1, 0, 0)
	if p.old: g = Vector4(.74, .5, -.006, .07)
	if p.feel in ["angry", "yell"] or p.grudge > 0: g += Vector4(.05, .45, 0, .05)
	elif p.flee > 0: g += Vector4(.0, .15, 0, .06 + .10 * fmod(p.seed * 91.7, 1.0))
	elif p.feel == "sad" or p.cheer < -.12: g += Vector4(-.08, -.42, -.008, .10)
	elif p.cheer > .3: g += Vector4(.04, .35, .012, -.03)
	if p.soak > .3 and not p.umb: g += Vector4(-.04, -.4, 0, .10) # 비를 맞으면 움츠린다
	return g
## 두 걸음에 나아가는 거리: 빠를수록 넓게 딛는다
static func stride(sp: float) -> float: return .55 + .6 * sp if sp < 1.7 else 1.57 + (sp - 1.7) * .32

## 엉덩이에서 발목까지 두 마디로 닿기: [허벅지, 정강이]
static func leg(hip: Vector3, foot: Vector3, turn: Basis, L1: float, L2: float) -> Array:
	var d := turn.inverse() * (foot - hip); var D := clampf(d.length(), .25, L1 + L2 - .003); var roll := atan2(d.x, -d.y); var th := atan2(d.z, Vector2(d.x, d.y).length())
	var al := acos(clampf((L1 * L1 + D * D - L2 * L2) / (2 * L1 * D), -1, 1)); var kn := PI - acos(clampf((L1 * L1 + L2 * L2 - D * D) / (2 * L1 * L2), -1, 1))
	var T := Transform3D(turn * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -(th + al)), hip); return [T, T * Transform3D(Basis(Vector3.RIGHT, kn), Vector3(0, -L1, 0))]

## 가만히 서 있을 때의 자세: 1 주머니, 2 팔짱, 3 허리에 손, 4 휴대폰 보기, 5 두 손 모으기
func _stand(p: Person, dt: float, tm: float, ok: bool) -> void:
	p.still = p.still + dt if ok else 0.0; var w := 0
	if p.still > (7.0 if p.kind == "player" else .7):
		w = int(p.seed * 97 + floorf((tm + p.phase0 * 9) / 17.0)) % 6
		if p.kind == "player": w = [1, 3, 1, 0, 1, 3][w]
		elif w == 1 and (p.cut.w > 0 or p.long): w = 5
	if w != p.pose and p.pw > .02: p.pw = maxf(0, p.pw - dt * 4.5)
	else: p.pose = w; p.pw = minf(1, p.pw + dt * 2.4) if w else 0.0

static func rqless(p: Person) -> bool: return p.ride.is_empty() and p.via.is_empty() and not p.air

static func _mix(a: Basis, b: Basis, w: float) -> Basis:
	return a if w <= 0 else b.orthonormalized() if w >= 1 else Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), w))

## 두 손으로 든 총의 자리 (총열은 -Y). aw 1이면 눈높이로 겨누고, 산탄총은 겨누지 않을 때 총구를 내려 든다
func _gun(p: Person, t2: Transform3D, sh: Vector3, aw: float, long_: bool) -> Transform3D:
	var k := p.kick * p.kick; var load_ := sin(clampf(p.rel, 0, 1) * PI) if p.rel >= 0 else 0.0; var a := lerpf(.85, 0.0, aw) - k * (.10 if long_ else .22) + load_ * .3 * (1.0 if long_ else -1.0); var y := lerpf(.55, 0.0, aw) if long_ else load_ * .35
	var b := Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, a) * Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) # 총열이 앞, 총 위쪽이 위
	if long_: return Transform3D(b, sh + t2.basis * Vector3(.075, .015, .03 if p.weapon == "smg" else .115) + Vector3(-.01 * (1 - aw), -.13 * (1 - aw), .165 * (1 - aw) - .035 * k) - b * Vector3(0, -.13 + .02 * (1 - aw), 0))
	return Transform3D(b, Vector3(-.045, sh.y + .075 - load_ * .12, sh.z + .46 - .05 * k - load_ * .1) - b * Vector3(0, -.345, -.03))

func _mood(p: Person, tm: float) -> Array: return Mien.of(p, tm, game)

## 셈이 깨진 값(NaN)은 스스로 낫지 않고 몸이 사라진 채로 남는다. 무엇이 깨졌는지 남기고 처음 값으로 돌린다
func mend(p: Person) -> void:
	var bad := []
	for k: String in ["yaw", "speed", "sv", "phase", "hop", "ln", "lnv", "bank", "turn", "acc", "puff", "go"]: if not is_finite(p.get(k)): bad.append(k); p.set(k, 0.0)
	if not (p.jolt.is_finite() and p.joltv.is_finite()): bad.append("jolt"); p.jolt = Vector3.ZERO; p.joltv = Vector3.ZERO
	if not is_finite(p.x + p.z): bad.append("xz"); p.x = game.px if is_finite(game.px) else 0.0; p.z = game.pz if is_finite(game.pz) else 0.0; p.gone = p != game.me
	if not is_finite(p.y): bad.append("y"); p.y = City.ground(p.x, p.z)
	p.ft = [[Vector2(1e6, 0), 0.0, -1.0, Vector2.ZERO, 0.0], [Vector2(1e6, 0), 0.0, -1.0, Vector2.ZERO, 0.0]]; p.yaw0 = p.yaw; p.from = Vector3.INF; p.gk = Vector4(1, 1, 0, 0); p.hs = Vector3.ZERO; p.hv = Vector3.ZERO
	print("사람 셈이 깨져 고침: ", bad, " ", p.kind, " ", p.job, " ", p.feel, " 말 ", p == game.me and game.saddle.on != null, " 기운 ", p.stag, " ", p.down, " ", p.at, " ", p.atk, " 놀람 ", p.fright)

func draw() -> void:
	var n := 0; var dt0 := get_process_delta_time() if step < 0 else step; var dt := dt0; var tm := Time.get_ticks_msec() * .001; var eye: Vector3 = game.cam.global_position if game.cam else Vector3.ZERO
	for k in _m: _n[k] = 0
	Figure.pump(); _tick += 1; var planes: Array[Plane] = game.cam.get_frustum() if game.cam else [] as Array[Plane]
	for p in list:
		if p.hidden and p.ride.is_empty() and p.via.is_empty() or n >= CAP or p == game.me and game.peek > .5: continue
		if not is_finite(p.x + p.y + p.z + p.yaw + p.speed + p.sv + p.phase + p.hop + p.ln + p.lnv + p.bank + p.turn + p.acc + p.puff + p.go + p.jolt.x + p.jolt.y + p.jolt.z + p.joltv.x + p.joltv.y + p.joltv.z): mend(p)
		var mid := Vector3(p.x, p.y + 1, p.z)
		if mid.distance_squared_to(eye) > 150: # 화면 밖 먼 사람은 건너뛴다
			var out0 := false
			for pl in planes: if pl.distance_to(mid) > 1.6: out0 = true; break
			if out0: p.sv = p.speed; p.yaw0 = p.yaw; continue
		if p.slot < 0 or _body[p.slot].get("own") != p:
			p.slot = -1
			for i in CAP: if _body[i].get("own") == null: p.slot = i; _body[i].own = p; break
			if p.slot < 0: continue
		var R: Figure.Rig = Figure.rigs["f" if p.long else "m"]; var B: Dictionary = _body[p.slot]; var rest_on: bool = B.lod == 2 and B.get("t", 0) == _tick - 1 and (_tick + p.slot) % (3 if B.dim else 2) != 0; B.t = _tick
		# 먼 사람(19m 밖)의 자세는 두세 화면에 한 번만 계산하고, 그 사이에는 몸을 통째로 옮긴다
		if rest_on and B.get("rec") != null and p.down <= 0 and p.stag <= 0 and p.at <= 0 and p.rag == null and p.via.is_empty() and p.ride.is_empty() and not p.aim and not p.air and p.rise <= 0 and p.kind != "player" and p.slot == B.rs:
			var mvd := Vector3(p.x, p.y + p.hop, p.z) - (B.ro as Vector3)
			if mvd.length_squared() < (.25 if p.duty.is_empty() and p.act.is_empty() else .0009):
				_rec = null; B.acc = B.get("acc", 0.0) + dt0; for k in 4: B.mis[k].transform.origin += mvd; B.shs[k].transform.origin += mvd
				for e in B.rec: e[1].origin += mvd; _put(e[0], e[1], e[2])
				var bt9: Transform3D = B.bt; bt9.origin += mvd; B.bt = bt9; _blob.set_instance_transform(n, bt9); B.ro += mvd; n += 1; continue
		dt = dt0 + B.get("acc", 0.0); B.acc = 0.0; B.rs = p.slot; B.ro = Vector3(p.x, p.y + p.hop, p.z); rest_on = false
		_rec = [] if B.lod == 2 else null; B.rec = _rec
		var key := [p.kind, p.long, p.jacket, p.bare, p.kit, p.cut.z > 0, p.cut.w > 0, p.style, p.cap, p.hat, p.job, p.old, p.skin.v, p.seed, p.face, p.mane, p.wear[0], p.wear[1]]
		if p.worn != key: p.worn = key; p.outfit = Figure.look(p)
		var lift: float = Figure.info.rigs.lift[(p.outfit[2] as String).replace("_bot_", "_")]; var HIP := R.hip + lift; var ank := R.ank + lift
		var still := p.stag > 0 or p.down > 0; p.sv = lerpf(p.sv, 0.0 if still else p.speed, 1 - exp(-11.0 * dt)); if absf(p.sv - p.speed) > 7: p.sv = p.speed
		var run := clampf((p.sv - 1.7) / 3.0, 0, 1); var mv := clampf(p.sv / .5, 0, 1); var amp := clampf(p.sv / 1.35, .35, 1.15); var ch: Array[float] = [fmod(p.seed * 13.7, 1.0), fmod(p.seed * 31.3, 1.0), fmod(p.seed * 57.9, 1.0)] # 사람마다 다른 걸음새: 들썩임, 팔, 구부정함
		p.gk = p.gk.lerp(manner(p), minf(1, 2.5 * dt)); var u := p.phase / TAU; var walk := mv * (1 - run) * amp; var jog := mv * run; var t0 := tm + p.phase0
		var dy := angle_difference(p.yaw0, p.yaw); p.yaw0 = p.yaw; p.turn = lerpf(p.turn, clampf(dy / maxf(dt, .004), -5, 5), minf(1, 9 * dt)); p.acc = lerpf(p.acc, clampf(p.speed - p.sv, -3.0, 3.0) if not still else 0.0, minf(1, 9 * dt)); p.bank = lerpf(p.bank, clampf(-dy / maxf(dt, .004) * p.sv * .012, -.24, .24), minf(1, 8 * dt))
		var sd_ := minf(dt, .03)
		if sd_ > .0005: var ac := clampf((p.sv - p.sv0) / maxf(dt, .004), -16, 16) if not still and rqless(p) else 0.0; p.sv0 = p.sv; p.lnv += ((ac * .017 - p.ln) * 95 - p.lnv * 11) * sd_; p.ln = clampf(p.ln + p.lnv * sd_, -.24, .24)
		p.puff = move_toward(p.puff, 1.0, dt * .12) if run > .6 else move_toward(p.puff, 0.0, dt * .10)
		var base := Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.x, p.y + p.hop, p.z)); var hm: String = p.hoop.get("m", "") if p.down <= 0 and p.stag <= 0 else ""
		# 쓰러진 동안은 관절 계산이 몸을 움직이고, 일어날 때는 웅크린 자세를 거쳐 선다
		var act := p.act if p.down <= 0 and p.stag <= 0 and (p.flee <= 0 or p.fright) and p.hands <= 0 and p.at <= 0 and p.rag == null and p.hello <= 0 else {}
		if (p.at > 0 or p.stag > 0 or p.dodge > 0) and p.down <= 0 and p.rag == null and p.ride.is_empty(): var bp := Brawl.pose(p); if bp: act = bp
		var dn := p.down > 0 and p.rise <= 0; var fallen := 0.0 if p.rag else p.fall; var up1 := 1 - p.rise; var rw := 0.0 if p.rag == null else smoothstep(0.0, .06, p.rag.age) if dn else 1 - smoothstep(0.0, .5, up1); var cr := 0.0 if p.rag == null or dn else 1 - smoothstep(.3, 1.0, up1)
		if act.has("T"): base = base * (act.T as Transform3D)
		if fallen > 0: base = base * Transform3D(Basis(Vector3.RIGHT, -1.5 * fallen), Vector3(0, .14 * fallen, 0))
		var vk := -1.0; var vo := 0.0
		if p.via: var va := Doors.at(p.via); vk = va[0]; vo = va[1]; base = _seat_at(p, vk)
		var rq: Dictionary = p.ride.q if p.ride else {}; if rq: base = p.ride.T
		else: base.basis = base.basis.scaled(Vector3.ONE * p.size)
		# 공격 동작: pull 뒤로 당김, ext 뻗음
		var pull := 0.0; var ext := 0.0; var mvn := p.atk if p.at > 0 else ""
		if p.at > 0:
			var q0 := 1 - p.at / p.ad; var hk: float = Fight.MOVES[p.atk].h / p.ad
			if q0 < hk * .62: pull = sin(q0 / (hk * .62) * PI / 2)
			elif q0 < hk: ext = (q0 - hk * .62) / (hk * .38); ext = ext * ext * (3 - 2 * ext); pull = 1 - ext
			else: ext = 1 - smoothstep(hk + .08, 1, q0)
		var kick := mvn in ["kick", "foe_kick"]; var swing := mvn in ["bat1", "bat2", "foe_bat"]; var left := mvn in ["jab", "foe_jab"]; var ready := p.stance > 0 and not dn and not still; var plant := ready or p.aim
		var long_ := Gunplay.LONG.has(p.weapon); var gun: bool = p.weapon == "pistol" or long_; var free := gun and not dn and rq.is_empty() and hm == "" and p.at <= 0 and not p.wave and p.hands <= 0 and p.call <= 0 and p.stag <= 0 and cr <= 0 and not p.air
		p.aw = move_toward(p.aw, 1.0 if p.aim and free else .75 if p.rel >= 0 and free else 0.0, dt * 6.5); var aw := smoothstep(0.0, 1.0, p.aw); var hold := maxf(aw, .999 if long_ and free else 0.0)
		if p.jolt.length_squared() + p.joltv.length_squared() > 1e-5: var jd := minf(dt, .03); p.joltv += (-p.jolt * 150 - p.joltv * 14) * jd; p.jolt = (p.jolt + p.joltv * jd).clamp(Vector3(-.75, -.8, -.5), Vector3(.75, .8, .5))
		var twist := 0.0
		if mvn == "cross": twist = .85 * ext - .4 * pull
		elif left: twist = -.5 * ext + .3 * pull
		elif swing: twist = lerpf(-.95, .95, ext) if ext > 0 or pull > 0 else 0.0
		elif long_ and hold > 0: twist = -.38
		elif aw > 0: twist = -.12 * aw
		elif ready: twist = -.25
		if act: twist += act.get("twist", 0.0)
		var c1 := cos(u * TAU); var c2 := cos(u * TAU * 2); var hurt := clampf(p.stag * 3, 0, 1); var crouch := .075 if ready and not p.aim else .13 if hm == "wide" else .07 if hm == "drib" else .035 * aw; var hop := absf(sin(t0 * 3.4)) * .018 if ready and mv < .3 else 0.0
		# 골반: 딛는 발 위로 실리고, 나가는 다리 쪽이 앞으로 돈다
		var idle := (1 - mv) * (0.0 if plant or still else 1.0); var sway := tanh(sin(t0 * .37) * 2.6) * idle; var s1 := sin(u * TAU)
		var hy := HIP - .003 - .009 * mv - (.032 + c2 * (.014 + .012 * ch[0] + p.gk.z)) * walk - (.045 - .045 * cos((u * 2 - .36) * TAU)) * jog - crouch + hop - absf(sway) * .007
		var hx := -s1 * (.026 if p.long else .018) * walk + sway * .035; var hz := .1 * ext * float(mvn != "" and not kick) - .05 * pull + p.jolt.x * .12 - (.06 * ext if kick else 0.0)
		if p.air or dn: hy = HIP; hx = 0; hz = 0
		var dk := smoothstep(0.0, 1.0, p.duck) if not dn and rq.is_empty() and p.fall <= 0 else 0.0; hy -= cr * .44 * HIP + dk * .54 * HIP; hz -= .1 * cr + .06 * dk
		if p.lame > 0 and not dn: var lp := maxf(0, s1) * mv; hy -= .075 * lp; hx += .045 * lp # 절뚝인다
		if not plant and rq.is_empty(): hy -= maxf(0, -p.ln) * .22; hz += p.ln * .12 # 멈출 때 무릎으로 받는다
		if act: hy -= act.get("drop", 0.0); hx += act.get("hx", 0.0); hz += act.get("hz", 0.0)
		var sat := p.sit > 0 and not dn and mv < .1; if sat: hy = p.sit + .1; hx = 0; hz = 0
		if vk >= 0: sat = true; hx = 0; hz = -.10 * sin(vk * PI); hy = lerpf(HIP, Cars.info[p.via.c.type].seat[1] / p.size + .03, smoothstep(.15, 1.0, vk))
		var pyaw := -c1 * (.1 * walk + .16 * jog) + twist * .45; var fdy := 0.0; if B.lod < 2 and mv < 1 and not sat: fdy = (angle_difference(p.yaw, p.ft[0][1] - .16) + angle_difference(p.yaw, p.ft[1][1] + .16)) * .5; pyaw += clampf(fdy, -.9, .9) * .55 * (1 - mv) # 엉덩이는 발을 따라 늦게 돈다
		var proll := s1 * .045 * walk * (1.7 if p.long else 1.0) + s1 * .03 * jog + sway * .075 + p.bank * .4
		var H := Transform3D(Basis(Vector3.UP, pyaw) * Basis(Vector3.BACK, proll) * Basis(Vector3.RIGHT, .1 * jog), Vector3(hx, hy, hz)); var breath := sin(t0 * 1.9) * .006 * (1 + 1.5 * jog) + sin(t0 * 4.4) * .011 * p.puff * (1 - run)
		var lean := .2 * jog + .035 * walk + (-.42 * ext if kick else .2 * ext - .08 * pull) + .85 * cr + .40 * dk + .07 * aw + (sin(vk * PI) * .75 - vk * .16 if vk >= 0 else 0.0) + (.16 if p.guard else .1 if ready and not p.aim else 0.0) + .03 * c2 * walk + p.ln + p.puff * (1 - mv) * .07 * (0.0 if plant else 1.0) + (ch[2] * .07 + (.13 if p.old else 0.0) + p.gk.w) * (0.0 if plant or p.kind == "player" else 1.0) # 떠날 때 앞으로, 멈출 때 뒤로 기운다
		if act: lean += act.get("lean", 0.0); proll += act.get("roll", 0.0); H.basis = Basis(Vector3.UP, pyaw + act.get("hip", 0.0)) * Basis(Vector3.BACK, proll) * Basis(Vector3.RIGHT, .1 * jog + act.get("tilt", 0.0))
		var t2 := Transform3D(Basis(Vector3.UP, c1 * (.13 * walk + .24 * jog) + twist + clampf(fdy, -.9, .9) * .15 * (1 - mv)) * Basis(Vector3.BACK, -s1 * .03 * walk + p.bank * .8 - sway * .05 - act.get("roll", 0.0) * .7) * Basis(Vector3.RIGHT, lean), H * R.waist)
		if p.jolt.length_squared() > 1e-6: t2.basis = Basis(Vector3.UP, p.jolt.y) * Basis(Vector3.BACK, p.jolt.z) * Basis(Vector3.RIGHT, p.jolt.x) * t2.basis
		var wq := H.basis.get_rotation_quaternion().slerp(t2.basis.get_rotation_quaternion(), .5); var wt := Transform3D(Basis(wq), t2.origin); t2.origin = wt * R.chest + Vector3(0, breath * (1 - mv), 0)
		if rq: var P0 := Figure.seat_pose(rq, R); H = P0[0]; t2 = P0[1]; wt = P0[2]; if p.aim and p.weapon == "pistol": t2.basis = Basis(Vector3.UP, clampf(angle_difference(base.basis.get_euler().y, p.ay), -1.6, 1.6) * .45) * t2.basis
		if rq and rq.has("up"): H.origin.y = rq.foot[1] + HIP - .02; t2.origin = H * R.waist; wt.origin = t2.origin; t2.origin = wt * R.chest
		var rp := {}
		if rw > 0:
			rp = p.rag.pose(base); H = Transform3D(_mix(H.basis, rp.H.basis, rw), H.origin.lerp(rp.H.origin, rw)); t2 = Transform3D(_mix(t2.basis, rp.C.basis, rw), t2.origin.lerp(rp.C.origin, rw)); wt = Transform3D(_mix(H.basis, t2.basis, .5), H * R.waist)
		if p.duty or act: p.hand[2] = base * t2
		# 가까울수록 고운 그물을 쓴다
		var dist: float = eye.distance_to(base.origin) * (game.cam.fov / 65.0 if game.cam else 1.0); var lod := 0 if dist < (6.5 if B.lod == 0 else 5.5) else 1 if dist < (21.0 if B.lod == 1 else 19.0) else 2
		lod = 0 if p.kind == "player" and dist < 12 else maxi(lod, Figure.least)
		var dim: bool = dist > (52.0 if B.dim else 56.0) # 아주 먼 사람은 발밑 얼룩만
		if B.lod != lod or B.names != p.outfit or B.dim != dim:
			B.lod = lod; B.names = p.outfit; B.dim = dim
			for k in 4:
				var mi: MeshInstance3D = B.mis[k]; mi.visible = p.outfit[k] != ""
				if mi.visible: mi.mesh = Figure.mesh(p.outfit[k], lod); if k < 3: RenderingServer.instance_attach_skeleton(mi.get_instance(), B.sk)
				var ms: MeshInstance3D = B.shs[k]; ms.visible = mi.visible and not dim
				if ms.visible: ms.mesh = Figure.mesh(p.outfit[k], mini(lod + 1, 2)); if k < 3: RenderingServer.instance_attach_skeleton(ms.get_instance(), B.sk)
		var mine0: bool = p.kind == "player" and (not rq.is_empty() or vk >= 0 and p.hidden) and game.opt.cabin # 타고 앞을 볼 때는 내 머리를 그리지 않는다
		if p.kind == "player": B.mis[0].visible = not mine0; B.mis[3].visible = p.outfit[3] != "" and not mine0
		for k in 3: B.mis[k].transform = base; B.shs[k].transform = base
		for e in [["top", p.top], ["legs", p.skirt if p.cut.w > 0 and p.long else p.legs], ["shoes", p.shoes], ["inner", p.inner], ["hairc", p.hair if p.gv <= 0 else Grime.hair(p)], ["body", Vector4(Figure.info.faces[(p.outfit[0] as String).substr(5)].skin, p.cut.x, p.cut.y, ceilf(p.soak * 12) / 12)], ["look", Vector4(0.0 if p.long else p.beard, p.iris, 0.0 if p.old else 1.0 if p.outfit[3] == "" else .75, 0)]]:
			if B.get(e[0]) != e[1]: B[e[0]] = e[1]; for k in 4: B.mis[k].set_instance_shader_parameter(e[0], e[1]); if e[0] == "body": B.shs[k].set_instance_shader_parameter(e[0], e[1])
		if B.get("gp") != p or B.get("gv") != p.gv: # 흙, 먼지, 그을음, 피
			if p.gv > 0 or B.get("gv", 0) > 0:
				for k in 3: for e in [["soil", p.soil], ["stain", p.stain], ["gash", p.gash], ["gash2", p.gash2], ["blot", p.blot]]: B.mis[k].set_instance_shader_parameter(e[0], e[1])
			B.gp = p; B.gv = p.gv
		var bone := func(i: int, t: Transform3D) -> void: if not rest_on: RenderingServer.skeleton_bone_set_transform(B.sk, i, t * R.inv[i])
		bone.call(0, H); bone.call(1, t2); bone.call(13, wt)
		# 머리: 앞을 보되 가까운 사람을 쳐다본다
		var near := eye.distance_squared_to(base.origin) < 600; var want := Vector2(sin(t0 * .43) * .3 * idle, sin(t0 * .31) * .06)
		if near and p.kind != "player" and not dn:
			var to := Vector2(game.px - p.x, game.pz - p.z); var l := to.length(); var ay := angle_difference(p.yaw, atan2(to.x, to.y))
			if l < (9.0 if p.hello > 0 or p.say_t > 0 or p.stance > 0 or p.hands > 0 or p.kind != "ped" else 3.6) and absf(ay) < 1.9 and l > .2: want = Vector2(clampf(ay, -1.05, 1.05), .1 * p.hands)
		want.x += clampf(p.turn * .13, -.55, .55) # 고개가 먼저 돈다
		if p.mate and not dn: # 이야기하는 상대의 얼굴을 본다
			if p.mate.gone or p.mate.down > 0: p.mate = null
			else: var tm2 := Vector3(p.mate.x - p.x, (p.mate.y + 1.6 * p.mate.size) - (p.y + 1.6 * p.size), p.mate.z - p.z); want = Vector2(clampf(angle_difference(p.yaw, atan2(tm2.x, tm2.z)), -1.1, 1.1), clampf(atan2(tm2.y, Vector2(tm2.x, tm2.z).length()), -.4, .4) - p.nod); if p.duty.is_empty() and p.stop <= 0 and p.hands <= 0: p.mate = null
		if p.say_t > 0: want += Vector2(sin(t0 * 2.3) * .07, sin(t0 * 3.7) * .06)
		if p.gk.w > .085 and p.flee <= 0 and p.mate == null and p.say_t <= 0: want.y -= .20 # 풀 죽은 사람은 땅을 보고 걷는다
		if p.pose == 4: want = want.lerp(Vector2(.08, -.52), p.pw)
		if ready: want = Vector2.ZERO
		if act.has("look"): want = act.look
		p.hd = p.hd.lerp(want, minf(1, (5 + absf(p.turn) * 2) * dt)); var hw := t2 * R.neck; var recoil := clampf(-p.joltv.x * .035 - p.jolt.x * .35, -.6, .6) - .3 * cr
		var hd := Transform3D(Basis(Vector3.UP, p.hd.x + p.bank * -.5 - p.joltv.y * .03) * Basis(Vector3.BACK, -sway * .04 + (sin(t0 * 1.3) * .06 if p.say_t > 0 else 0.0)) * Basis(Vector3.RIGHT, -p.hd.y + recoil + .05 * jog + (.12 if ready else 0.0)), hw)
		if rq: hd = Transform3D(Basis(Vector3.UP, p.hd.x * .5) * Basis(Vector3.RIGHT, .04), hw)
		if rw > 0: hd.basis = _mix(hd.basis, rp.head, rw)
		elif dn: hd.basis = t2.basis.orthonormalized() * Basis(Vector3.UP, .35 * fallen)
		var nk := Transform3D(Basis(t2.basis.get_rotation_quaternion().slerp(hd.basis.get_rotation_quaternion(), .5)), hw); hd.origin = nk * R.head; bone.call(14, nk); bone.call(2, hd)
		if near or B.get("who") != p:
			B.who = p; p.blink -= dt; if p.blink < -.16: p.blink = randf_range(1.6, 5.0); p.gaze = Vector2(randf_range(-.8, .8), randf_range(-.4, .3)) if randf() < .6 else Vector2.ZERO
			var m := _mood(p, tm); var mk := 1 - exp(-(24.0 if p.say_t > 0 else 11.0) * dt); p.mood = p.mood.lerp(m[0], mk); p.mood2 = p.mood2.lerp(m[1], mk); var md := p.mood; if p.blink < 0: md.x = maxf(md.x, sin(-p.blink / .16 * PI))
			var g2 := (want - p.hd) * 2.0 + p.gaze * idle * (.3 if p.mate else 1.0); var qh := hd.basis.get_rotation_quaternion()
			B.mis[0].set_instance_shader_parameter("mood", md); B.mis[0].set_instance_shader_parameter("mood2", p.mood2); B.mis[0].set_instance_shader_parameter("headq", Vector4(qh.x, qh.y, qh.z, qh.w))
			B.g2 = Vector2(clampf(g2.x, -1, 1), clampf(g2.y, -1, 1))
		var g3: Vector2 = B.get("g2", Vector2.ZERO); for q in 2: bone.call(25 + q, hd * Transform3D(Basis(Vector3.UP, g3.x * .42) * Basis(Vector3.RIGHT, -g3.y * .3), R.eye[q]))
		var bh := base * hd * Transform3D(Basis(), R.hat); var bt := base * t2 * Transform3D(Basis(), R.gear); B.mis[3].transform = base * hd; B.shs[3].transform = base * hd
		if lod == 0 and p.long and not mine0 and not dn: # 긴 머리는 움직임을 늦게 따라온다
			var go: Vector3 = Vector3(-clampf(p.turn, -4, 4) * .035 - s1 * .035 * walk, c2 * .02 * walk + c2 * .05 * jog, -p.sv * .011 - p.acc * .03); p.hv += ((go - p.hs) * 85 - p.hv * 8) * minf(dt, .03); p.hs = (p.hs + p.hv * minf(dt, .03)).limit_length(.11); B.mis[3].set_instance_shader_parameter("sway", Vector4(p.hs.x, p.hs.y, p.hs.z, 0))
		if lod == 0 and rw <= 0 and vk < 0 and not rq: # 옷자락은 걸음과 바람을 한 박자 늦게 따라온다
			var gust := sin(t0 * 1.7 + p.x * .3) * sin(t0 * .61); var go := Vector3(-clampf(p.turn, -4, 4) * .012 - s1 * .022 * walk + gust * .012, -c2 * .010 * walk - c2 * .022 * jog, -clampf(p.sv, 0, 7) * .0125 - p.acc * .02 + gust * .008 - c1 * .012 * walk); var cd := minf(dt, .03)
			p.cv += ((go - p.cs) * 120 - p.cv * 9) * cd; p.cs = (p.cs + p.cv * cd).limit_length(.10); var sw := Vector4(p.cs.x, p.cs.y, p.cs.z, 1.0 if p.cut.w > 0 and p.long else 0.0)
			for k in [1, 2]: B.mis[k].set_instance_shader_parameter("mood", sw)
		if p.kit: _put("kit", bt, p.kitc)
		B.bt = Transform3D(Basis.from_scale(Vector3(1.15, 1, 1.15)), Vector3(base.origin.x, floor_of(p) + .035 if not rq and not p.mo else -60.0, base.origin.z)); _blob.set_instance_transform(n, B.bt)
		if p.cap and not rq: _put("cap", bh, Color("#1d2f4d"))
		if mine0: pass
		elif rq and rq.has("wheels"): _put("helm", bh, Color("#1c1f25") if p.top.get_luminance() > .12 else Color("#c9ccd0"))
		elif p.hat != "": _put(p.hat, bh, p.hatc)
		if p.shades and not mine0: _put("shades", bh)
		elif p.specs and not mine0 and not rq: _put("specs", bh, Color("#1b1a1c"))
		_stand(p, dt, tm, mv < .1 and not (plant or act or sat or still or rq or p.air or p.down > 0 or hold > 0 or p.hands > 0 or p.flee > 0 or p.wave or p.umb or p.rod or hm != "" or p.carry != "" or p.bag == 2 or p.call > 0 or p.hello > 0 or p.say_t > 0 or p.weapon != "fist" or p.kind == "cop"))
		var gone := Vector2(p.x - p.from.x, p.z - p.from.z) if p.from != Vector3.INF else Vector2(9, 9); p.from = Vector3(p.x, p.y, p.z); var plants: bool = B.lod < 2 and not rq and not sat and not act.has("feet"); var bi := base.affine_inverse()
		if p.speed < .05 and (not still or cr > 0) and gone.length() < 2: p.ft[0][0] += gone; p.ft[1][0] += gone # 움직이는 바닥(지하철) 위에서는 발도 같이 간다
		var gt := Transform3D(); var keep := lod < 2 and not dn; if keep: p.jt.resize(13); p.jt_t = _tick; p.jt[Ragdoll.HD] = base * hd * Vector3(0, .12, .01)
		for q in 2:
			var sd := 1.0 if q else -1.0; var g := gait(u + (.0 if q else .5), run, stride(p.sv) * p.gk.x / p.size); var hip := H * R.legat[q]
			# 가만히 섰을 때, 싸울 때의 발자리
			var rest := Vector3(sd * (.1 + .012 * sway * sd), 0, -.02 + sd * .025); var ry := sd * .16
			if vk >= 0: var kq := smoothstep(.0, .75, vk) if sd != p.via.side else smoothstep(.3, 1.0, vk); rest = Vector3(sd * lerpf(.10, .15, vk), lerpf(0, .24, kq) + sin(kq * PI) * .1, lerpf(sd * .04, .62, kq)); ry = sd * .1
			elif sat: rest = Vector3(sd * .11, maxf(0, p.sit - .5), .4); ry = sd * .1
			if plant: rest = Vector3(sd * .13, 0, .19 if q == 0 else -.2); ry = .1 if q == 0 else .65
			if cr > 0: rest.x = sd * lerpf(rest.x * sd, .17, cr); rest.z += (.12 if q else -.16) * cr
			if act.has("feet"): rest = act.feet[q]; ry = act.get("toe", sd * .16)
			if dk > 0: rest.x = sd * lerpf(rest.x * sd, .16, dk); rest.z = lerpf(rest.z, .26 if q == 0 else -.30, dk)
			if mvn in ["cross", "bat1", "bat2", "foe_bat"] and q == 1: rest.y = .05 * ext; ry = lerpf(.65, .0, ext)
			var fo2: Array = p.ft[q]
			if plants and mv < 1 and not p.air and not dn: # 선 발은 땅에 붙어 있다가, 몸이 돌거나 밀리면 한 발씩 옮겨 딛는다
				var w3 := base * rest; var to2 := Vector2(w3.x, w3.z); var ty := p.yaw + ry; var off := to2.distance_to(fo2[0]); var od := absf(angle_difference(fo2[1], ty))
				if off > .9: fo2[0] = to2; fo2[1] = ty; fo2[2] = -1.0
				elif fo2[2] < 0 and (off > .07 or od > .42) and (p.ft[1 - q][2] < 0 or p.ft[1 - q][2] > .75) and (q == 1 or p.ft[1][2] >= 0 or off + od * .2 >= to2.distance_to(p.ft[1][0]) * .5): fo2[2] = 0.0; fo2[3] = fo2[0]; fo2[4] = fo2[1]
				if fo2[2] >= 0:
					fo2[2] += dt / (.2 if still or ready else .3); var ft2: float = clampf(fo2[2], 0, 1); var es := ft2 * ft2 * (3 - 2 * ft2); fo2[0] = (fo2[3] as Vector2).lerp(to2, es); fo2[1] = lerp_angle(fo2[4], ty, es); rest.y += sin(ft2 * PI) * .055; if ft2 >= 1: fo2[2] = -1.0
				var l3 := bi * Vector3(fo2[0].x, base.origin.y, fo2[0].y); rest.x = l3.x; rest.z = l3.z; ry = clampf(angle_difference(p.yaw, fo2[1]), -1.3, 1.3)
			var at := Vector3(lerpf(rest.x, sd * lerpf(.07, .045, run), mv), ank + lerpf(rest.y, g.y, mv), lerpf(rest.z, g.x, mv)); var fp := lerpf(rest.y * 7, g.z, mv); ry = lerpf(ry, sd * .08, mv)
			if plants and mv > .6 or p.air: var w4 := base * at; fo2[0] = Vector2(w4.x, w4.z); fo2[1] = p.yaw + ry; fo2[2] = -1.0
			var th: Transform3D; var sh: Transform3D; var ft: Transform3D
			var fk := dn or p.air or (kick and q == 1)
			if fk:
				var a := -.12 if q else -.32; var kn := .25 if q else .55; var out0 := sd * .12 * fallen
				if p.air and not dn: a = -.95 if q else .15; kn = 1.35 if q else .75
				if kick and q == 1: a = lerpf(-1.25 * pull, -1.62, ext); kn = 1.9 * pull * (1 - ext) + .08
				th = Transform3D(H.basis * Basis(Vector3.BACK, out0) * Basis(Vector3.RIGHT, a), hip); sh = th * Transform3D(Basis(Vector3.RIGHT, kn), Vector3(0, -R.l1[q], 0)); ft = sh * Transform3D(Basis(Vector3.RIGHT, -.35 if kick and q == 1 else .3), Vector3(0, -R.l2[q], 0))
			else:
				var ik := leg(hip, at, Basis(Vector3.UP, pyaw * .5 + ry * .5), R.l1[q], R.l2[q]); th = ik[0]; sh = ik[1]; ft = Transform3D(Basis(Vector3.UP, ry) * Basis(Vector3.RIGHT, fp), sh * Vector3(0, -R.l2[q], 0))
			if rq: var f9: Vector3 = rq.feet[q] + Vector3(0, ank, 0) if rq.has("feet") else Vector3(sd * rq.foot[0], rq.foot[1] + ank, rq.foot[2]); var ik := leg(hip, f9, Basis(Vector3.UP, sd * (.55 if rq.has("horse") else .3 if not rq.has("up") else .1)), R.l1[q], R.l2[q]); th = ik[0]; sh = ik[1]; fp = 0; ft = Transform3D(Basis(Vector3.UP, sd * .1), sh * Vector3(0, -R.l2[q], 0))
			if rw > 0:
				th = Transform3D(_mix(th.basis, rp.th[q], rw), hip); sh = Transform3D(_mix(sh.basis, rp.sh[q], rw), th * Vector3(0, -R.l1[q], 0)); var fb: Basis = rp.sh[q] * Basis(Vector3.RIGHT, .45); var toe: Vector3 = (base.basis * fb).z; if toe.y < -.25: fb = fb * Basis(Vector3.RIGHT, clampf((toe.y + .25) * 1.1, -.7, 0))
				ft = Transform3D(_mix(ft.basis, fb, rw), sh * Vector3(0, -R.l2[q], 0))
			bone.call(3 + q * 2, th); bone.call(4 + q * 2, sh); bone.call(11 + q, ft); bone.call(23 + q, ft * Transform3D(Basis(Vector3.RIGHT, -clampf(fp, 0, .7) if not fk else 0.0), R.toe[q]))
			# 팔: 반대쪽 다리와 함께 흔들리고, 앞으로 올 때 팔꿈치가 더 굽는다
			var fw := c1 * -sd; var fl := cos(u * TAU - .55) * -sd; var aa := -fw * (.36 * walk * (.6 + .75 * ch[1]) * maxf(.1, p.gk.y) + .8 * jog) + .06 * walk + .12 * jog - .03 * sway; var el := -.16 - .2 * idle - (.1 + .26 * maxf(0, fl)) * walk - (1.35 + .3 * fl) * jog; var out := sd * (.13 - .06 * jog + 1.1 * fallen) + sway * .02; var tw := -sd * .25 * jog
			if not plant: aa += p.ln * (1.5 if p.ln < 0 else .7) + p.puff * .05 * sin(t0 * 4.4) * (1 - mv); out += sd * absf(p.ln) * .55; el -= absf(p.ln) * .8
			if sat: aa = -.62; el = -.75; out = -sd * .02
			if ready: aa = -.95 + sin(t0 * 4) * .04 if q == 0 else -.7 + sin(t0 * 4 + 1) * .04; el = -1.9 if q == 0 else -2.15; out = -sd * .1; tw = -sd * .2
			if cr > 0: aa = lerpf(aa, -1.0, cr); el = lerpf(el, -.55, cr); out = lerpf(out, sd * .1, cr)
			if dk > 0 and p.at <= 0: aa = lerpf(aa, -.72 if q == 0 else -.58, dk); el = lerpf(el, -1.95 if q == 0 else -1.75, dk); out = lerpf(out, -sd * .16, dk) # 총을 가슴 앞에 모아 쥔다
			if p.guard: aa = -1.3; el = -2.1; out = -sd * .28
			if swing: aa = lerpf(-1.9, -1.15, ext) if q == 0 else lerpf(-1.6, -1.2, ext); el = lerpf(-1.5, -.15, ext); out = -sd * .35
			elif (mvn == "cross" and q == 1) or (left and q == 0): aa = lerpf(-.8 + pull * .75, -1.58, ext); el = lerpf(-2.0, -.04, ext); out = -sd * lerpf(.0, .16, ext)
			if hm == "wide": aa = -.75 + sin(t0 * 5 + q) * .1; el = -.8; out = sd * .95
			if p.stag > 0: var guard1: bool = p.jolt.y * sd > -.02; aa = lerpf(.1, -1.0 if guard1 else .45, hurt); el = lerpf(-.7, -1.95 if guard1 else -.5, hurt); out = sd * (.2 + (.05 if guard1 else .55) * hurt) # 한 손은 맞은 곳을 감싸고, 한 손은 중심을 잡는다
			if p.air and not dn: aa = -.5; el = -.7; out = sd * .7
			if p.wave and q == 0: aa = -2.7; el = -.3 + sin(tm * 8) * .4
			if p.umb and q == 0 and not dn: aa = -.55; el = -1.75; out = 0.0; _put("umb", bt * Transform3D(Basis(Vector3.RIGHT, -lean + .08), Vector3(-.17, .22, .3)), p.umbc)
			if p.rod and not dn: aa = -.5 if q == 0 else -.62; el = -1.0 if q == 0 else -.85; out = -sd * (.18 if q == 0 else .4)
			if p.hands > 0 and not dn: aa = -2.6; el = -.75; out = -sd * .28
			elif p.call > 0 and p.flee <= 0 and q == 0 and p.down <= 0: aa = -1.05; el = -2.25; out = -.25
			elif p.hello > 0 and q == 0: aa = -2.45; el = -.6 + sin(tm * 9) * .35; out = .42
			elif p.say_t > 0 and mv < .3 and not plant and p.stag <= 0 and p.down <= 0 and p.kind != "cop": aa = -.35 - .22 * maxf(0, sin(t0 * 2.1 + q * 1.7)); el = -1.05 - .4 * sin(t0 * 2.9 + q * 2.2); out = sd * .1; tw = sd * .3 # 말할 때 손짓
			if p.kind == "cop" and p.sv < 1 and p.down <= 0 and p.stag <= 0 and not p.aim and not ready and dk <= 0: aa = .22 if q == 0 else -1.32; el = -.95 if q == 0 else -.25; out = sd * (.3 if q == 0 else .02) # 한 손은 허리띠, 한 손은 멈추라는 손짓
			var ab := t2.basis * Basis(Vector3.BACK, out) * Basis(Vector3.RIGHT, aa) * Basis(Vector3.UP, tw); var high := smoothstep(-.1, 1.0, -(t2.basis.y.dot(ab.y))) # 팔을 들면 어깨도 따라 올라간다
			var cv := t2 * Transform3D(Basis(Vector3.BACK, sd * .38 * high), R.clav[q]); var ar := Transform3D(ab, cv * R.arm[q]); var fo := ar * Transform3D(Basis(Vector3.RIGHT, el), Vector3(0, -R.up[q], 0))
			if lod < 2 and rq.is_empty() and hm == "" and rw <= 0: # 팔은 새 자세로 부드럽게 옮겨 간다. 치는 동안은 그대로 따른다
				var iq := t2.basis.get_rotation_quaternion().inverse(); var a1 := iq * ar.basis.get_rotation_quaternion(); var a2 := iq * fo.basis.get_rotation_quaternion(); var rt := 1.0 if p.at > 0 or not p.aq.has(q) or p.aqt != _tick - 1 and q == 0 else 1 - exp(-20.0 * dt)
				if rt < 1: a1 = (p.aq[q][0] as Quaternion).slerp(a1, rt); a2 = (p.aq[q][1] as Quaternion).slerp(a2, rt); var bq := t2.basis.get_rotation_quaternion(); ar.basis = Basis(bq * a1); fo = Transform3D(Basis(bq * a2), ar * Vector3(0, -R.up[q], 0))
				p.aq[q] = [a1, a2]; if q == 1: p.aqt = _tick
			var ear := q == 0 and (p.call > 0 or act.has("ear")) and p.flee <= 0 and p.hands <= 0 and not dn # 전화를 귀에 댄다
			if ear: var re := Figure.reach(cv * R.arm[q], hd * Vector3(R.eye[0].x - .096, R.eye[0].y - .125, R.eye[0].z - .028), t2.basis * Vector3(-.38, -1, .30), R.up[q], R.fore[q]); ar = re[0]; fo = re[1]
			elif hm in ["two", "up"] or hm == "drib" and q == 0: # 공을 쥔 손
				var bl := (Vector3(p.hoop.at) - base.origin) * base.basis.orthonormalized() / p.size; var hg := bl + (Vector3(sd * .115, -.02, -.04) if hm == "two" else Vector3(-.02, -.10, -.09) if hm == "up" and q == 0 else Vector3(.115, -.02, -.02) if hm == "up" else Vector3(0, .13, -.03))
				if hm == "drib": hg.y = clampf(hg.y, R.hip - .06, R.hip + .22)
				if hm == "up" and q == 1 and p.hoop.get("off", false): hg += Vector3(.12, -.3, .02)
				var rr := Figure.reach(cv * R.arm[q], hg, t2.basis * (Vector3(sd * .7, -.8, -.4) if hm != "up" else Vector3(sd * .5, -.3, .8)), R.up[q], R.fore[q]); ar = rr[0]; fo = rr[1]
			elif p.pw > .01 and not (p.pose == 3 and q != int(ch[1] * 1.99)) and not (p.pose == 4 and q == 1): # 서 있을 때 손 두는 자리
				var s0 := R.clav[q] + R.arm[q]; var hp: Vector3 = [Vector3.ZERO, Vector3(sd * .185, -.475, .055), Vector3(-sd * .105, -.225 - q * .045, .165 + q * .04), Vector3(sd * .185, -.375, .03), Vector3(-.075, -.2 + sin(t0 * .9) * .006, .27), Vector3(sd * .045, -.46, .15)][p.pose]; var po: Vector3 = [Vector3.ZERO, Vector3(sd * .8, 0, -.7), Vector3(sd * .7, -.8, -.1), Vector3(sd, .1, -.45), Vector3(-.6, -.9, -.2), Vector3(sd * .9, -.1, -.5)][p.pose]
				if p.long and p.pose == 2: hp.y -= .03; hp.z += .02
				var rr := Figure.reach(Vector3(cv * R.arm[q]), t2 * Vector3(hp.x, s0.y + hp.y, s0.z + hp.z), t2.basis * po, R.up[q], R.fore[q]); ar.basis = Basis(ar.basis.get_rotation_quaternion().slerp(rr[0].basis.get_rotation_quaternion(), p.pw)); fo = Transform3D(Basis(fo.basis.get_rotation_quaternion().slerp(rr[1].basis.get_rotation_quaternion(), p.pw)), ar * Vector3(0, -R.up[q], 0))
			if hold > 0:
				if q == 0: gt = _gun(p, t2, cv * R.arm[0], aw, long_)
				var g0: Vector3 = gt * (Vector3(0, -.40, -.035) if long_ else Vector3(0, -.345, -.03)); var g1: Vector3 = gt * ((Gunplay.LONG[p.weapon][0] as Vector3) + Vector3(0, .1 * p.pump + (.19 if p.weapon != "smg" else .02) * (1 - aw), -.02) if long_ else Vector3(.03, -.35, -.06)); var hg := g0 if q == 0 else g1
				if q == 1 and p.rel >= 0: # 탄창을 갈거나 한 발씩 밀어 넣는다
					var belt := t2 * Vector3(.17, R.clav[1].y + R.arm[1].y - .5, .08); var slot := gt * (Vector3(0, -.5, -.05) if p.weapon == "shotgun" else Vector3(0, -.57, -.14) if p.weapon == "smg" else Vector3(0, -.48, -.06) if long_ else Vector3(0, -.35, -.12)); var u1 := fmod(p.rel * 3, 1.0) if p.weapon == "shotgun" else p.rel
					hg = hg.lerp(belt, smoothstep(.05, .4, u1)) if u1 < .45 else belt.lerp(slot, smoothstep(.45, .75, u1)) if u1 < .8 else slot.lerp(hg, smoothstep(.8, 1.0, u1))
				var wh := hold if q == 0 or long_ or aw > 0 else 0.0; hg -= (hg - cv * R.arm[q]).normalized() * .055 # 손목은 손바닥보다 뒤에 있다
				var rr := Figure.reach(cv * R.arm[q], hg, t2.basis * Vector3(sd * (.55 if long_ else .75), -1, -.1), R.up[q], R.fore[q]); ar.basis = _mix(ar.basis, rr[0].basis, wh); fo = Transform3D(_mix(fo.basis, rr[1].basis, wh), ar * Vector3(0, -R.up[q], 0))
			if rq: # 손은 핸들에 붙어 있고 핸들과 같이 돈다
				var hg: Vector3 = Vector3(sd * rq.hand[0] + rq.get("hx", 0.0), rq.hand[1], rq.hand[2]) if not rq.has("hands") else rq.hands[q]; if rq.has("tilt"): hg = base.affine_inverse() * (p.ride.F as Transform3D) * hg
				cv = t2 * Transform3D(Basis(Vector3.BACK, sd * .04), R.clav[q]); var rr := Figure.reach(cv * R.arm[q], hg, Vector3(sd * (.9 if rq.has("wheels") else .5), -.7, -.25), R.up[q], R.fore[q]); ar = rr[0]; fo = rr[1]
			var shot_ := rq and p.aim and p.weapon == "pistol" and vk < 0; var ra := angle_difference(base.basis.get_euler().y, p.ay) if shot_ else 0.0
			if shot_ and q == (1 if ra > .9 else 0): # 탄 채로 한 손을 뻗어 겨눈다. 왼쪽 뒤는 왼손으로
				var ku := p.kick * p.kick; var dv := Vector3(sin(ra), .10 * ku, cos(ra)); var s9 := cv * R.arm[q]; var gb := Basis(Vector3.UP, ra) * Basis(Vector3.RIGHT, -.24 * ku) * Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)); var gp := s9 + dv.normalized() * (.55 - .06 * ku) + Vector3(0, .04, 0)
				var rr := Figure.reach(s9, gp - dv.normalized() * .055, Vector3(sd * .6, -1, -.1), R.up[q], R.fore[q]); ar = rr[0]; fo = rr[1]; _put("pistol", base * Transform3D(gb, gp - gb * Vector3(0, -.345, -.03))); p.grip = base * Transform3D(gb, gp)
			if act.has("r" if q == 0 else "l") and rw <= 0: # 거리에서 일하고 연주하고 춤추는 손
				var hg: Vector3 = act["r" if q == 0 else "l"]; var rr := Figure.reach(cv * R.arm[q], hg, t2.basis * (act.get("pr" if q == 0 else "pl", Vector3(sd * .7, -.8, -.4)) as Vector3), R.up[q], R.fore[q]); var aw2: float = act.get("w", 1.0); ar.basis = _mix(ar.basis, rr[0].basis, aw2); fo = Transform3D(_mix(fo.basis, rr[1].basis, aw2), ar * Vector3(0, -R.up[q], 0))
			if vk >= 0: # 바깥 손은 문을 잡고, 앉으면 두 손이 핸들로 간다
				var C := base.affine_inverse() * Transform3D(Basis(Vector3.UP, p.via.c.yaw), Vector3(p.via.c.x, p.via.c.y, p.via.c.z)); var sw: Array = Cars.info[p.via.c.type].sw; var wg := smoothstep(.75, 1.0, vk); var wd := smoothstep(.0, .5, vo) * (1 - wg) * (1.0 if sd == p.via.side or vk < .25 and sd != p.via.side and vo < .99 and not p.via.out else 0.0); var ww := maxf(wg, wd)
				if ww > .01: var hg := (C * Doors.grip(p.via.c.type, p.via.side, vo)).lerp(C * Vector3(sw[0] + sd * .17, sw[1] + .04, sw[2] - .05), wg); var rr := Figure.reach(cv * R.arm[q], hg, t2.basis * Vector3(sd * .7, -.8, -.2), R.up[q], R.fore[q]); ar.basis = _mix(ar.basis, rr[0].basis, ww); fo = Transform3D(_mix(fo.basis, rr[1].basis, ww), ar * Vector3(0, -R.up[q], 0))
			if rw > 0: ar.basis = _mix(ar.basis, rp.ar[q], rw); fo = Transform3D(_mix(fo.basis, rp.fo[q], rw), ar * Vector3(0, -R.up[q], 0))
			var hn := fo * Transform3D(Basis(Vector3.BACK, sd * -.06) * Basis(Vector3.RIGHT, (.16 * fl * walk - .06) * (1 - p.pw)), Vector3(0, -R.fore[q], 0)); var carry := q == 1 and p.carry != "" or p.bag == 2 and q == 1 or q == 0 and (p.weapon != "fist" or p.umb or p.rod)
			var wq9 = act.get("hq" if q == 0 else "hl"); if ear: wq9 = hd.basis.orthonormalized() * Habits.hb(Vector3(.10, .92, -.34), Vector3(1, .05, .12))
			if wq9 != null and rw <= 0: # 손목만 꺾지 않고 아래팔도 함께 돌린다
				var ww9: float = act.get("w", 1.0) if act else 1.0; var z9: Vector3 = (fo.basis.orthonormalized().inverse() * (wq9 as Basis)).z; hn.basis = _mix(hn.basis, wq9, ww9 * .96)
				if Vector2(z9.x, z9.z).length() > .3: fo.basis = fo.basis * Basis(Vector3.UP, clampf(atan2(z9.x, z9.z), -1.9, 1.9) * .6 * ww9)
			var fist := .3 if hm != "" or dn else 1.0 if rq or ready or mvn != "" or p.guard or carry or p.aim else maxf(.75 * jog, .9 if p.feel == "angry" else 0.0); if p.hands > 0 or p.wave or (p.hello > 0 and q == 0): fist = -.2
			if long_ and hold > 0: fist = 1.0
			if act: fist = act.get("fist", .6); if act.has("fl") and q == 1: fist = act.fl
			var c0 := lerpf(.45, 1.35, fist) if fist >= 0 else .05; var c3 := lerpf(.55, 1.6, fist) if fist >= 0 else .08; var f1 := hn * Transform3D(Basis(R.kax[q], sd * c0), R.k1[q])
			if act or p.duty: p.hand[q] = base * hn
			bone.call(15 + q, cv); bone.call(17 + q, hn); bone.call(19 + q, f1); bone.call(21 + q, f1 * Transform3D(Basis(R.kax[q], sd * c3), R.k2[q]))
			bone.call(7 + q * 2, ar); bone.call(8 + q * 2, fo); if keep: p.jt[Ragdoll.HL + q] = base * hip; p.jt[Ragdoll.SL + q] = base * ar.origin; p.jt[Ragdoll.EL + q] = base * fo.origin; p.jt[Ragdoll.WL + q] = base * hn.origin; p.jt[Ragdoll.KL + q] = base * sh.origin; p.jt[Ragdoll.AL + q] = base * ft.origin
			fo = fo * Transform3D(Basis(), Vector3(0, .27 - R.fore[q], 0)); if p.rod and q == 0: p.grip = base * fo * Transform3D(Basis(), Vector3(0, -.27, 0))
			if q == 1 and p.sv < 3 or p.bag == 2 and q == 1: # 손에 든 가방은 똑바로 늘어진다
				var cw := "tote" if p.bag == 2 else p.carry
				if cw != "" and p.down <= 0 and p.stag <= 0 and p.hands <= 0 and not sat and p.kind in ["ped", "thief"]: _put(cw, Transform3D(base.basis * Basis(Vector3.RIGHT, c1 * .22 * mv), base * fo * Vector3(0, -.32, 0)), p.carryc if p.bag != 2 else Color("#b8322c"))
			if q == 0 and (p.pose == 4 and p.pw > .4 or act.has("tel")): _put("tel", base * fo, Color.WHITE)
			if q == 0 and (ear or act.get("held", "") == "tel" and act.get("w", 1.0) > .35): _put("tel", base * hn * Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), Vector3(.030, -.072, .0)) * Transform3D(Basis(), Vector3(0, .355, -.02)))
			if q == 0 and p.weapon != "fist" and rq.is_empty() and _m.has(p.weapon) and not p.wave: _put(p.weapon, base * (fo if hold <= 0 else gt if hold > .99 else Transform3D(_mix(fo.basis, gt.basis, hold), fo.origin.lerp(gt.origin, hold))))
		n += 1
	_rec = null
	for d: Dictionary in drops: if d.k == "tel": _put("tel", Transform3D(Basis(Vector3.UP, d.yaw) * Basis(Vector3.RIGHT, -PI / 2 if d.on else d.t * 9), d.at) * Transform3D(Basis(), Vector3(0, .355, -.02)))
	for b in _body:
		if b.get("t", 0) != _tick and b.lod != -1:
			b.lod = -1; b.own = null
			for mi in b.mis + b.shs: mi.visible = false
	_blob.visible_instance_count = n
	for k in _m: _m[k].visible_instance_count = _n[k]
