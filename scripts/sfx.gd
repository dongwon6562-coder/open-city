extends Node
## 소리. 모두 녹음이다(assets/snd, 만드는 법은 tools/sounds.py)

const DIR := "res://assets/snd/"
## 한 소리의 여러 버전: 같은 소리가 되풀이되지 않게 번갈아 쓴다
const MANY := {howl = 3, growl = 3, shot = 4, smg = 3, rifle = 2, shell = 2, boom = 2, ping = 4, crash = 2, bump = 3, step = 6, grass = 4, snow = 6, hit = 4, thunder = 3, swing = 4, cloth = 3, coin = 3, ugh = 6, yell = 5, scream = 4, yellw = 3, screamw = 3, cough = 4, laughm = 5, laughw = 4, ughw = 5, groanm = 5, groanw = 4, angrym = 5, angryw = 4, talkm = 7, talkw = 7, sighm = 3, horror = 2, panic = 3, dog = 3, crow = 2, gull = 2, cow = 2, hoof = 6, neigh = 3, ball = 4, clap = 2, shovel = 3, hammer = 3}
const ONCE := ["bugle", "loon", "pump", "shellin", "shotfar", "reload", "crunch", "glass", "door_in", "door_out", "belt", "horn", "hornlong", "start", "fall", "parry", "splash", "shopdoor", "sirenfar", "tap", "win", "fail", "star", "go", "rooster", "trucky", "rim", "swish", "saw", "busair", "busding", "burst", "pop", "snowhit", "snowskid"]
## 엔진 녹음마다 다섯 구간의 회전수(공회전 = 1), 차 소리마다 [쓸 녹음, 높이, 끝까지 밟았을 때의 회전수]
const AT := {v6 = [1.0, 1.528, 1.938, 2.3, 3.216], v8 = [1.0, 1.312, 1.601, 2.163, 2.77], mt = [1.0, 1.606, 2.182, 2.534, 3.167], bo = [1.0, 1.229, 1.652, 1.914, 2.453]}
const TONE := {i4 = ["v6", 1.16, 4.5], dsl = ["v6", .8, 3.5], v8 = ["v8", 1.0, 4.3], bike = ["mt", 1.2, 3.7], chop = ["mt", .82, 2.9], scoot = ["mt", 1.6, 2.7], jet = ["bo", 1.5, 2.5], out = ["bo", 1.05, 2.4], tug = ["bo", .55, 1.8], prop = ["mt", .70, 2.6]}
const AMB := ["city", "street", "beach", "park", "night", "sea", "field", "meadow", "cric", "walla", "river"]
const FM := [["라디오 끔", "", []], ["항구 비트 98.1", "rnb", ["Sunglasses", "Walking Shoes", "Hooptie With The Windows Down"], [169.6, 167.1, 219.0]], ["롤러 디스코 101.7", "disco", ["Roller Fever", "Can't Stop My Feet", "Grab A Partner"], [145.6, 185.6, 191.7]], ["새벽 칠 88.4", "chill", ["Where I'm High", "Happy Sadie", "Soft as a Dry Pillow"], [171.4, 147.0, 182.4]], ["강철 록 106.6", "metal", ["Maxi Metal", "Mega Metal", "Ultra Metal"], [166.8, 188.1, 157.9]]]
const BED := ["rain", "raincar", "wind", "plow"]
var one := {}
var loops := {}
var players: Array[AudioStreamPlayer] = []
var spots: Array[AudioStreamPlayer3D] = []
var next := 0
var next3 := 0
var enabled := true
var _last := {}
var _low: AudioEffectLowPassFilter; var under := false ## 물속이면 소리가 먹먹하다
var _verb: AudioEffectReverb
var _muf := 20000.0
var _throat: AudioEffectLowPassFilter ## 밟으면 트이고 떼면 먹먹해지는 배기음
var haptic := true; var _buzz := 0.0

func _rec(id: String, looped := false) -> AudioStream:
	var r: AudioStreamOggVorbis = load(DIR + id + ".ogg"); r.loop = looped; return r

## 엔진의 add_bus와 set_bus_send는 소리 내는 스레드를 기다리지 않는다(Godot 4.8). 그 순간 소리를 섞고 있으면 지워진 메모리를 읽으므로 직접 잠근다
func _bus(name: String, to := "Master") -> int:
	AudioServer.lock(); var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, name); AudioServer.set_bus_send(i, to); AudioServer.unlock(); return i

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# 바깥 소리는 건물 사이에서 울리고, 차나 가게 안에서는 먹먹해진다
	var w := _bus("World"); _verb = AudioEffectReverb.new(); _verb.room_size = .55; _verb.damping = .65; _verb.wet = .08; _verb.dry = 1.0; _verb.hipass = .25; _verb.predelay_msec = 45; AudioServer.add_bus_effect(w, _verb)
	_low = AudioEffectLowPassFilter.new(); _low.cutoff_hz = 20000; _low.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(w, _low); _bus("Drive")
	var e := _bus("Engine", "Drive"); _throat = AudioEffectLowPassFilter.new(); _throat.cutoff_hz = 1600; _throat.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(e, _throat)
	var eq := AudioEffectEQ6.new(); var gain := [-14.0, -5.0, 3.0, 4.5, 2.0, 0.0] # 전화기 스피커는 낮은 소리를 못 낸다: 웅웅거림을 덜고 으르렁거리는 높이를 살린다
	for i in 6: eq.set_band_gain_db(i, gain[i])
	AudioServer.add_bus_effect(e, eq); AudioServer.add_bus_effect(_bus("Traffic", "World"), eq)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -.6; AudioServer.add_bus_effect(0, lim)
	for k in MANY: one[k] = range(MANY[k]).map(func(i): return _rec(k + str(i)))
	for k in ONCE: one[k] = [_rec(k)]
	for e2 in AT: for i in 5: loops[e2 + str(i)] = _loop(_rec(e2 + str(i), true), "Engine")
	loops.skid = _loop(_rec("skid", true), "Drive"); loops.tyre = _loop(_rec("tyre", true), "Drive"); loops.flap = _loop(_rec("flap", true), "Drive"); loops.rotor = _loop(_rec("heli", true), "Drive"); for k in ["gravel", "turf", "rattle"]: loops[k] = _loop(_rec(k, true), "Drive")
	for k in AMB + BED: loops[k] = _loop(_rec(k, true), "World")
	_fm = AudioStreamPlayer.new(); add_child(_fm)
	for i in 12: var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	for i in 18: var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.attenuation_filter_cutoff_hz = 5000; p.attenuation_filter_db = -18; p.panning_strength = .8; add_child(p); spots.append(p)
	for i in 4: loops["car%d" % i] = _loop3(8.0, 90.0); loops["car%d" % i].bus = "Traffic"
	for i in 2: loops["cop%d" % i] = _loop3(26.0, 320.0); loops["cop%d" % i].stream = _rec("siren", true)
	loops.heli = _loop3(34.0, 420.0); loops.heli.stream = _rec("heli", true); loops.campfire = _loop3(3.2, 45.0); loops.campfire.stream = _rec("campfire", true)
	for k in TONE: _traffic[k] = _rec(TONE[k][0] + "0", true)
	_traffic.pass = _rec("pass", true); var tr: AudioStreamOggVorbis = _traffic.pass.duplicate(); tr.loop = false; one.pass = [tr] # 지하철 열차가 들어오는 소리

var _traffic := {}
func _loop3(unit: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = unit; p.max_distance = far; p.attenuation_filter_cutoff_hz = 4500; p.attenuation_filter_db = -20; p.panning_strength = .9; add_child(p); return p

## 엔진: 회전수가 다른 다섯 녹음 가운데 이웃한 둘을 겹친다. r = 0(공회전)..1(끝까지), load = 밟은 정도
func engine(kind: String, r: float, load_: float, vol := 1.0, pit := 1.0) -> void:
	var T: Array = TONE.get(kind, ["", 1.0, 1.0]); var t := Time.get_ticks_msec() * .001; var f: float = pow(T[2], clampf(r, 0, 1.05)) * (1 + .007 * sin(t * 5.3) * (1 - r) + .004 * sin(t * 13.7))
	_throat.cutoff_hz = lerpf(_throat.cutoff_hz, 700 + 1500 * r + 8500 * load_ * (.35 + .65 * r), .25)
	for e in AT:
		var A: Array = AT[e]; var i := 0
		while i < 3 and f > A[i + 1]: i += 1
		var x := clampf(log(f / A[i]) / log(A[i + 1] / A[i]), 0, 1); var g := vol * (.42 + .58 * load_) * (.8 + .3 * r)
		for q in 5: loop(e + str(q), (0.0 if e != T[0] else cos(x * PI / 2) if q == i else sin(x * PI / 2) if q == i + 1 else 0.0) * g, f / A[q] * T[1] * pit)

## 지나가는 차 i번
func passing(i: int, kind: String, at: Vector3, speed: float, dop: float, vol := 1.0) -> void:
	var p: AudioStreamPlayer3D = loops["car%d" % i]
	if vol <= 0 or not enabled:
		if p.playing: p.stop()
		return
	var st: AudioStream = _traffic[kind if speed < 11 else "pass"]
	if p.stream != st: p.stream = st
	p.position = at; p.volume_db = linear_to_db(vol * (.6 if speed < 1 else .8 if speed < 11 else 1.0)); p.pitch_scale = clampf(((.95 + speed * .07) if speed < 11 else (.72 + speed * .018)) * dop, .3, 2.2)
	if not p.playing: p.play(randf() * 1.5)

func siren(i: int, at: Vector3, dop: float, on: bool) -> void:
	var p: AudioStreamPlayer3D = loops["cop%d" % i]
	if not on or not enabled:
		if p.playing: p.stop()
		return
	p.position = at; p.volume_db = -2; p.pitch_scale = dop * (1.0 + i * .035)
	if not p.playing: p.play(i * 1.7)

func campfire(at: Vector3, on: bool) -> void: ## 가까운 모닥불이 타닥거리는 소리
	var p: AudioStreamPlayer3D = loops.campfire
	if not on or not enabled:
		if p.playing: p.stop()
		return
	p.position = at; p.volume_db = 2
	if not p.playing: p.play(randf() * 8)

func heli(at: Vector3, on: bool, dop := 1.0) -> void:
	var p: AudioStreamPlayer3D = loops.heli
	if not on or not enabled:
		if p.playing: p.stop()
		return
	p.position = at; p.volume_db = 1; p.pitch_scale = dop
	if not p.playing: p.play(randf() * 4)

## 주변 소리의 울림과 먹먹함. tight = 높은 건물 사이인 정도, cover = 0 바깥, 1 차 안, 2 가게 안
func space(tight: float, cover: int, dt: float) -> void:
	_verb.wet = lerpf(_verb.wet, .05 + tight * .17, minf(1, dt * 2)); _muf = lerpf(_muf, [16000.0, 2600.0, 900.0][cover], minf(1, dt * 6)); _low.cutoff_hz = _muf if not under else 420.0

func quiet_drive() -> void:
	for k in loops: _off(k)

func _off(k: String) -> void: if loops[k].playing: loops[k].stop()

## 라디오: 방송국마다 곡이 실제 시간에 맞춰 흘러가고, 듣지 않는 동안에도 나아간다
var fm := 0; var _fm: AudioStreamPlayer; var _fm_id := ""; var _songs := {}; var _fm_v := 0.0
var fm_t := randf() * 500
func song(st: int) -> Array: ## 지금 나오는 [곡 번호, 지난 시간]
	var L: Array = FM[st][3]; var t := fmod(Time.get_ticks_msec() * .001 + fm_t + st * 77.0, L[0] + L[1] + L[2] + 4.5); var i := 0
	while i < 2 and t > L[i] + 1.5: t -= L[i] + 1.5; i += 1
	return [i, t]
func radio(st: int, vol: float, dt: float) -> void:
	var id := ""; var s := []
	if st > 0 and vol > 0 and enabled: s = song(st); id = "fm_%s%d" % [FM[st][1], s[0]]
	if id != _fm_id:
		_fm_v = move_toward(_fm_v, 0, dt * 2.5)
		if _fm_v <= .01: _fm.stop(); _fm_id = id
	elif id != "":
		var path := DIR + id + ".ogg"
		if not _songs.has(id): # 큰 파일이라 뒤에서 읽는다
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(path)
			elif ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED: _songs = {id: ResourceLoader.load_threaded_get(path)}
			return
		if not _fm.playing and s[1] < _songs[id].get_length() - 1: _fm.stream = _songs[id]; _fm.play(s[1])
		_fm_v = move_toward(_fm_v, vol, dt * .5)
	_fm.volume_db = linear_to_db(maxf(_fm_v, .0001))

## 진동. 세기 0..1
func buzz(ms: int, amp := .5) -> void:
	if not haptic or not OS.has_feature("mobile"): return
	var t := Time.get_ticks_msec() * .001; if t < _buzz: return
	_buzz = t + .06; Input.vibrate_handheld(ms, clampf(amp, .05, 1))

## 사람 목소리. k = ugh(맞음), yell(놀람), scream(비명), cough, laugh, talk(웅얼거림), angry, groan(앓음). tone = 그 사람의 목소리 높이
var _vt := {}
func voice(k: String, fem: bool, pos: Vector3, vol := 1.0, tone := 0.0, unit := 7.0) -> AudioStreamPlayer3D:
	var t := Time.get_ticks_msec() * .001; if t < _vt.get(k, 0.0): return null
	_vt[k] = t + (.12 if k in ["ugh", "talk", "groan"] else .35); var id := k + ("w" if fem else "m"); if not one.has(id): id = k + "w" if fem and one.has(k + "w") else k
	return at(id, pos, vol, tone if tone > 0 else randf_range(.93, 1.07) * (1.22 if fem and k == "cough" else 1.0), unit)

func _loop(s: AudioStream, bus := "World") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80; p.bus = bus; add_child(p); return p

func _pick(id: String) -> AudioStream:
	var a: Array = one.get(id, []); if a.is_empty(): push_error("없는 소리 " + id); return null # 정식판은 없는 이름을 꺼내면 앱이 꺼진다
	var i := randi() % a.size()
	if a.size() > 1 and i == _last.get(id, -1): i = (i + 1) % a.size()
	_last[id] = i; return a[i]

## 내 몸이나 메뉴에서 나는 소리
func play(id: String, vol := 1.0, pitch := 1.0) -> void:
	if not enabled or vol < .02: return
	var p := players[next]; next = (next + 1) % players.size()
	p.stream = _pick(id); p.volume_db = linear_to_db(vol); p.pitch_scale = pitch; if p.stream: p.play()

## 세상 어딘가에서 나는 소리. unit = 제 크기로 들리는 거리(m)
func at(id: String, pos: Vector3, vol := 1.0, pitch := 1.0, unit := 9.0, clip: AudioStream = null) -> AudioStreamPlayer3D:
	if not enabled or vol < .02: return null
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(pos) > unit * 22: return null
	var p := spots[next3]; next3 = (next3 + 1) % spots.size()
	for i in 4: # 하던 말이나 소리를 되도록 끊지 않는다
		if not p.playing: break
		p = spots[next3]; next3 = (next3 + 1) % spots.size()
	p.set_meta("who", null)
	p.stream = clip if clip else _pick(id); p.position = pos; p.unit_size = unit; p.max_distance = unit * 22; p.volume_db = linear_to_db(vol); p.pitch_scale = pitch; if not p.stream: return null
	p.play(); return p

## 이야기의 대사. tel이면 전화기 너머의 소리
var _say: AudioStreamPlayer
func speech(f: String, tel := false, vol := 1.0) -> void:
	if not _say: _say = AudioStreamPlayer.new(); add_child(_say); _bus("Voice"); var b := _bus("Phone", "Voice"); var hp := AudioEffectHighPassFilter.new(); hp.cutoff_hz = 420; AudioServer.add_bus_effect(b, hp); var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 3100; AudioServer.add_bus_effect(b, lp)
	_say.stop(); if f == "" or not enabled: return
	_say.stream = load(f); _say.bus = "Phone" if tel else "Voice"; _say.volume_db = linear_to_db(vol * (1.5 if tel else 1.25)); _say.play()
func hush() -> void: if _say: _say.stop()

## 이야기의 긴장 음악. 곡이 바뀔 때는 앞 곡이 잦아든 뒤에 다음 곡이 나온다
const SCORE := {talk = .34, sneak = .42, chase = .5}
var _mus: AudioStreamPlayer; var _mus_id := ""; var _mus_v := 0.0
func score(id: String, dt: float) -> void:
	if not enabled: id = ""
	if id != _mus_id:
		_mus_v = move_toward(_mus_v, 0, dt * .45)
		if _mus_v > .005: _mus.volume_db = linear_to_db(_mus_v); return
		if _mus: _mus.stop()
		_mus_id = id; _mus_v = 0.0
		if id == "": return
		if not _mus: _mus = AudioStreamPlayer.new(); add_child(_mus)
		_mus.stream = _rec("sc_" + id, true); _mus.volume_db = -60; _mus.play()
	elif id != "": _mus_v = move_toward(_mus_v, SCORE[id], dt * .16); _mus.volume_db = linear_to_db(maxf(_mus_v, .001))

func loop(id: String, vol: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = loops[id]
	if vol < .008 or not enabled:
		if p.playing: p.stop()
		return
	p.volume_db = linear_to_db(vol); p.pitch_scale = maxf(pitch, .05)
	if not p.playing: p.play(randf() * p.stream.get_length() if id in AMB else 0.0)

## 서서히 바뀌는 배경 소리
var _amb := {}
func ambient(want: Dictionary, dt: float) -> void:
	for k in AMB: _amb[k] = move_toward(_amb.get(k, 0.0), want.get(k, 0.0), dt * .35); loop(k, _amb[k])

func quiet() -> void:
	for k in loops: _off(k)
	_fm.stop(); _fm_id = ""; _fm_v = 0
