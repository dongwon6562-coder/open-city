"""plan.py의 설계를 게임 데이터로 굽는다: python3 tools/bake.py  ->  assets/world/*.bin, world.json
땅 높이(5m 칸), 길까지의 거리(2m), 바닥 종류(2.5m), 도로망(교차로와 길), 고속도로와 나들목, 건물 자리, 가게 문."""
import sys, math, json, zlib, time, random, os
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import shapely
from shapely.geometry import Polygon, LineString, Point, box as sbox
from shapely.ops import unary_union, polygonize, substring
from shapely import STRtree
sys.path.insert(0, os.path.dirname(__file__)); import plan as M
R, S, N = M.R, M.S, M.N; T0 = time.time(); rnd = random.Random(11)
def log(*a): print("%5.1fs" % (time.time() - T0), *a, flush=True)
dist = lambda a, b: math.hypot(a[0] - b[0], a[1] - b[1])
HWH = 8.6; HWD = {"main": 8.5, "old": 5.5, "sub": 6.0, "st": 7.0, "bridge": 8.5, "hw": HWH, "ramp": 3.5}
M.STAD = (-1025, 1180, 84) # 경기장 자리
# 볼거리와 시설: 이름 -> [x, z, 방향, 평평하게 다질 반지름, 높이(0이면 평균)]
SITE = {"stad": (-1025, 1180, .35, 82, 5), "pond": (-60, -440, 0, 30, 0), "wheel": (352, 1206, .3, 34, 3.2), "carousel": (402, 1230, 0, 22, 3.2), "coaster": (480, 1272, 0, 62, 3.2), "college": (1285, 104, .12, 66, 0), "light": (672, 1308, 0, 10, 0),
 "term": (1085, 760, 0, 0, 0), "runway": (1400, 770, 0, 0, 0), "tower": (1140, 610, 0, 0, 0), "hangar": (1190, 930, .5, 0, 0), "crane0": (518, 556, 0, 14, 0), "crane1": (504, 640, 0, 14, 0), "crane2": (-722, 930, 0, 14, 0)}
M.NOGO |= (np.hypot(M.X - M.STAD[0], M.Z - M.STAD[1]) < M.STAD[2])

# ---------- 도로망 ----------
M.LOW = [] # 고속도로가 땅으로 내려오는 교차로
def ends(l):
    c = l.coords; return [p for p in (c[0], c[-1]) if min(LineString(M.LOOP).interpolate(q, True).distance(Point(p)) for q in (0, 1)) < 260]
M.ends = ends
def resample(c, st=6.0):
    l = LineString(c); n = max(1, round(l.length / st)); return [l.interpolate(i / n, True).coords[0] for i in range(n + 1)]

class G:
    def __init__(s): s.p = {}; s.e = {}; s.k = 0
    def node(s, p): s.k += 1; s.p[s.k] = (float(p[0]), float(p[1])); return s.k
    def edge(s, a, b, c, kind, one=0): s.k += 1; s.e[s.k] = dict(a=a, b=b, c=[tuple(q) for q in c], k=kind, one=one); return s.k
    def at(s):
        d = {n: [] for n in s.p}
        for i, e in s.e.items(): d[e["a"]].append(i); d[e["b"]].append(i)
        return d
    def dirn(s, i, n, far=14):
        c = s.e[i]["c"]; c = c if s.e[i]["a"] == n else c[::-1]; l = LineString(c); q = l.interpolate(min(far, l.length)); return math.atan2(q.y - c[0][1], q.x - c[0][0])

def bend(c, i, p):
    """길의 끝을 p로 옮기되 앞쪽 25m에 걸쳐 부드럽게"""
    c = [list(q) for q in (c if i == 0 else c[::-1])]; dx, dz = p[0] - c[0][0], p[1] - c[0][1]; L = 0; o = []; tot = LineString(c).length; W = min(25, tot)
    for j, q in enumerate(c):
        if j: L += dist(c[j], c[j - 1])
        f = max(0, 1 - L / W) if W else 0; o.append((q[0] + dx * f, q[1] + dz * f))
    return o if i == 0 else o[::-1]

def build():
    M.high_save = M.high; segs, kind, city = M.build(); hw = [l for _, l in M.high]; hu = unary_union(hw).buffer(1.0)
    seg2 = [s for s, k in zip(segs, kind) if k != "hw"]; ks = [k for k in kind if k != "hw"]
    g = G(); ids = {}
    def nid(p):
        k = (round(p[0], 1), round(p[1], 1))
        if k not in ids: ids[k] = g.node(p)
        return ids[k]
    for s, k in zip(seg2, ks): c = list(s.coords); g.edge(nid(c[0]), nid(c[-1]), c, "main" if k == "bridge" else k)
    for rnd_ in range(8): tidy(g)
    return g, hw, city

def drop(g, i): g.e.pop(i, None)
def tidy(g):
    on = lambda e: (lambda l: l.intersection(M.RING).length > l.length * .7)(LineString(e["c"])) # 해안도로는 먼저 살린다
    # 가까운 교차로 합치기
    ks = list(g.p); t = cKDTree([g.p[k] for k in ks]); par = {k: k for k in ks}
    def f(a):
        while par[a] != a: a = par[a]
        return a
    for i, j in t.query_pairs(17): par[f(ks[i])] = f(ks[j])
    grp = {}
    for k in ks: grp.setdefault(f(k), []).append(k)
    for r, l in grp.items():
        if len(l) == 1: continue
        p = np.mean([g.p[k] for k in l], 0); edge = [g.p[k] for k in l if max(map(abs, g.p[k])) > R - 3]
        if edge: p = edge[0]
        for k in l:
            if k != r: del g.p[k]
        g.p[r] = tuple(map(float, p)); st = set(l)
        for i in list(g.e):
            e = g.e[i]; ch = 0
            for q, w in ((0, "a"), (1, "b")):
                if e[w] in st: e[w] = r; e["c"] = bend(e["c"], q, g.p[r])
            if e["a"] == e["b"] and LineString(e["c"]).length < 90: drop(g, i)
    ad = g.at()
    for n, l in ad.items(): # 거의 겹치는 길은 하나만
        l = [i for i in l if i in g.e]
        for x in range(len(l)):
            for y in range(x + 1, len(l)):
                i, j = l[x], l[y]
                if i not in g.e or j not in g.e or i == j: continue
                d = abs(math.remainder(g.dirn(i, n, 30) - g.dirn(j, n, 30), 2 * math.pi))
                if d < .62:
                    li, lj = LineString(g.e[i]["c"]).length, LineString(g.e[j]["c"]).length; v = (on(g.e[i]), g.e[i]["k"] == "main", li) < (on(g.e[j]), g.e[j]["k"] == "main", lj); drop(g, i if v else j)
    for _ in range(6): # 막다른 길
        ad = g.at(); k = 0
        for n, l in ad.items():
            if len(l) == 0: del g.p[n]; continue
            if len(l) == 1 and max(map(abs, g.p[n])) < R - 12 and l[0] in g.e: drop(g, l[0]); k += 1
        if not k: break
    ad = g.at()
    for n, l in ad.items(): # 이어지는 두 길은 하나로
        if len(l) != 2 or l[0] == l[1]: continue
        i, j = l
        if i not in g.e or j not in g.e: continue
        a, b = g.e[i], g.e[j]
        if a["k"] != b["k"]:
            if LineString(a["c"]).length + LineString(b["c"]).length < 260: a["k"] = b["k"] = "main"
            else: continue
        ca = a["c"] if a["b"] == n else a["c"][::-1]; cb = b["c"] if b["a"] == n else b["c"][::-1]; na = a["a"] if a["b"] == n else a["b"]; nb = b["b"] if b["a"] == n else b["a"]
        if na == nb: continue
        drop(g, i); drop(g, j); g.edge(na, nb, ca + cb[1:], a["k"]); del g.p[n]

def split(g, i, p):
    """길 i의 p에서 새 교차로"""
    e = g.e[i]; l = LineString(e["c"]); s = l.project(Point(p)); n = g.node(l.interpolate(s).coords[0]); a, b = substring(l, 0, s), substring(l, s, l.length); drop(g, i)
    g.edge(e["a"], n, a.coords, e["k"]); g.edge(n, e["b"], b.coords, e["k"]); return n

def smooth_line(l): # 모난 곳을 다듬는다
    c = np.array(resample(l, 6))
    for _ in range(3): c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
    return [tuple(q) for q in c]

def interchanges(g, hw):
    """고속도로가 큰길과 만나는 곳에 나들목을 놓는다"""
    out = []; lines = [LineString(resample(l.coords, 7)) for l in hw]
    for hi, l in enumerate(lines):
        cand = []
        for i, e in g.e.items():
            x = l.intersection(LineString(e["c"]))
            if x.is_empty or x.geom_type != "Point": continue
            s = l.project(x)
            if s < 180 or s > l.length - 180: continue
            a, b = l.interpolate(s - 3), l.interpolate(s + 3); el = LineString(e["c"]); t = el.project(x); c, d = el.interpolate(max(0, t - 5)), el.interpolate(min(el.length, t + 5)); sn = abs(math.sin(math.atan2(b.y - a.y, b.x - a.x) - math.atan2(d.y - c.y, d.x - c.x)))
            if min(t, el.length - t) < 24: continue
            if sn < .74 or M.at(M.dl, x.x, x.y) < 60: continue
            if any(M.at(M.dl, *l.interpolate(s + q).coords[0]) < 22 for q in (-110, -60, 60, 110)): continue
            if any(o != hi and lines[o].distance(x) < 200 for o in range(len(lines))): continue
            ang = 0
            for q in (-100, 100): u, v = l.interpolate(s + q * .5), l.interpolate(s + q); ang += abs(math.remainder(math.atan2(v.y - u.y, v.x - u.x) - math.atan2(b.y - a.y, b.x - a.x) + (math.pi if q < 0 else 0), 2 * math.pi))
            cand.append((-(3 if e["k"] == "main" else 0) - sn + ang, s, i, x))
        cand.sort(key=lambda q: q[0]); got = []
        for sc, s, i, x in cand:
            if all(abs(s - q[0]) > 430 for q in got): got.append((s, i, x))
        out.append((l, sorted(got, key=lambda q: q[0])))
    return out

def offset(l, s, d, st=1.0):
    p = l.interpolate(s); a, b = l.interpolate(max(0, s - st)), l.interpolate(min(l.length, s + st)); L = math.hypot(b.x - a.x, b.y - a.y); ux, uz = (b.x - a.x) / L, (b.y - a.y) / L; return (p.x - uz * d, p.y + ux * d) # d > 0 오른쪽

RL = 134 # 나들목 길의 길이
def ramp_side(q): t = min(1, max(0, q / 52)); return 5 + 12.5 * t * t * (3 - 2 * t) # 갈라지는 곳에서 q미터 갔을 때 본선 가운데에서 떨어진 거리
def add_highway(g, inter):
    ends = {}; names = []
    # 진출입로와 부딪히는 낮은 길을 치운다
    for l, js in inter:
        for s, i, x in js:
            for sd in (1, -1):
                z = LineString([offset(l, s + q, sd * ramp_side(RL - abs(q))) for q in range(-RL + 8, RL - 7, 4)]).buffer(6)
                for k in list(g.e):
                    if k == i or g.e[k]["k"] == "main": continue
                    if LineString(g.e[k]["c"]).intersects(z): drop(g, k)
    for l, js in inter: # 해안도로로 내려오는 끝: 낮은 구간과 부딪히는 길을 치운다
        for p in M.ends(l):
            z = l.intersection(Point(p).buffer(170)).difference(Point(p).buffer(26)).buffer(13)
            for k in list(g.e):
                r = LineString(g.e[k]["c"])
                if r.intersects(z) and r.distance(Point(p)) > 6: log("고속도로 끝에서 치움", g.e[k]["k"], round(r.length)); drop(g, k)
    for _ in range(4): tidy(g)
    for l, js in inter:
        cut = {0.0: None, l.length: None}; ramps = []
        for s, _, x in js:
            i = min(g.e, key=lambda k: LineString(g.e[k]["c"]).distance(x) + (0 if g.e[k]["k"] != "hw" else 1e9)) if g.e else None
            rd = LineString(g.e[i]["c"]); ok = True; ns = []
            for sd in (1, -1):
                off = LineString([offset(l, s + q, sd * 17.5) for q in range(-40, 41, 4)]); X = off.intersection(rd)
                if X.is_empty: ok = False; break
                ns.append((sd, X.centroid)); z = LineString([offset(l, s + q, sd * ramp_side(RL - abs(q))) for q in range(-RL + 6, RL - 5, 4)]).buffer(8)
                if any(z.intersection(LineString(q["c"])).difference(X.centroid.buffer(34)).length > 1 for q in g.e.values() if q["k"] == "main"): ok = False; break # 진출입로가 다른 큰길 위를 낮게 지나간다
            if not ok or rd.distance(x) > 2: log("나들목 포기", round(x.x), round(x.y)); continue
            for sd, X in ns:
                near = min(g.p, key=lambda k: dist(g.p[k], (X.x, X.y)))
                if dist(g.p[near], (X.x, X.y)) < 14: n = near
                else: i = min((k for k in g.e if g.e[k]["k"] not in ("hw", "ramp")), key=lambda k: LineString(g.e[k]["c"]).distance(X)); n = split(g, i, (X.x, X.y))
                for e in (-1, 1): # e*sd: 고속도로 진행 방향으로 앞/뒤. 오른쪽(sd=1)은 정방향 차로
                    s1 = l.project(Point(g.p[n])) + e * 4; D = s + e * RL - s1; c = [offset(l, s1 + D * (1 - t / 30), sd * ramp_side(abs(D) * t / 30)) for t in range(31)]
                    c[-1] = g.p[n]; off_ = (e * sd) < 0; ramps.append((s + e * RL, n, c, off_))
            cut[s - RL] = None; cut[s + RL] = None; names.append((s, l, (x.x, x.y)))
        ks = sorted(cut)
        for k in ks:
            p = l.interpolate(k).coords[0]; near = [n for n in ends if dist(ends[n], p) < 3]
            cut[k] = near[0] if near else g.node(p); ends[cut[k]] = p
        for a, b in zip(ks, ks[1:]): g.edge(cut[a], cut[b], resample(substring(l, a, b).coords, 7), "hw")
        for k, n, c, off_ in ramps: # 한 방향: a -> b
            if off_: g.edge(cut[k], n, c, "ramp", 1)
            else: g.edge(n, cut[k], c[::-1], "ramp", 1)
    # 횡단 고속도로가 본선에 붙는 곳
    for n in list(ends):
        if n not in g.p: continue
        l = [i for i in g.at()[n]]
        if len(l) == 1 and max(map(abs, g.p[n])) < R - 5:
            if any(dist(g.p[n], q) < 8 for q, _ in ((e, 0) for h, _j in inter for e in M.ends(h))): # 해안도로에 붙인다
                i = min((k for k in g.e if g.e[k]["k"] not in ("hw", "ramp")), key=lambda k: LineString(g.e[k]["c"]).distance(Point(g.p[n]))); near = min((k for k in g.p if k != n and any(g.e[q]["k"] not in ("hw", "ramp") for q in g.at()[k])), key=lambda k: dist(g.p[k], g.p[n])); log("고속도로 끝", [round(v) for v in g.p[n]], "가장 가까운 길 %.0f 교차로 %.0f" % (LineString(g.e[i]["c"]).distance(Point(g.p[n])), dist(g.p[near], g.p[n])))
                m = near if dist(g.p[near], g.p[n]) < 24 else split(g, i, g.p[n]); M.LOW.append(m)
                for w in "ab":
                    if g.e[l[0]][w] == n: g.e[l[0]][w] = m; g.e[l[0]]["c"] = bend(g.e[l[0]]["c"], 0 if w == "a" else 1, g.p[m])
                del g.p[n]; continue
            i = min((k for k in g.e if g.e[k]["k"] == "hw" and k != l[0] and n not in (g.e[k]["a"], g.e[k]["b"])), key=lambda k: LineString(g.e[k]["c"]).distance(Point(g.p[n]))); d = LineString(g.e[i]["c"]).distance(Point(g.p[n]))
            if d > 6: log("끊긴 고속도로 끝", g.p[n], d); continue
            m = split(g, i, g.p[n])
            for w in "ab":
                if g.e[l[0]][w] == n: g.e[l[0]][w] = m; g.e[l[0]]["c"] = bend(g.e[l[0]]["c"], 0 if w == "a" else 1, g.p[m])
            del g.p[n]
    return names

# ---------- 높이 ----------
def bil(A, x, z, r=R, s=S):
    o = nd.map_coordinates(A, [(np.atleast_1d(z).astype(float) + r) / s, (np.atleast_1d(x).astype(float) + r) / s], order=1, mode="nearest"); return o if np.ndim(x) else float(o[0])

def heights(g):
    """길을 따라 완만한 높이를 구하고, 땅을 길에 맞춰 깎는다. 다리와 고속도로는 따로 높이를 준다"""
    for e in g.e.values():
        if e["k"] not in ("hw", "ramp"): e["c"] = smooth_line(LineString(e["c"]))
        e["c"][0] = g.p[e["a"]]; e["c"][-1] = g.p[e["b"]]
        if e["k"] == "main" and (bil(M.dl, *np.array(e["c"]).T) < 3).any(): e["k"] = "bridge"
    idx = {n: i for i, n in enumerate(g.p)}; P = [g.p[n] for n in g.p]; A, B, W = [], [], []; use = [False] * len(P)
    for e in g.e.values():
        if e["k"] in ("hw", "ramp", "bridge"): continue
        use[idx[e["a"]]] = use[idx[e["b"]]] = True; q = [idx[e["a"]]]
        for c in e["c"][1:-1]: q.append(len(P)); P.append(c); use.append(True)
        q.append(idx[e["b"]]); e["q"] = q; A += q[:-1]; B += q[1:]
    P = np.array(P); A = np.array(A); B = np.array(B); h0 = np.maximum(bil(nd.gaussian_filter(M.H, 3), P[:, 0], P[:, 1]), 2.2); h = h0.copy(); deg = np.bincount(np.r_[A, B], minlength=len(P)).clip(1)
    for _ in range(500):
        s = np.bincount(A, h[B], len(P)) + np.bincount(B, h[A], len(P)); h += .6 * (s / deg - h) + .012 * (h0 - h)
    sl = np.abs(h[A] - h[B]) / np.hypot(*(P[A] - P[B]).T).clip(1); log("길 비탈 최대 %.2f, 99%% %.2f" % (sl.max(), np.quantile(sl, .99)))
    for e in g.e.values():
        if "q" in e: e["h"] = [float(h[i]) for i in e.pop("q")]
    # 땅 깎기
    pts, hs, wd = [], [], []
    for e in g.e.values():
        if "h" not in e: continue
        c = np.array(e["c"]); n = 3; t = np.linspace(0, len(c) - 1, (len(c) - 1) * n + 1); i = np.minimum(t.astype(int), len(c) - 2); f = t - i; pts.append(c[i] * (1 - f)[:, None] + c[i + 1] * f[:, None]); q = np.array(e["h"]); hs.append(q[i] * (1 - f) + q[i + 1] * f); wd.append(np.full(len(t), hwid(e)))
    pts = np.concatenate(pts); hs = np.concatenate(hs); wd = np.concatenate(wd); tr = cKDTree(pts); d, i = tr.query(np.c_[M.X.ravel(), M.Z.ravel()], 6, distance_upper_bound=60); ok = np.isfinite(d); i = np.where(ok, i, 0); w = np.where(ok, 1 / (d + 1.5) ** 3, 0); sw = w.sum(1); rh = (w * hs[i]).sum(1) / np.maximum(sw, 1e-12); dd = np.where(ok[:, 0], d[:, 0] - wd[i[:, 0]], 99)
    k = 1 - np.clip((dd - 5) / 26, 0, 1); k = (k * k * (3 - 2 * k)).reshape(N, N); H = M.H * (1 - k) + rh.reshape(N, N) * k; H = np.where(M.isl | (dd.reshape(N, N) < 3), H, M.H); M.H2 = H
    log("땅 깎음")
    for e in g.e.values():
        if e["k"] == "bridge":
            c = np.array(e["c"]); L = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; a, b = (float(bil(H, *g.p[e[w]])) for w in "ab"); t = L / L[-1]; m = np.minimum(L, L[-1] - L); u = np.clip((m - 4) / min(110, L[-1] * .42), 0, 1); e["h"] = [float(v) for v in a + (b - a) * t + (13.5 - max(a, b) * .5) * u * u * (3 - 2 * u)]
    # 고속도로: 땅보다 8m 넘게, 강 위에서는 더 높게
    hn = {}
    P, A, B, ref = [], [], [], []; idx = {}
    for e in g.e.values():
        if e["k"] != "hw": continue
        q = []
        for j, c in enumerate(e["c"]):
            n = e["a"] if j == 0 else e["b"] if j == len(e["c"]) - 1 else None
            if n is None or n not in idx:
                if n: idx[n] = len(P)
                q.append(len(P)); P.append(c)
            else: q.append(idx[n])
        e["q"] = q; A += q[:-1]; B += q[1:]
    P = np.array(P); A = np.array(A); B = np.array(B); gd = np.maximum(nd.maximum_filter(H, 7), 0); wet = bil(M.dw, *P.T) > 5; ref = bil(gd, *P.T) + 8.0; ref = np.where(wet, 17.0, ref); h = ref.copy(); deg = np.bincount(np.r_[A, B], minlength=len(P)).clip(1); lo = bil(H, *P.T) + 7.2
    for e in g.e.values(): # 다리 위를 지날 때는 다리보다 높게
        if e["k"] == "bridge": D, j = cKDTree(np.array(e["c"])).query(P); u = D < 22; lo[u] = np.maximum(lo[u], np.array(e["h"])[j[u]] + 8); ref[u] = np.maximum(ref[u], lo[u] + .5); wet = wet & ~u
    cap = np.full(len(P), 1e9)
    for n in M.LOW: d = np.hypot(*(P - np.array(g.p[n])).T); cap = np.minimum(cap, float(bil(H, *g.p[n])) + .05 + np.clip(d - 12, 0, None) ** 1.0 * .062 * np.clip((d - 12) / 40, 0, 1)) # 끝은 비탈로 내려온다
    lo = np.minimum(lo, cap); ref = np.minimum(ref, cap); h = np.minimum(h, cap)
    for _ in range(900): s = np.bincount(A, h[B], len(P)) + np.bincount(B, h[A], len(P)); h += .6 * (s / deg - h) + .004 * (ref - h); h = np.minimum(np.maximum(h, np.where(wet, 9, lo)), cap)
    for _ in range(12): s = np.bincount(A, h[B], len(P)) + np.bincount(B, h[A], len(P)); h += .5 * (s / deg - h); h = np.where(cap < 1, cap, np.minimum(h, cap + .3))
    for e in g.e.values():
        if e["k"] == "hw": e["h"] = [float(h[i]) for i in e.pop("q")]
        if e["k"] == "ramp": e["ra"] = 1
    log("고속도로 높이 %.0f~%.0f" % (h.min(), h.max()))
    hw = [(LineString(e["c"]), e) for e in g.e.values() if e["k"] == "hw"]
    for e in g.e.values():
        if e["k"] != "ramp": continue
        up = 0 if any(e["a"] in (x["a"], x["b"]) for _, x in hw) else 1; c = e["c"] if up == 0 else e["c"][::-1]; o = []; Q = np.r_[0, np.cumsum([dist(u, v) for u, v in zip(c, c[1:])])]; q0 = next(Q[j] for j, p in enumerate(c) if j > 1 and min(q[0].distance(Point(p)) for q in hw) > 12.2)
        for j, p in enumerate(c):
            l, x = min(hw, key=lambda q: q[0].distance(Point(p))); s = l.project(Point(p)); L = np.r_[0, np.cumsum([dist(u, v) for u, v in zip(x["c"], x["c"][1:])])]; top = float(np.interp(s, L, x["h"])); gr = float(bil(H, *p)); t = min(1, max(0, (Q[j] - q0) / (Q[-1] - 5 - q0))); t = .75 * t + .25 * t * t * (3 - 2 * t); o.append(top * (1 - t) + (gr + .05) * t)
        e["h"] = o if up == 0 else o[::-1]
    pts, hs, wd = [], [], [] # 낮은 다리 끝과 진출입로 밑의 땅은 상판보다 낮게
    for e in g.e.values():
        if e["k"] not in ("ramp", "bridge", "hw"): continue
        c = np.array(e["c"]); t = np.linspace(0, len(c) - 1, (len(c) - 1) * 4 + 1); i = np.minimum(t.astype(int), len(c) - 2); f = t - i; pts.append(c[i] * (1 - f)[:, None] + c[i + 1] * f[:, None]); q = np.array(e["h"]); hs.append(q[i] * (1 - f) + q[i + 1] * f); wd.append(np.full(len(t), hwid(e)))
    pts = np.concatenate(pts); hs = np.concatenate(hs); wd = np.concatenate(wd); d, i = cKDTree(pts).query(np.c_[M.X.ravel(), M.Z.ravel()], distance_upper_bound=16); i = np.where(np.isfinite(d), i, 0); m = (d < wd[i] + 4).reshape(N, N); H = np.where(m & M.isl, np.minimum(H, hs[i].reshape(N, N) - .12), H); M.H2 = H
    for n in M.LOW: # 고속도로가 내려온 끝: 땅이 상판에 닿아 있어서 옆으로 빠질 수 있다
        r = np.hypot(M.X - g.p[n][0], M.Z - g.p[n][1]); u = np.clip((d.reshape(N, N) - 11) / 12, 0, 1); u = np.where(np.isfinite(d.reshape(N, N)), u, 1); k = (1 - u) * np.clip((75 - r) / 25, 0, 1); H = H * (1 - k) + (hs[i].reshape(N, N) - .1) * k; M.H2 = H
    return H

def flatten(g):
    for n, (x, z, _, q, h) in SITE.items():
        if not q: continue
        d = np.hypot(M.X - x, M.Z - z); m = d < q; h = h or float(np.median(M.H2[m & M.isl])); k = 1 - np.clip((d - q) / max(8, q * .5), 0, 1); k = k * k * (3 - 2 * k); M.H2 = np.where(M.isl | m, M.H2 * (1 - k) + h * k, M.H2); M.isl = M.isl | m; SITE[n] = (x, z, _, q, h)
    # 물가를 부드럽게: 5m 칸의 계단이 보이지 않게 문지른다
    inn = nd.distance_transform_edt(M.isl) * S; out = nd.distance_transform_edt(~M.isl) * S; c = np.concatenate([np.array(e["c"]) for e in g.e.values() if e["k"] not in ("hw", "ramp")]); near = cKDTree(c).query(np.c_[M.X.ravel(), M.Z.ravel()])[0].reshape(N, N); M.H2 = np.where(M.isl, M.H2, np.minimum(-.25, -out * .12)); hb = nd.gaussian_filter(M.H2, 2.2); k = np.clip((30 - np.where(M.isl, inn, out)) / 12, 0, 1) * np.clip((near - 13) / 10, 0, 1); M.H2 = M.H2 * (1 - k) + hb * k

def hwid(e):
    if e["k"] != "st": return HWD[e["k"]]
    c = e["c"][len(e["c"]) // 2]; k = M.D[M.at(M.dist, *c)][8]; return HWD["old"] if k == "old" else HWD["sub"] if k == "sub" else HWD["st"]

# ---------- 건물 자리 ----------
LOT = { # 앞 폭 최소, 최대, 깊이, 도로에서 떨어진 거리, 옆 간격
 "tower": (22, 31, 27, .4, 0), "old": (9, 14, 12.5, .2, 0), "row": (7.5, 7.5, 12, 2.6, 0), "mid": (15, 20, 19, .3, 0), "fact": (22, 38, 28, 5, 7), "sub": (16.4, 16.4, 11, 7, .6), "beach": (11, 16, 13, .6, 1.2)}
def lots(g):
    land = [e for e in g.e.values() if e["k"] not in ("hw", "ramp")]; road = [LineString(e["c"]).buffer(hwid(e) + 3.3) for e in land]; up = [LineString(e["c"]).buffer(12.5 if e["k"] == "hw" else 7) for e in g.e.values() if e["k"] in ("hw", "ramp")]
    lines = [LineString(e["c"]) for e in land]; blocks = list(polygonize(unary_union(lines))); tr = STRtree(road); th = STRtree(up); edge = M.ALL.buffer(-13); out = []; bl = []; nogo = M.nogo.buffer(4).union(unary_union([Point(q[0], q[1]).buffer(max(q[3], 22)) for q in SITE.values()])).union(Point(M.STAD[:2]).buffer(M.STAD[2] + 6))
    for bi, b in enumerate(blocks):
        cut = [road[j] for j in tr.query(b)] + [up[j] for j in th.query(b)]; q = b.difference(unary_union(cut)).intersection(edge).difference(nogo).buffer(-1.5).buffer(1.5)
        for poly in getattr(q, "geoms", [q]):
            if poly.is_empty or poly.geom_type != "Polygon" or poly.area < 140: continue
            c = poly.representative_point(); k = M.D[M.at(M.dist, c.x, c.y)][8]; bl.append((poly, k)); placed = []; near = [(LineString(land[j]['c']), hwid(land[j])) for j in tr.query(poly.buffer(9))]; pp = shapely.prepared.prep(poly.buffer(.7)); ring = LineString(list(shapely.geometry.polygon.orient(poly, 1).exterior.coords)); L = ring.length; s = 0.0; start = len(out)
            # 큰 모서리에서 시작
            while s < L - 6:
                p0 = ring.interpolate(s); kk = M.D[M.at(M.dist, p0.x, p0.y)][8]; w0, w1, d, back, gap = LOT[kk]; done = False
                if kk == "row" and rnd.random() < .0: pass
                for w in (rnd.uniform(w0, w1), w0, w0 * .8):
                    if done or s + w > L + w * .3: break
                    a = ring.interpolate(s); e = ring.interpolate(min(s + w, L)); ch = math.hypot(e.x - a.x, e.y - a.y)
                    if ch < w * .93: continue
                    ux, uz = (e.x - a.x) / ch, (e.y - a.y) / ch; nx, nz = -uz, ux # 안쪽
                    mid = [ring.interpolate(s + w * f) for f in (.25, .5, .75)]; bulge = max(0, max((m.x - a.x) * nx + (m.y - a.y) * nz for m in mid)) # 앞선이 안으로 휜 만큼 물러난다
                    for dd in (d * rnd.uniform(.92, 1.08) if kk not in ("sub", "row") else d, d * .75):
                        bk = back + bulge; x0, z0 = a.x + nx * bk, a.y + nz * bk; W = ch - gap; o = gap / 2; P = Polygon([(x0 + ux * o, z0 + uz * o), (x0 + ux * (o + W), z0 + uz * (o + W)), (x0 + ux * (o + W) + nx * dd, z0 + uz * (o + W) + nz * dd), (x0 + ux * o + nx * dd, z0 + uz * o + nz * dd)])
                        if not pp.contains(P): continue
                        Q = P.buffer(-.15)
                        if any(Q.intersects(z) for z in placed): continue
                        cx, cz = P.centroid.coords[0]; hh = bil(M.H2, [q[0] for q in P.exterior.coords[:4]], [q[1] for q in P.exterior.coords[:4]])
                        if hh.max() - hh.min() > (6.5 if kk != "sub" else 5): continue
                        fx, fz = a.x + ux * ch / 2, a.y + uz * ch / 2
                        if not any(l.distance(Point(fx, fz)) < hw_ + 7.5 for l, hw_ in near): continue # 길을 보는 자리만
                        hf = float(bil(M.H2, x0 + ux * ch / 2, z0 + uz * ch / 2))
                        # yaw: 건물의 앞(+z 지역축)이 길을 본다
                        out.append([round(cx, 2), round(cz, 2), round(math.atan2(-nx, -nz), 4), round(W, 2), round(dd, 2), kk, round(max(hf, hh.min()), 2), round(float(hf - hh.min()), 2), bi]); placed.append(P); done = True; s += w + (.05 if gap == 0 else 0); break
                if not done: s += 2.0
            # 모서리 건물 표시는 게임에서 필요 없음
    return blocks, bl, out

# ---------- 바닥 그림 ----------
def surfaces(g, bl):
    polys = unary_union([LineString(e["c"]).buffer(hwid(e)) for e in g.e.values() if e["k"] not in ("hw", "ramp", "bridge")] + [LineString(e["c"]).buffer(3.6).intersection(M.ALL) for e in g.e.values() if e["k"] == "ramp" and 0]); polys = polys.buffer(5).buffer(-5); n = 1501; a = np.linspace(-R, R, n); x, z = np.meshgrid(a, a)
    pts = []
    for p in getattr(polys, "geoms", [polys]):
        for r in [p.exterior] + list(p.interiors):
            l = r.length; c = shapely.line_interpolate_point(LineString(r.coords), np.arange(0, l, .5)); pts.append(shapely.get_coordinates(c))
    d, _ = cKDTree(np.concatenate(pts)).query(np.c_[x.ravel(), z.ravel()], workers=-1, distance_upper_bound=40); d = np.minimum(d, 40).reshape(n, n); shapely.prepare(polys); ins = shapely.contains_xy(polys, x.ravel(), z.ravel()).reshape(n, n); sdf = np.where(ins, -d, d).astype("f2"); log("길 거리 지도")
    n2 = 1201; a = np.linspace(-R, R, n2); x, z = np.meshgrid(a, a); W = np.zeros((n2, n2, 4)); from PIL import Image, ImageDraw
    def ras(ps):
        im = Image.new("L", (n2, n2)); dr = ImageDraw.Draw(im)
        for p in ps:
            for q in getattr(p, "geoms", [p]):
                if q.geom_type == "Polygon" and not q.is_empty: dr.polygon([((u + R) / 2.5, (v + R) / 2.5) for u, v in q.exterior.coords], fill=1)
                if q.geom_type == "Polygon": [dr.polygon([((u + R) / 2.5, (v + R) / 2.5) for u, v in h.coords], fill=0) for h in q.interiors]
        return np.array(im, float)
    urb = ("tower", "old", "mid", "beach"); sd2 = bil(sdf.astype(float), x.ravel(), z.ravel(), R, 2).reshape(n2, n2); kd = np.array([{"tower": 0, "old": 0, "mid": 0, "beach": 0, "row": 1, "fact": 2, "sub": 3}[d[8]] for d in M.D])[M.dist]; kd = kd[np.clip(np.rint((z + R) / S).astype(int), 0, N - 1), np.clip(np.rint((x + R) / S).astype(int), 0, N - 1)]
    walk = np.clip(np.where(kd == 3, 2.6, 4.4) - sd2 + .5, 0, 1); core = ras([p for p, k in bl if k in urb]); W[..., 0] = np.maximum(walk, core)
    sand = bil((M.who["spit"] | (M.who["west"] & (M.Z > 400) & (M.Z < 760)) | (M.who["mid"] & (M.X < -330) & (M.Z > -260) & (M.Z < 120))).astype(float), x.ravel(), z.ravel()).reshape(n2, n2); dl2 = bil(M.dl, x.ravel(), z.ravel()).reshape(n2, n2)
    W[..., 1] = np.clip(sand * 1.0 * np.clip((52 - dl2) / 14, 0, 1), 0, 1) * (1 - W[..., 0]); W[..., 2] = np.maximum(ras([p.difference(p.buffer(-50)) if p.area > 14000 else p for p, k in bl if k == "fact"]) * (sd2 > 4), ras([M.AIR.intersection(M.ALL.buffer(-14)).intersection(Polygon([(960, 610), (1290, 500), (1290, 760), (1010, 940)]))])) * (1 - W[..., 0])
    W[..., 3] = ras([p for k, p in M.PARKS.items() if k not in ("놀이공원", "하버 파크", "시티 칼리지")]); fun = ras([M.PARKS["놀이공원"]]); W[..., 0] = np.maximum(W[..., 0], fun); W = nd.gaussian_filter(W, (.6, .6, 0)); log("바닥 종류")
    return sdf, (W * 255).clip(0, 255).astype("u1")

def setbacks(g):
    ad = g.at(); sb = {}
    for n, l in ad.items():
        a = sorted((g.dirn(i, n, 16), i) for i in l); m = len(a); low = n in M.LOW; fork = sum(g.e[i]["k"] == "hw" for i in l) > 2
        for j, (t, i) in enumerate(a):
            e = g.e[i]; w = hwid(e); d = 0
            for t2, i2 in ((a[(j + 1) % m]), (a[j - 1])):
                if i2 == i or not low and (e["k"] in ("hw", "ramp") or g.e[i2]["k"] in ("hw", "ramp")): continue
                th = abs(math.remainder(t2 - t, 2 * math.pi)); w2 = hwid(g.e[i2]); s = max(.35, math.sin(th)) if th < 2.7 else 1
                d = max(d, (w2 + w * math.cos(th)) / s if th < 2.7 else 0)
            if fork: sb[(i, n)] = 16; continue # 고속도로끼리 갈라지는 곳은 크게 돈다
            if e["k"] == "ramp": sb[(i, n)] = 12 if any(g.e[q]["k"] == "hw" for q in l) else 8; continue
            sb[(i, n)] = min(30, max(d + 1.5 if d else 0, 0)) if m > 1 else 0
    return sb

if __name__ == "__main__":
    g, hw, city = build(); log("도로", len(g.p), len(g.e)); inter = interchanges(g, hw); names = add_highway(g, inter); log("나들목", len(names), "도로", len(g.p), len(g.e))
    heights(g); flatten(g); blocks, bl, L = lots(g); log("블록", len(blocks), "건물 자리", len(L)); sdf, W = surfaces(g, bl); sb = setbacks(g)
    # 이어진 덩어리 확인
    par = {n: n for n in g.p}
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for e in g.e.values(): par[f(e["a"])] = f(e["b"])
    cnt = {}
    for n in g.p: cnt[f(n)] = cnt.get(f(n), 0) + 1
    log("이어진 덩어리", sorted(cnt.values(), reverse=True)[:8]); big = max(cnt, key=cnt.get)
    for n in [n for n in g.p if f(n) != big]: del g.p[n]
    for i in [i for i, e in g.e.items() if e["a"] not in g.p]: del g.e[i]
    # 바깥은 바다: 지도 끝 너머로 450m 이어진다
    m = 90; H = np.pad(M.H2, m, mode="edge"); assert H[0].max() < 0 and H[-1].max() < 0 and H[:, 0].max() < 0 and H[:, -1].max() < 0
    os.makedirs("assets/world", exist_ok=True); w = lambda f, a: open("assets/world/" + f, "wb").write(zlib.compress(a.tobytes(), 9))
    w("height.bin", H.astype("<f4")); w("sdf.bin", sdf.astype("<f2")); w("ground.bin", W); w("place.bin", M.dist.astype("u1")[::2, ::2]); pk = np.zeros((N, N), "u1")
    for j, p in enumerate(M.PARKS.values()): pk[M.raster(p)] = j + 1
    pk[M.raster(M.AIR)] = 20; pk[~M.isl] = 255; w("park.bin", pk[::2, ::2]); dry = (M.H2 > 1.1)[::2, ::2]; iz, ix = nd.distance_transform_edt(~dry, return_distances=False, return_indices=True); w("dry.bin", np.stack([ix, iz], -1).astype("<u2"))
    ni = {k: i for i, k in enumerate(g.p)}; E = []
    for i, e in g.e.items(): E.append(dict(a=ni[e["a"]], b=ni[e["b"]], k=e["k"], w=hwid(e), one=e["one"], sa=round(sb[(i, e["a"])], 1), sb=round(sb[(i, e["b"])], 1), p=[round(v, 2) for c in e["c"] for v in c], h=[round(v, 2) for v in e["h"]]))
    json.dump(dict(nodes=[[round(v, 2) for v in p] for p in g.p.values()], edges=E, lots=L, blocks=[[k, [round(v, 1) for c in p.simplify(.5).exterior.coords[:-1] for v in c]] for p, k in bl], places=[[d[0], d[1], d[2], d[8]] for d in M.D], parks=[[k, [round(v) for c in p.intersection(M.ALL).exterior.coords[:-1] for v in c]] for k, p in M.PARKS.items()], exits=[[round(x[2][0], 1), round(x[2][1], 1)] for x in names], stad=M.STAD, sites=dict({k: [v[0], v[1], v[2], round(v[4] or 3.2, 2)] for k, v in SITE.items()}, plaza=[*[round(q, 2) for q in min(g.p.values(), key=lambda q: math.hypot(q[0] + 20, q[1] + 100))], 0, 9])), open("assets/world/world.json", "w"), ensure_ascii=False, separators=(",", ":"))
    log("저장", {f: os.path.getsize("assets/world/" + f) // 1024 for f in os.listdir("assets/world") if not f.endswith(".import")}); L_ = {}
    for e in E: L_[e["k"]] = L_.get(e["k"], 0) + 1
    log(L_, "종류별 건물", {k: sum(1 for q in L if q[5] == k) for k in LOT})
    if len(sys.argv) > 1: # 그림으로 확인
        from PIL import Image, ImageDraw
        q = .8; im = Image.fromarray(np.uint8(np.clip(np.where(M.isl, 90 + M.H2 * 1.4, 40), 0, 255))).resize((2400, 2400)).convert("RGB"); d = ImageDraw.Draw(im); pt = lambda c: [((x + R) * q, (z + R) * q) for x, z in c]; col = dict(st=(230, 230, 230), main=(255, 240, 170), bridge=(120, 220, 255), hw=(255, 160, 40), ramp=(255, 80, 80))
        for l in L: c, s = math.cos(l[2]), math.sin(l[2]); d.polygon(pt([(l[0] + c * u * l[3] / 2 + s * v * l[4] / 2, l[1] - s * u * l[3] / 2 + c * v * l[4] / 2) for u, v in ((1, 1), (-1, 1), (-1, -1), (1, -1))]), fill={"tower": (90, 110, 160), "old": (170, 90, 70), "row": (180, 120, 90), "mid": (140, 140, 140), "fact": (110, 100, 80), "sub": (200, 180, 140), "beach": (220, 170, 110)}[l[5]])
        for e in g.e.values(): d.line(pt(e["c"]), fill=col[e["k"]], width=int(2 * hwid(e) * q))
        for p in g.p.values(): x, y = pt([p])[0]; d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(200, 0, 90))
        im.save(sys.argv[1])
