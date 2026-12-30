class_name Ties
extends Node
## 인연: 나를 기억하는 주민이 하는 일. 친한 사람은 숨겨 주고, 귀띔하고, 부하가 되겠다고 한다. 원한을 품은 사람은 내 가게를 망가뜨리고, 찾아가 사과할 수 있다.

const CLOSE := 4.0 ## 이만큼 친하면 숨겨 주고 귀띔한다
const LOYAL := 7.0 ## 이만큼 친하면 부하가 되겠다고 한다
const MOOD := [.7, .85, 1.0, 1.15, 1.3] ## 동네 평판마다 내 가게 손님
const WHY := {help = "일으켜 준 일을 고마워해요", bag = "가방을 찾아 준 일을 고마워해요", ball = "농구를 함께 했어요", treat = "사 준 술을 기억해요", fightoff = "함께 싸운 사이예요", sorry = "사과를 받아 줬어요", gift = "선물을 주고받은 사이예요", buy = "단골이에요", hid = "경찰에게서 숨겨 줬어요", tip = "귀띔을 해 줬어요", crew = "내 밑에서 일했어요", hit = "내가 때린 일을 잊지 않아요", run = "내가 차로 친 일을 잊지 않아요", rob = "내가 돈을 뺏은 일을 잊지 않아요", kin = "내가 식구를 다치게 했어요"}

var game; var nook := {} ## 쫓길 때 가까운 친구 집 {id, at}
var foe := {} ## 문 앞에 와 있는 원한 있는 집 {id, at}
var offer := {} ## 부하가 되겠다는 사람 {p, id, left}
var lead := {} ## 귀띔으로 알게 된 차 {type, at, c}
var stash := {} ## 숨겨 둔 돈 {at, n}
var _t := 0.0; var _ring: Node3D; var _told := -1

func setup(g) -> void: game = g; _ring = g.make_marker(Color("#8fe3a0")); _ring.visible = false
func _once(k: String, h: float) -> bool: return game.clock - game.folk._talked.get(k, -999.0) > h
func _mark(k: String) -> void: game.folk._talked[k] = game.clock
func first(id: int) -> String: return game.folk.souls[id].name.get_slice(" ", 0)
func mood(at: Vector2) -> float: return MOOD[game.folk.rank(World.district_name(at.x, at.y))]
func why(id: int) -> String: return WHY.get(game.folk.mem.get(id, {}).get("y", ""), "")

func tick(dt: float) -> void:
	if offer.size(): offer.left -= dt; if offer.left <= 0 or offer.p.gone or offer.p.kind != "ped": offer = {}
	_t -= dt; if _t > 0: return
	_t = .5; var me := Vector2(game.px, game.pz); _doors(me); _lead(me)
	if stash.size() and me.distance_to(stash.at) < 1.8 and not game.car: game.cash += stash.n; game.hud.toast("숨겨 둔 돈을 찾았어요  +$%s" % game.hud.won(stash.n)); Sfx.play("coin"); stash = {}; game.save()
	var v: Vector2 = nook.at if nook.size() else stash.at if stash.size() else Vector2.INF
	_ring.visible = v != Vector2.INF and v.distance_to(me) < 160 and not game.me.inside; if _ring.visible: _ring.position = Vector3(v.x, City.ground(v.x, v.y) + .05, v.y)

## 쫓기면 가장 가까운 친구 집을, 아니면 문 앞에 와 있는 원한 있는 집을 찾는다
func _doors(me: Vector2) -> void:
	var F: Folk = game.folk; foe = {}
	if game.state != "play" or game.me.inside: nook = {}; return
	if game.stars == 0: nook = {}; _told = -1
	var bd := 320.0; var best := {}
	for id in F.mem:
		var m: Dictionary = F.mem[id]
		if game.stars > 0 and m.l >= CLOSE and _once("h%d" % id, 12.0) and not F.away.has(id) or game.stars == 0 and m.l <= -3 and m.y in ["hit", "run", "rob", "kin"]:
			var h := F.at(F.souls[id].home); if h.distance_to(me) > bd + 30: continue
			var v := F._door_of(F.souls[id]); var d := v.distance_to(me)
			if game.stars > 0 and d < bd: bd = d; best = {id = id, at = v}
			elif game.stars == 0 and d < 3.0: foe = {id = id, at = v}
	if game.stars > 0:
		nook = best; if nook.size() and _told != nook.id: _told = nook.id; game.hud.toast("%s의 집이 가까워요. 지도의 '숨' 표시로 가면 숨겨 줘요" % first(nook.id))

# ---------- 버튼 ----------
func price(id: int) -> int: return 100 + int(absf(game.folk.mem[id].l) * 40)
func label() -> String:
	if game.car or game.state != "play" or game.me.inside: return ""
	var me := Vector2(game.px, game.pz)
	if nook.size() and me.distance_to(nook.at) < 3.0: return "숨겨 달라고 하기"
	if game.stars > 0 or game.fight.in_fight(): return ""
	if offer.size() and me.distance_to(Vector2(offer.p.x, offer.p.z)) < 3.5: return "부하로 받기"
	if foe.size() and game.folk.mem.has(foe.id): return "사과하기 $%d" % price(foe.id)
	return ""
func use() -> void:
	var l := label()
	if l.begins_with("숨"): _hide()
	elif l.begins_with("부하"): _join()
	elif l.begins_with("사과"): _sorry()
func _hide() -> void:
	if game.seen: game.hud.toast("경찰이 보고 있어요. 먼저 눈에서 벗어나세요"); Sfx.play("fail", .5); return
	var id: int = nook.id; var m: Dictionary = game.folk.mem[id]; _mark("h%d" % id); m.l = maxf(1.0, m.l - 1.0); m.y = "hid"; m.a = true; nook = {}
	game.clear_stars(); game.chase.clear(); game.pursuit.clear(); game.law.known.clear()
	for c in game.cars.list: if c.mode == "police": c.gone = true
	for p in game.people.list: if p.kind == "cop": p.gone = true
	game.hour = fposmod(game.hour + 1.0, 24.0); game.clock += 1.0; game._set_env(); game.health = maxf(game.health, game.shops.max_hp * .7); game.hud.fade = 2.6; Sfx.play("shopdoor", .6)
	game.hud.toast("%s 숨겨 줬어요. 한 시간 뒤, 경찰은 돌아갔어요" % (first(id) + Folk.josa(first(id), "이", "가"))); game.save()
func _sorry() -> void:
	var id: int = foe.id; var n := price(id); if game.cash < n: game.hud.toast("돈이 $%s 모자라요" % game.hud.won(n - game.cash)); Sfx.play("fail", .5); return
	game.cash -= n; var F: Folk = game.folk; var h: int = F.souls[id].home
	for q in F.mem: if F.souls[q].home == h and F.mem[q].l < 0: F.mem[q].l = 1.0; F.mem[q].y = "sorry"; F.mem[q].a = true
	F.deed(foe.at, "sorry", 5.0); foe = {}; Sfx.play("coin"); game.law.shame(-3); game.hud.toast("%s 사과를 받아 줬어요. 이 집은 이제 앙갚음하지 않아요" % (first(id) + Folk.josa(first(id), "이", "가"))); game.save()

# ---------- 부하가 되겠다는 주민 ----------
func _fit(id: int) -> bool:
	var s: Folk.Soul = game.folk.souls[id]; return game.folk.mem[id].l >= LOYAL and s.nerve > .3 and not s.old and not game.folk._clerks.has(id) and game.crew.men.size() < Crew.MAX and not game.crew.men.has("r%d" % id)
func _join() -> void:
	var id: int = offer.id; var p: People.Person = offer.p; offer = {}; if not _fit(id): return
	var v := Vector2(p.x, p.z); p.gone = true; game.crew.enlist(id, v, p.yaw); game.folk.mem[id].y = "crew"; Sfx.play("win", .7)

# ---------- 귀띔 ----------
## 친한 사람에게 말을 걸면 할 말이 있다. 없으면 빈 글
func word(p: People.Person) -> String:
	if p.id < 0 or not game.folk.mem.has(p.id) or not game.folk.mem[p.id].a: return ""
	var l: float = game.folk.mem[p.id].l; var id := p.id; p.seen = maxf(p.seen, 40.0) # 저절로 하는 인사가 이 말을 덮지 않게
	if _fit(id) and _once("j%d" % id, 6.0): _mark("j%d" % id); offer = {p = p, id = id, left = 14.0}; p.stop = 14.0; return "저도 당신이랑 일하고 싶어요. 일당만 챙겨 주면 돼요."
	if l < CLOSE or not _once("t%d" % id, 8.0): return ""
	var s := tip(); if s != "": _mark("t%d" % id); game.hud.toast("지도에 표시했어요")
	return s
func tip() -> String:
	var me := Vector2(game.px, game.pz); var E: Estate = game.estate; var o := []
	if game.crew.deal == "war" and E.mine.size() and E.raid.is_empty() and E.plan == "": o += ["raid", "raid"]
	for id in E.mine: if E.trade.KIND.get(E.place(id).k, "") == "cars" and E.trade.last.get(id, -99) != E.today() and lead.is_empty(): o += ["car:" + id]
	if stash.is_empty(): o.append("stash")
	var b = null; var bd := 900.0; for q in City.pickups: var d := Vector2(q.x - me.x, q.z - me.y).length(); if not q.got and d < bd: bd = d; b = q
	if b != null: o.append("buoy")
	if o.is_empty(): return ""
	var k: String = o.pick_random(); var at := me; var t := ""
	if k == "raid": E.plan = E.mine.keys().pick_random(); E._raid_t = 100.0; at = E.place(E.plan).at; t = "핀치 패가 곧 %s 친대요. 먼저 가서 기다려요." % game.hud.obj(E.place(E.plan).name)
	elif k.begins_with("car:"):
		var g := World.spot(me.x, me.y, 200, 600); if g.is_empty(): return ""
		var c: Array = Town.curb(g.p); var ty: String = E.trade.want(k.substr(4)); lead = {type = ty, at = c[0], yaw = c[1], c = null}; at = c[0]; t = "찾는다던 %s 말이에요, %s에 서 있던데요." % [Cars.TYPES[ty].name, City.place_name(at.x, at.y)]
	elif k == "stash":
		var g := World.spot(me.x, me.y, 180, 520); if g.is_empty(): return ""
		at = Town.walk(g.p); stash = {at = at, n = randi_range(6, 16) * 50}; t = "누가 %s에 돈 봉투를 숨기는 걸 봤어요." % City.place_name(at.x, at.y)
	else: at = Vector2(b.x, b.z); t = "빛나는 부표를 봤어요. 지도에 찍어 줄게요."
	game.way_pt = at; game.gps_t = 0; return t
func _lead(me: Vector2) -> void: ## 가까이 가면 귀띔한 차가 서 있다
	if lead.is_empty(): return
	if lead.c == null and lead.at.distance_to(me) < 110: lead.c = game.cars.make(lead.type, lead.at.x, lead.at.y, lead.yaw, "park")
	elif lead.c != null and (lead.c == game.car or lead.c.gone or lead.c.dead): lead = {}

# ---------- 원한 ----------
## 원한을 품은 사람이 내 가게 유리창을 깬다. 지키는 부하가 있으면 막는다
func spite(id: int) -> bool:
	var E: Estate = game.estate; var l := E.mine.keys().filter(func(k): return not E.mine[k].get("mess", false)); if l.is_empty(): return false
	var home: Vector2 = game.folk.at(game.folk.souls[id].home); l.sort_custom(func(a, b): return E.place(a).at.distance_to(home) < E.place(b).at.distance_to(home)); var k: String = l[0]; var nm: String = E.place(k).name; var m: Dictionary = game.folk.mem[id]; m.t = game.clock
	if game.crew.guards(k).size(): game.hud.toast("%s 유리창을 깨려던 %s 부하가 쫓아냈어요" % [nm, game.hud.obj(first(id))]); m.l += 1.0; return true
	E.mine[k].mess = true; m.l += 1.5; Sfx.play("star", .5); game.hud.toast("%s 앙심을 품고 %s 유리창을 깼어요. 고칠 때까지 손님이 줄어요" % [first(id) + Folk.josa(first(id), "이", "가"), nm]); game.save(); return true

func pack() -> Dictionary: return {stash = [stash.at.x, stash.at.y, stash.n] if stash.size() else []}
func unpack(d: Dictionary) -> void:
	nook = {}; foe = {}; offer = {}; lead = {}; stash = {}; _told = -1
	var s: Array = d.get("stash", []); if s.size() == 3: stash = {at = Vector2(s[0], s[1]), n = int(s[2])}
