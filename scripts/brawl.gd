class_name Brawl
extends Node3D
## 맨손 싸움의 손맛: 맞은 곳마다 다른 휘청임, 몸을 빼서 피하기, 밀치기와 벽에 부딪힘, 주변 물건 줍기와 던지기, 상대의 성격
## 자세는 pose()가 만들고 people.gd의 draw()가 거리의 몸짓(p.act)처럼 그린다

## 집어 쓰는 물건: use 몇 번 치면 부서지나, thr 던졌을 때 피해, n 이름, frag 깨지는 색
const ITEMS := {
	bottle = {n = "빈 병", use = 1, thr = 20.0, frag = "#5c7a4a", snd = "glass"},
	lid = {n = "쓰레기통 뚜껑", use = 7, thr = 17.0, frag = "#8b9094", snd = "ping"},
	plank = {n = "각목", use = 5, thr = 16.0, frag = "#9a7a52", snd = "bump"},
	chair = {n = "의자", use = 2, thr = 30.0, frag = "#7a5232", snd = "crash"},
	snowball = {n = "눈뭉치", use = 1, thr = 3.0, frag = "#f2f6fb", snd = "snowhit"},
	club = {n = "떨어진 방망이", use = 10, thr = 18.0, frag = "#c08a4e", snd = "bump"},
}
## 맞은 자리에 따른 휘청임의 길이
const REEL := {head = .42, side = .5, gut = .62, chin = .6, push = .7, wall = 1.15, daze = 1.5, off = .95, arm = .3, chest = .62, arml = .7, armr = .7, knee = 1.05}
const TAUNT := ["덤벼 봐!", "겨우 그 정도야?", "여기 네가 올 데 아니야."]
const QUIT := ["그만! 내가 졌어!", "알았어, 갈게! 간다고!", "난 이 일 안 할래!"]
const RUSH := ["한꺼번에 덤벼!", "뒤로 돌아가!"]

var game
var slip := 0.0; var slip_d := Vector2.ZERO; var slip_s := 1.0; var slip_ok := false; var _rest := 0.0; var open := 0.0 ## 피하는 중(남은 시간), 방향, 옆, 제때 피했나, 받아칠 수 있는 남은 시간
var left := 0; var old_w := "fist" ## 든 물건을 몇 번 더 쓸 수 있나, 집기 전에 들었던 무기
var loose := [] ## 바닥의 물건 {k, at, yaw, key}
var fly := [] ## 날아가는 물건 {k, p, v, s, by, dmg}
var _seen := {}; var _scan := 0.0; var _mm := {}; var _kick := Vector3.ZERO; var _kv := Vector3.ZERO; var _taunt := 6.0

func setup(g) -> void:
	game = g
	for k in ITEMS: _mm[k] = Geo.multi(self, game.people._m[k].mesh, 24, true); _mm[k].visible_instance_count = 0

## 손에 드는 물건의 모양 (팔뚝은 -Y, 물건은 +Z로 뻗는다)
static func meshes(bat: Geo, m: Material) -> Array:
	var b := Geo.new(); var br := []; var G := Color("#3f6238")
	for e in [[-.05, .013], [-.045, .017], [-.03, .014], [.03, .016], [.07, .030], [.10, .037], [.24, .038], [.255, .032]]:
		var ring := PackedVector3Array(); for q in 12: var a := TAU * q / 12; ring.append(Vector3(cos(a) * e[1], -.31 + sin(a) * e[1], e[0]))
		br.append(ring)
	b.loft(br, G); b.box(0, -.31, .17, .0765, .05, .08, Color("#e6dcc0"))
	var l := Geo.new(); var lr := []; var M := Color("#8f959a")
	for e in [[.02, .27], [.05, .275], [.055, .25], [.085, .17], [.10, .06], [.102, .004]]:
		var ring := PackedVector3Array(); for q in 20: var a := TAU * q / 20; ring.append(Vector3(cos(a) * e[1], -.27 + sin(a) * e[1], e[0]))
		lr.append(ring)
	l.loft(lr, M); l.box(0, -.27, .115, .12, .02, .02, M.darkened(.4)); l.box(0, -.27, .03, .36, .36, .004, M.darkened(.5)); l.box(0, -.27, .03, .24, .48, .004, M.darkened(.5)); l.box(0, -.27, .03, .48, .24, .004, M.darkened(.5))
	var w := Geo.new(); w.box(0, -.31, .36, .042, .058, .98, Color("#a5835a")); w.box(0, -.31, .82, .043, .020, .02, Color("#5a452e")); w.box(.012, -.285, .7, .006, .03, .006, Color("#6d7276"))
	var c := Geo.new(); var W := Color("#7a5232"); var D := W.darkened(.25)
	for s in [-1, 1]:
		c.box(s * .19, -.31, .34, .035, .035, .92, W) # 등받이 기둥이자 뒷다리
		c.box(s * .19, -.70, .58, .035, .035, .44, W); c.box(s * .19, -.52, .62, .022, .36, .03, D)
	for z in [-.08, .06, .20]: c.box(0, -.31, z, .36, .022, .07, D)
	c.box(0, -.51, .36, .42, .42, .035, W.lightened(.08)); c.box(0, -.70, .62, .36, .022, .03, D)
	var sb := Geo.new(); sb.ball(Vector3(0, -.315, .035), Vector3(.05, .047, .05), Color("#eef3f9"))
	return [["bottle", b, 1, m], ["lid", l, 1, m], ["plank", w, 1, m], ["chair", c, 1, m], ["club", bat, 1, m], ["snowball", sb, 1, m]]

# ---------- 자세 ----------
static func _h(p, r: Vector3, l: Vector3) -> Dictionary: return {r = Street.h(p, r.x, r.y, r.z), l = Street.h(p, l.x, l.y, l.z), pr = Vector3(-.8, -.7, -.3), pl = Vector3(.8, -.7, -.3), fist = .9}
static func _env(t: float, d: float, a := .07) -> float: return smoothstep(0.0, a, t) * (1 - smoothstep(d * .55, d, t))
const FEET := [Vector3(-.13, 0, .19), Vector3(.13, 0, -.2)]
## 지금 이 사람이 하는 싸움 동작의 몸짓. 없으면 빈 사전
static func pose(p) -> Dictionary:
	if p.at > 0 and Fight.MOVES[p.atk].has("ps"): return _swing(p, Fight.MOVES[p.atk])
	if p.stag > 0 and not p.reel.is_empty(): return _reel(p)
	if p.dodge > 0: return _dodge(p)
	return {}

static func _swing(p, m: Dictionary) -> Dictionary:
	var q: float = p.ad - p.at; var hk: float = m.h; var pull := sin(clampf(q / (hk * .6), 0, 1) * PI / 2) if q < hk * .6 else 0.0; var ext := 0.0
	if q >= hk * .6 and q < hk: var u := (q - hk * .6) / (hk * .4); ext = u * u * (3 - 2 * u); pull = 1 - ext
	elif q >= hk: ext = 1 - smoothstep(hk + .09, p.ad, q)
	var on := maxf(pull, ext); var G := [Vector3(-.10, -.02, .26), Vector3(.12, -.04, .30)] # 가드 자리
	var A := {}; var hr: Vector3 = G[0]; var hl: Vector3 = G[1]
	match m.ps:
		"hook": # 왼손을 옆으로 크게 돌려 턱을 친다
			hl = G[1].lerp(Vector3(.46, .02, .10), pull).lerp(Vector3(-.10, .10, .50), ext); A = _h(p, hr, hl); A.pl = Vector3(1, .25, -.2); A.twist = .55 * pull - .85 * ext; A.lean = .10 + .06 * ext; A.roll = -.08 * ext; A.hip = .25 * pull - .45 * ext; A.drop = .05 + .03 * pull
		"body": # 낮게 파고들어 배를 친다
			hr = G[0].lerp(Vector3(-.24, -.42, -.04), pull).lerp(Vector3(.02, -.34, .54), ext); A = _h(p, hr, hl); A.pr = Vector3(-.6, -.9, -.4); A.twist = -.35 * pull + .70 * ext; A.lean = .22 * on + .08; A.drop = .05 + .15 * on; A.hip = -.2 * pull + .35 * ext; A.roll = .08 * on
		"upper": # 무릎을 굽혔다가 올려 친다
			hr = G[0].lerp(Vector3(-.20, -.50, .06), pull).lerp(Vector3(.03, .26, .40), ext); A = _h(p, hr, hl); A.pr = Vector3(-.4, -1, .1); A.twist = -.5 * pull + .75 * ext; A.lean = .20 * pull - .10 * ext; A.drop = .05 + .20 * pull - .04 * ext; A.hip = -.3 * pull + .5 * ext
		"push": # 두 손으로 민다
			hr = G[0].lerp(Vector3(-.13, -.14, .12), pull).lerp(Vector3(-.13, -.08, .60), ext); hl = Vector3(-hr.x, hr.y, hr.z); A = _h(p, hr, hl); A.lean = -.06 * pull + .34 * ext; A.drop = .05 + .08 * on; A.fist = -.1
		"heave": # 두 손으로 머리 위에서 내리친다
			hr = G[0].lerp(Vector3(-.08, .46, .02), pull).lerp(Vector3(-.05, -.24, .52), ext); hl = hr + Vector3(.14, -.02, .02); A = _h(p, hr, hl); A.lean = -.20 * pull + .42 * ext; A.drop = .04 + .14 * ext; A.pr = Vector3(-1, .1, .2); A.pl = Vector3(1, .1, .2)
		"slash": # 한 손으로 비스듬히 후려친다
			hr = G[0].lerp(Vector3(-.42, .24, -.06), pull).lerp(Vector3(.16, -.12, .50), ext); A = _h(p, hr, hl); A.pr = Vector3(-1, -.1, -.4); A.twist = -.60 * pull + .75 * ext; A.lean = .05 + .16 * ext; A.hip = -.3 * pull + .4 * ext; A.drop = .05
		"throw": # 어깨 뒤로 젖혔다가 던진다
			hr = G[0].lerp(Vector3(-.34, .20, -.20), pull).lerp(Vector3(-.04, -.02, .58), ext); hl = G[1].lerp(Vector3(.16, .02, .50), pull).lerp(Vector3(.26, -.40, .02), ext); A = _h(p, hr, hl); A.pr = Vector3(-1, .1, -.3); A.twist = -.70 * pull + .60 * ext; A.lean = -.14 * pull + .26 * ext; A.hip = -.35 * pull + .3 * ext; A.fist = 1.0 if q < hk else .1
		"wild": # 온몸을 실은 큰 주먹
			hr = G[0].lerp(Vector3(-.50, .10, -.24), pull).lerp(Vector3(.14, .04, .54), ext); A = _h(p, hr, hl.lerp(Vector3(.30, -.18, .20), on)); A.pr = Vector3(-1, .3, -.3); A.twist = -.95 * pull + 1.0 * ext; A.lean = -.05 * pull + .26 * ext; A.hip = -.4 * pull + .5 * ext; A.drop = .05 + .06 * on
	A.feet = FEET; A.toe = .35; A.look = Vector2(-A.get("twist", 0.0) * .8, 0); return A

static func _reel(p) -> Dictionary:
	var r: Dictionary = p.reel; var d: float = r.d; var t: float = d - p.stag; var e := _env(t, d); var s: float = r.s; var A := {}; var tm: float = Time.get_ticks_msec() * .001 + p.phase0
	match r.k:
		"head": # 고개가 젖혀지고 한 손이 얼굴로 간다
			A = _h(p, Vector3(-.05, .10, .19), Vector3(.30, -.30, .16)); A.lean = -.20 * e; A.twist = s * .25 * e; A.look = Vector2(s * .45, .55) * e; A.drop = .05 * e; A.hz = -.04 * e; A.fist = .25
		"side": # 고개와 어깨가 옆으로 돌아간다
			A = _h(p, Vector3(-.36, -.22, .10), Vector3(.05, .06, .20)); A.lean = .12 * e; A.twist = s * .75 * e; A.roll = s * .20 * e; A.look = Vector2(s * .95, -.15) * e; A.drop = .09 * e; A.hx = s * .06 * e; A.fist = .25
		"gut": # 배를 감싸고 허리가 접힌다
			A = _h(p, Vector3(.05, -.52, .12), Vector3(-.03, -.48, .14)); A.lean = .74 * e; A.drop = .13 * e; A.look = Vector2(0, -.55 * e); A.hz = -.10 * e; A.pr = Vector3(-1, -.3, -.2); A.pl = Vector3(1, -.3, -.2); A.fist = .6
		"push": # 팔을 휘저으며 뒷걸음친다
			var c := sin(t * 15); A = _h(p, Vector3(-.40, -.02 + .14 * c, .22), Vector3(.42, .02 - .14 * c, .20)); A.lean = -.30 * e; A.look = Vector2(0, .1); A.drop = .06 * e; A.fist = -.1; A.pr = Vector3(-.4, -1, -.2); A.pl = Vector3(.4, -1, -.2)
		"wall": # 등이 벽에 붙었다가 주저앉으려다 버틴다
			var u := smoothstep(.15, .6, t) * (1 - smoothstep(d * .65, d, t)); A = _h(p, Vector3(-.36, -.34, -.06), Vector3(.36, -.34, -.06)); A.lean = lerpf(-.16, .22, u) * e; A.drop = .24 * u; A.look = Vector2(.3 * sin(t * 5), lerpf(.35, -.45, u)) * e; A.fist = -.05; A.feet = [Vector3(-.16, 0, .30 * u), Vector3(.16, 0, .22 * u)]
		"daze": # 정신을 못 차리고 흔들린다
			A = _h(p, Vector3(-.22, -.50, .10), Vector3(.22, -.50, .06)); var k := smoothstep(0.0, .2, t); A.lean = (.16 + .10 * sin(tm * 3.1)) * k; A.roll = .15 * sin(tm * 2.3) * k; A.hx = .07 * sin(tm * 2.3) * k; A.drop = .10 * k; A.look = Vector2(.35 * sin(tm * 1.9), -.40) * k; A.fist = .1
		"off": # 헛치고 앞으로 쏠린다
			var c := sin(t * 11); A = _h(p, Vector3(-.10, -.18, .52), Vector3(.40, -.05 + .1 * c, .05)); A.lean = .55 * e; A.twist = .55 * s * e; A.drop = .13 * e; A.look = Vector2(-.2, -.2) * e; A.fist = .5; A.feet = [Vector3(-.13, 0, .34 * e), Vector3(.13, 0, -.22)]
		"chest": # 총에 맞아 어깨가 젖혀지고 가슴을 움켜쥔다
			var u := smoothstep(.10, .34, t); A = _h(p, Vector3(-.34, -.36, .02).lerp(Vector3(-.26, -.44, .12), u), Vector3(.24, -.20, .18).lerp(Vector3(-.03, -.16, .15), u)); A.lean = lerpf(-.26, .26, u) * e; A.twist = s * lerpf(.60, .22, u) * e; A.look = Vector2(-s * .2, lerpf(.35, -.35, u)) * e; A.drop = .09 * e; A.hz = -.07 * e; A.fist = .4
		"armr": # 오른팔을 맞아 어깨가 돌아가고 왼손으로 감싼다
			A = _h(p, Vector3(-.21, -.42, .10), Vector3(-.17, -.24, .20)); A.lean = .20 * e; A.twist = -.55 * e; A.roll = -.12 * e; A.look = Vector2(-.45, -.35) * e; A.drop = .07 * e; A.fist = .5
		"arml": A = _h(p, Vector3(.17, -.24, .20), Vector3(.21, -.42, .10)); A.lean = .20 * e; A.twist = .55 * e; A.roll = .12 * e; A.look = Vector2(.45, -.35) * e; A.drop = .07 * e; A.fist = .5
		"knee": # 다리가 꺾여 한쪽 무릎을 꿇었다가 일어선다
			A = _h(p, Vector3(-.16, -.56, .22), Vector3(.10, -.60, .24)); A.lean = .52 * e; A.drop = .40 * e; A.look = Vector2(s * .1, -.35) * e; A.roll = s * .10 * e; A.fist = .3; A.feet = [Vector3(-.12, 0, .30 * e), Vector3(.13, 0, -.34 * e)]
		"arm": A = _h(p, Vector3(-.12, .04, .28), Vector3(.12, .04, .28)); A.lean = -.08 * e; A.drop = .04; A.fist = 1.0
	A.w = clampf(minf(t / .08, p.stag / .14), 0, 1); return A

static func _dodge(p) -> Dictionary:
	var t: float = 1 - p.dodge / .38; var e := sin(clampf(t, 0, 1) * PI); var s: float = p.dodge_s; var A := _h(p, Vector3(-.10, .02, .24), Vector3(.12, .0, .26)); A.w = smoothstep(0.0, .25, e)
	A.drop = .24 * e; A.lean = (.30 if s != 0 else -.24) * e; A.roll = -s * .34 * e; A.hx = s * .10 * e; A.twist = s * .30 * e; A.look = Vector2(-s * .25 * e, .1 * e); return A

## 맞아서 휘청인다. side는 어느 쪽에서 맞았나
func reel(v, k: String, s := 1.0, d := 0.0) -> void:
	v.reel = {k = k, d = d if d > 0 else REEL[k] * (.55 if v.boss or v.temper == "brute" and k in ["head", "side", "arm"] else 1.0), s = signf(s) if s != 0 else 1.0}; v.stag = v.reel.d; v.at = 0

# ---------- 피하기 ----------
func threat(r := 3.4): ## 지금 나를 치려는 가장 급한 상대
	var best = null; var bt := 9.0
	for p in game.people.list:
		if p.kind != "foe" or p.ko or p.at <= 0 or p.struck or Vector2(p.x - game.px, p.z - game.pz).length() > r: continue
		var t: float = Fight.MOVES[p.atk].h - (p.ad - p.at); if t < bt: bt = t; best = p
	for f in fly: if f.by != game.me and Vector2(f.p.x - game.px, f.p.z - game.pz).length() < 4.0 and best == null: best = f.by
	return best
func can_slip() -> bool:
	var me = game.me
	if game.state != "play" or game.car or game.saddle.on or me.air or me.down > 0 or not me.mo.is_empty() or me.stag > .12 or me.speed > 6.8 or not game.cover.on.is_empty(): return false
	for p in game.people.list: if p.kind == "foe" and not p.ko and not p.wait and p.down <= 0 and p.inside == me.inside and Vector2(p.x - game.px, p.z - game.pz).length() < (7.5 if p.cool > 0 and p.temper == "cheap" else 4.2): return true
	return fly.any(func(f): return f.by != me)
func do_slip() -> bool:
	if not can_slip(): return false
	if slip > 0 or _rest > 0: return true
	var me = game.me; var s: Vector2 = game.hud.stick; var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var foe_ = threat(); var d := (f * -s.y + Vector2(-f.y, f.x) * s.x).normalized() if s.length() > .25 else Vector2.ZERO
	if d == Vector2.ZERO: d = -Vector2(sin(me.yaw), cos(me.yaw)) if foe_ == null else Vector2(me.x - foe_.x, me.z - foe_.z).normalized()
	slip = .38; _rest = .52; slip_d = d; me.at = 0; me.stag = 0; me.dodge = .38; Sfx.play("cloth", .9, 1.2); Sfx.play("swing", .35, 1.5); slip_ok = false; game.fight.queued = 0
	if foe_: me.yaw = atan2(foe_.x - me.x, foe_.z - me.z)
	var side := d.x * cos(me.yaw) - d.y * sin(me.yaw); me.dodge_s = signf(side) if absf(side) > .35 else 0.0
	if foe_: # 치기 직전에 몸을 빼면 상대가 헛치고 쏠린다
		var t: float = Fight.MOVES[foe_.atk].h - (foe_.ad - foe_.at) if foe_.at > 0 else 9.0
		if t < .40: slip_ok = true; open = 1.5; game.fight.slow = .30; game.fight.lock = foe_; foe_.struck = true; foe_.warn = 0; Sfx.play("parry", .5, 1.35); Sfx.buzz(30, .8); game.fight.combo = 0; get_tree().create_timer(.16, false).timeout.connect(_whiff.bind(foe_))
	return true
func _whiff(p) -> void:
	if is_instance_valid(p) and not p.ko and not p.gone and p.down <= 0: reel(p, "off", 1.0, 1.25 if not p.boss else .8); var f := Vector2(sin(p.yaw), cos(p.yaw)); p.kx = f.x * 3.2; p.kz = f.y * 3.2; p.cool = maxf(p.cool, 1.0)
## 피하는 동안에는 맞지 않는다
func safe() -> bool: return slip > .06

# ---------- 밀치기, 벽과 차 ----------
func pick(r := 1.9): ## 밀칠 상대
	var me = game.me; var best = null; var bd := r
	if game.state != "play" or game.car or game.saddle.on or me.down > 0 or not me.mo.is_empty(): return null
	for p in game.people.list:
		if p.kind != "foe" or p.ko or p.hidden or p.wait or p.down > .5 or p.inside != me.inside or absf(p.y - me.y) > 1.2: continue
		var l := Vector2(p.x - me.x, p.z - me.z).length(); if l < bd: bd = l; best = p
	return best
func shove() -> void:
	var F: Fight = game.fight; var me = game.me
	if me.at > .12 or me.stag > 0 or me.down > 0 or slip > .1: return
	if ITEMS.has(F.weapon): _throw_mine(); return
	var v = pick(); if v == null: return
	F.lock = v; me.yaw = atan2(v.x - me.x, v.z - me.z); F.start_move(me, "shove"); me.stance = 4; Sfx.play("cloth", .8)
## 미는 방향: 스틱을 기울이면 그쪽으로 (벽이나 차로)
func aim_at(v) -> Vector2:
	var me = game.me; var d := Vector2(v.x - me.x, v.z - me.z).normalized(); var s: Vector2 = game.hud.stick; if s.length() < .4: return d
	var f := Vector2(sin(game.cam_yaw), cos(game.cam_yaw)); var w := (f * -s.y + Vector2(-f.y, f.x) * s.x).normalized(); return (d + w * 1.1).normalized() if d.dot(w) > -.2 else d
## v를 d 쪽으로 날린다. 2m 안에 벽, 차, 다른 상대가 있으면 거기 부딪힌다. 부딪혔으면 true
func fling(v, d: Vector2, src, hard: float) -> bool:
	var R := 1.2 + hard * .55
	for q in range(1, ceili(R / .25) + 1):
		var at := Vector2(v.x, v.z) + d * q * .25
		for p in game.people.list:
			if p == v or p == src or p.hidden or p.down > .5 or p.ko or p.inside != v.inside or p.safe or p.ally or p == game.me or absf(p.y - v.y) > 1: continue
			if Vector2(p.x, p.z).distance_to(at) < .5 and p.kind in ["foe", "cop"]: # 뒤에 있던 사람까지 같이 넘어진다
				game.people.knock(v, d.x * 6, d.y * 6, .7); v.down = 1.9; game.people.knock(p, d.x * 5, d.y * 5, .7); p.down = 1.7; _hurt(p, 7, src); _hurt(v, 7, src, d * 5); _thud(v, .8); if src == game.me: game.hud.toast("둘을 한꺼번에!")
				return true
		if not v.inside:
			for c in game.cars.list:
				var w := Vector2(c.x - at.x, c.z - at.y); if absf(c.y - v.y) > 1.2 or w.length() > c.spec.L: continue
				var sx := absf(w.x * cos(c.yaw) - w.y * sin(c.yaw)); var sz_ := absf(w.x * sin(c.yaw) + w.y * cos(c.yaw))
				if sx < c.spec.W / 2 + .28 and sz_ < c.spec.L / 2 + .28: _slam(v, d, src, at - d * .25, hard); game.cars.hurt(c, 9); Sfx.at("crunch", Vector3(c.x, c.y + .8, c.z), .55, 1.25); return true
		var H := City.hits(at.x, at.y, .28, v.y + .55); if H.is_empty(): continue
		if H[0].size() > 3 and H[0][3] is City.Col and H[0][3].h - v.y < 1.15: game.people.knock(v, d.x * 7, d.y * 7, .9); v.down = 2.2; _hurt(v, 9, src, d * 6); _thud(v, .7); return true # 낮은 것(의자, 난간)은 넘어간다
		_slam(v, d, src, at - d * .25, hard); return true
	return false
func _slam(v, d: Vector2, src, at: Vector2, hard: float) -> void:
	v.x = at.x; v.z = at.y; v.yaw = atan2(-d.x, -d.y); v.kx = 0; v.kz = 0; _thud(v, 1.0); game.people.jar(v, d, 7)
	for q in 6: game.puff(Vector3(v.x + d.x * .3, v.y + randf_range(.6, 1.6), v.z + d.y * .3), Vector3(randf() - .5, randf() * .4, randf() - .5) * 1.6, .16, .5, .45, Color(.75, .72, .68, .35))
	reel(v, "wall"); _hurt(v, 11 + hard * 3, src, d * 3)
func _thud(v, k: float) -> void:
	var a := Vector3(v.x, v.y + 1, v.z); Sfx.at("bump", a, k, randf_range(.62, .74), 8); Sfx.at("hit", a, k * .8, .75, 7); punch(.5 * k); Sfx.buzz(45, k); game.shake = minf(.6, game.shake + .22 * k)
func _hurt(v, dmg: float, src, push := Vector2.ZERO) -> void:
	v.hp -= dmg; v.hurt_t = 4; Sfx.voice("ugh", v.fem, Vector3(v.x, v.y + 1.5, v.z), .9)
	if src == game.me: game.fight.hits_row += 1; game.fight.hits_t = 2.5
	if v.hp <= 0 and not v.ko: game.fight.knock_out(v, push, src)

# ---------- 맞음 ----------
## fight.gd의 damage()가 부른다. 맞은 자리에 맞는 휘청임과 밀림. true면 넘어뜨리기까지 여기서 끝냈다
func hit(v, d: Vector2, dmg: float, src, heavy: bool, gun: bool) -> bool:
	var m: Dictionary = Fight.MOVES.get(src.atk, {}) if src.at > 0 and not gun else {}; var z: String = m.get("z", "head"); var s: float = game.fight._side(src); var mine: bool = src == game.me
	if z == "push": return fling(v, aim_at(v) if mine else d, src, 2.2) or _stumble(v, aim_at(v) if mine else d)
	if not gun:
		var a := Vector3(v.x, v.y + 1.3, v.z); if dmg > 18: Sfx.at("bump", a, clampf(dmg * .02, .3, .8), randf_range(.7, .85), 7)
		if mine: punch(clampf(dmg * .014, .12, .5), s)
	if heavy and not v.boss and v != game.me:
		if fling(v, d, src, clampf(dmg * .05, .8, 2.2)): return true
		if m.get("up", false): v.kx = d.x; v.kz = d.y; game.people.knock(v, d.x * 5, d.y * 5, .8); v.vy = 3.4; v.down = 2.1; return true
		return false
	if gun: game.guns.struck(v, game.fight.zone if game.fight.zone else "chest", d, dmg, src); return v.down > 0
	var weak: bool = v.kind == "foe" and not v.boss and v.hp > 0 and v.hp <= v.maxhp * .2 and not v.dazed
	if weak: v.dazed = true; reel(v, "daze"); v.cool = maxf(v.cool, 1.6)
	else: reel(v, z, s)
	var k: float = {gut = 1.6, side = 2.4, head = 3.0}.get(z, 2.4); v.kx = d.x * k; v.kz = d.y * k; return false
func _stumble(v, d: Vector2) -> bool: v.yaw = atan2(-d.x, -d.y); reel(v, "push"); v.kx = d.x * 7.5; v.kz = d.y * 7.5; v.cool = maxf(v.cool, .9); Sfx.at("cloth", Vector3(v.x, v.y + 1, v.z), .9); v.guard = false; return true

## 상대가 내 공격을 막는다. 권투 자세로 싸우는 사람만
func blocks(v, src, heavy: bool, d: Vector2) -> bool:
	if not v.guard or v.kind != "foe" or Vector2(sin(v.yaw), cos(v.yaw)).dot(-d) < .1: return false
	if heavy or Fight.MOVES.get(src.atk, {}).get("z", "") == "push": v.guard = false; return false # 센 공격과 밀치기는 막지 못한다
	reel(v, "arm"); v.kx = d.x * 1.2; v.kz = d.y * 1.2; v.hp -= 1; v.cool = minf(v.cool, .15); Sfx.at("hit", Vector3(v.x, v.y + 1.2, v.z), .45, 1.35, 6); return true

# ---------- 상대의 성격 ----------
func temper(p) -> void:
	if p.temper != "": return
	var u := fmod(p.seed * 53.9, 1.0); var n := React.nerve(p, game)
	p.temper = "brute" if p.boss or u < .16 and not p.long and p.weapon == "fist" else "boxer" if u < .38 and p.weapon == "fist" else "cheap" if u < .62 and n < .75 else "brawler"
	if p.temper == "brute" and not p.boss and not p.inside: p.size = maxf(p.size, 1.09); p.hp *= 1.3; p.maxhp *= 1.3
	p.throws = 1 if p.temper == "cheap" else 0; p.quit = false
## 매 순간. true면 이번 순간의 움직임을 여기서 정했다
func mind(p, l: float, d: Vector2, clear: bool, dt: float) -> bool:
	var me = game.me; p.guard_t -= dt; if p.guard_t <= 0: p.guard = false
	if game.active < 0 and not p.boss and not p.guardian and not p.quit and p.hp < p.maxhp * .38: # 겁먹고 그만둔다
		p.quit = true; var pals: int = game.people.list.filter(func(q): return q != p and q.kind == "foe" and not q.ko and Vector2(q.x - p.x, q.z - p.z).length() < 14).size(); var c: float = {cheap = .55, brawler = .22, boxer = .15, brute = .05}.get(p.temper, .2) + (.25 if pals == 0 else 0.0)
		if randf() < c: give_up(p); return true
	if p.temper == "boxer" and l < 2.3 and me.at > 0 and not me.struck and p.at <= 0 and not p.guard and p.guard_t < -.6 and randf() < .42 * p.skill: p.guard = true; p.guard_t = .55
	if p.guard: p.speed = 0; return true
	if p.temper == "cheap" and p.throws > 0 and clear and l > 4.0 and l < 11 and p.cool <= .4 and not game.car and p.weapon in ["fist", "bat"] and randf() < dt * 2.6: # 병을 던진다
		p.throws -= 1; p.held = p.weapon; p.weapon = "bottle"; game.fight.start_move(p, "foe_throw"); p.warn = Fight.MOVES.foe_throw.h; p.cool = 1.6; p.yaw = atan2(d.x, d.y); return true
	return false
func give_up(p) -> void: # 쓰러진 것으로 치고 달아난다
	var F: Fight = game.fight; p.ko = true; p.kind = "ped"; p.stance = 0; p.token = false; p.guard = false; p.grudge = 0; p.flee = 12; p.fx = game.px; p.fz = game.pz; p.warn = 0; p.weapon = "fist"; p.reel = {}; p.stag = 0; p.duty = {}; p.goal = {}; p.e = null; if p == F.lock: F.lock = null
	F.kos += 1; game.law.say(p, QUIT.pick_random()); Mien.show(p, "fear", 4.0); var m := randi_range(5, 25); game.cash += m; game.hud.toast("한 명이 겁먹고 달아났어요  +$%d" % m)
## 뒤로 돌아 둘러싼다: 다른 상대와 되도록 다른 쪽에 선다
func flank(p, d: Vector2, tg) -> Vector2:
	var a := atan2(p.x - tg.x, p.z - tg.z); var push := 0.0
	for q in game.people.list:
		if q == p or q.kind != "foe" or q.ko or q.wait or q.down > 0: continue
		var w := Vector2(q.x - tg.x, q.z - tg.z); if w.length() > 7: continue
		var da := angle_difference(atan2(w.x, w.y), a); if absf(da) < 1.5: push += (1.5 - absf(da)) * (signf(da) if absf(da) > .02 else signf(p.phase0 - q.phase0))
	return Vector2(cos(a), -sin(a)) * clampf(push, -1, 1) if absf(push) > .12 else Vector2(-d.y, d.x) * (1.0 if p.phase0 > 3 else -1.0) * .4
func attack_of(p) -> String:
	if p.weapon in ["bat", "plank", "club"]: return "foe_bat"
	match p.temper:
		"brute": return "foe_wild" if randf() < .55 else "foe_jab"
		"boxer": return ["foe_jab", "foe_jab", "foe_hook"].pick_random()
		"cheap": return "foe_kick" if randf() < .4 else "foe_jab"
	return "foe_kick" if randf() < (.45 if p.boss else .22) else ["foe_jab", "foe_hook"].pick_random()

# ---------- 주변 물건 ----------
func holds() -> bool: return ITEMS.has(game.fight.weapon)
func near(): # 주울 수 있는 물건
	var me = game.me; if game.car or game.saddle.on or me.down > 0 or not me.mo.is_empty() or me.air or holds() or game.state != "play" or game.rooms.robbing: return null
	var best = null; var bd := 1.35
	for e in loose: var l := Vector2(e.at.x - me.x, e.at.z - me.z).length(); if l < bd and absf(e.at.y - me.y) < 1: bd = l; best = e
	if best and (game.rooms.cur != null and game.rooms.label() != "" or game.rooms.cur == null and (not game.rooms.near_door().is_empty() or not game.shops.near().is_empty())): return null # 문과 계산대가 먼저다
	return best
func label() -> String: var e = near(); return "" if e == null else ITEMS[e.k].n + " 집기"
# ---------- 눈싸움 (1.5.9) ----------
var _still := 0.0; var _back := [] ## 가만히 선 시간, 눈을 되던질 사람 [사람, 남은 시간, 던지는 중]
const SNOWY_ := ["하하! 나도 간다!", "어디 한번 해 보자고!", "받아라!"]; const SNOWN := ["차가워! 뭐 하는 거예요?", "지금 장난해요?", "옷 다 젖었잖아요!"]
func snow_label() -> String: ## 다른 할 일이 없을 때만 나온다
	var me = game.me; return "눈 뭉치기" if _still > .5 and not game.car and not game.saddle.on and not holds() and me.down <= 0 and me.mo.is_empty() and not me.air and me.y < World.land(me.x, me.z) + .5 and World.land(me.x, me.z) > World.SEA + .8 and game.weather.deep(me.x, me.z) and game.state == "play" and game.stars == 0 else ""
func snow_use() -> void:
	var F: Fight = game.fight; old_w = F.weapon; F.weapon = "snowball"; F.reload = 0; F.combo = 0; left = 1; game.me.duck = .8; Sfx.play("snow", .8, .8); game.hud.toast("눈뭉치  ·  던지기를 누르세요")
func _snowed(p, by) -> void: ## 눈뭉치에 맞았다: 웃으며 되던지는 사람과 화내는 사람
	if p == game.me: game.shake = maxf(game.shake, .15); Sfx.buzz(25, .4); return
	if p.kind == "foe": reel(p, "head", 1.0, .25); return
	p.kx += (p.x - by.x) * .05; p.kz += (p.z - by.z) * .05
	if by != game.me or p.kind in ["player", "clerk"]: return
	if p.kind == "ped" and not p.old and p.flee <= 0 and hash(p.get_instance_id()) % 10 < 7 and not _back.any(func(e): return e[0] == p): game.law.say(p, SNOWY_.pick_random()); _back.append([p, randf_range(1.1, 1.9), false]); Sfx.voice("laugh", p.fem, Vector3(p.x, p.y + 1.5, p.z), .7)
	else: game.law.say(p, SNOWN.pick_random())
func _play(dt: float) -> void:
	_still = _still + dt if game.me.speed < .15 else 0.0
	for i in range(_back.size() - 1, -1, -1):
		var e: Array = _back[i]; var p = e[0]; if not is_instance_valid(p) or p.gone or p.ko or p.flee > 0 or game.me.inside: _back.remove_at(i); continue
		e[1] -= dt; p.stop = .3; p.speed = 0; var d := Vector2(game.me.x - p.x, game.me.z - p.z); p.yaw = lerp_angle(p.yaw, atan2(d.x, d.y), minf(1, 8 * dt))
		if not e[2] and e[1] <= 0: e[2] = true; p.weapon = "snowball"; game.fight.start_move(p, "throw")
		elif e[2] and p.at <= 0: p.weapon = "fist"; _back.remove_at(i)
func use() -> void:
	var e = near(); if e == null: return
	var F: Fight = game.fight; loose.erase(e); if e.key: _seen[e.key] = true
	old_w = F.weapon; F.weapon = e.k; F.reload = 0; F.combo = 0; left = e.get("left", ITEMS[e.k].use); Sfx.play("cloth", .7); Sfx.play("tap", .5, .8); game.hud.toast("%s  ·  치거나 던지세요" % ITEMS[e.k].n)
## 든 것을 놓는다
func drop(broken := false) -> void:
	var F: Fight = game.fight; if not holds(): return
	var me = game.me; if not broken: put(F.weapon, Vector3(me.x + sin(me.yaw) * .5, me.y, me.z + cos(me.yaw) * .5), left)
	F.weapon = old_w if F.owned.has(old_w) else "fist"; left = 0; F.combo = 0
func put(k: String, at: Vector3, n := 0, key = null) -> void:
	loose.append({k = k, at = at, yaw = randf() * TAU, key = key, left = n if n > 0 else ITEMS[k].use, t = 0.0}); if loose.size() > 60: loose.pop_front()
## 물건으로 쳤다: 한 번 닳고, 다 쓰면 부서진다
func wear() -> void:
	left -= 1; var k: String = game.fight.weapon; if left > 0: return
	var me = game.me; shatter(k, Vector3(me.x + sin(me.yaw) * .9, me.y + 1.25, me.z + cos(me.yaw) * .9)); drop(true)
func shatter(k: String, at: Vector3) -> void:
	var I: Dictionary = ITEMS[k]; var c := Color(I.frag); Sfx.at(I.snd, at, .9, randf_range(.95, 1.15), 8)
	for q in 12: game.puff(at, Vector3(randf() - .5, randf() * .8, randf() - .5) * 4.5, randf_range(.03, .08), 0, .45, Color(c, .95))
func _throw_mine() -> void:
	var F: Fight = game.fight; var me = game.me; F.pick_lock(14.0); me.yaw = atan2(F.lock.x - me.x, F.lock.z - me.z) if F.lock else game.cam_yaw; F.start_move(me, "throw"); me.stance = 3
## 던지는 순간 (fight.gd의 progress가 부른다)
func release(p) -> void:
	var k: String = p.weapon if ITEMS.has(p.weapon) else "bottle"; var mine: bool = p == game.me; var o := Vector3(p.x, p.y + 1.6, p.z) + Vector3(sin(p.yaw), 0, cos(p.yaw)) * .5; var t = game.fight.lock if mine else game.me; var v := Vector3(sin(p.yaw), .12, cos(p.yaw)) * 15.0
	if t: var to := Vector3(t.x, t.y + 1.3, t.z); var fl := Vector2(to.x - o.x, to.z - o.z).length(); var tt := maxf(fl / 15.0, .06); if not mine: to += Vector3(sin(t.yaw), 0, cos(t.yaw)) * minf(t.speed, 3.0) * tt * .6
	if t: var to := Vector3(t.x, t.y + 1.25, t.z); var tt := maxf(Vector2(to.x - o.x, to.z - o.z).length() / 15.0, .06); v = (to - o) / tt + Vector3(0, 4.9 * tt, 0)
	fly.append({k = k, p = o, v = v, s = 0.0, yaw = p.yaw, by = p, to = t if mine else null, dmg = ITEMS[k].thr * (1.0 if mine else .5), t = 0.0}); Sfx.at("swing", o, .9, .9, 8)
	if mine: drop(true)
	else: p.weapon = p.held if p.held != "" else "fist"
func _flying(dt: float) -> void:
	for i in range(fly.size() - 1, -1, -1):
		var f: Dictionary = fly[i]; f.v.y -= 9.8 * dt
		if f.to != null and not f.to.gone: # 움직이는 상대 쪽으로 조금 휜다
			var h := Vector2(f.v.x, f.v.z); var w := Vector2(f.to.x - f.p.x, f.to.z - f.p.z); if w.dot(h) > 0: h = h.normalized().slerp(w.normalized(), minf(1, 9 * dt)) * h.length(); f.v.x = h.x; f.v.z = h.y
		var n: Vector3 = f.p + f.v * dt; f.s += dt * 14; f.t += dt; var gone := false
		for p in game.people.list:
			if p == f.by or p.hidden or p.ko or p.down > .8 or p.safe or p.ally and f.by == game.me or f.by != game.me and p.kind == "foe": continue
			if Vector2(p.x - n.x, p.z - n.z).length() < .46 and n.y > p.y + .1 and n.y < p.y + 1.95 * p.size:
				if p == game.me and safe(): continue
				gone = true; shatter(f.k, n)
				if f.k == "snowball": _snowed(p, f.by); break
				if p == game.me and holds() and game.fight.weapon == "lid" and game.fight.guard: Sfx.play("parry", .8); wear(); break
				f.by.at = 0; var dm: float = f.dmg; game.fight.damage(p, dm, f.by, dm > 25); if p != game.me and not p.ko and p.down <= 0: reel(p, "side" if f.k != "chair" else "gut", 1.0, .9)
				break
		if not gone and (n.y < City.ground(n.x, n.z, f.p.y) + .04 or City.solid_at(n.x, n.z, n.y) or f.t > 3):
			gone = true
			if f.k in ["bottle", "snowball"] or randf() < .3: shatter(f.k, f.p)
			else: Sfx.at(ITEMS[f.k].snd, f.p, .5); put(f.k, Vector3(f.p.x, City.ground(f.p.x, f.p.z, f.p.y) if not game.me.inside else Rooms.FLOOR, f.p.z), 1)
		f.p = n; if gone: fly.remove_at(i)

## 쓰레기통 옆과 가게 안에 집을 만한 것을 놓는다. 자리마다 늘 같은 것이 있다
func _place() -> void:
	var me = game.me; var c := Vector2(game.px, game.pz)
	loose = loose.filter(func(e): return Vector2(e.at.x, e.at.z).distance_to(c) < 70); var have := {}; for e in loose: if e.key: have[e.key] = true
	if me.inside:
		var p = game.rooms.cur; if p == null or p.has("dwell") or not p.has("at"): return
		var key := "r%s" % str(p.at); if have.has(key + "0") or _seen.has(key): return
		_seen[key] = true; var n := 0; var S: Array = p.get("seats", [])
		for q in S.size():
			if n >= 4: break
			var s = S[(q * 3 + 1) % S.size()]; var v: Vector2 = s[0] if s is Array and s[0] is Vector2 else s.at if s is Dictionary and s.has("at") else Vector2.INF
			if v == Vector2.INF: continue
			for a in 6: var w: Vector2 = v + Vector2.from_angle(a * 1.05 + q) * .85; if City.hits(w.x, w.y, .22, Rooms.FLOOR + .3).is_empty() and City.hits(w.x, w.y, .22, Rooms.FLOOR + 1.0).is_empty(): put(["bottle", "chair", "bottle", "plank"][n], Vector3(w.x, Rooms.FLOOR, w.y), 0, key + str(n)); n += 1; break
		return
	for e in City.fronts: # 가게 앞 벽 아래
		var m: Vector2 = (e[0] + e[1]) / 2; if m.distance_squared_to(c) > 1600: continue
		var h := absi(hash(Vector2i(roundi(m.x * 10), roundi(m.y * 10)))); if h % 100 > 34: continue
		var key := "f%d,%d" % [roundi(m.x * 10), roundi(m.y * 10)]; if have.has(key) or _seen.has(key): continue
		var N: Vector2 = e[2]
		for z in 5:
			var w: Vector2 = (e[0] as Vector2).lerp(e[1], .15 + .17 * ((h / 100 + z) % 5)) + N * .5; if not City.hits(w.x, w.y, .25, World.land(w.x, w.y) + .3).is_empty() or World.sdf(w.x, w.y) < .6: continue
			put(["bottle", "bottle", "plank", "chair", "lid"][(h / 700) % 5], Vector3(w.x, City.ground(w.x, w.y), w.y), 0, key); break
	for b in City.bins:
		if b.distance_squared_to(c) > 1600: continue
		var h := hash(Vector2i(roundi(b.x * 10), roundi(b.y * 10))); var u := absi(h) % 100; if u > 78: continue
		for q in 1 + int(u < 22):
			var key := "%d,%d,%d" % [roundi(b.x * 10), roundi(b.y * 10), q]; if have.has(key) or _seen.has(key): continue
			var k: String = "bottle" if q == 1 else "bottle" if u < 34 else "lid" if u < 54 else "plank" if u < 70 else "chair"; var a := (absi(h) / 100) % 63 * .1 + q * 2.2
			for z in 6:
				var w: Vector2 = b + Vector2.from_angle(a + z * 1.05) * (.62 if k != "chair" else .95); if not City.hits(w.x, w.y, .25, World.land(w.x, w.y) + .3).is_empty() or World.sdf(w.x, w.y) < .3: continue
				put(k, Vector3(w.x, City.ground(w.x, w.y), w.y), 0, key); loose[-1].yaw = a * 3; break

# ---------- 매 순간 ----------
func tick(dt: float) -> void:
	_play(dt)
	var F: Fight = game.fight; var me = game.me; slip = maxf(0, slip - dt); _rest -= dt; open -= dt; me.dodge = maxf(0, me.dodge - dt)
	if _seen.size() > 900: _seen.clear()
	_scan -= dt; if _scan <= 0: _scan = .6; _place()
	if holds() and (game.car or game.saddle.on or not me.mo.is_empty() or game.state == "down"): drop()
	if fly.size(): _flying(dt)
	_taunt -= dt
	if _taunt <= 0: # 둘러싼 사람들이 약을 올린다
		_taunt = randf_range(6, 12); var N: Array = F.near_foes(9.0).filter(func(p): return not p.wait and p.down <= 0 and p.stag <= 0 and p.say_t <= 0 and not is_gun_(p))
		if N.size() and me.down <= 0 and game.active < 0: game.law.say(N.pick_random(), (RUSH if N.size() > 2 and randf() < .5 else TAUNT).pick_random())
func is_gun_(p) -> bool: return game.fight.is_gun(p.weapon)
## 피하는 동안의 이동. true면 걷기를 대신한다
func walk(dt: float) -> bool:
	if slip <= 0: return false
	var me = game.me; var sp := 5.8 * smoothstep(0.0, .2, slip); game.people.move(me, slip_d.x, slip_d.y, sp, dt); me.speed = 0; game.mv = slip_d * sp * .3; return true

## 맞는 순간 화면이 맞은 쪽으로 튄다
func punch(k: float, s := 0.0) -> void: _kv += Vector3(-k * 1.3, s * k * .9, -s * k * 1.5 if s else randf_range(-k, k))
func view(cam: Camera3D, dt: float) -> void:
	if _kick.length_squared() + _kv.length_squared() < 1e-7: return
	var h := minf(dt, .03); _kv += (-_kick * 260 - _kv * 20) * h; _kick += _kv * h; cam.rotate_object_local(Vector3.RIGHT, _kick.x * .5); cam.rotate_object_local(Vector3.UP, _kick.y * .5); cam.rotate_object_local(Vector3.BACK, _kick.z * .5)

func draw() -> void:
	var n := {}; for k in _mm: n[k] = 0
	for e in loose:
		if n[e.k] >= 24: continue
		var B := Basis(Vector3.UP, e.yaw); var T := Transform3D(B, e.at + Vector3(0, .345, 0)) if e.k in ["bottle", "club", "plank"] else Transform3D(B * Basis(Vector3.RIGHT, -PI / 2), e.at + Vector3(0, .0, 0)) * Transform3D(Basis(), Vector3(0, .27, .0)) if e.k == "lid" else Transform3D(B, e.at + Vector3(0, .725, 0))
		_mm[e.k].set_instance_transform(n[e.k], T); _mm[e.k].set_instance_color(n[e.k], Color.WHITE); n[e.k] += 1
	for f in fly:
		if n[f.k] >= 24: continue
		var S := Basis(Vector3.UP, f.yaw) * (Basis(Vector3.RIGHT, f.s) if f.k != "lid" else Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.BACK, f.s)); _mm[f.k].set_instance_transform(n[f.k], Transform3D(S, f.p) * Transform3D(Basis(), Vector3(0, .31, -.1))); _mm[f.k].set_instance_color(n[f.k], Color.WHITE); n[f.k] += 1
	for k in _mm: _mm[k].visible_instance_count = n[k]
