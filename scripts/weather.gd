class_name Weather
extends Node3D
## 날씨: 맑음, 흐림, 비, 폭풍우, 안개, 그리고 겨울의 눈과 눈보라. 하늘, 젖은 길, 미끄러움, 소리, 우산까지 함께 바뀐다
## 계절(1.5.9): 가을 7일과 겨울 7일이 번갈아 온다(게임 시간). 메뉴에서 한 계절로 붙들어 둘 수 있다. 겨울에는 비 대신 눈이 오고, 온 눈은 겨울이 끝날 때까지 다 녹지 않는다

# 구름, 비, 안개, 어두움
const KINDS := {clear = [0.0, 0.0, 0.0], cloud = [.75, 0.0, .12], rain = [1.0, .65, .48], storm = [1.0, 1.0, .62], fog = [.55, 0.0, 1.0], snow = [.92, 0.0, .40], blizzard = [1.0, 0.0, .86]}
const FALL := {snow = .55, blizzard = 1.0}; const COLD := {rain = "snow", storm = "blizzard"}; const WARM := {snow = "rain", blizzard = "storm"}
const TERM := 168.0 ## 한 계절의 길이(게임 시간)
const NAMES := {clear = "맑음", cloud = "흐림", rain = "비", storm = "폭풍우", fog = "안개", snow = "눈", blizzard = "눈보라"}
const FLOW := {clear = ["cloud", "cloud", "fog"], cloud = ["clear", "rain", "rain", "clear"], rain = ["cloud", "storm", "cloud"], storm = ["rain"], fog = ["clear", "cloud"]}
const FLOW_W := {clear = ["cloud", "snow", "cloud"], cloud = ["snow", "snow", "clear"], snow = ["clear", "cloud", "blizzard", "clear"], blizzard = ["snow"], fog = ["snow", "clear"]}

var season := 0; var winter := false; var since := -1e9; var cover := 0.0; var snow := 0.0; var wind := Vector2(.6, .3); var prints: Prints; var plow: Plow ## season 0 저절로 1 겨울 2 가을, since 지금 계절이 시작된 때
var _flakes: MeshInstance3D; var _fm: ShaderMaterial; var _drift := Vector3.ZERO; var _sent := Vector2(-1, -1)
var game; var kind := "clear"; var left := 150.0; var cloud := 0.0; var rain := 0.0; var fog := 0.0; var wet := 0.0; var bolt := 0.0; var _bolt_t := 8.0; var _thunder := -1.0
var _drops: MeshInstance3D; var _rm: ShaderMaterial; var _eye := Vector3.ZERO; var _ev := Vector3.ZERO; var _seed := PackedVector3Array(); var _splash: MultiMesh

func setup(g) -> void:
	game = g
	var d := _many(2800)
	_rm = ShaderMaterial.new(); _rm.shader = load("res://scripts/rain.gdshader"); _drops = MeshInstance3D.new(); _drops.mesh = d.mesh(_rm); _drops.custom_aabb = AABB(Vector3.ONE * -20000, Vector3.ONE * 40000); _drops.cast_shadow = 0; _drops.visible = false; add_child(_drops)
	_fm = ShaderMaterial.new(); _fm.shader = load("res://scripts/snowfall.gdshader"); _flakes = MeshInstance3D.new(); _flakes.mesh = _many(9000).mesh(_fm); _flakes.custom_aabb = _drops.custom_aabb; _flakes.cast_shadow = 0; _flakes.visible = false; add_child(_flakes); prints = Prints.new(); add_child(prints); prints.setup(g); plow = Plow.new(); add_child(plow); plow.setup.call_deferred(g)
	for i in 90: _seed.append(Vector3(randf(), randf(), randf()))
	var s := Geo.new(); s.flat(0, 0, 0, 1, 1, Color.WHITE)
	_splash = Geo.multi(self, s.mesh(Geo.mat({shading_mode = 0, transparency = 1, albedo_texture = City.tex("glow"), albedo_color = Color(.8, .88, .95, .4)})), 90, false, false); _splash.visible_instance_count = 0

static func _many(n: int) -> Geo:
	var d := Geo.new()
	for i in n:
		var c := Color(randf(), randf(), randf(), randf()); var k := d.p.size()
		for e in [Vector2(-1, -.5), Vector2(1, -.5), Vector2(1, .5), Vector2(-1, .5)]: d.p.append(Vector3.ZERO); d.n.append(Vector3.UP); d.u.append(e); d.c.append(c)
		d.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	return d
func deep(x: float, z: float) -> bool: return cover > .25 and not game.me.inside and (World.sdf(x, z) > .2 or cover > .9) ## 밟으면 뽀드득 소리가 나는 자리
func gust() -> float: return 0.0 if game.me.inside else clampf(snow - .45, 0, 1) * (.5 if game.car else .9)
## 추운 날의 입김
var _bt := 0.0
func _breath(dt: float) -> void:
	_bt += dt
	if not winter or game.me.inside: return
	for p in game.people.list:
		if p.hidden or p.inside or p.ko or absf(p.x - game.px) > 13 or absf(p.z - game.pz) > 13: continue
		var T := 1.9 if p.speed > 3.5 else 3.2; var u := fmod(_bt + p.seed * 9.0, T); if u >= dt: continue
		var f := Vector3(sin(p.yaw), 0, cos(p.yaw)); var o := Vector3(p.x, p.y + 1.57 * p.size - p.duck * .5, p.z) + f * .17
		for q in 3: game.puff(o + f * .03 * q, f * (.55 + .2 * q) + Vector3(wind.x * .1, .10, wind.y * .1) + f * p.speed * .6, .045, .42, .9, Color(.95, .97, 1.0, .15))
func next() -> void:
	var o: Array = (FLOW_W if winter else FLOW).get(kind, ["clear"]); set_kind(o[randi() % o.size()])
func set_kind(k: String, snap := false) -> void:
	kind = k; left = randf_range(100, 200) if k in ["clear", "cloud"] else randf_range(70, 130)
	if snap: snow = FALL.get(k, 0.0); cover = maxf(cover, .85) if snow > 0 else cover
	if snap: cloud = KINDS[k][0]; rain = KINDS[k][1]; fog = KINDS[k][2]; wet = 1.0 if rain > 0 else 0.0
func grip() -> float: return 1 - .3 * wet
func like() -> String: return WARM.get(kind, kind) ## 비 오는 날만 되는 일은 눈 오는 날에도 된다
## 계절을 정한다. snap이면 쌓인 눈까지 바로
func turn(w: bool, snap := false) -> void:
	winter = w; since = game.clock
	if kind in (COLD if w else WARM): set_kind((COLD if w else WARM)[kind], snap)
	if snap: cover = .9 if w else 0.0
func pick(s: int) -> void: ## 메뉴: 저절로, 겨울, 가을
	season = s; if s: turn(s == 1, true)
func name_() -> String: return ("겨울  ·  " if winter else "") + NAMES[kind]
func pack() -> Dictionary: return {season = season, winter = winter, since = since, cover = cover}
func unpack(d: Dictionary) -> void:
	season = clampi(int(d.get("season", 0)), 0, 2); winter = bool(d.get("winter", true)); since = float(d.get("since", game.clock)); cover = clampf(float(d.get("cover", .9 if winter else 0.0)), 0, 1)

func tick(dt: float) -> void:
	if game.state == "play": left -= dt
	if left <= 0: next()
	if since < -1e8: since = game.clock - TERM + 48 # 새로 시작하면 이틀 뒤에 첫눈이 온다
	if season == 0 and game.clock - since > TERM and game.state == "play" and game.active < 0: turn(not winter); game.hud.toast("겨울이 왔어요" if winter else "눈이 녹고 가을이 왔어요")
	if winter and kind in COLD: set_kind(COLD[kind])
	var K: Array = KINDS[kind]; cloud = move_toward(cloud, K[0], dt * .09); rain = move_toward(rain, K[1] if cloud > .7 else 0.0, dt * .08); fog = move_toward(fog, K[2], dt * .06)
	snow = move_toward(snow, FALL.get(kind, 0.0) if cloud > .6 else 0.0, dt * .05)
	cover = move_toward(cover, 1.0, dt * snow * .012) if snow > .1 else move_toward(cover, .62 if winter else 0.0, dt * (.0012 if winter else .010) * (1.0 if cover > .62 or not winter else .0)) # 그친 뒤에는 조금 녹다 만다
	wind = wind.lerp(Vector2(1.0 + 5.5 * snow * snow, .5 + 2.2 * snow * snow) * (.8 + .4 * sin(Time.get_ticks_msec() * .0004)), 1 - exp(-dt))
	var damp := smoothstep(.02, .3, cover) * .55
	wet = maxf(damp, wet) if damp > 0 else wet
	wet = move_toward(wet, 1.0 if rain > .15 else damp, dt * (.09 if rain > .15 else .018))
	City.set_wet(wet); if game.lumen: game.lumen.wetness(wet, game.me != null and game.me.inside)
	bolt = maxf(0, bolt - dt * 5)
	if kind == "storm" and rain > .7:
		_bolt_t -= dt
		if _bolt_t <= 0: _bolt_t = randf_range(6, 16); bolt = 1; _thunder = randf_range(.4, 2.2)
	if _thunder > 0:
		_thunder -= dt
		if _thunder <= 0: Sfx.play("thunder", randf_range(.6, 1), randf_range(.8, 1.1))
	RenderingServer.global_shader_parameter_set("rain_k", rain)
	var sh := Vector2(0.0 if game.me.inside else snappedf(cover, .004), move_toward(maxf(_sent.y, 0), float(winter), 1.0 if _sent.y < 0 or cover > .5 else dt * .1))
	if sh != _sent: _sent = sh; RenderingServer.global_shader_parameter_set("snow_k", sh.x); RenderingServer.global_shader_parameter_set("winter_k", sh.y); City.set_snow(sh.x)
	Feel.snow = 0.0 if game.me.inside else cover; Closet.cold = winter; _breath(dt)
	if plow._m: plow.tick(dt)
	prints.tick(dt, game.cam_pos, cover, snow)
	var cv: Vector3 = (game.cam_pos - _eye) / maxf(dt, .001); _eye = game.cam_pos; _ev = _ev.lerp(cv.limit_length(22), 1 - exp(-6 * dt)) if cv.length() < 90 else Vector3.ZERO
	var n: float = 0.0 if game.me.inside else rain * [.35, .65, 1.0][game.quality]; _drops.visible = n > .01
	var fl: float = 0.0 if game.me.inside else snow * [.45, .75, 1.0][game.quality]; _flakes.visible = fl > .01
	if _flakes.visible: _drift += Vector3(wind.x, -1.6, wind.y) * dt; _fm.set_shader_parameter("amount", fl); _fm.set_shader_parameter("drift", _drift); _fm.set_shader_parameter("gale", wind); _fm.set_shader_parameter("eye", _ev * .8)
	if _drops.visible:
		var t := Time.get_ticks_msec() * .001; _rm.set_shader_parameter("amount", n); _rm.set_shader_parameter("eye", _ev * .8); _rm.set_shader_parameter("wind", Vector3(1.2 + 3.0 * rain * rain, 0, .8))
		var m := int(90 * n); _splash.visible_instance_count = m
		for i in m:
			var life := fposmod(t * 2.6 + _seed[i].x * 7, 1.0); var k := floorf(t * 2.6 + _seed[i].x * 7); var x: float = game.px + (fposmod(sin(k * 12.9 + i * 78.2) * 437.5, 1) - .5) * 20; var z: float = game.pz + (fposmod(sin(k * 39.3 + i * 11.1) * 918.3, 1) - .5) * 20
			_splash.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (.05 + life * .3) * (1 - life * .4)), Vector3(x, City.ground(x, z) + .05, z)))
	else: _splash.visible_instance_count = 0
	Sfx.loop("rain", rain * .5 * (.6 if game.car else .3 if game.me.inside else 1.0)); Sfx.loop("raincar", rain * .45 if game.car else 0.0)
