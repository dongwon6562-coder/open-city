"""차에 붙는 물건: 바퀴, 거울, 손잡이, 실내. 모두 (자리, 법선, 재질, 세모) 배열로 낸다"""
import math, bmesh, numpy as np
from mathutils import Vector
from body import *

def arrays(bm, mat=None, angle=40):
    """bmesh를 배열로. 각이 큰 모서리는 날을 세운다"""
    ml = bm.faces.layers.int.get("mat"); bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update(); P, N, M = [], [], []; k = math.cos(math.radians(angle))
    for f in bm.faces:
        for v in f.verts:
            n = Vector()
            for g in v.link_faces:
                if g.normal.dot(f.normal) > k: n += g.normal * g.calc_area()
            P.append(v.co[:]); N.append((n.normalized() if n.length > 0 else f.normal)[:]); M.append(f[ml] if mat is None else mat)
    bm.free(); return np.array(P), np.array(N), np.array(M), np.arange(len(P)).reshape(-1, 3)
def join(*a):
    a = [q for q in a if q is not None]; o = 0; T = []
    for q in a: T.append(q[3] + o); o += len(q[0])
    return tuple(np.concatenate([q[i] for q in a]) for i in range(3)) + (np.concatenate(T),)
def move(a, at=(0, 0, 0), rx=0, ry=0, rz=0, s=(1, 1, 1)):
    P, N, M, T = a; P = P * s; N = N / np.array(s)
    for ang, i, j in ((rx, 1, 2), (ry, 2, 0), (rz, 0, 1)):
        if ang:
            c, d = math.cos(ang), math.sin(ang)
            for A in (P, N): x, y = A[:, i].copy(), A[:, j].copy(); A[:, i] = c * x - d * y; A[:, j] = d * x + c * y
    N = N / np.linalg.norm(N, axis=1, keepdims=True)
    if s[0] * s[1] * s[2] < 0: T = T[:, ::-1]
    return P + at, N, M, T
def flip(a): return move(a, s=(-1, 1, 1))
def both(a): return join(a, flip(a))
def box(w, h, d, mat, r=.02, seg=2, at=(0, 0, 0), sub=0, taper=None, **k):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(w, h, d), verts=bm.verts)
    if taper: # taper(v): 꼭짓점을 고친다
        for v in bm.verts: taper(v.co)
    if r: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(r, w * .48, h * .48, d * .48), segments=seg, profile=.6, affect="EDGES")
    return move(arrays(bm, mat, 50), at, **k)
def lathe(prof, mat, n=48, angle=35):
    """(x, 반지름) 단면을 x축 둘레로 돌린다. mat이 목록이면 칸마다 재질"""
    bm = bmesh.new(); ml = bm.faces.layers.int.new("mat"); R = [[bm.verts.new((x, r * math.sin(TAU * q / n), r * math.cos(TAU * q / n))) for q in range(n)] if r > 1e-5 else [bm.verts.new((x, 0, 0))] * n for x, r in prof]
    for i in range(len(prof) - 1):
        for q in range(n):
            v = [R[i][q], R[i][(q + 1) % n], R[i + 1][(q + 1) % n], R[i + 1][q]]; v = [a for k, a in enumerate(v) if a not in v[:k]]
            if len(v) < 3: continue
            f = bm.faces.new(v); f[ml] = mat[i] if isinstance(mat, list) else mat
    return arrays(bm, None, angle)
TAU = math.tau
def tube(pts, r, mat, n=8):
    bm = bmesh.new(); R = []; P = [Vector(p) for p in pts]
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); u = d.cross(Vector((0, 1, 0)) if abs(d.y) < .9 else Vector((1, 0, 0))).normalized(); v = d.cross(u); R.append([bm.verts.new(p + (u * math.cos(TAU * q / n) + v * math.sin(TAU * q / n)) * r) for q in range(n)])
    for i in range(len(P) - 1):
        for q in range(n): bm.faces.new((R[i][q], R[i][(q + 1) % n], R[i + 1][(q + 1) % n], R[i + 1][q]))
    bm.faces.new(R[0]); bm.faces.new(R[-1]); return arrays(bm, mat, 50)

# ---------- 바퀴 ----------
def wheel(R=.335, rim=.232, w=.112, style="five", metal=ALLOY):
    """바깥이 +x. 타이어, 림, 살, 브레이크 원판"""
    t = [(-w, rim + .004), (-w * 1.06, rim + .03), (-w * 1.1, (R + rim) / 2 + .004), (-w * 1.0, R - .022), (-w * .84, R - .004), (-w * .52, R), (-w * .5, R - .008), (-w * .42, R - .008), (-w * .4, R), (-w * .06, R), (-w * .04, R - .008), (w * .04, R - .008), (w * .06, R), (w * .4, R), (w * .42, R - .008), (w * .5, R - .008), (w * .52, R), (w * .84, R - .004), (w * 1.0, R - .022), (w * 1.1, (R + rim) / 2 + .004), (w * 1.06, rim + .03), (w * 1.02, rim + .008)]
    a = [lathe(t, RUBBER, 40, 30)]
    a.append(lathe([(w * 1.02, rim + .010), (w * 1.05, rim + .004), (w * 1.02, rim - .008), (w * .9, rim - .014), (-w * .9, rim - .03)], metal, 40, 40)) # 림 테두리와 안쪽 통
    a.append(lathe([(-w * .15, .165), (-w * .06, .165), (-w * .06, .06), (-w * .06, 0)], CHROME, 32)); a.append(box(.05, .11, .15, BLACK, .015, 2, (-w * .10, .06, .125), rx=-.45))
    # 살: 접시처럼 휜 면에 구멍을 낸다
    n = 72; dish = lambda r: w * (.93 - .30 * (1 - (r / rim) ** 1.5)) if style not in ("steel", "deep") else w * (.05 + .85 * max(r / rim - .74, 0) / .26 + .05 * (r / rim)) if style == "deep" else w * (.75 - .5 * math.exp(-((r / rim - .72) / .2) ** 2) + .1 * (r / rim))
    B = Body(); bm = B.bm; rs = [.0, .03, .052, .075, .10, .125, .15, .175, .198, rim - .012]; V = [[bm.verts.new((dish(r), r * math.sin(TAU * q / n), r * math.cos(TAU * q / n))) for q in range(n)] if r else None for r in rs]; c0 = bm.verts.new((dish(0), 0, 0))
    for q in range(n): B.quad([c0, V[1][(q + 1) % n], V[1][q]], CHROME)
    for i in range(1, len(rs) - 1):
        for q in range(n): B.quad([V[i][q], V[i][(q + 1) % n], V[i + 1][(q + 1) % n], V[i + 1][q]], CHROME)
    holes = []; ro = rim - .028
    def wedge(a0, a1, r0, r1, rr, w0=0.0): # 부채꼴 구멍. w0 = 살의 반폭
        def p(a, r, s): d = np.array([math.cos(a), math.sin(a)]); return d * r + s * w0 * np.array([-d[1], d[0]])
        o = [p(a0, r0, 1)]; o += [p(a0 + (a1 - a0) * k / 6 + (.0), r1, 1 - k / 3) for k in range(7)]; o += [p(a1, r0, -1)]; return rounded(o, rr, 3)
    if style == "five":
        for k in range(5): a0 = TAU * k / 5; holes += [wedge(a0 - .17, a0 + .17, .085, ro, .012, .006), wedge(a0 + .17, a0 + TAU / 5 - .17, .072, ro, .018, .011)]
    elif style == "ten":
        for k in range(10): a0 = TAU * k / 10; holes.append(wedge(a0, a0 + TAU / 10, .066, ro, .010, .0085))
    elif style == "six":
        for k in range(6): a0 = TAU * k / 6; holes.append(wedge(a0, a0 + TAU / 6, .070, ro, .022, .021))
    elif style == "mesh": # 그물살
        for k in range(12): a0 = TAU * k / 12; holes += [rounded([(math.cos(a0) * .078, math.sin(a0) * .078), (math.cos(a0 - .20) * .125, math.sin(a0 - .20) * .125), (math.cos(a0) * .168, math.sin(a0) * .168), (math.cos(a0 + .20) * .125, math.sin(a0 + .20) * .125)], .006, 3), rounded([(math.cos(a0 + TAU / 24 - .19) * ro, math.sin(a0 + TAU / 24 - .19) * ro), (math.cos(a0 + TAU / 24) * .142, math.sin(a0 + TAU / 24) * .142), (math.cos(a0 + TAU / 24 + .19) * ro, math.sin(a0 + TAU / 24 + .19) * ro)], .006, 3)]
    elif style == "deep":
        for k in range(5): a0 = TAU * k / 5; holes.append(wedge(a0, a0 + TAU / 5, .068, .172, .02, .016))
    elif style == "turbine":
        for k in range(16): a0 = TAU * k / 16; p = lambda a, r: (math.cos(a) * r, math.sin(a) * r); holes.append(rounded([p(a0, .082), p(a0 + .20, .145), p(a0 + .30, ro), p(a0 + .53, ro), p(a0 + .40, .145), p(a0 + .16, .082)], .007, 3))
    elif style == "steel":
        for k in range(12): a0 = TAU * k / 12; holes.append(rounded([(math.cos(a0 + d) * r, math.sin(a0 + d) * r) for d, r in ((-.13, .155), (-.13, .19), (.13, .19), (.13, .155))], .012, 3))
    for h in holes:
        f = lambda c: sd(h, (c.z, c.y)); ctr = h.mean(0); rad = np.linalg.norm(h - ctr, axis=1).max() + .03
        near = lambda c: math.hypot(c.z - ctr[0], c.y - ctr[1]) < rad; B.cut(f, near, .0006); bmesh.ops.delete(bm, geom=B.inside(f, near), context="FACES")
    rm = [e for e in bm.edges if len(e.link_faces) == 1 and max(math.hypot(v.co.y, v.co.z) for v in e.verts) < rim - .014]
    r2 = bmesh.ops.extrude_edge_only(bm, edges=rm); nv = [g for g in r2["geom"] if isinstance(g, bmesh.types.BMVert)]
    for v in nv: v.co.x -= .032
    for q in {q for v in nv for q in v.link_faces}: q[B.mat] = LAMPIN if metal == ALLOY else BLACK
    P, N, M, T = arrays(bm, None, 38)
    if style != "steel": # 바퀴 너트와 가운데 덮개
        a.append(lathe([(dish(0) + .006, 0), (dish(0) + .006, .024), (dish(0), .029), (dish(0) - .01, .03)], BLACK, 20))
        for k in range(5): an = TAU * k / 5 + .3; a.append(move(lathe([(dish(.05) + .004, 0), (dish(.05) + .004, .007), (dish(.05) - .004, .008)], LAMPIN, 8), (0, math.sin(an) * .05, math.cos(an) * .05)))
    M = np.where(M == CHROME, metal, M); a.append((P, N, M, T)); return join(*a)

def arch(r, wy, z, x0, x1, low, n=20):
    """바퀴집 안쪽 통"""
    bm = bmesh.new(); A = [bm.verts.new((x1, low, z - r))]; A += [bm.verts.new((x1, wy + r * math.sin(math.pi * k / n), z - r * math.cos(math.pi * k / n))) for k in range(n + 1)] + [bm.verts.new((x1, low, z + r))]; C = [bm.verts.new((x0, v.co.y, v.co.z)) for v in A]
    for i in range(len(A) - 1): bm.faces.new((A[i], C[i], C[i + 1], A[i + 1]))
    bm.faces.new(C); a = arrays(bm, FLOOR, 30); P, N, M, T = a; c = np.array([x1, wy, z]); F = P[T]; fn = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); bad = ((c - F.mean(1)) * fn).sum(1) < 0; T = T.copy(); T[bad] = T[bad][:, ::-1]; ng = ((c - P) * N).sum(1) < 0; N = N.copy(); N[ng] *= -1; return P, N, M, T

# ---------- 등, 거울, 손잡이, 번호판 ----------
def eye(at, r, d=(0, 0, 1), m=HEAD, ring=CHROME):
    """전조등 알: 반짝이는 테 안의 둥근 알. d = 보는 쪽"""
    a = lathe([(-.05, r * .7), (-.004, r * 1.18), (.004, r * 1.2), (.004, r * 1.08), (-.012, r)], ring, 24); q = lathe([(-.012, r), (.004, r * .86), (.013, r * .5), (.016, 0)], m, 24, 80); a = join(a, q); return move(a, at, rz=0, ry=-math.pi / 2 + math.atan2(d[0], d[2]))
def strip(B, pts, r, m, back=.02, d=(0, 0, 1), far=5):
    """차체 앞(뒤)면 바로 안쪽을 따라가는 빛 줄. pts = (x, y)"""
    o = []; q = Vector(d)
    for i in range(len(pts) - 1):
        for k in range(4): x = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * k / 4; y = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * k / 4; o.append((x, y))
    o.append(pts[-1]); P = []
    for x, y in o:
        h, n = B.hit((x, y, q.z * far), -q)
        if h: P.append(h - n * back)
    return tube(P, r, m, 6) if len(P) > 1 else None
def mirror_(x, y, z, k=1.0, m=PAINT):
    def t(c): c.z *= 1 - .35 * (c.y < 0); c.x -= .02 * (c.z > 0) * np.sign(c.x); c.y += .012 * (c.x > 0)
    a = box(.20 * k, .125 * k, .11 * k, m, .045 * k, 4, (x + .13 * k, y + .10 * k, z), taper=t); g = box(.168 * k, .098 * k, .006, CHROME, .002, 1, (x + .13 * k, y + .10 * k, z - .055 * k)); s = box(.13, .028, .06, BLACK, .01, 2, (x + .025, y + .03 * k, z), rz=.35); return both(join(a, g, s))
def handle(B, z, y, m=PAINT):
    h, n = B.hit((3, y, z), (-1, 0, 0)); a = math.atan2(n.y, n.x); q = join(box(.022, .024, .19, m, .009, 3), box(.03, .02, .02, m, .004, 1, (-.014, 0, .08)), box(.03, .02, .02, m, .004, 1, (-.014, 0, -.08)), box(.004, .05, .12, GAP, .001, 1, (-.0285, .0, -.005))); return both(move(q, h + n * .03, rz=a))
def plate(B, y, sg, w=.305, h=.155, x=0.0):
    p, n = B.hit((x, y, 5 * sg), (0, 0, -sg)); t = math.atan2(n.y, n.z * sg); a = join(box(w + .018, h + .018, .012, BLACK, .004, 1), box(w, h, .006, PLATE, .001, 1, (0, 0, .007))); a = move(a, (0, 0, .008), rx=-t); return move(a, p, ry=0 if sg > 0 else math.pi)
def wiper(B, x0, x1, z0, z1):
    P = []
    for k in range(9):
        t = k / 8; h, n = B.hit((x0 + (x1 - x0) * t, 5, z0 + (z1 - z0) * t), (0, -1, 0))
        if h: P.append(h + n * .012)
    m = P[3]; return join(tube(P, .007, BLACK, 5), tube([P[0] + Vector((.03 if x1 > x0 else -.03, -.03, .06)), m + Vector((0, .012, .008)), m], .006, BLACK, 5))
def pipe(x, y, z, r=.03): return lathe_z([(-.16, r), (0, r), (.004, r * .95), (0, r * .86), (-.12, r * .84), (-.12, 0)], (x, y, z))
def lathe_z(prof, at, m=CHROME): return move(lathe(prof, m, 20), at, ry=math.pi / 2)

# ---------- 실내 ----------
def seat(w=.50, back=.60, rest=True, rake=.38):
    """좌석 하나. 앉는 면 가운데가 원점"""
    def ct(c): c.y += .03 * (c.z > 0); c.x *= .94 if c.z < 0 else 1
    a = [box(w * .62, .15, .50, CLOTH, .05, 3, (0, -.07, .02), taper=ct)]
    for s in (-1, 1): a.append(box(w * .2, .19, .46, CLOTH, .055, 3, (s * w * .39, -.045, .0)))
    def bt(c): c.x *= .86 if c.y > 0 else 1
    b = [box(w * .64, back, .13, CLOTH, .05, 3, (0, back / 2, 0), taper=bt)]
    for s in (-1, 1): b.append(box(w * .19, back * .86, .19, CLOTH, .06, 3, (s * w * .37, back * .45, .025), rz=s * .05))
    if rest: b += [box(.26, .17, .10, CLOTH, .045, 3, (0, back + .13, .03)), box(.012, .12, .012, CHROME, .003, 1, (.055, back + .02, .02)), box(.012, .12, .012, CHROME, .003, 1, (-.055, back + .02, .02))]
    a.append(move(join(*b), (0, .0, -.24), rx=-rake)); return join(*a)
def wheel_in(r=.185):
    a = [move(lathe([(math.cos(TAU * k / 8) * .014, r + math.sin(TAU * k / 8) * .016) for k in range(9)], BLACK, 28, 80), ry=math.pi / 2), box(.13, .10, .045, BLACK, .025, 3, (0, 0, -.01))]
    for an in (.05, math.pi - .05, -math.pi / 2): a.append(box(r - .03, .032, .02, LAMPIN, .008, 2, (math.cos(an) * r * .55, math.sin(an) * r * .55, 0), rz=an))
    return join(*a)
def cabin(B, S):
    o = S.o; c = o["cab"]; x, y, z = c["seat"]; w = c.get("w", .5); a = [both(move(seat(w, c.get("back", .60)), (x, y, z)))]; W = o["W"]; fl = c["floor"]; z0, z1 = c["z"]
    if "rear" in c: ry, rz = c["rear"]; q = seat(w * 1.06, c.get("back", .60) * .80, True, .40); a += [both(move(q, (x * 1.02, ry, rz))), box(.30, .13, .46, CLOTH, .04, 2, (0, ry - .07, rz + .02)), move(box(.30, .52, .12, CLOTH, .04, 2, (0, .27, 0)), (0, ry, rz - .24), rx=-.42)]
    a.append(box(W * 1.72, .04, z1 - z0, FLOOR, 0, 1, (0, fl, (z0 + z1) / 2))); a.append(box(W * 1.5, .5, .04, FLOOR, 0, 1, (0, fl + .25, z0)))
    dz, dy = c["dash"]; hw = S.bx(dz) - .03 # 계기판: 운전석 쪽이 살짝 솟은 두꺼운 판
    def dt(v): v.z -= .10 * (v.y < 0) * (v.z < 0) * -1
    a += [box(hw * 2, .20, .42, BLACK, .06, 4, (0, dy - .10, dz), taper=dt), box(hw * 1.9, .24, .22, BLACK, .05, 3, (0, dy - .28, dz + .06)), box(hw * 1.86, .016, .02, LAMPIN, .004, 1, (0, dy - .13, dz - .205))]
    a += [box(.36, .10, .20, BLACK, .04, 3, (x, dy + .015, dz - .06)), box(.29, .085, .03, SCREEN, 0, 1, (x, dy + .008, dz - .158)), box(.27, .155, .014, BLACK, .008, 2, (0, dy + .035, dz - .20), rx=.12), box(.25, .138, .02, SCREEN, 0, 1, (0, dy + .035, dz - .204), rx=.12)]
    a += [box(.24, .20, z + .0 - dz if False else dz - z + .30, BLACK, .05, 3, (0, y - .06, (dz + z) / 2 - .10)), box(.05, .12, .05, BLACK, .018, 2, (0, y + .09, z + .36)), move(wheel_in(), (x, y + c.get("sw", .33), dz - .33), rx=.40), tube([(x, y + c.get("sw", .33), dz - .33), (x, y + c.get("sw", .33) - .10, dz - .08)], .035, BLACK, 8)]
    for s in (-1, 1): a.append(box(.10, .055, .012, BLACK, .004, 1, (s * hw * .82, dy - .06, dz - .212)))
    zw = o["wind"][0] + .10; yw = min(S.cy(zw), S.ry(zw) + .02) - .045; la = math.hypot(zw - dz, yw - dy + .02); a.append(box(hw * 1.98, .03, la + .04, BLACK, .01, 1, (0, (yw + dy - .02) / 2, (zw + dz) / 2), rx=-math.atan2(yw - dy + .02, zw - dz))) # 계기판에서 앞유리 밑까지
    h, n = B.hit((0, 5, o["wind"][1] + .10), (0, -1, 0)); a.append(box(.23, .065, .03, BLACK, .014, 3, (0, h.y - .10, h.z - .03))); a.append(box(.21, .05, .004, CHROME, .001, 1, (0, h.y - .10, h.z - .047)))
    for sd in (-1, 1): # 문 안쪽: 팔걸이와 손잡이
        for q in c["doors"]: a.append(box(.07, .07, .42, CLOTH, .025, 3, (sd * (S.bx(q) - .085), S.by(q) - .20, q))); a.append(box(.03, S.by(q) - fl - .08, .84, BLACK, .012, 2, (sd * (S.bx(q) - .05), (S.by(q) + fl) / 2 - .0, q)))
    return a
