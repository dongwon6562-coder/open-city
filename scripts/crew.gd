class_name Crew
extends Node
## 부하와 상대 조직: 술집에서 사람을 구해 데리고 다니거나 가게를 지키게 하고, 보호비를 달라는 핀치 패와 맞선다.

const MAX := 3
const CUT := .25 ## 핀치 패가 달라는 몫
const NEED := [0, 4, 10, 20, 35] ## 등급마다 쓰러뜨린 상대의 수
const TIER := ["신참", "제 몫", "믿을 만함", "베테랑", "오른팔"]
## 구할 수 있는 사람: 이름, 특기, 설명, 뽑는 돈, 일당, 체력, 무기, 생김새
const ROSTER := {
	bruno = ["브루노", "fist", "주먹이 세고 잘 버텨요", 900, 90, 240.0, "fist", {long = false, style = "buzz", skin = "#8a5a3c", hair = "#14110f", beard = .3, top = "#2f3b46", legs = "#23262c", size = 1.05, jacket = false}],
	dana = ["데이나", "gun", "권총을 잘 쏴요. 맞으면 약해요", 1800, 160, 130.0, "pistol", {long = true, style = "bun", skin = "#e0b08c", hair = "#5a3a22", beard = 0.0, top = "#3a2c2a", legs = "#1e2229", size = 1.0, jacket = true}],
	eddie = ["에디", "fix", "함께 타면 달리는 동안 차를 고쳐요", 1200, 110, 150.0, "bat", {long = false, style = "part", skin = "#d9a982", hair = "#3a2a1c", beard = .12, top = "#46566a", legs = "#2c3038", size = 1.0, jacket = false}],
	mila = ["카밀라", "deal", "흥정을 잘해요. 모든 가게 수입 +15%", 1500, 140, 120.0, "fist", {long = true, style = "bob", skin = "#c98f68", hair = "#17120f", beard = 0.0, top = "#6a2f38", legs = "#23262c", size = .98, jacket = true}],
	gus = ["거스", "fist", "야구 방망이를 들고 앞장서요", 1100, 100, 200.0, "bat", {long = false, style = "hair", skin = "#e2b896", hair = "#8a8580", beard = .85, top = "#4b4a3c", legs = "#2b2f36", size = 1.04, jacket = true}],
	may = ["메이", "heal", "싸움이 끝나면 상처를 돌봐 줘요", 1400, 130, 130.0, "fist", {long = true, style = "hairl", skin = "#f0c8a8", hair = "#1a1512", beard = 0.0, top = "#6f8a86", legs = "#2a3442", size = .97, jacket = false}],
	theo = ["시오", "gun", "침착한 총잡이예요", 2100, 180, 150.0, "pistol", {long = false, style = "curl", skin = "#6f4630", hair = "#120f0d", beard = .12, top = "#22262e", legs = "#1c1e23", size = 1.02, jacket = true}]}
const LINE := {hire = ["좋아요. 어디부터 갈까요?", "잘 골랐어요, 사장님."], come = ["바로 갈게요.", "같이 가요."], post = ["여긴 저한테 맡겨요.", "아무도 못 들어오게 할게요."], fight = ["제가 맡을게요!", "뒤로 물러나 있어요!", "이쪽이다!"], won = ["끝났네요. 다친 데 없죠?", "별것 아니네요."], up = ["이제 좀 손발이 맞는데요?"], hello = ["별일 없어요, 사장님.", "조용한 날이에요."]}

static var more := {} ## 주민 가운데서 온 부하 "r번호" -> ROSTER와 같은 모양
static func spec(k: String) -> Array: return ROSTER[k] if ROSTER.has(k) else more[k]
const CRAFT := {"간호사": "heal", "요리사": "heal", "치과 의사": "heal", "트럭 기사": "fix", "지게차 기사": "fix", "용접공": "fix", "건물 관리인": "fix"}
const KNOW := {fist = "몸을 쓰는 일에 익숙해요", heal = "싸움이 끝나면 상처를 돌봐 줘요", fix = "함께 타면 달리는 동안 차를 고쳐요", deal = "흥정을 잘해요. 모든 가게 수입 +15%"}

var game; var men := {} ## 이름표 -> {st with|post|rest|hurt, id 지키는 가게, xp, owe 밀린 날, till 병원에서 나오는 때}
var body := {} ## 이름표 -> 거리에 나와 있는 사람
var deal := "" ## 핀치 패와의 사이: ""(아직), pay, war, done
var lairs := {} ## 무너뜨린 근거지 번호
var spots: Array = []; var gang := {} ## 근거지 자리, 지금 앞에 있는 근거지 {i, foes, on}
var _t := 0.0; var _day := -1; var _trail: Array[Vector2] = []; var _said := 0.0; var _was := false; var _miss := 0

func setup(g) -> void: game = g

# ---------- 사람 ----------
func tier(k: String) -> int:
	var n := 0; for i in NEED.size(): if men[k].xp >= NEED[i]: n = i
	return n
func has(skill: String) -> bool: return men.keys().any(func(k): return spec(k)[1] == skill and men[k].st in ["with", "post"])
func riding(skill: String) -> bool: return men.keys().any(func(k): return spec(k)[1] == skill and men[k].st == "with" and body.has(k))
func guards(id: String) -> Array: return men.keys().filter(func(k): return men[k].st == "post" and men[k].id == id)
func power(id: String) -> float:
	var n := 0.0; for k in guards(id): n += .3 + .1 * tier(k)
	return n
func wages() -> int:
	var n := 0; for k in men: n += spec(k)[4]
	return n
## 오늘 이 술집에 와 있는 사람. 내 술집이면 한 명 더 온다
func around(id: String) -> Array:
	var l := ROSTER.keys(); var d := int(game.clock / 24.0); var o := []; var n := 3 if game.estate.mine.has(id) else 2
	for i in l.size(): var k: String = l[(absi(id.hash()) % l.size() + d * 2 + i) % l.size()]; if not men.has(k) and o.size() < n: o.append(k)
	return o
func fee(k: String, id: String) -> int: return spec(k)[3] / (2 if game.estate.mine.has(id) else 1)
func hire_items(id: String) -> Array:
	var o := []; var E: Estate = game.estate
	if men.size() >= MAX: return [{n = "자리가 없어요", d = "부하는 %d명까지 둘 수 있어요. 메뉴의 재산에서 내보낼 수 있어요" % MAX, p = -1, f = func(): pass}]
	for k in around(id): o.append({n = "%s · 일당 $%d" % [spec(k)[0], spec(k)[4]], d = spec(k)[2], p = fee(k, id), f = hire.bind(k, id)})
	if not E.mine.has(id): o.append({n = "이 술집을 인수하면", d = "사람이 더 오고, 반값에 구할 수 있어요", p = -1, f = func(): pass})
	return o
func hire(k: String, id: String) -> void:
	if men.has(k) or men.size() >= MAX or not game.shops.pay(fee(k, id)): return
	men[k] = {st = "with", id = "", xp = 0, owe = 0, till = 0.0}; game.shops.note = "%s 함께해요. 밖에서 기다려요" % (spec(k)[0] + Folk.josa(spec(k)[0], "이", "가")); Sfx.play("win", .7); game.save()
## 주민의 직업과 성격으로 부하의 능력을 정한다
func know(id: int) -> String:
	var s: Folk.Soul = game.folk.souls[id]; var k := "r%d" % id; var c: String = CRAFT.get(s.job, "deal" if s.job in Folk.SUIT else "fist")
	more[k] = [s.name.get_slice(" ", 0), c, "%s 출신. %s" % [s.job, KNOW[c] if c != "fist" or s.job in Folk.HARD else "겁이 없고 의리가 있어요"], 0, 60 + int(s.nerve * 50), 140.0 + s.nerve * 90, "bat" if s.job in Folk.HARD else "fist", {long = s.fem, top = "#3d4654"}]; return k
func enlist(id: int, v: Vector2, yaw: float) -> void:
	var k := know(id); men[k] = {st = "with", id = "", xp = 2, owe = 0, till = 0.0}; _make(k, v).yaw = yaw; _say(k, "hire"); game.hud.toast("%s 부하가 됐어요. 일당 $%d" % [spec(k)[0] + Folk.josa(spec(k)[0], "이", "가"), spec(k)[4]]); game.save()
func fire(k: String) -> void:
	if k.begins_with("r") and game.folk.mem.has(int(k.substr(1))): game.folk.mem[int(k.substr(1))].l -= 2.0
	men.erase(k); _off(k); game.save()
func order(k: String, st: String, id := "") -> void:
	if not men.has(k) or men[k].st == "hurt": return
	if st == "post" and not game.estate.mine.has(id): return
	var far: bool = men[k].st != "with" or st == "post"; men[k].st = st; men[k].id = id
	if body.has(k): _say(k, "come" if st == "with" else "post"); if far and st != "with": _off(k)
	game.save()
func _off(k: String) -> void:
	if body.has(k): var p: People.Person = body[k]; body.erase(k); p.ally = false; p.gone = true
func _say(k: String, w: String) -> void:
	if body.has(k) and not body[k].hidden: game.law.say(body[k], LINE[w].pick_random())

func _make(k: String, v: Vector2) -> People.Person:
	var r: Array = spec(k); var o: Dictionary = r[7]; var p: People.Person = game.people.make("crew", v.x, v.y)
	if k.begins_with("r") and not ROSTER.has(k): game.folk.dress_as(p, int(k.substr(1))); p.umb = false; p.ally = true; p.maxhp = r[5] * (1 + .15 * tier(k)); p.hp = p.maxhp; p.weapon = "fist"; o.top = p.top.to_html(false); body[k] = p; return p
	p.long = o.long; p.style = o.style; p.skin = Color(o.skin); p.hair = Color(o.hair); p.beard = o.beard; p.top = Color(o.top); p.legs = Color(o.legs); p.size = o.size; p.jacket = o.jacket
	p.cut = Vector4(.1, 0, 0, 0); p.inner = Color("#d8d4c8"); p.iris = 0.0; p.cheer = .1; p.shape = Vector4(.3, .2, 0, 0); p.seed = float(absi(k.hash()) % 100) / 100.0
	p.ally = true; p.maxhp = r[5] * (1 + .15 * tier(k)); p.hp = p.maxhp; p.weapon = "fist"; p.job = ""; body[k] = p; return p
## 내 눈에 안 띄는 가까운 자리
func _behind() -> Vector2:
	var f := Vector2(sin(game.me.yaw), cos(game.me.yaw)); var o := Vector2(game.px, game.pz); var last := Vector2.INF
	for r in [6.0, 9.0, 13.0, 18.0]:
		for a in [PI, PI * .8, -PI * .8, PI * .6, -PI * .6, PI * .45, -PI * .45, PI * .3, -PI * .3]:
			var v: Vector2 = o + f.rotated(a) * r
			if World.land(v.x, v.y) < .5 or not City.hits(v.x, v.y, .5, City.ground(v.x, v.y) + .6).is_empty() or City.blocked(o.x, o.y, v.x, v.y, 1.0): continue
			if not game.on_screen(v.x, v.y): return v
			last = v
	_miss += 1; if _miss < 6: return Vector2.INF # 숨을 곳이 없으면 조금 기다렸다가 저만치서 걸어온다
	_miss = 0; return last
func door(id: String, i := 0) -> Vector2:
	var p: Dictionary = game.estate.place(id); var s: Vector2 = p.get("street", p.out); return p.at + s * 1.8 + Vector2(-s.y, s.x) * (2.0 if i % 2 == 0 else -2.0) * (1 + i / 2)

# ---------- 매 프레임 ----------
func tick(dt: float) -> void:
	if game.state == "title": return
	_said = maxf(0, _said - dt);
	var me := Vector2(game.px, game.pz); if _trail.is_empty() or _trail[-1].distance_to(me) > 1.5: _trail.append(me); if _trail.size() > 48: _trail.pop_front()
	if men.size():
		if game.car and riding("fix") and game.car.hp < game.car.spec.hp and not game.car.dead and absf(game.car.speed()) > 2: game.car.hp = minf(game.car.spec.hp, game.car.hp + 1.3 * dt)
		if riding("heal") and game.hurt_t < -4 and game.health < game.shops.max_hp and game.state == "play": game.health = minf(game.shops.max_hp, game.health + 3.0 * dt)
	_ride()
	_t -= dt; if _t > 0: return
	_t = .25; _bodies(me); _morning(); _lairs(me)
	var hot: bool = body.values().any(func(p): return p.stance == 1)
	if hot and not _was: for k in body: if body[k].stance == 1: _say(k, "fight"); break
	if _was and not hot and game.state == "play": for k in body: if men[k].st == "with": _say(k, "won"); break
	_was = hot

func _bodies(me: Vector2) -> void:
	for k in body.keys(): # 쓰러지면 병원으로
		var p: People.Person = body[k]
		if p.ko: men[k].st = "hurt"; men[k].till = game.clock + 10.0; p.ally = false; body.erase(k); game.hud.toast("%s 다쳤어요. 10시간 뒤에 돌아와요" % (spec(k)[0] + Folk.josa(spec(k)[0], "이", "가"))); game.save()
		elif p.gone or not game.people.list.has(p): body.erase(k)
	for k in men:
		var m: Dictionary = men[k]
		if m.st == "hurt" and game.clock >= m.till: m.st = "post" if game.estate.mine.has(m.id) else "with"; game.hud.toast("%s 나아서 돌아왔어요" % (spec(k)[0] + Folk.josa(spec(k)[0], "이", "가")))
		if m.st == "post" and not game.estate.mine.has(m.id): m.st = "with"; m.id = ""
		if m.st == "post":
			var v := door(m.id, guards(m.id).find(k)); var d := v.distance_to(me)
			if d < 75 and not body.has(k): _make(k, v).yaw = atan2(game.estate.place(m.id).out.x, game.estate.place(m.id).out.y)
			elif d > 100 and body.has(k): _off(k)
		elif m.st == "with" and not body.has(k) and game.state == "play" and not game.me.inside and not game.car and not _odd():
			var v := _behind(); if v != Vector2.INF: _make(k, v)
		elif m.st == "with" and body.has(k) and not body[k].hidden and not game.car and not game.me.inside and not _odd() and me.distance_to(Vector2(body[k].x, body[k].z)) > 40:
			var v := _behind(); if v != Vector2.INF: _put(body[k], v)
## 따라올 수 없는 곳: 물속, 말 위, 지붕, 놀이 기구
func _odd() -> bool: return game.saddle.on != null or game.moves.swims(game.me) or not game.me.mo.is_empty() or game.street.transit.ride or game.sights.ride or absf(game.me.y - City.ground(game.px, game.pz)) > 1.5
func _put(p: People.Person, v: Vector2) -> void: p.x = v.x; p.z = v.y; p.y = City.ground(v.x, v.y); p.vy = 0; p.from = Vector3.INF

func seats() -> int:
	var c: Cars.Car = game.car; return 0 if c == null or c.spec.has("cls") else 1 if c.type == "sport" else MAX
func aboard() -> Array: return body.keys().filter(func(k): return men[k].st == "with" and body[k].hidden)

## 탄 사람은 차와 함께 옮기고, 내가 내리면 곁에 내려 준다
func _ride() -> void:
	var me := Vector2(game.px, game.pz); var i := 0; var f := Vector2(sin(game.me.yaw), cos(game.me.yaw))
	for k in aboard():
		var p: People.Person = body[k]
		if game.car: p.x = game.px; p.z = game.pz; p.y = game.car.y; continue
		if _odd(): body.erase(k); p.gone = true; continue
		var v := me
		for a in [PI, PI * .7, -PI * .7, PI * .5, -PI * .5, 0.0]:
			var q: Vector2 = me + f.rotated(a + i * .5) * (3.4 + i * .6)
			if City.hits(q.x, q.y, .4, City.ground(q.x, q.y) + .6).is_empty() and World.land(q.x, q.y) > .5 and not game.cars.list.any(func(c): return Vector2(c.x, c.z).distance_to(q) < 1.6): v = q; break
		i += 1; _put(p, v); p.hidden = false; p.yaw = game.me.yaw

## 부하 한 사람의 움직임 (people.gd가 부른다)
func act(p: People.Person, dt: float) -> void:
	var k = body.find_key(p); if k == null: p.gone = true; return
	p.speed = 0; p.cool -= dt; var m: Dictionary = men[k]; var o := Vector2(p.x, p.z); var me := Vector2(game.px, game.pz)
	if m.st == "with" and game.car:
		p.stance = 0; p.aim = false
		if aboard().size() < seats() and (o.distance_to(me) < 3.6 or o.distance_to(me) > 25): p.hidden = true; return
		if seats() > 0 and aboard().size() < seats() and absf(game.car.speed()) < 6: _walk(p, me, 6.4, dt)
		return
	var t := _foe(p, 26.0 if m.st == "with" else 34.0)
	if t: _fight(p, k, t, dt); return
	p.stance = 0; p.aim = false; p.weapon = "fist"; if p.hp < p.maxhp: p.hp = minf(p.maxhp, p.hp + 6 * dt)
	if m.st == "post":
		var v := door(m.id, guards(m.id).find(k)); if o.distance_to(v) > 1.0: _walk(p, v, 1.6, dt)
		else:
			var w: Vector2 = game.estate.place(m.id).out; if me.distance_to(o) < 5: w = me - o; if _said <= 0 and not game.car: _said = 40.0; _say(k, "hello")
			p.yaw = lerp_angle(p.yaw, atan2(w.x, w.y), minf(1, 4 * dt))
		return
	if game.me.inside != p.inside or _odd(): return
	var i := body.keys().find(k); var f := Vector2(sin(game.me.yaw), cos(game.me.yaw)); var to: Vector2 = me - f * [.6, .8, 1.3][i % 3] + Vector2(-f.y, f.x) * [1.7, -1.7, 2.8][i % 3] # 화면 가운데를 가리지 않게 옆에 선다
	if City.hits(to.x, to.y, .4, p.y + .5).size(): to = me - f * (1.4 + .9 * i) - Vector2(-f.y, f.x) * [1.5, -1.5, 2.2][i % 3] # 벽이면 반대쪽에
	var l := o.distance_to(me)
	if l > 3.8 or p.did == "go" and o.distance_to(to) > .7:
		p.did = "go"; var sp: float = 7.6 if l > 9 else maxf(game.me.speed, 2.2) if l < 4.5 else maxf(game.me.speed + .6, 4.6); _walk(p, to if not City.blocked(o.x, o.y, to.x, to.y, 1.0, p.y, p.y) else _trace(o), sp, dt)
		if l < 3.8 and game.me.speed < .2 and Vector2(p.x, p.z).distance_to(o) < sp * dt * .4: p.did = "" # 더 못 가면 제자리걸음하지 않고 선다
	else: p.did = ""; if l < 3 and game.me.speed < .2: p.yaw = lerp_angle(p.yaw, game.me.yaw + [.5, -.5, 0.0][i % 3], minf(1, 2 * dt))
## 벽에 가렸으면 내가 지나온 자국 가운데 보이는 가장 새 것으로
func _trace(o: Vector2) -> Vector2:
	for i in range(_trail.size() - 1, -1, -2): if not City.blocked(o.x, o.y, _trail[i].x, _trail[i].y, 1.0): return _trail[i]
	return _trail[-1]
func _walk(p: People.Person, v: Vector2, sp: float, dt: float) -> void:
	var d := (v - Vector2(p.x, p.z)); if d.length() < .05: return
	d = d.normalized(); p.speed = sp; People.pace(p, sp, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); var x0 := p.x; var z0 := p.z; game.people.move(p, d.x, d.y, sp, dt)
	if Vector2(p.x - x0, p.z - z0).length() < sp * dt * .3: game.people.move(p, -d.y, d.x, sp * .7, dt) # 걸리면 옆으로 돌아간다
func _foe(p: People.Person, r: float) -> People.Person:
	var t: People.Person = null
	for q: People.Person in game.people.list:
		if q.kind != "foe" or q.ko or q.down > .8 or q.wait or q.inside != p.inside or absf(q.y - p.y) > 3: continue
		var l := Vector2(q.x - p.x, q.z - p.z).length(); if l < r: r = l; t = q
	return t
func _fight(p: People.Person, k: String, t: People.Person, dt: float) -> void:
	var arm: String = spec(k)[6]; var d := Vector2(t.x - p.x, t.z - p.z); var l := d.length() + .001; d /= l; p.stance = 1; p.weapon = arm; if p.at > 0: return
	p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 10 * dt)); var s := 1.0 + .12 * tier(k)
	if arm == "pistol" and not City.blocked(p.x, p.z, t.x, t.z, 1.3, p.y, t.y) and l < 24:
		p.aim = true
		if l < 5: _walk(p, Vector2(p.x, p.z) - d * 2, 2.2, dt); p.yaw = atan2(d.x, d.y)
		if p.cool <= 0 and not _mine_between(p, d, l): p.cool = randf_range(1.1, 1.8) / s; var miss := .02 + l * .0014; p.kick = 1; p.joltv.x -= 1.4; game.fight.shoot(p, atan2(d.x, d.y) + randf_range(-miss, miss), 30, 22.0 * s, t); game.fight._bang(p, l)
		return
	p.aim = false
	if l > 1.35: _walk(p, Vector2(t.x, t.z), 5.4, dt)
	elif p.cool <= 0: game.fight.start_move(p, ["bat1", "bat2"].pick_random() if arm == "bat" else ["jab", "cross", "kick"].pick_random()); p.cool = randf_range(.6, 1.2) / s
func _mine_between(p: People.Person, d: Vector2, l: float) -> bool: ## 내가 총알 앞에 있나
	var v := Vector2(game.px - p.x, game.pz - p.z); var a := v.dot(d); return a > 0 and a < l and absf(v.cross(d)) < .8
## 부하가 있는 자리에서 상대가 쓰러지면 경험이 쌓인다
func learn(v: People.Person) -> void:
	if v.kind != "foe": return
	for k in body:
		if Vector2(body[k].x - v.x, body[k].z - v.z).length() > 25 or body[k].hidden: continue
		var a := tier(k); men[k].xp += 1
		if tier(k) > a: body[k].maxhp = spec(k)[5] * (1 + .15 * tier(k)); body[k].hp = body[k].maxhp; game.hud.toast("%s 성장했어요: %s" % [spec(k)[0] + Folk.josa(spec(k)[0], "이", "가"), TIER[tier(k)]]); _say(k, "up")

## 아침마다 일당과 보호비
func _morning() -> void:
	var day: int = game.estate.today(); if _day < 0 or day < _day: _day = day
	if day == _day: return
	_day = day; var paid := 0
	for k in men.keys():
		var w: int = spec(k)[4]
		if game.cash >= w: game.cash -= w; paid += w; men[k].owe = 0
		else:
			men[k].owe += 1
			if men[k].owe >= 2: game.hud.toast("일당을 못 받아서 %s 떠났어요" % (spec(k)[0] + Folk.josa(spec(k)[0], "이", "가"))); fire(k)
	if paid: game.hud.toast("부하들 일당  -$%s" % game.hud.won(paid))
	if deal == "" and game.estate.mine.size() > 1: demand()

# ---------- 핀치 패 ----------
func demand() -> void:
	deal = "ask"; game.hud.toast("핀치 패가 가게를 지켜 준다며 돈을 달래요. '내 가게'에서 정하세요"); Sfx.play("star", .6); game.save()
func cut() -> float: return (CUT * (.5 if has("deal") else 1.0)) if deal == "pay" else 0.0
## 모든 가게의 수입에 곱한다
func trade() -> float: return (1 + (.15 if has("deal") else 0.0) + .1 * lairs.size()) * (1 - cut())
func deal_items() -> Array:
	match deal:
		"ask": return [{n = "핀치 패에게 돈 내기", d = "수입의 25%를 떼 가지만 습격하지 않아요", p = -1, f = settle.bind("pay")}, {n = "거절하기", d = "습격이 와요. 근거지 세 곳을 무너뜨리면 두목이 나와요", p = -1, f = settle.bind("war")}]
		"pay": return [{n = "핀치 패에게 그만 내기", d = "지금은 수입의 %d%%를 떼 가요. 끊으면 습격이 와요" % roundi(cut() * 100), p = -1, f = settle.bind("war")}]
		"war": return [{n = "핀치 패와 싸우는 중 · %d/4" % lairs.size(), d = "지도의 '적' 표시로 가세요. 무너뜨릴 때마다 모든 가게 수입 +10%", p = -1, on = true, f = func(): pass}]
	return []
func settle(d: String) -> void:
	deal = d; game.shops.note = "이제 핀치 패가 건드리지 않아요" if d == "pay" else "전쟁이에요. 지도에 근거지가 표시됐어요"; Sfx.play("coin" if d == "pay" else "star", .7); game.save()
## 지금 노릴 수 있는 근거지. 셋을 무너뜨리면 두목의 집이 나온다
func open_lairs() -> Array:
	if deal != "war": return []
	_places(); var o := []; for i in 3: if not lairs.has(i): o.append(i)
	return o if o.size() else [3] if not lairs.has(3) else []
func _places() -> void:
	if spots.size(): return
	var l := []; for q in World.lots: var v := Vector2(q[0], q[1]); if q[5] == "fact" and not World.out(v.x, v.y): l.append(v)
	if l.is_empty(): for q in World.lots: l.append(Vector2(q[0], q[1]))
	l.sort_custom(func(a, b): return a.x * 1.7 + a.y < b.x * 1.7 + b.y); var from: Vector2 = Town.start; var best := []
	for v in l: if v.distance_to(from) < 2200: best.append(v)
	if best.size() < 8: best = l
	spots = [best[0]]
	while spots.size() < 4: # 서로 가장 멀리 떨어진 곳
		var far: Vector2 = best[0]; var fd := -1.0
		for v in best:
			var d := 1e9; for s in spots: d = minf(d, s.distance_to(v))
			if d > fd: fd = d; far = v
		spots.append(far)
	spots = spots.map(func(v): return Town.walk(v))
func _lairs(me: Vector2) -> void:
	if gang.size():
		var at: Vector2 = spots[gang.i]
		if not gang.on and at.distance_to(me) > 130: _clear_gang(); return
		if not gang.on and gang.foes.any(func(f): return not f.wait or f.ko) and game.active < 0 and game.job.is_empty() and not game.jobs.on() and not game.me.inside: gang.on = true; game.job = {own = true}; game.target = null; Sfx.play("star", .7)
		return
	if game.active >= 0 or game.stars > 0 or game.me.inside: return
	for i in open_lairs():
		if spots[i].distance_to(me) < 85:
			var o := _tough(); o.wait = true; if i == 3: o.boss = 420.0
			gang = {i = i, foes = game.fight.spawn(spots[i], 5 + lairs.size(), o), on = false, more = 1}; break
## 근거지를 하나씩 잃을수록 남은 패가 더 단단히 버틴다
func _tough() -> Dictionary: return {w = ["pistol", "bat", "pistol", "smg" if lairs.size() > 1 else "pistol", "bat"] if lairs.size() < 3 else ["pistol", "bat", "shotgun", "smg", "bat"], hp = 62.0 + 7.0 * lairs.size(), skill = 1.05 + .06 * lairs.size(), r = 7.0}
func _backup(n: int) -> void: ## 반쯤 쓰러지면 뒤쪽에서 지원이 온다
	var at: Vector2 = spots[gang.i]; var me := Vector2(game.px, game.pz); var d := (at - me).normalized() if at.distance_to(me) > 1 else Vector2(0, 1); var v := at + d * 14
	for a in [0.0, .8, -.8, 1.6, -1.6]:
		var q := at + d.rotated(a) * 16; if World.land(q.x, q.y) > .5 and City.hits(q.x, q.y, .6, City.ground(q.x, q.y) + .6).is_empty(): v = q; break
	var o := _tough(); o.r = 3.0; gang.more -= 1; gang.foes += game.fight.spawn(v, n, o); game.hud.toast("핀치 패의 지원이 왔어요!"); Sfx.play("star", .6)
func _clear_gang() -> void:
	for f in gang.foes: if not f.ko: f.gone = true
	gang = {}
## 근거지 싸움이 벌어지는 동안 매 프레임. 진행 중이면 참
func step() -> bool:
	if gang.is_empty() or not gang.on: return false
	var n: int = gang.foes.filter(func(f): return not f.ko and not f.gone).size(); game.hud.objective = "핀치 패를 쓰러뜨리세요  ·  %d명 남음" % n
	if gang.more > 0 and n <= gang.foes.size() / 2: _backup(3 + lairs.size() / 2); return true
	if n == 0:
		var i: int = gang.i; var pay := 1200 if i < 3 else 6000; lairs[i] = true; gang = {}; game.estate._clear(); game.cash += pay; game.law.shame(-5)
		if i == 3: deal = "done"; game.hud.passed("사일러스 핀치를 몰아냈어요", pay); game.hud._title = "이제 이 도시의 가게는 안전해요"
		else: game.hud.passed("핀치 패 근거지 %d/3" % lairs.size(), pay); game.hud._title = "근거지를 무너뜨렸어요"
		game.hud._sub = "모든 가게 수입 +10%%  ·  +$%s" % game.hud.won(pay); Sfx.play("win"); game.save()
	elif spots[gang.i].distance_to(Vector2(game.px, game.pz)) > 130: drop(); game.estate._clear(); game.hud.toast("근거지에서 물러났어요")
	return true
func drop() -> void:
	if gang.size(): _clear_gang()

# ---------- 저장 ----------
func pack() -> Dictionary: return {men = men, deal = deal, lairs = lairs.keys()}
func unpack(d: Dictionary) -> void:
	wipe(); deal = str(d.get("deal", "")); var o: Dictionary = d.get("men", {})
	for i in d.get("lairs", []): lairs[int(i)] = true
	for k in o:
		if men.size() >= MAX or not ROSTER.has(k) and not (k.begins_with("r") and k.substr(1).is_valid_int() and int(k.substr(1)) < game.folk.souls.size()): continue
		if not ROSTER.has(k): know(int(k.substr(1)))
		var q: Dictionary = o[k]; men[k] = {st = str(q.get("st", "with")), id = str(q.get("id", "")), xp = int(q.get("xp", 0)), owe = int(q.get("owe", 0)), till = float(q.get("till", 0))}
func wipe() -> void:
	drop(); for k in body.keys(): _off(k)
	men = {}; deal = ""; lairs = {}; _day = -1; _was = false
