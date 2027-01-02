class_name Shops
extends Node3D
## 가게, 내 집, 옷장, 차고. 화면은 hud.gd가 items()를 받아 그린다.

const KIND := {wear = ["옷", "#ff7fb0"], gun = ["총", "#e8502f"], food = ["밥", "#8fd46a"], cars = ["차", "#5ad0e8"], home = ["집", "#c79bff"], bar = ["술", "#ff9a5a"], job = ["일", "#ffe14d"], tune = ["정", "#5aa9ff"], boat = ["배", "#4fd6c0"], air = ["비", "#9fd0ff"], mine = ["내 차", "#ffc22e"], gem = ["보", "#8fd0ff"], cafe = ["커", "#d8a878"], barber = ["머", "#ff9ac0"], heist = ["금", "#ffb03a"], bank = ["금", "#e8c85a"]}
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

const TABS := {top = "상의", legs = "하의", shoes = "신발", hat = "모자", eye = "안경", hair = "머리색"}
const BARBER := {cut = "머리 모양", hair = "머리색", beard = "수염"} ## 이발소의 칸
const WEAR := {
	top = [["주황 후드와 배낭", 0, {top = "#b3682f", kit = true}], ["검은 후드와 배낭", 90, {top = "#2b2e35", kit = true, kitc = "#5a6270"}], ["흰 티셔츠", 40, {top = "#f0efe9", bare = true}], ["초록 셔츠", 90, {top = "#2f8f7d", bare = true, jacket = true, inner = "#efece4"}], ["빨간 운동복", 120, {top = "#b8322c"}], ["야구 점퍼", 160, {top = "#24406e", jacket = true, inner = "#e8e4da"}], ["가죽 재킷", 240, {top = "#1d1a1b", jacket = true, inner = "#d8d4c8"}], ["흰 정장", 900, {top = "#ece7dc", jacket = true, inner = "#1c1e23"}], ["검은 정장", 700, {top = "#1a1d24", jacket = true, inner = "#f4f2ec"}]],
	legs = [["짙은 청바지", 0, "#26303c"], ["파란 청바지", 50, "#3b5e8c"], ["베이지 바지", 60, "#a08a68"], ["회색 운동복", 40, "#7c8086"], ["검은 정장 바지", 200, "#15171c"], ["흰 바지", 220, "#ece7dc"]],
	shoes = [["흰 운동화", 0, "#e9e6de"], ["빨간 운동화", 90, "#c23a2e"], ["갈색 구두", 150, "#5c3a22"], ["검은 구두", 150, "#17171a"]],
	hat = [["없음", 0, ["", "#ffffff"]], ["검은 야구모자", 40, ["ball", "#23262c"]], ["빨간 야구모자", 40, ["ball", "#b8322c"]], ["회색 비니", 45, ["beanie", "#7c8086"]], ["남색 비니", 45, ["beanie", "#24406e"]]],
	eye = [["없음", 0, false], ["선글라스", 80, true]],
	hair = [["검은 짧은 머리", 0, ["#17140f", false]], ["갈색 짧은 머리", 60, ["#5a3b22", false]], ["금발 짧은 머리", 90, ["#d9b25a", false]], ["은색 짧은 머리", 90, ["#c9ccd0", false]], ["검은 긴 머리", 80, ["#17140f", true]], ["붉은 긴 머리", 120, ["#8a2f22", true]]],
	cut = [["단정하게", 0, "hair"], ["옆 가르마", 40, "part"], ["아주 짧게", 25, "buzz"], ["곱슬곱슬", 55, "curl"]],
	beard = [["짧은 수염", 0, .22], ["말끔한 면도", 15, 0.0], ["거뭇한 수염", 25, .5], ["덥수룩한 수염", 45, .9]],
}
const CARS := [["hatch", 1800], ["van", 2500], ["truck", 2800], ["sedan", 3200], ["suv", 4200], ["sport", 12000]]
const BIKES := [["scooter", 700], ["cruiser", 5200], ["moto", 8800]]
const BOATS := [["jet", 3800], ["fisher", 9500], ["speed", 16000]]
const AIRS := [["prop", 28000], ["chop", 45000]]
## 길로 가져다줄 수 없는 것: 배와 비행기
static func off(t: String) -> bool: return t in Rides.BOATS or t in Wings.AIR
const TUNE := {eng = ["엔진", 700], tire = ["타이어", 500], brk = ["브레이크", 450], body = ["차체", 600], nos = ["니트로", 1200]}
const TUNE_D := {eng = "더 빠르게", tire = "덜 미끄러지게", brk = "더 짧게 멈추게", body = "더 튼튼하게", nos = "불꽃 버튼을 누르는 동안 튀어 나가요"}
## 겉모습: 이름, [보기, 값]
const MODS := {
	fin = ["마감", [["유광", 0], ["메탈릭", 200], ["무광", 350], ["진주", 600]]],
	stripe = ["무늬", [["무늬 없음", 0], ["가운데 두 줄", 250], ["가운데 굵은 줄", 250], ["옆구리 띠", 200], ["지붕만 다른 색", 300], ["불꽃", 600]]],
	rim = ["휠", [["처음 휠", 0], ["다섯 갈래", 400], ["열 갈래", 450], ["여섯 갈래", 450], ["그물살", 700], ["깊은 접시", 800], ["터빈", 650], ["검은 철", 150]]],
	tint = ["창", [["맑은 창", 0], ["옅게", 120], ["진하게", 180], ["아주 진하게", 260]]],
	wing = ["뒤 날개", [["날개 없음", 0], ["오리꼬리", 300], ["낮은 날개", 550], ["경주용 날개", 1100]]],
	roof = ["지붕", [["빈 지붕", 0], ["짐받이", 180], ["짐 상자", 320], ["보조등 넷", 450]]],
	low = ["차 높이", [["처음 높이", 0], ["조금 낮게", 250], ["아주 낮게", 450]]],
	horn = ["경적", [["처음 경적", 0], ["낮고 굵게", 80], ["높고 가볍게", 80], ["트럭 경적", 200]]],
}
const PAINTS := ["#f1f1ee", "#c3c7ca", "#7c8389", "#3a3f46", "#101214", "#d3221f", "#8a1218", "#e85d1a", "#f0a818", "#f2d21f", "#6fb52c", "#1d6b3a", "#12b0a0", "#1f7fd6", "#14357f", "#5b2fa8", "#c33a9a", "#f29ab8", "#c9a76a", "#6b3f22"]
const STRC := ["#e6e6e4", "#101114", "#b81c1a", "#d29a2c", "#1c4aa8", "#e2641a", "#1f7a3c", "#a8abb0"]

var game; var places := []; var cur := {}; var tab := ""; var page := 0; var show := {}; var note := ""
var got := {}; var look := {top = 0, legs = 0, shoes = 0, hat = 0, eye = 0, hair = 0, cut = 0, beard = 0}; var homes := {}; var garage := []; var max_hp := 100.0
var _view: Cars.Car = null; var last_car := -1

func setup(g) -> void:
	game = g; places = all() + Jobs.places() + marinas() + hangars()
	for t in WEAR: got[t + "0"] = true
	var font: Font = load("res://assets/font/BlackHanSans-Regular.ttf")
	for p in places:
		var col := Color(KIND[p.k][1]); var n: Node3D = game.make_marker(col); n.position = Vector3(p.at.x, City.ground(p.at.x, p.at.y) + .05, p.at.y); n.visible = true; n.get_node("ring").scale = Vector3(.95, .55, .95); p.node = n
		var l := Label3D.new(); l.text = p.name; l.font = font; l.font_size = 72; l.pixel_size = .0042; l.outline_size = 18; l.modulate = col.lightened(.45); l.outline_modulate = Color("#10151c"); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.position.y = 2.45; l.visibility_range_end = 45; n.add_child(l); l.add_to_group("tag"); n.get_node("gem").visible = false
	wear()

func near() -> Dictionary:
	if game.me.inside or game.car or game.state != "play" or game.stars > 0 or game.jobs.on() or game.active >= 0: return {}
	for p in places: if absf(p.at.x - game.px) < 2.2 and absf(p.at.y - game.pz) < 2.2 and (p.k in ["cars", "job", "boat", "air"] or p.k == "home" and not homes.has(p.id)): return p # 나머지는 안으로 걸어 들어간다
	return {}

# ---------- 옷 ----------
func wear(o := {}) -> void:
	var me: People.Person = game.me; var k := look.duplicate(); k.merge(o, true)
	var t: Dictionary = WEAR.top[k.top][2]; me.top = Color(t.top); me.kit = t.get("kit", false); me.kitc = Color(t.get("kitc", "#ffffff")); me.jacket = t.get("jacket", false); me.inner = Color(t.get("inner", "#ffffff")); me.bare = t.get("bare", false)
	me.legs = Color(WEAR.legs[k.legs][2]); me.shoes = Color(WEAR.shoes[k.shoes][2]); me.hat = WEAR.hat[k.hat][2][0]; me.hatc = Color(WEAR.hat[k.hat][2][1]); me.shades = WEAR.eye[k.eye][2]; me.hair = Color(WEAR.hair[k.hair][2][0]); me.long = WEAR.hair[k.hair][2][1]; var st: String = WEAR.cut[k.cut][2]; me.style = {hair = "hairl", part = "bob", buzz = "bun"}.get(st, st) if me.long else st; me.beard = 0.0 if me.long else WEAR.beard[k.beard][2]

## 가게가 나를 기억해서 깎아 주거나 더 받는다
func cost(n: int) -> int: return n if n <= 0 or cur.get("k", "") not in ["food", "wear", "gun", "bar", "cafe"] or tab in ["own", "crew"] else maxi(1, roundi(n * game.folk.cut()))
func pay(n: int) -> bool:
	n = cost(n)
	if game.cash < n: note = "돈이 $%s 모자라요" % game.hud.won(n - game.cash); Sfx.play("fail", .5, 1.6); return false
	game.cash -= n; Sfx.play("coin"); note = ""; return true

func tap(e: Dictionary) -> void: ## 물건 줄을 누른다. 바뀐 것이 없으면 왜 그런지라도 알려 준다
	var a := [game.cash, tab, cur.get("id", ""), show.duplicate(), look.duplicate(), garage.size()]; var li := str(items().map(func(q): return [q.n, q.d] if q else 0)); note = ""; e.f.call()
	if not game.hud.shop or note != "" or game.hud._toast_t > 3.1 or a != [game.cash, tab, cur.get("id", ""), show, look, garage.size()]: return
	if li == str(items().map(func(q): return [q.n, q.d] if q else 0)): note = "이미 가지고 있어요" if e.get("on", false) and e.p < 0 and tab != "own" else e.d; Sfx.play("tap")

# ---------- 열고 닫기 ----------
func open(p: Dictionary) -> void:
	if p.k == "job":
		if game.jobs.on() or game.active >= 0 or not game.job.is_empty() or game.jobs.offers(p).is_empty(): game.jobs.start(p); return
		cur = p; page = 0; show = {}; note = ""; tab = ""; spin = 0.0; preview(); game.hud.open_shop(); return
	game.estate.collect(p.id)
	cur = p; page = 0; show = {}; note = ""; tab = tabs()[0][0] if tabs().size() else ""
	var me: People.Person = game.me; me.x = p.at.x; me.z = p.at.y; me.yaw = atan2(p.out.x, p.out.y); me.speed = 0; me.phase = 0; me.stance = 0; me.at = 0; me.aim = false; me.weapon = "fist"
	spin = 0.0
	if p.k == "cars": tab = "cars"; view_car("hatch")
	elif p.k == "boat": tab = "buy"; view_car("jet")
	elif p.k == "air": tab = "buy"; view_car(p.sell[0])
	preview(); game.hud.open_shop()

func close() -> void:
	wear(); if cur.has("node"): cur.node.visible = not cur.has("y")
	if tuned: _undo(); _rings(true)
	tuned = null; cur = {}; show = {}
	if _view: _view.gone = true; _view = null; game.cars.list = game.cars.list.filter(func(c): return not c.gone)
	game.people.draw(); game.cars.draw(game.night); game.save()

func curb(p: Dictionary) -> Array: # 가게 앞 길가 [위치, 방향]
	if p.has("berth"): return p.berth
	return Town.curb(p.at)

func clear_curb(p: Dictionary) -> void:
	var c: Vector2 = curb(p)[0]
	for q in game.cars.list: if q != game.car and q != tuned and Vector2(q.x, q.z).distance_to(c) < 6.5: q.gone = true
	game.cars.list = game.cars.list.filter(func(q): return not q.gone)

func view_car(t: String) -> void:
	if _view: _view.gone = true
	clear_curb(cur); var c := curb(cur); _view = game.cars.make(t, c[0].x, c[0].y, c[1], "park"); _view.mod = {}; show = {car = t}; preview()

func preview() -> void:
	if cur.is_empty(): return
	var o := Vector3(cur.out.x, 0, cur.out.y); var sd: Vector3 = o.cross(Vector3.UP); var at := Vector3(cur.at.x, cur.get("y", City.ground(cur.at.x, cur.at.y)), cur.at.y)
	if cur.k in ["cars", "boat", "air", "tune", "mine"] or tab == "garage": # 차 둘레를 돌며 본다
		var v: Cars.Car = tuned if tuned else _view if _view else out_car(show.get("g", -1)) if tab == "garage" or cur.k in ["boat", "air", "mine"] else null; var q := curb(cur); var c := Vector3(q[0].x, City.ground(q[0].x, q[0].y), q[0].y); var L := 4.8
		if v: c = Vector3(v.x, v.y, v.z); L = v.spec.L; q = [q[0], v.yaw]
		var a: float = q[1] + {rim = 1.35, wing = 2.5}.get(focus, .72) + spin; var hi := clampf(1.55 + pitch * 2.2, .5, 4.5); o = Vector3(sin(a), 0, cos(a)); var far := 2.6 + L * 1.05; var h: float = v.spec.h * .5 if v else .7
		for k in 14: # 벽 뒤로 넘어가지 않게
			var u := c + o * far * (k + 1) / 14.0; if City.solid_at(u.x, u.z, c.y + hi): far = maxf(L * .55 + .6, far * k / 14.0); break
		game.cam.position = c + o * far + Vector3(0, hi, 0); game.cam.fov = 50; var right := o.cross(Vector3.UP).normalized() * -1; game.cam.look_at(c + Vector3(0, h, 0) - right * far * -.35)
	else: game.cam.position = at + o * (3.7 if not cur.has("y") else 2.6) + Vector3(0, 1.35, 0) - sd * .2; game.cam.fov = 44; game.cam.look_at(at + Vector3(0, .98, 0) - sd * .8)
	if cur.has("node"): cur.node.visible = false
	game.cam_pos = game.cam.position; game.people.draw(); game.cars.draw(game.night)

# ---------- 목록 ----------
func tabs() -> Array:
	var o := _tabs(); if cur.get("k", "") == "bar": o = (o if o.size() else [["buy", "물건"]]) + [["crew", "사람"]]
	if Estate.sells(cur.get("k", "")) and game.estate.has(cur.id):
		if o.is_empty() and cur.k != "gem": o = [["buy", "물건"]]
		o.append(["own", "내 가게" if game.estate.mine.has(cur.id) else "인수"])
	return o
func _tabs() -> Array:
	match cur.get("k", ""):
		"wear": return TABS.keys().filter(func(k): return k != "hair").map(func(k): return [k, TABS[k]])
		"barber": return BARBER.keys().map(func(k): return [k, BARBER[k]])
		"cars": return [["cars", "자동차"], ["bikes", "오토바이"]]
		"air": return [["buy", "비행기와 헬기"], ["mine", "내 것"]]
		"boat": return [["buy", "배"], ["fish", "낚시"], ["mine", "내 배"]]
		"gun": return [["buy", "총"], ["hunt", "사냥"], ["sell", "팔기"]] if hunter() else []
		"mine": return []
		"heist": return [["plan", "은행"], ["truck", "수송차"], ["gear", "장비"]]
		"bank": return [["in", "맡기기"], ["out", "찾기"]]
		"tune":
			if Rides.boat(tuned): return [["fix", "정비"], ["paint", "색"], ["perf", "성능"]]
			if Rides.bike(tuned): return [["fix", "정비"], ["paint", "색"], ["look", "겉모습"], ["perf", "성능"]]
			return [["fix", "정비"], ["paint", "색"], ["line", "무늬"], ["rim", "바퀴"], ["look", "겉모습"], ["perf", "성능"]]
		"home": return ([["rest", "쉬기"]] + ([["garage", "차고"]] if not cur.has("y") else []) + TABS.keys().map(func(k): return [k, TABS[k]])) if homes.has(cur.id) else []
	return []

func hunter() -> bool: return cur.get("id", "") in ["gun4", "gun5"] ## 숲 가까운 사냥용품점은 잡은 것을 사 준다
func set_tab(k: String) -> void:
	tab = k; page = 0; show = {}; note = ""; wear(); focus = ""; if tuned: _undo(); focus = {rim = "rim"}.get(k, "")
	if cur.k == "cars": view_car("hatch" if k == "cars" else "scooter")
	elif cur.k == "air":
		if k == "buy": view_car(cur.sell[0])
		elif _view: _view.gone = true; _view = null; game.cars.list = game.cars.list.filter(func(c): return not c.gone)
	elif cur.k == "boat":
		if k == "buy": view_car("jet")
		elif _view: _view.gone = true; _view = null; game.cars.list = game.cars.list.filter(func(c): return not c.gone)
	preview()

func items() -> Array:
	var o := []; if tab == "own": return game.estate.items(cur)
	if tab == "crew": return game.crew.hire_items(cur.id)
	match cur.k:
		"job": return game.jobs.offers(cur)
		"heist", "bank": return game.heist.shop(self)
		"wear", "barber": return _wear_items(false)
		"home":
			if not homes.has(cur.id): return [{n = "%s 사기" % cur.name, d = "잠자기, 차고, 옷장을 쓸 수 있어요", p = cur.price, f = _buy_home}]
			if tab == "rest":
				if game.estate.let_.has(cur.id): return [game.estate.let_item(cur.id)]
				for e in [["아침까지 자기", 7.5], ["해 질 때까지 쉬기", 17.5], ["밤까지 쉬기", 21.5]]: o.append({n = e[0], d = "체력이 가득 차고 저장돼요", p = -1, f = _sleep.bind(e[1])})
				if Grime.any(game.me): o.insert(0, {n = "씻고 갈아입기", d = "흙과 피와 먼지를 모두 지워요", p = -1, f = _bathe})
				o.append(game.estate.let_item(cur.id)); return o
			if tab == "garage": return _garage_items()
			return _wear_items(true)
		"gun":
			if tab == "hunt": return game.hunt.gear(self)
			if tab == "sell": return game.hunt.sales(self)
			for w in ["bat", "pistol", "smg", "shotgun", "rifle"]:
				var W: Dictionary = Fight.WEAPONS[w]; var has: bool = game.fight.owned.has(w)
				o.append({n = W.name, d = "가지고 있어요" if has else "가까이서 강하게 때려요" if w == "bat" else {pistol = "다루기 쉬워요", smg = "빠르게 쏟아 내요. 누르고 있으면 위로 튀어요", shotgun = "가까이서 여럿을 넘어뜨려요", rifle = "멀리서도 정확하고 세요"}[w] + ". 총알 %d발 포함" % W.box, p = -1 if has else W.price, on = has, f = _buy_gun.bind(w)})
				if has and W.has("box"): o.append({n = W.name + " 총알 %d발" % W.box, d = "지금 %d발" % (game.fight.ammo[w] + game.fight.mag[w]), p = W.box_price, f = _buy_ammo.bind(w)})
			o.append({n = "방탄조끼", d = "피해를 70%% 막아요. 지금 %d%%" % int(game.fight.armor), p = 200, on = game.fight.armor >= 100, f = _buy_armor})
		"bar":
			for e in [["생맥주", "체력 +15. 많이 마시면 앞이 흔들려요", 6, 15, 1.0], ["위스키 한 잔", "체력 +10. 금방 취해요", 12, 10, 2.0], ["감자튀김", "체력 +35", 8, 35, -.5], ["얼음물", "술이 조금 깨요", 0, 0, -1.5]]: o.append({n = e[0], d = e[1], p = e[2], f = _drink.bind(e[2], e[3], e[4])})
			o.append({n = "모두에게 한 잔씩", d = "여기 있는 사람들이 좋아해요", p = 60, f = _round})
		"cafe":
			for e in [["드립 커피", "체력 +10. 술이 조금 깨요", 3, 10, -1.0], ["라테와 크루아상", "체력 +45", 9, 45, -1.0], ["당근 케이크", "체력 +60", 12, 60, 0.0]]: o.append({n = e[0], d = e[1], p = e[2], f = _sip.bind(e[2], e[3], e[4])})
		"food":
			for e in [["핫도그", "체력 +40", 4, 40], ["더블 치즈버거 세트", "체력을 가득 채워요", 9, 999]]: o.append({n = e[0], d = e[1], p = e[2], f = _eat.bind(e[2], e[3])})
			if game.hunt.bag().any(func(e): return e.t in ["fish", "meat"]): o.append(game.hunt.sales(self, true)[0].merged({n = "잡은 고기와 물고기 팔기"}, true).merged({d = "$%s 줄게요" % game.hud.won(game.hunt.bag().reduce(func(a, e): return a + (game.hunt.price(e) if e.t in ["fish", "meat"] else 0), 0))}, true))
			o.append({n = "비타민 주스 한 첩", d = "최대 체력 +10 (지금 %d, 최대 200)" % int(max_hp), p = 250, on = max_hp >= 200, f = _tonic})
		"tune": return _tune_items()
		"mine": return _mine_items()
		"cars", "boat", "air":
			if tab == "mine": return _boat_items()
			if tab == "fish": return (game.hunt.sales(self, true).slice(0, 1) if game.hunt.bag().any(func(e): return e.t in ["fish", "meat"]) else []) + game.relics.gear(self) + game.outdoors.gear(self)
			for e in (AIRS.filter(func(q): return q[0] in cur.sell) if cur.k == "air" else BOATS if cur.k == "boat" else BIKES if tab == "bikes" else CARS):
				var T: Dictionary = Cars.TYPES[e[0]]; o.append({n = T.name, d = "최고 %d km/h · 튼튼함 %d" % [int(T.max * 3.6), int(T.hp)], p = e[1], sel = show.get("car", "") == e[0], f = _buy_car.bind(e[0], e[1])})
	if cur.k == "gun": var hp: bool = game.pick; o.append({n = "만능 열쇠", d = "잠긴 차를 조용히 열어요", p = -1 if hp else 300, on = hp, f = func(): if not game.pick and pay(300): game.pick = true})
	return o

func _wear_items(mine: bool) -> Array:
	var o := []; var t := tab
	for i in WEAR[t].size():
		var e: Array = WEAR[t][i]; var has: bool = got.has(t + str(i))
		if mine and not has: continue
		o.append({n = e[0], d = "입고 있어요" if look[t] == i else ("가지고 있어요" if cur.k != "barber" else "해 본 머리예요. 그냥 해 줘요") if has else "한 번 더 누르면 사요" if show.get(t, -1) == i else "눌러서 입어 보기" if cur.k != "barber" else "눌러서 미리 보기", p = -1 if has else e[1], on = look[t] == i, sel = show.get(t, -1) == i, f = _pick_wear.bind(t, i)})
	return o

func _pick_wear(t: String, i: int) -> void:
	var was: int = look[t]
	if got.has(t + str(i)): look[t] = i; show = {}; note = ""
	elif show.get(t, -1) == i:
		if pay(WEAR[t][i][1]): got[t + str(i)] = true; look[t] = i; show = {}
	else: show = {t: i}; note = ""
	if look[t] != was and t in ["top", "legs"]: Grime.clothes(game.me) # 새 옷에는 흔적이 없다
	wear(show); preview()

func _buy_home() -> void:
	if pay(cur.price): homes[cur.id] = true; tab = "rest"; note = "이제 여기가 집이에요"; Sfx.play("win", .7)
var _slept := -99.0
func _bathe() -> void: Grime.wipe(game.me); game.me.soak = .35; game.hud.fade = 1.6; Sfx.play("splash", .5, 1.3); note = "깨끗해졌어요"
func _sleep(h: float) -> void:
	Grime.wipe(game.me)
	var nap: bool = game.clock - _slept < 8 and game.estate.mine.size() + game.estate.let_.size() > 0; if not nap: game.estate.tick(9.0)
	game.clock += fposmod(h - game.hour, 24.0); game.hour = h; game.health = max_hp; game.weather.next(); game._set_env(); game.save(); note = ""; game.hud.close_shop(); if nap: game.estate.nap()
	_slept = game.clock; game.hud.toast("저장했어요. 방금 자고 또 자서 그동안 가게는 쉬었어요" if nap else "푹 쉬었어요. 저장했어요")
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
	if pay(p): game.health = minf(max_hp, game.health + h); game.tipsy = maxf(0, game.tipsy + k); note = "캬!" if k > 0 else "바삭해요" if p > 0 else "시원해요"
func _sip(p: int, h: int, k: float) -> void:
	if game.health >= max_hp - 1 and game.tipsy <= 0: note = "배가 불러요. 체력이 이미 가득해요"
	elif pay(p): game.health = minf(max_hp, game.health + h); game.tipsy = maxf(0, game.tipsy + k); note = "따뜻해서 좋네요"
func _round() -> void:
	if not pay(60): return
	note = "다들 잔을 들었어요!"; game.folk.deed(cur.at, "treat", 4.0)
	for q in game.people.list: if q.inside and q.id >= 0: game.folk.meet(q); game.folk.feel(q, 1.5, "treat"); game.law.say(q, ["잘 마실게요!", "건배!", "오늘 최고네요!"].pick_random())
func _tonic() -> void:
	if max_hp < 200 and pay(250): max_hp += 10; game.health = max_hp

func _buy_car(t: String, p: int) -> void:
	if show.get("car", "") != t: view_car(t); note = "한 번 더 누르면 사요"; return
	if not pay(p): return
	garage.append(blank(t, "#" + _view.color.to_html(false))); _view.own = garage.size() - 1; _view.mod = garage[-1]; last_car = _view.own; _view = null; show = {}; note = "샀어요! 바로 앞에 세워 뒀어요" if cur.k == "air" else "샀어요! 부두에 대 뒀어요" if cur.k == "boat" else "샀어요! 밖에 세워 뒀어요. 메뉴의 내 차에서 언제든 부를 수 있어요"; Sfx.play("win", .7)

# ---------- 차고 ----------
func spec_of(g: Dictionary) -> Dictionary:
	var s: Dictionary = Cars.TYPES[g.t].duplicate(); s.max *= 1 + .06 * g.eng; s.acc *= 1 + .14 * g.eng; s.grip = 1 + .12 * g.tire + .025 * int(g.get("wing", 0)); s.stop = 1 + .16 * int(g.get("brk", 0)); s.hp *= 1 + .35 * g.body
	if s.get("cls", "") == "boat": s.turn *= 1 + .08 * g.tire; s.keel *= 1 + .15 * g.tire
	return s

func _garage_items() -> Array:
	var o := []; var i: int = show.get("g", -1)
	if garage.is_empty(): return [{n = "차고가 비어 있어요", d = "베이 모터스에서 차를 살 수 있어요", p = -1, f = func(): pass}]
	if i < 0:
		for k in garage.size(): var g: Dictionary = garage[k]; if not off(g.t): o.append({n = Cars.TYPES[g.t].name, d = "엔진 %d · 타이어 %d · 차체 %d" % [g.eng, g.tire, g.body], p = -1, f = _take.bind(k)})
		return o
	var g: Dictionary = garage[i]; o.append({n = "이 차 타러 가기", d = "집 앞에 세워 뒀어요", p = -1, f = func(): game.hud.close_shop()})
	o.append({n = "정비소에서 꾸밀 수 있어요", d = "색, 무늬, 바퀴, 성능. 지도의 파란 점", p = -1, f = func(): pass}); o.append({n = "다른 차 보기", d = "", p = -1, f = func(): show = {}})
	return o

func out_car(i: int) -> Cars.Car:
	for c in game.cars.list: if c.own == i and not c.dead: return c
	return null

func _take(i: int) -> void:
	var c := out_car(i)
	if c: c.gone = true
	clear_curb(cur); var g: Dictionary = garage[i]; var q := curb(cur); c = game.cars.make(g.t, q[0].x, q[0].y, q[1], "park", g.col); c.own = i; last_car = i; c.mod = g; c.spec = spec_of(g); c.fix(); show = {g = i}; note = ""; page = 0; preview()

# ---------- 정비소 ----------
var tuned: Cars.Car = null; var spin := 0.0; var pitch := 0.0; var focus := "" ## 꾸미는 차, 보는 각도, 가까이 볼 곳
var _was := {}
static func blank(t: String, col: String) -> Dictionary: return {t = t, col = col, eng = 0, tire = 0, body = 0, brk = 0, nos = 0, fin = 0, stripe = 0, strc = 0, rim = 0, rimc = 0, tint = 0, wing = 0, roof = 0, low = 0, neon = 0, horn = 0}

## 차를 세운 곳이 정비소 앞이면 그 버튼 이름
func bay() -> String:
	var c: Cars.Car = game.car
	if not c or c.dead or game.jobs.on() or game.active >= 0 or absf(c.speed()) > 2.5 or Wings.air(c): return ""
	if Rides.boat(c): for p in places: if p.k == "boat" and p.berth[0].distance_to(Vector2(c.x, c.z)) < 16: return "보트 정비"
	for s in Town.garages: if s.distance_to(Vector2(c.x, c.z)) < 7: return "정비소"
	return ""
func open_bay() -> void:
	if not game.car: return
	if game.stars > 0 and game.seen: game.hud.toast("경찰이 보고 있어요. 먼저 따돌리세요"); return
	tuned = game.car; if tuned.mod.is_empty() or not tuned.mod.has("eng"): var m := blank(tuned.type, ""); m.merge(tuned.mod, true); tuned.mod = m
	tuned.vx = 0; tuned.vz = 0; tuned.w = 0; tuned.brake = 0; cur = {k = "tune", name = "정비소" if not Rides.boat(tuned) else "보트 정비", at = Vector2(tuned.x, tuned.z), out = Vector2(1, 0)}
	tab = "fix"; page = 0; show = {}; note = ""; spin = 0.0; pitch = 0.0; focus = ""; _rings(false); _keep(); preview(); game.hud.open_shop()
func _rings(on: bool) -> void: for i in Town.garages.size(): game._mk["shop%d" % i].visible = on
func _keep() -> void: _was = tuned.mod.duplicate(); _was["#"] = tuned.color
func _undo() -> void: # 사지 않은 것은 되돌린다
	for k in _was: if k != "#": tuned.mod[k] = _was[k]
	tuned.color = _was["#"]
func value(t: String) -> int:
	for l in [CARS, BIKES, BOATS, AIRS]: for e in l: if e[0] == t: return e[1]
	return 3500 if t == "taxi" else 9000

func _tune_items() -> Array:
	var o := []; var c := tuned; var m := c.mod
	match tab:
		"fix":
			var hurt: bool = c.flat or c.hp < c.spec.hp - 1 or c.dmg.r + c.dmg.g + c.dmg.b + c.dmg.a > .02; o.append({n = "수리와 새 도색" if game.stars > 0 else "수리하기", d = "경찰이 못 알아보게 색까지 바꿔요" if game.stars > 0 else "찌그러진 곳을 펴고 터진 바퀴를 갈아요" if hurt else "멀쩡해요", p = 100 if hurt or game.stars > 0 else -1, on = not hurt and game.stars == 0, f = _repair})
			if c.own < 0:
				if c.type != "police" and not c.mission: o.append({n = "내 차로 등록하기" if not c.spec.has("cls") else "내 것으로 등록하기", d = "꾸민 모습까지 저장되고 언제든 부를 수 있어요", p = int(value(c.type) * .4), f = _register})
			else: o.append({n = "내 %s" % c.spec.name, d = "등록되어 있어요. 꾸민 모습이 저장돼요", p = -1, on = true, f = func(): pass})
			if not Rides.boat(c) and not Wings.air(c): var dl: float = game.cars.life.of(c).dust + c.li.mud + c.li.grime; o.append({n = "손세차", d = "흙과 먼지를 깨끗이 닦아요" if dl > .08 else "반짝반짝해요", p = 20 if dl > .08 else -1, on = dl <= .08, f = _scrub})
			if not Rides.boat(c): o += _opts("horn")
		"paint":
			for q in PAINTS: o.append({sw = q, p = 150, on = _was["#"].is_equal_approx(Color(q)), sel = show.get("col", "") == q, f = _pick_col.bind(q)})
		"line":
			o = _opts("fin") + _opts("stripe")
			if int(m.stripe) > 0: for i in STRC.size(): o.append({n = "무늬 색 %s" % ["흰색", "검정", "빨강", "금색", "파랑", "주황", "초록", "은색"][i], d = "", tint = STRC[i], p = 60, on = int(_was.strc) == i, sel = show.get("strc", -1) == i, f = _pick.bind("strc", i, 60)})
		"rim":
			o = _opts("rim")
			for i in Rides.RIMC.size(): o.append({n = "휠 색 %s" % ["은색", "검정", "금색", "청동", "흰색", "빨강"][i], d = "", tint = Rides.RIMC[i] if i else "#b8bcc2", p = 120 if i else 0, on = int(_was.rimc) == i, sel = show.get("rimc", -1) == i, f = _pick.bind("rimc", i, 120 if i else 0)})
		"look":
			if Rides.bike(c): o = _opts("fin")
			else:
				o = _opts("tint"); if Cars.info[c.type].has("wing") and c.type not in ["truck", "van"]: o += _opts("wing")
				if c.type not in ["taxi", "police"]: o += _opts("roof")
				o += _opts("low")
			for i in Rides.NEON.size(): o.append({n = "밑 불빛 %s" % ["끄기", "파랑", "보라", "분홍", "초록", "주황", "흰색"][i], d = "밤에 길바닥이 물들어요", tint = Rides.NEON[i] if i else "", p = 500 if i else 0, on = int(_was.neon) == i, sel = show.get("neon", -1) == i, f = _pick.bind("neon", i, 500 if i else 0)})
		"perf":
			for k in TUNE: var lv := int(m[k]); o.append({n = "%s %d단계" % [TUNE[k][0], lv], d = TUNE_D[k] if lv < 3 else "끝까지 올렸어요", bar = lv, p = TUNE[k][1] * (lv + 1) if lv < 3 else -1, on = lv >= 3, f = _up.bind(k)})
	return o

func _opts(k: String) -> Array:
	var o := []; var L: Array = MODS[k][1]
	for i in L.size(): o.append({n = L[i][0], d = MODS[k][0] + (" · 지금 이거예요" if int(_was[k]) == i else " · 한 번 더 누르면 달아요" if show.get(k, -1) == i else ""), p = L[i][1], on = int(_was[k]) == i, sel = show.get(k, -1) == i, f = _pick.bind(k, i, L[i][1])})
	return o

func _pick(k: String, i: int, p: int) -> void:
	focus = {rim = "rim", rimc = "rim", wing = "wing"}.get(k, "")
	if k == "horn": honk(i)
	if int(_was[k]) == i: _undo(); show = {}; note = ""
	elif show.get(k, -1) == i:
		if p == 0 or pay(p): _was[k] = i; tuned.mod[k] = i; show = {}; note = "달았어요"; Sfx.play("reload", .8); _commit()
	else: _undo(); show = {k: i}; tuned.mod[k] = i; note = ""
	preview()
func _scrub() -> void:
	if pay(20): Carlife.clean(tuned); _was.erase("dirt"); game.hud.fade = 1.2; Sfx.play("splash", .5, 1.3); note = "깨끗해졌어요"; game.save()
func _pick_col(q: String) -> void:
	if _was["#"].is_equal_approx(Color(q)): _undo(); show = {}
	elif show.get("col", "") == q:
		if pay(150): _was["#"] = Color(q); tuned.color = Color(q); tuned.mod.col = q; _was.col = q; Carlife.clean(tuned); show = {}; note = "칠했어요"; Sfx.play("reload", .8); _commit()
	else: _undo(); show = {col = q}; tuned.color = Color(q); note = "한 번 더 누르면 칠해요  $150"
	preview()
func _up(k: String) -> void:
	var lv := int(tuned.mod[k]); if lv >= 3 or not pay(TUNE[k][1] * (lv + 1)): return
	tuned.mod[k] = lv + 1; _was[k] = lv + 1; note = "%s %d단계" % [TUNE[k][0], lv + 1]; Sfx.play("reload", .9); _commit()
func _commit() -> void:
	var r: float = tuned.hp / tuned.spec.hp; var s := spec_of(tuned.mod); tuned.spec = s; tuned.hp = s.hp * r; tuned.nos = 1.0
func _repair() -> void:
	if tuned.hp >= tuned.spec.hp - 1 and game.stars == 0 and tuned.dmg.r + tuned.dmg.g + tuned.dmg.b + tuned.dmg.a < .02 and not tuned.flat: return
	if not pay(100): return
	tuned.fix(); Sfx.play("win", .6); note = "수리했어요"
	if game.stars > 0:
		game.clear_stars(); game.law.known.erase("car"); note = "색을 바꿔서 이제 못 알아봐요"
		if tuned.type not in ["police", "taxi"] and not tuned.mission: var q: String = PAINTS.pick_random(); tuned.color = Color(q); _was["#"] = Color(q); tuned.mod.col = q; _was.col = q
	preview()
func _register() -> void:
	if not pay(int(value(tuned.type) * .4)): return
	tuned.mod.t = tuned.type; tuned.mod.col = "#" + tuned.color.to_html(false); garage.append(tuned.mod); tuned.own = garage.size() - 1; last_car = tuned.own; tuned.lock = false; _keep(); note = "이제 내 거예요"; Sfx.play("win", .7)
static func honk_of(i: int) -> Array: return [["hornlong", .7, 1.0], ["hornlong", .8, .68], ["horn", .7, 1.45], ["trucky", .9, 1.0]][i]
func honk(i: int) -> void: var h := honk_of(i); Sfx.play(h[0], h[1], h[2])

# ---------- 내 차 부르기 ----------
## 다음에 살 만한 것 하나: 집과 차를 번갈아 조금씩 비싼 것으로 [n 이름, p 값, at 자리]
## 다음에 살 것들: 차례와, 사면 무엇을 할 수 있게 되는지
const LADDER := [["home0", "자고 저장할 수 있는 첫 집"], ["pistol", "'보통' 상대와 싸울 수 있어요"], ["hatch", "차를 훔치지 않아도 돼요"], ["smg", "'어려움' 상대와 맞설 수 있어요"], ["sedan", "조금 손보면 '보통' 레이스를 이겨요"], ["home1", "차를 두는 차고가 있는 집"], ["suv", "흙길 레이스에 좋아요"], ["shop", "하루마다 돈이 들어와요"], ["home8", "북쪽 항구 마을의 집"],
	["sport", "'어려움' 레이스를 이길 수 있어요"], ["rifle", "센 총 두 자루면 '최고' 상대도 해 볼 만해요"], ["eng", "세 단계까지 올리면 '최고' 레이스를 이겨요"], ["tire", "굽은 길에서 덜 미끄러져요"], ["home2", "도심이 내려다보이는 집"], ["home3", "마당이 있는 이층집"], ["home4", "바닷가 집"], ["home5", "도시 꼭대기. 마지막 목표예요"]]
func _closest(kinds: Array) -> Vector2:
	var here := Vector2(game.px, game.pz); var at := Vector2.INF
	for p in places: if p.k in kinds and p.at.distance_to(here) < at.distance_to(here): at = p.at
	return at
func _best(k: String) -> Dictionary: ## 가장 빠른 내 자동차에서 다음에 손볼 것
	var top := {}
	for g in garage: if not Cars.TYPES[g.t].has("cls") and value(g.t) >= value("sport") and (top.is_empty() or Rank.power(spec_of(g)) > Rank.power(spec_of(top))): top = g
	return top if not top.is_empty() and int(top.get(k, 0)) < 3 else {}
func goal() -> Dictionary:
	for e: Array in LADDER:
		var k: String = e[0]
		if k.begins_with("home"):
			if homes.has(k): continue
			var i := places.find_custom(func(p): return p.id == k); if i >= 0: return {n = places[i].name, p = places[i].price, at = places[i].at, why = e[1]}
		elif Fight.WEAPONS.has(k):
			if not game.fight.owned.has(k): return {n = Fight.WEAPONS[k].name, p = Fight.WEAPONS[k].price, at = _closest(["gun"]), why = e[1]}
		elif k == "shop":
			if game.estate.mine.is_empty(): return {n = "내 가게 하나", p = _cheap[0], at = _cheap[1], why = e[1]} if _cheap.size() or _find_cheap() else {}
		elif TUNE.has(k):
			var g := _best(k); if not g.is_empty(): return {n = "%s %s %d단계" % [Cars.TYPES[g.t].name, TUNE[k][0], int(g.get(k, 0)) + 1], p = TUNE[k][1] * (int(g.get(k, 0)) + 1), at = Town.garages[0], why = e[1]}
		elif not garage.any(func(g): return value(g.t) >= value(k) and not off(g.t)):
			return {n = "내 차 " + Cars.TYPES[k].name, p = value(k), at = _closest(["cars"]), why = e[1]}
	return {}
var _cheap := []
func _find_cheap() -> bool: ## 도시에서 가장 싼 가게
	for p in game.rooms.list + places: if Estate.sells(p.k) and Vector2(p.at).length() < 1500 and (_cheap.is_empty() or game.estate.price(p) < _cheap[0]): _cheap = [game.estate.price(p), p.at]
	return _cheap.size() > 0
func open_mine() -> void:
	cur = {k = "mine", name = "내 차", at = Vector2(game.px, game.pz), out = Vector2(1, 0)}; tab = ""; page = 0; show = {}; note = ""; spin = 0; game.hud.open_shop()
func _mine_items() -> Array:
	var o := []
	for k in garage.size():
		var g: Dictionary = garage[k]; var c := out_car(k); var boat: bool = off(g.t)
		o.append({n = Cars.TYPES[g.t].name, tint = g.col, d = "지금 타고 있어요" if c and c == game.car else ("공항이나 헬기장에서 꺼내세요" if g.t in Wings.AIR else "부두에서 꺼내세요") if boat else "%dm 떨어져 있어요. 불러오기 $60" % int(Vector2(c.x - game.px, c.z - game.pz).length()) if c else "가까운 길가로 가져다줘요", p = 60 if not boat and not (c and c == game.car) else -1, f = _call.bind(k)})
	if o.is_empty(): o.append({n = "아직 내 차가 없어요", d = "자동차 가게에서 사거나, 정비소에서 등록하세요", p = -1, f = func(): pass})
	return o
func _call(k: int) -> void:
	var g: Dictionary = garage[k]; var c := out_car(k)
	if off(g.t): note = "공항이나 헬기장의 가게에서 꺼낼 수 있어요" if g.t in Wings.AIR else "배는 부두의 보트 가게에서 꺼낼 수 있어요"; return
	if c and c == game.car: return
	if game.stars > 0: note = "경찰에 쫓길 때는 부를 수 없어요"; return
	if game.me.inside: note = "밖에 나가서 불러 주세요"; return
	var q := Town.curb(Vector2(game.px, game.pz)); if q[0].distance_to(Vector2(game.px, game.pz)) > 90: note = "가까운 길이 없어요"; return
	if not pay(60): return
	if c: c.gone = true
	for u in game.cars.list: if u != game.car and Vector2(u.x, u.z).distance_to(q[0]) < 5.5: u.gone = true
	game.cars.list = game.cars.list.filter(func(u): return not u.gone); var n := fresh(k, q); n.y = City.ground(n.x, n.z); game.hud.close_shop(); game.hud.toast("%s 가져왔어요" % game.hud.obj(Cars.TYPES[g.t].name))
func fresh(k: int, q: Array) -> Cars.Car:
	var g: Dictionary = garage[k]; var c: Cars.Car = game.cars.make(g.t, q[0].x, q[0].y, q[1], "park", g.col); c.own = k; last_car = k; c.mod = g; c.spec = spec_of(g); c.fix(); return c

# ---------- 보트 가게 ----------
static func marinas() -> Array: # 부두마다 하나. 배는 부두 끝 옆에 댄다
	var o := []
	for i in World.piers.size():
		var p: Dictionary = World.piers[i]; var n := Vector2(p.d.y, -p.d.x); if not p.has("shop"): continue
		o.append({id = "boat%d" % i, k = "boat", name = p.shop, at = p.a - p.d * 3.0, out = -p.d, berth = [p.a + p.d * (p.L + 5.0), atan2(n.x, n.y)]})
	return o
## 비행기 가게: 공항, 시골 비행장, 도심 헬기장(헬기만)
static func hangars() -> Array:
	var w: Array = World.sites.runway; var o := Vector2(float(w[0]), float(w[1])); var l := [{id = "air0", k = "air", name = "오픈시티 항공", at = o + Vector2(-50, 155), out = Vector2(0, 1), berth = [o + Vector2(-50, 170), PI / 2], sell = ["prop", "chop"]}]
	for p: Dictionary in Wings.pads(): l.append({id = "air1", k = "air", name = "하버 헬기장", at = p.at + Vector2(0, 11.5), out = Vector2(0, -1), berth = [p.at, p.yaw], sell = ["chop"]})
	for i in World.spots.size():
		if World.spots[i][0] != "경비행장": continue
		var L: Array = World.lay(i); var f := Vector2(sin(L[1]), cos(L[1])); var s := Vector2(f.y, -f.x); l.append({id = "air2", k = "air", name = "언덕 비행장", at = L[0] + f * 17.0 + s * 15.5, out = -s, berth = [L[0] + f * 17.0 + s * 6.0, float(L[1]) + PI / 2], sell = ["prop", "chop"]})
	return l
func _boat_items() -> Array:
	var o := []; var L: Array = cur.sell if cur.k == "air" else Rides.BOATS
	for k in garage.size(): if garage[k].t in L: o.append({n = Cars.TYPES[garage[k].t].name, tint = garage[k].col, d = "앞에 세워 놓기" if cur.k == "air" else "부두 끝에 대 놓기", p = -1, sel = show.get("g", -1) == k, f = _moor.bind(k)})
	if o.is_empty(): o.append({n = "아직 내 것이 없어요" if cur.k == "air" else "아직 내 배가 없어요", d = "옆의 사기에서 고르세요", p = -1, f = func(): pass})
	return o
func _moor(k: int) -> void:
	var c := out_car(k); if c: c.gone = true
	clear_curb(cur); fresh(k, curb(cur)); show = {g = k}; note = "앞에 세워 놨어요" if cur.k == "air" else "부두 끝에 대 놨어요"; preview()

# ---------- 저장 ----------
func pack() -> Dictionary: return {got = got.keys(), look = look, homes = homes.keys(), garage = garage, max_hp = max_hp, estate = game.estate.pack(), guns = game.fight.owned.keys(), ammo = game.fight.ammo, mag = game.fight.mag, armor = game.fight.armor, weapon = game.fight.weapon, last = last_car, rec = game.jobs.rec, pick = game.pick, rep = game.law.rep}
func unpack(d: Dictionary) -> void:
	for k in d.get("got", []): got[k] = true
	var l: Dictionary = d.get("look", {})
	for k in look: look[k] = clampi(int(l.get(k, 0)), 0, WEAR[k].size() - 1)
	for k in d.get("homes", []): homes[k] = true
	garage = []; game.estate.unpack(d.get("estate", {}))
	for g in d.get("garage", []):
		if not Cars.TYPES.has(g.get("t", "")): continue
		var b := blank(g.t, g.col); for k in b: if k not in ["t", "col"]: b[k] = clampi(int(g.get(k, 0)), 0, 7)
		garage.append(b)
	game.pick = bool(d.get("pick", false)); game.law.rep = float(d.get("rep", 0))
	last_car = clampi(int(d.get("last", -1)), -1, garage.size() - 1); game.jobs.rec = d.get("rec", {})
	max_hp = clampf(float(d.get("max_hp", 100)), 100, 200); var f: Fight = game.fight
	for w in d.get("guns", []): if Fight.WEAPONS.has(w): f.owned[w] = true
	for w in f.ammo: f.ammo[w] = int(d.get("ammo", {}).get(w, 0)); f.mag[w] = int(d.get("mag", {}).get(w, 0))
	f.armor = float(d.get("armor", 0)); f.weapon = d.get("weapon", "fist") if f.owned.has(d.get("weapon", "fist")) else "fist"; wear()
func wipe() -> void:
	game.estate.wipe(); got = {}; look = {top = 0, legs = 0, shoes = 0, hat = 0, eye = 0, hair = 0, cut = 0, beard = 0}; homes = {}; garage = []; max_hp = 100; last_car = -1; game.jobs.rec = {}; game.pick = false; game.law.rep = 0; game.law.known = {}
	for t in WEAR: got[t + "0"] = true
	var f: Fight = game.fight; f.owned = {fist = true}; f.weapon = "fist"; f.ammo = {pistol = 0, shotgun = 0, smg = 0, rifle = 0}; f.mag = {pistol = 0, shotgun = 0, smg = 0, rifle = 0}; f.armor = 0
	for c in game.cars.list: c.own = -1
	wear()
