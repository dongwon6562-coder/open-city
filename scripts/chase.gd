class_name Chase
extends Node3D
## 하늘과 바다의 경찰: 수배가 셋이면 헬리콥터가 뜨고, 물 위에서는 경찰 보트가 쫓아온다

const SAY := ["경찰이다! 멈춰라!", "당장 멈추고 손 들어!", "위에서 다 보인다!"]
var game; var st := "" ## "" 없음, come 쫓는 중, leave 돌아감, fall 떨어짐
var at := Vector3.ZERO; var vel := Vector3.ZERO; var yaw := 0.0; var pitch := 0.0; var roll := 0.0; var hp := 0.0; var spin := 0.0; var ang := 0.0; var see := false; var seen_t := 0.0; var beam := Vector3.ZERO
var _wait := 6.0; var _look := 0.0; var _gun := 4.0; var _warn := 0.0; var _said := false; var _down := 0.0; var _boat_t := 2.0; var _roles := 0
var _body: MeshInstance3D; var _shade: MeshInstance3D; var _rotor: MeshInstance3D; var _disc: MeshInstance3D; var _fan: MeshInstance3D; var _cone: MeshInstance3D; var _spot: MeshInstance3D; var _info: Dictionary; var _lv := -1; var _m := []; var _skin: ShaderMaterial; var _cone_m: ShaderMaterial; var _spot_m: StandardMaterial3D

func setup(g) -> void:
	game = g; _info = Cars.info.heli; _skin = ShaderMaterial.new(); _skin.shader = load("res://scripts/car.gdshader"); _skin.set_shader_parameter("marks", load("res://assets/cars/marks.png")); _skin.set_shader_parameter("kind", 12.0); _skin.set_shader_parameter("dim", Vector4(_info.W / 2, _info.L / 2, _info.H, 9.0))
	for k in ["near", "mid", "far", "tiny"]:
		var a: ArrayMesh = load("res://assets/cars/heli_%s.res" % k); a.surface_set_material(0, _skin); if a.get_surface_count() > 1: a.surface_set_material(1, game.cars._glass)
		_m.append(a)
	_body = _add(_m[0], false); _shade = _add(load("res://assets/cars/heli_shadow.res"), false); _shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; _shade.material_override = _skin
	for k in ["rotor", "tail"]: var a: ArrayMesh = load("res://assets/cars/heli_%s_near.res" % k); a.surface_set_material(0, _skin); var i := _add(a, false); if k == "rotor": _rotor = i
	_fan = get_child(get_child_count() - 1)
	# 빨리 도는 날개가 흐려 보이는 원판, 탐조등의 빛기둥과 바닥에 떨어진 빛
	var d := Geo.new(); d.flat(0, 0, 0, 10.2, 10.2, Color.WHITE); var dm := ShaderMaterial.new(); dm.shader = load("res://scripts/rotor.gdshader"); _disc = _add(d.mesh(dm), false)
	var c := Geo.new(); for q in 20: var a := TAU * q / 20; var b := TAU * (q + 1) / 20; _cone_quad(c, a, b)
	_cone_m = ShaderMaterial.new(); _cone_m.shader = load("res://scripts/beam.gdshader"); _cone = _add(c.mesh(_cone_m), false)
	var s := Geo.new(); s.flat(0, 0, 0, 1, 1, Color.WHITE); _spot_m = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, vertex_color_use_as_albedo = true, disable_fog = true, no_depth_test = false}); _spot = _add(s.mesh(_spot_m), false); _show(false)
func _cone_quad(c: Geo, a: float, b: float) -> void:
	var k := c.p.size(); for e in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 1.0]]: var r: float = lerpf(.03, 1.0, e[1]); c.p.append(Vector3(cos(e[0]) * r, sin(e[0]) * r, -e[1])); c.n.append(Vector3(cos(e[0]), sin(e[0]), 0)); c.u.append(Vector2(0, e[1])); c.c.append(Color.WHITE)
	c.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
func _add(m: Mesh, shadow: bool) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
func _show(v: bool) -> void: for i in [_body, _shade, _rotor, _fan, _disc]: i.visible = v

func on() -> bool: return st != ""
func sees() -> bool: return st == "come" and see
func clear() -> void: st = ""; see = false; _wait = 6.0; _show(false); _cone.visible = false; _spot.visible = false; Sfx.heli(at, false)

## 머리 위가 가려졌나: 다리와 고속도로 밑, 처마 밑, 나무가 빽빽한 숲
func covered() -> bool:
	var me: People.Person = game.me; if me.inside: return true
	if City.ground(me.x, me.z, me.y + 12) > me.y + 3: return true
	for h in [4.0, 7.0, 11.0]: if City.solid_at(me.x, me.z, me.y + h): return true
	return game.car == null and World.district(me.x, me.z) == "wild" and World.soil(me.x, me.z, 3) > 90

func _spawn() -> void:
	var a := randf() * TAU; for q in 8: # 화면 밖에서 날아온다
		var v := Vector2(game.px + cos(a) * 280, game.pz + sin(a) * 280); if not game.on_screen(v.x, v.y): break
		a += PI / 4
	at = Vector3(game.px + cos(a) * 280, maxf(World.land(game.px, game.pz), 0) + 85, game.pz + sin(a) * 280); vel = Vector3.ZERO; yaw = atan2(-cos(a), -sin(a)); hp = 150.0; st = "come"; ang = a; see = false; _gun = 6.0; _said = false; _show(true); beam = Vector3(game.px, game.me.y, game.pz); game.hud.toast("경찰 헬기가 떴어요. 다리 밑이나 숲, 건물 안에 숨으세요")

func tick(dt: float) -> void:
	_boats(dt)
	if st == "":
		if game.stars >= 3 and game.state == "play" and not game.me.inside:
			_wait -= dt; if _wait <= 0: _spawn()
		else: _wait = maxf(_wait, 6.0)
		return
	if st == "come" and (game.stars < 3 or game.state != "play"): st = "leave"; see = false
	var tgt := Vector3(game.px, game.me.y, game.pz) if game.seen else Vector3(game.last_seen.x, World.land(game.last_seen.x, game.last_seen.y), game.last_seen.y); var v := Vector3(game.car.vx, 0, game.car.vz) if game.car and game.seen else Vector3.ZERO; var fast := v.length()
	if st == "fall": _falling(dt); _place(dt); return
	# 자리 잡기: 멈춰 있으면 둘레를 돌고, 달아나면 뒤에서 따라간다
	var want: Vector3
	if st == "leave":
		want = at + Vector3(sin(yaw), .25, cos(yaw)) * 60
		if at.distance_to(tgt) > 420: clear(); return
	else:
		ang += dt * .22; var o := Vector3(cos(ang), 0, sin(ang)) * 30.0 if fast < 9 else -v / fast * 30.0; want = tgt + o + v * .7; var top := maxf(World.land(want.x, want.z), 0); top = maxf(top, maxf(World.land(tgt.x, tgt.z), 0))
		for q in 5: var u := at.lerp(want, q / 4.0); top = maxf(top, _roof(u.x, u.z)) # 가는 길의 지붕보다 높이 난다
		want.y = maxf(top + 30.0, tgt.y + 7.0) # 내가 날면 나보다 조금 높이
	var d := want - at; var go := Vector3(d.x, 0, d.z).limit_length(1e9) * .7; go = go.limit_length(52.0); var vh := Vector3(vel.x, 0, vel.z); var hold := 1.0
	for q in [8.0, 18.0, 30.0]: if vh.length() > 1: var u: Vector3 = at + vh.normalized() * q; if _roof(u.x, u.z) > at.y - 7: hold = minf(hold, (q - 8.0) / 30.0) # 앞이 건물이면 멈추고 먼저 올라간다
	go *= hold; go.y = clampf(d.y * .8, -9, 13 if hold == 1.0 else 20); var acc := go - vel; vel += acc.limit_length((17.0 if hold == 1.0 else 34.0) * dt); at += vel * dt
	var f := Vector3(sin(yaw), 0, cos(yaw)); var face := tgt - at if st == "come" and Vector2(vel.x, vel.z).length() < 14 else vel; yaw = lerp_angle(yaw, atan2(face.x, face.z), minf(1, 1.5 * dt)); var r := Vector3(f.z, 0, -f.x)
	pitch = lerpf(pitch, clampf(vel.dot(f) * .009 + acc.dot(f) * .006, -.3, .38), minf(1, 2 * dt)); roll = lerpf(roll, clampf(-vel.dot(r) * .008 - acc.dot(r) * .008, -.4, .4), minf(1, 2 * dt))
	# 보이나
	_look -= dt
	if _look <= 0:
		_look = .25; var me: People.Person = game.me; var far := Vector2(at.x - me.x, at.z - me.z).length(); var clear_: bool = st == "come" and far < 120 and not covered() and not _hidden(me)
		if clear_: seen_t = minf(seen_t + .25, .75)
		else: seen_t = maxf(seen_t - .125, 0)
		see = seen_t >= .5 if not see else seen_t > 0
	if st == "come" and see and not _said and at.distance_to(tgt) < 90: _said = true; game.hud.toast("헬기 확성기: \"%s\"" % SAY.pick_random())
	_shoot(dt, tgt); if hp < 75 and randf() < dt * 14: game.puff(at + Vector3(0, 2.2, 0), Vector3(vel.x * .3 + randf() - .5, 1, vel.z * .3 + randf() - .5), .7, 1.6, 1.4, Color(.12, .12, .12, .5))
	_place(dt)

func _roof(x: float, z: float) -> float: # 그 자리 건물의 높이
	var h := maxf(World.land(x, z), 0); for e in City.hits(x, z, 5.0, h + 2.0): h = maxf(h, e[3].h)
	return h
func _hidden(me: People.Person) -> bool: # 사이에 건물이 있나
	var a := at; var b := Vector3(me.x, me.y + 1.2, me.z); for q in range(1, 14): var u := b.lerp(a, q / 14.0); if City.solid_at(u.x, u.z, u.y): return true
	return false

## 별이 넷이면 문에 앉은 저격수가 쏜다. 붉은 선이 보인 뒤에 쏘므로 움직이면 피할 수 있다
func _shoot(dt: float, tgt: Vector3) -> void:
	if game.stars < 4 or not see or st != "come": _warn = 0; return
	_gun -= dt
	if _gun <= 0 and _warn <= 0: _warn = 1.0; _gun = randf_range(3.2, 5.0)
	if _warn <= 0: return
	_warn -= dt; if _warn > 0: return
	var quick: float = absf(game.car.speed()) if game.car else game.me.speed; var miss := clampf(quick * (.018 if game.car else .11), .05, .85); Sfx.at("shot", at, 1.0, .8, 22)
	var b := tgt + Vector3(0, .7, 0); if randf() < miss: b += Vector3(randf() - .5, 0, randf() - .5).normalized() * 2.5; b.y = City.ground(b.x, b.z, tgt.y) + .1
	elif game.car: game.cars.hurt(game.car, 14.0); game.shake = .4; Sfx.at("ping", b, 1.0)
	else: game.harm(11.0); game.shake = .4
	for q in 6: game.puff(b, Vector3(randf() - .5, randf(), randf() - .5) * 4, .14, .2, .35, Color(2.4, 1.6, .7))

## 내가 쏜 총알이 헬기에 맞나 (화면 가운데 가까이에 있을 때)
func shot(dmg: float, r: float) -> bool:
	if st not in ["come", "leave"]: return false
	var c: Vector3 = at + Vector3(0, 1.3, 0); var d: Vector3 = c - game.cam.global_position; var l := d.length(); if l > maxf(r * 2.2, 60) or (-game.cam.global_basis.z).angle_to(d) > (.10 if game.fight.aiming else .05) + 2.0 / l: return false
	hp -= dmg * clampf(1.4 - l / 90, .3, 1); Sfx.at("ping", c, 1.0, randf_range(.8, 1.1), 14); for q in 5: game.puff(c + Vector3(randf() - .5, randf() - .5, randf() - .5) * 1.6, Vector3(randf() - .5, randf(), randf() - .5) * 5, .16, 0, .35, Color(3, 1.9, .7))
	game.fight.mark = .25; game.fight.mark_ko = hp <= 0; game.law.crime(.3, "shot")
	if hp <= 0 and st != "fall": st = "fall"; see = false; _down = 0; game.law.add(.6); game.hud.toast("헬기가 떨어져요! 물러나세요")
	return true
func _falling(dt: float) -> void:
	_down += dt; vel.x *= 1 - .3 * dt; vel.z *= 1 - .3 * dt; vel.y = maxf(vel.y - 7 * dt, -17); at += vel * dt; yaw += minf(_down * 2.4, 5.5) * dt; pitch = lerpf(pitch, .35, dt); roll = sin(_down * 3) * .35
	if randf() < dt * 40: game.puff(at + Vector3(0, 1.8, 0), Vector3(randf() - .5, 2, randf() - .5), 1.1, 1.8, 1.8, Color(.08, .08, .08, .6))
	var y := maxf(_roof(at.x, at.z), World.SEA)
	if at.y > y + .4: return
	for i in 26: game.puff(Vector3(at.x, y + 1, at.z), Vector3(randf() - .5, randf(), randf() - .5) * 14, 2.0, 3.0, 1.0, Color(3, 1.3, .3, .9))
	for i in 14: game.puff(Vector3(at.x, y + 2, at.z), Vector3(randf() - .5, randf() + .4, randf() - .5) * 5, 2.4, 2.4, 3.2, Color(.07, .07, .07, .7))
	Sfx.at("crunch", at, 1.0, .7, 30); Sfx.at("boom", at, 1.0, .6, 30); game.grime.blast(at, 9.0); var d := at.distance_to(Vector3(game.px, game.me.y, game.pz)); game.shake = clampf(1.6 - d * .02, 0, 1.2); if d < 9: game.harm(60 - d * 5)
	game.people.scare(at.x, at.z, 60); clear(); _wait = 55.0

func _place(dt: float) -> void:
	var B := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll); var T := Transform3D(B, at); spin += dt * (34.0 if st != "fall" else maxf(6, 34 - _down * 9)); var h: Array = _info.hub; var t: Array = _info.fan; var eye: Vector3 = game.cam.global_position; var away: float = eye.distance_to(at) * game.cam.fov / 65.0
	var lv := 0 if away < 22 else 1 if away < 55 else 2 if away < 130 else 3; if lv != _lv: _lv = lv; _body.mesh = _m[lv]
	_body.transform = T; _shade.transform = T; _shade.visible = away < 120; _rotor.transform = T * Transform3D(Basis(Vector3.UP, spin), Vector3(h[0], h[1], h[2])); _fan.transform = T * Transform3D(Basis(Vector3.RIGHT, spin * 1.7), Vector3(t[0], t[1], t[2])); _disc.transform = T * Transform3D(Basis(Vector3.UP, spin * .13), Vector3(h[0], h[1] + .03, h[2]))
	var to := (eye - at) / maxf(eye.distance_to(at), 1); Sfx.heli(at, not game.get_tree().paused, 343.0 / clampf(343.0 + vel.dot(-to), 260, 450))
	# 탐조등: 밤에만. 나를 찾으면 붙고, 놓치면 둘레를 훑는다
	var lit: bool = st == "come" and game.night > .25; _cone.visible = lit; _spot.visible = lit; if not lit: return
	var me: Vector3 = Vector3(game.px, game.me.y, game.pz); var now := Time.get_ticks_msec() * .001; var c := me if see else Vector3(game.last_seen.x + sin(now * .7) * 24, 0, game.last_seen.y + cos(now * .53) * 24); if not see: c.y = City.ground(c.x, c.z)
	beam = beam.lerp(c, 1 - exp((-6.0 if see else -1.6) * dt)); var L: Array = _info.lamp; var a := T * Vector3(L[0], L[1], L[2]); var d := beam - a; var l := d.length(); var r := l * .085 + .6
	_cone.transform = Transform3D(Basis.looking_at(d / l, Vector3.UP if absf(d.y / l) < .98 else Vector3.RIGHT).scaled_local(Vector3(r, r, l)), a); _cone_m.set_shader_parameter("k", .4 * game.night); _spot.transform = Transform3D(Basis.from_scale(Vector3(r * 1.9, 1, r * 1.9)), Vector3(beam.x, City.ground(beam.x, beam.z, beam.y + .5) + .07, beam.z)); _spot_m.albedo_color = Color(.95, .97, 1.0) * (.5 * game.night)

# ---------- 경찰 보트 ----------
func _boats(dt: float) -> void:
	_boat_t -= dt; if _boat_t > 0: return
	_boat_t = 1.0; var afloat: bool = game.car != null and Rides.boat(game.car); var me := Vector2(game.px, game.pz); var n := 0
	for c in game.cars.list:
		if c.type != "patrol" or c.dead or c == game.car: continue
		var d := Vector2(c.x, c.z).distance_to(me)
		if game.stars > 0 and c.mode == "cruise" and d < 260: c.mode = "police"; c.driver = true; _roles += 1; c.role = _roles # 순찰하던 배도 따라붙는다
		if c.mode == "police": n += 1; if d > 420 or (game.stars == 0 and d > 160 and not game.on_screen(c.x, c.z)) or not afloat and d > 200: c.gone = true
	if game.stars == 0 or not afloat or game.unseen > 3 or n >= [0, 1, 2, 2, 3, 4][game.stars]: return
	for _q in 24:
		var v := me + Vector2.from_angle(randf() * TAU) * randf_range(95, 210); if not Rides.deep(v.x, v.y, 1.2) or v.distance_to(me) < 180 and game.on_screen(v.x, v.y): continue
		var ok := true; for q in 6: ok = ok and Rides.deep(v.x + cos(q * PI / 3) * 9, v.y + sin(q * PI / 3) * 9, .9)
		if not ok: continue
		var c: Cars.Car = game.cars.make("patrol", v.x, v.y, atan2(me.x - v.x, me.y - v.y), "police"); c.y = World.SEA; c.driver = true; var f := c.fwd() * 12; c.vx = f.x; c.vz = f.y; _roles += 1; c.role = _roles; if n == 0: game.hud.toast("경찰 보트가 쫓아와요")
		return

## 저격수가 겨누는 붉은 선
func draw(h: Hud) -> void:
	if _warn <= 0 or st != "come": return
	var b := Vector3(game.px, game.me.y + 1.1, game.pz); if game.cam.is_position_behind(b): return
	var p: Vector2 = game.cam.unproject_position(b); var r := 24 + 60 * _warn; h.ring(p, r, 0, TAU, 36, Color(Hud.RED, .9), 4, true); h._t(h.txt, p + Vector2(0, -r - 10), "저격! 움직이세요", 20, Hud.RED, HORIZONTAL_ALIGNMENT_CENTER)
