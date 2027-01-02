class_name Turf
extends Node
## 위험한 구역 여덟 곳. 누가 버티고 있는지는 자리마다 정해져 있고, 내가 강해져도 바뀌지 않는다 (rank.gd)
## 처음 몰아내면 큰돈을, 며칠 뒤 다시 모인 무리를 몰아내면 조금 준다

const ZONES := [["올드 마켓 뒷골목", 1, Vector2(-330, 620), 400], ["이스트 리지 골목", 1, Vector2(620, -1250), 400], ["캐너리 뒷거리", 2, Vector2(1000, 200), 1200], ["웨스트게이트 굴다리", 2, Vector2(-760, -120), 1200],
	["이스트 피어 창고 거리", 3, Vector2(760, 560), 3000], ["아이언 베이 부두", 3, Vector2(-1080, 900), 3500], ["포트 그레이슨 밀수 부두", 4, Vector2(420, -6700), 8000], ["블랙손 산 은신처", 4, Vector2(-3050, -6300), 8000]]
const BACK := 72.0 ## 다시 모이기까지(게임 시간)
const FAR := 130.0
var game; var spots := []; var on := -1; var foes := []; var live := false; var _t := 0.0; var _told := -1

func setup(g) -> void: game = g; spots = ZONES.map(func(z): return Town.walk(z[2]))
func won(i: int) -> bool: return game.jobs.rec.has("turf%d" % i)
func quiet(i: int) -> bool: var c: float = game.jobs.rec.get("turf%d" % i, -1e9); return game.clock < c + BACK and game.clock >= c - 1.0
func count() -> int: return range(ZONES.size()).filter(won).size()
func pay(i: int) -> int: return int(ZONES[i][3] * (.35 if won(i) else 1.0))
func _idle() -> bool: return game.state == "play" and game.active < 0 and game.job.is_empty() and not game.jobs.on() and not game.me.inside and game.crew.gang.is_empty()

func tick(dt: float) -> void:
	if game.state == "title": return
	_t -= dt; if _t > 0: return
	_t = .25; var me := Vector2(game.px, game.pz)
	if on >= 0:
		if live: return
		if spots[on].distance_to(me) > FAR or not _idle() or game.stars > 0: drop(); return
		if foes.any(func(f): return not f.wait or f.ko): live = true; game.job = {own = true}; game.target = null; Sfx.play("star", .7)
		return
	for i in ZONES.size():
		var d: float = spots[i].distance_to(me)
		if d > 150:
			if _told == i: _told = -1
		elif not quiet(i) and _idle() and game.stars == 0 and not game.wings.aloft():
			if _told != i and d < 125: _told = i; game.hud.toast("위험한 구역  %s  %s  ·  %s" % [Rank.stars(ZONES[i][1]), ZONES[i][0], Rank.advice(game, ZONES[i][1])])
			if d < 90 and absf(game.me.y - City.ground(me.x, me.y)) < 12: _spawn(i)
			return
## 표시 둘레에서 무리가 서 있을 만큼 트인 곳
func _room(o: Vector2) -> Vector2:
	var best := o; var most := -1
	for k in 25:
		var v := o + Vector2.from_angle(k * 2.4) * k * 1.3; var y := City.ground(v.x, v.y); var n := 0
		if World.land(v.x, v.y) < .5 or not City.hits(v.x, v.y, .5, y + .6).is_empty(): continue
		for a in 12: var u := v + Vector2.from_angle(a * TAU / 12) * (3.0 + 2.5 * (a % 2)); n += int(World.land(u.x, u.y) > .5 and City.hits(u.x, u.y, .5, City.ground(u.x, u.y) + .6).is_empty() and not City.blocked(v.x, v.y, u.x, u.y, 1.0))
		if n > most: most = n; best = v
		if n == 12: break
	return best
func _spawn(i: int) -> void:
	var n: int = ZONES[i][1]; var o := Rank.foes(n, {r = 6.0, wait = true}); if won(i) == false and Jobs.CHIEF[n] > 0: o.boss = Jobs.CHIEF[n]
	on = i; live = false; foes = game.fight.spawn(_room(spots[i]), Jobs.BAND[n], o)
## 싸우는 동안 매 프레임. 진행 중이면 참
func step() -> bool:
	if not live: return false
	var n := foes.filter(func(f): return not f.ko and not f.gone and f.kind == "foe").size(); game.hud.objective = "%s의 무리를 몰아내세요  ·  %d명 남음" % [ZONES[on][0], n]
	if n == 0:
		var i := on; var p := pay(i); var first := not won(i); game.jobs.rec["turf%d" % i] = game.clock; on = -1; live = false; foes = []; game.estate._clear(); game.cash += p; game.law.shame(-4); game.hud.passed(ZONES[i][0], p)
		game.hud._title = "위험한 구역을 정리했어요" if first else "다시 몰아냈어요"; game.hud._sub = "+$%s  ·  위험한 구역 %d/%d" % [game.hud.won(p), count(), ZONES.size()]; Sfx.play("win"); game.save()
	elif spots[on].distance_to(Vector2(game.px, game.pz)) > FAR: drop(); game.estate._clear(); game.hud.toast("위험한 구역에서 물러났어요")
	return true
func drop() -> void:
	for f in foes: if not f.ko: f.gone = true
	foes = []; on = -1; live = false
