class_name Animals
extends Node3D
## 짐승: 목장의 소와 말, 숲의 사슴, 마른 들의 들말, 농가의 개와 산책 나온 개. 그물은 tools/animals, 움직임은 animal.gdshader

const KIND := ["cow", "horse", "deer", "stag", "dog", "bear", "boar", "wolf", "rabbit"]
const COW := 0; const HORSE := 1; const DEER := 2; const STAG := 3; const DOG := 4; const BEAR := 5; const BOAR := 6; const WOLF := 7; const RABBIT := 8
## 다리 길이, 몸길이, 몸 두께의 반, 걷기, 달리기(m/s), 체력, 고개 숙임(목, 머리)
const SPEC := [[1.0, 1.5, .36, .9, 6.0, 260.0, 1.02, -.25, 1.0], [1.18, 1.6, .28, 1.3, 11.0, 220.0, 1.62, -.5, 1.28], [.74, .95, .17, 1.0, 11.5, 55.0, 1.72, -.45, .78], [.74, .95, .18, 1.0, 11.5, 80.0, 1.72, -.45, .78], [.43, .62, .10, 1.2, 6.5, 60.0, 1.05, -.3, .46],
	[.72, 1.5, .32, 1.1, 9.0, 420.0, .7, -.2, .98], [.55, 1.05, .2, 1.1, 8.6, 170.0, .35, -.15, .82], [.62, .9, .15, 1.4, 9.4, 75.0, .8, -.3, .66], [.10, .22, .06, .7, 8.5, 12.0, .3, -.1, .25]]
const COATS := [["#62402f", "#523327", "#241d1a", "#6f4e3b"], ["#5a3a27", "#6e4429", "#40291d", "#86694a", "#98918a", "#2a221e"], ["#74593f", "#6a5039"], ["#715c47", "#67523e"], ["#ad8b5e", "#2a2320", "#60432e", "#a88a66", "#1c1a1a"], ["#33231a", "#241a15", "#4a3222"], ["#3d332a", "#2e2824", "#4b3d30"], ["#6f665b", "#625c55", "#7a6b57"], ["#8a7358", "#7c6a54", "#978468"]]
const REACH := 240.0
class Beast:
	var k := 0; var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var sp := 0.0; var amp := 0.0; var ph := 0.0; var graze := 0.0; var hp := 1.0; var size := 1.0; var pat := 0.0; var col := Color.WHITE; var tilt := 0.0; var fall := 0.0; var dead := false; var side := 1.0
	var st := "graze"; var t := 0.0; var tx := 0.0; var tz := 0.0; var fx := 0.0; var fz := 0.0; var herd: Dictionary; var own = null; var pal := 0.0; var gone := false; var d := 0.0; var bark := 0.0; var skip := 0; var acc := 0.0; var down := 0.0
	var wary := 0.0; var why := "모습"; var mode := ""; var tries := 0; var shots := 0; var stars := 3; var zone := ""; var by := false; var hurt := 0.0; var lame := 1.0; var acc2 := 0.0; var leg := -1 ## 사냥(hunt.gd): 눈치, 덤비는 모습, 맞은 수와 가죽 별, 피 흘리는 정도, 절뚝임, 전설의 짐승 번호
var game; var list: Array[Beast] = []; var herds := {}; var _mm := []; var _mi := []; var _t := 0.0; var _n := 0; var _rest := {}; var _cord := ImmediateMesh.new(); var _cm: StandardMaterial3D; var pets := 0; var piv := [] ## 짐승마다 관절 자리

func setup(g) -> void:
	game = g; var sh: Shader = load("res://scripts/animal.gdshader")
	for k in KIND.size():
		var m := ShaderMaterial.new(); m.shader = sh; var ms := []; for L in 3: ms.append(load("res://assets/animals/%s%d.res" % [KIND[k], L]))
		var v: PackedFloat32Array = ms[0].get_meta("piv"); var pv := PackedVector2Array(); for i in 9: pv.append(Vector2(v[i * 2], v[i * 2 + 1]))
		piv.append(pv)
		m.set_shader_parameter("piv", pv); m.set_shader_parameter("tall", SPEC[k][8]); m.set_shader_parameter("down_n", SPEC[k][6]); m.set_shader_parameter("down_h", SPEC[k][7]); m.set_shader_parameter("kind", float([0, 1, 2, 2, 3, 4, 5, 6, 7][k])); _mm.append([]); _mi.append([])
		for L in 3:
			var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.use_colors = true; q.use_custom_data = true; q.mesh = ms[L]; q.instance_count = 32; q.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new(); mi.multimesh = q; mi.material_override = m; mi.custom_aabb = Geo.ALL; mi.visible = false; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if L < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _mm[k].append(q); _mi[k].append(mi)
	_cm = Geo.mat({albedo_color = Color("#7a2f2a")}); var l := MeshInstance3D.new(); l.mesh = _cord; l.material_override = _cm; add_child(l)

func make(k: int, x: float, z: float, r: RandomNumberGenerator) -> Beast:
	var b := Beast.new(); b.k = k; b.x = x; b.z = z; b.y = City.ground(x, z); b.yaw = r.randf() * TAU; b.hp = SPEC[k][5]; b.size = r.randf_range(.92, 1.07) * (.86 if k == DEER and r.randf() < .3 else 1.0); b.ph = r.randf(); b.t = r.randf_range(0, 6); b.side = 1.0 if r.randf() < .5 else -1.0; b.tx = x; b.tz = z; b.graze = 1.0 if k != DOG and k != WOLF else 0.0
	b.pat = (r.randi() % 3 if k in [COW, HORSE, DOG] else int(k == DEER and b.size < .88)) + r.randf() * .98; var c := Color(COATS[k][r.randi() % COATS[k].size()])
	if k == DOG and int(b.pat) == 2: c = Color("#1d1a19")
	c = c.srgb_to_linear() * r.randf_range(.85, 1.15); b.col = Color(c.r, c.g, c.b, .4); b.skip = list.size(); list.append(b); return b

# ---------- 무리 ----------
func _scan() -> void:
	var me := Vector2(game.px, game.pz); if game.me.inside: return
	for id in herds.keys():
		var h: Dictionary = herds[id]; var near := false
		for b in h.l: if not b.gone and Vector2(b.x, b.z).distance_squared_to(me) < REACH * REACH * 1.45: near = true; break
		if near: continue
		for b in h.l: b.gone = true
		herds.erase(id)
	var ck := World.chunk_of(me.x, me.y); var n := ceili(REACH / World.CH)
	for a in range(-n, n + 1):
		for e in range(-n, n + 1):
			for s in World.side.get(ck + Vector2i(a, e), []): if s[2] in ["pasture", "farm"] and not herds.has(s[0]) and s[0].distance_squared_to(me) < REACH * REACH: _pen(s)
	if list.size() > 46: return
	var c := Vector2i((me / 260.0).floor())
	for a in range(-1, 2): for e in range(-1, 2): _roam(c + Vector2i(a, e), me)
func _pen(s: Array) -> void: # 목장과 농가
	var r := RandomNumberGenerator.new(); r.seed = hash(s[0]); var h := {c = s[0], a = s[1], w = 15.0, d = 14.0, l = [], pen = true}; herds[s[0]] = h
	if s[2] == "farm": var v := _w(h, 0, 9); var g := make(DOG, v.x, v.y, r); g.herd = h; h.w = 15.0; h.d = 13.0; g.st = "rest"; h.l.append(g); return
	var k := HORSE if r.randf() < .4 else COW; var kind := r.randi() % 3
	for q in (r.randi_range(3, 4) if k == HORSE else r.randi_range(5, 7)):
		for _try in 6:
			var v := _w(h, r.randf_range(-14, 14), r.randf_range(-12, 13)); if City.hits(v.x, v.y, 1.0, City.ground(v.x, v.y) + .8).size() or h.l.any(func(o): return Vector2(o.x, o.z).distance_to(v) < 2.6): continue
			var b := make(k, v.x, v.y, r); if k == COW: b.pat = kind + fmod(b.pat, 1.0); if kind == 2: b.col = Color(.018, .015, .014, .4)
			b.herd = h; h.l.append(b); break
func _w(h: Dictionary, x: float, z: float) -> Vector2: return h.c + Vector2(x * cos(h.a) + z * sin(h.a), z * cos(h.a) - x * sin(h.a))
func _in(h: Dictionary, x: float, z: float) -> bool: var v: Vector2 = Vector2(x, z) - h.c; return absf(v.x * cos(h.a) - v.y * sin(h.a)) < h.w + .1 and absf(v.x * sin(h.a) + v.y * cos(h.a)) < h.d + .1
static func wild_at(c: Vector2i) -> Array: # 이 칸에 사는 무리 [짐승, 자리, 마리]
	var r := RandomNumberGenerator.new(); r.seed = hash(c) + 77; if r.randf() < .42: return []
	var v := (Vector2(c) + Vector2(r.randf_range(.2, .8), r.randf_range(.2, .8))) * 260.0; if not World.out(v.x, v.y) or absf(v.x) > 5600 or absf(v.y) > 5600: return []
	var y := World.land(v.x, v.y); if y < 3 or y > 260 or World.sdf(v.x, v.y) < 16 or World.district(v.x, v.y) != "wild" or absf(World.land(v.x + 8, v.y) - y) > 3.4 or absf(World.land(v.x, v.y + 8) - y) > 3.4: return []
	if World.wild(v.x, v.y, 0) > 90: return [HORSE, v, r.randi_range(3, 6), r] if r.randf() < .5 else []
	var n := r.randi_range(3, 5); var u := r.randf() # 숲: 사슴이 가장 많고 토끼, 멧돼지, 늑대, 곰이 드물게 산다
	return [DEER, v, n, r] if u < .52 else [RABBIT, v, r.randi_range(2, 3), r] if u < .70 else [BOAR, v, r.randi_range(1, 3), r] if u < .82 else [WOLF, v, r.randi_range(3, 4), r] if u < .92 else [BEAR, v, 1, r]
func _roam(c: Vector2i, me: Vector2) -> void:
	if herds.has(c) or _rest.get(c, -1.0) > game.clock: return
	var w := wild_at(c); if w.is_empty(): return
	var lg: int = game.hunt.leg_of(c); if lg >= 0 and not game.hunt.leg_ready(lg) or lg < 0 and w[0] == WOLF and not game.hunt._bold(): return # 늑대는 밤에만 돌아다닌다
	var v: Vector2 = w[1]; var l := v.distance_to(me); if l > REACH * .9 or l < (75 if game.on_screen(v.x, v.y) else 45): return
	var h := {c = v, a = 0.0, w = 26.0, d = 26.0, l = [], pen = false}; herds[c] = h; var r: RandomNumberGenerator = w[3]; _rest[c] = game.clock + 3.0; if lg >= 0: game.hunt.leg_make(lg, h, r); return
	for q in w[2]:
		var u := v + Vector2.from_angle(r.randf() * TAU) * r.randf_range(2, 13); if World.land(u.x, u.y) < 1.5 or City.hits(u.x, u.y, 1.0, World.land(u.x, u.y) + .8).size(): continue
		var b := make(STAG if w[0] == DEER and q == 0 and r.randf() < .75 else w[0], u.x, u.y, r); b.herd = h; h.l.append(b)

# ---------- 놀람 ----------
## 이 자리에서 난 큰 소리나 위험
func spook(x: float, z: float, r: float, all := true) -> void:
	for b in list:
		if b.dead or b.own != null or b.st == "hunt" or b.st in ["ridden", "heel", "wait"] and (b.st == "ridden" or r < 60) or Vector2(b.x - x, b.z - z).length() > r or b.st == "run" and b.t > 2: continue
		_run(b, x, z)
		if all and b.herd.size(): for o in b.herd.l: if not o.dead and o.st not in ["run", "hunt"]: _run(o, x, z)
func _run(b: Beast, x: float, z: float) -> void: b.st = "run"; b.fx = x; b.fz = z; b.t = randf_range(3.5, 6.5) if b.k != DOG else 3.0; b.acc = randf() * .3
func hit(b: Beast, dmg: float, x: float, z: float) -> void:
	if b.dead: return
	b.hp -= dmg; if b.st == "hunt" and b.hp > 0: return
	spook(x, z, 70); if b == game.saddle.on and dmg > 60 and b.hp > 0: game.saddle.drop(4.0)
	if b.hp > 0: return
	if b.k == DOG: b.hp = SPEC[DOG][5]; b.down = 3.0; Sfx.at("dog", Vector3(b.x, b.y + .4, b.z), .7, 1.5, 8); return # 개는 넘어졌다가 일어나 달아난다
	b.dead = true; b.st = "dead"; b.sp = 0; Sfx.at("fall", Vector3(b.x, b.y + .5, b.z), 1, .75)

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	_t -= dt; if _t <= 0: _t = .6; _scan(); _walkers()
	if list.is_empty(): return
	var me := Vector2(game.px, game.pz); var any := false; _n += 1
	for b in list:
		if b.gone: any = true; continue
		b.d = Vector2(b.x, b.z).distance_to(me); if b.d > 330 and b.herd.is_empty() and b.own == null: b.gone = true; any = true; continue
		var ev := 1 if b.d < 60 else 3 if b.d < 130 else 6
		if (_n + b.skip) % ev == 0: _step(b, dt * ev, me)
	if any: list = list.filter(func(b): return not b.gone)
func _step(b: Beast, dt: float, me: Vector2) -> void:
	var S: Array = SPEC[b.k]; var want := 0.0; var head := 0.0; b.t -= dt; b.pal = maxf(0, b.pal - dt); b.bark -= dt
	if b.dead: b.fall = minf(1, b.fall + dt * 2.4); b.amp = move_toward(b.amp, 0, dt * 2); b.graze = move_toward(b.graze, 0, dt * 3); return
	if b.down > 0: b.down -= dt; b.fall = minf(1, b.fall + dt * 4) if b.down > .5 else maxf(0, b.fall - dt * 2.5); b.amp = 0; _up(b)
	elif b.own != null: want = _leash(b, dt)
	elif b.st == "ridden": pass # saddle.gd가 몬다
	else:
		_sense(b, dt, me); var to := Vector2(b.tx - b.x, b.tz - b.z); var l := to.length()
		match b.st:
			"graze":
				head = 1.0; if b.t <= 0: _wander(b)
			"look":
				if b.d > 1: b.yaw = lerp_angle(b.yaw, atan2(me.x - b.x, me.y - b.z), minf(1, dt * (.5 if b.k < DEER or b.k > DOG else 2.0)))
				if b.t <= 0: _wander(b)
			"walk":
				if l < .7 or b.t <= 0: b.st = "graze" if b.k != DOG else "rest"; b.t = randf_range(5, 16)
				else: want = S[3]; b.yaw = rotate_toward(b.yaw, atan2(to.x, to.y), dt * 1.4); if absf(angle_difference(b.yaw, atan2(to.x, to.y))) > .9: want *= .4
			"rest": if b.t <= 0: _wander(b)
			"run":
				var a := Vector2(b.x - b.fx, b.z - b.fz).normalized(); if a == Vector2.ZERO: a = Vector2.RIGHT
				b.acc -= dt; if b.acc <= 0: want = S[4] * minf(b.size, 1.1) * b.lame * (.55 if b.herd.get("pen", false) else 1.0)
				var ya := atan2(a.x, a.y) + sin(b.pat * 9) * .25
				if b.herd.get("pen", false) and not _in(b.herd, b.x + a.x * 4, b.z + a.y * 4): var c: Vector2 = b.herd.c - Vector2(b.x, b.z); ya = atan2(c.x, c.y) + .9 * b.side
				b.yaw = rotate_toward(b.yaw, ya, dt * 4.5)
				if b.t <= 0:
					b.st = "look"; b.t = randf_range(2, 5)
					if not b.herd.is_empty() and not b.herd.pen: b.herd.c = Vector2(b.x, b.z)
			"hunt": want = game.hunt.mind(b, dt, me)
			"wait": if b.d > 5 and b.d < 40 and absf(game.me.speed) < .2 and randf() < dt * .05: b.st = "look"; b.t = 4.0; b.pal = 1e6 # 주인을 기다린다
			"heel": # 불러서 달려오는 내 말
				var v := me - Vector2(b.x, b.z); l = v.length(); b.yaw = rotate_toward(b.yaw, atan2(v.x, v.y), dt * 3.5); want = 0.0 if l < 2.4 else clampf((l - 1.5) * 1.1, 1.2, S[4]); if l < 2.4 or b.t <= 0: b.st = "wait"; b.t = 9e9
			"come": # 반가워하며 다가오는 개
				var v := me - Vector2(b.x, b.z); l = v.length(); b.yaw = lerp_angle(b.yaw, atan2(v.x, v.y), minf(1, dt * 6)); want = 0.0 if l < 1.5 else minf(S[4], (l - 1.2) * 1.6); if b.t <= 0: _wander(b)
	if b.own == null and b.st != "ridden":
		b.sp = move_toward(b.sp, want, dt * (11 if b.st in ["run", "hunt"] else 4)); if b.sp > .02: _go(b, dt)
	var run := smoothstep(S[3] * 1.6, S[4] * .75, b.sp); var amp := 0.0 if b.sp < .05 else lerpf(.24 + .10 * minf(1, b.sp / S[3]), .72, run)
	var fly: bool = b.st == "ridden" and game.saddle.air; if fly: amp = .62
	b.amp = move_toward(b.amp, amp, dt * 2.2); if not fly: b.ph = fmod(b.ph + b.sp * dt / maxf(.3, 2.0 * S[0] * b.size * maxf(b.amp, .2) / lerpf(.62, .30, run)), 1.0); b.graze = move_toward(b.graze, head if b.sp < .1 else 0.0, dt * .8)
	if fly: b.tilt = lerpf(b.tilt, clampf(game.saddle.vy * .055, -.38, .38), minf(1, dt * 7))
	elif b.d < 130: # 땅을 딛는다
		var L: float = S[1] * .5; var f := Vector2(sin(b.yaw), cos(b.yaw)) * L; var y0 := City.ground(b.x + f.x, b.z + f.y, b.y + .3); var y1 := City.ground(b.x - f.x, b.z - f.y, b.y + .3); b.y = lerpf(b.y, (y0 + y1) / 2, minf(1, dt * 14)); b.tilt = lerpf(b.tilt, atan2(y0 - y1, L * 2), minf(1, dt * 8))
	else: b.y = City.ground(b.x, b.z, b.y + .3)
	if (b.sp > .02 or b.d < 4) and b.st != "ridden": _keep(b)
	_bump(b, me)
func _up(b: Beast) -> void: if b.down <= 0: b.fall = 0; _run(b, game.px, game.pz)
func _sense(b: Beast, dt: float, me: Vector2) -> void: # 플레이어를 알아챈다
	if game.me.inside: return
	if b.st == "run": b.wary = .7; return
	var v: float = absf(game.car.speed()) if game.car else game.saddle.on.sp * .5 if game.saddle.on else game.me.speed
	if b.st in ["ridden", "heel", "wait"]: return
	match b.k:
		DEER, STAG, BEAR, BOAR, WOLF, RABBIT: if b.d < 95: game.hunt.sense(b, dt, me)
		COW, HORSE:
			if b.d < (13.0 if v > 5 and b.pal <= 0 else 0.0) or b.k == HORSE and b.pal <= 0 and not b.herd.get("pen", false) and b.d < (45.0 if game.car and v > 6 else 16.0 if v > 2.3 else 0.0): _run(b, me.x, me.y); b.t *= .7
			elif b.d < 5.5 and b.st not in ["look", "run"]: b.st = "look"; b.t = randf_range(3, 6)
			if b.k == COW and b.d < 70 and b.bark <= 0: if b.bark > -90 and b.bark < 0 and randf() < .5: Sfx.at("cow", Vector3(b.x, b.y + 1.3, b.z), .6, randf_range(.9, 1.08), 9)
			if b.bark <= 0: b.bark = randf_range(25, 80)
		DOG:
			if b.d < 26 and not game.car and game.stars == 0 and b.st not in ["come", "run"]: b.st = "come"; b.t = randf_range(9, 16) if b.pal <= 0 else b.pal
			if b.d < 32 and b.bark <= 0: b.bark = randf_range(3, 9) if b.pal <= 0 else 25.0; Sfx.at("dog", Vector3(b.x, b.y + .5, b.z), .6, randf_range(.92, 1.1), 9)
func _wander(b: Beast) -> void:
	b.st = "graze" if b.k not in [DOG, WOLF] else "rest"; b.t = randf_range(4, 14); if b.herd.is_empty() or randf() < .3: return
	for _q in 5:
		var h := b.herd; var v: Vector2 = _w(h, randf_range(-h.w, h.w), randf_range(-h.d, h.d)) if h.pen else Vector2(b.x, b.z) + Vector2.from_angle(randf() * TAU) * randf_range(3, 9); if not h.pen and v.distance_to(h.c) > 26 or World.land(v.x, v.y) < 1.5: continue
		if City.hits(v.x, v.y, .9, b.y + .8).size(): continue
		b.tx = v.x; b.tz = v.y; b.st = "walk"; b.t = 14.0; return
func _go(b: Beast, dt: float) -> void:
	var f := Vector2(sin(b.yaw), cos(b.yaw)); var n := Vector2(b.x, b.z) + f * b.sp * dt; var p := n + f * float(SPEC[b.k][1]) * .5
	if b.d < 150 and (City.hits(p.x, p.y, SPEC[b.k][2] + .1, b.y + .7).size() or World.land(p.x, p.y) < .6 or b.herd.get("pen", false) and b.st != "come" and not _in(b.herd, p.x, p.y) and _in(b.herd, b.x, b.z)): # 막히면 돌아선다
		b.yaw += b.side * dt * 4.0; b.sp *= .8
		if b.st == "walk": b.st = "graze" if b.k != DOG else "rest"; b.t = randf_range(2, 6)
		return
	b.x = n.x; b.z = n.y
	for o in b.herd.get("l", []): # 서로 겹치지 않기
		if o == b or o.dead: continue
		var v := Vector2(b.x - o.x, b.z - o.z); var l := v.length(); var r: float = SPEC[b.k][1] * .75; if l < r and l > .01: b.x += v.x / l * (r - l) * .2; b.z += v.y / l * (r - l) * .2
## 벽과 울타리 밖으로 밀어낸다
func _keep(b: Beast) -> void:
	if b.d > 150: return
	var h := b.herd
	if h.get("pen", false) and b.st != "come" and b.k != DOG:
		var v: Vector2 = Vector2(b.x, b.z) - h.c; var u := Vector2(v.x * cos(h.a) - v.y * sin(h.a), v.x * sin(h.a) + v.y * cos(h.a)); var w := Vector2(clampf(u.x, -h.w, h.w), clampf(u.y, -h.d, h.d)); if w != u: v = _w(h, w.x, w.y); b.x = v.x; b.z = v.y
	for q in City.hits(b.x, b.z, SPEC[b.k][2] * b.size + .05, b.y + .7): b.x += q[0] * q[2]; b.z += q[1] * q[2]
func _bump(b: Beast, me: Vector2) -> void:
	var S: Array = SPEC[b.k]; var f := Vector2(sin(b.yaw), cos(b.yaw)); var L: float = S[1] * b.size * .62; var W: float = S[2] * b.size
	if b.d < 3 and b != game.saddle.on and not game.car and not game.me.inside and not b.dead and absf(game.me.y - b.y) < 1.5: # 사람은 짐승을 돌아간다
		var v := me - Vector2(b.x, b.z); var a := clampf(v.dot(f), -L, L); var q := v - f * a; var l := q.length(); var r := W + .28
		if l < r and l > .001:
			if b.k == DOG: b.x -= q.x / l * (r - l); b.z -= q.y / l * (r - l)
			else: game.me.x += q.x / l * (r - l); game.me.z += q.y / l * (r - l)
	if b.d > 160: return
	for c: Cars.Car in game.cars.list:
		var dx := b.x - c.x; var dz := b.z - c.z; if absf(dx) > 5 or absf(dz) > 5 or absf(b.y - c.y) > 2: continue
		var cf: Vector2 = c.fwd(); var a := dx * cf.x + dz * cf.y; var s := -dx * cf.y + dz * cf.x; var e := absf(cf.dot(f)) * L * .7; if absf(a) > c.spec.L / 2 + W + .15 + e or absf(s) > c.spec.W / 2 + W + .1: continue
		var v := Vector2(c.vx, c.vz).length(); if b.dead or b.fall > 0 or v < 2.5: continue
		var heavy: float = [1.0, 1.0, .4, .4, .1, 1.2, .5, .25, .02][b.k]; if b.own != null: b.own = null
		if v > 5: hit(b, v * 16, c.x, c.z)
		elif b.st != "ridden": _run(b, c.x, c.z)
		if b.dead and b.k > DOG or b.dead and b.k in [DEER, STAG]: b.stars = 1
		if b.st in ["come", "ridden"]: continue
		b.x += cf.x * .5; b.z += cf.y * .5; c.vx *= 1 - .6 * heavy; c.vz *= 1 - .6 * heavy; if v > 5: game.cars.hurt(c, v * 1.6 * heavy); Sfx.at("bump", Vector3(b.x, b.y + .6, b.z), .9, .8)
		if c == game.car and v > 9: game.harm(v * .5 * heavy); game.shake = maxf(game.shake, .5 * heavy)

# ---------- 산책 나온 개 ----------
func _walkers() -> void:
	for p: People.Person in game.people.list:
		if p.id < 0 or p.inside or p.hidden or p.why != "dog" and (p.why != "stroll" or p.id % 3): continue
		if list.any(func(b): return b.own == p): continue
		var r := RandomNumberGenerator.new(); r.seed = p.id; var b := make(DOG, p.x + cos(p.yaw) * .6, p.z - sin(p.yaw) * .6, r); b.own = p; b.y = p.y; b.herd = {}; b.size *= [.62, .8, 1.0][r.randi() % 3]
func _leash(b: Beast, dt: float) -> float:
	var p: People.Person = b.own; if p.gone or p not in game.people.list or b.d > 260: b.gone = true; return 0
	if p.down > 0 or p.inside: b.own = null; _run(b, p.x, p.z); return 0
	var s := .62; var v := Vector2(p.x + cos(p.yaw) * s * -b.side + sin(p.yaw) * .7, p.z - sin(p.yaw) * s * -b.side + cos(p.yaw) * .7) - Vector2(b.x, b.z); var l := v.length()
	if l > 6: b.x += v.x; b.z += v.y; b.y = p.y; return 0
	var want := 0.0 if l < .12 and p.speed < .1 else minf(p.speed + (l - .1) * 2.0, 6.5); if p.speed < .1 and l < .5: want = 0.0
	b.sp = move_toward(b.sp, maxf(0, want), dt * 6); if l > .05 and b.sp > .05: b.x += v.x / l * minf(l, b.sp * dt); b.z += v.y / l * minf(l, b.sp * dt); b.yaw = lerp_angle(b.yaw, atan2(v.x, v.y) if l > .5 else p.yaw, minf(1, dt * 6))
	if b.d < 60:
		for q in City.hits(b.x, b.z, .18, b.y + .4): b.x += q[0] * q[2]; b.z += q[1] * q[2] # 난간과 가로수를 비껴간다
	return b.sp

# ---------- 할 일 ----------
func near() -> Beast:
	if game.state != "play" or game.car or game.saddle.on or game.me.inside or game.me.down > 0 or game.stars > 0 or game.me.speed > 5: return null
	var best: Beast = null; var bd := 2.1
	for b in list: if b.d < 3 and not b.dead and b.down <= 0 and b.st != "run" and b.k in [COW, HORSE, DOG] and b.pal <= 0 and (b.k != HORSE or not b.herd.get("pen", false)): var f := Vector2(sin(b.yaw), cos(b.yaw)) * float(SPEC[b.k][1]) * .5; var l := minf(b.d, Vector2(b.x + f.x - game.px, b.z + f.y - game.pz).length()); if l < bd: bd = l; best = b
	return best
func label() -> String: return "쓰다듬기" if near() != null else ""
func use() -> void:
	var b := near(); if b == null: return
	game.me.yaw = atan2(b.x - game.px, b.z - game.pz); b.pal = 60.0 if b.k != DOG else 90.0; b.col.a = 1.0; pets += 1; game.health = minf(game.shops.max_hp, game.health + 5)
	if b.k == DOG and b.own == null: b.st = "come"; b.t = 90.0; game.hud.toast("개가 한동안 따라다녀요")
	else: b.st = "look"; b.t = 6.0; game.hud.toast(["소가 천천히 눈을 깜빡여요", "말이 마음을 열었어요. 이제 탈 수 있어요" if b.k == HORSE else "", "", "", "개가 꼬리를 흔들어요"][b.k])
	if b.k == DOG and b.own is People.Person: b.own.stop = maxf(b.own.stop, 3.0); game.folk.feel(b.own, .6, "gift")
	Sfx.at("dog" if b.k == DOG else "cloth", Vector3(b.x, b.y + .5, b.z), .5, 1.15, 8)
func cam_far(v: Vector3) -> float: return v.distance_to(game.cam_pos)
func clear() -> void: for b in list: b.gone = true

# ---------- 그리기 ----------
func _process(_dt: float) -> void:
	var cnt := []; for k in KIND.size(): cnt.append([0, 0, 0])
	var cam: Vector3 = game.cam_pos; var near_k: float = .7 if game.quality == 0 else 1.0; var cv: Vector3 = -game.cam.global_basis.z; _cord.clear_surfaces(); var cords := []
	if not game.me.inside:
		for b in list:
			if b.gone: continue
			var o := Vector3(b.x, b.y, b.z); var v := o - cam; var d := v.length(); if d > REACH * 1.1 or d > 8 and v.dot(cv) < -4: continue
			var L := 0 if d < 14 * near_k else 1 if d < 45 * near_k else 2; var i: int = cnt[b.k][L]; if i >= 32: continue
			cnt[b.k][L] = i + 1; var q: MultiMesh = _mm[b.k][L]; var m := Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, -b.tilt)
			if b.fall > 0: var e := 1 - pow(1 - b.fall, 2); m = m * Basis(Vector3.BACK, e * 1.5 * b.side); o.y += e * SPEC[b.k][2] * b.size * .9
			q.set_instance_transform(i, Transform3D(m.scaled_local(Vector3.ONE * b.size), o)); q.set_instance_color(i, b.col); q.set_instance_custom_data(i, Color(b.ph, b.amp, b.graze, b.pat))
			if b.own is People.Person and d < 40: cords.append([o + m * Vector3(0, .60, .27) * b.size, Vector3(b.own.x, b.own.y + .92 * b.own.size, b.own.z) + Vector3(cos(b.own.yaw) * .24 * -b.side, 0, -sin(b.own.yaw) * .24 * -b.side)])
	for k in KIND.size(): for L in 3: _mm[k][L].visible_instance_count = cnt[k][L]; _mi[k][L].visible = cnt[k][L] > 0
	if cords.size():
		_cord.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for c in cords:
			var up: Vector3 = Vector3.UP * .007; var pr: Vector3 = c[0]
			for q in range(1, 9):
				var t := q / 8.0; var n: Vector3 = c[0].lerp(c[1], t) - Vector3.UP * .16 * sin(t * PI)
				for w in [pr - up, n - up, n + up, pr - up, n + up, pr + up, pr - up, n + up, n - up, pr - up, pr + up, n + up]: _cord.surface_set_normal(Vector3.UP); _cord.surface_add_vertex(w)
				pr = n
		_cord.surface_end()
