class_name Heist
extends Node3D
## 은행 털기: 손님으로 들어가 살피고, 장물 창고에서 준비하고, 밤에 조용히 또는 낮에 힘으로 털고, 경찰을 따돌린 뒤 몫을 나눈다
## 방은 rooms.gd가 짓고(bank.gd의 모양), 여기서는 살피기, 경비와 카메라, 금고, 돈가방, 부하의 역할을 맡는다

const REST := 72.0 ## 털린 은행이 다시 문을 열기까지 (게임 시간)
const NIGHT := [20.0, 5.5]
const SEE := {cam = "카메라", guard = "경비", vault = "금고문", back = "뒷문"}
const KNOWN := {cam = "카메라가 어디를 비추는지 바닥에 보여요", guard = "벽 너머의 경비가 보여요", vault = "금고가 빨리 열리고, 염색 폭탄을 알아봐요", back = "밤에 뒷문을 딸 수 있어요"}
const GEAR := [["steth", "청진기", 350, "밤에 소리 없이 금고 번호를 찾아요"], ["drill", "금고 드릴", 900, "번호 없이 금고를 뚫어요. 시끄럽고 가끔 걸려요"], ["boom", "폭약", 600, "금고문을 몇 초 만에 날려요. 돈이 조금 타고, 한 번 쓰면 없어져요"], ["bag", "큰 돈가방", 500, "돈다발을 6개 대신 10개 담아요"], ["spike", "못판", 200, "길에 깔면 밟은 차의 바퀴가 터져요. 수송차를 세울 때 써요"], ["mask", "변장 도구", 250, "가짜 수염과 안경. 털 때 저절로 쓰고, 벗으면 경찰이 못 알아봐요"], ["ride", "달아날 차", 400, "나오는 문 앞에 빠른 차를 세워 둬요. 한 번 쓰면 없어져요"]]
const STACKS := 12; const HAND := 3 ## 금고의 돈다발 수, 부하 한 사람이 드는 수

var game; var rec := {} ## 은행 -> {see 살핀 것, last 언제 털었나, n 몇 번, best}
var kit := {} ## 장비 -> 개수
var carry := {} ## 나르는 돈 {n 은행 번호, sum, ghost, who 함께한 부하}
var saved := 0.0; var saved_t := -1.0 ## 맡긴 돈, 이자를 셈한 때
var masked := false; var breaking := false; var exit_at = null; var exit_yaw := 0.0

var p = null; var mode := "" ## 지금 은행. visit 손님, sneak 몰래, loud 드러남
var eyes := []; var men := []; var gone := {} ## 카메라, 경비 {q, st, k, i, t}, 연 문
var doors := {}; var hub: Node3D; var cash := []; var cones: Array[MeshInstance3D] = []
var calm := 1.0; var alarm := -1.0; var radio := {}; var wave := INF; var waves := 0; var noise := 0.0; var cams := true; var late := INF
var code := false; var lock := -1.0; var drill := {}; var fuse := -1.0; var dial := {}; var open_t := -1.0; var _rig: Node3D
var act := ""; var act_p := 0.0; var got := 0; var hand := {}; var dye := -1; var dyed := false; var sus := 0.0; var burned := 0; var spent := {}
var _t := 0.0; var _way := {}; var _join := []; var _out := []; var _peek := 0.0; var _pick := -1.0; var _seen := {}; var _said := 0.0; var _dust := 0.0; var _nags := 0.0; var _cone_m: Mesh; var _take := {}

var haul: Armored ## 현금 수송차
func setup(g) -> void:
	game = g; haul = Armored.new(); add_child(haul); haul.setup(g)
	for q in list(): Bank.signs(q, self)
func list() -> Array: return game.rooms.list.filter(func(q): return q.k == "bank")
func note_(i: int) -> Dictionary:
	var id := "bank%d" % i; if not rec.has(id): rec[id] = {see = {}, last = -1e6, n = 0, best = 0}
	return rec[id]
func knows(k: String) -> bool: return note_(p.n).see.has(k)
func knows_out(i: int) -> bool: return note_(i).see.has("back")
func resting(i: int) -> bool: var r := note_(i); return game.clock < r.last + REST and game.clock >= r.last - 1.0
func night() -> bool: return game.hour >= NIGHT[0] or game.hour < NIGHT[1]
func cap() -> int: return 10 if kit.get("bag", 0) else 6
func value() -> float: return float(Bank.LIST[p.n][3]) / STACKS
func hands() -> int: return hand.values().reduce(func(a, b): return a + b, got)
func pal(skill: String) -> bool: return game.crew.body.keys().any(func(k): return game.crew.spec(k)[1] == skill and game.crew.body[k].inside and not game.crew.body[k].ko)
func with_me() -> Array: return game.crew.men.keys().filter(func(k): return game.crew.men[k].st == "with")
func heavy() -> bool: return got > 6 or carry.get("own", 0) > 6
func w(u: float, v: float) -> Vector2: return game.rooms.w(p, u * p.m, v)
func me2() -> Vector2: return Vector2(game.px, game.pz)

# ---------- 들어가고 나오기 ----------
func fill(q: Dictionary) -> void:
	p = q; mode = "sneak" if breaking else "visit"; eyes = []; men = []; gone = {}; doors = {}; cash = []; calm = 1.0; alarm = -1.0; radio = {}; wave = INF; waves = 0; noise = 0.0; cams = true; late = INF; code = false; lock = -1.0; drill = {}; fuse = -1.0; dial = {}; open_t = -1.0; act = ""; act_p = 0.0; got = 0; hand = {}; dyed = false; sus = 0.0; burned = 0; spent = {}; _t = 0.0; _way = {}; _join = []; _seen = {}; _rig = null; _take = {}
	game.homes._adj = []; game.homes._li = 0; game.homes.folks = []; dye = randi() % STACKS; cones = []
	doors.gate = Bank.gate(p); doors.staff = Bank.staff(p); var v: Array = Bank.vault(p); doors.vault = v[0]; hub = v[1]
	_block("gate", -5.55, 7.2, 2.2, .3, 1.1); _block("staff", -5.95, 10.7, 1.4, .3, 2.3); _block("vault", Bank.VAULT.x, 10.7, 2.3, .4, 3.0)
	for i in STACKS: cash.append(Bank.money(p, i))
	for e in p.eyes: eyes.append({at = e.at, y = e.y, base = e.yaw, yaw = e.yaw, k = 0.0, arc = e.arc, dead = false, node = _eye(e)})
	if mode == "sneak": _open("gate"); _night_men(); game.hud.toast("숨을 죽이고 천천히 걸으세요. 뛰면 들켜요")
	else: _day_men()
	if mode == "sneak":
		if kit.get("mask", 0): _mask()
		for k in with_me(): _bring(k, p.back + Vector2(randf() - .5, randf() - .5))
func _block(k: String, u: float, v: float, wu: float, wv: float, h: float) -> void:
	var c := w(u, v); var o := City.Col.rect(c.x, c.y, wu, wv, atan2(p.axis.x, p.axis.y), Rooms.FLOOR - 1, Rooms.FLOOR + h); City._add_col(o); p.cols.append(o); gone[k] = o
func _open(k: String) -> void:
	if not gone.has(k): return
	var o = gone[k]; gone.erase(k); p.cols.erase(o); game.homes._adj = []; game.homes._li = 0; _way = {}
	for a in range(floori(o.x0 / City.CELL), floori(o.x1 / City.CELL) + 1): for b in range(floori(o.z0 / City.CELL), floori(o.z1 / City.CELL) + 1): var v := Vector2i(a, b); if City.grid.has(v): City.grid[v].erase(o)
	if k != "vault": var n: Node3D = doors[k]; create_tween().tween_property(n, "rotation:y", p.m * (1.65 if k == "staff" else -1.5), .5).set_trans(Tween.TRANS_BACK); Sfx.at("shopdoor", Vector3(n.position.x, Rooms.FLOOR + 1, n.position.z), .7)
	else: open_t = 0.0
func opened(k: String) -> bool: return not gone.has(k)
func _eye(e: Dictionary) -> Node3D:
	var u: float = e.room.x; var v: float = e.room.y; var n: Node3D = Bank.hinge(p, u, v, func(d): d.box(p.m * u, e.y + .06, v, .13, .13, .3, Color("#d8dcdc"), 16); d.box(p.m * u, e.y + .07, v + .17, .09, .1, .06, Color("#0c0e10"), 18); d.glow(p.m * u + .045, e.y + .165, v + .16, .025, .025, .02, Color(2.6, .2, .1)))
	if _cone_m == null:
		var g := Geo.new(); for i in 10: var a := -.3 + .06 * i; g.tri(Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * 6.6, Vector3(sin(a + .06), 0, cos(a + .06)) * 6.6, Color.WHITE)
		_cone_m = g.mesh(null)
	var c := MeshInstance3D.new(); c.mesh = _cone_m; c.material_override = Geo.mat({shading_mode = 0, transparency = 1, cull_mode = 2, albedo_color = Color(1, .85, .4, .16)}); c.position = Vector3(e.at.x, Rooms.FLOOR + .03, e.at.y); c.visible = false; p.room.add_child(c); cones.append(c); return n
func _guard(at: Vector2, yaw: float, st: String, armed := true) -> People.Person:
	var q: People.Person = game.rooms._person("foe", at, yaw); game.homes._guardify(q); q.weapon = "pistol" if armed else "bat"; q.hp = [70, 85, 120][p.n]; q.maxhp = q.hp; q.wait = true; q.guardian = true; q.skill = [.85, 1.0, 1.15][p.n]; q.walk = 1.25; if p.n == 2: q.top = Color("#1b1e24")
	men.append({q = q, st = st, k = 0.0, i = randi() % 7, t = randf_range(1, 4), hp = q.hp}); return q
func _day_men() -> void:
	var f := atan2(p.axis.x, p.axis.y); var R: Rooms = game.rooms
	for i in 3: var q := R._person("clerk", p.tells[i], f, game.folk.clerk_of(p) if i == 0 else -1); R._uniform(q, "bank"); if i == 0: R.clerk = q
	var b := R._person("clerk", p.boss, f); R._uniform(b, "bank"); b.top = Color("#1f2430"); b.sit = .0; _seen.boss = b
	_guard(w(-3.2, .1), f, "door"); if p.n: _guard(w(4.5, 5.9), f, "door")
	if p.n == 2: _guard(w(-5.6, 5.4), f, "door")
	_guard(p.post[0], atan2(-p.axis.x, -p.axis.y), "desk")
	var ids: Array = game.folk.visitors(p, 6 if p.n else 5)
	for i in ids.size(): var t: Array = p.seats[i]; var c := R._person("ped", t[0], t[1], ids[i]); c.sit = t[2]; R.guests.append([c, i])
	var g: Dictionary = R.grudge.get(p.id, {})
	if g and game.clock - g.t < 24 * 6 and g.w == game.law.wear_key(): alarm = 10.0; game.law.say(R.clerk, "저 사람… 지난번 그 강도예요!"); R.clerk.say_t = 4.0; Sfx.play("star", .6); game.hud.toast("은행원이 알아봤어요. 10초 안에 나가세요")
func _night_men() -> void:
	var f := atan2(p.axis.x, p.axis.y); _guard(p.beat[1], f, "beat").wait = true; if p.n: _guard(p.post[0], f + PI, "desk")
	if p.n == 2: _guard(p.beat2[1], f, "beat2")
	for e in men: e.q.kind = "ped"; e.q.fright = {}; e.q.walk = [1.15, 1.3, 1.45][p.n]
## rooms.leave가 부른다
func left_(q: Dictionary, quick: bool) -> void:
	exit_at = null; var ids := []
	for k in game.crew.body.keys(): var b: People.Person = game.crew.body[k]; if b.inside: if not b.ko: ids.append(k); b.gone = true; game.crew.body.erase(k)
	for n in [doors, {}]: pass
	var r := note_(q.n); var robbed := mode != "visit"
	if not quick:
		if me2().distance_to(q.back) < 2.4: exit_at = q.rear; exit_yaw = atan2(-q.street.x, -q.street.y)
		_out = ids if robbed else []; var sum := 0.0
		if robbed and (mode == "loud" or opened("vault") or hands() > 0): r.last = game.clock; game.rooms.grudge[q.id] = {t = game.clock, w = game.law.wear_key()}
		if hands() > 0:
			sum = hands() * value() * (.65 if dyed else 1.0); carry = {n = q.n, sum = int(sum) + int(spent.get("till", 0)), ghost = mode == "sneak" and alarm < 0, who = ids, own = got}
			if kit.get("ride", 0): _getaway(q)
		elif spent.has("till"): game.cash += int(spent.till); Sfx.play("coin")
		if mode == "loud" and game.stars == 0: game.law.learn(cams and not masked); game.law.add(2.0 - game.heat); game.law.post("rob"); game.hud.toast("은행에서 신고했어요. 경찰이 오고 있어요")
		elif mode == "sneak" and carry.size(): game.hud.toast("아무도 몰라요. 장물 창고로 가세요")
		if robbed: _saved = true
	p = null; mode = ""; cones = []; eyes = []; men = []; cash = []; doors = {}; hub = null; _rig = null; act = ""; breaking = false; game.homes._clear(q)
	if carry.is_empty() and game.job.has("own") and robbed: game.estate._clear()
var _saved := false
func _bring(k: String, at: Vector2) -> void: # 부하를 은행 안으로
	if game.crew.body.has(k): game.crew.body[k].gone = true; game.crew.body.erase(k)
	var q: People.Person = game.crew._make(k, at); q.inside = true; q.base = Rooms.FLOOR; q.y = Rooms.FLOOR; q.x = at.x; q.z = at.y; q.yaw = atan2(-p.axis.x, -p.axis.y); hand[k] = 0
func _getaway(q: Dictionary) -> void:
	kit.ride = 0; var at: Vector2 = q.rear if exit_at != null else q.at + q.street * 5.0; var c := Town.curb(at); for o in game.cars.list: if o != game.car and Vector2(o.x, o.z).distance_to(c[0]) < 6: o.gone = true
	game.cars.list = game.cars.list.filter(func(o): return not o.gone); var v: Cars.Car = game.cars.make("sport", c[0].x, c[0].y, c[1], "park", "#23282e"); v.mission = true; carry.car = v; game.hud.toast("달아날 차가 길가에 있어요")
func _mask() -> void: masked = true; var me: People.Person = game.me; me.hat = "beanie"; me.hatc = Color("#17181b"); me.shades = true; if not me.long: me.beard = 1.0
func _unmask() -> void: masked = false; game.shops.wear(); game.hud.toast("변장을 벗었어요. 이제 못 알아봐요"); Sfx.play("cloth", .7)

# ---------- 뒷문과 장물 창고 (바깥) ----------
func rear() -> Dictionary:
	if game.me.inside or game.car or game.state != "play": return {}
	for q in game.rooms.list: if q.k == "bank" and q.rear.distance_to(me2()) < 1.9 and absf(game.me.y - City.ground(q.rear.x, q.rear.y)) < 2: return q
	return {}
func fence() -> bool: return not game.me.inside and not game.car and game.state == "play" and Town.fence.distance_to(me2()) < 3.4 and game.active < 0 and not game.jobs.on()
func label() -> String:
	if p: return ""
	if fence(): return "" if game.stars > 0 else "몫 나누기" if carry.size() else "은행 털 준비하기" if game.job.is_empty() else ""
	if haul.label() != "": return haul.label()
	var q := rear(); if q.is_empty() or _pick >= 0 or _peek > 0: return ""
	if resting(q.n) or not note_(q.n).see.has("back"): return "" if resting(q.n) else "뒷문 살피기"
	return "뒷문 따기" if night() else "잠긴 뒷문"
func use() -> void:
	if fence():
		if carry.size(): split()
		else: var c := Town.curb(Town.fence); var o := Vector2(sin(c[1]), cos(c[1])); game.shops.open({id = "fence", k = "heist", name = "장물 창고", at = me2(), out = Vector2(o.y, -o.x), node = game.law.node})
		return
	if haul.label() != "": haul.use(); return
	var q := rear(); if q.is_empty(): return
	match label():
		"뒷문 살피기": _peek = 2.6; Sfx.play("cloth", .4)
		"뒷문 따기":
			if game.stars > 0: game.hud.toast("경찰이 찾고 있어요. 먼저 따돌리세요")
			elif carry.size() or not game.job.is_empty() or game.active >= 0 or game.jobs.on(): game.hud.toast("지금 하는 일을 먼저 끝내세요")
			else: _pick = 0.0
		"잠긴 뒷문": game.hud.toast("낮에는 안에 사람이 많아요. 저녁 8시부터 딸 수 있어요")
func _outside(dt: float) -> void:
	var q := rear() if _peek > 0 or _pick >= 0 else {}
	if _peek > 0:
		_peek -= dt; if q.is_empty(): _peek = 0
		elif _peek <= 0: _learn(q.n, "back")
	if _pick >= 0:
		var was := _pick; _pick += dt / 3.6; if int(was * 7) != int(_pick * 7): Sfx.play("tap", .25, randf_range(.8, 1.3))
		if q.is_empty() or game.me.down > 0: _pick = -1.0; game.hud.toast("문 따기를 그만뒀어요")
		elif _pick >= 1: _pick = -1.0; Sfx.play("ping", .5); sneak_in(q)
	if masked and game.stars == 0 and game.unseen > 2.5 or masked and carry.get("ghost", false):
		_dust += dt; if _dust > 3: _dust = 0; _unmask()
	elif masked and carry.is_empty() and game.stars == 0: _dust += dt; if _dust > 6: _dust = 0; _unmask()
	if _out.size() and not game.me.inside: # 함께 나온 부하
		for i in _out.size(): var k: String = _out[i]; if game.crew.men.has(k) and game.crew.men[k].st == "with" and not game.crew.body.has(k) and not game.car: var a: float = game.me.yaw + PI + (i - 1) * .8; var v := me2() + Vector2(sin(a), cos(a)) * 1.5; if City.hits(v.x, v.y, .4, game.me.y + .5).is_empty(): game.crew._put(game.crew._make(k, v), v)
		_out = []
	if _saved: _saved = false; game.save()
	if carry.size() and game.job.is_empty() and game.active < 0 and game.state == "play": game.job = {own = true}; game.gps_t = 0
func sneak_in(q: Dictionary) -> void:
	breaking = true; game.rooms.enter(q); breaking = false; var me: People.Person = game.me; me.x = q.back.x; me.z = q.back.y; me.yaw = atan2(q.axis.x, q.axis.y); game.px = me.x; game.pz = me.z; game.cam_yaw = me.yaw; game.job = {own = true}
func _learn(i: int, k: String) -> void: note_(i).see[k] = true; Sfx.play("ping", .7); game.hud.toast("%s 살폈어요. %s" % [game.hud.obj(SEE[k]), KNOWN[k]]); game.save()

## 나르는 동안 (estate.step이 부른다)
func step() -> bool:
	if p != null and mode != "visit": game.hud.objective = ""; return true
	if carry.is_empty(): return false
	game.hud.objective = "경찰을 따돌리세요  ·  돈가방 $%s" % game.hud.won(carry.sum) if game.stars > 0 else "장물 창고에서 몫을 나누세요  ·  $%s" % game.hud.won(carry.sum); var t = null if game.stars > 0 else Town.fence
	if game.target != t: game.target = t; game.gps_t = 0; if t == null: game.gps = PackedVector2Array()
	if game.car and game.stars == 0 and Town.fence.distance_to(me2()) < 8 and absf(game.car.speed()) < 2: _nags -= game.get_process_delta_time(); if _nags <= 0: _nags = 9.0; game.hud.toast("차에서 내려서 몫을 나누세요")
	return true
func drop() -> void: ## 쓰러지거나 잡히면 돈가방을 잃는다
	if carry.size(): game.hud.toast("돈가방을 잃었어요")
	haul.drop(); _free_car(); carry = {}; masked = false; _out = []; game.shops.wear()
func _free_car() -> void: var c = carry.get("car"); if c != null and is_instance_valid(c): c.mission = false
func split() -> void:
	var tr: bool = carry.n == 3; var r: Dictionary = haul.rec if tr else note_(carry.n); var n := int(carry.sum); if carry.ghost: n = int(n * 1.2)
	var who: Array = carry.who.filter(func(k): return game.crew.men.has(k)); var each := int(n * .1); var mine: int = n - each * who.size(); game.cash += mine; r.n += 1; var first: bool = mine > int(r.best); r.best = maxi(r.best, mine); for k in who: game.crew.men[k].xp += 4; game.crew.men[k].owe = 0
	var name_: String = "현금 수송차" if tr else Bank.LIST[carry.n][0]; var g: bool = carry.ghost; _free_car(); carry = {}; game.estate._clear(); game.hud.passed(name_, mine); game.hud._title = "흔적 없이 털었어요" if g else "수송차를 털었어요" if tr else "은행을 털었어요"
	game.hud._sub = "+$%s%s%s" % [game.hud.won(mine), "  ·  부하 몫 $%s씩" % game.hud.won(each) if who.size() else "", "  ·  가장 큰 몫" if first and r.n > 1 else ""]; Sfx.play("win"); game.save()
	for k in who: if game.crew.body.has(k): game.crew._say(k, "won"); break

# ---------- 할 수 있는 일 ----------
func _tools() -> Array:
	var o := []
	if code: o.append(["번호 누르기", "code", "%d초 뒤에 열려요" % int(_lock_for())])
	if mode == "sneak" and kit.get("steth", 0): o.append(["청진기", "dial", "소리 없이 열어요"])
	if kit.get("drill", 0): o.append(["드릴", "drill", "%d초쯤, 시끄러워요" % int(_drill_for())])
	if kit.get("boom", 0): o.append(["폭약", "boom", "바로 열리지만 돈이 타요"])
	return o
func _lock_for() -> float: return 26.0 if knows("vault") else 40.0
func _drill_for() -> float: return [30.0, 38.0, 46.0][p.n] * (.72 if knows("vault") else 1.0) * (.72 if pal("fix") else 1.0)
func _victim() -> Dictionary: # 뒤에서 재울 수 있는 경비
	for e in men:
		var q: People.Person = e.q; var d := me2() - Vector2(q.x, q.z)
		if mode == "sneak" and not q.ko and e.st != "hot" and d.length() < 1.45 and absf(angle_difference(q.yaw, atan2(d.x, d.y))) > 1.5: return e
	return {}
func can() -> String:
	if not p or game.me.down > 0: return ""
	var at := me2(); if dial.size(): return "stop"
	if _victim().size(): return "grab"
	if at.distance_to(p.door) < 1.35: return "exit"
	if mode != "visit" and at.distance_to(p.back) < 1.2: return "out"
	if mode == "visit":
		if at.distance_to(p.teller) < 1.1: return "bank"
		var b: People.Person = game.rooms.clerk
		if not knows("cam") and at.distance_to(w(6.6, .5)) < 1.7 and _look_at(eyes[0].at): return "s_cam"
		if not knows("vault") and at.distance_to(w(4.6, 6.2)) < 1.7 and _look_at(p.vault): return "s_vault"
		if not knows("guard") and men.size(): var g: People.Person = men[0].q; var l := at.distance_to(Vector2(g.x, g.z)); if l > 1.6 and l < 4.2 and _look_at(Vector2(g.x, g.z)): return "s_guard"
		if at.distance_to(p.gate) < 1.3 or at.distance_to(p.vault) < 1.0: return "staffonly"
		return ""
	if not opened("gate") and at.distance_to(p.gate) < 1.3: return "gate"
	if not opened("staff") and at.distance_to(p.staff) < 1.3: return "staff"
	if at.distance_to(p.vault) < 1.45 and not opened("vault"):
		if drill.get("jam", false): return "fix"
		if drill.is_empty() and fuse < 0 and lock < 0: return "vault"
	if opened("vault") and got < cap():
		var i := _pile(at, 1.3); if i >= 0: return "cash%d" % i
	if at.distance_to(p.console) < 1.1 and cams: return "cams"
	if mode == "loud" and not code and _seen.has("boss") and is_instance_valid(_seen.boss) and not _seen.boss.ko and at.distance_to(Vector2(_seen.boss.x, _seen.boss.z)) < 2.2: return "boss"
	if mode == "sneak" and not code and p.n < 2 and not spent.has("desk") and at.distance_to(p.desk) < 1.3: return "desk"
	if mode == "loud": for i in 3: if not spent.has("till%d" % i) and at.distance_to(p.tillat[i]) < 1.0: return "till%d" % i
	return ""
func _look_at(v: Vector2) -> bool: var d := v - me2(); return absf(angle_difference(game.cam_yaw, atan2(d.x, d.y))) < .75
func _pile(at: Vector2, r: float) -> int:
	var b := -1
	for i in STACKS:
		if cash[i] == null or _take.values().has(i) or i == dye and knows("vault"): continue
		var l: float = minf(at.distance_to(p.spots[i][2]), at.distance_to(p.spots[i][0])); if l < r: r = l; b = i
	return b
func act_label() -> String:
	var c := can(); if c.begins_with("cash"): return "돈 담기  %d/%d" % [got, cap()]
	if c.begins_with("till"): return "서랍 털기"
	return {exit = "나가기", out = "뒷문으로 나가기", bank = "은행 일 보기", s_cam = "카메라 살피기", s_vault = "금고문 살피기", s_guard = "경비 살피기", staffonly = "들어가 보기", gate = "넘어가기", staff = "문 부수기" if mode == "loud" else "문 열기", vault = "금고 열기", fix = "드릴 풀기", cams = "카메라 끄기", boss = "금고 번호 묻기", desk = "책상 뒤지기", grab = "조용히 재우기", stop = "지금!"}.get(c, "")
func use_in() -> void:
	var c := can()
	match c:
		"exit", "out": game.rooms.leave()
		"bank": game.shops.open({id = p.id, k = "bank", name = p.name, at = me2(), out = p.axis, y = Rooms.FLOOR, node = p.node})
		"staffonly": game.law.say(men[0].q, "직원만 들어갈 수 있어요, 손님."); men[0].q.say_t = 3.0; sus = minf(.95, sus + .3)
		"vault":
			var o := _tools()
			if o.is_empty(): game.hud.toast("번호나 장비가 필요해요. %s" % ("지점장에게 번호를 물으세요" if mode == "loud" else "지점장 책상을 뒤져 보세요" if p.n < 2 else "청진기, 드릴, 폭약은 장물 창고에서 팔아요"))
			elif o.size() == 1: _tool(o[0][1])
			else: var L := o.map(func(e): return [e[0], _tool.bind(e[1]), e[2]]); L.append(["그만두기", func(): pass, ""]); game.story.put_ask("금고를 어떻게 열까요?", "", L, Color("#e8c85a"))
		"grab": var e := _victim(); _sleep(e)
		"stop": _stop()
		"": pass
		_: act = c; act_p = 0.0; Sfx.play("cloth", .5)
func _tool(k: String) -> void:
	match k:
		"code": lock = _lock_for(); Sfx.play("ping", .6); game.hud.toast("번호를 눌렀어요. 시간 잠금이 풀릴 때까지 버티세요")
		"dial": dial = {i = 0, n = [3, 3, 4][p.n], t = randf() * 3, z = randf_range(.2, .8), miss = 0}; game.hud.toast("바늘이 밝은 칸에 들어올 때 누르세요")
		"drill": drill = {k = 0.0, jam = false, next = randf_range(.25, .4), t = 0.0}; _drill_node(); Sfx.play("bump", .6)
		"boom": act = "plant"; act_p = 0.0
func _drill_node() -> void:
	_rig = Bank.hinge(p, Bank.VAULT.x, 10.1, func(d):
		var u: float = p.m * Bank.VAULT.x; for s in [-1, 1]: d.box(u + s * .28, 0, 10.0, .05, 1.1, .05, Color("#2a2d30"), 17)
		d.box(u, 1.0, 10.02, .7, .06, .3, Color("#2a2d30"), 17); d.box(u, 1.06, 9.98, .26, .28, .5, Color("#d89a1f"), 16); d.box(u, 1.12, 10.3, .07, .07, .22, Color("#c9ced0"), 17); d.box(u + .02, 1.34, 9.9, .1, .1, .22, Color("#1c1e20"), 16))
func _stop() -> void:
	var x := pingpong(dial.t, 1.0); var wd := .115 if knows("vault") else .08
	if absf(x - dial.z) < wd:
		dial.i += 1; Sfx.play("ping", .5, .8 + dial.i * .15); Sfx.buzz(25, .6); dial.z = randf_range(.15, .85); if dial.i >= dial.n: dial = {}; _open("vault"); Sfx.play("parry", .5); game.hud.toast("번호를 찾았어요. 금고가 열려요")
	else:
		dial.miss += 1; noise = minf(1.2, noise + .34); Sfx.play("tap", .8, .6); Sfx.buzz(60, .9)
		if dial.miss % 3 == 0: noise = 1.2; game.hud.toast("드르륵! 소리가 크게 났어요")
func _sleep(e: Dictionary) -> void:
	var q: People.Person = e.q; e.st = "out"; q.kind = "ped"; q.ko = true; q.way = []; q.speed = 0; game.people.knock(q, 0, 0, .2); q.down = 1e9; q.at = 0; game.me.yaw = atan2(q.x - game.px, q.z - game.pz); Sfx.at("cloth", Vector3(q.x, Rooms.FLOOR + 1, q.z), .8); if radio.get("e") == e: radio = {}
	game.hud.toast("경비를 재웠어요. 다른 경비가 보면 들켜요"); noise = minf(1.2, noise + .12); game.law.shame(.5)

# ---------- 들키고 드러나기 ----------
## 총을 겨누거나 때리거나 쏘면 강도가 된다 (rooms.start_rob이 부른다)
func loud(shot := false) -> void:
	if not p: return
	if mode == "sneak":
		noise = 1.2 if shot else maxf(noise, .8); if shot: for e in men: if e.st != "out": _hot(e)
		if shot and alarm < 0: alarm = 4.0
		return
	if mode == "loud":
		if shot: calm = maxf(.05, calm - .1)
		return
	mode = "loud"; act = ""; game.law.shame(5); game.job = {own = true}; game.timer = -1; game.target = null; if alarm > 0: alarm = minf(alarm, 6.0)
	if kit.get("mask", 0): _mask()
	Sfx.voice("scream", true, Vector3(p.tells[1].x, Rooms.FLOOR + 1.6, p.tells[1].y), .9)
	for q in game.people.list:
		if not q.inside: continue
		if q.kind == "clerk": q.hands = 1e9; q.stop = 1e9; game.law.say(q, Law.SCARED[randi() % 4])
		elif q.kind == "ped": game.rooms._fear(q)
	for e in men: if e.st == "door": _hot(e)
	late = 9.0; radio = {t = 11.0, e = {}}; _join = with_me().filter(func(k): return not (game.crew.body.has(k) and game.crew.body[k].inside)).map(func(k): return [k, 1.2 + randf() * 1.5]); game.hud.toast("모두 엎드려! 경비가 무전을 치기 전에 막으세요")
func _hot(e: Dictionary) -> void:
	if e.st in ["hot", "out"]: return
	var q: People.Person = e.q; e.st = "hot"; q.kind = "foe"; q.wait = false; q.way = []; q.cool = .9; q.weapon = "pistol" if p.n or mode == "loud" else "bat"; q.sit = 0; q.stop = 0; q.hands = 0; game.law.say(q, ["거기 누구야! 꼼짝 마!", "총 버려!", "침입자다!"].pick_random())
	if mode == "sneak" and radio.is_empty() and alarm < 0: radio = {t = 6.0, e = e}; game.hud.toast("경비가 무전기를 꺼냈어요. 6초 안에 쓰러뜨리세요"); Sfx.play("star", .7)
func threat(q: People.Person) -> void: # 겨누며 으르기
	if mode == "visit" and game.fight.weapon == "fist" and game.law.level() < 2: game.law.say(q, "네? 손님, 뭐라고 하셨어요?"); sus = minf(.95, sus + .35); return
	if mode == "visit": loud()
	calm = minf(1, calm + .3); q.hands = 1e9; q.stop = 1e9
	if q == _seen.get("boss"): _tell()
	else: game.law.say(q, "번호는 지점장님만 알아요!" if not code else "하라는 대로 할게요!")
func _tell() -> void: if not code: code = true; calm = minf(1, calm + .2); game.law.say(_seen.boss, "마, 말할게요! 번호는 %04d이에요!" % (randi() % 10000)); _seen.boss.say_t = 4.0; _open("staff"); game.hud.toast("금고 번호를 알아냈어요. 금고문에서 누르세요"); Sfx.play("ping", .7)
func ring() -> void:
	if alarm == 0: return
	alarm = 0; radio = {}; var was := mode; mode = "loud"; if was == "visit": game.law.shame(2)
	game.job = {own = true}; if was == "sneak": for e in men: if e.st != "out": _hot(e)
	if not masked: game.law.learn(cams)
	game.law.add(maxf(0, [3.0, 3.0, 4.0][p.n] - game.heat)); game.law.post("rob"); game.last_seen = p.at; wave = [36.0, 30.0, 25.0][p.n]; Sfx.play("busding", 1.0); Sfx.play("busding", 1.0, 1.5); game.hud.toast("경보가 울렸어요! %d초 뒤 경찰이 들이닥쳐요" % int(wave))
## 카메라를 때리거나 쏘았을 때
func smash(x: float, z: float, r: float) -> void:
	for e in eyes: if not e.dead and e.at.distance_to(Vector2(x, z)) < r: _kill(e)
func shot(o: Vector2, f: Vector2) -> void: for e in eyes: var d: Vector2 = e.at - o; if not e.dead and d.length() < 14 and absf(f.angle_to(d)) < .06: _kill(e); return
func _kill(e: Dictionary) -> void:
	e.dead = true; e.k = 0.0; e.node.rotation.x = .5; Sfx.play("glass", .5, 1.4); if mode == "sneak": noise = 1.2
	for q in 6: game.puff(Vector3(e.at.x, Rooms.FLOOR + e.y, e.at.y), Vector3(randf() - .5, randf() * .3, randf() - .5) * 4, .1, 0, .3, Color(3, 2, .8))

# ---------- 매 프레임 ----------
func tick(dt: float) -> void: # 방 밖에서도 돈다
	haul.tick(dt)
	_said -= dt
	if saved > 0 and game.clock - saved_t >= 24.0: var d := floorf((game.clock - saved_t) / 24.0); saved_t += d * 24.0; saved += minf(saved * .004 * d, 400.0 * d)
	if p == null: _outside(dt)
func run(dt: float) -> void: # 은행 안에서 (rooms.tick이 부른다)
	if not p: return
	_t += dt; var me: People.Person = game.me; var at := me2(); game.homes._link(2)
	if mode == "visit": game.rooms._flow(dt)
	noise = maxf(0, noise - dt * .22); if me.speed > 2.4: noise = minf(1.2, noise + dt * (.5 if me.speed < 4 else 1.15))
	_act(dt); _eyes(dt); if p == null: return
	for e in men: _man(e, dt)
	if radio.size():
		radio.t -= dt; var up := men.any(func(e): return e.st == "hot" and not e.q.ko and e.q.hands <= 0 and (radio.e.is_empty() or radio.e == e))
		if not up:
			radio = {}; if alarm < 0: game.hud.toast("무전을 막았어요")
		elif radio.t <= 0: ring(); game.hud.toast("경비가 무전을 쳤어요! 경찰이 와요")
	if alarm > 0:
		alarm -= dt; if alarm <= 0: alarm = -1; ring()
	if late < INF: late -= dt; if late <= 0: late = INF; _open("staff"); radio = {t = 10.0, e = {}} if alarm < 0 else {}; for e in men: if e.st == "desk": _hot(e)
	for e in _join: e[1] -= dt; if e[1] <= 0: _bring(e[0], p.door + Vector2(randf() - .5, randf() - .5) * .6); if _said <= 0: _said = 5.0; game.crew._say(e[0], "fight")
	_join = _join.filter(func(e): return e[1] > 0)
	if mode == "loud": _people(dt); _police(dt)
	_vault(dt); _take_t(dt)
func _act(dt: float) -> void:
	if act == "": return
	var c := can()
	if c != act and not (act == "plant" and c == "vault") or game.me.speed > 2.6: act = ""; act_p = 0; return
	var ln: float = {gate = .5, staff = 2.4 if mode == "loud" and not code else .6, fix = 2.0, cams = 3.2, boss = 1.4, desk = 4.0, plant = 3.0, s_cam = 3.0, s_vault = 3.4, s_guard = 3.0}.get(act, 1.0 if act.begins_with("cash") else 2.4)
	act_p += dt / ln; if act_p < 1: return
	var a := act; act = ""; act_p = 0
	if a.begins_with("s_"): _learn(p.n, a.substr(2)); return
	if a.begins_with("cash"): _grab(int(a)); return
	if a.begins_with("till"): spent[a] = 1; var n: int = randi_range(120, 260) * (p.n + 1); spent.till = spent.get("till", 0) + n; Sfx.play("coin"); game.hud.toast("서랍에서 $%s 챙겼어요" % game.hud.won(n)); return
	match a:
		"gate", "staff": _open(a); if mode == "loud" and a == "staff": Sfx.play("bump", .9, .8)
		"fix": drill.jam = false; drill.next = drill.k + randf_range(.25, .4); Sfx.play("ping", .5)
		"cams": cams = false; for e in eyes: e.k = 0.0; Sfx.play("ping", .6); game.hud.toast("카메라를 모두 껐어요")
		"boss": _tell()
		"desk": spent.desk = 1; code = true; Sfx.play("ping", .6); game.hud.toast("수첩에 금고 번호가 적혀 있어요")
		"plant": kit.boom -= 1; fuse = 4.0; Sfx.play("ping", .8, 1.6); game.hud.toast("4초! 물러서세요")
func _grab(i: int) -> void:
	if cash[i] == null: return
	cash[i].queue_free(); cash[i] = null; got += 1; Sfx.play("cloth", .8); Sfx.play("coin", .35)
	if i == dye: _dye()
	if got == cap(): game.hud.toast("가방이 가득 찼어요" + ("" if cap() > 6 else ". 큰 돈가방은 장물 창고에서 팔아요"))
func _dye() -> void:
	dyed = true; Sfx.play("burst", .7, 1.4); game.law.learn(true); game.hud.toast("염색 폭탄이 터졌어요! 돈이 물들어 값이 떨어져요")
	for q in 16: game.puff(Vector3(game.px, Rooms.FLOOR + 1.2, game.pz), Vector3(randf() - .5, randf() * .6, randf() - .5) * 3, .3, 1.4, 1.2, Color(.8, .06, .1, .7))
func aim_at(i: int, t: float) -> float: return eyes[i].base + sin(t * (.5 + .07 * i) + i * 1.9) * eyes[i].arc
func _eyes(dt: float) -> void:
	var on := false; var lit: bool = knows("cam") and mode != "loud"
	for i in eyes.size():
		var e: Dictionary = eyes[i]; if not cams or e.dead: cones[i].visible = false; continue
		e.yaw = aim_at(i, _t); e.node.rotation.y = e.yaw - atan2(-p.axis.x, -p.axis.y); cones[i].visible = lit; cones[i].rotation.y = e.yaw
		var d: Vector2 = me2() - e.at; var see: bool = d.length() < 6.6 and absf(angle_difference(e.yaw, atan2(d.x, d.y))) < .31 and game.homes.clear(e.at, me2())
		if mode == "loud": if see and not masked and not _seen.has("cam"): _seen.cam = 1; game.law.known.wear = {k = game.law.wear_key(), t = 240.0}; game.hud.toast("카메라에 얼굴이 찍혔어요. 나간 뒤 옷을 갈아입으세요")
		if mode != "sneak": continue
		e.k = clampf(e.k + dt * ([.75, .95, 1.2][p.n] if see else -.5), 0, 1); if see: on = true
		(cones[i].material_override as StandardMaterial3D).albedo_color = Color(1, .85, .4, .16).lerp(Color(1, .15, .1, .34), e.k)
		if e.k >= 1: ring(); game.hud.toast("카메라에 잡혔어요! 경찰이 와요"); return
	_seen.eye = on
func eye(q: People.Person, far := 9.0) -> bool:
	if q.ko or q.down > 0: return false
	var a := Vector2(q.x, q.z); var d := me2() - a; var l := d.length(); if l < 1.0: return true
	return l < far and absf(angle_difference(q.yaw, atan2(d.x, d.y))) < .8 and game.homes.clear(a, me2(), 0.0, .95 if game.me.duck > .4 else 1.45) # 몸을 낮추면 낮은 가구에도 가린다
func _man(e: Dictionary, dt: float) -> void:
	var q: People.Person = e.q; if e.st == "out": return
	if q.gone or q.ko: e.st = "out"; return
	var at := Vector2(q.x, q.z); var l := at.distance_to(me2())
	if e.st == "hot": return
	if q.hp < e.hp: e.hp = q.hp; if mode == "visit": loud()
	else: _hot(e); return
	if mode == "visit": # 낮의 경비: 가끔 고개를 돌리고, 너무 살피는 손님을 의심한다
		if e.st != "door": return
		e.t -= dt; if e.t < 0: e.t = randf_range(3.0, 5.5); e.face = atan2(p.axis.x, p.axis.y) + [0.0, 1.5, -1.5, PI][randi() % 4]
		if e.has("face"): q.yaw = lerp_angle(q.yaw, e.face, minf(1, 3 * dt))
		var bad := act.begins_with("s_") and eye(q, 11.0); sus = clampf(sus + dt * (.36 if bad else -.02), 0, 1)
		if bad and sus > .45 and not _seen.has("warn"): _seen.warn = 1; game.law.say(q, "손님, 뭘 그렇게 보세요?"); q.say_t = 3.0
		if sus >= 1: sus = 0.0; game.law.say(q, "나가 주세요."); game.hud.toast("경비가 의심해서 내보냈어요. 경비가 다른 곳을 볼 때 살피세요"); act = ""; _kick = true
		return
	# 밤의 경비
	var see := eye(q, 8.5); var slow: bool = game.me.speed < 2.3; e.k = clampf(e.k + dt * ((2.4 if l < 2.6 else 1.15 if l < 5.5 else .6) * (.75 if slow else 1.3) if see else -.22), 0, 1.1)
	if e.k >= 1: _hot(e); return
	for o in men: if o.st == "out" and o != e and not o.has("found"): var v := Vector2(o.q.x, o.q.z); var d := v - at; if d.length() < 6.5 and absf(angle_difference(q.yaw, atan2(d.x, d.y))) < .8 and game.homes.clear(at, v): o.found = 1; _hot(e); game.hud.toast("쓰러진 경비를 봤어요!"); return
	var hear := noise > .62 and at.distance_to(me2()) < 5.0 + noise * 9.0
	if hear and not e.has("ear") and e.st != "desk" or hear and noise > 1.0 and not e.has("ear"): e.ear = 6.0; q.sit = 0; q.way = game.homes.path(at, me2()); game.law.say(q, ["무슨 소리지?", "거기 누구 있어?"].pick_random()); q.say_t = 2.6; e.t = 3.0; return
	if e.has("ear"): e.ear -= dt; if e.ear < 0: e.erase("ear")
	if q.way.size(): return
	e.t -= dt; q.yaw += sin(_t * 1.7 + e.i) * dt * .9
	if e.t > 0: return
	if e.st == "desk":
		if at.distance_to(p.post[0]) > .6: q.way = game.homes.path(at, p.post[0]) + [atan2(-p.axis.x, -p.axis.y)]
		e.t = 6.0; return
	var B: Array = p.beat if e.st == "beat" else p.beat2; e.i = (e.i + 1) % B.size(); e.t = randf_range(1.6, 3.2); q.way = game.homes.path(at, B[e.i])
var _kick := false
func _people(dt: float) -> void: # 붙잡힌 사람들의 겁이 풀리면 누군가 단추를 누른다
	if alarm >= 0: return
	var l := me2().distance_to(w(0, 4.0)); var watch := 0; for k in game.crew.body: if _role(k) == "watch": watch += 1
	var aim: bool = game.me.aim and l < 10; calm = clampf(calm + dt * (.10 if aim else -(.016 if watch else .03 if l < 9 else .055) * (.7 if pal("deal") else 1.0)), 0, 1)
	if game.rooms._ran and is_instance_valid(game.rooms._ran):
		var r: People.Person = game.rooms._ran
		if r.gone: game.rooms._ran = null; alarm = 8.0; game.hud.toast("달아난 손님이 신고하고 있어요!"); return
		elif game.me.aim and me2().distance_to(Vector2(r.x, r.z)) < 6 or watch: r.way = []; r.hands = 1e9; r.stop = 1e9; game.rooms._ran = null
	if calm <= 0 and men.is_empty() == false:
		var T: Array = game.people.list.filter(func(q): return q.inside and q.kind == "clerk" and not q.ko); if T.is_empty(): calm = .5; return
		alarm = 5.0; game.law.say(T.pick_random(), "(책상 밑 단추를 눌렀다)"); game.hud.toast("은행원이 경보를 눌렀어요! 5초 뒤에 울려요")
func cops() -> Array: return game.homes._cops()
func _police(dt: float) -> void:
	if alarm != 0 or wave == INF: return
	wave -= dt; if wave > 0: return
	var c := cops(); var most := mini(2 + p.n, 4)
	if c.size() >= most: wave = 3.0; return
	if fposmod(waves, 1.0) == 0 and waves > 0 and waves % 3 == 0 and game.stars < [4, 4, 5][p.n]: game.law.add(1.0)
	waves += 1; wave = [24.0, 20.0, 17.0][p.n]; Sfx.play("bump", .9, .8); if waves == 1: game.hud.toast("경찰이 들어왔어요!")
	for i in mini(2 + int(p.n == 2), most - c.size()):
		var q: People.Person = game.rooms._person("cop", game.rooms.w(p, (i - .5) * .9, .1 + i * .3), atan2(-p.axis.x, -p.axis.y)); q.car = null; q.sq = {last = me2(), todo = [], path = [], wait = i * .5}
func _vault(dt: float) -> void:
	var V := Vector3(p.vault.x, Rooms.FLOOR + 1.1, p.vault.y)
	if lock > 0: lock -= dt; if hub: hub.rotate_object_local(Vector3(p.axis.x, 0, p.axis.y), dt * .4); if lock <= 0: _open("vault"); game.hud.toast("시간 잠금이 풀렸어요. 금고가 열려요")
	if drill.size() and not opened("vault") and not drill.jam:
		drill.k += dt / _drill_for(); noise = maxf(noise, .85) if mode == "sneak" else noise; drill.t -= dt; if drill.t <= 0: drill.t = .22; Sfx.at("saw", V, .35, 1.3, 6); game.puff(V, Vector3(p.axis.x, .5, p.axis.y) * (1 + randf()) + Vector3(randf() - .5, randf(), randf() - .5) * 2, .035, 0, .35, Color(3, 1.8, .6))
		if drill.k >= 1: drill = {}; _rig.queue_free(); _rig = null; _open("vault"); Sfx.play("parry", .7); game.hud.toast("뚫었어요. 금고가 열려요")
		elif drill.k > drill.next: drill.jam = true; drill.wait = 3.0; Sfx.play("fail", .6, .8); game.hud.toast("드릴이 걸렸어요" + ("" if not pal("fix") else ". 부하가 고치고 있어요"))
	elif drill.get("jam", false) and pal("fix"): drill.wait -= dt; if drill.wait <= 0: drill.jam = false; drill.next = drill.k + randf_range(.3, .5)
	if dial.size(): dial.t += dt * (.55 + .13 * dial.i + .06 * p.n); if me2().distance_to(p.vault) > 1.6 or game.me.speed > 1.5 or mode == "loud": dial = {}
	if fuse > 0:
		var was := fuse; fuse -= dt; if ceilf(was * 2) != ceilf(fuse * 2): Sfx.play("ping", .5, 2.0)
		if fuse <= 0: _blast(V)
	if open_t >= 0 and open_t < 1:
		var sp := 1.0 / (.5 if burned else 2.4); open_t = minf(1, open_t + dt * sp); doors.vault.rotation.y = -p.m * 1.85 * smoothstep(0, 1, open_t); if not burned and hub: hub.rotate_object_local(Vector3(p.axis.x, 0, p.axis.y), dt * 3 * (1 - open_t)); if open_t >= 1: Sfx.at("bump", V, .6, .6)
func _blast(V: Vector3) -> void:
	burned = 2; for i in [4, 9]: if cash[i] != null: cash[i].queue_free(); cash[i] = null
	_open("vault"); Sfx.play("crunch"); Sfx.play("burst", 1.0, .6); game.shake = 1.3; Sfx.buzz(200, 1.0); var l := me2().distance_to(p.vault); if l < 4.0: game.harm(75 * (1 - l / 4.4)); if l < 2.6: game.people.knock(game.me, 0, 0, .5); game.me.down = 1.2
	game.grime.blast(V, 6.0)
	for q in 26: game.puff(V, Vector3(randf() - .5, randf() * .7, randf() - .5) * 8 + Vector3(p.axis.x, 0, p.axis.y) * 3, randf_range(.4, 1.1), 2.4, randf_range(.6, 1.6), Color(3, 1.4, .4, .9) if q < 9 else Color(.35, .34, .33, .6))
	for e in men: if e.st != "out" and Vector2(e.q.x, e.q.z).distance_to(p.vault) < 3.5: game.fight.knock_out(e.q, Vector2.ZERO)
	if mode == "sneak": for e in men: _hot(e)
	if alarm != 0: ring()

# ---------- 부하 ----------
func _role(k: String) -> String:
	var q = game.crew.body.get(k); if q == null or not q.inside or q.ko: return ""
	if mode == "sneak": return "bag" if opened("vault") and hand.get(k, 0) < HAND else "follow"
	var s: String = game.crew.spec(k)[1]; if s == "fix" and drill.size(): return "drill"
	if opened("vault") and hand.get(k, 0) < HAND and _any(): return "bag"
	return "watch" if s in ["fist", "gun", "deal"] and alarm < 0 else "follow"
func _any() -> bool: return range(STACKS).any(func(i): return cash[i] != null and not (i == dye and knows("vault")))
## 은행 안의 부하 한 걸음 (crew.act가 부른다)
func mate(q: People.Person, k: String, dt: float) -> void:
	var at := Vector2(q.x, q.z); var t: People.Person = null; var r := 13.0
	for o: People.Person in game.people.list:
		if not o.inside or o.ko or o.down > .8 or not (o.kind == "foe" and not o.wait or o.kind == "cop" and mode == "loud"): continue
		var l := Vector2(o.x, o.z).distance_to(at); if l < r and game.homes.clear(at, Vector2(o.x, o.z)): r = l; t = o
	if t: game.crew._fight(q, k, t, dt); return
	q.stance = 0; q.aim = false; q.weapon = "fist"; if q.hp < q.maxhp: q.hp = minf(q.maxhp, q.hp + 4 * dt)
	var role := _role(k); var i: int = game.crew.body.keys().find(k); var to := me2(); var stop := 1.7 + i * .5
	match role:
		"watch": to = w([-2.6, 3.0, .2][i % 3], [3.6, 4.6, 1.6][i % 3]); stop = .4; q.weapon = game.crew.spec(k)[6]; q.stance = 1 if at.distance_to(to) < 1 else 0
		"drill": to = w(4.0, 9.7); stop = .5
		"bag":
			if not _take.has(k): var j := _free_pile(at); if j < 0: role = "follow"
			else: _take[k] = j
			if _take.has(k): to = p.spots[_take[k]][2]; stop = .55; if at.distance_to(to) < .8: q.set_meta("bag", q.get_meta("bag", 0.0) + dt); if q.get_meta("bag") > 1.5: q.set_meta("bag", 0.0); var j: int = _take[k]; _take.erase(k); if cash[j] != null: cash[j].queue_free(); cash[j] = null; hand[k] = hand.get(k, 0) + 1; Sfx.at("cloth", Vector3(q.x, Rooms.FLOOR + 1, q.z), .7); if j == dye: _dye()
	var l := at.distance_to(to)
	if l > stop + (.6 if q.did != "go" and role == "follow" else 0.0): q.did = "go"; _go(q, k, to, (maxf(game.me.speed + .4, 1.5) if role == "follow" and l < 4 else 4.4) if mode == "loud" else clampf(game.me.speed + .3, 1.3, 2.2), dt)
	else:
		q.did = ""; q.speed = 0; var f := to
		if role == "watch": f = w(0, 6.0)
		elif role == "drill": f = p.vault
		elif role == "bag" and _take.has(k): f = p.spots[_take[k]][0]
		else: return
		q.yaw = lerp_angle(q.yaw, atan2(f.x - at.x, f.y - at.y), minf(1, 5 * dt))
func _free_pile(at: Vector2) -> int: # 남이 고르지 않은 가장 가까운 다발
	return _pile(at, 30.0)
func _take_t(_dt: float) -> void:
	for k in _take.keys(): if cash[_take[k]] == null or not game.crew.body.has(k): _take.erase(k)
	if _kick: _kick = false; var q: Dictionary = p; game.rooms.leave(); note_(q.n)
func _go(q: People.Person, k: String, to: Vector2, sp: float, dt: float) -> void:
	var W: Dictionary = _way.get(k, {}); if W.is_empty() or W.t < 0 or W.to.distance_to(to) > .8 and W.t < .5: W = {to = to, t = 1.2, l = game.homes.path(Vector2(q.x, q.z), to)}; _way[k] = W
	W.t -= dt; if W.l.size() and game.homes._step(q, W.l, sp, dt): W.l.pop_front()

# ---------- 가게 화면: 장물 창고와 은행 창구 ----------
func shop(S: Shops) -> Array:
	var o := []; if S.tab == "truck": return haul.shop(S)
	if S.cur.k == "bank":
		if S.tab == "in": for n: int in [500, 5000, -1]: var v: int = game.cash if n < 0 else n; o.append({n = "모두 맡기기" if n < 0 else "$%s 맡기기" % game.hud.won(n), d = "쓰러지거나 잡혀도 맡긴 돈은 그대로예요", p = -1, f = _put.bind(v, S)})
		else: for n: int in [500, 5000, -1]: var v: int = int(saved) if n < 0 else n; o.append({n = "모두 찾기" if n < 0 else "$%s 찾기" % game.hud.won(n), d = "하루에 0.4%씩 이자가 붙어요", p = -1, f = _put.bind(-v, S)})
		o.push_front({n = "맡긴 돈  $%s" % game.hud.won(int(saved)), d = "이자는 하루에 많아야 $400", p = -1, f = func(): pass}); return o
	if S.tab == "gear":
		for g in GEAR:
			var one: bool = g[0] in ["boom", "ride", "spike"]; var n: int = kit.get(g[0], 0); o.append({n = g[1] + (" ×%d" % n if n > 1 else ""), d = g[3], p = -1 if n and (not one or g[0] == "ride" or n > 2) else g[2], on = n > 0, f = func(): if (not n or g[0] in ["boom", "spike"]) and n < 3 and S.pay(g[2]): kit[g[0]] = n + 1})
		return o
	for q in list():
		var r := note_(q.n); var L: Array = Bank.LIST[q.n]; var left := SEE.keys().filter(func(k): return not r.see.has(k)).map(func(k): return SEE[k]); var d := "%d시간 뒤에 다시 열어요" % ceili(r.last + REST - game.clock) if resting(q.n) else "살필 것: " + ", ".join(left) if left.size() else "모두 살폈어요. 밤에 뒷문, 낮에 정문"
		o.append({n = "%s  %s  $%s" % [Rank.stars(q.n + 2), L[0], game.hud.won(L[3])], d = d, p = -1, on = game.way_pt != null and game.way_pt.distance_to(q.at) < 3, f = _aim.bind(q, S)})
	var c := with_me().map(func(k): return game.crew.spec(k)[0]); o.append({n = "함께 갈 부하  %d명" % c.size(), d = ", ".join(c) + ". 몫은 한 사람에 10%" if c.size() else "술집에서 부하를 구하면 돈을 더 들고 나와요", p = -1, f = func(): pass}); return o
func _aim(q: Dictionary, S: Shops) -> void: game.way_pt = q.at; S.note = "지도에 표시했어요. 낮 9시부터 5시까지는 손님으로 들어갈 수 있어요"; Sfx.play("coin", .6)
func _put(v: int, S: Shops) -> void:
	v = mini(v, game.cash) if v > 0 else -mini(-v, int(saved)); if v == 0: S.note = "맡길 돈이 없어요" if S.tab == "in" else "찾을 돈이 없어요"; return
	if saved < 1: saved_t = game.clock
	saved += v; game.cash -= v; Sfx.play("coin"); S.note = "맡긴 돈 $%s" % game.hud.won(int(saved))

# ---------- 화면 ----------
func bar() -> Array: ## [글, 정도, 빨강인가]
	if _pick >= 0: return ["뒷문 따는 중", _pick]
	if _peek > 0: return ["뒷문 살피는 중", 1 - _peek / 2.6]
	if not p: return haul.bar()
	if act != "": return [{gate = "넘는 중", staff = "문 여는 중", fix = "드릴 푸는 중", cams = "카메라 끄는 중", boss = "번호 묻는 중", desk = "뒤지는 중", plant = "폭약 붙이는 중", s_cam = "카메라 살피는 중", s_vault = "금고문 살피는 중", s_guard = "경비 살피는 중"}.get(act, "담는 중"), act_p]
	if fuse > 0: return ["폭발 %d" % ceili(fuse), fuse / 4]
	if drill.size() and not opened("vault"): return ["드릴이 걸렸어요" if drill.jam else "금고 뚫는 중 %d%%" % int(drill.k * 100), drill.k, drill.jam]
	if lock > 0: return ["시간 잠금 %d초" % ceili(lock), 1 - lock / _lock_for()]
	if mode == "visit" and sus > .05: return ["경비의 의심", sus, sus > .6]
	if mode == "sneak" and noise > .15: return ["소리", noise, noise > .6]
	return []
func draw(h: Hud) -> void:
	if not p or h.shop or h.menu: return
	var s := h.sz()
	if mode != "visit":
		var a := "경찰 도착까지 %d초" % ceili(wave) if alarm == 0 and waves == 0 else "경찰이 안에 있어요" if alarm == 0 else "경보까지 %d초" % ceili(alarm) if alarm > 0 else "무전까지 %d초" % ceili(radio.t) if radio.size() else "아무도 몰라요" if mode == "sneak" else "사람들이 얌전해요" if calm > .4 else "사람들이 술렁여요"
		var t := "%s  ·  가방 %d/%d%s  ·  $%s" % [a, got, cap(), "  ·  부하 %d" % (hands() - got) if hands() > got else "", h.won(int(hands() * value() * (.65 if dyed else 1.0)) + int(spent.get("till", 0)))]; var wd := h.txt.get_string_size(t, 0, -1, 22).x + 44
		h._box(Rect2(s.x / 2 - wd / 2, h.ins.y + 4, wd, 44), Color(h.INK, .72), 22); h._t(h.txt, Vector2(s.x / 2, h.ins.y + 34), t, 22, h.RED if alarm >= 0 or radio.size() or mode == "loud" and calm < .3 else h.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	for e in men: # 경비의 눈치와, 살펴 두었으면 벽 너머의 자리
		var q: People.Person = e.q; if e.st == "out" or mode == "visit" or q.hidden: continue
		var v := Vector3(q.x, q.y + 2.1, q.z); if game.cam.is_position_behind(v): continue
		var c: Vector2 = game.cam.unproject_position(v); var see: bool = game.homes.clear(Vector2(q.x, q.z), me2()); if not see and not knows("guard"): continue
		var k: float = 1.0 if e.st == "hot" else e.k; h.disc(c, 13, Color(h.INK, .7), true, -1, true); if k > .02: h.ring(c, 13, -PI / 2, -PI / 2 + TAU * minf(k, 1), 24, h.RED if k > .6 else h.SUNC, 4, true)
		h._t(h.txt, c + Vector2(0, 7), "!" if e.st == "hot" else "?" if k > .02 else "·", 20, h.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if dial.size():
		var y := s.y * .60; var x := s.x / 2 - 170; h._box(Rect2(x - 10, y - 46, 360, 84), Color(h.INK, .72), 16); h._box(Rect2(x, y, 340, 16), Color(h.PAPER, .2), 8); var wd := .115 if knows("vault") else .08; h._box(Rect2(x + (dial.z - wd) * 340, y, wd * 680, 16), h.TEAL, 6); h._box(Rect2(x + pingpong(dial.t, 1.0) * 340 - 3, y - 8, 6, 32), h.PAPER, 3)
		h._t(h.txt, Vector2(s.x / 2, y - 18), "금고 번호 %d/%d" % [dial.i, dial.n], 21, h.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)

# ---------- 저장 ----------
func pack() -> Dictionary: var c := carry.duplicate(); c.erase("car"); return {rec = rec, kit = kit, carry = c, saved = saved, saved_t = saved_t, truck = haul.pack()}
func unpack(d: Dictionary) -> void:
	rec = {}; kit = {}; carry = {}; masked = false; saved = maxf(0, float(d.get("saved", 0))); saved_t = float(d.get("saved_t", game.clock)); var r: Dictionary = d.get("rec", {}); for id in r: rec[str(id)] = {see = r[id].get("see", {}), last = float(r[id].get("last", -1e6)), n = int(r[id].get("n", 0)), best = int(r[id].get("best", 0))}
	haul.unpack(d.get("truck", {}))
	var k: Dictionary = d.get("kit", {}); for g in k: kit[str(g)] = int(k[g])
	var c: Dictionary = d.get("carry", {}); if c.has("sum") and int(c.get("n", -1)) in [0, 1, 2, 3]: carry = {n = int(c.n), sum = int(c.sum), ghost = bool(c.get("ghost", false)), who = c.get("who", []), own = int(c.get("own", 0))}
