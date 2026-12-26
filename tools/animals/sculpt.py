"""동물을 빚는다: 굵기가 다른 뼈와 근육 덩어리를 부드럽게 이어 붙인 거리장 → 껍질 → 삼각형 줄이기. 외부 모델을 쓰지 않는다.
실행: python3 tools/animals/sculpt.py [이름…] → $AN/이름.npz, 그다음 pack.gd. 앞은 +z, 위는 +y, 단위는 m
덩어리: (뼈, 색, 굵기 섞임, [(x, y, z, 반지름, 좌우 납작함)…], 양쪽) — 점을 잇는 원뿔들. 뼈: b 몸, n 목, h 머리, t 꼬리, e 귀, f0~f2 앞다리 위·아래·발, r0~r2 뒷다리"""
import sys, os
sys.path.insert(0, os.environ.get('BPY', '/tmp/bpyenv')); sys.path.append(os.environ.get('SK', '/tmp/skenv'))
import numpy as np
AN = os.environ.get('AN', '/tmp/an'); BONES = 'b n h t e f0 f1 f2 r0 r1 r2'.split()
COAT, HOOF, EYE, SKIN, HAIR, HORN = range(6)
def leg(front, k, P): # 다리: 점마다 (x, y, z, r), 앞의 둘은 위, 다음은 아래, 끝은 발
    a = 'f' if front else 'r'; q = [p if len(p) > 4 else p + (1,) for p in P]; return [(a + '0', COAT, k, q[:3], 1), (a + '1', COAT, k * .45, q[2:4], 1), (a + '2', COAT, k * .3, q[3:5], 1)]
COW = dict(res=.0125, tris=(5200, 1300, 320), parts=[
    ('b', COAT, .10, [(0, 1.03, .42, .335, .82), (0, .97, .02, .40, .90), (0, 1.01, -.36, .375, .88), (0, 1.12, -.64, .27, .98)], 0),
    ('b', COAT, .10, [(0, 1.31, .40, .11, .8), (0, 1.30, -.1, .11, 1), (0, 1.34, -.52, .10, 1), (0, 1.30, -.80, .075, 1)], 0), ('b', COAT, .06, [(.20, 1.28, -.47, .06, 1), (.17, 1.10, -.86, .055, 1)], 1), ('b', COAT, .09, [(0, .80, .60, .19, .7), (0, .74, .40, .16, .8)], 0),
    ('n', COAT, .10, [(0, 1.13, .56, .27, .55), (0, 1.27, .84, .205, .52), (0, 1.36, 1.02, .15, .62)], 0), ('n', COAT, .05, [(0, .86, .70, .08, .35), (0, 1.08, .96, .07, .4)], 0),
    ('h', COAT, .045, [(0, 1.40, 1.10, .13, .82), (0, 1.32, 1.22, .115, .82), (0, 1.17, 1.41, .088, .92)], 0), ('h', COAT, .04, [(0, 1.27, 1.10, .095, .72), (0, 1.12, 1.34, .06, .85)], 0), ('h', SKIN, .025, [(0, 1.125, 1.455, .072, 1.05), (0, 1.09, 1.44, .055, 1.05)], 0),
    ('h', COAT, .03, [(.085, 1.385, 1.17, .042, 1)], 1), ('h', COAT, .03, [(0, 1.50, 1.07, .06, 1.1)], 0),
    ('e', COAT, .02, [(.12, 1.42, 1.045, .035, 1), (.21, 1.415, 1.01, .058, 1), (.31, 1.38, .99, .02, 1)], 1), ('b', SKIN, .07, [(0, .68, -.40, .15, 1.0), (0, .68, -.55, .12, 1.0)], 0), ('b', SKIN, .012, [(.07, .57, -.40, .02, 1), (.07, .51, -.40, .014, 1)], 1), ('b', SKIN, .012, [(.06, .57, -.54, .02, 1), (.06, .51, -.54, .014, 1)], 1),
    ('t', COAT, .05, [(0, 1.30, -.84, .045, 1), (0, 1.16, -.95, .026, 1), (0, .74, -.965, .02, 1)], 0), ('t', HAIR, .03, [(0, .74, -.965, .025, 1), (0, .60, -.97, .05, 1), (0, .43, -.965, .012, 1)], 0)]
    + leg(1, .09, [(.17, 1.10, .46, .19, .6), (.20, .80, .40, .115, .85), (.185, .43, .46, .06), (.185, .13, .455, .047), (.185, .06, .49, .055)]) + leg(0, .10, [(.17, 1.08, -.58, .24, .75), (.215, .80, -.48, .15, .75), (.19, .50, -.72, .062), (.19, .13, -.69, .048), (.19, .06, -.655, .056)]),
    extra=[(HOOF, .185, .035, .50, .062, 'f2'), (HOOF, .19, .035, -.645, .062, 'r2')], eyes=(.102, 1.375, 1.185, .021), nose=(.045, 1.135, 1.515, .016), horn=[(.07, 1.51, 1.075, .024), (.15, 1.56, 1.09, .017), (.19, 1.63, 1.12, .006)], piv=dict(f=[(1.05, .46), (.43, .46), (.13, .455)], r=[(1.10, -.60), (.50, -.72), (.13, -.69)], n=(1.10, .55), h=(1.38, 1.03), t=(1.30, -.82)))
HORSE = dict(res=.0125, tris=(5600, 1400, 340), parts=[
    ('b', COAT, .10, [(0, 1.16, .40, .30, .76), (0, 1.12, .04, .335, .84), (0, 1.17, -.30, .30, .86), (0, 1.27, -.60, .275, .92)], 0), ('b', COAT, .10, [(0, 1.47, .34, .10, .7), (0, 1.38, .02, .10, .9), (0, 1.44, -.42, .115, 1), (0, 1.38, -.82, .075, 1)], 0), ('b', COAT, .08, [(.09, 1.02, .60, .125, .9)], 1),
    ('n', COAT, .09, [(0, 1.26, .56, .27, .52), (0, 1.52, .80, .195, .48), (0, 1.76, .98, .135, .5), (0, 1.90, 1.08, .098, .62)], 0),
    ('h', COAT, .04, [(0, 1.92, 1.15, .105, .74), (0, 1.80, 1.29, .088, .74), (0, 1.63, 1.45, .064, .82), (0, 1.575, 1.50, .056, .95)], 0), ('h', COAT, .04, [(0, 1.80, 1.17, .115, .58), (0, 1.62, 1.38, .055, .7)], 0), ('h', SKIN, .025, [(0, 1.555, 1.515, .05, 1.0)], 0), ('h', COAT, .025, [(.062, 1.875, 1.225, .034, 1)], 1),
    ('e', COAT, .015, [(.05, 1.995, 1.11, .032, .8), (.062, 2.06, 1.125, .03, .7), (.068, 2.14, 1.14, .006, 1)], 1),
    ('t', HAIR, .03, [(0, 1.42, -.84, .04, 1), (0, 1.33, -.95, .055, 1), (0, 1.10, -1.02, .07, .95), (0, .80, -1.02, .08, .9), (0, .52, -.98, .03, .9)], 0), ('n', HAIR, .02, [(.01, 1.52, .46, .022, .8), (.025, 1.70, .65, .042, .6), (.03, 1.88, .85, .042, .6), (.015, 2.0, 1.04, .03, .8)], 0), ('n', HAIR, .02, [(.075, 1.56, .52, .04, .45), (.082, 1.68, .74, .06, .4), (.066, 1.84, .92, .055, .4), (.04, 1.96, 1.04, .03, .5)], 0), ('n', HAIR, .02, [(.115, 1.47, .60, .032, .4), (.105, 1.60, .80, .042, .4), (.082, 1.76, .96, .036, .4)], 0), ('h', HAIR, .015, [(0, 2.01, 1.11, .03, 1), (.015, 1.90, 1.255, .022, 1)], 0)]
    + leg(1, .09, [(.15, 1.22, .46, .19, .6), (.165, .92, .40, .105, .85), (.155, .53, .44, .054), (.155, .17, .43, .041), (.155, .075, .475, .046)]) + leg(0, .10, [(.15, 1.22, -.58, .25, .72), (.185, .95, -.46, .15, .75), (.165, .58, -.76, .060), (.165, .18, -.73, .042), (.165, .075, -.685, .047)]),
    extra=[(HOOF, .155, .04, .495, .058, 'f2'), (HOOF, .165, .04, -.665, .058, 'r2')], eyes=(.077, 1.87, 1.235, .021), nose=(.036, 1.60, 1.545, .013), piv=dict(f=[(1.20, .46), (.53, .44), (.17, .43)], r=[(1.24, -.58), (.58, -.76), (.18, -.73)], n=(1.25, .52), h=(1.90, 1.08), t=(1.38, -.86)))
DEER = dict(res=.0078, tris=(4200, 1100, 300), parts=[
    ('b', COAT, .06, [(0, .72, .26, .185, .74), (0, .705, .02, .19, .80), (0, .74, -.20, .165, .82), (0, .80, -.37, .16, .88)], 0), ('b', COAT, .06, [(0, .89, .22, .065, .7), (0, .87, 0, .065, .9), (0, .90, -.30, .07, 1), (0, .86, -.50, .045, 1)], 0),
    ('n', COAT, .05, [(0, .81, .36, .14, .58), (0, .97, .48, .095, .62), (0, 1.13, .56, .068, .72), (0, 1.22, .60, .058, .8)], 0), ('h', COAT, .025, [(0, 1.245, .645, .062, .82), (0, 1.205, .73, .046, .82), (0, 1.155, .835, .03, .95)], 0), ('h', COAT, .025, [(0, 1.19, .665, .055, .66), (0, 1.14, .80, .026, .8)], 0), ('h', SKIN, .01, [(0, 1.158, .858, .019, 1)], 0), ('h', COAT, .015, [(.043, 1.243, .695, .02, 1)], 1),
    ('e', COAT, .01, [(.045, 1.28, .615, .02, 1), (.10, 1.33, .59, .033, 1), (.155, 1.385, .575, .007, 1)], 1), ('t', COAT, .02, [(0, .86, -.52, .03, 1), (0, .79, -.575, .036, 1), (0, .68, -.585, .012, 1)], 0)]
    + leg(1, .05, [(.085, .76, .27, .11, .6), (.095, .57, .24, .055, .85), (.09, .335, .275, .026), (.09, .11, .27, .0185), (.09, .045, .295, .021)]) + leg(0, .055, [(.085, .78, -.35, .145, .7), (.105, .62, -.27, .082, .75), (.095, .405, -.455, .029), (.095, .115, -.425, .020), (.095, .045, -.40, .022)]),
    extra=[(HOOF, .09, .02, .305, .024, 'f2'), (HOOF, .095, .02, -.39, .024, 'r2')], eyes=(.053, 1.243, .706, .0135), nose=(.011, 1.166, .874, .005), piv=dict(f=[(.74, .27), (.335, .275), (.11, .27)], r=[(.80, -.36), (.405, -.455), (.115, -.425)], n=(.80, .34), h=(1.22, .60), t=(.86, -.51)))
import copy
STAG = copy.deepcopy(DEER); STAG['antler'] = [[(.03, 1.295, .635, .014), (.085, 1.38, .595, .013), (.165, 1.48, .575, .012), (.20, 1.58, .64, .010), (.175, 1.66, .75, .005)], [(.05, 1.33, .62, .011), (.06, 1.40, .70, .004)], [(.15, 1.465, .575, .011), (.155, 1.62, .555, .004)], [(.195, 1.55, .61, .010), (.215, 1.70, .60, .004)], [(.20, 1.61, .68, .009), (.215, 1.74, .69, .004)]]
STAG['parts'] = [('n', COAT, .05, [(0, .80, .36, .165, .62), (0, .97, .48, .125, .66), (0, 1.13, .56, .09, .74), (0, 1.22, .60, .062, .8)], 0) if p[0] == 'n' else p for p in STAG['parts']]
DOG = dict(res=.0055, tris=(4200, 1100, 300), parts=[
    ('b', COAT, .04, [(0, .425, .185, .132, .74), (0, .425, .02, .122, .84), (0, .455, -.17, .097, .88), (0, .475, -.29, .098, .95)], 0), ('b', COAT, .04, [(0, .545, .17, .045, .8), (0, .53, -.05, .045, 1), (0, .535, -.27, .048, 1), (0, .515, -.38, .032, 1)], 0),
    ('n', COAT, .04, [(0, .49, .25, .105, .76), (0, .60, .325, .078, .8), (0, .675, .37, .064, .9)], 0), ('h', COAT, .02, [(0, .705, .415, .068, .98), (0, .69, .465, .053, .95)], 0), ('h', COAT, .018, [(0, .672, .50, .038, .92), (0, .665, .575, .030, .95)], 0), ('h', COAT, .015, [(0, .642, .44, .036, .85), (0, .636, .55, .021, .95)], 0), ('h', HOOF, .006, [(0, .682, .604, .0135, 1.15)], 0), ('h', COAT, .012, [(.026, .722, .465, .016, 1)], 1),
    ('e', COAT, .01, [(.05, .755, .40, .018, 1), (.076, .72, .408, .028, .55), (.084, .665, .418, .014, .6)], 1), ('t', COAT, .02, [(0, .52, -.40, .024, 1), (0, .505, -.50, .023, 1), (0, .53, -.61, .020, 1), (0, .585, -.69, .008, 1)], 0)]
    + leg(1, .035, [(.062, .45, .20, .078, .62), (.072, .315, .17, .042, .85), (.07, .14, .195, .0215), (.07, .06, .20, .0205), (.07, .028, .222, .027)]) + leg(0, .04, [(.062, .455, -.27, .10, .68), (.076, .33, -.215, .057, .78), (.07, .165, -.365, .021), (.07, .065, -.345, .0205), (.07, .028, -.318, .027)]),
    extra=[], paws=[(.07, .02, .245, 'f2'), (.07, .02, -.295, 'r2')], eyes=(.036, .717, .478, .0115), nose=None, piv=dict(f=[(.45, .20), (.14, .195), (.06, .20)], r=[(.46, -.28), (.165, -.365), (.065, -.345)], n=(.48, .24), h=(.67, .37), t=(.52, -.39)))
ALL = dict(cow=COW, horse=HORSE, deer=DEER, stag=STAG, dog=DOG)
def cone(P, a, b): # 굵기가 변하는 막대까지의 거리. 좌우 납작함은 x를 늘려서 셈한다
    s = (a[4] + b[4]) / 2 if len(a) > 4 else 1.0; A = np.array(a[:3]); B = np.array(b[:3]); Q = P.copy(); d = B - A; L2 = (d * d).sum() + 1e-9; t = (((Q - A) * d).sum(-1) / L2).clip(0, 1)
    sx = (a[4] + (b[4] - a[4]) * t) if len(a) > 4 else 1.0; e = Q - (A + t[..., None] * d); r = a[3] + (b[3] - a[3]) * t; l = np.sqrt((e[..., 0] / sx) ** 2 + e[..., 1] ** 2 + e[..., 2] ** 2); return (l - r) * np.minimum(sx, 1)
def smin(a, b, k): h = np.clip(k - np.abs(a - b), 0, None) / k; return np.minimum(a, b) - h * h * k * .25
def parts(S):
    for bone, col, k, pts, two in S['parts']:
        for s in ([1, -1] if two else [1]): yield bone, col, k, [((p[0] * s,) + p[1:]) for p in pts], s
def field(S, P):
    f = np.full(P.shape[:-1], 9.0)
    for bone, col, k, pts, s in parts(S):
        g = cone(P, pts[0], pts[-1]) if len(pts) == 2 else cone(P, pts[0], pts[0]) if len(pts) == 1 else None
        if g is None:
            g = cone(P, pts[0], pts[1])
            for a, b in zip(pts[1:], pts[2:]): g = smin(g, cone(P, a, b), .02)
        f = smin(f, g, k)
    for x, y, z, b in S.get('paws', []): # 발가락 넷
        for s in (1, -1):
            for q in range(4): f = smin(f, cone(P, (s * x + (q - 1.5) * .0125, y, z - .012, .0125), (s * x + (q - 1.5) * .0145, y - .006, z + (.012 if q in (1, 2) else .004), .0115)), .006)
    if S.get('nose'):
        x, y, z, r = S['nose']
        for s in (1, -1): f = np.maximum(f, -(np.linalg.norm(P - np.array([s * x, y, z]), axis=-1) - r)) # 콧구멍
    x, y, z, r = S['eyes']
    for s in (1, -1): f = np.maximum(f, -(np.linalg.norm(P - np.array([s * x, y, z]), axis=-1) - r * 1.05)) # 눈구멍
    return f
def weights(S, V):
    D = {b: np.full((len(V), 2), 9.0) for b in BONES}; C = np.full((len(V), 6), 9.0)
    for bone, col, k, pts, s in parts(S):
        g = np.min([cone(V, a, b) for a, b in zip(pts, pts[1:] if len(pts) > 1 else pts)], 0); i = 0 if s > 0 else 1; D[bone][:, i] = np.minimum(D[bone][:, i], g); C[:, col] = np.minimum(C[:, col], g)
    return D, C
def smooth(e0, e1, x): t = ((x - e0) / (e1 - e0)).clip(0, 1); return t * t * (3 - 2 * t)
def build(name):
    import bpy; from skimage.measure import marching_cubes
    S = ALL[name]; pts = np.array([p[:3] for _, _, _, q, _ in parts(S) for p in q]); rr = max(p[3] for _, _, _, q, _ in parts(S) for p in q); lo = pts.min(0) - .12 - (0 if rr < .3 else .3); hi = pts.max(0) + .12 + (0 if rr < .3 else .3); lo[1] = max(lo[1], -.02); h = S['res']
    ax = [np.arange(lo[i], hi[i], h) for i in range(3)]; F = np.empty([len(a) for a in ax], 'f4')
    for i in range(0, len(ax[0]), 16): F[i:i + 16] = field(S, np.stack(np.meshgrid(ax[0][i:i + 16], ax[1], ax[2], indexing='ij'), -1))
    F = np.maximum(F, -(ax[1][None, :, None] - .004)); V, T, _, _ = marching_cubes(F, 0, spacing=(h,) * 3); V += lo; T = T[:, ::-1]
    bpy.ops.wm.read_factory_settings(use_empty=True); out = {}
    for L, want in enumerate(S['tris']):
        me = bpy.data.meshes.new('m'); me.from_pydata(V.tolist(), [], T.tolist()); o = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, want / len(T)); m.use_symmetry = L < 2; m.symmetry_axis = 'X'
        dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg).to_mesh(); e.calc_loop_triangles(); v = np.array([x.co for x in e.vertices]); t = np.array([x.vertices for x in e.loop_triangles]); extra = []
        eps = h * .8; n = np.stack([field(S, v + np.eye(3)[i] * eps) - field(S, v - np.eye(3)[i] * eps) for i in range(3)], 1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        D, C = weights(S, v); col = C.argmin(1); p = S['piv']; W = np.zeros((len(v), 8), 'f4') # 다리 셋, 다리 번호, 목, 머리, 꼬리, 귀
        def limb(v, D):
            W = np.zeros((len(v), 8), 'f4'); legs = [('f', 0), ('f', 1), ('r', 0), ('r', 1)]; dl = np.stack([np.min([D[a + str(q)][:, i] for q in range(3)], 0) for a, i in legs], 1); j = dl.argmin(1); near = dl.min(1)
            for q, (a, i) in enumerate(legs):
                s = j == q; P = p[a]; y = v[s, 1]; u = (P[0][0] - P[1][0]); W[s, 0] = smooth(P[0][0] + u * .10, P[0][0] - u * .55, y) * np.where(near[s] < (.05 if name in ('cow', 'horse') else .03), 1, .0 + smooth(.12, .02, near[s])); W[s, 1] = smooth(P[1][0] + u * .10, P[1][0] - u * .10, y); W[s, 2] = smooth(P[2][0] + u * .05, P[2][0] - u * .05, y); W[s, 3] = q + 1
            z = v[:, 2]; y = v[:, 1]; hn = D['h'].min(1); nn = np.minimum(D['n'].min(1), hn); a, b = np.array(p['n']), np.array(p['h']); d = b - a; t = ((y - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d); W[:, 4] = smooth(-.12, .55, t) * (z > a[1] - .12); W[:, 5] = smooth(.86, 1.06, t) * (z > a[1]); W[:, 0:4] *= (W[:, 4:5] < .25); tz = p['t'][1]; ty = p['t'][0]; W[:, 6] = np.where((D['t'].min(1) < .02) & (z < tz + .02), smooth(0, .25 if name in ('cow', 'horse') else .12, np.hypot(z - tz, y - ty)), 0); W[:, 7] = np.where(D['e'].min(1) < .012, np.where(v[:, 0] > 0, 1, -1), 0); return W
        W = limb(v, D); VV = [v]; NN = [n]; CC = [col.astype('f4')]; WW = [W]; TT = [t]; base = len(v)
        def add(P, seg, colr, w, flat=False): # 돌려 만든 관을 덧붙인다
            nonlocal base
            P = np.array(P); R = []; Nn = []
            for i, q in enumerate(P):
                d = P[min(i + 1, len(P) - 1)][:3] - P[max(i - 1, 0)][:3]; d = np.array([0, 1.0, 0]) if flat else d / (np.linalg.norm(d) + 1e-9); u = np.cross(d, [0, 0, 1.0]); u = u / np.linalg.norm(u) if np.linalg.norm(u) > .1 else np.array([1.0, 0, 0]); w2 = np.cross(d, u); a = np.arange(seg) * 2 * np.pi / seg; k = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w2; R.append(q[:3] + k * q[3]); Nn.append(k)
            m = len(P); R = np.concatenate(R); Nn = np.concatenate(Nn); tt = [];
            for i in range(m - 1):
                for j in range(seg): a, b = i * seg + j, i * seg + (j + 1) % seg; tt += [[a, a + seg, b], [b, a + seg, b + seg]]
            tt = np.array(tt); g = np.cross(R[tt[:, 1]] - R[tt[:, 0]], R[tt[:, 2]] - R[tt[:, 0]]); 
            if (g * Nn[tt[:, 0]]).sum() < 0: tt = tt[:, ::-1]
            WW.append(np.tile(w, (len(R), 1)) if np.ndim(w) == 1 else w); VV.append(R); NN.append(Nn); CC.append(np.full(len(R), colr, 'f4')); TT.append(tt + base); base += len(R)
        def ball(c, r, colr, w, seg): add([(c[0], c[1] + np.sin(a) * r, c[2], max(1e-4, np.cos(a) * r)) for a in np.linspace(-np.pi / 2, np.pi / 2, max(4, seg // 2 + 1))], seg, colr, w)
        head = np.array([0, 0, 0, 0, 1, 1, 0, 0], 'f4'); sg = [10, 6, 4][L]
        for s in (1, -1):
            x, y, z, r = S['eyes']; ball((s * x, y, z), r, EYE, head, sg)
            for colr, x, y, z, r, b in S['extra']: q = (1 if b[0] == 'f' else 3) + (s < 0); w = np.array([1, 1, 1, q, 0, 0, 0, 0], 'f4'); add([(s * x, .0, z + r * .25, r * 1.0), (s * x, .0, z + r * .25, r * 1.08), (s * x, y * 2.0, z - r * .12, r * .82), (s * x, y * 2.3, z - r * .15, r * .5)], [12, 8, 5][L], colr, w, True)
            if 'horn' in S: add([(s * a, b, c, d) for a, b, c, d in S['horn']], [8, 5, 3][L], HORN, head)
            for br in S.get('antler', []) if L < 2 or 1 else []: add([(s * a, b, c, d) for a, b, c, d in br], [7, 4, 3][L], HORN, head)
        V2 = np.concatenate(VV); out.update({f'v{L}': V2.astype('f4'), f'n{L}': np.concatenate(NN).astype('f4'), f'c{L}': np.concatenate(CC), f'w{L}': np.concatenate(WW), f't{L}': np.concatenate(TT).astype('i4')}); print(name, L, len(V2), sum(len(x) for x in TT))
    p = S['piv']; out['piv'] = np.array([list(x) for x in p['f'] + p['r'] + [p['n'], p['h'], p['t']]], 'f4'); np.savez(f'{AN}/{name}.npz', **out)
def view(name): # 미리 보기: 옆, 앞, 비스듬히
    from PIL import Image
    z = np.load(f'{AN}/{name}.npz'); v, n, t, c = z['v0'], z['n0'], z['t0'], z['c0']; pal = np.array([[.62, .5, .4], [.15, .13, .12], [.03, .02, .02], [.75, .55, .5], [.2, .15, .12], [.8, .75, .62]]); im = []
    for yaw in (90, 0, 40, 215):
        a = np.radians(yaw); R = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]]); p = v @ R.T; q = n @ R.T; W, H = 520, 460; sc = 400 / max(np.ptp(v[:, 1]), np.ptp(v[:, 2])); sx = W / 2 + (p[:, 0] - (p[:, 0].min() + p[:, 0].max()) / 2) * sc; sy = H - 25 - p[:, 1] * sc; Z = np.full((H, W), -9.0); I = np.full((H, W, 3), .9)
        for tri in t:
            x, y = sx[tri], sy[tri]; x0, x1, y0, y1 = int(max(0, x.min())), int(min(W - 1, x.max() + 1)), int(max(0, y.min())), int(min(H - 1, y.max() + 1)); d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
            if abs(d) < 1e-6 or x1 < x0 or y1 < y0: continue
            X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); b1 = ((X - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (Y - y[0])) / d; b2 = ((x[1] - x[0]) * (Y - y[0]) - (X - x[0]) * (y[1] - y[0])) / d; b0 = 1 - b1 - b2; k = (b0 >= -.001) & (b1 >= -.001) & (b2 >= -.001); zz = b0 * p[tri[0], 2] + b1 * p[tri[1], 2] + b2 * p[tri[2], 2]; k &= zz > Z[Y, X]
            if not k.any(): continue
            nn = b0[..., None] * q[tri[0]] + b1[..., None] * q[tri[1]] + b2[..., None] * q[tri[2]]; nn /= np.linalg.norm(nn, axis=-1, keepdims=True) + 1e-9; l = (nn @ np.array([.4, .75, .52])).clip(0, 1) * .8 + .22 + .1 * nn[..., 1]; Z[Y[k], X[k]] = zz[k]; I[Y[k], X[k]] = (pal[int(c[tri[0]])] * l[..., None]).clip(0, 1)[k]
        im.append(I)
    Image.fromarray((np.concatenate(im, 1) ** (1 / 1.6) * 255).astype('u1')).save(f'{AN}/{name}.png')
if __name__ == '__main__':
    for k in sys.argv[1:] or ALL: build(k); view(k)
