class_name Lamps
## 밖의 불빛을 셰이더(lamps.gdshaderinc)에 넣어 준다. 서 있는 불빛(가로등, 전광판, 가게 앞)은 자리를 옮기거나 거리가 새로 나타날 때 뒤에서 따로 계산하고,
## 움직이는 불빛(자동차, 경광등, 모닥불, 농구장)은 0.05초마다 칸에 다시 넣는다
const G := 48; const C := 8.0; const W := 320; const DYN := 160; const STREAK := 240; const WHO := 256; const GN := 192
const LAMP := 17.0; const HIGH := 5.75 ## 가로등이 닿는 거리와 높이
static var flash := Vector4.ZERO; static var flash_e := 0.0 ## 총구 불빛의 자리와 세기
static var o := Vector2(1e9, 1e9); static var _was := {}; static var _head := false
static var _data := PackedFloat32Array(); static var _cell := PackedByteArray(); static var _dt: ImageTexture; static var _ct: ImageTexture; static var _gt: ImageTexture
static var _job := -1; static var _out := {}; static var _ver := -1; static var _props := []; static var _screens := []; static var _t := 0.0; static var _night := -1.0; static var _hues: Array[Color] = []; static var _n := 0; static var dropped := 0; static var took := 0; static var bright := 0 ## 검사용: 못 적은 칸, 걸린 시간, 가게 불빛이 닿는 칸

static func _put(k: String, v: Variant) -> void: ## 바뀐 것만 넣는다
	if _was.get(k) == v: return
	_was[k] = v; RenderingServer.global_shader_parameter_set(k, v)
static func rgb(c: Color, e: float) -> Vector3: var l := c.srgb_to_linear(); return Vector3(l.r, l.g, l.b) * e

static func boot() -> void:
	_data.resize(W * 12); _data.fill(0); _cell.resize(G * G * 12); _cell.fill(0); var g := PackedByteArray(); g.resize(GN * GN * 16)
	_dt = ImageTexture.create_from_image(Image.create_from_data(W, 3, false, Image.FORMAT_RGBAF, _data.to_byte_array())); _ct = ImageTexture.create_from_image(Image.create_from_data(G, G * 3, false, Image.FORMAT_RGBA8, _cell)); _gt = ImageTexture.create_from_image(Image.create_from_data(GN, GN * 2, false, Image.FORMAT_RGBAH, g))
	_was.clear(); _put("lamp_data", _dt); _put("lamp_cell", _ct); _put("lamp_glow", _gt); o = Vector2(1e9, 1e9); _ver = -1; _n = 0; _props = []; _screens = []; _night = -1.0
	var im: Image = (load("res://assets/tex/sign.png") as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	_hues.clear(); var cw := im.get_width() / 4; var ch := im.get_height() / 16
	for q in 28: # 전광판 그림마다 거리에 번질 색
		var c := im.get_pixel(q % 4 * cw + int(cw * .012) + 1, q / 4 * ch + ch / 2); _hues.append(c)

static func close() -> void:
	if _job >= 0: rest(_job); _job = -1
## 일꾼의 일이 끝나기를 메인에서 기다린다. 그냥 기다리면 일꾼은 메인이 그림 명령을 받아 주기를, 메인은 일꾼이 끝나기를 기다려 영영 멈춘다
static func rest(id: int) -> void:
	while not WorkerThreadPool.is_task_completed(id): RenderingServer.force_sync(); OS.delay_msec(2)
	WorkerThreadPool.wait_for_task_completion(id)

static func head(on: bool, p := Vector3.ZERO, d := Vector3.ZERO, e := 0.0, reach := 38.0) -> void: _put("head_d", Vector4(d.x, d.y, d.z, e) if on else Vector4.ZERO); _put("head_p", Vector4(p.x, p.y, p.z, 1.0 / reach) if on else Vector4(0, -9999, 0, 1)); _head = on
static var key := {} ## 대화 장면에서 얼굴을 비추는 빛 {p 자리, c 색, e 세기}
static func fire(p: Vector3) -> void: flash = Vector4(p.x, p.y, p.z, 0); flash_e = 3.0

static func light(a: PackedFloat32Array, id: int, p: Vector3, far: float, c: Vector3, low := -9999.0, d := Vector3.ZERO, cone := -2.0) -> void:
	var k := id * 4; a[k] = p.x; a[k + 1] = p.y; a[k + 2] = p.z; a[k + 3] = 1.0 / far; k += W * 4; a[k] = c.x; a[k + 1] = c.y; a[k + 2] = c.z; a[k + 3] = low; k += W * 4; a[k] = d.x; a[k + 1] = d.y; a[k + 2] = d.z; a[k + 3] = cone

## 불빛이 닿는 칸마다 번호를 적는다. 한 칸에 넷까지, 넘치면 먼 것을 뺀다
static func mark(cell: PackedByteArray, near: PackedFloat32Array, at: Vector2, id: int, x: float, z: float, r: float, half: int) -> int:
	var lost := 0; var lx := (x - at.x) / C; var lz := (z - at.y) / C; var rr := r / C
	for b in range(maxi(0, floori(lz - rr)), mini(G - 1, floori(lz + rr)) + 1):
		for a in range(maxi(0, floori(lx - rr)), mini(G - 1, floori(lx + rr)) + 1):
			var dx := lx - clampf(lx, a, a + 1); var dz := lz - clampf(lz, b, b + 1); if dx * dx + dz * dz > rr * rr: continue
			dx = lx - a - .5; dz = lz - b - .5; var d := dx * dx + dz * dz; var k := (b * G + a) * 4; var j := 3
			if cell[half + k + 3] != 0:
				lost += 1
				if near[k + 3] <= d: continue
			while j > 0 and (cell[half + k + j - 1] == 0 or near[k + j - 1] > d): cell[half + k + j] = cell[half + k + j - 1]; near[k + j] = near[k + j - 1]; j -= 1
			cell[half + k + j] = id; near[k + j] = d
	return lost

static func _bake(at: Vector2, ls: PackedVector3Array, yaws: PackedFloat32Array, scr: Array, segs: Array) -> void:
	var t0 := Time.get_ticks_msec(); var cell := PackedByteArray(); cell.resize(G * G * 4); var near := PackedFloat32Array(); near.resize(G * G * 4); var lost := 0
	for i in ls.size(): lost += mark(cell, near, at, 1 + i, ls[i].x + sin(yaws[i]) * 1.6, ls[i].z + cos(yaws[i]) * 1.6, LAMP * .92, 0)
	for i in scr.size(): var e: Array = scr[i]; var c: Vector3 = (e[0] as Vector3) + (e[1] as Vector3) * float(e[2]) * .45; lost += mark(cell, near, at, 1 + ls.size() + i, c.x, c.z, float(e[2]) * .62, 0)
	var f := PackedFloat32Array(); f.resize(GN * GN * 8); var half := GN * GN * 4
	for z in range(0, GN, 4): for x in range(0, GN, 4): # 땅 높이는 8m마다 재고 사이를 채운다
		var h0 := World.land(at.x + x * 2, at.y + z * 2); var h1_ := World.land(at.x + x * 2 + 8, at.y + z * 2); var h2 := World.land(at.x + x * 2, at.y + z * 2 + 8); var h3 := World.land(at.x + x * 2 + 8, at.y + z * 2 + 8)
		for b in 4: for a in 4: f[((z + b) * GN + x + a) * 4 + 3] = lerpf(lerpf(h0, h1_, a * .25 + .125), lerpf(h2, h3, a * .25 + .125), b * .25 + .125)
	for s in segs: # [한쪽 끝, 다른 끝, 바깥쪽, 색]
		var a: Vector2 = (s[0] as Vector2) - at; var b: Vector2 = (s[1] as Vector2) - at; var n: Vector2 = s[2]; var col: Vector3 = s[3]; var L := a.distance_to(b); if L < .1: continue
		var t := (b - a) / L; var r := Rect2(a, Vector2.ZERO).expand(b).expand(a + n * 10).expand(b + n * 10).grow(3)
		for y in range(maxi(0, int(r.position.y / 2)), mini(GN - 1, int(r.end.y / 2)) + 1):
			for x in range(maxi(0, int(r.position.x / 2)), mini(GN - 1, int(r.end.x / 2)) + 1):
				var q := Vector2(x * 2 + 1, y * 2 + 1) - a; var dn := q.dot(n); if dn < -2.2 or dn > 10: continue
				var u := q.dot(t); var off := maxf(maxf(-u, u - L), 0); if off > 4: continue
				dn = maxf(dn, 0); var e := (1 - dn / 10); e = e * e / (1 + dn * dn * .10) * (1 - off / 4); var k := (y * GN + x) * 4
				f[k] += col.x * e; f[k + 1] += col.y * e; f[k + 2] += col.z * e; f[half + k] -= n.x * e; f[half + k + 1] -= n.y * e
	var br := 0; for q in range(0, half, 4): br += int(f[q] > .1)
	var im := Image.create_from_data(GN, GN * 2, false, Image.FORMAT_RGBAF, f.to_byte_array()); im.convert(Image.FORMAT_RGBAH)
	_out = {at = at, cell = cell, glow = im, lost = lost, bright = br, ms = Time.get_ticks_msec() - t0}

static func _plan(p: Vector2, ver: int, props: Array, scr: Array, segs: Array) -> void:
	var at := Vector2(floorf(p.x / 32) * 32 + 16 - G * C / 2, floorf(p.y / 32) * 32 + 16 - G * C / 2); if at == o and ver == _ver: return
	var box := Rect2(at, Vector2(G, G) * C).grow(12); var mine := props.filter(func(q): return box.has_point(Vector2(q.pos.x, q.pos.z))); mine.sort_custom(func(a, b): return Vector2(a.pos.x, a.pos.z).distance_squared_to(p) < Vector2(b.pos.x, b.pos.z).distance_squared_to(p)); mine = mine.slice(0, 135)
	var sc := scr.filter(func(q): return box.has_point(Vector2(q[0].x, q[0].z))).slice(0, 24); var sg := segs.filter(func(q): return box.has_point(q[0]))
	var ls := PackedVector3Array(); var ys := PackedFloat32Array(); for q in mine: ls.append(q.pos); ys.append(q.yaw)
	_out = {}; _next = {ver = ver, props = mine, scr = sc}; _job = WorkerThreadPool.add_task(_bake.bind(at, ls, ys, sc, sg), City.rush)
static var _next := {}

## who = [자리, 키, (방향 sin, cos, 반폭), 그림자가 닿는 거리, 반길이]. dyn = [자리, 닿는 거리, 색, 가장 낮은 높이, 방향, 퍼지는 각의 cos, 칸 가운데, 칸 반지름]
static func tick(dt: float, night: float, eye: Vector3, look: Vector3, outside: bool, dyn: Array, wet: float, who := []) -> void:
	flash_e = maxf(0, flash_e - dt * 45); var on := outside and night > .02
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		WorkerThreadPool.wait_for_task_completion(_job); _job = -1; o = _out.at; dropped = _out.lost; took = _out.ms; bright = _out.bright; _gt.update(_out.glow); _ver = _next.ver; _props = _next.props; _screens = _next.scr; _t = 0
		var c: PackedByteArray = _out.cell; c.append_array(_cell.slice(G * G * 4)); _cell = c; _night = -1; _out = {}; _n = 1 + _props.size() + _screens.size()
	if _job < 0 and (on or night > .02): _plan(Vector2(eye.x, eye.z), City.ver, City.lamp_props, City.screens, City.fronts)
	_put("lamp_c4", rgb(Color("#ffd28a"), flash_e))
	if key: _put("lamp_c4", rgb(key.c, key.e)); _put("lamp_p4", Vector4(key.p.x, key.p.y, key.p.z, 1.0 / 4.5))
	else: _put("lamp_p4", Vector4(flash.x, flash.y, flash.z, 1.0 / 7.0) if flash_e > 0 else Vector4(0, -9999, 0, 1))
	var lit := on or not dyn.is_empty() and outside or _head or flash_e > 0 or not key.is_empty(); if not lit: _put("lamp_o", Vector4(o.x, o.y, 0, 0)); return
	var i := DYN; for e in dyn:
		if i >= STREAK: break
		light(_data, i, e[0], e[1], e[2], e[3], e[4], e[5]); i += 1
	for q in mini(who.size(), 60): var e: Array = who[q]; light(_data, WHO + q, e[0], 1.0 / e[1], e[2]); _data[(W + WHO + q) * 4 + 3] = e[4]
	_t -= dt
	if _t <= 0: # 칸은 0.05초마다. 그 사이에 움직일 만큼 넉넉히 적는다
		_t = .05; var near := PackedFloat32Array(); near.resize(G * G * 4); var half := G * G * 4; _cell.resize(half); _cell.resize(half * 3); i = DYN
		for q in range(half, half * 3): if _cell[q]: _cell[q] = 0
		for e in dyn: if i < STREAK: mark(_cell, near, o, i, e[6].x, e[6].z, e[7] + 1.5, half); i += 1
		near.fill(0); for q in mini(who.size(), 60): mark(_cell, near, o, q + 1, who[q][0].x, who[q][0].z, who[q][3], half * 2)
		_ct.update(Image.create_from_data(G, G * 3, false, Image.FORMAT_RGBA8, _cell))
		var lc := rgb(Color("#ffcb86"), 15.0 * night) if on else Vector3.ZERO
		for q in _props.size(): var p = _props[q]; light(_data, 1 + q, p.pos + Vector3(sin(p.yaw) * 1.6, HIGH, cos(p.yaw) * 1.6), LAMP, Vector3.ZERO if p.tilt else lc, p.pos.y - 1.5, Vector3.DOWN, .06)
	for q in _screens.size(): var e: Array = _screens[q]; light(_data, 1 + _props.size() + q, e[0], e[2], screen(e[3]) * (night if on else 0.0) * e[4], -9999, e[1], -.05)
	var m := 0
	if wet > .05: # 젖은 길에 길게 비칠 불빛: 보이는 쪽의 가까운 것
		var l := []
		if on: for q in _props: var p: Vector3 = q.pos + Vector3(sin(q.yaw) * 1.6, HIGH, cos(q.yaw) * 1.6); var d := eye.distance_to(p); if d < 80 and not q.tilt and (p - eye).dot(look) > -4: l.append([d, p, Vector3(1.0, .60, .24) * 2.2 * night * smoothstep(80, 55, d), 260.0])
		for e in dyn: var d := eye.distance_to(e[0]); if d < 80 and (e[0] - eye).dot(look) > -4: l.append([d * .6, e[0], e[2] * (.35 if e[5] < -1 else .5 * smoothstep(-.1, .3, e[4].dot((eye - e[0]).normalized()))) * smoothstep(80, 55, d), 420.0])
		l.sort_custom(func(a, b): return a[0] < b[0]); m = mini(l.size(), 12); for q in m: light(_data, STREAK + q, l[q][1], 1.0 / l[q][3], l[q][2])
	_dt.update(Image.create_from_data(W, 3, false, Image.FORMAT_RGBAF, _data.to_byte_array())); _put("lamp_o", Vector4(o.x, o.y, maxf(night if on else 0.0, .005), m))

## 전광판이 지금 보여 주는 그림의 색 (screen.gdshader와 같은 셈)
static var clock := 0.0
static func h1(n: float) -> float: return fposmod(n * .6180339, 1.0)
static func screen(seed: float) -> Vector3:
	var t := clock / 5.0 + seed * .37; var k := floorf(t); var f := t - k; var bg := _hues[int(h1(k + seed) * 28) % 28].srgb_to_linear(); var a := TAU * h1(k * 3.0 + seed * 1.7)
	var hue := Vector3(.5 + .5 * cos(a), .5 + .5 * cos(a + TAU * .33), .5 + .5 * cos(a + TAU * .67)); var dark := 1 - smoothstep(.05, .3, (bg.r + bg.g + bg.b) / 3); return Vector3(bg.r, bg.g, bg.b).lerp(hue * .7, dark) * (.55 + .45 * smoothstep(0, .06, minf(f, 1 - f)))
