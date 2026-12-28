class_name Voice
## 영어 목소리와 입 모양. 자막(한국어)으로 찾는다. 소리와 음소의 길이는 tools/voice/speak.py가 만든다
const DIR := "res://assets/voice/"
const WHO := {me = "ryan", back = "walt", yuna = "ella", min = "carter", driver = "driver", ma = "crawford", dh = "daniel", thug = "thug"}
## 입 모양 [입 벌림, 웃음(옆으로), 오므림, 이]
const LIP := {a = Vector4(.62, .04, 0, .08), e = Vector4(.36, .14, 0, .14), i = Vector4(.17, .30, 0, .26), o = Vector4(.46, 0, .55, 0), u = Vector4(.17, 0, .95, 0), m = Vector4(-.04, 0, .14, 0), f = Vector4(.05, .05, 0, .5), s = Vector4(.10, .14, .05, .30), r = Vector4(.17, 0, .5, .2), l = Vector4(.26, .08, 0, .16), k = Vector4(.22, .06, 0, .10)} ## 글자가 _면 쉰다
static var _d := {}

static func data() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string(DIR + "voice.json"))
	return _d
## 목소리 하나: {f 파일, len 길이, lip 입 모양 글자들, k 글자 한 칸의 초}. 없으면 {}
static func _clip(f: String, a: Array) -> Dictionary: return {f = DIR + f + ".ogg", len = float(a[0]), lip = a[1], k = float(a[2])}
static func story(who: String, line: String) -> Dictionary:
	var a = data().story.get("%s|%s" % [WHO.get(who, who), line]); return {} if a == null else _clip(a[0], a.slice(1))
## 거리의 사람: 저마다 여섯 목소리 가운데 하나를 가진다
static func kind(p) -> int: return int(p.seed * 29.9) % 3 + (3 if p.fem else 0)
const NAME := ["m0", "m1", "m2", "w0", "w1", "w2"]
static func street(p, mad := false) -> Dictionary:
	var a = data().street.get(p.say) if p.say != "" else data()["mad" if mad else "talk"].pick_random()
	if a == null: # 이야기 속 싸움에서 외치는 말
		for w in ["thug", "ma"]: var c := story(w, p.say); if c: return c
		return {}
	var k := kind(p); return _clip(NAME[k] + "_" + a[0], a[1][k])
## 이제부터 이 말을 한다
static func start(p, c: Dictionary, speed := 1.0, ask := false) -> void:
	var at := PackedFloat32Array(); var ch := ""; var t := 0.0; var s: String = c.lip
	for i in range(0, s.length(), 2): at.append(t); ch += s[i]; t += (s.unicode_at(i + 1) - 40) * float(c.k) / speed
	p.lip = {t0 = Time.get_ticks_msec() * .001, at = at, ch = ch, end = t, ask = ask}
## 지금의 입 모양. 말이 끝났으면 null
static func shape(p, tm: float) -> Variant:
	var t: float = tm - p.lip.t0 + .035; if t > p.lip.end: return null
	var i: int = maxi(0, p.lip.at.bsearch(t, false) - 1); return LIP.get(p.lip.ch[i], Vector4.ZERO)
