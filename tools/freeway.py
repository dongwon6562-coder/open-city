"""시골 고속도로와 나들목. land.py가 땅길을 다 놓은 뒤에 부른다.
땅에 붙어 달리다가 다른 길을 만나면 둑을 타고 올라 넘어가고, 큰길과 만나는 곳에는 네 갈래 나들목을 놓는다."""
import math
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from shapely.geometry import LineString, Point
from shapely.ops import substring

W, RW, RL, UP = 8.6, 3.5, 150, 7.4 # 본선과 진출입로의 반너비, 나들목 길이, 다른 길 위로 띄우는 높이
# 이름, 지나는 자리, 시작이 도시 고속도로에 붙나(city) 다른 시골 고속도로에 붙나(way), 땅길에서 끝나나(road)
WAYS = [("노스 고속도로", [(430,-1452),(455,-1700),(440,-2050),(520,-2420),(640,-2800),(700,-3230),(860,-3560),(1120,-3820),(1300,-4180),(1330,-4650),(1290,-5150),(1330,-5600),(1300,-5950),(1230,-6215)], "city", "road"),
 ("레이크 고속도로", [(-520,-1478),(-520,-1700),(-470,-2050),(-430,-2400),(-470,-2800),(-520,-3250),(-480,-3650),(-405,-4000),(-390,-4400),(-420,-4850),(-400,-5300),(-330,-5650),(-240,-5905)], "city", "road"),
 ("헤이필드 고속도로", [(560,-2540),(900,-2600),(1350,-2640),(1800,-2560),(2250,-2380),(2650,-2230),(3120,-2280),(3480,-2050),(3600,-1600),(3560,-1100),(3640,-650),(3800,-330),(3905,-235)], "way", "road"),
 ("웨스트 고속도로", [(-445,-2620),(-900,-2690),(-1350,-2790),(-1850,-2720),(-2300,-2480),(-2650,-2100),(-2880,-1600),(-2900,-1100),(-2870,-600),(-2810,-260),(-2700,-5)], "way", "road")]

def curve(pts, closed=False, step=20):
    p = np.array(pts, float); n = len(p); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]) if closed else (p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)])
        m = max(2, int(np.hypot(*(c - b)) / step))
        for q in range(m): t = q / m; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(p[-1])
    return np.array(out)
def poly(e): return np.array(e["p"], float).reshape(-1, 2)
def arc(c): return np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
def offset(l, s, o): a = l.interpolate(min(max(s - 1, 0), l.length - 2)); b = l.interpolate(min(max(s + 1, 2), l.length)); p = l.interpolate(min(max(s, 0), l.length)); u, v = b.x - a.x, b.y - a.y; q = math.hypot(u, v); return (p.x - v / q * o, p.y + u / q * o)
def side(q): t = min(1, max(0, q / 60)); return 5 + 12.5 * t * t * (3 - 2 * t)
def even(c, st): l = LineString(c); n = max(1, round(l.length / st)); return [l.interpolate(i / n, True).coords[0] for i in range(n + 1)]

def build(nodes, edges, H, X, Z, log):
    X0, Z0, S = X[0, 0], Z[0, 0], X[0, 1] - X[0, 0]
    bil = lambda A, p: nd.map_coordinates(A, [(np.asarray(p)[:, 1] - Z0) / S, (np.asarray(p)[:, 0] - X0) / S], order=1, mode="nearest")
    low = nd.gaussian_filter(np.maximum(H, 0), 16); done = []; sites = []; keep = [] # 고속도로를 얹기 전에 길마다 자리를 기억한다
    def edge(a, b, k, c, h, nm, **o): edges.append(dict(dict(a=a, b=b, k=k, w=W if k == "hw" else RW, one=0 if k == "hw" else 1, sa=0, sb=0, p=[round(float(v), 2) for q in c for v in q], h=[round(float(v), 2) for v in h], nm=nm), **o)); return edges[-1]
    def node(p): nodes.append([round(float(p[0]), 2), round(float(p[1]), 2)]); return len(nodes) - 1
    def split(e, p, gap=26): # 길을 p에서 나눈 교차로 번호
        c = poly(e); l = LineString(c); s = l.project(Point(p)); q = arc(c)
        if s < gap: return e["a"]
        if s > l.length - gap: return e["b"]
        n = node(l.interpolate(s).coords[0]); hs = np.interp(s, q, e["h"]); i = int(np.searchsorted(q, s)); o = dict(e)
        o.update(a=n, sa=9.5 if e["k"] != "hw" else 0, p=[nodes[n][0], nodes[n][1]] + e["p"][i * 2:], h=[round(float(hs), 2)] + e["h"][i:]); e.update(b=n, sb=9.5 if e["k"] != "hw" else 0, p=e["p"][:i * 2] + [nodes[n][0], nodes[n][1]], h=e["h"][:i] + [round(float(hs), 2)])
        edges.append(o); return n
    def fix(l, s, h, at, slope): # 자리마다 넘어야 할 높이 위로, 비탈은 slope보다 눕게
        for s0, v in at: h = np.maximum(h, v - slope * np.maximum(np.abs(s - s0) - 16, 0))
        return h
    for nm, pts, kind, end in WAYS:
        c = curve(pts, step=12); start = Point(c[0]); hw = [e for e in edges if e["k"] == "hw"]; e0 = min(hw, key=lambda e: LineString(poly(e)).distance(start)); l0 = LineString(poly(e0)); p0 = l0.interpolate(l0.project(start)); h0 = float(np.interp(l0.project(start), arc(poly(e0)), e0["h"]))
        gr = [e for e in edges if e["k"] in ("main", "st")]; e1 = min((e for e in gr if e["k"] == "main"), key=lambda e: LineString(poly(e)).distance(Point(c[-1]))); l1 = LineString(poly(e1)); s1 = l1.project(Point(c[-1])); p1 = l1.interpolate(s1); h1 = float(np.interp(s1, arc(poly(e1)), e1["h"]))
        c[0] = p0.coords[0]; c[-1] = p1.coords[0]; c = np.array(even(c, 12))
        for _ in range(12): c[1:-1] = c[1:-1] * .5 + (c[:-2] + c[2:]) * .25
        l = LineString(c); c = np.array(even(c, 12)); s = arc(c); L = s[-1]; nat = bil(H, c); ref = bil(low, c) + .5; wet = nat < .8; ups = [(v, 6.0) for v in s[wet]]; X_ = []
        for e in edges:
            if e["k"] in ("hw", "ramp") or e is e1: continue
            q = l.intersection(LineString(poly(e)))
            for p in getattr(q, "geoms", [q]):
                if p.is_empty or p.geom_type != "Point": continue
                v = l.project(p); u = LineString(poly(e)).project(p); hr = float(np.interp(u, arc(poly(e)), e["h"])); d = lambda g, t: np.subtract(g.interpolate(min(t + 5, g.length)).coords[0], g.interpolate(max(t - 5, 0)).coords[0]); a, b = d(l, v), d(LineString(poly(e)), u); si = abs(a[0] * b[1] - a[1] * b[0]) / np.hypot(*a) / np.hypot(*b)
                ups.append((v, hr + UP)); X_.append((v, e, hr, si, p.coords[0]))
        h = fix(l, s, ref, ups, .05); lo = fix(l, s, np.full(len(s), -9.0), ups, .05); cap = h1 + .05 + np.clip(L - s - 16, 0, None) * .055 * np.clip((L - s - 16) / 60, 0, 1); top = h0 + s * .055; bot = h0 - s * .055
        for _ in range(500): # 매끈하게. 넘을 곳은 지키고, 양 끝은 이어지는 길의 높이에서 출발한다
            h[1:-1] += .5 * ((h[:-2] + h[2:]) / 2 - h[1:-1]) + .01 * (ref[1:-1] - h[1:-1]); h = np.clip(np.maximum(h, lo), bot, np.minimum(cap, top)); h[0] = h0; h[-1] = h1 + .05
        n0 = split(e0, p0.coords[0]); n1 = split(e1, p1.coords[0]); c[0] = nodes[n0]; c[-1] = nodes[n1]; cut = {0.0: n0, L: n1}; X_.sort(key=lambda q: q[0]); ramps = []; last = -1e9
        for v, e, hr, si, p in X_: # 나들목: 큰길과 반듯하게 만나는 곳, 서로 멀리
            if e["k"] != "main" or si < .72 or v < RL + 120 or v > L - RL - 200 or v - last < 700: continue
            es = [x for x in edges if x["k"] in ("main", "st", "bridge") and LineString(poly(x)).distance(Point(p)) < 90]; zone = [LineString([offset(l, v + q, sd * side(RL - abs(q))) for q in range(-RL + 8, RL - 7, 6)]) for sd in (1, -1)]; hit = []
            for sd, z in zip((1, -1), zone):
                x = min((x for x in es if x["k"] == "main"), key=lambda x: LineString(poly(x)).distance(Point(offset(l, v, sd * 17.5)))); q = LineString([offset(l, v + q, sd * 17.5) for q in range(-60, 61, 5)]).intersection(LineString(poly(x))); q = getattr(q, "geoms", [q])[0]
                if q.is_empty or q.geom_type != "Point" or any(z.buffer(9).intersection(LineString(poly(y))).difference(q.buffer(40)).length > 1 for y in edges if y["k"] not in ("hw", "ramp")) or bil(H, z.coords[::3]).min() < 1.2: break
                hit.append((sd, q))
            if len(hit) < 2: log("나들목 못 놓음", nm, [round(t) for t in p]); continue
            last = v; sites.append((nm, p)); cut[v - RL] = None; cut[v + RL] = None
            for sd, q in hit: x = min((x for x in edges if x["k"] == "main"), key=lambda x: LineString(poly(x)).distance(q)); ramps.append((v, sd, split(x, q.coords[0], 13)))
        ks = sorted(cut)
        for k in ks:
            if cut[k] is None: cut[k] = node(l.interpolate(k).coords[0])
        for a, b in zip(ks, ks[1:]):
            q = even(substring(l, a, b).coords, 12); t = np.linspace(a, b, len(q)); q = np.array(q); u = arc(q)
            for n_, d_ in ((cut[a], u), (cut[b], u[-1] - u)): f = np.clip(1 - d_ / 170, 0, 1); q = q + (np.array(nodes[n_]) - q[0 if d_ is u else -1]) * (f * f * (3 - 2 * f))[:, None] # 끝점이 옮겨지면 앞쪽 길도 천천히 따라 휜다
            q = [tuple(v) for v in q]; q[0] = nodes[cut[a]]; q[-1] = nodes[cut[b]]; keep.append(edge(cut[a], cut[b], "hw", q, np.interp(t, s, h), nm, sa=18 if a == 0 else 0, sb=18 if b == L else 0))
        for v, sd, n in ramps:
            for d in (-1, 1):
                at = l.project(Point(nodes[n])) + d * 4; D = v + d * RL - at; t = np.arange(29) / 28; q = [offset(l, at + D * (1 - u), sd * side(abs(D) * u)) for u in t]; q[0] = nodes[cut[v + d * RL]]; q[-1] = nodes[n]; ht = np.interp([at + D * (1 - u) for u in t], s, h)
                g = next(float(e["h"][0] if e["a"] == n else e["h"][-1]) for e in edges if e["k"] == "main" and n in (e["a"], e["b"])); f = np.clip((t - .3) / .66, 0, 1); f = .7 * f + .3 * f * f * (3 - 2 * f); hh = ht * (1 - f) + (g + .05) * f; off = d * sd < 0
                keep.append(edge(cut[v + d * RL], n, "ramp", q, hh, nm, sa=12, sb=8) if off else edge(n, cut[v + d * RL], "ramp", q[::-1], hh[::-1], nm, sa=8, sb=12))
        done.append(l); log(nm, "%.1fkm" % (L / 1000), "높이 %.0f~%.0f" % (h.min(), h.max()), "비탈 %.3f" % np.abs(np.diff(h) / np.diff(s)).max(), "깎기 %.0f 쌓기 %.0f" % ((nat - h).max(), (h - nat).max()), "나들목", sum(1 for q in sites if q[0] == nm))
    # 땅: 낮게 가는 곳은 둑을 쌓거나 깎아 상판 바로 밑까지 맞춘다. 다른 길 둘레는 그대로 둔다
    def dense(es):
        p, q, w = [], [], []
        for e in es: c = poly(e); t = np.linspace(0, len(c) - 1, (len(c) - 1) * 5 + 1); i = np.minimum(t.astype(int), len(c) - 2); f = t - i; p.append(c[i] * (1 - f)[:, None] + c[i + 1] * f[:, None]); v = np.array(e["h"]); q.append(v[i] * (1 - f) + v[i + 1] * f); w.append(np.full(len(t), e["w"]))
        return map(np.concatenate, (p, q, w))
    p, q, w = dense([e for e in keep if e["k"] == "hw"]); xy = np.c_[X.ravel(), Z.ravel()]; d, i = cKDTree(p).query(xy, distance_upper_bound=70); m = np.isfinite(d); i = np.where(m, i, 0); g = [e for e in edges if e["k"] in ("main", "st", "bridge")]; rp, _, rw = dense(g); rd = np.full(len(xy), 99.0); rd[m] = cKDTree(rp).query(xy[m], distance_upper_bound=99)[0].clip(0, 99)
    hw_ = q[i]; o = H.ravel(); fill = np.where(o > .6, np.clip((5.2 - (hw_ - o)) / 1.6, 0, 1), 0); fill = np.where(hw_ < o, 1, fill); k = np.clip((38 - d) / 24, 0, 1); k = k * k * (3 - 2 * k) * fill * np.clip((rd - 13) / 16, 0, 1); H = np.where(m, o * (1 - k) + (hw_ - .28) * k, o).reshape(H.shape); H = H.astype("f4")
    p, q, w = dense(keep); d, i = cKDTree(p).query(xy, distance_upper_bound=16); m = np.isfinite(d); i = np.where(m, i, 0); H = np.where((m & (d < w[i] + 5)).reshape(H.shape) & (H > .3), np.minimum(H, (q[i] - .16).reshape(H.shape)), H)
    log("고속도로 땅", len(sites)); return H.astype("f4"), done, sites
