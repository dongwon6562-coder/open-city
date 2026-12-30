"""land.py가 만든 지도에서 손으로 고칠 곳. land.py 뒤에 한 번 돌린다: python3 tools/mend.py   (이미 고친 지도면 아무것도 하지 않는다)
점검(tests/outskirts.gd)이 찾은 것: 고속도로 나들목 벽에 막힌 큰길, 고속도로 골짜기에서 끊긴 흙길, 길 위에 선 집, 언덕에 지붕까지 묻힌 집"""
import json, math, os, zlib, numpy as np, shapely
from shapely.geometry import LineString, Point
from shapely.ops import unary_union
W = os.path.dirname(os.path.abspath(__file__)) + "/../assets/world/"; X0, Z0 = -5000, -7800
rd = lambda f, t: np.frombuffer(zlib.decompress(open(W + f, "rb").read()), t).copy(); wr = lambda f, a: open(W + f, "wb").write(zlib.compress(a.tobytes(), 9))
d = json.load(open(W + "world.json")); assert not d.get("mended"), "이미 고친 지도"
H = rd("height.bin", "<f4").reshape(2181, 2181); S2 = rd("sdf2.bin", "<f2").reshape(2501, 2501); S1 = rd("sdf.bin", "<f2").reshape(1501, 1501); G3 = rd("ground3.bin", "u1").reshape(2001, 2001, 4); E = d["edges"]; N = d["nodes"]
def land(x, z):
    u = (x + 5450) / 5; v = (z + 8250) / 5; a = int(u); b = int(v); u -= a; v -= b
    return H[b, a] + (H[b, a + 1] - H[b, a]) * u + (H[b + 1, a] - H[b, a]) * v if u + v < 1 else H[b + 1, a + 1] + (H[b + 1, a] - H[b + 1, a + 1]) * (1 - u) + (H[b, a + 1] - H[b + 1, a + 1]) * (1 - v)
def sdf(x, z):
    A, u, v = (S1, (x + 1500) / 2, (z + 1500) / 2) if max(abs(x), abs(z)) < 1498 else (S2, (x - X0) / 4, (z - Z0) / 4); a = int(u); b = int(v); u -= a; v -= b; A = A[b:b + 2, a:a + 2].astype(float); return (A[0, 0] * (1 - u) + A[0, 1] * u) * (1 - v) + (A[1, 0] * (1 - u) + A[1, 1] * u) * v
P = lambda e: [(e["p"][i], e["p"][i + 1]) for i in range(0, len(e["p"]), 2)]
def put(e, p, h): e["p"] = [round(float(c), 2) for q in p for c in q]; e["h"] = [round(float(y), 2) for y in h]
def near(e, x, z): return min(range(len(P(e))), key=lambda i: math.dist(P(e)[i], (x, z)))
def split(i, k): # 길 i를 k번째 점에서 둘로. 앞쪽이 옛 번호를 갖는다
    e = E[i]; p, h = P(e), e["h"]; N.append([round(p[k][0], 2), round(p[k][1], 2)]); n = len(N) - 1; f = dict(e); put(f, p[k:], h[k:]); f["a"] = n; f["sa"] = 10; put(e, p[:k + 1], h[:k + 1]); e["b"] = n; e["sb"] = 10; E.append(f); return n
def curve(pts, st=5.5): # 부드럽게 이은 점들
    p = np.array(pts, float); l = [p[0]]; q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    for i in range(1, len(q) - 2):
        n = max(1, round(np.linalg.norm(q[i + 1] - q[i]) / st))
        for t in np.arange(1, n + 1) / n: a, b, c, e = q[i - 1:i + 3]; l.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3))
    return [tuple(v) for v in l]
def repaint(x0, z0, x1, z1): # 상자 안의 길 거리를 다시 잰다
    g = [(LineString(P(e)), e["w"]) for e in E if e["k"] not in ("hw", "ramp", "bridge")]; B = shapely.box(x0 - 60, z0 - 60, x1 + 60, z1 + 60); pl = unary_union([l.intersection(B).buffer(w) for l, w in g if l.intersects(B)]).buffer(5).buffer(-5)
    a, b = (x0 - X0) // 4, (z0 - Z0) // 4; m, n = (x1 - x0) // 4, (z1 - z0) // 4; X, Z = np.meshgrid(np.arange(a, a + m) * 4. + X0, np.arange(b, b + n) * 4. + Z0); q = shapely.points(X, Z); D = np.minimum(shapely.distance(q, pl.boundary), 40); D = np.where(shapely.contains(pl, q), -D, D); S2[b:b + n, a:a + m] = D

# 1. 북쪽 만 나들목: 나란한 두 큰길 가운데 하나가 나들목 비탈에 막혔다. 막힌 토막을 없애고 양쪽을 옆 큰길에 잇는다
i = next(k for k, e in enumerate(E) if e["k"] == "main" and len(e["h"]) > 60 and math.dist(P(e)[near(e, -952, -2718)], (-952, -2718)) < 3)
north = next(k for k, e in enumerate(E) if e["k"] == "main" and math.dist(P(e)[near(e, -920, -2776)], (-920, -2776)) < 4); south = next(k for k, e in enumerate(E) if e["k"] == "main" and math.dist(P(e)[near(e, -938, -2635)], (-938, -2635)) < 4)
nn = split(north, near(E[north], -920, -2758)); ns = split(south, near(E[south], -937, -2640)); e = E[i]; p = P(e); f = dict(e); k0 = near(e, -950, -2802); k1 = near(e, -966, -2601); rev = p[0][1] > p[-1][1]; assert not rev
a = p[:k0] + curve([p[k0], (-947.5, -2785), (-934, -2768), N[nn]]); b = curve([N[ns], (-946, -2624), p[k1]]) + p[k1 + 1:]; ye = lambda l: [land(*v) + .02 for v in l]
put(e, a, ye(a)); e["b"] = nn; e["sb"] = 10; put(f, b, ye(b)); f["a"] = ns; f["sa"] = 10; E.append(f); e["sb"] = f["sa"] = 24; repaint(-1100, -2880, -860, -2540); print("나들목", i, north, south)

# 2. 파인 숲: 흙길이 고속도로를 낸 골짜기에서 끊겼다. 다리를 놓는다
i = next(k for k, e in enumerate(E) if e.get("d") and math.dist(P(e)[near(e, -2873, -651)], (-2873, -651)) < 4); e = E[i]; k0 = near(e, -2847, -666); k1 = near(e, -2901, -641)
split(i, k1); n = split(i, k0); b = E[-1]; b["k"] = "bridge"; b["sa"] = b["sb"] = 0; b["d"] = 1; E[i]["sb"] = 0; E[-2]["sa"] = 0; p = P(b); h0, h1 = land(*p[0]) + .1, land(*p[-1]) + .1; b["h"] = [round(float(h0 + (h1 - h0) * q / (len(p) - 1)), 2) for q in range(len(p))]; repaint(-3000, -760, -2740, -540)
for z in range(-740, -560, 5):
    for x in range(-2960, -2780, 5):
        if land(x, z) < 92.6: G3[(z - Z0) // 5, (x - X0) // 5, 2] = 0
print("다리", i, len(p))

# 3. 길 위에 선 집은 가까운 빈터로 옮긴다
L = d["lots"]; box = lambda l, m=0: [(l[0] + a * math.cos(l[2]) + b * math.sin(l[2]), l[1] - a * math.sin(l[2]) + b * math.cos(l[2])) for a in np.linspace(-l[3] / 2 - m, l[3] / 2 + m, 5) for b in np.linspace(-l[4] / 2 - m, l[4] / 2 + m, 5)]
for j, l in enumerate(L):
    if min(sdf(*v) for v in box(l)) > -1: continue
    best = None; o = [q for q in L if q is not l and math.dist(q[:2], l[:2]) < 420]
    for e in E:
        if e["k"] not in ("st",) or e.get("d") or math.dist(P(e)[0], l[:2]) > 350: continue
        ln = LineString(P(e))
        for s in np.arange(14, ln.length - 14, 4):
            c = ln.interpolate(s); c2 = ln.interpolate(s + .5); t = math.atan2(c2.x - c.x, c2.y - c.y)
            for sg in (1, -1):
                yaw = t + sg * math.pi / 2; q = list(l); r = e["w"] + 5 + l[4] / 2 + 3; q[0] = c.x - math.sin(yaw) * r; q[1] = c.y - math.cos(yaw) * r; q[2] = yaw; bx = box(q, 1.5)
                if max(abs(q[0]), abs(q[1])) > 1480 or min(sdf(*v) for v in bx) < 5 or any(math.dist(q[:2], v[:2]) < (math.hypot(q[3], q[4]) + math.hypot(v[3], v[4])) / 2 + .5 for v in o): continue
                hs = [land(*v) for v in bx]; k = (max(hs) - min(hs)) * 30 + math.dist(q[:2], l[:2])
                if min(hs) > 2 and (best is None or k < best[0]): q[6] = round(float(land(q[0] + math.sin(yaw) * q[4] / 2, q[1] + math.cos(yaw) * q[4] / 2)), 2); best = (k, q)
    print("길 위의 집", j, l[:7], "->", best and best[1][:7])
    if best: l[:] = [round(v, 4) if isinstance(v, float) else v for v in best[1]]

# 4. 언덕에 지붕까지 묻힌 낮은 집: 집터 둘레의 언덕을 깎는다. 길은 건드리지 않는다
n = 0
for l in L:
    if l[5] not in ("sub", "beach") or max(land(*v) for v in box(l)) - l[6] < 1.9: continue
    n += 1; c, s = math.cos(l[2]), math.sin(l[2])
    for gz in range(int((l[1] - 20 + 8250) / 5), int((l[1] + 20 + 8250) / 5) + 2):
        for gx in range(int((l[0] - 20 + 5450) / 5), int((l[0] + 20 + 5450) / 5) + 2):
            x, z = gx * 5 - 5450 - l[0], gz * 5 - 8250 - l[1]; a, b = abs(x * c - z * s) - l[3] / 2, abs(x * s + z * c) - l[4] / 2
            if max(a, b) < 4.2 and sdf(gx * 5 - 5450, gz * 5 - 8250) > 4: H[gz, gx] = min(H[gz, gx], l[6] + .5)
print("깎은 집터", n)
next(q for q in d["spots"] if q[0] == "댐")[1:3] = [180, -3400] # 5. 물가에 반만 걸쳐 있던 댐을 물길 가운데로
# 6. 흙길 지름길: 길로 돌면 먼 두 자리를 흙길로 잇고, 가운데 언덕 하나를 뛰어넘게 한다. 도시 밖 경주(rally)도 이 길로 만든다
import heapq
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
Q = 10; n_ = 1000; gx, gz = np.meshgrid(np.arange(n_) * Q + X0, np.arange(n_) * Q + Z0); h10 = H[90::2, 90::2][:n_, :n_]; s10 = np.array(Image.fromarray(S2.astype("f4")).transform((n_, n_), Image.AFFINE, (Q / 4, 0, 0, 0, Q / 4, 0), Image.BILINEAR)); G2 = rd("ground2.bin", "u1").reshape(2001, 2001, 4)
no = (h10 < 3) | (G3[::2, ::2, 1][:n_, :n_] > 8) | (np.maximum(abs(gx), abs(gz)) < 1560); hwp = np.array([q for e in E if e["k"] in ("hw", "ramp", "bridge") for q in P(e)]); no |= (cKDTree(hwp).query(np.c_[gx.ravel(), gz.ravel()], distance_upper_bound=24)[0] < 24).reshape(n_, n_)
lt = np.array([l[:2] for l in L]); no |= (cKDTree(lt).query(np.c_[gx.ravel(), gz.ravel()], distance_upper_bound=26)[0] < 26).reshape(n_, n_)
for q in d["spots"]: no |= np.hypot(gx - q[1], gz - q[2]) < 75
own = [(i, e) for i, e in enumerate(E) if e["k"] in ("st", "main") and max(map(abs, P(e)[0] + P(e)[-1])) > 1700]
M = len(N); w = [LineString(P(e)).length * (1 if e["k"] != "hw" else 1) for e in E]; net = coo_matrix((np.r_[w, w], (np.r_[[e["a"] for e in E], [e["b"] for e in E]], np.r_[[e["b"] for e in E], [e["a"] for e in E]])), (M, M)).tocsr(); D_, PR = dijkstra(net, return_predecessors=True)
S_ = [] # 길가 자리: (길, 길 위 거리, 점, 끝까지 두 거리)
for i, e in own:
    ln = LineString(P(e))
    for s in np.arange(60, ln.length - 60, 130): c = ln.interpolate(s); S_.append((i, s, c.x, c.y, ln.length))
xy = np.array([q[2:4] for q in S_]); pairs = []
def rdist(a, b):
    if a[0] == b[0]: return abs(a[1] - b[1])
    A, B = E[a[0]], E[b[0]]; return min(da + D_[na, nb] + db for na, da in ((A["a"], a[1]), (A["b"], a[4] - a[1])) for nb, db in ((B["a"], b[1]), (B["b"], b[4] - b[1])))
for i, j in cKDTree(xy).query_pairs(820):
    L0 = math.dist(xy[i], xy[j])
    if L0 < 280: continue
    r = rdist(S_[i], S_[j])
    if 2.6 * L0 < r < 5200: pairs.append((-(r - L0) / (300 + L0), i, j, r))
pairs.sort(); cuts = []; tries = 0
def walk(a, b): # 완만한 쪽으로 돌아가는 길 찾기
    g = lambda q: (int(round((q[1] - Z0) / Q)), int(round((q[0] - X0) / Q))); A, B = g(a), g(b); z0, z1 = min(A[0], B[0]) - 25, max(A[0], B[0]) + 26; x0, x1 = min(A[1], B[1]) - 25, max(A[1], B[1]) + 26
    if z0 < 1 or x0 < 1 or z1 >= n_ or x1 >= n_: return None
    best = {A: 0}; back = {}; pq = [(0, A)]
    while pq:
        f, u = heapq.heappop(pq)
        if u == B: break
        for dz in (-2, -1, 0, 1, 2):
            for dx in (-2, -1, 0, 1, 2):
                if max(abs(dz), abs(dx)) == 0 or (abs(dz), abs(dx)) in ((2, 2), (2, 0), (0, 2)): continue
                v = (u[0] + dz, u[1] + dx)
                if not (z0 <= v[0] < z1 and x0 <= v[1] < x1) or no[v]: continue
                end = min(math.hypot(v[0] - A[0], v[1] - A[1]), math.hypot(v[0] - B[0], v[1] - B[1]))
                if s10[v] < 9 and end > 3.5: continue
                l = math.hypot(dz, dx) * Q; sl = abs(h10[v] - h10[u]) / l
                if sl > .24: continue
                c = best[u] + l * (1 + (sl / .09) ** 2) + (0 if u not in back or (back[u][0] - u[0] + dz, back[u][1] - u[1] + dx) == (0, 0) else 1.2)
                if c < best.get(v, 1e18): best[v] = c; back[v] = u; heapq.heappush(pq, (c + math.hypot(v[0] - B[0], v[1] - B[1]) * Q, v))
    if B not in back: return None
    o = [B]
    while o[-1] != A: o.append(back[o[-1]])
    return [(c * Q + X0, r * Q + Z0) for r, c in o[::-1]]
for k, i, j, r in pairs:
    mid = (xy[i] + xy[j]) / 2
    if len(cuts) >= 12: break
    if any(math.dist(mid, c["mid"]) < 850 for c in cuts): continue
    tries += 1
    if tries > 900: break
    p = walk(xy[i], xy[j])
    if p is None: continue
    p = [tuple(xy[i])] + [q for t, q in enumerate(p[2:-2]) if t % 3 == 0] + [tuple(xy[j])]; p = [p[0]] + [tuple((np.array(p[t - 1]) + 2 * np.array(p[t]) + np.array(p[t + 1])) / 4) for t in range(1, len(p) - 1)] + [p[-1]]; p = curve(p, 6); ln = LineString(p)
    if ln.length > r * .5 or ln.length < 260: continue
    cuts.append(dict(mid=mid, p=p, L=ln.length, r=r, i=i, j=j))
# 흙길 경주장: 길이 없는 너른 들을 한 바퀴 도는 흙길. 땅의 모양을 따라 굽이진다
import random
rg = random.Random(11); rings = []; busy = np.array([q for c in cuts for q in c["p"]]); cand = []
def ring(cx, cz, R):
    w = [(cx + math.cos(t * math.tau / 7 + .3) * R * rg.uniform(.62, 1.25), cz + math.sin(t * math.tau / 7 + .3) * R * rg.uniform(.62, 1.25)) for t in range(7)]; o = []
    for q in w:
        c_, r_ = int(round((q[0] - X0) / Q)), int(round((q[1] - Z0) / Q))
        if not (30 < c_ < n_ - 30 and 30 < r_ < n_ - 30) or no[r_, c_] or s10[r_, c_] < 14: return None
    for u, v in zip(w, w[1:] + w[:1]):
        p = walk(u, v)
        if p is None or len(p) * Q > 2.2 * math.dist(u, v) + 60: return None
        o += p[:-1]
    if min(s10[int(round((z - Z0) / Q)), int(round((x - X0) / Q))] for x, z in o) < 12: return None
    a = np.array(o[::3]); 
    for _ in range(3): a = (np.roll(a, 1, 0) + 2 * a + np.roll(a, -1, 0)) / 4
    p = curve([*map(tuple, a), tuple(a[0]), tuple(a[1])], 6); k = next(t for t in range(len(p) - 1, 0, -1) if math.dist(p[t], a[0]) < .5); p = p[:k + 1]; ln = LineString(p); h_ = [t for t in range(4, len(p) - 4)]
    if not ln.is_simple and not ln.is_ring or not 1500 < ln.length < 3000: return None
    bend = max(abs(math.remainder(math.atan2(p[t + 4][1] - p[t][1], p[t + 4][0] - p[t][0]) - math.atan2(p[t][1] - p[t - 4][1], p[t][0] - p[t - 4][0]), math.tau)) for t in h_); y = [land(*q) for q in p]
    if bend > 1.9 or min(math.dist(p[t], p[(t + u) % len(p)]) for t in range(0, len(p), 5) for u in range(20, len(p) - 20, 5)) < 24 or cKDTree(busy).query(p)[0].min() < 30: return None
    return p, ln.length, bend, max(y) - min(y)
for _ in range(2600):
    cx, cz = rg.uniform(-4500, 4500), rg.uniform(-7300, 1900); vil = min(math.dist((cx, cz), l[:2]) for l in L if max(abs(l[0]), abs(l[1])) > 1600)
    if vil > 1300 or max(abs(cx), abs(cz)) < 2000: continue
    q = ring(cx, cz, rg.uniform(250, 340))
    if q: cand.append((q[3] * .5 + q[2] * 8 - vil / 200, cx, cz, q))
cand.sort(key=lambda q: -q[0])
for k, cx, cz, q in cand:
    if len(rings) < 3 and all(math.dist((cx, cz), r["mid"]) > 2600 for r in rings): rings.append(dict(mid=(cx, cz), p=q[0], L=q[1], r=round(q[3])))
print("경주장 후보", len(cand), [(int(r["mid"][0]), int(r["mid"][1]), int(r["L"]), r["r"]) for r in rings])
# 바닥에 칠하고 뛰어넘을 둔덕을 만든다
for c in cuts + rings:
    ln = LineString(c["p"]); x0, z0, x1, z1 = ln.bounds
    for b in range(int((z0 - 8 - Z0) // 5), int((z1 + 8 - Z0) // 5) + 2):
        for a in range(int((x0 - 8 - X0) // 5), int((x1 + 8 - X0) // 5) + 2):
            x, z = X0 + a * 5, Z0 + b * 5; k = min(max((5.6 - ln.distance(Point(x, z))) / 3.6, 0), 1)
            if k > 0 and sdf(x, z) > 2.5: G2[b, a, 2] = max(G2[b, a, 2], int(k * 255)); G3[b, a, 2] = max(G3[b, a, 2], int(min(k * 2, 1) * 255))
    c["hop"] = []
    for f in ((.2, .45, .75) if c["L"] > 1200 else (.3, .68) if c["L"] > 420 else (.5,)):
        best = None
        for s in np.arange(c["L"] * f - 60, c["L"] * f + 60, 6): # 곧고 평평한 데를 고른다
            if s < 70 or s > c["L"] - 70: continue
            q = [np.array(ln.interpolate(s + t).coords[0]) for t in (-30, 0, 30)]; bend = abs(math.remainder(math.atan2(*(q[1] - q[0])) - math.atan2(*(q[2] - q[1])), math.tau)); hs = [land(*ln.interpolate(s + t).coords[0]) for t in range(-30, 31, 10)]; k = bend * 3 + (max(hs) - min(hs)) * .4
            if best is None or k < best[0]: best = (k, s, q)
        if best is None or best[0] > 1.6: continue
        o = best[2][1]; t = best[2][2] - best[2][0]; t /= np.linalg.norm(t); c["hop"].append([round(float(o[0]), 1), round(float(o[1]), 1)])
        for gz_ in range(int((o[1] + 8250) / 5) - 4, int((o[1] + 8250) / 5) + 6):
            for gx_ in range(int((o[0] + 5450) / 5) - 4, int((o[0] + 5450) / 5) + 6):
                v = np.array((gx_ * 5 - 5450, gz_ * 5 - 8250)) - o; a, b = v @ t, abs(v @ np.array((-t[1], t[0])))
                if b < 9 and abs(a) < 13: H[gz_, gx_] += 2.5 * max(0, 1 - ((a + 13) / 15 if a > 2 else 0)) * max(0, min(1, (a + 13) / 14)) * min(1, (9 - b) / 3) if a <= 2 else 2.5 * max(0, 1 - (a - 2) / 9) * min(1, (9 - b) / 3)
print("지름길", len(cuts), "살핀 짝", tries, [(int(c["mid"][0]), int(c["mid"][1]), int(c["L"]), int(c["r"]), len(c["hop"])) for c in cuts])
print("둔덕", [len(c["hop"]) for c in cuts + rings])
d["rally"] = [dict(p=[round(float(v), 1) for q in r["p"] for v in q], hop=r["hop"]) for r in rings]; d["cuts"] = [dict(p=[round(float(v), 1) for q in c["p"] for v in q], hop=c["hop"]) for c in cuts]; wr("ground2.bin", G2)
d["mended"] = 1; json.dump(d, open(W + "world.json", "w"), ensure_ascii=False, separators=(",", ":")); wr("height.bin", H); wr("sdf2.bin", S2); wr("ground3.bin", G3)
