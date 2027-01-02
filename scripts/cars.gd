class_name Cars
extends Node3D
## 자동차: 모양, 물리, 교통 AI, 경찰 AI

const TYPES := {
	hatch = {name = "모아", L = 4.0, W = 1.8, max = 30.0, acc = 9.5, hp = 100.0, h = 1.5, m = 1.1, gp = 34.0, soft = 1.1, turn = 1.08, snd = "i4"},
	sedan = {name = "라온 세단", L = 5.0, W = 1.94, max = 35.0, acc = 11.0, hp = 110.0, h = 1.45, m = 1.5, gp = 34.0, soft = 1.0, turn = 1.0, snd = "i4"},
	sport = {name = "제트 GT", L = 4.5, W = 1.98, max = 46.0, acc = 18.0, hp = 100.0, h = 1.22, m = 1.4, gp = 47.0, soft = .45, turn = 1.14, rwd = true, snd = "v8"},
	taxi = {name = "베이 택시", L = 5.0, W = 1.94, max = 35.0, acc = 11.5, hp = 120.0, h = 1.45, m = 1.6, gp = 32.0, soft = 1.3, turn = .98, rwd = true, snd = "i4"},
	van = {name = "다나름 밴", L = 5.2, W = 2.05, max = 28.0, acc = 8.5, hp = 150.0, h = 2.15, m = 2.1, gp = 28.0, soft = 1.5, turn = .86, snd = "dsl"},
	suv = {name = "레인저 SUV", L = 5.0, W = 2.02, max = 33.0, acc = 10.0, hp = 150.0, h = 1.84, wr = 1.14, m = 2.1, gp = 30.0, soft = 1.5, turn = .9, snd = "i4"},
	truck = {name = "일꾼 픽업", L = 5.75, W = 2.08, max = 30.0, acc = 9.5, hp = 170.0, h = 1.98, wr = 1.22, m = 2.4, gp = 28.0, soft = 1.35, turn = .86, rwd = true, snd = "dsl"},
	armor = {name = "현금 수송차", L = 6.35, W = 2.24, max = 25.0, acc = 5.6, hp = 600.0, h = 2.72, m = 6.5, gp = 26.0, soft = 1.1, turn = .72, rwd = true, snd = "dsl"},
	bus = {big = true, name = "시내버스", L = 10.6, W = 2.5, max = 23.0, acc = 5.5, hp = 420.0, h = 3.0, m = 9.0, gp = 24.0, soft = 1.2, turn = .60, snd = "dsl"},
	police = {name = "순찰차", L = 5.0, W = 1.96, max = 41.0, acc = 15.0, hp = 150.0, h = 1.45, m = 1.7, gp = 40.0, soft = .8, turn = 1.08, rwd = true, snd = "v8"},
	moto = {cls = "bike", name = "제비 스포츠", L = 2.06, W = .56, max = 54.0, acc = 23.0, hp = 60.0, h = 1.12, m = .4, gp = 41.0, soft = .6, turn = 1.32, snd = "bike"},
	cruiser = {cls = "bike", name = "들소 크루저", L = 2.34, W = .70, max = 43.0, acc = 15.0, hp = 80.0, h = 1.15, m = .55, gp = 34.0, soft = .8, turn = 1.05, snd = "chop"},
	scooter = {cls = "bike", name = "참새 스쿠터", L = 1.80, W = .52, max = 25.0, acc = 9.0, hp = 50.0, h = 1.20, m = .3, gp = 30.0, soft = .8, turn = 1.40, snd = "scoot"},
	jet = {cls = "boat", name = "물수리 제트", L = 3.2, W = 1.16, max = 30.0, acc = 13.0, hp = 70.0, h = .95, m = .5, gp = 30.0, soft = 1.0, turn = 2.1, keel = 1.5, lift = .16, bank = 1.6, draft = .40, snd = "jet"},
	speed = {cls = "boat", name = "청새치 모터보트", L = 6.1, W = 2.32, max = 34.0, acc = 10.5, hp = 140.0, h = 1.25, m = 2.0, gp = 30.0, soft = 1.0, turn = 1.45, keel = 1.7, lift = .19, bank = 1.0, draft = .62, snd = "out"},
	fisher = {cls = "boat", name = "갈매기 어선", L = 7.8, W = 2.95, max = 14.0, acc = 3.6, hp = 260.0, h = 2.45, m = 6.0, gp = 30.0, soft = 1.0, turn = .75, keel = 2.6, lift = .06, bank = .5, draft = .82, snd = "tug"},
	patrol = {cls = "boat", name = "경찰 보트", L = 7.2, W = 2.8, max = 36.0, acc = 12.0, hp = 220.0, h = 2.3, m = 3.4, gp = 30.0, soft = 1.0, turn = 1.35, keel = 1.9, lift = .13, bank = .7, draft = .70, snd = "out"},
	chop = {cls = "air", name = "잠자리 헬기", L = 9.6, W = 2.2, max = 54.0, acc = 9.5, hp = 150.0, h = 3.0, m = 1.8, gp = 30.0, soft = 1.0, turn = 1.0, climb = 9.5, sink = 9.0, snd = ""},
	prop = {cls = "air", name = "왜가리 경비행기", L = 8.0, W = 1.6, max = 72.0, acc = 7.2, hp = 130.0, h = 2.9, m = 1.2, gp = 30.0, soft = 1.0, turn = 1.0, stall = 23.0, snd = "prop"},
}
const PAINT := ["#f1f1ee", "#f1f1ee", "#e4e2da", "#16181b", "#16181b", "#c3c7ca", "#9aa0a5", "#5b6066", "#3a3f46", "#1f3f6b", "#2d6fa8", "#a5231f", "#6d1a1e", "#27453a", "#c9b79a", "#b5651d"]

class Car:
	var e: World.Edge = null; var dr := 1.0; var s := 0.0; var ne: World.Edge = null; var nd := 1.0; var leg := 0; var lane := 6.1; var cruise := 1.0; var slowt := 0.0; var jam := 0.0 ## 달리는 길, 방향(1이면 a에서 b로), 길 위의 거리, 다음 길과 방향, 교차로 안인가, 고속도로 차로, 성격(빠르기 배율)
	var bank := 0.0 ## 길이 옆으로 기운 만큼
	var bus := {} ## 노선을 도는 버스면 그 상태 (transit.gd)
	var type := "sedan"; var spec: Dictionary; var color := Color.WHITE
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var pitch := 0.0; var roll := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0; var w := 0.0; var steer := 0.0; var spin := 0.0
	var thr := 0.0; var brake := 0.0; var st := 0.0; var hand := false
	var hp := 100.0; var air := 0.0; var grounded := true; var dead := false; var burn := 0.0; var skid := false
	var mode := "park" # park, traffic, police, flee, player
	var stuck := 0.0; var rev := 0.0; var ignore := 0.0; var wait := 0.0; var path := PackedVector2Array(); var pt := 0.0
	var gun_t := 2.0; var burst := 0; var mission := false; var driver := true; var officer = null; var hit_t := 0.0; var honk := 0.0; var gone := false; var own := -1; var lock := false; var alarm := 0.0; var cp := 0; var place := 0; var dmg := Color(0, 0, 0, 0); var gear := 0; var rpm := .3; var shift := 0.0; var dive := 0.0; var divev := 0.0; var rollv := 0.0; var bob := 0.0; var bobv := 0.0; var hold := 0.0; var role := 0; var skill := 1.0; var mod := {}; var boost := false; var nos := 1.0; var pop := 0.0; var down := false; var side := 1.0; var rw := 0.0; var flat := 0; var slip := 0.0; var panic := 0.0; var nerve := 0; var slump := 0.0; var slot := ""; var pit := 0.0; var hush := false; var on := 0; var held := false; var bent := 0.0; var cough := 0.0; var soilt := 0.0; var lift := 0.0; var spun := false; var li: Carlife.Life = null; var turn := 0; var shift_to := 0 ## li 더러움, 와이퍼, 깜빡이(carlife.gd), turn 꺾을 쪽(1 오른쪽, -1 왼쪽)
	## 터진 바퀴, 뒤가 흐르는 시간, 겁먹음, 쓰러진 운전자, 작전 자리(pursuit.gd), 꾸민 것, 니트로, 앞바퀴 들기, 쓰러짐, 멈춘 뒤 후진으로 넘어가기까지
	var rot := 0.0; var push := 0.0; var agl := 0.0; var aspd := 0.0 ## 하늘을 나는 것(wings.gd): 날개가 도는 정도, 앞뒤로 민 만큼, 땅에서의 높이, 비행기의 빠르기
	func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
	func fix() -> void: hp = spec.hp; flat = 0; bent = 0; cough = 0; dmg = Color(0, 0, 0, 0)
	func speed() -> float: return vx * sin(yaw) + vz * cos(yaw)

var list: Array[Car] = []
var game # game.gd
var _mm := {}
var _beam: MultiMesh
var _blob: MultiMesh ## 차 밑 그늘
var _flash: MultiMesh
var _beam_mat: StandardMaterial3D
var _ms := {}
var _spawn_t := 0.0
const CAP := 48

# ---------- 모양 ----------
## 차체, 실내, 바퀴, 운전자는 tools/cars가 구워 둔 그물(assets/cars). 여기서는 재질을 입히고 무리로 그린다
static var info := {} ## 차종마다 바퀴 자리(zf, zr, track, r, wheel), 좌석, 핸들, 번호판 높이
const KINDS := ["sedan", "sport", "hatch", "van", "suv", "truck", "taxi", "police", "armor"]
const DRIVERS := ["hero", "a", "b", "c", "d"]
const SHIRT := ["#d8d8d4", "#33475f", "#6a2f2c", "#3c4a3a", "#8a8f96", "#1f2126", "#b59a6a", "#5b6f8c"]
var _wh := {}; var _dr := {} ## 바퀴(세 단계), 운전자
var _glass: ShaderMaterial; var _skin := {}; var _pane := {}; var life: Carlife ## 유리(차종마다), 살아 움직이는 것

func setup(g) -> void:
	game = g; info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cars/cars.json")); var marks: Texture2D = load("res://assets/cars/marks.png")
	_glass = ShaderMaterial.new(); _glass.shader = load("res://scripts/carglass.gdshader"); var get_ := func(n: String) -> ArrayMesh: return load("res://assets/cars/%s.res" % n)
	var skin := func(kind: float) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://scripts/car.gdshader"); m.set_shader_parameter("marks", marks); m.set_shader_parameter("kind", kind); return m
	for t: String in KINDS:
		var s: Dictionary = TYPES[t]; var m: ShaderMaterial = skin.call(float(KINDS.find(t)) if t != "armor" else 3.2); _skin[t] = m; var pl: Array = info[t].plate; m.set_shader_parameter("plate", Vector2(pl[0], pl[1])); m.set_shader_parameter("scr", Vector2(info[t].sw[0], info[t].dash + .008)); m.set_shader_parameter("dim", Vector4(s.W / 2, s.L / 2, s.h, info[t].sw[1] + .10))
		var gm: ShaderMaterial = _glass.duplicate(); gm.set_shader_parameter("marks", marks); _pane[t] = gm; Carlife.shape(m, info[t], t); Carlife.shape(gm, info[t], t)
		var near: ArrayMesh = get_.call(t + "_near"); var body := ArrayMesh.new(); var win := ArrayMesh.new(); body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Doors.mark(t, near.surface_get_arrays(0))); body.surface_set_material(0, m); win.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Doors.mark(t, near.surface_get_arrays(1))); win.surface_set_material(0, gm)
		var mid: ArrayMesh = get_.call(t + "_mid"); var mb := ArrayMesh.new(); var mw := ArrayMesh.new(); mb.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mid.surface_get_arrays(0)); mb.surface_set_material(0, m); mw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mid.surface_get_arrays(1)); mw.surface_set_material(0, gm)
		var far: ArrayMesh = get_.call(t + "_far"); far.surface_set_material(0, m); var tiny: ArrayMesh = get_.call(t + "_tiny"); tiny.surface_set_material(0, m); var sh: ArrayMesh = get_.call(t + "_shadow"); sh.surface_set_material(0, m)
		# 거리에 따라 네 단계: 바로 앞, 가까이(차체와 유리), 멀리, 아주 멀리(한 장). 그림자는 거친 차체가 던진다
		_mm[t] = [[_many(body, 12), _many(win, 12)], [_many(mb), _many(mw)], [_many(far)], [_many(tiny)]]; _ms[t] = _many(sh, CAP, true)
	var wm: ShaderMaterial = skin.call(8.0)
	for k in ["five", "ten", "six", "steel", "mesh", "deep", "turbine"]:
		_wh[k] = []
		for e in ["near", "far", "tiny"]: var a: ArrayMesh = get_.call("w_%s_%s" % [k, e]); a.surface_set_material(0, wm); _wh[k].append(Geo.multi(self, a, CAP * 4 if k in ["five", "ten", "six", "steel"] else 64, true, false))
	var dm := ShaderMaterial.new(); dm.shader = load("res://scripts/driver.gdshader")
	for k in DRIVERS: var a: ArrayMesh = get_.call("driver_" + k); a.surface_set_material(0, dm); _dr[k] = Geo.multi(self, a, 24, false, false); var d: MultiMesh = _dr[k]; d.instance_count = 0; d.use_custom_data = true; d.instance_count = 24
	_mm.bus = [[], [], [], []]; _ms.bus = Geo.multi(self, BoxMesh.new(), 1, false, false); _ms.bus.visible_instance_count = 0 # 그림은 transit.gd
	info.bus = {zf = 2.5, zr = -3.2, track = 1.09, r = .5, wheel = "steel", seat = [.68, .93, 4.02], sw = [.68, 1.20, 4.50], dash = 1.26}; _ground(); rides = Rides.new(); add_child(rides); rides.setup(g, skin, _glass); life = Carlife.new(); add_child(life); life.setup(g, _skin.values() + _pane.values() + [wm])
var rides: Rides

func skin_of(t: String) -> ShaderMaterial: return _skin[t]
func _many(m: Mesh, n := CAP, shadow := false) -> MultiMesh:
	var mm := Geo.multi(self, m, n, true, shadow); if shadow: (get_child(-1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mm.instance_count = 0; mm.use_custom_data = true; mm.instance_count = n; return mm # 찌그러진 정도를 차마다 넘긴다

func _ground() -> void:
	var sg := Geo.new(); sg.flat(0, 0, 0, 1, 1, Color(0, 0, 0, .75))
	_blob = Geo.multi(self, sg.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, render_priority = -1})), CAP, false, false)
	var bg := Geo.new(); bg.flat(0, 0, 0, 1, 1, Color.WHITE)
	_beam_mat = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_beam = Geo.multi(self, bg.mesh(_beam_mat), CAP, false, false)
	var fg := Geo.new(); fg.box(0, -.04, 0, .42, .08, .21, Color.WHITE)
	_flash = Geo.multi(self, fg.mesh(Geo.mat({shading_mode = 0})), 24, true, false)

func make(type: String, x: float, z: float, yaw: float, mode := "park", col := "", y := -999.0) -> Car:
	var c := Car.new(); c.type = type; c.spec = TYPES[type]; c.hp = c.spec.hp; c.x = x; c.z = z; c.yaw = yaw; c.y = City.ground(x, z, y); c.mode = mode; c.driver = mode != "park"
	c.color = Color(col) if col else Color("#f2b61c") if type == "taxi" else Color("#eef0f0") if type in ["police", "patrol"] else Color("#c9cdc8") if type == "armor" else Color(PAINT[randi() % PAINT.size()])
	if type == "sport" and not col: c.color = Color(["#c9302c", "#e5b32b", "#1f7a8c", "#efefef"][randi() % 4])
	if c.spec.get("cls", "") == "boat":
		c.y = World.SEA
		if not col: c.color = Color(["#17406b", "#a5231f", "#0f5c55", "#f1f1ee", "#1f2226", "#c96a2c"].pick_random())
	elif c.spec.has("cls"):
		if not col: c.color = Color(["#a5231f", "#16181b", "#1f3f6b", "#c9d0d4", "#d08a1c", "#2c5f3c"].pick_random())
	elif type not in ["police", "taxi", "armor"] and randf() < .28: c.mod = {rim = randi_range(1, 6), rimc = 1 if randf() < .3 else 0, tint = randi() % 3} # 거리의 차도 조금씩 다르다
	list.append(c); return c

# ---------- 물리 ----------
func step(c: Car, dt: float) -> void:
	if c.spec.has("cls") and c.spec.cls == "boat": rides.sail(c, dt); return
	if c.spec.has("cls") and c.spec.cls == "air": game.wings.step(c, dt); return
	var f := c.fwd(); var r := Vector2(-f.y, f.x); var bike: bool = c.spec.has("cls"); var far_ := c.mode == "traffic" and absf(c.x - game.px) + absf(c.z - game.pz) > 60 # 멀리 있는 차는 좌우 기울기와 가운데 부딪힘을 건너뛴다
	var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var s := c.spec
	if c != game.car and not c.held and not c.bus and not far_: # 다른 차도 바닥을 탄다. 가끔씩만 잰다
		c.soilt -= dt; if c.soilt <= 0: c.soilt = .12; c.on = Feel.ground(c.x, c.z, c.y)
	elif c != game.car and not c.held: c.on = Feel.ROAD
	var off: bool = c.on != Feel.ROAD
	c.skid = false; c.spun = false; var vf0 := vf; var mine: bool = c == game.car; var G: Array = Feel.soil(c); var K: Array = Feel.kind(c) # 바닥은 모든 차에, 구동 방식은 내 차에만 따진다(feel.gd)
	if c.dead or c.down: c.thr = 0; c.brake = 0; c.st = 0
	var top: float = s.max * (1.22 if c.boost else 1.0) * G[2] * (1.0 if c.mode in ["player", "police", "flee", "race", "goon"] else .8)
	var pops := Pursuit.count(c) if c.flat else 0; top *= 1 - .12 * pops; c.slip -= dt
	var pw := Feel.power(c); top *= lerpf(1, pw, .6)
	if not mine and c.driver and not far_: Feel.ail(c, dt, game)
	_gearbox(c, vf, s.max, dt)
	if c.grounded:
		var wet: float = Feel.wet(c, game.weather.wet, absf(vf)) if mine or not far_ else 1.0; var used := 0.0; var full: float = s.gp * s.get("grip", 1.0) * wet * G[0] # 바퀴가 쓸 수 있는 힘과 그중 앞뒤로 쓴 몫
		if c.thr > 0:
			var ac: float = s.acc * (1.9 if c.boost else 1.0) * c.thr * maxf(0, 1 - vf / top) * (.3 if c.shift > 0 else 1.08) if vf >= -.5 else 22.0
			if mine: # 바퀴가 버티는 것보다 세게 밟으면 헛돈다. 네 바퀴 굴림은 두 배로 버틴다
				ac *= pw; var lim: float = full * (.42 if K[0] == "f" else .5 if K[0] == "r" else .9); if ac > lim and vf > -.5: c.spun = true; ac = lim * .92
				used = ac / full
			else: ac *= pw * lerpf(1, wet * G[0], .5)
			vf += ac * dt
		if c.brake > 0:
			if vf > .5: c.rw = .28 if c == game.car else 0.0; var br: float = (K[1] if mine else 17 + s.gp * .22) * s.get("stop", 1.0) * lerpf(.75 if not mine else .25, 1.0, wet) * G[3] * c.brake; vf = maxf(0, vf - br * dt); used = br / full
			elif c.rw > 0: c.rw -= dt; vf = 0
			else: vf = maxf(-9, vf - s.acc * .6 * c.brake * dt)
		elif c.thr <= 0: vf -= vf * (1.6 if c.dead or not c.driver else .45) * dt
		if c.hand and not (bike and c.thr > .5): vf -= signf(vf) * minf(absf(vf), 9 * dt)
		if c.down: vf -= signf(vf) * minf(absf(vf), 13 * dt)
		vf -= vf * (.02 + .06 * pops + G[1]) * dt
		# 타이어가 버티는 옆힘에는 한계가 있다. 넘으면 바깥으로 밀려난다
		var hold: float = full
		if c.hand and not (bike and c.thr > .5): hold *= .3
		elif s.has("rwd") and c.thr > .8 and absf(c.steer) > .7 and vf > 5 and vf < 19: hold *= .72 # 뒷바퀴 굴림은 힘을 주면 뒤가 흐른다
		elif mine and (K[0] != "f" or c.brake > 0): hold *= maxf(.55, sqrt(maxf(0, 1 - minf(used, .95) ** 2))) # 앞뒤로 쓴 만큼 옆으로 버틸 힘이 준다
		elif c.brake > .7 and vf > 12: hold *= .85
		var gr := 1.0 if mine else lerpf(1, clampf(wet * G[0], .5, 1), .35 if c.mode == "race" else 1.0); var bite := 7.5 if mine else 7.5 * lerpf(.34, 1, (gr - .5) * 2) # 다른 차는 미끄러운 바닥에서 뒤가 크게 흐른다
		if mine and K[0] == "r" and c.thr > .6 and vf > 7: var push := absf(c.steer) * c.thr * clampf(1.25 - vf / top, 0, 1); hold *= 1 - .30 * push; bite = 7.5 * (1 - .55 * push) # 뒷바퀴 굴림은 힘을 주면 뒤가 흐른다
		if absf(c.bent) > 0: hold *= 1 - .15 * absf(c.bent)
		if absf(vr) > 6: hold *= .82
		if pops: hold *= 1 - .11 * pops
		if c.slip > 0: hold *= .34
		vr -= signf(vr) * minf(minf(absf(vr) * (bite if not c.hand else 2.2), hold) * dt, absf(vr))
		c.skid = (absf(vr) > 3.8 or (c.brake > .5 and vf > 9) or (c.thr > .9 and vf > .5 and vf < 5 and s.acc > 14) or c.spun) and not off
		c.steer = move_toward(c.steer, c.st, ((5.5 if absf(c.st) > .05 else 8.0) if c != game.car else (lerpf(5.2, 2.6, clampf(absf(vf) / 34, 0, 1)) if absf(c.st) > .05 and c.st * c.steer >= 0 else 8.5)) * dt) # 빠를수록 핸들이 무겁다
		var tw: float = -c.steer * clampf(vf / 6.0, -1, 1) * 2.5 * s.turn / (1 + absf(vf) * .038) * (1.45 if c.hand else 1.0)
		if c == game.car and not c.hand and vf > 8: var lim: float = hold * lerpf(1.02, .52, clampf((vf - 11) / 20, 0, 1)) / vf * (1 - .2 * c.thr if K[0] == "f" else 1 + .5 * c.thr * clampf(1.25 - vf / top, 0, 1) if K[0] == "r" and not bike else 1.0) * (1 + .12 * clampf((24 - vf) / 8, 0, 1) if c.thr < .1 and c.brake < .5 else 1.0); tw = clampf(tw, -lim, lim) # 빠를 때는 타이어가 버틸 만큼만 돈다. 앞바퀴 굴림은 밟으면 바깥으로 밀리고, 발을 떼면 안으로 파고든다
		if c.bent: tw -= c.bent * .15 * clampf(vf / 9, 0, 1.5) # 틀어진 바퀴 쪽으로 쏠린다
		if pops: tw -= Pursuit.pull(c) * clampf(absf(vf) / 9, 0, 1.6) * (1.5 if c.brake > .4 else 1.0) # 터진 쪽으로 쏠린다
		if absf(vr) > 1.5 and vf > 6 and c.slip <= 0: tw -= clampf(vr * (.03 if c.hand else .075 * gr), -.9, .9) # 미끄러지는 쪽으로 차가 스스로 자세를 잡는다
		if c.down: tw = c.w * .9
		c.w += (tw - c.w) * minf(1, (8 if c.slip <= 0 else 1.6) / sqrt(s.m / 1.5) * dt)
	else: c.w *= 1 - .6 * dt
	c.vx = f.x * vf + r.x * vr; c.vz = f.y * vf + r.y * vr # 속도는 그대로 두고 차만 돌린다. 그래서 타이어가 버틴 만큼만 꺾인다
	c.yaw += c.w * dt; f = Vector2(sin(c.yaw), cos(c.yaw)); r = Vector2(-f.y, f.x)
	c.x += c.vx * dt; c.z += c.vz * dt
	c.spin += vf * dt / .33
	# 높이
	var L: float = s.L * .36
	var hf := City.ground(c.x + f.x * L, c.z + f.y * L, c.y); var hb := City.ground(c.x - f.x * L, c.z - f.y * L, c.y); var g := (hf + hb) / 2
	var top_h := maxf(hf, hb); var bank_ := top_h > c.y + 1.0 and top_h < c.y + 2.4 and World.land(c.x + f.x * L, c.z + f.y * L) > hf - .4 and World.land(c.x - f.x * L, c.z - f.y * L) > hb - .4
	if bank_: # 길가의 가파른 비탈은 벽이 아니다. 느려지지만 올라간다
		c.vx *= 1 - 1.5 * dt; c.vz *= 1 - 1.5 * dt
	if top_h > c.y + 1.0 and not bank_: # 점프대 뒷면이나 절벽
		c.x -= c.vx * dt * 2; c.z -= c.vz * dt * 2; c.vx *= -.3; c.vz *= -.3
	elif c.grounded:
		if g < c.y - .14 and c.vy > 1.0: c.grounded = false; c.air = 0
		else:
			var slope := (hf - hb) / (L * 2); c.vy = vf * slope if absf(hf - hb) > .2 else 0.0
			if c.on != Feel.ROAD and not far_ and vf > 11: # 흙길의 둔덕: 오르막이 갑자기 꺾이면 오르던 기세로 떠오른다
				c.lift = maxf(maxf(c.vy, 0), c.lift - 5 * dt)
				if c.lift > 1.7 and slope < c.lift / vf - .07: c.grounded = false; c.air = 0; c.y = maxf(c.y, g); c.vy = minf(c.lift, 6.5); c.lift = 0
			else: c.lift = 0
			var wd: float = s.W * .4; var bk := atan((City.ground(c.x - r.x * wd, c.z - r.y * wd, c.y) - City.ground(c.x + r.x * wd, c.z + r.y * wd, c.y)) / (wd * 2)) if not far_ else c.bank; c.bank = lerpf(c.bank, clampf(bk, -.5, .5), minf(1, 12 * dt))
			c.y += (g - c.y) * minf(1, 20 * dt); c.pitch = lerpf(c.pitch, -atan(slope), minf(1, 14 * dt))
	if not c.grounded:
		c.air += dt; c.vy -= 17 * dt; c.y += c.vy * dt; c.pitch = lerpf(c.pitch, clampf(-c.vy * .025, -.3, .3), 2 * dt)
		if c.y <= g:
			c.y = g; c.grounded = true; c.bobv = maxf(-3.0, c.vy * .22 * s.soft)
			if c == game.car: game.landed(c.air, -c.vy)
			c.vy = 0
	# 서스펜션: 무른 차일수록 크게, 늦게 출렁인다
	var al := clampf((vf - vf0) / maxf(dt, .001), -30, 22) if c.grounded else 0.0
	c.divev += ((-al * .0021 * s.soft - c.dive) * 95 - c.divev * 11 / s.soft) * dt; c.dive = clampf(c.dive + c.divev * dt, -.1, .1)
	c.rollv += ((clampf(c.w * vf * .0052 * s.soft, -.12, .12) - c.roll) * 95 - c.rollv * 11 / s.soft) * dt; c.roll = clampf(c.roll + c.rollv * dt, -.16, .16)
	if bike: # 오토바이는 도는 쪽으로 눕는다. 옆 버튼을 누른 채 밟으면 앞바퀴가 들린다
		var to: float = c.side * 1.28 if c.down else .17 if not c.driver and absf(vf) < 1 else clampf(-atan(c.w * vf / 9.0), -.88, .88); c.roll = lerpf(c.roll, to, minf(1, (5.0 if c.down else 7.5) * dt)); c.rollv = 0; c.bank = 0
		var up: bool = c.hand and c.thr > .5 and vf > 2.5 and c.grounded and not c.down and s.acc > 10; c.pop = lerpf(c.pop, (.62 if up else -.10 if c.brake > .9 and vf > 14 and s.acc > 20 else 0.0), minf(1, (3.2 if up else 6.0) * dt))
	c.bobv += (-c.bob * 120 - c.bobv * 9 / s.soft) * dt; c.bob = clampf(c.bob + c.bobv * dt, -.16, .12)
	# 벽 충돌
	var rad := .92 if not bike else .42; if s.has("big"): rad = 1.15
	for o in [] if c.bus else SPAN_BIG if s.has("big") else ([s.L / 2 - .9, 0.0, -s.L / 2 + .9] if not bike and not far_ else [s.L / 2 - .9] if not bike else [s.L / 2 - .35, -s.L / 2 + .35]):
		var ox: float = f.x * o; var oz: float = f.y * o
		for h in City.hits(c.x + ox, c.z + oz, rad, c.y + .3):
			var k: City.Col = h[3]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if k.prop:
				if Vector2(c.vx, c.vz).length() > 5: City.break_prop(k, c.vx, c.vz); c.vx *= .9; c.vz *= .9; (_dent(c, 9.0, null, h[0], h[1]) if bike and Vector2(c.vx, c.vz).length() > 10 else null); Sfx.at("bump", Vector3(c.x, c.y + .6, c.z), .8, randf_range(.9, 1.1)); continue
			c.x += h[0] * h[2]; c.z += h[1] * h[2]
			if vn < 0: _impulse(c, h[0], h[1], -vn * 1.25, ox, oz); _dent(c, -vn, null, h[0], h[1])
	var q := City.keep(c.x, c.z, c.y)
	var here := Vector2(c.x, c.z)
	if q != here: # 물가. 다리에서 떨어졌으면 물이 튀고 가까운 땅으로 올라온다
		if q.distance_to(here) > 4: game.splash(c.x, c.z); hurt(c, 25); c.y = World.land(q.x, q.y); c.vy = 0; c.grounded = true; c.vx = 0; c.vz = 0
		if q.x != here.x: c.vx *= -.2
		if q.y != here.y: c.vz *= -.2
		c.x = q.x; c.z = q.y
	c.hit_t -= dt
	if c.dead: c.burn += dt

## 자동 5단. 기어가 바뀌는 순간 힘이 잠깐 끊긴다
const GEARS := [0.0, .17, .33, .53, .77, 1.12]
func _gearbox(c: Car, vf: float, top: float, dt: float) -> void:
	var k := absf(vf) / top; c.shift -= dt
	if c.gear < 4 and k > GEARS[c.gear + 1] and c.shift <= 0: c.gear += 1; c.shift = Feel.kind(c)[2] if c == game.car else .16
	elif c.gear > 0 and k < GEARS[c.gear] * .82 and c.shift <= 0: c.gear -= 1; c.shift = .08
	var lo: float = GEARS[c.gear]; var want := .22 + .78 * clampf((k - lo * .55) / (GEARS[c.gear + 1] - lo * .55), 0, 1)
	if absf(vf) < 3 and c.thr > .3: want = maxf(want, .5)
	c.rpm = lerpf(c.rpm, want, minf(1, (9 if c.shift <= 0 else 14) * dt))

func _near(c: Car) -> float: return clampf(1 - Vector2(c.x - game.px, c.z - game.pz).length() / 60, 0, 1)

func _impulse(c: Car, nx: float, nz: float, j: float, ox: float, oz: float) -> void:
	c.vx += nx * j; c.vz += nz * j
	c.w = clampf(c.w + (oz * nx - ox * nz) * j * (.12 if c != game.car else .07), -4, 4)

## nx, nz: 부딪힌 것에서 차 쪽으로 밀어내는 방향
func _dent(c: Car, v: float, by, nx := 0.0, nz := 0.0) -> void:
	if v < 4 or c.hit_t > 0: return
	c.hit_t = .15
	if c.type == "armor" and by and by == game.car: game.heist.haul.ram(c, v)
	if c.spec.has("cls"): # 오토바이와 보트는 찌그러지지 않는다. 오토바이는 세게 부딪히면 넘어진다
		Sfx.at("bump" if v < 6 else "crash", Vector3(c.x, c.y + .6, c.z), clampf(v / 13, .2, 1), randf_range(1.0, 1.2), 11); game.sparks(c, v); hurt(c, (v - 3) * (.8 if c == game.car else 1.2)); if v > 8 and game.street: game.street.habits.note("crash", c.x, c.y + .6, c.z)
		if c == game.car: game.bump(v * .8)
		if by: game.car_hit(c, by, v)
		if c.spec.cls == "bike" and v > (7.5 if by == null else 6.0) and not c.down: rides.topple(c, v)
		return
	var f := c.fwd(); var ff := -(nx * f.x + nz * f.y); var rr := -(nx * -f.y + nz * f.x); var add := clampf((v - 3) * .032, .02, .55) / sqrt(c.spec.m / 1.5); var before := maxf(c.dmg.r, c.dmg.g)
	if ff > .6: c.dmg.r = minf(1, c.dmg.r + add)
	elif ff < -.6: c.dmg.g = minf(1, c.dmg.g + add)
	elif rr < 0: c.dmg.b = minf(1, c.dmg.b + add)
	elif rr > 0: c.dmg.a = minf(1, c.dmg.a + add)
	Feel.hit(c, v, ff, rr)
	Sfx.at("bump" if v < 5 else ("crash" if v < 14 else "crunch"), Vector3(c.x, c.y + .6, c.z), clampf(v / 13, .2, 1), randf_range(.9, 1.1), 11)
	if before < .4 and maxf(c.dmg.r, c.dmg.g) >= .4: Sfx.at("glass", Vector3(c.x, c.y + .6, c.z), .8, randf_range(.9, 1.1)); game.shatter(c, 1.0 if c.dmg.r >= c.dmg.g else -1.0)
	game.sparks(c, v)
	hurt(c, (v - 3) * (.55 if c == game.car else 1.5) * (.6 if by and by.type == "armor" else 1.0))
	if c == game.car: game.bump(v)
	if v > 8 and game.street: game.street.habits.note("crash", c.x, c.y + .6, c.z)
	game.pursuit.debris(c, v, nx, nz); if c == game.car: game.pursuit.jolt(nx, nz, v)
	if by: game.car_hit(c, by, v)

func hurt(c: Car, d: float) -> void:
	if c.dead: return
	c.hp -= d
	if c.hp <= 0: c.hp = 0; c.dead = true; c.burn = 0; game.car_dead(c)

const SPAN_AT := [1.35, 0.0, -1.35]; const SPAN_BOX := [2.15, .72, -.72, -2.15]; const SPAN_BIG := [4.2, 2.1, 0.0, -2.1, -4.2]; const SPAN_BIKE := [.55, -.55]; const SPAN_BOAT := [1.6, 0.0, -1.6]
func collide_pairs() -> void:
	for a in list.size():
		var A := list[a]; var idle := A.mode == "park" and A.vx == 0 and A.vz == 0
		for b in range(a + 1, list.size()):
			var B := list[b]; var dx := B.x - A.x
			if dx > 11.0 or dx < -11.0 or idle and B.mode == "park": continue
			var dz := B.z - A.z
			var big := 11.0 if A.spec.has("big") or B.spec.has("big") else 7.0 if A.type == "armor" or B.type == "armor" else 6.0; if absf(dx) > big or absf(dz) > big or absf(A.y - B.y) > 1.4: continue
			var fa := A.fwd(); var fb := B.fwd(); var la := SPAN_BIG if A.spec.has("big") else SPAN_BOX if A.type == "armor" else SPAN_AT if not A.spec.has("cls") else SPAN_BIKE if A.spec.cls == "bike" else SPAN_BOAT; var lb := SPAN_BIG if B.spec.has("big") else SPAN_BOX if B.type == "armor" else SPAN_AT if not B.spec.has("cls") else SPAN_BIKE if B.spec.cls == "bike" else SPAN_BOAT
			var R: float = (1.2 if A.spec.has("big") else 1.08 if A.type == "armor" else .95 if not A.spec.has("cls") else .42 if A.spec.cls == "bike" else A.spec.W / 2) + (1.2 if B.spec.has("big") else 1.08 if B.type == "armor" else .95 if not B.spec.has("cls") else .42 if B.spec.cls == "bike" else B.spec.W / 2)
			for p: float in la:
				for q: float in lb:
					var ax: float = fa.x * p; var az: float = fa.y * p; var bx: float = fb.x * q; var bz: float = fb.y * q
					var ex := B.x + bx - A.x - ax; var ez := B.z + bz - A.z - az; var d := sqrt(ex * ex + ez * ez) + .001
					if d >= R: continue
					var nx := ex / d; var nz := ez / d; var o: float = (R - d) / 2
					var ma: float = 2 * B.spec.m / (A.spec.m + B.spec.m); var mb := 2 - ma # 가벼운 쪽이 더 밀린다
					A.x -= nx * o * ma; A.z -= nz * o * ma; B.x += nx * o * mb; B.z += nz * o * mb
					var v := (A.vx - B.vx) * nx + (A.vz - B.vz) * nz
					if v > 0:
						_impulse(A, -nx, -nz, v * .62 * ma, ax, az); _impulse(B, nx, nz, v * .62 * mb, bx, bz)
						if v > .9 and (A == game.car or B == game.car): game.pursuit.nudge(A, B, p, -nx, -nz, v); game.pursuit.nudge(B, A, q, nx, nz, v)
						if v > 4: var t := A.hit_t; _dent(A, v, B, -nx, -nz); B.hit_t = minf(B.hit_t, t); _dent(B, v, A, nx, nz)

# ---------- AI ----------
## 길 끝에서 교차로가 차지하는 길이. end가 1이면 b 쪽
static func cut_of(e: World.Edge, end: int) -> float:
	var k := minf(1, maxf(e.len - 5, 1) / maxf(e.sa + e.sb, .1)); return (e.sb if end else e.sa) * k

## 길 e를 dr 방향으로 q만큼 간 자리의 차로 가운데 [위치, 방향]
static func lane_at(e: World.Edge, dr: float, q: float, off: float) -> Array:
	var s := clampf(q if dr > 0 else e.len - q, 0, e.len); var v: Vector2 = e.at(s)[0]; var d := e.dir(s) * dr; return [v + Vector2(-d.y, d.x) * off, d]

func _off(c: Car, e: World.Edge) -> float: return c.lane if e.k == "hw" else e.lane()
static func end_node(e: World.Edge, dr: float) -> int: return e.b if dr > 0 else e.a

## 다음 길 고르기. 고속도로와 진출입로에서는 앞으로 이어지는 길만
func _pick_next(c: Car) -> void:
	if c.bus: game.street.transit.pick(c); return
	if c.type == "armor" and game.heist.haul.pick(c): return
	var n := end_node(c.e, c.dr); var o := []; var d0: Vector2 = lane_at(c.e, c.dr, c.e.len, 0)[1]; c.ne = null
	var land: bool = c.e.k == "hw" and World.ends(n)
	for i: int in World.adj[n]:
		var e := World.edges[i]
		if e == c.e or (e.one and e.a != n): continue
		var d := World.out_dir(e, n); var k := d0.dot(d)
		if (c.e.k in ["hw", "ramp"] and (e.k == "hw" or c.e.k == "hw") and k < (.2 if e.k == c.e.k else .5) and not land) or k < -.88: continue
		var w := 1.0
		if e.k == "ramp": w = .4 if c.e.k != "hw" else (.5 if c.lane > 4 else .08)
		elif e.k in ["main", "bridge"]: w = 1.8
		elif e.k == "hw": w = 1.5 * k
		if c.mode == "flee": # 플레이어에게서 멀어지는 쪽
			var far := World.nodes[e.other(n)]; w = Vector2(far.x - game.px, far.y - game.pz).length() * (1.0 if e.k != "ramp" else .1) / 60.0
		o.append([w, e])
	var sum := 0.0; for q in o: sum += q[0]
	var r := randf() * sum
	for q in o:
		r -= q[0]
		if r <= 0: c.ne = q[1]; break
	if c.ne: c.nd = 1.0 if c.ne.a == n and (c.ne.b != n or randf() < .5) else -1.0

func _aim(c: Car, t: Vector2) -> float:
	var d := t - Vector2(c.x, c.z); var f := c.fwd()
	return atan2(f.x * d.y - f.y * d.x, f.dot(d)) # 양수 = 오른쪽

## 길을 따라 달린다. 교차로에서는 들어온 차로 끝에서 나갈 차로 처음까지 이어 간다
func drive_lane(c: Car, dt: float) -> void:
	if not c.e: join_lane(c)
	var pn: Vector2 = game.pursuit.nerves(c, dt) if c.mode == "traffic" else Vector2(0, 1); var flee := c.mode == "flee" or c.panic > 0 and c.nerve == 0; var pos := Vector2(c.x, c.z); var v := c.speed(); var look := 5 + absf(v) * .55; var e := c.e
	for _q in 2: var a := e.at(c.s); c.s = clampf(c.s + (pos - a[0]).dot(a[1]), 0, e.len)
	var q := c.s if c.dr > 0 else e.len - c.s; var stop_at := e.len - cut_of(e, 1 if c.dr > 0 else 0); var cruise := e.pace() * c.cruise * (1.65 if c.mode == "flee" and e.k != "hw" else 1.0) * pn.y; var t: Vector2; var left := stop_at - q; var off := _off(c, e) + pn.x; var n := end_node(e, c.dr)
	var turn := 0.0; c.turn = 0
	var wz: Dictionary = Works.by.get(e.i, {}) # 공사 구역: 반대 차로로 비켜 가고, 신호수가 세우면 선다
	if wz: var g: Array = game.street.works.gate(c, wz, q, look, off); off = g[0]; if not flee: cruise = minf(cruise, g[1])
	if c.bus: var bp: Array = game.street.transit.pace(c, q, look, off); off = bp[0]; cruise = minf(cruise, bp[1])
	elif c.type == "armor" and c.mode == "traffic": var ap: Array = game.heist.haul.pace(c, q, look, off); off = ap[0]; cruise = minf(cruise, ap[1])
	if not c.ne: # 지도 끝이나 막다른 곳
		var edge := 12.0
		if left < 45 + edge and Vector2(c.x - game.px, c.z - game.pz).length() > 40 and not game.on_screen(c.x, c.z): c.gone = true; return
		if e.one and left < 25 + edge and Vector2(c.x - game.px, c.z - game.pz).length() > 25: c.gone = true; return # 고속도로에서는 거꾸로 돌지 않는다
		if left < 12 + edge: c.dr = -c.dr; _pick_next(c); return
		if left < 12 + edge + v * 1.6: cruise = minf(cruise, 7.0) # 돌기 전에 줄인다
		t = lane_at(e, c.dr, q + look, off)[0]
	else:
		var P1: Vector2 = lane_at(e, c.dr, stop_at, off)[0]; var c2 := cut_of(c.ne, 0 if c.nd > 0 else 1); var l2 := lane_at(c.ne, c.nd, c2, _off(c, c.ne)); var P2: Vector2 = l2[0]; var gap := maxf(P1.distance_to(P2), .5); var d1: Vector2 = lane_at(e, c.dr, stop_at, 0)[1]; turn = absf(d1.angle_to(l2[1]))
		if turn > .45 and (left < 42 or c.leg == 1) or c.ne.k != e.k and (c.ne.k == "ramp" or e.k == "ramp") and left < 75: var sd := d1.angle_to(l2[1]) if turn > .2 else d1.cross(P2 - P1); c.turn = 1 if sd > 0 else -1 # 꺾기 전에 깜빡이
		elif c.slowt > 2.2 and e.k == "hw": c.turn = c.shift_to
		if c.leg == 0 and left < .5: c.leg = 1
		var over := look - left if c.leg == 0 else clampf((pos - P1).dot((P2 - P1) / gap), 0, gap) + look
		if over <= 0: t = lane_at(e, c.dr, q + look, off)[0]
		elif over < gap: t = P1.lerp(P2, over / gap)
		else: t = lane_at(c.ne, c.nd, c2 + over - gap, _off(c, c.ne))[0]
		if turn > .45 and left < 30: cruise = minf(cruise, (12.0 if flee else 6.5) if left < 9 else (15.0 if flee else 9.0))
		if c.ne.k == "ramp" and left < 50: cruise = minf(cruise, 17)
		if not flee and World.sig[n] and c.leg == 0 and left < 16 and left > -.5 and not City.green(e.pb if c.dr > 0 else e.pa): cruise = 0 if left < 7.5 else 4.0
		elif not flee and not World.sig[n] and left < 12 and e.k == "st" and c.ne.k == "main": cruise = minf(cruise, 5.0)
		if c.leg == 1 and (pos - P2).dot(l2[1]) > -1.5: c.e = c.ne; c.dr = c.nd; c.s = c2 if c.dr > 0 else c.e.len - c2; c.leg = 0; _pick_next(c)
	var an := _aim(c, t); c.st = clampf(an * 1.9, -1, 1)
	if absf(an) > .5: cruise = minf(cruise, 6.0)
	if c.leg == 0: # 굽은 길에서는 줄인다
		var bend: float = absf(lane_at(e, c.dr, q, 0)[1].angle_to(lane_at(e, c.dr, minf(q + 12 + absf(v) * 1.2, stop_at), 0)[1])); if bend > .25: cruise = minf(cruise, lerpf(17.0, 7.0, clampf((bend - .25) / 1.0, 0, 1)) * (1.4 if flee else 1.0) * (1.5 if e.k == "hw" else 1.0))
	var rain: float = game.weather.wet; if not flee: cruise *= Feel.care(c, rain) # 비가 오면 천천히, 더 멀찍이
	c.ignore -= dt; c.slowt -= dt
	if c.mode != "flee" and c.ignore <= 0: # 앞에 있는 것 피하기
		var f := c.fwd(); var hw := e.k == "hw"; var mine: float = (c.spec.L - 5) * .5 if c.spec.has("big") else 0.0; var reach := 5.5 + mine + absf(v) * (.9 if not hw else 1.1) * (1 + .35 * rain); var hit: Car = null; var stop := false
		for o in list:
			if o == c or absf(o.x - c.x) > 40 or absf(o.z - c.z) > 40 or absf(o.y - c.y) > 3: continue
			var dx := o.x - c.x; var dz := o.z - c.z; var a := dx * f.x + dz * f.y
			var more := 0.0 if not o.spec.has("big") else 2.8 * absf(f.dot(o.fwd())); if a > 1 + mine and a < reach + more and absf(-dx * f.y + dz * f.x) < 1.75 + (2.8 - more if more else 0.0): hit = o; stop = true; break
		if not stop and not hw:
			for p in game.people.list:
				if p.hidden or p.duty.has("bus") or absf(p.x - c.x) > 14 or absf(p.z - c.z) > 14 or absf(p.y - c.y) > 3: continue
				var dx: float = p.x - c.x; var dz: float = p.z - c.z; var a := dx * f.x + dz * f.y
				if a > 1 + mine and a < reach and absf(-dx * f.y + dz * f.x) < 1.5 and not (c.bus and _on_walk(e, c.s, p)): stop = true; break
		if stop:
			cruise = minf(cruise, maxf(0, Vector2(hit.vx, hit.vz).dot(f) - 1)) if hit and hw and Vector2(hit.x - c.x, hit.z - c.z).length() > 8 else 0.0; c.wait += dt; c.honk -= dt
			if hw and c.wait > .8 and c.slowt <= 0: c.slowt = 4; c.lane = 6.1 if c.lane < 4 else 2.7; c.shift_to = 1 if c.lane > 4 else -1 # 옆 차로로 비킨다
			if c.wait > 2.5 and c.honk <= 0 and _near(c) > .4: c.honk = 3 + randf() * 4; Sfx.at("horn" if randf() < .7 else "hornlong", Vector3(c.x, c.y + .6, c.z), .7, randf_range(.82, 1.12), 8)
			if c.wait > 7: c.ignore = 2.5; c.wait = 0
		else: c.wait = 0
	_throttle(c, cruise, v, dt)

## 인도 위에 서 있나. 정류장으로 비스듬히 붙는 버스는 기다리는 사람 앞에서 멈칫하지 않는다
func _on_walk(e: World.Edge, s: float, p) -> bool: var a := e.at(s); return absf((Vector2(p.x, p.z) - a[0]).cross(a[1])) > e.w - .15

func _throttle(c: Car, want: float, v: float, dt: float) -> void:
	c.hand = false
	if c.rev > 0: c.rev -= dt; c.thr = 0; c.brake = .9; c.st = -c.st; return
	c.thr = clampf((want - v) * .5, 0, 1); c.brake = clampf((v - want - .8) * .35, 0, 1) if v > .3 else 0.0
	if want > 2 and absf(v) < .8: c.stuck += dt
	else: c.stuck = maxf(0, c.stuck - dt * 2)
	if c.stuck > 1.6: c.stuck = 0; c.rev = 1.3

func drive_police(c: Car, dt: float) -> void:
	# 눈에서 놓치면 마지막으로 본 자리로 간다
	var goon := c.mode == "goon"; var see: bool = game.seen or goon; var lv: int = 2 if goon else game.stars # goon: 하버라인의 차
	var tx: float = game.px if see else game.last_seen.x; var tz: float = game.pz if see else game.last_seen.y; var v := c.speed(); var d := Vector2(tx - c.x, tz - c.z).length()
	if c.hold > 0: # 길막이: 지나쳐 가거나 가까이 와서 멈추면 쫓아간다
		c.hold -= dt; c.thr = 0; c.brake = 0; c.st = 0; c.hand = true
		var pv := Vector2(game.car.vx, game.car.vz) if game.car else Vector2.ZERO
		if game.stars == 0 or (d < 45 and (pv.length() < 3 or pv.dot(Vector2(c.x - tx, c.z - tz)) < 0)) or c.hit_t > 0: c.hold = 0; c.hand = false
		return
	if c.officer:
		c.thr = 0; c.brake = 1.0 if v > .3 else 0.0; c.st = 0; return
	if lv == 0: # 순찰로 복귀
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var t := Vector2(tx, tz); var want := 38.0
	var foot: bool = game.car == null
	var ty: float = game.me.y; var apart := absf(c.y - ty) > 3.5 # 고속도로 위와 아래처럼 높이가 다르면 길로 돌아간다
	if not see and d < 25: # 마지막으로 본 자리 근처를 뒤진다
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var pv := Vector2(game.car.vx, game.car.vz) if not foot else Vector2.ZERO; var ps := pv.length()
	if game.seen and not goon and c.role % 3 == 1 and ps > 9 and d > 34: # 앞질러 막기: 달아나는 쪽 교차로로 먼저 간다
		var ah := Vector2(tx, tz) + pv * clampf(d / 26, 1.2, 4.0); var ae := World.near(ah.x, ah.y, ty, true); var an2 := World.nodes[end_node(ae.e, 1.0 if ae.e.dir(ae.s).dot(pv) > 0 else -1.0)]; tx = an2.x; tz = an2.y; d = 99.0
	if d < 60 and not apart and (d < 9 or not City.blocked(c.x, c.z, tx, tz, 1.2, c.y, ty)):
		if not foot and ps > 8 and d < 45 and (c.type == "police" or goon) and c.fwd().dot(pv / ps) > .3: # 맡은 자리로: 뒤, 옆, 앞, 밀어 돌리기
			var o: Array = game.pursuit.tactic(c, dt); t = o[0]; want = o[1]
		elif not foot: t += Vector2(game.car.vx, game.car.vz) * clampf(d / 40, 0, .8)
		c.path = PackedVector2Array([t])
		if foot or absf(game.car.speed()) < 3: want = clampf((d - 7) * 1.3, 0, 26)
	else:
		c.pt -= dt
		if c.pt <= 0 or c.path.size() < 2: c.pt = 1.2; c.path = City.route(c.x, c.z, tx, tz, true, c.y, ty)
		var f := c.fwd()
		c.path = City.trim(c.path, c.x, c.z, c.y)
		t = c.path[0]
		if t.distance_to(Vector2(c.x, c.z)) < 26 and c.path.size() > 1:
			var turn := absf(f.angle_to(c.path[1] - t))
			if turn > .6: want = 14 * Feel.care(c, game.weather.wet * .7)
	var an := _aim(c, t); c.st = clampf(an * 2.2, -1, 1)
	if absf(an) > .7: want = minf(want, 11)
	_throttle(c, want * (.74 + .045 * lv) if want >= 38 or foot else minf(want, 38 * (.76 + .045 * lv)), v, dt)
	if c.rev <= 0 and absf(an) > 1.0 and v > 11: c.hand = true

const TRAFFIC := ["sedan", "sedan", "hatch", "suv", "suv", "taxi", "van", "truck", "sport"]
func _near_spot() -> Dictionary:
	if City.park_spots.is_empty(): return {}
	var best: Dictionary = City.park_spots[randi() % City.park_spots.size()]
	for _q in 12:
		var s: Dictionary = City.park_spots[randi() % City.park_spots.size()]; if absf(s.x - game.px) < 140 and absf(s.z - game.pz) < 140: return s
	return best

## 가장 가까운 길의 가는 방향 차로로 들어간다
func join_lane(c: Car) -> void:
	var g := World.near(c.x, c.z, c.y, true); c.e = g.e; c.s = g.s; c.dr = 1.0 if c.e.one or c.fwd().dot(c.e.dir(c.s)) >= 0 else -1.0; c.leg = 0; _pick_next(c)

## 화면 밖 길 위에 차를 놓는다. kinds는 길의 종류
func spawn_road(type: String, mode: String, mn: float, mx: float, kinds := ["st", "main", "bridge"]) -> Car:
	for _q in 10:
		var g := World.spot(game.px, game.pz, mn, mx, kinds)
		if g.is_empty(): return null
		var e: World.Edge = g.e; var dr := 1.0 if e.one or randf() < .5 else -1.0; var lane: float = [2.7, 6.1][randi() % 2]; var s: float = g.s; var l := lane_at(e, dr, s if dr > 0 else e.len - s, lane if e.k == "hw" else e.lane()); var p: Vector2 = l[0]; var d: Vector2 = l[1]
		var dist := p.distance_to(Vector2(game.px, game.pz))
		if dist < mn or (dist < (260 if World.out(p.x, p.y) else 130) and game.on_screen(p.x, p.y)): continue
		if mode == "police" and game.car and randf() < .8: # 달리는 차 뒤에서는 못 따라온다. 앞과 옆 골목에서 나온다
			var gv := Vector2(game.car.vx, game.car.vz); if gv.length() > 9 and gv.normalized().dot((p - Vector2(game.px, game.pz)) / dist) < -.1: continue
		var y := e.y_at(s); var free := true
		for o in list:
			if absf(o.x - p.x) < 9 and absf(o.z - p.y) < 9 and absf(o.y - y) < 4: free = false; break
		if not free: continue
		var c := make(type, p.x, p.y, atan2(d.x, d.y), mode, "", y + .3); c.lane = lane; c.cruise = randf_range(.8, 1.0) if type in ["truck", "van"] else randf_range(.88, 1.15); c.e = e; c.s = s; c.dr = dr; _pick_next(c); var v0 := e.pace() * .75; c.vx = d.x * v0; c.vz = d.y * v0; return c
	return null

func manage(dt: float) -> void:
	_spawn_t -= dt
	if _spawn_t > 0: return
	_spawn_t = .25
	var wild := World.out(game.px, game.pz) and World.district(game.px, game.pz) == "wild"; var r0 := 130.0 if wild else 60.0 # 시골길은 한산하고 멀리까지 보인다
	var tr := 0; var cops := 0; var by := false; var pk := 0; var hw := 0; var at := World.on_way(game.px, game.pz, game.me.y); var up: bool = not at.is_empty() and at.w.k in ["hw", "ramp"]
	for c in list:
		var d := Vector2(c.x - game.px, c.z - game.pz).length()
		if c == game.car or c.mission or (c.own >= 0 and not c.dead and d < 330): continue
		var seen: bool = game.on_screen(c.x, c.z)
		if (d > (300 if wild else 210) and not seen or d > (420 if wild else 270)) and not Wings.air(c) or (c.dead and c.burn > 14 and not seen) or (c.mode == "police" and game.stars == 0 and d > 100 and not seen and cops > 1): c.gone = true; continue
		if c.mode == "park" and not seen and d > (150 if not Wings.air(c) else 420): c.gone = true; continue
		match c.mode:
			"traffic":
				if c.e and c.e.k in ["hw", "ramp"]: hw += 1
				else: tr += 1
			"police": cops += 0 if c.dead or c.type == "patrol" else 1; by = by or (not c.dead and d < 110)
			"park": pk += 1
	list = list.filter(func(c): return not c.gone); rides.manage(.25)
	if hw < (12 if up else 4) * game.traffic_max / 15 and randf() < .7: spawn_road(TRAFFIC[randi() % TRAFFIC.size()], "traffic", 130 if wild else 70, 420 if wild else 230, ["hw"])
	if tr < (5 if up else game.traffic_max * .4 if wild else game.traffic_max):
		var r := randf(); spawn_road("sedan" if r < .24 else "hatch" if r < .36 else "suv" if r < .54 else "taxi" if r < .8 else "van" if r < .88 else "truck" if r < .93 else "sport" if r < .96 else ["moto", "cruiser", "scooter", "scooter"].pick_random(), "traffic", r0, r0 * 2 + 80)
	if cops < (0 if game.car and Rides.boat(game.car) else [1, 1, 2, 3, 4, 6][game.stars]) + (1 if game.stars > 1 and not by else 0) and game.unseen < 3: # 가까이에 한 대도 없으면 한 대 더, 더 가까운 골목에서
		var nc := spawn_road("police", "police", 60, 170 if by else 115) if not up else spawn_road("police", "police", 60, 200, ["hw"])
		if nc: _roles += 1; nc.role = _roles
	_block_t -= .25
	if game.stars >= 3 and _block_t <= 0 and game.car and game.seen: _roadblock()
	if pk < 9 and City.park_spots.size():
		var s: Dictionary = _near_spot(); var d := Vector2(s.x - game.px, s.z - game.pz).length()
		if d > 30 and d < 140 and not game.on_screen(s.x, s.z) and not game.near_marker(s.x, s.z):
			for o in list:
				if absf(o.x - s.x) < 8 and absf(o.z - s.z) < 8: return
			var r := randf(); var nc := make("hatch" if r < .2 else "sedan" if r < .45 else "suv" if r < .66 else "sport" if r < .78 else "van" if r < .84 else "truck" if r < .92 else ["moto", "cruiser", "scooter"].pick_random(), s.x, s.z, s.yaw); nc.lock = randf() < .55 or nc.type == "sport"

## 앞길을 순찰차 두 대로 가로막는다. 가운데나 인도로 빠져나갈 틈은 있다
var _roles := 0; var _block_t := 8.0; var _blocks := 0
func _roadblock() -> void:
	var pv := Vector2(game.car.vx, game.car.vz)
	if pv.length() < 11: return
	var g := World.near(game.px, game.pz, game.car.y, true); var e: World.Edge = g.e; var dr := 1.0 if e.dir(g.s).dot(pv) > 0 else -1.0
	if e.k in ["hw", "ramp"]: return
	for _q in 4: # 가던 쪽으로 곧게 이어지는 길을 따라 한두 교차로 앞
		var n := end_node(e, dr); var d0: Vector2 = lane_at(e, dr, e.len, 0)[1]; var best: World.Edge = null; var bk := .6
		for i: int in World.adj[n]: var o := World.edges[i]; var k := d0.dot(World.out_dir(o, n)); if o != e and o.k in ["st", "main"] and k > bk: bk = k; best = o
		if not best: return
		dr = 1.0 if best.a == n else -1.0; e = best
		if World.nodes[n].distance_to(Vector2(game.px, game.pz)) > 90 and e.len > 50: break
	var l := lane_at(e, dr, minf(e.len / 2, 26), 0); var at: Vector2 = l[0]; var r := Vector2(-l[1].y, l[1].x); var far := at.distance_to(Vector2(game.px, game.pz))
	if far < 95 or far > 260: return
	for o in list: if absf(o.x - at.x) < 9 and absf(o.z - at.y) < 9 and o.mode != "traffic": return
	for o in list: if absf(o.x - at.x) < 9 and absf(o.z - at.y) < 9: o.gone = true
	list = list.filter(func(c): return not c.gone)
	_blocks += 1
	if _blocks % 2 == 0: # 한 대는 옆에 서고 그 앞에 못판을 편다. 반대쪽 끝은 비어 있다
		var sd := 1.0 if randf() < .5 else -1.0; var u: Vector2 = l[1]; var v := at + r * sd * maxf(e.w - 1.3, 2.0); var pc := make("police", v.x, v.y, atan2(-u.x, -u.y) + sd * .35, "police"); pc.hold = 22; _roles += 1; pc.role = _roles
		var half := maxf(e.w - 1.35, 2.2); game.pursuit.lay(at - u * 7 + r * sd * (e.w - half), r, half, sd); _block_t = 24.0 - game.stars * 3; game.hud.toast("앞에 못판을 깔았어요. 끝으로 비켜 가세요"); return
	for s in [-1.0, 1.0]: var p: Vector2 = at + r * s * minf(3.9, e.w * .5); var c := make("police", p.x, p.y, atan2(r.x, r.y) + s * .3, "police"); c.hold = 22; _roles += 1; c.role = _roles
	_block_t = 24.0 - game.stars * 3; game.hud.toast("앞에 경찰이 길을 막았어요")

## 멀거나 안 보이는 차는 두 번에 한 번씩 두 배의 시간으로 움직인다
var _beat := 0
func tick(dt0: float) -> void:
	life.tick(dt0)
	manage(dt0); _beat += 1; var i := 0
	for c in list:
		i += 1; var dt := dt0
		if c.mode == "traffic" and not c.mission and c.alarm <= 0 and c.grounded:
			var d := maxf(absf(c.x - game.px), absf(c.z - game.pz))
			if d > 90 or d > 30 and not game.on_screen(c.x, c.z):
				if (_beat + i) % 2: continue
				dt = dt0 * 2
		if c.alarm > 0:
			var ph := int(c.alarm * 2); c.alarm -= dt; if int(c.alarm * 2) != ph and ph % 2: Sfx.at("horn", Vector3(c.x, c.y + .6, c.z), .8, 1.15, 10)
		if c.slump > 0 and c != game.car: # 쓰러진 운전자: 가속 페달을 밟은 채 한쪽으로 흐른다
			c.slump -= dt; c.thr = .4; c.brake = 0; c.st = c.side * .22
			if c.slump <= 0 or c.hit_t > 0 and c.slump < 2.9: c.slump = 0; c.driver = false; c.mode = "park"
		elif not c.dead and c != game.car:
			match c.mode:
				"traffic": # 가까이 있지 않은 차는 두 번에 한 번만 생각한다. 그 사이에는 같은 핸들과 페달로 간다
					if c.mission or c.panic > 0 or absf(c.x - game.px) + absf(c.z - game.pz) < 22: drive_lane(c, dt)
					elif (_beat + i >> (1 if dt > dt0 else 0)) % 2 == 0: drive_lane(c, dt * 2)
				"flee": drive_lane(c, dt)
				"race": game.jobs.drive(c, dt)
				"goon": drive_police(c, dt)
				"police": rides.hunt(c, dt) if c.type == "patrol" else drive_police(c, dt)
				"cruise": rides.cruise(c, dt)
				_: c.thr = 0; c.brake = 0; c.st = 0
		if c.mode == "park" and absf(c.vx) + absf(c.vz) < .05 and c.grounded: c.hit_t -= dt; continue
		step(c, dt)
	collide_pairs()

# ---------- 그리기 ----------
var door := {} ## 지금 문이 열린 차 {c, v 타고 내리는 진행}
func _swing() -> void:
	if door.is_empty(): return
	var c = door.c; var v: Dictionary = door.v
	if not is_instance_valid(c) or c not in list or v.t >= v.end: # 닫힌 채로 되돌린다
		if is_instance_valid(c) and _skin.has(c.type): _skin[c.type].set_shader_parameter("door_car", -1.0)
		for m in _pane.values(): m.set_shader_parameter("door_car", -1.0)
		door = {}; return
	var d: Array = Doors.P[c.type]; var a: float = Doors.at(v)[1] * 1.05; var q := Vector4(a if v.side > 0 else 0.0, a if v.side < 0 else 0.0, d[0], d[4]); life.of(c); var id := Carlife.id(c)
	for m in [_skin[c.type], _pane.get(c.type, _glass)]: m.set_shader_parameter("swing", q); m.set_shader_parameter("door_car", id)
## 사람 p가 차 c의 side쪽(1 왼쪽, -1 오른쪽) 문으로 타거나 내린다. wait초 뒤에 시작
func ride_in(p, c: Car, side: float, out: bool, wait := 0.0) -> void:
	if not Doors.P.has(c.type): return
	p.via = {c = c, side = side, out = out, t = -wait, wait = wait, end = Doors.OUT if out else Doors.IN, x = p.x, y = p.y, z = p.z, yaw = p.yaw, shut = false}
	if door.is_empty() or p == game.me: door = {c = c, v = p.via}

func draw(night: float) -> void:
	var n := {}; var ns := {}; var wn := {}; var dn := {}; var bi := 0; var fi := 0; var eye: Vector3 = game.cam.global_position; var zoom: float = game.cam.fov / 65.0; var planes: Array[Plane] = game.cam.get_frustum()
	_beam_mat.albedo_color = Color("#ffeccb") * (night * .42); rides.begin(); life.begin(); game.me.ride = {}
	for t in TYPES: n[t] = [0, 0, 0, 0]; ns[t] = 0
	for k in _wh: wn[k] = [0, 0, 0]
	for k in DRIVERS: dn[k] = 0
	var tm := Time.get_ticks_msec(); var si := 0; _swing()
	for c in list:
		if ns[c.type] >= CAP: continue
		if not c.li: life.of(c)
		var o := Vector3(c.x, c.y, c.z); var away := eye.distance_to(o) * zoom; var seen := true; var mid := o + Vector3.UP
		for pl in planes: if pl.distance_to(mid) > 3.4: seen = false; break
		if not seen and away > 75: continue
		if c.spec.has("cls"):
			rides.draw(c, n[c.type], ns, wn, away, seen, night)
			if c.spec.cls == "air" and seen and si < CAP and c.agl < 70.0: var u := 1 - c.agl / 90.0; _blob.set_instance_transform(si, Transform3D(Basis(Vector3.UP, c.yaw) * Basis.from_scale(Vector3(4.5, 1, 8.5) * u), Vector3(c.x, maxf(Wings.floor_at(c.x, c.z, c.y), World.SEA) + .07, c.z))); si += 1
			if seen and c.spec.cls == "bike" and si < CAP: _blob.set_instance_transform(si, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis.from_scale(Vector3(1.0 if not c.down else 1.7, 1, c.spec.L * 1.3)), Vector3(c.x, City.ground(c.x, c.z, c.y) + .04, c.z))); si += 1
			if seen and night > .05 and c.driver and not c.dead and c.spec.cls == "bike" and bi < CAP: _beam.set_instance_transform(bi, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis.from_scale(Vector3(4.5, 1, 14)), Vector3(c.x, c.y + .09, c.z) + Basis(Vector3.UP, c.yaw) * Vector3(0, 0, 7.6))); bi += 1
			continue
		if c.spec.has("big"):
			if not seen: continue
			var G := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch); if si < CAP: _blob.set_instance_transform(si, Transform3D(G * Basis.from_scale(Vector3(4.3, 1, 14.0)), o + Vector3(0, .04, 0))); si += 1
			if night > .05 and c.driver and not c.dead and bi < CAP: _beam.set_instance_transform(bi, Transform3D(G * Basis.from_scale(Vector3(8, 1, 17)), o + G * Vector3(0, .09, 13.6))); bi += 1
			var who_: String = "hero" if c == game.car else DRIVERS[1 + absi(c.get_instance_id() % 60) % 4]; var db: int = dn[who_]; if (c.driver or c == game.car) and not c.dead and db < 24 and away < 60: _dr[who_].set_instance_transform(db, Transit._T(c) * Transform3D(Basis(), Vector3(info.bus.seat[0], info.bus.seat[1], info.bus.seat[2]))); _dr[who_].set_instance_custom_data(db, game.me.top if c == game.car else Color("#33475f")); dn[who_] = db + 1
			continue
		var b := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll + c.bank); var sag := Pursuit.lean(c) if c.flat else Vector2.ZERO; var T := Transform3D(b * Basis(Vector3.RIGHT, c.dive + sag.y) * Basis(Vector3.BACK, sag.x), o + Vector3(0, c.bob - .035 * int(c.mod.get("low", 0)), 0)); var pk := Rides.pack(c)
		if away < 75: var ks: int = ns[c.type]; ns[c.type] += 1; _ms[c.type].set_instance_transform(ks, T); _ms[c.type].set_instance_custom_data(ks, pk)
		if not seen: continue # 화면 밖의 차는 그림자만 남긴다
		var cnt: Array = n[c.type]; var lv := 0 if c == game.car or away < 9 else 1 if away < 26 else 2 if away < 62 else 3; if lv == 0 and cnt[0] >= 12: lv = 1
		var k: int = cnt[lv]; if k >= CAP: continue
		cnt[lv] = k + 1; var mm: Array = _mm[c.type][lv]; var far := lv > 1
		for m in mm: m.set_instance_transform(k, T); m.set_instance_custom_data(k, pk)
		var id := absi(c.get_instance_id() % 60); var on_: bool = c.driver or c == game.car; var col := c.color.darkened((1 - c.hp / c.spec.hp) * .2); col.a = ((3.0 if c.dead else 0.0 if not on_ else 0.0 if c.hush else 2.0 if c.brake > .1 or c.hand else 1.0) + Carlife.id(c)) / 4.0
		for m in mm: m.set_instance_color(k, col)
		if lv < 2: life.whip(c, T, away)
		if c == game.car: var sw: Array = info[c.type].sw; _skin[c.type].set_shader_parameter("mine", Carlife.id(c)); _skin[c.type].set_shader_parameter("helm", Vector4(sw[0], sw[1], sw[2], c.steer * 1.6)); _skin[c.type].set_shader_parameter("dial", Vector2(absf(c.speed()) / 55.0, c.rpm))
		var q0: Dictionary = info[c.type]; var base := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.bank); var wl := maxi(0, lv - 1); var wk: String = Rides.RIMS[int(c.mod.get("rim", 0))]; if wk == "": wk = q0.wheel
		var ws: MultiMesh = _wh[wk][wl]; var wc: Array = wn[wk]; var wi: int = wc[wl]; var rc := Color(Rides.RIMC[int(c.mod.get("rimc", 0))]); rc.a = Carlife.id(c) / 4.0; if not c.mod.is_empty(): rides.extras(c, T, col, away, night)
		if wi + 4 <= ws.instance_count:
			for q in 4: # 바깥이 +x인 바퀴 하나를 왼쪽은 그대로, 오른쪽은 돌려서 쓴다
				var left := q % 2 == 1; var wb := base * Basis(Vector3.UP, (-c.steer * .45 if q < 2 else 0.0) + (0.0 if left else PI)) * Basis(Vector3.RIGHT, c.spin if left else -c.spin)
				ws.set_instance_transform(wi + q, Transform3D(wb.scaled_local(Vector3.ONE * (q0.r / .335)), o + base * Vector3(q0.track if left else -q0.track, q0.r - (.055 if c.flat >> q & 1 else 0.0), q0.zf if q < 2 else q0.zr))); ws.set_instance_color(wi + q, rc)
			wc[wl] = wi + 4
		if on_ and not c.dead and not far and not (door.get("c") == c and door.v.t < door.v.end):
			var who: String = "hero" if c == game.car else DRIVERS[1 + id % 4]; var di: int = dn[who]
			if di < 24: _dr[who].set_instance_transform(di, T * Transform3D(Basis.from_scale(Vector3.ONE * (.92 if c.type == "sport" else 1.0)), Vector3(q0.seat[0], q0.seat[1], q0.seat[2]))); _dr[who].set_instance_custom_data(di, game.me.top if c == game.car else Color("#1d2f4d") if c.type == "police" else Color(SHIRT[id % SHIRT.size()])); dn[who] = di + 1
			if c == game.car: # 함께 탄 부하: 조수석, 뒷자리 둘
				var ab: Array = game.crew.aboard()
				for i in mini(3, ab.size()):
					var pk2: String = DRIVERS[1 + (1 if Crew.spec(ab[i])[7].long else 0) + 2 * (i % 2)]; var pi: int = dn[pk2]; if pi >= 24: continue
					_dr[pk2].set_instance_transform(pi, T * Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if i == 0 else .88)), Vector3(q0.seat[0] * (-1.0 if i < 2 else 1.0), q0.seat[1] - (.0 if i == 0 else .06), q0.seat[2] - (.0 if i == 0 else .6)))); _dr[pk2].set_instance_custom_data(pi, Color(Crew.spec(ab[i])[7].top)); dn[pk2] = pi + 1
		if si < CAP: _blob.set_instance_transform(si, Transform3D(base * Basis.from_scale(Vector3(c.spec.W * 1.75, 1, c.spec.L * 1.4)), Vector3(c.x, City.ground(c.x, c.z, c.y) + .04, c.z))); si += 1
		if night > .05 and c.driver and not c.dead and not c.hush and bi < CAP:
			_beam.set_instance_transform(bi, Transform3D(base * Basis.from_scale(Vector3(8, 1, 17)), o + base * Vector3(0, .09, c.spec.L / 2 + 8.2))); bi += 1
		if c.type == "police" and fi < 23:
			var on: bool = c.mode == "police" and game.stars > 0 and not c.dead; var ph := (tm / 130) % 2 == 0
			for sd in 2:
				_flash.set_instance_transform(fi, T * Transform3D(Basis.IDENTITY, Vector3(.36 if sd else -.36, c.spec.h + .095, 0)))
				_flash.set_instance_color(fi, (Color(3, .15, .1) if sd else Color(.15, .3, 3.2)) if on and (sd == 0) == ph else (Color(.5, .08, .06) if sd else Color(.06, .1, .5))); fi += 1
	for t in TYPES:
		for q in 4: for m in _mm[t][q]: m.visible_instance_count = n[t][q]
		_ms[t].visible_instance_count = ns[t]
	for k in _wh: for q in 3: _wh[k][q].visible_instance_count = wn[k][q]
	for k in DRIVERS: _dr[k].visible_instance_count = dn[k]
	rides.finish(night); life.finish(); _blob.visible_instance_count = si; _beam.visible_instance_count = bi; _flash.visible_instance_count = fi

## 달리는 차들의 전조등, 미등(멈출 때 더 밝게), 경광등
func lights(l: Array, night: float) -> void:
	var eye: Vector3 = game.cam.global_position; var hc := Lamps.rgb(Color("#ffeccb"), 4.2 * night); var rc := Vector3(1.0, .045, .02) * night; var ph := Time.get_ticks_msec() * .001 * TAU * 1.9; var near := []
	for c in list: if (c.driver or c == game.car) and not c.dead and not c.hush and not c.spec.has("cls") or c.driver and c.spec.get("cls") == "bike": var d := eye.distance_to(Vector3(c.x, c.y, c.z)); if d < 125: near.append([d, c])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for q in mini(near.size(), 24):
		var c = near[q][1]; var f := Vector3(sin(c.yaw), 0, cos(c.yaw)); var o := Vector3(c.x, c.y, c.z); var h: float = (c.spec.L / 2) if c.spec.has("L") else 1.0; var k := smoothstep(125, 95, near[q][0])
		if c != game.car: var a := o + f * (h + .1) + Vector3(0, .8, 0); l.append([a, 26.0, hc * k, c.y - 2.0, (f - Vector3(0, .085, 0)).normalized(), .87, a + f * 12, 13.5])
		var b := o - f * (h + .25) + Vector3(0, .75, 0); var stop: bool = c.brake > .1 or c.hand; l.append([b, 9.0 if stop else 6.0, rc * k * (5.0 if stop else 1.7), c.y - 1.5, (Vector3(0, -.15, 0) - f).normalized(), -.35, b, 8.5 if stop else 5.5])
		if c.type == "police" and c.mode == "police" and game.stars > 0: var s := sin(ph + q); var p := o + Vector3(0, c.spec.h + .5, 0); l.append([p, 20.0, (Vector3(1.0, .04, .02) if s > 0 else Vector3(.03, .12, 1.0)) * k * absf(s) * 7.0 * maxf(night, .15), -9999.0, Vector3.ZERO, -2.0, p, 19.0])
