class_name Chats
extends RefCounted
## 길에서 만난 사람들의 이야기: 둘이나 셋이 마주 서서 차례로 말하고 손짓하고 듣는다. 밀치거나 총을 들면 반응한다

class Talk:
	var who := []; var c := Vector2.ZERO; var yaw := 0.0; var k := "small"; var t := 0.0; var stay := 30.0; var turn := 0; var left := 0.0 ## 사람들, 가운데 자리와 방향, 이야기 종류, 지난 시간, 머물 시간, 말하는 사람, 남은 차례
	var line := -1; var set := []; var sore := 0.0; var push := 0; var stare := 0.0; var laugh := 0.0; var seed := randi() ## 대사 차례, 화난 시간, 밀친 횟수, 지켜본 시간, 웃는 시간

const NEAR := 62.0; const MOST := 4
## 이야기 종류마다 [말하는 얼굴, 듣는 얼굴, 손짓들]
const KIND := {
	small = [["", "smile", ""], ["", "smile", ""], ["open", "chest", "one", "rest"]],
	joke = [["smile", "laugh", "smile"], ["smile", "laugh", "laugh"], ["open", "wide", "one", "point"]],
	gossip = [["shock", "doubt", ""], ["shock", "doubt", "laugh"], ["close", "point", "one"]],
	argue = [["angry", "yell", "angry"], ["angry", "doubt", "angry"], ["chop", "point", "wide", "chop"]],
	sad = [["sad", "sad", ""], ["sad", "", "sad"], ["chest", "rest", "one"]]}
const LINES := {
	small = [["오랜만이다! 잘 지냈어?", "응, 요즘 일이 좀 많았어.", "그래도 얼굴은 좋아 보이네.", "주말에 커피 한잔하자."], ["새로 생긴 가게 가 봤어?", "아직. 어때?", "줄이 길긴 한데 맛있어.", "그럼 다음에 같이 가자."], ["버스가 왜 이렇게 안 와?", "길이 막히나 봐.", "그냥 걸어갈까?", "조금만 더 기다려 보자."], ["이사는 잘 끝났어?", "겨우. 상자가 아직 산더미야.", "도와줄까?", "정말? 점심 살게!"]],
	joke = [["그래서 내가 문을 열었는데…", "설마 또 그 고양이야?", "응, 내 의자에 앉아 있더라!", "하하, 이제 네 집이 아니네."], ["사장님이 회의 중에 졸았어.", "진짜로?", "코까지 골았다니까!", "아, 나도 봤어야 했는데!"], ["어제 농구하다가 넘어졌어.", "또? 몇 번째야?", "이번엔 심판 위로 넘어졌어.", "하하하, 그만 웃겨!"]],
	gossip = [["너 그 얘기 들었어?", "무슨 얘기?", "3층 사는 사람, 복권 됐대!", "말도 안 돼. 진짜야?"], ["어젯밤에 사이렌 소리 들었지?", "응, 한참 울리던데.", "바로 옆 골목이었대.", "요즘 밤에는 무섭다니까."], ["둘이 헤어졌대.", "누구한테 들었어?", "다들 알고 있던데?", "난 전혀 몰랐어."]],
	argue = [["돈은 언제 갚을 건데?", "다음 주에 준다고 했잖아!", "그 말만 벌써 세 번째야.", "이번엔 진짜라니까!"], ["왜 전화를 안 받아?", "회의 중이었다고!", "세 시간 동안?", "그만 좀 해, 사람들 보잖아."], ["거긴 내가 먼저 섰어.", "무슨 소리야, 내가 먼저지.", "아까부터 있었거든?", "됐어, 마음대로 해."]],
	sad = [["결국 가게 문을 닫기로 했어.", "아… 많이 힘들었겠다.", "십 년이나 했는데.", "오늘은 내가 저녁 살게."], ["강아지가 아직 안 돌아왔어.", "전단지는 붙였어?", "응, 동네마다 다.", "같이 찾아보자. 걱정 마."]]}
const PUSHED := ["어, 조심 좀 해요!", "앞 좀 보고 다녀요!", "아야! 뭐예요?", "지금 밀었어요?"]
const PUSHED2 := ["또 그러면 가만 안 있어요!", "정말 왜 이래요?", "그만하라고요!"]
const STARE := ["…무슨 일이에요?", "우리한테 볼일 있어요?", "저기, 뭘 그렇게 봐요?"]
const GUN := ["초, 총이다!", "쏘지 마세요!", "뛰어!"]

var st: Street; var game; var list: Array[Talk] = []; var _t := 0.0; var _gun := 0.0; var _met := {} ## 이미 이야기한 사람은 한동안 다시 서지 않는다
func _free(p: People.Person) -> bool: return st.free_(p) and (p.hab.is_empty() or not game.on_screen(p.x, p.z)) and p.hat != "hard" and _met.get(p, 0.0) < st._clock and p.e != null and not p.umb and p.ride.is_empty()

## 두 사람이 설 자리: 길가의 안쪽, 지나는 사람을 덜 막는 곳
func _spot(p: People.Person) -> Array:
	var g := World.near(p.x, p.z, p.y); if g.e.k not in ["st", "main", "alley"]: return []
	var f: Vector2 = g.e.dir(g.s); var n := Vector2(-f.y, f.x); if (Vector2(p.x, p.z) - Vector2(g.x, g.z)).dot(n) < 0: n = -n
	if g.s < g.e.sa + 3 or g.s > g.e.len - g.e.sb - 3: return [] # 모퉁이는 비워 둔다
	for off: float in [3.7, 3.2, 1.5]:
		var c: Vector2 = Vector2(g.x, g.z) + n * (float(g.e.w) + off); var y: float = City.ground(c.x, c.y, p.y); if absf(y - p.y) > .6 or y < .6: continue
		if City.hits(c.x, c.y, .95, y + .5).is_empty() and not list.any(func(T): return T.c.distance_to(c) < 7) and not st._still.any(func(e): return (e[0] as Vector2).distance_to(c) < e[1] + 1.3): return [c, atan2(f.x, f.y) + randf_range(-.5, .5)]
	return []
func _place(T: Talk, i: int) -> Array: # 셋이면 세모로, 둘이면 마주 보되 조금 비스듬히
	var n := T.who.size(); var a := T.yaw + TAU * i / n; var r := .50 if n == 2 else .62; if T.k == "gossip": r -= .06
	var v := T.c + Vector2(sin(a), cos(a)) * r; return [v, a + PI + (.16 if n == 2 else 0.0)]

func _scan() -> void:
	for p in _met.keys(): if not is_instance_valid(p) or p.gone or _met[p] < st._clock: _met.erase(p)
	if game.me.inside or game.weather.rain > .25 or list.size() >= MOST: return
	var L: Array = game.people.list.filter(func(p): return _free(p) and st.live_(Vector2(p.x, p.z), NEAR)); if L.size() < 5: return # 한산하면 걷는 사람을 남겨 둔다
	if list.size() >= maxi(1, L.size() / 5): return
	for p: People.Person in L:
		var see: bool = game.on_screen(p.x, p.z); var mates := []
		for q: People.Person in L:
			if q == p: continue
			var d := Vector2(p.x - q.x, p.z - q.z).length(); if d > (7.0 if see or game.on_screen(q.x, q.z) else 26.0) or absf(p.y - q.y) > 1: continue
			mates.append([d, q])
		if mates.is_empty() or randf() < .4: continue
		mates.sort_custom(func(a, b): return a[0] < b[0]); var S := _spot(p); if S.is_empty(): continue
		var m := [p, mates[0][1]]; if mates.size() > 1 and randf() < .3: m.append(mates[1][1])
		start(m, S[0], S[1], not see and Vector2(S[0].x - game.px, S[0].y - game.pz).length() > 12 and not game.on_screen(S[0].x, S[0].y)); return

## 이야기를 시작한다. now면 보이지 않는 곳이니 바로 자리에 세운다
func start(m: Array, c: Vector2, yaw: float, now := false, k := "") -> Talk:
	var T := Talk.new(); T.who = m; T.c = c; T.yaw = yaw; T.stay = randf_range(22, 65); T.k = k if k != "" else ["small", "small", "small", "joke", "joke", "gossip", "argue", "sad"].pick_random(); T.set = LINES[T.k].pick_random(); T.left = .8; list.append(T)
	for i in m.size():
		var p: People.Person = m[i]; p.duty = {k = "chat", talk = T, i = i, was = p.goal.duplicate(), dest = p.dest, g = ["rest", 0.0]}; p.act = {}; p.umb = false
		if now: var a := _place(T, i); p.x = a[0].x; p.z = a[0].y; p.y = City.ground(p.x, p.z, p.y); p.yaw = a[1]; p.yaw0 = a[1]; p.from = Vector3.INF; T.t = randf_range(3, 12)
	return T
## 헤어진다. 손을 흔들고 가던 길을 간다
func _end(T: Talk, bye := true) -> void:
	list.erase(T)
	for p: People.Person in T.who: if p.duty.get("talk") == T: leave(p, bye and T.sore <= 0 and T.k != "argue")
func leave(p: People.Person, bye := false) -> void:
	var g: Dictionary = p.duty.get("was", {}); p.duty = {}; p.act = {}; p.mate = null; p.say_t = 0; p.say = ""; p.feel_t = 0; p.e = null; p.did = ""; _met[p] = st._clock + randf_range(60, 150)
	if g.size(): p.goal = g; p.was = 1.0
	if bye: p.hello = 1.3; p.stop = 1.1

func tick(dt: float) -> void:
	_t -= dt; if _t <= 0: _t = .8; _scan()
	_brush(dt); _guns(dt)
	for T: Talk in list.duplicate():
		T.t += dt; T.sore = maxf(0, T.sore - dt); T.laugh = maxf(0, T.laugh - dt)
		T.who = T.who.filter(func(p): return is_instance_valid(p) and not p.gone and p.duty.get("talk") == T)
		if T.who.size() < 2 or T.t > T.stay and T.left <= .1 or game.weather.rain > .4 or not st.live_(T.c, NEAR + 30): _end(T, T.who.size() > 1); continue
		if T.sore > 0 or not T.who.all(func(p): return p.duty.get("there", false)): continue
		_stare(T, dt); T.left -= dt
		if T.left <= 0: _next(T)
func _next(T: Talk) -> void:
	T.turn = (T.turn + 1) % T.who.size(); T.line += 1; T.left = randf_range(2.2, 4.2); var s: People.Person = T.who[T.turn]; var K: Array = KIND[T.k]
	for p: People.Person in T.who: p.say_t = 0; p.say = ""
	if T.line >= T.set.size() + 2: T.line = 0; T.set = LINES[T.k].pick_random() # 잠깐 말없이 웃거나 둘러본 뒤 다른 이야기를 한다
	if T.line >= T.set.size(): T.left = randf_range(1.0, 2.0); return
	if Vector2(s.x - game.px, s.z - game.pz).length() < 7.5 and not game.car: s.say = T.set[T.line]; var c := Voice.street(s); if c: T.left = c.len + randf_range(.55, 1.1)
	s.say_t = T.left - .5
	s.feel = (K[0] as Array).pick_random(); s.feel_t = T.left; s.duty.g = [(K[2] as Array).pick_random(), 0.0]
	for p: People.Person in T.who:
		if p == s: continue
		p.feel = (K[1] as Array).pick_random(); p.feel_t = T.left; p.duty.g = [["rest", "rest", "arms", "hips"].pick_random() if p.duty.g[0] in ["open", "chop", "wide", "one", "point", "chest", "close"] else p.duty.g[0], p.duty.g[1]]
		if p.feel == "laugh" and randf() < .5: T.laugh = 1.5; Sfx.voice("laugh", p.fem, Vector3(p.x, p.y + 1.6, p.z), .38)

## 서 있는 몸: 자리로 걸어가 마주 보고, 말하는 사람은 손짓을, 듣는 사람은 고갯짓을 한다
func drive(p: People.Person, dt: float) -> bool:
	var T: Talk = p.duty.get("talk"); if T == null or T not in list: leave(p); return false
	var i := T.who.find(p); if i < 0: leave(p); return false
	var a := _place(T, i); var yaw: float = a[1]; var me := Vector2(game.px - p.x, game.pz - p.z)
	if T.sore > 0: yaw = atan2(me.x, me.y)
	var there := st.walk(p, a[0], yaw, dt, p.walk, .10); p.duty.there = there or p.duty.get("there", false) and Vector2(p.x, p.z).distance_to(a[0]) < .5; if not there: p.act = {}; return true
	var talk := p.say_t > 0 and T.sore <= 0; var s: People.Person = T.who[T.turn % T.who.size()]
	p.mate = null if T.sore > 0 else T.who[(i + 1 + (int(T.t / 2.3) % (T.who.size() - 1))) % T.who.size()] if talk or s == p else s
	p.nod = 0.0 if talk or p.feel in ["angry", "laugh"] else pow(maxf(0, sin(T.t * 1.1 + i * 2)), 8) * sin(T.t * 11) * .11; if p.feel == "laugh": p.nod = .10 + .03 * sin(T.t * 14)
	var g: Array = p.duty.g; g[1] += dt; var A := hands(p, "rest" if T.sore > 0 else g[0], g[1], talk); if p.feel == "laugh" and not talk: A.lean = .07 + .02 * sin(T.t * 14)
	if T.k == "gossip": A.lean = A.get("lean", 0.0) + .07
	Street.ease_(p, A, dt, 7.0); return true

## 손짓: 어깨 높이에서 잰 두 손의 자리. 사람마다, 때마다 조금씩 다르다
static func hands(p: People.Person, k: String, t: float, talk: bool) -> Dictionary:
	var b := sin(t * 5.1 + p.phase0) * .5 + sin(t * 3.3) * .5; var c := maxf(0, sin(t * 7.0)); var R := Vector3(-.17, -.50, .06); var L := Vector3(.17, -.50, .06); var f := .45; var tw := 0.0; var ro := 0.0; var le := 0.0
	var pr := Vector3(-.75, -.7, -.45); var pl := Vector3(.75, -.7, -.45)
	match k:
		"open": R = Vector3(-.20 - .03 * b, -.27 + .035 * b, .31); L = Vector3(.20 + .03 * b, -.29 + .03 * b, .29); f = .12; le = .03
		"one": R = Vector3(-.18 - .05 * b, -.22 + .05 * b, .31 + .02 * c); f = .15; tw = .08
		"point": R = Vector3(-.30, -.12 + .03 * b, .38) if fmod(t, 4.0) < 1.6 else Vector3(-.17, -.26 + .04 * b, .27); f = .55; tw = .12
		"chest": R = Vector3(.02, -.17 + .008 * b, .19); f = .1; le = .02
		"chop": R = Vector3(-.13, -.20 - .11 * c, .35 + .03 * c); f = .08; le = .06 + .03 * c; if p.seed > .5: L = Vector3(.13, -.24 - .09 * c, .31); f = .1
		"wide": R = Vector3(-.36 - .03 * b, -.13 + .03 * b, .23); L = Vector3(.36 + .03 * b, -.13 - .03 * b, .23); f = .02; ro = .02 * b
		"close": R = Vector3(-.06, -.03, .20); f = .2; le = .06 # 손으로 입을 가리고
		"arms": R = Vector3(.10, -.245, .185); L = Vector3(-.10, -.285, .165); f = .5; pr = Vector3(-.7, -.8, -.1); pl = Vector3(.7, -.8, -.1)
		"hips": R = Vector3(-.19, -.38, .03); L = Vector3(.19, -.38, .03); f = .5; pr = Vector3(-1, .1, -.45); pl = Vector3(1, .1, -.45)
		_: R += Vector3(0, .008 * b, 0)
	if p.long and k == "arms": R += Vector3(0, -.03, .02); L += Vector3(0, -.03, .02)
	if p.carry != "": L = Vector3(.17, -.50, .06) # 가방 든 손은 그대로
	return {r = Street.h(p, R.x, R.y, R.z), l = Street.h(p, L.x, L.y, L.z), pr = pr, pl = pl, fist = f, lean = le, twist = tw * (1.0 if talk else .5), roll = ro, hx = sin(t * .5 + p.phase0) * .02}

# ---------- 나에게 하는 반응 ----------
func _tell(p: People.Person, s: String, feel: String, sec := 2.2) -> void: game.law.say(p, s); p.say_t = sec; Mien.show(p, feel, sec + .6)
## 가만히 가까이서 지켜보면 쳐다본다
func _stare(T: Talk, dt: float) -> void:
	var d := Vector2(game.px, game.pz).distance_to(T.c); T.stare = T.stare + dt if d < 1.9 and game.me.speed < .3 and not game.car and game.me.act.is_empty() else maxf(0, T.stare - dt)
	if T.stare > 5: T.stare = -14; T.sore = 2.4; for p in T.who: p.say_t = 0; p.say = ""; Mien.show(p, "doubt", 2.6)
	if T.stare == -14: _tell(T.who[T.turn % T.who.size()], STARE.pick_random(), "doubt")
## 걸어가다 사람을 밀치면 밀리고 화낸다
func _brush(dt: float) -> void:
	var me: People.Person = game.me; if game.car or me.inside or me.down > 0 or me.hidden or not me.ride.is_empty() or not me.duty.is_empty(): return
	for p: People.Person in game.people.list:
		if p == me or p.kind != "ped" or p.down > 0 or p.hidden or p.inside or p.duty.has("bus") or p.duty.has("in") or p.stag > 0: continue
		var d := Vector2(p.x - me.x, p.z - me.z); if absf(d.x) > .6 or absf(d.y) > .6 or absf(p.y - me.y) > 1: continue
		var l := d.length(); if l > .52 or l < .001: continue
		d /= l; var f := Vector2(sin(me.yaw), cos(me.yaw)); var hit: bool = me.speed > .8 and f.dot(d) > .1
		if p.duty.has("fix"): me.x -= d.x * (.52 - l); me.z -= d.y * (.52 - l)
		else:
			var q := City.keep(p.x + d.x * (.52 - l), p.z + d.y * (.52 - l), p.y)
			if City.hits(q.x, q.y, .3, p.y + .5).is_empty(): p.x = q.x; p.z = q.y
			else: me.x -= d.x * (.52 - l); me.z -= d.y * (.52 - l)
		if not hit or st._clock < p.brush: continue
		p.brush = st._clock + 1.6; game.people.jar(p, d, 1.1 if me.speed < 3 else 2.4, signf(f.cross(d))); Sfx.at("cloth", Vector3(p.x, p.y + 1.2, p.z), .5); if p.flee > 0 or p.hands > 0 or p.call > 0: continue
		if me.speed > 4.4: p.stag = .45; p.kx = d.x * 1.6; p.kz = d.y * 1.6; Sfx.voice("ugh", p.fem, Vector3(p.x, p.y + 1.5, p.z), .6)
		p.pushed += 1; var T: Talk = p.duty.get("talk")
		if T: T.sore = 2.6; for q in T.who: q.say_t = 0; q.say = ""; Mien.show(q, "angry" if q == p else "doubt", 2.8)
		if p.hab and p.duty.is_empty() and game.street.habits.bumped(p, me.speed): continue
		if p.duty.is_empty() and p.stop < 1000: # 사람마다 다르게: 따지거나, 사과하거나, 휘청하거나, 툭툭 털고 간다
			var how := React.bump(p, d, me.speed, game); p.mate = me; if how == "wob": game.people.jar(p, d, 1.5)
			if how == "mad": _tell(p, (PUSHED if p.pushed < 2 else PUSHED2).pick_random(), "angry", 1.9)
			else: _tell(p, ({sorry = React.SORRY, wob = React.WOB, shrug = React.SHRUG}[how] as Array).pick_random(), {sorry = "doubt", wob = "pain", shrug = "doubt"}[how], 1.4)
		else: _tell(p, (PUSHED if p.pushed < 2 else PUSHED2).pick_random(), "angry" if p.pushed > 1 or me.speed > 3 else "doubt")
		if p.pushed >= 3: _fed_up(p, T)
## 자꾸 밀치면 덤비거나 자리를 뜬다
func _fed_up(p: People.Person, T: Talk) -> void:
	p.pushed = 0; if T: _end(T, false)
	if p.seed > .62 and not p.old and p.duty.is_empty(): _tell(p, "한번 해보자는 거야?", "yell"); p.kind = "foe"; p.grudge = 14; p.weapon = "fist"; p.stop = 0
	elif p.duty.is_empty(): p.flee = 3.0; p.fx = game.px; p.fz = game.pz; p.stop = 0
## 총을 겨누면 가까운 사람이 알아챈다: 겨눈 사람은 손을 들고, 나머지는 달아난다
func _guns(dt: float) -> void:
	_gun -= dt; var me: People.Person = game.me; if _gun > 0 or not me.aim or game.car or me.inside or game.state != "play": return
	_gun = .35; var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var said := false
	for p: People.Person in game.people.list:
		if p.kind != "ped" or p.inside or p.down > 0 or p.hidden or p.flee > 0 or p.hands > 0 or p.duty.has("bus") or p.duty.has("in"): continue
		var d := Vector2(p.x - me.x, p.z - me.z); var l := d.length(); if l > 14 or absf(p.y - me.y) > 3: continue
		var to := f.dot(d / maxf(l, .01)); var faces := Vector2(sin(p.yaw), cos(p.yaw)).dot(-d / maxf(l, .01)) > -.25
		if not faces and l > 4 or randf() > .6 or City.blocked(p.x, p.z, me.x, me.z, 1.3, p.y, me.y): continue
		var T: Talk = p.duty.get("talk")
		if T: # 한 사람이 알아채면 모두 안다
			_end(T, false)
			for q: People.Person in T.who: if q != p: q.flee = randf_range(4, 7); q.fx = me.x; q.fz = me.z; Mien.show(q, "shock", 1.0)
		if to > .985 and l < 9 and p.duty.is_empty(): p.hands = 3.2; p.stop = 3.2; p.after = true; p.mate = me; p.call = 0
		else: React.scare(p, me.x, me.z, game)
		if not said: said = true; _tell(p, GUN.pick_random(), "fear", 1.8)
