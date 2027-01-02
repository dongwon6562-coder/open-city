class_name Law
extends Node
## 범죄와 추적: 목격자 신고, 경찰이 아는 인상착의, 수색 구역, 평판, 소문

const REP := ["조용한 이웃", "거친 손", "골칫거리", "무법자", "도시의 공포"]
const PRICE := {armor = 900, hatch = 120, sedan = 180, sport = 600, van = 160, suv = 220, truck = 170, taxi = 150, police = 400, moto = 420, cruiser = 380, scooter = 90, jet = 300, speed = 900, fisher = 700, patrol = 1500}
const HELLO := ["안녕하세요!", "오늘 바람이 좋네요.", "어, 반가워요.", "로지스 다이너 가 봤어요? 끝내줘요.", "조심히 다녀요.", "그 배낭 멋진데요?", "비 온다던데 우산 챙겼어요?"]
const RAIN_HELLO := ["비가 많이 오네요.", "우산도 없이 다녀요?", "길 미끄러워요, 조심해요."]
const SCARED := ["가, 가져가요!", "제발 때리지 마요!", "다 드릴게요!", "신고 안 할게요, 정말요!"]
const LAUGH := ["뭐래, 비켜요.", "장난하지 마요.", "바쁜 사람 붙잡고 왜 이래."]
const NAMES := ["항구토박이", "버거러버", "새벽배송", "메이플힐주민", "등대지기", "퇴근하고싶다", "고양이집사", "버스놓침"]
const POSTS := {
	fight = ["%s에서 방금 싸움 났어. 무서워서 뛰었다", "%s 길 한복판에서 주먹질이라니"],
	shot = ["%s에서 총소리 들은 사람? 나만 들은 거 아니지?", "%s 근처 가지 마세요. 총 쏘는 사람 있어요"],
	car = ["%s에서 누가 남의 차 몰고 갔대. 다들 문 잠가", "내 차가 %s에서 사라졌어…"],
	run = ["%s에서 차가 사람을 치고 갔어요. 신고했어요", "%s 도로 너무 위험하다 진짜"],
	rob = ["%s 가게 털렸대. 오늘 문 닫았더라", "방금 %s에서 강도 봤어. 손 떨린다"],
	pry = ["%s에서 도둑이 남의 집 문을 땄대. 다들 문단속해", "방금 %s 우리 건물에 모르는 사람이 들어왔어요"],
	escape = ["%s에서 경찰차 다섯 대가 허탕 치고 갔다", "%s에서 경찰 따돌린 사람 누구냐 ㅋㅋ"],
	race = ["%s 도로에서 레이스하는 소리에 잠 깼다"],
	hello = ["%s에서 모르는 사람이 인사해 줬다. 기분 좋네"],
}

var game; var rep := 0.0; var known := {}; var sus := 0.0; var feed := []; var pop_t := 0.0; var _t := 0.0; var fence_n := 0.0; var _fence_t := 0.0; var _post_t := 0.0; var node: Node3D

func setup(g) -> void:
	game = g; node = g.make_marker(Color("#ffb03a")); node.position = Vector3(Town.fence.x, City.ground(Town.fence.x, Town.fence.y), Town.fence.y); node.visible = true
	var l := Label3D.new(); l.text = "장물 창고"; l.font = load("res://assets/font/BlackHanSans-Regular.ttf"); l.font_size = 72; l.pixel_size = .006; l.outline_size = 18; l.modulate = Color("#ffd89a"); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 4.2; l.visibility_range_end = 60; node.add_child(l)

func level() -> int: return 4 if rep >= 80 else 3 if rep >= 50 else 2 if rep >= 25 else 1 if rep >= 8 else 0
func shame(n: float) -> void:
	var a := level(); rep = clampf(rep + n, 0, 100)
	if level() != a: game.hud.toast("평판: %s" % REP[level()])

func post(k: String) -> void:
	if _post_t > 0 and k != "rob": return
	_post_t = 14; var a: Array = POSTS[k]; feed.push_front("@%s  %s" % [NAMES[randi() % NAMES.size()], a[randi() % a.size()] % City.place_name(game.px, game.pz, game.me.y)]); pop_t = 6
	if feed.size() > 6: feed.pop_back()

# ---------- 인상착의 ----------
func wear_key() -> String: return "%s%s%s%s" % [game.me.top.to_html(false), game.me.jacket, game.me.hat, game.me.kit]
func car_key(c) -> String: return c.type + c.color.to_html(false)
func learn(cam := false) -> void: # 경찰이 지금 모습을 알게 된다
	if game.car: known.car = {k = car_key(game.car), t = 240.0}
	if not game.car or cam: known.wear = {k = wear_key(), t = 240.0}
func match_wear() -> bool: return known.has("wear") and known.wear.k == wear_key()
func match_car() -> bool: return known.has("car") and game.car != null and known.car.k == car_key(game.car)

# ---------- 범죄와 목격 ----------
func cop_sees(r := 40.0) -> bool:
	if game.rooms.cur: return game.people.list.any(func(p): return p.kind == "cop" and p.inside and p.down <= 0)
	if game.chase.sees(): return true
	for c in game.cars.list: if c.mode == "police" and not c.dead and c.driver and Vector2(c.x - game.px, c.z - game.pz).length() < r and not City.blocked(c.x, c.z, game.px, game.pz, 1.5, c.y, game.me.y): return true
	for p in game.people.list: if p.kind == "cop" and p.down <= 0 and not p.inside and Vector2(p.x - game.px, p.z - game.pz).length() < r: return true
	return false

func crime(k: float, tag := "fight") -> void:
	k *= 1 + .08 * level(); if not game.rooms.cur or tag == "rob": game.folk.deed(Vector2(game.px, game.pz), tag, -k * 9.0)
	if cop_sees(): learn(); add(k); post(tag); return
	if game.stars > 0: add(k * .6); return
	var w := []; var rk: int = game.folk.rank(game.folk.here()) # 동네 영웅은 눈감아 주고, 미움받는 사람은 더 빨리, 더 많이 신고한다
	for p in game.people.list:
		if p.kind != "ped" or game.folk.like(p) >= 3 or p.ko or p.down > 0 or p.hidden or p.hands > 0 or p.inside != game.me.inside: continue
		var d := Vector2(p.x - game.px, p.z - game.pz).length()
		if d < 30 and not City.blocked(p.x, p.z, game.px, game.pz, 1.3, p.y, game.me.y): if rk < 4 or k > .7 or randf() < .5: w.append([d, p])
	w.sort_custom(func(a, b): return a[0] < b[0])
	var n := 0
	for e in w:
		var p: People.Person = e[1]
		if p.call > 0: p.callk += k; n += 1; continue
		if n >= (3 if rk <= 1 else 2): break
		p.call = randf_range(5.0, 7.5) * (.7 if rk <= 1 else 1.0); p.callk = k; p.calltag = tag; p.callcar = car_key(game.car) if game.car else ""; p.callwear = "" if game.car else wear_key(); p.flee = 1.8; p.fx = game.px; p.fz = game.pz; n += 1

func add(k: float) -> void:
	game.heat = minf(5.9, game.heat + k); var s := int(game.heat)
	if s > game.stars: game._set_stars(s)

## 신고 전화 중인 시민. true면 다른 행동을 하지 않는다
func calling(p: People.Person, dt: float) -> bool:
	if p.call <= 0: return false
	if p.flee > 0: return false
	p.call -= dt; p.speed = 0; p.yaw = lerp_angle(p.yaw, atan2(game.px - p.x, game.pz - p.z), minf(1, 4 * dt))
	if p.call <= 0:
		if p.callcar != "": known.car = {k = p.callcar, t = 240.0}
		if p.callwear != "": known.wear = {k = p.callwear, t = 240.0}
		add(maxf(p.callk, 1.0 - game.heat if p.callk >= .35 else 0.0)); post(p.calltag); p.call = 0; p.flee = 5; p.fx = game.px; p.fz = game.pz
		game.hud.toast("목격자가 신고했어요" if game.stars > 0 else "누군가 신고했어요. 조심하세요")
	return true

# ---------- 시민과 이야기 ----------
func near_ped(r := 4.2) -> People.Person:
	if game.car or game.state != "play" or game.fight.in_fight() or game.heist.mode == "sneak": return null
	var b: People.Person = null; var bd := r; var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw))
	for p in game.people.list:
		if not p.kind in ["ped", "clerk"] or p.hidden or p.down > 0 or p.inside != game.me.inside: continue
		var d := Vector2(p.x - game.px, p.z - game.pz); var l := d.length()
		if l < bd and (l < 1.6 or f.dot(d / l) > .3): bd = l; b = p
	return b

func say(p: People.Person, s: String) -> void: p.say = s; p.say_t = 2.8
func greet(p: People.Person) -> void:
	game.me.yaw = atan2(p.x - game.px, p.z - game.pz); game.me.hello = 1.2; p.stop = 2.6; p.toward = atan2(game.px - p.x, game.pz - p.z)
	if game.folk.sorry(p): return
	if p.kind == "ped" and (level() >= 3 and game.folk.like(p) < 1 or game.folk.like(p) <= -3): say(p, "히익…!"); p.flee = 5; p.fx = game.px; p.fz = game.pz; return
	if p.id >= 0:
		if game.folk.like(p) >= 3: Sfx.voice("laugh", p.fem, Vector3(p.x, p.y + 1.6, p.z), .45)
		p.hello = 1.4; var w: String = game.ties.word(p); say(p, w if w != "" else game.folk.line(p)); p.say_t = 4.2 if w == "" else 6.0; p.stop = maxf(p.stop, 4.2); game.folk.meet(p); if not p.met: p.met = true; rep = maxf(0, rep - .8)
		return
	p.hello = 1.4; var a := RAIN_HELLO if game.weather.rain > .3 and randf() < .6 else HELLO; say(p, "어서 오세요!" if p.kind == "clerk" else a[randi() % a.size()])
	if not p.met: p.met = true; rep = maxf(0, rep - .8); if randf() < .15: post("hello")

func threaten(p: People.Person) -> void:
	var me: People.Person = game.me; me.yaw = atan2(p.x - me.x, p.z - me.z); me.stance = 3; var armed: bool = game.fight.weapon != "fist"
	if p.kind == "clerk": game.rooms.threat(p); return
	shame(.8)
	if p.call > 0 and randf() < (.95 if armed else .7): p.call = 0; p.hands = 5; p.stop = 5; say(p, "시, 신고 안 했어요!"); return
	var r := randf() + (.35 if armed else 0.0) + level() * .08
	if p.robbed: say(p, "이제 아무것도 없어요!"); p.hands = 3; p.stop = 3; return
	if r > .5:
		p.hands = 4; p.stop = 4; p.robbed = true; var n := randi_range(4, 32); game.cash += n; say(p, SCARED[randi() % SCARED.size()]); Sfx.play("coin", .7); game.hud.toast("+$" + game.hud.won(n)); crime(.35, "rob"); p.after = true; game.folk.feel(p, -3, "rob")
	elif r > .25: say(p, LAUGH[randi() % LAUGH.size()]); p.stop = 1
	else: say(p, "한번 해보자는 거야?"); p.kind = "foe"; p.grudge = 16; p.weapon = "fist"; p.flee = 0

# ---------- 매 프레임 ----------
func tick(dt: float) -> void:
	_post_t -= dt; pop_t -= dt; rep = maxf(0, rep - dt * .012); fence_n = maxf(0, fence_n - dt / 90); _fence_t -= dt
	_pursuit(dt); _fence()
	for k in known.keys():
		known[k].t -= dt
		if known[k].t <= 0: known.erase(k)
	_t -= dt
	if _t > 0: return
	_t = .25
	if game.stars > 0:
		sus = 0
		if game.seen: learn()
		return
	if level() >= 3 and not game.rooms.cur and not game.car: # 악명이 높으면 시민이 피한다
		for p in game.people.list: if p.kind == "ped" and p.flee <= 0 and p.down <= 0 and p.bag == 0 and game.folk.like(p) < 1 and Vector2(p.x - game.px, p.z - game.pz).length() < 7: p.flee = 4; p.fx = game.px; p.fz = game.pz
	if known.is_empty() or game.state != "play": sus = 0; return
	if game.active >= 0 and game.story.b.get("k", "") in ["hunt", "fight"]: sus = 0; return # 미션에서 쫓기거나 싸우는 동안에는 지나가던 경찰이 옛 신고로 알아보지 않는다
	var hot: bool = match_car() if game.car else match_wear() or (known.has("wear") and game.fight.weapon != "fist")
	var see := cop_sees(26)
	if hot and see and not game.wings.aloft():
		sus += .25 / 1.8
		if sus >= 1: sus = 0; game.heat = 1; game._set_stars(1); game.hud.toast("경찰이 알아봤어요!")
	else:
		sus = maxf(0, sus - .1)
		if not see: # 안 보이는 곳에서 바꾸면 지워진다
			if known.has("wear") and not game.car and not match_wear(): known.erase("wear"); game.hud.toast("경찰이 찾는 옷차림이 아니에요")
			if known.has("car") and game.car and not match_car(): known.erase("car"); game.hud.toast("경찰이 찾는 차가 아니에요")

func zone() -> float: return 60.0 + game.stars * 18

func _pursuit(dt: float) -> void:
	if game.stars == 0: game.heat = maxf(0, game.heat - dt * .04); game.bust = 0; return
	var far: float = game.pursuit.sight(55.0 if not game.car or absf(game.car.speed()) < 8 else 80.0); var hide: bool = game.pursuit.hidden(); var new_: bool = game.pursuit.disguised(); game.seen = false; var near := false; var inside: bool = game.rooms.cur != null
	for c in game.cars.list:
		if c.mode != "police" or c.dead or inside: continue
		var d := Vector2(c.x - game.px, c.z - game.pz).length()
		if c.type == "patrol": # 물 위에서는 멀리서도 보인다. 나란히 붙어 멈추면 잡는다
			if d < 130 and not City.blocked(c.x, c.z, game.px, game.pz, 1.8, c.y, game.me.y): game.seen = true
			if d < 8.5 and game.car and Rides.boat(game.car) and absf(game.car.speed()) < 3.5: near = true
			continue
		if d < minf(20, far * .55) and absf(c.y - game.me.y) < 4 or (d < far and not City.blocked(c.x, c.z, game.px, game.pz, 1.5, c.y, game.me.y)): game.seen = true
		var slow: bool = game.car == null or game.pursuit.stopped > .9
		if d < 13 and slow and absf(c.speed()) < 4 and not c.officer and game.state == "play":
			var f: Vector2 = c.fwd(); var p: People.Person = game.people.make("cop", c.x + f.y * 1.8, c.z - f.x * 1.8); p.car = c; c.officer = p; game.cars.ride_in(p, c, 1.0, true)
	for p in game.people.list:
		if p.kind == "cop" and p.down <= 0 and p.inside and inside and game.rooms.cur.has("nav"):
			if game.homes.sees(p): game.seen = true; near = near or Vector2(p.x - game.px, p.z - game.pz).length() < 1.6
		elif p.kind == "cop" and p.down <= 0 and p.inside == game.me.inside:
			var d := Vector2(p.x - game.px, p.z - game.pz).length()
			if d < minf(far, 55) * .73 and (absf(p.y - game.me.y) < 3 or not City.blocked(p.x, p.z, game.px, game.pz, 1.5, p.y, game.me.y)): game.seen = true
			if d < (3.0 if game.car else 1.8) and absf(p.y - game.me.y) < 1.8 and (game.car == null or absf(game.car.speed()) < 3): near = true
	if game.wings.high() > 40.0 and (game.wings.aloft() or game.wings.falling()): game.seen = false # 땅의 경찰은 하늘까지 보지 못한다
	if game.wings.aloft(): near = false
	if game.chase.sees() and not hide and not new_: game.seen = true
	if game.moves.sunk(): game.seen = false # 물속에서는 보이지 않는다
	if near: game.bust += dt / 1.9
	else: game.bust = maxf(0, game.bust - dt * .8)
	if game.bust >= 1 and game.state == "play": game.go_down("체포됐다")
	if game.seen: game.last_seen = Vector2(game.px, game.pz); game.unseen = 0; return
	if inside: return
	if game.unseen < 2.2 and not hide and not new_: game.last_seen = Vector2(game.px, game.pz) # 막 놓쳤을 때는 어디로 갔는지 안다
	var out: bool = Vector2(game.px, game.pz).distance_to(game.last_seen) > zone()
	game.unseen += dt * (1.5 if hide or new_ else 1.0 if out else .4)
	if game.unseen > 6 + game.stars * 2: lose()
func lose() -> void: game.clear_stars(); post("escape"); Sfx.play("win", .6); game.hud.toast("따돌렸어요. 경찰이 인상착의를 기억해요" if known.size() else "경찰을 따돌렸어요")

func _fence() -> void:
	var c: Cars.Car = game.car
	if not c or game.heist.carry.size() or game.enter_t > 0 or _fence_t > 0 or game.stars > 0 or game.active >= 0 or game.jobs.on() or absf(c.speed()) > 2 or Vector2(c.x, c.z).distance_to(Town.fence) > 5: return
	_fence_t = 4
	if c.own >= 0: game.hud.toast("내 차는 팔 수 없어요"); return
	if c.mission or c.dead: return
	var n := int(PRICE.get(c.type, 150) * (.3 + .7 * c.hp / c.spec.hp) / (1 + fence_n)); fence_n += .6; game.toggle_car(); c.gone = true; game.cars.list.erase(c); game.cash += n; Sfx.play("win", .7); game.hud.toast("차를 넘겼어요  +$%s" % game.hud.won(n)); known.erase("car"); game.save()
