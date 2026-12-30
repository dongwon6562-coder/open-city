class_name Folk
extends Node
## 주민 명부: 사람마다 이름, 집, 직장, 단골집, 하루 일과가 있고 나를 기억한다.
## 모두 씨앗으로 정해져서 명부는 저장하지 않는다. 저장하는 것은 기억(mem)뿐이다.
## 거리에 보이는 사람은 지금 어디론가 가고 있는 주민이다. 도착하면 건물로 들어가 사라진다.

const FAMILY := ["리드", "델가도", "파커", "오코너", "로시", "카터", "응우옌", "코왈스키", "브룩스", "켈리", "산체스", "베넷", "첸", "하트", "모랄레스", "그랜트", "싱", "러셀", "리브스", "폰타나", "웰스", "오쿠다", "머피", "라미레스", "콜먼", "체이스", "바르가스", "프라이스", "다이아몬드", "스톤", "페레이라", "맥켄지", "해리스", "두보이스", "존스", "루이스"]
const FIRST_F := ["로사", "그레이스", "미아", "클레어", "아마라", "엘레나", "줄리", "토냐", "수전", "베아", "린", "다니엘라", "프리야", "헤이즐", "마고", "카야", "니콜", "올가", "해나", "브리", "이본", "셀레스트", "레이나", "테스"]
const FIRST_M := ["마커스", "지미", "토니", "디에고", "제롬", "빅터", "샘", "안토니오", "헨리", "레오", "카를로스", "네이트", "아르준", "월터", "조엘", "타이", "프랭크", "이반", "미첼", "오스카", "루크", "데스먼드", "파블로", "휴고"]
const HOMES := {tower = 2.2, mid = 1.7, old = 1.5, row = 1.0, sub = .75, beach = 1.1, fact = .0} ## 건물 하나에 사는 사람 수
const WORKS := {tower = 3.0, mid = 2.0, fact = 2.4, old = 1.6, beach = 1.0, row = .4, sub = .12}
const JOBS := {
	tower = ["회계사", "변호사", "은행원", "디자이너", "비서", "증권 중개인", "기자", "건물 관리인"], mid = ["간호사", "교사", "미용사", "점원", "치과 의사", "요리사", "사진사"],
	old = ["제빵사", "바텐더", "책방 주인", "점원", "요리사", "수선공"], fact = ["항만 노동자", "용접공", "지게차 기사", "창고 직원", "트럭 기사"],
	beach = ["안전 요원", "놀이공원 직원", "튀김집 직원"], row = ["피아노 선생님", "세탁소 직원", "목수"], sub = ["정원사", "배관공"]}
const SUIT := ["회계사", "변호사", "은행원", "비서", "증권 중개인", "치과 의사"]
const HARD := ["항만 노동자", "용접공", "지게차 기사", "창고 직원", "트럭 기사", "목수", "배관공", "건물 관리인"]
const WALK := 1.45 ## 평균 걸음 m/s

class Soul:
	var id := 0; var name := ""; var fem := false; var old := false; var home := 0; var work := -1; var hang := -1; var job := ""; var nerve := 0.0; var sub := false
	var legs := [] ## [떠나는 시각, 걸리는 시간, 어디서, 어디로, 까닭]. 자리는 건물 번호, 이름난 곳은 SPOT + 번호

const SPOT := 100000
var game; var souls: Array[Soul] = []; var spots := [] ## 이름난 곳 [{at, out, name, k}]
var mem := {} ## 주민 번호 -> {l 호감, n 만난 횟수, t 마지막, w 그때 내 옷, y 까닭, a 이름을 아나}
var out := {} ## 거리에 나와 있는 주민 번호 -> Person
var away := {} ## 다쳐서 병원에 있는 주민 -> 돌아오는 때(game.clock)
var _done := {}; var _cells := {}; var _near: PackedInt32Array = []; var _cell := Vector2i(99999, 0); var _i := 0; var _t := 0.0; var _clerks := {}

# ---------- 자리 ----------
func at(p: int) -> Vector2:
	if p >= SPOT: return spots[p - SPOT].at
	var l: Array = World.lots[p]; return Vector2(l[0], l[1]) + Vector2(sin(l[2]), cos(l[2])) * (l[4] / 2 + 1.0)
func label(p: int) -> String:
	if p >= SPOT: return spots[p - SPOT].name
	var l: Array = World.lots[p]; return World.district_name(l[0], l[1]) + " " + {tower = "빌딩", mid = "상가", old = "벽돌 건물", row = "연립주택", sub = "단독주택", fact = "공장", beach = "바닷가 가게"}[l[5]]
func spot_of(d: Dictionary) -> int:
	for j in spots.size(): if spots[j].id == d.id: return SPOT + j
	return -1

# ---------- 명부 만들기 ----------
func setup(g) -> void:
	game = g; var rg := RandomNumberGenerator.new(); rg.seed = 20261224
	for d in game.rooms.doors: if not World.out(d.at.x, d.at.y): spots.append(d)
	for d in Metro.stations: spots.append(d)
	for p in World.parks: var c := Vector2.ZERO; var n: int = p[1].size() / 2; for i in n: c += Vector2(p[1][i * 2], p[1][i * 2 + 1]) / n; if i == n - 1: spots.append({id = "park_" + p[0], k = "park", name = p[0], at = _edge_of(c)})
	_live(0, World.nlots, 0, rg) # 도시 사람이 늘 먼저라서 시골이 바뀌어도 도시 사람의 번호는 그대로다
	var j0 := spots.size(); rg.seed = 1202; for d in game.rooms.doors: if World.out(d.at.x, d.at.y): spots.append(d)
	_live(World.nlots, World.lots.size(), j0, rg)
	for s in souls: _index(s)

## 건물 j0~j1에 사는 사람들을 만들고, 이름난 곳 s0번부터의 점원을 뽑는다
func _live(j0: int, j1: int, s0: int, rg: RandomNumberGenerator) -> void:
	var bars := []; var subs := []; var from := souls.size()
	for j in range(s0, spots.size()):
		if spots[j].k in ["bar", "food", "cafe", "park"]: bars.append(SPOT + j)
		if spots[j].k == "sub": subs.append(SPOT + j)
	var big := range(World.nlots).filter(func(j): return World.lots[j][5] in ["tower", "mid", "fact"])
	for j in range(j0, j1):
		var l: Array = World.lots[j]; var want: float = HOMES[l[5]]; var n := int(want) + (1 if rg.randf() < want - int(want) else 0); if n == 0 or Metro.lots.has(j): continue
		var fam: String = FAMILY[rg.randi() % FAMILY.size()]
		for q in n:
			var s := Soul.new(); s.id = souls.size(); s.home = j; s.fem = rg.randf() < .5; s.name = (FIRST_F if s.fem else FIRST_M)[rg.randi() % 24] + " " + (fam if q < 2 else FAMILY[rg.randi() % FAMILY.size()]); s.nerve = rg.randf()
			var here := Vector2(l[0], l[1]); s.hang = _close(bars, here, 420, rg); var r := rg.randf(); s.old = r > .84
			if s.old: s.job = "은퇴한 " + JOBS[["mid", "old", "fact", "row"][rg.randi() % 4]][rg.randi() % 3]
			else:
				var ck := World.chunk_of(l[0], l[1]); var bv := 0.0; s.sub = rg.randf() < .22
				if s.sub: var a := _close(subs, here, 520, rg); s.work = big[rg.randi() % big.size()]; s.sub = a >= 0 and _close(subs, at(s.work), 420, rg) not in [-1, a]
				if not s.sub:
					s.work = -1
					for t in 14: # 가까운 곳에서 일자리를 고른다
						var c: Array = World.lchunk.get(ck + Vector2i(rg.randi_range(-2, 2), rg.randi_range(-2, 2)), []); if c.is_empty(): continue
						var w: int = c[rg.randi() % c.size()]; if w == j or Metro.lots.has(w): continue
						var v: float = WORKS[World.lots[w][5]] * (.3 + rg.randf()); if v > bv: bv = v; s.work = w
				if s.work < 0: s.old = true; s.job = "프리랜서 작가"
				else: var jl: Array = JOBS[World.lots[s.work][5]]; s.job = jl[rg.randi() % jl.size()]
			_day(s, rg, subs); souls.append(s)
	_staff(rg, s0, from)

## 공원은 가운데가 아니라 가장 가까운 길가를 만나는 곳으로 삼는다
func _edge_of(c: Vector2) -> Vector2: var e := World.near(c.x, c.y); return Vector2(e.x, e.z) + (c - Vector2(e.x, e.z)).normalized() * (e.e.w + 6)
func _close(l: Array, v: Vector2, r: float, rg: RandomNumberGenerator) -> int:
	var o := -1; var bd := r
	for p in l: var d := at(p).distance_to(v) * rg.randf_range(.8, 1.2); if d < bd: bd = d; o = p
	return o

func _leg(s: Soul, h: float, a: int, b: int, why: String) -> float:
	var t := at(a).distance_to(at(b)) * 1.3 / WALK / 60; t = minf(t, 1.6); s.legs.append([fposmod(h, 24.0), t, a, b, why]); return h + t

## 하루: [집 → 일터 → 점심 → 일터 → 술집이나 볼일 → 집]
func _day(s: Soul, rg: RandomNumberGenerator, subs: Array) -> void:
	s.legs = []; var home := s.home; var near := func(p: int) -> int: # 볼일 보러 갈 만한 가까운 곳
		var v := at(p); var c: Array = World.lchunk.get(World.chunk_of(v.x, v.y) + Vector2i(rg.randi_range(-1, 1), rg.randi_range(-1, 1)), []); return c[rg.randi() % c.size()] if c.size() else home
	if s.old or s.work < 0:
		var h := rg.randf_range(8, 11); var a: int = near.call(home); h = _leg(s, h, home, a, "stroll"); h = _leg(s, h + rg.randf_range(.4, 1.2), a, home, "home")
		h = maxf(h + .5, rg.randf_range(13, 16)); var b: int = s.hang if s.hang >= 0 and rg.randf() < .6 else near.call(home); h = _leg(s, h, home, b, "food" if b >= SPOT else "shop"); _leg(s, h + rg.randf_range(.5, 1.6), b, home, "home"); return
	var nite := rg.randf() < .09; var h := rg.randf_range(20.5, 22.5) if nite else rg.randf_range(6.0, 9.4)
	var go := func(h0: float, a: int, b: int, why: String) -> float:
		if not s.sub: return _leg(s, h0, a, b, why)
		var p := _close(subs, at(a), 700, rg); var q := _close(subs, at(b), 700, rg); if p < 0 or q < 0 or p == q: return _leg(s, h0, a, b, why)
		return _leg(s, _leg(s, h0, a, p, why) + .8, q, b, why)
	h = go.call(h, home, s.work, "work")
	if not nite and rg.randf() < .7: var x: int = near.call(s.work); h = maxf(h + 1, rg.randf_range(11.4, 13.4)); h = _leg(s, h, s.work, x, "lunch"); h = _leg(s, h + rg.randf_range(.3, .7), x, s.work, "back")
	h = maxf(h + 1.5, rg.randf_range(29, 31) if nite else rg.randf_range(16.4, 19.4)); var from := s.work
	var r := rg.randf()
	if not nite and not s.sub and s.hang >= 0 and r < .5: h = _leg(s, h, from, s.hang, "bar" if spots[s.hang - SPOT].k == "bar" else "food"); h += rg.randf_range(1, 5); from = s.hang
	elif not nite and not s.sub and r < .8: var x: int = near.call(from); h = _leg(s, h, from, x, "shop"); h += rg.randf_range(.3, 1); from = x
	if from == s.hang: _leg(s, h, from, home, "home")
	else: go.call(h, from, home, "home")
	if r > .86: _leg(s, h + 2, home, near.call(home), "dog"); var e: Array = s.legs[-1]; _leg(s, h + 2.2 + e[1], e[3], home, "home")

## 가게마다 낮과 밤 점원을 주민 가운데서 뽑는다
func _staff(rg: RandomNumberGenerator, s0: int, from: int) -> void:
	var here := souls.slice(from)
	for j in range(s0, spots.size()):
		var d: Dictionary = spots[j]; if d.k in ["park", "sub", "home"]: continue
		var l := []; for s in here: if not s.old and not s.sub and not _clerks.has(s.id) and at(s.home).distance_to(d.at) < 420: l.append(s)
		if l.size() < 2: l = here.filter(func(s): return not _clerks.has(s.id) and not s.old).slice((j - s0) * 7, (j - s0) * 7 + 2)
		var two := []
		for q in 2:
			var s: Soul = l[rg.randi() % l.size()]; l.erase(s); s.work = SPOT + j; s.job = {mart = "마트 점원", gem = "보석상", bar = "바텐더", food = "요리사", wear = "옷 가게 점원", gun = "총포상", lobby = "안내 직원", clinic = "간호사", cops = "민원 담당", cafe = "바리스타", wash = "빨래방 주인", barber = "이발사", gym = "트레이너", church = "목사", books = "사서", arcade = "오락실 직원", hotel = "호텔 직원", museum = "학예사"}.get(d.k, "점원")
			s.legs = []; _leg(s, 7.0 if q == 0 else 18.2, s.home, s.work, "work"); _leg(s, 18.8 if q == 0 else 31.0, s.work, s.home, "home"); two.append(s.id); _clerks[s.id] = j
		d.staff = two
func clerk_of(d: Dictionary) -> int: return d.staff[0 if game.hour >= 7.5 and game.hour < 18.6 else 1]

func _index(s: Soul) -> void:
	var seen := {}
	for e in s.legs:
		var a := at(e[2]); var b := at(e[3]); var n := maxi(1, int(a.distance_to(b) / 60))
		for i in n + 1: var v := a.lerp(b, float(i) / n); seen[Vector2i(floori(v.x / 90), floori(v.y / 90))] = true
	for k in seen:
		if not _cells.has(k): _cells[k] = PackedInt32Array()
		_cells[k].append(s.id)

# ---------- 지금 무엇을 하나 ----------
## 이 시각의 일: [걷고 있는 길 번호 또는 -1, 얼마나 갔나 0~1, 머무는 곳]
func now(s: Soul, h: float) -> Array:
	var best := -1; var bd := 99.0
	for i in s.legs.size(): var d := fposmod(h - s.legs[i][0], 24.0); if d < bd: bd = d; best = i
	var e: Array = s.legs[best]; return [best, bd / e[1], e[3]] if bd < e[1] else [-1, 1.0, e[3]]
func doing(id: int) -> String:
	if away.get(id, -1.0) > game.clock: return "병원에 있음"
	if game.crew.men.has("r%d" % id): return "내 부하로 일하는 중"
	var s := souls[id]; var n := now(s, game.hour)
	if out.has(id) or n[0] >= 0: var e: Array = s.legs[n[0]] if n[0] >= 0 else [0, 0, 0, n[2], ""]; return label(e[3]) + josa(label(e[3]), "으로", "로") + " 가는 중"
	return "집에 있음" if n[2] == s.home else "일하는 중" if n[2] == s.work else label(n[2]) + "에 있음"
func where(id: int) -> Vector2:
	if out.has(id): return Vector2(out[id].x, out[id].z)
	var s := souls[id]; var n := now(s, game.hour); return at(s.legs[n[0]][2]).lerp(at(s.legs[n[0]][3]), n[1]) if n[0] >= 0 else at(n[2])
## 지금 이 가게 안에 있는 손님들
func guests(d: Dictionary, most: int) -> Array:
	var j := spot_of(d); var o := []; if j < 0: return o
	for id in _cells.get(Vector2i(floori(d.at.x / 90), floori(d.at.y / 90)), []): 
		if away.get(id, -1.0) > game.clock or out.has(id) or _clerks.has(id) or game.crew.men.has("r%d" % id): continue
		var n := now(souls[id], game.hour); if n[0] < 0 and n[2] == j: o.append(id)
		if o.size() >= most: break
	return o

## 그 밖에 잠깐 들를 만한 이웃: 지금 집에 있는 동네 사람
func visitors(d: Dictionary, n: int) -> Array:
	var l: PackedInt32Array = _cells.get(Vector2i(floori(d.at.x / 90), floori(d.at.y / 90)), PackedInt32Array()); var o := []
	for _q in 60:
		if l.is_empty() or o.size() >= n: break
		var id := l[randi() % l.size()]; if id in o or out.has(id) or _clerks.has(id) or away.get(id, -1.0) > game.clock or game.crew.men.has("r%d" % id): continue
		var k := now(souls[id], game.hour); if k[0] < 0 and k[2] == souls[id].home: o.append(id)
	return o

# ---------- 거리에 내보내기 ----------
## 가까이에서 걷고 있을 주민을 한 명 찾아 내보낸다
## 시각과 동네에 따라 거리가 붐비는 정도 0~1
const BUSY := [[0, .3], [2, .14], [5, .12], [6.5, .45], [8, .95], [10, .75], [12.5, 1.0], [15, .8], [17.5, 1.0], [20, .8], [22, .6], [24, .3]]
func busy() -> float:
	var i := 0
	while BUSY[i + 1][0] < game.hour: i += 1
	var a: Array = BUSY[i]; var b: Array = BUSY[i + 1]; return lerpf(a[1], b[1], (game.hour - a[0]) / (b[0] - a[0])) * {tower = 1.0, mid = 1.0, old = .9, row = .7, beach = .7, fact = .5, sub = .45, town = .6, wild = .15}.get(World.district(game.px, game.pz), .5) * (1 - .4 * game.weather.rain)

## 거리가 한산하면 근처 안에 있던 주민이 잠깐 볼일을 보러 나온다
var _was := Vector2(1e6, 0); var _new := 0.0
func moved() -> bool: ## 멀리 옮겨 왔거나 막 땅 위로 나왔으면 거리를 한꺼번에 채운다
	var me := Vector2(game.px, game.pz) if not game.me.inside else Vector2(1e6, 0)
	if me.distance_to(_was) > 60: _new = .6
	_was = me; _new -= .2; return _new > 0 and not game.me.inside
func errand() -> bool:
	var me := Vector2(game.px, game.pz); if _near.is_empty(): return false
	for _q in 60:
		var id := _near[randi() % _near.size()]; if out.has(id) or _clerks.has(id) or away.get(id, -1.0) > game.clock: continue
		var s := souls[id]; var n := now(s, game.hour); if n[0] >= 0: continue
		var v := at(n[2]); var d := v.distance_to(me); if d < 9 or d > 95: continue
		var c: Array = World.lchunk.get(World.chunk_of(v.x, v.y) + Vector2i(randi_range(-1, 1), randi_range(-1, 1)), []); if c.is_empty(): continue
		var to: int = s.hang if s.hang >= 0 and randf() < .3 else c[randi() % c.size()]; var l := at(to).distance_to(v); if l < 35 or l > 260: continue
		var y := World.land(v.x, v.y); if y < .6 or City.hits(v.x, v.y, .3, y + .5).size(): continue
		var p := body(id, "ped", v); out[id] = p; p.why = "shop" if to < SPOT else {bar = "bar", food = "food", cafe = "food"}.get(spots[to - SPOT].k, "stroll"); p.dest = to; if not game.people.send(p, at(to)): p.gone = true
		return true
	for _q in 12: # 근처에 나올 사람이 없으면, 밖에서 들어오던 주민을 길 위에 세운다
		var id := _near[randi() % _near.size()]; if out.has(id) or _clerks.has(id) or away.get(id, -1.0) > game.clock: continue
		var g := World.spot(game.px, game.pz, 16, 58 if _new > 0 else 88); if g.is_empty() or g.e.k not in ["st", "main"]: continue
		var v: Vector2 = g.p + g.n * (1 if randf() < .5 else -1) * People._side(g.e); var d := v.distance_to(me); if d < (46 if game.on_screen(v.x, v.y) and _new <= 0 else 14): continue
		var to: int = now(souls[id], game.hour)[2]; if at(to).distance_to(v) < 50: continue
		var y := World.land(v.x, v.y); if y < .6 or City.hits(v.x, v.y, .3, y + .5).size(): continue
		var p := body(id, "ped", v); out[id] = p; p.why = "home" if to == souls[id].home else "back" if to == souls[id].work else "shop"; p.dest = to; if not game.people.send(p, at(to)): p.gone = true
		return true
	return false
func spawn_one() -> bool:
	var c := Vector2i(floori(game.px / 90), floori(game.pz / 90))
	if c != _cell:
		_cell = c; var seen := {}
		for a in range(-1, 2): for b in range(-1, 2): for id in _cells.get(c + Vector2i(a, b), []): seen[id] = true
		_near = PackedInt32Array(seen.keys()); _i = 0
	var me := Vector2(game.px, game.pz); var day := int(game.clock / 24) * 100
	for _q in mini(_near.size(), 90):
		_i = (_i + 1) % _near.size(); var id := _near[_i]; if out.has(id): continue
		var s := souls[id]; var n := now(s, game.hour); if n[0] < 0 or _done.get(id, -1) == day + n[0] or away.get(id, -1.0) > game.clock or game.crew.men.has("r%d" % id): continue
		if game.weather.rain > .5 and s.legs[n[0]][4] in ["stroll", "dog", "shop"] and s.nerve < .7: continue # 비가 많이 오면 볼일은 미룬다
		var e: Array = s.legs[n[0]]; var a := at(e[2]); var v := a.lerp(at(e[3]), n[1]); var d := v.distance_to(me); var door: bool = n[1] * e[1] < .25
		if door:
			v = a; d = v.distance_to(me)
			if d < 9 or d > 100: continue
		else:
			if d > 95 or d < 14: continue
			var g := World.near(v.x, v.y); if g.e.k not in ["st", "main"]: continue
			var f: Vector2 = g.e.dir(g.s); var sd := 1.0 if (v - Vector2(g.x, g.z)).dot(Vector2(-f.y, f.x)) > 0 else -1.0; v = Vector2(g.x, g.z) + Vector2(-f.y, f.x) * sd * People._side(g.e); d = v.distance_to(me); if d < (46 if game.on_screen(v.x, v.y) and _new <= 0 else 14) or d > (58 if _new > 0 else 95): continue
		var y := World.land(v.x, v.y); if y < .6 or City.hits(v.x, v.y, .3, y + .5).size(): continue
		var p := body(id, "ped", v); _done[id] = day + n[0]; out[id] = p; p.why = e[4]; p.dest = e[3]; if not game.people.send(p, at(e[3])): p.gone = true
		return true
	return false

## 주민의 모습. 같은 사람은 언제나 같은 모습이다
func body(id: int, kind: String, v: Vector2) -> People.Person:
	var keep := randi(); seed(id * 7919 + 13); var s := souls[id]; var p: People.Person = game.people.make(kind, v.x, v.y); game.people.dress(p, s); if kind == "ped": Closet.dress(p, World.district(v.x, v.y), game.weather.rain, game.hour)
	seed(keep); p.id = id; p.yaw = randf() * TAU
	var m: Dictionary = mem.get(id, {}); if m.size(): p.met = m.get("a", false)
	return p

# ---------- 기억 ----------
func feel(p: People.Person, d: float, why := "") -> void:
	if p.id < 0: return
	var m: Dictionary = mem.get(p.id, {l = 0.0, n = 0, t = 0.0, w = "", y = "", a = false}); m.l = clampf(m.l + d, -10, 10); m.n += 1; m.t = game.clock; m.w = game.law.wear_key(); if why != "": m.y = why
	mem[p.id] = m; p.seen = 20.0
	if d <= -3: # 소문: 같은 집에 사는 식구도 알게 된다
		var s := souls[p.id]
		for q in range(maxi(0, p.id - 3), mini(souls.size(), p.id + 4)):
			if q != p.id and souls[q].home == s.home: var o: Dictionary = mem.get(q, {l = 0.0, n = 0, t = 0.0, w = "", y = "", a = false}); o.l = clampf(o.l + d * .5, -10, 10); o.t = game.clock; o.w = m.w; o.y = "kin"; mem[q] = o
	if mem.size() > 260: # 가장 옅은 기억부터 잊는다
		var k = mem.keys(); k.sort_custom(func(a, b): return absf(mem[a].l) * 24 - (game.clock - mem[a].t) * .2 > absf(mem[b].l) * 24 - (game.clock - mem[b].t) * .2); for q in k.slice(220): mem.erase(q)
# ---------- 동네 평판 ----------
var hood := {} ## 동네 이름 -> {l 평판 -100~100, ev 소문난 일 [[까닭, 때]…]}
const NAME := ["원수", "요주의 인물", "낯선 사람", "반가운 이웃", "동네 영웅"]
const TALK := {shot = "여기서 총을 쐈다면서요? 무서워서 못 살겠어요.", fight = "사람을 때렸다는 얘기 들었어요.", rob = "강도 짓을 했다는 소문이 있던데요.", run = "차로 사람을 쳤다면서요?", car = "남의 차를 훔쳤다는 얘기가 돌아요.", cop = "경찰을 때렸다는 게 정말이에요?",
	guard = "가게에 든 강도를 막아 줬다면서요!", bag = "가방 도둑을 잡아 줬다는 분이죠?", help = "쓰러진 사람을 일으켜 줬다면서요. 좋은 분이네요.", ball = "농구장에서 봤어요. 잘하던데요!", treat = "술집에서 한 잔씩 돌렸다면서요?", own = "이 동네에 가게를 열었다면서요? 잘되길 빌게요.", sorry = "잘못을 물어 줬다면서요. 다시 봤어요.", gift = "교회에 헌금하셨다면서요. 고마운 분이네요."}
## 동네에 소문이 날 만한 일
func deed(at_: Vector2, why: String, k: float) -> void:
	var n := World.district_name(at_.x, at_.y); if n == "" or absf(k) < .05: return
	if not hood.has(n): hood[n] = {l = 0.0, ev = []}
	var h: Dictionary = hood[n]; var was := rank(n); h.l = clampf(h.l + k, -100, 100); h.ev = h.ev.filter(func(e): return e[0] != why); h.ev.push_front([why, game.clock]); if h.ev.size() > 4: h.ev.pop_back()
	if rank(n) != was: game.hud.toast("%s에서 나는 이제 '%s'" % [n, NAME[rank(n)]])
func rank(n: String) -> int: var l: float = hood.get(n, {}).get("l", 0.0); return 0 if l <= -60 else 1 if l <= -20 else 2 if l < 20 else 3 if l < 60 else 4
func here() -> String: return World.district_name(game.px, game.pz)
func fame() -> float: return hood.get(here(), {}).get("l", 0.0) ## 지금 있는 동네의 평판
## 가게 값: 이 동네에서 평판이 좋거나 점원과 친하면 깎아 준다
func cut() -> float:
	var r := rank(here()); var o: float = [1.25, 1.1, 1.0, .9, .8][r]; var c: People.Person = game.rooms.clerk
	if c and like(c) >= 3: o -= .1
	return o
func meet(p) -> void: ## 이름을 안다
	if p == null or p.id < 0 or mem.get(p.id, {}).get("a", false): return
	feel(p, .6); mem[p.id].a = true
func like(p: People.Person) -> float: ## 나를 겪은 사람은 그 기억대로, 처음 보는 사람은 동네 소문대로
	return mem[p.id].l + clampf(fame() * .02, -1, 1) if p.id >= 0 and mem.has(p.id) else fame() * .032 if p.id >= 0 else 0.0
func hurt(p: People.Person) -> void: ## 크게 다쳐 병원에 실려 간다
	if p.id >= 0: away[p.id] = game.clock + 30.0
func known() -> Array: var k := mem.keys().filter(func(q): return mem[q].a or absf(mem[q].l) >= 2); k.sort_custom(func(a, b): return absf(mem[a].l) + (1 if mem[a].a else 0) > absf(mem[b].l) + (1 if mem[b].a else 0)); return k

const GLAD := ["어, 또 만났네요!", "안녕하세요! 잘 지냈어요?", "반가워요, 오늘은 어디 가요?", "아, 우리 동네 친구!"]
const FOND := ["그때 정말 고마웠어요!", "당신 덕분에 살았어요.", "언제든 커피 한잔 살게요!"]
const FEAR := {hit = ["저, 저 사람이야!", "또 때리려고요? 오지 마요!"], rob = ["내 돈 뺏어 간 사람이다!", "이제 돈 없어요!"], run = ["나를 차로 친 사람이야!", "저 차 조심해요!"], kin = ["우리 식구를 다치게 한 사람이죠?", "당신 얘기 다 들었어요."]}

func tick(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = .25; var me: People.Person = game.me
	for id in out.keys(): if out[id].gone or out[id].id != id: out.erase(id)
	_street()
	_drift(); if game.state != "play": return
	_calls(); _rumor(); var fm := fame()
	for p: People.Person in game.people.list:
		p.seen = maxf(0, p.seen - .25)
		if absf(fm) >= 40 and p.id >= 0 and not mem.has(p.id) and p.seen <= 0 and p.kind == "ped" and p.inside == me.inside and p.down <= 0 and p.call <= 0 and p.flee <= 0 and not game.car and game.stars == 0 and Vector2(p.x - me.x, p.z - me.z).length() < 8 and not City.blocked(p.x, p.z, me.x, me.z, 1.3, p.y, me.y): # 소문을 들은 사람
			p.seen = 30.0; if souls[p.id].nerve > (.6 if absf(fm) >= 60 else .35): continue
			if fm > 0:
				p.hello = 1.6; p.stop = maxf(p.stop, 1.4) if p.stop < 100 else p.stop; game.law.say(p, ["어, 그분 맞죠? 얘기 많이 들었어요!", "우리 동네 자랑이에요!", "덕분에 동네가 살기 좋아졌어요."].pick_random())
				if fm >= 60 and randf() < .3: game.health = game.shops.max_hp; Sfx.play("coin", .5); game.law.say(p, "이거 갓 구운 빵이에요. 하나 드세요!"); game.hud.toast("빵을 받았어요. 체력이 가득 찼어요")
			elif not p.inside: p.flee = 2.6; p.fx = me.x; p.fz = me.z; game.law.say(p, ["저 사람이야… 피하자.", "눈 마주치지 마.", "이 동네에서 나가 줬으면…"].pick_random())
			continue
		if p.id < 0 or p.seen > 0 or not mem.has(p.id) or p.kind not in ["ped", "clerk"] or p.down > 0 or p.call > 0 or p.flee > 0 or p.inside != me.inside or p.hands > 0: continue
		var d := Vector2(p.x - me.x, p.z - me.z).length(); var m: Dictionary = mem[p.id]; var same: bool = m.w == game.law.wear_key()
		if d > (13.0 if same else 5.0) or (game.car and (d > 9 or m.y != "run")) or City.blocked(p.x, p.z, me.x, me.z, 1.3, p.y, me.y): continue
		p.seen = 40.0
		if m.l <= -3:
			var l: Array = FEAR.get(m.y, FEAR.hit); game.law.say(p, l[randi() % l.size()]); m.l += .4
			if p.kind == "clerk": continue
			if souls[p.id].nerve > .86 and m.l > -8 and not game.car: p.kind = "foe"; p.grudge = 14; p.weapon = "fist" # 겁 없는 사람은 덤빈다
			else:
				p.flee = 5; p.fx = me.x; p.fz = me.z
				if m.l <= -5 and game.stars == 0: p.call = 6.0; p.callk = .5; p.calltag = "fight"; p.callwear = game.law.wear_key(); p.flee = 1.5
		elif m.l >= 1 and not game.car:
			if game.stars > 0 and m.l < 3: pass
			elif game.stars > 0: game.law.say(p, "경찰은 저쪽으로 보낼게요. 빨리 가요!"); game.unseen += 3.0
			else:
				p.hello = 1.6; p.stop = maxf(p.stop, 1.4) if p.stop < 100 else p.stop; if p.kind == "ped": p.toward = atan2(me.x - p.x, me.z - p.z)
				var l: Array = FOND if m.l >= 4 else GLAD; game.law.say(p, l[randi() % l.size()])

# ---------- 말 ----------
static func josa(s: String, a: String, b: String) -> String: ## 받침이 있으면 a, 없으면 b
	var c := s.unicode_at(s.length() - 1); if c < 0xac00 or c > 0xd7a3: return b
	var t := (c - 0xac00) % 28; return b if t == 0 or (t == 8 and a == "으로") else a

func line(p: People.Person) -> String: ## 이야기 걸었을 때
	var s := souls[p.id]; var m: Dictionary = mem.get(p.id, {}); var l: float = m.get("l", 0.0); var o := []
	if not m.get("a", false): return "%s%s. %s%s." % [s.name, josa(s.name, "이에요", "예요"), s.job, josa(s.job, "이에요", "예요")]
	var ago: float = game.clock - m.get("t", 0.0); var when := "아까" if ago < 5 else "어제" if ago < 36 else "지난번에"; var y: String = m.get("y", "")
	if randf() < .55: # 나와 있었던 일
		match y:
			"help": return when + " 일으켜 줘서 고마웠어요. 허리는 이제 괜찮아요."
			"bag": return when + " 가방 찾아 준 거, 식구들한테 다 자랑했어요!"
			"ball": return when + " 농구 재밌었어요. 코트에서 또 봐요!"
			"treat": return when + " 사 준 술 잘 마셨어요. 다음엔 내가 살게요."
			"fightoff": return when + " 같이 싸운 거 생각하면 아직도 떨려요!"
			"sorry": return "사과해 줘서 고마워요. 다 지난 일이에요."
			"gift": return "선물은 마음에 들어요? 또 챙겨 줄게요."
			"buy": if m.n > 5: return "늘 오시는 분이네요! 오늘은 싸게 드릴게요."
	var hv: Array = hood.get(here(), {}).get("ev", []); if hv.size() and randf() < .3 and game.clock - hv[0][1] < 72 and TALK.has(hv[0][0]): return TALK[hv[0][0]]
	if s.id in _clerks: o.append("이 가게에서 일한 지 %d년 됐어요." % (1 + s.id % 9))
	match p.why:
		"work": o += ["일하러 가요. %s에서 일해요." % label(s.work), "늦으면 안 되는데… 나중에 봐요!"]
		"back": o += ["점심 먹고 돌아가는 길이에요.", "오후엔 졸려서 큰일이에요."]
		"lunch": o += ["점심 먹으러 가요. 같이 갈래요?", "배고파서 일이 안 돼요."]
		"bar", "food": o += ["%s 가는 길이에요. 자주 가거든요." % label(p.dest), "오늘은 좀 쉬어야겠어요."]
		"home": o += ["집에 가요. %s에 살아요." % label(s.home), "오늘 하루 정말 길었어요."]
		"shop": o += ["살 게 좀 있어서 나왔어요.", "%s 근처는 늘 북적여요." % World.district_name(p.x, p.z)]
		"stroll", "dog": o += ["산책하기 좋은 시간이에요.", "바닷가까지 걸어 볼까 해요."]
		"sub": o += ["지하철이 오늘따라 늦네요.", "%s에서 일해요. 매일 이걸 타요." % label(s.work) if s.work >= 0 else "지하철 구경이 취미예요."]
		_: o += ["여기 단골이에요.", "이 동네는 밤이 더 좋아요."]
	if game.weather.rain > .3: o.append("비가 많이 오네요. 신발이 다 젖었어요.")
	if l >= 4: o.append("장물 창고 쪽은 경찰이 자주 봐요. 조심해요.")
	return o[randi() % o.size()]

# ---------- 거리에서 생기는 일 ----------
# ---------- 원한과 우정 ----------
var _call_t := 200.0; var date := {} ## 부른 친구 {id, at, left, p, gift}
var gang := [] ## 앙갚음하러 온 사람들
var _talked := {} ## 사과한 때, 선물 받은 때

## 시간이 지나면 소문은 옅어진다
func _drift() -> void:
	for n in hood.keys(): var h: Dictionary = hood[n]; h.l = move_toward(h.l, 0, .25 * .012); if absf(h.l) < .5 and h.ev.all(func(e): return game.clock - e[1] > 72): hood.erase(n)
func _quiet() -> bool: return game.state == "play" and game.stars == 0 and game.active < 0 and game.job.is_empty() and not game.jobs.on() and not game.me.inside and not game.fight.in_fight() and game.outdoors.st == "" and not game.hoops.playing() and game.target == null
func _rumor() -> void:
	if gang.size() and gang.all(func(p): return p.ko or p.gone or p.kind != "foe"):
		var won: bool = gang.any(func(p): return p.ko); for p in gang: if not p.ko: p.gone = true
		gang = []; if won: game.hud.toast("앙갚음하러 온 사람들을 물리쳤어요")
	if date.size():
		date.left -= .25; var d: float = date.at.distance_to(Vector2(game.px, game.pz))
		if date.p == null and d < 60: var p := body(date.id, "ped", date.at); out[date.id] = p; p.stop = 1e9; p.seen = 99.0; date.p = p
		if date.p and (date.p.gone or date.p.down > 0 or date.p.kind != "ped"): date = {}; game.target = null; return
		if date.p and d < 2.6 and not game.car: _gift()
		elif date.left <= 0: game.hud.toast("%s%s 기다리다 돌아갔어요" % [souls[date.id].name, josa(souls[date.id].name, "이", "가")]); if date.p: date.p.stop = 0
		if date.size() and date.left <= 0: date = {}; game.target = null
## 가끔 친구가 부르거나, 원한을 품은 집안이 찾아온다
func _calls() -> void:
	_call_t -= .25; if _call_t > 0 or not _quiet(): return
	_call_t = randf_range(170, 320); var me := Vector2(game.px, game.pz); var bad := []; var fine := []
	for id in mem:
		var m: Dictionary = mem[id]; if out.has(id) or game.crew.men.has("r%d" % id) or away.get(id, -1.0) > game.clock: continue
		if m.l <= -5 and m.y in ["hit", "run", "rob", "kin"] and game.clock - m.t > 1.5: bad.append(id)
		elif m.l >= 4.5 and m.a and game.clock - _talked.get("g%d" % id, -99.0) > 40 and at(souls[id].home).distance_to(me) < 1500: fine.append(id)
	if bad.size() and randf() < .35 and game.ties.spite(bad.pick_random()): return
	if bad.size() and randf() < .55 and not game.car: revenge(bad.pick_random())
	elif fine.size(): invite(fine.pick_random())
func revenge(id: int) -> bool:
	var me := Vector2(game.px, game.pz); var s := souls[id]; var v := Vector2.INF
	for q in 72: # 되도록 등 뒤에서 나타난다
		var a: float = game.cam_yaw + PI + (q % 9 - 4) * (.3 if q < 36 else .75); var u := me + Vector2(sin(a), cos(a)) * (13 + (q % 36) * .4); if World.land(u.x, u.y) > .6 and City.hits(u.x, u.y, .6, World.land(u.x, u.y) + .6).is_empty() and not City.blocked(u.x, u.y, me.x, me.y): v = u; break
	if v == Vector2.INF: return false
	var m: Dictionary = mem[id]; var n := 2 + int(m.l <= -8); gang = game.fight.spawn(v, n, {w = ["bat", "fist", "fist"] if m.l > -8 else ["bat", "pistol", "bat"], hp = 46.0, skill = .95, r = 1.6}); var boss: People.Person = gang[0]; dress_as(boss, id)
	var fam := s.name.get_slice(" ", 1); game.law.say(boss, {hit = "나 때린 거 기억하지? 오늘 갚아 준다!", run = "차로 치고 달아나더니, 여기 있었네!", rob = "내 돈 내놔!"}.get(m.y, "우리 식구를 건드리고 무사할 줄 알았어?")); boss.say_t = 4.5; Sfx.play("star", .8); game.hud.toast("%s 집안이 앙갚음하러 왔어요" % fam); m.l += 2.5; m.t = game.clock; return true
func dress_as(p: People.Person, id: int) -> void: var keep := randi(); seed(id * 7919 + 13); game.people.dress(p, souls[id]); Closet.dress(p, World.district(p.x, p.z), game.weather.rain, game.hour); seed(keep); p.umb = false; p.carry = ""
func invite(id: int) -> void:
	var s := souls[id]; date = {id = id, at = _door_of(s), left = 260.0, p = null}; _talked["g%d" % id] = game.clock; game.target = date.at; game.gps_t = 0; Sfx.play("coin", .7); game.hud.toast("%s: 줄 게 있어요. 잠깐 우리 집 앞으로 올래요?" % s.name)
func _door_of(s: Soul) -> Vector2: var v := at(s.home); var e := World.near(v.x, v.y); var c := Vector2(e.x, e.z); return c + (v - c).normalized() * (e.e.w + 1.9)
func _gift() -> void:
	var id: int = date.id; var p: People.Person = date.p; game.me.hello = 1.0; p.toward = atan2(game.px - p.x, game.pz - p.z); p.hello = 1.4; p.stop = 6.0; feel(p, .8, "gift"); var t := ""; var k := id % 5
	match k:
		0: var n := 120 + int(like(p) * 25); game.cash += n; t = "빌려 갔던 셈 치고 받아요.  +$%d" % n
		1: game.fight.armor = 100; t = "이 방탄조끼, 나보다 당신이 필요할 거예요."
		2: game.jobs.rec["bait2"] = game.jobs.rec.get("bait2", 0) + 10; game.jobs.rec["bait"] = 2; t = "새벽에 잡은 살아 있는 미끼 열 개예요!"
		3: game.health = game.shops.max_hp; game.cash += 60; t = "집밥 좀 먹고 가요. 체력이 가득 찼어요"
		_: if game.pick: game.cash += 220; t = "일하고 받은 돈인데 반은 당신 거예요.  +$220"
	if k == 4 and t == "": game.pick = true; t = "이 만능 열쇠, 쓸 데가 있을 거예요."
	game.law.say(p, t); p.say_t = 5.0; Sfx.play("win", .7); date = {}; game.target = null; game.gps = PackedVector2Array(); game.save()

## 미안하다고 하기: 하루에 한 번쯤 마음이 풀린다
func sorry(p: People.Person) -> bool:
	if p.id < 0 or like(p) > -.8 or not mem.has(p.id): return false
	var m: Dictionary = mem[p.id]; var k := "s%d" % p.id; if game.clock - _talked.get(k, -99.0) < 10: game.law.say(p, "아까 들었어요. 생각할 시간을 줘요."); return true
	_talked[k] = game.clock; if m.l <= -7 and randf() < .5: game.law.say(p, "사과로 될 일이 아니에요!"); m.l += .6; return true
	m.l += 2.0; if m.l > -1: m.y = "sorry"
	game.law.say(p, "…알았어요. 다신 그러지 마요." if m.l > -3 else "미안하면 다예요? …그래도 듣긴 들었어요."); p.stop = 3.0; return true

## 가까이 있던 친구가 싸움을 돕는다
func rally(foe_: People.Person) -> void:
	if game.stars > 0: return
	var n: int = game.people.list.filter(func(q): return q.kind == "friend").size()
	for p: People.Person in game.people.list:
		if n >= 2: return
		if p.kind == "ped" and p.id >= 0 and not p.inside and p.down <= 0 and p != foe_ and mem.has(p.id) and mem[p.id].l >= 5 and souls[p.id].nerve > .3 and not souls[p.id].old and Vector2(p.x - game.px, p.z - game.pz).length() < 28: p.kind = "friend"; p.ally = true; p.hp = 180; p.flee = 0; p.stop = 0; n += 1; game.law.say(p, ["내 친구 건드리지 마!", "뒤는 내가 맡을게요!"].pick_random()); feel(p, .5, "fightoff")
func friend(p: People.Person, dt: float) -> void:
	p.cool -= dt; p.speed = 0; var t: People.Person = null; var bd := 32.0
	for q: People.Person in game.people.list: if q.kind == "foe" and not q.ko and q.down < .8 and q.inside == p.inside: var l := Vector2(q.x - p.x, q.z - p.z).length(); if l < bd: bd = l; t = q
	if t == null: p.ally = false; p.kind = "ped"; p.stance = 0; p.e = null; p.did = ""; p.stop = 3.0; p.hello = 1.4; p.toward = atan2(game.px - p.x, game.pz - p.z); game.law.say(p, ["괜찮아요? 큰일 날 뻔했어요.", "우리 꽤 잘 싸우는데요?"].pick_random()); return
	p.stance = 1; if p.at > 0: return
	var d := Vector2(t.x - p.x, t.z - p.z) / maxf(bd, .01); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 10 * dt))
	if bd > 1.35: p.speed = 5.2; People.pace(p, 5.2, dt); game.people.move(p, d.x, d.y, 5.2, dt)
	elif p.cool <= 0: game.fight.start_move(p, ["jab", "cross", "kick"].pick_random()); p.cool = randf_range(.7, 1.3)

var _snatch := 90.0; var bag := {} ## 날치기: {v 뺏긴 사람, t 도둑, got 가방을 되찾았나, left 남은 시간}

## 쓰러진 사람 일으키기
func helpable() -> People.Person:
	if game.car or game.state != "play": return null
	for p: People.Person in game.people.list:
		var d := Vector2(p.x - game.px, p.z - game.pz).length()
		if p.kind == "ped" and p.inside == game.me.inside and d < 2.3 and (p.down > .8 and p.down < 1e6 and not p.air or p.bag == 1 and bag.get("got", false)): return p
	return null
func help(p: People.Person) -> void:
	game.me.yaw = atan2(p.x - game.px, p.z - game.pz); game.me.hello = .8; meet(p)
	if p.bag == 1 and bag.get("got", false):
		var n := randi_range(40, 120); p.bag = 0; p.down = minf(p.down, .7); p.stop = 3; bag = {}; feel(p, 6, "bag"); deed(Vector2(p.x, p.z), "bag", 9); game.cash += n; game.law.shame(-4); game.law.say(p, "제 가방! 정말 고마워요!"); Sfx.play("win", .7); game.hud.toast("가방을 돌려줬어요  +$%s" % game.hud.won(n)); game.save(); return
	var mine: bool = mem.get(p.id, {}).get("y", "") in ["hit", "run", "rob"] and like(p) < 0
	p.ko = false; p.down = .7; p.hp = maxf(p.hp, 25); p.flee = 0; away.erase(p.id); feel(p, 2.0 if mine else 4.0, "" if mine else "help"); deed(Vector2(p.x, p.z), "help", 1.0 if mine else 5.0); game.law.shame(-1.5)
	game.law.say(p, "…사과는 받아 줄게요." if mine else "고마워요. 정말 고마워요!"); Sfx.play("coin", .4)

## 가끔 눈앞에서 가방 날치기가 일어난다
func _street() -> void:
	if bag.size():
		bag.left -= .25; var v: People.Person = bag.v; var t: People.Person = bag.t
		if v.gone or v.ko or bag.left <= 0 or game.state != "play": _drop(); return
		if not bag.got and (t.gone or Vector2(t.x - game.px, t.z - game.pz).length() > 95): game.hud.toast("도둑을 놓쳤어요"); _drop(); return
		if not bag.got and t.down > 0: bag.got = true; bag.left = 90.0; t.bag = 0; Sfx.play("coin"); game.hud.toast("가방을 되찾았어요. 주인에게 돌려주세요")
		return
	_snatch -= .25; if _snatch > 0 or game.car or game.me.inside or game.stars > 0 or game.state != "play" or game.jobs.on() or game.active >= 0 or game.fight.in_fight(): return
	_snatch = 1.0
	for p: People.Person in game.people.list:
		var d := Vector2(p.x - game.px, p.z - game.pz); if p.kind != "ped" or p.inside or p.id < 0 or p.down > 0 or p.flee > 0 or p.did != "walk" or d.length() < 9 or d.length() > 26 or not game.on_screen(p.x, p.z): continue
		var f := Vector2(sin(p.yaw), cos(p.yaw)); var a := Vector2(p.x, p.z) - f * 7; if City.hits(a.x, a.y, .5, p.y + .5).size() or World.land(a.x, a.y) < .6 or City.blocked(a.x, a.y, p.x, p.z, 1.2, p.y, p.y): continue
		snatch(p, a); return
func snatch(p: People.Person, a: Vector2) -> void:
	var t: People.Person = game.people.make("thief", a.x, a.y); t.top = Color("#23262c"); t.legs = Color("#33363c"); t.hat = "beanie"; t.hatc = Color("#15171b"); t.jacket = false; t.bare = false; t.hp = 45; t.yaw = p.yaw
	bag = {v = p, t = t, got = false, left = 75.0}; _snatch = randf_range(150, 280)
func _drop() -> void:
	if bag.is_empty(): return
	bag.v.bag = 0; bag.v.stop = 0; if bag.t.kind == "thief": bag.t.kind = "ped"; bag.t.bag = 0; bag.t.flee = 9; bag.t.fx = game.px; bag.t.fz = game.pz
	bag = {}
## 도둑: 가방을 낚아채고 길을 따라 달아난다
func thief(p: People.Person, dt: float) -> void:
	if bag.get("t") != p or bag.got: p.kind = "ped"; p.flee = 8; p.fx = game.px; p.fz = game.pz; return
	var v: People.Person = bag.v; var d: Vector2
	if p.bag == 0:
		d = Vector2(v.x - p.x, v.z - p.z)
		if d.length() < 1.0:
			p.bag = 2; v.bag = 1; d = d.normalized(); game.people.knock(v, d.x * 5, d.y * 5, .7); v.down = 2.2; game.law.say(v, "도둑이야! 내 가방!"); v.say_t = 5; Sfx.at("fall", Vector3(v.x, v.y + .5, v.z)); game.hud.toast("날치기예요! 도둑을 쫓아가 넘어뜨리세요"); p.did = ""; p.e = null; return
	else:
		var me: People.Person = game.me
		if not p.e: # 나에게서 멀어지는 쪽으로 길을 탄다
			game.people._join(p); var f: Vector2 = p.e.dir(p.s) * (1.0 if p.en == p.e.a else -1.0); if f.dot(Vector2(p.x - me.x, p.z - me.z)) < 0: p.en = p.e.other(p.en); p.q = -p.q
		if p.did == "walk": game.people._along(p)
		elif Vector2(p.tx - p.x, p.tz - p.z).length() < 1.2: game.people._next(p); p.stop = 0
		d = Vector2(p.tx - p.x, p.tz - p.z)
	var l := maxf(d.length(), .01); d /= l; var sp := 5.6 if p.bag == 0 else 5.25; p.speed = sp; People.pace(p, sp, dt); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 9 * dt)); var ox := p.x; var oz := p.z; game.people.move(p, d.x, d.y, sp, dt)
	p.tries = p.tries + 1 if Vector2(p.x - ox, p.z - oz).length() < sp * dt * .4 else maxi(0, p.tries - 1) # 걸리면 옆으로 비켜 간다
	if p.tries > 3: var sd := 1.0 if (p.tries / 40) % 2 == 0 else -1.0; game.people.move(p, -d.y * sd, d.x * sd, sp, dt)
	if p.tries > 160: p.e = null; p.tries = 0

func pack() -> Dictionary:
	var o := {}; for k in mem: o[str(k)] = mem[k]
	return {robbed = game.rooms.grudge, mem = o, clock = game.clock, hood = hood, talked = _talked, homes = game.homes.pack()}
func unpack(d: Dictionary) -> void:
	mem = {}; hood = {}; _talked = {}; date = {}; gang = []; for k in d.get("talked", {}): _talked[k] = float(d.talked[k])
	for n in d.get("hood", {}): var h: Dictionary = d.hood[n]; hood[n] = {l = float(h.get("l", 0)), ev = h.get("ev", []).map(func(e): return [str(e[0]), float(e[1])])}
	game.homes.unpack(d.get("homes", {})); game.rooms.grudge = {}; for k in d.get("robbed", {}): game.rooms.grudge[k] = {t = float(d.robbed[k].t), w = str(d.robbed[k].w)}
	game.clock = float(d.get("clock", game.clock)); var o: Dictionary = d.get("mem", {})
	for k in o: if int(k) < souls.size(): var m: Dictionary = o[k]; mem[int(k)] = {l = float(m.get("l", 0)), n = int(m.get("n", 0)), t = float(m.get("t", 0)), w = str(m.get("w", "")), y = str(m.get("y", "")), a = bool(m.get("a", false))}
