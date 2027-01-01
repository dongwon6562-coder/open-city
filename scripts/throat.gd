class_name Throat
## 사람의 목: 말할 때 웅얼거리는 소리, 화난 소리, 다쳐서 앓는 소리, 여럿이 놀라 달아나는 소리.
## 사람마다 목소리 높이가 정해져 있고, 한 사람은 한 번에 한 가지 소리만 낸다. 녹음은 tools/voices.py

const EAR := 16.0 ## 말소리가 들리는 거리
const MOST := 4 ## 한꺼번에 말하는 사람 수
static var _panic := 0.0; static var _was := 0

## 이 사람의 목소리 높이
static func tone(p) -> float: return (.93 + fmod(p.phase0 * 7.3, 1.0) * .15) * (.94 if p.old else 1.0) * (.97 if p.size > 1.02 else 1.0)
static func at(p) -> Vector3: return Vector3(p.x, p.y + (1.6 if p.down <= 0 else .3), p.z)

static func tick(game, dt: float) -> void:
	_panic -= dt; var run := 0; var mid := Vector3.ZERO; var busy := 0; var me = game.me; var L: Array = game.people.list
	for p in L: if p.vox and p.vox_t > 0: busy += 1
	for p in L:
		if p == me or p.hidden: continue
		var talk: bool = (p.say_t > 0 or p.call > 0) and p.down <= 0 and not p.ko and (p.flee <= 0 or p.say != "" and p.say_t > 0) and not p.safe; p.vox_t -= dt
		if p.vox and talk and p.say_t > 0 and p.say != p.vox_s and p.say != "" and p.vox_k != "groan": p.vox.stop(); p.vox = null; p.vox_t = 0 # 새 말을 시작한다
		if p.vox: # 말이 끊기면 소리도 끊는다
			if p.vox_t <= 0 or not p.vox.has_meta("who") or p.vox.get_meta("who") != p: p.vox = null
			elif not talk and not p.vox_k in ["groan"]:
				p.vox.volume_db -= 90 * dt
				if p.vox.volume_db < -40: p.vox.stop(); p.vox = null; p.vox_t = 0
			else: p.vox.position = at(p)
		var d2 := Vector2(p.x - me.x, p.z - me.z).length_squared(); if d2 > 3600 or p.inside != me.inside: continue
		if p.flee > 0 and p.down <= 0: run += 1; mid += Vector3(p.x, p.y + 1.6, p.z)
		if p.vox or p.vox_t > 0 or d2 > EAR * EAR or busy >= MOST: continue
		if talk:
			var mad: bool = p.feel in ["angry", "yell"] or p.stance > 0 or p.kind in ["foe", "cop"] and p.say != ""
			_open(p, "angry" if mad else "talk", (1.25 if p.say != "" else .9) * (.75 if mad else .5) * (.7 if p.call > 0 and p.say_t <= 0 else 1.0), 5.0 if mad else 3.0); p.vox_t += randf_range(.12, .4); busy += 1
		elif not p.ko and p.down > 0 and p.rag == null and p.hp < p.maxhp or p.stag <= 0 and p.down > 0 and p.fall > .8 and not p.ko: # 쓰러져 앓는다
			if p.groan <= 0: p.groan = randf_range(2.2, 4.5); _open(p, "groan", .5, 4.0); busy += 1
			else: p.groan -= dt
	if run >= 4 and _panic <= 0: Sfx.at("horror" if _was < 4 else "panic", mid / run, .55, randf_range(.95, 1.05), 11.0); _panic = 3.4
	if _panic <= 0 or run >= 4: _was = run

static func _open(p, k: String, vol: float, unit: float) -> void:
	var c := {} if k == "groan" else Voice.street(p, k == "angry"); var tn := tone(p) * (.95 if p.feel == "sad" else 1.0); p.vox_s = p.say if p.say_t > 0 else ""
	if c and p.say != "" and p.say_t > 0: p.say_t = maxf(p.say_t, c.len / tn + .1)
	var s: AudioStreamPlayer3D = Sfx.voice(k, p.long, at(p), vol, tn, unit) if c.is_empty() else Sfx.at("", at(p), vol, tn, unit, load(c.f)); if c and s: Voice.start(p, c, tn)
	p.vox = s; p.vox_k = k; p.vox_t = 1.2
	if s: s.set_meta("who", p); p.vox_t = s.stream.get_length() / s.pitch_scale
