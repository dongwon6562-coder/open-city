class_name Weather
extends Node3D
## 날씨: 맑음, 흐림, 비, 폭풍우, 안개. 하늘, 젖은 길, 미끄러움, 소리, 우산까지 함께 바뀐다

# 구름, 비, 안개, 어두움
const KINDS := {clear = [0.0, 0.0, 0.0], cloud = [.75, 0.0, .12], rain = [1.0, .65, .48], storm = [1.0, 1.0, .62], fog = [.55, 0.0, 1.0]}
const NAMES := {clear = "맑음", cloud = "흐림", rain = "비", storm = "폭풍우", fog = "안개"}
const FLOW := {clear = ["cloud", "cloud", "fog"], cloud = ["clear", "rain", "rain", "clear"], rain = ["cloud", "storm", "cloud"], storm = ["rain"], fog = ["clear", "cloud"]}

var game; var kind := "clear"; var left := 150.0; var cloud := 0.0; var rain := 0.0; var fog := 0.0; var wet := 0.0; var bolt := 0.0; var _bolt_t := 8.0; var _thunder := -1.0
var _drops: MeshInstance3D; var _rm: ShaderMaterial; var _eye := Vector3.ZERO; var _ev := Vector3.ZERO; var _seed := PackedVector3Array(); var _splash: MultiMesh

func setup(g) -> void:
	game = g
	var d := Geo.new()
	for i in 4200:
		var c := Color(randf(), randf(), randf(), randf()); var k := d.p.size()
		for e in [Vector2(-1, -.5), Vector2(1, -.5), Vector2(1, .5), Vector2(-1, .5)]: d.p.append(Vector3.ZERO); d.n.append(Vector3.UP); d.u.append(e); d.c.append(c)
		d.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	_rm = ShaderMaterial.new(); _rm.shader = load("res://scripts/rain.gdshader"); _drops = MeshInstance3D.new(); _drops.mesh = d.mesh(_rm); _drops.custom_aabb = AABB(Vector3.ONE * -20000, Vector3.ONE * 40000); _drops.cast_shadow = 0; _drops.visible = false; add_child(_drops)
	for i in 90: _seed.append(Vector3(randf(), randf(), randf()))
	var s := Geo.new(); s.flat(0, 0, 0, 1, 1, Color.WHITE)
	_splash = Geo.multi(self, s.mesh(Geo.mat({shading_mode = 0, transparency = 1, albedo_texture = City.tex("glow"), albedo_color = Color(.8, .88, .95, .4)})), 90, false, false); _splash.visible_instance_count = 0

func next() -> void:
	var o: Array = FLOW[kind]; set_kind(o[randi() % o.size()])
func set_kind(k: String, snap := false) -> void:
	kind = k; left = randf_range(100, 200) if k in ["clear", "cloud"] else randf_range(70, 130)
	if snap: cloud = KINDS[k][0]; rain = KINDS[k][1]; fog = KINDS[k][2]; wet = 1.0 if rain > 0 else 0.0
func grip() -> float: return 1 - .3 * wet

func tick(dt: float) -> void:
	if game.state == "play": left -= dt
	if left <= 0: next()
	var K: Array = KINDS[kind]; cloud = move_toward(cloud, K[0], dt * .09); rain = move_toward(rain, K[1] if cloud > .7 else 0.0, dt * .08); fog = move_toward(fog, K[2], dt * .06)
	wet = move_toward(wet, 1.0 if rain > .15 else 0.0, dt * (.09 if rain > .15 else .018))
	City.set_wet(wet)
	bolt = maxf(0, bolt - dt * 5)
	if kind == "storm" and rain > .7:
		_bolt_t -= dt
		if _bolt_t <= 0: _bolt_t = randf_range(6, 16); bolt = 1; _thunder = randf_range(.4, 2.2)
	if _thunder > 0:
		_thunder -= dt
		if _thunder <= 0: Sfx.play("thunder", randf_range(.6, 1), randf_range(.8, 1.1))
	RenderingServer.global_shader_parameter_set("rain_k", rain)
	var cv: Vector3 = (game.cam_pos - _eye) / maxf(dt, .001); _eye = game.cam_pos; _ev = _ev.lerp(cv.limit_length(22), 1 - exp(-6 * dt)) if cv.length() < 90 else Vector3.ZERO
	var n: float = 0.0 if game.me.inside else rain * [.35, .65, 1.0][game.quality]; _drops.visible = n > .01
	if _drops.visible:
		var t := Time.get_ticks_msec() * .001; _rm.set_shader_parameter("amount", n); _rm.set_shader_parameter("eye", _ev * .8); _rm.set_shader_parameter("wind", Vector3(1.2 + 3.0 * rain * rain, 0, .8))
		var m := int(90 * n); _splash.visible_instance_count = m
		for i in m:
			var life := fposmod(t * 2.6 + _seed[i].x * 7, 1.0); var k := floorf(t * 2.6 + _seed[i].x * 7); var x: float = game.px + (fposmod(sin(k * 12.9 + i * 78.2) * 437.5, 1) - .5) * 20; var z: float = game.pz + (fposmod(sin(k * 39.3 + i * 11.1) * 918.3, 1) - .5) * 20
			_splash.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (.05 + life * .3) * (1 - life * .4)), Vector3(x, City.ground(x, z) + .05, z)))
	else: _splash.visible_instance_count = 0
	Sfx.loop("rain", rain * .5 * (.6 if game.car else .3 if game.me.inside else 1.0)); Sfx.loop("raincar", rain * .45 if game.car else 0.0)
