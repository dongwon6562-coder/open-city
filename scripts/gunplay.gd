class_name Gunplay
extends Node3D
## 총싸움의 손맛: 총마다 다른 반동과 불꽃과 탄피, 맞은 자리마다 다른 반응, 다친 상대의 항복, 떨어뜨린 총

## up 화면이 튀어 오름, side 옆으로 튐, back 멈춘 뒤 되돌아오는 정도, arm 팔이 튐, shake 흔들림, punch 화면을 때림, bloom 조준점이 벌어짐,
## flash 불꽃, smoke 연기, buzz 진동, hush 놀라는 거리
const FEEL := {
	pistol = {snd = "shot", up = .016, side = .005, back = .85, arm = 1.0, shake = .10, punch = .10, bloom = .30, flash = .30, smoke = 1, buzz = [30, .6], hush = 32, brass = Color("#c79a4a"), bl = .018, jolt = 1.1},
	smg = {snd = "smg", up = .0085, side = .0065, back = .55, arm = .55, shake = .07, punch = .045, bloom = .13, flash = .24, smoke = 1, buzz = [16, .45], hush = 34, brass = Color("#c79a4a"), bl = .018, jolt = .5},
	shotgun = {snd = "boom", up = .052, side = .010, back = .8, arm = 1.6, shake = .38, punch = .42, bloom = .9, flash = .62, smoke = 5, buzz = [70, 1.0], hush = 40, brass = Color("#a8322a"), bl = .05, jolt = 2.6},
	rifle = {snd = "rifle", up = .038, side = .006, back = .92, arm = 1.3, shake = .24, punch = .30, bloom = .55, flash = .44, smoke = 2, buzz = [50, .9], hush = 55, brass = Color("#c79a4a"), bl = .038, jolt = 2.0},
}
## 두 손으로 드는 총: 앞손 자리(총 좌표), 총구까지
const LONG := {shotgun = [Vector3(0, -.74, .018), 1.10], smg = [Vector3(0, -.63, .030), .86], rifle = [Vector3(0, -.68, .022), 1.24]}
## 자리마다 [피해 배수, 두목의 배수]
const ZONE := {head = [2.5, 1.6], chest = [1.0, 1.0], gut = [.9, .9], arm = [.7, .7], leg = [.72, .72]}
const YIELD := ["쏘지 마! 항복이야!", "총 버렸어! 제발 쏘지 마!", "졌어! 손 들었잖아!"]
const HIT := ["다리에 맞았어!", "팔에 맞았어!", "나 맞았어! 엄호해!"]

var game
var ah := 1.25; var _lk = null; var drag := 0.0; var hop := 0.0 ## 겨눈 높이(상대의 발에서), 겨누던 상대, 손가락으로 시점을 올린 만큼, 반동으로 잠깐 튄 높이
var _climb := Vector2.ZERO; var _rest := 0.0 ## 반동으로 밀린 만큼, 마지막으로 쏜 뒤
var _brass := []; var _bm: MultiMesh; var drops := []; var _dm := {}; var _quit := [] ## 탄피, 떨어진 총 {k, at, yaw, n, t}, 항복한 사람
var head_t := 0.0 ## 머리에 맞힌 표시

func setup(g) -> void:
	game = g; var b := Geo.new(); b.body([[-.5, .5, .5], [.5, .5, .5]], Color.WHITE, 2, 8); _bm = Geo.multi(self, b.mesh(Geo.mat({roughness = .35, metallic_specular = .7})), 28, true, false); _bm.visible_instance_count = 0
	for k in FEEL: _dm[k] = Geo.multi(self, game.people._m[k].mesh, 10, true, false); _dm[k].visible_instance_count = 0

# ---------- 모양 ----------
## 총열은 -Y, 총 위쪽은 +Z. 손잡이는 권총 (0, -.345, -.03), 긴 총 (0, -.40, -.035)
static func _bar(g: Geo, a: float, b: float, z: float, w: float, h: float, col: Color, pw := 6.0, seg := 12, e := .0025) -> void:
	var W := w / 2; var H := h / 2; g.body([[a, W - e, H - e, 0, z], [a + e, W, H, 0, z], [b - e, W, H, 0, z], [b, W - e, H - e, 0, z]], col, pw, seg)
## 손잡이나 탄창처럼 아래로 뻗는 것. pts = [z, y, 반폭x, 반폭y]
static func _down(g: Geo, pts: Array, col: Color, pw := 4.0) -> void:
	var R := []
	for q in pts:
		var r := PackedVector3Array()
		for i in 12: var a := TAU * i / 12; var c := cos(a); var s := sin(a); r.append(Vector3(signf(c) * pow(absf(c), 2 / pw) * q[2], q[1] + signf(s) * pow(absf(s), 2 / pw) * q[3], q[0]))
		R.append(r)
	g.loft(R, col)
static func _guard(g: Geo, y: float, z: float, col: Color) -> void: # 방아쇠울
	g.box(0, y - .029, z - .014, .006, .003, .028, col); g.box(0, y - .029, z - .029, .006, .058, .003, col); g.box(0, y - .003, z - .012, .005, .005, .020, col.lightened(.15))
static func meshes(m: Material) -> Array:
	var S := Color("#24272b"); var D := Color("#15171a"); var L := Color("#4b5057"); var W := Color("#6a4227"); var P := Color("#1c1e21")
	var a := Geo.new() # 권총
	_bar(a, -.522, -.318, .051, .027, .030, S); _bar(a, -.500, -.322, .028, .024, .020, P); a.body([[-.528, .0062, .0062, 0, .054], [-.515, .0062, .0062, 0, .054]], L, 2, 10)
	_down(a, [[.030, -.345, .0125, .024], [.0, -.341, .0140, .025], [-.03, -.333, .0145, .024], [-.062, -.325, .0145, .025], [-.068, -.324, .0130, .024]], P, 3.4); _guard(a, -.378, .020, P)
	for q in 6: for s in [-1, 1]: a.box(s * .0136, -.345 + q * .0045, .052, .0008, .002, .022, D) # 미끄럼 홈
	a.box(0, -.512, .068, .003, .006, .006, L); for s in [-1, 1]: a.box(s * .006, -.330, .068, .005, .007, .007, D)
	a.box(.0135, -.430, .057, .0008, .034, .012, L); for q in 4: for s in [-1, 1]: a.box(s * .0145, -.348 + q * .003, -.012 - q * .012, .001, .030, .003, D)
	var b := Geo.new() # 산탄총
	b.body([[-.965, .0095, .0095, 0, .062], [-.45, .0120, .0120, 0, .062]], S, 2, 12); b.body([[-.90, .0110, .0110, 0, .034], [-.45, .0110, .0110, 0, .034]], S, 2, 12); b.body([[-.910, .0125, .0125, 0, .034], [-.895, .0125, .0125, 0, .034]], L, 2, 12)
	b.body([[-.835, .017, .015, 0, .030], [-.825, .021, .019, 0, .030], [-.655, .021, .019, 0, .030], [-.645, .017, .015, 0, .030]], W, 3, 14); for q in 9: b.body([[-.810 + q * .017, .0215, .0195, 0, .030], [-.804 + q * .017, .0215, .0195, 0, .030]], W.darkened(.45), 3, 14)
	_bar(b, -.465, -.270, .046, .033, .062, S); b.box(-.0168, -.40, .052, .001, .070, .022, L); _guard(b, -.352, .014, D); b.ball(Vector3(0, -.955, .076), Vector3.ONE * .0035, Color("#d8b25a"), 8)
	b.body([[-.285, .014, .022, 0, .038], [-.24, .015, .019, 0, .020], [-.17, .017, .024, 0, .010], [-.05, .020, .042, 0, -.002], [.035, .021, .058, 0, -.010]], W, 2.6, 14, 2); b.body([[.034, .021, .058, 0, -.010], [.052, .020, .056, 0, -.010]], D, 2.6, 14)
	var c := Geo.new() # 기관단총
	_bar(c, -.590, -.285, .046, .036, .046, S, 5.0); c.body([[-.735, .0085, .0085, 0, .048], [-.58, .0085, .0085, 0, .048]], D, 2, 10); c.body([[-.690, .017, .017, 0, .046], [-.575, .019, .019, 0, .046]], P, 3, 12); for q in 4: for s in [-1, 1]: c.box(s * .0178, -.676 + q * .024, .048, .002, .013, .010, D)
	_down(c, [[.026, -.545, .0125, .019], [-.05, -.552, .0120, .018], [-.12, -.566, .0115, .017], [-.165, -.580, .0110, .017]], D, 5.0) # 탄창
	_down(c, [[.028, -.405, .0140, .021], [-.03, -.398, .0150, .022], [-.082, -.385, .0140, .022]], P, 3.2); _guard(c, -.442, .018, P); _bar(c, -.60, -.30, .076, .012, .010, L); c.box(0, -.655, .066, .003, .006, .022, L); c.box(0, -.330, .084, .012, .006, .012, L); c.box(-.0186, -.47, .052, .001, .05, .018, L)
	_bar(c, -.29, .0, .058, .010, .010, L); _bar(c, -.29, .0, .026, .010, .010, L); c.body([[-.012, .014, .040, 0, .030], [.008, .013, .042, 0, .028]], D, 4, 12)
	var r := Geo.new() # 소총
	r.body([[-1.09, .0078, .0078, 0, .060], [-.95, .0080, .0080, 0, .060], [-.48, .0125, .0125, 0, .060]], S, 2, 12); _bar(r, -.500, -.270, .056, .030, .040, S, 4.0)
	r.body([[-.800, .013, .014, 0, .040], [-.780, .017, .019, 0, .038], [-.55, .020, .024, 0, .034], [-.42, .019, .025, 0, .030], [-.36, .0165, .022, 0, .022], [-.29, .0160, .021, 0, .014], [-.20, .018, .028, 0, .006], [-.05, .020, .046, 0, -.004], [.045, .021, .060, 0, -.012]], W.darkened(.12), 2.6, 14, 2); r.body([[.044, .021, .060, 0, -.012], [.062, .020, .058, 0, -.012]], D, 2.6, 14)
	_guard(r, -.385, .012, D); _down(r, [[.02, -.475, .0115, .030], [-.030, -.480, .0110, .029]], D, 5.0); r.box(-.024, -.345, .054, .020, .008, .008, L); r.ball(Vector3(-.036, -.341, .054), Vector3.ONE * .007, L, 8)
	r.body([[-.555, .020, .020, 0, .108], [-.500, .020, .020, 0, .108], [-.475, .0125, .0125, 0, .108], [-.300, .0125, .0125, 0, .108], [-.275, .0175, .0175, 0, .108], [-.235, .0175, .0175, 0, .108]], D, 2, 14); for y in [-.445, -.335]: r.box(0, y, .085, .016, .016, .024, L) # 조준경
	r.body([[-.557, .017, .017, 0, .108], [-.5555, .017, .017, 0, .108]], Color("#3b5a78"), 2, 14)
	return [["pistol", a, 1, m], ["shotgun", b, 1, m], ["smg", c, 1, m], ["rifle", r, 1, m]]

# ---------- 쏘기 ----------
func feel(w: String) -> Dictionary: return FEEL.get(w, FEEL.pistol)
## 내가 쐈다: 화면이 튀고 탄피가 나온다
func fired(w: String, m: Vector3, yaw: float) -> void:
	var F := feel(w); var aim: bool = game.fight.aiming; var k := .75 if aim else 1.0; var d := Vector2(randf_range(-1, 1) * F.side, -F.up * randf_range(.85, 1.15)) * k
	game._turn += d; _climb += d * F.back; _rest = 0; hop = minf(.42, hop + F.up * 2.6 * k); game.brawl.punch(F.punch, randf_range(-.4, .4)); game.shake = minf(.5, game.shake + F.shake); Sfx.buzz(F.buzz[0], F.buzz[1])
	Sfx.play(F.snd, 1.0, randf_range(.96, 1.04))
	if w == "shotgun": _later(.30, func(): Sfx.play("pump", .75, randf_range(.95, 1.05)); eject("shotgun", _port(game.me, w), game.me.yaw))
	else: eject(w, _port(game.me, w), yaw)
func _later(t: float, f: Callable) -> void: get_tree().create_timer(t, false).timeout.connect(f)
func _port(p, w: String) -> Vector3: var f := Vector3(sin(p.yaw), 0, cos(p.yaw)); return Vector3(p.x, p.y + 1.45 * p.size, p.z) + f * (.45 if w == "pistol" else .32) + Vector3(-f.z, 0, f.x) * .05
## 불꽃과 연기 (누가 쏘든)
func flash(w: String, m: Vector3, f: Vector2) -> void:
	var F := feel(w); var v := Vector3(f.x, .1, f.y); game.puff(m + v * .06, v * 2.5, F.flash, .5, .055, Color(4.0, 2.7, 1.0)); game.puff(m + v * (.16 + F.flash * .3), v * 4, F.flash * .55, .4, .045, Color(4.5, 3.4, 1.8))
	for q in F.smoke: game.puff(m + v * .15 * q, v * randf_range(.8, 2.4) + Vector3(randf() - .5, .35, randf() - .5) * .5, .08 + F.flash * .12, .75, randf_range(.35, .7), Color(.72, .71, .69, .22))
func eject(w: String, m: Vector3, yaw: float) -> void:
	if _brass.size() >= 28: _brass.pop_front()
	var r := Vector3(-cos(yaw), 0, sin(yaw)); _brass.append({p = m, v = r * randf_range(1.4, 2.3) + Vector3(randf() - .5, randf_range(1.6, 2.4), randf() - .5), s = randf() * 6, w = randf_range(14, 30), k = w, t = 6.0, n = 0, fl = game.me.y if game.me.inside else City.ground(m.x, m.z, m.y)})

# ---------- 겨눈 높이와 맞은 자리 ----------
func aim_y() -> float: return minf(1.7, ah + hop)
func zone(p, v, l: float) -> String:
	var u := randf()
	if p == game.me and game.fight.aiming and v == game.fight.lock:
		var h: float = aim_y() + randf_range(-1, 1) * (.05 + game.fight.bloom * .22 + l * .0012); if v.duck > .5: h = maxf(h, 1.0)
		if h > 1.47: return "head"
		return "leg" if h < .84 else "gut" if h < 1.06 else "arm" if u < .16 else "chest"
	if v.duck > .5: return "head" if u < .06 and p == game.me else "arm" if u < .35 else "chest"
	return "head" if u < .035 and p == game.me else "arm" if u < .17 else "leg" if u < .32 else "gut" if u < .52 else "chest"
func scale(v, z: String) -> float: return ZONE[z][1 if v.boss else 0]
## 총에 맞은 몸. fight.gd의 damage()에서 피해를 준 다음 부른다
func struck(v, z: String, d: Vector2, dmg: float, src) -> void:
	var s: float = 1.0 if randf() < .5 else -1.0; var B: Brawl = game.brawl; var k := .55 if v.boss else 1.0; v.kx = d.x * 1.6; v.kz = d.y * 1.6
	if src == game.me and z == "head": head_t = .3; Sfx.play("ping", .35, 1.7)
	if v.hp <= 0 or v.ko: return
	match z:
		"head": B.reel(v, "head", s, .8 * k)
		"chest": B.reel(v, "chest", s, .62 * k)
		"gut": B.reel(v, "gut", s, .85 * k)
		"arm":
			B.reel(v, "arml" if s > 0 else "armr", s, .7 * k)
			if s < 0 and not v.boss and v.kind == "foe" and not v.guardian and game.active < 0 and v.weapon != "fist" and randf() < .7: disarm(v)
		"leg":
			if v.lame > 0 and not v.boss and randf() < .5: game.people.knock(v, d.x * 3, d.y * 3, .5); v.down = 2.2
			else: B.reel(v, "knee", s, 1.05 * k)
			v.lame = 14.0 if not v.boss else 3.0
	if v.kind == "foe" and v.say_t <= 0 and randf() < .3: game.law.say(v, HIT[0 if z == "leg" else 1 if z == "arm" else 2])
func disarm(v) -> void:
	drop(v); v.weapon = "fist"; v.aim = false; v.hid = false; v.cov = {}; v.sq = {}; v.shot_t = 0; v.warn = 0; v.cool = 1.4; v.bared = true

# ---------- 떨어진 총 ----------
func drop(v) -> void:
	if not FEEL.has(v.weapon) or v.y < World.SEA + .2: return
	if drops.size() >= 10: drops.pop_front()
	var a := randf() * TAU; var at := Vector3(v.x + cos(a) * .5, v.y, v.z + sin(a) * .5); if City.solid_at(at.x, at.z, v.y + .5): at = Vector3(v.x, v.y, v.z)
	drops.append({k = v.weapon, at = at, yaw = randf() * TAU, n = {pistol = 8, smg = 20, shotgun = 4, rifle = 4}[v.weapon], t = 60.0}); Sfx.at("tap", at, .7, .6)
func _pick() -> void:
	var me = game.me; if me.down > 0 or game.car or game.state != "play" or not me.mo.is_empty(): return
	for i in range(drops.size() - 1, -1, -1):
		var e: Dictionary = drops[i]; if Vector2(e.at.x - me.x, e.at.z - me.z).length() > 1.1 or absf(e.at.y - me.y) > 1: continue
		var F: Fight = game.fight; var got: bool = F.owned.has(e.k); F.give(e.k, e.n); drops.remove_at(i); Sfx.play("reload", .6, 1.2); game.hud.toast("%s 총알 +%d" % [Fight.WEAPONS[e.k].name, e.n] if got else "%s을 주웠어요" % Fight.WEAPONS[e.k].name)

# ---------- 다친 상대 ----------
## 총 든 상대가 매 순간. true면 이번 순간은 여기서 정했다
func mind(p) -> bool:
	if p.boss or p.guardian or p.gave or game.active >= 0 or p.grudge > 0 or p.stag > 0 or p.down > 0: return false
	if p.hp > p.maxhp * .45 and not p.bared: return false
	p.gave = true; var pals := 0
	for q in game.people.list: if q != p and q.kind == "foe" and not q.ko and Vector2(q.x - p.x, q.z - p.z).length() < 16: pals += 1
	if randf() < (.48 if pals == 0 else .15) + (.2 if p.bared else 0.0) - .25 * (React.nerve(p, game) - .5): surrender(p); return true
	return false
func surrender(p) -> void: # 총을 버리고 손을 든다. 싸움에서는 빠진 것으로 친다
	drop(p); p.weapon = "fist"; p.ko = true; p.kind = "ped"; p.stance = 0; p.token = false; p.gave = true; p.aim = false; p.hid = false; p.cov = {}; p.sq = {}; p.warn = 0; p.shot_t = 0; p.reel = {}; p.at = 0; p.duty = {}; p.goal = {}; p.e = null; p.path = PackedVector2Array(); p.speed = 0
	p.hands = 7.0; p.stop = 7.0; p.after = true; _quit.append(p); if p == game.fight.lock: game.fight.lock = null
	game.fight.kos += 1; game.law.say(p, YIELD.pick_random()); Mien.show(p, "fear", 7.0); var m := randi_range(10, 40); game.cash += m; game.hud.toast("한 명이 항복했어요  +$%d" % m); game.crew.learn(p)

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	var F: Fight = game.fight; head_t -= dt; _rest += dt
	if F.aiming and F.lock: # 시점을 올리고 내리면 겨눈 자리도 따라간다. 처음에는 가슴
		if F.lock != _lk: _lk = F.lock; ah = 1.25; hop = 0
		else: ah = clampf(ah - drag * clampf(Vector2(F.lock.x - game.px, F.lock.z - game.pz).length(), 4, 14) * .55, .45, 1.68)
	else: _lk = null; ah = 1.25
	drag = 0; hop *= exp(-(9 if _rest > .1 else 2.5) * dt)
	if _rest > .12 and _climb.length_squared() > 1e-8: var b := _climb * (1 - exp(-7 * dt)); _climb -= b; game._turn -= b
	for i in range(_quit.size() - 1, -1, -1):
		var p = _quit[i]; p.duck = move_toward(p.duck, .8 if p.hands > 0 else 0.0, dt * 2.5); if p.gone or p.down > 0 or p.hands <= 0 and p.duck <= 0: p.duck = 0; _quit.remove_at(i)
	for i in range(drops.size() - 1, -1, -1): drops[i].t -= dt; if drops[i].t <= 0 or Vector2(drops[i].at.x - game.px, drops[i].at.z - game.pz).length() > 70: drops.remove_at(i)
	if drops.size(): _pick()
	for i in range(_brass.size() - 1, -1, -1):
		var b: Dictionary = _brass[i]; b.t -= dt; if b.t <= 0: _brass.remove_at(i); continue
		if b.n > 2: continue
		b.v.y -= 9.8 * dt; b.p += b.v * dt; b.s += b.w * dt
		if b.p.y < b.fl + .008 and b.v.y < 0:
			b.p.y = b.fl + .008; b.n += 1; b.v = Vector3(b.v.x * .5, -b.v.y * .34, b.v.z * .5); b.w *= .5; if b.n == 1: Sfx.at("shell" if b.k != "shotgun" else "tap", b.p, .4 if b.k != "shotgun" else .25, randf_range(.9, 1.15), 4)
	_draw()
func _draw() -> void:
	var n := 0
	for b in _brass: var F: Dictionary = FEEL[b.k]; var th := .011 if b.k != "shotgun" else .021; _bm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, b.s * .7) * Basis(Vector3.RIGHT, PI / 2 if b.n > 2 else b.s) * Basis.from_scale(Vector3(th, F.bl, th)), b.p)); _bm.set_instance_color(n, F.brass); n += 1
	_bm.visible_instance_count = n; var c := {}; for k in _dm: c[k] = 0
	for e in drops: _dm[e.k].set_instance_transform(c[e.k], Transform3D(Basis(Vector3.UP, e.yaw) * Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), e.at + Vector3(0, .025, 0)) * Transform3D(Basis(), Vector3(0, .42, -.02))); _dm[e.k].set_instance_color(c[e.k], Color.WHITE); c[e.k] += 1
	for k in _dm: _dm[k].visible_instance_count = c[k]
