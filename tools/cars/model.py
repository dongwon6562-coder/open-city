"""차종의 치수(specs.py)로 뼈대를 세우고, 창과 문틈과 등을 잘라 넣고, 부속과 실내를 붙인다"""
import sys, math, os
sys.path.insert(0, os.environ.get("BPY", "/tmp/bpyenv")); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, numpy as np
from mathutils import Vector
from body import *
import parts as K

SIDE = lambda c: (c.z, c.y)
FRONT = lambda c: (c.x, c.y)
TOP = lambda c: (c.x, c.z)
mirror = lambda p: list(p) + [(-q[0], *q[1:]) for q in reversed(p) if q[0] > 1e-6]

class Shape:
    """줄마다 값을 내는 선들. rows = (z, 평면 폭 배율, 가운데 높이, 지붕 모서리 x, y, 창 아래선 y)"""
    def __init__(s, o):
        s.o = o; R = o["rows"]; col = lambda i: [(r[0], r[i]) for r in R]; s.Z = [r[0] for r in R]; W = o["W"]; kb, ks, km, kl, kk = o.get("k", (.845, .954, .98, .97, .928))
        s.p = lambda z: curve(col(1), z); s.cy = lambda z: curve(col(2), z); s.rx = lambda z: curve(col(3), z); s.ry = lambda z: curve(col(4), z); s.by = lambda z: curve(col(5), z)
        bul = lambda z: sum(o.get("bulge", .012) * math.exp(-((z - q) / .42) ** 2) for q in (o["zf"], o["zr"]))
        s.bx = lambda z: s.p(z) * W * kb + bul(z) * .6; s.sx = lambda z: s.p(z) * W * ks + bul(z); s.mx = lambda z: s.p(z) * W * km + bul(z); s.lx = lambda z: s.p(z) * W * kl + bul(z); s.kx = lambda z: s.p(z) * W * kk
        lo, ds = o["low"], o.get("ds", .115); s.sy = lambda z: s.by(z) - ds; s.ky = lambda z: curve(lo, z); s.ly = lambda z: s.ky(z) + o.get("dl", .18); s.my = lambda z: s.ly(z) + (s.sy(z) - s.ly(z)) * o.get("dm", .55)

def cage(S):
    o = S.o; B = Body(); bm = B.bm; cr = bm.edges.layers.float.new("crease_edge"); Z = S.Z; n = len(Z); V = []; bows = o["bow"]
    for i, z in enumerate(Z):
        rx, ry, c = S.rx(z), S.ry(z), S.cy(z); row = [(0, c), (rx * .52, c + (ry - c) * .3), (rx, ry), (S.bx(z), S.by(z)), (S.sx(z), S.sy(z)), (S.mx(z), S.my(z)), (S.lx(z), S.ly(z)), (S.kx(z), S.ky(z))]; dz = [0] * 8
        if i in (0, n - 1): sg = 1 if i else -1; b = bows[1 if i else 0]; dz[0] = sg * b[0]; dz[1] = sg * b[0] * .73
        for a in o.get("shift", []): # (단면, 줄, z 옮김)
            if a[0] % n == i: dz[a[1]] += a[2]
        V.append([bm.verts.new((x, y, z + d)) for (x, y), d in zip(row, dz)])
    for i in range(n - 1):
        for j in range(7): B.quad([V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]])
    for e, i in ((0, 0), (1, n - 1)):
        sg = 1 if e else -1; bow = bows[e]; prev = V[i][:3]
        for j in range(3, 8):
            c = V[i][j].co; row = [bm.verts.new((c.x * q, c.y, c.z + sg * bow[j - 2] * (1 - q * q))) for q in (0, .52)] + [V[i][j]]
            for q in range(2): B.quad([prev[q], prev[q + 1], row[q + 1], row[q]])
            prev = row
        for q in range(2):
            ed = bm.edges.get((prev[q], prev[q + 1]))
            if ed: ed[cr] = .5
    for (j, lo, hi, w) in o["crease"]:
        for i in range(n - 1):
            if Z[i] >= lo - 1e-6 and Z[i + 1] <= hi + 1e-6: bm.edges.get((V[i][j], V[i + 1][j]))[cr] = w
    for (i, a, b, w) in o.get("ring", []):
        for j in range(a, b): bm.edges.get((V[i % n][j], V[i % n][j + 1]))[cr] = w
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.y for f in bm.faces if f.calc_center_median().y > o["H"] * .8) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return B

def groove(B, f, where, w=.0035, depth=.012, keep=lambda c: True):
    B.cut(lambda c: f(c) + w, where, .0004); B.cut(lambda c: f(c) - w, where, .0004); bad = []
    for q in B.bm.faces:
        c = q.calc_center_median()
        if q[B.mat] in (PAINT, BLACK) and where(c) and keep(c) and abs(f(c)) < w: bad.append(q)
    B.sink(bad, depth, GAP, GAP)
def region(poly, proj, r=.03): p = rounded(poly, r); return lambda c: sd(p, proj(c))

def glass(B, f, where, rub, chrome=0.0, pillars=()):
    B.cut(f, where); g = lambda c: f(c) + rub; B.cut(g, where)
    if chrome: B.cut(lambda c: f(c) + chrome, where)
    for a, k, y0, w in pillars: # z, 기울기, 기준 높이, 반폭
        for v in (-w, w): B.cut(lambda c: c.z - a - v - (c.y - y0) * k, lambda c: where(c) and f(c) < .02)
    gl = []
    for q in B.inside(f, where):
        c = q.calc_center_median(); q[B.mat] = GLASS if g(c) < 0 else (CHROME if chrome and f(c) > -chrome else BLACK)
        for a, k, y0, w in pillars:
            if q[B.mat] == GLASS and abs(c.z - a - (c.y - y0) * k) < w: q[B.mat] = BLACK
        if q[B.mat] == GLASS: gl.append(q)
    B.sink(gl, .006, GLASS, BLACK)

def pocket(B, f, where, depth, m_in, m_rim, lens=None):
    B.cut(f, where); fs = B.inside(f, where)
    if lens is not None: B.copy(fs, lens)
    return B.sink(fs, depth, m_in, m_rim)

def build(o):
    S = Shape(o); B = cage(S); B.subdivide(o.get("level", 3)); bm = B.bm; add = []; W, wy, ar = o["W"], o["wy"], o["arch"]
    # 옆 창: 지붕선과 창 아래선에서 저절로 나온다
    z1, z0, s1, s0 = o["dlo"] # 앞 아래, 뒤 아래, 앞 위, 뒤 위의 z
    zs = np.linspace(z1, z0, 12); top = np.linspace(s1, s0, 14); poly = [(z, S.by(z) + o.get("dy", .012)) for z in zs[::-1]] + [(z, S.ry(z) - o.get("dr", .032)) for z in top]
    r = o.get("dround", .045); poly[0] = (*poly[0], r); poly[11] = (*poly[11], .02); poly[12] = (*poly[12], r); poly[-1] = (*poly[-1], r)
    fs = region(poly, SIDE, 0.0); glass(B, fs, lambda c: c.x > .4 and c.y > S.by(c.z) - .03, o.get("rub", .024), o.get("chrome", 0), o["pillars"])
    # 앞유리와 뒷유리
    a, b = o["wind"]; pw = [(max(S.rx(z) - o.get("wx", .05), .1), z) for z in np.linspace(a, b, 8)]; pw = [(0, a + o.get("wb", .06))] + [(x, z + o.get("wb", .06) * (1 - (x / .7) ** 2) * (1 if k == 0 else 0)) for k, (x, z) in enumerate(pw)] + [(0, b + .03)]
    pw[1] = (*pw[1], .06); pw[-2] = (*pw[-2], .06); fw = region(mirror(pw), TOP, 0.0); glass(B, fw, lambda c: b - .1 < c.z < a + .2 and c.y > S.by(c.z) - .02, .03)
    if "rear" in o:
        k, a, b = o["rear"]
        if k == "top": pr = [(max(S.rx(z) - .05, .1), z) for z in np.linspace(a, b, 8)]; pr = [(0, a - .05)] + pr + [(0, b - .02)]; pr[1] = (*pr[1], .06); pr[-2] = (*pr[-2], .06); fr = region(mirror(pr), TOP, 0.0); wh = lambda c: a - .1 < c.z < b + .1 and c.y > S.by(c.z) - .02
        else: pr = o["rearpoly"]; fr = region(mirror(pr), FRONT, .05); wh = lambda c, a=a, b=b: a < c.z < b
        glass(B, fr, wh, .03)
    # 바퀴집
    for z in (o["zf"], o["zr"]):
        f = lambda c, z=z: math.hypot(c.z - z, c.y - wy) - ar if c.y > wy else max(abs(c.z - z) - ar, -1) ; w = lambda c, z=z: c.x > .45 and abs(c.z - z) < ar + .35 and c.y < wy + ar + .25
        lip = o.get("lip", .014)
        for v in bm.verts:
            d = f(v.co)
            if v.co.x > .6 and -.05 < d < .16 and v.co.y < wy + ar + .2: v.co.x += lip * math.exp(-((d - .03) / .045) ** 2)
        B.cut(f, w); B.cut(lambda c: f(c) - .018, w)
        if o.get("flare"): B.paint(lambda c: f(c) - o["flare"], w, BLACK)
        bmesh.ops.delete(bm, geom=[q for q in bm.faces if w(q.calc_center_median()) and f(q.calc_center_median()) < 0], context="FACES")
        rim = [e for e in bm.edges if len(e.link_faces) == 1 and all(abs(f(v.co)) < .01 and v.co.x > .45 for v in e.verts)]
        r2 = bmesh.ops.extrude_edge_only(bm, edges=rim); nv = [g for g in r2["geom"] if isinstance(g, bmesh.types.BMVert)]
        for v in nv: v.co.x -= .05
        for q in {q for v in nv for q in v.link_faces}: q[B.mat] = BLACK
        add.append(K.both(K.arch(ar + .012, wy, z, W * .42, min(S.kx(z - ar), S.kx(z + ar), S.lx(z)) - .012, S.ky(z) + .01)))
    if o.get("skirt"): sk = o["skirt"]; B.paint(lambda c: c.y - S.ky(c.z) - sk(c), lambda c: c.y < .7, BLACK)
    for fn in o["parts"]:
        r = fn(B, S)
        if r is not None: add.append(r)
    for f, where, keep in o["gaps"](S): groove(B, f, where, keep=keep)
    bmesh.ops.delete(bm, geom=[q for q in bm.faces if all(abs(v.co.x) < 1e-5 for v in q.verts)], context="FACES")
    return K.join(finish(B), *add, *K.cabin(B, S))

def finish(B):
    """거울로 합치고 (자리, 법선, 재질, 세모) 배열을 낸다"""
    bm = B.bm; bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY"); bm.normal_update(); P, N, M = [], [], []
    for f in bm.faces:
        if f.calc_area() < 1e-9: continue
        for v in f.verts:
            n = f.normal
            if f.smooth and f[B.mat] != GAP:
                q = B.normal_at(v.co)
                if q.dot(f.normal) < 0: q = -q
                if q.dot(f.normal) > .55: n = q
            P.append(v.co[:]); N.append(n[:]); M.append(f[B.mat])
    P, N, M = np.array(P), np.array(N), np.array(M); return K.both((P, N, M, np.arange(len(P)).reshape(-1, 3)))
