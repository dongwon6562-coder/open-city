class_name Carlife
extends Node3D
## 살아 움직이는 자동차(1.5.16): 차마다 묻는 흙과 먼지, 빗물과 와이퍼, 깜빡이와 후진등, 흔들리는 안테나, 세차장.
## 셰이더에는 64 x 4 칸짜리 작은 표(그림)로 넘긴다. 줄의 뜻은 carlife.gdshaderinc에 적혀 있다. 칸 번호는 Car.li.no, 색의 알파에 실려 간다

class Life:
	var no := 0
	var mud := 0.0; var dust := 0.0; var tone := 0.0; var grime := 0.0 ## 진흙, 먼지, 흙 색(0 진흙, .5 풀물, 1 모래), 유리 때
	var fan := 0.0; var beads := 0.0; var ph := 0.0; var gap := 0.0; var wash := 0.0 ## 와이퍼가 닦은 자국, 유리의 빗물, 와이퍼 위상과 쉬는 시간, 워셔액으로 닦는 중
	var shed := 0.0; var ice := 0.0; var foam := 0.0; var note := 0.0 ## 벗겨진 눈, 유리에 쌓인 눈, 거품, 뒷유리의 손가락 글씨
	var sig := 0; var keep := 0.0; var l := 0.0; var r := 0.0; var flash := 0.0; var straight := 0.0 ## 깜빡이: 1 오른쪽, -1 왼쪽, 2 둘 다
	var bend := Vector2.ZERO; var bv := Vector2.ZERO; var was := Vector2.ZERO; var puff := 0.0
const N := 64; const ROWS := 4
const FAR := 70.0

var game; var _img: Image; var _tex: ImageTexture; var _buf := PackedFloat32Array(); var _whip: MultiMesh; var _nw := 0; var _beat := 0; var _clock := 0.0; var _tick := false; var _save := 0.0; var _skins := []
var say_t := 0.0 ## 더러운 차에 대한 한마디(habits.gd)가 쓰는 값은 level()

func setup(g, skins: Array) -> void:
	game = g; _buf.resize(N * ROWS * 4); _img = Image.create_from_data(N, ROWS, false, Image.FORMAT_RGBAF, _buf.to_byte_array()); _tex = ImageTexture.create_from_image(_img); _skins = skins
	for m: ShaderMaterial in skins: m.set_shader_parameter("carlife", _tex)
	var G := Geo.new(); G.body([[0.0, .016, .016, 0, 0], [.03, .015, .015, 0, 0], [.035, .0042, .0042, 0, 0], [.14, .0040, .0040, 0, 0], [.28, .0038, .0038, 0, 0], [.42, .0035, .0035, 0, 0], [.56, .0032, .0032, 0, 0], [.70, .0029, .0029, 0, 0], [.84, .0026, .0026, 0, 0], [.975, .0023, .0023, 0, 0], [.98, .0050, .0050, 0, 0], [1.0, .0044, .0044, 0, 0]], Color.WHITE, 2.0, 6)
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/whip.gdshader"); _whip = Geo.multi(self, G.mesh(m), 24, false, false); _whip.instance_count = 0; _whip.use_custom_data = true; _whip.instance_count = 24; _whip.visible_instance_count = 0
	_build()

## 앞유리와 와이퍼의 모양을 재질에 넘긴다(tools/cars/moving.gd가 재 둔 값)
static func shape(m: ShaderMaterial, q: Dictionary, t: String) -> void:
	if not q.has("wind"): return
	var v4 := func(a: Array) -> Vector4: return Vector4(a[0], a[1], a[2], a[3])
	m.set_shader_parameter("wind", v4.call(q.wind)); m.set_shader_parameter("bow", v4.call(q.bow)); m.set_shader_parameter("bow2", q.bow[4]); m.set_shader_parameter("wipe1", v4.call(q.wipe[0])); m.set_shader_parameter("wipe2", v4.call(q.wipe[1])); m.set_shader_parameter("rest", Vector2(q.rest[0], q.rest[1])); m.set_shader_parameter("axle", Vector2(q.zf, q.zr)); m.set_shader_parameter("amber", 0.0 if t == "sport" else 1.0)

## 차의 상태. 없으면 만든다: 내 차는 적어 둔 만큼, 거리의 차는 저마다 다르게 더럽다
func of(c: Cars.Car) -> Life:
	if c.li: return c.li
	var l := Life.new(); var used := PackedByteArray(); used.resize(N)
	for o: Cars.Car in game.cars.list: if o.li: used[o.li.no] = 1
	l.no = maxi(0, used.find(0)) if used.find(0) >= 0 else absi(c.get_instance_id()) % N; c.li = l; l.was = Vector2(c.vx, c.vz)
	var d = c.mod.get("dirt")
	if d is Array and d.size() >= 4: l.mud = clampf(float(d[0]), 0, 1); l.dust = clampf(float(d[1]), 0, 1); l.tone = clampf(float(d[2]), 0, 1); l.grime = clampf(float(d[3]), 0, 1)
	elif c.own < 0 and c.mode != "player":
		var k := .45 if c.type in ["taxi", "police", "armor"] else 1.0; var u := randf(); l.dust = (.04 + .55 * u * u * u + (.10 if c.type in ["truck", "van"] else 0.0)) * k; l.grime = l.dust * randf_range(.5, .9); l.tone = randf() * .3
		if World.wild(c.x, c.z, 2) > 100 or c.type == "truck" and randf() < .3: l.mud = randf_range(.1, .6) * k; l.dust = minf(1, l.dust + .25 * k)
		if game.weather.snow > .3: l.dust = minf(1, l.dust + .25 * k)
		l.fan = 1.0 if randf() < .6 else 0.0; l.note = 1.0 if l.dust > .42 and randf() < .5 else 0.0
	l.mud = .8; l.dust = .7; l.grime = .5; l.note = 1.0; l.beads = 1.0
	if c.mode == "park" and c.own < 0: l.ice = clampf(game.weather.snow * 1.1, 0, 1)
	else: l.shed = .5 * float(game.weather.snow > .1)
	return l
static func id(c: Cars.Car) -> float: return (c.li.no + .5) / 64.0
static func level(c: Cars.Car) -> float: return maxf(c.li.mud, c.li.dust * .8) if c.li else 0.0 ## 눈에 띄게 더러운 정도
static func clean(c: Cars.Car) -> void:
	if not c.li: return
	var l: Life = c.li; l.mud = 0; l.dust = 0; l.grime = 0; l.note = 0; l.shed = 1; l.ice = 0; l.fan = 0; c.mod.erase("dirt")
func blink(c: Cars.Car) -> void: of(c).flash = .62 ## 잠그거나 여는 소리와 함께 두 번 깜빡

func tick(dt: float) -> void:
	_beat += 1; _clock += dt; _wash(dt); var W = game.weather; var i := 0
	var on_ := fmod(_clock * 1.45, 1.0) < .52; if on_ != _tick: _tick = on_; var mc = game.car; if mc and mc.li and mc.li.sig != 0 and not mc.spec.has("big"): Sfx.play("tap", .10, 1.5 if on_ else 1.25)
	for c: Cars.Car in game.cars.list:
		i += 1; if c.spec.has("big") or c.spec.get("cls", "") in ["boat", "air"]: continue
		var mine: bool = c == game.car; var d := maxf(absf(c.x - game.px), absf(c.z - game.pz)); var l := of(c)
		if d > FAR and not mine: if (_beat + i) % 8 == 0: _soil(c, l, dt * 8, W); _signal(c, l, dt * 8, false); continue
		if mine or (_beat + i) % 4 == 0: _soil(c, l, dt if mine else dt * 4, W)
		_signal(c, l, dt, mine); _wiper(c, l, dt, W, mine)
		if d < 42: _sway(c, l, dt, mine)
	_save -= dt
	if _save <= 0 and game.car and game.car.li and not Rides.boat(game.car) and not Wings.air(game.car): # 차고에 있는 차는 더러운 채로 남는다
		_save = 1.0; var l: Life = game.car.li; game.car.mod["dirt"] = [snappedf(l.mud, .01), snappedf(l.dust, .01), snappedf(l.tone, .01), snappedf(l.grime, .01)]

# ---------- 흙과 먼지 ----------
func _soil(c: Cars.Car, l: Life, dt: float, W) -> void:
	var v := absf(c.speed()); var go := v * dt if c.grounded else 0.0; var wet: float = W.wet; var rain: float = W.rain if not game.me.inside or c != game.car else 0.0
	if c.on != Feel.ROAD and v > 1.5:
		var k: float = {Feel.DIRT: 1.0, Feel.GRASS: .55, Feel.SAND: .5}[c.on] * (1.6 if c.spun or c.skid else 1.0); var t: float = {Feel.DIRT: .0, Feel.GRASS: .42, Feel.SAND: 1.0}[c.on]
		var m := go * k * (.0042 if wet > .35 else .0009); var s := go * k * (.0006 if wet > .35 else .0022); l.tone = lerpf(l.tone, t, clampf((m + s) * 5, 0, 1)); l.mud = minf(1, l.mud + m); l.dust = minf(1, l.dust + s); l.grime = minf(.95, l.grime + (m + s) * .55)
	else:
		if wet > .3: l.mud = maxf(l.mud, minf(.16, l.mud + go * .0001)) # 젖은 길의 흙탕물
		l.dust = minf(1, l.dust + go * .00006); l.grime = minf(.95, l.grime + go * .00005); if W.snow > .25 and l.dust < .62: l.dust += go * .0004; l.grime += go * .00022 # 겨울 길의 염화칼슘
	if rain > .05: # 비는 먼지를 거의 씻지만 진흙은 덜 씻는다
		l.dust = move_toward(l.dust, minf(l.dust, .10), dt * rain * .011); l.mud = move_toward(l.mud, minf(l.mud, .22), dt * rain * .0035); l.grime = move_toward(l.grime, minf(l.grime, .04), dt * rain * .02); if l.dust < .3: l.note = 0
	var fall: float = W.snow
	if v > 5: l.shed = minf(1, l.shed + go * .0016); l.ice = maxf(0, l.ice - go * .004)
	elif fall > .2: l.shed = maxf(0, l.shed - dt * .010 * fall)
	if (c.driver or c == game.car) and not c.dead: l.ice = maxf(0, l.ice - dt * .04)
	elif fall > .2: l.ice = minf(.98, l.ice + dt * .012 * fall)
	else: l.ice = maxf(0, l.ice - dt * (.0006 + .01 * float(not W.winter)))

# ---------- 와이퍼 ----------
func _wiper(c: Cars.Car, l: Life, dt: float, W, mine: bool) -> void:
	var rain: float = W.rain; var on: bool = (c.driver or mine) and not c.dead and not c.hush; var fall: float = W.snow
	l.beads = move_toward(l.beads, 1.0, dt * (.35 if rain > .12 else .035))
	if mine and l.grime > .55 and l.wash <= 0 and l.fan < .5 and on and absf(c.speed()) < 30 and W.wet < .3: # 앞이 안 보이게 더러우면 워셔액을 뿌린다
		l.wash = 3.4; l.fan = 0; Sfx.play("swish", .25, 1.6); var F := Transform3D(Basis(Vector3.UP, c.yaw), Vector3(c.x, c.y, c.z)); var q: Dictionary = Cars.info[c.type]
		if q.has("wind"): for s in [-.3, .3]: for e in 4: game.puff(F * Vector3(s, q.wind[0] + .03 + e * .05, q.wind[1] + .05 - e * .1), Vector3(c.vx, .8, c.vz), .05, .35, .35, Color(.9, .95, 1.0, .35))
	l.wash -= dt; var want := on and (rain > .12 or fall > .15 or l.wash > 0)
	if l.ph <= 0 and not want: return
	var hard := clampf(maxf(rain, .5 if l.wash > 0 else 0.0), 0, 1); var w := 5.2 if hard > .8 else 4.4; l.gap = 0.0 if hard > .45 else 6.0 if fall > .15 else 7.5; var was := l.ph; l.ph += dt * w
	if was < 3.14 and l.ph >= 3.14: l.fan = minf(1, l.fan + (.45 if rain > .1 or l.wash > 0 else .25)); l.ice = maxf(0, l.ice - .25) # 위까지 쓸었다
	if mine and not c.dead and (was < .2 and l.ph >= .2 or was < 3.3 and l.ph >= 3.3): Sfx.play("cloth", .07 if game.opt.cabin else .035, 1.7 if was < 1 else 1.5)
	if l.ph >= TAU + l.gap: l.ph = 0.0 if not want else l.ph - TAU - l.gap
	elif l.ph >= TAU and not want: l.ph = 0.0
	if l.grime < .05: l.fan = maxf(l.fan, .0)

# ---------- 깜빡이 ----------
func _signal(c: Cars.Car, l: Life, dt: float, mine: bool) -> void:
	var on: bool = (c.driver or mine) and not c.dead and not c.hush; var s := 0
	if mine and on: # 천천히 가며 크게 꺾으면 켜지고, 바로 펴면 꺼진다
		var v := absf(c.speed()); if absf(c.steer) > .45 and v < 13 and v > .6 and not c.hand: l.keep += dt; if l.keep > .22: l.sig = 1 if c.steer > 0 else -1; l.straight = .9
		else: l.keep = 0; l.straight -= dt; if l.straight <= 0: l.sig = 0
		s = l.sig
	elif on and c.mode == "traffic" and c.panic <= 0: s = c.turn
	elif c.mission and c == game.wayside.ev.get("car") and game.wayside.ev.get("k", "") == "broken": s = 2 # 고장 나서 세워 둔 차
	if not mine: l.sig = s
	l.flash -= dt; var lit := fmod(_clock * 1.45 + (0.0 if mine else l.no * .37), 1.0) < .52; if l.flash > 0: s = 2; lit = fmod(l.flash, .31) > .14
	var k := minf(1, dt * 22); l.l = lerpf(l.l, (1.0 if lit else .01) if s == -1 or s == 2 else 0.0, k); l.r = lerpf(l.r, (1.0 if lit else .01) if s == 1 or s == 2 else 0.0, k)

# ---------- 안테나, 배기 김 ----------
func _sway(c: Cars.Car, l: Life, dt: float, mine: bool) -> void:
	var v := Vector2(c.vx, c.vz); var a := (v - l.was) / maxf(dt, .001); l.was = v; var f := c.fwd(); var q: Dictionary = Cars.info[c.type]
	var on: bool = (c.driver or mine) and not c.dead and not c.hush
	if on and absf(c.speed()) < 4 and game.weather.winter: # 추운 날 서 있는 차의 배기 김
		l.puff -= dt; if l.puff <= 0: l.puff = randf_range(.10, .2); var b: Vector2 = Vector2(c.x, c.z) - f * (c.spec.L * .5 - .05) + Vector2(f.y, -f.x) * c.spec.W * -.28; game.puff(Vector3(b.x, c.y + .28, b.y), Vector3(c.vx * .5 - f.x * .7 + game.weather.wind.x * .3, .22, c.vz * .5 - f.y * .7 + game.weather.wind.y * .3), .09, .75, 1.5, Color(.90, .92, .96, .20))
	if not q.has("whip"): return
	a = a.limit_length(60); var L: float = q.whip[3]; var ax := a.x * f.y - a.y * f.x; var az := a.dot(f); var sp := c.speed() # +x는 왼쪽
	var F := Vector2(-ax, -az) * 1.1 * L + Vector2(sin(_clock * 31 + l.no) * .5, sin(_clock * 23 + l.no * 2) * .7) * absf(sp) * .05 * L + Vector2(-c.rollv, -c.bobv * .5 - c.divev) * 6.0 * L
	if on: F += Vector2(sin(_clock * 61 + l.no), cos(_clock * 57)) * .28 * L # 엔진이 떠는 만큼
	F.y -= sp * absf(sp) * .012 * L; var K := 520.0 / (.35 + L); var h := minf(dt, .034) * .5
	for q_ in 2: l.bv += (F * 3.0 - l.bend * K - l.bv * 3.2) * h; l.bend += l.bv * h
	l.bend = l.bend.limit_length(L * .55)

func begin() -> void: _nw = 0
func whip(c: Cars.Car, T: Transform3D, away: float) -> void:
	var q: Dictionary = Cars.info[c.type]; if away > 42 or _nw >= 24 or not q.has("whip") or c.dead: return
	var w: Array = q.whip; _whip.set_instance_transform(_nw, T * Transform3D(Basis(Vector3.RIGHT, -.16), Vector3(w[0], w[1] - .004, w[2]))); _whip.set_instance_custom_data(_nw, Color(c.li.bend.x, c.li.bend.y, w[3], 1.0)); _nw += 1
func finish() -> void:
	_whip.visible_instance_count = _nw
	for c: Cars.Car in game.cars.list:
		if not c.li: continue
		var l: Life = c.li; var k := l.no * 4; var b := N * 4
		_buf[k] = l.mud; _buf[k + 1] = l.dust; _buf[k + 2] = l.tone; _buf[k + 3] = l.foam
		_buf[b + k] = l.l; _buf[b + k + 1] = l.r; _buf[b + k + 2] = 1.0 if (c.driver or c == game.car) and not c.dead and (c.speed() < -.35 or c.rev > 0) else 0.0; _buf[b + k + 3] = l.grime
		_buf[b * 2 + k] = l.ph; _buf[b * 2 + k + 1] = TAU + l.gap if l.ph > 0 else 0.0; _buf[b * 2 + k + 2] = l.beads; _buf[b * 2 + k + 3] = l.fan
		_buf[b * 3 + k] = l.shed; _buf[b * 3 + k + 1] = l.ice; _buf[b * 3 + k + 2] = l.note; _buf[b * 3 + k + 3] = l.beads
	_img.set_data(N, ROWS, false, Image.FORMAT_RGBAF, _buf.to_byte_array()); _tex.update(_img)

# ---------- 세차장 ----------
## 주유소 옆 기계 세차. 자리는 rural.gd의 _gas가 짓는 지붕 아래(주유소 가운데에서 왼쪽 BAY). 문틀 하나를 가까운 세차장에 옮겨 쓴다
const BAY := Vector2(-11.2, -1.6); const PRICE := 12; const TIME := 9.0
var wash := {} ## c, t, at, yaw
var _gate: Node3D; var _side := []; var _top: MeshInstance3D; var _stop := {}; var _look := 0.0; var _gz := -2.6
static func bay_at(s: Dictionary) -> Vector2: var f := Vector2(sin(s.a), cos(s.a)); return s.c + Vector2(f.y, -f.x) * BAY.x + f * BAY.y
func _build() -> void:
	_gate = Node3D.new(); add_child(_gate); _gate.visible = false; var m := Geo.mat(); var st := Color("#c9ced2"); var bl := Color("#1f5f9a")
	var G := Geo.new(); for x: float in [-1.75, 1.75]: G.box(x, .08, 0, .34, 3.05, .62, bl); G.box(x, .0, 0, .40, .14, .9, Color("#2a2e31")); G.box(x * .90, .5, .33, .05, 2.2, .05, st)
	G.box(0, 3.0, 0, 3.86, .46, .66, st); G.box(0, 3.09, .335, 2.3, .28, .02, bl); var b := MeshInstance3D.new(); b.mesh = G.mesh(m); _gate.add_child(b)
	var brush := func(h: float, r: float) -> ArrayMesh:
		var g := Geo.new(); g.body([[0.0, .05, .05, 0, 0], [h, .05, .05, 0, 0]], Color("#8a9094"), 2.0, 8)
		for q in 26: var a := q * TAU / 26; var d := Vector3(cos(a), 0, sin(a)); var n := Vector3(-d.z, 0, d.x); g.quad(d * (r + .05) * .5 + Vector3(0, h * .5, 0), d * (r - .05) * .5, Vector3(0, h * .47, 0), n, Color("#2b6fb3") if q % 3 else Color("#d9dde0")); g.quad(d * (r + .05) * .5 + Vector3(0, h * .5, 0), d * (r - .05) * .5, Vector3(0, -h * .47, 0), -n, Color("#2b6fb3") if q % 3 else Color("#d9dde0"))
		return g.mesh(Geo.mat({cull_mode = 2}))
	for s in 2: var e := MeshInstance3D.new(); e.mesh = brush.call(1.9, .40); _gate.add_child(e); _side.append(e)
	_top = MeshInstance3D.new(); _top.mesh = brush.call(2.3, .36); _gate.add_child(_top)
func _rest(k: float, sp: float) -> void: ## 솔의 자리: k 1이면 차에 닿는다
	for s in 2: _side[s].transform = Transform3D(Basis(Vector3.UP, _clock * sp * (1 if s else -1)), Vector3((1.42 - .16 * k) * (1 if s else -1), .25, 0))
func near() -> Dictionary: ## 내 차가 들어가 있는 세차장
	var c = game.car; if not c or c.dead or Rides.boat(c) or Wings.air(c) or c.spec.has("big") or game.me.inside or _stop.is_empty(): return {}
	var v := bay_at(_stop); return _stop if Vector2(c.x - v.x, c.z - v.y).length() < 3.0 and absf(c.speed()) < 3 else {}
func label() -> String:
	if wash: return "세차 그만두기"
	return "세차 $%d" % PRICE if game.state == "play" and game.stars == 0 and not near().is_empty() else ""
func use() -> void:
	if wash: _end(false); return
	var s := near(); if s.is_empty(): return
	if game.cash < PRICE: game.hud.toast("돈이 모자라요"); return
	game.cash -= PRICE; var c = game.car; wash = {c = c, t = 0.0, mud = of(c).mud, dust = of(c).dust, grime = of(c).grime}; Sfx.play("busair", .6); game.hud.toast("기계 세차를 시작해요")
func _end(done: bool) -> void:
	var c: Cars.Car = wash.c; if is_instance_valid(c) and c.li: c.li.foam = 0.0; if done: clean(c); c.li.beads = 1.0; game.hud.toast("차가 반짝반짝해졌어요"); Sfx.play("win", .45); game.save()
	wash = {}
func _wash(dt: float) -> void:
	_look -= dt
	if _look <= 0 and wash.is_empty():
		_look = .7; var best := 260.0; var was := _stop; _stop = {}
		for s in World.stops: if s.k == "gas": var d: float = s.c.distance_to(Vector2(game.px, game.pz)); if d < best: best = d; _stop = s
		_gate.visible = not _stop.is_empty() and not game.me.inside
		if _stop and _stop != was: _gz = -2.6; _rest(0, 0); _top.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(1.15, 2.72, 0))
	if _stop.is_empty(): return
	var v := bay_at(_stop); var F := Transform3D(Basis(Vector3.UP, _stop.a), Vector3(v.x, City.ground(v.x, v.y) + .02, v.y))
	if wash:
		var c: Cars.Car = wash.c; if not is_instance_valid(c) or c != game.car or c.dead or game.stars > 0: _end(false); return
		c.vx = 0; c.vz = 0; c.w = 0; c.thr = 0; c.brake = 0; wash.t += dt; var t: float = wash.t; var l := of(c); var z := -2.6
		if t < 3.5: z = lerpf(-2.6, 2.6, smoothstep(.3, 3.4, t)); l.foam = clampf((t - .5) / 2.6, 0, 1)
		elif t < 6.4: z = lerpf(2.6, -2.6, smoothstep(3.6, 6.3, t))
		else: z = lerpf(-2.6, 2.4, smoothstep(6.5, 8.8, t)); l.foam = 1 - clampf((t - 6.6) / 2.0, 0, 1)
		var k := clampf((t - 3.4) / 2.8, 0, 1); l.mud = wash.mud * (1 - k); l.dust = wash.dust * (1 - k); l.grime = wash.grime * (1 - k); l.beads = 1.0; l.ice = maxf(0, l.ice - dt); l.shed = minf(1, l.shed + dt * .5)
		_gz = z; var spin := 9.0 if t > 3.4 and t < 6.5 else 1.0; _rest(1.0 if t > 3.4 and t < 6.5 else 0.0, spin); var o := F.affine_inverse() * Vector3(c.x, c.y, c.z); var fz := (z - o.z) * (1.0 if cos(c.yaw - _stop.a) > 0 else -1.0); var h: float = c.spec.h * (.72 if absf(fz) > c.spec.L * .27 and c.type not in ["van", "armor"] else 1.0); if absf(fz) > c.spec.L * .5: h = .9
		var ty := lerpf(_top.position.y, minf(2.72, h + .34) if t > 3.4 and t < 6.5 else 2.72, minf(1, dt * 7)); _top.transform = Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.UP, _clock * spin), Vector3(1.15, ty, 0))
		if fmod(t, .07) < dt: for s in 3: var q := F * Vector3(randf_range(-1.5, 1.5), randf_range(.5, 2.8), z + randf_range(-.3, .3)); game.puff(q, F.basis * Vector3(randf_range(-.6, .6), randf_range(-2.4, -.4), randf_range(-.7, .7)), .07, .8, .55, Color(.88, .93, 1.0, .26))
		if fmod(t, .42) < dt: Sfx.play("swish" if spin < 5 else "splash", .22, randf_range(.7, 1.1) if spin < 5 else randf_range(1.3, 1.7))
		if t >= TIME: _end(true)
	_gate.transform = F * Transform3D(Basis(), Vector3(0, 0, _gz))
