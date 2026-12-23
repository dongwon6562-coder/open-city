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

ARM = [[.03, .042, .046], [0, .056, .06], [-.05, .053, .058], [-.13, .046, .051, 0, .004], [-.2, .041, .044, 0, .002], [-.27, .038, .041], [-.33, .041, .043, 0, -.002], [-.4, .034, .037], [-.5, .024, .031], [-.535, .023, .03]]
TRUNK = [[.84, .16, .115, 0, -.011], [.9, .157, .112, 0, -.01], [.96, .148, .105, 0, -.004], [1.02, .139, .1, 0, 0], [1.08, .134, .096, 0, .004], [1.18, .148, .104, 0, .008], [1.28, .163, .112, 0, .01], [1.36, .167, .106, 0, .003], [1.41, .148, .088, 0, -.005], [1.46, .104, .07, 0, -.012], [1.5, .066, .058, 0, -.01], [1.54, .056, .054, 0, -.004]]
def grow(prof, g): return [[e[0], e[1] + g, e[2] + g] + list(e[3:]) for e in prof]

def top(p, kind):
    g = {'hood': .017, 'tee': .011, 'coat': .02}[kind]; lo = {'hood': .9, 'tee': .885, 'coat': .87}[kind]
    d = tube(p, grow(TRUNK, g), 2.25); d = smax(d, p[1] - {'hood': 1.525, 'tee': 1.492, 'coat': 1.5}[kind], .008)
    for s in (-1, 1):
        q = arm_space(p, s); d = smin(d, ball(q, (s * -.02, -.026, 0), (.057 + g * .6, .058 + g * .6, .064 + g * .6)), .055) # 어깨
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

def head(p):
    x, y, z = p[0], p[1] - 1.568, p[2] - .002; q = (x, y, z); a = np.abs(x); m = (a, y, z)
    d = ball(q, (0, .17, -.014), (.0775, .099, .098)) # 머리통
    d = smin(d, tube(q, [[.0, .024, .026, 0, .05], [.014, .034, .036, 0, .045], [.045, .049, .055, 0, .031], [.085, .064, .074, 0, .018], [.13, .0695, .085, 0, .009], [.18, .072, .09, 0, .002]], 2.25), .02) # 얼굴과 턱
    d = smin(d, ball(m, (.012, .016, .076), (.014, .011, .011)), .02); d = smin(d, ball(m, (.044, .102, .062), (.017, .013, .018)), .03); d = smin(d, ball(m, (.027, .157, .0735), (.026, .012, .013)), .02) # 턱끝, 광대, 눈썹뼈
    d = smax(d, -ball(m, (.0315, .1375, .1075), (.0165, .0095, .0135)), .012) # 눈구멍
    d = smin(d, ball(q, (0, .128, .0955), (.0075, .027, .011)), .012); d = smin(d, ball(q, (0, .1075, .1075), (.0095, .0085, .011)), .009); d = smin(d, ball(m, (.0105, .104, .1), (.0065, .006, .008)), .006) # 코
    d = smax(d, -ball(m, (.0065, .0965, .109), (.0032, .003, .005)), .003)
    d = smin(d, ball(q, (0, .0765, .0915), (.0195, .0042, .0075)), .006); d = smin(d, ball(q, (0, .068, .0905), (.016, .005, .0078)), .006); d = smax(d, -ball(q, (0, .0723, .1), (.021, .001, .006)), .002) # 입술
    ear = smax(ball(m, (.079, .127, -.008), (.0085, .031, .019)), -ball(m, (.088, .13, -.004), (.006, .02, .011)), .005); d = smin(d, ear, .006)
    d = smin(d, tube(p, [[1.42, .085, .068, 0, -.014], [1.48, .061, .059, 0, -.012], [1.53, .054, .056, 0, -.01], [1.62, .053, .058, 0, -.012], [1.69, .045, .05, 0, -.02]]), .03); d = smin(d, ball(q, (0, -.025, .042), (.008, .01, .008)), .02)
    return smax(d, 1.44 - p[1], .006)

def shirt(p): return smax(tube(p, grow(TRUNK, .009), 2.25), np.maximum(np.maximum(.93 - p[1], p[1] - 1.497), np.maximum(np.abs(p[0]) - .1, -p[2])), .004)

def hair(p, long):
    x, y, z = p[0], p[1] - 1.568, p[2] - .002; a = np.abs(x); q = (x, y, z)
    n = np.sin(np.arctan2(x, .03 - z) * 26 + y * 38 + np.sin(y * 60) * .8) * .0024 + np.sin(np.arctan2(x, .03 - z) * 59 - y * 70) * .0011
    d = ball(q, (0, .168, -.017), (.0905, .114, .109)) - n
    line = np.interp(z, [-.12, -.06, -.01, .03, .06, .1], [.03, .045, .125, .165, .185, .187]) + .006 * np.sin(x * 160); d = smax(d, line - y, .012)
    sweep = ball(q, (.014, .235, .055), (.066, .03, .048)) - np.sin(x * 150 + z * 60) * .0028; d = smin(d, sweep, .02) # 앞머리
    if long:
        b = tube(q, [[-.17, .06, .018, 0, -.082], [-.1, .083, .03, 0, -.074], [0, .092, .045, 0, -.05], [.1, .0935, .07, 0, -.032], [.2, .088, .09, 0, -.02]], 2.3) - np.sin(x * 190 + np.sin(y * 24) * 2) * .0028; d = smin(d, smax(b, z - .035, .012), .012)
        for s in (-1, 1): d = smin(d, tube(q, [[-.09, .008, .018, s * .083, .012], [0, .012, .026, s * .087, .018], [.1, .013, .03, s * .083, .026], [.2, .02, .036, s * .062, .046]]) - np.sin(z * 220 + y * 20) * .0016, .012)
    return d

def mesh(f, lo, hi, h, tris):
    ax = [np.arange(lo[i] - 2 * h, hi[i] + 2 * h, h) for i in range(3)]; g = np.meshgrid(*ax, indexing='ij'); d = f(g).astype(np.float32); v, t, _, _ = marching_cubes(d, 0, spacing=(h, h, h)); v = v + [a[0] for a in ax]
    if len(t) > tris: v, t = fs.simplify(v.astype(np.float32), t.astype(np.int64), target_count=tris, agg=3)
    e = h * .8; grad = np.stack([map_coordinates(np.gradient(d, h, axis=i), ((v - [a[0] for a in ax]) / h).T, order=1) for i in range(3)], -1); n = grad / (np.linalg.norm(grad, axis=1, keepdims=True) + 1e-9)
    c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); flip = (c * n[t].mean(1)).sum(-1) > 0; t = t.copy(); t[flip] = t[flip][:, ::-1] # 고도는 시계 방향이 앞면
    return v, n, t

def weights(v, part):
    N = len(v); W = np.zeros((N, 11), np.float32); x, y, z = v.T
    if part in ('head',): k = step(1.5, 1.575, y); W[:, TORSO] = 1 - k; W[:, HEAD] = k; return W
    if part == 'shoes': W[np.arange(N), np.where(x < 0, 4, 6)] = 1; return W
    if part == 'pants':
        up = step(.905, .955, y); W[:, TORSO] = up * .5; left = 1 - W[:, TORSO]
        for s in (-1, 1):
            side = step(-.012, .012, x * s); q = y - .89; t = step(.05, -.09, q) * side; k = step(-.35, -.49, q); W[:, thigh(s)] = left * t * (1 - k); W[:, thigh(s) + 1] = left * t * k
        W[:, HIPS] = 1 - W.sum(1); return W
    low = step(1.03, .9, y) * .75 if part != 'hands' else np.zeros(N); W[:, HIPS] = low
    if part == 'shirt': W[:, TORSO] = 1 - low; return W
    for s in (-1, 1):
        q = arm_space(v.T, s); t = step(-.05, .03, x * s - .15) * step(.03, -.075, q[1]) * (np.abs(q[0]) < .13); t = np.where((x * s > .0) & (np.hypot(q[0], q[2]) < .1) & (q[1] < -.1), 1, t); k = step(-.2, -.335, q[1]); W[:, arm(s)] = t * (1 - k) * (1 - low * 0); W[:, arm(s) + 1] = t * k
    a = W[:, 7:].sum(1); W[:, HIPS] *= 1 - np.clip(a, 0, 1); W[:, TORSO] = np.clip(1 - W[:, HIPS] - a, 0, 1); return W

def shade(v, part, f):
    """틈의 그늘: 바깥으로 조금 나간 곳의 부피가 얼마나 비어 있나"""
    return f
REG = {'top': 0, 'pants': 1, 'skin': 2, 'shoes': 3, 'shirt': 4, 'hair': 5}

def build(kind):
    top_f = lambda p: top(p, kind); parts = [('top', top_f, (-.5, .86, -.19), (.5, 1.6, .17), .0068, 7600, 'top'), ('pants', pants, (-.19, .04, -.14), (.19, .98, .13), .0068, 4600, 'pants'), ('shoes', shoes, (-.16, -.01, -.1), (.16, .13, .2), .005, 1800, 'shoes'), ('head', head, (-.1, 1.43, -.12), (.1, 1.85, .13), .0034, 4200, 'skin'), ('hands', lambda p: hands(p, kind == 'tee'), (-.5, .7, -.08), (.5, 1.36 if kind == 'tee' else 1.02, .08), .0042, 3400 if kind == 'tee' else 2600, 'skin')]
    if kind == 'coat': parts.append(('shirt', shirt, (-.12, .92, 0), (.12, 1.51, .14), .008, 700, 'shirt'))
    V, Nn, T, Cc, U, W = [], [], [], [], [], []; off = 0; whole = [f for _, f, *_ in parts]
    for name, f, lo, hi, h, tri, reg in parts:
        v, n, t = mesh(f, lo, hi, h, tri); ao = np.ones(len(v))
        for r, k in ((.012, .28), (.03, .3), (.06, .22)): p = (v + n * r).T; ao -= k * np.clip(1 - np.min([g(p) for g in whole], 0) / r, 0, 1) # 겹친 곳의 그늘
        col = np.ones((len(v), 3)); x, y, z = v.T; w = weights(v, name)
        if name == 'head':
            yy, zz = y - 1.568, z - .002; lip = step(1.15, .85, np.sqrt((x / .025) ** 2 + ((yy - .0723) / .0095) ** 2)) * step(.08, .088, zz); col = col * (1 - lip[:, None] * np.array([.1, .27, .25])); red = np.exp(-((np.abs(x) - .045) ** 2 + (yy - .098) ** 2) / .0005) * (zz > .03) + np.exp(-(x ** 2 + (yy - .106) ** 2) / .0002) * (zz > .1); col = col * (1 - red[:, None] * np.array([0, .07, .06]))
            brow = step(1.1, .75, np.sqrt(((np.abs(x) - .033) / .019) ** 2 + ((yy - .1595 + (np.abs(x) - .033) * .12) / .0048) ** 2)) * (zz > .06); col = col * (1 - brow[:, None] * np.array([.62, .7, .74]))
            beard = step(.115, .06, yy) * step(-.0, .03, zz) * step(-.01, .015, yy); col = col * (1 - beard[:, None] * (1 - lip[:, None]) * np.array([.07, .06, .03]))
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

def build_hair(name, long):
    f = lambda p: hair(p, long); v, n, t = mesh(f, (-.12, 1.38 if long else 1.57, -.15), (.12, 1.88, .13), .0036, 3600 if long else 2600); ao = np.clip(1 - .5 * np.clip(1 - np.minimum(f((v + n * .01).T), head((v + n * .01).T)) / .01, 0, 1), .3, 1)
    y = v[:, 1] - 1.568; streak = .86 + .2 * np.sin(np.arctan2(v[:, 0], .03 - v[:, 2]) * 47 + y * 30); write(name, v - [0, 1.568, .002], n, t, np.concatenate([np.repeat((streak * ao)[:, None], 3, 1), np.ones((len(v), 1))], 1), np.zeros((len(v), 2)))

if __name__ == '__main__':
    for k in sys.argv[1:] or ['hood', 'tee', 'coat', 'hair', 'hairl']:
        if k.startswith('hair'): build_hair(k, k == 'hairl')
        else: build(k)
