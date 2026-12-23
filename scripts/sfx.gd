extends Node
## 모든 소리를 코드로 합성한다 (외부 음원 없음)

const RATE := 22050
var one := {}
var loops := {}
var players: Array[AudioStreamPlayer] = []
var next := 0
var enabled := true

func _wav(sec: float, f: Callable, loop := false) -> AudioStreamWAV:
	var n := int(sec * RATE); var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE), -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var lp := [0.0, 0.0]
	var noise := func(k: float) -> float: lp[0] += (randf() * 2 - 1 - lp[0]) * k; return lp[0]
	var saw := func(x: float) -> float: return fposmod(x, 1.0) * 2 - 1
	one.crash = _wav(.55, func(t): return noise.call(.5) * exp(-t * 8) * 1.3 + sin(t * 420 * exp(-t * 6)) * exp(-t * 9) * .6)
	one.hit = _wav(.2, func(t): return noise.call(.25) * exp(-t * 22) * 1.8 + sin(TAU * 90 * t) * exp(-t * 25))
	one.coin = _wav(.5, func(t): return (sin(TAU * 988 * t) * (1.0 if t < .08 else 0.0) + sin(TAU * 1319 * t) * (exp(-(t - .08) * 9) if t >= .08 else 0.0)) * .4)
	one.win = _wav(1.4, func(t): return _chord(t, [523.0, 659.0, 784.0, 1047.0], .13) * .3)
	one.fail = _wav(1.2, func(t): return _chord(t, [392.0, 330.0, 262.0, 196.0], .16) * .35)
	one.horn = _wav(.45, func(t): return (signf(sin(TAU * 370 * t)) + signf(sin(TAU * 466 * t))) * .16 * minf(1, (.45 - t) * 20))
	one.door = _wav(.18, func(t): return noise.call(.12) * exp(-t * 26) * 2.6)
	one.swing = _wav(.16, func(t): return noise.call(.6) * sin(t / .16 * PI) * .35)
	one.shot = _wav(.32, func(t): return noise.call(.8) * exp(-t * 16) * 1.5 + sin(TAU * 130 * exp(-t * 9) * t) * exp(-t * 14))
	one.boom = _wav(.55, func(t): return noise.call(.4) * exp(-t * 8) * 2.0 + sin(TAU * 75 * exp(-t * 5) * t) * exp(-t * 9))
	one.ping = _wav(.22, func(t): return (sin(TAU * 1850 * t) + sin(TAU * 2730 * t) * .6) * exp(-t * 24) * .35)
	one.parry = _wav(.35, func(t): return (sin(TAU * 1240 * t) + sin(TAU * 1866 * t) * .7) * exp(-t * 13) * .4 + noise.call(.7) * exp(-t * 60))
	one.reload = _wav(.5, func(t): return noise.call(.5) * (exp(-t * 60) + (exp(-(t - .3) * 60) if t > .3 else 0.0)) * 1.2)
	one.thunder = _wav(2.6, func(t): return noise.call(.06) * (exp(-t * 1.6) + .7 * exp(-absf(t - .5) * 6)) * 4.5)
	one.star = _wav(.35, func(t): return sin(TAU * (700 + 500 * t) * t) * exp(-t * 7) * .4)
	one.tap = _wav(.06, func(t): return sin(TAU * 620 * t) * exp(-t * 60) * .5)
	one.step = _wav(.07, func(t): return noise.call(.2) * exp(-t * 60) * .9)
	# 엔진: 실린더가 터지는 간격과 배기음의 배음으로 만든다. 15Hz의 배수, 네 번째 = 60Hz
	for e in [["i4", {1: .12, 2: .3, 4: 1.0, 6: .25, 8: .6, 12: .35, 16: .22, 20: .12, 24: .08}, .1], ["v8", {1: .35, 2: .55, 3: .5, 4: .8, 5: .4, 6: .45, 8: 1.0, 10: .3, 12: .4, 16: .5, 20: .2, 24: .2, 32: .12}, .13], ["dsl", {1: .3, 2: .5, 3: .15, 4: 1.0, 5: .2, 8: .7, 12: .45, 16: .4, 24: .3, 32: .22, 40: .16}, .24]]:
		for on in [true, false]: loops[e[0] + ("_on" if on else "_off")] = _loop(_engine(e[1], e[2], on))
	# 타이어: 거친 바람 소리 위에 떨리는 끼익 소리
	var bp := [0.0, 0.0]
	var band := func(fr: float, q: float) -> float: var x := randf() * 2 - 1; var h := sin(PI * fr / RATE) * 2; bp[0] += h * bp[1]; var hi: float = x - bp[0] - q * bp[1]; bp[1] += h * hi; return bp[1] * q
	loops.skid = _loop(_wav(1.0, func(t): return band.call(980 + 90 * sin(TAU * 7 * t), .22) * 1.1 + sin(TAU * 1040 * t + 2.2 * sin(TAU * 11 * t) + 1.2 * sin(TAU * 29 * t)) * .13 + (randf() - .5) * .1, true))
	bp[0] = 0.0; bp[1] = 0.0; loops.wind = _loop(_wav(2.0, func(t): return band.call(420 + 120 * sin(TAU * t), .8) * .8, true))
	bp[0] = 0.0; bp[1] = 0.0; loops.pass = _loop(_wav(1.0, func(t): return band.call(700, .9) * .55 + sin(TAU * 60 * t) * .25 + sin(TAU * 120 * t) * .15, true))
	one.crunch = _wav(.9, func(t): return noise.call(.6) * (exp(-t * 6) + .6 * exp(-absf(t - .13) * 30) + .4 * exp(-absf(t - .27) * 34)) * 1.5 + sin(TAU * 62 * t) * exp(-t * 7) * .8 + (sin(TAU * 311 * t) + sin(TAU * 523 * t)) * exp(-t * 13) * .22)
	one.glass = _wav(.8, func(t): return (sin(TAU * 3100 * t) * exp(-fmod(t, .11) * 40) + sin(TAU * 4270 * t) * exp(-fmod(t + .04, .073) * 60) + sin(TAU * 5230 * t) * exp(-fmod(t, .047) * 80)) * exp(-t * 4.5) * .3 + (randf() - .5) * exp(-t * 22))
	loops.siren = _loop(_wav(1.0, func(t): return sin(900 * TAU * t - 250 * cos(TAU * t)) * .35, true))
	var w := [0.0]
	loops.sea = _loop(_wav(4.0, func(t): w[0] += (randf() * 2 - 1 - w[0]) * .05; return w[0] * (.5 + .4 * sin(TAU * t / 4)) * 1.4, true))
	loops.rain = _loop(_wav(2.0, func(t): return noise.call(.55) * .5 + (randf() - .5) * .12, true))
	loops.radio = _loop(_music())
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); players.append(p)

## 한 바퀴를 표로 만들고 이어 붙인 뒤, 폭발에 맞춰 떨리는 잡음을 섞는다
func _engine(amp: Dictionary, grit: float, on: bool) -> AudioStreamWAV:
	var n := RATE / 15; var tb := PackedFloat32Array(); tb.resize(n); var ph := 1.7; var top := .001
	for k in amp:
		ph = fmod(ph * 7.13 + 1.3, TAU); var a: float = amp[k] * (1.0 if on else exp(-k * .11) * 1.2)
		for i in n: tb[i] += sin(TAU * k * i / n + ph) * a
	for v in tb: top = maxf(top, absf(v))
	var lp := [0.0]
	return _wav(1.0, func(t):
		var i := int(t * RATE); var v: float = tb[i % n] / top; lp[0] += (randf() * 2 - 1 - lp[0]) * .35
		return tanh((v * (1.5 if on else .8) + lp[0] * grit * (.5 + absf(v)) * (2.2 if on else 1.0)) * 1.3) * .62, true)

func quiet_drive() -> void:
	for k in loops: if k in ["skid", "wind", "pass"] or k.ends_with("_on") or k.ends_with("_off"): loop(k, 0)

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

func _loop(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80; add_child(p); return p

func play(id: String, vol := 1.0, pitch := 1.0) -> void:
	if not enabled or vol < .02: return
	var p := players[next]; next = (next + 1) % players.size()
	p.stream = one[id]; p.volume_db = linear_to_db(vol); p.pitch_scale = pitch; p.play()

func loop(id: String, vol: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = loops[id]
	if vol < .01 or not enabled:
		if p.playing: p.stop()
		return
	p.volume_db = linear_to_db(vol); p.pitch_scale = pitch
	if not p.playing: p.play()

func quiet() -> void:
	for k in loops: loop(k, 0)
