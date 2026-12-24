class_name Town
## 가게, 집, 부업이 들어갈 자리. 원하는 곳 가까이에서 앞이 트인 진짜 건물을 찾아 문 앞에 놓는다

static var used := {}
const ANY := ["old", "mid", "tower", "beach"]

## 자리를 정한다: p.near 근처에서 p.kinds 종류의 건물 문 앞 -> p.at, p.out(바깥 방향), p.lot
static func seat(l: Array) -> Array:
	for p in l: var d := World.door(p.near.x, p.near.y, p.get("kinds", ANY), used); p.at = d[0]; p.out = d[1]; p.lot = d[2]
	return l

## 이 자리 앞 길가에 차를 세울 곳 [위치, 방향]
static func curb(at: Vector2) -> Array:
	var g := World.near(at.x, at.y); var e: World.Edge = g.e; var s := clampf(g.s, minf(e.sa + 4, e.len / 2), maxf(e.len - e.sb - 4, e.len / 2)); var f := e.dir(s); var n := Vector2(-f.y, f.x); var c: Vector2 = e.at(s)[0]
	var side := 1.0 if (at - c).dot(n) >= 0 else -1.0; var d := f * side; return [c + n * side * (e.w - 1.3), atan2(d.x, d.y)]

## 길가 인도 위
static func walk(at: Vector2) -> Vector2: var c := curb(at); return c[0] + Vector2(-cos(c[1]), sin(c[1])) * 3.9

static var start: Vector2 = walk(Vector2(20, 40)) ## 처음 시작하는 곳
static var garages: Array = [Vector2(-90, 120), Vector2(300, -250), Vector2(-820, 150), Vector2(800, -330), Vector2(700, 400), Vector2(150, 1130), Vector2(-980, -860)].map(func(v): return curb(v)[0]) ## 수리점
static var fence: Vector2 = curb(Vector2(600, 480))[0] ## 장물 창고
static var hospital: Vector2 = walk(Vector2(230, 60))
static var police: Vector2 = walk(Vector2(-70, 395))
