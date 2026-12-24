extends Node
## 소리. 대부분은 녹음(assets/snd, 만드는 법은 tools/sounds.py)이고, 메뉴와 보상 소리, 라디오만 코드로 합성한다

const RATE := 22050
const DIR := "res://assets/snd/"
## 한 소리의 여러 버전: 같은 소리가 되풀이되지 않게 번갈아 쓴다
const MANY := {shot = 4, boom = 2, ping = 4, crash = 2, bump = 3, step = 6, grass = 4, hit = 4, thunder = 3}
const ENGINES := ["i4", "v8", "dsl"]
const AMB := ["city", "street", "beach", "park", "night", "sea"]
const BED := ["rain", "raincar", "wind"]
var one := {}
var loops := {}
var players: Array[AudioStreamPlayer] = []
var spots: Array[AudioStreamPlayer3D] = []
var next := 0
var next3 := 0
var enabled := true
var _last := {}
var _low: AudioEffectLowPassFilter
var _verb: AudioEffectReverb
var _muf := 20000.0

func _wav(sec: float, f: Callable, loop := false) -> AudioStreamWAV:
	var n := int(sec * RATE); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE), -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w

func _rec(id: String, looped := false) -> AudioStream:
	var r: AudioStreamOggVorbis = load(DIR + id + ".ogg"); r.loop = looped; return r

func _bus(name: String, to := "Master") -> int:
	var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, name); AudioServer.set_bus_send(i, to); return i

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# 바깥 소리는 건물 사이에서 울리고, 차나 가게 안에서는 먹먹해진다
	var w := _bus("World"); _verb = AudioEffectReverb.new(); _verb.room_size = .55; _verb.damping = .65; _verb.wet = .08; _verb.dry = 1.0; _verb.hipass = .25; _verb.predelay_msec = 45; AudioServer.add_bus_effect(w, _verb)
	_low = AudioEffectLowPassFilter.new(); _low.cutoff_hz = 20000; _low.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(w, _low); _bus("Drive")
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -.6; AudioServer.add_bus_effect(0, lim)
	for k in MANY: one[k] = range(MANY[k]).map(func(i): return _rec(k + str(i)))
	for k in ["shotfar", "reload", "crunch", "glass", "door_in", "door_out", "horn", "hornlong", "start", "fall", "parry", "splash", "shopdoor"]: one[k] = [_rec(k)]
	var lp := [0.0]
	var noise := func(k: float) -> float: lp[0] += (randf() * 2 - 1 - lp[0]) * k; return lp[0]
	one.coin = [_wav(.5, func(t): return (sin(TAU * 988 * t) * (1.0 if t < .08 else 0.0) + sin(TAU * 1319 * t) * (exp(-(t - .08) * 9) if t >= .08 else 0.0)) * .4)]
	one.win = [_wav(1.4, func(t): return _chord(t, [523.0, 659.0, 784.0, 1047.0], .13) * .3)]
	one.fail = [_wav(1.2, func(t): return _chord(t, [392.0, 330.0, 262.0, 196.0], .16) * .35)]
	one.star = [_wav(.35, func(t): return sin(TAU * (700 + 500 * t) * t) * exp(-t * 7) * .4)]
	one.tap = [_wav(.06, func(t): return sin(TAU * 620 * t) * exp(-t * 60) * .5)]
	one.swing = [_wav(.16, func(t): return noise.call(.6) * sin(t / .16 * PI) * .35)]
	for e in ENGINES: for i in 3: for o in ["on", "off"]: loops[e + str(i) + o] = _loop(_rec(e + str(i) + o, true), "Drive")
	loops.skid = _loop(_rec("skid", true), "Drive"); loops.tyre = _loop(_rec("tyre", true), "Drive")
	for k in AMB + BED: loops[k] = _loop(_rec(k, true), "World")
	one.sirenfar = [_rec("sirenfar")]; loops.radio = _loop(_music(), "Master")
	for i in 12: var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	for i in 14: var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.attenuation_filter_cutoff_hz = 5000; p.attenuation_filter_db = -18; p.panning_strength = .8; add_child(p); spots.append(p)
	for i in 4: loops["car%d" % i] = _loop3(8.0, 90.0)
	for i in 2: loops["cop%d" % i] = _loop3(26.0, 320.0); loops["cop%d" % i].stream = _rec("siren", true)
	for e in ENGINES: _traffic[e] = _rec(e + "1on", true)
	_traffic.pass = _rec("pass", true)

var _traffic := {}
func _loop3(unit: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = unit; p.max_distance = far; p.attenuation_filter_cutoff_hz = 4500; p.attenuation_filter_db = -20; p.panning_strength = .9; add_child(p); return p

## 엔진: 낮은, 중간, 높은 회전수 녹음을 겹쳐 넘긴다. r = 0(공회전)..1(끝까지), load = 밟은 정도
const STEP := [1.0, 2.2, 4.6]
func engine(kind: String, r: float, load_: float, vol := 1.0) -> void:
	for e in ENGINES:
		var top := 5.6 if e == "i4" else (6.4 if e == "v8" else 4.2); var f := lerpf(1.0, top, clampf(r, 0, 1)); var x := clampf(log(f / STEP[0]) / log(STEP[1]), 0, 1) + clampf(log(f / STEP[1]) / log(STEP[2] / STEP[1]), 0, 1)
		for i in 3:
			var g := clampf(1 - absf(x - i), 0, 1) if e == kind else 0.0; g = sqrt(g) * vol; var p := f / float(STEP[i])
			loop(e + str(i) + "on", g * (.1 + load_ * .62), p); loop(e + str(i) + "off", g * (.5 - load_ * .36), p)

## 지나가는 차 i번
func passing(i: int, kind: String, at: Vector3, speed: float, dop: float, vol := 1.0) -> void:
	var p: AudioStreamPlayer3D = loops["car%d" % i]
	if vol <= 0 or not enabled:
		if p.playing: p.stop()
		return
	var st: AudioStream = _traffic[kind if speed < 11 else "pass"]
	if p.stream != st: p.stream = st
	p.position = at; p.volume_db = linear_to_db(vol); p.pitch_scale = clampf(((.5 + speed * .045) if speed < 11 else (.72 + speed * .018)) * dop, .3, 2.2)
	if not p.playing: p.play(randf() * 1.5)

func siren(i: int, at: Vector3, dop: float, on: bool) -> void:
	var p: AudioStreamPlayer3D = loops["cop%d" % i]
	if not on or not enabled:
		if p.playing: p.stop()
		return
	p.position = at; p.volume_db = -2; p.pitch_scale = dop * (1.0 + i * .035)
	if not p.playing: p.play(i * 1.7)

## 주변 소리의 울림과 먹먹함. tight = 높은 건물 사이인 정도, cover = 0 바깥, 1 차 안, 2 가게 안
func space(tight: float, cover: int, dt: float) -> void:
	_verb.wet = lerpf(_verb.wet, .05 + tight * .17, minf(1, dt * 2)); _muf = lerpf(_muf, [16000.0, 2600.0, 900.0][cover], minf(1, dt * 6)); _low.cutoff_hz = _muf

func quiet_drive() -> void:
	for k in loops: if k != "radio": _off(k)

func _off(k: String) -> void: if loops[k].playing: loops[k].stop()

func _chord(t: float, f: Array, step: float) -> float:
	var s := 0.0
	for i in f.size():
		var u: float = t - i * step
		if u > 0: s += sin(TAU * f[i] * u) * exp(-u * 4)
	return s

## 라디오: 8마디 신스 루프
func _music() -> AudioStreamWAV:
	var beat := 60.0 / 96; var n := int(beat * 32 * RATE); var b := PackedByteArray(); b.resize(n * 2)
	var roots := [55.0, 43.65, 65.41, 49.0]; var ch := [[220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 261.6, 329.6], [196.0, 246.9, 293.7]]
	var arp := [0, 1, 2, 1, 2, 0, 1, 2]; var lp := 0.0; var hp := 0.0
	for i in n:
		var t := float(i) / RATE; var bt := t / beat; var bar := int(bt / 8) % 4; var e := fmod(bt * 2, 1.0) * beat / 2; var st := int(bt * 2)
		var bf: float = roots[bar]; var s := (fposmod(bf * t, 1.0) * 2 - 1) * exp(-e * 5)
		lp += (s - lp) * .12; var o := lp * .5
		var k := fmod(bt, 1.0) * beat; o += sin(TAU * (45 * k + 6 * (1 - exp(-k * 30)))) * exp(-k * 9) * .5
		var nz := randf() * 2 - 1
		if int(bt) % 2 == 1: o += nz * exp(-k * 16) * .16
		hp = nz - hp * .5; o += hp * exp(-e * 45) * .05
		for f in ch[bar]: o += sin(TAU * f * t + .6 * sin(TAU * 5 * t)) * .035
		var af: float = ch[bar][arp[st % 8]] * 2; o += (absf(fposmod(af * t, 1.0) * 4 - 2) - 1) * exp(-e * 7) * .11
		b.encode_s16(i * 2, int(clampf(o, -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = b; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w

func _loop(s: AudioStream, bus := "World") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80; p.bus = bus; add_child(p); return p

func _pick(id: String) -> AudioStream:
	var a: Array = one[id]; var i := randi() % a.size()
	if a.size() > 1 and i == _last.get(id, -1): i = (i + 1) % a.size()
	_last[id] = i; return a[i]

## 내 몸이나 메뉴에서 나는 소리
func play(id: String, vol := 1.0, pitch := 1.0) -> void:
	if not enabled or vol < .02: return
	var p := players[next]; next = (next + 1) % players.size()
	p.stream = _pick(id); p.volume_db = linear_to_db(vol); p.pitch_scale = pitch; p.play()

## 세상 어딘가에서 나는 소리. unit = 제 크기로 들리는 거리(m)
func at(id: String, pos: Vector3, vol := 1.0, pitch := 1.0, unit := 9.0) -> void:
	if not enabled or vol < .02: return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(pos) > unit * 22: return
	var p := spots[next3]; next3 = (next3 + 1) % spots.size()
	p.stream = _pick(id); p.position = pos; p.unit_size = unit; p.max_distance = unit * 22; p.volume_db = linear_to_db(vol); p.pitch_scale = pitch; p.play()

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
