"""도시(tools/city, bake.py가 구움)와 시골(country.py)을 하나의 섬으로 합친다: python3 tools/land.py  ->  assets/world
도시 자료는 그대로 두고, 바깥은 굵은 칸(길 거리 4m, 바닥 5m)의 두 번째 층으로 더한다. 설계가 그대로면 /tmp/country.pkl을 다시 쓴다."""
import sys, os, math, json, zlib, time, random, pickle, hashlib
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import shapely
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union, polygonize, linemerge, substring
from shapely import STRtree
from PIL import Image, ImageDraw
T0 = time.time(); HERE = os.path.dirname(os.path.abspath(__file__)); rnd = random.Random(23)
def log(*a): print("%5.1fs" % (time.time() - T0), *a, flush=True)
key = hashlib.md5(open(HERE + "/country.py", "rb").read() + open(HERE + "/metro.py", "rb").read()).hexdigest(); PK = "/tmp/country.pkl"
K = pickle.load(open(PK, "rb")) if os.path.exists(PK) else {}
if K.get("key") != key:
    sys.path.insert(0, HERE); import country as C
    K = dict(key=key, H=C.H, isl=C.isl, dl=C.dl, FOR=C.FOR, RED=C.RED, slope=C.slope, HWY=C.HWY, MAINS=C.MAINS, MINOR=C.MINOR, TOWN=C.TOWN, town={n: C.town(n) for n in C.TOWN}, big={n: [b for _, b in l] for n, l in C.METRO.items()}, LAKE=C.LAKE, SPOT=C.SPOT, RAW=C.RAW, Q=C.S * C.Q, n_=C.n_, cH=C.CH5); pickle.dump(K, open(PK, "wb"))
log("설계")
X0, Z0, W = -5000, -7800, 10000; S = 5; N = W // S + 1; ax = np.arange(N) * S + X0; az = np.arange(N) * S + Z0; X, Z = np.meshgrid(ax, az)
CITY = json.load(open(HERE + "/city/world.json")); cb = lambda n, t: np.frombuffer(zlib.decompress(open(f"{HERE}/city/{n}.bin", "rb").read()), t)
def bil(A, x, z, s=S): o = nd.map_coordinates(A, [(np.atleast_1d(z).astype(float) - Z0) / s, (np.atleast_1d(x).astype(float) - X0) / s], order=1, mode="nearest"); return o if np.ndim(x) else o[0]
def noise(scale, seed, oct=3):
    r = np.random.default_rng(seed); o = np.zeros((N, N), "f4"); a = 1; t = 0
    for k in range(oct):
        m = int(W / scale * 2 ** k) + 4; o += a * np.asarray(Image.fromarray(r.standard_normal((m, m)).astype("f4")).resize((N, N), Image.BICUBIC)); t += a; a *= .5
    return o / t

# ---------- 땅: 10m 설계를 5m로 늘리고 도시의 땅을 그대로 끼운다
up = lambda A, o=1: nd.zoom(A.astype("f4"), (N - 1) / (A.shape[0] - 1) if 0 else N / A.shape[0], order=o, grid_mode=False)[:N, :N]
def grow(A): i = np.linspace(0, A.shape[0] - 1, N); return np.asarray(Image.fromarray(A.astype("f4")).transform((N, N), Image.AFFINE, (.5, 0, .25, 0, .5, .25), Image.BICUBIC)) if 0 else nd.map_coordinates(A.astype("f4"), np.meshgrid(i, i, indexing="ij"), order=1)
H = grow(K["H"]); j0, i0 = (-1500 - Z0) // S, (-1500 - X0) // S; cs = np.s_[j0:j0 + 601, i0:i0 + 601]; cH = np.full((N, N), -14.0, "f4"); cH[cs] = K["cH"]; cis = cH > 0
rough = np.clip(grow(K["slope"]) * 4, 0, 1); H = np.where(H > 3, H + noise(60, 5) * 1.7 * rough, H); H = nd.gaussian_filter(H, 1.0)
isl = (H > .3) | cis; deep = nd.distance_transform_edt(cis) * S; newland = isl & ~cis; nd_ = nd.distance_transform_edt(~newland) * S
k = np.where(cis, np.clip((deep - 10) / 45, 0, 1), 0); k = np.where(cis & (nd_ > 60), 1, k); k = nd.gaussian_filter(k.astype("f4"), 1.5) * cis; k[nd_ > 80] = np.where(cis, 1, 0)[nd_ > 80]; H = np.where((nd_ > 80) & (np.abs(X) < 1500) & (np.abs(Z) < 1500), cH, H * (1 - k) + cH * k)
isl = H > .3; dl = nd.distance_transform_edt(isl) * S; log("땅")

# ---------- 길: 칸 위의 길들을 교차로에서 나누고 다듬는다
Q, n_ = K["Q"], K["n_"]; pt = lambda c: (X0 + (c % n_) * Q, Z0 + (c // n_) * Q); nh, nm = len(K["HWY"]), len(K["MAINS"]); lines = {"main": [], "st": [], "dirt": []}
for i, r in enumerate(K["RAW"]): lines["main" if i < nh + nm else "dirt" if K["MINOR"][i - nh - nm][1] == "dirt" else "st"].append(LineString([pt(c) for c in r]))
hull = {n: unary_union(l).buffer(95).buffer(-77) if n in K["big"] else unary_union(l).convex_hull.buffer(18) for n, l in K["town"].items()}; core = Polygon([(-1500, -1500), (1500, -1500), (1500, 1500), (-1500, 1500)])
im = Image.fromarray((deep > 34).astype("u1")[::2, ::2]); import itertools
def ring_of(mask): # 도시 안쪽(해안도로까지)의 테두리
    from shapely.geometry import box; g = [box(X0 + a * S, Z0 + j * S, X0 + b * S, Z0 + (j + 2) * S) for j in range(j0, j0 + 600, 2) for a, b in runs(mask[j])]; return unary_union(g).buffer(4).buffer(-4)
def runs(r): d = np.diff(np.r_[0, r.astype(int), 0]); return list(zip(np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]))
inner = ring_of(deep > 40); block = unary_union([inner] + list(hull.values())); parts = lambda g: [q for q in getattr(g, "geoms", [g]) if q.geom_type == "LineString" and q.length > 1]
done = None; segs = []
for kd in ("main", "st", "dirt"):
    u = unary_union(lines[kd]).difference(block); u = u if done is None else u.difference(done); done = u if done is None else done.union(u); segs += [(q, kd) for q in parts(u)]
class G:
    def __init__(s): s.p, s.e, s.k = {}, {}, 0
    def node(s, p): s.k += 1; s.p[s.k] = (float(p[0]), float(p[1])); return s.k
    def edge(s, a, b, c, k, **o): s.k += 1; s.e[s.k] = dict(a=a, b=b, c=[tuple(q) for q in c], k=k, one=0, **o); return s.k
    def at(s):
        d = {n: [] for n in s.p}
        for i, e in s.e.items(): d[e["a"]].append(i); d[e["b"]].append(i)
        return d
    def dirn(s, i, n, far=14, end=None):
        c = s.e[i]["c"]; c = c if (s.e[i]["a"] == n if end is None else end == 0) else c[::-1]; l = LineString(c); q = l.interpolate(min(far, l.length)); return math.atan2(q.y - c[0][1], q.x - c[0][0])
g = G(); ids = {}
def nid(p):
    k = (round(p[0], 1), round(p[1], 1))
    if k not in ids: ids[k] = g.node(p)
    return ids[k]
allu = unary_union([q for q, _ in segs]); tr = {kd: unary_union([q for q, k2 in segs if k2 == kd]).buffer(1) for kd in lines}
for q in parts(allu): kd = next((k2 for k2 in ("main", "st", "dirt") if tr[k2].contains(q)), "dirt"); g.edge(nid(q.coords[0]), nid(q.coords[-1]), q.coords, kd)
TN = {}
for n, l in K["town"].items(): # 마을 길. 가운데 두 줄은 큰길
    if n in K["big"]: # 도시 바깥 동네
        for q, b in zip(l, K["big"][n]): a, b_ = nid(q.coords[0]), nid(q.coords[-1]); g.edge(a, b_, q.coords, "main" if b else "st", town=n); TN.setdefault(n, set()).update((a, b_))
        continue
    m = K["TOWN"][n][4]; mid = l[len([1 for q in l if 1]) and min(range(min(m + 1, len(l))), key=lambda i: l[i].distance(Point(K["TOWN"][n][:2])))]
    for q in parts(unary_union(l)): a, b = nid(q.coords[0]), nid(q.coords[-1]); g.edge(a, b, q.coords, "main" if mid.buffer(1).contains(q) else "st", town=n); TN.setdefault(n, set()).update((a, b))
def join2(): # 이어지는 두 길은 하나로
    for n, l in list(g.at().items()):
        if len(l) != 2 or l[0] == l[1] or n in FIX: continue
        i, j = l
        if i not in g.e or j not in g.e: continue
        a, b = g.e[i], g.e[j]
        if a["k"] != b["k"] or a.get("town") != b.get("town"): continue
        ca = a["c"] if a["b"] == n else a["c"][::-1]; cb_ = b["c"] if b["a"] == n else b["c"][::-1]; na = a["a"] if a["b"] == n else a["b"]; nb = b["b"] if b["a"] == n else b["a"]
        if na == nb: continue
        del g.e[i], g.e[j], g.p[n]; g.edge(na, nb, ca + cb_[1:], a["k"], **({"town": a["town"]} if a.get("town") else {}))
    for t in TN.values(): t.intersection_update(g.p)
FIX = set(); join2()
def bend(c, i, p, W=60):
    c = [list(q) for q in (c if i == 0 else c[::-1])]; dx, dz = p[0] - c[0][0], p[1] - c[0][1]; L = 0; o = []; W = min(W, LineString(c).length)
    for j, q in enumerate(c):
        if j: L += math.dist(c[j], c[j - 1])
        f = max(0, 1 - L / W) if W else 0; o.append((q[0] + dx * f, q[1] + dz * f))
    return o if i == 0 else o[::-1]
def resample(c, st): l = LineString(c); n = max(2, round(l.length / st)); return [l.interpolate(i / n, True).coords[0] for i in range(n + 1)]
def merge(r): # 가까운 교차로 합치기 (마을 안은 그대로)
    ks = [k for k in g.p if not any(k in t for t in TN.values())]; t = cKDTree([g.p[k] for k in ks]); par = {k: k for k in ks}
    def f(a):
        while par[a] != a: a = par[a]
        return a
    for i, j in t.query_pairs(r): par[f(ks[i])] = f(ks[j])
    grp = {}
    for q in ks: grp.setdefault(f(q), []).append(q)
    mp = {}
    for r_, l in grp.items():
        if len(l) > 1:
            fx = [q for q in l if q in FIX]
            if fx:
                r_ = fx[0]; p = g.p[r_]
                for q in fx[1:]: link.pop(q, None); FIX.discard(q)
            else: p = tuple(np.mean([g.p[q] for q in l], 0)); g.p[r_] = p
            for q in l: mp[q] = r_
    for i in list(g.e):
        e = g.e[i]
        for q, w in ((0, "a"), (1, "b")):
            if e[w] in mp: e[w] = mp[e[w]]; e["c"] = bend(e["c"], q, g.p[e[w]])
        if e["a"] == e["b"] and LineString(e["c"]).length < 160: del g.e[i]
    for q, r_ in mp.items():
        if q != r_: g.p.pop(q, None)
def thin():
    for n, l in g.at().items(): # 거의 겹치는 길은 하나만
        for x in range(len(l)):
            for y in range(x + 1, len(l)):
                i, j = l[x], l[y]
                if i == j or i not in g.e or j not in g.e or g.e[i].get("town") and g.e[j].get("town"): continue
                if abs(math.remainder(g.dirn(i, n, 45) - g.dirn(j, n, 45), 2 * math.pi)) < .5:
                    w = lambda q: (g.e[q]["k"] == "main", g.e[q].get("town") is not None, LineString(g.e[q]["c"]).length); g.e.pop(i if w(i) < w(j) else j)
def prune(lim):
    for _ in range(12):
        k_ = 0
        for n, l in g.at().items():
            if not l: g.p.pop(n); [t.discard(n) for t in TN.values()]
            elif len(l) == 1 and n not in FIX and l[0] in g.e and LineString(g.e[l[0]]["c"]).length < lim: del g.e[l[0]]; k_ += 1
        if not k_: break
# 마을 어귀와 도시 가장자리의 끊긴 끝을 잇는다
cedge = [(i, LineString(np.array(e["p"]).reshape(-1, 2))) for i, e in enumerate(CITY["edges"]) if e["k"] not in ("hw", "ramp", "bridge")]; link = {}
for n in sorted({n for t in K["big"] for n in TN[t]}): # 바깥 동네의 길이 도시의 가장자리 길에 닿는 곳
    P = Point(g.p[n]); i, q = min(cedge, key=lambda q: q[1].distance(P))
    if q.distance(P) > 3: continue
    s_ = q.project(P); s_ = 0 if s_ < 28 else q.length if s_ > q.length - 28 else s_; c = q.interpolate(s_); at_ = [m for m, v in link.items() if math.dist(g.p[m], (c.x, c.y)) < 30]
    if at_: # 바로 옆에 이미 이은 곳이 있으면 거기로
        for e in g.e.values():
            for k_, w in ((0, "a"), (1, "b")):
                if e[w] == n: e[w] = at_[0]; e["c"] = bend(e["c"], k_, g.p[at_[0]])
        g.p.pop(n); [t.discard(n) for t in TN.values()]; continue
    for e in g.e.values():
        for k_, w in ((0, "a"), (1, "b")):
            if e[w] == n: e["c"] = bend(e["c"], k_, (c.x, c.y))
    g.p[n] = (c.x, c.y); FIX.add(n); link[n] = (i, s_, q.length); CITY["edges"][i].setdefault("cut", [])
for n, l in list(g.at().items()):
    if len(l) != 1 or any(n in t for t in TN.values()): continue
    P = Point(g.p[n]); t = min(hull, key=lambda q: hull[q].distance(P))
    if hull[t].distance(P) < 30: # 마을의 가장 가까운 교차로로
        m = min(TN[t], key=lambda q: math.dist(g.p[q], g.p[n]) + (0 if any(g.e[i]["k"] == "main" for i in [i for i, e in g.e.items() if q in (e["a"], e["b"])]) else 45)); c = [g.p[n], g.p[m]]; g.edge(n, m, resample(c, 12), g.e[l[0]]["k"])
    elif inner.distance(P) < 60:
        i, q = min(cedge, key=lambda q: q[1].distance(P)); s = q.project(P); s = 0 if s < 28 else q.length if s > q.length - 28 else s; c = q.interpolate(s); FIX.add(n); g.edge(n, (m := g.node((c.x, c.y))), resample([g.p[n], (c.x, c.y)], 12) if math.dist(g.p[n], (c.x, c.y)) > 1 else [g.p[n], (c.x, c.y)], "main"); FIX.discard(n); FIX.add(m); link[m] = (i, s, q.length)
        CITY["edges"][i].setdefault("cut", [])
log("이음", len(link), [tuple(map(round,g.p[m])) for m in link]); join2(); merge(34); thin(); prune(260); join2(); merge(34); thin(); prune(260); join2()
def comps():
    par = {n: n for n in g.p}
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for e in g.e.values(): par[f(e["a"])] = f(e["b"])
    o = {}
    for n in g.p: o.setdefault(f(n), []).append(n)
    return sorted(o.values(), key=len, reverse=True)
def splitat(i, p):
    e = g.e.pop(i); l = LineString(e["c"]); s = l.project(Point(p)); o = {"town": e["town"]} if e.get("town") else {}
    if s < 30 or s > l.length - 30: g.e[i] = e; return e["a"] if s < 30 else e["b"]
    n = g.node(l.interpolate(s).coords[0]); g.edge(e["a"], n, substring(l, 0, s).coords, e["k"], **o); g.edge(n, e["b"], substring(l, s, l.length).coords, e["k"], **o); return n
for _ in range(40):
    cs_c = comps()
    if len(cs_c) < 2: break
    small = set(cs_c[-1]); a_ = [(i, LineString(e["c"])) for i, e in g.e.items() if e["a"] in small]; b_ = [(i, LineString(e["c"])) for i, e in g.e.items() if e["a"] not in small]
    if not a_ or sum(l.length for _, l in a_) < 700 and not any(g.e[i].get("town") for i, _ in a_):
        for i, _l in a_: del g.e[i]
        for n in small: g.p.pop(n, None); link.pop(n, None); [t.discard(n) for t in TN.values()]
        continue
    ua, ub = unary_union([l for _, l in a_]), unary_union([l for _, l in b_]); from shapely.ops import nearest_points; p, q = nearest_points(ua, ub); log("덩어리 잇기", len(small), round(p.distance(q)), round(p.x), round(p.y))
    n = splitat(min(a_, key=lambda v: v[1].distance(p))[0], (p.x, p.y)); m = splitat(min(b_, key=lambda v: v[1].distance(q))[0], (q.x, q.y))
    if n != m: g.edge(n, m, resample([g.p[n], g.p[m]], 12), "main")
def linked(i): # 이 길을 빼도 멀리 돌지 않고 두 끝이 이어지나
    import heapq
    e = g.e[i]; ad = g.at(); L = LineString(e["c"]).length; lim = L * 1.35 + 120; best = {e["a"]: 0}; q = [(0, e["a"])]
    while q:
        d, n = heapq.heappop(q)
        if n == e["b"]: return True
        if d > best.get(n, 1e9) or d > lim: continue
        for j in ad[n]:
            if j == i: continue
            m = g.e[j]["b"] if g.e[j]["a"] == n else g.e[j]["a"]; v = d + LineString(g.e[j]["c"]).length
            if v < best.get(m, 1e9) and v <= lim: best[m] = v; heapq.heappush(q, (v, m))
    return False
def doubles(): # 나란히 붙어 가는 두 길은 하나만 남긴다
    n_ = 0; rank = lambda e: ({"main": 2, "st": 1, "dirt": 0}[e["k"]], LineString(e["c"]).length)
    for i in sorted(g.e, key=lambda i: rank(g.e[i])):
        e = g.e[i]
        if e.get("town"): continue
        l = LineString(e["c"]); q = [l.interpolate(s) for s in np.arange(0, l.length, 15)]; o = unary_union([LineString(x["c"]) for j, x in g.e.items() if j != i and not x.get("town")]); near = np.mean([o.distance(p) < 48 for p in q])
        if near > (.55 if l.length > 260 else .97) and linked(i): del g.e[i]; n_ += 1
    log("겹친 길 뺌", n_); prune(260); join2()
doubles(); merge(40); thin(); prune(260); join2()
for n, l in list(g.at().items()): # 다른 길 가까이에서 끊긴 끝은 거기에 잇는다
    l = [i for i in l if i in g.e]
    if len(l) != 1 or n in FIX or n not in g.p: continue
    p = Point(g.p[n]); c = [(LineString(e["c"]).distance(p), i) for i, e in g.e.items() if i != l[0]]; d, i = min(c)
    if d < 200:
        q = LineString(g.e[i]["c"]); q = q.interpolate(q.project(p)); m = splitat(i, (q.x, q.y))
        if m != n: g.edge(n, m, resample([g.p[n], g.p[m]], 12), g.e[l[0]]["k"] if l[0] in g.e else "st"); log("끝 잇기", round(d), round(p.x), round(p.y))
join2(); merge(40); thin(); join2()
for t_ in comps()[1:]: # 다듬다가 외톨이로 남은 짧은 길은 뺀다 (도시와 이어진 것은 둔다)
    if len(t_) > 6 or any(n in link for n in t_): continue
    for i in [i for i, e in g.e.items() if e["a"] in t_]: del g.e[i]
    for n in t_: g.p.pop(n, None); [t.discard(n) for t in TN.values()]
for m in [m for m in link if m not in g.p or not g.at()[m]]: del link[m]; g.p.pop(m, None)
# 막다른 길 끝에는 차를 돌리는 작은 고리
for n, l in list(g.at().items()):
    if len(l) == 1 and n not in FIX:
        a = g.dirn(l[0], n) + math.pi; x, z = g.p[n]; r = 17; cx, cz = x + math.cos(a) * r, z + math.sin(a) * r; c = [(cx + math.cos(a + math.pi + t) * r, cz + math.sin(a + math.pi + t) * r) for t in np.linspace(0, 2 * math.pi, 17)]; m = g.node(c[8]); FIX.add(m); c[0] = c[16] = (x, z); g.edge(n, m, c[:9], g.e[l[0]]["k"], loop=1); g.edge(m, n, c[8:], g.e[l[0]]["k"], loop=1)
HW = {"main": 7.0, "st": 5.5, "dirt": 4.0, "bridge": 7.0}
wid = lambda e: (6.5 if e["k"] == "main" else 6.0) if e.get("town") and e["k"] != "bridge" else HW[e["k"]] if e["k"] != "bridge" else HW[e.get("was", "main")]
for e in g.e.values():
    if not e.get("loop"):
        c = np.array(resample(e["c"], 12))
        for _ in range(3 if e.get("town") else 14): c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
        c = np.array(resample(c, 6))
        for _ in range(3): c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
        e["c"] = [tuple(q) for q in c]
    e["c"][0] = g.p[e["a"]]; e["c"][-1] = g.p[e["b"]]
log("도로망", len(g.p), len(g.e), {k_: round(sum(LineString(e["c"]).length for e in g.e.values() if e["k"] == k_) / 1000, 1) for k_ in lines}, "도시와 잇는 곳", len(link))
# 물 위를 지나는 곳만 다리로 떼어 낸다
for i in list(g.e):
    e = g.e[i]; c = np.array(e["c"]); wet = bil(H, *c.T) < .8
    if not wet.any() or e.get("loop"): continue
    L = LineString(c); s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; r = [[s[a], s[b - 1]] for a, b in runs(wet)]; m = [r[0]]
    for a, b in r[1:]:
        if a - m[-1][1] < 90: m[-1][1] = b
        else: m.append([a, b])
    cuts = []; last = 0.0; na = e["a"]; del g.e[i]; o = {"town": e["town"]} if e.get("town") else {}
    for a, b in m:
        a, b = max(0, a - 26), min(L.length, b + 26); a = 0 if a < 30 else a; b = L.length if b > L.length - 30 else b
        if a > last: q = g.node(L.interpolate(a).coords[0]); FIX.add(q); g.edge(na, q, substring(L, last, a).coords, e["k"], **o); na = q
        if b < L.length: q = g.node(L.interpolate(b).coords[0]); FIX.add(q)
        else: q = e["b"]
        g.edge(na, q, resample(substring(L, a, b).coords, 7), "bridge", was=e["k"]); na = q; last = b
    if last < L.length: g.edge(na, e["b"], substring(L, last, L.length).coords, e["k"], **o)
for i in [i for i, e in g.e.items() if e["a"] == e["b"]]: del g.e[i]
log("다리", sum(e["k"] == "bridge" for e in g.e.values()))

# ---------- 길 높이와 땅 깎기
idx = {n: i for i, n in enumerate(g.p)}; P = [g.p[n] for n in g.p]; A, B = [], []
for e in g.e.values():
    if e["k"] == "bridge": continue
    q = [idx[e["a"]]]
    for c in e["c"][1:-1]: q.append(len(P)); P.append(c)
    q.append(idx[e["b"]]); e["q"] = q; A += q[:-1]; B += q[1:]
P = np.array(P); A = np.array(A); B = np.array(B); h0 = np.maximum(bil(nd.gaussian_filter(H, 2.5), *P.T), 2.4); fixed = np.zeros(len(P), bool)
for m, (i, s, L) in link.items(): e = CITY["edges"][i]; c = np.array(e["p"]).reshape(-1, 2); q = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; h0[idx[m]] = np.interp(s, q, e["h"]); fixed[idx[m]] = True
h = h0.copy(); deg = np.bincount(np.r_[A, B], minlength=len(P)).clip(1); ln = np.hypot(*(P[A] - P[B]).T).clip(1)
for _ in range(900): s = np.bincount(A, h[B], len(P)) + np.bincount(B, h[A], len(P)); h = np.where(fixed, h0, h + .6 * (s / deg - h) + .01 * (h0 - h))
lim = ln * .2 # 너무 가파른 곳은 양쪽 끝을 조금씩 당겨 비탈을 눅인다
for _ in range(2500):
    d_ = h[A] - h[B]; x_ = np.sign(d_) * np.maximum(np.abs(d_) - lim, 0)
    if not x_.any(): break
    c_ = (x_ != 0); n_ = (np.bincount(A, c_, len(P)) + np.bincount(B, c_, len(P))).clip(1); h = np.where(fixed, h, h + (np.bincount(B, x_, len(P)) - np.bincount(A, x_, len(P))) * .5 / n_)
sl = np.abs(h[A] - h[B]) / ln; log("길 비탈 최대 %.2f, 99%% %.2f, 95%% %.2f, 깎는 깊이 최대 %.0f, 쌓는 높이 최대 %.0f" % (sl.max(), np.quantile(sl, .99), np.quantile(sl, .95), (h0 - h).max(), (h - h0).max()))
for e in g.e.values():
    if "q" in e: e["h"] = [float(h[i]) for i in e.pop("q")]
def dense(es, n):
    p, q, w = [], [], []
    for e in es: c = np.array(e["c"]); t = np.linspace(0, len(c) - 1, (len(c) - 1) * n + 1); i = np.minimum(t.astype(int), len(c) - 2); f = t - i; p.append(c[i] * (1 - f)[:, None] + c[i + 1] * f[:, None]); v = np.array(e["h"]); q.append(v[i] * (1 - f) + v[i + 1] * f); w.append(np.full(len(t), wid(e)))
    return np.concatenate(p), np.concatenate(q), np.concatenate(w)
p, q, w = dense([e for e in g.e.values() if e["k"] != "bridge"], 3); m0 = nd.binary_dilation(raster_ := (lambda im: np.array(im, bool))((lambda im: [ImageDraw.Draw(im).line([((x - X0) / S, (z - Z0) / S) for x, z in e["c"]], fill=1, width=3) for e in g.e.values() if e["k"] != "bridge"] and im)(Image.new("L", (N, N)))), iterations=12)
J, I = np.nonzero(m0); d, i = cKDTree(p).query(np.c_[ax[I], az[J]], 6, distance_upper_bound=60, workers=-1); ok = np.isfinite(d); i = np.where(ok, i, 0); ww = np.where(ok, 1 / (d + 1.5) ** 3, 0); rh = (ww * q[i]).sum(1) / np.maximum(ww.sum(1), 1e-12); dd = np.where(ok[:, 0], d[:, 0] - w[i[:, 0]], 99)
k = 1 - np.clip((dd - 4) / 34, 0, 1); k = k * k * (3 - 2 * k); k *= np.clip(1 - (deep[J, I] - 45) / 20, 0, 1); hh = H[J, I]; H[J, I] = np.where((hh > .3) | (dd < 3), hh * (1 - k) + rh * k, hh); log("땅 깎음")
for e in g.e.values():
    if e["k"] == "bridge":
        c = np.array(e["c"]); L = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
        def end(n): l = [x for x in g.e.values() if x["k"] != "bridge" and n in (x["a"], x["b"])]; return l[0]["h"][0 if l[0]["a"] == n else -1] if l else float(bil(H, *g.p[n]))
        a, b = end(e["a"]), end(e["b"]); u = np.clip(np.minimum(L, L[-1] - L) / min(110, L[-1] * .45), 0, 1); e["h"] = [float(v) for v in a + (b - a) * L / L[-1] + max(0, min(9, L[-1] * .035)) * u * u * (3 - 2 * u)]
br = [e for e in g.e.values() if e["k"] == "bridge"]
if br:
    p, q, w = dense(br, 4); d, i = cKDTree(p).query(np.c_[X.ravel(), Z.ravel()], distance_upper_bound=16, workers=-1); u = np.isfinite(d); i = np.where(u, i, 0); u = (u & (d < w[i] + 4)).reshape(N, N) & (H > .3); H = np.where(u, np.minimum(H, q[i].reshape(N, N) - .12), H)

# ---------- 도시의 길과 합친다: 잇는 자리에서 도시 길을 나눈다
nodes = [list(p) for p in CITY["nodes"]]; edges = CITY["edges"]; cut = {}
nn = {}
for m, (i, s, L) in link.items():
    if s <= 0: nn[m] = edges[i]["a"]
    elif s >= L: nn[m] = edges[i]["b"]
    else: cut.setdefault(i, []).append((s, m))
for i, l in cut.items():
    e = edges[i]; c = np.array(e["p"]).reshape(-1, 2); q = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; ln_ = LineString(c); l.sort(); l2 = []
    for s, m in l:
        if l2 and s - l2[-1][0] < 34: nn[m] = l2[-1][1]; continue
        nn[m] = len(nodes); nodes.append([round(v, 2) for v in ln_.interpolate(s).coords[0]]); l2.append((s, nn[m]))
    st = [(0.0, e["a"])] + l2 + [(q[-1], e["b"])]
    for z, ((s0, a), (s1, b)) in enumerate(zip(st, st[1:])):
        c2 = [ln_.interpolate(s0).coords[0]] + [tuple(v) for v, u in zip(c, q) if s0 + .5 < u < s1 - .5] + [ln_.interpolate(s1).coords[0]]; h2 = [float(np.interp(LineString(c).project(Point(v)), q, e["h"])) for v in c2]
        o = dict(e, a=a, b=b, p=[round(v, 2) for x in c2 for v in x], h=[round(v, 2) for v in h2], sa=e["sa"] if z == 0 else 9.5, sb=e["sb"] if z == len(st) - 2 else 9.5); o.pop("cut", None)
        if z == 0: edges[i] = o
        else: edges.append(o)
for e in edges: e.pop("cut", None)
at = g.at(); ncity = len(edges)
for n in g.p:
    if n not in nn: nn[n] = len(nodes); nodes.append([round(v, 2) for v in g.p[n]])
sb = {}
for n, l in at.items():
    a = sorted([(g.dirn(i, n, 16), i) for i in l]); m = len(a)
    for j, (t, i) in enumerate(a):
        w = wid(g.e[i]); d = 0
        for t2, i2 in (a[(j + 1) % m], a[j - 1]):
            if i2 == i: continue
            th = abs(math.remainder(t2 - t, 2 * math.pi)); w2 = wid(g.e[i2]); d = max(d, (w2 + w * math.cos(th)) / max(.35, math.sin(th)) if th < 2.7 else 0)
        sb[(i, n)] = 9.5 if n in link else min(30, d + 1.5 if d else 0) if m > 1 else 0
for i, e in g.e.items(): edges.append(dict(a=nn[e["a"]], b=nn[e["b"]], k="st" if e["k"] == "dirt" else e["k"], d=int((e.get("was") or e["k"]) == "dirt"), w=wid(e), one=0, sa=round(sb[(i, e["a"])], 1), sb=round(sb[(i, e["b"])], 1), p=[round(v, 2) for c in e["c"] for v in c], h=[round(v, 2) for v in e["h"]]))
par = list(range(len(nodes)))
def f(a):
    while par[a] != a: par[a] = par[par[a]]; a = par[a]
    return a
for e in edges: par[f(e["a"])] = f(e["b"])
cnt = {}
for e in edges: cnt[f(e["a"])] = cnt.get(f(e["a"]), 0) + 1
PT = {}
for i, p_ in enumerate(nodes): PT.setdefault(f(i), []).append(p_)
log("작은 덩어리", [(len(v), [round(q) for q in np.mean(v, 0)]) for v in PT.values() if 1 < len(v) < 200]); log("이어진 덩어리", sorted(cnt.values(), reverse=True)[:6], "길", len(edges), "도시", ncity)

im = Image.fromarray(np.uint8(np.clip(np.where(H > .3, 70 + H * .45, 30), 0, 255))[::2, ::2]).resize((2000, 2000)).convert("RGB"); d_ = ImageDraw.Draw(im)
for e in edges: d_.line([((x - X0) / 5, (z - Z0) / 5) for x, z in zip(e["p"][::2], e["p"][1::2])], fill=(210, 150, 90) if e.get("d") else dict(st=(240, 240, 240), main=(255, 220, 90), bridge=(90, 230, 255), hw=(255, 130, 30), ramp=(255, 60, 60))[e["k"]], width=2)
for m in link: x, z = g.p[m]; d_.ellipse([(x - X0) / 5 - 6, (z - Z0) / 5 - 6, (x - X0) / 5 + 6, (z - Z0) / 5 + 6], outline=(255, 0, 255), width=3)
im.save("/tmp/land.png");
if "--net" in sys.argv: sys.exit()

# ---------- 시골 고속도로
import freeway; H, FW, FX = freeway.build(nodes, edges, H, X, Z, log); CITY["exits"] += [[round(q[0], 1), round(q[1], 1)] for _, q in FX]; FWL = unary_union(FW); fwd = np.full((N, N), 1e3, "f4"); _t = cKDTree(np.concatenate([np.array(l.segmentize(6).coords) for l in FW])); fwd = np.minimum(_t.query(np.c_[X.ravel(), Z.ravel()], distance_upper_bound=60, workers=-1)[0], 60).reshape(N, N).astype("f4")
im = ImageDraw.Draw(im_ := Image.open("/tmp/land.png")); [im.line([((x - X0) / 5, (z - Z0) / 5) for x, z in l.coords], fill=(255, 130, 30), width=5) for l in FW]; [im.ellipse([(q[0] - X0) / 5 - 9, (q[1] - Z0) / 5 - 9, (q[0] - X0) / 5 + 9, (q[1] - Z0) / 5 + 9], outline=(255, 0, 90), width=4) for _, q in FX]; im_.save("/tmp/land.png")
if "--way" in sys.argv: sys.exit()

# ---------- 마을 건물
LOT = {"old": (9, 14, 12.5, .2, 0), "row": (7.5, 7.5, 12, 2.6, 0), "mid": (15, 20, 19, .3, 0), "fact": (22, 38, 28, 5, 7), "sub": (16.4, 16.4, 11, 7, .6)}
lots = CITY["lots"]; nl = len(lots); blocks = CITY["blocks"]
for tn, l in K["town"].items():
    es = [e for e in g.e.values() if LineString(e["c"]).distance(hull[tn]) < 40]; road = [LineString(e["c"]).buffer(wid(e) + 3.3) for e in es]; tr_ = STRtree(road); near = [(LineString(e["c"]), wid(e), e["k"]) for e in es]; rim = [l_ for _, l_ in cedge if tn in K["big"] and l_.distance(hull[tn]) < 60]; road += [l_.buffer(12) for l_ in rim]; tr_ = STRtree(road); near += [(l_, 8.5, "main") for l_ in rim]; c0 = Point(K["TOWN"][tn][:2]); big = K["TOWN"][tn][3] > 9; Rr = math.sqrt(hull[tn].area / math.pi)
    for b in polygonize(unary_union([LineString(e["c"]) for e in es] + rim)):
        if b.area > 40000 or rim and inner.contains(b.representative_point()) or b.distance(hull[tn]) > 5: continue
        for poly in getattr(z := b.difference(unary_union([road[j] for j in tr_.query(b)])).buffer(-1.5).buffer(1.5), "geoms", [z]):
            if poly.is_empty or poly.geom_type != "Polygon" or poly.area < 140: continue
            r_ = poly.centroid.distance(c0) / Rr; dc_ = poly.distance(inner) + rnd.uniform(-60, 60) if tn in K["big"] else 0; kd = ("row" if dc_ < 130 else "mid" if dc_ < 420 and rnd.random() < .22 else "row" if dc_ < 420 else "old" if rnd.random() < .06 else "sub") if tn in K["big"] else ("mid" if big and r_ < .3 else "old") if r_ < (.5 if big else .42) else "row" if big and r_ < .75 else "sub"; blocks.append([kd, [round(v, 1) for c in poly.simplify(.5).exterior.coords[:-1] for v in c]]); bi = len(blocks) - 1
            pp = shapely.prepared.prep(poly.buffer(.7)); ring = LineString(shapely.geometry.polygon.orient(poly, 1).exterior.coords); L = ring.length; s = 0.0; placed = []; w0, w1, d, back, gap = LOT[kd]
            while s < L - 6:
                ok = False
                for w in (rnd.uniform(w0, w1), w0, w0 * .8):
                    if ok or s + w > L + w * .3: break
                    a = ring.interpolate(s); e = ring.interpolate(min(s + w, L)); ch = math.hypot(e.x - a.x, e.y - a.y)
                    if ch < w * .93: continue
                    ux, uz = (e.x - a.x) / ch, (e.y - a.y) / ch; nx, nz = -uz, ux; bk = back + max(0, max((m.x - a.x) * nx + (m.y - a.y) * nz for m in [ring.interpolate(s + w * f_) for f_ in (.25, .5, .75)])); x0, z0 = a.x + nx * bk, a.y + nz * bk; Wd = ch - gap; o = gap / 2
                    for dd in (d, d * .75):
                        R = Polygon([(x0 + ux * o, z0 + uz * o), (x0 + ux * (o + Wd), z0 + uz * (o + Wd)), (x0 + ux * (o + Wd) + nx * dd, z0 + uz * (o + Wd) + nz * dd), (x0 + ux * o + nx * dd, z0 + uz * o + nz * dd)])
                        if not pp.contains(R) or any(R.buffer(-.15).intersects(z) for z in placed): continue
                        hh = bil(H, [q[0] for q in R.exterior.coords[:4]], [q[1] for q in R.exterior.coords[:4]])
                        if hh.max() - hh.min() > 5 or hh.min() < 2 or not any(l_.distance(Point(a.x + ux * ch / 2, a.y + uz * ch / 2)) < w_ + 7.5 for l_, w_, _ in near): continue
                        cx, cz = R.centroid.coords[0]; hf = float(bil(H, x0 + ux * ch / 2, z0 + uz * ch / 2)); lots.append([round(cx, 2), round(cz, 2), round(math.atan2(-nx, -nz), 4), round(Wd, 2), round(dd, 2), kd, round(max(hf, float(hh.min())), 2), round(float(hf - hh.min()), 2), bi]); placed.append(R); ok = True; s += w + (.05 if gap == 0 else 0); break
                if not ok: s += 2.0
CR = unary_union([LineString(np.array(e["p"]).reshape(-1, 2)) for e in CITY["edges"]])
# 마을과 도시의 끝이 뚝 끊기지 않게, 밖으로 나가는 길을 따라 집이 점점 드물어진다
cis_ = unary_union([Polygon([(l[0] - 60, l[1] - 60), (l[0] + 60, l[1] - 60), (l[0] + 60, l[1] + 60), (l[0] - 60, l[1] + 60)]) for l in lots]).buffer(40).buffer(-40); rds = [LineString(e["c"]) if "c" in e else LineString(np.array(e["p"]).reshape(-1, 2)) for e in list(g.e.values()) + CITY["edges"][:0]]; wd = [wid(e) for e in g.e.values()]; tr_ = STRtree(rds); cp = [(l[0], l[1]) for l in lots]; tl = cKDTree(cp); new = []
for e in list(g.e.values()):
    if e["k"] not in ("main", "st"): continue
    L_ = LineString(e["c"]); s_ = 12.0
    while s_ < L_.length - 12:
        p_ = L_.interpolate(s_); q_ = L_.interpolate(s_ + 1); far = cis_.distance(p_); s_ += 19.5
        if far > 420: continue
        for sg in (1, -1):
            if rnd.random() > .62 * math.exp(-far / 170): continue
            nx, nz = -(q_.y - p_.y) * sg, (q_.x - p_.x) * sg; o = wid(e) + 3.3 + 7 + 5.5; cx, cz = p_.x + nx * o, p_.y + nz * o; R = Polygon([(cx + ux_ * 8 * a_ + nx * 5.6 * b_, cz + uz_ * 8 * a_ + nz * 5.6 * b_) for ux_, uz_ in [(q_.x - p_.x, q_.y - p_.y)] for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); hh = bil(H, *np.array(R.exterior.coords[:4]).T)
            if hh.max() - hh.min() > 4 or hh.min() < 2.4 or any(rds[j].distance(R) < wd[j] + 5 for j in tr_.query(R.buffer(14))) or len(tl.query_ball_point((cx, cz), 21)) or any(math.hypot(cx - u, cz - v) < 20 for u, v in new) or max(abs(cx), abs(cz)) < 1500 and bil(up(K["isl"]), cx, cz) < .5: continue
            if max(abs(cx), abs(cz)) < 1500: # 도시 창 안에서는 도시의 길과도 떨어져야 한다
                if CR.distance(R) < 13: continue
            hf = float(bil(H, p_.x + nx * (o - 5.5), p_.y + nz * (o - 5.5))); blocks.append(["sub", [round(v, 1) for c in R.exterior.coords[:-1] for v in c]]); lots.append([round(cx, 2), round(cz, 2), round(math.atan2(-nx, -nz), 4), 15.4, 11, "sub", round(max(hf, float(hh.min())), 2), round(float(hf - hh.min()), 2), len(blocks) - 1]); new.append((cx, cz))
n0_ = len(lots); lots[nl:] = [q for q in lots[nl:] if FWL.distance(Point(q[0], q[1])) > 26]; log("고속도로 자리의 집 뺌", n0_ - len(lots)); log("흩어진 집", len(new)); log("마을 건물", len(lots) - nl)

# ---------- 바깥의 길 거리(4m)와 바닥(5m)
def ras(ps, n, s):
    im = Image.new("L", (n, n)); dr = ImageDraw.Draw(im)
    for p in ps:
        for q in getattr(p, "geoms", [p]):
            if q.geom_type == "Polygon" and not q.is_empty: dr.polygon([((u - X0) / s, (v - Z0) / s) for u, v in q.exterior.coords], fill=1); [dr.polygon([((u - X0) / s, (v - Z0) / s) for u, v in h.coords], fill=0) for h in q.interiors]
    return np.array(im, bool)
ground = [e for e in edges if e["k"] not in ("hw", "ramp", "bridge")]; ls = [LineString(np.array(e["p"]).reshape(-1, 2)) for e in ground]; polys = unary_union([l.buffer(e["w"]) for l, e in zip(ls, ground)]).buffer(5).buffer(-5)
def bound(pl): return np.concatenate([shapely.get_coordinates(shapely.line_interpolate_point(LineString(r.coords), np.arange(0, r.length, .7))) for p in getattr(pl, "geoms", [pl]) for r in [p.exterior] + list(p.interiors)])
def dist(tree, pl, x0, z0, n, s, lim=40):
    # 길에서 먼 칸은 재지 않는다
    x, z = np.meshgrid(np.arange(n) * s + x0, np.arange(n) * s + z0); im = Image.new("L", (n, n)); dr = ImageDraw.Draw(im); hard = Image.new("L", (n, n)); dh = ImageDraw.Draw(hard)
    for l, e in zip(ls, ground): q = [((u - x0) / s, (v - z0) / s) for u, v in l.coords]; dr.line(q, fill=1, width=int((lim + 14) * 2 / s), joint="curve"); dh.line(q, fill=1, width=max(1, int((e["w"] - s * 1.5) * 2 / s)))
    m = np.array(im, bool); d = np.full((n, n), float(lim)); d[m] = np.minimum(tree.query(np.c_[x[m], z[m]], workers=-1, distance_upper_bound=lim)[0], lim); ins = np.array(hard, bool) & m; near = m & (d < s * 2.2) | m & (d < 18) & ~ins; ins[near] = shapely.contains_xy(pl, x[near], z[near]); return np.where(ins, -d, d).astype("<f2")
shapely.prepare(polys); tree = cKDTree(bound(polys)); sdf = dist(tree, polys, X0, Z0, 2501, 4); cs_ = cb("sdf", "<f2").reshape(1501, 1501); cn = dist(tree, polys, -1500, -1500, 1501, 2); far_ = np.zeros((1501, 1501), bool); cx_, cz_ = np.meshgrid(np.arange(1501) * 2 - 1500, np.arange(1501) * 2 - 1500)
np_ = np.array([g.p[m] for m in link]); near = cKDTree(np.concatenate([np.array(e["c"]) for e in g.e.values()])).query(np.c_[cx_.ravel(), cz_.ravel()], distance_upper_bound=45, workers=-1)[0].reshape(1501, 1501) < 45; csdf = np.where(near, np.minimum(cs_, cn), cs_).astype("<f2"); sdf = np.minimum(sdf, np.maximum(bil(fwd, np.arange(2501 * 2501) % 2501 * 4 + X0, np.arange(2501 * 2501) // 2501 * 4 + Z0).reshape(2501, 2501) - 11, 3)).astype("<f2"); log("길 거리")
n5 = N; sd5 = bil(np.asarray(sdf, "f4"), X, Z, 4); town = ras([hull[t] for t in hull], N, S); urb = ras([Polygon(np.array(b[1]).reshape(-1, 2)) for b in blocks if b[0] in ("old", "mid")], N, S); gr = np.zeros((N, N, 4), "f4")
gr[..., 0] = np.maximum(np.clip(3.6 - sd5 + .5, 0, 1) * town, urb); beach = (noise(700, 91, 2) > -.1); slope5 = np.hypot(*np.gradient(nd.gaussian_filter(H, 1), S)); gr[..., 1] = np.clip((46 - dl) / 14, 0, 1) * beach * (slope5 < .25) * (H > 0) * (1 - gr[..., 0]); FOR = (grow(K["FOR"]) > .5) & (fwd > 24); gr[..., 3] = FOR
RED = grow(K["RED"]); gr2 = np.zeros((N, N, 4), "f4"); gr2[..., 0] = np.clip(RED * 1.6 - .3, 0, 1)
dl_ = [LineString(e["c"]).buffer(9) for e in g.e.values() if (e.get("was") or e["k"]) == "dirt" and e["k"] != "bridge"]; gr2[..., 2] = ras(dl_, N, S)
# 밭: 길에 나란한 네모들
F = []; r = random.Random(3); allr = cKDTree(np.concatenate([np.array(e["c"]) for e in g.e.values()])); mains = cKDTree(np.array([c for e in g.e.values() for c in e["c"][:-1]])); dirs = np.array([math.atan2(b[1] - a[1], b[0] - a[0]) for e in g.e.values() for a, b in zip(e["c"], e["c"][1:])]); box = []
for _ in range(9000):
    x, z = r.uniform(1500, 4500), r.uniform(-3500, 1100); u, v = r.uniform(110, 230), r.uniform(90, 170)
    if -1700 < x < 1700 and z > -1600: continue
    dd, i = mains.query((x, z)); t = dirs[i] + (0 if r.random() < .5 else math.pi / 2); c, s = math.cos(t), math.sin(t); q = Polygon([(x + a * c - b * s, z + a * s + b * c) for a, b in ((-u / 2, -v / 2), (u / 2, -v / 2), (u / 2, v / 2), (-u / 2, v / 2))]); xs = np.array([x + a * u * c - b * v * s for a in (-.5, -.25, 0, .25, .5) for b in (-.5, 0, .5)]); zs = np.array([z + a * u * s + b * v * c for a in (-.5, -.25, 0, .25, .5) for b in (-.5, 0, .5)])
    if bil(FOR.astype("f4"), xs, zs).max() > .2 or bil(slope5, xs, zs).max() > .16 or bil(H, xs, zs).min() < 4 or bil(sd5, xs, zs).min() < 9 or bil(fwd, xs, zs).min() < 30 or any(q.distance(hull[t_]) < 30 for t_ in hull) or any(math.hypot(x - b[0], z - b[1]) < (max(u, v) + b[2]) * .5 + 6 and q.distance(b[3]) < 6 for b in box): continue
    box.append((x, z, max(u, v), q)); F.append([round(x, 1), round(z, 1), round(-t, 4), round(u, 1), round(v, 1), r.randrange(5)])
for i, b in enumerate(box): gr2[..., 1] = np.maximum(gr2[..., 1], 0) # 밭 종류는 아래에서 한 번에 칠한다
im = Image.new("L", (N, N)); dr = ImageDraw.Draw(im); im2 = Image.new("L", (N, N)); d2 = ImageDraw.Draw(im2)
for b, f_ in zip(box, F): q = [((u - X0) / S, (v - Z0) / S) for u, v in b[3].exterior.coords]; dr.polygon(q, fill=50 + f_[5] * 45); d2.polygon(q, fill=int((f_[2] % math.pi) / math.pi * 255))
gr2[..., 1] = np.array(im) / 255.0; gr2[..., 3] = np.array(im2) / 255.0; gr[..., 3] *= gr2[..., 1] < .1; gr = nd.gaussian_filter(gr, (.5, .5, 0)); log("바닥", "밭", len(F))

# ---------- 동네 이름, 땅 이름, 마른 땅
D = CITY["places"]; np0 = len(D); C10 = cb("place", "u1").reshape(301, 301); X10, Z10 = X[::2, ::2], Z[::2, ::2]; H10 = H[::2, ::2]; pj, pi = j0 // 2, i0 // 2; pc = np.s_[pj:pj + 301, pi:pi + 301]
REG = [("블랙손 산맥", -2500, -4900, 1500), ("파인 숲", -2300, -2200, 1100), ("서쪽 해안", -3900, -2500, 900), ("미러 호", 200, -3950, 800), ("북쪽 언덕", 900, -5400, 900), ("레드록 황무지", 3000, -5300, 1300), ("동쪽 들판", 2900, -3300, 900), ("헤이필드 들판", 2700, -1900, 900), ("솔트 해안", 3700, 200, 900), ("북쪽 만", 0, -2300, 900)]
sc = np.stack([np.hypot(X10 - x, Z10 - z) / r for _, x, z, r in REG]); plc = (sc.argmin(0) + np0).astype("u1"); D += [[n, x, z, "wild"] for n, x, z, r in REG]
for t in hull: D.append([t, K["TOWN"][t][0], K["TOWN"][t][1], "town"]); plc[ras([hull[t].buffer(30)], N, S)[::2, ::2]] = len(D) - 1
incity = np.zeros((1001, 1001), bool); incity[pc] = True; incity &= (nd.binary_dilation(cis, iterations=6)[::2, ::2]) | (H10 < 0); full = np.zeros((1001, 1001), "u1"); full[pc] = C10; plc = np.where(incity, full, plc)
pk = np.zeros((1001, 1001), "u1"); cp = cb("park", "u1").reshape(301, 301); full[pc] = cp; pk = np.where(incity & cis[::2, ::2], full, 0); pk[H10 <= .3] = 255
dry = H10 > 1.1; iz, ix = nd.distance_transform_edt(~dry, return_distances=False, return_indices=True)
os.makedirs(HERE + "/../assets/world", exist_ok=True); wr = lambda f_, a: open(f"{HERE}/../assets/world/{f_}", "wb").write(zlib.compress(a.tobytes(), 9))
HM = 90; Hp = np.pad(H, HM, mode="edge"); assert max(Hp[0].max(), Hp[-1].max(), Hp[:, 0].max(), Hp[:, -1].max()) < 0
# 도시 창(±1500m) 안에서 도시 땅이 아닌 곳은 시골 바닥으로: 숲과 풀밭이 네모나게 끊기지 않게
cg = cb("ground", "u1").reshape(1201, 1201, 4).astype("f4"); q_ = -1500 + np.arange(1201) * 2.5; u_, v_ = np.meshgrid(q_, q_); ci = K["cH"] > .3; cw = np.clip(nd.distance_transform_edt(~ci) * 5 / 30, 0, 1); cw = nd.map_coordinates(cw, [(v_ + 1500) / 5, (u_ + 1500) / 5], order=1, mode="nearest"); sd_ = nd.map_coordinates(sd5, [(v_ - Z0) / S, (u_ - X0) / S], order=1); cw = cw * np.clip(sd_ / 4, 0, 1)
for c_ in range(4): cg[..., c_] += (nd.map_coordinates(gr[..., c_] * 255.0, [(v_ - Z0) / S, (u_ - X0) / S], order=1) - cg[..., c_]) * cw
cg = cg.clip(0, 255).astype("u1")
wr("height.bin", (np.round(Hp * 32) / 32).astype("<f4")); wr("sdf.bin", csdf); wr("sdf2.bin", sdf); wr("ground2.bin", (gr * 255).clip(0, 255).astype("u1")); wr("ground3.bin", (gr2 * 255).clip(0, 255).astype("u1")); wr("place.bin", plc); wr("park.bin", pk); wr("dry.bin", np.stack([ix, iz], -1).astype("<u2")); wr("ground.bin", cg)
CITY.update(nodes=nodes, edges=edges, lots=lots, blocks=blocks, places=D, nlots=nl, spots=[[n, *p] for n, p in K["SPOT"].items()], fields=F, lakes=[[n, [round(v) for c in p.simplify(4).exterior.coords[:-1] for v in c]] for n, p in K["LAKE"].items()])
json.dump(CITY, open(HERE + "/../assets/world/world.json", "w"), ensure_ascii=False, separators=(",", ":")); np.save("/tmp/H.npy", H.astype("f4")); log("저장", {f_: os.path.getsize(f"{HERE}/../assets/world/{f_}") // 1024 for f_ in sorted(os.listdir(HERE + "/../assets/world")) if not f_.endswith(".import")})
