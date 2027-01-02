extends Node3D
## 게임 진행: 플레이어, 카메라, 시간, 수배, 미션, 저장

const SAVE := "user://save.json"
const SHOP_COST := 100

var cars: Cars
var people: People
var fight: Fight; var brawl: Brawl; var guns: Gunplay; var cover: Cover; var squad: Squad
var sights: Sights; var outdoors: Outdoors; var hoops: Hoops; var wayside: Wayside; var animals: Animals; var hunt: Hunt; var camp: Camp; var saddle: Saddle; var street: Street; var shops: Shops; var homes: Homes; var heist: Heist
var weather: Weather; var grime := Grime.new()
var jobs: Jobs
var law: Law
var rooms: Rooms
var folk: Folk; var estate: Estate; var crew: Crew; var ties: Ties; var turf: Turf; var chase: Chase; var metro: Metro; var tipsy := 0.0; var pursuit: Pursuit
var pick := false; var clock := 0.0; var brk: Cars.Car = null; var brk_t := 0.0
var hud: Hud
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var glow_map: Bounce; var lumen: Lumen
var sky: ShaderMaterial

var state := "title" # title, play, down
var me: People.Person
var car: Cars.Car = null
var px := 0.0; var pz := 0.0
var health := 100.0; var cash := 0; var moves: Moves; var wings: Wings; var relics: Relics; var guide: Guide; var hour := 16.9
var heat := 0.0; var stars := 0; var unseen := 0.0; var last_seen := Vector2.ZERO; var seen := false; var bust := 0.0
var cam_yaw := 0.0; var cam_turn := 0.0; var cam_pitch := .2; var cam_free := 0.0; var cam_dist := 5.0; var shake := 0.0; var cam_pos := Vector3.ZERO
var enter_t := 0.0; var down_t := 0.0; var down_why := ""; var hurt_t := 0.0; var fly_t := 0.0
var _lamp_t := 0.0; var _hid := []
var traffic_max := 15; var ped_max := 24
var meter: Meter; var feel: Feel; var quality := 2; var auto_quality := true; var _slow := 0.0; var _fps := 60.0
var sens := 1.0; var keep := Keep.new() ## 진행 지키기(keep.gd)
var opt := {aim = .6, flip = false, assist = 2, arrows = false, follow = true, radio = true, cabin = false, tips = true, stickup = false} ## 조작 설정
var _turn := Vector2.ZERO; var _off := Vector3.ZERO; var _was_tgt := Vector3.ZERO; var _was_car := false; var _back_t := 0.0; var _cy := 0.0; var _side := .42; var peek := 0.0 ## 카메라: 덜 돈 만큼, 타고 내릴 때 이어 주는 거리, 뒤로 간 시간, 부드러운 높이
var mv := Vector2.ZERO; var jump_t := 0.0; var board: Cars.Car = null; var board_t := 0.0 ## 걷는 속도, 미리 누른 점프, 타러 가는 차
var night := 0.0; var _env_t := 0.0

var story: Story; var missions: Array = []; var mi := 0; var active := -1; var timer := -1.0; var target = null; var npc: People.Person = null; var job := {} ## 미션(story.gd): 목록, 다음에 할 번호, 지금 하는 번호. 남은 시간, 가야 할 곳, 미션을 줄 사람, 부업
var way_pt = null; var gps_far := false ## 지도에서 직접 찍은 목적지
var gps := PackedVector2Array(); var gps_t := 0.0

var _mk := {}; var _pick: MultiMesh
var _fx := []; var _fxm: MultiMesh; var _skid: MultiMesh; var _skid_i := 0; var _skid_last := {}

var _warm: Node3D; var _warm_n := 0
func _ready() -> void:
	randomize()
	City.build(self)
	_environment(); _markers(); _effects()
	cam = Camera3D.new(); cam.far = 3600; cam.near = .15; add_child(cam); cam.current = true
	wings = Wings.new(); add_child(wings); cars = Cars.new(); add_child(cars); cars.setup(self)
	grime.game = self; people = People.new(); add_child(people); people.setup(self)
	fight = Fight.new(); add_child(fight); fight.setup(self); brawl = Brawl.new(); add_child(brawl); brawl.setup(self); guns = Gunplay.new(); add_child(guns); guns.setup(self); cover = Cover.new(); cover.game = self; add_child(cover); moves = Moves.new(); add_child(moves); moves.setup(self); squad = Squad.new(); squad.game = self; add_child(squad)
	weather = Weather.new(); add_child(weather); weather.setup(self)
	var layer := CanvasLayer.new(); add_child(layer); hud = Hud.new(); hud.game = self; layer.add_child(hud)
	me = people.make("player", Town.start.x, Town.start.y); me.yaw = Town.curb(Town.start)[1]
	px = me.x; pz = me.z
	law = Law.new(); add_child(law); law.setup(self)
	jobs = Jobs.new(); add_child(jobs); jobs.setup(self)
	pursuit = Pursuit.new(); add_child(pursuit); pursuit.setup(self); chase = Chase.new(); add_child(chase); chase.setup(self); crew = Crew.new(); add_child(crew); crew.setup(self); ties = Ties.new(); add_child(ties); ties.setup(self); turf = Turf.new(); add_child(turf); turf.setup(self); estate = Estate.new(); add_child(estate); estate.setup(self); shops = Shops.new(); add_child(shops); shops.setup(self)
	heist = Heist.new(); heist.game = self; add_child(heist); rooms = Rooms.new(); add_child(rooms); rooms.setup(self); metro = Metro.new(); add_child(metro); metro.setup(self); folk = Folk.new(); add_child(folk); folk.setup(self); homes = Homes.new(); add_child(homes); homes.setup(self); heist.setup(self)
	meter = Meter.new(); add_child(meter); meter.setup(self); feel = Feel.new(); add_child(feel); feel.setup(self); sights = Sights.new(); add_child(sights); sights.setup(self); outdoors = Outdoors.new(); add_child(outdoors); outdoors.setup(self); hoops = Hoops.new(); add_child(hoops); hoops.setup(self); wayside = Wayside.new(); add_child(wayside); wayside.setup(self); animals = Animals.new(); add_child(animals); animals.setup(self); hunt = Hunt.new(); add_child(hunt); hunt.setup(self); camp = Camp.new(); add_child(camp); camp.setup(self); saddle = Saddle.new(); add_child(saddle); saddle.setup(self); street = Street.new(); add_child(street); street.setup(self); relics = Relics.new(); add_child(relics); relics.setup(self); guide = Guide.new(); add_child(guide); guide.setup(self)
	keep.game = self; story = Story.new(); add_child(story); story.setup(self); load_save(); set_quality(quality); _set_env(); _spawn_npc(); if Geo.made != null: _show(false); _hold()

# ---------- 저장 ----------
func save() -> void:
	Keep.put(SAVE, JSON.stringify({v = 2, sky = weather.pack(), at = keep.at, cash = cash, clock = clock, story = story.pack(), hour = hour, found = City.pickups.filter(func(p): return p.got).map(func(p): return p.i), sound = Sfx.enabled, sens = sens, opt = opt, haptic = Sfx.haptic, quality = quality, auto = auto_quality, weather = weather.kind, shops = shops.pack(), folk = folk.pack(), grime = grime.pack()}), true)

func load_save() -> void:
	var d := Keep.load_(SAVE)
	if d.is_empty(): return
	fresh = int(d.get("cash", 0)) == 0 and d.get("story", {}).get("done", {}).is_empty() and d.get("story", {}).get("cp", {}).is_empty()
	clock = float(d.get("clock", 0)); cash = int(d.get("cash", 0)); hour = float(d.get("hour", 15.5)); Sfx.enabled = bool(d.get("sound", true)); sens = float(d.get("sens", 1)); var od: Dictionary = d.get("opt", {}); Sfx.haptic = bool(d.get("haptic", true)); Sfx.fm = 1 if od.get("radio", true) else 0
	for k in opt: if od.has(k): opt[k] = od[k]
	quality = clampi(int(d.get("quality", 2)), 0, 2); auto_quality = bool(d.get("auto", true)); shops.unpack(d.get("shops", {})); folk.unpack(d.get("folk", {})); if int(d.get("v", 1)) < 2: jobs.fresh() # 새 지도: 옛 코스의 기록은 지운다
	story.unpack(d.get("story", {})); health = shops.max_hp
	weather.unpack(d.get("sky", {})); grime.unpack(d.get("grime"))
	if Weather.KINDS.has(d.get("weather", "")): weather.set_kind(d.weather, true)
	if not fresh and meter.loop < 2: keep.unpack(d.get("at")) # 켜자마자 두 번 잇달아 꺼진 자리에서는 잇지 않는다
	for i in d.get("found", []): if int(i) < City.pickups.size(): City.pickups[int(i)].got = true

func reset_save() -> void:
	cash = 0; hour = 15.5; shops.wipe(); folk.mem = {}; folk.away = {}; tipsy = 0
	for p in City.pickups: p.got = false
	jobs.stop(); story.fresh(); clear_stars(); respawn(Town.start); keep.at = {}; save()

func found() -> int: return City.pickups.filter(func(p): return p.got).size()

# ---------- 환경 ----------
func _environment() -> void:
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1 = .2; sun.directional_shadow_blend_splits = true; sun.directional_shadow_max_distance = 130; sun.shadow_bias = .06; sun.shadow_normal_bias = 1.6; sun.shadow_opacity = .92; add_child(sun)
	env = Environment.new(); env.background_mode = Environment.BG_SKY
	sky = ShaderMaterial.new(); sky.shader = load("res://scripts/sky.gdshader"); sky.set_shader_parameter("clouds", City.tex("cloud"))
	var s := Sky.new(); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = .45; # 하늘 쪽 면은 푸르고 땅 쪽 면은 어둡게
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.4; env.tonemap_agx_contrast = 1.45 # 사진기처럼 밝은 곳이 부드럽게 바랜다
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 60; env.fog_depth_end = 620; env.fog_depth_curve = 1.1; env.fog_density = .85; env.fog_sky_affect = 0; env.fog_light_energy = 1; env.fog_sun_scatter = .12; env.fog_aerial_perspective = .55
	env.glow_enabled = true; env.glow_intensity = .6; env.glow_bloom = .04; env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); glow_map = Bounce.new(); add_child(glow_map); lumen = Lumen.new(); add_child(lumen)

# 시각, 하늘 위, 지평선, 해 색, 해 세기, 주변광 색, 주변광 세기, 밤 정도
const DAY := [
	[0.0, "#060a18", "#10172a", "#a9bcec", .24, "#6a769c", .62, 1.0],
	[5.0, "#101a3c", "#3a3f60", "#a9bcec", .24, "#767f9f", .62, 1.0],
	[6.3, "#33548f", "#e8a585", "#ffa468", .9, "#a59cb8", .55, .45],
	[7.6, "#3f7cba", "#dccbb4", "#ffd2a0", 1.9, "#aec2e0", .85, 0.0],
	[12.5, "#2b6bb4", "#b9d0e0", "#fff1de", 2.3, "#a9c2e2", .92, 0.0],
	[16.5, "#3572b2", "#cfd0c8", "#ffdcb0", 2.2, "#aec0de", .92, 0.0],
	[18.0, "#40659a", "#f0b684", "#ffa866", 1.9, "#a3a8cc", .75, .25],
	[19.0, "#263c60", "#b88874", "#ff8a58", .5, "#75739f", .48, .8],
	[20.2, "#0a1126", "#1f2540", "#a9bcec", .24, "#6a769c", .62, 1.0],
	[24.0, "#060a18", "#10172a", "#a9bcec", .24, "#6a769c", .62, 1.0]]

func _set_env() -> void:
	var i := 0
	while DAY[i + 1][0] < hour: i += 1
	var a: Array = DAY[i]; var b: Array = DAY[i + 1]; var t: float = (hour - a[0]) / (b[0] - a[0])
	var c := func(k: int) -> Color: return Color(a[k]).lerp(Color(b[k]), t)
	night = lerpf(a[7], b[7], t)
	var day := hour > 5.6 and hour < 19.6; var ang := (hour - 5.6) / 14.0 * PI
	var dir := Vector3(cos(ang) * .85, maxf(sin(ang) * .95, .13), .5).normalized() if day else Vector3(-.5, .52, .45).normalized()
	sun.look_at_from_position(dir * 100, Vector3.ZERO); sun.light_color = c.call(3); sun.light_energy = lerpf(a[4], b[4], t)
	env.ambient_light_color = c.call(5); env.ambient_light_energy = lerpf(a[6], b[6], t)
	var lit := 1 - night; sun.light_energy *= 1 + .85 * lit; env.ambient_light_energy *= 1 - .22 * lit; env.ambient_light_color = env.ambient_light_color.lerp(Color(.55, .72, 1.0), .32 * lit) # 낮: 햇빛은 세고 그늘은 하늘빛으로 푸르고 어둡게
	env.tonemap_agx_contrast = lerpf(1.42, 1.47, lit); env.adjustment_saturation = lerpf(1.14, 1.2, lit)
	var hz: Color = c.call(2)
	env.fog_light_color = hz
	sky.set_shader_parameter("top", c.call(1)); sky.set_shader_parameter("horizon", hz); sky.set_shader_parameter("sun_col", c.call(3) if day else Color("#cfd9ff")); sky.set_shader_parameter("sun_dir", dir); sky.set_shader_parameter("stars", night); sky.set_shader_parameter("drift", hour * .4)
	var cl := weather.cloud; var fg := weather.fog; var grey := Color(.60, .635, .68).lerp(Color(.075, .078, .10), night)
	var tp: Color = c.call(1).lerp(grey * .75, cl * .85); hz = hz.lerp(grey, maxf(cl * .8, fg * .9)); sun.light_energy *= 1 - .82 * cl; sun.shadow_opacity = 1 - .72 * smoothstep(.55, .95, cl); sun.light_color = sun.light_color.lerp(Color.WHITE, cl * .6); env.ambient_light_color = env.ambient_light_color.lerp(Color(.8, .85, .95), cl * .5); env.ambient_light_energy *= 1 + cl * .55 * (1 - night)
	if me and me.inside: env.ambient_light_color = Color("#e8e4da"); env.ambient_light_energy = .36; sun.light_energy = 0
	env.ambient_light_sky_contribution = 0.0 if me and me.inside else .45
	RenderingServer.global_shader_parameter_set("indoor_k", float(me != null and me.inside))
	env.fog_light_color = hz; env.fog_depth_begin = lerpf(60, 6, fg); env.fog_depth_end = lerpf(2300 + minf(City.lift, 400.0) * 6.0, 120, fg); env.fog_density = lerpf(.78, .97, fg); env.fog_depth_curve = lerpf(1.1, .75, fg)
	sky.set_shader_parameter("top", tp.lerp(hz, fg * .8)); sky.set_shader_parameter("horizon", hz); sky.set_shader_parameter("cloud", cl); sky.set_shader_parameter("stars", smoothstep(.7, 1.0, night) * (1 - maxf(cl, fg))); sky.set_shader_parameter("night", night); sky.set_shader_parameter("city", lerpf(1.0, .12, smoothstep(1300, 3200, maxf(absf(px), absf(pz))))) # 도시에서는 불빛이 하늘에 번져 별이 적다
	lumen.air(dir.y, cl, fg, moves != null and bool(moves.eye)); glow_map.aim(dir, sun.light_color, sun.light_energy * float(day)); City.set_night(night)
	if moves and moves.eye: var w := Color(.10, .37, .40).lerp(Color(.012, .045, .06), night); env.fog_light_color = w; env.fog_depth_begin = .5; env.fog_depth_end = 26; env.fog_density = 1.0; env.fog_depth_curve = .75; env.fog_sky_affect = 1.0; env.fog_aerial_perspective = 0.0; env.fog_sun_scatter = 0.0; sun.light_energy *= .45 # 물속은 몇 걸음 앞만 보인다
	else: env.fog_sky_affect = 0.0; env.fog_aerial_perspective = lerpf(.55, 1.0, clampf(City.lift / 120.0, 0, 1)); env.fog_sun_scatter = .12 # 하늘에서는 먼 바다의 안개가 그 뒤 하늘과 같은 색이라야 띠가 지지 않는다
	for e in [["sky_top", tp.lerp(hz, fg * .8)], ["sky_hor", hz]]: var q: Color = e[1].srgb_to_linear(); RenderingServer.global_shader_parameter_set(e[0], Vector3(q.r, q.g, q.b))

## 밤: 가까운 가로등 몇 개와 내 차 전조등만 진짜 빛으로 켠다
var snap_eye := true ## 자리를 옮긴 직후에는 밝기를 바로 맞춘다
func _lights(dt: float) -> void:
	# 눈이 익듯이: 높은 건물 사이에서는 조금 밝게, 탁 트인 곳에서는 조금 어둡게
	var o := 0.0
	for v in [Vector2.ZERO, Vector2(18, 0), Vector2(-18, 0), Vector2(0, 18), Vector2(0, -18)]: o += World.sky_open(px + v.x, pz + v.y) * .2
	var cv: float = 0.0 if me.inside else weather.cover; var ex := lerpf(lerpf(1.95, .67, smoothstep(.3, .9, o)), 1.5, night) * (1.0 - lerpf(.38, .30, smoothstep(.25, .8, o)) * cv * (1.0 - night) * (1.0 - .45 * weather.cloud)); env.tonemap_exposure = ex if snap_eye else lerpf(env.tonemap_exposure, ex, 1 - exp(-1.3 * dt)); env.glow_hdr_threshold = 1.0 + 1.5 * cv * (1.0 - night); snap_eye = false
	if weather.bolt > 0: env.background_energy_multiplier = 1 + weather.bolt * 3; env.ambient_light_energy = 1.6 * weather.bolt + .5
	elif env.background_energy_multiplier > 1: env.background_energy_multiplier = 1; _set_env()
	for p in _hid: City._set_prop(p)
	_hid.clear()
	for p in City.lamp_props: # 카메라 바로 앞을 가리는 가로등은 잠깐 숨긴다
		if absf(p.pos.x - cam_pos.x) < 2.6 and absf(p.pos.z - cam_pos.z) < 2.6 and state == "play" and not p.tilt and p.mms.size(): p.mms[0].set_instance_transform(p.idx, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0))); _hid.append(p)
	if Geo.made != null: _warm_up()
	var on := night > .2; var o3 := Vector3(px, 0, pz)
	if story and story.rim: Lamps.head(true, story.rim[0], story.rim[1], story.rim[2], 12.0) # 대화 장면의 뒷빛
	elif on and car != null and not car.dead: var f := Vector3(sin(car.yaw), 0, cos(car.yaw)); Lamps.head(true, Vector3(car.x, car.y + .75, car.z) + f * (car.spec.L / 2 + .1), (f - Vector3(0, .07, 0)).normalized(), 5.0 * night)
	elif on and moves and moves.eye and me: Lamps.head(true, Vector3(me.x + sin(me.yaw) * .35, me.y + 1.05, me.z + cos(me.yaw) * .35), (-cam.global_basis.z + Vector3(0, -.06, 0)).normalized(), 9.0 * night) # 이마에 단 손전등: 보는 쪽을 비춘다
	else: Lamps.head(false)
	var out_ := me != null and not me.inside; var dyn := []
	if out_:
		if on: cars.lights(dyn, night)
		hoops.lights(dyn, o3); outdoors.lights(dyn, o3)
	Lamps.clock += dt; if on: City.screen_clock(Lamps.clock)
	Lamps.tick(dt, night if on else 0.0, cam.global_position, -cam.global_basis.z, out_, dyn, weather.wet, _shades() if on and out_ and quality > 0 else [])

## 밤에 그림자를 드리울 가까운 사람과 차
## 풀을 밟고 지나가는 것: 사람, 짐승, 차
func _tread(dt: float) -> void:
	var l := []; var R := Tread.REACH
	for p in people.list: if not p.hidden and not p.inside and absf(p.x - cam_pos.x) < R and absf(p.z - cam_pos.z) < R: l.append([Vector3(p.x, p.y, p.z), p.yaw, .22, .22 if p.down <= 0 else .8, .85])
	for b in animals.list: if not b.gone and b.k != Animals.DOG and absf(b.x - cam_pos.x) < R and absf(b.z - cam_pos.z) < R: l.append([Vector3(b.x, b.y, b.z), b.yaw, .25, .6, .8])
	for c in cars.list: if absf(c.x - cam_pos.x) < R and absf(c.z - cam_pos.z) < R: l.append([Vector3(c.x, c.y, c.z), c.yaw, float(c.spec.get("W", 1.8)) / 2, float(c.spec.get("L", 4.4)) / 2, 1.0])
	Tread.tick(dt, cam_pos, l)
func _shades() -> Array:
	var l := []; var eye := cam.global_position; var f := -cam.global_basis.z
	for p in people.list:
		if p.hidden or p.down > 0 or p.inside: continue
		var v := Vector3(p.x, p.y, p.z); var d := eye.distance_to(v); if d < 45 and (v - eye).dot(f) > -6: l.append([v, 1.76 - p.duck * .6, Vector3.ZERO, 5.5, 0.0, d])
	for c in cars.list:
		var v := Vector3(c.x, c.y, c.z); var d := eye.distance_to(v); if d < 60 and (v - eye).dot(f) > -9: var s: Dictionary = c.spec; l.append([v, float(s.get("h", 1.4)) * .96, Vector3(sin(c.yaw), cos(c.yaw), float(s.get("W", 1.0)) / 2 - .04), 7.5, float(s.get("L", 2.2)) / 2 - .06, d * .7])
	l.sort_custom(func(a, b): return a[5] < b[5]); return l.slice(0, 48)

## 폰이 메모리가 모자란다고 알려 왔다. 그냥 두면 앱을 꺼 버리므로 먼저 저장하고, 안 보이는 것부터 치운다
var _shed := -1e9
func low_memory() -> void:
	var t := Time.get_ticks_msec() / 1000.0; if t - _shed < 8 or ready_k < 1: return
	_shed = t; if state == "play": save()
	rooms.shed(); City.tighten(); if auto_quality and quality > 0: set_quality(quality - 1)
func set_quality(q: int) -> void:
	quality = q; var v := get_viewport()
	RenderingServer.global_shader_parameter_set("detail_k", [.25, .6, 1.0][q])
	v.scaling_3d_scale = [.55, .7, .85][q]; sun.shadow_enabled = q > 0; env.glow_enabled = q > 0
	v.msaa_3d = Viewport.MSAA_2X if q > 0 else Viewport.MSAA_DISABLED; lumen.tune(q, v)
	traffic_max = [9, 12, 15][q]; ped_max = [14, 18, 24][q]

# ---------- 표시와 효과 ----------
func make_marker(col: Color) -> Node3D:
	var n := Node3D.new(); add_child(n)
	var g := Geo.new()
	for q in 24:
		var a := TAU * q / 24; var b := TAU * (q + 1) / 24; var va := Vector3(cos(a), 0, sin(a)); var vb := Vector3(cos(b), 0, sin(b)); var k := g.p.size()
		for v in [va, vb, vb + Vector3.UP, va + Vector3.UP]: g.p.append(v); g.n.append(va); g.u.append(Vector2.ZERO); g.c.append(Color(1, 1, 1, .55 if v.y < .5 else 0.0))
		g.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var m := MeshInstance3D.new(); m.mesh = g.mesh(Geo.mat({shading_mode = 0, transparency = 1, cull_mode = 2, albedo_color = col, disable_fog = true})); m.scale = Vector3(1.7, 2.2, 1.7); m.cast_shadow = 0; m.name = "ring"; n.add_child(m)
	var d := Geo.new(); d.body([[0, .01, .01], [.5, .34, .34], [1.0, .01, .01]], Color.WHITE, 1.2, 4)
	var dm := MeshInstance3D.new(); dm.mesh = d.mesh(Geo.mat({shading_mode = 0, albedo_color = col * 1.3, disable_fog = true})); dm.position.y = 2.9; dm.cast_shadow = 0; dm.name = "gem"; n.add_child(dm)
	n.visible = false; return n

func _markers() -> void:
	for e in [["mission", "#ffc22e"], ["target", "#3fe0c0"]] + range(Town.garages.size()).map(func(i): return ["shop%d" % i, "#5aa9ff"]): _mk[e[0]] = make_marker(Color(e[1]))
	for i in Town.garages.size(): var v: Vector2 = Town.garages[i]; _mk["shop%d" % i].position = Vector3(v.x, City.ground(v.x, v.y) + .02, v.y); _mk["shop%d" % i].visible = true
	var pg := Geo.new(); pg.body([[0, .3, .3], [.35, .42, .42], [.8, .12, .12], [1.2, .1, .1]], Color("#ff6a3d"), 2.2, 10); pg.body([[1.15, .1, .1], [1.3, .17, .17], [1.48, .05, .05]], Color("#fff3b8"), 2, 8)
	_pick = Geo.multi(self, pg.mesh(Geo.mat({emission_enabled = true, emission = Color("#ff7a3a"), emission_energy_multiplier = .6})), 20, false, false)

func near_marker(x: float, z: float) -> bool:
	for s in Town.garages: if s.distance_to(Vector2(x, z)) < 13: return true
	return (target != null and target.distance_to(Vector2(x, z)) < 10) or (mi < missions.size() and missions[mi].at.distance_to(Vector2(x, z)) < 9)

func _effects() -> void:
	var g := Geo.new(); g.quad(Vector3.ZERO, Vector3(.5, 0, 0), Vector3(0, .5, 0), Vector3.BACK, Color.WHITE)
	_fxm = Geo.multi(self, g.mesh(Geo.mat({shading_mode = 0, transparency = 1, albedo_texture = City.tex("glow"), billboard_mode = 1, billboard_keep_scale = true})), 160, true, false)
	var s := Geo.new(); s.flat(0, 0, 0, 1, 1, Color(.05, .05, .06, .55))
	_skid = Geo.multi(self, s.mesh(Geo.mat({shading_mode = 0, transparency = 1, render_priority = -1})), 360, false, false)
	var bl := Geo.new(); bl.flat(0, 0, 0, 1, 1, Color(.3, .005, .005, .85))
	_stain = Geo.multi(self, bl.mesh(Geo.mat({shading_mode = 0, transparency = 1, albedo_texture = City.tex("glow"), render_priority = -1})), 60, false, false)
	for i in 60: _stain.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))
	for i in 360: _skid.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)))

var _stain: MultiMesh; var _stain_i := 0
func stain(x: float, z: float, r: float) -> void:
	_stain.set_instance_transform(_stain_i, Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3(r * randf_range(1.2, 2.2), 1, r * 1.6)), Vector3(x, (me.base if me.inside else City.ground(x, z)) + .045, z))); _stain_i = (_stain_i + 1) % 60

func splash(x: float, z: float) -> void:
	for q in 16: puff(Vector3(x, World.SEA, z), Vector3(randf() - .5, randf() * 1.6, randf() - .5) * 8, 1.2, 2.0, .9, Color(.8, .9, .95, .6))
	Sfx.play("crash", .5, .6)

func puff(p: Vector3, v: Vector3, size: float, grow: float, life: float, col: Color) -> void:
	if _fx.size() < 160: _fx.append([p, v, size, grow, life, life, col])

func sparks(c: Cars.Car, v: float) -> void:
	if Vector2(c.x - px, c.z - pz).length() > 60: return
	for q in 3: pursuit.spark(Vector3(c.x, c.y + .55, c.z) + Vector3(randf() - .5, 0, randf() - .5) * 2.2, Vector3(c.vx, 0, c.vz) * .4, mini(8, int(v / 2.4)), 9.0)

## 유리 조각이 튄다. side 1 앞, -1 뒤
func shatter(c: Cars.Car, side: float) -> void:
	if Vector2(c.x - px, c.z - pz).length() > 60: return
	var f := c.fwd() * side
	for i in 14: puff(Vector3(c.x + f.x * 1.4, c.y + 1.1, c.z + f.y * 1.4) + Vector3(randf() - .5, randf() * .3, randf() - .5) * 1.4, Vector3(f.x * 3 + c.vx * .4 + (randf() - .5) * 5, randf() * 3 - 2.2, f.y * 3 + c.vz * .4 + (randf() - .5) * 5), .07 + randf() * .06, 0, .7, Color(1.1, 1.25, 1.3, .9))

func _tick_fx(dt: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		var f: Array = _fx[i]; f[4] -= dt; f[0] += f[1] * dt; f[1] *= 1 - dt; f[2] += f[3] * dt
		if f[4] <= 0: _fx.remove_at(i)
	for i in _fx.size():
		var f: Array = _fx[i]; var c: Color = f[6]; c.a *= clampf(f[4] / f[5], 0, 1)
		_fxm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * f[2]), f[0])); _fxm.set_instance_color(i, c)
	_fxm.visible_instance_count = _fx.size()
	if _skid_last.size() > 200: _skid_last.clear() # 사라진 차의 자국 기록이 쌓이지 않게
	for c in cars.list:
		if Rides.boat(c): if absf(c.x - px) < 190 and absf(c.z - pz) < 190: cars.rides.wake(c, dt)
		if absf(c.x - px) > 70 or absf(c.z - pz) > 70: continue
		if c.boost: var bf := c.fwd(); for q in 2: puff(Vector3(c.x - bf.x * c.spec.L * .52 - bf.y * .3 * (q * 2 - 1), c.y + .3, c.z - bf.y * c.spec.L * .52 + bf.x * .3 * (q * 2 - 1)), Vector3(c.vx, 0, c.vz) * .8 - Vector3(bf.x, 0, bf.y) * 3, .24, -.8, .12, Color(.5, 1.2, 3.2, .9))
		var f := c.fwd(); var nose := Vector3(c.x + f.x * c.spec.L * .38, c.y + .9, c.z + f.y * c.spec.L * .38)
		if c.dead and c.burn < 14:
			if randf() < dt * 26: puff(nose + Vector3(randf() - .5, 0, randf() - .5), Vector3(0, 2.6, 0), .9, .6, .5, Color(2.6, 1.1, .25, .8))
			if randf() < dt * 12: puff(nose + Vector3(0, .8, 0), Vector3(randf() - .5, 2.8, randf() - .5), 1.1, 1.6, 1.9, Color(.08, .08, .08, .6))
		elif c.hp < c.spec.hp * .4 and randf() < dt * 9: puff(nose, Vector3(0, 1.8, 0), .5, 1.2, 1.3, Color(.75, .75, .75, .4))
		if c.skid and c.grounded:
			for s in [-1, 1]:
				var w := Vector3(c.x - f.x * c.spec.L * .3 - f.y * s * c.spec.W * .4, c.y + .035, c.z - f.y * c.spec.L * .3 + f.x * s * c.spec.W * .4); var k := "%d%d" % [c.get_instance_id(), s]
				if _skid_last.has(k):
					var d: Vector3 = w - _skid_last[k]; var l := d.length()
					if l > .5:
						if l < 2.5: _skid.set_instance_transform(_skid_i, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis.from_scale(Vector3(.2, 1, l + .05)), (w + _skid_last[k]) / 2)); _skid_i = (_skid_i + 1) % 360
						_skid_last[k] = w
				else: _skid_last[k] = w
				if randf() < dt * 14: puff(w + Vector3(0, .2, 0), Vector3(0, .7, 0), .5, 1.8, .7, Color(.85, .85, .85, .28))

# ---------- 카메라 ----------
func on_screen(x: float, z: float) -> bool: return cam.is_position_in_frustum(Vector3(x, 1.2, z)) and Vector2(x - cam_pos.x, z - cam_pos.z).length() < 330

func _camera(dt: float) -> void:
	if state == "title":
		fly_t += dt; var a := 2.32 + sin(fly_t * .035) * .3; var c := Vector3(20, 0, 60) # 바다 건너에서 본 도심
		cam_pos = c + Vector3(cos(a) * 760, 46 + sin(fly_t * .13) * 9, sin(a) * 760); cam.position = cam_pos; cam.look_at(c + Vector3(0, 58, 0)); cam.fov = 48; return
	if story.view(cam): return
	if sights.view(cam, dt): return
	var tn := _turn * (1 - exp(-32 * dt)); _turn -= tn; if street.transit.view(cam, tn): return
	if homes.view(cam, tn): return
	if car and opt.cabin: _cabin(tn, dt); return
	cam_yaw = wrapf(cam_yaw - tn.x, -PI, PI); cam_pitch = clampf(cam_pitch + tn.y, -.45, 1.1)
	var v := 0.0; var aim := fight.aiming and not car; var tgt := Vector3(px, me.y + 1.55 * me.size - me.duck * .38, pz); var want := 2.5 if aim else 4.3 if not me.inside else 3.3
	cam_free -= dt; var hs: float = saddle.on.sp if saddle.on else 0.0
	if me.mo and me.mo.k in ["swim", "float"]: tgt.y = maxf(World.SEA + .35, me.y) if me.y > Moves.FLOAT - .35 else me.y + 1.1; want = 3.6
	if saddle.on: tgt = Vector3(px, me.y + 2.05, pz); want = 4.9 + hs * .09
	if car:
		v = car.speed(); tgt = Vector3(px, car.y + car.spec.h + (.35 if not Rides.bike(car) else .08), pz); want = (6.3 if not Rides.bike(car) else 4.1) + (2.6 if Wings.air(car) else 0.0) + car.spec.L * .22 + (4.6 if car.spec.has("big") else 0.0) + absf(v) * .035
		_back_t = _back_t + dt if v < -2 else 0.0
		if opt.follow and cam_free <= 0 and absf(v) > 2 and (v > 0 or _back_t > .9): # 잠깐 후진할 때는 돌지 않는다
			var to := atan2(car.vx, car.vz) + clampf(car.w * .16, -.22, .22) if v > 0 else car.yaw + PI
			cam_yaw = lerp_angle(cam_yaw, to, minf(1, (1.5 + absf(v) * .09) * dt * clampf(-cam_free * 2.5, .15, 1))); cam_pitch = lerpf(cam_pitch, .17 if not Wings.air(car) else clampf(.20 + car.pitch * (.75 if not Wings.heli(car) else .15) + (.10 if Wings.heli(car) and not car.grounded else 0.0), -.3, .8), 1.8 * dt)
	elif cam_free <= -1 and (me.speed > 2.5 or hs > 2.5) and absf(hud.stick.x) > .25 and not aim: cam_yaw -= hud.stick.x * .9 * dt
	if _was_car != (car != null or saddle.on != null): _off = _was_tgt - tgt; _was_car = car != null or saddle.on != null; _cy = tgt.y # 타고 내릴 때 화면이 튀지 않게
	if _off.length() > 14: _off = Vector3.ZERO
	_off *= exp(-5 * dt); _cy = lerpf(_cy, tgt.y, 1 - exp(-(14 if car else 9 if saddle.on else 18) * dt)) if absf(_cy - tgt.y) < 2.5 else tgt.y; tgt.y = _cy; _was_tgt = tgt; tgt += _off
	var f := Vector2(sin(cam_yaw), cos(cam_yaw))
	var cp := cos(cam_pitch); var back := Vector3(-f.x * cp, sin(cam_pitch), -f.y * cp); _side = lerpf(_side, 0.0 if car else (.62 if aim else .42) * cover.shoulder(), minf(1, 7 * dt)); var side := Vector3(-f.y, 0, f.x) * _side; var d := want
	var n := 10 if not me.inside else 26 # 실내 벽은 얇아서 촘촘히 본다
	for i in range(1, n + 1): # 벽 뒤로 넘어가지 않게
		var q := tgt + side + back * (want * i / n)
		if City.solid_at(q.x, q.z, q.y): d = maxf(.9 if not me.inside else .45, want * (i - 1) / n - .25); break
	cam_dist = (d if d < want - .05 else lerpf(cam_dist, d, minf(1, 12 * dt))) if d < cam_dist else lerpf(cam_dist, d, (4.0 - minf(2, _off.length())) * dt)
	peek = move_toward(peek, 1.0 if aim and hunt.zoom() < 47 else 0.0, dt * 6); side *= 1 - peek * .8 # 사냥 소총으로 겨누면 눈으로 들여다본다. 내 몸은 people.draw가 뺀다
	cam_pos = tgt + side + back * cam_dist * (1 - peek * .97); cam_pos = rooms.fit(cam_pos) if rooms.cur else Vector3(cam_pos.x, maxf(maxf(cam_pos.y, City.ground(cam_pos.x, cam_pos.z, tgt.y) + .35), World.SEA + .28 if not moves.sunk() else -99.0), cam_pos.z)
	shake = maxf(0, shake - dt * 1.6); var j := Vector3(randf() - .5, randf() - .5, randf() - .5) * shake * .35
	cam.position = cam_pos + j; cam.look_at(tgt + side + (Vector3(f.x * cp, -sin(cam_pitch), f.y * cp) * 20 if aim else Vector3(f.x, 0, f.y) * 3))
	if tipsy > .5: var tk := clampf((tipsy - .5) / 4, 0, 1); var tt := Time.get_ticks_msec() * .001; cam.rotate_object_local(Vector3.BACK, sin(tt * 1.1) * .09 * tk); cam.rotate_object_local(Vector3.UP, sin(tt * .7) * .05 * tk) # 취하면 흔들린다
	cam.fov = lerpf(cam.fov, 18.0 if wayside.scope > 0 else hunt.zoom() if aim else 62 + clampf(absf(v) - 14, 0, 30) * .55 + (9.0 if car and car.boost else 0.0) + (5.0 if not car and me.speed > 6.6 else 0.0) + clampf(hs - 5, 0, 8) * .9, (11 if aim else 3) * dt)

## 운전석에서 본 화면. 고개는 차를 따라가고, 손을 떼면 다시 앞을 본다
func _cabin(tn: Vector2, dt: float) -> void:
	cam_free -= dt; cam_turn = clampf(cam_turn - tn.x, -2.3, 2.3); cam_pitch = clampf(cam_pitch + tn.y, -.45, .6); var v := car.speed(); var q: Dictionary = Cars.info[car.type]
	if cam_free <= 0: var back := 2.6 if v < -2 else 0.0; cam_turn = lerpf(cam_turn, back, minf(1, 5 * dt)); cam_pitch = lerpf(cam_pitch, .06, minf(1, 4 * dt))
	cam_yaw = wrapf(car.yaw + cam_turn, -PI, PI); shake = maxf(0, shake - dt * 1.6); var j := Vector3(randf() - .5, randf() - .5, 0) * shake * .08
	if car.spec.has("cls"):
		var T := cars.rides.pose(car); var e := Vector3.ZERO; var dn := 0.0
		if q.has("tilt"): var R: Figure.Rig = Figure.rigs["f" if me.long else "m"]; e = Figure.seat_pose(q, R)[1] * R.neck + Vector3(0, .17, .10); dn = .17
		else: e = Vector3(q.eye[0], q.eye[1], q.eye[2])
		var lean := T.basis.get_euler(EULER_ORDER_YXZ); var B := Basis(Vector3.UP, car.yaw) * Basis(Vector3.RIGHT, lean.x * .5) * Basis(Vector3.BACK, lean.z * .55)
		cam.position = T * (e + j); cam.basis = B * Basis(Vector3.UP, cam_turn + PI) * Basis(Vector3.RIGHT, -cam_pitch - dn); cam.fov = lerpf(cam.fov, 70 + clampf(absf(v) - 14, 0, 30) * .4, minf(1, 6 * dt)); cam_pos = cam.position; cam_dist = 4.0; _was_car = true; _was_tgt = Vector3(px, car.y + car.spec.h + .35, pz); _cy = _was_tgt.y; _off = Vector3.ZERO; return
	var b := Basis(Vector3.UP, car.yaw) * Basis(Vector3.RIGHT, car.pitch) * Basis(Vector3.BACK, car.bank + car.roll) * Basis(Vector3.RIGHT, car.dive); var eye := Vector3(q.seat[0], q.seat[1] + .67, q.seat[2] + .02) + j + Vector3(sin(cam_turn) * .10, 0, 0)
	cam.position = Vector3(car.x, car.y + car.bob, car.z) + b * eye; cam.basis = b * Basis(Vector3.UP, cam_turn + PI) * Basis(Vector3.RIGHT, -cam_pitch); cam.fov = lerpf(cam.fov, 66 + clampf(absf(v) - 14, 0, 30) * .3, minf(1, 6 * dt))
	cam_pos = cam.position; cam_dist = 4.0; _was_car = true; _was_tgt = Vector3(px, car.y + car.spec.h + .35, pz); _cy = _was_tgt.y; _off = Vector3.ZERO

## 손가락이 d만큼 움직였다. 천천히 끌면 곱게, 빨리 휙 끌면 크게 돈다
func look(d: Vector2) -> void:
	var k: float = sens * clampf(.62 + d.length() * .035, .62, 1.35) * (opt.aim if fight.aiming else 1.0)
	if fight.aiming and hunt.zoom() < 47: k *= hunt.zoom() / 47.0
	if fight.aiming and (fight.lock or hunt.aimed().size()) and opt.assist > 0: k *= [1.0, .8, .6][int(opt.assist)] # 겨눈 사람 위에서는 느려진다
	guns.drag += d.y * .0040 * (-1 if opt.flip else 1) * k; _turn += Vector2(d.x * .0052, d.y * .0040 * (-1 if opt.flip else 1)) * k; cam_free = 1.1 if car else 1.6

func next_fm() -> void:
	Sfx.fm = (Sfx.fm + 1) % Sfx.FM.size(); opt.radio = Sfx.fm > 0; Sfx.play("tap", .7); hud.toast(Sfx.FM[Sfx.fm][0] + ("" if Sfx.fm == 0 else "  ·  " + Sfx.FM[Sfx.fm][2][Sfx.song(Sfx.fm)[0]]))

# ---------- 플레이어 ----------
## 연기, 총알 자국, 빗방울처럼 나중에야 나오는 것을 첫 화면에서 보이지 않을 만큼 작게 그려 둔다. 처음 나오는 순간에 준비하면 화면이 멈칫한다
## 한 번에 다 하면 그래픽 처리가 1초 넘게 밀리므로, 준비 화면 뒤에서 도시를 가리고 몇 개씩 나눠 그린 다음 도시를 보여 준다
const WARM_L := 1 << 19; const WARM_N := 8 ## 준비용 층, 한 화면에 그리는 가짓수
var _list := []; var ready_k := 0.0 ## 준비된 정도 0~1. 1이 되어야 시작 버튼이 나온다
## 처음 켤 때는 그래픽 드라이버가 재질을 하나하나 번역하느라 오래 걸린다. 먼저 모두 카메라 뒤에 놓아(그려지지 않아 화면이 멈추지 않는다) 여러 일꾼이 한꺼번에 번역하게 하고, 그다음 몇 개씩 그려 본다
func _warm_up() -> void:
	if _warm == null:
		_warm = Node3D.new(); cam.add_child(_warm); _warm.position = Vector3(0, 0, -2); _warm.scale = Vector3.ONE * .001; Geo.made.append_array(Deco.warm())
		var seen := {}; _list = _held.values(); _fed = 0
		for e in Geo.made:
			var k := [e[0].get_rid(), e[1]]; if e[0].get_surface_count() == 0 or seen.has(k): continue
			seen[k] = true; _list.append(e)
		_warm_n = 0; var A := CameraAttributesPractical.new(); A.dof_blur_far_enabled = true; A.dof_blur_far_distance = 2.0; A.dof_blur_near_enabled = true; A.dof_blur_near_distance = .5; A.dof_blur_amount = .07; cam.attributes = A # 대화 장면의 배경 흐림도 미리
	# 불빛은 켜지 않는다. 불빛 수마다의 셰이더까지 한꺼번에 만들면 오히려 10초씩 밀렸다(엔진이 뒤에서 만든다)
	if _fed < _list.size():
		for i in range(_fed, mini(_fed + WARM_N, _list.size())): _wake(_list[i])
		_fed += WARM_N; ready_k = .2 * minf(1, _fed / float(_list.size())); return
	var L := _warm.get_children(); var per := ceili(L.size() / float(WARM_N))
	for i in L.size(): L[i].visible = i / WARM_N == _warm_n; L[i].position.z = 0
	_warm_n += 1; var now := Time.get_ticks_msec(); lumen._w.visible = quality > 1 # 젖은 길의 비침도 미리 그려 둔다. 비가 처음 올 때 멈칫하지 않게
	if _warm_n == per + 1: _show(true); _calm = 0; _shown = now # 이제 도시를 그린다
	if _warm_n > per + 2: _calm = _calm + 1 if now - _last < 90 else 0 # 처음 몇 화면은 무거우니 잔잔해질 때까지 기다린다
	_last = now; # 이 버전을 처음 켰을 때만 오래 기다린다. 다음부터는 만들어 둔 것을 읽는다
	var done: bool = _warm_n > per + 2 and City.probe(); var cap := 5000 if meter.d.has("boot") else 60000; ready_k = minf(.99, .2 + _warm_n / float(per) * .5 if _warm_n <= per else maxf(ready_k, minf(.7 + .02 * _calm, .74 + (now - _shown) / float(cap) * .24)))
	if _warm_n > per + 2 and (_calm >= 15 and (done or now - _shown > cap) or now - _shown > cap + 7000): _warm.queue_free(); _warm = null; lumen._w.visible = false; cam.attributes = null; _list = []; _held = {}; Geo.made = null; ready_k = 1.0; Idle.watch(get_tree().root)
var _fed := 0
func _sample(e: Array) -> GeometryInstance3D:
	var i: GeometryInstance3D
	if e[1] == null: i = MeshInstance3D.new(); i.mesh = e[0]
	else:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = e[1]; mm.mesh = e[0]; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); if e[1]: mm.set_instance_color(0, Color.WHITE)
		i = MultiMeshInstance3D.new(); i.multimesh = mm
	i.cast_shadow = 1 if e[2] else 0; i.layers = WARM_L; return i
func _wake(e: Array) -> void:
	if not e[0] is Mesh:
		for n in e: if is_instance_valid(n): RenderingServer.instance_set_base(n.get_instance(), n.get_base())
	else: var i := _sample(e); i.position.z = 9000; _warm.add_child(i)
## 장면에 이미 있는 모양도 그대로 두면 첫 화면에서 재질을 한꺼번에 번역하느라 멈춘다. 모양을 잠깐 떼어 두었다가 재질마다 차례로 돌려준다
var _held := {} ## 셰이더(없으면 재질의 갈래) → 그것을 쓰는 것들
func _hold() -> void:
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var me_: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null; if me_ == null or me_.get_surface_count() == 0: continue
		if n is MeshInstance3D and range(n.get_surface_override_material_count()).any(func(i): return n.get_surface_override_material(i) != null): continue # 떼면 면마다 덮어쓴 재질을 잃는다
		var m: Material = n.material_override if n.material_override else me_.surface_get_material(0); var k = m.shader if m is ShaderMaterial and m.shader else str([m.transparency, m.shading_mode, m.cull_mode, m.blend_mode, m.billboard_mode, m.vertex_color_use_as_albedo, m.albedo_texture != null, m.emission_enabled, m.normal_enabled, m.rim_enabled]) if m is StandardMaterial3D else null; if not _held.has(k): _held[k] = []
		_held[k].append(n); RenderingServer.instance_set_base(n.get_instance(), RID())
var _calm := 0; var _shown := 0; var _last := 0

## 도시를 그릴지, 준비용 모양만 그릴지
var _hide := []
func _show(on: bool) -> void:
	cam.cull_mask = 0xFFFFF if on else WARM_L; sun.shadow_caster_mask = 0xFFFFFFFF if on else WARM_L
	if on: for c in _hide: if is_instance_valid(c): c.visible = true
	_hide = [] if on else get_children().filter(func(c): return c is Node3D and c.visible and c != cam and not c is Light3D); for c in _hide: c.visible = false # 숨긴 것은 준비도 미뤄진다
var fresh := true ## 저장된 것이 없는 첫 시작
func start_new() -> void: start(); story.opening()
func start() -> void:
	if ready_k < 1: for e in _held.values(): _wake(e) # 준비를 기다리지 않고 시작하면 떼어 둔 모양을 모두 돌려준다
	_show(true); hud.fade = 3.0; state = "play"; cam_yaw = me.yaw; cam_dist = 4; keep.place(); hud.toast("지난번에 갑자기 꺼졌어요. 꺼지기 직전부터 이어서 해요 (기록은 조작 설정의 '속도 기록'에)" if meter.died and cash > 0 else "저장된 곳부터 이어서 시작해요" if cash > 0 else "도시를 마음대로 돌아다녀 보세요. 지도에 가게와 부업이 있어요"); story.resume()

func nearest_car() -> Cars.Car:
	var best: Cars.Car = null; var bd := 4.2
	if me.inside or sights.ride or street.transit.ride: return null
	for c in cars.list:
		var d := Vector2(c.x - px, c.z - pz).length()
		if Rides.boat(c):
			d = maxf(0, d - c.spec.L * .35)
			if d < bd and not c.dead and absf(c.y - me.y) < 3.2 and absf(c.speed()) < 5 and c.mode != "cruise" and not (c.driver and c.mode == "police"): bd = d; best = c
		elif (maxf(0, d - 2.6) if c.spec.has("big") else maxf(0, d - 1.4) if Wings.air(c) else d) < bd and not c.dead and absf(c.y - me.y) < 1.5 and Vector2(c.vx, c.vz).length() < 9: bd = d; best = c
	return best

func toggle_car() -> void:
	cover.leave()
	if saddle.on: saddle.toggle(); return
	if state != "play" or enter_t > 0: return
	if board: board = null; return
	if Wings.air(car) and wings.get_off(): return
	if car and Rides.boat(car): # 배에서는 뭍이나 부두 가까이에서만 내린다
		var v := Rides.ashore(car); if v == Vector2.INF and car.dead: v = World.keep(car.x, car.z)
		var wet := v == Vector2.INF
		if wet: var f := car.fwd(); v = Vector2(car.x, car.z) + Vector2(-f.y, f.x) * (car.spec.W / 2 + .8) # 뭍이 멀면 물로 뛰어든다
		me.x = v.x; me.z = v.y; me.y = City.ground(v.x, v.y, 2.0) if not wet else World.SEA; if wet: moves.enter_water(me, 6.0)
		me.hidden = false; me.ride = {}; me.yaw = atan2(v.x - car.x, v.y - car.z); car.mode = "park"; car.driver = false; car.thr = 0; car.brake = 0; car.st = 0; car.hand = false; car.boost = false; car = null; px = me.x; pz = me.z; Sfx.play("step", .7); return
	if car:
		car.boost = false; var f := car.fwd(); var ok := false
		for s in [1.0, -1.0]:
			var x: float = car.x + f.y * 1.7 * s; var z: float = car.z - f.x * 1.7 * s
			if City.hits(x, z, .34, car.y + .5).is_empty(): me.x = x; me.z = z; ok = true; break
		for v in [Vector2(-3.4, 0), Vector2(3.4, 0), Vector2(-3.4, 1.8), Vector2(-3.4, -1.8), Vector2(3.4, 1.8), Vector2(3.4, -1.8), Vector2(0, 0)]: # 양쪽 문이 막혔으면 뒤나 앞의 빈자리로
			if ok: break
			var x: float = car.x + f.x * v.x + f.y * v.y; var z: float = car.z + f.y * v.x - f.x * v.y
			if v == Vector2.ZERO or City.hits(x, z, .34, car.y + .5).is_empty(): me.x = x; me.z = z; ok = true
		if car.speed() > 9: me.y = car.y; people.knock(me, car.vx, car.vz, .8); me.down = 1.6; harm(8)
		var cy := Rides.bike(car); me.ride = {}; me.y = car.y; me.hidden = false; me.yaw = car.yaw; car.mode = "park"; car.driver = false; car.thr = 0; car.brake = 0; car.st = 0; car.hand = false
		if cy: Sfx.play("cloth", .9)
		elif me.down <= 0 and not car.dead: me.via = {}; cars.ride_in(me, car, 1.0 if (me.x - car.x) * f.y - (me.z - car.z) * f.x > 0 else -1.0, true); enter_t = .45
		else: Sfx.play("door_out", .9)
		if car.own >= 0 and not car.dead: cars.life.blink(car) # 내 차는 내리면 잠기며 두 번 깜빡인다
		car = null; return
	var c := nearest_car()
	if not c or me.down > 0: return
	if Rides.boat(c): _enter(c); return
	var dr := _door(c)
	if dr.distance_to(Vector2(px, pz)) > 1.35 and not c.lock and Vector2(c.vx, c.vz).length() < 3: board = c; board_t = 1.1; return # 문까지 걸어가서 탄다
	_enter(c)

## 오토바이에서 날아간다
func thrown(v: float) -> void:
	var c := car; me.via = {}; c.mode = "park"; c.driver = false; c.thr = 0; c.brake = 0; c.st = 0; c.hand = false; c.boost = false; car = null; me.ride = {}; me.hidden = false; me.x = c.x; me.z = c.z; me.y = c.y + .7; me.yaw = c.yaw
	people.knock(me, c.vx * .8, c.vz * .8, 1.2); me.down = clampf(v * .13, 1.4, 3.4); mv = Vector2.ZERO; shake = 1.0; enter_t = .8; Sfx.voice("ugh", me.fem, Vector3(px, me.y + 1, pz), .9); harm(clampf((v - 5) * 2.2, 4, 60)); if state == "down": me.down = 99

func _door(c: Cars.Car) -> Vector2: ## 가까운 쪽 문 앞
	var f := c.fwd(); var w: float = c.spec.W / 2 + .45; var a := Vector2(c.x + f.y * w, c.z - f.x * w); var b := Vector2(c.x - f.y * w, c.z + f.x * w); var o := Vector2(px, pz); return a if a.distance_to(o) < b.distance_to(o) else b

func _enter(c: Cars.Car) -> void:
	if c == heist.haul.c and heist.haul.st != "halt": board = null; hud.toast("문이 안에서 잠겨 있어요"); return
	board = null; moves.stop(me); mv = Vector2.ZERO; var drag := 0.0
	if c.driver and c.mode in ["traffic", "police"]: # 운전자를 내리게 함
		var f := c.fwd(); var p := people.make("cop" if c.mode == "police" and stars > 0 else "ped", c.x + f.y * 1.9, c.z - f.x * 1.9)
		if p.kind == "cop": p.car = c; c.officer = p
		else: p.flee = 8; p.fx = px; p.fz = pz; p.tx = p.x; p.tz = p.z
		p.yaw = c.yaw + 1.2; p.stag = .6; p.joltv = Vector3(5, 3, 0); cars.ride_in(p, c, 1.0, true); drag = .4 # 끌려 나온다
		crime(1.0 if c.mode == "police" else .6, "car")
	elif c.type in ["police", "patrol"] and not c.mission: crime(1.0, "car")
	elif c.lock and c.spec.has("cls"): c.lock = false; crime(.35, "car") # 문이 없으니 바로 시동을 건다
	elif c.lock: # 잠긴 차: 열쇠로 조용히 열거나 유리를 깬다
		if not brk: brk = c; brk_t = 1.9 if pick else .8; me.yaw = atan2(c.x - me.x, c.z - me.z); if not pick: fight.start_move(me, "cross")
		return
	if c.officer: c.officer.car = c
	c.mode = "player"; c.driver = true; c.rev = 0; c.down = false; car = c; me.hidden = true; enter_t = .35; cam_free = .3; if c.own >= 0: cars.life.blink(c)
	if c.spec.has("cls"): Sfx.play("cloth", .7); Sfx.play("start", .5)
	else: var f := c.fwd(); cars.ride_in(me, c, 1.0 if (me.x - c.x) * f.y - (me.z - c.z) * f.x > 0 else -1.0, false, drag); enter_t = Doors.IN + drag; Sfx.play("belt", .4) if c.type != "taxi" else null
	Sfx.buzz(25, .4); hud.name_t = 3.0

func _breaking(dt: float) -> void:
	if not brk: return
	brk_t -= dt
	if car or me.down > 0 or me.speed > 1.5 or brk.dead or Vector2(brk.x - px, brk.z - pz).length() > 4.6: brk = null; return
	if brk_t > 0: return
	var c := brk; brk = null; c.lock = false
	if not pick:
		Sfx.play("glass", .9); c.alarm = 9; for q in 6: puff(Vector3(c.x, c.y + 1.1, c.z), Vector3(randf() - .5, randf() * .5, randf() - .5) * 4, .06, 0, .35, Color(1.6, 2, 2.2))
	law.crime(.4 if not pick else .2, "car"); toggle_car()

func do_punch() -> void: if me.mo.is_empty() and fight.riding() or not hoops.act(): fight.attack()

func do_jump() -> void:
	if me.mo: jump_t = .12; return
	if saddle.on: saddle.jump(); return
	if not cover.on.is_empty(): cover.leave(); return
	if not hoops.act() and not brawl.do_slip(): jump_t = .18
func _jump() -> void:
	if car or me.air or me.down > 0 or state != "play": return
	jump_t = 0
	if moves.jump(): return
	me.vy = 5.5; me.air = true; Sfx.play("cloth", .5); board = null
	# 낮은 담이나 난간 앞이면 훌쩍 넘는다
	var d := mv.normalized() if mv.length() > .5 else Vector2(sin(me.yaw), cos(me.yaw))
	for q in [.5, .9, 1.3]:
		for h in City.hits(px + d.x * q, pz + d.y * q, .2, me.y + .5):
			var top: float = h[3].h - me.y
			if top > .4 and top < 1.75 and City.hits(px + d.x * (q + 1.0), pz + d.y * (q + 1.0), .3, me.y + top + .2).is_empty(): me.vy = sqrt(2 * 14 * (top + .35)); mv = d * maxf(mv.length(), 4.2); return

func _walk(dt: float) -> void:
	jump_t -= dt
	if jump_t > 0: _jump()
	if me.down > 0 or me.stag > 0: mv = Vector2.ZERO; board = null; return
	if brawl.walk(dt): board = null; return
	var s: Vector2 = hud.stick; var l := minf(s.length(), 1); var f := Vector2(sin(cam_yaw), cos(cam_yaw)); var d := (f * -s.y + Vector2(-f.y, f.x) * s.x).normalized(); var top := 0.0
	if l > .12: top = lerpf(1.1, 2.0, (l - .12) / .4) if l < .52 else lerpf(3.4, 6.2, clampf((l - .52) / .36, 0, 1)); if hud.sprint: top = 7.3
	if hoops.busy(): top = 0.0
	elif hunt.act > 0 or camp.busy(): top = 0.0
	elif hunt.low() and l < .52: top = minf(top, 1.25) # 짐승 가까이에서 살살 밀면 몸을 낮춘다
	elif fight.guard: top = minf(top, 1.6)
	elif heist.heavy(): top = minf(top, 5.6)
	elif me.at > 0: top = minf(top, 2.2)
	elif me.aim: top = minf(top, 3.6)
	if not me.inside and not me.air: var wd := World.SEA - me.y; if wd > .3: top *= lerpf(1.0, .42, clampf((wd - .3) / .8, 0, 1)) # 물살을 헤치며 걷는다
	if top > 0 and board: board = null
	if board: # 문 쪽으로 알아서 걸어간다
		board_t -= dt; var to := _door(board) - Vector2(px, pz)
		if to.length() < .45 or board_t <= 0:
			var c := board; board = null
			if not c.dead and Vector2(c.x - px, c.z - pz).length() < 3.8: _enter(c); return
		else: d = to.normalized(); top = 5.2
	if me.at > 0 and fight.lock and not fight.is_gun(fight.weapon): # 주먹이 닿게 한 발 파고든다
		var to := Vector2(fight.lock.x - px, fight.lock.z - pz)
		if to.length() > 1.25 and to.length() < 3.6 and not me.struck: d = to.normalized(); top = 6.0 if me.atk != "counter" else 11.0
	# 몸에는 무게가 있다: 돌거나 멈출 때 속도가 이어진다
	var go := d * top; var rate := (30.0 if top > 0 and mv.dot(go) < 0 else 24.0 if top > 0 else 26.0) * (.35 if me.air else 1.0); mv = mv.move_toward(go, rate * dt)
	me.speed = mv.length()
	if me.speed < .05: return
	var w := mv / me.speed; if not fight.guard and not me.aim and me.at <= 0: me.yaw = lerp_angle(me.yaw, atan2(w.x, w.y), minf(1, 15 * dt))
	var x0 := me.x; var z0 := me.z; people.move(me, w.x, w.y, me.speed, dt)
	var real := Vector2(me.x - x0, me.z - z0) / maxf(dt, .001); if real.length() < me.speed * .8: mv = real; me.speed = minf(me.speed, real.length() + .3) # 벽에 막히면 제자리 뛰기를 하지 않는다
	var pv := me.phase; people.pace(me, me.speed, dt)
	if floorf(pv / PI) != floorf(me.phase / PI) and not me.air: Sfx.play("step" if me.inside or me.y > World.land(me.x, me.z) + .4 else "snow" if weather.deep(me.x, me.z) else "step" if World.paved(me.x, me.z) else "grass", clampf(.08 + me.speed * .035, .1, .34), randf_range(.92, 1.08))

func _drive(_dt: float) -> void:
	if Wings.air(car): var py: float = hud.stick.y; car.push = -signf(py) * pow(clampf((absf(py) - .08) / .87, 0, 1), 1.3) * (-1.0 if opt.get("stickup", false) and not Wings.heli(car) else 1.0)
	car.st = clampf(hud.steer, -1, 1); car.thr = hud.gas if me.via.is_empty() else 0.0; car.brake = hud.brake; car.hand = hud.hand; var lv := int(car.mod.get("nos", 0))
	var was := car.boost; car.boost = hud.nos and lv > 0 and car.nos > .02 and car.thr > .1 and not car.dead; car.nos = clampf(car.nos - _dt / (1.6 + 1.1 * lv) if car.boost else car.nos + _dt / 22.0, 0, 1)
	if car.boost and not was: Sfx.play("swing", .9, .6); shake = .35
	if car.pop > .3 and not Rides.boat(car): _wheelie += car.speed() * _dt
	else:
		if _wheelie > 25: var m := int(_wheelie); cash += m; hud.toast("앞바퀴 들기 %dm  +$%s" % [m, hud.won(m)]); Sfx.play("coin")
		_wheelie = 0.0
var _wheelie := 0.0

func harm(d: float) -> void:
	if story.held(): return
	d *= camp.tough()
	health -= d; hurt_t = 4; Sfx.buzz(60, clampf(d * .03, .3, 1))
	if not car and d > 4 and health > 0: Sfx.voice("ugh", me.fem, Vector3(px, me.y + 1.6, pz), .7)
	if health <= 0 and state == "play": go_down("쓰러졌다")

func bump(v: float) -> void:
	jobs.bump(v)
	shake = minf(1.2, shake + v * .04); Sfx.buzz(int(clampf(v * 5, 20, 120)), clampf(v / 16, .2, 1))
	if v > 14: harm((v - 14) * .8); grime.wound(me, "head", Vector2.ZERO, clampf((v - 12) * .03, .1, .7)) # 운전대에 부딪힌다

func landed(air: float, v: float) -> void:
	if v > 6: shake = .5; Sfx.play("bump", .8, .8)
	if air > .85: var m := int(air * 60); cash += m; hud.toast("점프 %.1f초  +$%s" % [air, hud.won(m)]); Sfx.play("coin")

func go_down(why: String) -> void:
	state = "down"; down_t = 3.6; down_why = why; Sfx.play("fail"); bust = 0
	if not car: people.knock(me, 0, 0, .3); me.down = 99

## 시골에서 쓰러지면 도시까지 실려 가지 않고 가까운 의원이나 보안관 사무소에서 깨어난다
func _nearest(o: Vector2, k: String) -> Vector2:
	var me := Vector2(px, pz)
	for p in rooms.list: if p.k == k and World.out(p.at.x, p.at.y) and p.at.distance_to(me) < o.distance_to(me): o = p.at + p.street * 2.5
	return o
## 차나 동물에 밀리거나 건물에 뛰어들어 벽 속에 박히면 방금 서 있던 자리로, 그것도 막혔으면 가까운 트인 곳으로 꺼낸다
var _free := Vector2(1e9, 0)
func _unwall() -> void:
	if me.mo or me.inside or me.hidden or me.via or me.rag or saddle.on or sights.ride or street.transit.ride or state == "title": return
	if not City.solid_at(me.x, me.z, me.y + .9, false): _free = Vector2(me.x, me.z); return
	var v := _free if _free.distance_to(Vector2(me.x, me.z)) < 2.5 and not City.solid_at(_free.x, _free.y, me.y + .9, false) else City.way_out(me.x, me.z, me.y); me.x = v.x; me.z = v.y

func respawn(at: Vector2) -> void:
	cover.leave(); moves.stop(me); moves.air = 1.0; me.duck = 0.0; street.transit.quit(); at = World.keep(at.x, at.y)
	Grime.wipe(me); snap_eye = true; sights.leave(); hud.fade = maxf(hud.fade, 2.0) # 새 자리를 부르는 동안 덜컥거리는 것을 어둠으로 가린다
	rooms.robbing = false; rooms.leave(true)
	if car: car.mode = "park"; car.driver = false; car.boost = false; car = null
	saddle.clear(); me.ride = {}
	mv = Vector2.ZERO; board = null; me.via = {}; me.rag = null; me.rise = 0; enter_t = 0; _off = Vector3.ZERO; me.hidden = false; me.down = 0; me.fall = 0; me.vy = 0; me.x = at.x; me.z = at.y; me.y = City.ground(at.x, at.y); me.air = false; health = shops.max_hp; px = me.x; pz = me.z; cam_yaw = me.yaw; City.stream(px, pz, true)
	if not City.hits(px, pz, .34, me.y + .5).is_empty() or City.solid_at(px, pz, me.y + .9, false): var v := City.way_out(px, pz, me.y); me.x = v.x; me.z = v.y; me.y = City.ground(v.x, v.y); px = v.x; pz = v.y

# ---------- 수배 ----------
func crime(k: float, tag := "fight") -> void: law.crime(k, tag)

func _set_stars(s: int) -> void:
	if s > stars: Sfx.play("star")
	if s >= 4 and stars < 4: hud.toast("무장 경찰이 출동했어요. 방탄복을 입고 센 총을 들었어요")
	stars = s; heat = maxf(heat, s); unseen = 0; last_seen = Vector2(px, pz)
	for c in cars.list: if c.mode == "police": c.pt = 0

func clear_stars() -> void:
	stars = 0; heat = 0; unseen = 0; bust = 0

func run_over(p, c: Cars.Car, v: float) -> void:
	if p.safe: return
	if p == me: harm(v * 2.2); shake = .8; return
	if p.kind in ["foe", "guard"]:
		p.hp -= v * 4
		if p.hp <= 0 and not p.ko: fight.knock_out(p, Vector2(c.vx, c.vz) * .5, me if c == car else null)
		return
	if c == car:
		folk.feel(p, -4, "run"); if v > 13: folk.hurt(p)
	if c == car: people.scare(c.x, c.z, 18); law.shame(2); crime(1.0 if p.kind == "cop" else .55, "run")

func car_hit(c: Cars.Car, by: Cars.Car, v: float) -> void:
	if by == car and c.mode == "police" and stars < 4 and v > 6 and absf(car.speed()) > absf(c.speed()) + 4: crime(.25)
	elif by == car and v > 9 and c.mode == "traffic": crime(.15)
	if by == car and v > 4: pursuit.scare(c)

func car_dead(c: Cars.Car) -> void:
	if c == car: hud.toast("떨어지고 있어요! 빨리 뛰어내리세요!" if wings.aloft() else "불이 붙었어요. 빨리 내리세요!" if Wings.air(c) else "차가 불타고 있어요. 빨리 내리세요!")
	elif c.mode == "police": crime(.5); pursuit.wrecked(c)

# ---------- 미션과 부업 ----------
func _spawn_npc() -> void: story.host()
func fail(why: String) -> void: story.fail(why)
func skip_line() -> void: story.skip()

func _mission(dt: float) -> void:
	story.tick(dt)
	if active < 0 and job.is_empty():
		if car and car.type == "taxi" and stars == 0 and not car.mission: _new_fare()
		return
	if timer >= 0:
		timer -= dt
		if timer < 0: _job_end("시간 초과") if active < 0 else fail("시간 초과"); return
	if jobs.on(): jobs.tick(dt); return
	if active >= 0: return
	if job.has("own"): estate.step(); return
	if job.has("car"): # 길에서 받은 일: 그 차로 가야 한다
		if not car or car != job.car or car.dead or stars > 0: _job_end("일을 그만뒀어요"); return
		if job.has("hp"):
			if car.hp < job.hp - 2: job.pay = maxi(20, int(job.pay * (1 - (job.hp - car.hp) / 120))); hud.toast("짐이 상했어요. 이제 $%s" % hud.won(job.pay)); job.hp = car.hp
	elif not car or car.type != "taxi": _job_end("택시에서 내렸어요"); return
	if Vector2(px, pz).distance_to(target) < 7 and absf(car.speed()) < 5: cash += job.pay; hud.toast("%s  +$%s" % [job.get("done", "손님을 모셔다드렸어요"), hud.won(job.pay)]); Sfx.play("coin"); job = {}; target = null; timer = -1; hud.objective = ""; save()

func _new_fare() -> void:
	for _q in 20:
		var g := World.spot(px, pz, 160, 700)
		if g.is_empty(): continue
		var t: Vector2 = g.p + g.n * (g.e.w - 1.6); var d := t.distance_to(Vector2(px, pz)) * 1.25
		target = t; timer = 14 + d / 9; job = {pay = int(d * .5)}; hud.objective = "손님을 %s까지 태워다주세요" % City.place_name(t.x, t.y); gps_t = 0; return

func _job_end(why: String) -> void:
	if jobs.on(): jobs.stop(why); return
	if job.has("own"): estate.drop(); return
	job = {}; target = null; timer = -1; hud.objective = ""; hud.toast(why)

# ---------- 매 프레임 ----------
var _seen := -1 ## 사람은 화면 한 장에 한 번만 그린다(느릴 때 같은 일을 여러 번 하지 않게)
func _physics_process(dt: float) -> void:
	City.at = 0; City.stream(px, pz); City.at = 1; City.update_spins(dt); City.update_signals(dt); City.update_steam(cam_pos, Time.get_ticks_msec() * .001); City.at = 2; City.update_lawn(cam_pos); _tread(dt); City.at = 3; City.update_props(dt)
	hour = fmod(hour + dt / 60.0, 24.0); clock += dt / 60.0; _env_t -= dt
	if _env_t <= 0: City.at = 4; _env_t = .5; _set_env()
	if not cover.on.is_empty() and (car or saddle.on or state != "play" or sights.ride or street.transit.ride): cover.leave()
	if cover.on.is_empty(): me.duck = move_toward(me.duck, 0, dt * 5)
	if state == "play": keep.tick(dt)
	enter_t -= dt; Engine.time_scale = .3 if fight.slow > 0 and state == "play" else .38 if pursuit.slow > 0 and state == "play" else 1.0
	if state == "play":
		if car: _drive(dt)
		elif saddle.on: pass
		elif not cover.on.is_empty(): cover.tick(dt)
		elif me.mo: me.speed = 0; mv = Vector2.ZERO; board = null; jump_t -= dt
		elif not sights.ride and not street.transit.ride: _walk(dt)
	elif car: car.thr = 0; car.brake = .5; car.st = 0
	City.at = 5; weather.tick(dt); City.at = 6; cars.tick(dt); City.at = 7; fight.tick(dt); squad.cars(dt); City.at = 8; people.tick(dt); grime.tick(dt)
	saddle.tick(dt); moves.tick(dt); wings.tick(dt)
	if car: me.x = car.x; me.z = car.z; me.y = car.y; me.yaw = car.yaw
	else: _unwall()
	px = me.x; pz = me.z
	if state != "title": City.at = 9; chase.tick(dt); pursuit.tick(dt); feel.tick(dt); law.tick(dt); City.at = 10; rooms.tick(dt); City.at = 11; folk.tick(dt); estate.tick(dt); crew.tick(dt); ties.tick(dt); turf.tick(dt); tipsy = maxf(0, tipsy - dt / 45); City.at = 12; sights.tick(dt); outdoors.tick(dt); relics.tick(dt); guide.tick(dt); hoops.tick(dt); wayside.tick(dt); hunt.tick(dt); camp.tick(dt); animals.tick(dt); street.tick(dt); _breaking(dt); City.at = 13; _mission(dt); _world(dt)
	if state == "down":
		down_t -= dt
		if down_t <= 0:
			state = "play"
			if active >= 0: story.fail("쓰러졌어요" if down_why == "쓰러졌다" else "붙잡혔어요", true)
			else: wake()
	hurt_t -= dt
	var top: float = shops.max_hp * camp.heals(); if hurt_t < 0 and moves.air > .3 and health < top and state == "play": health = minf(top, health + 5 * dt)
	City.at = 14; _camera(dt); (pursuit.view(cam, dt) if state == "play" else null); brawl.view(cam, dt); Geo.follow(cam.global_position); _tick_fx(dt); City.at = 15; cars.draw(night); fight.pose(); saddle.pose(); City.at = 16; if Engine.get_process_frames() != _seen: _seen = Engine.get_process_frames(); people.draw(); street.pose(); brawl.draw()
	_marker_anim(); City.at = 17; _audio(); City.at = 18; hud.queue_redraw()

## 쓰러지거나 붙잡힌 뒤: 돈을 내고 병원이나 경찰서 앞에서 깨어난다
func wake() -> void:
	var fee := mini(cash, 100 + cash / 10); cash -= fee
	var at := _nearest(Town.hospital, "clinic") if down_why == "쓰러졌다" else _nearest(Town.police, "cops")
	clear_stars(); jobs.stop(); estate.drop(); people.list = people.list.filter(func(p): return p.kind != "foe"); respawn(at); state = "play"; hud.toast("%s $%s" % ["병원비" if down_why == "쓰러졌다" else "보석금", hud.won(fee)]); save()
	chase.clear(); pursuit.clear(); for c in cars.list: if c.mode == "police": c.gone = true
	cars.list = cars.list.filter(func(c): return not c.gone); people.list = people.list.filter(func(p): return p.kind != "cop")

func _world(dt: float) -> void:
	if car and car.dead and car.burn > 4.5 and Wings.air(car):
		if car.grounded: wings._boom(car)
	elif car and car.dead and car.burn > 4.5: # 폭발
		var c := car; toggle_car()
		for i in 14: puff(Vector3(c.x, c.y + 1, c.z), Vector3(randf() - .5, randf(), randf() - .5) * 11, 1.6, 2.5, .7, Color(3, 1.3, .3, .9))
		Sfx.play("splash" if World.land(px, pz) < .3 else "crunch"); shake = 1.2; harm(70)
	for p in City.pickups:
		if not p.got and Vector2(p.x - px, p.z - pz).length() < (3.0 if car else 1.8) and absf(City.ground(p.x, p.z) - me.y) < 3:
			p.got = true; cash += 50; hud.toast("빛나는 부표 %d/20  +$50" % found()); Sfx.play("coin")
			if found() == 20: cash += 5000; hud.passed("부표 수집 완료", 5000)
			save()
	gps_t -= dt
	if gps_t <= 0:
		gps_t = 1.0; var t = target
		if t == null and active < 0 and way_pt == null and mi < missions.size() and story.ringing(): t = missions[mi].at
		gps_far = t == null and way_pt != null; if gps_far: t = way_pt
		gps = PackedVector2Array([Vector2(px, pz), Vector2(t.x, t.y)]) if t != null and wings.aloft() else City.route(px, pz, t.x, t.y, true, me.y) if t != null and not story.wet() else PackedVector2Array()
		if jobs.on() and jobs.dirt(): gps = jobs.ahead() # 흙길 경주는 지도에 없는 길이다
		if gps_far and Vector2(px, pz).distance_to(way_pt) < 14: way_pt = null; hud.toast("목적지에 도착했어요"); Sfx.play("coin", .5)

func _marker_anim() -> void:
	var t := Time.get_ticks_msec() * .001
	var m: Node3D = _mk.mission; m.visible = active < 0 and not jobs.on() and mi < missions.size() and state != "title"
	if m.visible: m.position = Vector3(missions[mi].at.x, City.ground(missions[mi].at.x, missions[mi].at.y) + .05, missions[mi].at.y)
	var g: Node3D = _mk.target; g.visible = target != null
	if target != null:
		var race: bool = jobs.id.begins_with("race"); g.position = Vector3(target.x, City.ground(target.x, target.y, jobs.target_y if jobs.target_y > -900 and jobs.on() else -999.0) if story.ty < -900 else story.ty, target.y); g.get_node("ring").scale = Vector3(7, 7, 7) if race else Vector3(2.4, 2.4, 2.4); g.get_node("gem").position.y = 7.5 if race else 2.9
	for k in _mk: var gem: Node3D = _mk[k].get_node("gem"); gem.rotation.y = t * 2; gem.scale = Vector3.ONE * (1 + sin(t * 3) * .06)
	for p in City.pickups:
		_pick.set_instance_transform(p.i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -50, 0)) if p.got else Transform3D(Basis(Vector3.UP, t * 1.5) * Basis(Vector3.RIGHT, .2), Vector3(p.x, City.ground(p.x, p.z) + .5 + sin(t * 2 + p.i) * .12, p.z)))

var _load := 0.0
var _far_t := 40.0
var _call_t := 12.0; var _cough_t := 20.0; var _wet_t := 0.0; var _open := 1.0 ## 짐승 소리와 기침까지 남은 시간, 물가 살피기, 둘레가 트인 정도(바다 1, 강 0)
var _city := {}
func _audio() -> void:
	var title: bool = state == "title"; var paused := get_tree().paused; var mood: String = story.mood() if story and not title else ""; Sfx.score(mood, get_process_delta_time()); Sfx.radio(3 if title else Sfx.fm if car else 0, .3 if title else .0 if paused or mood != "" else .2, get_process_delta_time())
	if title or paused:
		Sfx.quiet_drive()
		if title: Sfx.loop("sea", .35)
		return
	var dt := get_process_delta_time(); var v := absf(car.speed()) if car else 0.0; _load = lerpf(_load, car.thr if car else 0.0, .2)
	Sfx.loop("flap", clampf(v / 16, 0, 1) * .75 if car and car.flat and car.grounded else 0.0, clampf(v * .07, .35, 2.2)); Sfx.engine(car.spec.snd if car and not car.dead and not car.hush else "", clampf((car.rpm + (.18 if car.spun else 0.0) - .2) / .8, 0, 1) if car else 0.0, _load, .5 * (.55 if car and (car.shift > 0 or car.cough > 0) else 1.0), Feel.kind(car)[3] if car else 1.0)
	Sfx.loop("rotor", car.rot * (.55 + .2 * car.thr) if Wings.heli(car) else 0.0, lerpf(.6, 1.0, car.rot) + .05 * car.thr - .04 * car.brake if Wings.heli(car) else 1.0)
	if car: feel.sound(car)
	else: for k in ["gravel", "turf", "rattle"]: Sfx.loop(k, 0.0)
	var hard: float = clampf((absf(car.vx * -car.fwd().y + car.vz * car.fwd().x) - 2) / 9, .25, 1) if car else 0.0
	Sfx.loop("skid", .5 * hard * (1.0 - weather.wet * .6) * (1.0 - .7 * weather.cover) if car and car.skid else 0.0, .86 + hard * .2)
	Sfx.loop("tyre", clampf(v / 34, 0, 1) * (.45 if car.on == 0 else .16) if car and car.grounded and not Rides.boat(car) else 0.0, .7 + v * .014); if sights.ride.is_empty(): Sfx.loop("wind", maxf(weather.gust(), clampf((v - (18 if not car or not car.spec.has("cls") else 7)) / 40, 0, 1) * (.5 if not car or not car.spec.has("cls") else .8)), .85 + v * .01)
	# 가까운 차 네 대와 경찰차 두 대: 다가오면 높고 멀어지면 낮다
	var mine := Vector2(car.vx, car.vz) if car else Vector2.ZERO; var near := []; var cops := []
	if not me.inside: for c in cars.list:
		if c == car or c.dead or c.mode == "park": continue
		var u := Vector2(c.x - px, c.z - pz); var d := u.length()
		if d < 90 and (c.driver or c.mode != "player"): near.append([d, c, u / maxf(d, 1)])
		if stars > 0 and c.mode == "police" and d < 320: cops.append([d, c, u / maxf(d, 1)])
	near.sort_custom(func(a, b): return a[0] < b[0]); cops.sort_custom(func(a, b): return a[0] < b[0])
	for i in 4:
		if i >= near.size(): Sfx.passing(i, "i4", Vector3.ZERO, 0, 1, 0); continue
		var c = near[i][1]; var vv := Vector2(c.vx, c.vz); Sfx.passing(i, c.spec.snd, Vector3(c.x, c.y + .6, c.z), vv.length(), 343.0 / clampf(343.0 + (vv - mine).dot(near[i][2]) * 1.4, 240, 480), .55)
	for i in 2:
		if i >= cops.size(): Sfx.siren(i, Vector3.ZERO, 1, false); continue
		var c = cops[i][1]; Sfx.siren(i, Vector3(c.x, c.y + 1.6, c.z), 343.0 / clampf(343.0 + (Vector2(c.vx, c.vz) - mine).dot(cops[i][2]), 260, 450), true)
	# 동네마다 다른 배경 소리
	_far_t -= dt; var kind := World.district(px, pz); var night: float = 1.0 if hour > 21 or hour < 5.5 else 0.0; var shore := World.shore(px, pz); var tall: float = {tower = 1.0, mid = .75, old = .5, row = .4}.get(kind, .1); var up := clampf((me.y - World.land(px, pz)) / 60, 0, .7)
	var busy: float = {tower = 1.0, mid = .85, old = .45, fact = .25, beach = .15, row = .2}.get(kind, .0) * (1 - night * .45); var calm: float = {row = .8, old = .5, sub = .45, fact = .7, mid = .25, beach = .3}.get(kind, 0.0) * (1 - night * .4); var green := (1.0 if kind == "sub" else .35 if kind in ["row", "beach"] else 0.0); var g := (1.0 - up) * (.32 if me.inside else .75 if car else 1.0); var dry: float = (1.0 - weather.rain * .7) * (.2 if weather.winter else 1.0)
	if shore < 0: busy *= .3; calm = 0.0; green = 0.0
	_wet_t -= dt
	if _wet_t <= 0 and shore < 140: # 둘레에 물이 넓으면 바다, 좁으면 강
		_wet_t = 1.5; var n := 0
		for q in 8: var o := Vector2.from_angle(q * PI / 4) * 260; n += int(World.land(px + o.x, pz + o.y) < 0)
		_open = clampf((n - 1) / 2.0, 0, 1)
	var rural := kind in ["wild", "town"] and shore > 0; var wood := rural and World.soil(px, pz, 3) > 90; var out_g := g * dry * (1.0 if rural else 0.0); var folks := 0
	for p in people.list: if p != me and not p.hidden and p.inside == me.inside and p.down <= 0 and p.flee <= 0 and absf(p.x - px) < 16 and absf(p.z - pz) < 16: folks += 1
	Sfx.ambient({field = (0.0 if wood else .3) * (1 - night) * out_g, meadow = (.32 if wood else .1) * (1 - night) * out_g, cric = night * .24 * out_g, river = clampf((70 - shore) / 70, 0, 1) * (1 - _open) * .3 * g + (clampf(v / 16, 0, 1) * .5 if car and Rides.boat(car) else 0.0), walla = clampf((folks - 3) / 9.0, 0, 1) * (.3 if not car else .1) * (1.0 if not me.inside else 1.3),
		city = busy * .26 * g, street = calm * .24 * g, park = green * .26 * (1 - night) * g * dry, night = maxf(green, .12) * night * .2 * g * dry, sea = clampf((130 - shore) / 140, 0, 1) * _open * .34 * g, beach = (.24 if kind == "beach" and shore < 120 and not night else 0.0) * g * dry}, dt)
	Sfx.space(tall if not me.inside else .1, 2 if me.inside else (1 if car else 0), dt)
	_call_t -= dt; _cough_t -= dt
	if _call_t <= 0 and not me.inside: # 멀리서 한 번씩 들리는 짐승
		_call_t = randf_range(14, 38); var a := randf() * TAU; var r := randf_range(35, 80); var c := Vector3(px + cos(a) * r, me.y + 4, pz + sin(a) * r)
		if shore < 90 and night == 0: Sfx.at("gull", c + Vector3.UP * 10, .55, randf_range(.92, 1.08), 16)
		elif rural and hour > 5 and hour < 8 and not wood: Sfx.at("rooster", c, .5, randf_range(.95, 1.05), 16)
		elif rural and night == 0: Sfx.at("crow" if wood or randf() < .4 else "cow" if World.wild(c.x, c.z, 1) > 60 or randf() < .3 else "dog", c, .5, randf_range(.92, 1.06), 15)
		elif kind in ["sub", "row", "town"]: Sfx.at("dog", c, .4, randf_range(.9, 1.1), 14)
	if _cough_t <= 0 and not car: # 지나가는 사람의 기침이나 웃음
		_cough_t = randf_range(15, 40)
		for p in people.list: if p.kind == "ped" and p != me and not p.hidden and p.inside == me.inside and p.down <= 0 and p.flee <= 0 and Vector2(p.x - px, p.z - pz).length() < 12: Sfx.voice("cough" if randf() < .6 else "laugh", p.fem, Vector3(p.x, p.y + 1.6, p.z), .5); break
	if _far_t <= 0: _far_t = randf_range(70, 200); if busy > .3 and stars == 0: Sfx.play("sirenfar", .16)

func _process(dt: float) -> void:
	City.at = 19; _lights(dt); City.at = 20
	_fps = lerpf(_fps, 1 / maxf(dt, .001), .03)
	if auto_quality and state == "play":
		_slow = _slow + dt if _fps < 44 else maxf(0, _slow - dt)
		if _slow > 5 and quality == 2 and lumen.ease_off(get_viewport()): _slow = 0 # 흐려지기 전에 빛 효과부터 덜어 본다
		elif _slow > 5 and quality > 0: _slow = 0; set_quality(quality - 1)

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if hud and state == "play" and OS.has_feature("mobile"): hud.open_menu()
		if state != "title" and hud: save()
