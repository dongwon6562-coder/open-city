"""사람 몸을 부피(SDF)로 빚어 이어진 표면으로 만든다. 옷은 몸 위의 따로 된 겉면이라 단, 소매, 깃이 진짜로 겹친다.
실행: python3 tools/body.py && godot --headless --path . -s tools/body_res.gd  (numpy, scipy, scikit-image, fast-simplification)"""
import json, os, sys
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes
import fast_simplification as fs

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = ROOT + '/tools/raw/body'
OPEN = .25  # 팔을 벌린 기본 자세 (겨드랑이가 붙지 않게)
HIPS, TORSO, HEAD = 0, 1, 2
def thigh(s): return 3 if s < 0 else 5
def arm(s): return 7 if s < 0 else 9
C, S = np.cos(OPEN), np.sin(OPEN)

def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)

def tube(p, prof, pw=2.0):
    """prof: [y, 반폭x, 반폭z, 중심x, 중심z] 를 부드럽게 이은 몸통"""
    a = np.array([list(e) + [0] * (5 - len(e)) for e in prof], float); a = a[np.argsort(a[:, 0])]; y = np.clip(p[1], a[0, 0], a[-1, 0]); rx, rz, cx, cz = (PchipInterpolator(a[:, 0], a[:, i])(y) for i in (1, 2, 3, 4))
    q = (np.abs((p[0] - cx) / rx) ** pw + np.abs((p[2] - cz) / rz) ** pw + 1e-9) ** (1 / pw); d = (q - 1) * np.minimum(rx, rz) * (1 + .35 * np.clip(q - 1, 0, 1))
    return smax(d, np.maximum(a[0, 0] - p[1], p[1] - a[-1, 0]), .012)
def ball(p, c, r): q = np.sqrt(sum(((p[i] - c[i]) / r[i]) ** 2 for i in range(3))); return (q - 1) * min(r)
def arm_space(p, s): x, y = p[0] - s * .186, p[1] - 1.41; return (x * C + s * y * S, -s * x * S + y * C, p[2] + .004) # 팔 뼈 좌표, 아래가 -y
def leg_space(p, s): return (p[0] - s * .085, p[1] - .89, p[2])

def folds(p, u, amp, f=46, tw=9, seed=0.):
    """천이 접힌 물결: 잡아당겨진 방향을 가로지르는 비대칭 주름"""
    w = np.sin(p[0] * tw + seed) * .9 + np.sin(p[2] * tw * 1.4 + seed * 2) * .8 + np.sin((p[0] - p[2]) * 21 + seed) * .35; v = np.sin(u * f + w * 2.3) + .5 * np.sin(u * f * 1.7 + w * 3.4 + seed); part = step(-.5, .9, np.sin(np.arctan2(p[0], p[2]) * 2 + u * f * .23 + seed * 1.7) + .4 * np.sin(u * 31 + seed)); return amp * .62 * part * (np.abs(v) ** .8 * np.sign(v)) # 한 바퀴 두르지 않고 군데군데

ARM = [[.022, .008, .01], [.012, .03, .034], [-.004, .043, .049], [-.03, .05, .056], [-.06, .052, .057], [-.13, .046, .051, 0, .004], [-.2, .041, .044, 0, .002], [-.27, .038, .041], [-.33, .041, .043, 0, -.002], [-.4, .034, .037], [-.5, .024, .031], [-.535, .023, .03]]
TRUNK = [[.84, .16, .115, 0, -.011], [.9, .157, .112, 0, -.01], [.96, .148, .105, 0, -.004], [1.02, .139, .1, 0, 0], [1.08, .134, .096, 0, .004], [1.18, .148, .104, 0, .008], [1.28, .163, .112, 0, .01], [1.36, .167, .106, 0, .003], [1.41, .148, .088, 0, -.005], [1.46, .104, .07, 0, -.012], [1.5, .066, .058, 0, -.01], [1.54, .056, .054, 0, -.004]]
def grow(prof, g): return [[e[0], e[1] + g, e[2] + g] + list(e[3:]) for e in prof]

def top(p, kind):
    g = {'hood': .017, 'tee': .011, 'coat': .02}[kind]; lo = {'hood': .9, 'tee': .885, 'coat': .87}[kind]
    d = tube(p, grow(TRUNK, g), 2.25); d = smax(d, p[1] - {'hood': 1.525, 'tee': 1.492, 'coat': 1.5}[kind], .008)
    for s in (-1, 1):
        q = arm_space(p, s); d = smin(d, ball(q, (s * -.03, -.046, 0), (.054 + g * .6, .056 + g * .6, .06 + g * .6)), .07) # 어깨
        a = tube(q, grow(ARM, g * .9)); end = -.17 if kind == 'tee' else -.492; a = smax(a, end - q[1], .008)
        if kind != 'tee':
            a = a - folds(q, q[1], .0042 * step(-.12, -.22, q[1]) * step(-.44, -.34, q[1]) + .0032 * step(-.38, -.45, q[1]), 88, 13, s) - .0016 * np.sin(q[1] * 60 + q[2] * 30)
            cuff = tube(q, [[-.5, .031 + g * .45, .037 + g * .45], [-.455, .033 + g * .5, .039 + g * .5]]); a = smin(a, cuff, .008)
        else: a = a - .004 * step(-.08, -.17, q[1]) * np.cos(np.arctan2(q[2], q[0]) * 3 + s)
        d = smin(d, a, .04)
    d = d - folds(p, p[1] + np.abs(p[0]) * .35, .0048 * step(1.17, 1.03, p[1]) + .0012, 62, 11, 2.) * step(.2, .1, np.abs(p[0]) - .02)
    d = d + .006 * step(.05, 0, np.abs(p[0])) * step(1.1, 1.2, p[1]) * step(1.38, 1.3, p[1]) * (p[2] < 0) # 등골
    if kind == 'hood':
        d = smin(d, tube(p, [[.892, .169, .124, 0, -.01], [.935, .167, .122, 0, -.007]], 2.3), .008)
        hood = ball(p, (0, 1.47, -.075), (.115, .06, .075)); hood = smax(hood, -ball(p, (0, 1.55, -.03), (.075, .09, .075)), .02); d = smin(d, hood, .018)
        d = smin(d, np.maximum(np.abs(tube(p, [[1.47, .085, .078, 0, -.004], [1.535, .078, .076, 0, -.002]])) - .009, np.maximum(1.46 - p[1], p[1] - 1.545 - p[2] * -.25)), .012)
        pocket = tube(p, [[.96, .098, .012, 0, .1125], [1.0, .1, .012, 0, .1105], [1.09, .066, .012, 0, .1075]], 5); d = smin(d, pocket, .004)
    if kind == 'tee': d = smin(d, np.hypot(np.hypot(p[0] * .92, p[2] + .006) - .069, p[1] - 1.49 - p[2] * -.22) - .008, .004)
    if kind == 'coat':
        front = np.maximum(np.abs(p[0]) - (.034 + .03 * step(1.3, 1.5, p[1]) + .012 * np.sin(p[1] * 13)), -(p[2] - .01)); d = smax(d, -front, .01) # 열린 앞섶
        for s in (-1, 1):
            t = (p[1] - 1.27) / .21; cx = s * (.052 + .024 * np.clip(t, 0, 1)); lap = np.maximum(np.maximum(np.abs(p[0] - cx) - .03 * np.sin(np.clip(t, .06, 1) * 2.4), np.abs(p[2] - np.interp(p[1], [1.27, 1.36, 1.44, 1.5], [.134, .126, .094, .068])) - .006), np.maximum(1.27 - p[1], p[1] - 1.49)); d = smin(d, lap, .006)
            pk = np.maximum(np.maximum(np.abs(p[0] - s * .098) - .035, np.abs(p[1] - .985) - .009), np.abs(p[2] - .112) - .014); d = smin(d, pk, .004)
        col = np.maximum(np.abs(tube(p, [[1.45, .092, .08, 0, -.008], [1.55, .078, .072, 0, -.012]])) - .008, np.maximum(1.45 - p[1], p[1] - 1.545)); col = smax(col, p[2] - .045, .01); d = smin(d, col, .01)
    return smax(d, lo - p[1] + .004 * np.sin(p[0] * 30), .006)

def pants(p):
    d = tube(p, [[.8, .155, .1, 0, -.004], [.86, .158, .112, 0, -.012], [.92, .153, .108, 0, -.01], [.98, .143, .1, 0, -.002]], 2.4)
    for s in (-1, 1):
        q = leg_space(p, s); L = tube(q, [[.04, .078, .09, 0, -.004], [-.06, .083, .097, 0, -.006], [-.16, .077, .09], [-.28, .066, .077, 0, .003], [-.4, .057, .066, 0, .004], [-.46, .056, .063], [-.56, .057, .067, 0, -.01], [-.68, .052, .059, 0, -.006], [-.78, .051, .058], [-.835, .053, .062, 0, .004]])
        L = L - folds(q, q[1] + q[2] * .4, .0045 * step(-.3, -.38, q[1]) * step(-.54, -.46, q[1]) + .0065 * step(-.66, -.78, q[1]) + .0035 * step(-.12, -.02, q[1]) + .0012, 70, 12, s * 2.)
        L = L - .0022 * step(.012, 0, np.abs(q[0] - s * .02)) * (q[2] > 0) - .0022 * step(.007, .002, np.abs(q[2])) * (q[0] * s > 0); d = smin(d, smax(L, -.838 - q[1], .006), .022)
    seat = np.abs(p[0]); d = d + .01 * step(.022, 0, seat) * step(.99, .9, p[1]) * (p[2] < 0)
    return smax(d, p[1] - .965, .006)

def shoes(p):
    d = np.full_like(p[0], 9.)
    for s in (-1, 1):
        q = leg_space(p, s); x = q[0] - s * .012 * step(0, .12, q[2]); y = q[1] + .89; z = q[2]
        wide = np.interp(z, [-.09, -.06, 0, .07, .13, .185], [.024, .037, .036, .046, .043, .015]); h = np.interp(z, [-.09, -.05, .0, .04, .1, .16, .19], [.07, .1, .115, .092, .058, .043, .02])
        up = smax(smax(np.abs(x) - wide, y - h, .024), np.maximum(-.088 - z, z - .183), .02); up = smax(up, .012 - y, .004)
        for k in range(4): up = smin(up, np.maximum(np.maximum(np.abs(x) - .025, np.abs(z - .045 - k * .02) - .0035), np.abs(y - np.interp(.045 + k * .02, [.04, .1], [.093, .06])) - .004), .003)
        sole = smax(smax(np.abs(x) - wide - .005, np.abs(y - .012) - .013, .005), np.maximum(-.094 - z, z - .191), .012); d = np.minimum(d, np.minimum(up, sole))
    return d

def hands(p, bare):
    d = np.full_like(p[0], 9.)
    for s in (-1, 1):
        q = arm_space(p, s); w = tube(q, [[-.53, .02, .029], [-.49, .0215, .03], [-.42, .0265, .034]] if not bare else ARM[1:])
        pal = tube(q, [[-.505, .02, .029, 0, .001], [-.55, .0175, .04, 0, .003], [-.59, .0155, .042, 0, .002], [-.612, .012, .038]], 2.6); w = smin(w, pal, .015)
        for k in range(4): # 살짝 굽은 손가락
            z = -.029 + k * .0205; L = [.056, .07, .075, .066][k]; b = -.602
            for a0, a1, r in ((0, .45, .0092), (.4, .75, .0085), (.7, 1, .0076)):
                pa = np.array([-s * .02 * a0 ** 2, b - L * a0, z]); pb = np.array([-s * .02 * a1 ** 2 - s * .004 * a1, b - L * a1, z * (1 - .08 * a1)]); v = pb - pa; t = np.clip(sum((q[i] - pa[i]) * v[i] for i in range(3)) / (v @ v), 0, 1); w = smin(w, np.sqrt(sum((q[i] - pa[i] - v[i] * t) ** 2 for i in range(3))) - r, .005)
        for pa, pb, r in (((0, -.53, .026), (-s * .01, -.575, .056), .012), ((-s * .01, -.575, .056), (-s * .015, -.612, .06), .0095)):
            pa, pb = np.array(pa), np.array(pb); v = pb - pa; t = np.clip(sum((q[i] - pa[i]) * v[i] for i in range(3)) / (v @ v), 0, 1); w = smin(w, np.sqrt(sum((q[i] - pa[i] - v[i] * t) ** 2 for i in range(3))) - r, .01)
        d = np.minimum(d, smax(w, q[1] - (-.13 if bare else -.45), .004))
    return d

def seg(p, a, b, ra, rb):
    """두 점을 잇는, 굵기가 변하는 막대"""
    a, b = np.array(a, float), np.array(b, float); v = b - a; t = np.clip(sum((p[i] - a[i]) * v[i] for i in range(3)) / (v @ v), 0, 1)
    return np.sqrt(sum((p[i] - a[i] - v[i] * t) ** 2 for i in range(3))) - (ra + (rb - ra) * t)

CHIN = 1.592 # 턱끝 높이. 얼굴 좌표는 턱끝이 y=0, 눈 .116, 정수리 .232
EYE = (.0318, .116, .0755, .0127)
def face_space(p): return p[0], p[1] - CHIN, p[2] - .002
def eyes(p): x, y, z = face_space(p); return np.sqrt((np.abs(x) - EYE[0]) ** 2 + (y - EYE[1]) ** 2 + (z - EYE[2]) ** 2) - EYE[3]
def head(p):
    x, y, z = q = face_space(p); a = np.abs(x); m = (a, y, z)
    d = ball(q, (0, .147, -.014), (.0745, .085, .0985)) # 머리통
    d = smin(d, tube(q, [[.0, .017, .018, 0, .061], [.012, .029, .032, 0, .052], [.035, .0465, .05, 0, .035], [.06, .0565, .061, 0, .025], [.09, .0635, .07, 0, .016], [.115, .0655, .074, 0, .012], [.15, .066, .076, 0, .006], [.185, .054, .06, 0, .0], [.215, .02, .022, 0, -.004]], 2.2), .026) # 얼굴과 턱
    d = smin(d, ball(m, (.046, .04, .004), (.012, .02, .022)), .03); d = smin(d, ball(m, (.006, .0125, .0755), (.013, .011, .0105)), .014) # 턱 모서리, 턱끝
    d = smin(d, ball(m, (.046, .092, .056), (.017, .011, .018)), .026); d = smin(d, ball(q, (0, .054, .0655), (.032, .024, .02)), .024); d = smin(d, ball(m, (.0385, .068, .05), (.02, .026, .021)), .026) # 광대, 입둘레, 볼살
    d = smin(d, ball(m, (.028, .1345, .0755), (.023, .007, .0095)), .02) # 눈썹뼈
    d = smax(d, -ball(m, (.0315, .1155, .1), (.0175, .0105, .0165)), .014) # 눈구멍
    # 눈꺼풀: 눈알을 감싼 얇은 껍질에 아몬드 모양으로 튼 틈
    ex = (a - EYE[0]) / .0152; up = .0062 * np.clip(1 - np.abs(ex + .12) ** 2.4, 0, 1) - .0004 + .0007 * ex; lo = -.0047 * np.clip(1 - np.abs(ex - .1) ** 2.2, 0, 1) + .0004 + .0007 * ex; ey = y - EYE[1]
    lid = np.sqrt((a - EYE[0]) ** 2 + (ey * .97) ** 2 + (z - EYE[2]) ** 2) - EYE[3] - .0015; d = smin(d, lid, .007); d = smax(d, -np.maximum(np.maximum(ey - up, lo - ey), .06 - z), .0012)
    d = smin(d, seg(q, (0, .127, .0825), (0, .088, .1035), .0062, .0082), .0125); d = smin(d, ball(q, (0, .0835, .1045), (.0088, .0078, .0088)), .006); d = smin(d, ball(m, (.0112, .0795, .0945), (.0056, .0056, .0085)), .008) # 코
    d = smax(d, -ball(m, (.0058, .0735, .099), (.0032, .0035, .0048)), .002)
    d = smax(d, -seg(q, (0, .071, .096), (0, .062, .0965), .0018, .0026), .004) # 인중
    w = np.clip(1 - (a / .0245) ** 2, 0, 1); d = smin(d, ball(q, (0, .0555, .0835), (.024, .0052, .0082)), .009); d = smin(d, ball(q, (0, .0458, .0825), (.02, .0062, .0084)), .009) # 입술
    d = d + .0032 * np.exp(-((y - .0512) / .0019) ** 2) * step(.0265, .021, a) * step(.07, .08, z) # 입술 사이 골
    d = smax(d, -ball(q, (0, .034, .094), (.016, .0035, .006)), .008) # 입술 아래
    ec = (a, (y - .106) * np.cos(.15) - (z + .012) * np.sin(.15), (z + .012) * np.cos(.15) + (y - .106) * np.sin(.15))
    ear = smax(ball(ec, (.074, .0, .0), (.0095, .0305, .0185)), -ball(ec, (.0835, .004, .003), (.006, .021, .0115)), .004); ear = smin(ear, ball(ec, (.0755, -.001, .0125), (.004, .006, .004)), .004); d = smin(d, ear, .005)
    neck = tube(p, [[1.42, .085, .068, 0, -.014], [1.48, .055, .055, 0, -.014], [1.53, .047, .05, 0, -.014], [1.6, .0455, .05, 0, -.018], [1.69, .04, .048, 0, -.02]])
    neck = smin(neck, seg((a, p[1], p[2]), (.018, 1.45, .026), (.048, 1.62, -.02), .006, .007), .02); d = smin(d, neck, .022); d = smin(d, ball(p, (0, 1.545, .031), (.007, .01, .007)), .018) # 목빗근, 목젖
    return smax(d, 1.44 - p[1], .006)

def shirt(p): return smax(tube(p, grow(TRUNK, .009), 2.25), np.maximum(np.maximum(.93 - p[1], p[1] - 1.497), np.maximum(np.abs(p[0]) - .1, -p[2])), .004)

def hairs(p, k):
    """머리 모양: 짧은 머리, 긴 머리, 밀착 머리, 곱슬, 옆가르마, 묶은 머리, 단발"""
    x, y, z = q = face_space(p); a = np.abs(x); th = np.arctan2(x, .03 - z)
    strand = lambda f, amp, s=0.: (np.sin(th * f + y * 30 + np.sin(y * 55 + s) * .9) + .5 * np.sin(th * f * 2.3 - y * 60 + s)) * amp
    cap = lambda g, n=0.: ball(q, (0, .147, -.016), (.0745 + g, .085 + g, .0985 + g)) - n
    front = lambda lift=0.: np.interp(z, [-.12, -.07, -.03, -.004, .012, .035, .06, .1], [.03, .036, .055, .112, .122, .166, .187, .19]) + lift # 머리선: 뒷목, 귀 위, 관자놀이, 이마
    if k == 'buzz': return smax(cap(.005), front() + .0008 * np.sin(x * 420) - y, .003)
    if k == 'hair': # 위로 넘긴 짧은 머리
        d = smax(cap(.008, strand(24, .0016) + .005 * step(.15, .22, y)), front() + .002 * np.sin(x * 190) - y, .007)
        return smin(d, ball(q, (.008, .222, .04), (.052, .022, .045)) - np.sin(x * 170 + z * 50) * .0018, .02)
    if k == 'part': # 가르마를 타고 옆으로 넘긴 머리
        d = smax(cap(.009, np.sin(x * 60 + z * 150 + y * 40) * .0014), front(-.002) - y, .008); d = smin(d, ball(q, (-.014, .213, .044), (.055, .028, .048)) - np.sin(z * 190 + x * 60) * .0018, .018)
        return smax(d, -seg(q, (.034, .243, .08), (.03, .25, -.03), .004, .003), .006)
    if k == 'curl': # 곱슬
        n = (np.sin(x * 190) * np.sin(y * 180 + 1) * np.sin(z * 185) + .6 * np.sin(x * 310 + 1) * np.sin(y * 300) * np.sin(z * 290 + 2)) * .0055
        return smax(ball(q, (0, .158, -.018), (.094, .1, .115)) - n, front(.002) - y, .014)
    if k == 'bun': # 뒤로 묶은 머리
        d = smax(cap(.0075, np.sin(np.arctan2(x, y - .13) * 70) * .0006), front(-.001) - y, .006); d = smin(d, ball(q, (0, .19, -.128), (.032, .031, .029)) - np.sin(np.arctan2(x, y - .19) * 9 + z * 160) * .0014, .008); return d
    if k == 'bob': # 턱까지 오는 단발
        d = smax(cap(.0105, strand(27, .0014)), front(-.003) - y, .008); b = tube(q, [[.0, .076, .05, 0, -.036], [.03, .086, .066, 0, -.03], [.09, .0885, .08, 0, -.022], [.16, .086, .095, 0, -.014], [.2, .07, .08, 0, -.014]], 2.3) - strand(30, .0016)
        b = smax(b, z - np.interp(y, [0, .06, .12, .17], [.03, .036, .042, .075]), .01); b = smax(b, .004 + .002 * np.sin(th * 30) - y, .006); b = smax(b, -smax(tube(q, [[-.05, .062, .2, 0, 0], [.12, .069, .2, 0, 0], [.17, .066, .2, 0, 0]], 3), .02 - z, .01), .006); d = smin(d, b, .01)
        return smin(d, ball(q, (.0, .2, .062), (.052, .021, .032)) - np.sin(x * 180) * .0014, .014)
    # hairl: 어깨 아래까지 내려오는 긴 머리
    d = smax(cap(.0105, strand(24, .0015)), front(-.002) - y, .008)
    b = tube(q, [[-.13, .07, .022, 0, -.084], [-.07, .084, .04, 0, -.068], [.0, .087, .054, 0, -.044], [.07, .0885, .062, 0, -.034], [.14, .0865, .088, 0, -.018], [.2, .072, .082, 0, -.014]], 2.3) - strand(28, .0022); b = smax(b, z - np.interp(y, [-.13, -.05, .03, .12, .17], [-.05, -.008, .03, .044, .074]), .012); b = smax(b, -smax(tube(q, [[-.05, .061, .2, 0, 0], [.12, .069, .2, 0, 0], [.17, .066, .2, 0, 0]], 3), .012 - z, .01), .006); d = smin(d, b, .012)
    return smin(d, ball(q, (0, .212, .05), (.05, .02, .036)) - np.sin(x * 170) * .0014, .016)

def mesh(f, lo, hi, h, tris):
    ax = [np.arange(lo[i] - 2 * h, hi[i] + 2 * h, h) for i in range(3)]; g = np.meshgrid(*ax, indexing='ij'); d = f(g).astype(np.float32); v, t, _, _ = marching_cubes(d, 0, spacing=(h, h, h)); v = v + [a[0] for a in ax]
    if len(t) > tris: v, t = fs.simplify(v.astype(np.float32), t.astype(np.int64), target_count=tris, agg=3)
    e = h * .8; grad = np.stack([map_coordinates(np.gradient(d, h, axis=i), ((v - [a[0] for a in ax]) / h).T, order=1) for i in range(3)], -1); n = grad / (np.linalg.norm(grad, axis=1, keepdims=True) + 1e-9)
    c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); flip = (c * n[t].mean(1)).sum(-1) > 0; t = t.copy(); t[flip] = t[flip][:, ::-1] # 고도는 시계 방향이 앞면
    return v, n, t

def finer(v, n, t, box, size):
    """입처럼 많이 움직이는 곳만 삼각형을 더 잘게 나눈다"""
    lo, hi = np.array(box[0]), np.array(box[1])
    for _ in range(2):
        e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.ravel(); mid = (v[u[:, 0]] + v[u[:, 1]]) / 2; cut = np.all((mid > lo) & (mid < hi), 1) & (np.linalg.norm(v[u[:, 0]] - v[u[:, 1]], axis=1) > size)
        idx = np.full(len(u), -1); idx[cut] = len(v) + np.arange(cut.sum()); nn = n[u[cut, 0]] + n[u[cut, 1]]; v = np.vstack([v, mid[cut]]); n = np.vstack([n, nn / np.linalg.norm(nn, axis=1, keepdims=True)]); m = idx[inv].reshape(3, -1).T; out = []
        for (a, b, c), (x, y, z) in zip(t, m):
            k = (x >= 0) + (y >= 0) + (z >= 0)
            if k == 0: out.append((a, b, c)); continue
            if k == 3: out += [(a, x, z), (x, b, y), (z, y, c), (x, y, z)]; continue
            while x < 0 or (k == 2 and y < 0): a, b, c, x, y, z = b, c, a, y, z, x
            out += [(a, x, c), (x, b, c)] if k == 1 else [(x, b, y), (a, x, y), (a, y, c)]
        t = np.array(out)
    return v, n, t

def weights(v, part):
    N = len(v); W = np.zeros((N, 13), np.float32); x, y, z = v.T
    if part in ('head', 'eyes'): k = step(1.5, 1.6, y); W[:, TORSO] = 1 - k; W[:, HEAD] = k; return W
    if part == 'shoes': W[np.arange(N), np.where(x < 0, 11, 12)] = 1; return W
    if part == 'pants':
        up = step(.905, .955, y); W[:, TORSO] = up * .5; left = 1 - W[:, TORSO]
        for s in (-1, 1):
            side = step(-.012, .012, x * s); q = y - .89; t = step(.05, -.09, q) * side; k = step(-.35, -.49, q); W[:, thigh(s)] = left * t * (1 - k); W[:, thigh(s) + 1] = left * t * k
        W[:, HIPS] = 1 - W.sum(1); return W
    low = step(1.03, .9, y) * .75 if part != 'hands' else np.zeros(N); W[:, HIPS] = low
    if part == 'shirt': W[:, TORSO] = 1 - low; return W
    for s in (-1, 1):
        q = arm_space(v.T, s); t = step(-.05, .03, x * s - .15) * step(.03, -.075, q[1]) * (np.abs(q[0]) < .13); own = step(-.008, .008, tube(v.T, grow(TRUNK, .015), 2.25) - tube(q, grow(ARM, .015))) * (x * s > 0); own = np.where((q[1] < -.33) & (x * s > 0) & (np.hypot(q[0], q[2]) < .12), 1, own); k0 = step(-.03, -.1, q[1]); t = t * (1 - k0) + own * k0; k = step(-.2, -.335, q[1]); W[:, arm(s)] = t * (1 - k) * (1 - low * 0); W[:, arm(s) + 1] = t * k
    a = W[:, 7:11].sum(1); W[:, HIPS] *= 1 - np.clip(a, 0, 1); W[:, TORSO] = np.clip(1 - W[:, HIPS] - a, 0, 1); return W

def shade(v, part, f):
    """틈의 그늘: 바깥으로 조금 나간 곳의 부피가 얼마나 비어 있나"""
    return f
REG = {'top': 0, 'pants': 1, 'skin': 2, 'shoes': 3, 'shirt': 4, 'hair': 5, 'head': 6, 'eye': 7}

def build(kind):
    top_f = lambda p: top(p, kind); parts = [('top', top_f, (-.5, .86, -.19), (.5, 1.6, .17), .0068, 7600, 'top'), ('pants', pants, (-.19, .04, -.14), (.19, .98, .13), .0068, 4600, 'pants'), ('shoes', shoes, (-.16, -.01, -.1), (.16, .13, .2), .005, 1800, 'shoes'), ('head', head, (-.1, 1.43, -.13), (.1, 1.85, .13), .0021, 6400, 'head'), ('eyes', eyes, (-.05, 1.69, .055), (.05, 1.73, .1), .002, 420, 'eye'), ('hands', lambda p: hands(p, kind == 'tee'), (-.5, .7, -.08), (.5, 1.36 if kind == 'tee' else 1.02, .08), .0042, 3400 if kind == 'tee' else 2600, 'skin')]
    if kind == 'coat': parts.append(('shirt', shirt, (-.12, .92, 0), (.12, 1.51, .14), .008, 700, 'shirt'))
    V, Nn, T, Cc, U, W = [], [], [], [], [], []; off = 0; whole = [f for _, f, *_ in parts]
    for name, f, lo, hi, h, tri, reg in parts:
        v, n, t = mesh(f, lo, hi, h, tri)
        if name == 'head': v, n, t = finer(v, n, t, ((-.027, CHIN + .046, .07), (.027, CHIN + .057, .12)), .0014)
        ao = np.ones(len(v))
        for r, k in ((.012, .28), (.03, .3), (.06, .22)): p = (v + n * r).T; ao -= k * np.clip(1 - np.min([g(p) for g in whole], 0) / r, 0, 1) # 겹친 곳의 그늘
        col = np.ones((len(v), 3)); x, y, z = v.T; w = weights(v, name)
        if name == 'shoes': col = np.where((y < .0255)[:, None], 3.2, 1.0) * col
        if name == 'top' and kind == 'hood': col = col * np.where(((y < .938) | (np.hypot(x, z) > 9))[:, None], .86, 1.)
        V.append(v); Nn.append(n); T.append(t + off); Cc.append(np.concatenate([col, np.clip(ao, .2, 1)[:, None]], 1)); U.append(np.stack([np.full(len(v), REG[reg]), np.zeros(len(v))], 1)); W.append(w); off += len(v)
    V, Nn, T, Cc, U, W = (np.concatenate(a) for a in (V, Nn, T, Cc, U, W)); write(kind, V, Nn, T, Cc, U, W)

def write(name, V, N, T, Cc, U, W=None):
    os.makedirs(OUT, exist_ok=True); info = {'v': len(V), 't': len(T), 'skin': W is not None}
    with open(f'{OUT}/{name}.bin', 'wb') as f:
        for a in (V, N, np.clip(Cc / np.array([4, 4, 4, 1]), 0, 1), U): f.write(a.astype('<f4').tobytes())
        if W is not None: i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); w /= w.sum(1, keepdims=True); f.write(i.astype('<i4').tobytes()); f.write(w.astype('<f4').tobytes())
        f.write(T.astype('<i4').tobytes())
    json.dump(info, open(f'{OUT}/{name}.json', 'w')); print(name, info)

def build_hair(name):
    f = lambda p: hairs(p, name); long = name in ('hairl', 'bob'); v, n, t = mesh(f, (-.13, 1.42 if long else 1.58, -.18), (.13, 1.88, .13), .0032, 3600 if long or name == 'curl' else 2400); ao = np.clip(1 - .5 * np.clip(1 - np.minimum(f((v + n * .01).T), head((v + n * .01).T)) / .01, 0, 1), .3, 1)
    y = v[:, 1] - 1.568; streak = .86 + .2 * np.sin(np.arctan2(v[:, 0], .03 - v[:, 2]) * 47 + y * 30) * (name != 'curl'); write(name, v - [0, 1.568, .002], n, t, np.concatenate([np.repeat((streak * ao)[:, None], 3, 1), np.ones((len(v), 1))], 1), np.zeros((len(v), 2)))

HAIRS = ['hair', 'hairl', 'part', 'buzz', 'curl', 'bun', 'bob']
if __name__ == '__main__':
    for k in sys.argv[1:] or ['hood', 'tee', 'coat'] + HAIRS: (build_hair if k in HAIRS else build)(k)
