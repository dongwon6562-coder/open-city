class_name Works
extends Node3D
## 도로 공사장: 한 차로를 막고 굴착기, 착암기, 삽으로 일한다. 신호수 둘이 차를 번갈아 보낸다

static var zones := []; static var by := {} ## 공사 구역 {e, s, w, T}와 길 번호로 찾기
const SPAN := 22.0 ## 가운데에서 차가 서는 자리까지
const KEY := [[0.0, .10, .95, .5, 0.0], [1.6, .22, 1.35, 1.3, 0.0], [2.8, -.30, 1.5, 1.9, 0.0], [4.4, -.35, 1.35, 1.9, -1.45], [5.4, -.25, 1.1, .3, -1.45], [7.2, .0, 1.0, .4, 0.0], [7.8, .10, .95, .5, 0.0]] ## 굴착기 팔: 때, 큰팔, 작은팔, 버킷, 도는 각
var st: Street; var game; var live := {} ## 구역 번호 -> 지금 상태

## 공사할 길을 고른다. 도시를 짓기 전에 부른다
static func plan() -> void:
	if zones.size(): return
	var rg := RandomNumberGenerator.new(); rg.seed = 77; var o := []
	for e: World.Edge in World.edges:
		if e.k != "st" or e.one or e.w < 6 or e.len - e.sa - e.sb < 88 or e.dirt: continue
		var s := (e.sa + e.len - e.sb) / 2; var v: Vector2 = e.at(s)[0]; if World.out(v.x, v.y) or World.district(v.x, v.y) not in ["tower", "mid", "old", "row", "beach"]: continue
		if e.dir(s - 26).angle_to(e.dir(s + 26)) > .10 or e.dir(s - 26).angle_to(e.dir(s + 26)) < -.10 or not World.on_way(v.x, v.y, 90.0).is_empty(): continue
		var lo := World.land(v.x, v.y); var d := e.dir(s) * 24; if absf(World.land(v.x + d.x, v.y + d.y) - lo) > 1.2 or absf(World.land(v.x - d.x, v.y - d.y) - lo) > 1.2: continue
		o.append([v.length() * .6 + rg.randf() * 900, e, s, v])
	o.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for q in o:
		if zones.any(func(z: Dictionary) -> bool: return (z.v as Vector2).distance_to(q[3]) < 420): continue
		var e: World.Edge = q[1]; var f := e.dir(q[2]); var n := Vector2(-f.y, f.x); by[e.i] = {i = zones.size(), e = e, s = q[2], w = float(e.w), v = q[3], yaw = atan2(n.x, n.y)}; zones.append(by[e.i])
		if zones.size() >= 12: break
static func inside(v: Vector2, r := 27.0) -> bool: return zones.any(func(z: Dictionary) -> bool: return (z.v as Vector2).distance_squared_to(v) < r * r)

## 부딪히는 것과 넘어지는 원뿔들 (Builder가 부른다)
static func build(b: Builder, z: Dictionary) -> void:
	var w: float = z.w; b.begin(z.v.x, z.v.y, z.yaw, World.land(z.v.x, z.v.y)); var P := []
	var cone := func(k: String, x: float, zz: float, r: float, h: float, yaw := 0.0) -> void:
		var q := City.Prop.new(); var o := b.w2(x, zz); q.pos = Vector3(o.x, World.land(o.x, o.y) + .02, o.y); q.yaw = float(z.yaw) + yaw; P.append([k, q]); b.circle_col(x, zz, r, h, q)
	for i in 7: cone.call("cone", -16.0 + i * 1.6, lerpf(w - .5, .4, i / 6.0), .2, .7)
	for i in 7: cone.call("drum", -5.6 + i * 2.7, .35, .3, 1.0)
	for i in 5: cone.call("cone", 12.6 + i * 1.5, lerpf(.4, w - .5, i / 4.0), .2, .7)
	cone.call("barrier", -12.2, w * .62, .55, 1.1, PI / 2); cone.call("barrier", 13.0, w * .66, .55, 1.1, PI / 2)
	b.box_col(-9.0, w * .62, 1.2, 1.9, 3.0); b.box_col(-4.9, w * .74, 2.6, 1.5, 1.4); b.box_col(2.8, w * .5, 2.4, 1.7, 2.0); b.box_col(10.6, w * .56, 1.0, 3.0, .6); b.circle_col(3.0, w - 1.0, 1.0, .7)
	for e: Vector2 in [Vector2(-50, 1), Vector2(-31, 1), Vector2(50, -1), Vector2(31, -1)]: b._b("prop", e.x, e.y * (w + .55)).box(e.x + e.y * .03, .1, e.y * (w + .55), .045, 2.1, .045, Color("#8c9296")); b.circle_col(e.x, e.y * (w + .55), .1, 2)
	b.posts.append({k = "work", x = 0.0, z = 0.0, yaw = 0.0, zone = z.i, props = P}); b.end()

func setup() -> void: plan()
func working() -> bool: return game.hour > 7.0 and game.hour < 17.5 and game.weather.rain < .6

func scan() -> void:
	for e: Dictionary in City.posts:
		if e.k != "work" or live.has(e.zone) or not st.live_(Vector2(e.x, e.z), 110): continue
		var z: Dictionary = zones[e.zone]; var S := Street.Spot.new(); S.k = "work"; S.yaw = z.yaw; S.T = Street.T3(z.v.x, World.land(z.v.x, z.v.y) + .02, z.v.y, z.yaw); S.d = {z = z, props = e.props, crew = [], turn = 1, tt = 13.0, clear = false, flip = 0.0}; live[e.zone] = S; S.t = randf() * 5; S.shut = true; _open(S)
	for i in live.keys():
		var S: Street.Spot = live[i]; if not st.live_(S.d.z.v, 128): _close(S); live.erase(i)
func _open(S: Street.Spot) -> void:
	if not working(): return
	S.shut = false; var w: float = S.d.z.w; S.d.crew = []
	for a in [["flag", -18.4, w * .82, -PI / 2], ["flag2", 18.4, -w * .82, PI / 2], ["dig", 2.8, w * .5, PI / 2], ["jack", -1.7, w * .30, PI / 2 + .5], ["shovel", 8.2, w * .42, -PI / 2 - .25], ["boss", 6.0, w + 1.1, PI]]:
		var p := st.person(S.to(a[1], a[2]), S.yaw + a[3], S.T.origin.y); p.duty = {k = "work", fix = true, spot = S, m = a[0], at = Vector2(a[1], a[2]), yaw = S.yaw + a[3], hold = a[0] == "dig"}; p.job = "hard"; p.jacket = false; p.cut = Vector4(p.cut.x, 0, 0, 0); p.hat = "hard"; p.hatc = Color("#f4f4ee") if a[0] == "boss" else Color("#f0b41c"); p.top = Color("#e8641a") if a[0] != "boss" else Color("#c9d62b"); p.inner = p.top; p.legs = Color(["#3b4a5e", "#4a4038", "#2f3a48"].pick_random()); p.shoes = Color("#7a5632"); p.long = false; p.shades = a[0] == "jack"; S.d.crew.append(p)
func _close(S: Street.Spot) -> void:
	for p in S.d.crew: p.duty = {}; p.act = {}; p.sit = 0; p.hop = 0; p.gone = p.gone or p.down <= 0
	S.d.crew = []; S.shut = true

func tick(dt: float) -> void:
	for i in live:
		var S: Street.Spot = live[i]; S.t += dt; var D := S.d
		if S.shut:
			if D.crew.is_empty() and working() and not game.on_screen(D.z.v.x, D.z.v.y): _open(S)
		elif not working() and not game.on_screen(D.z.v.x, D.z.v.y): _close(S)
		# 한쪽씩 보낸다: 시간이 되면 구역이 빌 때까지 둘 다 세운다
		D.tt -= dt; D.flip = move_toward(D.flip, 0.0 if D.turn > 0 and not D.clear else 1.0 if D.turn < 0 and not D.clear else D.flip, dt * 2.5)
		if D.clear:
			var busy := false; for c: Cars.Car in game.cars.list: if c.mode in ["traffic", "flee"] and absf(c.x - D.z.v.x) < 30 and absf(c.z - D.z.v.y) < 30: var v := S.T.affine_inverse() * Vector3(c.x, S.T.origin.y, c.z); if absf(v.x) < SPAN - .8 and absf(v.z) < D.z.w: busy = true
			if not busy or D.tt < -14: D.clear = false; D.turn = -D.turn; D.tt = 12.0
		elif D.tt <= 0: D.clear = true
		if S.shut: continue
		if fmod(S.t, 7.8) > 7.6 and fmod(S.t - dt, 7.8) <= 7.6 and D.z.v.distance_to(Vector2(game.px, game.pz)) < 60: Sfx.at("shovel", S.T * Vector3(6, 0, D.z.w * .5), .5, .7)
		if fmod(S.t, 7.5) < 4.8 and randf() < dt * 7: var v: Vector3 = S.T * Vector3(-1.32, .06, D.z.w * .30 - .1); game.puff(v, Vector3(randf() - .5, .5 + randf() * .4, randf() - .5), .12, .8, .9, Color(.62, .58, .52, .35))

## 이 차가 공사 구역에서 지킬 것 [옆으로 비낀 차로, 빠르기 제한]. q는 가는 쪽으로 잰 거리
func gate(c: Cars.Car, z: Dictionary, q: float, look: float, off: float) -> Array:
	var o: float = z.s if c.dr > 0 else z.e.len - z.s; var x := q - o; var lim := 99.0; if x < -46 or x > 26: return [off, lim]
	var a := x + look; var k := smoothstep(-20, -11, a) * (1 - smoothstep(12.5, 20, a)) if c.dr > 0 else 0.0
	var S: Street.Spot = live.get(z.i); if x > -SPAN: lim = 5.5
	elif S and (S.d.clear or S.d.turn != int(c.dr)): lim = clampf((-SPAN - 2.6 - x) * .55, 0, 9)
	else: lim = 8.0
	return [lerpf(off, -off * .92, k), lim]

# ---------- 일하는 몸 ----------
func act(p: People.Person, dt: float) -> void:
	var D: Dictionary = p.duty; var S: Street.Spot = D.spot; var o := S.to(D.at.x, D.at.y); p.speed = 0; p.x = o.x; p.z = o.y; var t := S.t; var yaw: float = D.yaw; var sz := p.size
	match D.m:
		"jack":
			var on := fmod(t, 7.5) < 4.8; var j := .012 * sin(t * 95) if on else 0.0; Street.ease_(p, {r = Vector3(-.235, 1.075 / sz + j, .40), l = Vector3(.235, 1.075 / sz + j, .40), pr = Vector3(-1, -.1, -.5), pl = Vector3(1, -.1, -.5), lean = .24 + j, drop = .05, fist = 1.0, look = Vector2(0, -.45 if on else -.1)}, dt, 30 if on else 9)
		"shovel":
			var h := _shovel(t); p.act = {r = h[0] + h[1] * -.02 + Vector3(-.02, .02, -.05), l = h[0] + h[1] * .56 + Vector3(.03, .03, -.06), pr = Vector3(-1, -.2, -.4), pl = Vector3(.9, -.7, -.2), lean = h[2], twist = h[3], drop = h[4], fist = 1.0, look = Vector2(h[3] * .6, -.4), w = 1.0}
			var u := fmod(t, 2.6); if u > .55 and u - dt <= .55: Sfx.at("shovel", Vector3(p.x, p.y + .3, p.z), .45, randf_range(.92, 1.08), 6)
		"dig":
			var a := _arm(t); var H := S.T * Street.T3(D.at.x, .53, D.at.y, PI / 2 + a[3]); var v := H * Vector3(.36, 0, -.10); p.x = v.x; p.z = v.z; p.hop = (.80 + S.T.origin.y - p.y); p.sit = .37; yaw = S.yaw + PI / 2 + a[3]; p.yaw = yaw; var g := sin(t * 1.3) * .03; p.act = {r = Vector3(-.25, .66 + g, .30), l = Vector3(.25, .66 - g, .30), fist = .9, w = 1.0, look = Vector2(0, -.12)}
		"boss":
			var u := fmod(t, 19.0); if u < 4: Street.ease_(p, {r = Street.h(p, -.18 + .1 * sin(t * 1.3), .02, .52), look = Vector2(.0, -.1), fist = .75}, dt, 7)
			else: p.act = {}
			if u > 5 and u < 7: p.say_t = maxf(p.say_t, .05)
		_:
			var go: bool = (S.d.turn > 0) == (D.m == "flag") and not S.d.clear; var A := {r = Vector3(-.33, 1.16 / sz, .23), fist = 1.0, look = Vector2(.2 * sin(t * .5), 0)}
			if go: A.l = Street.h(p, .42 + .14 * sin(t * 4), -.30 + .08 * sin(t * 4), .32); A.fl = .1
			else: A.l = Street.h(p, .30, -.02 + .01 * sin(t * 2), .46); A.pl = Vector3(.8, -.9, 0); A.fl = -.2
			Street.ease_(p, A, dt, 8)
	p.yaw = lerp_angle(p.yaw, yaw, minf(1, 8 * dt))

## 삽질 [윗손, 날 쪽 방향, 숙임, 비틂, 낮춤]
func _shovel(t: float) -> Array:
	var K := [[0.0, Vector3(-.10, 1.06, .18), Vector3(.10, -.86, .55), .30, -.1, .04], [.55, Vector3(-.10, .84, .30), Vector3(.10, -.66, .74), .55, -.1, .12], [1.05, Vector3(-.24, .72, .10), Vector3(.22, -.22, .92), .42, .0, .10], [1.55, Vector3(-.10, .98, .30), Vector3(.80, .02, .50), .14, .65, .0], [1.8, Vector3(-.08, 1.02, .30), Vector3(.86, -.12, .40), .12, .7, .0], [2.6, Vector3(-.10, 1.06, .18), Vector3(.10, -.86, .55), .30, -.1, .04]]
	var u := fmod(t, 2.6); var i := 0; while u > K[i + 1][0]: i += 1
	var k := smoothstep(0, 1, (u - K[i][0]) / (K[i + 1][0] - K[i][0])); var a: Array = K[i]; var b: Array = K[i + 1]; return [(a[1] as Vector3).lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k).normalized(), lerpf(a[3], b[3], k), lerpf(a[4], b[4], k), lerpf(a[5], b[5], k)]
func _arm(t: float) -> Array:
	var u := fmod(t, 7.8); var i := 0; while u > KEY[i + 1][0]: i += 1
	var k := smoothstep(0, 1, (u - KEY[i][0]) / (KEY[i + 1][0] - KEY[i][0])); return [lerpf(KEY[i][1], KEY[i + 1][1], k), lerpf(KEY[i][2], KEY[i + 1][2], k), lerpf(KEY[i][3], KEY[i + 1][3], k), lerpf(KEY[i][4], KEY[i + 1][4], k)]

# ---------- 그리기 ----------
func pose() -> void:
	var dig = null; var jk = null; var bd := 1e9
	for i in live:
		var S: Street.Spot = live[i]; var D := S.d; var w: float = D.z.w; var T := S.T; var t := S.t; var R := Basis(Vector3.UP, PI / 2)
		for e in D.props:
			var q: City.Prop = e[1]; var b := Basis(Vector3(cos(q.dir), 0, -sin(q.dir)), q.tilt) * Basis(Vector3.UP, q.yaw)
			st.put(e[0], Transform3D(b, q.pos), Color(1, 1, 1, .7 if fmod(t + q.pos.x, 1.2) < .25 and e[0] != "cone" else .0))
		var at := func(x: float, z: float, yaw := 0.0) -> Transform3D: var v := T * Vector3(x, 0, z); return Street.T3(v.x, World.land(v.x, v.z) + .02, v.z, S.yaw + yaw)
		var A: Transform3D = at.call(-9.0, w * .62, -PI / 2); st.put("arrowboard", A); st.put("arrowlamps", A.scaled_local(Vector3(-1, 1, 1)), Color(1, 1, 1, .7 if fmod(t, 1.3) < .75 else 0.0)); st.put("compressor", at.call(-4.9, w * .74, -PI / 2)); st.put("pipes", at.call(10.6, w * .56, PI / 2)); st.put("heap", (at.call(3.0, w - 1.0) as Transform3D).scaled_local(Vector3(.72, .85, .62))); st.put("heap", (at.call(8.4, w * .80, 2.0) as Transform3D).scaled_local(Vector3(.5, .55, .5)))
		st.put("pit", (at.call(6.3, w * .5) as Transform3D).scaled_local(Vector3(1.25, 1, 1.0)))
		for e in [["work", -50.0, 1.0], ["lane", -31.0, 1.0], ["work", 50.0, -1.0], ["lane", 31.0, -1.0]]: var G: Transform3D = at.call(e[1], e[2] * (w + .55), -PI / 2 * e[2]); G.origin.y += 1.95; st.sign_(e[0], G, .92)
		var a := _arm(t) if not S.shut else [-.1, 1.2, .9, 0.0]; var B: Transform3D = at.call(2.8, w * .5, PI / 2); st.put("digbase", B); var H := B * Street.T3(0, .53, 0, a[3]); st.put("dighouse", H); var b1 := H * Transform3D(Basis(Vector3.RIGHT, a[0]), Vector3(-.18, .42, .84)); st.put("digboom", b1); var b2 := b1 * Transform3D(Basis(Vector3.RIGHT, a[1] - a[0]), Vector3(0, .65, 1.98)); st.put("digstick", b2); st.put("digbucket", b2 * Transform3D(Basis(Vector3.RIGHT, a[2]), Vector3(0, 0, 1.08)))
		if S.shut: continue
		for p: People.Person in D.crew:
			if p.gone or p.down > 0 or p.act.is_empty() or p.duty.is_empty(): continue
			var P := Street.T3(p.x, p.y + .01, p.z, p.yaw)
			match p.duty.m:
				"jack": st.put("jackham", P * Transform3D(Basis(Vector3.UP, PI), Vector3(0, .012 * sin(t * 95) if fmod(t, 7.5) < 4.8 else 0.0, .42)))
				"shovel": var h := _shovel(t); var y: Vector3 = -h[1]; var x := y.cross(Vector3.UP).normalized(); st.put("shovel", P.scaled_local(Vector3.ONE * p.size) * Transform3D(Basis(x, y, x.cross(y)), h[0]))
				"flag", "flag2":
					var go: bool = (D.turn > 0) == (p.duty.m == "flag") and not D.clear; p.duty.f = move_toward(p.duty.get("f", 0.0), 1.0 if go else 0.0, get_process_delta_time() * 3); var F := P * Transform3D(Basis(Vector3.UP, PI * smoothstep(0, 1, p.duty.f)), Vector3(-.33, .5, .30)); st.put("paddle", F); st.sign_("stop", F * Street.T3(0, 1.52, .012), .46); st.sign_("slow", F * Street.T3(0, 1.52, -.012, PI), .46)
		var d := T.origin.distance_to(st._eye); if d < bd: bd = d; dig = B.origin + Vector3.UP; jk = T * Vector3(-1.3, .5, w * .3) if fmod(t, 7.5) < 4.8 else null
	st.sound("digger", dig if bd < 110 else null, .55, 6.0); st.sound("jack", jk if bd < 110 else null, .6, 6.0)
