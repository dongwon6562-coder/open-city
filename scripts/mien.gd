class_name Mien
## 표정: 기분마다 얼굴의 여덟 움직임. 앞 넷 = 눈 감음, 입 벌림, 웃음, 눈썹 올림 / 뒤 넷 = 화남, 슬픔, 입술 오므림, 이를 드러냄
const SET := {
	calm = [Vector4(0, -.05, .10, .06), Vector4.ZERO],
	smile = [Vector4(.05, .10, .82, .10), Vector4(0, 0, 0, .22)],
	laugh = [Vector4(.10, .42, 1.10, .05), Vector4(.22, 0, 0, .35)],
	angry = [Vector4(-.06, 0, 0, -.30), Vector4(1.25, 0, .06, 0)],
	yell = [Vector4(-.12, .62, 0, -.30), Vector4(1.25, 0, 0, .75)],
	fear = [Vector4(-.20, .26, 0, .55), Vector4(0, .62, 0, .50)],
	shock = [Vector4(-.24, .50, 0, 1.0), Vector4(0, 0, .28, 0)],
	pain = [Vector4(.80, .26, 0, 0), Vector4(.75, .35, 0, .85)],
	sad = [Vector4(.18, 0, 0, 0), Vector4(0, 1.0, 0, 0)],
	doubt = [Vector4(.14, 0, .05, .10), Vector4(.45, .15, .30, 0)],
	out = [Vector4(1, .16, 0, 0), Vector4.ZERO]}
## 말소리 모양 [입 벌림, 웃음(옆으로), 오므림, 이]: 아, 에, 이, 오, 우, 음, 스
const TALK := [Vector4(.62, 0, 0, .08), Vector4(.36, .18, 0, .18), Vector4(.16, .32, 0, .30), Vector4(.42, 0, .65, 0), Vector4(.14, 0, 1.0, 0), Vector4(-.02, 0, .12, 0), Vector4(.10, .12, .1, .35)]

## 지금 이 사람의 얼굴: [앞 넷, 뒤 넷]
static func of(p, tm: float, game) -> Array:
	var k := "calm"; var t: float = tm + p.phase0; var talk: bool = p.say_t > 0 or p.call > 0
	if p.ko: k = "out"
	elif p.stag > 0 or p.down > 0: k = "pain"
	elif p.hands > 0: k = "fear"
	elif p.fright and p.feel != "": k = p.feel
	elif p.flee > 0: k = "fear" if sin(t * 1.3) > -.3 else "shock"
	elif p.at > 0 and p.stance > 0: k = "yell"
	elif p.feel != "": k = p.feel
	elif p.stance > 0 or p.aim or p.guard or p.grudge > 0 or p.kind == "cop" and game.stars > 0: k = "angry"
	elif p.hello > 0: k = "smile"
	var a: Vector4 = SET[k][0]; var b: Vector4 = SET[k][1]
	if k == "calm": # 가만히 있을 때도 사람마다 다르고 조금씩 바뀐다
		var c: float = p.cheer; a.z += maxf(c, 0) * .5 + .25 * pow(maxf(0, sin(t * .23 + p.phase0 * 2)), 6); a.w += .07 * sin(t * .7); b.x += maxf(-c, 0) * .7; b.y += maxf(-c - .1, 0) * .5
		if p.kind == "player": a.x -= .07; a.w += .05 # 주인공은 눈을 조금 더 또렷하게 뜬다
	elif k == "fear": a.y += .12 * sin(t * 7)
	elif k == "laugh": a.y += .16 * sin(t * 15) * maxf(0, sin(t * 2.1)); a.z += .08 * sin(t * 2.1)
	if talk and not p.lip.is_empty() and k not in ["out", "pain"]: # 목소리에 맞춘 입
		var v = Voice.shape(p, tm)
		if v != null: var q: Vector4 = v; var loud := 1.12 if k in ["yell", "angry"] else 1.0; a.y = a.y * .2 + q.x * loud; a.z = a.z * .75 + q.y; b.z = b.z * .4 + q.z; b.w = b.w * .4 + q.w; if p.lip.get("ask", false): a.w += .5 * smoothstep(p.lip.end - .7, p.lip.end - .2, tm - p.lip.t0)
	elif talk and k not in ["out", "pain", "fear", "shock"]: # 한 음절에 하나씩 입 모양을 바꾸고, 말 사이에 잠깐 쉰다
		var s: float = t * 6.2; var i := floori(s); var f := smoothstep(.0, .75, s - i); var q := _syl(i - 1, p.phase0).lerp(_syl(i, p.phase0), f); var loud := 1.35 if k in ["yell", "angry"] else 1.0
		a.y = a.y * .25 + q.x * loud; a.z = a.z * .8 + q.y; b.z += q.z; b.w = b.w * .5 + q.w; a.w += .28 * maxf(0, sin(t * 1.9)) * (0.0 if b.x > .5 else 1.0)
	if talk and k not in ["out", "pain"]: # 말에 힘을 줄 때 눈썹과 눈이 함께 움직인다
		var e := _beat(t); if b.x > .5: b.x += .30 * e.x; a.x -= .10 * e.x
		elif b.y > .4: b.y += .30 * e.x
		else: a.w += .55 * e.x; a.x -= .10 * e.x
		a.x += .16 * e.y; b.x += .22 * e.y
	return [a, b]
## 말의 박자: [눈썹을 들어 올림, 눈을 가늘게 뜸]. 사람마다, 박자마다 다르다
static func _beat(t: float) -> Vector2:
	var s := t / 1.15; var i := floori(s); var h := hash(i * 7919 + 13); var f := s - i; var w := smoothstep(.0, .16, f) * smoothstep(.62 + (h >> 9 & 7) * .04, .34, f); var v := .55 + (h >> 4 & 31) / 60.0
	return Vector2(w * v, 0) if h % 10 < 5 else Vector2(0, w * v) if h % 10 < 7 else Vector2.ZERO
static func _syl(i: int, ph: float) -> Vector4:
	var h := hash(i * 131 + int(ph * 1000)); if (i + int(ph * 7)) % 11 < 2: return TALK[5] * .5
	return TALK[h % 7] * (.7 + (h >> 8 & 63) / 160.0)

## 잠깐 짓는 표정
static func show(p, k: String, sec := 2.5) -> void: p.feel = k; p.feel_t = sec
