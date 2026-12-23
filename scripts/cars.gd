class_name Cars
extends Node3D
## 자동차: 모양, 물리, 교통 AI, 경찰 AI

const TYPES := {
	hatch = {name = "모아", L = 4.0, W = 1.8, max = 30.0, acc = 9.5, hp = 100.0, h = 1.5},
	sedan = {name = "라온 세단", L = 4.8, W = 1.9, max = 35.0, acc = 11.0, hp = 110.0, h = 1.45},
	sport = {name = "제트 GT", L = 4.5, W = 1.98, max = 46.0, acc = 18.0, hp = 100.0, h = 1.22},
	taxi = {name = "해무택시", L = 4.8, W = 1.9, max = 35.0, acc = 11.5, hp = 120.0, h = 1.45},
	van = {name = "다나름 밴", L = 5.2, W = 2.05, max = 28.0, acc = 8.5, hp = 150.0, h = 2.15},
	truck = {name = "일꾼 트럭", L = 5.3, W = 1.95, max = 26.0, acc = 8.0, hp = 160.0, h = 2.0},
	police = {name = "순찰차", L = 4.8, W = 1.9, max = 41.0, acc = 15.0, hp = 150.0, h = 1.45},
}
const PAINT := ["#e9e7e1", "#e9e7e1", "#2a2e35", "#8e969c", "#5a6670", "#2f5d8a", "#a63a30", "#d8a23a", "#3e6b58", "#7a4a35"]

class Car:
	var type := "sedan"; var spec: Dictionary; var color := Color.WHITE
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var pitch := 0.0; var roll := 0.0
	var vx := 0.0; var vy := 0.0; var vz := 0.0; var w := 0.0; var steer := 0.0; var spin := 0.0
	var thr := 0.0; var brake := 0.0; var st := 0.0; var hand := false
	var hp := 100.0; var air := 0.0; var grounded := true; var dead := false; var burn := 0.0; var skid := false
	var mode := "park" # park, traffic, police, flee, player
	var a := Vector2i.ZERO; var b := Vector2i.ZERO; var nxt := Vector2i.ZERO; var leg := 0
	var stuck := 0.0; var rev := 0.0; var ignore := 0.0; var wait := 0.0; var path := PackedVector2Array(); var pt := 0.0
	var mission := false; var driver := true; var officer = null; var hit_t := 0.0; var honk := 0.0; var gone := false
	func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
	func speed() -> float: return vx * sin(yaw) + vz * cos(yaw)

var list: Array[Car] = []
var game # game.gd
var _mm := {}
var _wheel: MultiMesh
var _beam: MultiMesh
var _flash: MultiMesh
var _beam_mat: StandardMaterial3D
var _light_mat: StandardMaterial3D
var _spawn_t := 0.0
const CAP := 48

# ---------- 모양 ----------
func _section(z: float, hw: float, y0: float, y1: float, pw := 5.0, seg := 20) -> PackedVector3Array:
	var o := PackedVector3Array(); var cy := (y0 + y1) / 2; var hh := (y1 - y0) / 2
	for q in seg:
		var a := TAU * q / seg; var c := cos(a); var s := sin(a)
		o.append(Vector3(signf(c) * pow(absf(c), 2 / pw) * hw, cy + signf(s) * pow(absf(s), 2 / pw) * hh, z))
	return o

func _cabin(z: float, wb: float, wt: float, y0: float, y1: float) -> PackedVector3Array:
	var h := maxf(y1 - y0, .01); var r := minf(.1, h * .4); var t := lerpf(wb, wt, 1 - r / h)
	return PackedVector3Array([Vector3(wb, y0, z), Vector3(t, y1 - r, z), Vector3(wt - r * .6, y1 - r * .15, z), Vector3(wt * .5, y1 + .02, z), Vector3(-wt * .5, y1 + .02, z), Vector3(-wt + r * .6, y1 - r * .15, z), Vector3(-t, y1 - r, z), Vector3(-wb, y0, z)])

func _build(t: String) -> Array:
	var s: Dictionary = TYPES[t]; var L: float = s.L / 2; var W: float = s.W / 2; var H: float = s.h
	var pa := Geo.new(); var de := Geo.new(); var li := Geo.new()
	var w := Color.WHITE; var dark := Color("#15181c"); var glass := Color("#1a2530")
	var belt := .86; var hood := .8; var trunk := .86; var c0 := -L * .72; var c1 := -L * .34; var c2 := L * .1; var c3 := L * .46
	match t:
		"sport": belt = .74; hood = .66; trunk = .76; c0 = -L * .78; c1 = -L * .28; c2 = L * .02; c3 = L * .42
		"hatch": belt = .9; hood = .84; trunk = .92; c0 = -L * .95; c1 = -L * .72; c2 = L * .18; c3 = L * .5
		"van": belt = 1.12; hood = .98; trunk = 1.12; c0 = -L * .97; c1 = -L * .93; c2 = L * .5; c3 = L * .82
		"truck": belt = 1.05; hood = .92; trunk = .62; c0 = L * .22; c1 = L * .26; c2 = L * .66; c3 = L * .93
	var tail := trunk if t != "truck" else .62
	var secs := [[-L, W * .84, .36, tail - .1], [-L + .12, W * .95, .27, tail - .02], [-L * .6, W, .24, tail + .02]]
	if t == "truck": secs += [[L * .14, W, .24, .64], [L * .2, W, .24, belt]]
	else: secs += [[c1, W, .24, belt]]
	secs += [[c3 - .1, W, .24, belt], [c3 + .12, W, .24, lerpf(belt, hood, .5)], [L * .8, W * .97, .26, hood], [L - .14, W * .92, .28, hood - .08], [L, W * .8, .36, hood - .2]]
	var rings := []
	for q in secs: rings.append(_section(q[0], q[1], q[2], q[3]))
	pa.loft(rings, w)
	# 유리 캐빈과 지붕
	var wt := W * (.76 if t != "van" else .88); var wb := W * .93
	de.loft([_cabin(c0, wb * .96, wb * .9, belt - .06, belt + .02), _cabin(c1, wb, wt, belt - .06, H - .03), _cabin((c1 + c2) / 2, wb, wt, belt - .06, H), _cabin(c2, wb, wt, belt - .06, H - .03), _cabin(c3, wb * .96, wb * .9, belt - .06, belt + .02)], glass)
	pa.loft([_section(c1 - .06, wt * .92, H - .05, H + .01, 3), _section(c1 + .1, wt + .01, H - .07, H + .045, 4), _section(c2 - .1, wt + .01, H - .07, H + .045, 4), _section(c2 + .06, wt * .92, H - .05, H + .01, 3)], w)
	for sd in [-1, 1]: # 기둥, 옆 선, 거울
		for zz in ([c1 + .05, (c1 + c2) / 2 + .1] if t != "truck" else [c1 + .05]):
			pa.quad(Vector3(sd * (wb + wt) / 2 + sd * .015, (belt + H) / 2 - .02, zz), Vector3(0, 0, -sd * .055), Vector3(-sd * (wb - wt) / 2, (H - belt) / 2 - .02, 0), Vector3(sd, .3, 0).normalized(), w)
		if t == "van": pa.box(sd * wb * .955, belt, -L * .42, .06, .8, L * 1.0, w)
		pa.box(sd * (W + .07), belt - .02, c3 - .28, .17, .13, .1, w)
		de.quad(Vector3(sd * (W + .004), .55, (c1 + c3) / 2 - .1), Vector3(0, 0, -sd * .012), Vector3(0, .25, 0), Vector3(sd, 0, 0), Color("#3a3f45"))
		de.box(sd * W * .96, .2, 0, .1, .12, s.L * .5, dark)
		for zz in [-1, 1]:
			de.disc(Vector3(sd * (W + .012), .36, zz * L * .62), .43, sd, dark)
	de.box(0, .24, L - .06, W * 1.5, .16, .12, dark); de.box(0, .26, -L + .06, W * 1.5, .16, .12, dark)
	de.box(0, .5, L - .045, W * .8, .12, .08, dark)
	de.box(0, .5, -L + .0, .5, .13, .03, Color("#eceae0")); de.box(0, .42, L + .0, .5, .12, .03, Color("#eceae0"))
	for sd in [-1, 1]:
		li.box(sd * W * .62, hood - .27, L - .1, W * .36, .13, .16, Color(1.6, 1.5, 1.25)); li.box(sd * W * .64, tail - .26, -L + .07, W * .36, .13, .12, Color(1.3, .1, .06))
	if t == "truck":
		for zz in [-1, 1]: pa.box(0, .62, -L * .4 + zz * L * .56, W * 2, .38, .07, w)
		for sd in [-1, 1]: pa.box(sd * (W - .04), .62, -L * .4, .07, .38, L * 1.18, w)
		de.box(0, .62, -L * .4, W * 1.9, .05, L * 1.1, Color("#5b5f60"))
	if t == "taxi": li.box(0, H + .03, 0, .62, .17, .24, Color(1.3, 1.1, .5))
	if t == "sport": de.box(0, trunk + .16, -L + .22, W * 1.7, .05, .28, dark); for sd in [-1, 1]: de.box(sd * W * .6, trunk - .06, -L + .24, .06, .24, .1, dark)
	if t == "police":
		for sd in [-1, 1]: de.quad(Vector3(sd * (W + .006), .6, -.1), Vector3(0, 0, -sd * L * .52), Vector3(0, .11, 0), Vector3(sd, 0, 0), Color("#1f4f9c"))
		de.box(0, H + .03, 0, 1.15, .06, .26, dark)
	var pm := Geo.mat({roughness = .28, metallic = .25, metallic_specular = .7})
	var dm := Geo.mat({roughness = .25, metallic_specular = .6})
	return [pa.mesh(pm), de.mesh(dm), li.mesh(_light_mat)]

func setup(g) -> void:
	game = g
	_light_mat = Geo.mat({shading_mode = 0})
	for t in TYPES:
		var m := _build(t)
		_mm[t] = [Geo.multi(self, m[0], CAP, true), Geo.multi(self, m[1], CAP, false), Geo.multi(self, m[2], CAP, false, false)]
	var wg := Geo.new(); var rub := Color("#17191b"); var rim := Color("#b9bfc4")
	for q in 14:
		var a := TAU * q / 14; var b := TAU * (q + 1) / 14
		var va := Vector3(0, sin(a), cos(a)) * .33; var vb := Vector3(0, sin(b), cos(b)) * .33; var ww := Vector3(.12, 0, 0)
		wg.quad((va + vb) / 2, ww, (va - vb) / 2, ((va + vb) / 2).normalized(), rub)
	for sd in [-1, 1]:
		wg.disc(Vector3(sd * .12, 0, 0), .33, sd, rub); wg.disc(Vector3(sd * .124, 0, 0), .23, sd, Color("#565c61"))
		for q in 5: var a := TAU * q / 5; wg.quad(Vector3(sd * .13, sin(a) * .11, cos(a) * .11), Vector3(0, -cos(a), sin(a)) * .035 * -sd, Vector3(0, sin(a), cos(a)) * .11, Vector3(sd, 0, 0), rim)
	_wheel = Geo.multi(self, wg.mesh(Geo.mat({roughness = .5, metallic_specular = .4, cull_mode = 2})), CAP * 4)
	var bg := Geo.new(); bg.flat(0, 0, 0, 1, 1, Color.WHITE)
	_beam_mat = Geo.mat({shading_mode = 0, albedo_texture = City.tex("glow"), transparency = 1, blend_mode = 1, disable_fog = true})
	_beam = Geo.multi(self, bg.mesh(_beam_mat), CAP, false, false)
	var fg := Geo.new(); fg.box(0, 0, 0, .5, .13, .22, Color.WHITE)
	_flash = Geo.multi(self, fg.mesh(Geo.mat({shading_mode = 0})), 24, true, false)

func make(type: String, x: float, z: float, yaw: float, mode := "park", col := "") -> Car:
	var c := Car.new(); c.type = type; c.spec = TYPES[type]; c.hp = c.spec.hp; c.x = x; c.z = z; c.yaw = yaw; c.y = City.ground(x, z); c.mode = mode; c.driver = mode != "park"
	c.color = Color(col) if col else Color("#e8862c") if type == "taxi" else Color("#eef0f0") if type == "police" else Color("#3b6ea5") if type == "truck" else Color(PAINT[randi() % PAINT.size()])
	if type == "sport" and not col: c.color = Color(["#c9302c", "#e5b32b", "#1f7a8c", "#efefef"][randi() % 4])
	list.append(c); return c

# ---------- 물리 ----------
func step(c: Car, dt: float) -> void:
	var f := c.fwd(); var r := Vector2(-f.y, f.x)
	var vf := c.vx * f.x + c.vz * f.y; var vr := c.vx * r.x + c.vz * r.y; var s := c.spec
	var off: bool = absf(c.x) > City.HALF + 16 or absf(c.z) > City.HALF + 16
	c.skid = false
	if c.dead: c.thr = 0; c.brake = 0; c.st = 0
	if c.grounded:
		var top: float = s.max * (.72 if off else 1.0) * (1.0 if c.mode in ["player", "police", "flee"] else .8)
		if c.thr > 0: vf += (s.acc * c.thr * maxf(0, 1 - vf / top) if vf >= -.5 else 22.0) * dt
		if c.brake > 0:
			if vf > .5: vf = maxf(0, vf - 24 * c.brake * dt)
			else: vf = maxf(-9, vf - s.acc * .6 * c.brake * dt)
		elif c.thr <= 0: vf -= vf * (1.6 if c.dead or not c.driver else .45) * dt
		if c.hand: vf -= signf(vf) * minf(absf(vf), 9 * dt)
		vf -= vf * .02 * dt
		var grip := 1.5 if c.hand else (5.0 if off else 7.5) * (.75 if absf(vr) > 5 else 1.0)
		vr *= exp(-grip * dt)
		c.skid = (absf(vr) > 3.2 or (c.brake > .5 and vf > 9)) and not off
		c.steer = move_toward(c.steer, c.st, 5.5 * dt)
		var tw := -c.steer * clampf(vf / 6.0, -1, 1) * 2.5 / (1 + absf(vf) * .038) * (1.45 if c.hand else 1.0)
		c.w += (tw - c.w) * minf(1, 8 * dt)
	else: c.w *= 1 - .6 * dt
	c.yaw += c.w * dt
	f = Vector2(sin(c.yaw), cos(c.yaw)); r = Vector2(-f.y, f.x)
	c.vx = f.x * vf + r.x * vr; c.vz = f.y * vf + r.y * vr
	c.x += c.vx * dt; c.z += c.vz * dt
	c.spin += vf * dt / .33
	# 높이
	var L: float = s.L * .36
	var hf := City.ground(c.x + f.x * L, c.z + f.y * L); var hb := City.ground(c.x - f.x * L, c.z - f.y * L); var g := (hf + hb) / 2
	if maxf(hf, hb) > c.y + 1.0: # 점프대 뒷면
		c.x -= c.vx * dt * 2; c.z -= c.vz * dt * 2; c.vx *= -.3; c.vz *= -.3
	elif c.grounded:
		if g < c.y - .14 and c.vy > 1.0: c.grounded = false; c.air = 0
		else:
			var slope := (hf - hb) / (L * 2); c.vy = vf * slope if absf(hf - hb) > .2 else 0.0
			c.y += (g - c.y) * minf(1, 20 * dt); c.pitch = lerpf(c.pitch, -atan(slope), minf(1, 14 * dt))
	if not c.grounded:
		c.air += dt; c.vy -= 17 * dt; c.y += c.vy * dt; c.pitch = lerpf(c.pitch, clampf(-c.vy * .025, -.3, .3), 2 * dt)
		if c.y <= g:
			c.y = g; c.grounded = true
			if c == game.car: game.landed(c.air, -c.vy)
			c.vy = 0
	c.roll = lerpf(c.roll, clampf(c.w * vf * .0045, -.09, .09), minf(1, 8 * dt))
	# 벽 충돌
	for o in [s.L / 2 - .9, 0.0, -s.L / 2 + .9]:
		var ox: float = f.x * o; var oz: float = f.y * o
		for h in City.hits(c.x + ox, c.z + oz, .92, c.y + .3):
			var k: City.Col = h[3]; var vn: float = c.vx * h[0] + c.vz * h[1]
			if k.prop:
				if Vector2(c.vx, c.vz).length() > 5: City.break_prop(k, c.vx, c.vz); c.vx *= .9; c.vz *= .9; Sfx.play("hit", _near(c) * .7, .8); continue
			c.x += h[0] * h[2]; c.z += h[1] * h[2]
			if vn < 0: _impulse(c, h[0], h[1], -vn * 1.25, ox, oz); _dent(c, -vn, null)
	var lim := City.LIMIT
	if absf(c.x) > lim: c.x = clampf(c.x, -lim, lim); c.vx *= -.2
	if absf(c.z) > lim: c.z = clampf(c.z, -lim, lim); c.vz *= -.2
	c.hit_t -= dt
	if c.dead: c.burn += dt

func _near(c: Car) -> float: return clampf(1 - Vector2(c.x - game.px, c.z - game.pz).length() / 60, 0, 1)

func _impulse(c: Car, nx: float, nz: float, j: float, ox: float, oz: float) -> void:
	c.vx += nx * j; c.vz += nz * j
	c.w = clampf(c.w + (oz * nx - ox * nz) * j * .12, -4, 4)

func _dent(c: Car, v: float, by) -> void:
	if v < 4 or c.hit_t > 0: return
	c.hit_t = .15
	Sfx.play("crash", _near(c) * clampf(v / 16, .15, 1), randf_range(.85, 1.15))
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
					A.x -= nx * o; A.z -= nz * o; B.x += nx * o; B.z += nz * o
					var v := (A.vx - B.vx) * nx + (A.vz - B.vz) * nz
					if v > 0:
						_impulse(A, -nx, -nz, v * .62, ax, az); _impulse(B, nx, nz, v * .62, bx, bz)
						if v > 4: var t := A.hit_t; _dent(A, v, B); B.hit_t = minf(B.hit_t, t); _dent(B, v, A)

# ---------- AI ----------
func _lane(a: Vector2i, b: Vector2i, off := 3.4) -> Array:
	var d := Vector2(b - a).normalized(); var r := Vector2(-d.y, d.x) * off
	var A := Vector2(City.road(a.x), City.road(a.y)); var B := Vector2(City.road(b.x), City.road(b.y))
	return [A + d * 10 + r, B - d * 12 + r, d]

func _pick_next(c: Car) -> void:
	var o: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var v := c.b + d
		if City.node_ok(v.x, v.y) and v != c.a: o.append(v)
	c.nxt = o[randi() % o.size()] if o.size() else c.a
	if c.mode == "flee": # 플레이어에게서 멀어지는 쪽
		var best := -1.0
		for v in o:
			var d := Vector2(City.road(v.x) - game.px, City.road(v.y) - game.pz).length() + randf() * 60
			if d > best: best = d; c.nxt = v

func _aim(c: Car, t: Vector2) -> float:
	var d := t - Vector2(c.x, c.z); var f := c.fwd()
	return atan2(f.x * d.y - f.y * d.x, f.dot(d)) # 양수 = 오른쪽

func drive_lane(c: Car, dt: float) -> void:
	var flee := c.mode == "flee"; var pos := Vector2(c.x, c.z); var ln := _lane(c.a, c.b); var d: Vector2 = ln[2]; var v := c.speed()
	var cruise := (18.5 if flee else 11.5); var look := 5 + absf(v) * .55
	var t: Vector2
	if c.leg == 0:
		var s := clampf((pos - ln[0]).dot(d) + look, 0, (ln[1] - ln[0]).length()); t = ln[0] + d * s
		var left: float = (ln[1] - pos).dot(d)
		if left < 3: c.leg = 1
		if left < 26: cruise = minf(cruise, 13.0 if flee else 8.5)
		if not flee and left < 13 and left > -1 and not City.green(0 if absf(d.y) > .5 else 1): cruise = 0 if left < 8 else 4.0
	else:
		var l2 := _lane(c.b, c.nxt); var d2: Vector2 = l2[2]; var straight := d.dot(d2) > .5
		t = l2[0] if not straight else l2[0] + d2 * look
		cruise = minf(cruise, (12.0 if flee else 6.5) if not straight else cruise)
		if (pos - l2[0]).dot(d2) > -1.5: c.a = c.b; c.b = c.nxt; c.leg = 0; _pick_next(c)
	var an := _aim(c, t); c.st = clampf(an * 1.9, -1, 1)
	if absf(an) > .5: cruise = minf(cruise, 6.0)
	# 앞에 있는 것 피하기
	c.ignore -= dt
	if not flee and c.ignore <= 0:
		var f := c.fwd(); var reach := 5.5 + absf(v) * .9
		var see := func(x: float, z: float, wide: float) -> bool:
			var dx := x - c.x; var dz := z - c.z; var a := dx * f.x + dz * f.y
			return a > 1 and a < reach and absf(-dx * f.y + dz * f.x) < wide
		var stop := false
		for o in list:
			if o != c and absf(o.x - c.x) < 18 and absf(o.z - c.z) < 18 and see.call(o.x, o.z, 1.75): stop = true; break
		if not stop:
			for p in game.people.list:
				if not p.hidden and absf(p.x - c.x) < 12 and absf(p.z - c.z) < 12 and see.call(p.x, p.z, 1.5): stop = true; break
		if stop:
			cruise = 0; c.wait += dt; c.honk -= dt
			if c.wait > 2.5 and c.honk <= 0 and _near(c) > .4: c.honk = 3 + randf() * 4; Sfx.play("horn", _near(c) * .35, randf_range(.85, 1.15))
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
	if c.officer:
		c.thr = 0; c.brake = 1.0 if v > .3 else 0.0; c.st = 0; return
	if game.stars == 0: # 순찰로 복귀
		if c.path.size(): c.path = PackedVector2Array(); join_lane(c)
		drive_lane(c, dt); return
	var t := Vector2(tx, tz); var want := 38.0
	var foot: bool = game.car == null
	if not game.seen and d < 18: join_lane(c); tx = City.road(c.nxt.x); tz = City.road(c.nxt.y); d = 99.0
	if d < 60 and not City.blocked(c.x, c.z, tx, tz):
		if not foot: t += Vector2(game.car.vx, game.car.vz) * clampf(d / 40, 0, .8)
		c.path = PackedVector2Array([t])
		if foot or absf(game.car.speed()) < 3: want = clampf((d - 7) * 1.3, 0, 26)
	else:
		c.pt -= dt
		if c.pt <= 0 or c.path.size() < 2: c.pt = 1.2; c.path = City.route(c.x, c.z, tx, tz)
		var f := c.fwd()
		c.path = City.trim(c.path, c.x, c.z)
		t = c.path[0]
		if t.distance_to(Vector2(c.x, c.z)) < 26 and c.path.size() > 1:
			var turn := absf(f.angle_to(c.path[1] - t))
			if turn > .6: want = 14
	var an := _aim(c, t); c.st = clampf(an * 2.2, -1, 1)
	if absf(an) > .7: want = minf(want, 11)
	_throttle(c, want * (.72 + .07 * game.stars), v, dt)
	if c.rev <= 0 and absf(an) > 1.0 and v > 11: c.hand = true

func join_lane(c: Car) -> void:
	var e := City.edge_at(c.x, c.z); var f := c.fwd(); var d := Vector2(e.b - e.a)
	c.a = e.a; c.b = e.b
	if f.dot(d) < 0: c.a = e.b; c.b = e.a
	c.leg = 0; _pick_next(c)

func spawn_road(type: String, mode: String, mn: float, mx: float) -> Car:
	for _q in 14:
		var i := randi() % 9; var j := randi() % 9; var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][randi() % 4]
		if not City.node_ok(i, j) or not City.node_ok(i + d.x, j + d.y): continue
		var a := Vector2i(i, j); var ln := _lane(a, a + d); var p: Vector2 = ln[0].lerp(ln[1], randf())
		var dist := p.distance_to(Vector2(game.px, game.pz))
		if dist < mn or dist > mx or (dist < 130 and game.on_screen(p.x, p.y)): continue
		var free := true
		for o in list:
			if absf(o.x - p.x) < 9 and absf(o.z - p.y) < 9: free = false; break
		if not free: continue
		var c := make(type, p.x, p.y, atan2(d.x, d.y), mode); c.a = a; c.b = a + d; _pick_next(c)
		c.vx = ln[2].x * 8; c.vz = ln[2].y * 8; return c
	return null

func manage(dt: float) -> void:
	_spawn_t -= dt
	if _spawn_t > 0: return
	_spawn_t = .25
	var tr := 0; var cops := 0; var pk := 0
	for c in list:
		var d := Vector2(c.x - game.px, c.z - game.pz).length()
		if c == game.car or c.mission: continue
		var seen: bool = game.on_screen(c.x, c.z)
		if (d > 210 and not seen) or d > 270 or (c.dead and c.burn > 14 and not seen) or (c.mode == "police" and game.stars == 0 and d > 100 and not seen): c.gone = true; continue
		if c.mode == "park" and not seen and d > 150: c.gone = true; continue
		match c.mode:
			"traffic": tr += 1
			"police": cops += 0 if c.dead else 1
			"park": pk += 1
	list = list.filter(func(c): return not c.gone)
	if tr < game.traffic_max:
		var r := randf(); spawn_road("sedan" if r < .34 else "hatch" if r < .56 else "taxi" if r < .72 else "van" if r < .82 else "truck" if r < .92 else "sport", "traffic", 60, 200)
	if cops < [0, 1, 2, 3, 4, 6][game.stars] and game.unseen < 3: spawn_road("police", "police", 70, 170)
	if pk < 9:
		var s: Dictionary = City.park_spots[randi() % City.park_spots.size()]; var d := Vector2(s.x - game.px, s.z - game.pz).length()
		if d > 30 and d < 140 and not game.on_screen(s.x, s.z) and not game.near_marker(s.x, s.z):
			for o in list:
				if absf(o.x - s.x) < 8 and absf(o.z - s.z) < 8: return
			var r := randf(); make("hatch" if r < .3 else "sedan" if r < .6 else "sport" if r < .75 else "van" if r < .87 else "truck", s.x, s.z, s.yaw)

func tick(dt: float) -> void:
	manage(dt)
	for c in list:
		if not c.dead and c != game.car:
			match c.mode:
				"traffic", "flee": drive_lane(c, dt)
				"police": drive_police(c, dt)
				_: c.thr = 0; c.brake = 0; c.st = 0
		if c.mode == "park" and absf(c.vx) + absf(c.vz) < .05 and c.grounded: c.hit_t -= dt; continue
		step(c, dt)
	collide_pairs()

# ---------- 그리기 ----------
func draw(night: float) -> void:
	var n := {}; var wi := 0; var bi := 0; var fi := 0
	_beam_mat.albedo_color = Color("#ffe2a8") * (night * .55)
	_light_mat.albedo_color = Color.WHITE * (.75 + night * .9)
	for t in TYPES: n[t] = 0
	var tm := Time.get_ticks_msec()
	for c in list:
		if n[c.type] >= CAP or wi >= CAP * 4: continue
		var b := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch) * Basis(Vector3.BACK, c.roll); var o := Vector3(c.x, c.y, c.z); var T := Transform3D(b, o); var k: int = n[c.type]; n[c.type] += 1
		var mm: Array = _mm[c.type]
		for m in mm: m.set_instance_transform(k, T)
		mm[0].set_instance_color(k, Color("#1d1b1a") if c.dead else c.color.darkened((1 - c.hp / c.spec.hp) * .35))
		var L: float = c.spec.L / 2 * .62; var W: float = c.spec.W / 2 - .07; var base := Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.pitch)
		for q in 4:
			var fr := q < 2; var wb := base
			if fr: wb = wb * Basis(Vector3.UP, -c.steer * .45)
			_wheel.set_instance_transform(wi, Transform3D(wb * Basis(Vector3.RIGHT, c.spin), o + base * Vector3(W if q % 2 else -W, .33, L if fr else -L))); wi += 1
		if night > .05 and c.driver and not c.dead and bi < CAP:
			_beam.set_instance_transform(bi, Transform3D(Basis(Vector3.UP, c.yaw) * Basis.from_scale(Vector3(9, 1, 19)), o + b * Vector3(0, .12, c.spec.L / 2 + 7))); bi += 1
		if c.type == "police" and fi < 23:
			var on: bool = c.mode == "police" and game.stars > 0 and not c.dead; var ph := (tm / 130) % 2 == 0
			for sd in 2:
				_flash.set_instance_transform(fi, T * Transform3D(Basis.IDENTITY, Vector3(.3 if sd else -.3, c.spec.h + .06, 0)))
				_flash.set_instance_color(fi, (Color(3, .15, .1) if sd else Color(.15, .3, 3.2)) if on and (sd == 0) == ph else (Color(.5, .08, .06) if sd else Color(.06, .1, .5))); fi += 1
	for t in TYPES:
		for m in _mm[t]: m.visible_instance_count = n[t]
	_wheel.visible_instance_count = wi; _beam.visible_instance_count = bi; _flash.visible_instance_count = fi
