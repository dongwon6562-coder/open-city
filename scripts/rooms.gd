class_name Rooms
extends Node3D
## 걸어 들어가는 가게와 강도. 방은 같은 자리의 땅속(FLOOR)에 있어서 바깥 도시는 그대로 움직인다

const FLOOR := -40.0
static func all() -> Array:
	return Town.seat([
		{id = "mart0", k = "mart", name = "웨이브 마트 다운타운점", near = Vector2(120, 250)},
		{id = "mart1", k = "mart", name = "웨이브 마트 올드 마켓점", near = Vector2(-200, 320)},
		{id = "mart2", k = "mart", name = "웨이브 마트 벨포드점", near = Vector2(240, -420), kinds = ["row"]},
		{id = "gem0", k = "gem", name = "펄 주얼리", near = Vector2(70, 360)},
		{id = "gem1", k = "gem", name = "라이트하우스 주얼리", near = Vector2(-260, 330)},
		{id = "mart3", k = "mart", name = "웨이브 마트 린던점", near = Vector2(760, -440)},
		{id = "mart4", k = "mart", name = "웨이브 마트 브릭야드점", near = Vector2(-880, 130), kinds = ["row"]},
		{id = "mart5", k = "mart", name = "웨이브 마트 코랄 비치점", near = Vector2(100, 1170)},
		{id = "gem2", k = "gem", name = "스크린 스퀘어 보석관", near = Vector2(30, -160)},
		{id = "bar0", k = "bar", name = "랜턴 바", near = Vector2(150, 340)}, {id = "bar1", k = "bar", name = "레드 도어", near = Vector2(-280, 280), kinds = ["old"]}, {id = "bar2", k = "bar", name = "도크 나인", near = Vector2(660, 380), kinds = ["fact", "row"]},
		{id = "bar3", k = "bar", name = "블루 룸", near = Vector2(-60, -100)}, {id = "bar4", k = "bar", name = "오말리 펍", near = Vector2(280, -380), kinds = ["row"]}, {id = "bar5", k = "bar", name = "앵커 바", near = Vector2(-20, 1160)},
		{id = "bar6", k = "bar", name = "웨스트게이트 탭룸", near = Vector2(-860, -160)}, {id = "bar7", k = "bar", name = "린던 라운지", near = Vector2(860, -440)}, {id = "bar8", k = "bar", name = "힐사이드 펍", near = Vector2(-90, -940), kinds = ["row"]}, {id = "bar9", k = "bar", name = "캐너리 하우스", near = Vector2(1080, 200), kinds = ["row"]},
		{id = "lobby0", k = "lobby", name = "하버 타워 로비", near = Vector2(60, 440), kinds = ["tower"]}, {id = "lobby1", k = "lobby", name = "미드타운 센터", near = Vector2(-100, -160), kinds = ["tower"]}, {id = "lobby2", k = "lobby", name = "린던 비즈니스 센터", near = Vector2(900, -500), kinds = ["mid"]}, {id = "lobby3", k = "lobby", name = "웨스트게이트 플라자", near = Vector2(-980, -260), kinds = ["mid"]},
		{id = "clinic0", k = "clinic", name = "시티 병원", near = Vector2(230, 60)}, {id = "cops0", k = "cops", name = "다운타운 경찰서", near = Vector2(-40, 400)},
	] + _more() + _village() + Bank.all())
## 1.1.2에서 새로 문을 연 곳들: 종류마다 [이름, x, z]. V가 붙으면 시골 마을
const MORE := {
	cafe = [["데일리 그라인드", 40, 70], ["코너 컵 다운타운", 170, 330], ["노스 로스트", -40, -260], ["블루 케틀", -300, 240], ["코너 컵 벨포드", 330, -430], ["린던 원두집", 820, -520], ["웨스트게이트 커피", -950, -210], ["힐사이드 커피", 10, -870], ["캐너리 로스터스", 1120, 240], ["비치 커피", 40, 1140], ["브릭야드 컵", -910, 210], ["피어 커피", 730, 360], ["그레이슨 커피", 580, -6780, 1], ["실버 크릭 아침집", -3450, -2560, 1], ["이글 포인트 커피", -3090, 540, 1], ["레이크사이드 커피", -600, -4130, 1]],
	wash = [["스핀 사이클", 90, 180], ["버블 앤드 폴드", -170, 260], ["벨포드 빨래방", 220, -460], ["브릭야드 빨래방", -820, 120], ["린던 빨래방", 790, -400], ["캐너리 빨래방", 1060, 240], ["힐사이드 빨래방", -120, -980], ["그레이슨 빨래방", 660, -6640, 1]],
	barber = [["샤프 컷", 0, 330], ["더 체어", -250, 360], ["벨포드 이발소", 300, -340], ["브릭야드 이발소", -900, 90], ["캐너리 이발소", 1130, 120], ["미드타운 이발소", -120, -90], ["비치 이발소", 150, 1190], ["더스티 이발소", 2720, -4960, 1], ["그레이슨 이발소", 640, -6760, 1]],
	gym = [["아이언 하버", 110, 270], ["리프트 하우스", -80, -210], ["웨스트게이트 체육관", -920, -290], ["캐너리 복싱장", 1090, 140], ["비치 체육관", 200, 1130]],
	church = [["항구 교회", -180, 390], ["언덕 위 교회", -30, -960], ["오크리지 교회", -1040, -880], ["벨포드 교회", 350, -380], ["그레이슨 교회", 540, -6680, 1], ["윌로 교회", 1570, -3290, 1], ["파인 갭 교회", -1550, -3130, 1], ["헤이필드 교회", 2960, -1810, 1]],
	books = [["시립 도서관", 20, 220], ["미드타운 열람실", 60, -110], ["린던 도서관", 900, -430], ["힐사이드 도서관", -140, -900], ["그레이슨 도서관", 600, -6700, 1]],
	arcade = [["네온 런 오락실", 70, -190], ["픽셀 부두", 60, 1150], ["올드 마켓 오락실", -320, 300], ["린던 오락실", 850, -480]],
	hotel = [["그랜드 하버 호텔", 150, 420], ["더 린던", 880, -540], ["스크린 스퀘어 호텔", -20, -120], ["코랄 비치 호텔", 120, 1200], ["그레이슨 여관", 700, -6700, 1], ["레드록 모텔", 2830, -5010, 1], ["솔트 하버 여관", 4240, -90, 1]],
	museum = [["섬 역사 박물관", -60, 180], ["린던 미술관", 930, -470]]}
static func _more() -> Array:
	var o := []
	for k in MORE:
		for i in MORE[k].size():
			var q: Array = MORE[k][i]; var e := {id = "%s%d" % [k, i], k = k, name = q[0], near = Vector2(q[1], q[2])}; if q.size() > 3: e.kinds = Shops.VILLAGE
			o.append(e)
	return o
static func _village() -> Array:
	var o := []; var V := Shops.VILLAGE
	for q in [["포트 그레이슨점", 620, -6720], ["윌로 크로싱점", 1540, -3260], ["파인 갭점", -1520, -3160], ["솔트 하버점", 4210, -120], ["더스티 플랫점", 2740, -4920], ["실버 크릭점", -3510, -2590], ["이글 포인트점", -3130, 500], ["헤이필드점", 2990, -1780], ["콜드 하버점", -3440, -6280], ["레이크사이드점", -640, -4100]]: o.append({id = "mart%d" % (6 + o.size()), k = "mart", name = "웨이브 마트 " + q[0], near = Vector2(q[1], q[2]), kinds = V})
	return o + [{id = "bar10", k = "bar", name = "그레이슨 선원 술집", near = Vector2(680, -6680), kinds = V}, {id = "bar11", k = "bar", name = "레드록 살룬", near = Vector2(2800, -4980), kinds = V}, {id = "bar12", k = "bar", name = "블랙손 로지", near = Vector2(-1500, -3090), kinds = V}, {id = "bar13", k = "bar", name = "헤이필드 헛간", near = Vector2(2920, -1720), kinds = V},
		{id = "clinic1", k = "clinic", name = "그레이슨 의원", near = Vector2(500, -6720), kinds = V}, {id = "cops1", k = "cops", name = "그레이슨 보안관 사무소", near = Vector2(740, -6740), kinds = V}]

const HOURS := {bar = [12.0, 28.0], wear = [8.0, 22.0], gun = [8.0, 22.0], lobby = [6.0, 24.0], cafe = [6.0, 22.0], barber = [9.0, 21.0], gym = [5.0, 24.0], books = [8.0, 21.0], arcade = [10.0, 26.0], museum = [9.0, 18.0], church = [6.0, 22.0], bank = [9.0, 17.0]} ## 문 여는 시간. 없으면 온종일
var game; var list := []; var doors := []; var guests := []; var _live := 0.0; var cur = null; var shut := {}; var cash_p := 0.0; var safe_p := 0.0; var alarm := -1.0; var cam_ok := true; var code := false; var wire := false; var robbing := false; var took := 0; var inside_t := 0.0; var raid := 0.0; var act := ""; var act_p := 0.0; var clerk: People.Person = null; var mood := 0.0; var far := 0.0; var _light: Array[OmniLight3D] = []

const MARK := {mart = ["편", "#5ff0b0"], gem = ["보", "#8fd0ff"], bar = ["술", "#ff9a5a"], lobby = ["로", "#b9c4cc"], clinic = ["병", "#ff8f8f"], cops = ["경", "#7fa8ff"], cafe = ["커", "#d8a878"], wash = ["빨", "#7fd8e8"], barber = ["머", "#ff9ac0"], gym = ["운", "#ffb03a"], church = ["교", "#e8dcc0"], books = ["책", "#c8b088"], arcade = ["오", "#d07aff"], hotel = ["숙", "#e8c878"], museum = ["관", "#c8d8a0"], bank = ["금", "#e8c85a"]}

func setup(g) -> void:
	game = g; list = all(); far = game.cam.far
	for q in 3: var l := OmniLight3D.new(); l.omni_range = 9; l.light_energy = 1.05; l.light_color = Color("#fff1da"); l.visible = false; add_child(l); _light.append(l)
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	doors = list + game.shops.places.filter(func(p): return p.k in ["wear", "gun", "food", "home"])
	for p in doors:
		p.street = p.out; var o := Vector2(0, signf(p.out.y)) if absf(p.out.y) > absf(p.out.x) else Vector2(signf(p.out.x), 0); p.axis = o # 방은 가로세로로 반듯하게 짓고, 문밖 방향은 street
		p.side = Vector2(-o.y, o.x); p.gem = p.k == "gem"
	for p in list:
		if p.k == "bank": Bank.place(p)
		p.out = p.axis; var col := Color(MARK[p.k][1]); var n: Node3D = game.make_marker(col); n.position = Vector3(p.at.x, City.ground(p.at.x, p.at.y) + .05, p.at.y); n.visible = true; n.get_node("ring").scale = Vector3(.95, .55, .95); n.get_node("gem").visible = false; p.node = n
		var l := Label3D.new(); l.text = p.name; l.font = font; l.font_size = 72; l.pixel_size = .0042; l.outline_size = 18; l.modulate = col.lightened(.4); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 2.45; l.visibility_range_end = 45; n.add_child(l); l.add_to_group("tag")

## 방 안 좌표 (u 옆, v 안쪽) -> 도시 좌표
func w(p: Dictionary, u: float, v: float) -> Vector2: return p.at + p.side * u - p.axis * v

## 카메라를 방 안에 붙잡아 둔다
func fit(q: Vector3) -> Vector3:
	if cur.k == "sub": return game.metro.fit(q)
	var d: Vector2 = Vector2(q.x, q.z) - cur.at; var hu: float = cur.W / 2 - .25; var u: float = clampf(d.dot(cur.side), -hu, hu); var v: float = clampf(-d.dot(cur.axis), -.8, cur.D - 1.25); var c := w(cur, u, v)
	return Vector3(c.x, clampf(q.y, FLOOR + .35, FLOOR + cur.H - .25), c.y)

func _build(p: Dictionary) -> void:
	var lot: bool = p.has("dwell"); var r: int = p.seed if lot else absi(hash(p.id)); var d := Deco.new(p, FLOOR); var z: Array = Flats.SIZE[p.k] if lot else Bank.SIZE if p.k == "bank" else Furnish.SIZE.get(p.k, [12.0, 11.0, 3.0]); d.W = z[0]; d.D = z[1]; d.H = z[2]; p.W = d.W; p.D = d.D; p.H = d.H
	if lot: p.dark = p.k != "hall" and (p.k == "office" and (game.hour < 8 or game.hour >= 19) or p.k != "office" and (game.homes.asleep() or game.hour < 7.5 or game.hour > 18) and (game.homes.asleep() or game.homes.at_home(p).is_empty()))
	var bank: bool = p.k == "bank"; if bank: p.dark = game.heist.breaking; p.look = Bank.look(p.n, p.dark)
	var L: Dictionary = p.look if bank else Flats.look(p.k, r, p.rich, p.dark, p.get("life", "plain")) if lot else Furnish.look(p.k, r); d.lampc = Color(L.light); d.amb = L.amb; d.back_wall = L.w; d.low = L.get("low", []) if lot else []; d.pano = r % 9; d.shell(L)
	if not lot: d.door()
	if bank: Bank.fill(p, d)
	else: Furnish.fill(p, d, r)
	p.cols = d.cols
	if Furnish.has_back(p.k): p.safe = w(p, 4.6, 8.2); p.box = w(p, -5.0, 8.8); p.cam = w(p, 5.4, 6.9)
	else: p.safe = Vector2(1e6, 0); p.box = Vector2(1e6, 0); p.cam = Vector2(1e6, 0)
	if p.k == "home": p.till = Vector2(1e6, 0); p.clerk = Vector2(1e6, 0)
	var n := Node3D.new(); add_child(n); n.visible = false; p.room = n; d.build(n); p.day = d.day; p.lamps = d.lamps; p.lampc = d.lampc; p.door = w(p, 0, .1); p.start = w(p, 0, 1.5) if not lot else w(p, 0, .6)
	if lot and p.k != "office" or bank: return
	var s: Array = Flats.OFFICE if lot else Furnish.SIGN.get(p.k, [""]); var sg := Label3D.new(); sg.text = s[(p.lot if lot else int(p.id)) % s.size()]; sg.font = load("res://assets/font/BlackHanSans-Regular.ttf"); sg.font_size = 64; sg.pixel_size = .005 * minf(1.5, d.H / 3.0); sg.modulate = Color(Furnish.INK.get(p.k, "#fff6e0")); sg.outline_size = 0; sg.shaded = false
	var at: Array = {cops = [-3.6, 2.7, d.D - 1.08], mart = [3.0, 2.62, 7.27], food = [-3.9, 2.55, 7.27], bar = [-3.9, 2.55, 7.27], gem = [3.0, 2.45, 7.27], wear = [3.0, 2.45, 7.27], gun = [-3.9, 2.4, 7.27], cafe = [-3.4, 2.7, d.D - 1.08], hotel = [-3.4, 3.1, d.D - 1.08], arcade = [2.0, 2.5, d.D - 1.08], museum = [0.0, 4.0, d.D - 1.08], gym = [-1.0, 3.2, d.D - 1.08], office = [-1.2, 2.1, 4.28]}.get(p.k, [0.0, d.H - .5, d.D - 1.08]); var sp := w(p, at[0], at[2]); sg.position = Vector3(sp.x, FLOOR + at[1], sp.y); sg.rotation.y = atan2(p.axis.x, p.axis.y); n.add_child(sg)

## 폰 메모리가 모자랄 때: 들렀던 가게 안을 치운다. 다시 들어가면 새로 짓는다
func shed() -> int:
	var n := 0
	for p in list: if p != cur and p.has("room"): Homes.wipe(p); n += 1
	return n

# ---------- 드나들기 ----------
func near_door() -> Dictionary:
	if game.car or game.state != "play" or cur or game.jobs.on() or game.active >= 0: return {}
	for p in doors: if absf(p.at.x - game.px) < 2.2 and absf(p.at.y - game.pz) < 2.2 and (p.k != "home" or game.shops.homes.has(p.id)): return p
	return game.metro.near_door()
func is_open(p: Dictionary) -> bool: var h: Array = HOURS.get(p.k, [0.0, 24.0]); return (game.hour >= h[0] and game.hour < h[1]) or game.hour + 24 < h[1]
func is_shut(p: Dictionary) -> bool: return shut.get(p.id, -1.0) > game.clock

func enter(p: Dictionary) -> void:
	if is_shut(p): game.hud.toast("문이 닫혔어요. 털린 가게는 하루 동안 쉬어요"); return
	if p.k == "bank" and game.heist.resting(p.n): game.hud.toast("털린 은행은 사흘 동안 문을 닫아요"); return
	if not is_open(p) and not game.heist.breaking: game.hud.toast("아직 문을 안 열었어요. %d시에 열어요" % HOURS[p.k][0]); return
	if p.k == "sub": game.metro.enter(p); return
	if p.has("dwell") or p.k == "bank": game.homes._clear(p)
	if game.estate.let_.has(p.id): game.shops.open(p); return
	if not p.has("room"): _build(p)
	var paid: int = game.estate.collect(p.id)
	cur = p; cash_p = 0; safe_p = 0; alarm = -1; cam_ok = true; code = false; wire = false; robbing = false; took = 0; inside_t = 0; raid = 0; act = ""; act_p = 0; mood = 0; p.left = p.cases.size() if p.gem else 0; p.broken = []
	p.day.albedo_color = Color(.95, 1.05, 1.15).lerp(Color(.05, .07, .14), game.night); p.room.visible = true; p.node.visible = false; var me: People.Person = game.me; me.inside = true; me.x = p.start.x; me.z = p.start.y; me.y = FLOOR; me.yaw = atan2(-p.axis.x, -p.axis.y); game.cam_yaw = me.yaw; game.cam_pitch = .22; game.cam_dist = 2.5; game.px = me.x; game.pz = me.z
	_lamps()
	clerk = null; guests = []; _live = 5.0; _ran = null
	if p.has("dwell"): game.homes.fill(p); Sfx.play("shopdoor", .8); game.hud.fade = 1; game.cam.far = 45.0; game._set_env(); return
	if p.k == "bank": game.heist.fill(p); Sfx.play("shopdoor", .5 if game.heist.breaking else .8); game.hud.fade = 1; game.cam.far = 45.0; game._set_env(); return
	if p.k != "home": clerk = _person("clerk", p.clerk, atan2(w(p, 0, 4.4).x - p.clerk.x, w(p, 0, 4.4).y - p.clerk.y), game.folk.clerk_of(p)); _uniform(clerk, p.k)
	var ids: Array = game.folk.guests(p, p.seats.size()); var free: Array = range(p.seats.size()); free.shuffle()
	if p.k != "home" and ids.size() < 2: ids += game.folk.visitors(p, randi_range(1, 3) if p.k != "bar" or game.hour > 17 or game.hour < 4 else 1)
	for id in ids: if free.size(): var i: int = free.pop_back(); var t: Array = p.seats[i]; var c := _person("ped", t[0], t[1], id); c.sit = t[2]; guests.append([c, i])
	if p.gem: var gd := _person("foe", w(p, -5.0, .6), 0); gd.weapon = "pistol"; gd.wait = true; gd.guardian = true; gd.top = Color("#26303c"); gd.legs = Color("#1c1e23"); gd.cap = true; gd.jacket = false; gd.hp = 70; gd.maxhp = 70
	if game.estate.mine.has(p.id): game.law.say(clerk, "사장님 오셨어요! 장사가 잘돼요." if paid > 0 else "사장님, 어서 오세요!")
	_remember(p); game.grime.host(clerk); Sfx.play("shopdoor", .8); game.hud.fade = 1; game.cam.far = 45.0 if cur else far; game._set_env()

## 사람을 비추는 진짜 빛 셋은 나에게 가까운 천장 등 자리로 옮겨 다닌다 (방과 가구의 빛은 indoor.gdshaderinc가 셈한다)
func _lamps() -> void:
	var me := Vector3(game.px, FLOOR + 1.6, game.pz); var l: Array = cur.lamps.duplicate(); l.sort_custom(func(a, b): return Vector3(a.x, a.y, a.z).distance_squared_to(me) < Vector3(b.x, b.y, b.z).distance_squared_to(me))
	for q in 3:
		_light[q].visible = q < l.size(); if q < l.size(): _light[q].position = Vector3(l[q].x, l[q].y, l[q].z); _light[q].light_color = cur.lampc; _light[q].light_energy = 1.15 * minf(1.3, l[q].w)

func _uniform(c: People.Person, k: String) -> void:
	c.hat = ""; c.shades = false; c.jacket = k in ["gem", "lobby", "hotel", "museum", "church", "bank"]; c.job = "suit" if c.jacket else ""; c.bare = not c.jacket; c.top = Color({mart = "#2f8f7d", gem = "#1f2430", bar = "#1d1e22", food = "#ece8dd", wear = "#33363c", gun = "#5a6440", lobby = "#2a3444", clinic = "#6fa9b8", cops = "#3f6f9f", cafe = "#3a4a40", wash = "#3f8fa8", barber = "#efece4", gym = "#c8501f", church = "#1c1d22", books = "#6a5a48", arcade = "#6a2a8a", hotel = "#5a1f28", museum = "#33383f", bank = "#2a3444"}[k]); if k == "cops": c.cap = true

## 손님이 오가게 한다: 가끔 한 명이 나가고, 새 손님이 들어와 빈자리에 앉는다
func _flow(dt: float) -> void:
	_live -= dt; if _live > 0 or robbing or cur.k == "home": return
	_live = randf_range(6, 14); guests = guests.filter(func(e): return not e[0].gone)
	for e in guests: if e[0].stop > 100 or e[0].flee > 0: return
	if guests.size() > 1 and randf() < .45: var e: Array = guests.pick_random(); e[0].sit = 0.0; e[0].way = [cur.aisle, cur.door, "out"]; guests.erase(e); return
	var free := range(cur.seats.size()).filter(func(i): return not guests.any(func(e): return e[1] == i)); var ids: Array = game.folk.visitors(cur, 1); if free.is_empty() or ids.is_empty(): return
	var i: int = free.pick_random(); var t: Array = cur.seats[i]; var c := _person("ped", cur.door, atan2(-cur.axis.x, -cur.axis.y), ids[0]); c.way = [cur.aisle, t[0], t[1], {sit = t[2]}]; guests.append([c, i]); Sfx.play("shopdoor", .3)

func _person(k: String, at: Vector2, yaw: float, id := -1) -> People.Person:
	var p: People.Person = game.folk.body(id, k, at) if id >= 0 else game.people.make(k, at.x, at.y); p.inside = true; p.base = FLOOR; p.y = FLOOR; if id >= 0: game.folk.out[id] = p
	p.why = "in"; p.yaw = yaw; p.tx = at.x; p.tz = at.y; return p

func leave(quick := false) -> void:
	if not cur: return
	if cur.has("dwell"): game.homes.left_(cur, quick)
	elif cur.k == "bank": game.heist.left_(cur, quick)
	var p = cur; cur = null; if p.k == "sub": game.metro.leave()
	elif p.k == "bank": p.node.visible = true
	elif not p.has("dwell"): p.room.visible = false; p.node.visible = true
	for l in _light: l.visible = false
	for q in game.people.list: if q.inside and q != game.me: q.gone = true
	game.people.list = game.people.list.filter(func(q): return not q.gone); clerk = null; act = ""
	var me: People.Person = game.me; me.inside = false
	game.cam.far = far
	if quick: me.y = City.ground(me.x, me.z); return
	me.x = p.at.x + p.street.x * .6; me.z = p.at.y + p.street.y * .6
	if p.k == "sub" and game.metro.exit_at != null: me.x = game.metro.exit_at.x; me.z = game.metro.exit_at.y
	me.yaw = atan2(p.street.x, p.street.y); if p.k == "bank" and game.heist.exit_at != null: me.x = game.heist.exit_at.x; me.z = game.heist.exit_at.y; me.yaw = game.heist.exit_yaw
	me.y = City.ground(me.x, me.z); game.cam_yaw = me.yaw; game.px = me.x; game.pz = me.z; game.last_seen = Vector2(me.x, me.z); Sfx.play("shopdoor", .8); game.hud.fade = 1; game.cam.far = 45.0 if cur else far; game._set_env()
	if robbing and p.has("cam") and p.cam.x < 1e5:
		shut[p.id] = game.clock + 24.0
		if cam_ok: game.law.learn(true); game.hud.toast("CCTV에 찍혔어요. 옷을 갈아입으세요")
		if alarm < 0 and game.stars == 0:
			if cam_ok: game.law.add(1.0); game.law.post("rob")
			else: var b := 60 + took / 5; game.cash += b; game.hud.passed("깨끗한 솜씨", b); game.hud._title = "흔적 없음"
		elif game.stars == 0: ring()
		game.save()

# ---------- 강도 ----------
var grudge := {} ## 털린 가게 -> {t 때, w 그때 내 옷}
var hostile := false ## 점원이 나를 알아보고 물건을 팔지 않는다
func _remember(p: Dictionary) -> void:
	hostile = false; if clerk == null or game.estate.mine.has(p.id): return
	var g: Dictionary = grudge.get(p.id, {}); if g and game.clock - g.t > 24 * 6: grudge.erase(p.id); g = {}
	if g:
		var same: bool = g.w == game.law.wear_key(); if not same and randf() > .35: return
		hostile = true; if same: alarm = 12.0
		game.law.say(clerk, "당신… 지난번 그 강도잖아! 지금 신고할 거예요!" if same else "잠깐, 어디서 본 얼굴인데… 당신한테는 안 팔아요."); clerk.say_t = 4.5; Sfx.play("star", .6); game.hud.toast("점원이 알아봤어요. 12초 안에 나가거나 물어내세요" if same else "점원이 나를 의심해요. 계산대에서 물어낼 수 있어요")
	elif game.folk.like(clerk) >= 4: game.law.say(clerk, ["어서 와요, 우리 단골!", "왔어요? 오늘도 싸게 드릴게요."].pick_random())
	elif game.folk.like(clerk) <= -3: hostile = true; game.law.say(clerk, "당신이 한 짓 알아요. 안 팔아요.")
func fine() -> int: return 1500 if cur.gem else 400
func start_rob(shot := false) -> void:
	if cur and cur.has("dwell"): game.homes.panic(); return
	if cur and cur.k == "bank": game.heist.loud(shot); return
	if robbing or cur.k == "sub" or game.estate.mine.has(cur.id): return
	grudge[cur.id] = {t = game.clock, w = game.law.wear_key()}; hostile = false
	robbing = true; game.law.shame(3)
	for q in game.people.list:
		if not q.inside: continue
		if q.kind == "ped": _fear(q)
		if q.guardian: q.wait = false; q.cool = .8

## 강도를 본 손님: 겁 많은 사람은 바닥에 웅크리고, 보통은 손을 들고, 겁 없는 한 사람은 문으로 달아나 신고한다
var _ran: People.Person = null
func _fear(q: People.Person) -> void:
	q.sit = 0.0; q.way = []; game.folk.feel(q, -2, "rob"); var n := React.nerve(q, game)
	if n > .72 and not q.old and _ran == null and game.homes.clear(Vector2(q.x, q.z), Vector2(game.px, game.pz)) and cur.k != "sub": _ran = q; q.stop = 0.0; q.way = [cur.aisle, cur.door, "out"]; q.walk = 3.6; game.law.say(q, "난 나갈래! 경찰 불러!"); game.hud.toast("손님 한 명이 문으로 달아나요. 총을 겨누면 멈춰요"); return
	if n < .34: q.fright = {k = "duck", t = 1e4, d = randf_range(.05, .4), x = game.px, z = game.pz, on = false, s = q.seed}; q.flee = 1e4; q.stop = 0.0; game.law.say(q, "제발 쏘지 마요…"); return
	q.hands = 1e9; q.stop = 1e9; game.law.say(q, Law.SCARED[randi() % 4])
func threat(p: People.Person) -> void:
	if cur and cur.has("dwell"): game.homes.panic(); return
	if cur and cur.k == "bank": game.heist.threat(p); return
	if cur and game.estate.mine.has(cur.id): game.law.say(p, "사, 사장님? 놀랐잖아요!"); return
	if game.fight.weapon == "fist" and game.law.level() < 2: game.law.say(p, "장난치지 마세요, 손님."); return
	if not robbing: start_rob(); p.hands = 1e9; mood = 1; game.law.say(p, "사, 살려 주세요!"); game.hud.toast("계산대 앞에서 돈을 챙기세요"); return
	mood = 1; game.folk.feel(p, -1, "rob")
	if cash_p >= 1 and not code: code = true; game.law.say(p, "금고 번호는 %04d이에요!" % (randi() % 10000)); game.hud.toast("뒷방 금고를 바로 열 수 있어요")
	else: game.law.say(p, "빨리 할게요!")

func ring() -> void: alarm = 0; game.law.learn(cam_ok); game.law.add(maxf(2.0 if not (cur and cur.gem) else 3.0, game.heat) - game.heat); game.law.post("rob"); game.last_seen = Vector2(game.px, game.pz)

## 진열장이나 CCTV를 때리거나 쏘았을 때
func smash(x: float, z: float, reach := 1.5, cam := false) -> void:
	if not cur: return
	if cur.k == "bank": game.heist.smash(x, z, reach); return
	var at := Vector2(x, z)
	if cam_ok and at.distance_to(cur.cam) < (reach if not cam else 9.0): cam_ok = false; Sfx.play("bump", .9, 1.4); game.hud.toast("CCTV를 부쉈어요"); for q in 5: game.puff(Vector3(cur.cam.x, FLOOR + 2.5, cur.cam.y), Vector3(randf() - .5, randf() * .3, randf() - .5) * 4, .1, 0, .3, Color(3, 2, .8))
	if not cur.gem or cam: return
	for i in cur.cases.size():
		if i in cur.broken or at.distance_to(cur.cases[i]) > reach: continue
		cur.broken.append(i); start_rob(); var n := randi_range(120, 260); took += n; game.cash += n; Sfx.play("glass"); Sfx.play("coin", .6); game.hud.toast("보석을 챙겼어요  +$%s" % game.hud.won(n)); if alarm < 0 and not wire: alarm = 9
		for q in 9: game.puff(Vector3(cur.cases[i].x, FLOOR + 1.1, cur.cases[i].y), Vector3(randf() - .5, randf(), randf() - .5) * 4, .07, 0, .4, Color(1.6, 2, 2.4))
		return

func can() -> String: # 지금 자리에서 할 수 있는 일
	if not cur or game.state != "play": return ""
	if cur.has("dwell"): return game.homes.can()
	if cur.k == "bank": return game.heist.can()
	var at := Vector2(game.px, game.pz)
	if at.distance_to(cur.door) < 1.5: return "exit"
	if cur.k == "sub": return game.metro.can()
	if act == "stop" and cur.acts.has("play") and at.distance_to(cur.acts.play) < 1.3: return "stop"
	for k in cur.acts: if at.distance_to(cur.acts[k]) < 1.3 and not robbing: return k if k != "buy" or clerk and not clerk.ko else ""
	if at.distance_to(cur.till) < 1.5 and Furnish.has_back(cur.k): return "till" if robbing and cash_p < 1 else (("repay" if hostile else "buy") if not robbing and clerk and not clerk.ko else "")
	if game.estate.mine.has(cur.id): return ""
	if at.distance_to(cur.safe) < 1.5 and safe_p < 1: return "safe"
	if at.distance_to(cur.box) < 1.4 and not wire and alarm < 0: return "wire"
	return ""
var _gift := -99.0; var _swing := 0.0; var _streak := 0; var _lift := -99.0
const LABEL := {stop = "멈추기!", exit = "나가기", till = "돈 챙기기", buy = "사기", repay = "사과하고 물어내기", safe = "금고 열기", wire = "경보 끊기", bed = "자기", closet = "옷장", garage = "차고", heal = "치료받기 $60", fine = "벌금 내기 $300", up = "밖으로 나가기", wash = "옷 빨기 $8", hair = "머리 손질", lift = "운동하기", gift = "헌금하기 $50", read = "책 읽기", play = "게임하기 $1", room = "하룻밤 묵기 $90", show0 = "보기", show1 = "보기", show2 = "보기", show3 = "보기", show4 = "보기"}

func label() -> String: return game.homes.act_label() if cur.has("dwell") else game.heist.act_label() if cur.k == "bank" else LABEL.get(can(), "")
func use() -> void:
	if cur.has("dwell"): game.homes.use_in(); return
	if cur.k == "bank": game.heist.use_in(); return
	match can():
		"exit", "up": leave()
		"buy": game.folk.meet(clerk); game.folk.feel(clerk, .4, "buy"); game.shops.open({id = cur.id, k = "food" if cur.k == "mart" else cur.k, name = cur.name, at = Vector2(game.px, game.pz), out = cur.axis, y = FLOOR, node = cur.node})
		"repay":
			if game.cash < fine(): game.hud.toast("$%s가 있어야 해요" % game.hud.won(fine())); return
			game.cash -= fine(); grudge.erase(cur.id); hostile = false; alarm = -1; game.folk.feel(clerk, 4.0, "sorry"); game.folk.deed(cur.at, "sorry", 6.0); Sfx.play("coin"); game.law.say(clerk, "…좋아요. 이번 한 번만 넘어갈게요."); game.hud.toast("$%s를 물어냈어요. 다시 물건을 살 수 있어요" % game.hud.won(fine())); game.save()
		"bed", "closet": game.shops.open({id = cur.id, k = "home", name = cur.name, at = Vector2(game.px, game.pz), out = cur.axis, y = FLOOR, node = cur.node}); if can() == "closet": game.shops.set_tab("top")
		"garage": var h = cur; leave(); game.shops.open(h); game.shops.set_tab("garage")
		"heal":
			if game.health >= game.shops.max_hp - 1: game.hud.toast("다친 데가 없어요")
			elif game.cash < 60: game.hud.toast("돈이 모자라요")
			else: game.cash -= 60; game.health = game.shops.max_hp; Sfx.play("coin"); game.grime.nurse(); game.hud.toast("치료를 받았어요. 체력이 가득 찼어요")
		"fine":
			if game.law.known.is_empty() and game.law.rep < 1: game.hud.toast("낼 벌금이 없어요")
			elif game.cash < 300: game.hud.toast("돈이 모자라요")
			else: game.cash -= 300; game.law.known = {}; game.law.shame(-15); Sfx.play("coin"); game.hud.toast("벌금을 냈어요. 경찰 기록이 지워졌어요")
		"hair": game.folk.meet(clerk); game.shops.open({id = cur.id, k = "barber", name = cur.name, at = Vector2(game.px, game.pz), out = cur.axis, y = FLOOR, node = cur.node})
		"wash":
			if act == "wash": return
			if game.cash < 8: game.hud.toast("동전이 모자라요")
			else: game.cash -= 8; Sfx.play("coin"); act = "wash"; act_p = 0
		"gift":
			if game.cash < 50: game.hud.toast("$50가 있어야 해요")
			elif game.clock - _gift < 6: game.hud.toast("오늘은 이미 마음을 전했어요")
			else: _gift = game.clock; game.cash -= 50; game.law.shame(-6); game.folk.deed(cur.at, "gift", 8.0); Sfx.play("coin"); game.hud.toast("헌금했어요. 동네 사람들이 나를 조금 좋게 봐요")
		"room":
			if game.stars > 0: game.hud.toast("경찰이 찾고 있어서 방을 주지 않아요")
			elif game.cash < 90: game.hud.toast("돈이 모자라요")
			else: game.cash -= 90; Sfx.play("coin"); game.hud.fade = 2.0; game.shops._sleep(8.0)
		"play":
			if game.cash < 1: game.hud.toast("동전이 없어요"); return
			game.cash -= 1; Sfx.play("coin", .7); act = "stop"; act_p = 0; _swing = 0; game.hud.toast("막대가 끝까지 찼을 때 멈추세요")
		"stop":
			var k := act_p; act = ""; act_p = 0
			if k > .93: _streak += 1; var n := 5 + _streak * 5; game.cash += n; Sfx.play("win", .7); game.hud.toast("딱 맞았어요! +$%d  (%d번 연속)" % [n, _streak])
			elif k > .82: Sfx.play("ping"); game.cash += 1; game.hud.toast("아깝다! 동전은 돌려받았어요")
			else: _streak = 0; Sfx.play("fail", .6); game.hud.toast("%d점. 다시 해 볼까요?" % int(k * 1000))
		"show0", "show1", "show2", "show3", "show4":
			var i := int(can().right(1)); game.hud.toast(["섬에 처음 등대를 세운 선장의 흉상", "마을을 지켰다는 말의 조각", "첫 이주민이 타고 온 범선 모형. 실제의 20분의 1", "부둣가 술집에서 40년 동안 이어진 체스판", "앞바다에서 건져 올린 푸른 병"][i]); Sfx.play("tap", .6)
		"": pass
		var a:
			act = a
			if a in ["lift", "read"]: act_p = 0
			if a == "safe": start_rob()

var _ask := 0.0
func tick(dt: float) -> void:
	game.homes.tick(dt); game.heist.tick(dt)
	if not cur: # 문 가까이 가면 가구를 뒤에서 미리 읽고, 멀어지면 놓는다
		_ask -= dt; if _ask > 0: return
		_ask = .7; var me := Vector2(game.px, game.pz); var near := 1e9
		for p in doors: near = minf(near, p.at.distance_squared_to(me))
		if near < 45.0 * 45.0 or not game.homes.near().is_empty(): Deco.ask()
		elif near > 260.0 * 260.0: Deco.drop()
		return
	if cur.k == "sub": game.metro.tick(dt); return
	if cur.has("dwell"): _lamps(); inside_t += dt; return
	if cur.k == "bank": _lamps(); inside_t += dt; game.heist.run(dt); return
	_flow(dt); _lamps()
	if _ran and is_instance_valid(_ran) and _ran.gone: # 달아난 손님이 밖에서 신고한다. 총을 겨누면 멈춘다
		_ran = null; if robbing and alarm < 0 and game.stars == 0: alarm = 9.0; game.hud.toast("달아난 손님이 신고하고 있어요! 9초 뒤 경찰이 알아요")
	elif _ran and game.me.aim and _ran.way.size() and Vector2(_ran.x - game.px, _ran.z - game.pz).length() < 5: _ran.way = []; _ran.hands = 1e9; _ran.stop = 1e9; game.law.say(_ran, "알았어요! 안 나갈게요!"); _ran = null
	inside_t += dt; var c := can(); mood = maxf(0, mood - dt * (.07 if game.me.aim else .16))
	if clerk and not clerk.ko and robbing and mood <= 0 and alarm < 0 and not wire: alarm = 5; game.law.say(clerk, "(책상 밑 단추를 눌렀다)"); game.hud.toast("점원이 경보를 눌렀어요! 5초 뒤 신고돼요")
	if alarm > 0:
		alarm -= dt
		if alarm <= 0: ring(); game.hud.toast("경보가 울렸어요!")
	if act != "" and act != c: act = ""; act_p = 0
	match act:
		"till":
			cash_p = minf(1, cash_p + dt / (3.2 if clerk and not clerk.ko else 4.5)); act_p = cash_p
			if cash_p >= 1: _loot(randi_range(60, 130) if not cur.gem else randi_range(120, 220), "계산대"); act = ""
		"safe":
			safe_p = minf(1, safe_p + dt / (2.0 if code else 11.0)); act_p = safe_p
			if safe_p >= 1: _loot(randi_range(220, 420) * (2 if cur.gem else 1), "금고"); act = ""
		"stop": _swing += dt * (1.1 + _streak * .22); act_p = pingpong(_swing, 1.0)
		"wash":
			act_p += dt / 4.0
			if act_p >= 1:
				act = ""; act_p = 0; Grime.clothes(game.me); Sfx.play("ping"); game.law.known.erase("wear"); game.law.sus = 0
				game.hud.toast("옷이 깨끗해졌어요. 경찰이 옷차림으로는 못 알아봐요")
		"lift":
			act_p += dt / 6.0
			if act_p >= 1:
				act = ""; act_p = 0; Sfx.play("win", .5)
				if game.clock - _lift < 20: game.hud.toast("오늘은 충분히 했어요. 내일 또 와요")
				elif game.shops.max_hp >= 200: game.hud.toast("더는 튼튼해질 수 없을 만큼 튼튼해요")
				else: _lift = game.clock; game.shops.max_hp += 3; game.health = minf(game.shops.max_hp, game.health + 3); game.hud.toast("몸이 튼튼해졌어요. 최대 체력 %d" % int(game.shops.max_hp))
		"read":
			act_p += dt / 4.0
			if act_p >= 1: act = ""; act_p = 0; game.clock += 1; game.hour = fposmod(game.hour + 1, 24.0); game.health = minf(game.shops.max_hp, game.health + 10); game._set_env(); game.hud.toast("한 시간 동안 책을 읽었어요. 마음이 차분해졌어요")
		"wire":
			act_p += dt / 3.0
			if act_p >= 1: wire = true; act = ""; act_p = 0; Sfx.play("ping"); game.hud.toast("경보를 끊었어요")
	if game.stars > 0: # 오래 있으면 경찰이 들어온다
		raid += dt
		if raid > 17 - game.stars * 2 and game.people.list.filter(func(q): return q.kind == "cop" and q.inside).size() < mini(3, game.stars): raid = 6; var q := _person("cop", w(cur, randf_range(-.6, .6), .4), game.me.yaw + PI); q.car = null; Sfx.play("shopdoor", .8)

func _loot(n: int, s: String) -> void: took += n; game.cash += n; Sfx.play("coin"); game.hud.toast("%s에서 $%s 챙겼어요" % [s, game.hud.won(n)])
