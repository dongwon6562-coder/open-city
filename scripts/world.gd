class_name World
## 세계의 뼈대: 땅(섬), 동네, 도로망, 다리, 고속도로. 모양을 만들지 않고 어디에 무엇이 있는지만 안다.
## 블록 번호는 끝없이 이어지므로 REGIONS에 땅을 더하기만 하면 세계가 넓어진다.

const P := 84.0
const HR := 8.0
const OFF := 336.0

## 땅: 블록 [x0, z0, x1, z1) 과 바닷가 폭
const REGIONS := [
	{n = "C", r = [0, 0, 8, 8], c = 60.0},
	{n = "W", r = [-11, -11, -3, 19], c = 52.0},
	{n = "E", r = [11, -11, 19, 19], c = 52.0},
	{n = "N", r = [0, -11, 8, -3], c = 52.0},
	{n = "S", r = [0, 11, 8, 19], c = 52.0}]
const B0 := -12; const B1 := 20 ## 블록 번호의 끝
const EDGE := 1340.0 ## 지도에 그리는 반폭
## 여러 블록을 하나로 합친 곳 [x0, z0, x1, z1, 종류]
const MERGE := [[3, 3, 5, 5, "park"], [-7, 5, -5, 7, "stad"], [-6, -1, -4, 1, "green"], [-11, -11, -9, -9, "green"], [14, 9, 19, 19, "air"], [2, -6, 5, -4, "civic"], [1, 15, 7, 19, "fun"]]
## 강을 건너는 도로 [노드 a, 노드 b]
const SPANS := [
	[Vector2i(-3, 2), Vector2i(0, 2)], [Vector2i(-3, 6), Vector2i(0, 6)], [Vector2i(8, 1), Vector2i(11, 1)], [Vector2i(8, 4), Vector2i(11, 4)],
	[Vector2i(2, -3), Vector2i(2, 0)], [Vector2i(6, -3), Vector2i(6, 0)], [Vector2i(2, 8), Vector2i(2, 11)], [Vector2i(6, 8), Vector2i(6, 11)],
	[Vector2i(-3, -5), Vector2i(0, -5)], [Vector2i(8, -5), Vector2i(11, -5)], [Vector2i(-3, 14), Vector2i(0, 14)], [Vector2i(8, 14), Vector2i(11, 14)]]
## 고속도로가 도는 네모 (도로 번호)와 나들목 [축, 도로 번호, 만나는 도로 번호]
const HX0 := -8; const HX1 := 13; const HZ0 := -8; const HZ1 := 13
const JCT := [[1, HX0, -4], [1, HX0, 3], [1, HX0, 9], [1, HX1, -4], [1, HX1, 3], [1, HX1, 8], [0, HZ0, 4], [0, HZ1, 4]]
const HW := 8.6 ## 고속도로 반폭
const HH := 8.0 ## 고속도로 높이

static func road(k: int) -> float: return k * P - OFF
static func idx(v: float) -> int: return floori((v + OFF) / P)

# ---------- 땅과 동네 ----------
static func region(bx: int, bz: int) -> int:
	for k in REGIONS.size():
		var r: Array = REGIONS[k].r
		if bx >= r[0] and bz >= r[1] and bx < r[2] and bz < r[3]: return k
	return -1

static func merged(bx: int, bz: int) -> int:
	for k in MERGE.size():
		var m: Array = MERGE[k]
		if bx >= m[0] and bz >= m[1] and bx < m[2] and bz < m[3]: return k
	return -1

static func node_ok(a: int, b: int) -> bool:
	var ok := false
	for g in REGIONS: if a >= g.r[0] and b >= g.r[1] and a <= g.r[2] and b <= g.r[3]: ok = true; break
	if not ok: return false
	for m in MERGE:
		if a > m[0] and b > m[1] and a < m[2] and b < m[3]: return false
	return true

## 이웃 노드까지 도로가 있나. ax 0 = x 방향, 1 = z 방향
static func edge_ok(a: int, b: int, ax: int) -> bool:
	var g := -1
	for k in REGIONS.size():
		var r: Array = REGIONS[k].r
		if a >= r[0] and b >= r[1] and a + 1 - ax <= r[2] and b + ax <= r[3]: g = k; break
	if g < 0: return false
	for m in MERGE:
		if ax: if a > m[0] and a < m[2] and b >= m[1] and b < m[3]: return false
		if not ax: if b > m[1] and b < m[3] and a >= m[0] and a < m[2]: return false
	return true

## v에서 d쪽으로 이어지는 다음 노드. 길이 없으면 v 그대로
static func step(v: Vector2i, d: Vector2i) -> Vector2i:
	var a := v if d.x + d.y > 0 else v + d
	if edge_ok(a.x, a.y, 1 if d.y else 0): return v + d
	for s in SPANS:
		if s[0] == v and (s[1] - s[0]).sign() == d: return s[1]
		if s[1] == v and (s[0] - s[1]).sign() == d: return s[0]
	return v

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static func on_grid(x: float, z: float) -> bool:
	for g in REGIONS: if x > road(g.r[0]) - HR and x < road(g.r[2]) + HR and z > road(g.r[1]) - HR and z < road(g.r[3]) + HR: return true
	return false

## 땅 네모 안으로 되돌린다. 땅 위라면 그대로
static func keep(x: float, z: float) -> Vector2:
	var best := Vector2(x, z); var bd := 1e18
	for g in REGIONS:
		var c: float = g.c; var q := Vector2(clampf(x, road(g.r[0]) - c, road(g.r[2]) + c), clampf(z, road(g.r[1]) - c, road(g.r[3]) + c)); var d := q.distance_squared_to(Vector2(x, z))
		if d == 0: return q
		if d < bd: bd = d; best = q
	return best

static func dry(x: float, z: float, m := 0.0) -> bool:
	for g in REGIONS:
		var c: float = g.c + m; if x > road(g.r[0]) - c and x < road(g.r[2]) + c and z > road(g.r[1]) - c and z < road(g.r[3]) + c: return true
	return false

## 바닷가까지의 거리. 물 위나 해변이면 0
static func shore(x: float, z: float) -> float:
	for g in REGIONS: if x > road(g.r[0]) and x < road(g.r[2]) and z > road(g.r[1]) and z < road(g.r[3]): return minf(minf(x - road(g.r[0]), road(g.r[2]) - x), minf(z - road(g.r[1]), road(g.r[3]) - z))
	return 0.0

## 땅의 높이: 차도 0, 인도와 블록 .15, 물속
static func land(x: float, z: float) -> float:
	if not on_grid(x, z): return .15 if dry(x, z, 6) else -1.2
	var fx := fposmod(x + OFF, P); var fz := fposmod(z + OFF, P); var rx := fx < HR or fx > P - HR; var rz := fz < HR or fz > P - HR
	if not rx and not rz: return .15
	for m in MERGE: if x > road(m[0]) + HR and x < road(m[2]) - HR and z > road(m[1]) + HR and z < road(m[3]) - HR: return .15
	return 0.0

## 이 조각(2x2 블록)에 만들 것이 있나. 처음 섬은 따로 만든다
static func has_land(k: Vector2i) -> bool:
	var a := Rect2(road(k.x * 2), road(k.y * 2), P * 2, P * 2)
	for q in range(1, REGIONS.size()):
		var g: Dictionary = REGIONS[q]; var c: float = g.c + 6
		if a.intersects(Rect2(road(g.r[0]) - c, road(g.r[1]) - c, road(g.r[2]) - road(g.r[0]) + c * 2, road(g.r[3]) - road(g.r[1]) + c * 2)): return true
	return false

## 블록이 차지하는 인도 안쪽 네모 (합친 블록이면 전체)
static func block(bx: int, bz: int) -> Array:
	var m := merged(bx, bz)
	return [bx, bz, bx + 1, bz + 1] if m < 0 else MERGE[m].slice(0, 4)

## 고속도로 나들목과 모퉁이 옆은 건물을 비운다
static func _yard(bx: int, bz: int) -> bool:
	if (bx == HX0 or bx == HX1 - 1) and (bz == HZ0 or bz == HZ1 - 1): return true
	for j in JCT:
		if j[0] == 1 and (bx == j[1] or bx == j[1] - 1) and (bz == j[2] or bz == j[2] - 1): return true
		if j[0] == 0 and (bz == j[1] or bz == j[1] - 1) and (bx == j[2] or bx == j[2] - 1): return true
	return false

static func district(bx: int, bz: int) -> String:
	var m := merged(bx, bz)
	if m >= 0: return MERGE[m][4]
	var g := region(bx, bz)
	if g > 0 and _yard(bx, bz): return "yard"
	match g:
		0:
			if bx >= 6 and bz >= 5: return "port"
			if bz <= 1: return "apt"
			if bx <= 2 and bz >= 4: return "old"
			if bx >= 2 and bx <= 5 and bz >= 2 and bz <= 5: return "down"
			return "mid"
		1:
			if bz <= -6: return "sub"
			if bz <= -3: return "apt"
			if bz <= 2: return "old"
			if bz <= 7: return "mid"
			return "fact" if (bx + bz) % 3 else "port"
		2:
			if bz <= -9: return "sub" if bx >= 16 else "apt"
			if bz <= -5: return "mid"
			if bx in [15, 16] and bz in [-1, 0]: return "plaza"
			if bz <= 3: return "down"
			if bz <= 8: return "old" if bx >= 16 else "mid"
			return "port" if bz % 2 else "fact"
		3:
			if bx >= 2 and bx <= 5 and bz >= -8: return "down"
			return "mid" if bz >= -8 else "apt"
		4: return "mid" if bz <= 12 else "sub"
	return ""

const NAMES := [
	{park = "하버 파크", port = "이스트 피어", apt = "메이플 힐", old = "올드 마켓", down = "다운타운", mid = "벨포드"},
	{sub = "오크리지", green = "오크리지 공원", apt = "밀러 코트", old = "브릭야드", mid = "웨스트게이트", stad = "타이드 스타디움", fact = "아이언 베이", port = "아이언 베이", yard = "서부 나들목"},
	{sub = "코벨 하이츠", apt = "코벨 하이츠", mid = "린던", down = "스카이라인", plaza = "스크린 스퀘어", old = "캐너리", fact = "카고 로드", port = "카고 로드", air = "오픈시티 공항", yard = "동부 나들목"},
	{apt = "노스포인트", mid = "노스포인트", down = "유니언 타워즈", civic = "시티 칼리지", yard = "북부 나들목"},
	{mid = "코랄 비치", sub = "코랄 비치", fun = "코랄 비치 놀이공원", yard = "남부 나들목"}]

static func place_name(x: float, z: float, y := 0.0) -> String:
	var w := on_way(x, z, y)
	if not w.is_empty() and w.y > 1.5: return "루프 고속도로" if w.w.k == "hw" or w.w.k == "ramp" else "다리"
	if not on_grid(x, z): return "해안 산책로" if dry(x, z) else "바다"
	for k in REGIONS.size():
		var r: Array = REGIONS[k].r
		if x > road(r[0]) - HR and x < road(r[2]) + HR and z > road(r[1]) - HR and z < road(r[3]) + HR: return NAMES[k].get(district(clampi(idx(x), r[0], r[2] - 1), clampi(idx(z), r[1], r[3] - 1)), "")
	return ""

## 가장 가까운 도로 구간 {a, b, x, z}
static func edge_at(x: float, z: float) -> Dictionary:
	var best := {}; var bd := 1e9; var gx := idx(x); var gz := idx(z); var p := Vector2(x, z)
	for rad in [1, 6, 14, 40]:
		for i in range(gx - rad, gx + rad + 2): for j in range(gz - rad, gz + rad + 2):
			for ax in 2:
				if not edge_ok(i, j, ax): continue
				var ox := clampf(x, road(i), road(i + 1 - ax)); var oz := clampf(z, road(j), road(j + ax)); var d := absf(x - ox) + absf(z - oz)
				if d < bd - .001: bd = d; best = {a = Vector2i(i, j), b = Vector2i(i + 1 - ax, j + ax), x = ox, z = oz}
		if rad == 1: # 다리 위
			for s in SPANS:
				var A := Vector2(road(s[0].x), road(s[0].y)); var B := Vector2(road(s[1].x), road(s[1].y)); var q := Geometry2D.get_closest_point_to_segment(p, A, B); var d := absf(x - q.x) + absf(z - q.y)
				if d > 11 and q != A and q != B: continue # 다리 옆 바닷가에서는 다리로 바로 올라갈 수 없다
				if d < bd - .001: bd = d; best = {a = s[0], b = s[1], x = q.x, z = q.y}
		if not best.is_empty(): return best
	return {a = Vector2i(5, 6), b = Vector2i(5, 7), x = road(5), z = road(6)}

# ---------- 길 찾기 ----------
static func _pos(v: Vector2i) -> Vector2: return ways.jpos(v.y) if v.x == 9999 else Vector2(road(v.x), road(v.y))

## 도로를 따라가는 길 (Vector2 = x, z). fast면 고속도로도 쓴다
static func route(x0: float, z0: float, x1: float, z1: float, fast := false, y0 := 0.0) -> PackedVector2Array:
	var hi := false # 고속도로 위에서 출발 (다리 위는 아님)
	if fast and y0 > 5: var ow := on_way(x0, z0, y0); hi = not ow.is_empty() and ow.w == ways.loop
	var s := edge_at(x0, z0); var e := edge_at(x1, z1); var goal := Vector2(e.x, e.z); var dist := {}; var prev := {}; var heap := []; var done := {}
	if s.a == e.a and s.b == e.b and not hi: return PackedVector2Array([Vector2(s.x, s.z), Vector2(e.x, e.z), Vector2(x1, z1)])
	var push := func(k: Vector2i, d: float, from) -> void:
		if d >= dist.get(k, 1e18): return
		dist[k] = d; prev[k] = from; var pr := _pos(k); var f: float = d + (absf(pr.x - goal.x) + absf(pr.y - goal.y)) * (.5 if fast else 1.0); heap.append([f, k]); var i := heap.size() - 1
		while i > 0:
			var up := (i - 1) / 2
			if heap[up][0] <= heap[i][0]: break
			var t: Array = heap[up]; heap[up] = heap[i]; heap[i] = t; i = up
	if hi:
		var w := ways.loop.near(x0, z0); for q in JCT.size(): push.call(Vector2i(9999, q), ways.along(w.s, ways.jct_s[q]) * .55, null)
	else: for q: Vector2i in [s.a, s.b]: push.call(q, absf(road(q.x) - s.x) + absf(road(q.y) - s.z), null)
	var en = null
	while not heap.is_empty():
		var top: Array = heap[0]; var last: Array = heap.pop_back()
		if not heap.is_empty():
			heap[0] = last; var i := 0
			while true:
				var l := i * 2 + 1; var m := i
				if l < heap.size() and heap[l][0] < heap[m][0]: m = l
				if l + 1 < heap.size() and heap[l + 1][0] < heap[m][0]: m = l + 1
				if m == i: break
				var t: Array = heap[m]; heap[m] = heap[i]; heap[i] = t; i = m
		var k: Vector2i = top[1]
		if done.has(k): continue
		done[k] = true
		if k == e.a or k == e.b:
			en = k; break
		if k.x == 9999:
			var j: Array = JCT[k.y]; push.call(Vector2i(j[1], j[2]) if j[0] else Vector2i(j[2], j[1]), dist[k] + 60, k)
			for q in JCT.size(): if q != k.y: push.call(Vector2i(9999, q), dist[k] + ways.along(ways.jct_s[k.y], ways.jct_s[q]) * .55, k)
			continue
		for d in DIRS:
			var v := step(k, d)
			if v != k: push.call(v, dist[k] + (absi(v.x - k.x) + absi(v.y - k.y)) * P, k)
		if fast: for q in JCT.size(): var j: Array = JCT[q]; if (Vector2i(j[1], j[2]) if j[0] else Vector2i(j[2], j[1])) == k: push.call(Vector2i(9999, q), dist[k] + 60, k)
	var seq: Array[Vector2i] = []; var k = en
	while k != null: seq.append(k); k = prev[k]
	seq.reverse(); var o := PackedVector2Array(); var L := ways.loop.length()
	var at: float = ways.loop.near(x0, z0).s if hi else 0.0 # 고속도로 위에서의 자리
	if not hi: o.append(Vector2(s.x, s.z))
	for i in seq.size():
		var v := seq[i]
		if v.x != 9999: o.append(_pos(v)); continue
		var up := i > 0 and seq[i - 1].x != 9999 # 올라가는 곳인가, 내려가는 곳인가
		if up:
			if i + 1 >= seq.size() or seq[i + 1].x != 9999: continue
			var d := wrapf(ways.jct_s[seq[i + 1].y] - ways.jct_s[v.y], -L / 2, L / 2); var w: Way = ways.ramps[v.y][2 if d > 0 else 3]; for q in [1, 6, 12, 18, 24]: o.append(w.p[q])
			at = ways.jct_s[v.y] + 98 * signf(d)
		else:
			var d := wrapf(ways.jct_s[v.y] - at, -L / 2, L / 2); var g := absf(d) - 98; for q in int(maxf(g, 0) / 40) + 1: o.append(ways.loop.at(at + signf(d) * q * 40)[0])
			var w: Way = ways.ramps[v.y][0 if d > 0 else 1]; for q in [2, 8, 14, 20, 24]: o.append(w.p[q])
	o.append(goal); o.append(Vector2(x1, z1)); return o

# ---------- 떠 있는 길: 고속도로, 진출입로, 다리 ----------
class Way:
	var k := "hw"; var hw := 8.6; var p := PackedVector2Array(); var h := PackedFloat32Array(); var s := PackedFloat32Array(); var closed := false; var span := -1; var solid := 4.6 ## 이보다 낮은 데는 아래가 막혀 있다
	func add(v: Vector2, y: float) -> void: s.append(0.0 if p.is_empty() else s[-1] + p[-1].distance_to(v)); p.append(v); h.append(y)
	func length() -> float: return s[-1]
	## 거리 q에서의 자리 [위치, 진행 방향, 높이]
	func at(q: float) -> Array:
		if closed: q = fposmod(q, s[-1])
		var i := clampi(s.bsearch(q) - 1, 0, p.size() - 2); var t := clampf((q - s[i]) / maxf(s[i + 1] - s[i], .001), 0, 1); return [p[i].lerp(p[i + 1], t), (p[i + 1] - p[i]).normalized(), lerpf(h[i], h[i + 1], t)]
	func near(x: float, z: float) -> Dictionary:
		var b := {s = 0.0, d = 1e18}; var v := Vector2(x, z)
		for i in p.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(v, p[i], p[i + 1]); var d := q.distance_squared_to(v)
			if d < b.d: b.d = d; b.s = s[i] + p[i].distance_to(q)
		b.d = sqrt(b.d); return b

class Ways:
	var list: Array[Way] = []; var loop: Way; var cells := {}; var jct_s := []; var ramps := {} ## 나들목 번호 -> [나가는 길 +, -, 들어오는 길 +, -]
	func along(a: float, b: float) -> float: var d := absf(a - b); return minf(d, loop.length() - d)
	func jpos(q: int) -> Vector2: return loop.at(jct_s[q])[0]
	func arc(a: float, b: float) -> PackedVector2Array: # 짧은 쪽으로 도는 중간 점들
		var L := loop.length(); var d := fposmod(b - a, L); if d > L / 2: d -= L
		var o := PackedVector2Array(); var n := int(absf(d) / 40); for i in range(1, n): o.append(loop.at(a + d * i / n)[0])
		return o

static var ways: Ways = _make_ways()

static func _hh(x: float, z: float) -> float:
	var t := 0.0
	for g in [[-462.0], [462.0]]: t = maxf(t, 1 - smoothstep(95.0, 200.0, absf(x - g[0])))
	return HH + 9 * t if absf(z - road(HZ0)) < 1 or absf(z - road(HZ1)) < 1 else HH

static func _make_ways() -> Ways:
	var W := Ways.new(); var L := Way.new(); L.closed = true; L.hw = HW; var x0 := road(HX0); var x1 := road(HX1); var z0 := road(HZ0); var z1 := road(HZ1); var R := P
	var line := func(a: Vector2, b: Vector2) -> void: var n := int(a.distance_to(b) / 7); for i in n: var v := a.lerp(b, float(i) / n); L.add(v, _hh(v.x, v.y))
	var arc := func(c: Vector2, a0: float) -> void: for i in 18: var a := a0 + PI / 2 * i / 18; L.add(c + Vector2(cos(a), sin(a)) * R, HH)
	line.call(Vector2(x0 + R, z0), Vector2(x1 - R, z0)); arc.call(Vector2(x1 - R, z0 + R), -PI / 2); line.call(Vector2(x1, z0 + R), Vector2(x1, z1 - R)); arc.call(Vector2(x1 - R, z1 - R), 0.0)
	line.call(Vector2(x1 - R, z1), Vector2(x0 + R, z1)); arc.call(Vector2(x0 + R, z1 - R), PI / 2); line.call(Vector2(x0, z1 - R), Vector2(x0, z0 + R)); arc.call(Vector2(x0 + R, z0 + R), PI); L.add(Vector2(x0 + R, z0), HH)
	W.loop = L; W.list.append(L)
	for q in JCT.size():
		var j: Array = JCT[q]; var c := Vector2(road(j[1]), road(j[2])) if j[0] else Vector2(road(j[2]), road(j[1])); var s0: float = L.near(c.x, c.y).s; W.jct_s.append(s0); var T: Vector2 = L.at(s0 + .5)[1]; W.ramps[q] = []
		for off in 2: for dir: float in [1.0, -1.0]: # 나가는 길 먼저, 들어오는 길 다음. 우측통행이라 진행 방향 오른쪽에 붙는다
			var d := T * dir; var r := Vector2(-d.y, d.x); var w := Way.new(); w.k = "ramp"; w.hw = 3.5; var e := -1.0 if off == 0 else 1.0
			for i in 25:
				var t := i / 24.0; if off: t = 1 - t # t 0 = 고속도로, 1 = 땅
				w.add(c + d * e * lerpf(96, 5, t) + r * lerpf(5.0, 17.5, smoothstep(.0, .5, t)), lerpf(HH, .06, clampf((t - .1) / .84, 0, 1)))
			W.list.append(w); W.ramps[q].append(w)
	for q in SPANS.size():
		var A := Vector2(road(SPANS[q][0].x), road(SPANS[q][0].y)); var B := Vector2(road(SPANS[q][1].x), road(SPANS[q][1].y)); var d := (B - A).normalized(); var w := Way.new(); w.k = "span"; w.hw = 10.5; w.span = q; var n := 36; var len := A.distance_to(B) - 16
		for i in n + 1: var s := len * i / n; w.add(A + d * (8 + s), .03 + 7.5 * smoothstep(8.0, 92.0, minf(s, len - s)))
		W.list.append(w)
	for a in W.list.size():
		var w := W.list[a]
		for i in w.p.size() - 1:
			var lo := w.p[i].min(w.p[i + 1]) - Vector2.ONE * (w.hw + 2.5); var hi := w.p[i].max(w.p[i + 1]) + Vector2.ONE * (w.hw + 2.5)
			for gx in range(floori(lo.x / 21), floori(hi.x / 21) + 1): for gz in range(floori(lo.y / 21), floori(hi.y / 21) + 1):
				var k := Vector2i(gx, gz)
				if W.cells.has(k): W.cells[k].append([w, i])
				else: W.cells[k] = [[w, i]]
	return W

## 이 자리의 떠 있는 길 가운데 발밑에 있는 가장 높은 것 {w, i, y, lat, t}
static func on_way(x: float, z: float, y: float, up := 1.2) -> Dictionary:
	var l = ways.cells.get(Vector2i(floori(x / 21), floori(z / 21)))
	if l == null: return {}
	var best := {}; var by := -1e9
	for e in l:
		var w: Way = e[0]; var i: int = e[1]; var a := w.p[i]; var ab := w.p[i + 1] - a; var len := ab.length(); var d := ab / len; var ax := x - a.x; var az := z - a.y; var t := ax * d.x + az * d.y
		if t < -.4 or t > len + .4: continue
		var lat := -ax * d.y + az * d.x
		if absf(lat) > w.hw: continue
		var h := lerpf(w.h[i], w.h[i + 1], clampf(t / len, 0, 1))
		if h <= y + up and h > by: by = h; best = {w = w, i = i, y = h, lat = lat, t = t}
	return best

## 길 가장자리 난간과, 낮은 비탈의 옆면. hits()가 쓰는 [법선x, 법선z, 깊이] 목록
static func rails(x: float, z: float, r: float, y: float, out: Array, col) -> void:
	var l = ways.cells.get(Vector2i(floori(x / 21), floori(z / 21)))
	if l == null: return
	for e in l:
		var w: Way = e[0]; var i: int = e[1]; var a := w.p[i]; var ab := w.p[i + 1] - a; var len := ab.length(); var d := ab / len; var ax := x - a.x; var az := z - a.y; var t := ax * d.x + az * d.y
		if t < 0 or t > len: continue
		var lat := -ax * d.y + az * d.x; var al := absf(lat)
		if al > w.hw + r: continue
		var h := lerpf(w.h[i], w.h[i + 1], t / len); var sg := 1.0 if lat > 0 else -1.0; var n := Vector2(-d.y, d.x) * sg
		if y > h - .9 and y < h + 1.1: # 위에 있음: 난간
			if al + r <= w.hw - .35 or h < .7: continue
			if al > w.hw + .3: continue
			var bx := x + n.x * 2.2; var bz := z + n.y * 2.2; var open := false # 옆에 이어지는 길이 있으면 트여 있다
			for e2 in l:
				var w2: Way = e2[0]
				if w2 == w: continue
				var j: int = e2[1]; var a2 := w2.p[j]; var ab2 := w2.p[j + 1] - a2; var l2 := ab2.length(); var d2 := ab2 / l2; var t2 := (bx - a2.x) * d2.x + (bz - a2.y) * d2.y
				if t2 < -.5 or t2 > l2 + .5 or absf(-(bx - a2.x) * d2.y + (bz - a2.y) * d2.x) > w2.hw: continue
				if absf(lerpf(w2.h[j], w2.h[j + 1], clampf(t2 / l2, 0, 1)) - h) < 1.1: open = true; break
			if not open: out.append([-n.x, -n.y, al + r - w.hw + .35, col])
		elif y < h - .9 and h < w.solid and h > .9: out.append([n.x, n.y, w.hw + r - al, col])
