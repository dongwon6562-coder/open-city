"""거리의 물건: 노점 수레, 악기, 공사 장비, 정류장. 모두 새로 그린 모양이다(실제 상표의 모양은 쓰지 않음)
좌표: x 옆, y 위, z 손님 쪽. python3 street.py 이름… 나올곳 → pack.gd가 assets/street/*.res로"""
from rides import *
TINT, BLK, CHR, RUB, LMP, RED, GLS, DRK, WHT, NET, GAL, ORG, CON, FRED, FCRM, FBLU, _L, BRS, YEL, _R, INOX, SPR, MAH, PLY, BUN, DOG, VEG, APL, BAN, CIT, CRD, TAPE, FACE, GRN, BLU, SOIL, LED, PORC = range(38)
# 바탕색, 검정, 크롬, 고무, 등, 빨강, 유리, 어두운 속, 흰 칠, 그물, 아연 도금, 주황, 콘크리트, 빨간 천, 크림색 천, 파란 천, -, 놋쇠, 중장비 노랑, -, 스테인리스, 가문비나무, 마호가니, 합판, 빵, 소시지, 푸른 채소, 사과, 바나나, 귤, 골판지, 반사띠, 표지판, 초록 칠, 파란 칠, 흙, 주황 불, 흰 플라스틱
import random
def umbrella(y, R, a, b, n=8, h=.52, at=(0, 0)):
    """살 사이가 늘어진 파라솔. 판마다 색이 번갈아 바뀌고 가장자리에 물결 장식이 달렸다"""
    x0, z0 = at; o = [cyl((x0, .05, z0), (x0, y + h + .05, z0), .019, GAL, 12), move(lathe([(0, .0), (0, .03), (.05, .022), (.09, 0)], a, 12), (x0, y + h, z0), rz=math.pi / 2)]
    for q in range(n):
        m = a if q % 2 else b; g = []; e = []
        for i in range(7):
            u = i / 6; an = TAU * (q + u) / n; sag = 1 - .075 * math.sin(math.pi * u); row = []
            for j in range(7): v = j / 6; r = R * v * lerp(1, sag, v); row.append((x0 + math.cos(an) * r, y + h * (1 - v ** 1.35) - .03 * math.sin(math.pi * u) * v, z0 + math.sin(an) * r))
            g.append(row); p = row[-1]; k = .17 - .045 * abs(math.sin(math.pi * u * 2)); e.append([p, (p[0] * 1.0, p[1] - k * .5, p[2]), (p[0], p[1] - k, p[2])])
        o += [shell(g, m, .006), shell(e, m, .005)]; an = TAU * q / n; o.append(tube([(x0 + math.cos(an) * .03, y + h - .16, z0 + math.sin(an) * .03), (x0 + math.cos(an) * R * .52, y + h * .56, z0 + math.sin(an) * R * .52), (x0 + math.cos(an) * R * .985, y - .012, z0 + math.sin(an) * R * .985)], .006, GAL, 5))
    return join(*o)
def spoke(R, w, at, mat=GAL):
    a = [lathe([(-w, R - .035), (-w, R - .008), (-w * .5, R), (w * .5, R), (w, R - .008), (w, R - .035), (-w, R - .035)], RUB, 32), lathe([(-w * .8, R - .05), (-w * .8, R - .034), (w * .8, R - .034), (w * .8, R - .05), (-w * .8, R - .05)], mat, 32), cyl((-w * 1.6, 0, 0), (w * 1.6, 0, 0), .026, mat, 12)]
    for k in range(10): b = TAU * k / 10; a.append(tube([(w * .8 * (-1) ** k, .02 * math.sin(b), .02 * math.cos(b)), (0, (R - .045) * math.sin(b), (R - .045) * math.cos(b))], .004, mat, 4))
    return move(join(*a), at)
def bottle(x, y, z, m, h=.19, r=.032): return move(lathe([(0, 0), (0, r), (h * .62, r), (h * .74, r * .55), (h * .80, r * .5), (h, r * .14), (h, 0)], [m, m, m, m, m, m], 14), (x, y, z), rz=math.pi / 2)
def can(x, y, z, m): return move(lathe([(0, 0), (0, .029), (.006, .032), (.108, .032), (.118, .027), (.118, 0)], [CHR, CHR, m, CHR, CHR], 14), (x, y, z), rz=math.pi / 2)
def blob(at, r, mat, n=10, squash=1.0):
    p = [(-math.cos(math.pi * i / 8) * r * squash, max(math.sin(math.pi * i / 8) * r, 0)) for i in range(9)]; return move(lathe(p, mat, n, 80), at, rz=math.pi / 2)
def frank(at, ry=0.0):
    a = join(*[loft([(-.085, 0, .012, .012, .012, 2), (-.07, 0, .026, .026, .022, 2.2), (0, 0, .029, .03, .024, 2.2), (.07, 0, .026, .026, .022, 2.2), (.085, 0, .012, .012, .012, 2)], BUN, 10, 6), loft([(-.1, .018, .004, .004, .004, 2), (-.09, .018, .013, .013, .013, 2), (.09, .018, .013, .013, .013, 2), (.1, .018, .004, .004, .004, 2)], DOG, 8, 4), tube([(.006 * (-1) ** k, .033, -.08 + k * .02) for k in range(9)], .003, YEL, 4)]); return move(a, at, ry=ry)

# ---------- 노점 ----------
def dogcart():
    o = [box(1.62, .46, .74, INOX, .018, 2, (0, .67, 0)), box(1.74, .035, .86, INOX, .014, 2, (0, .915, 0)), box(1.56, .30, .012, FRED, .004, 1, (0, .66, .376)), box(1.66, .05, .06, INOX, .012, 2, (0, .44, .35)), box(1.66, .05, .06, INOX, .012, 2, (0, .44, -.35))]
    for s in (-1, 1): o += [spoke(.27, .022, (s * .60, .27, .30)), spoke(.27, .022, (s * .60, .27, -.30)), box(.05, .1, .7, GAL, .01, 1, (s * .60, .38, 0))]
    for k in range(3): x = -.52 + k * .34; o += [box(.31, .02, .42, CHR, .008, 2, (x, .942, -.06)), move(loft([(-.2, 0, .145, .05, .0, 5), (0, 0, .15, .065, .0, 5), (.2, 0, .145, .05, .0, 5)], INOX, 20, 8), (x, .955, -.06)), tube([(x - .05, 1.012, .06), (x - .05, 1.045, .06), (x + .05, 1.045, .06), (x + .05, 1.012, .06)], .007, BLK, 6)] if k else [box(.31, .02, .42, CHR, .008, 2, (x, .942, -.06)), box(.27, .012, .38, DRK, .004, 1, (x, .950, -.06))] + [tube([(x - .12, .965, -.22 + q * .035), (x + .12, .965, -.22 + q * .035)], .012, DOG, 8) for q in range(10)]
    o += [box(.40, .30, .56, INOX, .02, 2, (.60, 1.07, -.06)), box(.36, .22, .01, GLS, 0, 1, (.60, 1.08, .225)), box(.38, .015, .50, INOX, .004, 1, (.60, 1.225, -.06))] + [frank((.50 + q * .1, 1.245, -.06), 0) for q in range(3)]
    o += [bottle(-.30 + k * .085, .933, .33, m) for k, m in enumerate((RED, YEL, RED, YEL, VEG, WHT))] + [box(.18, .13, .12, BLK, .015, 2, (.24, 1.0, .33)), box(.12, .10, .10, WHT, .004, 1, (.24, 1.03, .335))]
    o += [can(-.76 + k * .072, .933, .34 - j * .072, (RED, BLU, GRN, WHT)[(k + j) % 4]) for k in range(4) for j in range(2)]
    o += [move(lathe([(0, 0), (0, .15), (.05, .16), (.40, .16), (.46, .10), (.50, .05), (.56, .05), (.56, 0)], WHT, 24), (-.55, .06, -.16), rz=math.pi / 2), box(.52, .34, .40, BLU, .03, 3, (.36, .235, -.12)), box(.54, .06, .42, WHT, .02, 2, (.36, .43, -.12))] # 가스통과 얼음 상자
    o += [tube([(-.87, .92, -.36), (-1.05, .98, -.36), (-1.08, .98, 0), (-1.05, .98, .36), (-.87, .92, .36)], .016, CHR, 10), umbrella(2.18, 1.28, FCRM, FBLU, at=(.02, .0))]; return join(*o)
def coffeecart():
    W, D = 2.3, 1.36; o = [box(W, .72, D, INOX, .03, 2, (0, .68, 0)), box(W * .96, .10, D * .92, BLK, .02, 1, (0, .30, 0)), box(W + .06, .09, D + .06, INOX, .03, 3, (0, 2.36, 0)), box(W - .04, .05, D - .04, WHT, .01, 1, (0, 2.30, 0))]
    for x in (-1, 1): o += [box(.07, 1.28, .07, INOX, .012, 2, (x * (W / 2 - .035), 1.66, D / 2 - .035)), box(.07, 1.28, .07, INOX, .012, 2, (x * (W / 2 - .035), 1.66, -D / 2 + .035)), box(.012, 1.16, D - .14, GLS, 0, 1, (x * (W / 2 - .03), 1.66, 0)), move(spoke(.29, .06, (0, 0, 0), GAL), (x * (W / 2 - .10), .29, -.05))]
    o += [box(W - .14, 1.16, .012, GLS, 0, 1, (-.0, 1.66, -D / 2 + .03)), box(.95, 1.16, .012, GLS, 0, 1, (-.63, 1.66, D / 2 - .03)), box(.05, 1.24, .05, INOX, .01, 1, (-.13, 1.66, D / 2 - .035))] # 왼쪽은 진열창, 오른쪽은 트인 창구
    o += [box(1.34, .035, .34, INOX, .012, 2, (.46, 1.06, D / 2 + .12))]; [o.append(tube([(.46 + s * .55, .84, D / 2), (.46 + s * .55, 1.04, D / 2 + .22)], .012, GAL, 6)) for s in (-1, 1)]
    aw = [[(-1.13 + 2.26 * i / 18, 2.33 - .30 * j / 4 - .03 * (j / 4) ** 2, D / 2 + .02 + .52 * j / 4) for j in range(5)] for i in range(19)] # 줄무늬 차양
    for i in range(18): o.append(shell([aw[i], aw[i + 1]], FRED if i % 2 else FCRM, .006)); p, q = aw[i][4], aw[i + 1][4]; m = ((p[0] + q[0]) / 2, p[1] - .13, p[2]); o.append(shell([[p, (p[0], p[1] - .09, p[2])], [((p[0] + q[0]) / 2, p[1], p[2]), m], [q, (q[0], q[1] - .09, q[2])]], FRED if i % 2 else FCRM, .005))
    for j, y in enumerate((1.10, 1.40, 1.70)): # 진열장: 도넛, 베이글, 머핀
        o.append(box(.90, .015, .34, GAL, .004, 1, (-.63, y, .44)))
        for k in range(6):
            for z in (.36, .52):
                x = -.98 + k * .14
                if j < 2: t = lathe([(math.cos(TAU * q / 8) * .018 * 1.0, .032 + math.sin(TAU * q / 8) * .020) for q in range(9)], (BUN if j else (FRED, WHT, MAH)[k % 3]), 14, 80); o.append(move(t, (x, y + .028, z), rz=math.pi / 2))
                else: o += [blob((x, y + .055, z), .04, BUN if k % 2 else MAH, 10, .8), move(lathe([(0, 0), (0, .024), (.042, .034), (.042, 0)], CRD, 10), (x, y + .008, z), rz=math.pi / 2)]
    o += [box(.60, .46, .36, INOX, .03, 3, (-.1, 1.30, -.42)), box(.40, .03, .24, BLK, .004, 1, (-.1, 1.11, -.26))] + [cyl((-.26 + k * .16, 1.30, -.24), (-.26 + k * .16, 1.22, -.24), .022, CHR, 10) for k in range(3)] + [move(lathe([(0, 0), (0, .13), (.40, .13), (.46, .06), (.48, 0)], INOX, 24), (.50, 1.06, -.42), rz=math.pi / 2), move(lathe([(0, 0), (0, .13), (.40, .13), (.46, .06), (.48, 0)], INOX, 24), (.82, 1.06, -.42), rz=math.pi / 2)]
    o += [box(W - .2, .03, .42, INOX, .006, 1, (0, 1.05, -.42))] + [move(lathe([(0, 0), (0, .026), (.30, .036), (.30, 0)], WHT if k % 2 else CRD, 14), (.05 + k * .085, 1.08, .78), rz=math.pi / 2) for k in range(3)] + [box(.14, .10, .10, CRD, .005, 1, (.98, 1.13, .80)), box(1.6, .03, .06, LMP, .005, 1, (0, 2.265, .1))]
    return join(*o)
def crate(w, d, h=.16, m=PLY): return join(*[box(w, h * .42, .014, m, .002, 1, (0, h * (.24 + k * .5), s * d / 2)) for k in (0, 1) for s in (-1, 1)], *[box(.014, h * .42, d, m, .002, 1, (s * w / 2, h * (.24 + k * .5), 0)) for k in (0, 1) for s in (-1, 1)], box(w, .012, d, m, 0, 1, (0, .01, 0)), *[box(.03, h, .03, m, .002, 1, (sx * w * .47, h / 2, sz * d * .45)) for sx in (-1, 1) for sz in (-1, 1)])
def fruitstand():
    rg = random.Random(4); o = []; T = .30 # 비스듬한 진열대에 나무 상자 열 개
    for r in range(2):
        for k in range(5):
            x = -.96 + k * .48; m = (APL, CIT, BAN, VEG, APL, CIT, VEG, BAN, APL, MAH)[r * 5 + k]; c = [crate(.45, .42)]; R = {APL: .040, CIT: .042, VEG: .046, MAH: .030}.get(m, .04)
            if m == BAN:
                for q in range(7): c.append(move(tube([(.10 * math.cos(a), .10 * math.sin(a) * .5, .02 * q) for a in np.linspace(.3, 2.6, 7)], .017, BAN, 7), (-.10 + .09 * (q % 3), .10 + .02 * (q % 2), -.14 + (q // 3) * .11), ry=rg.uniform(-.4, .4)))
            else:
                n = int(.40 / (R * 2.02)); nz = int(.38 / (R * 2.02))
                for i in range(n):
                    for j in range(nz): c.append(blob((-.2 + R + i * R * 2.02 + (R if j % 2 else 0) * .6, .10 + R + rg.uniform(-.006, .012) + .02 * math.sin(i * 2.1 + j), -.19 + R + j * R * 1.95), R * rg.uniform(.94, 1.05), m, 9, .92))
            o.append(move(join(*c), (x, .62 + (1 - r) * .20, -.14 + r * .44), rx=T))
        o.append(box(2.46, .03, .46, PLY, .004, 1, (0, .60 + (1 - r) * .20, -.14 + r * .44), rx=T))
    for x in (-1.18, 0, 1.18): o += [cyl((x, 0, .48), (x, .52, .48), .018, GAL, 8), cyl((x, 0, -.36), (x, .84, -.36), .018, GAL, 8), cyl((x, .30, -.36), (x, .30, .48), .012, GAL, 6)]
    o += [box(2.4, .16, .50, CRD, .01, 1, (.0, .09, -.05)), box(2.46, .30, .008, FRED if False else GRN, .002, 1, (0, .46, .54))]
    o += [move(lathe([(0, .0), (0, .05), (.03, .14), (.04, .145), (.045, .14)], CHR, 20), (.95, 1.42, -.28), rz=math.pi / 2)] + [tube([(.95 + math.cos(TAU * k / 3) * .14, 1.46, -.28 + math.sin(TAU * k / 3) * .14), (.95, 1.72, -.28)], .003, CHR, 4) for k in range(3)] + [move(lathe([(-.03, 0), (-.03, .09), (.03, .09), (.03, 0)], WHT, 20), (.95, 1.80, -.28), ry=math.pi / 2)] # 매달린 저울
    for x in (-1.22, 1.22): o += [cyl((x, 0, -.50), (x, 2.32, -.50), .02, GAL, 8), cyl((x, 0, .74), (x, 2.06, .74), .02, GAL, 8), tube([(x, 2.32, -.5), (x, 2.06, .74)], .016, GAL, 6)]
    g = [[(-1.34 + 2.68 * i / 14, 2.36 - .29 * j / 8 - .05 * math.sin(math.pi * ((i / 14) * 2 % 1)) * math.sin(math.pi * j / 8), -.60 + 1.46 * j / 8) for j in range(9)] for i in range(15)]; o += [shell(g, GRN if False else FCRM, .006), shell([[r[-1], (r[-1][0], r[-1][1] - .16, r[-1][2])] for r in g], FCRM, .005), tube([(-1.22, 2.0, -.28), (1.22, 2.0, -.28)], .012, GAL, 6), cyl((.95, 1.88, -.28), (.95, 2.0, -.28), .004, CHR, 5)]
    return join(*o)
def hotdog(): return frank((0, 0, 0))
def cup(): return join(move(lathe([(0, 0), (0, .028), (.10, .038), (.10, 0)], WHT, 16), (0, 0, 0), rz=math.pi / 2), move(lathe([(.018, .0335), (.072, .0375), (.072, .036), (.018, .032)], CRD, 16), (0, 0, 0), rz=math.pi / 2), move(lathe([(.098, .040), (.106, .040), (.112, .034), (.116, .033), (.116, 0)], BLK, 16), (0, 0, 0), rz=math.pi / 2))
def apple(): return join(blob((0, .038, 0), .04, APL, 14, .92), tube([(0, .070, 0), (.004, .092, .002)], .003, MAH, 5))

# ---------- 거리 공연 ----------
def guitar():
    """목이 +x, 앞판이 +z. 몸통 가운데가 원점"""
    def half(x): # 통기타의 옆선
        k = [(-.245, .0), (-.235, .085), (-.19, .150), (-.12, .186), (-.05, .180), (.03, .132), (.075, .118), (.13, .132), (.185, .134), (.225, .095), (.24, .045), (.243, .0)]; return max(curve([(a, b) for a, b in k], x), 0)
    X = np.concatenate([[-.2445, -.242, -.237], np.linspace(-.225, .225, 26), [.236, .2415, .2428]]); top = [(x, half(x)) for x in X]; ol = top + [(x, -y) for x, y in reversed(top)]; bm = bmesh.new(); ml = bm.faces.layers.int.new("mat"); n = len(ol); D = .052
    A = [bm.verts.new((x, y, D)) for x, y in ol]; B = [bm.verts.new((x, y, -D)) for x, y in ol]; f = bm.faces.new(A); f[ml] = SPR; f = bm.faces.new(B[::-1]); f[ml] = MAH
    for i in range(n): f = bm.faces.new((A[i], B[i], B[(i + 1) % n], A[(i + 1) % n])); f[ml] = MAH
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], offset=.004, segments=2, affect="EDGES", material=-1); o = [arrays(bm, None, 40)]
    o += [move(lathe([(0, 0), (0, .046), (.0012, .046)], DRK, 28), (.055, 0, D + .0005), ry=-math.pi / 2), move(lathe([(0, .047), (.0015, .047), (.0015, .056), (0, .056)], BRS, 28), (.055, 0, D), ry=-math.pi / 2), box(.030, .15, .010, MAH, .003, 1, (-.12, 0, D + .005)), box(.006, .075, .006, WHT, .001, 1, (-.115, 0, D + .012))]
    o += [box(.45, .052, .026, MAH, .010, 3, (.455, 0, D - .013)), box(.55, .053, .008, DRK, .002, 1, (.40, 0, D + .004)), box(.17, .070, .017, MAH, .006, 2, (.755, 0, D - .022), ry=.18)] + [box(.0022, .052, .002, CHR, 0, 1, (.67 - .49 * (1 - 2 ** (-k / 12)) * 1.18, 0, D + .009)) for k in range(1, 15)]
    for k in range(6): y = -.020 + k * .008; o.append(tube([(-.115, y * 1.25, D + .015), (.675, y * .85, D + .012), (.74, y * 1.2, D - .002)], .0009, BRS if k > 2 else CHR, 3))
    for k in range(3): o += [both_y(join(cyl((.71 + k * .045, .030, D - .024), (.71 + k * .045, .052, D - .024), .004, CHR, 6), box(.014, .020, .010, WHT, .004, 2, (.71 + k * .045, .058, D - .024))))]
    return join(*o)
def both_y(a): return join(a, move(a, s=(1, -1, 1)))
def amp(): return join(box(.46, .40, .26, BLK, .02, 3, (0, .22, 0)), box(.42, .26, .012, NET, .004, 1, (0, .17, .131)), box(.42, .06, .02, BRS, .004, 1, (0, .36, .125)), *[cyl((-.15 + k * .06, .36, .134), (-.15 + k * .06, .36, .15), .011, BLK, 10) for k in range(5)], tube([(-.10, .42, 0), (-.09, .45, 0), (.09, .45, 0), (.10, .42, 0)], .009, BLK, 6), *[box(.035, .02, .035, RUB, .004, 1, (sx * .19, .01, sz * .09)) for sx in (-1, 1) for sz in (-1, 1)], box(.012, .012, .006, LED, 0, 1, (.17, .36, .137)))
def mic(): return join(*[tube([(0, .10, 0), (math.cos(TAU * k / 3) * .28, .012, math.sin(TAU * k / 3) * .28)], .010, BLK, 6) for k in range(3)], cyl((0, .06, 0), (0, 1.30, 0), .011, BLK, 8), tube([(0, 1.28, 0), (0, 1.40, -.05), (0, 1.47, -.16)], .008, BLK, 6), cyl((0, 1.455, -.13), (0, 1.50, -.25), .014, BLK, 10, .019), blob((0, 1.513, -.285), .029, NET, 12))
def case_():
    """열어 둔 기타 가방: 안에 벨벳과 지폐, 동전"""
    rg = random.Random(3); o = []; P = [(-.52, .0), (-.50, .15), (-.38, .20), (-.22, .19), (-.10, .145), (.02, .16), (.10, .13), (.16, .07), (.52, .065), (.54, .0)]; f = lambda x: curve(P, x)
    X = np.linspace(-.515, .535, 34)
    for z0, y0, tilt, sg in ((0, 0, 0, 1), (-.23, .13, -1.95, -1)): # 아래 짝과 젖힌 뚜껑
        L = [[(x, .0, s * f(x)), (x, .13 if sg > 0 else .06, s * f(x))] for s in (1,) for x in X] + [[(x, .0, -f(x)), (x, .13 if sg > 0 else .06, -f(x))] for x in X[::-1]]; a = [shell(L + [L[0]], BLK, .010), shell([[(x, .008, f(x) * u) for u in np.linspace(-1, 1, 7)] for x in X], FRED, .008), shell([[(x, .0, f(x) * u) for u in np.linspace(-1, 1, 5)] for x in X], BLK, .006)]; a = join(*a); o.append(a if sg > 0 else move(move(a, (0, 0, .2)), (0, .13, -.20), rx=tilt + math.pi * .0) if False else a if sg > 0 else move(move(a, (0, 0, -.20)), (0, .12, -.20), rx=.95))
    for k in range(16): x = rg.uniform(-.36, .0); z = rg.uniform(-1, 1) * max(f(x) - .10, 0); o.append(box(.155, .002, .066, GRN, 0, 1, (x, .022 + k * .0015, z), ry=rg.uniform(0, 3), rz=rg.uniform(-.12, .12)))
    for k in range(26): x = rg.uniform(-.45, .10); z = rg.uniform(-1, 1) * max(f(x) - .04, 0); o.append(move(lathe([(0, 0), (0, .012), (.002, .012), (.002, 0)], BRS if k % 3 else CHR, 10), (x, .045 if k % 4 else .022, z), rz=math.pi / 2))
    return join(*o)
def bucket(m=PORC): # 뒤집어 놓은 통
    a = [move(lathe([(0, .150), (.006, .155), (.02, .150), (.30, .136), (.335, .134), (.345, .130), (.345, .122), (.340, .118), (.340, 0)], m, 32), (0, 0, 0), rz=math.pi / 2), move(lathe([(.03, .1525), (.045, .1545), (.05, .1500)], m, 32), (0, 0, 0), rz=math.pi / 2), tube([(.150, .05, 0), (.17, .02, .05), (.12, .01, .14), (0, .012, .19), (-.12, .01, .14), (-.17, .02, .05), (-.150, .05, 0)], .003, GAL, 5)]; return join(*a)
def buckets(): return join(move(bucket(), (0, 0, .42)), move(bucket(ORG), (.36, 0, .34), s=(.9, .86, .9)), move(bucket(), (-.36, 0, .34), s=(.92, .74, .92)), move(lathe([(0, .0), (0, .15), (.004, .16), (.05, .165), (.055, .16)], GAL, 24), (.62, .0, .10), rz=math.pi / 2), move(bucket(BLU), (0, 0, -.12), s=(1.0, 1.12, 1.0)))
def stick(): return join(cyl((0, 0, 0), (0, -.37, 0), .0075, SPR, 8, .0055), blob((0, -.375, 0), .008, SPR, 8))
def boombox():
    a = [box(.66, .33, .17, BLK, .02, 3, (0, .175, 0)), box(.62, .07, .02, INOX, .004, 1, (0, .295, .080)), box(.20, .13, .02, INOX, .006, 1, (0, .165, .082)), box(.16, .085, .012, DRK, .003, 1, (0, .17, .091)), tube([(-.30, .33, 0), (-.29, .42, 0), (.29, .42, 0), (.30, .33, 0)], .012, INOX, 8), cyl((.27, .34, -.05), (.42, .74, -.05), .003, CHR, 5)]
    for s in (-1, 1): a += [move(lathe([(0, .098), (.012, .102), (.014, .092), (.004, .084), (-.012, .05), (-.012, .034), (-.004, .026), (.0, 0)], [INOX, INOX, INOX, NET, NET, NET, BLK], 28), (s * .215, .145, .085), ry=-math.pi / 2)]
    a += [box(.018, .022, .02, CHR, .003, 1, (-.07 + k * .024, .245, .088)) for k in range(6)] + [move(lathe([(0, .017), (.02, .015), (.02, 0)], CHR, 14), (.17 + k * .05, .297, .09), ry=-math.pi / 2) for k in range(3)] + [box(.10, .02, .008, LED, 0, 1, (-.18, .30, .089))]; return join(*a)
def mat_(): return join(box(1.5, .008, 1.5, CRD, 0, 1, (-.755, .006, .0)), box(1.5, .008, 1.5, CRD, 0, 1, (.755, .007, .0)), *[box(.05, .003, 1.5, TAPE, 0, 1, (x, .0125, 0)) for x in (0,)], *[box(3.0, .003, .05, INOX, 0, 1, (0, .0122, z)) for z in (-.72, .72)])
def tiphat(): return join(move(lathe([(0, 0), (0, .10), (.012, .105), (.13, .092), (.135, .15), (.142, .165), (.146, .16), (.139, .092)], BLK, 28), (0, 0, 0), rz=math.pi / 2), *[box(.155, .002, .066, GRN, 0, 1, (.02 * k - .03, .115 + .006 * k, .01 * k), ry=k * 1.1, rz=.3) for k in range(4)])

# ---------- 공사장 ----------
def cone_(): return join(box(.36, .035, .36, BLK, .012, 2, (0, .018, 0)), move(lathe([(.03, .135), (.05, .128), (.30, .078), (.44, .055), (.50, .045), (.58, .034), (.70, .018), (.70, 0)], [ORG, ORG, TAPE, ORG, TAPE, ORG, ORG], 24), (0, 0, 0), rz=math.pi / 2))
def drum_(): return move(lathe([(0, 0), (0, .27), (.05, .29), (.12, .28), (.13, .255), (.33, .252), (.34, .262), (.54, .245), (.55, .255), (.75, .235), (.76, .245), (.93, .225), (.98, .20), (1.0, .10), (1.0, 0)], [RUB, RUB, RUB, RUB, ORG, ORG, TAPE, ORG, ORG, ORG, TAPE, ORG, ORG, ORG], 28), (0, 0, 0), rz=math.pi / 2)
def barrier():
    o = []
    for s in (-1, 1): o += [box(.05, 1.02, .05, GAL, .006, 1, (s * .56, .50, .20), rx=.36), box(.05, 1.02, .05, GAL, .006, 1, (s * .56, .50, -.20), rx=-.36), box(.05, .05, .42, GAL, .006, 1, (s * .56, .28, 0))]
    for y, z in ((.86, .10), (.55, .215)):
        for f in (1, -1): o += [slab([(0, 0)] * 0 or [(f * z - .012, y - .10), (f * z + .012, y - .10), (f * z + .012, y + .10), (f * z - .012, y + .10)], 0, 1.24, WHT, 0)] + [stripe(x, y, f * (z + .0135), f) for x in np.arange(-.60, .60, .2)]
    o += [move(lathe([(-.03, 0), (-.03, .07), (.03, .07), (.03, 0)], LED, 20), (.56, 1.12, 0), ry=math.pi / 2), box(.12, .10, .08, YEL, .01, 2, (.56, 1.02, 0))]; return join(*o)
def stripe(x, y, z, f): # 비스듬한 주황 줄
    P = np.array([(x, y - .1, z), (x + .1, y - .1, z), (min(x + .2, .62), y + .1, z), (x + .1, y + .1, z)]); T = np.array([[0, 1, 2], [0, 2, 3]]); T = T if f > 0 else T[:, ::-1]; return P, np.tile([0., 0, f], (4, 1)), np.full(4, ORG), T
def arrowboard():
    o = [box(1.9, .10, .10, YEL, .01, 1, (0, .52, 0)), box(.10, .10, 2.3, YEL, .01, 1, (0, .52, -.25)), box(.10, 1.5, .10, YEL, .01, 1, (0, 1.2, 0)), box(2.3, 1.15, .09, BLK, .02, 2, (0, 2.35, 0)), box(.8, .45, .6, YEL, .03, 2, (0, .80, -.55)), box(1.5, .03, .8, BLU, .005, 1, (0, 3.10, -.1), rx=.4)]
    for s in (-1, 1): o += [move(lathe([(-.09, .20), (-.10, .24), (-.10, .31), (-.07, .335), (.07, .335), (.10, .31), (.10, .24), (.09, .20), (.05, .19), (.05, 0)], [RUB] * 7 + [GAL] * 2, 28), (s * .98, .335, 0)), slab(rounded([(-.42, .60), (-.36, .74), (.36, .74), (.42, .60)], .06, 4), s * .98, .26, YEL, .01), cyl((s * .8, .02, .3), (s * .8, .50, .3), .025, GAL, 8)]
    return join(*o)
LAMPS = [(-.95 + k * .19, 2.35) for k in range(8)] + [(.86 - k * .13, 2.35 + s * k * .13) for k in range(1, 4) for s in (-1, 1)] + [(.86, 2.35)]
def arrowlamps(): return join(*[move(lathe([(0, .05), (.03, .055), (.03, .045), (.012, .035), (.02, 0)], [BLK, BLK, LED, LED], 14), (x, y, .046), ry=-math.pi / 2) for x, y in LAMPS])
def compressor():
    o = [loft([(-1.0, .86, .50, .34, .34, 7), (-.92, .86, .56, .42, .38, 7), (.55, .86, .56, .42, .38, 7), (.86, .80, .54, .34, .34, 6), (.95, .78, .48, .26, .28, 6)], YEL), box(.02, .28, .9, DRK, .004, 1, (.565, .90, -.35)), box(.02, .28, .9, DRK, .004, 1, (-.565, .90, -.35))] + [box(.03, .02, .86, BLK, .002, 1, (s * .575, .80 + k * .05, -.35)) for s in (-1, 1) for k in range(5)]
    for s in (-1, 1): o += [move(lathe([(-.09, .16), (-.10, .21), (-.10, .27), (-.07, .30), (.07, .30), (.10, .27), (.10, .21), (.09, .16), (.05, .15), (.05, 0)], [RUB] * 7 + [GAL] * 2, 26), (s * .66, .30, -.1)), slab(rounded([(-.48, .52), (-.40, .68), (.20, .68), (.28, .52)], .06, 4), s * .66, .24, BLK, .01)]
    o += [box(.08, .08, 1.0, BLK, .01, 1, (0, .46, 1.3)), cyl((0, .46, 1.78), (0, .46, 1.90), .04, CHR, 12), cyl((0, .05, 1.45), (0, .50, 1.45), .028, GAL, 8), cyl((.25, 1.26, .3), (.25, 1.46, .3), .035, CHR, 12), box(.3, .16, .02, BLK, .01, 1, (0, .86, .94))]; return join(*o)
def jackham(): # 손잡이가 위, 끝이 원점
    return join(cyl((0, 0, 0), (0, .10, 0), .004, GAL, 8, .016), cyl((0, .10, 0), (0, .36, 0), .016, GAL, 10), cyl((0, .34, 0), (0, .46, 0), .045, BLK, 14), cyl((0, .46, 0), (0, .92, 0), .058, YEL, 16), box(.13, .10, .12, BLK, .015, 2, (0, .95, 0)), tube([(-.24, 1.04, 0), (-.18, 1.02, 0), (-.08, .99, 0), (.08, .99, 0), (.18, 1.02, 0), (.24, 1.04, 0)], .017, BLK, 10), both(cyl((.13, 1.005, 0), (.25, 1.045, 0), .021, RUB, 10)), tube([(0, .93, -.06), (0, .85, -.16), (0, .55, -.30), (.05, .20, -.42), (.12, .03, -.60), (.3, .02, -.9)], .014, RUB, 8))
def shovel(): return join(cyl((0, 0, 0), (0, -1.02, 0), .016, SPR, 10), box(.13, .03, .03, SPR, .01, 2, (0, .02, 0)), shell([[(math.sin(u) * .13 * lerp(1, .72, max(0, v - .5) * 2), -1.0 - .29 * v, .03 - math.cos(u) * .035 + .02 * v) for v in np.linspace(0, 1, 7)] for u in np.linspace(-1.2, 1.2, 9)], GAL, .003), cyl((0, -.90, 0), (0, -1.06, .004), .021, GAL, 10))
def paddle(): return join(cyl((0, -.5, 0), (0, 1.32, 0), .015, SPR, 10), move(lathe([(-.006, 0), (-.006, .235), (.006, .235), (.006, 0)], INOX, 8), (0, 1.52, 0), ry=math.pi / 2, rz=math.pi / 8))
def pipes(): return join(*[move(lathe([(-1.5, .13), (-1.5, .16), (1.42, .16), (1.42, .19), (1.62, .19), (1.62, .15), (1.42, .13), (-1.5, .13)], CON, 24), (0, .16 + j * .28, -.33 + k * .33 + j * .165)) for j in range(2) for k in range(3 - j)], *[box(.08, .06, 1.1, PLY, .005, 1, (x, .03, 0)) for x in (-.9, .9)])
def heap(r=1.5, h=.75, seed=2):
    rg = random.Random(seed); g = []; ph = [rg.uniform(0, 6) for _ in range(6)]
    for i in range(15):
        row = []
        for j in range(33): u = i / 14; a = TAU * j / 32; R = r * u * (1 + .10 * math.sin(a * 3 + ph[0]) + .07 * math.sin(a * 7 + ph[1])); y = h * (1 - u) ** 1.15 * (1 + .12 * math.sin(a * 4 + ph[2] + u * 5)) + .03 * math.sin(a * 11 + u * 23) * (1 - u) * u * 2.4; row.append((R * math.cos(a), y - .02, R * math.sin(a)))
        g.append(row)
    return join(shell(g, SOIL, .01), *[move(box(rg.uniform(.06, .2), rg.uniform(.05, .10), rg.uniform(.06, .2), CON, .015, 1), (math.cos(a) * r * u, h * max(1 - u, 0) ** 1.15 * .9, math.sin(a) * r * u), rx=rg.uniform(0, 3), ry=rg.uniform(0, 3)) for a, u in ((rg.uniform(0, 6.3), rg.uniform(.35, 1.05)) for _ in range(26))])
# 굴착기: 몸통(궤도), 위(운전실), 팔 셋. 관절이 원점에 온다
def digbase():
    o = [box(.62, .22, .8, YEL, .03, 2, (0, .40, 0)), move(lathe([(-.05, 0), (-.05, .34), (.07, .34), (.07, 0)], BLK, 28), (0, .56, 0), rz=math.pi / 2)]
    for s in (-1, 1):
        P = rounded([(-.98, .02), (-1.08, .22), (-.98, .44), (.98, .44), (1.08, .22), (.98, .02)], .16, 6); o.append(slab(P, s * .62, .30, RUB, .012)); L = np.roll(P, -1, 0) - P; per = np.concatenate([[0], np.cumsum(np.hypot(*L.T))])
        for k in range(44): q = per[-1] * k / 44; i = min(np.searchsorted(per, q, "right") - 1, len(P) - 1); t = (q - per[i]) / max(per[i + 1] - per[i], 1e-6); p = P[i] + L[i] * t; a = math.atan2(L[i][1], L[i][0]); o.append(box(.315, .035, .055, RUB, .004, 1, (s * .62, p[1] + math.cos(a) * -.012 * (1 if L[i][0] > 0 else 1), p[0]), rx=-a))
        o += [move(lathe([(-.02, 0), (-.02, .12), (.02, .10), (.02, 0)], YEL, 18), (s * .775, .22, z)) for z in (-.84, .84)] + [move(lathe([(-.02, 0), (-.02, .07), (.02, .06), (.02, 0)], BLK, 14), (s * .775, .13, z)) for z in np.linspace(-.5, .5, 4)]
    o += [box(1.66, .34, .05, YEL, .02, 2, (0, .22, 1.42), rx=-.1), both(box(.08, .08, .55, YEL, .01, 1, (.35, .28, 1.12)))]; return join(*o)
def dighouse():
    o = [loft([(-1.12, .42, .62, .28, .28, 5), (-1.05, .42, .74, .34, .32, 6), (-.45, .42, .80, .36, .32, 7), (.0, .30, .80, .20, .20, 7), (.72, .24, .76, .10, .14, 7)], YEL), box(.7, .32, .02, DRK, .005, 1, (0, .50, -1.115))] + [box(.66, .02, .03, BLK, .003, 1, (0, .38 + k * .06, -1.125)) for k in range(5)]
    x = -.36 if False else .36 # 운전실은 왼쪽
    for sx in (-1, 1):
        for z in (-.40, .55): o.append(box(.055, 1.32, .055, BLK, .012, 2, (x + sx * .37, 1.10, z)))
        o.append(box(.01, .80, .86, GLS, 0, 1, (x + sx * .372, 1.28, .075))); o.append(box(.05, .46, .88, YEL, .01, 1, (x + sx * .37, .66, .075)))
    o += [box(.70, 1.18, .01, GLS, 0, 1, (x, 1.12, .555)), box(.70, .72, .01, GLS, 0, 1, (x, 1.36, -.405)), box(.86, .07, 1.10, YEL, .025, 3, (x, 1.78, .075)), box(.46, .12, .44, BLK, .04, 2, (x, .68, -.05)), box(.46, .52, .11, BLK, .04, 2, (x, .95, -.27), rx=-.12), both_x(x, box(.05, .28, .05, BLK, .01, 1, (.26, .84, .20))), box(.12, .06, .04, LMP, .01, 1, (x + .25, 1.80, .62)), box(.12, .06, .04, LMP, .01, 1, (x - .25, 1.80, .62)), move(lathe([(0, .05), (.09, .045), (.10, .02), (.10, 0)], LED, 14), (x, 1.815, -.25), rz=math.pi / 2), cyl((-.5, .75, -.75), (-.5, 1.12, -.75), .035, BLK, 12), box(.16, .34, .30, YEL, .02, 2, (-.18, .40, .78))]; return join(*o)
def both_x(x, a): return move(both(a), (x, 0, 0))
def arm(P, w, mat=YEL): return slab(rounded(P, .06, 4), 0, w, mat, .012)
def digboom(): return join(arm([(-.12, -.10), (-.12, .12), (.55, .82), (1.10, 1.02), (2.0, .74), (2.0, .56), (1.12, .74), (.72, .60), (.12, -.10)], .20), cyl((-.14, 0, 0), (.14, 0, 0), .06, BLK, 12), cyl((-.14, .65, 1.98), (.14, .65, 1.98), .055, BLK, 12), both(cyl((.15, -.18, .30), (.15, .38, .62), .042, BLK, 12)), both(cyl((.15, .30, .58), (.15, .74, .84), .024, CHR, 10)), cyl((0, 1.06, .85), (0, 1.02, 1.50), .042, BLK, 12), cyl((0, 1.02, 1.48), (0, .90, 1.96), .024, CHR, 10), tube([(.11, .10, .1), (.11, .78, .62), (.11, .98, 1.1), (.11, .75, 1.9)], .014, RUB, 6)) # 뿌리가 원점, z 앞으로
def digstick(): return join(arm([(-.32, .16), (-.36, .04), (.0, -.09), (1.12, -.05), (1.16, .04), (.05, .15)], .16), cyl((-.11, 0, 1.08), (.11, 0, 1.08), .045, BLK, 12), cyl((0, .17, -.10), (0, .16, .50), .038, BLK, 12), cyl((0, .16, .48), (0, .10, .92), .022, CHR, 10), both(box(.02, .05, .26, BLK, .005, 1, (.095, .06, .98), rx=.3))) # 끝(버킷 관절) z 1.08
def digbucket():
    P = [(.06, .10), (-.10, .08), (-.16, -.10), (-.12, -.32), (.04, -.46), (.26, -.50), (.42, -.42)]; o = [shell([[(x, y, z) for z, y in P] for x in np.linspace(-.27, .27, 5)], YEL, .018)]
    for s in (-1, 1): o.append(slab(P + [(.36, -.30), (.16, .02)], s * .27, .018, YEL, 0))
    return join(*o, *[box(.05, .035, .16, GAL, .006, 1, (-.22 + k * .11, -.40, .47), rx=.35) for k in range(5)], cyl((-.12, 0, 0), (.12, 0, 0), .05, BLK, 12))

# ---------- 정류장 ----------
def shelter():
    """유리 벽과 지붕, 긴 의자, 광고판. x가 길을 따라, +z가 차도 쪽"""
    o = [box(4.3, .07, 1.62, BLK, .03, 3, (0, 2.52, .02)), box(4.1, .02, 1.42, GLS, 0, 1, (0, 2.57, .02)), box(4.3, .13, .05, INOX, .015, 2, (0, 2.50, .81))]
    for x in (-2.05, -.70, .70, 2.05): o += [box(.07, 2.36, .07, BLK, .012, 2, (x, 1.32, -.72)), box(.16, .02, .16, BLK, .004, 1, (x, .16, -.72))]
    for k in range(3): x = -1.375 + k * 1.375; o += [box(1.28, 1.86, .012, GLS, 0, 1, (x, 1.36, -.72)), box(1.30, .04, .04, INOX, .008, 1, (x, .42, -.72))]
    o += [box(.10, 2.36, 1.24, BLK, .02, 2, (-2.05, 1.32, .02)), box(.02, 1.76, 1.06, LMP, .004, 1, (-2.112, 1.42, .02)), box(.02, 1.76, 1.06, LMP, .004, 1, (-1.988, 1.42, .02)), box(.05, 2.36, .05, BLK, .01, 1, (2.05, 1.32, .62)), box(.012, 1.86, 1.16, GLS, 0, 1, (2.05, 1.36, -.06))]
    o += [box(2.5, .05, .09, SPR, .012, 2, (.25, .60, -.50 + k * .105)) for k in range(4)] + [box(2.5, .09, .035, SPR, .01, 2, (.25, .78 + k * .12, -.60 - k * .015)) for k in range(2)] + [box(.05, .42, .40, BLK, .01, 1, (.25 + s * 1.1, .37, -.36)) for s in (-1, 0, 1)] + [box(3.6, .02, .10, LMP, .004, 1, (0, 2.475, .02))]
    return join(*o)
def stoppole(): return join(cyl((0, .1, 0), (0, 2.95, 0), .032, GAL, 12), box(.16, .02, .16, GAL, .004, 1, (0, .16, 0)), box(.46, .62, .03, BLU, .012, 2, (.0, 2.60, 0)), box(.30, .46, .035, BLK, .01, 2, (0, 1.52, 0)))
# ---------- 버스 ----------
BZ = dict(front=2.5, rear=-3.2, L=5.3, W=1.25); DOORS_ = ((3.62, 4.78), (-1.32, -.12)) # 앞바퀴, 뒷바퀴, 반길이, 반폭, 오른쪽(-x) 문 두 개
def bus():
    """길이 10.6m 저상 버스. +z가 앞, 오른쪽(-x)에 문. 어느 회사 차도 닮지 않게 새로 그렸다"""
    W = 1.25; o = []; zf = lambda x: 5.30 - .20 * (abs(x) / W) ** 2.6; zr = lambda x: -5.30 + .10 * (abs(x) / W) ** 4
    def low(s, a, b, mat, y0=.28, y1=1.10, off=0.0, th=.05): # 바퀴 자리를 둥글게 도려낸 아랫판
        P = [(a, y1), (a, y0)]
        for c in (-3.2, 2.5):
            if a < c < b: P += [(c + math.cos(t) * .60, max(.50 + math.sin(t) * .60, y0)) for t in np.linspace(math.pi + .37 if y0 < .3 else math.pi, -.37 if y0 < .3 else 0, 15) if .50 + math.sin(t) * .60 < y1]
        return slab(P + [(b, y0), (b, y1)], s * (W - .025 + off), th, mat, 0)
    for s in (-1, 1):
        cut = [(-5.22, 5.10)] if s > 0 else [(-5.22, -1.36), (-.08, 3.58), (4.82, 5.10)]
        for a, b in cut:
            o += [low(s, a, b, WHT), low(s, a, b, BLU, .28, .62, .004)] if b - a > 1 else [box(.05, .82, b - a, WHT, 0, 1, (s * (W - .025), .69, (a + b) / 2))]
            o += [box(.05, .36, b - a, WHT, 0, 1, (s * (W - .025), 2.46, (a + b) / 2)), box(.012, 1.20, b - a - .02, GLS, 0, 1, (s * (W - .012), 1.69, (a + b) / 2)), box(.03, .05, b - a, BLK, 0, 1, (s * (W - .018), 1.115, (a + b) / 2)), box(.03, .05, b - a, BLK, 0, 1, (s * (W - .018), 2.265, (a + b) / 2))]
            n = max(1, round((b - a) / 1.42)); o += [box(.045, 1.18, .085, BLK, 0, 1, (s * (W - .026), 1.69, a + (b - a) * k / n + (.043 if k == 0 else -.043 if k == n else 0))) for k in range(n + 1)]
            if b - a > 2: o += [box(.02, .035, b - a - .1, BLK, 0, 1, (s * (W - .03), 1.86, (a + b) / 2))]
        o += [slab([(-5.21, 1.09), (-5.21, .63), (-3.84, .63), (-3.84, 1.09)], s * (W + .003), .006, BLU, 0), slab([(-4.10, 1.09), (-4.62, .63), (-4.44, .63), (-3.92, 1.09)], s * (W + .003), .006, YEL, 0)]
        if s < 0:
            for a, b in DOORS_: o += [box(.07, .36, b - a + .08, WHT, 0, 1, (-(W - .035), 2.46, (a + b) / 2)), box(.06, 2.0, .05, BLK, .01, 1, (-(W - .03), 1.29, a - .02)), box(.06, 2.0, .05, BLK, .01, 1, (-(W - .03), 1.29, b + .02)), box(.34, .02, b - a, YEL, .004, 1, (-(W - .20), .352, (a + b) / 2))]
        for c in (-3.2, 2.5): # 바퀴 집
            o += [shell([[(s * x, .50 + math.sin(t) * .62, c + math.cos(t) * .62) for t in np.linspace(math.pi + .35, -.35, 13)] for x in (.66, 1.23)], BLK, .004), slab([(c + math.cos(t) * .62, .50 + math.sin(t) * .62) for t in np.linspace(math.pi + .35, -.35, 13)], s * .66, .02, BLK, 0)]
    roof = [(1.248, 2.63), (1.235, 2.76), (1.17, 2.88), (1.02, 2.955), (.70, 2.99), (.35, 3.0)]; prof = roof + [(0, 3.0)] + [(-x, y) for x, y in roof[::-1]]
    o.append(shell([[(x, y, z if abs(z) < 5 else math.copysign(1, z) * (abs(zf(x) if z > 0 else zr(x)) - (y - 2.63) * .16)) for x, y in prof] for z in (-5.3, -4.9, -2.5, 0, 2.5, 4.9, 5.3)], WHT, .012)); o.append(box(2.42, .02, 10.2, FCRM, 0, 1, (0, 2.70, -.05)))
    o += [box(1.5, .20, 2.3, WHT, .06, 3, (0, 3.08, -2.2)), box(1.3, .02, 1.9, DRK, .005, 1, (0, 3.185, -2.2)), box(1.2, .14, 1.2, WHT, .05, 3, (0, 3.05, 1.8))]
    X = np.linspace(-W, W, 15); front = lambda y0, y1, m, d=0.0, th=.03, k=0.0: shell([[(x, y, zf(x) + d - k * (y - 1.0)) for x in X] for y in np.linspace(y0, y1, 3)], m, th)
    o += [front(.30, 1.04, WHT), front(.30, .52, BLK, .035, .05), front(1.04, 2.44, GLS, -.005, .01, .05), front(2.44, 2.90, BLK, -.07, .02, .0), front(.52, .60, BLU, .012, .01), box(.05, 1.40, .05, BLK, .01, 1, (0, 1.74, 5.27), rx=.03)]
    for s in (-1, 1): # 등, 거울, 와이퍼
        z = zf(s * .92); o += [box(.40, .17, .06, BLK, .03, 3, (s * .90, .78, z + .005), ry=s * .18), *[move(lathe([(-.02, 0), (-.02, .06), (.012, .062), (.018, .05), (.014, 0)], [CHR, CHR, LMP, LMP], 20), (s * (.82 + k * .15), .78, zf(s * (.82 + k * .15)) + .028), ry=-math.pi / 2) for k in range(2)], box(.09, .06, .04, ORG, .01, 1, (s * 1.07, .78, zf(1.07) + .02), ry=s * .3), tube([(s * 1.20, 2.42, 5.10), (s * 1.42, 2.46, 5.34), (s * 1.44, 2.26, 5.38)], .018, BLK, 8), box(.20, .36, .09, BLK, .03, 3, (s * 1.45, 2.06, 5.38)), box(.17, .32, .01, CHR, .01, 1, (s * 1.45, 2.06, 5.33)), tube([(s * .25, 1.05, 5.31), (s * .72, 1.09, 5.29), (s * .98, 1.72, 5.18)], .009, BLK, 5)]
        o += [box(.05, .52, .13, BLK, .015, 2, (s * 1.20, 1.36, -5.215)), box(.03, .20, .11, RED, .01, 1, (s * 1.20, 1.24, -5.255)), box(.03, .12, .11, ORG, .01, 1, (s * 1.20, 1.46, -5.255)), box(.24, .09, .02, RED, .01, 1, (s * .92, .58, -5.31))]
    back = lambda y0, y1, m, d=0.0, th=.03: shell([[(x, y, zr(x) - d) for x in X] for y in (y0, (y0 + y1) / 2, y1)], m, th)
    o += [back(.36, 2.66, WHT), back(.36, .62, BLK, .03, .05), back(1.62, 2.36, BLK, .012, .01), box(1.7, .62, .02, BLK, .02, 2, (0, 1.02, -5.315))] + [box(1.62, .02, .03, DRK, .004, 1, (0, .78 + k * .06, -5.325)) for k in range(9)] + [box(.34, .16, .01, WHT, .004, 1, (0, .54, -5.355)), box(.34, .16, .01, WHT, .004, 1, (0, .42, 5.355))]
    o += [shell([[(x, y, zr(x) + (y - 2.63) * .16) for x, y in prof], [(x, 2.60, zr(x)) for x, _ in prof]], WHT, .02), shell([[(x, y - .01, zf(x) - (y - 2.63) * .16 - .08) for x, y in prof], [(x, 2.60, zf(x) - .08) for x, _ in prof]], BLK, .02)]
    # 실내: 바닥, 뒤쪽 높은 바닥, 의자, 기둥
    o += [box(2.40, .05, 7.4, CON, 0, 1, (0, .325, 1.42)), box(2.40, .05, 2.95, CON, 0, 1, (0, .735, -3.74)), box(2.40, .42, .04, BLK, 0, 1, (0, .53, -2.27)), box(2.40, .02, .06, YEL, 0, 1, (0, .765, -2.30)), box(2.3, .04, 9.9, BLK, 0, 1, (0, .24, 0))]
    def seat(x, z, y): return [box(.41, .07, .42, FBLU, .025, 2, (x, y + .44, z)), box(.41, .60, .06, FBLU, .025, 2, (x, y + .76, z - .22), rx=-.14), box(.05, .42, .30, GAL, .01, 1, (x, y + .21, z))]
    for z in (1.45, .66, -.13, -.92, -1.71):
        for x in (.97, .53): o += seat(x, z, .35)
        o += [tube([(.31, .84, z - .20), (.30, 1.36, z - .27), (.31, 2.66, z - .27)], .016, YEL, 8)]
    for z in (1.45, .66):
        for x in (-.97, -.53): o += seat(x, z, .35)
        o.append(tube([(-.31, .84, z - .20), (-.30, 1.36, z - .27), (-.31, 2.66, z - .27)], .016, YEL, 8))
    for z in (-2.85, -3.60, -4.35):
        for x in (-.97, -.53, .53, .97): o += seat(x, z, .76)
    for k in range(5): o += seat(-.92 + k * .46, -4.98, .76)
    for x in (-.36, .36): o += [tube([(x, 2.46, 3.3), (x, 2.46, -4.7)], .015, YEL, 8), *[tube([(x, 2.45, 2.9 - k * .52), (x, 2.24, 2.9 - k * .52)], .008, BLK, 5) for k in range(14)], box(.16, .02, 8.4, LMP, 0, 1, (x * 2.3, 2.685, -.6))]
    o += [tube([(-1.02, .36, z), (-1.02, 2.68, z)], .016, YEL, 8) for z in (3.52, -.02, -1.42)] + [box(.02, .95, .75, GLS, 0, 1, (-1.0, 1.25, 3.1))]
    # 운전석
    o += [box(.50, .10, .48, BLK, .03, 2, (.68, .86, 4.05)), box(.50, .74, .10, BLK, .03, 2, (.68, 1.26, 3.80), rx=-.12), box(.40, .46, .40, BLK, .02, 1, (.68, .58, 4.05)), box(1.15, .50, .42, BLK, .06, 3, (.62, 1.0, 4.88)), box(.44, .02, .22, DRK, .01, 1, (.68, 1.262, 4.80), rx=.35), move(lathe([(math.cos(t) * .015, .235 + math.sin(t) * .015) for t in np.linspace(0, TAU, 7)], BLK, 28), (.68, 1.20, 4.50), ry=-math.pi / 2, rx=-.95), cyl((.68, 1.20, 4.50), (.68, .98, 4.70), .03, BLK, 8), box(1.05, 1.15, .03, FCRM, .01, 1, (.68, .95, 3.62)), box(1.05, .95, .012, GLS, 0, 1, (.68, 2.0, 3.62)), box(.26, .95, .22, INOX, .02, 2, (-.22, .84, 4.52)), box(.20, .10, .20, BLK, .02, 2, (-.22, 1.36, 4.52))]
    return join(*o)
def busdoor():
    """문짝 하나: 원점이 문틀 쪽 아래, +z로 .57m"""
    return join(box(.045, 1.94, .055, BLK, .01, 1, (0, 1.0, .03)), box(.045, 1.94, .055, BLK, .01, 1, (0, 1.0, .545)), box(.045, .07, .52, BLK, .01, 1, (0, .07, .287)), box(.045, .07, .52, BLK, .01, 1, (0, 1.94, .287)), box(.01, 1.82, .47, GLS, 0, 1, (0, 1.0, .287)), tube([(-.03, .75, .09), (-.06, .80, .09), (-.06, 1.30, .09), (-.03, 1.35, .09)], .012, YEL, 6))
def buswheel():
    """바깥이 +x"""
    return join(lathe([(-.14, .30), (-.15, .40), (-.14, .47), (-.11, .50), (.11, .50), (.14, .47), (.15, .40), (.13, .30), (.12, .29)], RUB, 40), lathe([(.13, .305), (.12, .285), (.03, .27), (.02, .17), (.09, .15), (.10, .12), (.16, .10), (.165, 0)], [INOX] * 7, 32), *[cyl((.02, .215 * math.cos(TAU * k / 10), .215 * math.sin(TAU * k / 10)), (.05, .215 * math.cos(TAU * k / 10), .215 * math.sin(TAU * k / 10)), .016, CHR, 6) for k in range(10)], lathe([(-.14, .30), (-.14, 0)], BLK, 24))
ALL = dict(bus=bus, busdoor=busdoor, buswheel=buswheel, dogcart=dogcart, coffeecart=coffeecart, fruitstand=fruitstand, hotdog=hotdog, cup=cup, apple=apple, guitar=guitar, amp=amp, mic=mic, case=case_, buckets=buckets, stick=stick, boombox=boombox, mat=mat_, tiphat=tiphat, cone=cone_, drum=drum_, barrier=barrier, arrowboard=arrowboard, arrowlamps=arrowlamps, compressor=compressor, jackham=jackham, shovel=shovel, paddle=paddle, pipes=pipes, heap=heap, digbase=digbase, dighouse=dighouse, digboom=digboom, digstick=digstick, digbucket=digbucket, shelter=shelter, stoppole=stoppole)
if __name__ == "__main__":
    import bake; dst = sys.argv[-1]; os.makedirs(dst, exist_ok=True)
    for n in sys.argv[1:-1]:
        try: bake.out(ALL[n](), "k_" + n, dst)
        except Exception as e: import traceback; print("실패", n); traceback.print_exc(limit=-2)
