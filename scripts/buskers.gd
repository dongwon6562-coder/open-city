class_name Buskers
extends Node3D
## 거리 공연: 기타, 통 북, 춤패. 자리는 광장과 공원 둘레에서 빈 곳을 찾아 정한다. 구경꾼은 박수 치고 찍고 팁을 놓고 간다

const SITES := {plaza = ["dance", "guitar0"], pond = ["guitar1"], college = ["bucket"], wheel = ["dance"], stad = ["bucket"], light = ["guitar0"], carousel = ["guitar1"], term = ["bucket"]}
const SOUND := {dance = "boombox", bucket = "bucket", guitar0 = "busk0", guitar1 = "busk1"}
const T16 := 60.0 / 112 / 4; const BEAT := 60.0 / 108
const PAT := [["X..x..X...X.x...", "....X.......X..x", "x.xx.xx.x.xx.xx."], ["X..x..X.X...x.x.", "....X..x....X...", "x.xx.xx.x.xx.xx."], ["X.....X..xX.....", "....X..x.x..X.xx", "xxx.xxx.xxx.xxx."], ["X..X..X...x.....", "....X...XxXxXXXX", "x.xx.xx........."]]
var st: Street; var game; var list := {}; var _none := {} ## 자리 이름 -> Spot, 자리를 못 찾은 곳
var mine := {} ## 내가 함께 춤추는 중 {S, t}
var _hits := [[], []]; var paid := {}

func _ready() -> void:
	for b in 8: # 통 북 소리와 같은 박자표에서 오른손과 왼손이 칠 때를 뽑는다 [때, 어느 통]
		var P: Array = PAT[[0, 1, 0, 2, 0, 1, 0, 3][b]]
		for s in 16:
			var t := (b * 16 + s + (.08 if s % 2 else 0.0)) * T16; var k: bool = P[0][s] != "."; var n: bool = P[1][s] != "."; var h: bool = P[2][s] != "."
			if n: _hits[1].append([t, 0])
			if k: _hits[0].append([t, 0])
			elif h: if s % 4 == 3 and not n: _hits[1].append([t, 1])
			else: _hits[0].append([t, 1])

func _on(k: String) -> bool: return game.hour > (13.0 if k == "dance" else 10.5) and game.hour < 22.8 and game.weather.rain < .25
## 둘레가 비고 평평하고 길에서 너무 멀지 않은 자리
func _find(o: Vector2, seed: int) -> Array:
	var rg := RandomNumberGenerator.new(); rg.seed = seed; var best := []; var bs := -1e9
	for q in 220:
		var a := rg.randf() * TAU; var v := o + Vector2(cos(a), sin(a)) * rg.randf_range(3, 52); var y := World.land(v.x, v.y); if y < 1 or not World.on_way(v.x, v.y, y).is_empty(): continue
		var g := World.near(v.x, v.y); var to := Vector2(g.x, g.z) - v; var l := to.length() - float(g.e.w); if l < 5.5: continue
		var sc := (9.0 if World.paved(v.x, v.y) else 0.0) - absf(l - 9) * .35 - v.distance_to(o) * .03; if sc <= bs: continue
		var ok := City.hits(v.x, v.y, 3.4, y + .6).is_empty(); var f := to.normalized(); var c := v + f * 2.6; ok = ok and City.hits(c.x, c.y, 2.6, y + .6).is_empty()
		for i in 8: if ok and absf(World.land(v.x + cos(i * TAU / 8) * 3.5, v.y + sin(i * TAU / 8) * 3.5) - y) > .22: ok = false
		for k in list: if ok and Vector2(list[k].T.origin.x, list[k].T.origin.z).distance_to(v) < 24: ok = false
		if ok: bs = sc; best = [v, atan2(f.x, f.y)]
	return best

func scan() -> void:
	for n: String in SITES:
		if not World.sites.has(n): continue
		var o := Vector2(World.sites[n][0], World.sites[n][1]); if not st.live_(o, 92): continue
		for i in SITES[n].size():
			var id := n + str(i); if list.has(id) or _none.has(id): continue
			var P := _find(o, hash(id)); if P.is_empty(): _none[id] = true; continue
			var S := Street.Spot.new(); S.k = SITES[n][i]; S.seed = hash(id) & 0xffff; S.yaw = P[1]; S.T = Street.T3(P[0].x, City.ground(P[0].x, P[0].y), P[0].y, P[1]); S.shut = true; S.d = {crew = [], id = id}; list[id] = S; _open(S)
	for id in list.keys():
		var S: Street.Spot = list[id]; if not st.live_(Vector2(S.T.origin.x, S.T.origin.z), 128): _close(S); list.erase(id)
	if list.is_empty(): _none = {}
	for id in list: var S: Street.Spot = list[id]; if not S.shut: st._still.append([S.to(0, .35), 1.7 if S.k == "dance" else 1.0])

func _open(S: Street.Spot) -> void:
	S.shut = not _on(S.k); if S.shut: return
	S.d.crew = []; S.line = []
	var n := 3 if S.k == "dance" else 1
	for i in n:
		var p := st.person(S.to([0.0, -1.35, 1.35][i], [-.12 if S.k == "bucket" else 0.0, -1.1, -1.1][i]), S.yaw); p.duty = {k = "show", fix = true, spot = S, i = i}; S.d.crew.append(p); p.jacket = false; p.cut.w = 0; p.shades = false
		if S.k == "dance": p.top = Color(["#d8412f", "#f2f0ea", "#1f6fae"][(S.seed + i) % 3]); p.legs = Color("#17191d"); p.hat = ["ball", "", "beanie"][i]; p.hatc = Color("#17191d"); p.long = i == 1; p.bare = true; p.cut.z = 0
		elif S.k == "bucket": p.long = false; p.bare = true; p.top = Color("#3a4a3c"); p.hat = "beanie"; p.hatc = Color("#8a2f22"); p.cut.z = 0
		else: p.top = Color(["#6a5a44", "#2f4a5a"][S.seed % 2]); p.bare = false
	for i in 4 + S.seed % 3: _join(S, null)
	S.next = 5
func _close(S: Street.Spot) -> void:
	for p in S.d.crew.filter(func(q): return q != null): p.duty = {}; p.act = {}; p.gone = p.gone or p.down <= 0
	for p in S.line: st.release(p)
	S.line = []; S.d.crew = []; S.shut = true; if mine.get("S") == S: mine = {}

## 구경꾼의 자리: 앞쪽 반원
func _seat(S: Street.Spot, i: int) -> Vector2: var a := (float([0, 1, -1, 2, -2, 3, -3, 4, -4, 5][i % 10]) + sin(S.seed + i * 2.3) * .22) * .30 + .08; var r := (3.7 if S.k == "dance" else 2.75) + .35 * sin(i * 4.1 + S.seed) + (.9 if i > 7 else 0.0); return S.to(sin(a) * r, cos(a) * r)
func _join(S: Street.Spot, p: People.Person) -> void:
	var used := S.line.map(func(q): return q.duty.i); var i := 0
	while i in used: i += 1
	if i > 9: return
	var v := _seat(S, i); if p == null: p = st.person(v, atan2(S.T.origin.x - v.x, S.T.origin.z - v.y))
	p.carry = ""; p.duty = {k = "crowd", spot = S, i = i, t = 0.0, stay = randf_range(18, 60), m = ["clap", "", "tel", "sway", "clap", ""].pick_random(), tip = randf() < .5}; p.act = {}; S.line.append(p)

func tick(dt: float) -> void:
	for id in list:
		var S: Street.Spot = list[id]
		if S.shut:
			if _on(S.k) and not game.on_screen(S.T.origin.x, S.T.origin.z) and S.d.crew.is_empty(): _open(S)
			continue
		if not _on(S.k) and not S.d.get("end", false): S.d.end = true
		var hurt: bool = S.d.crew.any(func(p): return p.gone or p.down > 0 or p.flee > 0 or p.kind != "ped" or p.hands > 0 and p.hands < .1)
		if hurt or S.d.get("end", false): # 놀라 흩어지거나 마쳤다
			for p in S.d.crew: if p.down <= 0: st.release(p)
			for p in S.line: st.release(p)
			S.line = []; S.shut = true; S.d.end = false; S.d.crew = [null] if hurt else []; if mine.get("S") == S: mine = {}
			continue
		S.t += dt; S.next -= dt; S.line = S.line.filter(func(p): return not p.gone and p.down <= 0 and p.duty.get("spot") == S)
		if S.next <= 0:
			S.next = randf_range(2.5, 6); if S.line.size() < 5 + S.seed % 4:
				var o := Vector2(S.T.origin.x, S.T.origin.z)
				var n := S.line.size(); for p: People.Person in game.people.list: if st.free_(p) and Vector2(p.x, p.z).distance_to(o) < (20 if n > 2 else 34): _join(S, p); break
				if n < 3 and S.line.size() == n and not game.on_screen(o.x, o.y): _join(S, null) # 지나가는 사람이 없는 곳
		if S.d.get("clap", 0.0) > 0: S.d.clap -= dt
	if mine: _dance_me(dt)

func cheer(S: Street.Spot) -> void: S.d.clap = 3.6; Sfx.at("clap", S.T.origin + S.T.basis.z * 3 + Vector3.UP, .8, 1.0, 7)
func _song(S: Street.Spot) -> float: var q: AudioStreamPlayer3D = st._loops.get(SOUND[S.k]); return q.get_playback_position() if q and q.playing else S.t

func drive(p: People.Person, dt: float) -> bool:
	var S: Street.Spot = p.duty.spot; if S.shut: st.release(p); return false
	if p.duty.k == "crowd": return _watch(p, S, dt)
	p.speed = 0; var t := _song(S)
	match S.k:
		"bucket": _drum(p, S, t)
		"dance": _crew(p, S, t, dt)
		_: _strum(p, S, t, dt)
	return true

# ---------- 구경 ----------
func _watch(p: People.Person, S: Street.Spot, dt: float) -> bool:
	var D: Dictionary = p.duty; D.t += dt; var o := Vector2(S.T.origin.x, S.T.origin.z); var v := _seat(S, D.i); var tm := Time.get_ticks_msec() * .001
	if D.t > D.stay:
		if D.tip: # 팁을 놓는다
			var hat := S.to(_hat(S).x, _hat(S).z + .62); if not D.has("put"):
				if st.walk(p, hat, S.yaw + PI, dt, 1.2, .16): D.put = 0.0
				p.act = {}; return true
			D.put += dt; var dn := sin(clampf(D.put / 1.5, 0, 1) * PI); p.speed = 0; p.act = {r = Street.h(p, -.12, lerpf(-.35, -.62, dn), lerpf(.2, .42, dn)), lean = .75 * dn, drop = .20 * dn, look = Vector2(0, -.4), w = minf(1, dn * 2), fist = .5}
			if D.put > .75 and D.put - dt <= .75: Sfx.at("coin", Vector3(p.x, p.y + .3, p.z), .2, 1.2, 4)
			if D.put < 1.5: return true
		S.line.erase(p); st.release(p); return false
	if not st.walk(p, v, atan2(o.x - v.x, o.y - v.y), dt, 1.35, .2): p.act = {}; return true
	var c: float = S.d.get("clap", 0.0); var m: String = "clap" if c > 0 else D.m; var A := {}
	match m:
		"clap":
			var f := 3.6 + fmod(p.seed * 7, 1.2) if c > 0 else 112.0 / 60 if S.k == "bucket" else 1.8; var g := absf(sin(tm * f * PI + p.phase0)); A = {r = Street.h(p, -.03 - .10 * g, -.22, .30), l = Street.h(p, .03 + .10 * g, -.20, .31), pr = Vector3(-.8, -.9, -.2), pl = Vector3(.8, -.9, -.2), fist = -.1, hx = .012 * sin(tm * f * PI * .5), w = 1.0}; p.act = A; return true
		"tel": A = {r = Street.h(p, -.06, .02, .36), pr = Vector3(-.8, -.8, 0), fist = .7, tel = true, look = Vector2(0, .02)}
		"sway": A = {hx = .035 * sin(tm * 3.1 + p.phase0), roll = .05 * sin(tm * 3.1 + p.phase0), look = Vector2(.05 * sin(tm * 3.1), -.05 + .05 * sin(tm * 6.2))}
	if A: Street.ease_(p, A, dt, 6)
	else: p.act = {}
	return true
func _hat(S: Street.Spot) -> Vector3: return Vector3(.35, 0, 1.25) if S.k != "dance" else Vector3(.9, 0, 1.55)

# ---------- 연주 ----------
func _guitar(p: People.Person) -> Transform3D: return Transform3D(Basis(Vector3.UP, -.12) * Basis(Vector3.BACK, .36) * Basis(Vector3.RIGHT, -.16), Street.h(p, -.09, -.43, .185))
func _strum(p: People.Person, S: Street.Spot, t: float, dt: float) -> void:
	var G := _guitar(p); var k := sin(t * TAU * 1.75); var c: float = [.46, .54, .40, .50][int(t / 2.2) % 4] + .02 * sin(t * 5)
	Street.ease_(p, {r = G * Vector3(-.10, .075 + .035 * k, .085), l = G * Vector3(c, -.055, .015), pr = Vector3(-1, -.15, -.35), pl = Vector3(.5, -1, -.25), fist = .55, fl = .85, lean = .05 + .02 * sin(t * 3.6), hx = .02 * sin(t * 1.8), roll = .025 * sin(t * 1.8), look = Vector2(.34 if fmod(t, 9) < 4 else -.1 + .2 * sin(t * .4), -.32 if fmod(t, 9) < 4 else .0 + .05 * sin(t * 3.6))}, dt, 22)

func _drum(p: People.Person, S: Street.Spot, t: float) -> void:
	p.sit = .43 / p.size; var L := 8 * 16 * T16; t = fmod(t, L); var A := {fist = .9, lean = .20 + .03 * sin(t / T16 / 4 * PI), feet = [Vector3(-.235, 0, .14), Vector3(.235, 0, .14)], toe = .0, look = Vector2(.12 * sin(t * .9), -.30 + .09 * absf(sin(t / T16 / 4 * PI)))}
	for q in 2:
		var hs: Array = _hits[q]; var n := 0.0; var up := 1.0; var b := 0; var i := hs.bsearch_custom(t, func(a, v): return a[0] < v)
		var nx: Array = hs[i % hs.size()]; var pv: Array = hs[i - 1]; n = fposmod(nx[0] - t, L); var s := fposmod(t - pv[0], L); up = minf(smoothstep(0, .10, n), smoothstep(0, .12, s)); b = nx[1] if n < s else pv[1]
		var sd := -1.0 if q == 0 else 1.0; var tip := Vector3([.05 * sd, .37 * sd][b], [.375, .31][b], [.55, .47][b]) / p.size; var e := .20 + .75 * up # 막대가 선 정도
		var gr := tip + Vector3(sd * .11, .13 + .26 * up, -.27 + .05 * up); p.duty["s%d" % q] = [gr, tip + Vector3(0, .24 * up * e, 0)]; A["r" if q == 0 else "l"] = gr + Vector3(sd * .015, .03, -.075); A["pr" if q == 0 else "pl"] = Vector3(sd, -.6, -.3)
	A.w = 1.0; p.act = A

# ---------- 춤 ----------
## 박자 b에서의 춤 동작. m 동작 번호
static func moves(p: People.Person, m: int, b: float) -> Dictionary:
	var u := fposmod(b, 8.0); var s := sin(b * PI); var c := cos(b * PI); var bo := absf(sin(b * PI)); var h := func(x: float, y: float, z: float) -> Vector3: return Street.h(p, x, y, z)
	match m:
		0: return {hx = .09 * sin(b * PI / 2), drop = .05 + .06 * bo, roll = .10 * sin(b * PI / 2), hip = .3 * sin(b * PI / 2), twist = -.35 * sin(b * PI / 2), r = h.call(-.28 - .10 * s, -.24 + .14 * s, .22 + .14 * c), l = h.call(.28 - .10 * s, -.24 - .14 * s, .22 - .14 * c), fist = .8, step = .28 * sin(b * PI / 2), feet = [Vector3(-.16, maxf(0, sin(b * PI / 2)) * .09, .03), Vector3(.16, maxf(0, -sin(b * PI / 2)) * .09, .03)]}
		1: # 팔 물결
			var w := func(o: float) -> float: return .17 * sin(b * PI * .75 + o)
			return {drop = .04 + .03 * bo, twist = .12 * s, hx = .03 * s, r = h.call(-.62, .0 + w.call(1.6), .10), l = h.call(.62, .0 + w.call(0.0), .10), pr = Vector3(-.3, -1.0 - 1.4 * w.call(2.4) * 6, -.3), pl = Vector3(.3, -1.0 - 1.4 * w.call(.8) * 6, -.3), fist = 0.0, look = Vector2(.5 * sin(b * PI * .375), 0)}
		2: # 주저앉아 발 구르기
			var k := .36 + .05 * bo; var f := sin(b * PI); return {drop = k, lean = .30, r = h.call(-.34, -.30 + .2 * f, .34), l = h.call(.34, -.30 - .2 * f, .34), fist = .6, feet = [Vector3(-.20, .05 * maxf(0, f), .10 + .34 * maxf(0, f)), Vector3(.20, .05 * maxf(0, -f), .10 + .34 * maxf(0, -f))], hopp = .05 * bo}
		3: # 돌기
			var q := clampf(fposmod(b, 4.0) / 2.0, 0, 1); var e := q * q * (3 - 2 * q); return {turn = e * TAU, drop = .10 * (1 - sin(q * PI)), r = h.call(-.10 - .3 * (1 - sin(q * PI)), -.16, .22), l = h.call(.10 + .3 * (1 - sin(q * PI)), -.12, .24), fist = .7, hopp = .06 * sin(q * PI)}
		4: # 로봇: 박마다 딱딱 멈춘다
			var i := int(floorf(b)) % 4; var R0: Array = [[Vector3(-.30, .02, .34), Vector3(.24, -.45, .12)], [Vector3(-.24, -.45, .12), Vector3(.30, .02, .34)], [Vector3(-.40, .22, .10), Vector3(.40, .22, .10)], [Vector3(-.34, -.22, .30), Vector3(.34, .20, .20)]][i]; return {r = h.call(R0[0].x, R0[0].y, R0[0].z), l = h.call(R0[1].x, R0[1].y, R0[1].z), twist = [.45, -.45, 0.0, .3][i], roll = [.08, -.08, 0.0, .12][i], drop = [.04, .04, .12, .06][i], look = Vector2([.6, -.6, 0.0, .4][i], 0), fist = .0}
		5: # 뒤로 공중돌기: 4박에 한 번
			var t := fposmod(b, 4.0) * Buskers.BEAT; var j := clampf((t - .42) / .72, 0, 1); var up := sin(j * PI); var pre := smoothstep(0, .30, t) * (1 - smoothstep(.36, .46, t)); var post := smoothstep(1.12, 1.2, t) * (1 - smoothstep(1.3, 1.7, t)); var tk := smoothstep(.1, .3, j) * (1 - smoothstep(.72, .92, j)); var C := Vector3(0, .95, 0)
			var A := {drop = .34 * maxf(pre, post) + .16 * tk, lean = .55 * pre + .35 * post + .55 * tk, r = h.call(-.20, lerpf(lerpf(-.4, .5, smoothstep(.36, .5, t)), -.45, tk), lerpf(-.25 * pre, .28, tk)), l = h.call(.20, lerpf(lerpf(-.4, .5, smoothstep(.36, .5, t)), -.45, tk), lerpf(-.25 * pre, .28, tk)), fist = .4, w = 1.0, raw = true, flip = true}
			if j > 0 and j < 1: A.T = Transform3D(Basis(), C + Vector3(0, .78 * up, -.25 * j)) * Transform3D(Basis(Vector3.RIGHT, -TAU * smoothstep(.02, .98, j)), Vector3.ZERO) * Transform3D(Basis(), -C); A.feet = [Vector3(-.10, .50 * tk, .22 * tk), Vector3(.10, .50 * tk, .22 * tk)]
			return A
		6: # 물구나무
			var t := fposmod(b, 8.0) * Buskers.BEAT; var k := smoothstep(.5, 1.25, t) * (1 - smoothstep(3.1, 3.9, t)); var H: float = Street.dim(p)[0] + .50; var A := {r = h.call(-.20, .49, .06), l = h.call(.20, .49, .06), pr = Vector3(-1, .2, .2), pl = Vector3(1, .2, .2), fist = -.1, w = smoothstep(0, .4, t) * (1 - smoothstep(3.9, 4.3, t)), raw = true, flip = k > .9, drop = .25 * (smoothstep(0, .4, t) * (1 - smoothstep(.5, .9, t)) + smoothstep(3.5, 3.9, t) * (1 - smoothstep(3.9, 4.4, t)))}
			if k > .001: A.T = Transform3D(Basis(Vector3.RIGHT, PI * k), Vector3(0, H * smoothstep(.0, 1.0, k), .35 * sin(k * PI) - .1 * k)); var sp := sin(t * 2.6) * .25; A.feet = [Vector3(-.10 - .28 * k, .10 * k, (.25 + sp) * k), Vector3(.10 + .28 * k, .22 * k, (-.25 + sp) * k)]; A.look = Vector2(0, .5 * k)
			return A
	return {}

const SETS := [[0, 1, 5, 2, 3, 6, 4, 0], [0, 4, 0, 1, 0, 3, 0, 2], [0, 3, 0, 4, 0, 1, 0, 2]] ## 여덟 박마다 바뀌는 동작: 가운데, 옆 둘
func _crew(p: People.Person, S: Street.Spot, t: float, dt: float) -> void:
	var i: int = p.duty.i; var b := t / BEAT; var turn := int(b / 24) % 3; var lead := (i - turn + 3) % 3 == 0; var bar := int(b / 8); var m: int = (SETS[0][bar % 8] if lead else SETS[1 + (i % 2)][bar % 8]); var o := S.to([0.0, -1.35, 1.35][(i - turn + 3) % 3], 0.05 if lead else -1.1); _apply(p, moves(p, m, b), S.yaw, o, dt)
	if lead and p.act.get("flip", false) and fposmod(b, 8.0) > 5.6 and S.d.get("clap", 0.0) <= 0: cheer(S)
func _apply(p: People.Person, A: Dictionary, yaw: float, o: Vector2, dt: float) -> void:
	var f := Vector2(cos(yaw), -sin(yaw)); var v := o + f * float(A.get("step", 0.0)); p.x = lerpf(p.x, v.x, minf(1, 6 * dt)); p.z = lerpf(p.z, v.y, minf(1, 6 * dt)); p.yaw = lerp_angle(p.yaw, yaw + A.get("turn", 0.0), minf(1, 16 * dt)); p.hop = A.get("hopp", 0.0); p.still = 0
	if A.get("raw", false): p.act = A
	else: var feet = A.get("feet"); var fl: bool = A.get("flip", false); Street.ease_(p, A, dt, 16); if feet: p.act.feet = feet; p.act.flip = fl

func _dance_me(dt: float) -> void:
	var me: People.Person = game.me; var S: Street.Spot = mine.S; mine.t += dt; var b := _song(S) / BEAT
	if game.hud.stick.length() > .25 or game.car or game.state != "play" or me.down > 0 or me.air or game.fight.weapon != "fist" or S.shut or mine.t > 26:
		var d: float = mine.t; mine = {}; me.act = {}; me.hop = 0; if d > 12 and not S.shut and me.down <= 0:
			cheer(S); if paid.get(S.d.id, -1) != int(game.clock / 24): paid[S.d.id] = int(game.clock / 24); game.cash += 20; Sfx.play("coin"); game.law.shame(-2); game.hud.toast("구경꾼이 팁을 줬어요  +$20"); game.save()
		return
	_apply(me, moves(me, [0, 1, 3, 2, 4, 0, 5][int(mine.t / BEAT / 8) % 7], b), mine.yaw, mine.at, dt)

# ---------- 내가 할 일 ----------
func _near() -> Array:
	var me := Vector2(game.px, game.pz)
	for id in list:
		var S: Street.Spot = list[id]; if S.shut: continue
		var ht := _hat(S); if me.distance_to(S.to(ht.x, ht.z)) < 1.5: return [S, "tip"]
		if S.k == "dance" and me.distance_to(S.to(0, .4)) < 4.4 and game.fight.weapon == "fist": return [S, "dance"]
	return []
func label() -> String:
	if mine: return "그만 추기"
	var n := _near(); return "" if n.is_empty() else "팁 $5" if n[1] == "tip" else "같이 춤추기"
func use() -> void:
	if mine: mine.t = maxf(mine.t, 0.0); var S0: Street.Spot = mine.S; game.me.act = {}; game.me.hop = 0; mine = {}; return
	var n := _near(); if n.is_empty(): return
	var S: Street.Spot = n[0]
	if n[1] == "tip":
		if game.cash < 5: game.hud.toast("돈이 모자라요"); return
		game.cash -= 5; Sfx.play("coin", .6); game.hud.toast("팁을 놓았어요  -$5"); game.law.shame(-1); S.d.clap = 2.5; if randf() < .5: game.law.say(S.d.crew[0], ["고맙습니다!", "최고예요!", "덕분에 힘이 나네요!"].pick_random())
		game.save()
	else: mine = {S = S, t = 0.0, at = Vector2(game.px, game.pz), yaw = S.yaw if S.to(0, 0).distance_to(Vector2(game.px, game.pz)) < 2.2 else game.me.yaw}

# ---------- 그리기 ----------
func pose() -> void:
	var near := {}; var eye := st._eye
	for id in list:
		var S: Street.Spot = list[id]; if S.shut: continue
		var d := S.T.origin.distance_to(eye); var k: String = SOUND[S.k]; if d < near.get(k, [1e9])[0]: near[k] = [d, S.T.origin + Vector3.UP * .6]
		var T := S.T; var ht := _hat(S); var p: People.Person = S.d.crew[0]; var B := Street.T3(p.x, p.y + .02, p.z, p.yaw).scaled_local(Vector3.ONE * p.size)
		match S.k:
			"bucket":
				st.put("buckets", T); st.put("tiphat", T * Street.T3(ht.x, .02, ht.z)); st.sign_("tips", T * Transform3D(Basis(Vector3.RIGHT, -.5), Vector3(-.35, .16, 1.15)), .26)
				if p.duty.has("s0") and p.act: for q in 2: var s: Array = p.duty["s%d" % q]; var y: Vector3 = (s[0] - s[1]).normalized(); var x := y.cross(Vector3(0, 0, 1)).normalized(); st.put("stick", B * Transform3D(Basis(x, y, x.cross(y)), s[1] + y * .37))
			"dance": st.put("mat", T * Street.T3(0, .02, 0)); st.put("boombox", T * Street.T3(-2.1, .02, -.7, .35)); st.put("tiphat", T * Street.T3(ht.x, .02, ht.z)); st.sign_("tips", T * Transform3D(Basis(Vector3.RIGHT, -.5), Vector3(.45, .16, 1.55)), .26)
			_: st.put("amp", T * Street.T3(-1.05, .02, -.15, .2)); st.put("case", T * Street.T3(ht.x, .02, ht.z + .1, .15)); if p.act: st.put("guitar", B * _guitar(p))
	for k in ["boombox", "bucket", "busk0", "busk1"]: st.sound(k, near[k][1] if near.has(k) and near[k][0] < 75 else null, .9, 4.5)
