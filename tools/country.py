"""가로세로 10km 큰 섬의 설계: python3 tools/country.py [그림.png]
도시(plan.py)는 남쪽에 그대로 두고 북쪽과 양옆으로 산, 숲, 호수, 들판, 황무지, 작은 도시와 마을을 잇는다.
길은 두 곳 사이에서 비탈과 물을 피해 가장 덜 힘든 자리를 찾아 놓는다 (route)."""
import sys, os, math, random
import numpy as np
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union

X0, Z0, W = -5000, -7800, 10000; S = 10; N = W // S + 1 # 창의 왼쪽 위와 크기
ax, az = np.linspace(X0, X0 + W, N), np.linspace(Z0, Z0 + W, N); X, Z = np.meshgrid(ax, az)
def noise(scale, seed, oct=5):
    r = np.random.default_rng(seed); o = np.zeros((N, N)); a = 1; t = 0
    for k in range(oct):
        n = max(4, int(W / scale * 2 ** k) + 4); g = r.standard_normal((n, n)); u = np.linspace(1, n - 3, N)
        o += a * nd.map_coordinates(g, np.meshgrid(u, u, indexing="ij"), order=3); t += a; a *= .5
    return o / t
def curve(pts, closed=False, step=20):
    p = np.array(pts, float); n = len(p); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]) if closed else (p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)])
        m = max(2, int(np.hypot(*(c - b)) / step))
        for q in range(m): t = q / m; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(p[-1])
    return np.array(out)
def raster(poly):
    from PIL import Image, ImageDraw
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); pt = lambda c: [((x - X0) / S, (z - Z0) / S) for x, z in c]
    for g in getattr(poly, "geoms", [poly]):
        if g.is_empty or g.geom_type != "Polygon": continue
        d.polygon(pt(g.exterior.coords), fill=1)
        for h in g.interiors: d.polygon(pt(h.coords), fill=0)
    return np.array(im, bool)
def samp(A, x, z): return nd.map_coordinates(A, [(np.atleast_1d(z) - Z0) / S, (np.atleast_1d(x) - X0) / S], order=1, mode="nearest")

import json, zlib
CDIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "city") # bake.py가 구운 도시
def cbin(n, t): return np.frombuffer(zlib.decompress(open(f"{CDIR}/{n}.bin", "rb").read()), t)
CJ = json.load(open(f"{CDIR}/world.json")); CH5 = cbin("height", "<f4").reshape(781, 781)[90:691, 90:691] # 도시의 땅 높이: 5m 칸, -1500~1500
CITY = [(e["k"], LineString(np.array(e["p"]).reshape(-1, 2))) for e in CJ["edges"]]
def embed(A, fill): o = np.full((N, N), fill, A.dtype); j, i = int((-1500 - Z0) / S), int((-1500 - X0) / S); a = A[::S // 5, ::S // 5]; o[j:j + a.shape[0], i:i + a.shape[1]] = a; return o
cH = embed(CH5, np.float32(-14)).astype(float); cis = cH > 0

# ---- 해안선. 도시의 서쪽 섬과 동쪽 섬 바깥이 육지로 이어지고, 두 강은 북쪽 만에서 만난다
COAST = [(-1300,300),(-1460,380),(-1620,300),(-1760,40),(-1930,-180),(-2140,-260),(-2330,-160),(-2440,60),(-2520,360),(-2620,700),(-2800,960),(-3060,1090),(-3340,1060),(-3570,860),(-3680,560),(-3650,240),(-3540,-60),(-3560,-340),(-3760,-540),(-4060,-620),(-4260,-820),(-4300,-1100),(-4120,-1330),(-3780,-1420),(-3420,-1440),(-3150,-1580),(-3060,-1820),(-3190,-2060),(-3480,-2170),(-3760,-2230),(-4020,-2380),(-4330,-2420),(-4600,-2600),
 (-4740,-2900),(-4660,-3230),(-4400,-3460),(-4120,-3640),(-4080,-3900),(-4280,-4150),(-4500,-4450),(-4520,-4800),(-4340,-5110),(-4050,-5330),(-3880,-5580),(-3900,-5880),(-3780,-6180),(-3500,-6420),(-3240,-6440),(-3060,-6280),(-2900,-6480),(-2820,-6780),(-2600,-7050),(-2280,-7180),(-1960,-7060),(-1780,-6760),(-1660,-6420),(-1440,-6140),(-1140,-6010),(-820,-6080),
 (-560,-6010),(-330,-6060),(-140,-6260),(0,-6420),(130,-6560),(120,-6860),(230,-7160),(480,-7380),(800,-7440),(1120,-7330),(1330,-7070),(1400,-6780),(1520,-6500),(1740,-6320),(2010,-6330),(2200,-6520),(2320,-6800),(2560,-6990),(2860,-6960),(3130,-6760),(3380,-6500),(3680,-6320),(3900,-6060),(3960,-5720),(3880,-5420),(3960,-5150),(4220,-4960),(4520,-4830),(4740,-4570),(4720,-4260),(4480,-4050),
 (4180,-3930),(3900,-3740),(3680,-3480),(3540,-3180),(3560,-2880),(3740,-2650),(4040,-2540),(4380,-2480),(4640,-2280),(4720,-1980),(4580,-1700),(4300,-1500),(4080,-1290),(3980,-1040),(3780,-860),(3600,-660),(3700,-470),(3950,-420),(4200,-320),(4420,-60),(4460,280),(4300,560),(4020,720),(3800,900),(3700,1200),(3520,1520),(3230,1720),(2930,1680),(2760,1450),(2800,1160),(2900,880),(2860,560),(2700,280),(2500,60),(2280,-60),(2060,20),(1900,90),
 (1760,10),(1640,-80),(1480,-20),(1300,-60),(1300,-1300),(620,-1330),(480,-1420),(440,-1580),(470,-1800),(400,-2040),(240,-2230),(60,-2330),(-160,-2290),(-370,-2130),(-520,-1920),(-560,-1700),(-640,-1500),(-760,-1360),(-1300,-1200)]
w1, w2 = noise(560, 43), noise(560, 44)
cz_ = np.exp(-((np.maximum(np.abs(X) - 1500, 0) ** 2 + np.maximum(np.abs(Z) - 1500, 0) ** 2) / 160 ** 2)) # 도시 가까이에서는 흔들지 않는다
def rough(p, amp):
    k = amp * (1 - samp(cz_, p[:, 0], p[:, 1])); q = p.copy(); q[:, 0] += k * samp(w1, p[:, 0], p[:, 1]); q[:, 1] += k * samp(w2, p[:, 0], p[:, 1]); return q
blob = lambda p, amp=60: Polygon(rough(curve(p, True), amp)).buffer(0)
LAKE = {"미러 호": blob([(-420,-3980),(-160,-4220),(240,-4330),(660,-4260),(930,-4040),(900,-3760),(640,-3560),(280,-3600),(60,-3480),(-200,-3560),(-430,-3730)], 90),
 "이글 호": blob([(-3020,-3150),(-2820,-3300),(-2600,-3260),(-2560,-3060),(-2740,-2930),(-2960,-2960)], 50), "소금 호": blob([(2900,-5850),(3180,-5960),(3420,-5840),(3400,-5640),(3130,-5560),(2920,-5660)], 60)}
RIV = [([(60,-2280),(130,-2520),(20,-2780),(90,-3040),(230,-3280),(240,-3600)], 38), ([(900,-3900),(1250,-3860),(1560,-3640),(1900,-3560),(2260,-3380),(2700,-3300),(3120,-3080),(3500,-3100),(3800,-3080)], 24),
 ([(-2580,-3080),(-2240,-2960),(-1950,-2700),(-1580,-2620),(-1230,-2440),(-900,-2380),(-560,-2200),(-300,-2160)], 18), ([(-100,-4200),(-160,-4600),(-40,-5000),(-180,-5420),(-60,-5800),(-60,-6050),(-60,-6300),(-160,-6520)], 22)]
RIVER = unary_union([LineString(rough(curve(p), 60)).buffer(w) for p, w in RIV])
ISLES = [blob(p, 40) for p in ([(-280,-3860),(-130,-3930),(10,-3860),(-60,-3760),(-220,-3770)], [(-4760,60),(-4480,-120),(-4200,40),(-4160,360),(-4380,640),(-4680,560)], [(-3950,1300),(-3760,1240),(-3700,1400),(-3860,1520)], [(1980,1250),(2230,1080),(2420,1260),(2360,1560),(2080,1600)], [(4560,1000),(4780,880),(4860,1180),(4680,1400)], [(4180,1500),(4330,1420),(4420,1560),(4270,1660)], [(-2020,560),(-1860,480),(-1760,640),(-1900,780)], [(-1240,-6900),(-1000,-7040),(-740,-6920),(-820,-6680),(-1100,-6640)], [(-1500,-7440),(-1330,-7480),(-1300,-7340),(-1440,-7290)], [(1800,-7280),(1980,-7360),(2080,-7220),(1920,-7120)], [(4200,-3260),(4420,-3380),(4560,-3180),(4380,-3010)], [(-4180,-1880),(-3960,-1950),(-3860,-1800),(-4040,-1700)], [(4340,-6200),(4560,-6320),(4660,-6080),(4460,-5960)])]
body = blob(COAST, 85); body = max(getattr(body, "geoms", [body]), key=lambda g: g.area)
SHORE = blob([(1290,420),(1540,330),(1700,520),(1640,780),(1790,1010),(1720,1290),(1500,1400),(1420,1600),(1130,1560),(960,1440),(1000,1200),(1250,1100)], 50) # 공항의 곧은 바닷가를 감싸는 풀밭과 갯벌
LAND = unary_union([SHORE, body.difference(unary_union(list(LAKE.values()))).difference(RIVER), *ISLES]); isl = raster(LAND) | cis
dl = nd.distance_transform_edt(isl) * S; dw = nd.distance_transform_edt(~isl) * S

# ---- 높이
def bump(x, z, r, h, sx=1.0, ang=0.0):
    c, s = math.cos(ang), math.sin(ang); u = (X + 90 * w1 - x) * c + (Z + 90 * w2 - z) * s; v = -(X + 90 * w1 - x) * s + (Z + 90 * w2 - z) * c; return h * np.exp(-((u / (r * sx)) ** 2 + (v / r) ** 2))
RED = nd.gaussian_filter(raster(blob([(1500,-6400),(2200,-6700),(3000,-6500),(3700,-6100),(3900,-5400),(4200,-4800),(3900,-4200),(3100,-4150),(2400,-4400),(1900,-4900),(1500,-5500)])).astype(float), 14) # 황무지
def relief():
    H = 14 + 13 * np.clip(noise(1300, 51, 4) + .7, 0, 2.2)
    M = bump(-2350, -4650, 720, 270, 1.9, -.75) + bump(-2100, -4500, 330, 120, 1.3, .3) + bump(-3300, -5350, 560, 170, 1.6, .5) + bump(-1500, -5500, 520, 150, 1.5, -.4) + bump(-3500, -3950, 460, 120, 1.4, 1.2) + bump(-1350, -3750, 420, 90, 1.4, .9)
    ridge = np.clip(1 - np.abs(noise(900, 53, 5)) * 1.7, 0, 1); H += M * (.62 + .5 * ridge) + np.clip(M / 160, 0, 1) * 26 * noise(300, 54, 4)
    H += (bump(-3300, -1300, 480, 95, 1.7, 1.2) + bump(-2500, -300, 420, 44, 1.6, .4)) * (.8 + .4 * ridge) + bump(1500, -2700, 420, 46, 1.6, .5) + bump(3500, 450, 360, 52, 1.3, .6) + bump(1100, -5200, 420, 62, 1.5, 1.0)
    m = noise(620, 57, 4) + .1; mesa = np.clip((m - .12) / .1, 0, 1) * 42 + np.clip((m - .42) / .08, 0, 1) * 40; H += RED * nd.gaussian_filter(mesa, 1.2) # 꼭대기가 평평한 붉은 바위산
    sh = np.clip(dl / 260, 0, 1); sh = sh * sh * (3 - 2 * sh); cl = np.clip((H - 40) / 70, 0, 1); H = 1.6 + (H - 1.6) * np.maximum(sh, cl * np.clip(dl / 60, 0, 1))
    # 도시와 만나는 자리: 도시 가장자리의 높이에서 출발해 천천히 시골 땅으로 넘어간다
    ins = nd.distance_transform_edt(cis) * S > 70; d, ix = nd.distance_transform_edt(~ins, return_indices=True); e = nd.gaussian_filter(cH[ix[0], ix[1]], 5); k = np.clip(d * S / 700, 0, 1); k = k * k * (3 - 2 * k); H = np.where(cis & (dl < 300) | ins, cH, 0) * 0 + (e * (1 - k) + H * k)
    keep = np.clip((nd.distance_transform_edt(cis) * S - 40) / 60, 0, 1); keep = np.where(cis & (nd.distance_transform_edt(~(isl & ~cis)) * S > 120), 1, keep); H = H * (1 - keep) + cH * keep
    return np.where(isl, nd.gaussian_filter(H, .8), -np.clip(dw * .12, 0, 14))
H = relief(); gz, gx = np.gradient(nd.gaussian_filter(H, 2), S); slope = np.hypot(gx, gz)

# ---- 길 찾기: 비탈을 비스듬히 오르고 물은 짧게 건넌다
Q = 3; n_ = (N - 1) // Q + 1; hq = nd.gaussian_filter(H, 1.5)[::Q, ::Q]; wq = ~isl[::Q, ::Q]; cq = nd.binary_dilation(cis, iterations=2)[::Q, ::Q]; dq = np.minimum(dl, 200)[::Q, ::Q]; lk = raster(unary_union(list(LAKE.values())))[::Q, ::Q]
STEP = [(a, b) for a in range(-3, 4) for b in range(-3, 4) if (a, b) != (0, 0) and math.gcd(a, b) == 1]
idx = np.arange(n_ * n_).reshape(n_, n_); used = np.zeros((n_, n_), bool); GI, GJ, GL, GC = [], [], [], []
for a, b in STEP:
    A = idx[max(0, -a):n_ - max(0, a), max(0, -b):n_ - max(0, b)]; B = idx[max(0, a):n_ - max(0, -a), max(0, b):n_ - max(0, -b)]; L = math.hypot(a, b) * S * Q; g = np.abs(hq.flat[A] - hq.flat[B]) / L
    m = idx[0:1, 0:1]; mid = ((A + B) // 2); wt = wq.flat[A] | wq.flat[B]; c = L * (1 + (g / .07) ** 2 + np.where(g > .16, 60 * (g - .16) / .1, 0)); c = np.where(wt, L * 7, c) + np.where(cq.flat[A] | cq.flat[B], L * 9, 0) + np.where(~wt & (dq.flat[B] < 70), L * .8, 0) + np.where(lk.flat[A], L * 20, 0)
    GI.append(A.ravel()); GJ.append(B.ravel()); GC.append(c.ravel())
GI, GJ, GC = map(np.concatenate, (GI, GJ, GC))
def cell(p): return int(np.clip(round((p[1] - Z0) / S / Q), 0, n_ - 1)) * n_ + int(np.clip(round((p[0] - X0) / S / Q), 0, n_ - 1))
RAW = []
def route(pts, hw=False):
    u = nd.binary_dilation(used, iterations=1).ravel(); near = nd.binary_dilation(used, iterations=6).ravel() & ~u; w = GC * np.where(u[GI] & u[GJ], .35, np.where(near[GJ], 1.5, 1)) if not hw else GC * np.where(near[GJ] | u[GJ], 1.6, 1)
    g = coo_matrix((w, (GI, GJ)), (n_ * n_, n_ * n_)).tocsr(); out = []
    for a, b in zip(pts, pts[1:]):
        _, pr = dijkstra(g, indices=cell(a), return_predecessors=True); c = cell(b); r = [c]
        while c != cell(a) and pr[c] >= 0: c = pr[c]; r.append(c)
        out += r[::-1][1 if out else 0:]
    used.flat[out] = True; RAW.append(out); p = np.array([(X0 + (c % n_) * S * Q, Z0 + (c // n_) * S * Q) for c in out], float); p[0] = pts[0]; p[-1] = pts[-1]
    q = LineString(p); q = np.array([q.interpolate(t, True).coords[0] for t in np.linspace(0, 1, max(3, int(q.length / 20)))])
    for _ in range(10 if hw else 4): q[1:-1] = q[1:-1] * .5 + (q[:-2] + q[2:]) * .25
    return LineString(q)
TOWN = { # 이름: 가운데, 방향, 칸 수, 칸 크기
 "포트 그레이슨": (620, -6720, 8, 13, 7, 88, 66), "윌로 크로싱": (1500, -3230, 14, 7, 4, 82, 62), "파인 갭": (-1480, -3130, -14, 5, 3, 78, 60), "솔트 하버": (3950, -120, 74, 6, 3, 74, 62), "더스티 플랫": (2780, -4960, 4, 6, 4, 90, 70), "실버 크릭": (-3480, -2620, 40, 5, 3, 74, 60),
 "이글 포인트": (-3170, 480, -8, 5, 3, 84, 64), "헤이필드": (2950, -1750, -6, 5, 3, 92, 74), "콜드 하버": (-3330, -6190, 20, 4, 2, 76, 60), "레이크사이드": (-620, -4060, 64, 4, 2, 76, 60),
 # 도시가 뚝 끊겨 네모나 보이지 않게, 시내와 시골 사이에 번져 나간 동네들
 "애시우드": (-1650, -700, 97, 12, 5, 98, 80), "노스게이트": (-1330, -1640, 6, 9, 5, 100, 76), "이스트브룩": (1290, -1650, -7, 10, 5, 98, 78), "버치 레인": (1665, -780, 83, 11, 5, 98, 80)}
SUB = ("애시우드", "노스게이트", "이스트브룩", "버치 레인")
def town(nm):
    """휘어진 마을 길: 격자를 부드럽게 비틀고 가장자리를 들쭉날쭉하게 뺀다"""
    x, z, a, n, m, u, v = TOWN[nm]; c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); r = random.Random(sum(map(ord, nm))); ph = r.uniform(0, 6); sub = nm in SUB; wv = 2.3 if sub else 1 # 도시 바깥 동네는 길이 더 크게 휘고 자주 끊긴다
    def q(i, j):
        e = (i - n / 2) * u; g = (j - m / 2) * v; g += 26 * wv * math.sin(e / (105 * wv) + ph) + e * e / (2200 * wv); e += 16 * wv * math.sin(g / (70 * wv) + ph * 2); return (x + e * c - g * s, z + e * s + g * c)
    lo = [max(0, int(round(abs(j - m / 2) / m * n * .45 * r.uniform(.3, 1.4)))) for j in range(m + 1)]; hi = [n - max(0, int(round(abs(j - m / 2) / m * n * .45 * r.uniform(.3, 1.4)))) for j in range(m + 1)]
    out = [LineString([q(i / 6, j) for i in range(lo[j] * 6, hi[j] * 6 + 1)]) for j in range(m + 1)]
    for i in range(n + 1):
        k = [j for j in range(m + 1) if lo[j] <= i <= hi[j]]; out += [LineString([q(i, j0 / 6) for j0 in range(a_ * 6, b_ * 6 + 1)]) for a_, b_ in zip(k, k[1:]) if b_ - a_ < 2 and (r.random() < (.58 if sub else .9) or i % 3 == 0 and not sub or i in (0, n))]
    return [g for l in out for h in [l.intersection(LAND.buffer(-22))] for g in getattr(h, "geoms", [h]) if g.geom_type == "LineString" and g.length > 30]
T = {k: v[:2] for k, v in TOWN.items()}
HWY = [route([(-745, -1330), (-800, -2050), (-900, -3300), (-760, -4700), (-600, -5900), (330, -6480)], True), route([(330, -6480), (1500, -6100), (2150, -5200), (2160, -4200), (2150, -3000), (1450, -2450), (660, -1850), (610, -1260)], True)]
MAINS = [route(p) for p in ( # 해안을 따라 도는 큰길, 그다음 가운데를 잇는 길
 [(-1440, -300), (-1850, -330), (-2150, -430), (-2700, 150), (-3050, 500), T["이글 포인트"], (-3400, -450), (-3950, -900), (-3500, -1250), (-2850, -1600), (-2900, -2150), T["실버 크릭"], (-4400, -2750), (-4300, -3200), (-3850, -3700), (-4250, -4600), (-3750, -5500), (-3550, -6150), T["콜드 하버"], (-2450, -6750), (-2050, -6500), (-1650, -5950), (-900, -5800), (-350, -5850), (250, -6350), T["포트 그레이슨"]],
 [T["포트 그레이슨"], (1250, -6450), (1750, -6050), (2400, -6500), (2850, -6700), (3600, -6100), (3750, -5400), (4450, -4600), (3800, -4000), (3350, -3500), (3300, -2800), (3900, -2350), (4450, -2050), (3850, -1300), (3400, -700), T["솔트 하버"], (4150, 200), (3600, 700), (3250, 1450), (3050, 800), (2700, -50), (2050, -250), (1440, -350)],
 [(-1380, -1000), T["애시우드"], (-2150, -1450), (-2600, -1750), (-2900, -2150)], [T["실버 크릭"], (-3150, -3300), (-2700, -3500), (-2050, -3150), T["파인 갭"], (-900, -3000), (-100, -3150), (700, -3200), T["윌로 크로싱"], (2150, -3050), (2800, -2800), (3300, -2800)],
 [(1430, -1150), (2100, -1500), T["헤이필드"], (3850, -1300)], [(1440, -650), T["버치 레인"], (2300, -700), (3100, -500), T["솔트 하버"]], [T["헤이필드"], (3000, -2700), (2900, -3700), T["더스티 플랫"], (2700, -5900), (2500, -6800)], [T["더스티 플랫"], (3500, -4800), (4450, -4600)], [T["더스티 플랫"], (2160, -5000), (1200, -4600), (500, -4500), (-300, -4500), T["레이크사이드"]],
 [T["파인 갭"], (-1200, -3900), T["레이크사이드"]], [T["윌로 크로싱"], (1250, -4100), (1200, -4600), (1000, -5600), T["포트 그레이슨"]], [T["파인 갭"], (-1750, -3950), (-2020, -4520), (-2280, -4700)], [(-2020, -4520), (-1850, -5250), (-2150, -5900), T["콜드 하버"]], [T["헤이필드"], (3050, -700), (3050, 300)], [(-1370, -650), T["애시우드"]], [(1390, -850), T["버치 레인"]], [(1180, -1390), T["이스트브룩"]], [(-1240, -1310), T["노스게이트"]], [(-1000, -1430), T["노스게이트"], (-1500, -2200), T["파인 갭"]], [(800, -1420), T["이스트브룩"], (1150, -2300), T["윌로 크로싱"]], [(-3400, -450), (-2700, -900), (-2000, -1500)])]
def minor():
    """들판과 숲의 작은 길: 큰길에서 떨어진 자리들을 큰길까지 잇는다"""
    r = random.Random(9); out = []; pts = []
    for _ in range(4000):
        x, z = r.uniform(X0, X0 + W), r.uniform(Z0, Z0 + W); d = nd.distance_transform_edt(~used) if not len(out) % 6 and not pts else None
        if abs(x) < 1700 and abs(z) < 1650 or samp(dl, x, z)[0] < 130 or samp(slope, x, z)[0] > .3 or any(math.hypot(x - a, z - b) < 430 for a, b in pts): continue
        pts.append((x, z))
    for x, z in pts:
        j, i = np.nonzero(used); d = np.hypot(X0 + i * S * Q - x, Z0 + j * S * Q - z); o = np.argsort(d); a = o[0]
        if d[a] < 150: continue
        b = next((k for k in o if abs(math.remainder(math.atan2(Z0 + j[k] * S * Q - z, X0 + i[k] * S * Q - x) - math.atan2(Z0 + j[a] * S * Q - z, X0 + i[a] * S * Q - x), 2 * math.pi)) > 1.7), a); q = lambda k: (X0 + i[k] * S * Q, Z0 + j[k] * S * Q)
        if d[b] > 1300: b = a
        out.append((route([q(a), (x, z), q(b)] if a != b else [q(a), (x, z)]), "dirt" if samp(slope, x, z)[0] > .1 or samp(RED, x, z)[0] > .5 or r.random() < .45 else "lane"))
    return out
MINOR = minor()
kinds = np.where(RED > .5, 3, 0); wet = noise(800, 61, 4); FOR = (((H > 60) | (X < -1900) & (wet > -.25) | (X < 1400) & (wet > .02) | (wet > .32)) & (RED < .4) & isl & ~nd.binary_dilation(cis, iterations=8) & (H < 330)); FOR &= nd.distance_transform_edt(~raster(unary_union([Point(v[0], v[1]).buffer(v[3] * v[5] * .62) for v in TOWN.values()]))) > 0
FOR = nd.gaussian_filter(FOR.astype(float), 3) > .5
SPOT = {"블랙손 전망대": (-2280, -4700), "캠핑장": (-3000, -2800), "낚시터": (740, -3480), "제재소": (-1750, -2350), "휴게소": (2230, -3900), "경비행장": (3250, -1250), "이글 등대": (-3250, 980), "남쪽 등대": (3150, 1600), "채석장": (3300, -4300), "댐": (120, -3330), "스키장": (-2750, -5000), "풍력 발전소": (4300, -2050), "온천": (-3700, -4700)}

def draw(path):
    from PIL import Image, ImageDraw, ImageFont
    K = 2.2; m = int(N * K); up = lambda a: np.array(Image.fromarray(a.astype("f4")).resize((m, m), Image.BICUBIC)); h = up(H); g1, g0 = np.gradient(h, S / K); sh = np.clip(1 - (g0 + g1) * .9, .5, 1.4)[..., None]; a = up(isl) > .5; mix = lambda c, k, col: c * (1 - k) + np.array(col) * k
    c = np.zeros((m, m, 3)); c[:] = (170, 184, 124); fld = up(noise(300, 71, 3))[..., None]; c = mix(c, np.clip(fld * .6 + .1, 0, .5), (196, 190, 128)); c = mix(c, up(nd.gaussian_filter(RED, 1))[..., None].clip(0, 1), (208, 160, 116)); c = mix(c, (up(RED)[..., None] > .5) * np.clip((h[..., None] - 45) / 30, 0, 1) * .6, (176, 104, 74))
    c = mix(c, up(FOR)[..., None].clip(0, 1) * .85, (94, 128, 76)); c = mix(c, np.clip((h - 230) / 90, 0, 1)[..., None] * (up(RED)[..., None] < .5), (156, 152, 146)); c = mix(c, np.clip((h - 330) / 40, 0, 1)[..., None], (240, 243, 247)); cc = up(nd.gaussian_filter(cis.astype(float), 1.5))[..., None].clip(0, 1); c = mix(c, cc, (200, 197, 184)); c *= sh
    d_ = np.clip(up(dw) / 260, 0, 1)[..., None]; c = np.where(a[..., None], c, np.array((112, 176, 190)) * (1 - d_) + np.array((56, 112, 146)) * d_); im = Image.fromarray(c.clip(0, 255).astype("u1")); d = ImageDraw.Draw(im); q = K / S; pt = lambda g: [((x - X0) * q, (z - Z0) * q) for x, z in g]; r = random.Random(3)
    for _ in range(420): # 밭
        x, z = r.uniform(1300, 4400), r.uniform(-3300, 1000); w, l, y = r.uniform(110, 220), r.uniform(90, 170), r.uniform(-.25, .25); b = Polygon([(x + u * math.cos(y) - v * math.sin(y), z + u * math.sin(y) + v * math.cos(y)) for u, v in ((-w / 2, -l / 2), (w / 2, -l / 2), (w / 2, l / 2), (-w / 2, l / 2))])
        if samp(FOR.astype(float), x, z)[0] > .1 or samp(slope, x, z)[0] > .12 or samp(dl, x, z)[0] < 140 or abs(x) < 1650 and z > -1600 or any(b.distance(Point(v[0], v[1])) < v[3] * v[5] * .6 for v in TOWN.values()): continue
        d.polygon(pt(b.exterior.coords), fill=r.choice([(208, 192, 118), (152, 172, 92), (190, 164, 108), (132, 156, 86), (178, 184, 110)]))
    fz, fx = np.nonzero(FOR)
    for k in np.random.default_rng(1).permutation(len(fz))[:26000]: v = r.randint(-12, 10); u, w = pt([(ax[fx[k]] + r.uniform(-5, 5), az[fz[k]] + r.uniform(-5, 5))])[0]; d.ellipse([u - 2, w - 2, u + 2, w + 2], fill=(74 + v, 108 + v, 60 + v))
    for k, s in CITY: d.line(pt(s.coords), fill=(255, 158, 58) if k == "hw" else (255, 232, 160) if k in ("main", "bridge") else (250, 250, 246), width=5 if k == "hw" else 3 if k in ("main", "bridge") else 1)
    def road(l, w, col): d.line(pt(l.coords), fill=(110, 104, 92), width=w + 2, joint="curve"); d.line(pt(l.coords), fill=col, width=w, joint="curve")
    for l, k in MINOR: road(l, 2, (196, 156, 106) if k == "dirt" else (246, 244, 234))
    for nm in TOWN:
        for l in town(nm):
            d.line(pt(l.coords), fill=(250, 250, 246), width=2)
            for e in np.arange(10, l.length - 6, 19):
                g, b = l.interpolate(e), l.interpolate(e + 1); ux, uz = b.x - g.x, b.y - g.y
                for sg in (17, -17):
                    p = (g.x - uz * sg, g.y + ux * sg)
                    if LAND.contains(Point(p)): d.polygon(pt([(p[0] + ux * i - uz * j, p[1] + uz * i + ux * j) for i, j in ((-7, -6), (7, -6), (7, 6), (-7, 6))]), fill=(188, 122, 92) if nm != "더스티 플랫" else (222, 200, 164))
    for l in MAINS: road(l, 4, (255, 232, 160))
    for l in HWY: road(l, 6, (255, 158, 58))
    F = lambda s: ImageFont.truetype(os.path.join(os.path.dirname(__file__), "..", "assets", "font", "BlackHanSans-Regular.ttf"), s); tx = lambda x, z, s, n, col=(255, 255, 255): d.text(pt([(x, z)])[0], n, font=F(s), fill=col, anchor="mm", stroke_width=4, stroke_fill=(48, 52, 56))
    for n, (x, z) in SPOT.items(): u, v = pt([(x, z)])[0]; d.ellipse([u - 8, v - 8, u + 8, v + 8], fill=(255, 196, 46), outline=(40, 40, 40), width=2); tx(x, z + 105, 24, n)
    for n, v in TOWN.items(): tx(v[0], v[1], 42 if v[3] > 9 else 32, n, (255, 236, 170))
    for n, p in LAKE.items(): tx(p.centroid.x, p.centroid.y, 28, n, (214, 240, 255))
    for n, x, z, s in (("지금 도시", 0, 0, 62), ("블랙손 산맥", -2500, -5250, 46), ("레드록 황무지", 3050, -5300, 40), ("헤이필드 들판", 2700, -2150, 38), ("파인 숲", -2350, -2250, 36)): tx(x, z, s, n)
    u, v = pt([(-4700, 1950)])[0]; d.line([u, v, u + 1000 * q, v], fill=(255, 255, 255), width=6); d.text((u + 500 * q, v - 26), "1km", font=F(30), fill=(255, 255, 255), anchor="mm"); im.save(path)
if __name__ == "__main__":
    tot = lambda L: sum(l.length for l in L) / 1000
    print("땅 %.1f km2, 가장 높은 곳 %.0f m, 고속도로 %.1f, 큰길 %.1f, 작은 길 %.1f, 마을 길 %.1f km, 숲 %.0f%%" % (isl.sum() * S * S / 1e6, H.max(), tot(HWY), tot(MAINS), tot([l for l, _ in MINOR]), tot([l for n in TOWN for l in town(n)]), 100 * FOR.sum() / isl.sum())); draw(sys.argv[1] if len(sys.argv) > 1 else "/tmp/country.png")
