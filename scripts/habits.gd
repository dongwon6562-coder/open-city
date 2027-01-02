class_name Habits
extends RefCounted
## 사람들의 잔버릇과 반응. 잔버릇: 폰 보며 걷기, 통화, 커피, 사진, 진열창, 시계, 신발 끈. 반응: 내 차와 옷과 몸, 사고와 쓰러진 사람을 보고 쳐다보고 찍고 한마디 한다
## p.hab = {k 무엇을, t 지난 시간, d 머물 시간, sp 걷는 빠르기 배율, …}. 다른 일(street의 duty, 놀람)이 생기면 그만두고, 들고 있던 것은 떨어뜨리기도 한다

const STAND := ["photo", "selfie", "window", "lace", "watch", "pick", "shout", "see"] ## 서서 하는 것
const PHONE := ["text", "call", "photo", "selfie"]
const CALL := ["나 지금 가는 중이야. 십 분이면 돼.", "아니, 그 얘기는 만나서 하자.", "잠깐, 여기 시끄러워서 안 들려.", "저녁에 뭐 먹을래?", "응, 주문 번호 불러 줄게.", "그래서 사장님이 뭐래?"]
const SAY := {
	sport = ["와, 차 진짜 멋지다!", "저 차 얼마나 할까?", "부릉 한번 해 줘요!"], wreck = ["저 차 굴러가긴 하는 거야?", "정비소부터 가 봐요!"], smoke = ["차에서 연기 나요!"], dirty = ["세차 좀 하세요!", "저 차, 원래 무슨 색이야?", "진흙밭에서 경주라도 했어요?"],
	fly = ["저 헬기 왜 이렇게 낮게 날아?", "머리 위로 날아간다!"], horse = ["저거 진짜 말이야?", "시내 한복판에 말이라니!"],
	wet = ["수영하고 왔어요?", "옷이 다 젖었네요."], hurt = ["괜찮아요? 피 나요!", "병원부터 가 봐요."], armed = ["저 사람 손 좀 봐…", "눈 마주치지 말자."], run = ["어디 불났어요?", "천천히 좀 가요!"],
	suit = ["정장 멋있네요.", "면접 보러 가요?"], coat = ["그 옷 어디서 샀어요?", "옷 잘 입으시네요."], cold = ["그렇게 입고 안 추워요?"], near = ["운전 똑바로 해!", "사람 칠 뻔했잖아!", "면허는 있어?"],
	crash = ["방금 봤어? 완전히 박았어!", "세상에, 차 좀 봐!"], body = ["누가 구급차 좀 불러요!", "숨은 쉬는 거야?"], fire = ["불이야! 물러서요!"], chase = ["경찰이 쫓아간다!", "이건 찍어야 해."], drop = ["아, 내 폰!", "화면 깨졌잖아!"], spill = ["내 커피!"], stare = ["왜 그렇게 봐요?"],
	blood = ["그거 피예요? 세상에.", "저 사람 피투성이야!", "그 피, 당신 거예요?", "신고해야 하는 거 아니야?"], mud = ["진흙탕에서 굴렀어요?", "옷 다 버렸네요.", "어디서 넘어졌어요?", "세탁기에 통째로 들어가야겠는데요."], soot = ["온몸이 그을음투성이예요!", "어디 불 끄다 왔어요?"],
	inmud = ["바닥 방금 닦았는데…", "신발 좀 털고 들어오세요."], inblood = ["저기, 구급차 불러 드릴까요?", "피가 나잖아요! 무슨 일이에요?"], copblood = ["거기, 그 피는 뭡니까?", "다친 겁니까, 누굴 다치게 한 겁니까?"]}
const FEEL := {sport = "smile", dirty = "laugh", wreck = "laugh", smoke = "shock", fly = "shock", horse = "smile", wet = "laugh", hurt = "doubt", armed = "fear", run = "doubt", suit = "smile", coat = "smile", cold = "doubt", near = "yell", crash = "shock", body = "fear", fire = "shock", chase = "shock", drop = "angry", spill = "angry", stare = "doubt", blood = "fear", mud = "laugh", soot = "shock"}
const FILM := {sport = .35, dirty = .06, horse = .45, fly = .4, crash = .45, body = .2, fire = .55, chase = .6, wreck = .15} ## 찍는 사람의 몫
const FAR := {sport = 13.0, dirty = 8.0, wreck = 11.0, smoke = 13.0, fly = 55.0, horse = 15.0, wet = 5.5, hurt = 6.5, armed = 8.0, run = 4.5, suit = 3.4, coat = 3.4, cold = 4.5, blood = 8.0, mud = 6.0, soot = 7.0, crash = 30.0, body = 20.0, fire = 34.0, chase = 32.0} ## 알아보는 거리

var st; var game; var drops := [] ## 떨어진 것 {k, at, v, t, yaw, on}
var _t := 0.0; var _quiet := 4.0; var _told := {}; var _scene := {}; var _r := RandomNumberGenerator.new(); var _clock := 0.0; var _last := ""

func _pick(k: String) -> String: # 방금 한 말은 되풀이하지 않는다
	var l: Array = SAY[k]; var s: String = l[_r.randi() % l.size()]; if s == _last and l.size() > 1: s = l[(l.find(s) + 1) % l.size()]
	_last = s; return s
func _yaw(p, x: float, z: float) -> float: return atan2(x - p.x, z - p.z)
func idle_(p) -> bool: return st.free_(p) and p.hab.is_empty() and p.fright.is_empty() and not p.umb and p.act.is_empty() and p.hello <= 0

func tick(dt: float) -> void:
	_clock += dt; _quiet -= dt; _fall(dt); _near(dt); _t -= dt; if _t > 0: return
	_t = .4; if game.me.inside or game.state != "play": return
	for k: String in _scene.keys(): if _scene[k].till < _clock: _scene.erase(k)
	_begin(); _look(); _me()

# ---------- 잔버릇 ----------
func _begin() -> void:
	var w = game.weather; var wet: bool = w.rain > .2
	for p in game.people.list:
		if p.hab and (p.kind != "ped" or p.down > 0 or p.hidden): stop(p, p.down > 0) # 쓰러지거나 덤비는 사람은 폰을 들고 있지 않는다
		if p.kind != "ped" or p.hab_t > _clock: continue
		if p.hab_t <= 0: # 거리에 나올 때 이미 무언가를 하고 있는 사람이 많다
			p.hab_t = _clock + _r.randf_range(.5, 14.0); if p.seed < .5 and not wet and idle_(p): start(p, ["text", "call", "cup", "text"][_r.randi() % 4] if not p.old else "cup"); p.hab_t = _clock + 30
			continue
		if not idle_(p): p.hab_t = _clock + 3; continue
		p.hab_t = _clock + _r.randf_range(8, 24); if wet: continue
		start(p, _choose(p))
func _choose(p) -> String:
	var h: float = game.hour; var soul = game.folk.souls[p.id] if p.id >= 0 and p.id < game.folk.souls.size() else null; var suit: bool = soul != null and soul.job in Folk.SUIT; var cold: bool = Closet.cold
	var W := {text = .30 if not p.old else .06, call = .22 if suit else .11, cup = .26 if h > 6 and h < 11 else .10 if h < 18 else .03, photo = .07, selfie = .06 if not p.old else .0, window = .12 if h > 8 and h < 21 else .0, watch = (.12 if suit else .05) if p.carry == "" else .0, lace = .04 if p.carry == "" and p.wear[1] not in ["suit", "suit3"] and not p.long else .0, hair = .12 if p.long else .03, rub = .25 if cold else .0, brow = .10 if not cold and h > 11 and h < 17 else .0, cough = .05 if cold or p.old else .015}
	var sum := 0.0; for k: String in W: sum += W[k]
	var r := _r.randf() * sum
	for k: String in W: r -= W[k]; if r <= 0: return k
	return "text"
## 잔버릇을 시작한다. 자리가 맞지 않으면 false
func start(p, k: String) -> bool:
	var H := {k = k, t = 0.0, d = {text = _r.randf_range(12, 40), call = _r.randf_range(16, 45), cup = _r.randf_range(30, 70), photo = _r.randf_range(4, 7), selfie = _r.randf_range(4, 6.5), window = _r.randf_range(4, 9), watch = 1.9, lace = _r.randf_range(4, 6), hair = 1.5, rub = 4.0, brow = 1.7, cough = 1.5, pick = 2.4, shout = 2.2, see = _r.randf_range(4, 9)}.get(k, 3.0), sp = {text = .74, call = .88, cup = .92}.get(k, 1.0), n = 0.0, say = 0.0, up = .15}
	var dir := Vector2(sin(p.yaw), cos(p.yaw)); H.yaw = p.yaw
	match k:
		"window":
			var ok := false
			for s: float in [-1.0, 1.0]: # 바로 옆이 건물 벽일 때만
				var n: Vector2 = Vector2(-dir.y, dir.x) * s; var b: Array = City.hits(p.x + n.x * 2.2, p.z + n.y * 2.2, .2, p.y + 1.2); if not b.is_empty() and City.hits(p.x + n.x * .6, p.z + n.y * .6, .3, p.y + .8).is_empty(): H.yaw = atan2(n.x, n.y); ok = true; break
			if not ok: return false
		"photo", "selfie":
			H.yaw = p.yaw + _r.randf_range(-.7, .7); H.up = _r.randf_range(.02, .28) if k == "photo" else .06
			if not _room(p, H.yaw): H.yaw = p.yaw
		"watch", "lace": H.hurry = k == "watch" and _r.randf() < .7
	p.hab = H; return true
func _room(p, yaw: float) -> bool: return City.hits(p.x + sin(yaw) * 3, p.z + cos(yaw) * 3, .4, p.y + 1).is_empty()

## 잔버릇을 그만둔다. toss면 들고 있던 것을 놓친다
func stop(p, toss := false) -> void:
	var k: String = p.hab.get("k", ""); if k == "": return
	var held: String = "tel" if k in PHONE or k == "see" and p.hab.get("film", false) else "cup" if k == "cup" and not p.hab.get("empty", false) else ""
	if toss and held != "" and (held == "cup" or _r.randf() < .5): _drop(p, held)
	if k in ["lace", "pick"] and not p.duty.is_empty(): p.duck = 0.0
	p.hab = {}; p.hab_t = _clock + _r.randf_range(4, 18); p.lip = {} if k == "call" else p.lip; if k == "call": p.say_t = 0; p.say = ""
	if p.duty.is_empty() and p.fright.is_empty(): p.act = {}
func _drop(p, k: String) -> void:
	if drops.size() > 9: drops.pop_front()
	var f := Vector3(sin(p.yaw), 0, cos(p.yaw)); drops.append({k = k, at = Vector3(p.x, p.y + 1.15, p.z) + f * .3, v = f * _r.randf_range(.4, 1.3) + Vector3(_r.randf_range(-.6, .6), 1.1, _r.randf_range(-.6, .6)), t = 0.0, yaw = _r.randf() * TAU, on = false, own = p if k == "tel" else null})
func _fall(dt: float) -> void:
	for d: Dictionary in drops.duplicate():
		d.t += dt
		if d.has("bin"): # 쓰레기통으로 던진 컵
			var u := clampf(d.t / .5, 0, 1); d.at = (d.from as Vector3).lerp(d.bin, u) + Vector3.UP * .35 * sin(u * PI); d.yaw += dt * 6; if u >= 1: drops.erase(d); Sfx.at("tap", d.bin, .3, .8, 4)
			continue
		if not d.on:
			d.v.y -= 9.8 * dt; d.at += d.v * dt; var y: float = City.ground(d.at.x, d.at.z, d.at.y) + (.012 if d.k == "tel" else .04)
			if d.at.y <= y:
				d.at.y = y; d.on = true; Sfx.at("tap", d.at, .5, 1.5 if d.k == "tel" else .9, 4)
				if d.k == "cup": for q in 5: game.puff(d.at, Vector3(_r.randf_range(-1, 1), _r.randf_range(.6, 1.5), _r.randf_range(-1, 1)), .05, .12, .4, Color(.30, .19, .11, .8))
		if d.t > 90 or d.at.distance_to(Vector3(game.px, game.me.y, game.pz)) > 70: drops.erase(d)
	game.people.drops = drops

static func hb(f: Vector3, n: Vector3, s := 1.0) -> Basis: ## 손의 방향: 손끝이 f, 손바닥이 n을 본다. s는 오른손 1, 왼손 -1 (손 뼈는 x축이 몸 안쪽)
	f = f.normalized(); n = (n - f * n.dot(f)).normalized() * s; return Basis(n, -f, n.cross(-f))
## 폰을 쥔 손 (오른손). pos는 어깨 높이에서 잰 자리
static func tel(p, pos: Vector3, f: Vector3, n: Vector3) -> Dictionary: return {r = Street.h(p, pos.x, pos.y, pos.z), pr = Vector3(-.55, -.95, -.15), hq = hb(f, n), held = "tel", fist = .42, fl = .3}
static func cup(p, pos: Vector3, tilt := 0.0) -> Dictionary: return {r = Street.h(p, pos.x, pos.y, pos.z), pr = Vector3(-.75, -.8, -.1), hq = hb(Vector3(.35, .05 + tilt * .2, .95), Vector3(.95, 0, -.35)), held = "cup", fist = .5, fl = .3, tip = tilt}

## 한 걸음. true면 서서 하는 일이라 이 사람은 걷지 않는다
func drive(p, dt: float) -> bool:
	var H: Dictionary = p.hab; var P = game.people; H.t += dt; var t: float = H.t; var k: String = H.k; var A := {}; var s0: float = sin(t * 1.7 + p.phase0); var b := sin(t * 5.3 + p.phase0) * .004; var tk := .0
	if t > H.d: _finish(p); return false
	match k:
		"text":
			A = tel(p, Vector3(-.045, -.215 + b, .285), Vector3(.28, .62, .72), Vector3(.05, .74, -.66)); A.look = Vector2(.05, -.50) if fmod(t + p.seed * 9, 7.5) < 6.2 else Vector2(0, .0) # 가끔 앞을 본다
			if p.seed > .55 and p.carry == "": A.l = Street.h(p, .035, -.235 - b * 2, .275); A.pl = Vector3(.55, -.95, -.15); A.hl = hb(Vector3(-.32, .6, .73), Vector3(-.05, .74, -.66), -1.0); A.fl = .5 # 두 손으로 친다
			A.fist = .42 + .05 * sin(t * 9)
			if not H.has("grin") and t > 4: H.grin = true; if _r.randf() < .35: Mien.show(p, ["smile", "laugh", "doubt", "sad"][_r.randi() % 4], 3.0)
		"call":
			A = {ear = true, held = "tel", fist = .5, fl = .3, look = Vector2(.22 * sin(t * .6 + p.phase0), -.12 + .10 * sin(t * .37))}; H.say -= dt
			if H.say <= 0: # 말하고 듣기를 번갈아 한다
				if p.say_t <= 0 and not H.get("heard", false):
					H.heard = true; p.say_t = _r.randf_range(1.8, 3.6); H.say = p.say_t
					if Vector2(p.x - game.px, p.z - game.pz).length() < 6.5 and not game.car and _quiet < 0 and _alone(p, 9): p.say = CALL[_r.randi() % CALL.size()]
				else: H.heard = false; p.say = ""; H.say = _r.randf_range(1.6, 4.5)
			if p.say_t > 0 and p.carry == "": A.l = Street.h(p, .20, -.28 + .05 * s0, .26); A.pl = Vector3(.75, -.7, -.45); A.fl = .15
		"cup":
			var u := fmod(t, 7.0); var up := u > 4.2 and u < 6.0; A = cup(p, Street.mouth(p) - Vector3(.005, Street.dim(p)[0] + .035, -.035), .55) if up else cup(p, Vector3(-.16, -.27, .27))
			if up: A.look = Vector2(0, .14)
			if t > 14 and not up and not H.get("empty", false): # 다 마신 컵은 지나는 쓰레기통에 던져 넣는다
				for v in City.bins: if absf(v.x - p.x) < 2.2 and absf(v.y - p.z) < 2.2: H.empty = true; var at := Vector3(v.x, p.y + 1.02, v.y); drops.append({k = "cup", at = at, from = P.palm_(p), bin = at, t = 0.0, yaw = 0.0, on = false, own = null, v = Vector3.ZERO}); H.d = t + .5; H.toss = _yaw(p, v.x, v.y); break
			if H.get("empty", false): A = {r = Street.h(p, -.26, -.10, .42), fist = .1, fl = .3}; A.look = Vector2(clampf(angle_difference(p.yaw, H.toss), -1.1, 1.1), -.1)
			if t > H.d - .6 and not H.get("empty", false): H.d += 6.0 if t < 150 else 0.0
		"photo", "see":
			if H.has("who"): var o = H.who; if is_instance_valid(o): H.x = o.x; H.z = o.z; H.y = o.y + 1.0
			if H.has("x"): var v := Vector2(H.x - p.x, H.z - p.z); H.yaw = atan2(v.x, v.y); H.up = clampf(atan2(H.y - p.y - 1.6, maxf(1, v.length())), -.45, .95)
			var film: bool = k == "photo" or H.get("film", false) and t > .9; var up: float = H.up; var off := clampf(angle_difference(p.yaw, H.yaw), -1.2, 1.2); tk = H.yaw
			if film:
				var fw := Vector3(0, sin(up), cos(up)); var uv := Vector3(0, cos(up), -sin(up)); A = tel(p, Vector3(-.03, .10 + .30 * sin(up) + b, .40 * cos(up)), uv + Vector3(.16, 0, 0), -fw); A.look = Vector2(off, up); A.lean = -.04 - .10 * maxf(up, 0); if p.carry == "" and p.seed > .4: A.l = Street.h(p, .05, .07 + .30 * sin(up) - b, .39 * cos(up)); A.pl = Vector3(.6, -.9, -.2); A.hl = hb(uv - Vector3(.16, 0, 0), -fw, -1.0)
			elif H.get("gasp", false) and t > .4: A = {r = Street.h(p, -.055, .075, .175), pr = Vector3(-.75, -.8, .1), hq = hb(Vector3(.80, .58, .1), Vector3(.2, 0, -1)), fist = .12, fl = .35, lean = .03, look = Vector2(off, up)} # 입을 가린다
			elif H.get("fan", false) and fmod(t, 3.0) < 1.7: A = {r = Street.h(p, -.20, -.10, .34), pr = Vector3(-.75, -.8, -.1), hq = hb(Vector3(.35, .75, .45), Vector3(.9, 0, -.4)), fist = 1.25, fl = .3, look = Vector2(off, up)} # 엄지를 든다
			else: A = {lean = .02, look = Vector2(off, up), fist = .35}
			if k == "photo" and H.n < 1 and t > H.d * .6: H.n = 1.0; Sfx.at("tap", Vector3(p.x, p.y + 1.5, p.z), .22, 2.2, 3)
		"selfie":
			tk = H.yaw; A = tel(p, Vector3(-.20, .17 + b, .47), Vector3(.10, .97, .18), Vector3(.34, -.12, -.93)); A.look = Vector2(-.18 + .10 * sin(t * 1.3), .05); A.roll = .05 * sin(t * .9); A.pr = Vector3(-.8, -.7, 0); Mien.show(p, "smile", .5)
			if p.carry == "": A.l = Street.h(p, .22, -.02, .24); A.pl = Vector3(.8, -.7, 0); A.hl = hb(Vector3(-.1, 1, .05), Vector3(0, 0, 1), -1.0); A.fl = -.1
		"window":
			tk = H.yaw; A = {lean = .10 + .05 * s0, look = Vector2(.30 * sin(t * .8 + p.phase0), -.14 + .10 * sin(t * .5)), fist = .35}
			if (p.seed > .5 or p.carry != "") and t > 1.2: A.r = Street.h(p, -.07, .255, .13); A.pr = Vector3(-1, -.2, .3); A.hq = hb(Vector3(.95, .15, .2), Vector3(0, -1, .1)); A.fist = .05 # 유리에 비친 빛을 손으로 가린다
			elif p.carry == "": A.l = Street.h(p, .02, -.10, .17); A.pl = Vector3(.8, -.7, 0); A.hl = hb(Vector3(-.35, .9, .1), Vector3(-.1, .1, -1), -1.0); A.fl = .7 # 턱을 만진다
		"watch":
			tk = p.yaw; A = {l = Street.h(p, .0, -.20, .27), pl = Vector3(.8, -.55, .1), hl = hb(Vector3(-1, .08, .12), Vector3(0, -.75, .65), -1.0), fl = .5, fist = .4, look = Vector2(.12, -.46)}
		"lace":
			tk = p.yaw; p.duck = move_toward(p.duck, .98 if t < H.d - .7 else 0.0, dt * 2.6); var w := smoothstep(.5, 1.0, p.duck); var c := .025 * sin(t * 8)
			A = {lean = .52 * w, look = Vector2(.1, -.5), fist = .7, fl = .7}; if w > .05: A.r = Street.h(p, -.17, -.50, .06).lerp(Vector3(.045 - c, .21 + absf(c), .36), w); A.l = Street.h(p, .17, -.50, .06).lerp(Vector3(.155 + c, .21 + absf(c), .36), w)
		"pick":
			tk = H.yaw; p.duck = move_toward(p.duck, .95 if t > .5 and t < 1.5 else 0.0, dt * 3.0); var w := smoothstep(.1, .9, p.duck); A = {r = Street.h(p, -.17, -.50, .06).lerp(Vector3(-.06, .12, .40), w), lean = .6 * w, look = Vector2(0, -.5), fist = .5, fl = .4}
			if t > 1.25: # 주운 폰을 들여다본다
				if H.n < 1: H.n = 1.0; for d in drops.duplicate(): if d.own == p: drops.erase(d)
				if t > 1.6: A = tel(p, Vector3(-.045, -.215, .285), Vector3(.28, .62, .72), Vector3(.05, .74, -.66)); A.look = Vector2(.05, -.5)
				else: A.held = "tel"; A.hq = hb(Vector3(.2, -.4, .9), Vector3(.2, .8, .4))
		"shout": # 지나간 차에 주먹을 흔든다
			tk = _yaw(p, H.who.x, H.who.z) if H.has("who") and is_instance_valid(H.who) else H.yaw; var c := sin(t * 11) * .05; A = {r = Street.h(p, -.24, .24 + c, .26), pr = Vector3(-.9, -.4, -.1), hq = hb(Vector3(.1, 1, .1), Vector3(.4, 0, 1)), fist = 1.15, fl = .8, lean = .08, look = Vector2(0, .0)}
			if p.seed > .5: A.l = Street.h(p, .36, -.14 + c, .24); A.pl = Vector3(.75, -.7, -.45); A.r = Street.h(p, -.36, -.14 - c, .24); A.hq = hb(Vector3(-.6, .3, .75), Vector3(0, .9, .3)); A.fist = .05; A.fl = .05
		"hair": A = {r = Street.h(p, -.135, .255 + .02 * s0, .03 - .10 * smoothstep(.3, 1.3, t)), pr = Vector3(-1, .05, .3), hq = hb(Vector3(.35, .55, -.75), Vector3(.9, -.2, .2)), fist = .25, fl = .35}
		"brow": A = {r = Street.h(p, lerpf(.06, -.10, smoothstep(.4, 1.2, t)), .255, .125), pr = Vector3(-1, -.1, .3), hq = hb(Vector3(.95, .15, .2), Vector3(0, .1, -1)), fist = .3, fl = .35, look = Vector2(0, -.08)}
		"rub": var c := .035 * sin(t * 13); A = {r = Street.h(p, -.025, -.17 + c, .21), l = Street.h(p, .025, -.17 - c, .21), pr = Vector3(-.8, -.7, -.1), pl = Vector3(.8, -.7, -.1), hq = hb(Vector3(.1, .55, .85), Vector3(1, 0, 0)), hl = hb(Vector3(-.1, .55, .85), Vector3(-1, 0, 0), -1.0), fist = .1, fl = .1, lean = .06} if p.carry == "" else {lean = .06}
		"cough":
			var c := maxf(0, sin(t * 9)) * smoothstep(1.4, .5, t); A = {r = Street.h(p, -.055, .065, .165), pr = Vector3(-.75, -.8, .1), hq = hb(Vector3(.8, .55, .15), Vector3(.2, 0, -1)), fist = 1.0, fl = .4, lean = .10 * c, look = Vector2(.1, -.22 - .15 * c)}; if H.n < 1 and t > .35: H.n = 1.0; Sfx.at("cough", Vector3(p.x, p.y + 1.6, p.z), .4, 1.18 if p.fem else .95, 4)
	if not A.has("l") and k not in STAND: A.fl = .3
	Street.ease_(p, A, dt, 7.5); if t > H.d - .3: p.act.w = minf(p.act.w, maxf(0, (H.d - t) / .3)) # 팔을 내린다
	if k not in STAND: p.umb = false; return false
	p.go = maxf(0, p.go - 3.4 * dt); p.speed = p.go; if p.go > .05: P.pace(p, p.go, dt); P.move(p, sin(p.yaw), cos(p.yaw), p.go, dt)
	else: People.face(p, tk, dt, 3.2)
	return true
func _finish(p) -> void:
	var H: Dictionary = p.hab; stop(p); if H.get("hurry", false): p.hab = {k = "hurry", t = 0.0, d = _r.randf_range(6, 14), sp = 1.42, n = 0.0, say = 0.0, up = 0.0, yaw = p.yaw}

# ---------- 반응 ----------
func _alone(p, r := 14.0) -> bool: ## 둘레에 말하는 사람이 없나
	for q in game.people.list: if q != p and q.say_t > 0 and q.say != "" and absf(q.x - p.x) < r and absf(q.z - p.z) < r: return false
	return game.story.talk.is_empty() and p.say_t <= 0
func _tell(p, k: String) -> void:
	if not _alone(p): return
	game.law.say(p, _pick(k)); p.say_t = 2.4; _quiet = _r.randf_range(6, 11); Mien.show(p, FEEL[k], 3.0)
## 사고를 알린다 (cars.gd가 부른다)
func note(k: String, x: float, y: float, z: float, sec := 7.0, who = null) -> void:
	if not st.live_(Vector2(x, z), 75): return
	_scene[k] = {x = x, y = y, z = z, till = _clock + sec, who = who, n = _scene[k].n if _scene.has(k) and Vector2(_scene[k].x - x, _scene[k].z - z).length() < 8 else 0}
func see(p, k: String, x: float, y: float, z: float, who = null) -> void:
	if p.hab.get("k", "") in ["see", "pick", "shout"]: return
	var film: bool = _r.randf() < FILM.get(k, 0.0); if p.hab: stop(p)
	start(p, "see"); p.hab.merge({x = x, y = y, z = z, film = film, gasp = k in ["body", "crash", "fire", "blood"] and p.seed > .45, fan = k == "sport" and p.seed > .4}, true); if who: p.hab.who = who
	Mien.show(p, FEEL[k], 2.5); p.aware = _clock + 30

## 사고와 쓰러진 사람 둘레에 구경꾼이 선다
func _look() -> void:
	if game.stars > 0 and game.car and game.cars.list.any(func(c): return c.mode == "police" and absf(c.x - game.px) < 60 and absf(c.z - game.pz) < 60): note("chase", game.px, game.me.y, game.pz, 1.0, game.car)
	for c in game.cars.list: if c.burn > 0 and not c.dead: note("fire", c.x, c.y + .8, c.z, 1.5)
	for p in game.people.list: if p.down > 1.0 and p != game.me and p.kind in ["ped", "foe", "cop"]: note("body", p.x, p.y + .2, p.z, 2.0); break
	for k: String in _scene:
		var S: Dictionary = _scene[k]; if S.n >= (7 if k != "chase" else 99): continue
		for p in game.people.list:
			if p.aware > _clock or p.hab.get("k", "") in ["see", "pick", "shout"] or not (idle_(p) or p.hab and st.free_(p)): continue
			var l := Vector2(p.x - S.x, p.z - S.z).length(); if l > FAR[k] or l < 3.5 or _r.randf() > (.5 if l < 16 else .22) or City.blocked(p.x, p.z, S.x, S.z, 1.4, p.y, S.y): continue
			S.n += 1; see(p, k, S.x, S.y, S.z, S.who); if _quiet < 0 and Vector2(p.x - game.px, p.z - game.pz).length() < 16: _tell(p, k)
			if S.n >= 7 or _r.randf() < .5: break

## 지금 내 모습에서 눈에 띄는 것
func marks() -> Array:
	var o := []; var c = game.car; var me = game.me
	if c:
		if game.wings.air(c):
			if not c.grounded and c.agl < 55: o.append("fly")
		elif not Rides.boat(c) and game.stars == 0:
			var hp: float = c.hp / c.spec.hp; var v: float = absf(c.speed())
			if hp < .3: o.append("smoke")
			elif maxf(c.dmg.r, c.dmg.g) > .5 or c.flat > 0: o.append("wreck")
			elif Carlife.level(c) > .62 and v < 9: o.append("dirty")
			elif c.type == "sport" and v < 11: o.append("sport")
		return o
	if game.saddle.on: o.append("horse"); return o
	if not me.mo.is_empty() or game.stars > 0: return o
	if game.fight.weapon != "fist": o.append("armed")
	o.append_array(Grime.signs(me))
	if game.health < 35 and "blood" not in o: o.append("hurt")
	if me.soak > .55: o.append("wet")
	if me.speed > 5.0: o.append("run")
	elif Closet.cold and me.bare: o.append("cold")
	elif me.speed < 2.2: o.append("suit" if me.jacket else "coat")
	return o
func _me() -> void:
	var M := marks(); var me = game.me; var v := Vector2(me.x, me.z); if game.car: v = Vector2(game.car.x, game.car.z)
	for p in game.people.list:
		if p.hab.get("k", "") in STAND and not game.car and me.speed < .3 and Vector2(p.x, p.z).distance_to(v) < 1.7 and p.hab.k not in ["shout", "see"]: # 바로 앞에 서서 쳐다보면
			p.hab.n2 = p.hab.get("n2", 0.0) + .4; if p.hab.n2 > 2.4 and p.hab.n2 < 9: p.hab.n2 = 10.0; p.mate = me; _tell(p, "stare"); p.hab.d = minf(p.hab.d, p.hab.t + 1.2)
	if M.is_empty() or game.active >= 0 and not game.story.talk.is_empty(): return
	for k: String in M:
		if _told.get(k, 0.0) > _clock: continue
		var n := 0; var r: float = FAR[k]; var small := k in ["suit", "coat", "wet", "hurt", "run", "cold", "armed", "blood", "mud", "soot"]
		for p in game.people.list:
			if p.aware > _clock or not (idle_(p) or p.hab and st.free_(p)) or p.hab.get("k", "") in STAND: continue
			var d := Vector2(p.x, p.z).distance_to(v); if d > r or absf(angle_difference(p.yaw, _yaw(p, v.x, v.y))) > (1.5 if small else 2.3) or City.blocked(p.x, p.z, v.x, v.y, 1.5, p.y, me.y): continue
			p.aware = _clock + 45; n += 1
			if k == "armed": p.hab = {k = "hurry", t = 0.0, d = 6.0, sp = 1.6, n = 0.0, say = 0.0, up = 0.0, yaw = p.yaw}; p.act = {}; Mien.show(p, "fear", 4.0)
			elif small:
				p.mate = me; Mien.show(p, FEEL[k], 2.0); if p.hab.is_empty() and k in ["wet", "hurt", "blood", "mud", "soot"]: see(p, k, me.x, me.y + 1.5, me.z, me); p.hab.d = 2.6
			else: see(p, k, v.x, me.y + 1.0, v.y, game.car if game.car else me)
			if n == 1 and _quiet < 0 and _r.randf() < (.30 if k in ["suit", "coat"] else .75): _tell(p, k); _told[k] = _clock + (90.0 if k in ["suit", "coat"] else 28.0)
			if small or n >= 3: break

## 내 차가 바로 옆을 빠르게 스치면, 지나간 뒤에 소리친다
func _near(dt: float) -> void:
	var c = game.car; if c and not game.wings.air(c) and absf(c.speed()) > 10 and game.stars < 2:
		for p in game.people.list:
			if p.kind == "ped" and not p.inside and p.down <= 0 and absf(p.x - c.x) < 3.4 and absf(p.z - c.z) < 3.4 and absf(p.y - c.y) < 2 and p.miss <= 0 and p.duty.is_empty(): p.miss = 1.5 + _r.randf() * .6; stop(p, true)
	for p in game.people.list:
		if p.miss <= 0: continue
		p.miss -= dt; if p.miss > 0 or p.down > 0 or p.hands > 0 or not p.duty.is_empty() or p.call > 0: continue
		if React.nerve(p, game) < .3: continue
		p.flee = 0; p.fright = {}; p.stop = 0; p.act = {}; start(p, "shout"); if c: p.hab.who = c
		if Vector2(p.x - game.px, p.z - game.pz).length() < 34: _tell(p, "near"); Mien.show(p, "yell", 2.2)

## 부딪힌 사람이 들고 있던 것을 떨어뜨린다 (chats.gd가 부른다). 떨어뜨렸으면 true
func bumped(p, hard: float) -> bool:
	var k: String = p.hab.get("k", ""); if k != "cup" and k not in PHONE: return false
	if p.hab.get("empty", false) or hard < 1.2 or _r.randf() < .25: stop(p); return false
	var held := "cup" if k == "cup" else "tel"; stop(p); _drop(p, held); _quiet = 0; p.say_t = 0; _tell(p, "spill" if held == "cup" else "drop"); p.stop = 0
	start(p, "pick" if held == "tel" else "shout"); var d: Dictionary = drops[-1]; p.hab.yaw = _yaw(p, d.at.x + d.v.x * .5, d.at.z + d.v.z * .5) if held == "tel" else _yaw(p, game.px, game.pz); return true
