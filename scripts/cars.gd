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
	police = {name = "순찰차", L = 5.0, W = 1.96, max = 41.0, acc = 15.0, hp = 150.0, h = 1.45, m = 1.7, gp = 40.0, soft = .8, turn = 1.08, rwd = true, snd = "v8"},
}
const PAINT := ["#e9e7e1", "#e9e7e1", "#2a2e35", "#8e969c", "#5a6670", "#2f5d8a", "#a63a30", "#d8a23a", "#3e6b58", "#7a4a35"]

class Car:
	var e: World.Edge = null; var dr := 1.0; var s := 0.0; var ne: World.Edge = null; var nd := 1.0; var leg := 0; var lane := 6.1; var cruise := 1.0; var slowt := 0.0; var jam := 0.0 ## 달리는 길, 방향(1이면 a에서 b로), 길 위의 거리, 다음 길과 방향, 교차로 안인가, 고속도로 차로, 성격(빠르기 배율)
	var bank := 0.0 ## 길이 옆으로 기운 만큼
	var type := "sedan"; var spec: Dictionary; var color := Color.WHITE
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var pitch := 0.0; var roll := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0; var w := 0.0; var steer := 0.0; var spin := 0.0
	var thr := 0.0; var brake := 0.0; var st := 0.0; var hand := false
	var hp := 100.0; var air := 0.0; var grounded := true; var dead := false; var burn := 0.0; var skid := false
	var mode := "park" # park, traffic, police, flee, player
	var stuck := 0.0; var rev := 0.0; var ignore := 0.0; var wait := 0.0; var path := PackedVector2Array(); var pt := 0.0
	var mission := false; var driver := true; var officer = null; var hit_t := 0.0; var honk := 0.0; var gone := false; var own := -1; var lock := false; var alarm := 0.0; var cp := 0; var place := 0; var dmg := Color(0, 0, 0, 0); var gear := 0; var rpm := .3; var shift := 0.0; var dive := 0.0; var divev := 0.0; var rollv := 0.0; var bob := 0.0; var bobv := 0.0; var hold := 0.0; var role := 0; var skill := 1.0; var rw := 0.0 ## 멈춘 뒤 후진으로 넘어가기까지
	func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
	func fix() -> void: hp = spec.hp; dmg = Color(0, 0, 0, 0)
	func speed() -> float: return vx * sin(yaw) + vz * cos(yaw)

var list: Array[Car] = []
var game # game.gd
var _mm := {}
var _wheel: MultiMesh
var _beam: MultiMesh
var _blob: MultiMesh ## 차 밑 그늘
var _flash: MultiMesh
var _beam_mat: StandardMaterial3D
var _light_mat: ShaderMaterial; var _mf := {}; var _ms := {}; var _wheelf: MultiMesh
var _spawn_t := 0.0
const CAP := 48

# ---------- 모양 ----------
func _build(t: String) -> Array:
	var s: Dictionary = TYPES[t]; var L: float = s.L / 2; var W: float = s.W / 2; var H: float = s.h
	var pa: Geo; var mi := Geo.new(); var de := Geo.new(); var li := Geo.new(); var gl := Geo.new(); var dec := Geo.new()
	var w := Color.WHITE; var dark := Color("#141619"); var trim := Color("#2a2e32"); var chrome := Color("#b9bec2"); var gc := Color("#10181f")
	var o := CarBody.shape(t, L); var belt: float = o.belt; var hood: float = o.hood; var trunk: float = o.trunk; var low: float = o.low; var c1: float = o.c1; var c2: float = o.c2; var c3: float = o.c3; var wr: float = s.get("wr", 1.0); var big: bool = o.box > .4
	var wt := W * lerpf(.70, .80, o.box); pa = CarBody.mesh(t, W, L, H, wr)
	for sd in [-1.0, 1.0]:
		mi.ball(Vector3(sd * (W + .075), belt + .07, c3 - .22), Vector3(.10, .07, .055), w, 12); de.quad(Vector3(sd * (W + .075), belt + .07, c3 - .279), Vector3(-.075, 0, 0), Vector3(0, .05, 0), Vector3(0, 0, -1), Color("#6f7d86")); de.box(sd * (W - .02), belt + .015, c3 - .22, .16, .03, .05, dark)
		for zz in [-1, 1]: de.disc(Vector3(sd * W * .60, .33 * wr + .065, zz * L * .62), .375 * wr, sd, Color("#050506"), 20) # 바퀴집 안
	de.box(0, low - .02, 0, W * 1.62, .07, L * 1.86, Color("#08090a"))
	for zz in [-1, 1]: de.box(0, low + .0, zz * L * .62, W * 1.2, .5, .86 * wr, Color("#050506"))
	var ny := low + .15 if big else .42; var nz := .055; de.box(0, ny, L + nz - .02, .46, .11, .025, Color("#ecebe4")); de.box(0, ny + (.12 if not big else .02), -L - nz + .02, .46, .11, .025, Color("#ecebe4"))
	for q in 5: for e in [-1, 1]: de.box(-.15 + q * .075, ny + .027 + (0.0 if e > 0 else .12 if not big else .02), e * (L + nz - .006), .04, .055, .006, Color("#33383c"))
	if t == "sport": for sd in [-1, 1]: _rod(de, Vector3(sd * W * .5, .27, -L + .1), Vector3(sd * W * .5, .27, -L - .05), .05, chrome)
	else: _rod(de, Vector3(W * .55, low + .03, -L + .2), Vector3(W * .55, low + .03, -L - .02), .032, chrome)
	if t == "truck": # 짐칸: 검은 바닥판, 난간, 짐
		var bz := -L * .53; var bl := L * .43
		de.quad(Vector3(0, trunk + .032, bz), Vector3(W * .82, 0, 0), Vector3(0, 0, -bl), Vector3.UP, Color("#1d2022"))
		for q in 9: de.box(-W * .72 + q * W * .18, trunk + .03, bz, .035, .02, bl * 1.96, Color("#2c3033"))
		for sd in [-1, 1]: mi.box(sd * W * .89, trunk + .0, bz, .15, .16, bl * 2.06, w); de.box(sd * W * .89, trunk + .155, bz, .11, .02, bl * 2.0, trim)
		mi.box(0, trunk + .0, bz - bl, W * 1.8, .16, .08, w); de.box(0, trunk - .12, -L - .005, .3, .05, .03, dark)
		de.box(-W * .35, trunk + .04, bz + bl * .7, .7, .3, .42, Color("#33383c")); de.box(W * .3, trunk + .04, bz + bl * .2, .55, .24, .8, Color("#a8804f"))
	if t == "taxi": li.body([[H + .02, .32, .12], [H + .17, .27, .08]], Color(1, .86, .42), 4, 14); 
	if t == "taxi":
		for sd in [-1.0, 1.0]: dec.quad(Vector3(sd * (W + .008), .7, -.1), Vector3(0, 0, -sd * L * .42), Vector3(-sd * .006, .065, 0), Vector3(sd, 0, 0), w, Vector4(.5, 1 - 992.0 / 1024, 1, 1 - 976.0 / 1024)); dec.quad(Vector3(sd * (W + .01), .5, .3), Vector3(0, 0, -sd * .36), Vector3(0, .12, 0), Vector3(sd, 0, 0), w, Vector4(.75, 1 - 964.0 / 1024, 1, 1 - 926.0 / 1024))
		de.box(0, H + .02, -.55, .36, .34, .95, trim); for sd in [-1.0, 1.0]: de.quad(Vector3(sd * .186, H + .19, -.55), Vector3(0, 0, -sd * .44), Vector3(0, .13, 0), Vector3(sd, 0, 0), Color("#d8402f"))
	if t == "suv":
		for sd in [-1, 1]: de.box(sd * wt * .84, H + .05, (c1 + c2) / 2, .05, .04, (c2 - c1) * .9, chrome); de.box(sd * (W + .02), .42, 0, .1, .06, L * .8, trim)
	if t == "sport":
		mi.body([[trunk + .15, W * .84, .14, 0, -L + .2], [trunk + .185, W * .86, .15, 0, -L + .2]], w, 5, 16)
		for sd in [-1, 1]: de.box(sd * W * .6, trunk - .04, -L + .22, .04, .22, .12, trim)
		for sd in [-.22, .22]: de.quad(Vector3(sd, hood + .015, L * .62), Vector3(.09, 0, 0), Vector3(0, .012, -L * .1), Vector3.UP, trim)
	if t == "police":
		for sd in [-1.0, 1.0]: dec.quad(Vector3(sd * (W + .012), .62, .1), Vector3(0, 0, -sd * .62), Vector3(-sd * .008, .2, 0), Vector3(sd, 0, 0), w, Vector4(.5, 1 - 966.0 / 1024, .75, 1 - 926.0 / 1024))
		de.box(0, H + .02, 0, 1.15, .06, .26, dark); for q in [-1, 1]: de.box(q * .26, .3, L + .07, .05, .36, .07, dark)
		for q in 2: de.box(0, .36 + q * .2, L + .085, .78, .045, .05, dark)
	if t in ["van", "hatch"]: for sd in [-1, 1]: de.box(sd * wt * .8, H + .03, (c1 + c2) / 2, .05, .05, (c2 - c1) * .86, trim)
	var pm := _shine(.05, .2); pm = pm.duplicate(); _shines.append(pm)
	for e in [["body", 1.0], ["cz", Vector4(o.c0, o.c1, o.c2, o.c3)], ["dim", Vector4(W, L, H, belt)], ["frm", Vector4(hood, trunk, low, o.mid)], ["box", o.box], ["kind", float(["sedan", "sport", "hatch", "van", "suv", "truck", "taxi", "police"].find(t))]]: pm.set_shader_parameter(e[0], e[1])
	var pmesh := pa.mesh(pm); pmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh().surface_get_arrays(0)); pmesh.surface_set_material(1, _shine(.05, .2))
	var dmesh := de.mesh(_shine(.03, .45))
	if dec.p.size(): dmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dec.mesh().surface_get_arrays(0)); dmesh.surface_set_material(1, City._mats.road)
	if li.p.is_empty(): li.box(0, low, 0, .02, .02, .02, dark)
	return [pmesh, dmesh, li.mesh(_light_mat)]

func _rod(g: Geo, a: Vector3, b: Vector3, r: float, c: Color) -> void: # 배기관
	var rs := []; for v in [a, b]: var k := PackedVector3Array(); for q in 10: k.append(v + Vector3(cos(TAU * q / 10), sin(TAU * q / 10), 0) * r); rs.append(k)
	g.loft(rs, c)

var _shines: Array[ShaderMaterial] = []
func _shine(base: float, rough: float) -> ShaderMaterial:
	for m in _shines: if m.get_shader_parameter("base") == base and not m.get_shader_parameter("body"): return m
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/car.gdshader"); m.set_shader_parameter("base", base); m.set_shader_parameter("rough", rough); _shines.append(m); return m

func setup(g) -> void:
	game = g
	_light_mat = ShaderMaterial.new(); _light_mat.shader = load("res://scripts/carlight.gdshader")
	for t in TYPES:
		var m := _build(t)
		# 가까운 차, 먼 차(고운 정도를 줄인 것), 그림자만 던지는 거친 차체
		_mm[t] = [Geo.multi(self, m[0], CAP, true, false), Geo.multi(self, m[1], CAP, false, false), Geo.multi(self, m[2], CAP, false, false)]
		_mf[t] = [Geo.multi(self, Geo.coarse(m[0], .045), CAP, true, false), Geo.multi(self, Geo.coarse(m[1], .025), CAP, false, false), Geo.multi(self, m[2], CAP, false, false)]
		_ms[t] = Geo.multi(self, Geo.coarse(m[0], .14, 1), CAP, false, true); (get_child(-1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for mm: MultiMesh in _mm[t] + _mf[t] + [_ms[t]]: mm.instance_count = 0; mm.use_custom_data = true; mm.instance_count = CAP # 찌그러진 정도를 차마다 넘긴다
	var wg := Geo.new(); var rub := Color("#1b1d1f"); var rim := Color("#9ba2a7"); var prof := [[-.115, .27], [-.1, .325], [-.06, .335], [.06, .335], [.1, .325], [.115, .27]]
	var rr := []
	for e in prof:
		var ring := PackedVector3Array(); for q in 22: var a := TAU * q / 22; ring.append(Vector3(e[0], sin(a) * e[1], cos(a) * e[1]))
		rr.append(ring)
	wg.loft(rr, rub, false)
	for sd in [-1, 1]:
		wg.disc(Vector3(sd * .07, 0, 0), .27, sd, Color("#23272a"), 18); wg.disc(Vector3(sd * .075, 0, 0), .15, sd, Color("#4d5458"), 16)
		for q in 20:
			var a := TAU * q / 20; var b := TAU * (q + 1) / 20; var va := Vector3(0, sin(a), cos(a)); var vb := Vector3(0, sin(b), cos(b)); var x := Vector3(sd * .118, 0, 0)
			var k := [x + va * .235, x + vb * .235, x + vb * .275, x + va * .275]
			if sd > 0: k.reverse()
			wg.patch(k[0], k[1], k[2], k[3], rim)
		for q in 5: for e in [-.13, .13]: var a: float = TAU * q / 5 + e; var a2: float = TAU * q / 5 + e * .75; var u := Vector3(0, sin(a2), cos(a2)); wg.quad(Vector3(sd * .112, 0, 0) + u * .14, Vector3(0, -cos(a), sin(a)) * .02 * -sd, u * .115, Vector3(sd, 0, 0), rim)
		wg.disc(Vector3(sd * .12, 0, 0), .045, sd, rim, 10)
	var wm := wg.mesh(Geo.mat({roughness = .4, metallic_specular = .6, cull_mode = 2})); _wheel = Geo.multi(self, wm, CAP * 4, false, false); _wheelf = Geo.multi(self, Geo.coarse(wm, .03), CAP * 4, false, false)
	var sg := Geo.new(); sg.flat(0, 0, 0, 1, 1, Color(0, 0, 0, .75))
	_blob = Geo.multi(self, sg.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, render_priority = -1})), CAP, false, false)
	var bg := Geo.new(); bg.flat(0, 0, 0, 1, 1, Color.WHITE)
	_beam_mat = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_beam = Geo.multi(self, bg.mesh(_beam_mat), CAP, false, false)
	var fg := Geo.new(); fg.box(0, 0, 0, .5, .13, .22, Color.WHITE)
	_flash = Geo.multi(self, fg.mesh(Geo.mat({shading_mode = 0})), 24, true, false)

func make(type: String, x: float, z: float, yaw: float, mode := "park", col := "", y := -999.0) -> Car:
	var c := Car.new(); c.type = type; c.spec = TYPES[type]; c.hp = c.spec.hp; c.x = x; c.z = z; c.yaw = yaw; c.y = City.ground(x, z, y); c.mode = mode; c.driver = mode != "park"
	c.color = Color(col) if col else Color("#f2b61c") if type == "taxi" else Color("#eef0f0") if type == "police" else Color(PAINT[randi() % PAINT.size()])
	if type == "sport" and not col: c.color = Color(["#c9302c", "#e5b32b", "#1f7a8c", "#efefef"][randi() % 4])
	list.append(c); return c

# ---------- 물리 ----------
func step(c: Car, dt: float) -> void:
	var f := c.fwd(); var r := Vector2(-f.y, f.x)
	var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var s := c.spec
	var off: bool = not World.paved(c.x, c.z) and World.on_way(c.x, c.z, c.y).is_empty()
	c.skid = false; var vf0 := vf
	if c.dead: c.thr = 0; c.brake = 0; c.st = 0
	var top: float = s.max * (.72 if off else 1.0) * (1.0 if c.mode in ["player", "police", "flee", "race"] else .8)
	_gearbox(c, vf, s.max, dt)
	if c.grounded:
		var wet: float = game.weather.grip() if c == game.car or c.mode in ["race", "police"] else 1.0
		if c.thr > 0: vf += (s.acc * c.thr * maxf(0, 1 - vf / top) * (.3 if c.shift > 0 else 1.08) if vf >= -.5 else 22.0) * dt
		if c.brake > 0:
			if vf > .5: c.rw = .28 if c == game.car else 0.0; vf = maxf(0, vf - (17 + s.gp * .22) * lerpf(.75, 1.0, wet) * c.brake * dt)
			elif c.rw > 0: c.rw -= dt; vf = 0
			else: vf = maxf(-9, vf - s.acc * .6 * c.brake * dt)
		elif c.thr <= 0: vf -= vf * (1.6 if c.dead or not c.driver else .45) * dt
		if c.hand: vf -= signf(vf) * minf(absf(vf), 9 * dt)
		vf -= vf * .02 * dt
		# 타이어가 버티는 옆힘에는 한계가 있다. 넘으면 바깥으로 밀려난다
		var hold: float = s.gp * s.get("grip", 1.0) * wet * (.6 if off else 1.0)
		if c.hand: hold *= .3
		elif s.has("rwd") and c.thr > .8 and absf(c.steer) > .7 and vf > 5 and vf < 19: hold *= .72 # 뒷바퀴 굴림은 힘을 주면 뒤가 흐른다
		elif c.brake > .7 and vf > 12: hold *= .85
		if absf(vr) > 6: hold *= .82
		vr -= signf(vr) * minf(minf(absf(vr) * (7.5 if not c.hand else 2.2), hold) * dt, absf(vr))
		c.skid = (absf(vr) > 3.8 or (c.brake > .5 and vf > 9) or (c.thr > .9 and vf > .5 and vf < 5 and s.acc > 14)) and not off
		c.steer = move_toward(c.steer, c.st, ((5.5 if absf(c.st) > .05 else 8.0) if c != game.car else (lerpf(5.2, 2.6, clampf(absf(vf) / 34, 0, 1)) if absf(c.st) > .05 and c.st * c.steer >= 0 else 8.5)) * dt) # 빠를수록 핸들이 무겁다
		var tw: float = -c.steer * clampf(vf / 6.0, -1, 1) * 2.5 * s.turn / (1 + absf(vf) * .038) * (1.45 if c.hand else 1.0)
		if c == game.car and not c.hand and vf > 8: var lim: float = hold * lerpf(1.02, .52, clampf((vf - 11) / 20, 0, 1)) / vf; tw = clampf(tw, -lim, lim) # 빠를 때는 타이어가 버틸 만큼만 돈다
		if absf(vr) > 1.5 and vf > 6: tw -= clampf(vr * (.03 if c.hand else .075), -.9, .9) # 미끄러지는 쪽으로 차가 스스로 자세를 잡는다
		c.w += (tw - c.w) * minf(1, 8 / sqrt(s.m / 1.5) * dt)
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
			var wd: float = s.W * .4; var bk := atan((City.ground(c.x - r.x * wd, c.z - r.y * wd, c.y) - City.ground(c.x + r.x * wd, c.z + r.y * wd, c.y)) / (wd * 2)); c.bank = lerpf(c.bank, clampf(bk, -.5, .5), minf(1, 12 * dt))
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
	c.bobv += (-c.bob * 120 - c.bobv * 9 / s.soft) * dt; c.bob = clampf(c.bob + c.bobv * dt, -.16, .12)
	# 벽 충돌
	for o in [s.L / 2 - .9, 0.0, -s.L / 2 + .9]:
		var ox: float = f.x * o; var oz: float = f.y * o
		for h in City.hits(c.x + ox, c.z + oz, .92, c.y + .3):
			var k: City.Col = h[3]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if k.prop:
				if Vector2(c.vx, c.vz).length() > 5: City.break_prop(k, c.vx, c.vz); c.vx *= .9; c.vz *= .9; Sfx.at("bump", Vector3(c.x, c.y + .6, c.z), .8, randf_range(.9, 1.1)); continue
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
	if c.gear < 4 and k > GEARS[c.gear + 1] and c.shift <= 0: c.gear += 1; c.shift = .16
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
	var f := c.fwd(); var ff := -(nx * f.x + nz * f.y); var rr := -(nx * -f.y + nz * f.x); var add := clampf((v - 3) * .032, .02, .55) / sqrt(c.spec.m / 1.5); var before := maxf(c.dmg.r, c.dmg.g)
	if ff > .6: c.dmg.r = minf(1, c.dmg.r + add)
	elif ff < -.6: c.dmg.g = minf(1, c.dmg.g + add)
	elif rr < 0: c.dmg.b = minf(1, c.dmg.b + add)
	elif rr > 0: c.dmg.a = minf(1, c.dmg.a + add)
	Sfx.at("bump" if v < 5 else ("crash" if v < 14 else "crunch"), Vector3(c.x, c.y + .6, c.z), clampf(v / 13, .2, 1), randf_range(.9, 1.1), 11)
	if before < .4 and maxf(c.dmg.r, c.dmg.g) >= .4: Sfx.at("glass", Vector3(c.x, c.y + .6, c.z), .8, randf_range(.9, 1.1)); game.shatter(c, 1.0 if c.dmg.r >= c.dmg.g else -1.0)
	game.sparks(c, v)
	hurt(c, (v - 3) * (.55 if c == game.car else 1.5))
	if c == game.car: game.bump(v)
	if by: game.car_hit(c, by, v)

func hurt(c: Car, d: float) -> void:
	if c.dead: return
	c.hp -= d
	if c.hp <= 0: c.hp = 0; c.dead = true; c.burn = 0; game.car_dead(c)

func collide_pairs() -> void:
	for a in list.size():
		var A := list[a]
		for b in range(a + 1, list.size()):
			var B := list[b]; var dx := B.x - A.x; var dz := B.z - A.z
			if absf(dx) > 6 or absf(dz) > 6 or absf(A.y - B.y) > 1.4: continue
			var fa := A.fwd(); var fb := B.fwd()
			for p in [1.35, 0.0, -1.35]:
				for q in [1.35, 0.0, -1.35]:
					var ax: float = fa.x * p; var az: float = fa.y * p; var bx: float = fb.x * q; var bz: float = fb.y * q
					var ex := B.x + bx - A.x - ax; var ez := B.z + bz - A.z - az; var d := sqrt(ex * ex + ez * ez) + .001
					if d >= 1.9: continue
					var nx := ex / d; var nz := ez / d; var o := (1.9 - d) / 2
					var ma: float = 2 * B.spec.m / (A.spec.m + B.spec.m); var mb := 2 - ma # 가벼운 쪽이 더 밀린다
					A.x -= nx * o * ma; A.z -= nz * o * ma; B.x += nx * o * mb; B.z += nz * o * mb
					var v := (A.vx - B.vx) * nx + (A.vz - B.vz) * nz
					if v > 0:
						_impulse(A, -nx, -nz, v * .62 * ma, ax, az); _impulse(B, nx, nz, v * .62 * mb, bx, bz)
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
	var flee := c.mode == "flee"; var pos := Vector2(c.x, c.z); var v := c.speed(); var look := 5 + absf(v) * .55; var e := c.e
	for _q in 2: var a := e.at(c.s); c.s = clampf(c.s + (pos - a[0]).dot(a[1]), 0, e.len)
	var q := c.s if c.dr > 0 else e.len - c.s; var stop_at := e.len - cut_of(e, 1 if c.dr > 0 else 0); var cruise := e.pace() * c.cruise * (1.65 if flee and e.k != "hw" else 1.0); var t: Vector2; var left := stop_at - q; var off := _off(c, e); var n := end_node(e, c.dr)
	var turn := 0.0
	if not c.ne: # 지도 끝이나 막다른 곳
		var edge := 12.0
		if left < 45 + edge and Vector2(c.x - game.px, c.z - game.pz).length() > 40 and not game.on_screen(c.x, c.z): c.gone = true; return
		if e.one and left < 25 + edge and Vector2(c.x - game.px, c.z - game.pz).length() > 25: c.gone = true; return # 고속도로에서는 거꾸로 돌지 않는다
		if left < 12 + edge: c.dr = -c.dr; _pick_next(c); return
		if left < 12 + edge + v * 1.6: cruise = minf(cruise, 7.0) # 돌기 전에 줄인다
		t = lane_at(e, c.dr, q + look, off)[0]
	else:
		var P1: Vector2 = lane_at(e, c.dr, stop_at, off)[0]; var c2 := cut_of(c.ne, 0 if c.nd > 0 else 1); var l2 := lane_at(c.ne, c.nd, c2, _off(c, c.ne)); var P2: Vector2 = l2[0]; var gap := maxf(P1.distance_to(P2), .5); var d1: Vector2 = lane_at(e, c.dr, stop_at, 0)[1]; turn = absf(d1.angle_to(l2[1]))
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
	c.ignore -= dt; c.slowt -= dt
	if not flee and c.ignore <= 0: # 앞에 있는 것 피하기
		var f := c.fwd(); var hw := e.k == "hw"; var reach := 5.5 + absf(v) * (.9 if not hw else 1.1); var hit: Car = null; var stop := false
		for o in list:
			if o == c or absf(o.x - c.x) > 40 or absf(o.z - c.z) > 40 or absf(o.y - c.y) > 3: continue
			var dx := o.x - c.x; var dz := o.z - c.z; var a := dx * f.x + dz * f.y
			if a > 1 and a < reach and absf(-dx * f.y + dz * f.x) < 1.75: hit = o; stop = true; break
		if not stop and not hw:
			for p in game.people.list:
				if p.hidden or absf(p.x - c.x) > 12 or absf(p.z - c.z) > 12 or absf(p.y - c.y) > 3: continue
				var dx: float = p.x - c.x; var dz: float = p.z - c.z; var a := dx * f.x + dz * f.y
				if a > 1 and a < reach and absf(-dx * f.y + dz * f.x) < 1.5: stop = true; break
		if stop:
			cruise = minf(cruise, maxf(0, Vector2(hit.vx, hit.vz).dot(f) - 1)) if hit and hw and Vector2(hit.x - c.x, hit.z - c.z).length() > 8 else 0.0; c.wait += dt; c.honk -= dt
			if hw and c.wait > .8 and c.slowt <= 0: c.slowt = 4; c.lane = 6.1 if c.lane < 4 else 2.7 # 옆 차로로 비킨다
			if c.wait > 2.5 and c.honk <= 0 and _near(c) > .4: c.honk = 3 + randf() * 4; Sfx.at("horn" if randf() < .7 else "hornlong", Vector3(c.x, c.y + .6, c.z), .7, randf_range(.82, 1.12), 8)
			if c.wait > 7: c.ignore = 2.5; c.wait = 0
		else: c.wait = 0
	_throttle(c, cruise, v, dt)

func _throttle(c: Car, want: float, v: float, dt: float) -> void:
	c.hand = false
	if c.rev > 0: c.rev -= dt; c.thr = 0; c.brake = .9; c.st = -c.st; return
	c.thr = clampf((want - v) * .5, 0, 1); c.brake = clampf((v - want - .8) * .35, 0, 1) if v > .3 else 0.0
	if want > 2 and absf(v) < .8: c.stuck += dt
	else: c.stuck = maxf(0, c.stuck - dt * 2)
	if c.stuck > 1.6: c.stuck = 0; c.rev = 1.3

func drive_police(c: Car, dt: float) -> void:
	# 눈에서 놓치면 마지막으로 본 자리로 간다
	var tx: float = game.px if game.seen else game.last_seen.x; var tz: float = game.pz if game.seen else game.last_seen.y; var v := c.speed(); var d := Vector2(tx - c.x, tz - c.z).length()
	if c.hold > 0: # 길막이: 지나쳐 가거나 가까이 와서 멈추면 쫓아간다
		c.hold -= dt; c.thr = 0; c.brake = 0; c.st = 0; c.hand = true
		var pv := Vector2(game.car.vx, game.car.vz) if game.car else Vector2.ZERO
		if game.stars == 0 or (d < 45 and (pv.length() < 3 or pv.dot(Vector2(c.x - tx, c.z - tz)) < 0)) or c.hit_t > 0: c.hold = 0; c.hand = false
		return
	if c.officer:
		c.thr = 0; c.brake = 1.0 if v > .3 else 0.0; c.st = 0; return
	if game.stars == 0: # 순찰로 복귀
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var t := Vector2(tx, tz); var want := 38.0
	var foot: bool = game.car == null
	var ty: float = game.me.y; var apart := absf(c.y - ty) > 3.5 # 고속도로 위와 아래처럼 높이가 다르면 길로 돌아간다
	if not game.seen and d < 25: # 마지막으로 본 자리 근처를 뒤진다
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var pv := Vector2(game.car.vx, game.car.vz) if not foot else Vector2.ZERO; var ps := pv.length()
	if game.seen and c.role % 3 == 1 and ps > 9 and d > 34: # 앞질러 막기: 달아나는 쪽 교차로로 먼저 간다
		var ah := Vector2(tx, tz) + pv * clampf(d / 26, 1.2, 4.0); var ae := World.near(ah.x, ah.y, ty, true); var an2 := World.nodes[end_node(ae.e, 1.0 if ae.e.dir(ae.s).dot(pv) > 0 else -1.0)]; tx = an2.x; tz = an2.y; d = 99.0
	if d < 60 and not apart and (d < 9 or not City.blocked(c.x, c.z, tx, tz, 1.2, c.y, ty)):
		if not foot and ps > 11 and d < 13 and c.fwd().dot(pv / ps) > .7: # 옆구리 뒤쪽을 밀어 돌려세우기
			var pf := pv / ps; var pr := Vector2(-pf.y, pf.x); var sd := 1.0 if Vector2(c.x - tx, c.z - tz).dot(pr) > 0 else -1.0
			t = Vector2(tx, tz) - pf * 1.4 + pr * sd * (1.9 if Vector2(c.x - tx, c.z - tz).dot(pf) < -2.5 else .2) + pv * .25; want = ps + 7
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
			if turn > .6: want = 14
	var an := _aim(c, t); c.st = clampf(an * 2.2, -1, 1)
	if absf(an) > .7: want = minf(want, 11)
	_throttle(c, want * (.6 + .05 * game.stars) if want >= 38 or foot else minf(want, 38 * (.64 + .06 * game.stars)), v, dt)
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
		if (d > (300 if wild else 210) and not seen) or d > (420 if wild else 270) or (c.dead and c.burn > 14 and not seen) or (c.mode == "police" and game.stars == 0 and d > 100 and not seen and cops > 1): c.gone = true; continue
		if c.mode == "park" and not seen and d > 150: c.gone = true; continue
		match c.mode:
			"traffic":
				if c.e and c.e.k in ["hw", "ramp"]: hw += 1
				else: tr += 1
			"police": cops += 0 if c.dead else 1; by = by or (not c.dead and d < 110)
			"park": pk += 1
	list = list.filter(func(c): return not c.gone)
	if hw < (12 if up else 4) * game.traffic_max / 15 and randf() < .7: spawn_road(TRAFFIC[randi() % TRAFFIC.size()], "traffic", 130 if wild else 70, 420 if wild else 230, ["hw"])
	if tr < (5 if up else game.traffic_max * .4 if wild else game.traffic_max):
		var r := randf(); spawn_road("sedan" if r < .24 else "hatch" if r < .36 else "suv" if r < .54 else "taxi" if r < .8 else "van" if r < .88 else "truck" if r < .96 else "sport", "traffic", r0, r0 * 2 + 80)
	if cops < [1, 1, 2, 3, 4, 6][game.stars] + (1 if game.stars > 1 and not by else 0) and game.unseen < 3: # 가까이에 한 대도 없으면 한 대 더, 더 가까운 골목에서
		var nc := spawn_road("police", "police", 60, 170 if by else 115) if not up else spawn_road("police", "police", 60, 200, ["hw"])
		if nc: _roles += 1; nc.role = _roles
	_block_t -= .25
	if game.stars >= 3 and _block_t <= 0 and game.car and game.seen: _roadblock()
	if pk < 9 and City.park_spots.size():
		var s: Dictionary = _near_spot(); var d := Vector2(s.x - game.px, s.z - game.pz).length()
		if d > 30 and d < 140 and not game.on_screen(s.x, s.z) and not game.near_marker(s.x, s.z):
			for o in list:
				if absf(o.x - s.x) < 8 and absf(o.z - s.z) < 8: return
			var r := randf(); var nc := make("hatch" if r < .2 else "sedan" if r < .45 else "suv" if r < .66 else "sport" if r < .78 else "van" if r < .87 else "truck", s.x, s.z, s.yaw); nc.lock = randf() < .55 or nc.type == "sport"

## 앞길을 순찰차 두 대로 가로막는다. 가운데나 인도로 빠져나갈 틈은 있다
var _roles := 0; var _block_t := 8.0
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
	for s in [-1.0, 1.0]: var p: Vector2 = at + r * s * minf(3.9, e.w * .5); var c := make("police", p.x, p.y, atan2(r.x, r.y) + s * .3, "police"); c.hold = 22; _roles += 1; c.role = _roles
	_block_t = 24.0 - game.stars * 3; game.hud.toast("앞에 경찰이 길을 막았어요")

## 멀거나 안 보이는 차는 두 번에 한 번씩 두 배의 시간으로 움직인다
var _beat := 0
func tick(dt0: float) -> void:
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
		if not c.dead and c != game.car:
			match c.mode:
				"traffic", "flee": drive_lane(c, dt)
				"race": game.jobs.drive(c, dt)
				"police": drive_police(c, dt)
				_: c.thr = 0; c.brake = 0; c.st = 0
		if c.mode == "park" and absf(c.vx) + absf(c.vz) < .05 and c.grounded: c.hit_t -= dt; continue
		step(c, dt)
	collide_pairs()

# ---------- 그리기 ----------
func draw(night: float) -> void:
	var n := {}; var nf := {}; var ns := {}; var wi := 0; var wf := 0; var bi := 0; var fi := 0; var eye: Vector3 = game.cam.global_position; var zoom: float = game.cam.fov / 65.0
	_beam_mat.albedo_color = Color("#ffe2a8") * (night * .55)
	_light_mat.set_shader_parameter("gain", .75 + night * .9)
	for t in TYPES: n[t] = 0; nf[t] = 0; ns[t] = 0
	var tm := Time.get_ticks_msec(); var si := 0
	for c in list:
		if ns[c.type] >= CAP or wi >= CAP * 4 or wf >= CAP * 4: continue
		var away := eye.distance_to(Vector3(c.x, c.y, c.z)) * zoom; var far: bool = away > 34 and c != game.car; var cnt := nf if far else n
		var b := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll + c.bank); var o := Vector3(c.x, c.y, c.z); var T := Transform3D(b * Basis(Vector3.RIGHT, c.dive), o + Vector3(0, c.bob, 0)); var k: int = cnt[c.type]; cnt[c.type] += 1
		var mm: Array = _mf[c.type] if far else _mm[c.type]
		if away < 110: var ks: int = ns[c.type]; ns[c.type] += 1; _ms[c.type].set_instance_transform(ks, T); _ms[c.type].set_instance_custom_data(ks, c.dmg)
		for m in mm: m.set_instance_transform(k, T); m.set_instance_custom_data(k, c.dmg)
		mm[0].set_instance_color(k, Color("#1d1b1a") if c.dead else Color(c.color.darkened((1 - c.hp / c.spec.hp) * .2), .3 + (c.get_instance_id() % 60) / 100.0 if c.driver or c == game.car else 1.0))
		var L: float = c.spec.L / 2 * .62; var W: float = c.spec.W / 2 - .14; var wr: float = c.spec.get("wr", 1.0); var base := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.bank)
		for q in 4:
			var fr := q < 2; var wb := base
			if fr: wb = wb * Basis(Vector3.UP, -c.steer * .45)
			var wt := Transform3D((wb * Basis(Vector3.RIGHT, c.spin)).scaled_local(Vector3.ONE * wr), o + base * Vector3(W if q % 2 else -W, .33 * wr, L if fr else -L))
			if far: _wheelf.set_instance_transform(wf, wt); wf += 1
			else: _wheel.set_instance_transform(wi, wt); wi += 1
		if si < CAP: _blob.set_instance_transform(si, Transform3D(base * Basis.from_scale(Vector3(c.spec.W * 1.75, 1, c.spec.L * 1.4)), Vector3(c.x, City.ground(c.x, c.z, c.y) + .04, c.z))); si += 1
		if night > .05 and c.driver and not c.dead and bi < CAP:
			_beam.set_instance_transform(bi, Transform3D(base * Basis.from_scale(Vector3(9, 1, 19)), o + base * Vector3(0, .14, c.spec.L / 2 + 7))); bi += 1
		if c.type == "police" and fi < 23:
			var on: bool = c.mode == "police" and game.stars > 0 and not c.dead; var ph := (tm / 130) % 2 == 0
			for sd in 2:
				_flash.set_instance_transform(fi, T * Transform3D(Basis.IDENTITY, Vector3(.3 if sd else -.3, c.spec.h + .06, 0)))
				_flash.set_instance_color(fi, (Color(3, .15, .1) if sd else Color(.15, .3, 3.2)) if on and (sd == 0) == ph else (Color(.5, .08, .06) if sd else Color(.06, .1, .5))); fi += 1
	for t in TYPES:
		for m in _mm[t]: m.visible_instance_count = n[t]
		for m in _mf[t]: m.visible_instance_count = nf[t]
		_ms[t].visible_instance_count = ns[t]
	_blob.visible_instance_count = si; _wheel.visible_instance_count = wi; _wheelf.visible_instance_count = wf; _beam.visible_instance_count = bi; _flash.visible_instance_count = fi
