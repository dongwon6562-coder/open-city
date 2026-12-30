class_name Trade
extends Node
## 가게마다 직접 해 볼 일: 술집은 밤 가게 보기, 자동차 가게는 주문받은 차 구하기, 음식점과 편의점은 급한 배달. 잘할수록 단골이 는다.

const KIND := {bar = "bar", cars = "cars", food = "food", mart = "food"}
const WANT := {hatch = 900, sedan = 1100, sport = 2200, suv = 1500, van = 1200, taxi = 1000, pickup = 1400, truck = 1700, scooter = 500, moto = 1500}
const TOP := 5 ## 단골 등급의 끝. 한 등급에 수입 +8%

var game; var fame := {}; var last := {} ## 가게 id -> 단골 등급, 마지막으로 해낸 날
var cur := {} ## 하는 일 {k, id, …}

func setup(g) -> void: game = g
func on() -> bool: return cur.size() > 0
func mul(id: String) -> float: return 1 + .08 * fame.get(id, 0)
func want(id: String) -> String: ## 오늘 주문받은 차
	var l := WANT.keys().filter(func(k): return Cars.TYPES.has(k)); return l[(absi(id.hash()) + game.estate.today() * 3) % l.size()]
func items(id: String, k: String) -> Array:
	if not KIND.has(k): return []
	if last.get(id, -99) == game.estate.today(): return [{n = "단골 %d/%d" % [fame.get(id, 0), TOP], d = "오늘 할 일은 끝났어요. 내일 아침 7시에 또 생겨요", p = -1, on = true, f = func(): pass}]
	var t := "단골 %d/%d" % [fame.get(id, 0), TOP]
	match KIND[k]:
		"bar": return [{n = "오늘 밤 가게 보기", d = "취객을 세 번 막아요 · " + t if _late() else "저녁 7시부터 할 수 있어요 · " + t, p = -1, f = start.bind(id, "bar")}]
		"cars": return [{n = "주문: %s" % Cars.TYPES[want(id)].name, d = "이 차를 구해 오면 $%s · %s" % [game.hud.won(WANT[want(id)]), t], p = -1, f = start.bind(id, "cars")}]
		"food": return [{n = "급한 배달 세 곳", d = "빠를수록 많이 받아요 · " + t, p = -1, f = start.bind(id, "food")}]
	return []
func _late() -> bool: return game.hour >= 19 or game.hour < 4
func start(id: String, k: String) -> void:
	if k == "bar" and not _late(): game.shops.note = "저녁 7시가 지나면 시작할 수 있어요"; return
	game.hud.close_shop(); if game.rooms.cur: game.rooms.leave()
	if not game.estate._free(): game.hud.toast("지금 하는 일을 먼저 끝내세요"); return
	game.job = {own = true}; Sfx.play("go", .8); cur = {k = k, id = id, n = 0, foes = [], t = 5.0, got = 0}
	match k:
		"cars": cur.type = want(id); game.hud.toast("거리에서 %s 찾으세요. 많이 망가지면 값이 깎여요" % game.hud.obj(Cars.TYPES[cur.type].name))
		"food": _next()
		"bar": game.hud.objective = "가게 앞을 지키세요"

func _next() -> void: ## 다음 배달 집
	var p: Dictionary = game.estate.place(cur.id); var g := {}; for r in [[250, 650], [150, 1100]]: if g.is_empty(): g = World.spot(game.px, game.pz, r[0], r[1])
	var v: Vector2 = Town.walk(g.p) if g else p.at + p.get("street", p.out) * 3.0; game.target = v; game.gps_t = 0; var d := v.distance_to(Vector2(game.px, game.pz)); cur.full = 22.0 + d / 7.5; game.timer = cur.full; game.hud.objective = "%d번째 배달 · %s" % [cur.n + 1, City.place_name(v.x, v.y)]

## 하는 일이 있으면 매 프레임. 진행 중이면 참
func step() -> bool:
	if cur.is_empty(): return false
	if game.stars > 0 and cur.k == "food": _lose("경찰에 쫓겨서 배달을 못 했어요"); return true
	match cur.k:
		"cars": _cars()
		"food": _food()
		"bar": _bar()
	return true
func _cars() -> void:
	var c: Cars.Car = game.car; var nm: String = Cars.TYPES[cur.type].name; var home: Vector2 = Town.curb(game.estate.place(cur.id).at)[0]
	if c == null or c.type != cur.type: game.target = null; game.hud.objective = "%s 구하세요" % game.hud.obj(nm); return
	if c.own >= 0: game.target = null; game.hud.objective = "내 차는 팔 수 없어요. 다른 %s 구하세요" % game.hud.obj(nm); return
	if game.stars > 0: game.target = null; game.hud.objective = "경찰부터 따돌리세요"; return
	if game.target == null: game.target = home; game.gps_t = 0
	game.hud.objective = "차를 가게로 몰고 가세요"
	if Vector2(game.px, game.pz).distance_to(home) < 9 and absf(c.speed()) < 3 and game.enter_t <= 0:
		var k := clampf(c.hp / c.spec.hp, .35, 1.0); game.toggle_car(); c.gone = true; _win(int(WANT[cur.type] * k), "%s 넘겼어요" % game.hud.obj(nm))
func _food() -> void:
	if game.timer < .1: _lose("배달이 늦어서 손님이 취소했어요"); return
	if game.target and Vector2(game.px, game.pz).distance_to(game.target) < (8.0 if game.car else 3.5) and (not game.car or absf(game.car.speed()) < 4):
		cur.got += 90 + int(160 * clampf(game.timer / cur.full, 0, 1)); cur.n += 1; Sfx.play("coin")
		if cur.n >= 3: _win(cur.got, "세 집 모두 배달했어요")
		else: game.hud.toast("배달 완료. 지금까지 $%s" % game.hud.won(cur.got)); _next()
func _bar() -> void:
	var at: Vector2 = game.crew.door(cur.id); var d := at.distance_to(Vector2(game.px, game.pz)); cur.foes = cur.foes.filter(func(f): return not f.ko and not f.gone)
	if d > 60: _lose("가게를 비워서 취객들이 난장판을 만들었어요"); return
	if cur.foes.size(): game.hud.objective = "취객을 말리세요  ·  %d명 남음" % cur.foes.size(); return
	if cur.n >= 3: _win(500 + 120 * int(fame.get(cur.id, 0)), "조용한 밤이었어요"); return
	cur.t -= game.get_physics_process_delta_time(); game.hud.objective = "가게 앞을 지키세요  ·  %d/3" % cur.n
	if cur.t > 0: return
	cur.n += 1; cur.t = 6.0; var s: Vector2 = game.estate.place(cur.id).get("street", game.estate.place(cur.id).out)
	cur.foes = game.fight.spawn(at + s * 3.0 + Vector2(-s.y, s.x) * randf_range(-6, 6), 1 + cur.n + int(fame.get(cur.id, 0)) / 2, {w = ["fist", "fist", "bat"] if fame.get(cur.id, 0) > 1 else ["fist"], hp = 34.0, skill = .75, r = 2.5})
	for f in cur.foes: f.top = Color(People.TOPS.pick_random()); f.jacket = false; f.legs = Color(People.LEGS.pick_random())
	game.law.say(cur.foes[0], ["한 잔만 더 달라니까!", "왜 문을 안 열어 줘?", "내가 누군지 알아?"][cur.n - 1])
func _win(n: int, s: String) -> void:
	var id: String = cur.id; var up: bool = fame.get(id, 0) < TOP; fame[id] = mini(TOP, fame.get(id, 0) + 1); last[id] = game.estate.today(); cur = {}; game.estate._clear(); game.cash += n
	game.hud.passed(s, n); game.hud._title = "단골이 늘었어요" if up else "오늘 일 끝"; Sfx.play("win", .8); game.save()
func _lose(s: String) -> void: drop(); game.estate._clear(); game.hud.toast(s); Sfx.play("fail", .5)
func drop() -> void:
	for f in cur.get("foes", []): if not f.ko: f.gone = true
	cur = {}

func pack() -> Dictionary: return {fame = fame, last = last}
func unpack(d: Dictionary) -> void:
	fame = {}; last = {}; var a: Dictionary = d.get("fame", {}); var b: Dictionary = d.get("last", {})
	for k in a: fame[k] = clampi(int(a[k]), 0, TOP)
	for k in b: last[k] = int(b[k])
