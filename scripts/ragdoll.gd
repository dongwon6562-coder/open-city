class_name Ragdoll
## 쓰러지는 몸: 관절 열세 개를 뼈 길이로 묶어 두고 중력, 땅, 벽에 맡긴다. 힘이 풀리는 데는 잠깐이 걸리고, 다 멈추면 계산을 쉰다

enum {HL, HR, SL, SR, HD, EL, ER, WL, WR, KL, KR, AL, AR} ## 엉덩이, 어깨, 머리, 팔꿈치, 손목, 무릎, 발목 (왼쪽, 오른쪽)
const RAD := [.115, .115, .105, .105, .1, .05, .05, .045, .045, .065, .065, .06, .06] ## 땅에 닿을 때의 굵기
const HIGH := [.52, .52, .82, .82, 1.0, .66, .66, .5, .5, .28, .28, .04, .04] ## 서 있을 때의 높이 (어디를 맞았는지에 따라 힘을 나눈다)
const G := 13.0

var at := PackedVector3Array(); var was := PackedVector3Array()
var links := [] ## [a, b, 길이, 뻣뻣함] 뼈
var tone := [] ## 힘이 남아 있을 때만 버티는 끈
var age := 0.0; var rest := 0.0; var limp := false; var size := 1.0; var hit := false ## 지난 시간, 잠잠한 시간, 정신을 잃었나, 땅에 닿았나
var _g := 0.0; var _slope := Vector2.ZERO; var _k := 0; var R: Figure.Rig
var local := PackedVector3Array() ## 똑바로 선 몸에서의 관절 자리 (뼈대를 돌릴 때의 기준)

static func joints(r: Figure.Rig, lift := 0.0) -> PackedVector3Array:
	var o := PackedVector3Array(); o.resize(13); var H := Vector3(0, r.hip + lift, 0); var c := H + r.waist + r.chest
	for q in 2:
		o[HL + q] = H + r.legat[q]; o[KL + q] = o[HL + q] - Vector3(0, r.l1[q], 0); o[AL + q] = o[KL + q] - Vector3(0, r.l2[q], 0)
		o[SL + q] = c + r.clav[q] + r.arm[q]; o[EL + q] = o[SL + q] - Vector3(0, r.up[q], 0); o[WL + q] = o[EL + q] - Vector3(0, r.fore[q], 0)
	o[HD] = c + r.neck + r.head + Vector3(0, .12, .01); return o

## start: 지금 관절들의 자리(세계), v: 몸의 빠르기, push: 맞은 힘, low: 다리 쪽을 맞았나(자동차)
func _init(r: Figure.Rig, sz: float, start: PackedVector3Array, v: Vector3, push: Vector3, low: bool, out: bool) -> void:
	R = r; size = sz; limp = out; local = joints(r); at = start.duplicate(); was = start.duplicate(); var twist := randf_range(-1, 1); var up := Vector3.UP
	var side := push.cross(up).normalized() if push.length() > .1 else Vector3.RIGHT
	for i in 13:
		var h: float = HIGH[i]; var w := lerpf(1.35, .55, h) if low else lerpf(.12, 1.12, h); var s := (at[i] - (at[HL] + at[HR]) * .5).dot(side)
		was[i] -= (v + push * w * (1 + s * twist * .9)) / 60.0
	var L := func(a: int, b: int, k := 1.0) -> void: links.append([a, b, local[a].distance_to(local[b]) * sz, k])
	L.call(HL, HR); L.call(SL, SR); L.call(HL, SL); L.call(HR, SR); L.call(HL, SR, .8); L.call(HR, SL, .8); L.call(HD, SL, .8); L.call(HD, SR, .8)
	for q in 2: L.call(SL + q, EL + q); L.call(EL + q, WL + q); L.call(HL + q, KL + q); L.call(KL + q, AL + q)
	for e in [[HL, AL], [HR, AR], [SL, KL], [SR, KR], [SL, WL], [SR, WR]]: tone.append([e[0], e[1], at[e[0]].distance_to(at[e[1]])])

func mid(a: int) -> Vector3: return (at[a] + at[a + 1]) * .5
func face_up() -> bool: return (at[HR] - at[HL]).cross(mid(SL) - mid(HL)).y > 0
func calm() -> bool: return rest > .25

func step(ground: Callable, walls: Callable, dt: float) -> void:
	if rest > .5 and age > 1: return
	age += dt; _k += 1; var c := mid(HL)
	if _k % 6 == 1:
		_g = ground.call(c.x, c.z); var gx: float = ground.call(c.x + .55, c.z) - ground.call(c.x - .55, c.z); var gz: float = ground.call(c.x, c.z + .55) - ground.call(c.x, c.z - .55)
		_slope = Vector2(clampf(gx / 1.1, -.8, .8), clampf(gz / 1.1, -.8, .8)) if absf(gx) + absf(gz) < 1.4 else Vector2.ZERO; _g -= _slope.x * c.x + _slope.y * c.z
	var fast := 0.0; var hold := clampf(1 - age / (.22 if limp else .5), 0, 1); var ahead := (c - (was[HL] + was[HR]) * .5) * Vector3(1, 0, 1) * 60.0
	for i in 13:
		var d := (at[i] - was[i]).limit_length(.4); was[i] = at[i]; d *= .994; d.y -= G * dt * dt
		if (i == WL or i == WR) and not limp and age < 1.1: d += (ahead.limit_length(2) * .5 + Vector3(0, -.6, 0)) * dt * dt * 9 # 넘어지는 쪽으로 손을 뻗는다
		at[i] += d
	for _n in 5:
		for l in links:
			var d := at[l[1]] - at[l[0]]; var n := d.length() + 1e-6; d *= (n - l[2]) / n * .5 * l[3]; at[l[0]] += d; at[l[1]] -= d
		if hold > 0:
			for l in tone: var d := at[l[1]] - at[l[0]]; var n := d.length() + 1e-6; d *= (n - l[2]) / n * .22 * hold; at[l[0]] += d; at[l[1]] -= d
		_limits()
		for i in 13:
			var f: float = _g + _slope.x * at[i].x + _slope.y * at[i].z + RAD[i] * size
			if at[i].y < f:
				at[i].y = f; var v := at[i] - was[i]; var grip := .30 if i > HD else .22; at[i].x -= v.x * grip; at[i].z -= v.z * grip
				if v.y < -.02: was[i].y = at[i].y + v.y * .12 # 조금만 튄다
				if i < 5: hit = true
	if _k % 2 == 0:
		for i in [HL, HD, AL, AR]:
			for h in walls.call(at[i].x, at[i].z, .13, at[i].y): var o := Vector3(h[0] * h[2], 0, h[1] * h[2]); at[i] += o; was[i] = was[i].lerp(at[i], .5); if i == HL: at[HR] += o; at[SL] += o * .5; at[SR] += o * .5
	for i in 13: fast = maxf(fast, at[i].distance_squared_to(was[i]))
	rest = rest + dt if fast < .00006 or age > 4.5 and fast < .0005 else 0.0

## 관절이 꺾이지 않는 쪽
func _limits() -> void:
	var up := (mid(SL) - mid(HL)).normalized(); var x := (at[HR] - at[HL]).normalized(); var z := x.cross(up)
	for q in 2:
		_apart(HL + q, AL + q, .42); _apart(SL + q, WL + q, .22); _apart(SL + q, KL + q, .42); _apart(WL + q, HD, .17)
		var m := (at[HL + q] + at[AL + q]) * .5; var b := (at[KL + q] - m).dot(z) # 무릎은 앞으로만 나온다
		if b < .01: var o := z * (.01 - b) * .5; at[KL + q] += o; at[HL + q] -= o * .4; at[AL + q] -= o * .4
		m = (at[SL + q] + at[WL + q]) * .5; b = (at[EL + q] - m).dot(z)
		if b > .02: var o := z * (b - .02) * .4; at[EL + q] -= o; at[WL + q] += o * .5
		var t := (at[KL + q] - at[HL + q]).normalized(); b = t.dot(z) # 허벅지는 뒤로 조금만 젖혀진다
		if b < -.35: at[KL + q] += z * (-.35 - b) * .2
	_apart(KL, KR, .17); _apart(AL, AR, .15); _apart(HD, HL, .62); _apart(HD, HR, .62)
	var hb := (at[HD] - mid(SL)).normalized().dot(z) # 고개
	if absf(hb) > .55: at[HD] -= z * (hb - signf(hb) * .55) * .12

func _apart(a: int, b: int, l: float) -> void:
	var d := at[b] - at[a]; var n := d.length() + 1e-6
	if n < l * size: d *= (n - l * size) / n * .5; at[a] += d; at[b] -= d

## 세 관절을 잇는 뼈 하나: a에서 b로, 축은 옆 방향
static func bone(a: Vector3, b: Vector3, ax: Vector3) -> Basis:
	var y := (a - b).normalized(); var x := (ax - y * ax.dot(y)).normalized(); return Basis(x, y, x.cross(y))
static func frame(x: Vector3, up: Vector3) -> Basis:
	up = up.normalized(); x = (x - up * x.dot(up)).normalized(); return Basis(x, up, x.cross(up))

## 뼈대가 쓸 자세 (base 안의 좌표): 골반, 가슴, 머리 방향, 다리와 팔의 방향
func pose(base: Transform3D) -> Dictionary:
	var inv := base.affine_inverse(); var p := PackedVector3Array(); for i in 13: p.append(inv * at[i])
	var hm := (p[HL] + p[HR]) * .5; var sm := (p[SL] + p[SR]) * .5; var lh := (local[HL] + local[HR]) * .5; var ls := (local[SL] + local[SR]) * .5
	var hx := p[HR] - p[HL]; var sx := p[SR] - p[SL]; var up := sm - hm
	var Hb := frame(hx, up) * frame(local[HR] - local[HL], ls - lh).inverse(); var Cb := frame(sx, up) * frame(local[SR] - local[SL], ls - lh).inverse(); var h0 := Vector3(0, R.hip, 0); var c0 := h0 + R.waist + R.chest
	var o := {H = Transform3D(Hb, hm - Hb * (lh - h0)), C = Transform3D(Cb, sm - Cb * (ls - c0)), th = [], sh = [], ar = [], fo = []}
	var n0 := Cb * (local[HD] - ls).normalized(); var n1 := (p[HD] - sm).normalized(); o.head = (Basis(Quaternion(n0, n1)) * Cb) if n0.dot(n1) > -.99 else Cb
	for q in 2:
		var a := p[KL + q] - p[HL + q]; var b := p[AL + q] - p[KL + q]; var ax := Hb.x * .3 + a.normalized().cross(b.normalized()); o.th.append(bone(p[HL + q], p[KL + q], ax)); o.sh.append(bone(p[KL + q], p[AL + q], ax))
		a = p[EL + q] - p[SL + q]; b = p[WL + q] - p[EL + q]; ax = Cb.x * .25 - a.normalized().cross(b.normalized()); o.ar.append(bone(p[SL + q], p[EL + q], ax)); o.fo.append(bone(p[EL + q], p[WL + q], ax))
	return o
