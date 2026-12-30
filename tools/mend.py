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
d["mended"] = 1; json.dump(d, open(W + "world.json", "w"), ensure_ascii=False, separators=(",", ":")); wr("height.bin", H); wr("sdf2.bin", S2); wr("ground3.bin", G3)
