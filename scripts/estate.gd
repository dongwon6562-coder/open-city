class_name Estate
extends Node
## 재산: 가게를 사서 장사하고, 집을 세놓는다. 수입은 게임 시간에 따라 금고에 쌓이고, 들르면 걷는다.

const PRICE := {food = 5000, mart = 7000, wear = 9000, bar = 11000, gun = 14000, boat = 26000, cars = 32000, gem = 48000}
const AREA := {tower = 1.6, mid = 1.3, old = 1.15, row = 1.0, beach = 1.2, fact = .85, sub = .9, town = .65, wild = .5}
const RATE := .12 ## 하루에 값의 얼마를 버나
const RENT := .045
const FULL := 3.0 ## 금고에 며칠 치까지 쌓이나
## 키우기: 이름, 하는 일, 가게 값의 얼마
const UP := {sign = ["새 간판", "손님이 늘어요. 수입 +30%", .22], staff = ["직원 더 뽑기", "일손이 늘어요. 수입 +30%", .28], guard = ["경비원", "강도가 거의 오지 않아요", .18], boss = ["지배인", "아침 7시마다 수입을 대신 보내 줘요", .35]}

var game; var mine := {} ## 가게 id -> {held 쌓인 돈, up {키운 것}, boost 재료가 넉넉한 때까지(clock)}
var let_ := {} ## 세놓은 집 id -> 쌓인 돈
var raid := {}; var haul := {}; var _at := -1.0; var _t := 0.0; var _raid_t := 420.0; var plan := ""; var _day := -1

static func sells(k: String) -> bool: return PRICE.has(k)
var trade: Trade ## 가게마다 직접 할 일
func setup(g) -> void: game = g; trade = Trade.new(); add_child(trade); trade.setup(g)
## 살 수 있는 가게인가 (떠돌이 상점이나 일자리는 아니다)
func has(id: String) -> bool: return not place(id).is_empty()
func place(id: String) -> Dictionary:
	for l in [game.rooms.list, game.shops.places]: for p in l: if p.id == id: return p if PRICE.has(p.k) or p.k == "home" else {}
	return {}
func price(p: Dictionary) -> int: return int(snappedf(PRICE[p.k] * AREA.get(World.district(p.at.x, p.at.y), 1.0), 100))
func daily(id: String) -> int:
	var m: Dictionary = mine[id]; return int(price(place(id)) * RATE * (1 + .3 * int(m.up.has("sign")) + .3 * int(m.up.has("staff"))) * (1.6 if m.boost > game.clock else 1.0) * game.crew.trade() * trade.mul(id) * game.ties.mood(place(id).at) * (.6 if m.get("mess", false) else 1.0))
func today() -> int: ## 아침 7시에 바뀌는 날
	var d := int((game.clock - game.hour + 24.0) / 24.0 + .01); return d - 1 if game.hour < 7 else d
func rent(id: String) -> int: return int(place(id).price * RENT)
func total() -> int:
	var n := 0.0; for id in mine: n += mine[id].held
	for id in let_: n += let_[id]
	return int(n)
func per_day() -> int:
	var n := 0; for id in mine: n += daily(id)
	for id in let_: n += rent(id)
	return n

## 금고에 쌓인 돈을 걷는다
func collect(id: String) -> int:
	var n := 0
	if mine.has(id): n = int(mine[id].held); mine[id].held = 0.0
	elif let_.has(id): n = int(let_[id]); let_[id] = 0.0
	if n <= 0: return 0
	game.cash += n; Sfx.play("coin"); game.hud.toast(("장사로 번 돈을 걷었어요  +$%s" if mine.has(id) else "월세를 받았어요  +$%s") % game.hud.won(n)); return n

# ---------- 가게 화면 ----------
func items(cur: Dictionary) -> Array:
	var p := place(cur.id); var v := price(p); var S: Shops = game.shops; var id: String = cur.id
	if not mine.has(id): return [{n = "%s 인수하기" % p.name, d = "하루에 $%s쯤 벌어요. 들를 때마다 걷어요" % S.game.hud.won(int(v * RATE)), p = v, f = _buy.bind(id)}]
	var m: Dictionary = mine[id]; var o := [{n = "하루 수입 $%s" % game.hud.won(daily(id)), d = "재료가 넉넉해서 장사가 잘돼요" if m.boost > game.clock else "금고에는 %d일 치까지 쌓여요" % int(FULL), p = -1, on = true, f = func(): pass}]
	for k in UP: o.append({n = UP[k][0], d = UP[k][1], p = -1 if m.up.has(k) else int(snappedf(v * UP[k][2], 50)), on = m.up.has(k), f = _grow.bind(id, k)})
	if m.boost <= game.clock: o.append({n = "재료 실어 오기", d = "차로 도매 창고에 다녀오면 이틀 동안 수입 +60%", p = -1, f = _supply.bind(id)})
	var fx: int = int(snappedf(v * .03, 50)); if m.get("mess", false): o.append({n = "깨진 유리창 고치기", d = "누가 앙심을 품고 깼어요. 고칠 때까지 수입 -40%", p = fx, f = _mend.bind(id, fx)})
	o += trade.items(id, p.k); var W: Crew = game.crew; o += W.deal_items() # 지킬 사람과 핀치 패
	for w in W.men:
		var q: Dictionary = W.men[w]; var here: bool = q.st == "post" and q.id == id; if q.st == "hurt": continue
		o.append({n = "%s 세우기" % (Crew.spec(w)[0] + Folk.josa(Crew.spec(w)[0], "을", "를")) if not here else "%s 지키는 중" % (Crew.spec(w)[0] + Folk.josa(Crew.spec(w)[0], "이", "가")), d = "한 번 더 누르면 다시 나를 따라와요" if here else "가게 앞을 지키고, 습격이 오면 함께 싸워요", p = -1, on = here, f = W.order.bind(w, "with" if here else "post", id)})
	o.append({n = "가게 팔기", d = "한 번 더 누르면 팔아요" if S.show.get("sell", "") == id else "인수한 값의 70%를 돌려받아요", p = -1, sel = S.show.get("sell", "") == id, f = _sell.bind(id)}); return o
func _buy(id: String) -> void:
	var p := place(id); if mine.has(id) or not game.shops.pay(price(p)): return
	mine[id] = {held = 0.0, up = {}, boost = 0.0}; game.folk.deed(place(id).at, "own", 10.0); game.shops.note = "이제 사장님이에요!"; Sfx.play("win", .8); game.law.shame(-3); game.save()
func _grow(id: String, k: String) -> void:
	if not mine[id].up.has(k) and game.shops.pay(int(snappedf(price(place(id)) * UP[k][2], 50))): mine[id].up[k] = true; game.shops.note = "%s: 준비됐어요" % UP[k][0]; Sfx.play("win", .6); game.save()
func _mend(id: String, n: int) -> void:
	if game.shops.pay(n): mine[id].erase("mess"); game.shops.note = "새 유리창을 끼웠어요"; Sfx.play("win", .5); game.save()
func _sell(id: String) -> void:
	if id in [raid.get("id", ""), haul.get("id", ""), trade.cur.get("id", ""), plan]: game.shops.note = "이 가게 일을 먼저 끝내야 팔 수 있어요"; return
	if game.shops.show.get("sell", "") != id: game.shops.show = {sell = id}; return
	collect(id); var n := int(price(place(id)) * .7); mine.erase(id); game.cash += n; game.shops.show = {}; game.shops.note = "가게를 넘겼어요  +$%s" % game.hud.won(n); Sfx.play("coin"); game.save()
func let_item(id: String) -> Dictionary:
	if let_.has(id): return {n = "세입자 내보내기", d = "하루 월세 $%s. 다시 내가 살 수 있어요" % game.hud.won(rent(id)), p = -1, f = func(): collect(id); let_.erase(id); game.shops.note = "이제 다시 내가 살아요"; game.save()}
	return {n = "세놓기", d = "하루 $%s. 세놓은 집에서는 잘 수 없어요" % game.hud.won(rent(id)), p = -1, f = func(): let_[id] = 0.0; game.shops.note = "세입자가 들어왔어요"; game.save()}

# ---------- 시간 ----------
func nap() -> void: _at = game.clock; _day = today(); game.crew._day = _day ## 깨자마자 또 잔 시간은 장사도 일당도 세지 않는다 (잠만 자서 돈이 쌓이지 않게)
func tick(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = 1.0; if _at < 0 or _at > game.clock: _at = game.clock
	var k: float = (game.clock - _at) / 24.0; _at = game.clock
	for id in mine: var d := daily(id); mine[id].held = minf(d * FULL, mine[id].held + d * k)
	for id in let_: let_[id] = minf(rent(id) * 7.0, let_[id] + rent(id) * k)
	var day := today()
	if _day < 0: _day = day
	if day != _day: # 아침마다 지배인이 보내 준다
		_day = day; var n := 0; for id in mine: if mine[id].up.has("boss"): n += int(mine[id].held); mine[id].held = 0.0
		if n > 0: game.cash += n; Sfx.play("coin", .6); game.hud.toast("지배인들이 수입을 보냈어요  +$%s" % game.hud.won(n)); game.save()
	_raids()

# ---------- 강도 막기 ----------
func _free() -> bool: return game.state == "play" and game.active < 0 and game.job.is_empty() and not game.jobs.on() and game.stars == 0 and not game.me.inside and game.outdoors.st == "" and game.target == null
func _raids() -> void:
	if raid.size(): return
	_raid_t -= 1.0; if _raid_t > 0 or not _free(): return
	if plan != "": var q := plan; plan = ""; if mine.has(q): start_raid(q, true); return
	var war: bool = game.crew.deal in ["ask", "war"]; if game.crew.deal in ["pay", "done"] and randf() < .7: _raid_t = 300.0; return # 돈을 냈거나 몰아냈으면 가끔 좀도둑만 온다
	_raid_t = 60.0; var me := Vector2(game.px, game.pz); var l := []
	for id in mine:
		var p := place(id); if mine[id].held > 200 and p.at.distance_to(me) > 90 and p.at.distance_to(me) < 1500 and (not mine[id].up.has("guard") or war and randf() < .4 or randf() < .1): l.append(id)
	if l.size(): start_raid(l.pick_random(), game.crew.deal == "war")
func start_raid(id: String, gang := false) -> void:
	var p := place(id); var d: float = p.at.distance_to(Vector2(game.px, game.pz)); raid = {id = id, foes = [], left = 45 + d / 7.0, gang = gang}; _raid_t = randf_range(500, 900) * (1 + .3 * game.crew.lairs.size() if gang else 1.0)
	game.job = {own = true}; game.target = p.at + p.get("street", p.out) * 3.0; game.gps_t = 0; game.timer = raid.left; game.hud.objective = "%s에 %s. 가서 막으세요" % [p.name, "핀치 패가 쳐들어왔어요" if gang else "강도가 들었어요"]; Sfx.play("star", .8)
func _raid_step() -> void:
	var p := place(raid.id); var me := Vector2(game.px, game.pz); var at: Vector2 = p.at + p.get("street", p.out) * 3.0; var d := at.distance_to(me)
	if raid.foes.is_empty():
		if game.timer < 1.0: _raid_end(randf() < game.crew.power(raid.id), true); return
		if d < 55: raid.foes = game.fight.spawn(at, 2 + int(PRICE[p.k] > 10000) + randi() % 2 + (2 if raid.gang else 0), {w = ["pistol", "bat", "fist"] if raid.gang else ["fist", "bat", "pistol"] if PRICE[p.k] > 10000 else ["fist", "bat"], hp = 45.0, skill = .95, r = 3.5}); game.timer = -1; game.target = null
		return
	var n: int = raid.foes.filter(func(f): return not f.ko and not f.gone).size(); game.hud.objective = "강도를 쓰러뜨리세요  ·  %d명 남음" % n
	if n == 0: _raid_end(true)
	elif d > 130: _raid_end(false)
func _raid_end(won: bool, away := false) -> void:
	var m: Dictionary = mine[raid.id]; var p := place(raid.id); _clear()
	if won and away: game.hud.toast("%s 지키던 부하가 습격을 막아 냈어요" % (p.name + Folk.josa(p.name, "을", "를"))); for k in game.crew.guards(raid.id): game.crew.men[k].xp += 2
	elif won: var n := int(m.held * .25) + (400 if raid.gang else 150); game.cash += n; game.law.shame(-4); game.hud.passed("%s를 지켰어요" % p.name if Folk.josa(p.name, "을", "를") == "를" else p.name + "을 지켰어요", n); game.hud._title = "강도를 막았어요"; Sfx.play("win"); game.folk.deed(p.at, "guard", 16.0)
	else: var n := int(m.held * .6); m.held -= n; game.hud.toast("%s $%s 가져갔어요. 부하를 세워 두면 막을 수 있어요" % ["핀치 패가" if raid.gang else "강도가", game.hud.won(n)]); Sfx.play("fail", .6)
	for f in raid.foes: if not f.ko: f.gone = true
	raid = {}; game.save()
func _clear() -> void: game.job = {}; game.target = null; game.timer = -1; game.hud.objective = ""; game.gps = PackedVector2Array()

# ---------- 재료 실어 오기 ----------
func _supply(id: String) -> void:
	game.hud.close_shop(); if game.rooms.cur: game.rooms.leave()
	if not _free(): game.hud.toast("지금 하는 일을 먼저 끝내세요"); return
	var p := place(id); var best := Vector2.INF
	for _q in 400: # 도매 창고: 공장 지대의 건물 앞. 시골에서는 큰길가 아무 데나
		var l: Array = World.lots.pick_random(); var v := Vector2(l[0], l[1]); var d: float = v.distance_to(p.at)
		if d > 350 and d < 1400 and (l[5] == "fact" or World.out(v.x, v.y)) and World.region(v.x, v.y) == World.region(p.at.x, p.at.y): best = Town.curb(v)[0]; break
	if best == Vector2.INF: var g := World.spot(p.at.x, p.at.y, 350, 900); best = g.p if g else Vector2.INF
	if best == Vector2.INF: game.hud.toast("오늘은 도매 창고가 쉬어요"); return
	haul = {id = id, got = false, hp = 0.0, car = null}; game.job = {own = true}; game.target = best; game.gps_t = 0; game.hud.objective = "차를 타고 도매 창고로 가세요"; Sfx.play("go", .8)
func _haul_step() -> void:
	var c: Cars.Car = game.car; if game.stars > 0: haul = {}; _clear(); game.hud.toast("경찰에 쫓겨서 재료를 못 실었어요"); return
	if haul.got and (haul.car.dead or haul.car.gone): haul = {}; _clear(); game.hud.toast("재료를 실은 차를 잃었어요"); return
	if not c or c != haul.car and haul.got: game.hud.objective = "재료를 실은 차로 돌아가세요" if haul.got else "차를 타고 도매 창고로 가세요"; return
	var near: bool = Vector2(game.px, game.pz).distance_to(game.target) < 9 and absf(c.speed()) < 3
	if not haul.got:
		if near: haul.got = true; haul.car = c; haul.hp = c.hp; c.mission = true; Sfx.play("door_in", .8); game.target = Town.curb(place(haul.id).at)[0]; game.gps_t = 0; game.hud.objective = "재료를 가게까지 나르세요"; game.hud.toast("재료를 실었어요. 부딪히지 않게 조심하세요")
	elif near:
		var k: float = clampf(1 - (haul.hp - c.hp) / 60.0, .3, 1.0); mine[haul.id].boost = game.clock + 48.0 * k; c.mission = false; game.hud.passed("재료 도착", 0); game.hud._title = "장사 준비 끝"; game.hud._sub = "%d시간 동안 수입 +60%%" % int(48 * k); Sfx.play("win", .8); haul = {}; _clear(); game.save()

## 가게 일이 진행 중일 때 매 프레임
func step() -> void:
	if raid.size(): _raid_step()
	elif haul.size(): _haul_step()
	elif trade.step() or game.crew.step() or game.turf.step() or game.heist.step(): pass
	else: game.job = {}
func drop() -> void: ## 쓰러지거나 그만둘 때
	if haul.size() and haul.car: haul.car.mission = false
	haul = {}; trade.drop(); game.crew.drop(); game.turf.drop(); game.heist.drop(); if raid.size(): _raid_end(false)
	if game.job.has("own"): _clear()

# ---------- 저장 ----------
func pack() -> Dictionary:
	var o := {}; for id in mine: o[id] = {mess = mine[id].get("mess", false), held = int(mine[id].held), up = mine[id].up.keys(), boost = mine[id].boost}
	return {mine = o, let_ = let_, crew = game.crew.pack(), trade = trade.pack(), ties = game.ties.pack(), heist = game.heist.pack()}
func unpack(d: Dictionary) -> void:
	mine = {}; let_ = {}; _at = -1.0; _day = -1; var o: Dictionary = d.get("mine", {})
	for id in o: # 지도가 바뀌어 사라진 가게는 건너뛴다
		if place(id).is_empty() or not PRICE.has(place(id).k): continue
		var u := {}; for k in o[id].get("up", []): if UP.has(k): u[k] = true
		mine[id] = {mess = bool(o[id].get("mess", false)), held = maxf(0, float(o[id].get("held", 0))), up = u, boost = minf(game.clock + 48.0, float(o[id].get("boost", 0)))}
	var r: Dictionary = d.get("let_", {}); for id in r: if place(id).get("k", "") == "home": let_[id] = float(r[id])
	game.crew.unpack(d.get("crew", {})); trade.unpack(d.get("trade", {})); game.ties.unpack(d.get("ties", {})); game.heist.unpack(d.get("heist", {}))
func wipe() -> void: drop(); game.crew.wipe(); trade.unpack({}); game.ties.unpack({}); game.heist.unpack({}); plan = ""; mine = {}; let_ = {}; raid = {}; haul = {}
