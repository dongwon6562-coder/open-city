"""새 도시의 땅과 길을 계산한다: python3 tools/plan.py [그림.png]
해안선은 손으로 찍은 점을 부드럽게 잇고 잔물결을 더한다. 길은 동네마다 다른 방향장(도심 격자, 해안선, 등고선, 방사형)을
따라가며 그린다. 결과는 땅 높이, 길 그래프, 블록."""
import sys, math, random
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from shapely.geometry import Polygon, LineString, Point, MultiLineString
from shapely.ops import unary_union, polygonize, substring
from shapely.prepared import prep
from shapely import affinity

R = 1500; S = 5; N = 2 * R // S + 1 # 가로세로 3km, 5m 칸
rnd = random.Random(7); nr = np.random.default_rng(7)
ax = np.linspace(-R, R, N); X, Z = np.meshgrid(ax, ax)

def noise(scale, seed, oct=4):
    r = np.random.default_rng(seed); o = np.zeros((N, N)); a = 1; t = 0
    for k in range(oct):
        n = max(4, int(2 * R / scale * 2 ** k) + 4); g = r.standard_normal((n, n)); u = np.linspace(1, n - 3, N)
        o += a * nd.map_coordinates(g, np.meshgrid(u, u, indexing="ij"), order=3); t += a; a *= .5
    return o / t

def curve(pts, closed=False, step=10):
    p = np.array(pts, float); n = len(p); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]) if closed else (p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)])
        m = max(2, int(np.hypot(*(c - b)) / step))
        for q in range(m):
            t = q / m; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(p[-1])
    return np.array(out)

# ---- 땅 모양 (x 동쪽, z 남쪽)
LAND = {
 "west": [(-1700,-1700),(-430,-1700),(-455,-1420),(-560,-1180),(-600,-960),(-540,-760),(-585,-560),(-700,-380),(-790,-190),(-770,20),(-690,190),(-740,330),(-900,400),(-1010,520),(-960,660),(-800,730),(-690,860),(-730,1040),(-900,1150),(-1040,1290),(-1080,1480),(-1130,1700),(-1700,1700)],
 "mid": [(-150,-1290),(20,-1330),(150,-1210),(205,-1010),(250,-800),(330,-610),(395,-400),(430,-180),(415,40),(330,240),(230,420),(120,590),(0,700),(-130,690),(-235,570),(-330,400),(-430,220),(-505,10),(-515,-200),(-440,-390),(-340,-560),(-305,-740),(-335,-930),(-280,-1140)],
 "east": [(360,-1700),(330,-1480),(390,-1290),(470,-1080),(500,-860),(590,-680),(670,-500),(700,-300),(790,-190),(960,-150),(1010,-80),(900,-10),(740,40),(660,190),(560,370),(480,540),(500,700),(640,790),(820,770),(930,840),(900,960),(960,1100),(1130,1170),(1330,1130),(1480,1020),(1700,960),(1700,-1700)],
 "spit": [(-420,1130),(-250,1060),(-20,1040),(220,1060),(430,1120),(600,1210),(760,1330),(800,1400),(700,1410),(520,1350),(330,1290),(90,1240),(-150,1235),(-330,1250),(-440,1210)],
 "isle": [(-560,840),(-480,800),(-400,830),(-390,910),(-450,965),(-540,940)],
}
wob = noise(170, 3, 4); wob2 = noise(170, 4, 4)
def rough(p, amp=26):
    i = np.clip((p + R) / S, 0, N - 1); q = p.copy(); q[:, 0] += amp * nd.map_coordinates(wob, [i[:, 1], i[:, 0]], order=1); q[:, 1] += amp * nd.map_coordinates(wob2, [i[:, 1], i[:, 0]], order=1); return q
BOX = Polygon([(-R, -R), (R, -R), (R, R), (-R, R)])
land = {k: Polygon(rough(curve(v, True), 26 if k not in ("spit", "isle") else 12)).buffer(0).intersection(BOX) for k, v in LAND.items()}
ALL = unary_union(list(land.values()))
# 도시 전체가 섬: 길을 다 그린 뒤 바깥 해안을 이 모양으로 바꾸고, 잘린 길은 해안도로로 잇는다 (to_island)
SHORE = {
 "west": LAND["west"][3:-5] + [(-845,1160),(-885,1310),(-1010,1405),(-1130,1430),(-1230,1400),(-1330,1300),(-1410,1160),(-1452,1000),(-1430,870),(-1320,790),(-1235,690),(-1250,570),(-1350,470),(-1448,390),(-1462,250),(-1405,130),(-1375,-10),(-1430,-150),(-1464,-320),(-1440,-480),(-1350,-600),(-1365,-730),(-1455,-850),(-1450,-1000),(-1370,-1150),(-1270,-1290),(-1110,-1370),(-930,-1455),(-760,-1440),(-590,-1450),(-480,-1385)],
 "east": LAND["east"][2:-3] + [(1420,1060),(1457,960),(1462,800),(1464,600),(1460,420),(1425,280),(1455,150),(1440,20),(1340,-90),(1275,-220),(1330,-350),(1450,-440),(1464,-600),(1410,-740),(1445,-890),(1410,-1060),(1445,-1190),(1370,-1320),(1240,-1420),(1090,-1462),(930,-1420),(760,-1462),(580,-1435),(440,-1448),(375,-1380)],
}

def raster(poly):
    from PIL import Image, ImageDraw
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im)
    for g in getattr(poly, "geoms", [poly]):
        if g.is_empty or g.geom_type != "Polygon": continue
        d.polygon([((x + R) / S, (z + R) / S) for x, z in g.exterior.coords], fill=1)
        for h in g.interiors: d.polygon([((x + R) / S, (z + R) / S) for x, z in h.coords], fill=0)
    return np.array(im, bool)
isl = raster(ALL); dl = nd.distance_transform_edt(isl) * S; dw = nd.distance_transform_edt(~isl) * S
who = {k: raster(p) for k, p in land.items()}

# ---- 높이: 언덕과 능선, 도심과 바닷가는 낮게
def bump(x, z, r, h, sx=1.0, ang=0.0):
    c, s = math.cos(ang), math.sin(ang); u = (X - x) * c + (Z - z) * s; v = -(X - x) * s + (Z - z) * c
    return h * np.exp(-((u / (r * sx)) ** 2 + (v / r) ** 2))
AIR = Polygon([(1010, 560), (1500, 480), (1500, 960), (1330, 1060), (1100, 1080), (960, 900)])
def relief(isl, dl, dw):
    H = 3 + 5 * np.clip(noise(420, 11, 3) + .5, 0, 2)
    H += bump(-1330, -900, 330, 72, 1.7, 1.35) + bump(-1180, -250, 210, 34, 1.3, .9) + bump(-1420, 250, 260, 46, 1.4, 1.5)
    H += bump(1180, -1130, 330, 88, 1.6, .5) + bump(1380, -560, 260, 60, 1.4, 1.2) + bump(860, -820, 170, 26) + bump(1330, 340, 230, 30, 1.5, .3)
    H += bump(-40, -900, 150, 24, 1.7, 1.4) + bump(-1300, 1150, 300, 22)
    H += np.clip(H - 22, 0, None) / 60 * 12 * noise(150, 12, 4)
    shore = np.clip(dl / 130, 0, 1); shore = shore * shore * (3 - 2 * shore); cliff = np.clip(H / 40, 0, 1) # 높은 땅은 물가까지 절벽
    H = np.where(isl, 1.6 + (H - 1.6) * np.maximum(shore, cliff * np.clip(dl / 30, 0, 1)), -np.clip(dw * .12, 0, 14)); H = np.where(isl, nd.gaussian_filter(H, 3), H)
    air = nd.gaussian_filter(raster(AIR).astype(float), 8); H = np.where(isl, H * (1 - air) + 3.2 * air, H)
    return H
H = relief(isl, dl, dw)
Hs = nd.gaussian_filter(H, 7); gz, gx = np.gradient(Hs, S); slope = np.hypot(gx, gz)

# ---- 동네: (이름, 중심, 반지름, 길 방향(도), 작은 블록 간격 a/b, 휘는 정도, 종류)
D = [
 ("다운타운", 90, 330, 330, 52, 72, 118, 0, "tower"), ("미드타운", 0, -180, 420, 8, 78, 150, 0, "tower"), ("올드 마켓", -250, 300, 230, 30, 52, 74, .5, "old"),
 ("메이플 힐", -40, -880, 380, -12, 70, 105, .35, "row"), ("벨포드", 280, -330, 240, 24, 66, 120, .1, "row"), ("노스포인트", 20, -1200, 170, 0, 62, 90, .3, "row"),
 ("이스트 피어", 720, 420, 300, 40, 84, 140, .1, "fact"), ("린던", 800, -420, 330, 24, 72, 125, .15, "mid"), ("캐너리", 1050, 180, 330, 8, 74, 120, .2, "row"),
 ("코럴 하이츠", 1080, -950, 480, 0, 82, 150, 1.0, "sub"), ("이스트 리지", 620, -1330, 300, 15, 78, 140, .7, "sub"),
 ("웨스트게이트", -900, -200, 330, -8, 74, 120, .15, "mid"), ("브릭야드", -860, 180, 250, 20, 66, 112, .15, "row"), ("오크리지", -1050, -900, 480, 0, 84, 150, 1.0, "sub"),
 ("아이언 베이", -900, 860, 320, 28, 110, 170, .1, "fact"), ("밀러 코트", -1270, 600, 330, 0, 82, 150, .8, "sub"), ("코랄 비치", 150, 1160, 420, 6, 62, 95, .1, "beach"), ("에어포트", 1000, 700, 200, 10, 120, 170, 0, "fact"),
]
cx = np.array([d[1] for d in D]); cz = np.array([d[2] for d in D]); cr = np.array([d[3] for d in D])
w = np.stack([np.exp(-(((X + 60 * wob) - a) ** 2 + ((Z + 60 * wob2) - b) ** 2) / (r * r)) for a, b, r in zip(cx, cz, cr)])
dist = w.argmax(0)
def blend(f): return sum(wi * f(d) for wi, d in zip(w ** 2, D)) / ((w ** 2).sum(0) + 1e-9)
curl = blend(lambda d: d[7]); sa = blend(lambda d: d[5]); sb = blend(lambda d: d[6])

# 방향장: cos2t, sin2t
tn = noise(520, 21, 2) * 1.5; tc = np.zeros((N, N)); ts = np.zeros((N, N))
for wi, d in zip(w ** 1.6, D):
    t = np.radians(d[4]) + tn * d[7]; tc += wi * np.cos(2 * t); ts += wi * np.sin(2 * t)
m = np.hypot(tc, ts) + 1e-9; tc /= m; ts /= m
sd = nd.gaussian_filter(np.where(isl, dl, -dw), 9); sz, sx_ = np.gradient(sd, S); sm = np.hypot(sx_, sz) + 1e-9
ct = np.arctan2(sx_ / sm, -sz / sm) # 해안선과 나란히
k = 1.8 * np.exp(-(dl / 85) ** 2); tc += k * np.cos(2 * ct); ts += k * np.sin(2 * ct)
lt = np.arctan2(gx, -gz); k = np.clip((slope - .05) * 16, 0, 2.6) # 비탈에서는 등고선을 따라
tc += k * np.cos(2 * lt); ts += k * np.sin(2 * lt)
tc = nd.gaussian_filter(tc, 3); ts = nd.gaussian_filter(ts, 3); T = np.arctan2(ts, tc) / 2

# ---- 공원과 길이 없는 곳
PARKS = {
 "하버 파크": Polygon(curve([(-190,-560),(-60,-600),(60,-560),(95,-430),(40,-330),(-90,-310),(-190,-370),(-220,-470)], True)),
 "오크리지 숲": Polygon(curve([(-1700,-1300),(-1430,-1250),(-1280,-1080),(-1250,-880),(-1330,-650),(-1480,-560),(-1700,-600)], True)),
 "코럴 산": Polygon(curve([(960,-1330),(1150,-1380),(1370,-1290),(1440,-1080),(1310,-960),(1140,-960),(980,-1080)], True)),
 "리지 숲": Polygon(curve([(1310,-700),(1700,-760),(1700,-330),(1440,-330),(1300,-470)], True)),
 "등대 섬": land["isle"], "밀러 언덕": Polygon(curve([(-1700,80),(-1400,100),(-1300,230),(-1360,400),(-1700,440)], True)),
 "놀이공원": Polygon(curve([(330,1168),(450,1198),(560,1246),(545,1318),(410,1288),(300,1252)], True)),
 "시티 칼리지": Polygon(curve([(1180,20),(1330,0),(1390,110),(1320,220),(1190,190)], True)),
}
PARKS = {k: v if k in ("놀이공원", "등대 섬") else Polygon(rough(np.array(v.exterior.coords), 55)).buffer(0) for k, v in PARKS.items()}
nogo = unary_union(list(PARKS.values()) + [AIR]); NOGO = raster(nogo)

# ---- 손으로 놓는 큰 길: 고속도로, 다리, 비스듬한 대로
HW = {
 "루프 고속도로 서": [(-760,-1500),(-800,-1240),(-850,-980),(-800,-740),(-870,-500),(-1010,-300),(-1050,-60),(-990,190),(-1090,400),(-1130,620),(-1060,830),(-1130,1060),(-1240,1270),(-1290,1500)],
 "루프 고속도로 동": [(560,-1500),(620,-1240),(690,-1010),(800,-790),(930,-600),(1010,-380),(1140,-200),(1150,20),(1080,190),(1010,310),(1030,420),(1160,460),(1330,425),(1500,390)],
 "횡단 고속도로": [(-1010,-300),(-880,-330),(-720,-300),(-560,-270),(-400,-265),(-200,-255),(-20,-245),(180,-265),(380,-300),(560,-345),(740,-420),(930,-600)],
}
BR = { # 다리: 양끝
 "노스 브리지": [(-640,-1010),(-560,-1000),(-300,-985),(-190,-970)], "린던 브리지": [(300,-560),(390,-575),(620,-640),(720,-670)], "베이 브리지": [(-800,120),(-700,125),(-440,150),(-330,170)],
 "피어 브리지": [(230,180),(330,165),(620,190),(740,215)], "비치 브리지": [(20,560),(35,700),(60,1040),(70,1130)], "하이츠 브리지": [(130,-1090),(205,-1100),(430,-1110),(560,-1130)],
 "인렛 브리지": [(860,-330),(890,-170),(900,0),(910,110)], "사우스 브리지": [(-880,980),(-690,1010),(-400,1150),(-290,1160)],
}
MAIN = {
 "브로드 애비뉴": [(-150,-1200),(-120,-1000),(-190,-800),(-250,-640),(-240,-450),(-130,-270),(-20,-60),(90,120),(160,300),(170,470)],
 "마켓 스트리트": [(-440,60),(-280,130),(-90,250),(90,380),(230,330)],
 "오크리지 로드": [(-640,-1010),(-770,-1040),(-930,-1130),(-1090,-1230),(-1220,-1330),(-1330,-1500)], "밸리 로드": [(-870,-500),(-1010,-560),(-1150,-640),(-1240,-540),(-1320,-420),(-1500,-380)],
 "코럴 드라이브": [(720,-670),(860,-700),(1000,-810),(1130,-890),(1260,-870),(1400,-900),(1500,-960)],
 "비치 불러바드": [(-370,1180),(-150,1150),(70,1140),(250,1140),(350,1140),(460,1170),(560,1212),(620,1248)], "랜즈 엔드": [(620,1248),(700,1298),(748,1352),(700,1374),(630,1338),(610,1290),(620,1248)],
 "공항로": [(1290,470),(1190,540),(1080,572),(952,596),(860,540)],
}
# 고속도로도 바깥으로 나가지 않는다: 북쪽 바다를 건너 하나로 잇고, 두 끝은 해안도로로 내려온다
LOOP = [(-1312,1420),(-1240,1270),(-1130,1060),(-1060,830),(-1130,620),(-1090,400),(-990,190),(-1050,-60),(-1010,-300),(-870,-500),(-800,-740),(-850,-980),(-820,-1160),(-740,-1320),(-600,-1420),(-400,-1446),(-100,-1450),(200,-1446),(420,-1400),(560,-1290),(650,-1150),(690,-1010),(800,-790),(930,-600),(1010,-380),(1140,-200),(1150,20),(1080,190),(1010,310),(1030,420),(1160,464),(1330,441),(1480,431)]
P = lambda pts, st=8: LineString(curve(pts, False, st))
fixed = []; bridge = []; high = []
for n, p in HW.items(): high.append((n, P(p)))
for n, p in BR.items(): bridge.append((n, P(p)))
for n, p in MAIN.items(): fixed.append((n, P(p)))

class Net:
    """한 방향 가족의 길들. 같은 방향끼리 너무 가깝지 않게"""
    def __init__(s): s.pts = []; s.tree = None; s.new = 0
    def add(s, line): s.pts += [line.interpolate(q).coords[0] for q in np.arange(0, line.length + .1, 8)]; s.tree = cKDTree(s.pts)
    def d(s, x, z): return s.tree.query((x, z))[0] if s.tree else 1e9

def at(A, x, z): i = int(round((z + R) / S)); j = int(round((x + R) / S)); return A[min(max(i, 0), N - 1), min(max(j, 0), N - 1)]
def ang(x, z, minor): return at(T, x, z) + (math.pi / 2 if minor else 0)
def free(x, z, edge): return abs(x) < R and abs(z) < R and at(dl, x, z) > edge and not at(NOGO, x, z) and at(slope, x, z) < .5

def trace(x, z, minor, net, sep, edge, other=None, lim=1400, st=8):
    side = []
    for sg in (1, -1):
        px, pz = x, z; a = ang(x, z, minor); dx, dz = sg * math.cos(a), sg * math.sin(a); out = []; L = 0
        while L < lim:
            a = ang(px + dx * st / 2, pz + dz * st / 2, minor); ux, uz = math.cos(a), math.sin(a)
            if ux * dx + uz * dz < 0: ux, uz = -ux, -uz
            if ux * dx + uz * dz < .8: break
            dx, dz = ux, uz; px += dx * st; pz += dz * st; L += st
            if not free(px, pz, edge): break
            out.append((px, pz))
            if net.d(px, pz) < sep(px, pz) * .55: break
        side.append(out)
    return side[1][::-1] + [(x, z)] + side[0]

def grow(lines, sepA, sepB, edge, minlen, inside, tries):
    nets = [Net(), Net()]
    for l in lines: # 이미 있는 길은 방향이 맞는 가족에 넣는다
        for q in np.arange(0, l.length, 8):
            p = l.interpolate(q).coords[0]; e = l.interpolate(min(q + 8, l.length)).coords[0]; b = math.atan2(e[1] - p[1], e[0] - p[0]); nets[0 if abs(math.cos(b - ang(*p, False))) > .7 else 1].pts.append(p)
    for n in nets: n.tree = cKDTree(n.pts) if n.pts else None
    out = []
    ys, xs = np.nonzero((dl > edge + 4) & ~NOGO & inside); idx = nr.permutation(len(ys))[:tries]
    for fam in (0, 1):
        sep = (lambda x, z: at(sepA, x, z)) if fam == 0 else (lambda x, z: at(sepB, x, z)); q = []
        for i in idx:
            q.append((ax[xs[i]], ax[ys[i]]))
            while q: # 방금 그린 길 옆에 나란히 다음 길을 놓는다
                x, z = q.pop()
                if not free(x, z, edge) or not at(inside, x, z) or nets[fam].d(x, z) < sep(x, z) * .97: continue
                p = trace(x, z, fam == 1, nets[fam], sep, edge)
                if len(p) * 8 < minlen: continue
                l = LineString(p).simplify(.6); nets[fam].add(l); out.append(l)
                for t in np.arange(0, l.length, 24):
                    c = l.interpolate(t); a = ang(c.x, c.y, fam == 1) + math.pi / 2; s = sep(c.x, c.y)
                    for g in (1.0, -1.0): q.append((c.x + math.cos(a) * s * g, c.y + math.sin(a) * s * g))
    return out

def join(lines, solid, reach):
    """끊긴 끝은 앞에 있는 길까지 잇고, 이을 곳이 없으면 마지막 교차로까지 자른다"""
    from shapely import STRtree
    allv = lines + solid; tree = STRtree(allv); out = []
    for i, l in enumerate(lines):
        c = list(l.coords)
        for end in (0, 1):
            if end == 0: c.reverse()
            if len(c) < 2: break
            (x0, z0), (x1, z1) = c[-2], c[-1]; d = math.hypot(x1 - x0, z1 - z0) or 1; ux, uz = (x1 - x0) / d, (z1 - z0) / d; best = None
            for da in (0, .3, -.3, .6, -.6):
                vx, vz = ux * math.cos(da) - uz * math.sin(da), ux * math.sin(da) + uz * math.cos(da); r = LineString([(x1 + vx * .5, z1 + vz * .5), (x1 + vx * reach, z1 + vz * reach)])
                for j in tree.query(r):
                    if j == i: continue
                    k = r.intersection(allv[j])
                    if k.is_empty: continue
                    k = min((g for g in getattr(k, "geoms", [k])), key=lambda g: g.distance(Point(x1, z1))); k = k.centroid; dd = k.distance(Point(x1, z1)) * (1 + abs(da))
                    if not best or dd < best[0]: best = (dd, vx, vz, k)
            if best and all(free(x1 + (best[3].x - x1) * q, z1 + (best[3].y - z1) * q, 6) for q in (.3, .6, .9)): c.append((best[3].x + best[1] * .5, best[3].y + best[2] * .5))
            if end == 0: c.reverse()
        out.append(LineString(c))
    return out

def graph(lines): # 선들을 교차로에서 나눈다
    u = unary_union(lines); return [g for g in getattr(u, "geoms", [u]) if g.length > .05]

def clean(segs, keep, stub):
    """막다른 짧은 길을 지운다"""
    for _ in range(6):
        deg = {}; key = lambda p: (round(p[0], 1), round(p[1], 1))
        for s in segs:
            for e in (s.coords[0], s.coords[-1]): deg[key(e)] = deg.get(key(e), 0) + 1
        n = [s for s in segs if not ((deg[key(s.coords[0])] == 1 or deg[key(s.coords[-1])] == 1) and s.length < stub and not keep(s))]
        if len(n) == len(segs): break
        segs = n
    return segs

def to_island(hand, big, small):
    """바깥 해안을 SHORE로 바꾸고 길을 그 안에서 자른다. 해안 46m 안쪽으로 해안도로를 놓는다"""
    global ALL, isl, dl, dw, who, H, land, high, RING
    core = Polygon([(-900,-1310),(-1200,-1080),(-1280,-900),(-1280,400),(-1130,480),(-1130,860),(-1290,930),(-1230,1060),(-830,1060),(-700,1330),(1310,1330),(1310,30),(1160,0),(1160,-420),(1310,-500),(1310,-1100),(1180,-1260),(1060,-1310)]).union(Polygon([(0, 478), (R, 478), (R, R), (0, R)]))
    limit = Polygon([(-1468, -1468), (1468, -1468), (1468, 1468), (-1468, 1468)])
    for k in ("west", "east"): land[k] = Polygon(rough(curve(SHORE[k], True), 24)).buffer(0).intersection(limit)
    land["east"] = land["east"].union(Polygon([(1300, 490), (1450, 490), (1450, 1050), (1300, 1050)]).buffer(8))
    land = {k: max(getattr(v, "geoms", [v]), key=lambda q: q.area) for k, v in land.items()}
    ring = []; keep = core
    for k in ("west", "east"):
        inner = land[k].buffer(-46).buffer(-40).buffer(40); keep = keep.union(inner.buffer(2))
        for g in getattr(inner, "geoms", [inner]):
            q = LineString(g.exterior.coords).difference(core); from shapely.ops import linemerge
            q = linemerge(q) if q.geom_type != "LineString" else q; ring += [l.simplify(.6) for l in getattr(q, "geoms", [q]) if l.length > 200]
    keep = keep.intersection(limit); rb = unary_union(ring)
    cut = lambda L, near: [g for l in L for h in [l.intersection(keep)] for g in getattr(h, "geoms", [h]) if g.geom_type == "LineString" and g.length > 4 and not (g.intersection(rb.buffer(near)).length > g.length * .6)]
    small = cut(small, 34); big = cut(big, 24); hand = cut(hand, 14) + [P([(1445, 462), (1412, 474), (1384, 489), (1330, 488), (1290, 470)])]
    thin = lambda L, d: [g for l in L for h in [l.difference(rb.buffer(d)) if l.intersection(rb.buffer(d)).length > d * 2.6 else l] for g in getattr(h, "geoms", [h]) if g.length > 4]
    small = thin(small, 32); big = thin(big, 48)
    l = P(LOOP); x = [l.project(Point(p)) for p in (g.centroid.coords[0] for g in getattr(l.intersection(rb), "geoms", [l.intersection(rb)]))]; hw = [substring(l, min(x), max(x))]
    hw.append(P(HW["횡단 고속도로"])); high = [("루프 고속도로", hw[0]), ("횡단 고속도로", hw[1])]
    ALL = unary_union(list(land.values())); isl = raster(ALL); dl = nd.distance_transform_edt(isl) * S; dw = nd.distance_transform_edt(~isl) * S; who = {k: raster(p) for k, p in land.items()}; H = relief(isl, dl, dw)
    ring = join(ring, big + small + hand, 160); RING = unary_union(ring).buffer(18); return hand + ring, big, small, hw

def build():
    city = np.zeros((N, N), bool)
    for i, d in enumerate(D): city |= (dist == i) & (w[i] > .16)
    city &= isl; hand = [l for _, l in fixed + bridge]; hwl = [l for _, l in high]
    onland = [l.intersection(ALL.buffer(-4)) for l in hand + hwl]; onl = [g for l in onland for g in getattr(l, "geoms", [l]) if g.length > 10]
    big = grow(onl, np.full((N, N), 250.0), np.full((N, N), 330.0), 22, 260, city, 500); big = join(big, hand + hwl, 260)
    small = grow(onl + big, sa, sb, 20, 70, city, 6000); small = join(small, big + hand + hwl, 95)
    hand = join(hand, big + small, 130); big = join(big, hand + small, 90) # 다리와 큰길 끝도 가까운 길에 잇는다
    hand, big, small, hwl = to_island(hand, big, small)
    segs = graph(hand + big + small + hwl); mainu = unary_union(hand + big).buffer(1.2); hu = unary_union(hwl).buffer(1.0); bu = unary_union([l for _, l in bridge]).buffer(1.0)
    keep = lambda s: hu.contains(s)
    segs = clean(segs, keep, 130)
    kind = ["hw" if hu.contains(s) else "bridge" if bu.contains(s) and not ALL.buffer(-3).contains(s) else "main" if mainu.contains(s) else "st" for s in segs]
    return segs, kind, city

if __name__ == "__main__":
    import time; t0 = time.time(); segs, kind, city = build()
    L = {k: round(sum(s.length for s, q in zip(segs, kind) if q == k) / 1000, 1) for k in set(kind)}; print("길 km", L, "조각", len(segs), "땅 km2", round(isl.sum() * S * S / 1e6, 2), "높이", H.min().round(), H.max().round(), "%.0f초" % (time.time() - t0))
    import planpic; planpic.draw(sys.argv[1] if len(sys.argv) > 1 else "/tmp/plan.png", segs, kind, city)
