"""오토바이, 보트, 덧붙이는 부속(날개, 지붕 짐칸)의 모양. 치수는 모두 새로 정했다(실제 상표의 모양은 쓰지 않음)
좌표는 자동차와 같다: x 옆, y 위, z 앞. 오토바이의 핸들 쪽(포크)은 따로 낸다(꺾이므로)"""
from model import *
GEL, WOOD, HIDE = 22, 23, 24 # 흰 선체, 나무 바닥, 갈색 가죽
def lerp(a, b, t): return a + (b - a) * t

def loft(keys, mat, n=28, m=26, at=(0, 0, 0), angle=50, **k):
    """단면을 z로 이어 만든 덩어리. keys = (z, 가운데 y, 반폭, 위 높이, 아래 높이, 둥근 정도(2 타원, 4 네모에 가까움)). mat은 번호 또는 f(자리)"""
    keys = [tuple(q) + (2.4,) * (6 - len(q)) for q in keys]; z0, z1 = min(q[0] for q in keys), max(q[0] for q in keys); f = [[(q[0], q[i]) for q in keys] for i in range(1, 6)]
    bm = bmesh.new(); ml = bm.faces.layers.int.new("mat"); R = []
    for i in range(m + 1):
        t = i / m; t = .5 - .5 * math.cos(math.pi * t) if m > 6 else t; z = lerp(z0, z1, t); cy, w, ht, hb, p = (curve(q, z) for q in f); r = []
        for q in range(n):
            a = TAU * q / n; c, s = math.cos(a), math.sin(a); r.append(bm.verts.new((w * math.copysign(abs(c) ** (2 / p), c), cy + (ht if s > 0 else hb) * math.copysign(abs(s) ** (2 / p), s), z)))
        R.append(r)
    for i in range(m):
        for q in range(n): v = (R[i][q], R[i][(q + 1) % n], R[i + 1][(q + 1) % n], R[i + 1][q]); bm.faces.new(v)
    bm.faces.new(R[0]); bm.faces.new(R[-1]); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008); bmesh.ops.triangulate(bm, faces=bm.faces)
    for q in bm.faces: q[ml] = mat(q.calc_center_median()) if callable(mat) else mat
    return move(arrays(bm, None, angle), at, **k)
from parts import *
def cyl(a, b, r, mat, n=14, r2=None):
    """a에서 b로 가는 막힌 통"""
    a, b = Vector(a), Vector(b); d = b - a; L = d.length; q = lathe([(0, 0), (0, r), (L, r if r2 is None else r2), (L, 0)], mat, n, 40); P, N, M, T = q; m = Vector((1, 0, 0)).rotation_difference(d).to_matrix(); m = np.array(m); return P @ m.T + np.array(a), N @ m.T, M, T
def slab(poly, x, w, mat, r=.01):
    """옆에서 본 도형(z, y)을 x에서 두께 w로"""
    bm = bmesh.new(); V = [[bm.verts.new((x + s * w / 2, y, z)) for z, y in poly] for s in (-1, 1)]; k = len(poly); bm.faces.new(V[0]); bm.faces.new(V[1][::-1])
    for i in range(k): bm.faces.new((V[0][i], V[0][(i + 1) % k], V[1][(i + 1) % k], V[1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if r: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-6], offset=r, segments=2, profile=.6, affect="EDGES")
    return arrays(bm, mat, 45)
def fender(R, w, z, y, a0, a1, mat, n=18, drop=.03):
    """바퀴 위 흙받이: 둥글게 휜 띠"""
    bm = bmesh.new(); V = []
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n)); V.append([bm.verts.new((x, y + (R - d) * math.sin(a), z + (R - d) * math.cos(a))) for x, d in ((-w, drop), (-w * .8, .004), (0, -.006), (w * .8, .004), (w, drop), (w * .86, drop + .004), (0, .006), (-w * .86, drop + .004))])
    for i in range(n):
        for q in range(8): bm.faces.new((V[i][q], V[i][(q + 1) % 8], V[i + 1][(q + 1) % 8], V[i + 1][q]))
    bm.faces.new(V[0]); bm.faces.new(V[-1]); return arrays(bm, mat, 50)
def shell(pts, mat, th=.008):
    """점 격자를 얇은 판으로"""
    bm = bmesh.new(); g = [[bm.verts.new(p) for p in r] for r in pts]
    for i in range(len(g) - 1):
        for j in range(len(g[0]) - 1): bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=th); return arrays(bm, mat, 50)

# ---------- 바퀴 ----------
def bike_wheel(R, w, rim, style):
    """축이 x인 바퀴. 양쪽이 똑같다"""
    t = [(-w * .72, rim), (-w * .98, rim + .012), (-w, lerp(rim, R, .55)), (-w * .82, R - w * .42), (-w * .42, R - w * .10), (0, R), (w * .42, R - w * .10), (w * .82, R - w * .42), (w, lerp(rim, R, .55)), (w * .98, rim + .012), (w * .72, rim)]
    a = [lathe(t, RUBBER, 48, 50), lathe([(w * .72, rim), (w * .78, rim + .006), (w * .70, rim - .012), (w * .3, rim - .028), (-w * .3, rim - .028), (-w * .70, rim - .012), (-w * .78, rim + .006), (-w * .72, rim)], CHROME if style == "wire" else ALLOY, 48, 40)]
    a.append(lathe([(-w * 1.0, 0), (-w * 1.0, .026), (-w * .5, .034), (w * .5, .034), (w * 1.0, .026), (w * 1.0, 0)], LAMPIN, 20))
    for s in (-1, 1): a.append(lathe([(s * w * .86 - .002, .068), (s * w * .86 - .002, R * .48), (s * w * .86 + .002, R * .48), (s * w * .86 + .002, .068), (s * w * .86 - .002, .068)], CHROME, 32, 30))
    r0, r1 = .028, rim - .022
    if style == "wire":
        for k in range(28):
            b0 = TAU * k / 28; b1 = b0 + (.42 if k % 2 else -.42); s = 1 if (k // 2) % 2 else -1; a.append(tube([(s * w * .42, r0 * math.sin(b0), r0 * math.cos(b0)), (s * w * .06, r1 * math.sin(b1), r1 * math.cos(b1))], .0022, CHROME, 4))
    else:
        n = {"five": 5, "three": 3, "small": 6}[style]
        for k in range(n):
            for d in ((-.16, .16) if style == "five" else (0,)):
                b0 = TAU * k / n + d * .6; b1 = TAU * k / n + d * 1.35; p = [Vector((0, lerp(r0, r1, q) * math.sin(lerp(b0, b1, q)), lerp(r0, r1, q) * math.cos(lerp(b0, b1, q)))) for q in (0, .5, 1)]; a.append(tube(p, .0095 if style == "five" else .017, ALLOY, 7))
    return join(*a)

def fins(z, y, rx, w, h, d, k, mat=LAMPIN):
    """공랭 실린더: 겹친 판. rx만큼 기울인다"""
    a = [box(w * .84, h, d * .84, BLACK, .02, 2, (0, 0, 0))]; a += [box(w, h / k * .42, d, mat, .012, 2, (0, -h / 2 + h * (i + .5) / k, 0)) for i in range(k)]; return move(join(*a), (0, y, z), rx=rx)
def mirror2(x, y, z, k=1.0, stalk=.12):
    a = join(tube([(x, y, z), (x + .05, y + stalk * .7, z + .01), (x + .075, y + stalk, z)], .006, BLACK, 6), move(lathe([(-.012, 0), (-.012, .03), (0, .046 * k), (.012, .046 * k), (.012, 0)], [BLACK, BLACK, BLACK, CHROME], 20), (x + .085, y + stalk + .012, z), ry=math.pi / 2, s=(1, 1, 1))); return both(a)
def grips(x, y, z, sweep, r=.017, L=.13, lever=True):
    """한쪽 손잡이. x에서 바깥으로. 뒤로 sweep만큼 휜다"""
    a = [cyl((x, y, z), (x + L, y - .012, z - sweep), r, RUBBER, 12), cyl((x + L, y - .012, z - sweep), (x + L + .02, y - .013, z - sweep - .004), r * 1.1, LAMPIN, 12)]
    if lever: a.append(tube([(x - .01, y - .004, z + .03), (x + L * .5, y - .012, z + .062 - sweep * .5), (x + L + .01, y - .02, z + .05 - sweep)], .0055, CHROME, 6))
    return both(join(*a, box(.05, .04, .045, BLACK, .01, 2, (x - .02, y, z + .008))))
def fork(x, y0, z0, y1, z1, r=.024, mat=LAMPIN, low=BLACK):
    ym, zm = lerp(y0, y1, .46), lerp(z0, z1, .46); return both(join(cyl((x, y0, z0), (x, ym, zm), r, mat, 14), cyl((x, ym, zm), (x, y1, z1), r * 1.28, low, 14)))
def bplate(y, z, tilt=.5): a = join(box(.20, .125, .008, BLACK, .004, 1), box(.19, .115, .005, PLATE, .001, 1, (0, 0, .006))); return move(move(a, (0, 0, 0), rx=tilt), (0, y, z), ry=math.pi)

def sport():
    """앞으로 엎드려 타는 빠른 오토바이"""
    zf, zr, rf, rr = .72, -.70, .300, .310
    a = []
    side = lambda c: MESH if c.z > .52 and abs(c.x) < .05 and c.y < .78 else PAINT
    a.append(loft([(-.02, .60, .150, .13, .20, 3), (.12, .60, .185, .17, .27, 3), (.30, .62, .200, .20, .28, 2.8), (.46, .70, .190, .17, .20, 2.6), (.60, .78, .150, .13, .11, 2.4), (.73, .81, .095, .075, .055, 2.2), (.80, .81, .035, .03, .022, 2)], side)) # 앞 덮개
    a.append(both(slab(rounded([(-.06, .44), (.10, .47), (.30, .45), (.34, .33), (.18, .24), (-.10, .235), (-.22, .30)], .04, 4), .135, .05, PAINT, .014))) # 배 덮개
    a.append(both(slab(rounded([(.02, .50), (.22, .53), (.30, .66), (.08, .63)], .03, 4), .196, .012, BLACK, .003))) # 옆 공기 구멍
    a.append(loft([(-.24, .80, .085, .055, .07, 2.6), (-.14, .83, .125, .085, .10, 2.6), (.02, .86, .155, .115, .12, 2.7), (.18, .87, .150, .115, .12, 2.7), (.32, .85, .105, .085, .10, 2.4), (.40, .83, .05, .04, .05, 2)], PAINT)) # 연료통
    a.append(box(.05, .012, .05, CHROME, .006, 2, (0, .985, .10)))
    a.append(loft([(-.60, .845, .085, .035, .03, 2.8), (-.48, .825, .115, .035, .04, 2.8), (-.30, .79, .125, .032, .04, 2.8), (-.16, .79, .085, .03, .03, 2.4)], HIDE if False else RUBBER)) # 앉는 자리
    a.append(loft([(-.98, .93, .03, .022, .02, 2), (-.86, .90, .085, .04, .045, 2.3), (-.66, .855, .118, .04, .075, 2.6), (-.40, .775, .125, .03, .08, 2.8), (-.22, .74, .10, .03, .06, 2.6)], lambda c: PAINT if c.y < .915 and abs(c.x) > .02 else PAINT))
    a.append(loft([(-.985, .905, .055, .012, .012, 2.4), (-.93, .905, .075, .015, .015, 2.4)], TLED, 16, 4)); a.append(both(box(.05, .012, .018, AMBER, .004, 1, (.10, .86, -.90))))
    # 눈매와 앞창
    a.append(both(shell([[(x, y0 + (y1 - y0) * j / 3, z0 - (abs(x) - .03) * .75 - .06 * (j / 3) ** 1.5) for x in np.linspace(.035, .140, 6)] for j, (y0, y1, z0) in enumerate([(.775, .822, .800)] * 4)], HEAD, .006)))
    a.append(both(tube([(.035, .765, .800), (.09, .775, .755), (.150, .800, .690)], .005, DRL, 6)))
    a.append(shell([[(math.sin(u) * lerp(.105, .125, v), .885 + .15 * v - .02 * (1 - math.cos(u)), lerp(.70, .50, v) - (1 - math.cos(u)) * .15) for v in np.linspace(0, 1, 6)] for u in np.linspace(-1.25, 1.25, 12)], GLASS, .004))
    # 뼈대, 엔진
    a.append(both(slab(rounded([(.40, .90), (.46, .80), (.10, .56), (-.24, .38), (-.32, .42), (-.28, .58), (.02, .72)], .03, 3), .118, .04, LAMPIN, .012)))
    a += [box(.25, .26, .30, LAMPIN, .04, 3, (0, .44, .06)), box(.21, .22, .20, BLACK, .03, 2, (0, .60, .17), rx=.35), both(lathe([(.10, 0), (.118, .0), (.122, .085), (.09, .10)], BLACK, 24)) if False else both(move(lathe([(0, .0), (.018, .0), (.018, .075), (0, .09)], BLACK, 24), (.125, .42, -.03))), box(.30, .20, .03, MESH, .01, 1, (0, .50, .36), rx=-.2)]
    a.append(both(slab(rounded([(-.24, .46), (-.24, .37), (-.70, .275), (-.76, .31), (-.70, .345), (-.42, .43)], .025, 3), .105, .032, ALLOY, .008))) # 뒤 팔
    a += [cyl((0, .60, -.22), (0, .42, -.30), .032, AMBER, 16), cyl((.0, .58, -.23), (.0, .46, -.285), .045, BLACK, 16)]
    a += [tube([(.08, .36, .24), (.09, .22, .16), (.10, .19, -.05), (.12, .24, -.28), (.145, .34, -.44)], .024, CHROME, 12), cyl((.150, .345, -.42), (.185, .46, -.80), .050, LAMPIN, 24, .054), cyl((.185, .46, -.80), (.187, .467, -.822), .036, BLACK, 20)] # 배기통
    a.append(both(join(box(.10, .02, .03, LAMPIN, .006, 2, (.185, .36, -.26)), slab(rounded([(-.20, .47), (-.18, .36), (-.28, .34), (-.31, .44)], .02, 3), .145, .01, BLACK, .003)))) # 발판
    a.append(tube([(-.085, .30, -.70), (-.085, .345, -.70), (-.085, .47, -.05), (-.085, .42, -.02), (-.085, .275, -.66)], .009, BLACK, 6)) # 사슬
    a.append(box(.10, .10, .02, BLACK, .01, 1, (0, .74, -.86), rx=-.5)); a.append(bplate(.70, -.905, -.35)); a.append(slab(rounded([(-.80, .86), (-.90, .86), (-.925, .64), (-.895, .64)], .015, 3), 0, .10, BLACK, .006)); a.append(both(tube([(.08, .39, -.16), (.13, .20, -.12), (.17, .03, -.16)], .01, BLACK, 6)) if False else tube([(-.09, .30, -.12), (-.13, .16, -.10), (-.19, .02, -.12)], .010, BLACK, 6))
    f = [fork(.095, .93, .44, .30, .72, .024, ALLOY), fender(.322, .062, .72, .30, 48, 158, PAINT), box(.24, .03, .07, LAMPIN, .01, 2, (0, .90, .45)), box(.24, .03, .06, LAMPIN, .01, 2, (0, .76, .515)), grips(.20, .905, .40, .035), both(cyl((.095, .915, .44), (.21, .905, .40), .014, LAMPIN, 10)), box(.15, .07, .03, BLACK, .01, 2, (0, .955, .50), rx=-.5), box(.13, .055, .012, SCREEN, 0, 1, (0, .965, .482), rx=-.5), both(box(.03, .09, .07, LAMPIN, .01, 2, (.082, .36, .68)))]
    f.append(mirror2(.17, .955, .56, 1.0, .10))
    return dict(body=join(*a), fork=join(*f), info=dict(zf=zf, zr=zr, rf=rf, rr=rr, wheels=["b_sport_f", "b_sport_r"], seat=[0, .83, -.34], hand=[.265, .915, .375], foot=[.185, .375, -.27], lean=.62, head=[0, .93, .45], tilt=.40, plate=[.70, .70], stand=-.16))

def cruiser():
    """낮고 길게 앉아 타는 오토바이"""
    zf, zr, rf, rr = .92, -.76, .335, .320
    a = [loft([(-.26, .72, .055, .04, .05, 2.2), (-.14, .755, .10, .065, .08, 2.4), (.04, .79, .150, .095, .10, 2.4), (.22, .815, .155, .10, .095, 2.4), (.36, .83, .105, .075, .07, 2.3), (.44, .83, .045, .035, .035, 2)], PAINT)] # 물방울 연료통
    a += [box(.055, .014, .22, CHROME, .006, 2, (0, .905, .12), rx=.10), cyl((0, .905, .20), (0, .922, .20), .036, CHROME, 24), cyl((0, .922, .20), (0, .925, .20), .031, SCREEN, 24)]
    a.append(loft([(-.62, .665, .075, .05, .045, 2.6), (-.50, .655, .150, .045, .05, 2.6), (-.36, .635, .175, .04, .05, 2.6), (-.22, .655, .125, .045, .05, 2.5), (-.12, .69, .06, .03, .03, 2)], HIDE)); a.append(loft([(-.92, .735, .075, .035, .03, 2.6), (-.78, .735, .110, .038, .03, 2.6), (-.64, .715, .100, .03, .03, 2.4)], HIDE))
    a.append(fender(.37, .115, zr, rr, 35, 200, PAINT, 22, .055))
    for z, r in ((.17, -.42), (-.09, .40)): a += [fins(z, .56, r, .20, .22, .19, 8), move(box(.19, .05, .19, CHROME, .02, 3, (0, 0, 0)), (0, .56 + .135 * math.cos(r), z - .135 * math.sin(r) * -1 if False else z + .135 * math.sin(-r) * -1 * -1), rx=r)]
    a += [box(.24, .22, .36, LAMPIN, .06, 3, (0, .36, .03)), both(move(lathe([(0, 0), (.03, 0), (.032, .10), (.0, .12)], CHROME, 28), (.115, .36, .08))), both(move(lathe([(0, 0), (.022, 0), (.024, .06), (.0, .08)], CHROME, 24), (.115, .39, -.13))), cyl((.10, .56, .04), (.175, .56, .04), .085, CHROME, 28), cyl((.175, .56, .04), (.18, .56, .04), .06, BLACK, 28), box(.18, .15, .26, BLACK, .03, 2, (0, .33, -.24))]
    fr = .019; a += [both(tube([(.03, .86, .50), (.10, .60, .47), (.115, .24, .34), (.115, .20, .10), (.115, .22, -.34), (.10, .36, -.42), (.09, .58, -.40)], fr, BLACK, 10)), tube([(0, .80, .52), (0, .74, .28), (0, .68, -.10), (0, .60, -.38)], .026, BLACK, 10), both(tube([(.10, .36, -.36), (.125, .33, -.60), (.125, .32, -.76)], .020, CHROME, 10)), both(tube([(.125, .34, -.74), (.12, .62, -.56)], .030, CHROME, 12)), both(tube([(.13, .33, -.76), (.135, .55, -.80), (.12, .69, -.74)], .008, CHROME, 6))]
    for y, z0, d in ((.46, .28, 0), (.40, .02, .03)): a += [tube([(.10, y + .14, z0 - .02), (.17, y + .08, z0 + .09 - d), (.175, .29 - d, z0 + .10 - d * 4), (.175, .25 + d * 2.6, z0 - .10), (.17, .25 + d * 2.6, -.30)], .024, CHROME, 12), cyl((.17, .25 + d * 2.6, -.30), (.185, .28 + d * 2.6, -1.06), .040, CHROME, 24, .046), cyl((.185, .28 + d * 2.6, -1.055), (.185, .28 + d * 2.6, -1.062), .032, BLACK, 20)]
    a += [both(join(cyl((.12, .27, .40), (.21, .27, .42), .012, CHROME, 10), box(.11, .022, .22, RUBBER, .008, 2, (.235, .285, .44), rx=-.25)))]
    a += [both(loft([(-1.04, .54, .055, .12, .13, 3.4), (-.98, .54, .085, .145, .155, 3.4), (-.62, .54, .085, .145, .155, 3.4), (-.56, .55, .055, .11, .12, 3.4)], HIDE, 24, 14, (.225, 0, 0))), both(join(box(.012, .20, .03, BLACK, .003, 1, (.312, .56, -.70)), box(.012, .20, .03, BLACK, .003, 1, (.312, .56, -.90)), box(.016, .03, .036, CHROME, .004, 1, (.316, .52, -.70)), box(.016, .03, .036, CHROME, .004, 1, (.316, .52, -.90))))]
    a += [move(lathe([(-.035, 0), (-.03, .032), (0, .045), (.008, .045), (.014, 0)], [CHROME, CHROME, CHROME, TLED], 20), (0, .60, -1.10), ry=math.pi / 2 * 1), both(join(tube([(.03, .60, -1.06), (.12, .60, -1.07)], .007, CHROME, 6), move(lathe([(-.03, 0), (-.02, .026), (.01, .028), (.014, 0)], [CHROME, CHROME, AMBER], 14), (.135, .60, -1.075), ry=math.pi / 2))), bplate(.47, -1.10, -.12)]
    f = [fork(.115, .88, .50, .335, .92, .025, CHROME, CHROME), fender(.358, .078, zf, rf, 42, 158, PAINT, 18, .045), both(slab([(.90, .33), (.94, .33), (.97, .68), (.93, .69)], .095, .008, CHROME, .002)), box(.29, .035, .08, CHROME, .012, 2, (0, .885, .50)), box(.29, .035, .08, CHROME, .012, 2, (0, .74, .585)), both(tube([(.04, .91, .47), (.07, 1.08, .42), (.22, 1.13, .34), (.33, 1.10, .20)], .013, CHROME, 10)), grips(.33, 1.10, .20, .06)]
    f += [move(lathe([(-.11, 0), (-.10, .045), (-.05, .085), (0, .098), (.012, .098), (.006, .088), (.0, .086)], CHROME, 32), (0, .83, .66), ry=-math.pi / 2), move(lathe([(.0, .088), (.012, .07), (.02, .03), (.022, 0)], HEAD, 32, 80), (0, .83, .66), ry=-math.pi / 2), both(move(lathe([(-.045, 0), (-.03, .032), (0, .038), (.006, .034), (.012, 0)], [CHROME, CHROME, CHROME, AMBER], 20), (.16, .80, .62), ry=-math.pi / 2)), both(tube([(.09, .82, .60), (.15, .80, .60)], .008, CHROME, 6)), mirror2(.27, 1.13, .28, 1.15, .13)]
    return dict(body=join(*a), fork=join(*f), info=dict(zf=zf, zr=zr, rf=rf, rr=rr, wheels=["b_wire_f", "b_wire_r"], seat=[0, .685, -.36], hand=[.395, 1.115, .17], foot=[.235, .32, .44], lean=-.05, head=[0, .88, .50], tilt=.50, plate=[.47, .47], stand=-.18))

def scooter():
    """발판이 있는 작은 스쿠터. 뒤에 배달 상자"""
    zf, zr, rf, rr = .62, -.60, .235, .235
    a = [loft([(-.96, .66, .05, .05, .06, 2.6), (-.86, .62, .125, .10, .15, 2.8), (-.62, .56, .165, .16, .22, 2.8), (-.38, .53, .170, .17, .26, 2.8), (-.20, .50, .145, .16, .24, 2.8), (-.12, .48, .10, .12, .20, 2.8)], PAINT)]
    a.append(loft([(-.92, .745, .06, .03, .03, 2.6), (-.74, .765, .120, .035, .05, 2.8), (-.52, .745, .140, .035, .06, 2.8), (-.36, .715, .150, .035, .05, 2.8), (-.16, .715, .105, .03, .04, 2.6), (-.11, .70, .05, .02, .02, 2)], HIDE))
    a += [box(.34, .07, .44, PAINT, .025, 3, (0, .285, .08)), box(.30, .012, .40, RUBBER, .004, 1, (0, .324, .08)), box(.26, .10, .5, BLACK, .03, 2, (0, .24, .02))]
    S = []; # 다리 가리개
    for v in np.linspace(0, 1, 10): y = lerp(.27, .93, v); w = curve([(0, .15), (.3, .20), (.65, .205), (1, .12)], v); z = curve([(0, .30), (.25, .36), (1, .42)], v); S.append([(w * u, y, z + .075 * (1 - u * u)) for u in np.linspace(-1, 1, 13)])
    a += [shell(S, PAINT, .035), loft([(.38, .60, .05, .30, .22, 3), (.48, .60, .075, .30, .20, 2.6), (.52, .60, .03, .22, .12, 2)], PAINT, 20, 10), both(box(.05, .02, .02, AMBER, .006, 2, (.12, .80, .478))), both(box(.012, .012, .10, CHROME, .004, 1, (.205, .60, .37)))]
    a += [tube([(0, .30, .40), (0, .22, .20), (0, .22, -.20)], .03, BLACK, 10), slab(rounded([(-.20, .34), (-.20, .22), (-.62, .17), (-.68, .24), (-.58, .32)], .03, 3), .095, .07, LAMPIN, .015), cyl((.13, .235, -.60), (.16, .24, -.60), .06, BLACK, 20), tube([(-.10, .20, -.15), (-.125, .19, -.36)], .02, CHROME, 10), cyl((-.135, .20, -.36), (-.15, .27, -.86), .045, LAMPIN, 20, .05), both(tube([(.11, .24, -.62), (.11, .48, -.70)], .022, BLACK, 10))]
    a += [box(.15, .05, .025, TLED, .01, 2, (0, .635, -.955), rx=-.1), both(box(.05, .035, .02, AMBER, .008, 2, (.105, .625, -.925), ry=.4)), box(.16, .16, .02, BLACK, .01, 1, (0, .48, -.90), rx=.3), bplate(.47, -.925, -.2)]
    a += [box(.42, .38, .40, PAINT, .035, 3, (0, 1.01, -.84)), box(.43, .02, .41, BLACK, .006, 1, (0, 1.10, -.84)), box(.10, .05, .02, BLACK, .008, 1, (0, 1.09, -1.045)), both(tube([(.10, .78, -.66), (.12, .81, -.82), (.12, .81, -1.02)], .010, BLACK, 8)), box(.30, .02, .36, BLACK, .006, 1, (0, .812, -.84))]
    f = [fork(.075, .60, .47, .235, .62, .022, BLACK), fender(.258, .066, zf, rf, 38, 158, PAINT, 16, .05), tube([(0, .60, .47), (0, .98, .39)], .026, BLACK, 12), loft([(.28, 1.00, .10, .035, .05, 2.6), (.34, 1.01, .14, .05, .08, 2.6), (.42, 1.01, .11, .055, .085, 2.4), (.47, 1.005, .06, .045, .06, 2)], PAINT, 24, 12), both(cyl((.10, 1.01, .36), (.21, 1.02, .33), .013, BLACK, 10)), grips(.21, 1.02, .33, .03), move(lathe([(-.02, .062), (.006, .062), (.0, .055)], CHROME, 28), (0, 1.0, .465), ry=-math.pi / 2), move(lathe([(-.004, .057), (.01, .04), (.015, 0)], HEAD, 28, 80), (0, 1.0, .465), ry=-math.pi / 2), box(.13, .055, .012, SCREEN, 0, 1, (0, 1.048, .325), rx=-1.0), mirror2(.17, 1.04, .34, 1.1, .16)]
    return dict(body=join(*a), fork=join(*f), info=dict(zf=zf, zr=zr, rf=rf, rr=rr, wheels=["b_small", "b_small"], seat=[0, .765, -.36], hand=[.275, 1.022, .31], foot=[.10, .335, .14], lean=.02, head=[0, .80, .44], tilt=.36, plate=[.47, .47], stand=0.0))

# ---------- 보트 ----------
def hull(st, mats, m=44, smooth=5):
    """줄마다의 점 [(z, [(x, y)…])]을 이어 만든 배. 앞의 smooth개 점은 곡선으로, 나머지(갑판 안쪽)는 곧게 잇는다"""
    Z = [q[0] for q in st]; k = len(st[0][1]); zs = sorted(set([round(z, 4) for z in Z] + [round(z, 4) for z in np.linspace(Z[0], Z[-1], m)])); bm = bmesh.new(); ml = bm.faces.layers.int.new("mat"); V = []
    for z in zs:
        r = []
        for j in range(k): g = [np.interp(z, Z, [q[1][j][i] for q in st]) if j >= smooth else curve([(q[0], q[1][j][i]) for q in st], z) for i in (0, 1)]; r.append(bm.verts.new((max(g[0], 0), g[1], z)))
        V.append(r)
    for i in range(len(V) - 1):
        for j in range(k - 1): bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))[ml] = mats[j]
    for e in (0, -1): q = bm.faces.new(V[e]); q[ml] = mats[0]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.001); a = arrays(bm, None, 32); return both(a)
def rail(pts, r=.014, posts=(), y0=None):
    a = [tube(pts, r, CHROME, 8)]
    for i in posts: p = pts[i]; a.append(cyl((p[0], y0(p) if callable(y0) else y0, p[2]), p, r * .8, CHROME, 8))
    return join(*a)

def speed():
    """앉는 자리가 뒤에 있는 빠른 모터보트. y = 0이 물 높이"""
    # 점: 배 바닥 한가운데, 꺾이는 선, 옆 띠 아래, 옆 띠 위, 난간선, 갑판 안쪽, 조종석 벽 위, 벽 아래, 바닥 가운데
    st = lambda z, k, c, s, d, w, f: (z, [(0, k), c, (s[0] * .985, s[1] - .20), (s[0], s[1] - .10), s, (w, d), (w, d - .001), (w if f < d - .05 else w * .5, f), (0, f if f < d - .05 else d + .035)])
    S = [st(-2.9, -.30, (.86, -.16), (1.06, .50), .52, .78, .52), st(-2.35, -.34, (.92, -.16), (1.12, .52), .54, .80, .54), st(-2.33, -.34, (.92, -.16), (1.12, .52), .54, .80, .02), st(-.6, -.36, (.94, -.12), (1.16, .58), .60, .82, .02), st(.60, -.34, (.84, -.02), (1.10, .66), .68, .76, .02), st(.62, -.34, (.84, -.02), (1.10, .66), .68, .76, .68), st(1.7, -.20, (.52, .16), (.82, .76), .79, .48, .79), st(2.5, .06, (.22, .42), (.45, .83), .85, .20, .85), st(3.05, .52, (.05, .70), (.09, .88), .89, .03, .89)]
    a = [hull(S, [PAINT, PAINT, PAINT, GEL, GEL, GEL, GEL, WOOD])]
    a.append(tube([(1.115 * 1.01, .515, -2.4), (1.165, .575, -.6), (1.105, .655, .6), (.83, .755, 1.7), (.46, .825, 2.5), (.10, .875, 3.04)], .022, CHROME, 8)); a.append(flip(a[-1]))
    # 앞유리
    W = [];
    for u in np.linspace(-1, 1, 21): x = .84 * math.sin(u * 1.35) / math.sin(1.35); z = .30 + .62 * (math.cos(u * 1.35) - math.cos(1.35)) / (1 - math.cos(1.35)); y = np.interp(z, [.3, .6, 1.7], [.66, .68, .79]); W.append([(x, y, z), (x * .97, y + .17, z - .10), (x * .93, y + .33, z - .21)])
    a += [shell(W, GLASS, .006), tube([p[2] for p in W], .012, CHROME, 8), tube([p[0] for p in W], .010, CHROME, 6)]
    # 조종대와 자리
    a += [box(.62, .52, .30, GEL, .06, 3, (.42, .42, .44)), box(.62, .52, .30, GEL, .06, 3, (-.42, .42, .44)), box(.44, .13, .02, SCREEN, 0, 1, (.42, .60, .285), rx=.25), move(wheel_in(.17), (.42, .54, .20), rx=.35), box(.05, .16, .05, CHROME, .015, 2, (.80, .56, .18), rx=.2)]
    def seat2(x, z): return join(move(join(box(.50, .16, .50, GEL, .05, 3, (0, .0, 0)), box(.46, .06, .46, HIDE, .03, 3, (0, .09, 0)), box(.50, .46, .13, GEL, .05, 3, (0, .32, -.26), rx=-.16), box(.44, .40, .06, HIDE, .03, 3, (0, .33, -.20), rx=-.16)), (x, .34, z)), cyl((x, .02, z), (x, .28, z), .06, CHROME, 16))
    a += [seat2(.42, -.28), seat2(-.42, -.28), box(1.50, .30, .50, GEL, .05, 3, (0, .17, -1.95)), box(1.44, .08, .46, HIDE, .035, 3, (0, .35, -1.95)), box(1.50, .42, .12, GEL, .05, 3, (0, .50, -2.22), rx=-.15), box(1.44, .34, .06, HIDE, .03, 3, (0, .50, -2.155), rx=-.15)]
    # 바깥 엔진 두 개
    for x in (-.36, .36): a += [loft([(-3.36, .90, .11, .15, .17, 4.5), (-3.33, .90, .15, .20, .21, 4.5), (-3.10, .91, .165, .24, .23, 4.5), (-2.92, .90, .155, .21, .22, 4.5), (-2.87, .89, .11, .14, .17, 4)], lambda c: LAMPIN if c.y < .77 else PAINT if .95 < c.y < 1.0 else GEL, 24, 20, (x, 0, 0)), box(.16, .75, .24, LAMPIN, .05, 2, (x, .36, -3.10)), box(.09, .40, .20, LAMPIN, .03, 2, (x, -.16, -3.10)), move(loft([(-.20, 0, .03, .03, .03, 2), (0, 0, .065, .065, .065, 2), (.22, 0, .02, .02, .02, 2)], LAMPIN, 14, 8), (x, -.36, -3.08))] + [move(box(.02, .16, .07, CHROME, .006, 1, (0, .09, 0), ry=.6), (x, -.36, -3.29), rz=TAU * k / 3) for k in range(3)]
    a += [both(join(box(.035, .03, .10, DRL, .01, 2, (.16, .87, 2.86), ry=.4))), box(.10, .03, .03, CHROME, .01, 2, (0, .92, 2.5)), both(rail([(.40, .85, 2.36), (.42, .98, 2.30), (.62, .95, 1.80), (.66, .82, 1.76)], .012)), cyl((-.95, .55, -2.6), (-.95, 1.25, -2.6), .012, CHROME, 8), move(lathe([(0, 0), (0, .03), (.05, .03), (.06, 0)], DRL, 12), (-.95, 1.25, -2.6), rz=math.pi / 2)]
    a += [box(1.5, .02, .45, WOOD, .006, 1, (0, .50, -2.68) if False else (0, .545, -2.62)), both(cyl((.98, .30, -.2), (1.01, .30, .2), .0, CHROME) if False else None) if False else None]
    return dict(body=join(*a), info=dict(seat=[.42, .47, -.30], hand=[.155, .56, .24], hx=.42, foot=[.12, .06, .10], lean=.10, sit=1, eye=[.42, 1.36, -.26], bow=3.0, stern=-2.9, prop=-3.3))

def jet():
    """걸터앉아 타는 수상 오토바이"""
    st = lambda z, k, c, s, w, d, t: (z, [(0, k), c, (s[0], s[1] - .07), s, (w, d), (w * .82, d + .01), (w * .62, t), (0, t + .01)])
    S = [st(-1.50, -.16, (.44, -.08), (.54, .16), .46, .19, .19), st(-1.0, -.20, (.48, -.09), (.58, .17), .48, .19, .19), st(-.98, -.20, (.48, -.09), (.58, .17), .48, .10, .10), st(-.1, -.21, (.48, -.06), (.60, .20), .50, .12, .12), st(.55, -.18, (.40, .04), (.56, .27), .46, .20, .20), st(1.1, -.05, (.24, .17), (.42, .36), .32, .37, .42), st(1.50, .14, (.09, .29), (.20, .42), .13, .44, .46), st(1.68, .33, (.02, .39), (.04, .44), .02, .45, .455)]
    a = [hull(S, [BLACK, PAINT, GEL, GEL, GEL, RUBBER, RUBBER], 40, 4)]
    a.append(loft([(-1.30, .30, .10, .04, .14, 2.8), (-1.15, .36, .17, .08, .26, 2.8), (-.70, .44, .185, .10, .34, 2.8), (-.10, .50, .175, .10, .38, 2.7), (.18, .56, .20, .14, .40, 2.6), (.55, .60, .26, .16, .36, 2.6), (.95, .54, .25, .11, .26, 2.6), (1.30, .46, .15, .05, .12, 2.4), (1.52, .42, .05, .02, .04, 2)], lambda c: PAINT if c.z > .16 and c.y > .42 and not (abs(c.x) < .07 and c.z < .8) else BLACK if c.z > .16 else PAINT))
    a.append(loft([(-1.22, .47, .08, .03, .03, 2.6), (-1.05, .50, .15, .045, .05, 2.8), (-.62, .55, .165, .045, .05, 2.8), (-.50, .54, .16, .04, .05, 2.8), (-.02, .60, .145, .045, .05, 2.6), (.10, .62, .08, .03, .03, 2)], HIDE))
    a += [box(.30, .10, .16, BLACK, .03, 3, (0, .73, .34), rx=-.5), box(.17, .07, .012, SCREEN, 0, 1, (0, .77, .272), rx=-.65), shell([[(math.sin(u) * .22, .70 + .15 * v, .52 - .14 * v - (1 - math.cos(u)) * .2) for v in np.linspace(0, 1, 5)] for u in np.linspace(-1.1, 1.1, 11)], GLASS, .005)]
    a += [both(box(.11, .03, .02, DRL, .008, 2, (.13, .50, 1.20), ry=.35, rx=-.4)), both(tube([(.22, .44, -1.18), (.24, .50, -1.36), (.0, .50, -1.42)], .013, CHROME, 8)), cyl((0, -.02, -1.45), (0, -.02, -1.60), .075, BLACK, 20), both(mirror2(.16, .76, .40, 1.0, .05) if False else box(.10, .06, .04, BLACK, .015, 2, (.24, .73, .46)))]
    f = [cyl((0, .66, .24), (0, .80, .20), .03, BLACK, 12), both(tube([(.0, .80, .20), (.12, .83, .19), (.24, .83, .14)], .014, BLACK, 10)), grips(.24, .83, .14, .04)]
    return dict(body=join(*a), fork=join(*f), info=dict(seat=[0, .60, -.42], hand=[.30, .83, .12], foot=[.33, .13, -.12], lean=.30, eye=[0, 1.28, -.22], head=[0, .80, .20], tilt=.25, bow=1.65, stern=-1.5, prop=-1.55))

def fisher():
    """작은 조타실이 있는 고기잡이 배"""
    st = lambda z, k, c, s, d, w, f: (z, [(0, k), c, (s[0] * .97, s[1] - .34), (s[0], s[1] - .16), s, (w, d), (w, d - .001), (min(w, c[0] - .10) if f < d - .05 else w * .5, f), (0, f if f < d - .05 else d + .03)])
    S = [st(-3.9, -.45, (1.05, -.20), (1.36, .72), .74, 1.20, .74), st(-3.72, -.50, (1.12, -.22), (1.40, .72), .74, 1.22, .74), st(-3.70, -.50, (1.12, -.22), (1.40, .72), .74, 1.22, .20), st(-1.0, -.58, (1.22, -.18), (1.48, .78), .80, 1.28, .20), st(1.0, -.56, (1.08, -.04), (1.44, .98), 1.0, 1.24, .20), st(2.05, -.46, (.76, .16), (1.20, 1.16), 1.18, .92, .20), st(2.07, -.46, (.76, .16), (1.20, 1.16), 1.18, .92, 1.18), st(3.1, -.10, (.34, .60), (.72, 1.36), 1.38, .46, 1.38), st(3.85, .62, (.05, 1.10), (.12, 1.50), 1.51, .04, 1.51)]
    a = [hull(S, [PAINT, PAINT, PAINT, GEL, GEL, GEL, GEL, WOOD], 40)]
    a.append(tube([(1.42, .72, -3.8), (1.50, .78, -1.0), (1.46, .98, 1.0), (1.22, 1.16, 2.05), (.74, 1.36, 3.1), (.12, 1.50, 3.86)], .035, WOOD, 8)); a.append(flip(a[-1]))
    # 조타실
    z0, z1 = .15, 1.85; hw = .92; yt = 2.38
    for s in (-1, 1): a += [box(.05, 1.02, z1 - z0, GEL, .01, 1, (s * hw, .70, (z0 + z1) / 2)), box(.05, .20, z1 - z0, GEL, .01, 1, (s * hw, 2.24, (z0 + z1) / 2)), box(.012, .94, 1.52, GLASS, 0, 1, (s * hw, 1.68, 1.0))] + [box(.06, .96, .07, GEL, .01, 1, (s * hw, 1.68, z)) for z in (z0 + .035, 1.0, z1 - .035)]
    a += [box(hw * 2, .86, .05, GEL, .01, 1, (0, .78, z1)), box(hw * 2, .22, .05, GEL, .01, 1, (0, 2.23, z1)), box(hw * 1.9, .98, .012, GLASS, 0, 1, (0, 1.66, z1))] + [box(.07, 1.0, .06, GEL, .01, 1, (x, 1.66, z1)) for x in (-hw + .03, -.30, .30, hw - .03)]
    a += [box(hw * 2 + .30, .07, z1 - z0 + .55, GEL, .03, 3, (0, yt, (z0 + z1) / 2 + .02)), box(hw * 2 + .32, .03, z1 - z0 + .57, PAINT, .01, 1, (0, yt - .03, (z0 + z1) / 2 + .02)), box(hw * 1.9, .10, .40, WOOD, .02, 2, (0, 1.12, 1.62)), box(hw * 1.9, .9, .10, GEL, .01, 1, (0, .66, 1.45)), move(wheel_in(.20), (0, 1.20, 1.32), rx=.2), box(.34, .22, .04, SCREEN, 0, 1, (.52, 1.30, 1.55), rx=.15), box(.38, .26, .06, BLACK, .02, 2, (.52, 1.30, 1.58), rx=.15)]
    a += [cyl((0, yt, .7), (0, yt + 1.35, .62), .030, GEL, 10), cyl((-.42, yt + .85, .65), (.42, yt + .85, .65), .018, GEL, 8), move(lathe([(0, 0), (0, .035), (.07, .035), (.08, 0)], DRL, 12), (0, yt + 1.35, .62), rz=math.pi / 2), box(.60, .09, .12, GEL, .03, 2, (0, yt + .30, .95)), cyl((0, yt, .95), (0, yt + .26, .95), .04, GEL, 12), both(join(cyl((.62, yt + .03, 1.72), (.62, yt + .10, 1.72), .02, LAMPIN, 8), move(lathe([(-.08, 0), (-.06, .05), (0, .07), (.008, .0)], [LAMPIN, LAMPIN, HEAD], 18), (.62, yt + .15, 1.78), ry=-math.pi / 2)))]
    # 뒤 갑판: 상자, 그물 감개, 난간
    a += [box(.62, .34, .44, CHROME if False else GEL, .03, 2, (-.62, .38, -2.6)), box(.64, .05, .46, PAINT, .015, 2, (-.62, .57, -2.6)), box(.60, .30, .42, WOOD, .01, 1, (-.64, .35, -1.9)), cyl((-.55, .72, -3.25), (.55, .72, -3.25), .17, WOOD, 20), cyl((-.60, .72, -3.25), (-.55, .72, -3.25), .30, PAINT, 24), cyl((.55, .72, -3.25), (.60, .72, -3.25), .30, PAINT, 24), both(cyl((.62, .22, -3.25), (.62, .74, -3.25), .035, LAMPIN, 10)), move(lathe([(math.cos(TAU * k / 8) * .055, .24 + math.sin(TAU * k / 8) * .055) for k in range(9)], AMBER, 24, 80), (hw + .05, 1.15 - .45, .60))]
    pr = [(1.36, 1.52, .9), (1.16, 1.70, 2.05), (.70, 1.90, 3.1), (.16, 2.02, 3.72)]; a += [both(rail(pr, .016, (0, 1, 2, 3), lambda p: np.interp(p[2], [.9, 2.05, 3.1, 3.72], [.97, 1.16, 1.36, 1.48]))), both(rail([(1.36, .74, -3.7), (1.36, 1.10, -3.6), (1.40, 1.12, -2.2), (1.42, .78, -2.1)], .016))]
    for z in (-2.8, -.8, 1.2): a.append(both(join(cyl((1.56 - (.06 if z > 1 else 0), .20 + (.2 if z > 1 else 0), z), (1.56 - (.06 if z > 1 else 0), .58 + (.2 if z > 1 else 0), z), .10, BLACK, 16)))) # 옆에 매단 고무
    a += [both(box(.03, .05, .09, AMBER, .01, 1, (hw + .03, 2.05, 1.7)))]
    return dict(body=join(*a), info=dict(seat=[0, 1.12, 1.02], hand=[.17, 1.24, 1.26], foot=[.11, .22, .96], lean=.0, up=1, eye=[0, 1.92, 1.10], bow=3.85, stern=-3.9, prop=-3.9))

# ---------- 덧붙이는 부속 ----------
def wing(kind):
    """뒤 날개. 폭 1.6m 기준, 원점은 트렁크 위"""
    def foil(y, z, w, c, t, rx, m): P = rounded([(-c / 2, 0), (-c * .2, t), (c * .3, t * .7), (c / 2, 0), (0, -t * .3)], .01, 3); return move(move(slab([(a, b) for a, b in P], 0, w, m, .002), (0, 0, 0), rx=rx), (0, y, z))
    if kind == 1: return join(loft([(-.13, .055, .74, .012, .03, 3.5), (-.05, .030, .76, .018, .03, 3.5), (.06, .006, .74, .012, .02, 3.5), (.10, .0, .70, .003, .01, 3)], PAINT, 36, 10)) # 낮은 오리꼬리
    if kind == 2: return join(foil(.17, -.03, 1.46, .24, .028, .10, PAINT), both(slab(rounded([(.05, -.03), (-.04, -.03), (-.09, .17), (.03, .17)], .015, 3), .52, .022, PAINT, .005)))
    return join(foil(.30, -.06, 1.58, .27, .030, .16, BLACK), foil(.375, -.15, 1.58, .11, .018, .45, BLACK), both(slab(rounded([(-.24, .24), (-.22, .42), (.06, .37), (.09, .24)], .02, 3), .795, .010, PAINT, .003)), both(slab(rounded([(.10, -.03), (.0, -.03), (-.09, .29), (.0, .30)], .015, 3), .44, .014, BLACK, .003)))
def roof(kind):
    """지붕 위. 폭 1.1, 길이 1.3 기준, 원점은 지붕 가운데"""
    if kind == 1: return join(both(join(tube([(.52, .0, .62), (.52, .075, .50), (.52, .075, -.50), (.52, .0, -.62)], .016, LAMPIN, 8))), *[box(1.12, .022, .05, LAMPIN, .008, 2, (0, .09, z)) for z in (-.38, .0, .38)])
    if kind == 2: return join(roof(1), box(.80, .34, 1.0, BLACK, .10, 4, (0, .27, .02)), box(.82, .02, 1.02, LAMPIN, .006, 1, (0, .20, .02)))
    return join(box(1.10, .035, .06, BLACK, .01, 2, (0, .055, .52)), *[join(move(lathe([(-.06, 0), (-.045, .055), (0, .068), (.008, .068)], LAMPIN, 20), (x, .125, .54), ry=-math.pi / 2), move(lathe([(.004, .064), (.012, .03), (.014, 0)], DRL, 20, 80), (x, .125, .54), ry=-math.pi / 2)) for x in (-.42, -.14, .14, .42)])
BIKES = dict(moto=sport, cruiser=cruiser, scooter=scooter); BOATS = dict(speed=speed, jet=jet, fisher=fisher)
BW = {"b_sport_f": (.300, .058, .212, "five"), "b_sport_r": (.310, .088, .212, "five"), "b_wire_f": (.335, .052, .245, "wire"), "b_wire_r": (.320, .078, .205, "wire"), "b_small": (.235, .055, .140, "small")}
def make(n):
    if n in BIKES or n in BOATS: return {**BIKES, **BOATS}[n]()
    if n in BW: return dict(body=bike_wheel(*BW[n]))
    if n.startswith("wing"): return dict(body=wing(int(n[4])))
    return dict(body=roof(int(n[4])))
def whole(n):
    """미리 보기: 바퀴까지 붙인 모습"""
    d = make(n); a = [d["body"]]; i = d.get("info", {})
    if "fork" in d: a.append(d["fork"])
    if "wheels" in i: a += [move(bike_wheel(*BW[i["wheels"][0]]), (0, i["rf"], i["zf"])), move(bike_wheel(*BW[i["wheels"][1]]), (0, i["rr"], i["zr"]))]
    a = join(*a); return a if n not in BOATS else move(a, (0, .5, 0))
