class_name World
## 세계의 뼈대: 땅 높이, 도로망, 다리와 고속도로, 동네, 건물 자리. tools/bake.py가 구운 assets/world를 읽는다.
## 모양을 만들지 않고 어디에 무엇이 있는지만 안다. 땅을 넓히려면 tools/plan.py에 더하고 다시 굽는다.

const R := 1500.0          ## 도시의 반폭
const X0 := -5000.0; const Z0 := -7800.0; const SPAN := 10000.0 ## 큰 섬 전체의 왼쪽 위와 한 변. 도시(반폭 R)는 그 남쪽에 있다
const MID := Vector2(X0 + SPAN / 2, Z0 + SPAN / 2)
const HX := X0 - 450; const HZ := Z0 - 450 ## 땅 높이가 있는 왼쪽 위 (바다 450m 더)
const HN := 2181; const HS := 5.0
const SN := 1501; const GN := 1201; const PN := 1001 ## 도시: 길 거리 2m, 바닥 2.5m. 동네 칸은 섬 전체 10m
const SN2 := 2501; const GN2 := 2001        ## 바깥: 길 거리 4m, 바닥 5m
const CH := 150.0          ## 조각 크기
const SEA := -.4

class Edge:
	var dirt := false; var i := 0; var a := 0; var b := 0; var k := "st"; var w := 7.0; var one := false; var sa := 0.0; var sb := 0.0; var p := PackedVector2Array(); var h := PackedFloat32Array(); var s := PackedFloat32Array(); var len := 0.0; var way: Way = null; var nm := ""; var pa := 0; var pb := 0 ## pa, pb: 양 끝에서 어느 신호 차례인가
	func other(n: int) -> int: return b if n == a else a
	func at(q: float) -> Array: ## [위치, a에서 b로 가는 방향]
		var j := clampi(s.bsearch(q) - 1, 0, p.size() - 2); var t := clampf((q - s[j]) / maxf(s[j + 1] - s[j], .001), 0, 1); return [p[j].lerp(p[j + 1], t), (p[j + 1] - p[j]).normalized()]
	func dir(q: float) -> Vector2: return ((at(minf(q + 3, len))[0] as Vector2) - (at(maxf(q - 3, 0))[0] as Vector2)).normalized() ## 꺾인 곳에서도 부드러운 방향
	func y_at(q: float) -> float: var j := clampi(s.bsearch(q) - 1, 0, p.size() - 2); return lerpf(h[j], h[j + 1], clampf((q - s[j]) / maxf(s[j + 1] - s[j], .001), 0, 1)) + (.0 if up() else .1)
	func lane() -> float: return {main = 3.6, bridge = 3.6, hw = 6.0, ramp = 0.0}.get(k, w * .43)
	func up() -> bool: return is_instance_valid(way)
	func pace() -> float: return {hw = 27.0, ramp = 15.0, main = 13.0, bridge = 15.0}.get(k, 9.0) ## 차들의 빠르기 m/s

class Way:
	var k := "hw"; var hw := 8.6; var p := PackedVector2Array(); var h := PackedFloat32Array(); var s := PackedFloat32Array(); var closed := false; var e: Edge
	func length() -> float: return s[-1]
	func at(q: float) -> Array:
		var i := clampi(s.bsearch(q) - 1, 0, p.size() - 2); var t := clampf((q - s[i]) / maxf(s[i + 1] - s[i], .001), 0, 1); return [p[i].lerp(p[i + 1], t), (p[i + 1] - p[i]).normalized(), lerpf(h[i], h[i + 1], t)]

static var stops := [] ## 할 일이 있는 길가 자리 {k, at, c, a}: 서는 자리, 가운데, 길을 보는 방향
static var hgt := PackedFloat32Array(); static var sdf2 := PackedByteArray(); static var gnd2 := PackedByteArray(); static var gnd3 := PackedByteArray(); static var walkd := PackedByteArray(); static var walks := {}; static var fields := []; static var lakes := []; static var spots := []; static var nlots := 0; static var sdfd := PackedByteArray(); static var gnd := PackedByteArray(); static var plc := PackedByteArray(); static var prk := PackedByteArray(); static var drys := PackedByteArray()
static var nodes := PackedVector2Array(); static var adj := []; static var sig := PackedByteArray(); static var edges: Array[Edge] = []; static var ways: Array[Way] = []; static var cells := {}; static var ecell := {}; static var echunk := {}
static var lots := []; static var lchunk := {}; static var places := []; static var parks := []; static var exits := []; static var stad := []; static var sites := {}; static var blocks := []
static var open := PackedByteArray() ## 갈 수 있는 교차로
static var side := {} ## 조각 -> 길가에 띄엄띄엄 선 것들 [가운데, 방향(길 쪽), 종류]
static var _lay := {}; static var piers := [] ## 낚시하는 나무 부두 {name, a 땅 쪽 끝, d 방향, L 길이, y 높이, sea, w}
## 길거리 농구장 [동네, x, z, 방향(+z가 길 쪽)]. 땅을 평평하게 다진다
const COURTS := [["오크리지", -665, -1425, .36], ["미드타운", -195, -323, 2.19], ["벨포드", 218, -226, 1.3], ["올드 마켓", -161, 362, -.49], ["이스트 피어", 556, 672, 2.42], ["코랄 비치", -348, 1186, 3.07], ["캐너리", 1413, 21, -1.08], ["린던", 954, -309, -1.36], ["메이플 힐", -39, -836, -1.21], ["브릭야드", -906, 90, 1.1], ["밀러 코트", -1139, 831, -3.1],
	["헤이필드", 2801, -1652, 1.86], ["노스게이트", -1779, -1948, .2], ["포트 그레이슨", 628, -6437, 3.09], ["솔트 하버", 4181, -261, -1.27], ["이글 포인트", -3371, 424, .18], ["실버 크릭", -3472, -2470, 2.49], ["더스티 플랫", 2484, -4973, -.3]]
static var courts := [] ## {name, at, yaw, y}
static func _court(q: Array) -> void:
	var c := {name = q[0] + " 농구장", at = Vector2(q[1], q[2]), yaw = q[3], y = 0.0}; var l := []; courts.append(c)
	for j in range(roundi((q[2] - HZ) / HS) - 6, roundi((q[2] - HZ) / HS) + 7): for i in range(roundi((q[1] - HX) / HS) - 6, roundi((q[1] - HX) / HS) + 7):
		var v := on_court(c, HX + i * HS, HZ + j * HS); if absf(v.x) < 21 and absf(v.y) < 15: l.append(j * HN + i); c.y += hgt[l[-1]]
	c.y /= l.size(); for k in l: hgt[k] = c.y
static func on_court(c: Dictionary, x: float, z: float) -> Vector2: var d := Vector2(x - (c.at as Vector2).x, z - (c.at as Vector2).y); return Vector2(d.x * cos(c.yaw) - d.y * sin(c.yaw), d.x * sin(c.yaw) + d.y * cos(c.yaw)) ## 코트에서 본 자리 (길이, 폭)
static var shades := PackedByteArray()
static var trails := [] ## 산길 [점들]. _load()가 채우므로 그보다 위에 있어야 한다
static var cuts := []; static var rings := [] ## 흙길 지름길과 흙길 경주장 (tools/mend.py): {p 점들, hop 뛰어넘는 둔덕}
static var ready := _load()

## 이 자리에서 하늘이 트인 정도 0~1
static func sky_open(x: float, z: float) -> float:
	var c := (GN - 1) / 2; var a := int(roundf(x / 2.5)) + c; var b := int(roundf(z / 2.5)) + c; return 1.0 if a < 0 or b < 0 or a >= GN or b >= GN else shades[(b * GN + a) * 4] / 255.0
static var shade_tex: ImageTexture # 자리마다 하늘이 보이는 정도 (tools/shade.py)
static func _bin(f: String, n: int) -> PackedByteArray: return FileAccess.get_file_as_bytes("res://assets/world/" + f).decompress(n, FileAccess.COMPRESSION_DEFLATE)

static func _load() -> bool:
	hgt = _bin("height.bin", HN * HN * 4).to_float32_array(); sdf2 = _bin("sdf2.bin", SN2 * SN2 * 2); gnd2 = _bin("ground2.bin", GN2 * GN2 * 4); gnd3 = _bin("ground3.bin", GN2 * GN2 * 4); sdfd = _bin("sdf.bin", SN * SN * 2); gnd = _bin("ground.bin", GN * GN * 4); shades = _bin("shade.bin", GN * GN * 4); walkd = _bin("walk.bin", GN * GN); shade_tex = ImageTexture.create_from_image(Image.create_from_data(GN, GN, false, Image.FORMAT_RGBA8, shades)); plc = _bin("place.bin", PN * PN); prk = _bin("park.bin", PN * PN); drys = _bin("dry.bin", PN * PN * 4)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json")); lots = d.lots; places = d.places; parks = d.parks; exits = d.exits; stad = d.stad; sites = d.sites; blocks = d.blocks; fields = d.fields; lakes = d.lakes; spots = d.spots; nlots = d.nlots
	var wj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/walks.json")); walks = {} # 조각마다 [종류, x, z, 방향]
	for k: String in wj:
		for q in wj[k]:
			var ck := chunk_of(q[0], q[1])
			if not walks.has(ck): walks[ck] = []
			walks[ck].append([k, float(q[0]), float(q[1]), float(q[2])])
	for v in d.nodes: nodes.append(Vector2(v[0], v[1])); adj.append([])
	for q in d.edges:
		var e := Edge.new(); e.i = edges.size(); e.a = int(q.a); e.b = int(q.b); e.k = q.k; e.w = q.w; e.one = q.one > 0; e.dirt = q.get("d", 0) > 0; e.nm = q.get("nm", "루프 고속도로"); e.sa = q.sa; e.sb = q.sb
		for j in q.h.size(): e.p.append(Vector2(q.p[j * 2], q.p[j * 2 + 1])); e.h.append(q.h[j])
		for j in e.p.size(): e.s.append(0.0 if j == 0 else e.s[-1] + e.p[j].distance_to(e.p[j - 1]))
		e.len = e.s[-1]
		if e.k == "hw" and e.sb > 0 and q.has("nm"): _settle(e)
		edges.append(e); adj[e.a].append(e.i); if e.b != e.a: adj[e.b].append(e.i)
		if e.k in ["hw", "ramp", "bridge"]: var w := Way.new(); w.k = e.k if e.k != "bridge" else "span"; w.hw = e.w + (1.6 if e.k == "bridge" else 0.0); w.p = e.p; w.h = e.h; w.s = e.s; w.e = e; e.way = w; ways.append(w)
		for j in e.p.size() - 1: _cell(ecell, 42.0, e.p[j], e.p[j + 1], 2.0, [e, j]); 
		var seen := {}
		for j in e.p.size(): seen[chunk_of(e.p[j].x, e.p[j].y)] = true
		for k in seen:
			if echunk.has(k): echunk[k].append(e)
			else: echunk[k] = [e]
	for w in ways: for j in w.p.size() - 1: _cell(cells, 21.0, w.p[j], w.p[j + 1], w.hw + 2.5, [w, j])
	for q in COURTS: _court(q)
	_make_piers()
	open.resize(nodes.size()); var q := [0]; for n in nodes.size(): if nodes[n].length() < nodes[q[0]].length(): q = [n]
	open[q[0]] = 1
	while q.size(): # 가운데에서 갈 수 있는 교차로
		var n: int = q.pop_back()
		for i: int in adj[n]:
			var m := edges[i].other(n)
			if not open[m]: open[m] = 1; q.append(m)
	sig.resize(nodes.size())
	for n in nodes.size(): _phase(n)
	for j in lots.size():
		var k := chunk_of(lots[j][0], lots[j][1]); if lchunk.has(k): lchunk[k].append(j)
		else: lchunk[k] = [j]
	for i in spots.size(): _pad(i)
	_backroads(d)
	_signs()
	_roadside()
	for e in edges: if e.way == null: for j in e.p.size(): e.h[j] = land(e.p[j].x, e.p[j].y) # 땅 위의 길은 다진 땅의 높이를 따른다 (차가 공중에서 떨어지지 않게)
	return true

static func _cell(t: Dictionary, sz: float, a: Vector2, b: Vector2, m: float, v) -> void:
	var lo := a.min(b) - Vector2.ONE * m; var hi := a.max(b) + Vector2.ONE * m
	for gx in range(floori(lo.x / sz), floori(hi.x / sz) + 1): for gz in range(floori(lo.y / sz), floori(hi.y / sz) + 1):
		var k := Vector2i(gx, gz)
		if t.has(k): t[k].append(v)
		else: t[k] = [v]

## 고속도로가 땅으로 내려와 끝나는 교차로인가
static func ends(n: int) -> bool: return adj[n].filter(func(i): return edges[i].k == "hw").size() == 1
## 교차로에서 밖으로 나가는 방향
static func out_dir(e: Edge, n: int) -> Vector2: return ((e.at(minf(14, e.len))[0] as Vector2) - (e.p[0] as Vector2)).normalized() if n == e.a else ((e.at(maxf(e.len - 14, 0))[0] as Vector2) - (e.p[-1] as Vector2)).normalized()

## 교차로의 길을 각도 순서로 놓고, 신호를 두 차례로 나눈다
static func _phase(n: int) -> void:
	var l: Array = adj[n]; l.sort_custom(func(x, y): return out_dir(edges[x], n).angle() < out_dir(edges[y], n).angle())
	var land := l.filter(func(x): return edges[x].k not in ["hw", "ramp"])
	sig[n] = 1 if land.size() >= 3 and land.any(func(x): return edges[x].k == "main") or land.size() >= 4 else 0
	if land.is_empty(): return
	if out(nodes[n].x, nodes[n].y) and district(nodes[n].x, nodes[n].y) == "wild": sig[n] = 0 # 시골 교차로에는 신호가 없다
	var main = land[0]; for x in land: if edges[x].w > edges[main].w: main = x
	var d0 := out_dir(edges[main], n)
	for x in l:
		var ph := 0 if absf(out_dir(edges[x], n).dot(d0)) > .7 else 1
		if edges[x].a == n: edges[x].pa = ph
		else: edges[x].pb = ph

# ---------- 땅 ----------
static func chunk_of(x: float, z: float) -> Vector2i: return Vector2i(floori((x + R) / CH), floori((z + R) / CH))

static var _dryc := {}
## 이 조각에 물 위로 나온 땅이 있나
static func has_land(k: Vector2i) -> bool:
	if not _dryc.has(k):
		var i0 := roundi((k.x * CH - R - HX) / HS); var j0 := roundi((k.y * CH - R - HZ) / HS); var ok := false
		if i0 >= 0 and j0 >= 0 and i0 < HN - 1 and j0 < HN - 1:
			for j in range(j0, mini(j0 + 31, HN)): for i in range(i0, mini(i0 + 31, HN)): if hgt[j * HN + i] > -.7: ok = true; break
		_dryc[k] = ok
	return _dryc[k]

## 시골 고속도로가 땅길과 만나는 끝: 상판을 실제 땅 높이로 내려 앉힌다
static func _settle(e: Edge) -> void:
	var L := e.len; var n := e.p.size() - 1; var off := e.h[n] - land(e.p[n].x, e.p[n].y) - .12
	for j in range(n, -1, -1):
		var f := 1.0 - (L - e.s[j]) / 60.0
		if f <= 0: return
		var d := (e.p[mini(j + 1, n)] - e.p[maxi(j - 1, 0)]).normalized().orthogonal() * (e.w - 1.5); var y := e.h[j] - off * f * f * (3 - 2 * f)
		for q: float in [-1.0, 0.0, 1.0]: y = maxf(y, land(e.p[j].x + d.x * q, e.p[j].y + d.y * q) + .1)
		e.h[j] = y

## 땅의 높이. 그리는 땅과 똑같은 삼각형으로 잇는다
static func land(x: float, z: float) -> float:
	var fx := clampf((x - HX) / HS, 0, HN - 1.001); var fz := clampf((z - HZ) / HS, 0, HN - 1.001); var i := int(fx); var j := int(fz); fx -= i; fz -= j; var k := j * HN + i
	var b := hgt[k + 1]; var c := hgt[k + HN]
	if fx + fz <= 1: var a := hgt[k]; return a + (b - a) * fx + (c - a) * fz
	var d := hgt[k + HN + 1]; return d + (c - d) * (1 - fx) + (b - d) * (1 - fz)

static func normal(x: float, z: float) -> Vector3: return Vector3(land(x - 2.5, z) - land(x + 2.5, z), 5.0, land(x, z - 2.5) - land(x, z + 2.5)).normalized()

## 차도 가장자리까지의 거리. 차도 위면 음수
static func sdf(x: float, z: float) -> float:
	if absf(x) > 1498 or absf(z) > 1498:
		var gx := clampf((x - X0) / 4, 0, SN2 - 1.001); var gz := clampf((z - Z0) / 4, 0, SN2 - 1.001); var a := int(gx); var b := int(gz); gx -= a; gz -= b; var q := (b * SN2 + a) * 2
		return lerpf(lerpf(sdf2.decode_half(q), sdf2.decode_half(q + 2), gx), lerpf(sdf2.decode_half(q + SN2 * 2), sdf2.decode_half(q + SN2 * 2 + 2), gx), gz)
	var fx := clampf((x + R) / 2, 0, SN - 1.001); var fz := clampf((z + R) / 2, 0, SN - 1.001); var i := int(fx); var j := int(fz); fx -= i; fz -= j; var k := (j * SN + i) * 2
	return lerpf(lerpf(sdfd.decode_half(k), sdfd.decode_half(k + 2), fx), lerpf(sdfd.decode_half(k + SN * 2), sdfd.decode_half(k + SN * 2 + 2), fx), fz)

## 바닥 종류 [인도, 모래, 콘크리트, 숲] 0~255
static func soil(x: float, z: float, c: int) -> int:
	if out(x, z): return gnd2[_g2(x, z) + c]
	return gnd[(clampi(roundi((z + R) / 2.5), 0, GN - 1) * GN + clampi(roundi((x + R) / 2.5), 0, GN - 1)) * 4 + c]
## 공원 산책로 가장자리까지의 거리 (안쪽은 음수, 멀면 10)
static func walk(x: float, z: float) -> float: return 10.0 if out(x, z) else walkd[clampi(roundi((z + R) / 2.5), 0, GN - 1) * GN + clampi(roundi((x + R) / 2.5), 0, GN - 1)] * .05 - 2.5
static func out(x: float, z: float) -> bool: return absf(x) > R or absf(z) > R
static func _g2(x: float, z: float) -> int: return (clampi(roundi((z - Z0) / 5), 0, GN2 - 1) * GN2 + clampi(roundi((x - X0) / 5), 0, GN2 - 1)) * 4
## 시골 바닥 [붉은 땅, 밭, 흙길, 밭 방향] 0~255
## 흙길이 포장길과 만나는 자리인가. 가까운 길을 찾아 본다
static func nearby_paved(x: float, z: float) -> bool:
	for e in ecell.get(Vector2i(floori(x / 42.0), floori(z / 42.0)), []):
		var d: Edge = e[0]; if not d.dirt and d.way == null and Geometry2D.get_closest_point_to_segment(Vector2(x, z), d.p[e[1]], d.p[e[1] + 1]).distance_to(Vector2(x, z)) < d.w: return true
	return false
static func wild(x: float, z: float, c: int) -> int: return gnd3[_g2(x, z) + c]
## 차가 제 힘으로 달릴 수 있는 바닥인가: 차도 둘레, 광장과 콘크리트, 활주로
static func paved(x: float, z: float) -> bool: return sdf(x, z) < 4.8 or walk(x, z) < 0 or maxi(soil(x, z, 0), soil(x, z, 2)) > 110 or (absf(x - sites.runway[0]) < 24 and absf(z - sites.runway[1]) < 300)
static func _p(x: float, z: float) -> int: return clampi(roundi((z - Z0) / 10), 0, PN - 1) * PN + clampi(roundi((x - X0) / 10), 0, PN - 1)
static func dry(x: float, z: float, _m := 0.0) -> bool: return land(x, z) > .35
static func on_grid(x: float, z: float) -> bool: return sdf(x, z) < 6

## 걸어 다닐 수 있는 땅 안으로 되돌린다
static func keep(x: float, z: float) -> Vector2:
	var q := Vector2(clampf(x, X0 + 22, X0 + SPAN - 22), clampf(z, Z0 + 22, Z0 + SPAN - 22))
	if land(q.x, q.y) > .35: return q if q != Vector2(x, z) else Vector2(x, z)
	var k := _p(q.x, q.y) * 4; var t := Vector2(drys.decode_u16(k) * 10 + X0, drys.decode_u16(k + 2) * 10 + Z0); var L := q.distance_to(t); var o := q
	for i in range(1, int(L * 2) + 2): o = q.move_toward(t, i * .5); if land(o.x, o.y) > .4: return o
	return t

## 바닷가까지의 거리 (150까지). 물 위나 해변이면 0
static func shore(x: float, z: float) -> float:
	if not dry(x, z): return 0.0
	for r in [15.0, 35.0, 70.0, 110.0]: for q in 8: if not dry(x + cos(q * PI / 4) * r, z + sin(q * PI / 4) * r): return r
	return 150.0

static func district(x: float, z: float) -> String: return places[plc[_p(x, z)]][3]
static func district_name(x: float, z: float) -> String: return places[plc[_p(x, z)]][0]
static func region(x: float, z: float) -> int: return 4 if absf(x) > R or absf(z) > R else 0 if absf(x + 50) < 480 and z < 800 and z > -1340 else (1 if x < -480 else 2) if z < 1000 or absf(x - 150) > 600 else 3
## 시골의 이름난 곳에 물건을 놓을 자리: 그 근처에서 길에 닿지 않고 가장 평평한 곳 [가운데, 방향(길 쪽)]
const ROOM := {"블랙손 전망대": 13, "캠핑장": 26, "낚시터": 14, "제재소": 30, "휴게소": 24, "경비행장": 40, "이글 등대": 14, "남쪽 등대": 14, "채석장": 34, "댐": 0, "스키장": 26, "풍력 발전소": 30, "온천": 20}
static func lay(i: int) -> Array:
	if not _lay.has(i):
		var o := Vector2(spots[i][1], spots[i][2]); var need: float = ROOM[spots[i][0]]; var best := o; var bk := 1e9
		for q in (260 if String(spots[i][0]) != "댐" else 0): # 댐은 물길 한가운데 그대로
			var v := o + Vector2.from_angle(q * 2.4) * sqrt(q) * 7.5; var h := land(v.x, v.y); if h < 2.2 or sdf(v.x, v.y) < need or soil(v.x, v.y, 3) > 200 and q < 200 and need > 30: continue
			var k := v.distance_to(o) * .02
			for a in 8: var u := v + Vector2.from_angle(a * TAU / 8) * need * .8; var g := land(u.x, u.y); k += absf(g - h) + (40.0 if g < 1.2 else 0.0)
			if k < bk: bk = k; best = v
		var e := near(best.x, best.y); _lay[i] = [best, atan2(float(e.x) - best.x, float(e.z) - best.y)]
	return _lay[i]

## 시골길을 따라 200미터쯤마다 하나씩: 농가, 헛간, 쉼터, 광고판, 급수탑, 폐차, 과일 가판대
const SIDE := {farm = 19.0, barn = 15.0, gas = 17.0, diner = 15.0, view = 11.0, stop = 9.0, board = 7.0, tank = 8.0, wreck = 6.0, stall = 7.0, cabin = 10.0, ruin = 9.0, camp = 17.0, trail = 9.0, glade = 9.0, orchard = 19.0, pasture = 19.0, cut = 2.0, flag = .5, hop = .5}
## 지름길 들머리의 표지판, 경주장 둘레의 깃발, 둔덕 앞의 말뚝
static func _backroads(d: Dictionary) -> void:
	for k in 2:
		for q: Dictionary in d.get(["cuts", "rally"][k], []):
			var P := PackedVector2Array(); for j in range(0, q.p.size(), 2): P.append(Vector2(q.p[j], q.p[j + 1]))
			[cuts, rings][k].append({p = P, hop = q.hop.map(func(v): return Vector2(v[0], v[1]))})
static func _signs() -> void:
	for l in [cuts, rings]: for c in l:
		var P: PackedVector2Array = c.p; var n := P.size()
		if l == cuts: for u in [[3, 1], [n - 4, -1]]: var d: Vector2 = (P[u[0] + u[1]] - P[u[0]]).normalized(); _mark(P[u[0]] + Vector2(-d.y, d.x) * 5.4, -d, "cut")
		else: for i in range(0, n - 4, 8): var d := (P[i + 1] - P[i]).normalized(); for s: float in [-1.0, 1.0]: _mark(P[i] + Vector2(-d.y, d.x) * 6.6 * s, d, "flag")
		for h: Vector2 in c.hop:
			var j := 0; for i in n: if P[i].distance_squared_to(h) < P[j].distance_squared_to(h): j = i
			var d := (P[mini(j + 1, n - 1)] - P[maxi(j - 1, 0)]).normalized(); for s: float in [-1.0, 1.0]: _mark(h + Vector2(-d.y, d.x) * 6.0 * s, d, "hop")
static func _mark(v: Vector2, f: Vector2, k: String) -> void:
	if sdf(v.x, v.y) < 1: return
	var ck := chunk_of(v.x, v.y); if not side.has(ck): side[ck] = []
	side[ck].append([v, atan2(f.x, f.y), k])
static func _fits(v: Vector2, r: float) -> bool: # 이만한 것이 놓일 평평한 빈 땅인가
	var h := land(v.x, v.y); if h < 2.4 or h > 300 or sdf(v.x, v.y) < r or soil(v.x, v.y, 0) > 60 or wild(v.x, v.y, 1) > 20 or not on_way(v.x, v.y, h + 30, 0).is_empty(): return false
	for a in 6: var u := v + Vector2.from_angle(a * TAU / 6) * r; if absf(land(u.x, u.y) - h) > (.22 if r > 12 else .3) * r or sdf(u.x, u.y) < 2: return false
	for i in spots.size(): if lay(i)[0].distance_to(v) < ROOM[spots[i][0]] + r + 12: return false
	for l in [cuts, rings]: for c in l: if c.p[c.p.size() / 2].distance_to(v) < 700: for q: Vector2 in c.p: if q.distance_to(v) < r + 7: return false
	return true
static func _stand(k: String, v: Vector2, c: Vector2, all: Array[Vector2]) -> void:
	all.append(v); var ck := chunk_of(v.x, v.y); var f := (c - v).normalized(); if not side.has(ck): side[ck] = []
	side[ck].append([v, atan2(f.x, f.y), k]); if k not in ["gas", "diner", "stall", "view", "farm", "camp", "glade"]: return
	stops.append({k = k, at = v + f * {gas = 2.0, diner = 5.0, stall = 3.4, view = -7.0, farm = 14.0, camp = 0.0, glade = 0.0}[k], c = v, a = atan2(f.x, f.y)})
	if k in ["gas", "diner", "view"]: _pave(v, c, SIDE[k] * .86, 1 if k != "view" else 2)
## 주유소와 식당은 나들목 곁과 큰길에 드문드문, 전망 쉼터는 높은 길가에
static func _stations(all: Array[Vector2]) -> void:
	var c0 := []; for i in range(9, exits.size()): c0.append(Vector2(exits[i][0], exits[i][1]))
	var got := [[], []]; var turn := 0
	for near_exit in [true, false]:
		for e in edges:
			if e.k not in ["main", "st"] or not out(e.p[0].x, e.p[0].y): continue
			var s := 40.0
			while s < e.len - 40:
				var c: Vector2 = e.at(s)[0]; var d := e.dir(s); s += 22.0; if district(c.x, c.y) != "wild": continue
				var hi := land(c.x, c.y) > 62; if not hi and e.k != "main": continue
				var by: bool = c0.any(func(x): return x.distance_to(c) > 70 and x.distance_to(c) < 420)
				if near_exit and not by or hi and near_exit: continue
				var k: String = "view" if hi else ["gas", "diner"][turn % 2]; var r: float = SIDE[k]
				if got[int(hi)].any(func(x): return x.distance_to(c) < (650.0 if hi else 900.0 if near_exit else 1500.0)): continue
				for sg: float in [1.0, -1.0]:
					var v := c + Vector2(-d.y, d.x) * sg * (e.w + r + 3)
					if hi: # 바깥이 트인 쪽에만
						var u := v + Vector2(-d.y, d.x) * sg * 80; if land(u.x, u.y) > land(c.x, c.y) - 11: continue
					if not _fits(v, r): continue
					got[int(hi)].append(c); _stand(k, v, c, all); if not hi: turn += 1
					break
static func _roadside() -> void:
	var rg := RandomNumberGenerator.new(); rg.seed = 1010; var gap := {camp = 950.0, trail = 520.0, stall = 700.0}; var all: Array[Vector2] = []; _stations(all)
	for e in edges:
		if e.k not in ["st", "main"] or not out(e.p[0].x, e.p[0].y): continue
		var s := rg.randf_range(30, 160)
		while s < e.len - 30:
			var c: Vector2 = e.at(s)[0]; var d := e.dir(s); s += rg.randf_range(60, 130); if district(c.x, c.y) != "wild": continue
			var red := wild(c.x, c.y, 0) > 90; var hi := land(c.x, c.y) > 70; var wood := soil(c.x, c.y, 3) > 120
			var l: Array = ["board", "ruin", "wreck", "tank", "stop", "camp"] if red else ["cabin", "trail", "camp", "stop", "trail", "cabin", "ruin"] if hi or wood else ["farm", "orchard", "barn", "farm", "pasture", "stall", "board", "tank", "pasture", "camp", "wreck", "stop"]
			var k: String = l[rg.randi() % l.size()]
			if k in ["board", "stall"] and e.k != "main": k = "ruin" if red else "barn"
			if gap.has(k) and stops.any(func(q): return q.k == ("glade" if k == "trail" else k) and q.c.distance_to(c) < gap[k]): k = "ruin" if red else ["cabin", "stop"][rg.randi() % 2] if hi or wood else "barn"
			var r: float = SIDE[k]
			for sg: float in ([1.0, -1.0] if rg.randf() < .5 else [-1.0, 1.0]):
				var v := c + Vector2(-d.y, d.x) * sg * (e.w + r + 3); var h := land(v.x, v.y); if h < 2.4 or h > 280 or not _fits(v, r): continue
				var ok := true
				for a in 6: var u := v + Vector2.from_angle(a * TAU / 6) * r; if absf(land(u.x, u.y) - h) > (.22 if r > 12 else .3) * r: ok = false
				if ok: for o in all: if o.distance_squared_to(v) < 5600: ok = false; break
				if ok: for i in spots.size(): if lay(i)[0].distance_to(v) < ROOM[spots[i][0]] + r + 12: ok = false
				if not ok: continue
				if k == "trail" and not _trail(v, c, all, rg): k = "cabin"
				_stand(k, v, c, all); if k == "camp": _pave(v, c, 9.0, 2)
				break
## 숲길: 들머리에서 길 반대쪽으로 굽이굽이 들어가 모닥불 자리에서 끝난다
static func _housed(v: Vector2) -> bool:
	var c := chunk_of(v.x, v.y)
	for a in range(-1, 2): for b in range(-1, 2): for j: int in lchunk.get(c + Vector2i(a, b), []): if Vector2(lots[j][0], lots[j][1]).distance_to(v) < maxf(lots[j][3], lots[j][4]) / 2 + 9: return true
	return false
static func _trail(o: Vector2, road: Vector2, all: Array[Vector2], rg: RandomNumberGenerator) -> bool:
	var d := (o - road).normalized(); var P := PackedVector2Array([road, o]); var p := o + d * 9
	for q in rg.randi_range(9, 16):
		P.append(p); var best := Vector2.ZERO; var bk := 1e9; var h := land(p.x, p.y)
		for a in 7:
			var u := d.rotated((a - 3) * .22 + sin(q * .9 + o.x) * .3); var v := p + u * 18; var g := land(v.x, v.y); if g < 2.6 or g > 280 or sdf(v.x, v.y) < 15 or wild(v.x, v.y, 1) > 20 or wild(v.x, v.y, 0) > 90 or soil(v.x, v.y, 0) > 60: continue
			var k := absf(g - h) * 1.5 + absf(a - 3) * .4 + (3.0 if soil(v.x, v.y, 3) < 100 else 0.0) + rg.randf() * 1.5; if k < bk: bk = k; best = u
		if bk > 12: break
		d = best; p += d * 18
	for q in range(2, P.size()): if all.any(func(x): return x.distance_to(P[q]) < 17) or _housed(P[q]): P = P.slice(0, q); break # 남의 집 마당 앞에서 멈춘다
	if P.size() < 7: return false
	var e := P[-1]
	if not _fits(e, 8.0) or not all.all(func(x): return x.distance_to(e) > 40): return false
	for i in P.size() - 1: _path(P[i], P[i + 1], 4.4)
	trails.append(P); _stand("glade", e, P[-2], all); return true
static func _path(a: Vector2, b: Vector2, w: float) -> void:
	var B := a.min(b) - Vector2.ONE * 6; var E := a.max(b) + Vector2.ONE * 6
	for gz in range(floori((B.y - Z0) / 5), ceili((E.y - Z0) / 5)): for gx in range(floori((B.x - X0) / 5), ceili((E.x - X0) / 5)):
		var v := Vector2(X0 + gx * 5, Z0 + gz * 5); var k := clampf((w - v.distance_to(Geometry2D.get_closest_point_to_segment(v, a, b))) / 3.6, 0, 1); if k <= 0 or sdf(v.x, v.y) < 2.5: continue
		var c := (gz * GN2 + gx) * 4 + 2; gnd2[c] = maxi(gnd2[c], int(k * 255)); gnd3[c] = maxi(gnd3[c], int(minf(k * 2, 1) * 255))
const PAVE := {"휴게소": 1, "캠핑장": 2, "제재소": 2, "채석장": 2, "경비행장": 2, "온천": 2, "스키장": 2, "낚시터": 2, "블랙손 전망대": 2, "이글 등대": 2, "남쪽 등대": 2} ## 1 아스팔트, 2 흙마당
## 이름난 곳의 마당과, 길에서 거기까지 들어가는 진입로를 바닥에 칠한다
static func _pad(i: int) -> void:
	var L := lay(i); var kind: int = PAVE.get(spots[i][0], 0); if kind == 0: return
	var o: Vector2 = L[0]; var e := near(o.x, o.y); _pave(o, Vector2(e.x, e.z), ROOM[spots[i][0]] * .82, kind)
static func _pave(o: Vector2, r: Vector2, R0: float, kind: int) -> void:
	var B := o.min(r) - Vector2.ONE * (R0 + 10); var E := o.max(r) + Vector2.ONE * (R0 + 10)
	for gz in range(floori((B.y - Z0) / 5), ceili((E.y - Z0) / 5)): for gx in range(floori((B.x - X0) / 5), ceili((E.x - X0) / 5)):
		var v := Vector2(X0 + gx * 5, Z0 + gz * 5); var k := clampf((R0 - v.distance_to(o)) / 7 + .5, 0, 1); k = maxf(k, clampf((5.5 - v.distance_to(Geometry2D.get_closest_point_to_segment(v, o, r))) / 5, 0, 1)); if k <= 0 or kind == 2 and sdf(v.x, v.y) < 2.5: continue
		var c := (gz * GN2 + gx) * 4 + 2; gnd2[c] = maxi(gnd2[c], int(k * 255))
		if kind == 2: gnd3[c] = maxi(gnd3[c], int(minf(k * 2, 1) * 255))
const PIERS := [["미러 호 낚시터", 740, -3480, 0], ["레이크사이드 부두", -400, -4000, 0], ["이글 호 부두", -2950, -2960, 0], ["소금 호 부두", 2900, -5700, 0], ["그레이슨 낚시 부두", 620, -7280, 1, "그레이슨 보트"], ["솔트 하버 낚시 부두", 4420, -60, 1, "솔트 하버 보트"], ["이글 포인트 부두", -3560, 560, 1], ["콜드 하버 부두", -3800, -6320, 1], ["서쪽 숲 부두", -4500, -2350, 1], ["코랄 비치 낚시 부두", -180, 1310, 1, "코랄 비치 보트"], ["하버 선착장", 460, 120, 1, "하버 마리나"], ["웨스트 선착장", -640, -300, 1, "웨스트 마리나"]]
static func _make_piers() -> void:
	for s in PIERS:
		var o := Vector2(s[1], s[2]); var best := Vector2.ZERO; var bd := 1e9; var wet := land(o.x, o.y) < 0
		for a in 64:
			var u := Vector2.from_angle(a * TAU / 64)
			for r in range(0, 360, 2):
				var p := o + u * r; if (land(p.x, p.y) < 0) == wet: continue
				if r < bd: bd = r; best = p
				break
		if bd > 900: continue
		var g := Vector2.ZERO # 물 쪽
		for a in 24: var u := Vector2.from_angle(a * TAU / 24); for r: float in [8.0, 16.0, 26.0]: g -= u * clampf(land(best.x + u.x * r, best.y + u.y * r), -4, 4)
		g = g.normalized(); var b := best
		while land(b.x, b.y) < 1.0 and b.distance_to(best) < 40: b -= g
		var L := best.distance_to(b) + 20.0; var w := Way.new(); w.k = "pier"; w.hw = 1.5; var y := maxf(1.15, minf(land(b.x, b.y), 1.6)); w.p = PackedVector2Array([b, b + g * L]); w.h = PackedFloat32Array([y, y]); w.s = PackedFloat32Array([0, L])
		_cell(cells, 21.0, w.p[0], w.p[1], 4.0, [w, 0]); piers.append({name = s[0], a = b, d = g, L = L, y = y, sea = s[3] > 0, w = w}); if s.size() > 4: piers[-1].shop = s[4]

static func _lake(l: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); for i in range(0, l[1].size(), 2): o.append(Vector2(l[1][i], l[1][i + 1]))
	return o
static func place_name(x: float, z: float, y := -999.0) -> String:
	var w := on_way(x, z, y) if y > -900 else {}
	if w and w.w.k == "pier": return "낚시 부두"
	if w and w.w.k == "hw" and out(x, z): return w.w.e.nm
	if w and w.y > land(x, z) + 2.5: return w.w.e.nm if w.w.k in ["hw", "ramp"] else "다리"
	var k := prk[_p(x, z)]
	if k == 255:
		for l in lakes: if Geometry2D.is_point_in_polygon(Vector2(x, z), _lake(l)): return l[0]
		return "바다"
	if k == 20: return "오픈시티 공항"
	if stad.size() and Vector2(x - stad[0], z - stad[1]).length() < stad[2]: return "타이드 스타디움"
	return parks[k - 1][0] if k else places[plc[_p(x, z)]][0]

# ---------- 도로 ----------
## 가장 가까운 도로 {e, s, d, x, z, side}. y를 주면 그 높이에 있는 길만 (고속도로와 땅길을 가린다)
static func near(x: float, z: float, y := -999.0, hw := false) -> Dictionary:
	var v := Vector2(x, z); var best := {}; var bd := 1e9; var c := Vector2i(floori(x / 42), floori(z / 42))
	for r in range(0, 40):
		for a in range(-r, r + 1): for b in range(-r, r + 1):
			if maxi(absi(a), absi(b)) != r: continue
			for q in ecell.get(c + Vector2i(a, b), []):
				var e: Edge = q[0]; var j: int = q[1]
				if e.k in ["hw", "ramp"] and not hw: continue
				var o := Geometry2D.get_closest_point_to_segment(v, e.p[j], e.p[j + 1]); var d := o.distance_to(v)
				if y > -900:
					var t := e.p[j].distance_to(o) / maxf(e.p[j].distance_to(e.p[j + 1]), .01); var hy := lerpf(e.h[j], e.h[j + 1], t)
					if e.up() and absf(hy - y) > 3: d += 60
					elif hw and not e.up() and y > hy + 4.5: d += 60
				elif e.k == "bridge" and d > 11: d += 40 # 다리 옆 바닷가에서는 다리로 바로 올라갈 수 없다
				if d < bd: bd = d; best = {e = e, s = e.s[j] + e.p[j].distance_to(o), d = d, x = o.x, z = o.y}
		if not best.is_empty() and bd < (r) * 42.0: break
	return best

## 길 찾기의 셈: 시간. fast가 아니면 고속도로를 쓰지 않는다
static func path(s: Dictionary, g: Dictionary, fast: bool) -> Array:
	var goal := Vector2(g.x, g.z); var dist := {}; var prev := {}; var heap := []; var done := {}
	var push := func(n: int, d: float, from: int) -> void:
		if d >= dist.get(n, 1e18): return
		dist[n] = d; prev[n] = from; heap.append([d + nodes[n].distance_to(goal) / (26.0 if fast else 15.0), n]); var i := heap.size() - 1
		while i > 0:
			var up := (i - 1) / 2
			if heap[up][0] <= heap[i][0]: break
			var t: Array = heap[up]; heap[up] = heap[i]; heap[i] = t; i = up
	var e0: Edge = s.e; var e1: Edge = g.e; var pc := func(e: Edge) -> float: return e.pace()
	push.call(e0.b, (e0.len - s.s) / e0.pace(), -1); if not e0.one: push.call(e0.a, s.s / e0.pace(), -1)
	var bt := 1e18; var bn := -1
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
		if top[0] >= bt: break
		var n: int = top[1]
		if done.has(n): continue
		done[n] = true
		if n == e1.a and dist[n] + g.s / e1.pace() < bt: bt = dist[n] + g.s / e1.pace(); bn = n
		if n == e1.b and not e1.one and dist[n] + (e1.len - g.s) / e1.pace() < bt: bt = dist[n] + (e1.len - g.s) / e1.pace(); bn = n
		for q: int in adj[n]:
			var e := edges[q]
			if (e.one and n != e.a) or (e.k in ["hw", "ramp"] and not fast): continue
			push.call(e.other(n), dist[n] + e.len / e.pace() + 1.0, q)
	if bn < 0: return []
	var seq := []; var n := bn
	while n >= 0:
		var q: int = prev[n]; seq.append([q, n])
		if q < 0: break
		n = edges[q].other(n)
	seq.reverse(); return seq # [[-1, 첫 교차로], [길, 다음 교차로], ...]

## 교차로에서 교차로까지 땅길로 [[길, 다음 교차로], ...]. 방금 온 길(back)로 되돌아가지 않는다
static func trip(a: int, b: int, back := -1) -> Array:
	var dist := {[a, back]: 0.0}; var prev := {}; var open := [[a, back]]
	while open.size():
		var m := 0; for i in open.size(): if dist[open[i]] < dist[open[m]]: m = i
		var c: Array = open[m]; open.remove_at(m)
		if c[0] == b:
			var o := []
			while prev.has(c): o.append([c[1], c[0]]); c = prev[c]
			o.reverse(); return o
		for q: int in adj[c[0]]:
			var e := edges[q]
			if q == c[1] or e.k in ["hw", "ramp"]: continue
			var k := [e.other(c[0]), q]; var d: float = dist[c] + e.len / e.pace()
			if d < dist.get(k, 1e18):
				if not dist.has(k): open.append(k)
				dist[k] = d; prev[k] = c
	return []

static func _stretch(o: PackedVector2Array, e: Edge, a: float, b: float) -> void: ## a에서 b까지 길을 따라 점을 낸다
	var n := maxi(1, int(absf(b - a) / 14)); for i in range(1, n + 1): o.append(e.at(lerpf(a, b, float(i) / n))[0])

## 도로를 따라가는 길 (Vector2 = x, z). fast면 고속도로도 쓴다
static func route(x0: float, z0: float, x1: float, z1: float, fast := false, y0 := -999.0, y1 := -999.0) -> PackedVector2Array:
	var s := near(x0, z0, y0, y0 > -900); var g := near(x1, z1, y1, y1 > -900); var o := PackedVector2Array([Vector2(s.x, s.z)])
	if s.e == g.e and (not s.e.one or g.s > s.s): _stretch(o, s.e, s.s, g.s)
	else:
		var q := path(s, g, fast)
		if q.is_empty(): return PackedVector2Array([Vector2(s.x, s.z), Vector2(x1, z1)])
		_stretch(o, s.e, s.s, s.e.len if q[0][1] == s.e.b else 0.0)
		for i in range(1, q.size()):
			var e := edges[q[i][0]]
			if q[i][1] == e.b: _stretch(o, e, 0, e.len)
			else: _stretch(o, e, e.len, 0)
		_stretch(o, g.e, 0.0 if q[-1][1] == g.e.a else g.e.len, g.s)
	o.append(Vector2(x1, z1)); return o

## 조건에 맞는 길 위의 자리 하나를 뽑는다 {e, s, p, d, n}. n은 길 오른쪽
static func spot(x: float, z: float, mn: float, mx: float, kinds := ["st", "main"]) -> Dictionary:
	for _q in 40:
		var a := randf() * TAU; var r := sqrt(randf_range(mn * mn, mx * mx)); var c := Vector2i(floori((x + cos(a) * r) / 42), floori((z + sin(a) * r) / 42)); var l: Array = ecell.get(c, [])
		if l.is_empty(): continue
		var t: Array = l[randi() % l.size()]; var e: Edge = t[0]
		if e.k not in kinds or e.len < e.sa + e.sb + 16 or not (open[e.a] or open[e.b]): continue
		var s := clampf(e.s[t[1]] + randf() * 6, e.sa + 4, e.len - e.sb - 4); var p: Vector2 = e.at(s)[0]; var d := p.distance_to(Vector2(x, z))
		if d < mn or d > mx: continue
		var f := e.dir(s); return {e = e, s = s, p = p, d = f, n = Vector2(-f.y, f.x)}
	return {}

# ---------- 떠 있는 길 ----------
## 이 자리의 떠 있는 길 가운데 발밑에 있는 가장 높은 것 {w, i, y, lat, t}
static func on_way(x: float, z: float, y: float, up := 1.2) -> Dictionary:
	var l = cells.get(Vector2i(floori(x / 21), floori(z / 21)))
	if l is not Array: return {}
	var best := {}; var by := -1e9
	for e in l:
		var w: Way = e[0]; var i: int = e[1]; var a := w.p[i]; var ab := w.p[i + 1] - a; var len := ab.length(); var d := ab / len; var ax := x - a.x; var az := z - a.y; var t := ax * d.x + az * d.y
		if t < -.8 or t > len + .8: continue
		var lat := -ax * d.y + az * d.x
		if absf(lat) > w.hw: continue
		var h := lerpf(w.h[i], w.h[i + 1], clampf(t / len, 0, 1))
		if h <= y + up and h > by: by = h; best = {w = w, i = i, y = h, lat = lat, t = t}
	return best

## 길 가장자리 난간과, 낮은 비탈의 옆면. hits()가 쓰는 [법선x, 법선z, 깊이] 목록
static func rails(x: float, z: float, r: float, y: float, out: Array, col) -> void:
	var l = cells.get(Vector2i(floori(x / 21), floori(z / 21)))
	if l == null: return
	for e in l:
		var w: Way = e[0]; var i: int = e[1]; var a := w.p[i]; var ab := w.p[i + 1] - a; var len := ab.length(); var d := ab / len; var ax := x - a.x; var az := z - a.y; var t := ax * d.x + az * d.y
		if t < 0 or t > len: continue
		var lat := -ax * d.y + az * d.x; var al := absf(lat)
		if al > w.hw + r: continue
		var h := lerpf(w.h[i], w.h[i + 1], t / len); var sg := 1.0 if lat > 0 else -1.0; var n := Vector2(-d.y, d.x) * sg; var g := land(x, z)
		if y > h - .9 and y < h + 1.1: # 위에 있음: 난간
			var ga := land(a.x, a.y); var gb := land(w.p[i + 1].x, w.p[i + 1].y) # 눈에 보이는 난간(deck.gd)과 같은 기준
			if al + r <= w.hw - .35 or (w.h[i] + w.h[i + 1]) / 2 - maxf(minf(ga, gb), -9) < .7 or al > w.hw + .3: continue
			if not joins(w, x + n.x * 2.2, z + n.y * 2.2, h): out.append([-n.x, -n.y, al + r - w.hw + .35, col])
		elif y < h - .9 and h < g + 4.6 and h > g + .9: out.append([n.x, n.y, w.hw + r - al, col])

## 이 자리에 비슷한 높이로 이어지는 다른 떠 있는 길이 있나
static func joins(w: Way, x: float, z: float, y: float) -> bool:
	for e in cells.get(Vector2i(floori(x / 21), floori(z / 21)), []):
		var o: Way = e[0]
		if o == w: continue
		var j: int = e[1]; var a := o.p[j]; var ab := o.p[j + 1] - a; var L := ab.length(); var d := ab / L; var t := (x - a.x) * d.x + (z - a.y) * d.y
		if t < -.5 or t > L + .5 or absf(-(x - a.x) * d.y + (z - a.y) * d.x) > o.hw: continue
		if absf(lerpf(o.h[j], o.h[j + 1], clampf(t / L, 0, 1)) - y) < 1.1: return true
	return false

## 가게 문이 될 자리: 이 근처에서 앞이 트인 건물 [문 앞, 바깥 방향, 건물 번호]
static func door(x: float, z: float, kinds: Array, used: Dictionary) -> Array:
	var best := -1; var bd := 1e9
	for j in lots.size():
		var l: Array = lots[j]
		if l[5] not in kinds or used.has(j): continue
		var d: float = Vector2(l[0] - x, l[1] - z).length() + l[7] * 25 # 앞이 평평한 자리를 고른다
		if d < bd: bd = d; best = j
	var l: Array = lots[best]; used[best] = true; var f := Vector2(sin(l[2]), cos(l[2])); return [Vector2(l[0], l[1]) + f * (l[4] / 2 + 1.15), f, best]
