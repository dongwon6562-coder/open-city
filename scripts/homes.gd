class_name Homes
extends Node3D
## 보통 건물에 들어가기: 거리의 집, 아파트, 사무실 문을 두드리거나 따고, 안을 뒤지고, 경찰을 피해 숨는다. 안에는 그 집에 사는 주민이 있다.
## 방은 rooms.gd가 짓고(flats.gd의 모양), 여기서는 문과 사람과 경찰을 맡는다. 나오면 방을 지운다

const REST := 72.0 ## 털린 집에 다시 값나가는 물건이 생기기까지 (게임 시간)
const NAMES := {hall = "아파트", flat = "집", house = "집", office = "사무실"}
const WHO := ["누구세요? 모르는 분은 안 열어 드려요.", "안 사요! 가 주세요.", "택배면 문 앞에 두고 가세요.", "여보, 누가 왔어? …아무도 아니에요."]
const NIGHT := ["지금이 몇 시인데 문을 두드려요!", "이 밤중에 누구야? 경찰 부르기 전에 가요!"]
const HATE := ["당신이군요. 당장 가요!", "무슨 낯으로 여길 와요? 가요!"]
const PAL := ["어, 왔어요? 들어와요!", "반가워요! 문 열려 있어요."]
const OUT := ["내 집에서 나가!", "당신 누구야! 어떻게 들어왔어?"]
const CALL := ["지금 경찰에 전화할 거예요!", "여기 도둑이 들었어요! 빨리 와 주세요!"]
const BEG := ["제발 해치지 마요! 돈은 옷장 안에 있어요!", "다, 다 가져가요! 옷장 안에 돈이 있어요!"]
const SAME := ["어머, 왔니? 문 열어 놓길 잘했네. 앉아라, 차 줄게.", "우리 강아지 왔구나! 배고프지? 냉장고 열어 봐라."] ## 눈이 어두운 어르신이 손주로 안다
const SHRUG := ["가져갈 것도 없을걸. 조용히 보고 나가.", "도둑이야? 운도 없네. 나도 못 찾는 걸 찾겠다고?"]
const KID := ["우리 아이 물건엔 손대지 마! 당장 나가!", "아이가 할머니 댁에 가 있어서 다행이지. 나가!"]
const HUNT := ["한 발짝만 더 와 봐. 총 들었어!", "남의 집을 잘못 골랐군!"]
const WORK := ["저기요, 그거 제 자리인데요?", "잠깐, 직원 맞아요? 보안 부를게요!"]

var game; var open := {} ## 문 -> 언제까지 열려 있나(game.clock)
var robbed := {} ## 집 -> {t 언제, g 뒤진 곳들}
var knock := {} ## 방금 두드린 문 {id, t, d}
var pick := {} ## 따는 중인 문 {d, t}
var hid := -1; var saw := false ## 숨은 곳의 번호, 숨는 것을 경찰이나 미움 사는 집주인이 보았나
var folks := [] ## 안에 있는 사람 [{p, st, t, k}]. st: ok 편히 있음, sleep, guest 나를 반김, call 신고하려 함, cow 겁에 질림, foe 덤빔, walk 나가는 이웃
var hunt := INF; var left := 0; var swept := false; var looked := false ## 경찰이 들어오기까지, 더 들어올 경찰, 다 뒤졌나
var noise := 0.0; var act := ""; var act_p := 0.0; var took := 0; var broke := false; var stash := false
var _used := {}; var _made := {}; var _near := {}; var _nt := 0; var _by := {}; var _adj := []; var _li := 0; var _dummy: Node3D; var _gun := 0.0; var _push := 0.0; var _guard := -1.0; var bell := INF; var _beep := 0.0; var _vault := 0.0

func setup(g) -> void:
	game = g; _dummy = Node3D.new(); add_child(_dummy)
	for p in game.rooms.doors: if p.has("lot"): _used[p.lot] = true
	for s in game.folk.souls:
		for j in ([s.home, s.work] if s.work >= 0 and s.work < Folk.SPOT else [s.home]):
			if not _by.has(j): _by[j] = PackedInt32Array()
			_by[j].append(s.id)
func pack() -> Dictionary: return robbed
func unpack(d: Dictionary) -> void:
	robbed = {}; open = {}; _made = {}; for k in d: robbed[str(k)] = {t = float(d[k].get("t", 0)), g = d[k].get("g", []).map(func(v): return int(v))}

# ---------- 거리의 문 ----------
func kind(j: int) -> String:
	if _used.has(j) or Metro.lots.has(j): return ""
	match World.lots[j][5]:
		"row", "sub": return "house"
		"old": return "hall"
		"mid", "tower": return "office" if hash(j * 7 + 3) % 5 < 3 else "hall"
	return ""
## 문 앞 자리. 도시의 돌계단 주택은 문이 오른쪽으로 치우쳐 있고 계단 밑에 선다
func foot(j: int) -> Vector2:
	var l: Array = World.lots[j]; var f := Vector2(sin(l[2]), cos(l[2]))
	if l[5] == "row" and j < World.nlots: return Vector2(l[0], l[1]) + f * (l[4] / 2 + 2.85) + Vector2(f.y, -f.x) * l[3] * .27
	return game.folk.at(j) + f * .15
func lot(j: int) -> Dictionary:
	if _made.has(j): return _made[j]
	var k := kind(j); if k == "": return {}
	var l: Array = World.lots[j]; var f := Vector2(sin(l[2]), cos(l[2])); var o := Vector2(0, signf(f.y)) if absf(f.y) > absf(f.x) else Vector2(signf(f.x), 0); var r := absi(hash(j * 13 + 5))
	var p := {id = "lot%d" % j, k = k, lot = j, dwell = true, name = "%s %s" % [World.district_name(l[0], l[1]), NAMES[k]], at = foot(j), street = f, out = o, axis = o, side = Vector2(-o.y, o.x), gem = false, node = _dummy, rich = {tower = 2, old = 0, mid = 1}.get(l[5], 1 if r % 3 else 2), seed = r}
	if k == "house": _own(p)
	if _made.size() > 60: _made.clear()
	_made[j] = p; return p
func flat(h: Dictionary, i: int) -> Dictionary:
	if not h.has("homes"): h.homes = {}
	if not h.homes.has(i):
		var q: Dictionary = h.flats[i]; var p := h.duplicate(); for k in ["homes", "flats", "room", "cols", "lamps", "acts", "loot", "hides", "nav", "spots", "bed"]: p.erase(k)
		p.merge({id = "%sf%d" % [h.id, i], k = "flat", idx = i, up = h, name = "%s호" % q.no, back = q.at, seed = absi(hash(h.seed + i * 31))}, true); _own(p); h.homes[i] = p
	return h.homes[i]
## 누가 사는 집인지에 따라 방의 모양과 물건이 달라진다
func _own(p: Dictionary) -> void:
	var n := 0; var old := 0; var i := -1
	for id in _by.get(p.lot, []):
		var s: Folk.Soul = game.folk.souls[id]; if s.home != p.lot: continue
		i += 1; if p.has("idx") and (0 if i < 2 else 1) != p.idx: continue
		n += 1; old += int(s.old)
	p.life = Lives.of(p.seed, p.rich, n > 0 and old == n); p.open = Lives.wide(p.seed, p.life)
func near() -> Dictionary:
	if game.car or game.state != "play" or game.rooms.cur or game.jobs.on() or game.active >= 0 or game.saddle.on or game.me.y > City.ground(game.px, game.pz) + 1.2: return {}
	_nt -= 1; var me := Vector2(game.px, game.pz)
	if _nt <= 0 or not _near.is_empty() and _near.at.distance_to(me) > 1.6:
		_nt = 8; _near = {}; var c := World.chunk_of(me.x, me.y); var bd := 1.6
		for a in range(-1, 2): for b in range(-1, 2): for j in World.lchunk.get(c + Vector2i(a, b), []):
			var l: Array = World.lots[j]; if absf(l[0] - me.x) > 30 or absf(l[1] - me.y) > 30: continue
			var d: float = foot(j).distance_to(me); if d < bd and kind(j) != "": bd = d; _near = lot(j)
	return _near
func is_open(d: Dictionary) -> bool:
	if d.k == "hall" or open.get(d.id, -1.0) > game.clock: return true
	return d.k == "office" and game.hour >= 8 and game.hour < 19
func asleep() -> bool: return game.hour >= 23.0 or game.hour < 6.5
func door_label(d: Dictionary) -> String:
	if d.is_empty() or pick: return ""
	if is_open(d): return "들어가기"
	return "문 따기" if d.k == "office" or knock.get("id", "") == d.id and knock.t <= 0 else "" if knock.get("id", "") == d.id else "문 두드리기"
func label() -> String: return door_label(near())
func use_door(d: Dictionary) -> void:
	match door_label(d):
		"들어가기": go(d)
		"문 두드리기": knock = {id = d.id, t = 1.1, d = d, left = 14.0}; Sfx.play("bump", .5, 1.5)
		"문 따기": pick = {d = d, t = 0.0, at = Vector2(game.px, game.pz)}; Sfx.play("tap", .5); game.law.shame(1.0); game.law.crime(.4, "pry")
func use() -> void: use_door(near())

## 이 집에 지금 있는 사람들
func at_home(d: Dictionary) -> Array:
	var o := []; var i := -1
	for id in _by.get(d.lot, []):
		var s: Folk.Soul = game.folk.souls[id]
		if d.k == "office":
			if s.work != d.lot: continue
		else:
			if s.home != d.lot: continue
			i += 1; if d.has("idx") and (0 if i < 2 else 1) != d.idx: continue
		if game.folk.out.has(id) or game.folk.away.get(id, -1.0) > game.clock or game.folk._clerks.has(id) or game.crew.men.has("r%d" % id): continue
		var n: Array = game.folk.now(s, game.hour); if n[0] < 0 and n[2] == d.lot: o.append(id)
	return o
func like(id: int) -> float: return game.folk.mem.get(id, {}).get("l", 0.0)
func _answer() -> void:
	var d: Dictionary = knock.d; var ids := at_home(d); if ids.is_empty(): game.hud.toast("대답이 없어요. 아무도 없는 것 같아요"); return
	ids.sort_custom(func(a, b): return like(a) > like(b)); var id: int = ids[0]; var s: Folk.Soul = game.folk.souls[id]; var nm: String = s.name.get_slice(" ", 0)
	if like(id) >= 3 and game.folk.mem[id].a: open[d.id] = game.clock + 2.0; Sfx.play("shopdoor", .5); game.hud.toast("%s: %s" % [nm, PAL.pick_random()]); knock = {}; return
	Sfx.voice("yell" if asleep() else "cough", s.fem, Vector3(game.px, game.me.y + 1.5, game.pz), .3)
	game.hud.toast("문 안에서: " + (HATE if like(ids[-1]) <= -3 else NIGHT if asleep() else WHO).pick_random())
func go(d: Dictionary) -> void:
	var from = game.rooms.cur; knock = {}; pick = {}
	if from: _clear(from); game.rooms.leave(true)
	else: hunt = INF; left = 0; swept = false; if game.stars > 0 and (game.seen or game.unseen < 1.5): hunt = 15.0 - game.stars * 1.5
	game.rooms.enter(d)

# ---------- 안에 들어가면 ----------
func fill(p: Dictionary) -> void:
	folks = []; hid = -1; saw = false; noise = 0; act = ""; act_p = 0; took = 0; stash = false; _guard = -1; _vault = 0; bell = INF; _adj = []; _li = 0; broke = p.k == "office" and not (game.hour >= 8 and game.hour < 19) or p.k in ["flat", "house"] and not _pal(p)
	if robbed.has(p.id) and game.clock - robbed[p.id].t > REST: robbed.erase(p.id)
	if p.k == "hall": _signs(p); _neighbor(p)
	elif p.k == "office": _staff(p)
	else:
		_family(p)
		if p.life == "posh" and broke and not done(94) and not folks.any(func(e): return e.st == "ok"): bell = 24.0; _beep = 0; game.hud.toast("경보기가 켜졌어요. 24초 안에 문 옆에서 끄세요")
func _pal(p: Dictionary) -> bool: return at_home(p).any(func(id): return like(id) >= 3 and game.folk.mem[id].a)
func _add(q: People.Person, st: String) -> Dictionary: var e := {p = q, st = st, t = randf_range(4, 12), k = 0.0, hp = q.hp, job = ""}; folks.append(e); return e
func _signs(p: Dictionary) -> void:
	for q in p.flats:
		var l := Label3D.new(); l.text = q.no; l.font = load("res://assets/font/BlackHanSans-Regular.ttf"); l.font_size = 40; l.pixel_size = .0035; l.modulate = Color("#e8d8a0"); l.outline_size = 0; l.shaded = false; var v: Vector2 = game.rooms.w(p, q.u - q.s * .005, q.v); l.position = Vector3(v.x, Rooms.FLOOR + 1.72, v.y); var n: Vector2 = p.side * -q.s; l.rotation.y = atan2(n.x, n.y); p.room.add_child(l)
func _neighbor(p: Dictionary) -> void:
	if randf() > .45: return
	var i := randi() % 4; var ids: Array = game.folk.visitors(p, 1); var out := randf() < .5; var a: Vector2 = p.flats[i].at if out else game.rooms.w(p, .3, 11.0); var q: People.Person = game.rooms._person("ped", a, 0, ids[0] if ids else -1); q.way = [game.rooms.w(p, .5, 8.0), game.rooms.w(p, .6, 1.8), p.door, "out"]; _add(q, "walk")
func _family(p: Dictionary) -> void:
	var ids := at_home(p); var pal := _pal(p); var free := range(p.spots.size()); free.shuffle(); if pal: broke = false
	for i in mini(3, ids.size()):
		var id: int = ids[i]
		if asleep() and i < 2 and not pal:
			var b: Array = p.bed[i]; var q: People.Person = game.rooms._person("ped", b[0], atan2(p.axis.x, p.axis.y), id); q.base = Rooms.FLOOR + .52; q.y = q.base; q.down = 1e9; q.fall = 1.0; q.weapon = "fist"; var e := _add(q, "sleep"); e.up = b[1]; continue
		var t: Array = p.spots[free.pop_back()]; var q2: People.Person = game.rooms._person("ped", t[0], t[1], id); q2.sit = t[2]; q2.umb = false; q2.carry = ""; var e2 := _add(q2, "guest" if pal else "ok")
		if not pal and p.life == "old" and i == 0 and like(id) > -3 and hash(id * 5 + int(game.clock / 24)) % 100 < 45: e2.st = "guest"; e2.k = -.8; e2.job = "blur"; game.law.say(q2, SAME.pick_random()); q2.say_t = 5.0; e2.t = 6.0
		if pal and i == 0: game.law.say(q2, ["편하게 있어요. 배고프면 냉장고 열어 봐요.", "어서 와요. 앉아요!"].pick_random()); q2.say_t = 4.0; e2.t = 6.0
func _staff(p: Dictionary) -> void:
	if broke: # 밤의 사무실: 경비 한 사람이 돈다
		if p.rich > 0 or p.seed % 2: var q: People.Person = game.rooms._person("ped", game.rooms.w(p, -3.7, 5.4), 0); _guardify(q); _add(q, "ok").job = "guard"
		return
	var c: People.Person = game.rooms._person("clerk", p.clerk, atan2(p.axis.x, p.axis.y)); c.hat = ""; c.shades = false; _add(c, "ok").job = "desk"; game.law.say(c, "안녕하세요. 약속하고 오셨어요?")
	var ids := at_home(p); ids.shuffle(); var n := clampi(ids.size(), 3, 6); if game.hour >= 12 and game.hour < 13: n = 2
	for i in n: var t: Array = p.spots[i]; var q: People.Person = game.rooms._person("ped", t[0], t[1], ids[i] if i < ids.size() else -1); q.sit = t[2]; q.hat = ""; q.umb = false; q.carry = ""; _add(q, "ok").job = "work"
func _guardify(q: People.Person) -> void: q.top = Color("#26303c"); q.legs = Color("#1c1e23"); q.cap = true; q.jacket = false; q.hat = ""; q.hp = 70; q.maxhp = 70; q.umb = false; q.carry = ""

## 나올 때 (rooms.leave가 부른다). 겁먹거나 전화하던 사람은 내가 나간 뒤에 신고한다
func left_(p: Dictionary, quick: bool) -> void:
	if hid >= 0: _unhide()
	if not quick:
		if took > 0: game.hud.toast("모두 $%s어치를 챙겼어요" % game.hud.won(took))
		var tell := folks.any(func(e): return not e.p.ko and (e.st == "call" or e.st == "foe" or e.st == "cow" and React.nerve(e.p, game) > .3))
		if tell and game.stars == 0: game.law.known.wear = {k = game.law.wear_key(), t = 240.0}; game.law.add(maxf(.5, 1.0 - game.heat)); game.law.post("pry"); game.hud.toast("집주인이 신고했어요. 자리를 뜨세요" if p.k != "office" else "회사에서 신고했어요. 자리를 뜨세요")
		if took > 0 or broke: game.save()
	_clear(p)
func _clear(p: Dictionary) -> void:
	if hid >= 0: _unhide()
	folks = []; act = ""; act_p = 0; wipe(p)
static func wipe(p: Dictionary) -> void: ## 지어 둔 방과 그 벽을 치운다
	if p.has("room"): p.room.queue_free(); p.erase("room")
	for k in p.get("cols", []):
		for a in range(floori(k.x0 / City.CELL), floori(k.x1 / City.CELL) + 1): for b in range(floori(k.z0 / City.CELL), floori(k.z1 / City.CELL) + 1): var v := Vector2i(a, b); if City.grid.has(v): City.grid[v].erase(k)
	p.erase("cols")

# ---------- 할 수 있는 일 ----------
func done(i: int) -> bool: return robbed.get(game.rooms.cur.id, {}).get("g", []).has(i)
func can() -> String:
	var p = game.rooms.cur; var at := Vector2(game.px, game.pz); if hid >= 0: return "unhide"
	if pick or game.me.down > 0: return ""
	if bell < INF and at.distance_to(p.acts.get("alarm", Vector2(1e6, 0))) < 1.1: return "alarm"
	if at.distance_to(p.door) < 1.3: return "exit"
	var best := ""; var bd := 1.25
	for k in p.acts:
		var d: float = at.distance_to(p.acts[k]); if d >= bd: continue
		if k.begins_with("loot") and done(int(k)) or k == "vault" and done(90) or k == "fridge" and done(91) or k == "coffee" and done(92) or k == "alarm" and bell == INF: continue
		best = k; bd = d
	return best
func act_label() -> String:
	var k := can(); var p = game.rooms.cur
	if k == "": return ""
	if k.begins_with("flat"): return door_label(flat(p, int(k)))
	if k.begins_with("loot"): return p.loot[int(k)].n + " 뒤지기"
	if k.begins_with("hide"):
		if stash and k == "hide0" and not done(93) and game.stars == 0: return "옷장 뒤지기"
		return p.hides[int(k)].n + "에 숨기"
	return {exit = "나가기", unhide = "나오기", fridge = "꺼내 먹기", coffee = "커피 마시기", vault = "금고 열기", alarm = "경보기 끄기"}[k]
func bar() -> Array: ## 화면에 띄울 진행 막대 [글, 정도]
	if pick: return ["문 따는 중", pick.t / 3.4]
	if act == "" and bell < INF: return ["경보 %d초" % ceili(bell), bell / 24.0]
	if act != "": return [{alarm = "경보기 끄는 중", vault = "금고 여는 중", fridge = "먹는 중", coffee = "마시는 중"}.get(act, "뒤지는 중"), act_p]
	if noise > .12 and folks.any(func(e): return e.st == "sleep"): return ["소리", noise]
	return []
func use_in() -> void:
	var k := can(); var p = game.rooms.cur
	if k == "exit":
		if p.has("up"):
			var up: Dictionary = p.up; var b: Vector2 = p.back; left_(p, false); game.rooms.leave(true); game.rooms.enter(up); game.me.x = b.x; game.me.z = b.y; game.px = b.x; game.pz = b.y; var n: Vector2 = game.rooms.w(up, 0, up.flats[p.idx].v) - b; game.me.yaw = atan2(n.x, n.y); game.cam_yaw = game.me.yaw
		else: game.rooms.leave()
	elif k == "unhide": _unhide()
	elif k.begins_with("flat"): use_door(flat(p, int(k)))
	elif k.begins_with("hide"):
		if stash and k == "hide0" and not done(93) and game.stars == 0: act = "stash"; act_p = 0
		else: _hide(int(k))
	elif k != "": act = k; act_p = 0; Sfx.play("cloth", .5); if k == "vault": game.law.shame(2)
func _mark(i: int) -> void:
	var id: String = game.rooms.cur.id; if not robbed.has(id): robbed[id] = {t = game.clock, g = []}
	robbed[id].g.append(i)
func _finish(k: String) -> void:
	var p = game.rooms.cur
	if k == "fridge": _mark(91); game.health = minf(game.shops.max_hp, game.health + 25); Sfx.play("ping", .6); game.hud.toast("냉장고에 있던 샌드위치를 먹었어요. 체력 +25"); return
	if k == "alarm": _mark(94); bell = INF; Sfx.play("ping", .7); game.hud.toast("경보기를 껐어요"); return
	if k == "coffee": _mark(92); game.health = minf(game.shops.max_hp, game.health + 10); Sfx.play("ping", .6); game.hud.toast("커피를 마셨어요. 체력 +10"); return
	var w: float = [.6, 1.0, 1.7][p.rich]; var n := 0; var what := ""
	if k == "stash": _mark(93); n = int(randi_range(110, 220) * w); what = "옷장 속 현금"
	elif k == "vault": _mark(90); n = int(randi_range(220, 400) * w); what = "금고의 돈"
	else:
		var i := int(k); _mark(i); game.law.shame(.6); n = int(randi_range(18, 62) * p.loot[i].k * w)
		if randf() < .16: n = 0
		var t: Dictionary = p.loot[i]
		if t.get("gun"): game.fight.give("pistol", 12); game.fight.give("rifle" if p.get("life", "") == "hunter" else "shotgun", 6) if randf() < (.6 if p.get("life", "") == "hunter" else .35) else null; Sfx.play("coin"); game.hud.toast("총장에서 권총과 총알을 챙겼어요"); _hurt(); return
		if t.get("pig"): n = randi_range(4, 9); game.law.shame(2.5); game.cash += n; took += n; Sfx.play("coin"); game.hud.toast("아이의 저금통  +$%d  동네 평판이 떨어졌어요" % n); _hurt(); return
		if t.get("art"): n = int(randi_range(90, 260) * w); what = "그림 한 점"
		elif t.get("jack"): if randf() < t.jack: n = randi_range(180, 420); what = "상자 밑의 돈뭉치"
		if what == "": what = ["손목시계", "현금 봉투", "귀걸이", "카메라", "휴대용 게임기", "은수저"][randi() % 6] if p.k != "office" else ["태블릿", "법인 카드 봉투", "만년필", "헤드폰"][randi() % 4]
	if n == 0: game.hud.toast("값나가는 게 없어요"); Sfx.play("tap", .5); return
	took += n; game.cash += n; Sfx.play("coin"); game.hud.toast("%s  +$%s" % [what, game.hud.won(n)])
	_hurt()
func _hurt() -> void: for e in folks: if e.p.id >= 0 and e.st in ["guest", "cow", "call"]: game.folk.feel(e.p, -2, "rob")

# ---------- 숨기 ----------
func _hide(i: int) -> void:
	var p = game.rooms.cur; saw = _cops().any(func(q): return sees(q)); if folks.any(func(e): return e.st == "call" and sees(e.p)): saw = true
	hid = i; act = ""; var h: Dictionary = p.hides[i]; var me: People.Person = game.me; me.hidden = true; me.x = h.at.x; me.z = h.at.y; me.yaw = h.yaw; game.cam_yaw = h.yaw; game.px = me.x; game.pz = me.z; game.mv = Vector2.ZERO; _push = .5; Sfx.play("shopdoor" if h.n == "옷장" else "cloth", .5)
	game.hud.toast("경찰이 봤어요. 여기는 위험해요" if saw and _cops().size() else "숨었어요. 움직이지 말고 기다리세요")
func _unhide() -> void:
	var p = game.rooms.cur; var me: People.Person = game.me; me.hidden = false
	if p and hid >= 0 and p.has("hides"): var h: Dictionary = p.hides[hid]; me.x = h.front.x; me.z = h.front.y; game.px = me.x; game.pz = me.z
	hid = -1; saw = false; Sfx.play("cloth", .5)

# ---------- 보기와 길 찾기 ----------
func clear(a: Vector2, b: Vector2, r := 0.0, h := 1.45) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / .09)); if r > 0: n = maxi(1, ceili(a.distance_to(b) / .2))
	for i in n + 1:
		var v := a.lerp(b, float(i) / n)
		if r > 0:
			if City.hits(v.x, v.y, r, Rooms.FLOOR + .5).size(): return false
		elif City.solid_at(v.x, v.y, Rooms.FLOOR + h, false): return false
	return true
func sees(q: People.Person) -> bool:
	if hid >= 0 or q.down > 0 or q.gone: return false
	var a := Vector2(q.x, q.z); var b := Vector2(game.px, game.pz); var d := b - a; var l := d.length(); if l < 1.2: return true
	return (l < 2.6 or absf(angle_difference(q.yaw, atan2(d.x, d.y))) < 1.15) and clear(a, b)
## 걸어갈 점들을 잇기. 한꺼번에 하면 들어갈 때 멈칫해서 한 화면에 조금씩 한다
func _link(rows: int) -> bool:
	var N: Array = game.rooms.cur.nav; var n := N.size()
	while _adj.size() < n: _adj.append([])
	while _li < n and rows > 0:
		for j in range(_li + 1, n): if N[_li].distance_to(N[j]) < 7.5 and clear(N[_li], N[j], .3): _adj[_li].append(j); _adj[j].append(_li)
		_li += 1; rows -= 1
	return _li >= n
## 방의 점들을 이어 걸어갈 길
func path(a: Vector2, b: Vector2) -> Array:
	if clear(a, b, .3): return [b]
	var N: Array = game.rooms.cur.nav; var n := N.size()
	_link(n)
	var cost := []; var from := []; var left_n := {}
	for i in n: cost.append(a.distance_to(N[i]) if clear(a, N[i], .27) else 1e9); from.append(-1); left_n[i] = true
	while left_n.size():
		var u := -1; for i in left_n: if u < 0 or cost[i] < cost[u]: u = i
		left_n.erase(u); if cost[u] >= 1e9: break
		for v in _adj[u]: var c: float = cost[u] + N[u].distance_to(N[v]); if c < cost[v]: cost[v] = c; from[v] = u
	var best := -1; var bc := 1e9
	for i in n: if cost[i] < 1e9 and clear(N[i], b, .27): var c: float = cost[i] + N[i].distance_to(b); if c < bc: bc = c; best = i
	if best < 0: # 벽 가까이 붙은 자리는 가장 가까운 점까지만
		for i in n: if cost[i] < 1e9: var c: float = N[i].distance_to(b) * 3 + cost[i] * .1; if c < bc: bc = c; best = i
		if best < 0: return [b]
	var o := [b]; while best >= 0: o.push_front(N[best]); best = from[best]
	return o

# ---------- 안에 있는 사람 ----------
## 나를 보고 놀란 사람: 겁이 없으면 덤비고, 보통은 신고하고, 겁이 많으면 빈다
func alarm(e: Dictionary) -> void:
	if e.st in ["call", "cow", "foe"] or e.p.ko: return
	var q: People.Person = e.p; if e.st == "sleep": _wake(e)
	q.way = []; q.sit = 0.0; q.stop = 0.0; act = ""; var armed: bool = game.fight.weapon != "fist"; var n := React.nerve(q, game) - (.3 if game.me.aim else .12 if armed else 0.0); var home: bool = game.rooms.cur.k != "office"
	Sfx.voice("scream" if n < .5 else "yell", q.fem, Vector3(q.x, q.y + 1.6, q.z), .8); if q.id >= 0: game.folk.feel(q, -5, "rob")
	var life: String = game.rooms.cur.get("life", "") if home else ""
	if life == "messy" and not armed and e.job == "" and q.hp >= e.hp and hash(q.id * 3 + 1) % 5 < 2: e.st = "guest"; e.k = -1e9; e.t = randf_range(3, 8); game.law.say(q, SHRUG.pick_random()); q.say_t = 4.0; return
	n += {hunter = .22, kids = .14, posh = -.08}.get(life, 0.0)
	if e.job == "guard" or n > .74 and not q.old and q.kind == "ped" and home:
		e.st = "foe"; q.kind = "foe"; q.weapon = "pistol" if life == "hunter" else "bat"; q.hp = maxf(q.hp, 60); q.maxhp = q.hp; q.wait = false; q.cool = .7
		game.law.say(q, (HUNT if life == "hunter" else KID if life == "kids" else OUT).pick_random() if e.job != "guard" else "거기 누구야! 꼼짝 마!"); _report(e.job == "guard" and game.stars == 0)
	elif n < .34 and life != "kids": e.st = "cow"; q.hands = 1e9; q.stop = 1e9; game.law.say(q, BEG.pick_random() if home else "마, 말씀하시는 대로 할게요!"); stash = home; game.hud.toast("옷장 안에 돈이 있대요" if home else "아무도 움직이지 않아요")
	else: e.st = "call"; e.t = randf_range(6.5, 9.0) * (.65 if life in ["kids", "posh"] else 1.0); game.law.say(q, (KID if life == "kids" else CALL).pick_random() if home or randf() < .5 else WORK.pick_random()); _retreat(e)
	q.say_t = 3.4; if not home and _guard < 0 and e.job != "guard": _guard = 7.0
func _report(y: bool) -> void: if y: hunt = 16.0; game.law.add(maxf(0, 1.0 - game.heat)); game.law.post("pry")
func _wake(e: Dictionary) -> void: var q: People.Person = e.p; q.down = 0; q.fall = 0; q.base = Rooms.FLOOR; q.y = q.base; q.x = e.up.x; q.z = e.up.y; e.st = "ok"
func _retreat(e: Dictionary) -> void: # 나에게서 먼 구석으로 물러나 전화한다
	var q: People.Person = e.p; var a := Vector2(q.x, q.z); var me := Vector2(game.px, game.pz); var best := a; var bs := -1e9
	for v in game.rooms.cur.nav: var s: float = minf(v.distance_to(me), 6.0) - v.distance_to(a) * .6; if s > bs and v.distance_to(game.rooms.cur.door) > 2: bs = s; best = v
	if best != a: q.way = path(a, best)
## 총을 쏘거나 사람을 때리면 모두가 안다
func panic() -> void:
	if hid >= 0: _unhide()
	if game.rooms.cur.k == "hall": game.people.scare(game.px, game.pz, 14); game.law.crime(.5, "shot"); return
	for e in folks: alarm(e)
	if _gun <= 0 and game.stars == 0: _gun = 5.0; if folks.is_empty() and randf() < .5: game.law.add(maxf(0, 1.0 - game.heat)); game.law.post("shot"); game.hud.toast("이웃이 소리를 듣고 신고했어요")
func _life(e: Dictionary, dt: float) -> void:
	var q: People.Person = e.p; if q.gone or q.ko: return
	if q.hp < e.hp and e.st in ["ok", "guest", "sleep", "walk"]: alarm(e)
	e.hp = q.hp; var me := Vector2(game.px, game.pz); var at := Vector2(q.x, q.z); var l := at.distance_to(me); var p = game.rooms.cur
	match e.st:
		"sleep": if noise >= (1.15 if p.get("life", "") == "messy" else .8 if p.get("life", "") == "kids" else 1.0): _wake(e); game.law.say(q, "…거기 누구야?"); e.k = .35
		"ok":
			var bad: bool = p.k != "office" or broke or act.begins_with("loot") or act == "vault" or game.me.aim
			var on: bool = bad and sees(q); e.k = e.k + dt * (1.8 if l < 4 else .9) if on else maxf(0, e.k - dt * .3)
			if on and e.k > .5: alarm(e); return
			if bad and noise > .75 and q.way.is_empty() and e.job != "desk": q.sit = 0; q.way = path(at, me); noise = .3; game.law.say(q, "누구 왔어?" if p.k != "office" else "무슨 소리지?")
			_idle(e, dt, at)
		"guest":
			if act.begins_with("loot") and sees(q): e.k += dt; if e.k > 1.2: e.st = "ok"; game.law.say(q, "너… 우리 손주가 아니구나!" if e.job == "blur" else "지금 뭐 하는 거예요? 나가 주세요!"); e.job = ""; game.folk.feel(q, -4, "rob"); open.erase(p.id); broke = true
			_idle(e, dt, at)
		"call":
			if q.hands > 0: e.st = "cow"; q.hands = 1e9; q.stop = 1e9; stash = p.k != "office"; return
			if game.me.aim and l < 7 and sees(q): e.st = "cow"; q.hands = 1e9; q.stop = 1e9; q.way = []; stash = p.k != "office"; game.law.say(q, "알았어요, 전화 끊을게요!" if p.k == "office" else BEG.pick_random()); return
			if q.way.is_empty():
				q.yaw = lerp_angle(q.yaw, atan2(me.x - at.x, me.y - at.y), minf(1, 4 * dt)); q.call = maxf(q.call, .3) if e.t > .4 else 0.0
			e.t -= dt
			if e.t <= 0:
				e.st = "told"; q.call = 0; q.hands = 0; game.law.known.wear = {k = game.law.wear_key(), t = 240.0}; game.law.add(maxf(.4, 1.0 - game.heat)); game.law.post("pry"); game.hud.toast("신고했어요. 곧 경찰이 와요")
		"cow":
			if l > 7 and not game.me.aim and React.nerve(q, game) > .3 and clear(at, me) == false: e.k += dt; if e.k > 7: q.hands = 0; q.stop = 0; e.st = "call"; e.t = 5.0; e.k = 0
		"foe": if q.kind == "ped": e.st = "told"
func _idle(e: Dictionary, dt: float, at: Vector2) -> void: # 앉았다 일어나 돌아다닌다
	var q: People.Person = e.p; if e.job in ["desk"] or q.way.size() or q.stop > 0: return
	e.t -= dt; if e.t > 0: return
	e.t = randf_range(9, 22); var p = game.rooms.cur
	if e.job == "guard": e.t = randf_range(.8, 2.2); q.way = path(at, p.nav.pick_random()); return
	var L: Array = p.spots; if e.job == "work": if randf() < .7: return
	var t: Array = L.pick_random(); if folks.any(func(o): return o != e and Vector2(o.p.x, o.p.z).distance_to(t[0]) < .9): return
	q.sit = 0; q.way = path(at, t[0]) + [t[1], {sit = t[2]}]

# ---------- 경찰 ----------
func _cops() -> Array: return game.people.list.filter(func(q): return q.kind == "cop" and q.inside and not q.gone and not q.ko)
## 안에 들어온 경찰의 한 걸음 (people.gd의 _cop이 부른다). 보이면 쫓고, 안 보이면 방마다 뒤진다
func search(q: People.Person, dt: float) -> bool:
	var p = game.rooms.cur; if p == null or not p.has("nav"): return false
	var at := Vector2(q.x, q.z); var me := Vector2(game.px, game.pz); var S: Dictionary = q.sq; q.speed = 0
	if S.is_empty(): S.todo = _round(p); S.path = []; S.wait = .3
	if sees(q) and game.stars > 0:
		S.last = me; S.path = []; var l := at.distance_to(me); q.yaw = lerp_angle(q.yaw, atan2(me.x - at.x, me.y - at.y), minf(1, 9 * dt))
		if game.fight.cop_gun(q, l, dt): return true
		if l > 1.2: _step(q, [me] if clear(at, me, .28) else path(at, me), 4.8, dt)
		return true
	q.aim = false; if S.wait > 0: S.wait -= dt; q.yaw += sin(game.clock * 90 + q.phase0) * dt * 1.6; return true
	if S.has("last"): S.path = path(at, S.last); S.erase("last"); S.goal = {}; S.todo = _round(p)
	if S.path.is_empty():
		if S.get("goal", {}).has("h"): _look(q, S.goal.h)
		if S.todo.is_empty() or game.stars == 0: S.goal = {bye = true}; S.path = path(at, p.door)
		else: S.goal = S.todo.pop_front(); S.path = path(at, S.goal.at)
		if S.path.is_empty() or at.distance_to(p.door) < .8 and S.goal.has("bye"): q.gone = true; return true
	if _step(q, S.path, 2.4 if S.get("goal", {}) else 4.4, dt):
		S.path.pop_front(); S.t = 0.0
		if S.path.is_empty(): S.wait = randf_range(.5, 1.1); q.gone = S.get("goal", {}).has("bye")
	else: S.t = S.get("t", 0.0) + dt; if S.t > 5: S.path = []; S.t = 0.0; if S.get("goal", {}).has("bye"): q.gone = true
	return true
func _round(p: Dictionary) -> Array:
	var o := []; for i in p.hides.size(): o.append({at = p.hides[i].front, h = i})
	for v in p.nav: if randf() < .35: o.append({at = v})
	o.shuffle(); return o
func _step(q: People.Person, way: Array, sp: float, dt: float) -> bool:
	if way.is_empty(): return true
	var d: Vector2 = way[0] - Vector2(q.x, q.z); var l := d.length(); if l < .3: return true
	d /= l; q.yaw = lerp_angle(q.yaw, atan2(d.x, d.y), minf(1, 8 * dt)); q.speed = sp; game.people.pace(q, sp, dt); game.people.move(q, d.x, d.y, sp, dt); return false
func chance() -> float: ## 경찰이 숨은 곳 앞에 왔을 때 들킬 확률
	if saw: return 1.0
	if folks.any(func(e): return e.st == "guest"): return 0.0
	return .06 + .07 * game.stars
func _look(q: People.Person, h: int) -> void:
	if h != hid or looked: return
	looked = true # 한 번 지나친 곳은 다시 열어 보지 않는다
	if randf() < chance(): _unhide(); game.hud.toast("들켰어요!"); game.law.say(q, "찾았다! 손 들어!"); Sfx.play("star", .7)
	else: game.law.say(q, "여긴 없어." if folks.all(func(e): return e.st != "guest") else "집주인 말이 맞네. 가자.")
func _police(dt: float) -> void:
	if game.stars == 0: hunt = INF; left = 0; swept = false; return
	var c := _cops()
	if hunt < INF and hunt > 0:
		hunt -= dt; if hunt <= 0: left = clampi(1 + game.stars / 2, 1, 3); swept = true; looked = false; Sfx.play("bump", .9, .8); game.hud.toast("경찰이 들어왔어요")
	if left > 0 and hunt <= 0:
		hunt -= dt; if hunt < -.7: hunt = -.001; left -= 1; var q: People.Person = game.rooms._person("cop", game.rooms.w(game.rooms.cur, randf_range(-.4, .4), -.2), atan2(-game.rooms.cur.axis.x, -game.rooms.cur.axis.y)); q.car = null; q.sq = {}; c.append(q)
	if swept and left == 0 and c.is_empty():
		if hid >= 0 or not game.seen: game.law.lose()
		else: swept = false; hunt = 12.0
	elif not swept: # 아무도 여기 들어온 줄 모른다
		game.unseen += dt * .8; if game.unseen > 7 + game.stars * 2.5 and hunt == INF: game.law.lose()

# ---------- 매 프레임 ----------
func tick(dt: float) -> void:
	_gun -= dt
	if knock:
		if knock.t > 0: knock.t -= dt; if knock.t <= 0: _answer()
		if knock: knock.left -= dt; if knock.left <= 0: knock = {}
	if pick:
		var d: Dictionary = pick.d; var was: float = pick.t; pick.t += dt; if int(was * 2) != int(pick.t * 2): Sfx.play("tap", .25, randf_range(.8, 1.3))
		if pick.at.distance_to(Vector2(game.px, game.pz)) > .7 or game.state != "play" or game.me.down > 0: pick = {}; game.hud.toast("문 따기를 그만뒀어요")
		elif pick.t >= 3.4: pick = {}; open[d.id] = game.clock + 1.0; Sfx.play("ping", .6); go(d)
	var p = game.rooms.cur; if p == null or not p.has("dwell"): return
	var me: People.Person = game.me
	if hid >= 0:
		var h: Dictionary = p.hides[hid]; me.x = h.at.x; me.z = h.at.y; me.speed = 0; me.phase = 0; game.mv = Vector2.ZERO; game.px = me.x; game.pz = me.z; game.bust = 0; _push -= dt
		if game.hud.stick.length() < .7: _push = maxf(_push, .25)
		elif _push <= 0: _unhide()
	noise = maxf(0, noise - dt * .16); if me.speed > 2.4 and hid < 0: noise = minf(1.2, noise + dt * (.55 if me.speed < 4 else 1.1))
	if act != "":
		if act != "stash" and can() != act and Vector2(me.x, me.z).distance_to(p.acts.get(act, Vector2(1e6, 0))) > 1.5 or act == "stash" and can() != "hide0" or me.speed > 2.4: act = ""; act_p = 0
		else:
			act_p += dt / {vault = 9.0, fridge = 2.4, coffee = 2.0}.get(act, 2.2); if act != "fridge" and act != "coffee": noise = minf(1.2, noise + dt * (.21 if act != "vault" else .3))
			if act_p >= 1: var k := act; act = ""; act_p = 0; _finish(k)
	if bell < INF:
		bell -= dt; _beep -= dt
		if _beep <= 0: _beep = 1.0 if bell > 8 else .4; Sfx.play("ping", .35, 1.8)
		if bell <= 0: bell = INF; _mark(94); _report(game.stars == 0); hunt = minf(hunt, 11.0); Sfx.play("busding"); Sfx.play("busding", 1.0, 1.5); game.hud.toast("경보가 울렸어요! 경찰이 와요"); noise = 1.2
	if _link(1):
		for e in folks: _life(e, dt)
	folks = folks.filter(func(e): return not e.p.gone)
	if _guard > 0: _guard -= dt; if _guard <= 0: _guard = 0; var q: People.Person = game.rooms._person("foe", p.door, 0); _guardify(q); q.weapon = "bat"; q.wait = false; _add(q, "foe").job = "guard"; game.law.say(q, "보안입니다! 멈추세요!"); Sfx.play("shopdoor", .6)
	if game.stars > 0 and hunt == INF and (folks.any(func(e): return e.st == "told") and not swept): hunt = 13.0
	_police(dt)

## 숨은 곳의 틈으로 내다본다
func view(cam: Camera3D, tn: Vector2) -> bool:
	if hid < 0 or not game.rooms.cur: return false
	var h: Dictionary = game.rooms.cur.hides[hid]; var d: Vector2 = (h.front - h.at).normalized(); if h.n == "계단 뒤" or h.n == "비품 창고": d = Vector2.ZERO
	game.cam_yaw = h.yaw + clampf(angle_difference(h.yaw, wrapf(game.cam_yaw - tn.x, -PI, PI)), -.9, .9); game.cam_pitch = clampf(game.cam_pitch + tn.y, -.3, .4)
	var p := Vector3(h.at.x + d.x * .48, Rooms.FLOOR + (.62 if h.n == "책상 밑" else 1.5), h.at.y + d.y * .48); var f := Vector3(sin(game.cam_yaw) * cos(game.cam_pitch), -sin(game.cam_pitch), cos(game.cam_yaw) * cos(game.cam_pitch)); cam.position = p; cam.look_at(p + f); game.cam_pos = p; return true
func draw(hud) -> void: ## 숨어서 내다보는 틈
	if hid < 0: return
	var z: Vector2 = hud.sz(); var c := Color(.02, .018, .015, .93)
	if game.rooms.cur.hides[hid].n == "옷장": for i in 9: hud.draw_rect(Rect2(0, z.y * i / 9.0, z.x, z.y / 9.0 * .62), c)
	else: hud.draw_rect(Rect2(0, 0, z.x * .3, z.y), c); hud.draw_rect(Rect2(z.x * .64, 0, z.x * .36, z.y), c); hud.draw_rect(Rect2(0, 0, z.x, z.y * .1), c)
