class_name Shops
extends Node3D
## 가게, 내 집, 옷장, 차고. 화면은 hud.gd가 items()를 받아 그린다.

const KIND := {wear = ["옷", "#ff7fb0"], gun = ["총", "#e8502f"], food = ["밥", "#8fd46a"], cars = ["차", "#5ad0e8"], home = ["집", "#c79bff"], bar = ["술", "#ff9a5a"], job = ["일", "#ffe14d"]}
static func all() -> Array:
	return Town.seat([
		{id = "wear0", k = "wear", name = "웨이브 의류점", near = Vector2(60, 300)},
		{id = "wear1", k = "wear", name = "올드 마켓 구제옷", near = Vector2(-230, 280)},
		{id = "gun0", k = "gun", name = "철물점 뒷방", near = Vector2(-300, 340)},
		{id = "gun1", k = "gun", name = "피어 공구점", near = Vector2(700, 440), kinds = ["fact"]},
		{id = "food0", k = "food", name = "로지스 다이너", near = Vector2(30, 20)},
		{id = "food1", k = "food", name = "힐탑 버거", near = Vector2(-40, -800), kinds = ["row"]},
		{id = "food2", k = "food", name = "라이트하우스 피자", near = Vector2(-260, 240)},
		{id = "cars0", k = "cars", name = "베이 모터스", near = Vector2(170, 150)},
		{id = "home0", k = "home", name = "올드 마켓 다락방", price = 500, near = Vector2(-280, 380), kinds = ["old"]},
		{id = "home1", k = "home", name = "메이플 힐 아파트", price = 4000, near = Vector2(-60, -900), kinds = ["row"]},
		{id = "home2", k = "home", name = "다운타운 펜트하우스", price = 15000, near = Vector2(110, 400), kinds = ["tower"]},
		# 새 동네
		{id = "wear2", k = "wear", name = "웨스트게이트 스포츠", near = Vector2(-880, -240)},
		{id = "wear3", k = "wear", name = "벨포드 정장", near = Vector2(280, -300), kinds = ["row"]},
		{id = "wear4", k = "wear", name = "스크린 스퀘어 스타일", near = Vector2(0, -120)},
		{id = "gun2", k = "gun", name = "브릭야드 전당포", near = Vector2(-840, 200), kinds = ["row"]},
		{id = "gun3", k = "gun", name = "카고 로드 창고", near = Vector2(860, 560), kinds = ["fact"]},
		{id = "food3", k = "food", name = "오크리지 다이너", near = Vector2(-1000, -820), kinds = ["sub"]},
		{id = "food4", k = "food", name = "스크린 스퀘어 핫도그", near = Vector2(60, -220)},
		{id = "food5", k = "food", name = "캐너리 피자", near = Vector2(1150, 150), kinds = ["row"]},
		{id = "food6", k = "food", name = "코랄 비치 튀김집", near = Vector2(180, 1160)},
		{id = "cars1", k = "cars", name = "린던 모터스", near = Vector2(840, -380)},
		{id = "cars2", k = "cars", name = "웨스트게이트 중고차", near = Vector2(-940, -120)},
		{id = "home3", k = "home", name = "오크리지 이층집", price = 22000, near = Vector2(-1080, -940), kinds = ["sub"]},
		{id = "home4", k = "home", name = "코랄 비치 해변집", price = 35000, near = Vector2(60, 1180), kinds = ["beach"]},
		{id = "home5", k = "home", name = "미드타운 꼭대기층", price = 80000, near = Vector2(-30, -200), kinds = ["tower"]},
		# 시골 마을
		{id = "food7", k = "food", name = "포트 그레이슨 크랩 하우스", near = Vector2(700, -6760), kinds = VILLAGE}, {id = "food8", k = "food", name = "윌로 다이너", near = Vector2(1500, -3230), kinds = VILLAGE}, {id = "food9", k = "food", name = "파인 갭 팬케이크", near = Vector2(-1480, -3130), kinds = VILLAGE},
		{id = "food10", k = "food", name = "솔트 하버 피시앤칩스", near = Vector2(4180, -160), kinds = VILLAGE}, {id = "food11", k = "food", name = "더스티 플랫 바비큐", near = Vector2(2780, -4960), kinds = VILLAGE}, {id = "food12", k = "food", name = "실버 크릭 카페", near = Vector2(-3480, -2620), kinds = VILLAGE},
		{id = "food13", k = "food", name = "헤이필드 파이", near = Vector2(2950, -1750), kinds = VILLAGE}, {id = "food14", k = "food", name = "콜드 하버 수프", near = Vector2(-3480, -6260), kinds = VILLAGE},
		{id = "wear5", k = "wear", name = "그레이슨 작업복", near = Vector2(560, -6640), kinds = VILLAGE}, {id = "wear6", k = "wear", name = "레드록 부츠", near = Vector2(2700, -4990), kinds = VILLAGE}, {id = "gun4", k = "gun", name = "블랙손 사냥용품", near = Vector2(-1430, -3080), kinds = VILLAGE}, {id = "gun5", k = "gun", name = "더스티 총포사", near = Vector2(2850, -4930), kinds = VILLAGE},
		{id = "cars3", k = "cars", name = "그레이슨 중고차", near = Vector2(420, -6700), kinds = VILLAGE}, {id = "home6", k = "home", name = "미러 호 오두막", price = 9000, near = Vector2(-620, -4060), kinds = VILLAGE}, {id = "home7", k = "home", name = "이글 포인트 등대집", price = 18000, near = Vector2(-3170, 480), kinds = VILLAGE}, {id = "home8", k = "home", name = "포트 그레이슨 부둣집", price = 12000, near = Vector2(860, -6640), kinds = VILLAGE},
	])
const VILLAGE := ["old", "mid", "row", "sub"]

const TABS := {top = "상의", legs = "하의", shoes = "신발", hat = "모자", eye = "안경", hair = "머리"}
const WEAR := {
	top = [["주황 후드와 배낭", 0, {top = "#d9822b", kit = true}], ["검은 후드와 배낭", 90, {top = "#2b2e35", kit = true, kitc = "#5a6270"}], ["흰 티셔츠", 40, {top = "#f0efe9", bare = true}], ["초록 셔츠", 90, {top = "#2f8f7d", bare = true, jacket = true, inner = "#efece4"}], ["빨간 운동복", 120, {top = "#b8322c"}], ["야구 점퍼", 160, {top = "#24406e", jacket = true, inner = "#e8e4da"}], ["가죽 재킷", 240, {top = "#1d1a1b", jacket = true, inner = "#d8d4c8"}], ["흰 정장", 900, {top = "#ece7dc", jacket = true, inner = "#1c1e23"}], ["검은 정장", 700, {top = "#1a1d24", jacket = true, inner = "#f4f2ec"}]],
	legs = [["짙은 청바지", 0, "#26303c"], ["파란 청바지", 50, "#3b5e8c"], ["베이지 바지", 60, "#a08a68"], ["회색 운동복", 40, "#7c8086"], ["검은 정장 바지", 200, "#15171c"], ["흰 바지", 220, "#ece7dc"]],
	shoes = [["흰 운동화", 0, "#e9e6de"], ["빨간 운동화", 90, "#c23a2e"], ["갈색 구두", 150, "#5c3a22"], ["검은 구두", 150, "#17171a"]],
	hat = [["없음", 0, ["", "#ffffff"]], ["검은 야구모자", 40, ["ball", "#23262c"]], ["빨간 야구모자", 40, ["ball", "#b8322c"]], ["회색 비니", 45, ["beanie", "#7c8086"]], ["남색 비니", 45, ["beanie", "#24406e"]]],
	eye = [["없음", 0, false], ["선글라스", 80, true]],
	hair = [["검은 짧은 머리", 0, ["#17140f", false]], ["갈색 짧은 머리", 60, ["#5a3b22", false]], ["금발 짧은 머리", 90, ["#d9b25a", false]], ["은색 짧은 머리", 90, ["#c9ccd0", false]], ["검은 긴 머리", 80, ["#17140f", true]], ["붉은 긴 머리", 120, ["#8a2f22", true]]],
}
const CARS := [["hatch", 1800], ["van", 2500], ["truck", 2800], ["sedan", 3200], ["suv", 4200], ["sport", 12000]]
const TUNE := {eng = ["엔진", 700], tire = ["타이어", 500], body = ["차체", 600]}

var game; var places := []; var cur := {}; var tab := ""; var page := 0; var show := {}; var note := ""
var got := {}; var look := {top = 0, legs = 0, shoes = 0, hat = 0, eye = 0, hair = 0}; var homes := {}; var garage := []; var max_hp := 100.0
var _view: Cars.Car = null; var last_car := -1

func setup(g) -> void:
	game = g; places = all() + Jobs.places()
	for t in WEAR: got[t + "0"] = true
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	for p in places:
		var col := Color(KIND[p.k][1]); var n: Node3D = game.make_marker(col); n.position = Vector3(p.at.x, City.ground(p.at.x, p.at.y) + .05, p.at.y); n.visible = true; n.get_node("ring").scale = Vector3(.95, .55, .95); p.node = n
		var l := Label3D.new(); l.text = p.name; l.font = font; l.font_size = 72; l.pixel_size = .0042; l.outline_size = 18; l.modulate = col.lightened(.45); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 2.45; l.visibility_range_end = 45; n.add_child(l); n.get_node("gem").visible = false
	wear()

func near() -> Dictionary:
	if game.me.inside or game.car or game.state != "play" or game.stars > 0 or game.jobs.on() or game.active >= 0: return {}
	for p in places: if absf(p.at.x - game.px) < 2.2 and absf(p.at.y - game.pz) < 2.2 and (p.k in ["cars", "job"] or p.k == "home" and not homes.has(p.id)): return p # 나머지는 안으로 걸어 들어간다
	return {}

# ---------- 옷 ----------
func wear(o := {}) -> void:
	var me: People.Person = game.me; var k := look.duplicate(); k.merge(o, true)
	var t: Dictionary = WEAR.top[k.top][2]; me.top = Color(t.top); me.kit = t.get("kit", false); me.kitc = Color(t.get("kitc", "#ffffff")); me.jacket = t.get("jacket", false); me.inner = Color(t.get("inner", "#ffffff")); me.bare = t.get("bare", false)
	me.legs = Color(WEAR.legs[k.legs][2]); me.shoes = Color(WEAR.shoes[k.shoes][2]); me.hat = WEAR.hat[k.hat][2][0]; me.hatc = Color(WEAR.hat[k.hat][2][1]); me.shades = WEAR.eye[k.eye][2]; me.hair = Color(WEAR.hair[k.hair][2][0]); me.long = WEAR.hair[k.hair][2][1]

func pay(n: int) -> bool:
	if game.cash < n: note = "돈이 $%s 모자라요" % game.hud.won(n - game.cash); Sfx.play("fail", .5, 1.6); return false
	game.cash -= n; Sfx.play("coin"); note = ""; return true

# ---------- 열고 닫기 ----------
func open(p: Dictionary) -> void:
	if p.k == "job": game.jobs.start(p); return
	cur = p; page = 0; show = {}; note = ""; tab = tabs()[0][0] if tabs().size() else ""
	var me: People.Person = game.me; me.x = p.at.x; me.z = p.at.y; me.yaw = atan2(p.out.x, p.out.y); me.speed = 0; me.phase = 0; me.stance = 0; me.at = 0; me.aim = false; me.weapon = "fist"
	if p.k == "cars": view_car("hatch")
	preview(); game.hud.open_shop()

func close() -> void:
	wear(); cur.node.visible = not cur.has("y"); cur = {}; show = {}
	if _view: _view.gone = true; _view = null; game.cars.list = game.cars.list.filter(func(c): return not c.gone)
	game.people.draw(); game.cars.draw(game.night); game.save()

func curb(p: Dictionary) -> Array: # 가게 앞 길가 [위치, 방향]
	return Town.curb(p.at)

func clear_curb(p: Dictionary) -> void:
	var c: Vector2 = curb(p)[0]
	for q in game.cars.list: if q != game.car and Vector2(q.x, q.z).distance_to(c) < 6.5: q.gone = true
	game.cars.list = game.cars.list.filter(func(q): return not q.gone)

func view_car(t: String) -> void:
	if _view: _view.gone = true
	clear_curb(cur); var c := curb(cur); _view = game.cars.make(t, c[0].x, c[0].y, c[1], "park"); show = {car = t}; preview()

func preview() -> void:
	if cur.is_empty(): return
	var o := Vector3(cur.out.x, 0, cur.out.y); var sd: Vector3 = o.cross(Vector3.UP); var at := Vector3(cur.at.x, cur.get("y", City.ground(cur.at.x, cur.at.y)), cur.at.y)
	if cur.k == "cars" or tab == "garage": # 길 건너에서 차를 본다
		var q := curb(cur); var c := Vector3(q[0].x, City.ground(q[0].x, q[0].y), q[0].y); o = Basis(Vector3.UP, q[1]) * Vector3.RIGHT; if o.dot(c - at) < 0: o = -o
		sd = o.cross(Vector3.UP); game.cam.position = c + o * 6.2 + Vector3(0, 2.3, 0) - sd * 3.5; game.cam.fov = 48; game.cam.look_at(c + Vector3(0, .7, 0) - sd * 3.2)
	else: game.cam.position = at + o * (3.7 if not cur.has("y") else 2.6) + Vector3(0, 1.35, 0) - sd * .2; game.cam.fov = 44; game.cam.look_at(at + Vector3(0, .98, 0) - sd * .8)
	cur.node.visible = false; game.cam_pos = game.cam.position; game.people.draw(); game.cars.draw(game.night)

# ---------- 목록 ----------
func tabs() -> Array:
	match cur.get("k", ""):
		"wear": return TABS.keys().map(func(k): return [k, TABS[k]])
		"home": return ([["rest", "쉬기"]] + ([["garage", "차고"]] if not cur.has("y") else []) + TABS.keys().map(func(k): return [k, TABS[k]])) if homes.has(cur.id) else []
	return []

func set_tab(k: String) -> void: tab = k; page = 0; show = {}; note = ""; wear(); preview()

func items() -> Array:
	var o := []
	match cur.k:
		"wear": return _wear_items(false)
		"home":
			if not homes.has(cur.id): return [{n = "%s 사기" % cur.name, d = "잠자기, 차고, 옷장을 쓸 수 있어요", p = cur.price, f = _buy_home}]
			if tab == "rest":
				for e in [["아침까지 자기", 7.5], ["해 질 때까지 쉬기", 17.5], ["밤까지 쉬기", 21.5]]: o.append({n = e[0], d = "체력이 가득 차고 저장돼요", p = -1, f = _sleep.bind(e[1])})
				return o
			if tab == "garage": return _garage_items()
			return _wear_items(true)
		"gun":
			for w in ["bat", "pistol", "shotgun"]:
				var W: Dictionary = Fight.WEAPONS[w]; var has: bool = game.fight.owned.has(w)
				o.append({n = W.name, d = "가지고 있어요" if has else "가까이서 강하게 때려요" if w == "bat" else "총알 %d발 포함" % W.box, p = -1 if has else W.price, on = has, f = _buy_gun.bind(w)})
				if has and W.has("box"): o.append({n = W.name + " 총알 %d발" % W.box, d = "지금 %d발" % (game.fight.ammo[w] + game.fight.mag[w]), p = W.box_price, f = _buy_ammo.bind(w)})
			o.append({n = "방탄조끼", d = "피해를 70%% 막아요. 지금 %d%%" % int(game.fight.armor), p = 200, on = game.fight.armor >= 100, f = _buy_armor})
		"bar":
			for e in [["생맥주", "체력 +15. 많이 마시면 앞이 흔들려요", 6, 15, 1.0], ["위스키 한 잔", "체력 +10. 금방 취해요", 12, 10, 2.0], ["감자튀김", "체력 +35", 8, 35, -.5], ["얼음물", "술이 조금 깨요", 0, 0, -1.5]]: o.append({n = e[0], d = e[1], p = e[2], f = _drink.bind(e[2], e[3], e[4])})
			o.append({n = "모두에게 한 잔씩", d = "여기 있는 사람들이 좋아해요", p = 60, f = _round})
		"food":
			for e in [["핫도그", "체력 +40", 4, 40], ["더블 치즈버거 세트", "체력을 가득 채워요", 9, 999]]: o.append({n = e[0], d = e[1], p = e[2], f = _eat.bind(e[2], e[3])})
			o.append({n = "비타민 주스 한 첩", d = "최대 체력 +10 (지금 %d, 최대 200)" % int(max_hp), p = 250, on = max_hp >= 200, f = _tonic})
		"cars":
			for e in CARS:
				var T: Dictionary = Cars.TYPES[e[0]]; o.append({n = T.name, d = "최고 %d km/h · 튼튼함 %d" % [int(T.max * 3.6), int(T.hp)], p = e[1], sel = show.get("car", "") == e[0], f = _buy_car.bind(e[0], e[1])})
	if cur.k == "gun": var hp: bool = game.pick; o.append({n = "만능 열쇠", d = "잠긴 차를 조용히 열어요", p = -1 if hp else 300, on = hp, f = func(): if not game.pick and pay(300): game.pick = true})
	return o

func _wear_items(mine: bool) -> Array:
	var o := []; var t := tab
	for i in WEAR[t].size():
		var e: Array = WEAR[t][i]; var has: bool = got.has(t + str(i))
		if mine and not has: continue
		o.append({n = e[0], d = "입고 있어요" if look[t] == i else "가지고 있어요" if has else "한 번 더 누르면 사요" if show.get(t, -1) == i else "눌러서 입어 보기", p = -1 if has else e[1], on = look[t] == i, sel = show.get(t, -1) == i, f = _pick_wear.bind(t, i)})
	return o

func _pick_wear(t: String, i: int) -> void:
	if got.has(t + str(i)): look[t] = i; show = {}; note = ""
	elif show.get(t, -1) == i:
		if pay(WEAR[t][i][1]): got[t + str(i)] = true; look[t] = i; show = {}
	else: show = {t: i}; note = ""
	wear(show); preview()

func _buy_home() -> void:
	if pay(cur.price): homes[cur.id] = true; tab = "rest"; note = "이제 여기가 집이에요"; Sfx.play("win", .7)
func _sleep(h: float) -> void:
	game.clock += fposmod(h - game.hour, 24.0); game.hour = h; game.health = max_hp; game.weather.next(); game._set_env(); game.save(); note = ""; game.hud.close_shop(); game.hud.toast("푹 쉬었어요. 저장했어요")
func _buy_gun(w: String) -> void:
	if game.fight.owned.has(w) or not pay(Fight.WEAPONS[w].price): return
	game.fight.give(w, Fight.WEAPONS[w].get("box", 0)); game.fight.weapon = w
func _buy_ammo(w: String) -> void:
	if pay(Fight.WEAPONS[w].box_price): game.fight.give(w, Fight.WEAPONS[w].box)
func _buy_armor() -> void:
	if game.fight.armor < 100 and pay(200): game.fight.armor = 100
func _eat(p: int, h: int) -> void:
	if game.health >= max_hp - 1: note = "배가 불러요. 체력이 이미 가득해요"
	elif pay(p): game.health = minf(max_hp, game.health + h)
func _drink(p: int, h: int, k: float) -> void:
	if game.tipsy > 5 and k > 0: note = "바텐더: 오늘은 그만 마셔요"; return
	if pay(p): game.health = minf(max_hp, game.health + h); game.tipsy = maxf(0, game.tipsy + k); note = "캬!" if k > 0 else ""
func _round() -> void:
	if not pay(60): return
	note = "다들 잔을 들었어요!"
	for q in game.people.list: if q.inside and q.id >= 0: game.folk.meet(q); game.folk.feel(q, 1.5, "treat"); game.law.say(q, ["잘 마실게요!", "건배!", "오늘 최고네요!"].pick_random())
func _tonic() -> void:
	if max_hp < 200 and pay(250): max_hp += 10; game.health = max_hp

func _buy_car(t: String, p: int) -> void:
	if show.get("car", "") != t: view_car(t); note = "한 번 더 누르면 사요"; return
	if not pay(p): return
	garage.append({t = t, col = "#" + _view.color.to_html(false), eng = 0, tire = 0, body = 0}); _view.own = garage.size() - 1; last_car = _view.own; _view = null; show = {}; note = "샀어요! 밖에 세워 뒀고 집 차고에서도 꺼낼 수 있어요"; Sfx.play("win", .7)

# ---------- 차고 ----------
func spec_of(g: Dictionary) -> Dictionary:
	var s: Dictionary = Cars.TYPES[g.t].duplicate(); s.max *= 1 + .06 * g.eng; s.acc *= 1 + .14 * g.eng; s.grip = 1 + .12 * g.tire; s.hp *= 1 + .35 * g.body; return s

func _garage_items() -> Array:
	var o := []; var i: int = show.get("g", -1)
	if garage.is_empty(): return [{n = "차고가 비어 있어요", d = "베이 모터스에서 차를 살 수 있어요", p = -1, f = func(): pass}]
	if i < 0:
		for k in garage.size(): var g: Dictionary = garage[k]; o.append({n = Cars.TYPES[g.t].name, d = "엔진 %d · 타이어 %d · 차체 %d" % [g.eng, g.tire, g.body], p = -1, f = _take.bind(k)})
		return o
	var g: Dictionary = garage[i]; o.append({n = "이 차 타러 가기", d = "집 앞에 세워 뒀어요", p = -1, f = func(): game.hud.close_shop()})
	for k in TUNE: var lv: int = g[k]; o.append({n = "%s 강화 %d/3" % [TUNE[k][0], lv], d = {eng = "더 빠르게", tire = "덜 미끄러지게", body = "더 튼튼하게"}[k], p = TUNE[k][1] * (lv + 1) if lv < 3 else -1, on = lv >= 3, f = _tune.bind(i, k)})
	o.append({n = "다른 색으로 칠하기", d = "누를 때마다 색이 바뀌어요", p = 50, f = _paint.bind(i)}); o.append({n = "다른 차 보기", d = "", p = -1, f = func(): show = {}})
	return o

func out_car(i: int) -> Cars.Car:
	for c in game.cars.list: if c.own == i and not c.dead: return c
	return null

func _take(i: int) -> void:
	var c := out_car(i)
	if c: c.gone = true
	clear_curb(cur); var g: Dictionary = garage[i]; var q := curb(cur); c = game.cars.make(g.t, q[0].x, q[0].y, q[1], "park", g.col); c.own = i; last_car = i; c.spec = spec_of(g); c.fix(); show = {g = i}; note = ""; page = 0; preview()

func _tune(i: int, k: String) -> void:
	var g: Dictionary = garage[i]
	if g[k] < 3 and pay(TUNE[k][1] * (g[k] + 1)): g[k] += 1; var c := out_car(i); c.spec = spec_of(g); c.fix()

func _paint(i: int) -> void:
	if not pay(50): return
	var cs := ["#c9302c", "#e5b32b", "#1f7a8c", "#efefef", "#15171b", "#2f5d8a", "#5b3b8c", "#3f7f4f", "#d9822b", "#e88fb0"]; var g: Dictionary = garage[i]
	g.col = cs[(cs.find(g.col) + 1) % cs.size()]; out_car(i).color = Color(g.col); preview()

# ---------- 저장 ----------
func pack() -> Dictionary: return {got = got.keys(), look = look, homes = homes.keys(), garage = garage, max_hp = max_hp, guns = game.fight.owned.keys(), ammo = game.fight.ammo, mag = game.fight.mag, armor = game.fight.armor, weapon = game.fight.weapon, last = last_car, rec = game.jobs.rec, pick = game.pick, rep = game.law.rep}
func unpack(d: Dictionary) -> void:
	for k in d.get("got", []): got[k] = true
	var l: Dictionary = d.get("look", {})
	for k in look: look[k] = clampi(int(l.get(k, 0)), 0, WEAR[k].size() - 1)
	for k in d.get("homes", []): homes[k] = true
	garage = []
	for g in d.get("garage", []): if Cars.TYPES.has(g.get("t", "")): garage.append({t = g.t, col = g.col, eng = int(g.eng), tire = int(g.tire), body = int(g.body)})
	game.pick = bool(d.get("pick", false)); game.law.rep = float(d.get("rep", 0))
	last_car = clampi(int(d.get("last", -1)), -1, garage.size() - 1); game.jobs.rec = d.get("rec", {})
	max_hp = clampf(float(d.get("max_hp", 100)), 100, 200); var f: Fight = game.fight
	for w in d.get("guns", []): if Fight.WEAPONS.has(w): f.owned[w] = true
	for w in f.ammo: f.ammo[w] = int(d.get("ammo", {}).get(w, 0)); f.mag[w] = int(d.get("mag", {}).get(w, 0))
	f.armor = float(d.get("armor", 0)); f.weapon = d.get("weapon", "fist") if f.owned.has(d.get("weapon", "fist")) else "fist"; wear()
func wipe() -> void:
	got = {}; look = {top = 0, legs = 0, shoes = 0, hat = 0, eye = 0, hair = 0}; homes = {}; garage = []; max_hp = 100; last_car = -1; game.jobs.rec = {}; game.pick = false; game.law.rep = 0; game.law.known = {}
	for t in WEAR: got[t + "0"] = true
	var f: Fight = game.fight; f.owned = {fist = true}; f.weapon = "fist"; f.ammo = {pistol = 0, shotgun = 0}; f.mag = {pistol = 0, shotgun = 0}; f.armor = 0
	for c in game.cars.list: c.own = -1
	wear()
