class_name Rides
extends Node3D
## 오토바이와 보트: 그리기, 물 위 움직임, 넘어짐, 부두에 매인 배, 물살. 그리고 차를 꾸미는 부속의 표

const BIKES := ["moto", "cruiser", "scooter"]
const BOATS := ["jet", "speed", "fisher", "patrol"]
const RIMS := ["", "five", "ten", "six", "mesh", "deep", "turbine", "steel"]
const RIMC := ["#ffffff", "#2a2a2d", "#e8b04a", "#a8683a", "#f7f7f7", "#c0302a"]
const NEON := ["#000000", "#2f7dff", "#b03cff", "#ff2f6a", "#38ff8a", "#ffb02f", "#ffffff"]
var game; var _fk := {}; var _rd := {}; var _add := {}; var _neon: MultiMesh; var _foam: MultiMesh; var _wk := []; var _wi := 0; var _last := {}
const FOAM := 220

func setup(g, skin: Callable, glass: Material) -> void:
	game = g; var K: Cars = game.cars; var get_ := func(n: String) -> ArrayMesh: return load("res://assets/cars/%s.res" % n)
	for t in BIKES + BOATS + Wings.AIR:
		var q: Dictionary = Cars.info[t]; var bike: bool = t in BIKES; var s: Dictionary = Cars.TYPES[t]; var m: ShaderMaterial = skin.call(9.0 if bike else 13.0 if t == "chop" else 14.0 if t == "prop" else 11.0 if t == "patrol" else 10.0); K._skin[t] = m; m.set_shader_parameter("dim", Vector4(s.W / 2, s.L / 2, s.h, .9)); m.set_shader_parameter("psize", Vector2(.19, .115))
		if bike: m.set_shader_parameter("plate", Vector2(q.plate[0], q.plate[1]))
		var lv := []
		for k in ["near", "mid", "far", "tiny"]:
			var a: ArrayMesh = get_.call(t + "_" + k); a.surface_set_material(0, m); if a.get_surface_count() > 1: a.surface_set_material(1, glass)
			lv.append([K._many(a, 12)])
		var sh: ArrayMesh = get_.call(t + "_shadow"); sh.surface_set_material(0, m); K._mm[t] = lv; K._ms[t] = K._many(sh, 16, true)
		if q.has("tilt"):
			_fk[t] = []
			for k in ["near", "far", "tiny"]: var a: ArrayMesh = get_.call(t + "_fork_" + k); a.surface_set_material(0, m); _fk[t].append(K._many(a, 12))
		var rm := ShaderMaterial.new(); rm.shader = load("res://scripts/driver.gdshader"); var r: ArrayMesh = get_.call("rider_" + t); r.surface_set_material(0, rm); _rd[t] = Geo.multi(self, r, 8, false, false); var d: MultiMesh = _rd[t]; d.instance_count = 0; d.use_custom_data = true; d.instance_count = 8
	game.wings.setup(game, skin)
	var wm: ShaderMaterial = skin.call(8.0)
	for k in ["b_sport_f", "b_sport_r", "b_wire_f", "b_wire_r", "b_small"]:
		K._wh[k] = []
		for e in ["near", "far", "tiny"]: var a: ArrayMesh = get_.call("%s_%s" % [k, e]); a.surface_set_material(0, wm); K._wh[k].append(Geo.multi(K, a, 24, true, false))
	var am: ShaderMaterial = skin.call(9.0)
	for k in ["wing1", "wing2", "wing3", "roof1", "roof2", "roof3"]: var a: ArrayMesh = get_.call(k + "_near"); a.surface_set_material(0, am); _add[k] = K._many(a, 12)
	var ng := Geo.new(); ng.flat(0, 0, 0, 1, 1, Color.WHITE); _neon = Geo.multi(self, ng.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, vertex_color_use_as_albedo = true, disable_fog = true})), 16, true, false)
	var bg := Geo.new(); bg.box(0, -.04, 0, .30, .08, .22, Color.WHITE); _bar = Geo.multi(self, bg.mesh(Geo.mat({shading_mode = 0})), 12, true, false)
	var fg := Geo.new(); fg.flat(0, 0, 0, 1, 1, Color.WHITE); _foam = Geo.multi(self, fg.mesh(Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, vertex_color_use_as_albedo = true})), FOAM, true, false)
	for i in FOAM: _wk.append([Vector3.ZERO, 0.0, 0.0, 0.0, 1.0]); _foam.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -40, 0)))

static func bike(c: Cars.Car) -> bool: return c.spec.get("cls", "") == "bike"
static func boat(c: Cars.Car) -> bool: return c.spec.get("cls", "") == "boat"

# ---------- 꾸미기 ----------
## INSTANCE_CUSTOM: 소수 자리는 찌그러짐, 정수 자리는 꾸민 것
static func pack(c: Cars.Car) -> Color:
	var m := c.mod
	if m.is_empty(): return Color(c.dmg.r * .99, c.dmg.g * .99, c.dmg.b * .99, c.dmg.a * .99)
	return Color(c.dmg.r * .99 + int(m.get("fin", 0)), c.dmg.g * .99 + int(m.get("stripe", 0)), c.dmg.b * .99 + int(m.get("tint", 0)), c.dmg.a * .99 + int(m.get("strc", 0)))

var _bar: MultiMesh; var _bn := 0
var _an := {}; var _nn := 0; var _kn := {}; var _rn := {}
func begin() -> void:
	_nn = 0; _bn = 0; game.wings.begin()
	for k in _add: _an[k] = 0
	for k in _fk: _kn[k] = [0, 0, 0]
	for k in _rd: _rn[k] = 0
func finish(night: float) -> void:
	_holes(); game.wings.finish()
	for k in _add: _add[k].visible_instance_count = _an[k]
	for k in _fk: for q in 3: _fk[k][q].visible_instance_count = _kn[k][q]
	for k in _rd: _rd[k].visible_instance_count = _rn[k]
	_bar.visible_instance_count = _bn; _neon.visible_instance_count = _nn; _foam_tick(night)

## 자동차에 덧붙인 날개, 지붕 짐, 밑 불빛
func extras(c: Cars.Car, T: Transform3D, col: Color, away: float, night: float) -> void:
	var m := c.mod; var q: Dictionary = Cars.info[c.type]
	if away < 70:
		for k in ["wing", "roof"]:
			var v := int(m.get(k, 0)); if v == 0 or not q.has(k): continue
			var id: String = k + str(v); var i: int = _an[id]; if i >= 12: continue
			var at: Array = q[k]; var w: float = at[2] / (.80 if k == "wing" else .60); _add[id].set_instance_transform(i, T * Transform3D(Basis.from_scale(Vector3(w, 1, 1)), Vector3(0, at[0], at[1]))); _add[id].set_instance_custom_data(i, Color(int(m.get("fin", 0)), 0, 0, 0)); _add[id].set_instance_color(i, col); _an[id] = i + 1
	neon(c, night)
func neon(c: Cars.Car, night: float) -> void:
	var v := int(c.mod.get("neon", 0)); if v == 0 or c.dead or _nn >= 16: return
	var n := Color(NEON[v]) * (.25 + .55 * night); n.a = 1; var up := .06 if not boat(c) else .08
	_neon.set_instance_transform(_nn, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis.from_scale(Vector3(c.spec.W * 2.1 + .5, 1, c.spec.L * 1.45)), Vector3(c.x, c.y + up, c.z))); _neon.set_instance_color(_nn, n); _nn += 1

# ---------- 그리기 ----------
static func swell(x: float, z: float, t: float) -> float: return sin(x * .21 + t * 1.1) * .06 + sin(z * .17 - t * .9) * .07 + sin((x + z) * .09 + t * .6) * .06
## 탈것 하나의 자리와 기울기
func pose(c: Cars.Car) -> Transform3D:
	if Wings.air(c): return Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll), Vector3(c.x, c.y, c.z))
	if boat(c):
		var t := Time.get_ticks_msec() * .001; var f := c.fwd(); var r := Vector2(f.y, -f.x); var k: float = (1.0 + game.weather.wet) * (.6 if c.spec.L > 5 else 1.0); var L: float = c.spec.L * .4; var h := swell(c.x, c.z, t) * k; var a := swell(c.x + f.x * L, c.z + f.y * L, t) * k; var b := swell(c.x + r.x, c.z + r.y, t) * k
		return Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch - (a - h) / L) * Basis(Vector3.BACK, c.roll + (b - h)), Vector3(c.x, c.y + h + c.bob, c.z))
	var B := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch + c.dive * .5); var T := Transform3D(B, Vector3(c.x, c.y, c.z)) * Transform3D(Basis(Vector3.BACK, c.roll), Vector3(0, absf(sin(c.roll)) * .04, 0))
	if absf(c.pop) > .001: var ax := Vector3(0, Cars.info[c.type].rr, Cars.info[c.type].zr if c.pop > 0 else Cars.info[c.type].zf); T = T * Transform3D(Basis(), ax) * Transform3D(Basis(Vector3.RIGHT, -c.pop), Vector3.ZERO) * Transform3D(Basis(), -ax)
	return T.translated_local(Vector3(0, c.bob * .5, 0))

func draw(c: Cars.Car, cnt: Array, ns: Dictionary, wn: Dictionary, away: float, seen: bool, night: float) -> void:
	var K: Cars = game.cars; var t := c.type; var q: Dictionary = Cars.info[t]; var T := pose(c); var pk := pack(c)
	if Wings.air(c): away *= .45 # 큰 것은 멀리서도 자세히
	if away < 60 and ns[t] < 16: var ks: int = ns[t]; ns[t] += 1; K._ms[t].set_instance_transform(ks, T); K._ms[t].set_instance_custom_data(ks, pk)
	var mine: bool = c == game.car; var F := T
	if q.has("tilt"): var ax := Vector3(0, cos(q.tilt), -sin(q.tilt)); var hd := Vector3(q.head[0], q.head[1], q.head[2]); F = T * Transform3D(Basis(ax, -c.steer * .5 / (1 + absf(c.speed()) * .12)), hd) * Transform3D(Basis(), -hd)
	if mine: game.me.ride = {T = T, F = F, q = q}
	if not seen: return
	var lv := 0 if mine or away < 9 else 1 if away < 24 else 2 if away < 60 else 3; if boat(c) and lv == 3 and away < 160: lv = 2
	var k: int = cnt[lv]; if k >= 12: return
	cnt[lv] = k + 1; var id := absi(c.get_instance_id() % 60); var on_: bool = (c.driver or mine) and not c.down; var col := c.color; col.a = ((3.0 if c.dead else 0.0 if not on_ else 2.0 if c.brake > .1 else 1.0) + (id + .5) / 64.0) / 4.0
	var m: MultiMesh = K._mm[t][lv][0]; m.set_instance_transform(k, T); m.set_instance_custom_data(k, pk); m.set_instance_color(k, col); var fl := maxi(0, lv - 1)
	if mine: K._skin[t].set_shader_parameter("mine", (id + .5) / 64.0 if q.has("hx") or q.has("up") else -1.0); K._skin[t].set_shader_parameter("helm", Vector4(q.seat[0] if q.has("hx") else 0.0, .54 if q.has("hx") else 1.20, .20 if q.has("hx") else 1.32, c.steer * 1.6))
	if _fk.has(t): var i: int = _kn[t][fl]; if i < 12: var fm: MultiMesh = _fk[t][fl]; fm.set_instance_transform(i, F); fm.set_instance_custom_data(i, pk); fm.set_instance_color(i, col); _kn[t][fl] = i + 1
	if q.has("wheels"):
		var rc := Color(RIMC[int(c.mod.get("rimc", 0))])
		for e in 2:
			var w: String = q.wheels[e]; var i: int = wn[w][fl]; if i >= 24: continue
			var wm: MultiMesh = K._wh[w][fl]; wm.set_instance_transform(i, (F if e == 0 else T) * Transform3D(Basis(Vector3.RIGHT, c.spin * .33 / (q.rf if e == 0 else q.rr)), Vector3(0, q.rf if e == 0 else q.rr, q.zf if e == 0 else q.zr))); wm.set_instance_color(i, rc); wn[w][fl] = i + 1
	if c.driver and not mine and not c.dead and not c.down and lv < 3 and _rn[t] < 8: var i: int = _rn[t]; _rd[t].set_instance_transform(i, T); _rd[t].set_instance_custom_data(i, Color(Cars.SHIRT[id % Cars.SHIRT.size()])); _rn[t] = i + 1
	if bike(c): neon(c, night)
	elif Wings.air(c): game.wings.draw(c, T, pk, col, away)
	if q.has("bar") and _bn < 11: # 경광등
		var hot: bool = c.mode == "police" and game.stars > 0 and not c.dead; var ph := (Time.get_ticks_msec() / 130) % 2 == 0
		for e in 2: _bar.set_instance_transform(_bn, T * Transform3D(Basis(), Vector3(q.bar[0] * (1 if e else -1), q.bar[1], q.bar[2]))); _bar.set_instance_color(_bn, (Color(3, .15, .1) if e else Color(.15, .3, 3.2)) if hot and (e == 0) == ph else (Color(.5, .08, .06) if e else Color(.06, .1, .5))); _bn += 1

# ---------- 물 위 ----------
## 보트가 떠 있을 수 있는 깊이인가
static func deep(x: float, z: float, m := .45) -> bool: return World.land(x, z) < World.SEA - m
func sail(c: Cars.Car, dt: float) -> void:
	var f := c.fwd(); var r := Vector2(-f.y, f.x); var s := c.spec; var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var top: float = s.max; var acc: float = s.acc
	if c.dead: c.thr = 0; c.brake = 0; c.st = 0; c.y -= dt * .12 # 가라앉는다
	else: c.y = World.SEA
	if c.boost: top *= 1.22; acc *= 1.9
	game.cars._gearbox(c, vf, s.max, dt)
	var bobk := clampf(absf(vf) / top, 0, 1)
	if c.thr > 0: vf += acc * c.thr * maxf(0, 1 - vf / top) * (.55 + .45 * smoothstep(3.0, 9.0, absf(vf))) * dt # 물을 가르고 떠오르면 가벼워진다
	if c.brake > 0: vf = maxf(-5.0, vf - (9.0 if vf > 0 else 4.0) * c.brake * dt)
	vf -= vf * (.32 if c.thr <= .05 else .05) * dt; vr -= vr * float(s.keel) * dt
	c.steer = move_toward(c.steer, c.st, 3.2 * dt); var bite := clampf(vf / 5.0, -1, 1) * (1.0 if c.thr > .1 or absf(vf) > 4 else .6); var tw: float = -c.steer * bite * s.turn / (1 + absf(vf) * .035) * (1.5 if c.hand else 1.0); if c.thr > .3 and absf(vf) < 4: tw = -c.steer * s.turn * .5
	if c.hand: vf -= vf * 1.1 * dt; vr -= signf(vr) * 0.0
	c.w += (tw - c.w) * minf(1, 3.2 * dt); c.vx = f.x * vf + r.x * vr; c.vz = f.y * vf + r.y * vr; c.yaw += c.w * dt; c.x += c.vx * dt; c.z += c.vz * dt
	# 앞이 들렸다가 빨라지면 눕는다. 꺾는 쪽으로 기운다
	var lift: float = s.lift * (sin(bobk * PI) * .9 + bobk * .25) * (1.0 if vf > 0 else 0.0) + c.thr * .02; c.pitch = lerpf(c.pitch, -lift, minf(1, 2.6 * dt)); c.roll = lerpf(c.roll, clampf(-c.w * vf * .022 * s.bank, -.5, .5), minf(1, 3.5 * dt)); c.grounded = true; c.skid = false; c.bank = 0; c.dive = 0
	if vf > 11 and randf() < dt * vf * .06 * (1 + game.weather.wet): c.bobv += randf_range(.5, 1.5) * (1.4 if s.L < 4 else .7); if c == game.car: game.shake = maxf(game.shake, .12); Sfx.play("splash", clampf(vf * .012, .05, .35), randf_range(1.1, 1.5))
	c.bobv -= (c.bob * 38 + c.bobv * 3.2) * dt; c.bob = clampf(c.bob + c.bobv * dt, -.18, .5)
	# 얕은 곳과 물가: 바닥이 가까우면 깊은 쪽으로 밀린다
	for o: float in [s.L / 2 - .3, 0.0, -s.L / 2 + .3]:
		var ox := f.x * o; var oz := f.y * o; var d: float = World.land(c.x + ox, c.z + oz) - (World.SEA - s.draft)
		if d <= 0: continue
		var n3 := World.normal(c.x + ox, c.z + oz); var n := Vector2(n3.x, n3.z); if n.length() < .002: n = -f * signf(o + .01)
		n = n.normalized(); var vn := c.vx * n.x + c.vz * n.y; c.x += n.x * minf(d * 2.0, .3); c.z += n.y * minf(d * 2.0, .3)
		if vn < 0:
			game.cars._impulse(c, n.x, n.y, -vn * 1.05, ox, oz)
			if vn < -5 and c.hit_t <= 0: c.hit_t = .4; Sfx.at("bump", Vector3(c.x, c.y + .5, c.z), .9, .7); game.cars.hurt(c, (-vn - 4) * .8); if c == game.car: game.bump(-vn * .7)
	for o: float in ([s.L / 2 - s.W / 2, 0.0, -s.L / 2 + s.W / 2] if s.L > 4 else [.6, -.6]):
		var ox := f.x * o; var oz := f.y * o
		for h in City.hits(c.x + ox, c.z + oz, s.W / 2, c.y + .9):
			c.x += h[0] * h[2]; c.z += h[1] * h[2]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if vn < 0:
				game.cars._impulse(c, h[0], h[1], -vn * 1.2, ox, oz)
				if vn < -4 and c.hit_t <= 0: c.hit_t = .3; Sfx.at("crash" if vn < -9 else "bump", Vector3(c.x, c.y + .5, c.z), .9); game.cars.hurt(c, (-vn - 3) * 1.2); if c == game.car: game.bump(-vn * .8)
		for p in World.piers: # 나무 부두의 기둥
			var u: Vector2 = Vector2(c.x + ox, c.z + oz) - p.a; var al: float = u.dot(p.d); var ac: float = u.x * p.d.y - u.y * p.d.x; var g: float = 1.6 + s.W / 2
			if al > 0 and al < p.L + s.W / 2 and absf(ac) < g and al < p.L + s.W / 2:
				var n := Vector2(p.d.y, -p.d.x) * signf(ac); var push := g - absf(ac); if p.L + s.W / 2 - al < push: n = p.d; push = p.L + s.W / 2 - al
				c.x += n.x * push; c.z += n.y * push; var vn := c.vx * n.x + c.vz * n.y; if vn < 0: game.cars._impulse(c, n.x, n.y, -vn * 1.15, ox, oz); if vn < -4 and c.hit_t <= 0: c.hit_t = .3; Sfx.at("bump", Vector3(c.x, c.y + .5, c.z), .9, .8); game.cars.hurt(c, (-vn - 3)); if c == game.car: game.bump(-vn * .7)
	var hx := clampf(c.x, World.X0 + 60, World.X0 + World.SPAN - 60); var hz := clampf(c.z, World.Z0 + 60, World.Z0 + World.SPAN - 60)
	if hx != c.x or hz != c.z: c.x = hx; c.z = hz; c.vx *= .9; c.vz *= .9; if c == game.car and game.hud._toast_t <= 0: game.hud.toast("더 나가면 큰 바다예요. 섬 쪽으로 돌아가세요")
	c.hit_t -= dt; if c.dead: c.burn += dt

## 경찰 보트: 물길을 살피며 쫓아간다
func hunt(c: Cars.Car, dt: float) -> void:
	var tx: float = game.px if game.seen else game.last_seen.x; var tz: float = game.pz if game.seen else game.last_seen.y; var pv := Vector2(game.car.vx, game.car.vz) if game.car else Vector2.ZERO; var o := Vector2(tx - c.x, tz - c.z); var d := o.length()
	if game.stars == 0: c.cruise = .8; cruise(c, dt); return
	if d > 12: o += pv * clampf(d / 30, 0, 2.0)
	var side := 1.0 if c.role % 2 else -1.0; if d < 40 and d > 9 and pv.length() > 6: o += Vector2(pv.y, -pv.x).normalized() * side * 4.0 # 양옆으로 붙는다
	c.pt -= dt
	if c.pt <= 0:
		c.pt = .18; var goal := atan2(o.x, o.y); var best := 0.0; var bs := -1e9; var look := clampf(absf(c.speed()) * 1.6, 14, 50)
		for a: float in [0.0, .3, -.3, .65, -.65, 1.1, -1.1, 1.7, -1.7, 2.6]:
			var h := goal + a; var sc := -absf(a) * 10 - absf(wrapf(h - c.yaw, -PI, PI)) * 1.5
			for q: float in [.3, .6, 1.0]: sc -= 0 if deep(c.x + sin(h) * look * q, c.z + cos(h) * look * q, .75) else 26 * (1.4 - q)
			if sc > bs: bs = sc; best = h
		c.rw = best
	var an := wrapf(c.rw - c.yaw, -PI, PI); c.st = clampf(-an * 2.2, -1, 1); var v := c.speed(); var want: float = c.spec.max * (.78 + .05 * game.stars)
	if d < 26: want = clampf(pv.length() + (d - 7) * .7, 0, want)
	if absf(an) > .9: want = minf(want, 11)
	c.thr = clampf((want - v) * .4, 0, 1); c.brake = clampf((v - want - 3) * .15, 0, 1); c.hand = absf(an) > 1.2 and v > 12

## 스스로 떠다니는 배: 앞이 얕으면 깊은 쪽으로 돌린다
func cruise(c: Cars.Car, dt: float) -> void:
	c.pt -= dt
	if c.pt <= 0:
		c.pt = .5; var best := 0.0; var bs := -1e9
		for a: float in [0.0, .35, -.35, .8, -.8, 1.5, -1.5, 2.6]:
			var d := c.yaw + a; var sc := -absf(a) * 8
			for q: float in [14, 28, 45, 70]: sc += minf(-World.land(c.x + sin(d) * q, c.z + cos(d) * q), 4) * (3 if q < 40 else 1) - (60 if not deep(c.x + sin(d) * q, c.z + cos(d) * q, 1.0) and q < 40 else 0)
			if sc > bs: bs = sc; best = a
		c.rw = best
	c.st = clampf(-c.rw * 1.6, -1, 1); c.rw = move_toward(c.rw, 0, absf(c.w) * dt); var want: float = c.spec.max * .38 * c.cruise * (.5 if absf(c.st) > .6 else 1.0); c.thr = clampf((want - c.speed()) * .3, 0, 1); c.brake = 0

## 부두마다 배가 매여 있고, 가까운 물에는 떠다니는 배가 있다
var _mt := 0.0; var moor := [] ## [자리, 방향, 종류]
func _moorings() -> void:
	for i in World.piers.size():
		var p: Dictionary = World.piers[i]; var n := Vector2(p.d.y, -p.d.x)
		for q in 2:
			var ty: String = [["jet", "speed"], ["speed", "fisher"], ["jet", "fisher"]][i % 3][q] if p.sea else ["jet", "speed"][q]; var s: Dictionary = Cars.TYPES[ty]; var sd := 1.0 if q else -1.0; var at: Vector2 = p.a + p.d * (p.L - s.L / 2 - .6) + n * sd * (1.7 + s.W / 2 + .15); var ok := true
			for o in [-1, 0, 1]: var u: Vector2 = at + p.d * o * s.L * .45; ok = ok and World.land(u.x, u.y) < World.SEA - s.draft - .05
			if not ok: at = p.a + p.d * (p.L + s.W / 2 + .4) + n * sd * (s.L / 2 + .3) # 옆이 얕으면 끝에 가로로 맨다
			moor.append([at, atan2(p.d.x, p.d.y) if ok else atan2(n.x * sd, n.y * sd), ty])
func manage(dt: float) -> void:
	if moor.is_empty(): _moorings()
	_mt -= dt; if _mt > 0: return
	_mt = 1.1; var here := Vector2(game.px, game.pz); var near := 0; var K: Cars = game.cars
	for m in moor:
		var d: float = m[0].distance_to(here); if d > 210 or (d < 45 and game.on_screen(m[0].x, m[0].y)) or K.list.any(func(c): return absf(c.x - m[0].x) < 6 and absf(c.z - m[0].y) < 6): continue
		if m.size() > 3 and Time.get_ticks_msec() < m[3]: continue
		if m.size() < 4: m.append(0)
		m[3] = Time.get_ticks_msec() + 90000; var c := K.make(m[2], m[0].x, m[0].y, m[1], "park"); c.y = World.SEA; c.lock = true
	for c in K.list: if c.mode == "cruise": near += 1; if Vector2(c.x, c.z).distance_to(here) > 520: c.gone = true
	K.list = K.list.filter(func(c): return not c.gone)
	if near < 3:
		var v := here + Vector2.from_angle(randf() * TAU) * randf_range(120, 380)
		if deep(v.x, v.y, 1.6) and not game.on_screen(v.x, v.y) and absf(v.x - World.MID.x) < World.SPAN / 2 - 150 and absf(v.y - World.MID.y) < World.SPAN / 2 - 150:
			for q in 8: if not deep(v.x + cos(q * PI / 4) * 22, v.y + sin(q * PI / 4) * 22, 1.0): return
			var c := K.make(["fisher", "speed", "jet"].pick_random() if randf() > .12 else "patrol", v.x, v.y, randf() * TAU, "cruise"); c.y = World.SEA; c.driver = true; c.cruise = randf_range(.6, 1.2)

## 배에서 내릴 곳: 가까운 부두나 마른 땅
static func ashore(c: Cars.Car, far := 7.0) -> Vector2:
	var r: float = c.spec.W / 2 + .5
	while r < far:
		for q in 20:
			var v := Vector2(c.x, c.z) + Vector2.from_angle(q * TAU / 20) * r; var l := World.land(v.x, v.y); var w := World.on_way(v.x, v.y, 1.5)
			if (l > .4 and l < 3.0 or not w.is_empty() and w.w.k == "pier") and City.hits(v.x, v.y, .34, maxf(l, 1.0) + .5).is_empty(): return v
		r += .5
	return Vector2.INF

## 가까운 배 셋의 안쪽에는 바닷물을 그리지 않는다
var _hn := -1
func _holes() -> void:
	var o := []; for c in game.cars.list: if boat(c) and not c.dead: var d: float = game.cam.position.distance_squared_to(Vector3(c.x, c.y, c.z)); if d < 8100: o.append([d, c])
	if o.is_empty() and _hn == 0: return
	o.sort_custom(func(a, b): return a[0] < b[0]); _hn = mini(o.size(), 3); var P := []; var H := []
	for i in 3:
		if i < _hn: var c: Cars.Car = o[i][1]; P.append(Vector4(c.x, c.z, sin(c.yaw), cos(c.yaw))); H.append(Vector2(c.spec.W * (.36 if c.type != "patrol" else .30), c.spec.L * (1.0 if c.type != "patrol" else .74)))
		else: P.append(Vector4.ZERO); H.append(Vector2.ZERO)
	City.sea_mat.set_shader_parameter("boat", P); City.sea_mat.set_shader_parameter("hull", H)

# ---------- 물살 ----------
func wake(c: Cars.Car, dt: float) -> void:
	var v := c.speed(); var id := c.get_instance_id(); var f := c.fwd(); var st := Vector3(c.x - f.x * c.spec.L * .5, World.SEA + .045, c.z - f.y * c.spec.L * .5)
	if absf(v) < 1.5 or c.dead: _last.erase(id); return
	if _last.size() > 40: _last.clear()
	var k := clampf(absf(v) / 14, .15, 1)
	if not _last.has(id) or _last[id].distance_to(st) > 1.1 + absf(v) * .05:
		_last[id] = st; _wk[_wi] = [st, c.yaw, c.spec.W * (.9 + k * .5), 4.5, 4.5, .5 * k, .55, Vector2.ZERO]; _wi = (_wi + 1) % FOAM
		if v > 3: for sd: float in [-1, 1]: var n := Vector2(-f.y, f.x) * sd; _wk[_wi] = [st + Vector3(n.x, 0, n.y) * c.spec.W * .5, c.yaw - sd * .3, .55 + k * .5, 3.2, 3.2, .34 * k, .25, n * (.6 + 1.4 * k)]; _wi = (_wi + 1) % FOAM
	if v > 7 and randf() < dt * (18 + v): var sd := 1.0 if randf() < .5 else -1.0; var n := Vector2(-f.y, f.x) * sd; var b := Vector3(c.x + f.x * c.spec.L * .22 + n.x * c.spec.W * .5, World.SEA + .15, c.z + f.y * c.spec.L * .22 + n.y * c.spec.W * .5); game.puff(b, Vector3(n.x * 2.2 + c.vx * .55, 1.0 + randf() * k * 1.6, n.y * 2.2 + c.vz * .55), .22 + .2 * k, .9, .55, Color(.86, .93, .95, .34))
	if c == game.car and c.spec.L < 4 and v > 6 and randf() < dt * 20: game.puff(st + Vector3.UP * .2, Vector3(c.vx * .5, 2.4 + v * .08, c.vz * .5), .2, .8, .6, Color(.88, .94, .96, .4)) # 수상 오토바이 뒤의 물기둥
func _foam_tick(night: float) -> void:
	var dt := get_physics_process_delta_time(); var lit := lerpf(1.0, .22, night)
	for i in FOAM:
		var e: Array = _wk[i]; if e[3] <= 0: continue
		e[3] -= dt; if e[3] <= 0: _foam.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -40, 0))); continue
		var a: float = e[3] / e[4]; e[0] += Vector3(e[7].x, 0, e[7].y) * dt; var w: float = e[2] * (1 + (1 - a) * 1.6); _foam.set_instance_transform(i, Transform3D(Basis(Vector3.UP, e[1]) * Basis.from_scale(Vector3(w, 1, 2.6 + (1 - a) * 1.2)), e[0])); _foam.set_instance_color(i, Color(lit, lit, lit, e[5] * a * minf(1, (1 - a) * 8 + .3)))

# ---------- 넘어짐 ----------
func topple(c: Cars.Car, v: float) -> void:
	c.down = true; c.pop = 0; c.side = 1.0 if randf() < .5 else -1.0; c.w += randf_range(-2, 2); Sfx.at("crash", Vector3(c.x, c.y + .5, c.z), .8, 1.25)
	if c == game.car: game.thrown(v)
	elif c.driver:
		c.driver = false; c.mode = "park"; var p: People.Person = game.people.make("ped", c.x, c.z, c.y); p.y = c.y + .6; p.hatc = Color("#22262c"); p.hat = "helm"; game.people.knock(p, c.vx, c.vz, .9); p.flee = 6; p.fx = c.x; p.fz = c.z
