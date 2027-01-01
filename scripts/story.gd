class_name Story
extends Node3D
## 미션의 틀: 순서, 대화 화면, 전화, 중간부터 다시 하기, 보상과 기록. 내용은 plot.gd에 있다.
## game.active는 지금 하는 미션의 번호(-1이면 없음), game.mi는 다음에 할 미션의 번호다. 목록이 비면 아무 일도 하지 않는다

const TALK_R := 3.2; const SEE := 15.0; const CONE := .68 ## 말을 걸 수 있는 거리, 경비가 보는 거리와 반각
var game; var list := []; var P := {}
var done := {}; var heard := {} ## 끝낸 미션 id -> {n 횟수, t 가장 빠른 시간, b [이룬 도전]}, 들은 전화
var bi := -1; var b := {}; var st := {}; var t := 0.0; var again := false ## 지금 할 일의 번호와 내용, 그 일의 진행, 걸린 시간, 다시 하는 미션인가
var cast := {}; var rides := {}; var men: Array[People.Person] = []; var watch := []; var guns := []; var alarm := false; var lost := {}; var flags := {}; var sets := []; var sec := {}
var cp := {}; var pend := {}; var ask := {}; var talk := {}; var ph := {}; var phone := []; var ring_t := 9.0; var ty := -999.0; var near_it := false
var _kit: Node3D; var _cols := []; var _lamps: Array[City.Prop] = []; var _ver := -1; var _item: Node3D; var _back := true; var _old: Array[People.Person] = []; var _call := []; var _bonus := []

func setup(g) -> void:
	game = g; list = Plot.all(); game.missions = list
	if list.is_empty(): return
	P = Plot.places(g); for m: Dictionary in list: m.at = pos(m.at)

func on() -> bool: return game.active >= 0
func held() -> bool: return not talk.is_empty() or not ask.is_empty() ## 조작을 멈추고 듣거나 고르는 중
func m_() -> Dictionary: return list[game.active] if on() else {}
func mood() -> String: ## 지금 어울리는 긴장 음악. 대화에서는 말이 날카로워진 때부터
	if not on() or game.state != "play": return ""
	if talk.size(): return "talk" if b.lines.slice(0, talk.i + 1).any(func(l): return l[2] in ["angry", "fear", "shock"]) else ""
	if alarm or guns.any(func(q): return not q.p.ko) or b.get("k", "") in ["fight", "chase"] or st.has("cars"): return "chase"
	return "sneak" if watch.size() or b.get("k", "") == "tail" else ""
func pos(v) -> Vector2:
	if v is Vector2: return v
	if cast.has(v): return Vector2(cast[v].x, cast[v].z)
	if (v as String).begins_with("top"): var r := roof(int(v)); return _open_spot(r) if r.size() else Plot.ROOFS[int(v)]
	if v.begins_with("roof"): return Plot.ROOFS[int(v)]
	if v == "trunk": return trunk()
	return P[v]
func wet() -> bool: return b.has("wet") and game.car != null and Rides.boat(game.car) or on() and not game.car and (b.get("k", "") in ["grab", "roof", "down"] or game.target != null and Vector2(game.px, game.pz).distance_to(game.target) < 70) ## 물길과 가까운 걸음은 도로로 안내하지 않는다
func ringing() -> bool: return heard.has(list[game.mi].id) ## 다음 미션의 전화를 받았나
func name_(k: String) -> String: return Plot.WHO[k].n

# ---------- 저장 ----------
func pack() -> Dictionary: return {done = done, heard = heard, cp = cp if on() else pend}
func unpack(d: Dictionary) -> void:
	done = d.get("done", {}); heard = d.get("heard", {}); pend = {}; var c: Dictionary = d.get("cp", {}); if c.has("id") and list.any(func(m): return m.id == c.id): pend = c
	game.mi = 0; while game.mi < list.size() and done.has(list[game.mi].id): game.mi += 1
func fresh() -> void: quit(); done = {}; heard = {}; pend = {}; ring_t = 9.0; game.mi = 0; host()
## 게임을 다시 켰을 때, 하다 만 미션이 있으면 묻는다
func resume() -> void:
	if pend.is_empty(): return
	var i := list.find_custom(func(m): return m.id == pend.id); if i < 0: pend = {}; return
	put_ask(list[i].name, "하던 미션이 있어요. 이어서 할까요?", [["이어서 하기", _load], ["나중에 하기", func(): pend = {}; game.save()]], SUN)
const SUN := Color("#ffc22e")
## 처음 시작: 돌아다니며 헤매지 않게 첫 미션 앞에서 바로 연다
func opening() -> void:
	if list.is_empty() or done.size() or on() or not pend.is_empty(): return
	var at: Vector2 = list[0].at; var o: Vector2 = P.get("back0_out", Vector2(0, 1)); var v := at + o * 2.4
	if City.solid_at(v.x, v.y, City.ground(v.x, v.y) + 1.0): v = at + Vector2(1.8, 1.8)
	game.respawn(v); game.me.yaw = atan2(at.x - v.x, at.y - v.y); game.cam_yaw = game.me.yaw; heard[list[0].id] = 1; game.hud._toast_t = 0; begin(0)
func _load() -> void: cp = pend; pend = {}; restore()

# ---------- 시작과 끝 ----------
func host() -> void: ## 다음 미션을 줄 사람을 세워 둔다
	if game.npc: game.npc.gone = true; game.npc = null
	if on() or game.mi >= list.size(): return
	var m: Dictionary = list[game.mi]; game.npc = body(m.giver, m.at); game.npc.wave = false

func body(k: String, at: Vector2, y := -999.0) -> People.Person:
	var w: Dictionary = Plot.WHO[k]; var p: People.Person = game.people.make("npc", at.x, at.y, y); p.long = w.get("fem", false); p.style = w.get("style", "hair"); p.jacket = false; p.bare = false; p.wear = ["", ""]; p.cut = Vector4(clampf(p.seed * .5, 0, .5), 0, 0, 0)
	for q in ["top", "legs", "hair", "skin", "inner"]: if w.has(q): p.set(q, Color(w[q]))
	for q in ["size", "jacket", "job", "old", "specs", "seed"]: if w.has(q): p.set(q, w[q])
	p.beard = w.get("beard", 0.0); p.iris = 0.0; p.cheer = 0.0; p.shades = false; p.hat = ""; p.cap = false; p.carry = ""; p.shape = Vector4((p.seed - .5) * 1.4, (.5 - p.seed), .2, 0); p.safe = true; p.phase0 = p.seed * 6
	if y > -900: p.y = y; p.roof = true
	return p

func begin(i: int, redo := false) -> void:
	if on() or game.jobs.on() or i < 0 or i >= list.size(): return
	if game.npc: game.npc.gone = true; game.npc = null
	game.active = i; again = redo; bi = -1; t = 0; lost = {}; flags = {}; sec = {}; alarm = false; phone = []; ph = {}; sets = []; game.job = {}; game.way_pt = null; var m := m_()
	cast[m.giver] = body(m.giver, m.at)
	if redo: game.respawn(m.at + Vector2(P.get(str(m.get("spot", "")), Vector2(0, 1.8))))
	game.hud.title(m.name); if redo: game.hud._sub = "미션 다시 하기"
	Sfx.play("go"); cp = shot(0); game.save(); next()

var only := false ## 검사용: 놓기만 하고 다음으로 넘어가지 않는다
func next() -> void:
	if only: return
	bi += 1; var B: Array = m_().beats; while bi < B.size() and B[bi].has("on") and not flags.has(B[bi].on): bi += 1
	game.target = null; game.gps = PackedVector2Array(); game.gps_t = 0; ty = -999.0; st = {}; near_it = false; game.hud.objective = ""
	if _item: _item.queue_free(); _item = null
	if bi >= B.size(): finish(); return
	b = B[bi]; if b.has("cp") and _back: cp = shot(bi); game.save()
	_back = true; game.hud.objective = b.get("text", ""); if b.has("tip"): game.hud.toast(b.tip)
	enter()

func finish() -> void:
	game.me.call = 0; game.law.known.clear() # 미션 중의 신고로 끝난 뒤에 쫓기지 않는다
	for p in game.people.list: p.call = 0
	var m := m_(); var got := []; for e: Array in m.bonus: if not lost.has(e[0]) and (e.size() < 3 or t <= e[2]): got.append(e[0])
	var pay: int = m.pay; if again: pay = pay / 4
	pay += int(pay * .25) * got.size(); game.cash += pay; var o: Dictionary = done.get(m.id, {n = 0, t = 1e9, b = []}); o.n += 1; o.t = minf(o.t, t); for k in got: if not o.b.has(k): o.b.append(k)
	done[m.id] = o; if game.active == game.mi: game.mi += 1
	_bonus = m.bonus.map(func(e): return [e[1], got.has(e[0])]); game.hud.passed(m.name, pay); game.hud._title_t = 5.0; Sfx.play("win"); ring_t = 13.0; heard.erase(m.id + "+"); if flags.size(): o.end = flags.keys()[0]
	clear(false); game.save()

func fail(why: String, dead := false) -> void:
	if not on() or ask.size(): return
	Sfx.play("fail"); end_talk(); put_ask("미션 실패", why, [["여기부터 다시 하기", restore], ["그만두기", quit.bind(dead)]], Color("#e8502f"))

func quit(dead := false) -> void:
	if on(): clear(true)
	if dead: game.wake()
	game.save()

## 화면에 물음을 띄우고 게임을 멈춘다. 고르면 pick
func put_ask(a: String, s: String, o: Array, col: Color) -> void: ask = {t = a, s = s, o = o, col = col}; game.hud.touches.clear(); game.hud.stick = Vector2.ZERO; Sfx.quiet(); get_tree().paused = true
func pick(i: int) -> void:
	if ask.is_empty() or i >= ask.o.size(): return
	var f: Callable = ask.o[i][1]; ask = {}; get_tree().paused = false; f.call()

## 미션이 만든 것을 치운다. hard가 아니면 사람은 제 갈 길을 간다
func clear(hard: bool) -> void:
	end_talk(); Sfx.hush(); ph = {}; phone = []; game.hud.line = ""
	for p: People.Person in cast.values() + men + watch.map(func(w): return w.p) + guns.map(func(w): return w.p):
		if hard or p.ko: p.gone = hard
		elif p.y > World.land(p.x, p.z) + 4 or p.kind == "npc": _old.append(p)
		else: _walk_off(p)
	for c: Cars.Car in rides.values():
		c.mission = false; if hard and c != game.car: c.gone = true
		elif c.mode == "flee": c.mode = "traffic"
	cast = {}; rides = {}; men = []; watch = []; guns = []; alarm = false; sets = []; _unset(); if _item: _item.queue_free(); _item = null
	b = {}; bi = -1; game.active = -1; game.target = null; game.timer = -1; ty = -999.0; near_it = false; game.hud.objective = ""; game.gps = PackedVector2Array(); game.job = {}
	host()
func _walk_off(p: People.Person) -> void: p.safe = false; p.kind = "ped"; p.stance = 0; p.aim = false; p.weapon = "fist"; p.tx = p.x; p.tz = p.z; p.act = {}; p.duty = {}; p.roof = false; p.feel = ""

# ---------- 중간 저장 ----------
static func _a(p) -> Array: return [p.x, p.y, p.z, p.yaw]
func shot(i: int) -> Dictionary:
	var F: Fight = game.fight; var s := {id = m_().id, i = i, t = t, again = again, me = _a(game.me), hour = game.hour, w = F.weapon, ammo = F.ammo.duplicate(), mag = F.mag.duplicate(), armor = F.armor, lost = lost.duplicate(), flags = flags.duplicate(), sec = sec.duplicate(), sets = sets.duplicate(), cast = {}, rides = {}, car = "", men = []}
	for k in cast: s.cast[k] = _a(cast[k])
	for k in rides: var c: Cars.Car = rides[k]; if not c.dead and not c.gone: s.rides[k] = [c.type, "#" + c.color.to_html(false)] + _a(c); if c == game.car: s.car = k
	if game.car and s.car == "": s.rides["own"] = [game.car.type, "#" + game.car.color.to_html(false)] + _a(game.car); s.car = "own"
	for p in men: if not p.ko: s.men.append([p.weapon] + _a(p))
	return s

func restore() -> void:
	var s := cp; if s.is_empty(): return
	var i := list.find_custom(func(m): return m.id == s.id); if i < 0: quit(); return
	if on(): clear(true)
	if game.npc: game.npc.gone = true; game.npc = null
	cp = s; game.state = "play"; game.chase.clear(); game.clear_stars(); game.jobs.stop(); game.estate.drop()
	for p: People.Person in game.people.list: if p.kind in ["foe", "cop", "guard"]: p.gone = true
	for c: Cars.Car in game.cars.list: if c.mode == "police": c.gone = true
	game.people.list = game.people.list.filter(func(p): return not p.gone); game.cars.list = game.cars.list.filter(func(c): return not c.gone)
	game.respawn(Vector2(s.me[0], s.me[2])); game.active = i; if game.npc: game.npc.gone = true; game.npc = null
	var me: People.Person = game.me; me.x = s.me[0]; me.z = s.me[2]; me.yaw = s.me[3]; game.px = me.x; game.pz = me.z; game.cam_yaw = me.yaw; me.roof = s.me[1] > World.land(me.x, me.z) + 2; if me.roof: me.y = s.me[1]
	again = s.again; t = s.t; lost = s.lost.duplicate(); flags = s.flags.duplicate(); sec = s.sec.duplicate(); game.hour = s.hour; game._set_env(); var F: Fight = game.fight; F.weapon = s.w if F.owned.has(s.w) else "fist"; F.reload = 0; F.armor = s.armor
	for k in F.ammo: F.ammo[k] = maxi(int(s.ammo.get(k, 0)), 12 if F.owned.has(k) else 0); F.mag[k] = int(s.mag.get(k, 0)) # 총알이 없어 막히지 않게 조금은 채워 준다
	for k in s.sets: _lay(k)
	for k in s.cast: var a: Array = s.cast[k]; var up: bool = a[1] > World.land(a[0], a[2]) + 2; cast[k] = body(k, Vector2(a[0], a[2]), a[1] if up else -999.0); cast[k].yaw = a[3]
	for k in s.rides: var a: Array = s.rides[k]; _room(Vector2(a[2], a[4])); var c: Cars.Car = game.cars.make(a[0], a[2], a[4], a[5], "park", a[1]); c.mission = true; rides[k] = c
	for a in s.men: _man(a[0], Vector2(a[1], a[3]), a[4])
	if s.car != "" and rides.has(s.car): me.x = rides[s.car].x; me.z = rides[s.car].z; game.enter_t = 0; game._enter(rides[s.car]); me.via = {}
	elif City.ground(me.x, me.z, me.y) < World.SEA - 1.5: game.moves.enter_water(me)
	if rides.has("own"): rides.own.mission = false; rides.erase("own")
	bi = int(s.i) - 1; _back = false; game.hud._title_t = 0; next()

func _room(v: Vector2) -> void: ## 차를 놓을 자리를 비운다
	for c: Cars.Car in game.cars.list: if c != game.car and Vector2(c.x - v.x, c.z - v.y).length() < 6.5: c.gone = true
	game.cars.list = game.cars.list.filter(func(c): return not c.gone)

# ---------- 할 일 시작 ----------
func enter() -> void:
	match b.k:
		"talk": if b.has("now"): start_talk()
		"call":
			for s: String in b.lines: phone.append([b.from, s])
			if not b.has("hold"): next()
		"cast":
			for e: Array in b.who: if cast.has(e[0]): cast[e[0]].gone = true
			for e: Array in b.who: var up: bool = e[1] is String and e[1].begins_with("top"); var r := roof(int(e[1])) if up else {}; cast[e[0]] = body(e[0], pos(e[1]), r.k.h if r.size() else -999.0); _face(cast[e[0]], Vector2(game.px, game.pz))
			next()
		"gone":
			for k: String in b.who:
				if not cast.has(k): continue
				var p: People.Person = cast[k]; cast.erase(k)
				if p.y > World.land(p.x, p.z) + 4: _old.append(p); p.hands = 1e6; p.act = {} # 옥상에서는 손을 들고 그 자리에 남는다
				else: _walk_off(p)
			if b.has("men"):
				for p in men: _walk_off(p)
				men = []
			next()
		"car":
			var q := [pos(b.at), P.berth_yaw] if b.at == "berth" else Town.curb(pos(b.at)); _room(q[0]); var c: Cars.Car = game.cars.make(b.type, q[0].x, q[0].y, q[1], "park", b.col); c.mission = true; c.spec = c.spec.duplicate(); c.spec.hp *= 1.5; c.hp = c.spec.hp; rides[b.key] = c
		"give": game.fight.give(b.w, b.n); game.hud.toast("%s 받음" % Fight.WEAPONS[b.w].name); next()
		"hour": game.hour = b.h; game._set_env(); game.hud.fade = 2.6; game.hud.toast(b.text); next()
		"set": _lay(b.id); next()
		"watch":
			alarm = false; for e: Array in b.men: var w: Array = e[1]; var p := _man(e[0], w[0], 0.0); men.erase(p); watch.append({p = p, w = w, i = 1, rest = 1.0 + randf() * 2, sus = 0.0, base = 0.0, seen = {}})
			next()
		"men":
			for e: Array in b.list: _man(e[0], e[1], 0.0)
			for p in men: _face(p, Vector2(game.px, game.pz))
			next()
		"fight":
			if b.has("turn"):
				if b.has("boss") and cast.has(b.boss): var p: People.Person = cast[b.boss]; cast.erase(b.boss); p.boss = true; p.weapon = "pistol"; p.hp = 170; p.maxhp = 170; p.skill = 1.25; p.safe = false; men.append(p)
				for p in men: p.kind = "foe"; p.cool = randf_range(.9, 2.0)
			else:
				var v := pos(b.at); var out: Vector2 = P.get(str(b.at) + "_out", Vector2.ZERO); men.append_array(game.fight.spawn(v + out * 1.5, b.n, b.o))
			if b.has("say") and men.size(): game.law.say(men[-1] if b.has("boss") else men[0], b.say); # 목소리는 throat.gd가 낸다
		"tail", "chase":
			if not rides.has(b.key) or rides[b.key].dead or rides[b.key].gone: _prey()
			var c: Cars.Car = rides[b.key]; c.mode = "traffic" if b.k == "tail" else "flee"; st = {q = 0.0, hot = 0.0, far = 0.0, i = 0, hp = c.hp}; if b.k == "chase": c.cruise = 1.1
		"stars": game._set_stars(b.n); next()
		"hunt": st = {o = Vector2(game.px, game.pz), t = 0.0, far = 0.0}; game.hud.objective = "부두 정비소로 가세요"
		"cut":
			var c: Cars.Car = game.car; if c == null: for k in rides: if Rides.boat(rides[k]) and not rides[k].dead: c = rides[k]
			if c: var v: Vector2 = b.at; game.moves.stop(game.me); c.x = v.x; c.z = v.y; c.yaw = b.yaw; c.vx = 0; c.vz = 0; c.y = World.SEA; game.me.x = v.x; game.me.z = v.y; game.px = v.x; game.pz = v.y; City.stream(v.x, v.y, true); if game.car != c: game.enter_t = 0; game._enter(c); game.me.via = {}
			game.cam_yaw = b.yaw; game.hud.fade = 2.6; game.hud.toast(b.text); next()
		"grab": _drop()
		"guns": _snipers(b.n); next()
		"choose": put_ask(b.t, "", b.o.map(func(e): return [e[1], func(): flags[e[0]] = true; next(), e[2]]), SUN)
		"pay": game.cash += b.n; Sfx.play("coin"); game.hud.toast("+$" + game.hud.won(b.n)); next()
		"own":
			if not again: game.shops.garage.append(Shops.blank(b.type, b.col)); game.hud.toast(b.text)
			next()

func _prey() -> void: ## 쫓을 차. 화면 밖 가까운 길에 나타난다
	var c: Cars.Car = null; for r: Array in [[35, 110], [25, 220], [15, 400]]: if c == null: c = game.cars.spawn_road("sedan", "traffic", r[0], r[1], ["st", "main"])
	if c == null: var q := Town.curb(Vector2(game.px, game.pz)); c = game.cars.make("sedan", q[0].x, q[0].y, q[1], "traffic"); game.cars.join_lane(c)
	c.mission = true; c.driver = true; c.color = Color("#101216"); c.cruise = .85; c.spec = c.spec.duplicate(); c.spec.max *= .82; rides[b.key] = c

func _man(w: String, v: Vector2, yaw: float) -> People.Person:
	var p: People.Person = game.fight.spawn(v, 1, {w = [w], r = .1, hp = 50.0})[0]; p.x = v.x; p.z = v.y; p.y = City.ground(v.x, v.y); p.yaw = yaw; p.kind = "guard"; p.top = Color("#23272f"); p.inner = Color("#c9ccd2"); p.legs = Color("#1c1e23"); p.long = false; p.cap = true; p.skill = .9; men.append(p); return p

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	if list.is_empty(): return
	for p in _old: if Vector2(p.x - game.px, p.z - game.pz).length() > 70: p.gone = true
	if _old.size(): _old = _old.filter(func(p): return not p.gone)
	if game.state != "play": end_talk(); return
	_phone(dt); _glow()
	if not on(): _idle(dt); return
	t += dt
	for p: People.Person in cast.values(): if talk.is_empty() and Vector2(p.x - game.px, p.z - game.pz).length() < 12: _turn(p, Vector2(game.px, game.pz), dt); Street.ease_(p, Chats.hands(p, "rest", t, false), dt, 5.0)
	if talk.size(): _talking(dt); return
	if watch.size(): _watching(dt)
	if guns.size(): _sniping(dt)
	for k in sec: sec[k] += dt
	if sec.has("swift") and sec.swift > 50: lost.swift = true
	if b.has("car"):
		if not rides.has(b.car) or rides[b.car].gone: fail("차가 사라졌어요"); return
		var c: Cars.Car = rides[b.car]; if c.dead: fail("배가 부서졌어요" if Rides.boat(c) else "차가 부서졌어요"); return
	step(dt)

func step(dt: float) -> void:
	var me := Vector2(game.px, game.pz); var H: Hud = game.hud; var free: bool = not game.car and game.me.mo.is_empty() and game.me.down <= 0
	match b.k:
		"talk":
			var p: People.Person = cast.get(b.with); if p == null: next(); return
			game.target = Vector2(p.x, p.z); ty = p.y; if free and not game.me.air and me.distance_to(game.target) < TALK_R and absf(p.y - game.me.y) < 1.5 and game.stars == 0: start_talk()
			elif game.stars > 0: H.objective = "먼저 경찰을 따돌리세요"
			else: H.objective = b.get("text", name_(b.with) + "에게 가세요")
		"call": if phone.is_empty() and ph.is_empty(): next()
		"car":
			var c: Cars.Car = rides[b.key]; if c.dead or c.gone: fail("배가 부서졌어요" if Rides.boat(c) else "차가 부서졌어요"); return
			game.target = Vector2(c.x, c.z); ty = maxf(c.y, World.SEA); if game.car == c: next()
		"go":
			var v := pos(b.at); if b.has("wet"): ty = maxf(World.land(v.x, v.y), World.SEA)
			if b.has("intact") and rides[b.car].hp < rides[b.car].spec.hp * .5: lost[b.intact] = true
			if b.has("car") and game.car != rides[b.car]: game.target = Vector2(rides[b.car].x, rides[b.car].z); H.objective = "배로 돌아가세요" if Rides.boat(rides[b.car]) else "차로 돌아가세요"; return
			game.target = v; H.objective = b.text; if me.distance_to(v) < b.r and (not b.has("foot") or free) and (not game.car or absf(game.car.speed()) < 7): Sfx.play("coin", .6); next()
		"fight":
			var left := men.filter(func(p): return not p.ko and not p.gone); H.objective = "%s  %d/%d" % [b.text, men.size() - left.size(), men.size()]
			if left.is_empty(): men = []; next(); return
			var v := Vector2(left[0].x, left[0].z); game.target = v if me.distance_to(v) > 26 else null; if me.distance_to(v) > 170: fail("싸움터에서 너무 멀어졌어요")
		"tail": _tailing(dt)
		"chase": _chasing(dt)
		"hunt": _hunted(dt)
		"lose":
			st.t = st.get("t", 0.0) + dt; game.target = null
			if game.stars == 0 and st.t > 1.5:
				if b.has("fit") and game.health < game.shops.max_hp * .5: lost[b.fit] = true
				next()
		"grab":
			game.target = Vector2(st.at.x, st.at.z); ty = maxf(st.at.y - .2, World.SEA if game.car or not game.moves.swims(game.me) else -99.0); var o := Vector3(game.px, game.me.y + .7, game.pz); near_it = not game.car and game.me.down <= 0 and o.distance_to(st.at) < 2.3 and (b.has("wet") or free)
		"leave": game.target = null; if me.distance_to(pos(b.at)) > b.r: watch.map(func(w): if not w.p.ko: w.p.gone = true); watch = []; next()
		"roof":
			var r := roof(b.i); if r.is_empty(): return # 거리가 아직 나타나지 않았다
			var k: City.Col = r.k; var up: bool = City.stand(me.x, me.y, game.me.y + .3) == k and game.me.y > k.h - .4; var low: bool = b.has("out") and game.me.mo.is_empty() and not game.me.air and game.me.y < k.h - 9
			if b.has("out") or game.me.y > r.l.at.y + 2: game.target = Vector2(k.cx, k.cz); ty = k.h
			else: game.target = Vector2(r.l.at.x, r.l.at.z); ty = r.l.at.y
			if b.has("watch") and not sec.has(b.watch) and not lost.has(b.watch): sec[b.watch] = 0.0
			if (up or low) and game.me.down <= 0: next()
		"down":
			var r := roof(b.i); if r.is_empty(): return
			var g: float = World.land(me.x, me.y); game.target = Vector2(r.l.top.x, r.l.top.y); ty = r.l.y1; if game.me.y < g + 1.5 and game.me.mo.is_empty() and game.me.down <= 0: sec.erase("swift"); next()

func _idle(dt: float) -> void: ## 다음 미션을 알리는 전화
	if game.car and absf(game.car.speed()) > 40 or game.stars > 0 or game.jobs.on() or not game.job.is_empty() or game.me.inside or game.fight.in_fight() or ph.size(): return
	ring_t -= dt; if ring_t > 0: return
	var last: Dictionary = list[game.mi - 1] if game.mi > 0 else {}
	if last.has("after") and not heard.has(last.id + "+"): heard[last.id + "+"] = 1; for l: Array in last.after.get(done[last.id].get("end", ""), []): phone.append(l)
	elif game.mi < list.size() and not heard.has(list[game.mi].id): heard[list[game.mi].id] = 1; for l: Array in list[game.mi].ring: phone.append(l)
	ring_t = 6.0

func label() -> String:
	if held(): return ""
	if near_it: return b.label
	if not on(): return "미션 시작" if _host() else ""
	return "제압하기" if _prone() != null else ""
func use() -> void:
	if near_it: _grab()
	elif _host(): begin(game.mi)
	elif on(): var w = _prone(); if w: _choke(w)
func _host() -> bool: var p: People.Person = game.npc; return p != null and not on() and game.state == "play" and not game.car and not game.saddle.on and game.me.mo.is_empty() and not game.me.inside and game.stars == 0 and not game.jobs.on() and game.job.is_empty() and Vector2(p.x - game.px, p.z - game.pz).length() < TALK_R and absf(p.y - game.me.y) < 2

# ---------- 대화 ----------
func start_talk() -> void:
	if not cast.has(b.with): next(); return # 말할 사람이 없으면 멈춰 서지 않고 다음으로
	var p: People.Person = cast[b.with]; var me: People.Person = game.me; var a := Vector2(p.x, p.z); var d := (Vector2(me.x, me.z) - a).normalized(); if d == Vector2.ZERO: d = Vector2(sin(p.yaw), cos(p.yaw))
	for i in 13: # 마주 설 빈자리
		var v := a + d.rotated((i + 1) / 2 * (.5 if i % 2 else -.5)) * 1.6
		if City.hits(v.x, v.y, .3, p.y + .6).is_empty() and not City.blocked(a.x, a.y, v.x, v.y, 1.2, p.y, p.y) and (not p.roof or City.stand(v.x, v.y, p.y + .3) != null): me.x = v.x; me.z = v.y; break
	for q: People.Person in game.people.list: if q.kind == "ped" and q.duty.is_empty() and Vector2(q.x, q.z).distance_to(a) < 4.0 and game.folk.like(q) < 1: q.gone = true # 화면이 어두운 사이 옆에 서 있던 행인을 비킨다
	game.people.list = game.people.list.filter(func(q): return not q.gone); game.cover.leave(); me.speed = 0; me.at = 0; me.aim = false; me.safe = true; game.mv = Vector2.ZERO; game.board = null; game.px = me.x; game.pz = me.z; game.hud.touches.clear(); game.hud.stick = Vector2.ZERO; game.hud.fade = 1.0; game.target = null; game.gps = PackedVector2Array(); phone = []; ph = {}
	var r := Vector2(me.x, me.z) - a; talk = {i = -1, t = 0.0, len = 0.0, k = 0.0, side = Vector3(-r.y, 0, r.x).normalized(), p = p, wp = game.fight.weapon}; game.fight.weapon = "fist"; get_tree().call_group("tag", "hide"); _line()

func _line() -> void:
	talk.i += 1; talk.t = 0.0
	if talk.i >= b.lines.size(): end_talk(); next(); return
	var l: Array = b.lines[talk.i]; talk.s = game.me if l[0] == "me" else cast.get(l[0], talk.p); var v := Voice.story(l[0], l[1]); talk.len = v.len + .5 if v else 1.5 + l[1].length() * .085; talk.v = v.get("len", 0.0); Sfx.speech(v.get("f", "")); talk.s.lip = {}; if v: Voice.start(talk.s, v, 1.0, l[1].ends_with("?"))
	talk.g = l[3]; talk.s.feel = l[2]; talk.s.feel_t = talk.len; game.hud.speaker = name_(l[0]); game.hud.line = l[1]

func _talking(dt: float) -> void:
	var me: People.Person = game.me; var s: People.Person = talk.s; talk.t += dt; talk.k += dt; me.speed = 0; game.mv = Vector2.ZERO; var speak: bool = talk.t < talk.v
	if speak: s.say_t = .2; s.say = ""
	for p: People.Person in cast.values() + [me]:
		var to: People.Person = s if p != s else me if p != me else talk.p; _turn(p, Vector2(to.x, to.z), dt); p.mate = to; p.feel_t = maxf(p.feel_t, .1) if p == s else p.feel_t
		var say: bool = p == s and talk.t > .12 and talk.t < maxf(talk.v - .3, .6) # 말을 시작하면 손이 따라 올라오고, 끝나기 조금 앞서 내려온다
		var A := Chats.hands(p, talk.g, talk.t, true) if say and talk.g != "rest" else _stance(p, talk.k); var w: float = talk.k * .55 + p.phase0
		A.hx = sin(w) * .022; A.roll = A.get("roll", 0.0) + sin(w) * .018; A.lean = A.get("lean", 0.0) + (LEAN.get(p.feel, 0.0) if p == s else .012 * sin(w * 1.7)); A.twist = A.get("twist", 0.0) + sin(w * .63) * .03
		Street.ease_(p, A, dt, 5.0 if say else 3.4)
		p.nod = (.13 if p.feel == "sad" else 0.0) * smoothstep(.25, .6, sin(talk.t * 1.5 + .4)) + _stress(p) if p == s else pow(maxf(0, sin(talk.k * .8 + p.phase0)), 12) * sin(talk.k * 9) * .09
	if talk.t > talk.len: _line()
const LEAN := {angry = .05, yell = .07, fear = -.05, shock = -.06, sad = .03, doubt = .02}
## 말에 힘을 줄 때 고개가 함께 끄덕인다: 입을 크게 벌리는 소리마다
static func _stress(p: People.Person) -> float:
	if p.lip.is_empty(): return 0.0
	var q = Voice.shape(p, Time.get_ticks_msec() * .001); return 0.0 if q == null else .045 * smoothstep(.3, .6, p.mood.y)
## 가만히 듣는 자세: 사람마다 다르다
const STANCE := {me = "side", back = "hips", yuna = "arms", min = "fret", driver = "fret", ma = "back", dh = "side"}
func _stance(p: People.Person, t: float) -> Dictionary:
	var k := "side"
	if p != game.me: for id in cast: if cast[id] == p: k = STANCE.get(id, "side")
	if p == game.me and p.feel in ["angry", "doubt"]: k = "one_hip"
	var b := sin(t * .9 + p.phase0) * .006
	var q: Array = {side = [Vector3(-.215, -.505 + b, .0), Vector3(.215, -.51 - b, .015), .34, Vector3(-.8, -.2, -.9), Vector3(.8, -.2, -.9)], back = [Vector3(-.05, -.43 + b, -.19), Vector3(.05, -.41 + b, -.205), .4, Vector3(-1, -.1, -.5), Vector3(1, -.1, -.5)],
		fret = [Vector3(-.035 + .014 * sin(t * 5.3), -.335 + .012 * sin(t * 4.1), .215), Vector3(.035, -.345 + .01 * cos(t * 4.7), .225), .55, Vector3(-.8, -.7, -.3), Vector3(.8, -.7, -.3)], one_hip = [Vector3(-.205, -.385 + b, .02), Vector3(.215, -.51, .01), .4, Vector3(-1, .05, -.5), Vector3(.8, -.2, -.9)]}.get(k, [])
	if q.is_empty(): return Chats.hands(p, k, t, false)
	return {r = Street.h(p, q[0].x, q[0].y, q[0].z), l = Street.h(p, q[1].x, q[1].y, q[1].z), fist = q[2], pr = q[3], pl = q[4]}

func skip() -> void:
	if talk.size() and talk.t > .3: _line()
	elif talk.is_empty() and ph.size() and ph.t > .3: ph.t = 99.0
func end_talk() -> void:
	if talk.is_empty(): return
	Sfx.hush(); for p: People.Person in cast.values() + [game.me]: p.lip = {}; p.mate = null; p.nod = 0; p.act = {}; p.feel = "" ; p.say_t = 0
	get_tree().call_group("tag", "show"); game.fight.weapon = talk.wp; game.me.safe = false; game.cam_yaw = game.me.yaw; game.cam_pitch = .12; talk = {}; game.hud.line = ""; game.hud.fade = 1.0

## 대화하는 동안의 화면. 상대를 향한 한쪽에서만 찍고(그래야 서로 마주 보는 것처럼 보인다), 말의 기분에 따라 다가간다
## two 두 사람, ots 듣는 사람 어깨 너머, mid 허리 위, close 얼굴, low 올려다본 얼굴, react 듣는 사람의 얼굴
var rim := []
func _shot() -> String:
	var f: String = b.lines[talk.i][2]; var n: int = b.lines.size()
	if talk.i == 0: return "two" if talk.t < minf(1.9, talk.v * .6) else "ots"
	if talk.v > 3.4 and talk.t > talk.v * .52 and talk.t < talk.v * .52 + 1.5: return "react"
	if f in ["angry", "yell"]: return "low"
	if f in ["fear", "shock", "sad"]: return "close"
	if talk.i == n - 1: return "close"
	return "ots" if talk.i % 2 else "mid"
func view(cam: Camera3D) -> bool:
	if talk.is_empty():
		if rim.size(): rim = []; Lamps.key = {}; cam.attributes = null
		return false
	var me: People.Person = game.me; var p: People.Person = talk.p; var s: People.Person = talk.s; var k := _shot(); if k != talk.get("shot", ""): talk.shot = k; talk.st = talk.t
	var on := s; var by: People.Person = p if s == me else me
	if k == "react": on = by; by = s
	var c := _eye(on); var q := _eye(by); var R: Vector3 = talk.side; var d := c - q; d.y = 0; var gap := d.length(); d = d.normalized(); var push: float = minf(talk.t - talk.st, 7.0)
	var at := c; var to := c; var fov := 30.0; var up := Vector3.UP
	match k:
		"two": to = (c + q) / 2 - up * .20; at = to + R * (2.9 - push * .05) + up * .10 - (_eye(p) - _eye(me)).normalized() * .5; fov = 38.0
		"ots": at = q - d * .62 + R * .40 + up * .10; to = c + R * .10 - up * .06; fov = 31.0 - push * .25
		"mid": at = c - d * 1.35 + R * .85 + up * .02; to = c - d * .18 - up * .10; fov = 34.0 - push * .3
		"low": at = c - d * 1.0 + R * .55 - up * .17; to = c - d * .13 - up * .005; fov = 36.0 - push * .35
		_: at = c - d * 1.05 + R * .52 + up * .03; to = c - d * .13 - up * .012; fov = 33.0 - push * .25
	if s.feel == "yell": at += (at - c) * .35 # 입을 크게 벌리면 얼굴이 길어진다
	if _shut(c, at): at = c - d * minf(1.15, gap * .75) + R * .22 + up * .04; to = c - d * .1 - up * .02; fov = 36.0
	var t: float = talk.k; var shake := .0045 if k == "low" else .0022; to += (R * sin(t * 1.13) + up * sin(t * .87 + 1.0)) * shake + (R * sin(t * 2.9) + up * cos(t * 2.3)) * shake * .3 # 손으로 든 카메라
	cam.position = at; cam.look_at(to); cam.fov = fov; game.cam_pos = at; game.cam_dist = 3.0
	# 얼굴 빛: 카메라 반대쪽 앞에서 부드럽게, 뒤에서는 머리와 어깨의 윤곽을
	var dark: float = game.night; Lamps.key = {p = c - d * .95 - R * .75 + up * .55, c = Color("#ffe2c4").lerp(Color("#dfe8ff"), .5 * dark), e = lerpf(.14, .55, dark)}
	var o := c + d * 1.5 + R * .5 + up * 1.1; rim = [o, (c - o).normalized(), lerpf(.7, 1.1, dark)]
	var far := at.distance_to(c); var A: CameraAttributesPractical = cam.attributes; if A == null: A = CameraAttributesPractical.new(); cam.attributes = A
	A.exposure_multiplier = lerpf(.8, 1.0, dark); A.dof_blur_far_enabled = k != "two" and game.quality > 0; A.dof_blur_far_distance = far + .35; A.dof_blur_far_transition = 3.0; A.dof_blur_near_enabled = k == "ots" and game.quality > 0; A.dof_blur_near_distance = far - .75; A.dof_blur_near_transition = .8; A.dof_blur_amount = .07
	return true
static func _eye(p: People.Person) -> Vector3: return Vector3(p.x, p.y + 1.62 * p.size, p.z)
static func _shut(a: Vector3, z: Vector3) -> bool:
	for i in range(1, 9): var v := a.lerp(z, i / 8.0); if City.solid_at(v.x, v.z, v.y): return true
	return false
static func _face(p: People.Person, v: Vector2) -> void: p.yaw = atan2(v.x - p.x, v.y - p.z)
static func _turn(p: People.Person, v: Vector2, dt: float) -> void: p.yaw = lerp_angle(p.yaw, atan2(v.x - p.x, v.y - p.z), minf(1, 6 * dt))

# ---------- 전화 ----------
func _phone(dt: float) -> void:
	if talk.size(): return
	if ph.size():
		ph.t += dt; var tel: bool = not game.car and not game.saddle.on and game.me.mo.is_empty() and game.fight.weapon == "fist" and not game.fight.in_fight(); game.me.call = .2 if tel else 0.0
		if ph.t < ph.len: return
		ph = {}; game.hud.line = ""; game.me.call = 0; if phone.size(): _dial(false)
	elif phone.size() and not game.moves.sunk(): _dial(true)
func _dial(first: bool) -> void:
	var l: Array = phone.pop_front(); var v := Voice.story(l[0], l[1]); ph = {who = l[0], t = 0.0, len = v.len + .45 if v else 1.7 + l[1].length() * .085}; Sfx.speech(v.get("f", ""), l[0] != "me"); if l[0] == "me" and v: Voice.start(game.me, v)
	game.hud.speaker = "검은 세단  (엿듣는 중)" if b.get("k", "") == "tail" else name_(l[0]) + "  (전화)"; game.hud.line = l[1]; if first: Sfx.play("busding", .7, 1.25); Sfx.buzz(60, .5)

# ---------- 뒤따르기와 쫓기 ----------
func _tailing(dt: float) -> void:
	var c: Cars.Car = rides[b.key]; var me := Vector2(game.px, game.pz); var v := Vector2(c.x, c.z); var d := me.distance_to(v); game.target = v; ty = c.y; var H: Hud = game.hud
	if c.dead or c.hp < st.hp - 4: _spotted(); return
	if game.stars > 0: lost.clean = true
	var good := d < 62; if good: st.q += dt / 40.0; st.far = 0.0
	elif d > 130: st.far += dt
	st.hot = clampf(st.hot + (dt / 2.6 if d < 11 else -dt * .3), 0, 1); H.objective = "너무 가까워요! 거리를 두세요" if d < 13 else b.text if good else "더 가까이 따라가세요"
	var L: Array = b.lines; if st.i < L.size() and st.q > L[st.i][0]: phone.append(["driver", L[st.i][1]]); st.i += 1
	if st.hot >= 1: _spotted(); return
	if d > 230 or st.far > 14: fail("세단을 놓쳤어요"); return
	if st.q >= 1: next()
func _spotted() -> void: Sfx.hush(); lost.hid = true; game.hud.toast("들켰어요!"); Sfx.play("star"); phone = []; ph = {}; game.hud.line = ""; next()

## 뒤쫓아 와서 들이받는 차들. 부수거나, 멀리 떨어뜨리거나, sec초를 버티면 물러난다
func _hunted(dt: float) -> void:
	var me := Vector2(game.px, game.pz); var in_: bool = game.car == rides[b.car]
	game.target = pos(b.at) if in_ else Vector2(rides[b.car].x, rides[b.car].z)
	if not in_: game.hud.objective = "차로 돌아가세요"
	elif not st.has("cars"): game.hud.objective = "부두 정비소로 가세요"
	if not st.has("cars"):
		if not in_: return
		if me.distance_to(st.o) < b.after or absf(game.car.speed()) < 6: return
		st.cars = []; var v := Vector2(game.car.vx, game.car.vz).normalized()
		for i in b.n: # 지나온 길의 뒤쪽에서 나타난다
			var c: Cars.Car = null
			for q in 10:
				var e: Cars.Car = game.cars.spawn_road("suv", "traffic", 38, 95, ["st", "main", "bridge"])
				if e == null: continue
				if v.dot(Vector2(e.x, e.z) - me) < -12 or q > 7: c = e; break
				e.gone = true
			if c == null: continue
			c.color = Color("#0d0f12"); c.mode = "goon"; c.mission = true; c.driver = true; c.spec = c.spec.duplicate(); c.spec.hp = 70.0; c.hp = 70.0; c.yaw = atan2(me.x - c.x, me.y - c.z); st.cars.append(c)
		game.cars.list = game.cars.list.filter(func(c): return not c.gone); for s: String in b.say: phone.append([b.from, s])
		game.hud.toast(b.tip); return
	st.t += dt; var left: Array = st.cars.filter(func(c): return not c.dead and not c.gone and c.driver and c.mode == "goon"); var d := 1e9; for c in left: d = minf(d, me.distance_to(Vector2(c.x, c.z)))
	st.far = st.far + dt if d > 130 else 0.0; if in_: game.hud.objective = "%s  남은 차 %d" % [b.text, left.size()]
	if left.is_empty() or st.far > 3.5 or st.t > b.sec or me.distance_to(pos(b.at)) < 90:
		for c in st.cars: c.mission = false; if c in left: c.mode = "traffic"; game.cars.join_lane(c)
		Sfx.play("win", .6); phone.append([b.from, "잘했다! 이제 정비소로 와라."]); next()

func _chasing(dt: float) -> void:
	var c: Cars.Car = rides[b.key]; var me := Vector2(game.px, game.pz); var v := Vector2(c.x, c.z); var d := me.distance_to(v); game.target = v; ty = c.y; if game.stars > 0: lost.clean = true
	st.far = st.far + dt if d > 200 else 0.0; if d > 420 or st.far > 12: fail("세단을 놓쳤어요"); return
	st.need = maxf(st.hp - 52, 6); if c.hp > st.need and not c.dead: return
	c.hp = maxf(c.hp, 24); c.dead = false; c.burn = 0; c.mode = "park"; c.driver = false; c.thr = 0; c.brake = 1; c.vx *= .3; c.vz *= .3 # 멈춰 서고 운전하던 사람이 내린다
	var f := c.fwd(); var o := Vector2(c.x + f.y * 1.9, c.z - f.x * 1.9); if City.hits(o.x, o.y, .34, c.y + .5).size(): o = Vector2(c.x - f.y * 1.9, c.z + f.x * 1.9)
	var p := body(b.who, o, -999.0); p.y = City.ground(o.x, o.y, c.y + .5); cast[b.who] = p; Sfx.play("door_out", .9); _face(p, me); next()

# ---------- 숨어들기 ----------
func _watching(dt: float) -> void:
	var me: People.Person = game.me; var at := Vector2(me.x, me.z); if game.car: at = Vector2(game.car.x, game.car.z)
	var loud: float = 10.0 if game.car and absf(game.car.speed()) > 2 else 8.0 if me.speed > 3.4 else 3.6 if me.speed > 2.2 else 0.0; var crouch: bool = not game.car and me.mo.is_empty() and me.speed < 2.6 and not alarm and pos("yard").distance_to(at) < 60 and me.at <= 0
	if crouch: me.duck = move_toward(me.duck, .55, dt * 7)
	for w: Dictionary in watch:
		var p: People.Person = w.p; if p.ko or p.gone: lost.mercy = true; continue
		if alarm: continue
		var o := Vector2(p.x, p.z); var d := at - o; var l := d.length(); var an := absf(Vector2(sin(p.yaw), cos(p.yaw)).angle_to(d)); var up := -dt * .22
		if p.hp < p.maxhp or p.down > 0: shout(); return
		var clear := l < SEE + 3 and not City.blocked(o.x, o.y, at.x, at.y, 1.3)
		if clear and l < SEE and an < CONE: up = dt * lerpf(2.6, .34, l / SEE) * (.5 if crouch else 1.0 if not game.car else 1.6) * (.55 if w.sus > .32 and l > 3 else 1.0) # 수상하다고 말한 뒤에는 피할 틈을 준다
		elif clear and l < loud: up = maxf(up, dt * .7)
		for q: Dictionary in watch: # 쓰러진 동료를 봤다
			if q.p.ko and not q.p.gone and not w.seen.has(q.p.get_instance_id()):
				var e := Vector2(q.p.x, q.p.z) - o; if e.length() < 11 and absf(Vector2(sin(p.yaw), cos(p.yaw)).angle_to(e)) < .9 and not City.blocked(o.x, o.y, q.p.x, q.p.z, .8): w.seen[q.p.get_instance_id()] = 1; game.law.say(p, "야, 왜 그래? 누구야!"); w.sus = maxf(w.sus, .62)
		w.sus = clampf(w.sus + up, 0, 1); if w.sus >= 1: shout(); return
		if w.sus > .32: # 멈춰서 소리 난 쪽을 살핀다
			if w.base <= 0: game.law.say(p, "거기 누구야?");
			w.base = 1.6; p.speed = 0; if up > 0 or w.sus > .6: _turn(p, at, dt * .5)
			continue
		w.base -= dt; if w.base > 0: p.speed = 0; continue
		var go: Vector2 = w.w[w.i] - o; if go.length() < .5: w.rest -= dt; p.speed = 0; p.yaw += sin(t * .9 + p.phase0) * dt * .5; if w.rest < 0: w.i = (w.i + 1) % w.w.size(); w.rest = randf_range(1.6, 3.6)
		if go.length() < .5: continue
		go = go.normalized(); p.yaw = lerp_angle(p.yaw, atan2(go.x, go.y), minf(1, 4 * dt)); p.speed = 1.25; People.pace(p, 1.25, dt); game.people.move(p, go.x, go.y, 1.25, dt)

func shout() -> void: ## 들켰다: 모두 달려온다
	if alarm: return
	alarm = true; lost.hid = true; game.hud.toast("들켰어요!"); Sfx.play("star")
	for w: Dictionary in watch: var p: People.Person = w.p; if not p.ko: p.kind = "foe"; p.wait = false; p.cool = randf_range(.6, 1.8); p.speed = 0
func hot() -> bool: return alarm or guns.any(func(g): return not g.p.ko) or watch.any(func(w): return not w.p.ko) ## 총을 쏴도 범죄로 치지 않는 때

func _prone(): ## 뒤에서 제압할 수 있는 경비
	if alarm or game.car or not game.me.mo.is_empty() or game.me.down > 0: return null
	for w: Dictionary in watch:
		var p: People.Person = w.p; if p.ko or p.gone or p.down > 0: continue
		var d := Vector2(game.px - p.x, game.pz - p.z); if d.length() < 1.75 and Vector2(sin(p.yaw), cos(p.yaw)).dot(d.normalized()) < .25: return w
	return null
func _choke(w: Dictionary) -> void:
	var p: People.Person = w.p; var d := Vector2(p.x - game.px, p.z - game.pz).normalized(); game.me.yaw = atan2(d.x, d.y); game.fight.start_move(game.me, "cross"); game.me.struck = true; game.fight.knock_out(p, d * 1.5, game.me); p.down = 90; lost.mercy = true; Sfx.play("hit", .5, .8); Sfx.buzz(30, .7)

# ---------- 챙기기 ----------
func trunk() -> Vector2: ## 가라앉은 차들 곁의 빈 바닥
	var o: Vector2 = P.river; var D := Wrecks.solid(Relics.WRECKS[Plot.RIVER].k); var T := Relics.pose(Plot.RIVER)
	for q in 24:
		var v := o + Vector2.from_angle(2.4 + q * .5) * (4.6 + q * .15); var y := World.land(v.x, v.y); var l := T.affine_inverse() * Vector3(v.x, y + .6, v.y); if Wrecks.push(D, l, .8) == l and v.distance_to(Vector2(Relics.hold(Plot.RIVER).x, Relics.hold(Plot.RIVER).z)) > 3: return v
	return o + Vector2(-5, 3)
func _drop() -> void:
	var v := pos(b.at); var y := World.land(v.x, v.y) if b.has("wet") else City.ground(v.x, v.y); st.at = Vector3(v.x, y + b.h, v.y); _item = Node3D.new(); add_child(_item); _item.position = Vector3(v.x, y, v.y); if not b.has("box"): return
	var n := MeshInstance3D.new(); n.mesh = Wrecks.mesh("chest"); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.rotation = Vector3(.1, .8, .14); _item.add_child(n)
func _grab() -> void:
	if b.has("air") and game.moves.air < .34: lost[b.air] = true
	Sfx.play("coin"); Sfx.buzz(40, .7); near_it = false; next()

# ---------- 옥상 ----------
func roof(i: int) -> Dictionary: ## 사다리와 그 지붕. 거리가 아직 나타나지 않았으면 {}
	for l: Dictionary in City.ladders: if Vector2(l.at.x, l.at.z).distance_to(Plot.ROOFS[i]) < 1.6: var k: City.Col = game.relics.roof_of(l); if k: return {l = l, k = k}
	return {}
func _open_spot(r: Dictionary) -> Vector2: ## 사다리 꼭대기에서 걸어 들어간 빈자리
	var k: City.Col = r.k; var a: Vector2 = r.l.top; var c := Vector2(k.cx, k.cz); var best := a.lerp(c, .3)
	for q in range(2, 9): for s: float in [0.0, .5, -.5, 1.0, -1.0]:
		var v := a + (c - a).normalized().rotated(s) * (q * .8 + .8); var H := []; if City.stand(v.x, v.y, k.h + .3) != k: continue
		City.gear(k, v.x, v.y, 1.0, k.h + .5, H); if H.is_empty() and a.distance_to(v) > 2.6: return v
	return best
func _snipers(n: int) -> void:
	var r := roof(0); if r.is_empty(): return
	var k: City.Col = r.k; var o := Vector2(k.cx, k.cz); var chain := range(4).map(func(i): return roof(i)).filter(func(e): return e.size()).map(func(e): return e.k); var L := []
	for l: Dictionary in City.ladders: var q: City.Col = game.relics.roof_of(l); if q and q not in chain and absf(q.h - k.h) < 5 and Vector2(q.cx, q.cz).distance_to(o) < 46: L.append([Vector2(q.cx, q.cz).distance_to(o), q])
	L.sort_custom(func(a, z): return a[0] < z[0])
	var S := [[r.l.top + (o - r.l.top).normalized() * .7, k.h]]; for e: Array in L: var q: City.Col = e[1]; S.append([City.fence(q, o, .9), q.h])
	for i in mini(n, S.size()): var e: Array = S[i]; var p := _man("pistol", e[0], 0.0); men.erase(p); p.y = e[1]; p.roof = true; p.hp = 40; p.maxhp = 40; _face(p, Vector2(game.px, game.pz)); guns.append({p = p, cool = 2.2 + i * .7, warn = 0.0})
	Sfx.play("star"); game.hud.toast("함정이에요!")
func _sniping(dt: float) -> void: ## 서로 높이가 다르므로 맞았는지를 여기서 정한다
	var me: People.Person = game.me
	for g: Dictionary in guns:
		var p: People.Person = g.p; if p.ko or p.gone or p.down > 0 or p.stag > 0: continue
		var d := Vector2(me.x - p.x, me.z - p.z); var l := d.length(); var clear: bool = l < 48 and me.y > p.y - 7 and not City.blocked(p.x, p.z, me.x, me.z, 1.35, p.y, me.y); p.aim = clear; p.stance = 1; if l < 60: _face(p, Vector2(me.x, me.z))
		g.cool -= dt; if not clear: g.warn = 0.0; continue
		if g.warn > 0:
			g.warn -= dt; p.warn = g.warn
			if g.warn <= 0:
				p.kick = 1; p.joltv.x -= 1.4; game.fight._bang(p, l); game.fight._tracer(game.fight._muzzle(p, p.yaw), p.yaw, l); Lamps.fire(game.fight._muzzle(p, p.yaw))
				if randf() < (.55 if me.speed < 2 and me.mo.is_empty() else .16): game.fight.damage(me, 7.0, p, false, true)
		elif g.cool <= 0: g.cool = randf_range(1.8, 3.0); g.warn = .55; p.warn = .55

# ---------- 놓는 물건 ----------
func _lay(k: String) -> void:
	sets.append(k)
	match k:
		"yard": _yard()
		"ride": # 옥상 아래에 세워 둔 차
			var r := roof(3); var q := Town.curb(Vector2(r.l.at.x, r.l.at.z) if r.size() else Plot.ROOFS[3]); if not rides.has("car"): _room(q[0]); var c: Cars.Car = game.cars.make("sport", q[0].x, q[0].y, q[1], "park", "#1f6f63"); c.mission = true; rides.car = c
		"dock": # 크로퍼드가 타고 온 차 두 대
			for e: Array in [["suv", Vector2(368.5, 107), PI], ["sedan", Vector2(368.5, 85), .05]]: var id: String = "ma_" + e[0]; if not rides.has(id): _room(e[1]); var c: Cars.Car = game.cars.make(e[0], e[1].x, e[1].y, e[2], "park", "#101216"); c.mission = true; rides[id] = c
func _unset() -> void:
	if _kit: _kit.queue_free(); _kit = null
	for e: Array in _cols: if City.grid.has(e[0]): City.grid[e[0]].erase(e[1])
	_cols = []; if _lamps.is_empty(): return
	for q in _lamps: City.lamp_props.erase(q)
	_lamps = []; City.ver += 1
func _glow() -> void: ## 거리가 새로 나타나면 등과 벽을 다시 넣는다
	if _ver == City.ver or _lamps.is_empty(): return
	for q in _lamps: if not City.lamp_props.has(q): City.lamp_props.append(q)
	_ver = City.ver
func _wall(x: float, z: float, w: float, d: float, yaw: float, y: float, h: float) -> void:
	var k := City.Col.rect(x, z, w, d, yaw, y - 1, y + h)
	for i in range(floori(k.x0 / City.CELL), floori(k.x1 / City.CELL) + 1): for j in range(floori(k.z0 / City.CELL), floori(k.z1 / City.CELL) + 1):
		var v := Vector2i(i, j); if not City.grid.has(v): City.grid[v] = []
		City.grid[v].append(k); _cols.append([v, k])

## 창고 마당: 컨테이너 넷, 서류함과 책상, 작업등
func _yard() -> void:
	_unset(); _kit = Node3D.new(); add_child(_kit); var g := Geo.new(); var box := func(v: Vector2, yaw: float, col: String) -> void: _container(g, Transform3D(Basis(Vector3.UP, yaw), Vector3(v.x, City.ground(v.x, v.y), v.y)), Color(col)); _wall(v.x, v.y, 2.44, 6.1, yaw, City.ground(v.x, v.y), 2.6)
	for e: Array in [[Vector2(740, 454.5), .72, "#2f5f86"], [Vector2(738, 465), 2.29, "#a8472c"], [Vector2(752, 431.5), 2.29, "#4d6b45"], [Vector2(758.4, 443.4), 2.29, "#c9c4b8"]]: box.call(e[0], e[1], e[2])
	var d: Vector2 = P.desk; var y := City.ground(d.x, d.y); var T := Transform3D(Basis(Vector3.UP, .72 + PI / 2), Vector3(d.x, y, d.y)); var k0 := g.p.size(); var iron := Color("#6d7568"); var wood := Color("#8a6a48")
	for q in 3: var x := -.52 + q * .52; g.box(x, 0, -.35, .48, 1.32, .5, iron); for j in 4: g.box(x, .06 + j * .32, -.095, .42, .28, .02, iron.lightened(.12)); g.box(x, .22 + j * .32, -.075, .14, .03, .03, Color("#c8c8c0"))
	g.box(1.35, .72, -.25, 1.3, .05, .7, wood); for x: float in [.76, 1.94]: g.box(x, 0, -.25, .06, .72, .6, iron)
	g.box(1.2, .77, -.25, .34, .03, .24, Color("#e9e4d4")); g.box(1.62, .77, -.2, .26, .05, .32, Color("#b98a4a"))
	for i in range(k0, g.p.size()): g.p[i] = T * g.p[i]; g.n[i] = T.basis * g.n[i]
	_wall(T.origin.x, T.origin.z - .0, 1.7, .6, .72 + PI / 2, y, 1.3)
	for v: Vector2 in [Vector2(752.6, 443.2), Vector2(729.5, 465.5)]: var c := City.ground(v.x, v.y); g.box(v.x, c, v.y, .12, 5.7, .12, Color("#3a3d40")); g.box(v.x, c + 5.6, v.y, .5, .22, .36, Color("#2a2c2e")); _wall(v.x, v.y, .3, .3, 0, c, 5); var q := City.Prop.new(); q.pos = Vector3(v.x, c, v.y); q.yaw = atan2(P.yard.x - v.x, P.yard.y - v.y); _lamps.append(q); City.lamp_props.append(q)
	City.ver += 1; _ver = City.ver; var n := MeshInstance3D.new(); n.mesh = g.mesh(Geo.mat({roughness = .62, metallic_specular = .4})); _kit.add_child(n)
	var bulb := Geo.new(); for q in _lamps: bulb.box(q.pos.x, q.pos.y + 5.55, q.pos.z, .42, .05, .28, Color.WHITE)
	var bn := MeshInstance3D.new(); bn.mesh = bulb.mesh(Geo.mat({shading_mode = 0, albedo_color = Color(4, 3.5, 2.6)})); bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _kit.add_child(bn)
static func _container(g: Geo, T: Transform3D, c: Color) -> void:
	var k0 := g.p.size(); var w := 1.22; var h := 1.29; var l := 3.05; var dark := c.darkened(.22)
	for s: float in [-1.0, 1.0]:
		for q in 44: var z0 := -l + q * l / 22; var z1 := z0 + l / 22; var x0 := w - (.045 if (q / 2) % 2 else 0.0); var x1 := w - (.045 if ((q + 1) / 2) % 2 else 0.0); g.quad(Vector3(s * (x0 + x1) / 2, h, (z0 + z1) / 2), Vector3(0, 0, -s * (z1 - z0) / 2) + Vector3(-(x1 - x0) / 2, 0, 0), Vector3(0, h, 0), Vector3(s, 0, (x0 - x1) * 8).normalized(), c)
		g.quad(Vector3(0, h, s * l), Vector3(s * w, 0, 0), Vector3(0, h, 0), Vector3(0, 0, s), c); for e: float in [-1.0, 1.0]: g.box(s * w, 0, e * l, .14, h * 2, .14, dark); g.box(0, 0 if e < 0 else h * 2 - .1, s * l, w * 2, .14, .14, dark); g.box(s * w, 0 if e < 0 else h * 2 - .1, 0, .14, .14, l * 2, dark)
	for x: float in [-.75, -.3, .3, .75]: g.box(x, .15, l + .03, .05, h * 2 - .3, .05, Color("#b8b8b0"))
	g.box(0, h * 2 - .02, 0, w * 2, .03, l * 2, c.darkened(.1))
	for i in range(k0, g.p.size()): g.p[i] = T * g.p[i]; g.n[i] = T.basis * g.n[i]

# ---------- 화면 ----------
func rows(f: Font, s: String, size: int, w: float) -> Array: ## 낱말에서 줄을 바꾼다
	var o := [""]
	for q in s.split(" "):
		var n: String = (o[-1] + " " + q).strip_edges()
		if f.get_string_size(n, 0, -1, size).x > w and o[-1] != "": o.append(q)
		else: o[-1] = n
	return o
func draw(h: Hud, s: Vector2) -> void:
	for w: Dictionary in watch: # 경비 머리 위의 눈금
		var p: People.Person = w.p; if p.ko or alarm or w.sus < .04: continue
		var v3 := Vector3(p.x, p.y + 2.15 * p.size, p.z); if game.cam.is_position_behind(v3): continue
		var v: Vector2 = game.cam.unproject_position(v3); h.disc(v, 15, Color(h.INK, .7), true, -1, true); h.ring(v, 12, -PI / 2, -PI / 2 + TAU * w.sus, 24, h.RED if w.sus > .6 else SUN, 5, true); h._t(h.txt, v + Vector2(0, 7), "!" if w.sus > .32 else "?", 19, h.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	if on() and b.get("k", "") == "tail" and talk.is_empty() and st.has("q"): h._bar("들킬 것 같아요!" if st.hot > .05 else "엿듣는 중 %d%%" % int(st.q * 100), st.hot if st.hot > .05 else st.q, h.RED if st.hot > .05 else h.TEAL)
	if on() and b.get("k", "") == "chase" and st.has("need") and rides.has(b.key): h._bar("세단의 상태", (rides[b.key].hp - st.need) / maxf(1, st.hp - st.need), h.RED)
	if h._title_t > 0 and _bonus.size() and h._title == "미션 성공":
		for i in _bonus.size(): var e: Array = _bonus[i]; h._t(h.txt, Vector2(s.x / 2, s.y * .45 + 84 + i * 32), ("도전 성공  " if e[1] else "도전 실패  ") + e[0], 21, Color(h.TEAL if e[1] else h.PAPER, clampf(h._title_t, 0, 1) * (1.0 if e[1] else .6)), HORIZONTAL_ALIGNMENT_CENTER)
func bars(h: Hud, s: Vector2) -> void: ## 대화 화면: 위아래 검은 띠와 자막
	var k := s.y * .115; h.draw_rect(Rect2(0, 0, s.x, k), Color.BLACK); h.draw_rect(Rect2(0, s.y - k, s.x, k), Color.BLACK); var L := rows(h.txt, h.line, 27, s.x * .62); var y: float = s.y - k - 22 - (L.size() - 1) * 36
	h._t(h.txt, Vector2(s.x / 2, y - 36), h.speaker, 21, SUN, HORIZONTAL_ALIGNMENT_CENTER); for i in L.size(): h._t(h.txt, Vector2(s.x / 2, y + i * 36), L[i], 27, h.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	h._t(h.txt, Vector2(s.x - h.ins.z - 12, s.y - k * .36), "누르면 넘어가요", 17, Color(h.PAPER, .5), HORIZONTAL_ALIGNMENT_RIGHT, -1, false)
func panel(h: Hud, s: Vector2) -> void: ## 실패, 고르기, 이어서 하기
	h.draw_rect(Rect2(Vector2.ZERO, s), Color(h.INK, .74)); h._t(h.big, Vector2(s.x / 2, s.y * .32), ask.t, 62, ask.col, HORIZONTAL_ALIGNMENT_CENTER, -1, false); if ask.s != "": h._t(h.txt, Vector2(s.x / 2, s.y * .32 + 48), ask.s, 25, h.PAPER, HORIZONTAL_ALIGNMENT_CENTER, -1, false)
	var n: int = ask.o.size(); var w := minf(360.0, (s.x - 60) / n - 24)
	for i in n:
		var e: Array = ask.o[i]; var r := Rect2(s.x / 2 - (w * n + 24 * (n - 1)) / 2 + i * (w + 24), s.y * .52, w, 72); h._button(r, e[0], pick.bind(i), i == 0 and e.size() < 3)
		if e.size() > 2: var L := rows(h.txt, e[2], 18, w - 10); for j in L.size(): h._t(h.txt, Vector2(r.get_center().x, r.end.y + 32 + j * 26), L[j], 18, Color(h.PAPER, .8), HORIZONTAL_ALIGNMENT_CENTER, -1, false)
## 작은 지도에 경비가 보는 쪽을 그린다
func radar(h: Hud, tr: Callable, c: Vector2, R: float) -> void:
	game.hunt.radar(h, tr, c, R)
	for w: Dictionary in watch + guns:
		var p: People.Person = w.p; if p.ko or p.gone: continue
		var v: Vector2 = tr.call(p.x, p.z); if v.length() > R - 6: continue
		if not alarm and w.has("sus"): var a: Vector2 = tr.call(p.x + sin(p.yaw - CONE) * SEE, p.z + cos(p.yaw - CONE) * SEE); var z: Vector2 = tr.call(p.x + sin(p.yaw + CONE) * SEE, p.z + cos(p.yaw + CONE) * SEE); var col := Color(h.RED if w.sus > .32 else SUN, .32); h.poly(PackedVector2Array([c + v, c + a.limit_length(R), c + z.limit_length(R)]), col)
		h._blip(c + v, h.RED, 4.0)
## 메뉴의 이야기 쪽
func page(h: Hud, x: float, y: float, w: float, m: float) -> void:
	var hh := minf(92, (m - 190) / list.size())
	for i in list.size():
		var q: Dictionary = list[i]; var o: Dictionary = done.get(q.id, {}); var open: bool = i <= game.mi; var r := Rect2(x, y + i * hh, w, hh - 8); h._box(r, Color(h.PAPER, .18 if i == game.mi else .1), 12); var dim := 1.0 if open else .4
		h._t(h.txt, r.position + Vector2(16, 29), "%d. %s" % [i + 1, q.name if open else "아직 몰라요"], 21, Color(h.PAPER, dim), 0, -1, false); h._t(h.txt, r.position + Vector2(16, 53), q.about if open else "앞의 미션을 끝내면 열려요", 16, Color(h.PAPER, .7 * dim), 0, w - 130, false)
		if o.size(): h._t(h.txt, r.position + Vector2(16, 74), "  ".join(q.bonus.map(func(e): return ("● " if o.b.has(e[0]) else "○ ") + e[1])), 14, h.TEAL, 0, w - 130, false)
		if on() or not open: continue
		var bt := Rect2(r.end.x - 112, r.position.y + 12, 98, minf(44, hh - 28)); if o.size(): h._button(bt, "다시", func(): h.close_menu(); h.story = false; begin(i, true))
		else: h._button(bt, "길 찾기", func(): h._goto(q.at), true)
	h._t(h.txt, Vector2(x, y + m - 176), "다시 하면 보상은 4분의 1이에요", 16, Color(h.PAPER, .6), 0, -1, false); h._button(Rect2(x, y + m - 160, w * .5, 50), "돌아가기", func(): h.story = false, true)
