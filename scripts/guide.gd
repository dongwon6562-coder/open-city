class_name Guide
extends Node
## 처음 하는 사람 안내: 그 자리에 갔을 때 한 번씩만 나오는 짧은 도움말과, 지도 옆 "할 거리" 목록.
## 본 도움말은 game.jobs.rec의 tip_이름에 남고, 조작 설정에서 끌 수 있다

const GAP := 22.0; const LONG := 6.5 ## 도움말 사이의 틈, 떠 있는 시간(초)
const TIPS := {
	walk = "왼쪽을 밀면 걷고, 원 밖까지 밀면 달려요. 오른쪽을 끌면 둘러봐요",
	menu = "오른쪽 위 일시정지를 누르고 “할 거리”를 보면 가까운 놀거리를 찾아 줘요",
	car = "자동차 단추를 누르면 타요. 남의 차를 타는 걸 누가 보면 신고해요",
	sky = "지도의 할 거리에서 “하늘 날기”를 고르면 헬기와 비행기가 있는 곳을 알려 줘요. 사거나 훔쳐 탈 수 있어요",
	drive = "손 브레이크를 누르고 꺾으면 미끄러지며 돌아요",
	stars = "별이 뜨면 경찰 눈에서 벗어나 숨으세요. 옥상과 물속에서는 따돌리기 쉬워요",
	ladder = "이 사다리로 옥상에 갈 수 있어요. 옥상에는 사람도 있고 지도 조각도 숨어 있어요",
	roof = "옥상 끝으로 달리다 점프하면 옆 건물로 건너뛰어요",
	sea = "바다로 걸어 들어가면 헤엄쳐요. 이 도시 바다 밑에는 배가 여덟 곳 가라앉아 있어요",
	dive = "반짝이는 것에 다가가면 건질 수 있어요. 숨은 지도 둘레의 하늘색 고리예요",
	fish = "부두 끝에서 낚시할 수 있어요. 물면 “챔질!”, 그다음엔 줄이 끊어지지 않게 감아요",
	hunt = "흰 발자국 표시로 가서 “흔적 살피기”를 누르면 발자국이 빛나요. 바람을 마주 보고 다가가세요",
	kill = "쓰러진 짐승 옆에서 “손질하기”를 누르세요. 가죽과 고기는 사냥용품점에서 사요",
	camp = "불가에 앉으면 고기와 물고기를 굽거나 잘 수 있어요. 텐트가 있으면 숲 어디서나 야영해요",
	horse = "말 옆에서 “타기”를 누르면 탈 수 있어요",
	shop = "문 앞에서 “들어가기”를 누르면 가게에 들어가요",
	job = "여기서 부업을 할 수 있어요. 돈을 버는 가장 쉬운 길이에요",
	metro = "지하철역이에요. 계단으로 내려가면 다른 동네로 빨리 갈 수 있어요",
	court = "농구장이에요. 공을 잡고 던져 보세요",
	friend = "도와준 사람은 나를 기억해요. 쫓길 때 집에 숨겨 주고, 말을 걸면 귀띔도 해 줘요",
	grudge = "원한을 산 사람은 앙갚음하러 와요. “아는 사람”에서 누르면 집으로 찾아가 사과할 수 있어요",
	bar = "술집 계산대의 “사람”에서 함께 싸우고 가게를 지켜 줄 부하를 구할 수 있어요",
	low = "체력이 낮아요. 밥집에서 먹거나 잠깐 숨어 있으면 나아져요"}
var game; var text := ""; var show_t := 0.0; var _t := 1.0; var _wait := 6.0; var _play := 0.0; var _last := ""; var _nth := 0

func setup(g) -> void: game = g
func seen(k: String) -> bool: return game.jobs.rec.has("tip_" + k)
## 지금 보여 줄 만한 도움말
func want() -> String:
	var me: People.Person = game.me; var v := Vector2(game.px, game.pz); var inside: bool = me.inside
	if game.stars > 0: return "stars" if not seen("stars") else ""
	if game.moves.swims(me): return "dive" if not seen("dive") and game.moves.eye else ""
	if not me.mo.is_empty() or me.down > 0 or inside: return ""
	if not seen("walk"): return "walk"
	if not seen("low") and game.health < 35: return "low"
	if game.car: return "drive" if not seen("drive") and game.car.speed() > 12 and not Rides.boat(game.car) and not Wings.air(game.car) else ""
	if not seen("ladder") and game.moves.label() == "사다리 오르기": return "ladder"
	if not seen("roof") and me.y > City.ground(v.x, v.y) + 5 and City.stand(v.x, v.y, me.y) != null: return "roof"
	if not seen("camp") and game.camp.label() == "불가에 앉기": return "camp"
	if not seen("kill") and game.hunt.carcass() != null: return "kill"
	if not seen("hunt") and game.hunt.wild() and game.hunt.trails.values().any(func(T): return game.hunt._alive(T) and Array(T.clue).any(func(i): return i >= 0 and i < T.p.size() and T.p[i].distance_to(v) < 24)): return "hunt"
	if not seen("horse") and game.saddle.near() != null: return "horse"
	if not seen("fish") and World.piers.any(func(q): var o: Vector2 = v - q.a; var s0: float = o.dot(q.d); return s0 > -4 and s0 < q.L + 2 and absf(o.x * q.d.y - o.y * q.d.x) < 3): return "fish"
	if not seen("court") and World.courts.any(func(q): return q.at.distance_to(v) < 12): return "court"
	if not seen("metro") and Metro.stations.any(func(q): return q.at.distance_to(v) < 9): return "metro"
	if not seen("bar") and game.rooms.near_door().get("k", "") == "bar": return "bar"
	if not seen("friend") and game.folk.mem.values().any(func(q): return q.l >= Ties.CLOSE): return "friend"
	if not seen("grudge") and game.folk.mem.values().any(func(q): return q.l <= -3): return "grudge"
	var s: Dictionary = game.shops.near()
	if not s.is_empty(): return ("job" if not seen("job") else "") if s.k == "job" else "shop" if not seen("shop") else ""
	if not seen("sea") and World.land(v.x, v.y) < 1.6 and me.y < 2.5 and _shore(v): return "sea"
	if not seen("car") and game.nearest_car() != null: return "car"
	return "menu" if not seen("menu") and _play > 240 else "sky" if not seen("sky") and _play > 150 and seen("car") else ""
func _shore(v: Vector2) -> bool:
	for q in 8: var o := v + Vector2.from_angle(q * TAU / 8) * 9; if World.land(o.x, o.y) < World.SEA - .5: return true
	return false
func tick(dt: float) -> void:
	show_t -= dt; _wait -= dt; _play += dt; _t -= dt
	if _t > 0: return
	_t = .5; if not game.opt.tips or game.state != "play" or game.hud._toast_t > 0 or game.hud._title_t > 0 or show_t > 0 or game.jobs.on() or _wait > 0 and game.stars == 0: return
	var k := want(); if k == "": return
	game.jobs.rec["tip_" + k] = 1; text = TIPS[k]; show_t = LONG; _wait = GAP; Sfx.play("tap", .35, 1.4)

# ---------- 할 거리 ----------
## [이름, 곁말, 갈 곳들, 색]. 갈 곳은 가까운 차례로 누를 때마다 다음으로 넘어간다
func things() -> Array:
	var R: Relics = game.relics; var S: Sights = game.sights; var wr := []; for i in Relics.WRECKS.size(): if R.known(i) and not R.has("rel%d" % i): wr.append(Relics.WRECKS[i].at)
	if wr.is_empty() and not R.has("rel0"): wr.append(Relics.WRECKS[0].at)
	var mp := []; for i in Relics.MAPS.size(): if not R.has("map%d" % i): mp.append(Relics.MAPS[i])
	var si := []; for i in S.list.size(): if not S.seen(i): si.append(S.list[i][1])
	var jobs := []; var boats := []; for p in game.shops.places: if p.k == "job": jobs.append(p.at)
	for p in game.shops.places: if p.k == "boat": boats.append(p.at)
	var airs := []; for p in game.shops.places: if p.k == "air": airs.append(p.at)
	var pens := []; for k in World.side: for s in World.side[k]: if s[2] == "pasture": pens.append(s[0])
	var bars := []; for p in game.rooms.list: if p.k == "bar": bars.append(p.at + p.street * 2)
	var war := []; for i in game.crew.open_lairs(): war.append(game.crew.spots[i])
	return ([["핀치 패 근거지", "%d/4 무너뜨림" % game.crew.lairs.size(), war, "#e8502f"]] if war.size() else []) + [["위험한 구역", "%d/%d 정리함" % [game.turf.count(), Turf.ZONES.size()], range(Turf.ZONES.size()).filter(func(i): return not game.turf.quiet(i)).map(func(i): return game.turf.spots[i]), "#e8502f"], ["부하 구하기", "술집", bars, "#ff9a5a"], ["부업과 레이스", "돈 벌기", jobs, "#ffe14d"], ["가라앉은 배", "보물 %d/%d" % [R.count("rel", 8), 8], wr, "#6fd3e8"], ["옥상의 지도 조각", "%d/%d" % [R.maps(), Relics.MAPS.size()], mp, "#d8c49a"], ["볼거리", "%d/%d" % [S.count(), S.list.size()], si, "#ffc22e"],
		["사냥", "가죽 팔기, 텐트", game.shops.places.filter(func(p): return p.id in ["gun4", "gun5"]).map(func(p): return p.at), "#c9a26a"], ["낚시", "%d가지 잡음" % game.outdoors.kinds(), World.piers.map(func(q): return q.a + q.d * (q.L - 4)), "#6fd3e8"], ["하늘 날기", "비행기와 헬기 가게", airs, "#9fd0ff"], ["하늘 고리", "%d/3 기록 세움" % game.wings.hoops.done(), game.wings.hoops.starts(), "#4fc3ff"], ["배 타기", "보트 가게", boats, "#4fd6c0"], ["목장의 말", "말 타기", pens, "#c99a6a"], ["농구", "3점 대결, 1대1", World.courts.map(func(q): return q.at), "#ff8a3a"], ["놀이기구", "관람차, 롤러코스터", Sights.RIDES.keys().map(func(k): return S.door(k)), "#ff9ad0"], ["불가와 온천", "쉬면 체력이 차요", game.outdoors.fires.map(func(q): return q[0]), "#ff9a55"]]
func near(l: Array) -> Array: var me := Vector2(game.px, game.pz); var o := l.duplicate(); o.sort_custom(func(a, b): return a.distance_squared_to(me) < b.distance_squared_to(me)); return o
func go(k: String, l: Array) -> void:
	var o := near(l); if o.is_empty(): return
	_nth = (_nth + 1) % mini(5, o.size()) if k == _last else 0; _last = k; game.hud._goto(o[_nth])
