class_name People
extends Node3D
## 사람: 모양과 동작, 보행자 AI, 경찰관 AI

class Person:
	var kind := "ped" # player, ped, cop, npc
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var vy := 0.0
	var speed := 0.0; var phase := 0.0; var hidden := false; var gone := false
	var tx := 0.0; var tz := 0.0; var lx := 0.0; var lz := 0.0; var flee := 0.0; var fx := 0.0; var fz := 0.0
	var down := 0.0; var fall := 0.0; var kx := 0.0; var kz := 0.0; var punch := 0.0; var air := false; var walk := 1.4; var hp := 60.0; var car = null; var wave := false
	var top := Color.WHITE; var legs := Color.WHITE; var skin := Color.WHITE; var hair := Color.WHITE; var size := 1.0; var long := false; var cap := false; var jacket := false; var kit := false; var bare := false; var shades := false; var hat := ""; var umb := false; var rainy := 1.0; var umbc := Color.WHITE; var inner := Color.WHITE; var kitc := Color.WHITE; var hatc := Color.WHITE; var shoes := Color("#23211f")

	var inside := false; var hands := 0.0; var stop := 0.0; var call := 0.0; var callk := 0.0; var calltag := ""; var callcar := ""; var callwear := ""; var say := ""; var say_t := 0.0; var hello := 0.0; var met := false; var robbed := false; var after := false; var guardian := false
	# 싸움
	var maxhp := 60.0; var atk := ""; var at := 0.0; var ad := 1.0; var struck := false; var stag := 0.0; var stance := 0.0; var guard := false; var aim := false; var kick := 0.0; var weapon := "fist"
	var ko := false; var boss := false; var ally := false; var wait := false; var token := false; var cool := 0.0; var warn := 0.0; var shot_t := 0.0; var skill := 1.0; var grudge := 0.0; var hurt_t := 0.0; var phase0 := randf() * 6
	var path := PackedVector2Array(); var pt := 0.0; var follow = null

var list: Array[Person] = []
var game
var _m := {}
var _bind := []
var _body := []; var _bm := {} ## 이어진 몸: 뼈대로 움직이는 그물 하나가 한 사람
var _blob: MultiMesh ## 발밑 그늘
var _t := 0.0
const CAP := 48
const HIP := .92
const TOPS := ["#c9543c", "#2f6f7d", "#e4d6b8", "#39434d", "#8a9a5b", "#d99a3a", "#6b4a68", "#f0efe9", "#44638a", "#b7776a"]
const LEGS := ["#2b3440", "#4a4f57", "#3b5270", "#6d5b48", "#1f2226", "#8b8778"]
const SKIN := ["#e8bd98", "#dcae86", "#c99468", "#f0cbaa", "#a87550"]
const INNER := ["#efece4", "#d8d4c8", "#2b2f36", "#9fb4bd", "#c98f74"]
const HAIR := ["#1c1816", "#2a201b", "#3a2a20", "#15161a", "#6b4a30", "#8d8d8d"]

func setup(g) -> void:
	game = g
	var w := Color.WHITE; var d1 := w.darkened(.16)
	var cloth := Geo.mat({roughness = .88, metallic_specular = .25, rim_enabled = true, rim = .25, rim_tint = .6}); var skin := Geo.mat({roughness = .55, metallic_specular = .35, rim_enabled = true, rim = .2, rim_tint = .7}); var hm := Geo.mat({roughness = .5, metallic_specular = .45})
	# 열린 겉옷: 앞섶과 깃. 안쪽 옷은 shirt가 그린다
	var face := Geo.new()
	for sd in [-1, 1]:
		face.ball(Vector3(sd * .0312, .1375, .0868), Vector3(.0142, .0074, .0082), Color("#e6e0d8"), 12); face.ball(Vector3(sd * .0308, .1375, .0926), Vector3(.0058, .0062, .0034), Color("#3a2418"), 10); face.ball(Vector3(sd * .0308, .1375, .0944), Vector3(.0027, .0028, .002), Color("#0d0a09"), 8)
		face.ball(Vector3(sd * .0292, .1396, .0955), Vector3(.0011, .0011, .0008), Color(2, 2, 2), 6) # 눈빛
		face.patch(Vector3(sd * .0312 - .0155, .1375, .0905), Vector3(sd * .0312 + .0155, .1375, .0885 if sd > 0 else .0905), Vector3(sd * .0312 + .011, .1435, .094), Vector3(sd * .0312 - .011, .1435, .094), Color("#2b1c15"))
	var cap := Geo.new(); cap.body([[.165, .094, .114], [.2, .094, .113], [.215, .108, .124], [.262, .104, .12, 0, .006], [.285, .06, .07]], w, 2.2, 16); cap.body([[.163, .078, .06, 0, .108], [.176, .08, .062, 0, .1]], Color("#15181c"), 2.2, 14); cap.ball(Vector3(0, .235, .124), Vector3(.018, .02, .008), Color(1.0, 3.6, 2.6), 8)
	# 주인공의 후드와 배낭
	var kit := Geo.new(); var bag := Color("#2c3b45"); var strap := Color("#1c262d")
	kit.body([[.02, .115, .05, 0, -.17], [.06, .13, .066, 0, -.175], [.3, .125, .066, 0, -.172], [.4, .1, .045, 0, -.15]], bag, 3, 14, 2); kit.body([[.06, .095, .03, 0, -.235], [.21, .09, .028, 0, -.235]], bag.lightened(.1), 3.4, 12); kit.box(0, .2, -.262, .16, .01, .012, Color("#e8b04a"))
	for sd in [-1, 1]:
		kit.body([[.08, .02, .012, sd * .115, .108], [.28, .02, .012, sd * .105, .125], [.42, .02, .014, sd * .1, .108], [.49, .02, .03, sd * .1, .03], [.47, .02, .02, sd * .1, -.1]], strap, 3, 8, 2); kit.box(sd * .025, .4, .124, .006, .09, .006, Color("#efe7d8"))
	var ball := Geo.new(); ball.body([[.17, .092, .112], [.21, .093, .114], [.255, .08, .098], [.285, .04, .05]], w, 2.1, 16, 2); ball.body([[.17, .075, .065, 0, .125], [.182, .076, .066, 0, .118]], d1, 2.2, 14)
	var beanie := Geo.new(); beanie.body([[.15, .093, .113], [.2, .095, .115]], d1, 2.1, 16); beanie.body([[.2, .091, .111], [.25, .085, .102], [.295, .05, .06], [.31, .015, .02]], w, 2.1, 16, 2)
	var shades := Geo.new(); for sd in [-1, 1]: shades.body([[.118, .02, .006, sd * .033, .102], [.137, .027, .007, sd * .034, .103], [.155, .026, .006, sd * .034, .102]], Color("#0c0e11"), 3, 12); shades.box(sd * .076, .143, .05, .005, .008, .1, Color("#0c0e11"))
	shades.box(0, .146, .103, .02, .006, .006, Color("#0c0e11"))
	# 손에 드는 것: 팔뚝은 아래(-Y)로 뻗어 있다
	var bat := Geo.new(); var bp := [[.0, .014], [.1, .014], [.3, .019], [.55, .031], [.72, .034], [.76, .02]]; var br := []
	for e in bp:
		var ring := PackedVector3Array(); for q in 10: var a := TAU * q / 10; ring.append(Vector3(cos(a) * e[1], -.31 + sin(a) * e[1], -.09 + e[0]))
		br.append(ring)
	bat.loft(br, Color("#c08a4e")); bat.box(0, -.33, -.02, .034, .04, .16, Color("#2a2523"))
	var pistol := Geo.new(); pistol.box(0, -.5, .045, .03, .2, .04, Color("#2a2d31")); pistol.box(0, -.35, -.005, .028, .045, .1, Color("#1b1d20")); pistol.box(0, -.51, .045, .014, .02, .014, Color("#4a4e54"))
	var gun := Geo.new(); gun.box(0, -.95, .05, .028, .62, .028, Color("#2a2d31")); gun.box(0, -.78, .015, .044, .2, .044, Color("#6b4528")); gun.box(0, -.42, .03, .04, .16, .06, Color("#33373c")); gun.box(0, -.28, .0, .036, .3, .07, Color("#6b4528"))
	var umb := Geo.new(); umb.body([[0, .008, .008], [.95, .008, .008]], Color("#2b2e33"), 2, 6)
	for q in 8:
		var a := TAU * q / 8; var b := TAU * (q + 1) / 8; var A := Vector3(cos(a) * .58, .78, sin(a) * .58); var B := Vector3(cos(b) * .58, .78, sin(b) * .58); var A2 := Vector3(cos(a) * .34, .92, sin(a) * .34); var B2 := Vector3(cos(b) * .34, .92, sin(b) * .34); var tint := w if q % 2 else w.darkened(.12)
		umb.patch(B, A, A2, B2, tint); umb.tri(B2, A2, Vector3(0, .98, 0), tint)
	var hold := Geo.mat({roughness = .45, metallic_specular = .5}); var uc := Geo.mat({roughness = .5, metallic_specular = .4, cull_mode = 2})
	var sh := Geo.new(); sh.flat(0, 0, 0, 1, 1, Color(0, 0, 0, .7))
	for e in [["face", face, 1, hm], ["cap", cap, 1, cloth], ["kit", kit, 1, cloth], ["ball", ball, 1, cloth], ["beanie", beanie, 1, cloth], ["shades", shades, 1, hm], ["bat", bat, 1, hold], ["pistol", pistol, 1, hold], ["shotgun", gun, 1, hold], ["umb", umb, 1, uc]]:
		_m[e[0]] = Geo.multi(self, e[1].mesh(e[3]), CAP * e[2], true, e[0] not in ["face", "shirt", "jacket", "hand", "shades", "pistol", "hair", "hairl"])
	for k in ["hair", "hairl"]: _m[k] = Geo.multi(self, load("res://assets/body/%s.res" % k).duplicate(), CAP, true, false); _m[k].mesh.surface_set_material(0, Geo.mat({roughness = .5, metallic_specular = .5}))
	var bs := ShaderMaterial.new(); bs.shader = load("res://scripts/body.gdshader"); bs.set_shader_parameter("weave", City.tex("weave"))
	for k in ["hood", "tee", "coat"]: var me: ArrayMesh = load("res://assets/body/%s.res" % k); me.surface_set_material(0, bs); _bm[k] = me
	var open := .25; _bind = [Vector3(0, HIP, 0), Vector3(0, .99, 0), Vector3(0, 1.568, .002)]
	for i in 3: _bind[i] = Transform3D(Basis.IDENTITY, _bind[i]).affine_inverse()
	for sd in [-1.0, 1.0]: for y in [.89, .47]: _bind.append(Transform3D(Basis.IDENTITY, Vector3(sd * .085, y, 0)).affine_inverse())
	for sd in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.BACK, sd * open), Vector3(sd * .186, 1.41, -.004)); _bind.append(at.affine_inverse()); _bind.append((at * Transform3D(Basis.IDENTITY, Vector3(0, -.27, 0))).affine_inverse())
	for i in CAP:
		var mi := MeshInstance3D.new(); mi.visible = false; mi.custom_aabb = AABB(Vector3(-1.2, -.3, -1.2), Vector3(2.4, 2.6, 2.4)); add_child(mi); var sk2 := RenderingServer.skeleton_create(); RenderingServer.skeleton_allocate_data(sk2, 11); mi.mesh = _bm.hood; RenderingServer.instance_attach_skeleton(mi.get_instance(), sk2); _body.append({mi = mi, sk = sk2, k = "hood"})
	_blob = Geo.multi(self, sh.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, render_priority = -1})), CAP, false, false)

func make(kind: String, x: float, z: float) -> Person:
	var p := Person.new(); p.kind = kind; p.x = x; p.z = z; p.y = City.ground(x, z); p.yaw = randf() * TAU; p.phase = randf() * 6
	p.top = Color(TOPS[randi() % TOPS.size()]); p.legs = Color(LEGS[randi() % LEGS.size()]); p.skin = Color(SKIN[randi() % SKIN.size()]); p.hair = Color(HAIR[randi() % HAIR.size()])
	p.size = randf_range(.93, 1.05); p.long = randf() < .45; p.jacket = randf() < .5; p.bare = kind == "ped" and not p.long; p.umbc = Color(TOPS[randi() % TOPS.size()]); p.rainy = randf(); p.inner = Color(INNER[randi() % INNER.size()]); p.walk = randf_range(1.2, 1.7)
	if kind == "cop": p.top = Color("#3f6f9f"); p.legs = Color("#1d2530"); p.cap = true; p.long = false; p.jacket = false; p.size = 1.03
	if kind == "player": p.top = Color("#d9822b"); p.legs = Color("#26303c"); p.skin = Color("#e2b48c"); p.hair = Color("#17140f"); p.long = false; p.jacket = false; p.size = 1.02; p.kit = true; p.hp = 100
	list.append(p); return p

# ---------- 보행자 ----------
func _rect(x: float, z: float) -> Array:
	var bx := clampi(floori((x + City.HALF) / City.P), 0, City.N - 1); var bz := clampi(floori((z + City.HALF) / City.P), 0, City.N - 1); var m := City.HR + 2.7
	if City.is_park(bx, bz): return [-City.P + m, City.P - m, -City.P + m, City.P - m]
	return [City.road(bx) + m, City.road(bx + 1) - m, City.road(bz) + m, City.road(bz + 1) - m]

func _next(p: Person) -> void:
	var r := _rect(p.tx, p.tz); var o := []
	for a in 2: for b in 2:
		var cx: float = r[a]; var cz: float = r[2 + b]
		var sx := absf(cx - p.tx) < 1.5; var sz := absf(cz - p.tz) < 1.5
		if (sx != sz) and not (absf(cx - p.lx) < 1.5 and absf(cz - p.lz) < 1.5): o.append([cx, cz])
	if randf() < .45: # 횡단보도 건너기 (차가 빨간불일 때)
		for ax in 2:
			var v := p.tz if ax else p.tx; var rd := City.road(clampi(roundi((v + City.HALF) / City.P), 0, City.N))
			if absf(v - rd) > 12 or absf(v) > City.HALF - 5 or City.green(1 if ax else 0): continue
			var t := [p.tx, 2 * rd - p.tz] if ax else [2 * rd - p.tx, p.tz]
			o = [t]
	if o.is_empty(): o = [[p.lx, p.lz]]
	var q: Array = o[randi() % o.size()]; p.lx = p.tx; p.lz = p.tz; p.tx = q[0]; p.tz = q[1]

func knock(p: Person, vx: float, vz: float, f := 1.0) -> void:
	if p.down > 0 and not p.ko: return
	p.at = 0; p.stag = 0; p.down = 5 + randf() * 3; p.kx = vx * .55 * f; p.kz = vz * .55 * f; p.vy = 2.5 * f; p.air = true; p.fall = 0

func scare(x: float, z: float, r: float) -> void:
	for p in list:
		if p.kind == "ped" and p.inside == game.me.inside and p.hands <= 0 and p.stop < 1000 and Vector2(p.x - x, p.z - z).length() < r: p.flee = randf_range(4, 8); p.fx = x; p.fz = z

func move(p: Person, dx: float, dz: float, sp: float, dt: float) -> void:
	p.x += dx * sp * dt; p.z += dz * sp * dt
	for h in City.hits(p.x, p.z, .34, p.y + .5): p.x += h[0] * h[2]; p.z += h[1] * h[2]
	p.x = clampf(p.x, -City.LIMIT, City.LIMIT); p.z = clampf(p.z, -City.LIMIT, City.LIMIT)

func _exit_tree() -> void: for b in _body: RenderingServer.free_rid(b.sk)

func floor_of(p: Person) -> float: return Rooms.FLOOR if p.inside else City.ground(p.x, p.z)

func tick(dt: float) -> void:
	_manage(dt)
	for p in list:
		if p.hidden: continue
		var g := floor_of(p)
		if p.air:
			p.vy -= 14 * dt; p.y += p.vy * dt
			if p.y <= g: p.y = g; p.air = false; p.vy = 0
		else:
			if p.y - g > .5: p.air = true; p.vy = 0
			else: p.y = lerpf(p.y, g, minf(1, 15 * dt))
		p.stance = maxf(0, p.stance - dt); p.kick = maxf(0, p.kick - dt * 6); p.hurt_t -= dt
		game.fight.progress(p, dt)
		if not p.inside: _cars(p)
		p.say_t -= dt; p.hello = maxf(0, p.hello - dt); p.hands = maxf(0, p.hands - dt)
		if p.after and p.hands <= 0: p.after = false; p.flee = 7; p.fx = game.px; p.fz = game.pz
		if p.down > 0:
			p.fall = minf(1, p.fall + dt * 4); move(p, p.kx, p.kz, 1, dt); var k := exp(-3.0 * dt); p.kx *= k; p.kz *= k; p.speed = 0; p.down -= dt
			if p.ko:
				if p.down < 0 and p.kind != "player": p.gone = true
				continue
			if p.down <= 0:
				p.fall = 0
				if p.kind == "ped": p.flee = 6; p.fx = game.px; p.fz = game.pz
			elif p.down < .7: p.fall = p.down / .7
			continue
		if p.stag > 0:
			p.stag -= dt; move(p, p.kx, p.kz, 1, dt); var k2 := exp(-7.0 * dt); p.kx *= k2; p.kz *= k2; p.speed = 0; continue
		match p.kind:
			"foe": game.fight.foe(p, dt)
			"ally": _ally(p, dt)
			"ped": _ped(p, dt)
			"cop": _cop(p, dt)

func _cars(p: Person) -> void:
	for c in game.cars.list:
		var dx: float = p.x - c.x; var dz: float = p.z - c.z
		if absf(dx) > 4 or absf(dz) > 4 or p.y > c.y + 1.3: continue
		var f: Vector2 = c.fwd(); var a := dx * f.x + dz * f.y; var b := -dx * f.y + dz * f.x; var L: float = c.spec.L / 2 + .32; var W: float = c.spec.W / 2 + .32
		if absf(a) > L or absf(b) > W: continue
		var v: float = Vector2(c.vx, c.vz).length()
		if v > 4.5 and p.down <= 0:
			knock(p, c.vx, c.vz); Sfx.play("hit", game.cars._near(c)); game.run_over(p, c, v); continue
		if W - absf(b) < L - absf(a): var s := signf(b) * (W - absf(b)); p.x += -f.y * s; p.z += f.x * s
		else: var s := signf(a) * (L - absf(a)); p.x += f.x * s; p.z += f.y * s

func _ped(p: Person, dt: float) -> void:
	if p.stop > 0: p.stop -= dt; p.speed = 0; p.umb = false; if not p.inside or p.stop > 0: return
	if game.law.calling(p, dt): return
	var wr: float = game.weather.rain; p.umb = wr > .2 and p.rainy < .7 and p.flee <= 0
	var dx: float; var dz: float; var sp := p.walk if wr < .3 or p.umb else 3.4
	if p.flee > 0: p.flee -= dt; dx = p.x - p.fx; dz = p.z - p.fz; sp = 4.6
	else:
		dx = p.tx - p.x; dz = p.tz - p.z
		if dx * dx + dz * dz < .8: _next(p)
		for c in game.cars.list: # 달려오는 차 피하기
			if absf(c.x - p.x) < 14 and absf(c.z - p.z) < 14:
				var v := Vector2(c.vx, c.vz)
				if v.length() > 11:
					var rel := Vector2(p.x - c.x, p.z - c.z); var a := rel.dot(v.normalized())
					if a > 0 and a < 14 and absf(rel.cross(v.normalized())) < 2.2: p.flee = 1.6; p.fx = c.x; p.fz = c.z; break
	var d := sqrt(dx * dx + dz * dz) + .001; dx /= d; dz /= d
	p.yaw = lerp_angle(p.yaw, atan2(dx, dz), minf(1, 7 * dt)); p.speed = sp; p.phase += sp * dt * (3.6 if sp < 3 else 2.4)
	var ox := p.x; var oz := p.z; move(p, dx, dz, sp, dt)
	if p.flee <= 0 and Vector2(p.x - ox, p.z - oz).length() < sp * dt * .3: p.x += -dz * dt * 2; p.z += dx * dt * 2

## 함께 다니는 사람: 플레이어를 따라오고, 차에 타면 같이 탄다
func _ally(p: Person, dt: float) -> void:
	var d := Vector2(game.px - p.x, game.pz - p.z); var l := d.length() + .001; d /= l; p.speed = 0
	if game.car:
		if l < 4.5: p.hidden = true
	if l > 2.2:
		var sp := 6.4 if l > 4 else 2.0; p.speed = sp; p.phase += sp * dt * 2.3; p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); move(p, d.x, d.y, sp, dt)

func _cop(p: Person, dt: float) -> void:
	var tx: float = game.px; var tz: float = game.pz; var c = p.car
	if c == null:
		if game.stars == 0: p.speed = 0; return
	elif p.inside != game.me.inside: p.speed = 0; return
	var back: bool = c != null and (game.stars == 0 or c.dead or Vector2(tx - p.x, tz - p.z).length() > 45 or (game.car and absf(game.car.speed()) > 9))
	if back and not c.dead:
		tx = c.x; tz = c.z
		if Vector2(tx - p.x, tz - p.z).length() < 2.6: p.gone = true; c.officer = null; return
	var d := Vector2(tx - p.x, tz - p.z); var l := d.length() + .001; d /= l
	p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); p.speed = 0
	if not back and game.fight.cop_gun(p, l, dt): return
	if l > 1.3: p.speed = 5.4; p.phase += 5.4 * dt * 2.3; move(p, d.x, d.y, 5.4, dt)

func _manage(dt: float) -> void:
	_t -= dt
	if _t > 0: return
	_t = .2
	var n := 0
	for p in list:
		var d := Vector2(p.x - game.px, p.z - game.pz).length()
		if p.inside: continue
		if p.kind == "ped":
			n += 1
			if d > 110 or (d > 60 and not game.on_screen(p.x, p.z)): p.gone = true
		if p.kind == "cop" and d > 160 and p.car: p.gone = true; p.car.officer = null
	list = list.filter(func(q): return not q.gone)
	if n >= game.ped_max: return
	for _q in 6:
		var a := randf() * TAU; var r := randf_range(22, 90); var x: float = game.px + cos(a) * r; var z: float = game.pz + sin(a) * r
		if absf(x) > City.HALF or absf(z) > City.HALF: continue
		var k := _rect(x, z); var e := randi() % 4; var X: float = k[e] if e < 2 else clampf(x, k[0], k[1]); var Z: float = k[e] if e >= 2 else clampf(z, k[2], k[3])
		if Vector2(X - game.px, Z - game.pz).length() < (48 if game.on_screen(X, Z) else 16): continue
		var p := make("ped", X, Z); p.lx = X; p.lz = Z
		if e < 2: p.tx = X; p.tz = k[2 + randi() % 2]
		else: p.tz = Z; p.tx = k[randi() % 2]
		return

# ---------- 그리기 ----------
var _n := {}
func _put(k: String, t: Transform3D, c := Color.WHITE) -> void:
	var i: int = _n[k]; var m: MultiMesh = _m[k]
	if i >= m.instance_count: return
	m.set_instance_transform(i, t); m.set_instance_color(i, c); _n[k] = i + 1

func draw() -> void:
	var n := 0
	for k in _m: _n[k] = 0
	for p in list:
		if p.hidden or n >= CAP: continue
		var run := clampf((p.speed - 1.5) / 3.5, 0, 1); var mv := clampf(p.speed / 1.2, 0, 1); var s := sin(p.phase); var amp := lerpf(.5, .95, run) * mv
		var bob := absf(cos(p.phase)) * .045 * mv * (1 + run)
		var base := Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.x, p.y, p.z))
		if p.fall > 0: base = base * Transform3D(Basis(Vector3.RIGHT, -1.5 * p.fall), Vector3(0, .14 * p.fall, 0))
		base.basis = base.basis.scaled(Vector3.ONE * p.size)
		# 공격 동작: pull 뒤로 당김, ext 뻗음
		var pull := 0.0; var ext := 0.0; var mvn := p.atk if p.at > 0 else ""
		if p.at > 0:
			var u := 1 - p.at / p.ad; var hk: float = Fight.MOVES[p.atk].h / p.ad
			if u < hk * .62: pull = sin(u / (hk * .62) * PI / 2)
			elif u < hk: ext = (u - hk * .62) / (hk * .38); pull = 1 - ext
			else: ext = 1 - smoothstep(hk + .08, 1, u)
		var kick := mvn in ["kick", "foe_kick"]; var swing := mvn in ["bat1", "bat2", "foe_bat"]; var left := mvn in ["jab", "foe_jab"]; var ready := p.stance > 0 and p.down <= 0
		var twist := 0.0
		if mvn == "cross": twist = .55 * ext - .3 * pull
		elif left: twist = -.4 * ext + .25 * pull
		elif swing: twist = lerpf(-.7, .75, ext) if ext > 0 or pull > 0 else 0.0
		var lean := run * .22 * mv + (-.28 * ext if kick else .14 * ext) - (.32 if p.stag > 0 else 0.0) + (.1 if p.guard else 0.0); var crouch := .06 if ready and not p.aim else 0.0
		var H := base * Transform3D(Basis.IDENTITY, Vector3(0, HIP + bob - run * .04 - crouch, 0)); var breath := sin(Time.get_ticks_msec() * .002 + p.phase0) * .006
		var t2 := H * Transform3D(Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, -s * .12 * mv + twist), Vector3(0, .07 + breath * (1 - mv), 0))
		var B: Dictionary = _body[n]; var kn2 := "coat" if p.jacket else "tee" if p.bare else "hood"; var mi: MeshInstance3D = B.mi; mi.visible = true; mi.transform = base; var inv := base.affine_inverse()
		if B.k != kn2: B.k = kn2; mi.mesh = _bm[kn2]; RenderingServer.instance_attach_skeleton(mi.get_instance(), B.sk)
		for e in [["top", p.top], ["legs", p.legs], ["skin", p.skin], ["shoes", p.shoes], ["inner", p.inner]]: if B.get(e[0]) != e[1]: B[e[0]] = e[1]; mi.set_instance_shader_parameter(e[0], e[1])
		var bone := func(i: int, t: Transform3D) -> void: RenderingServer.skeleton_bone_set_transform(B.sk, i, inv * t * _bind[i])
		bone.call(0, H); bone.call(1, t2)
		var hd := t2 * Transform3D(Basis(Vector3.RIGHT, -lean * .8) * Basis(Vector3.UP, -twist * .8), Vector3(0, .556, .002))
		bone.call(2, hd)
		if p.kit: _put("kit", t2, p.kitc)
		_put("face", hd)
		_blob.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(1.15, 1, 1.15)), Vector3(p.x, floor_of(p) + .035, p.z)))
		_put("hairl" if p.long else "hair", hd, p.hair)
		if p.cap: _put("cap", hd, Color("#1d2f4d"))
		if p.hat != "": _put(p.hat, hd, p.hatc)
		if p.shades: _put("shades", hd)
		for q in 2:
			var sd := 1.0 if q else -1.0; var ph := s * sd
			var a := -ph * amp; var kn := (maxf(0, cos(p.phase) * -sd) * lerpf(.7, 1.6, run) + .08) * mv; var spread := 0.0
			if ready and mv < .3: a = -.32 if q else .22; kn = .4; spread = sd * .07
			if kick and q == 0: a = lerpf(-.9 * pull, -1.65, ext); kn = 1.7 * pull * (1 - ext)
			if p.air and p.down <= 0: a = -.7 if q else .1; kn = 1.1 if q else .5
			var th := H * Transform3D(Basis(Vector3.BACK, spread) * Basis(Vector3.RIGHT, a), Vector3(sd * .085, -.03, 0)); var sh := th * Transform3D(Basis(Vector3.RIGHT, kn), Vector3(0, -.42, 0))
			bone.call(3 + q * 2, th); bone.call(4 + q * 2, sh)
			var aa := ph * amp * .85; var el := -lerpf(.15, 1.45, run) * mv - .12; var out := sd * (.15 + (1.2 * p.fall))
			if ready: aa = -.85 + sin(p.phase0 + Time.get_ticks_msec() * .004) * .04; el = -1.75; out = -sd * .12
			if p.guard: aa = -1.25; el = -2.0; out = -sd * .3
			if swing: aa = lerpf(-1.9, -1.15, ext) if q == 0 else lerpf(-1.6, -1.2, ext); el = lerpf(-1.5, -.15, ext); out = -sd * .35
			elif (mvn == "cross" and q == 0) or (left and q == 1): aa = lerpf(-.85 + pull * .7, -1.55, ext); el = lerpf(-1.85, -.05, ext); out = -sd * .12
			elif p.aim: aa = -1.5 - lean - p.kick * .25 if q == 0 else -1.42 - lean; el = 0.0 if q == 0 else -.12; out = -sd * (.12 if q == 0 else .42)
			if p.stag > 0: aa = .25; el = -.9; out = sd * .5
			if p.wave and q == 0: aa = -2.7; el = -.3 + sin(Time.get_ticks_msec() * .008) * .4
			if p.umb and q == 0 and p.down <= 0: aa = -.55; el = -1.75; out = 0.0; _put("umb", t2 * Transform3D(Basis(Vector3.RIGHT, -lean + .08), Vector3(-.17, .22, .3)), p.umbc)
			if p.hands > 0 and p.down <= 0: aa = -2.75; el = -.35; out = sd * .22
			elif p.call > 0 and p.flee <= 0 and q == 0 and p.down <= 0: aa = -1.05; el = -2.25; out = -.25
			elif p.hello > 0 and q == 0: aa = -2.6; el = -.3 + sin(Time.get_ticks_msec() * .012) * .4
			if p.kind == "cop" and p.speed < 1 and p.down <= 0 and not p.aim: aa = -1.3; el = -.15
			var ar := t2 * Transform3D(Basis(Vector3.BACK, out) * Basis(Vector3.RIGHT, aa), Vector3(sd * .186, .42, -.004)); var fo := ar * Transform3D(Basis(Vector3.RIGHT, el), Vector3(0, -.27, 0))
			bone.call(7 + q * 2, ar); bone.call(8 + q * 2, fo)
			if q == 0 and p.weapon != "fist" and _m.has(p.weapon) and not p.wave: _put(p.weapon, fo)
		n += 1
	for i in range(n, CAP): _body[i].mi.visible = false
	_blob.visible_instance_count = n
	for k in _m: _m[k].visible_instance_count = _n[k]
