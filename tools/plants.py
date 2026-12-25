"""풀, 고사리, 덤불, 바위와 땅 재질(모두 Poly Haven의 CC0 자료). tools/trees.py처럼 $PH/out/p_이름.npz에서 만든다.
실행: python3 tools/plants.py [cards rocks land bark] → godot -s tools/trees_pack.gd"""
import sys, os, json
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from trees import SRC, DST, img, paint, grow, HERE
from scipy.cluster.vq import kmeans2
PH = os.environ.get('PH', '/tmp/ph'); TEX = HERE + '/../assets/tex/'
def cloud(k, n, dry=False, seed=0):
    """그물 겉면에 점을 뿌려 (자리, 색, 법선)을 돌려준다"""
    z = np.load(SRC + 'p_' + k + '.npz'); P, T, L, U = z['P'], z['T'], z['L'], z['U']; tx = json.loads(str(z['mats']))[0][1]; r = np.random.default_rng(seed); A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; cr = np.cross(B - A, C - A); ar = np.linalg.norm(cr, axis=1)
    f = r.choice(len(T), n, p=ar / ar.sum()); a, b = r.random((2, n)).astype('f4'); h = a + b > 1; a[h] = 1 - a[h]; b[h] = 1 - b[h]; p = A[f] + (B - A)[f] * a[:, None] + (C - A)[f] * b[:, None]; uv = U[L[f, 0]] * (1 - a - b)[:, None] + U[L[f, 1]] * a[:, None] + U[L[f, 2]] * b[:, None]
    x = ((uv[:, 0] % 1) * 1023).astype(int); y = ((1 - uv[:, 1] % 1) * 1023).astype(int); d = [t for t in tx if ('dry' in t if dry else 'diff' in t and 'dry' not in t)][0]; al = [t for t in tx if 'alpha' in t]; k_ = img(al[0], 'L')[y, x] > .4 if al else np.ones(n, bool)
    return p[k_].astype('f4'), img(d)[y, x][k_], (cr / np.maximum(ar, 1e-9)[:, None])[f][k_].astype('f4')
def turn(p, a, tilt=0, ta=0):
    c, s = np.cos(a), np.sin(a); p = p @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]); ax = np.array([np.cos(ta), 0, np.sin(ta)]); return p * np.cos(tilt) + np.cross(ax, p) * np.sin(tilt) + ax * (p @ ax)[:, None] * (1 - np.cos(tilt))
OUT = {}
def quad(m, o, rt, up, uv, nf, sf):
    V, N, U, C, I = m; k = len(V)
    for ex, ey in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
        p = o + rt * ex + up * ey; V.append(p); N.append(nf(p)); U.append((uv[0] + (ex * .5 + .5) * uv[2], uv[1] + (.5 - ey * .5) * uv[3])); C.append(sf(p))
    I += [k, k + 2, k + 1, k, k + 3, k + 2]
def cards():
    W, H = 2048, 1024; sheet = np.zeros((H, W, 4), 'f4'); r = np.random.default_rng(5); CL = {}
    def cl(k, dry=False):
        if (k, dry) not in CL: CL[k, dry] = cloud(k, 260000, dry)
        return CL[k, dry]
    # 풀 띠: 폭 1.2 m, 높이 0.6 m
    KIN = [(['g0', 'g1', 'g2', 'g3'], 34, 1.15, 0), (['g1', 'g2', 'g3', 't2'], 34, 1.25, .12), (['g3', 'g4', 't0', 't1'], 30, 1.35, .35), (['g4', 't0', 't1', 't3', 'g3'], 32, 1.45, .95), (['g0', 'g1', 'd0', 'w0', 'g2'], 30, 1.2, .05), (['fern0', 'g3', 'g2', 'fern1'], 9, 1.0, .1)]
    for s, (ks, n, sc, dry) in enumerate(KIN):
        P, Q, N = [], [], []
        for i in range(n):
            k = ks[r.integers(len(ks))]; a, b, c = cl(k, bool(r.random() < dry) and k[0] in 'gt'); e = sc * r.uniform(.75, 1.15) * (.55 if 'fern' in k else 1); p = turn(a * e, r.uniform(0, 6.3), r.uniform(0, .25), r.uniform(0, 6.3)); edge = .48 if 'fern' not in k else .3; p = p + [r.uniform(-edge, edge), 0, r.uniform(-.13, .13)]
            m = np.random.default_rng(i).random(len(p)) < .8; P.append(p[m]); Q.append((b * r.uniform(.82, 1.12) * (.35 + .65 * np.clip(p[:, 1:2] / (.2 * sc), 0, 1)))[m]); N.append(c[m])
        P, Q, N = map(np.concatenate, (P, Q, N)); Q = Q * (.8 + .2 * np.clip(P[:, 2:] / .13, -1, 1)); c, _, a = paint(P, Q, N, np.ones(len(P)), P[:, 0], P[:, 1] - .29, P[:, 2], (1.2, .6), 512, 256, 3); a[:3] = 0; a[:, :3] = a[:, -3:] = 0; x, y = s % 4 * 512, s // 4 * 256; sheet[y:y + 256, x:x + 512, :3] = grow(c, a); sheet[y:y + 256, x:x + 512, 3] = a
    def tuft(name, strips, w=.6, h=.6, z=.12):
        m = ([], [], [], [], [])
        for i, s in enumerate(strips):
            a = i * np.pi / len(strips) + .3; quad(m, np.array([np.cos(a + 1.57) * z, h / 2 - .02, np.sin(a + 1.57) * z]), np.array([np.cos(a), 0, np.sin(a)]) * w, np.array([0, h / 2, 0]), (s % 4 / 4 + .002, s // 4 / 4 + .002, .246, .246), lambda p: (np.array([p[0] * .25, 1, p[2] * .25]) / np.linalg.norm([p[0] * .25, 1, p[2] * .25])), lambda p: 1.0)
        OUT[name] = m
    tuft('lawn', [0, 0, 0]) # 어느 띠를 쓸지는 셰이더가 고른다
    # 고사리와 덤불: 잎 덩어리마다 판
    slot = 0
    def bush(name, parts, K, tall, two):
        nonlocal slot; m = ([], [], [], [], []); P, Q, N = map(np.concatenate, zip(*parts)); P = P * (tall / np.percentile(P[:, 1], 99.5)); cen, own = kmeans2(P[::7].astype('f8'), K, seed=2, minit='++', iter=30); from scipy.spatial import cKDTree; own = cKDTree(cen).query(P)[1]; mid = np.array([0, tall * .35, 0]); R0 = np.percentile(np.linalg.norm(P - mid, axis=1), 95)
        for c in range(K):
            i = own == c; p = P[i]
            if i.sum() < 900: continue
            o = np.median(p, 0); d = p - o; w, E = np.linalg.eigh(np.cov(d.T)); n0 = E[:, 0] * (1 if E[1, 0] > 0 else -1); R = np.percentile(np.linalg.norm(d, axis=1), 97) * 1.02
            for way in range(2 if two else 1):
                n = n0 if way == 0 else E[:, 1]; rt = np.cross([0, 1, 0], n); rt = rt / max(np.linalg.norm(rt), 1e-6); up = np.cross(n, rt); cc, _, a = paint(p, Q[i] * (.75 + .25 * np.clip(d @ n / R + .5, 0, 1))[:, None], N[i], np.ones(len(p)), d @ rt, d @ up, d @ n, (R * 2, R * 2), 128, 128, 2); a[:2] = a[-2:] = 0; a[:, :2] = a[:, -2:] = 0
                x, y = slot % 16 * 128, 512 + slot // 16 * 128; sheet[y:y + 128, x:x + 128, :3] = grow(cc, a); sheet[y:y + 128, x:x + 128, 3] = a; slot += 1
                quad(m, o, rt * R, up * R, (x / W, y / H, 128 / W, 128 / H), lambda p: (lambda q: q / np.linalg.norm(q))((p - mid) / R0 + [0, .8, 0]), lambda p: float(np.clip(.4 + .5 * np.linalg.norm((p - mid) / R0) + .2 * (p[1] / tall), .35, 1)))
        OUT[name] = m; print(name, slot, len(m[4]) // 3)
    bush('fern', [cl('fern0')], 12, .55, False)
    for name, ks, tall, lean in [('shrub', ['s0', 's1'], 1.35, .75), ('shrub2', ['u0', 'u1'], 1.0, .9)]:
        L = []
        for i in range(24 if name == 'shrub' else 20): a, b, c = cl(ks[i % 2]); t = r.random() ** .6 * lean; g = i * 2.4; q = turn(a * r.uniform(.8, 1.1), r.uniform(0, 6.3), t, g - 1.57); s = np.arange(i % 2, len(q), 2); L.append((q[s], b[s] * (.55 + .45 * np.clip(np.linalg.norm(q[s], axis=1) / .3, 0, 1))[:, None], c[s]))
        bush(name, L, 13, tall, True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype('u1')).save(DST + 'plants.webp', quality=92, method=4, exact=True)
def rocks():
    import meshoptimizer as mo
    S = [('r0', 420), ('r1', 420), ('r2', 420), ('r3', 380), ('r4', 420), ('st', 420), ('log', 260)]; pics = []; o = Image.new('RGB', (2048, 1024))
    for k, nt in S:
        z = np.load(SRC + 'p_' + k + '.npz'); P, T, L, U = z['P'], z['T'], z['L'], z['U']; d = [t for t in json.loads(str(z['mats']))[0][1] if 'diff' in t][0]
        if d not in pics: pics.append(d); q = pics.index(d); o.paste(Image.open(d).convert('RGB').resize((512, 512), Image.LANCZOS), (q % 4 * 512, q // 4 * 512))
        q = pics.index(d); vn = np.zeros_like(P); fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); [np.add.at(vn, T[:, j], fn) for j in range(3)]; vn /= np.maximum(np.linalg.norm(vn, axis=1, keepdims=True), 1e-9)
        rows = np.concatenate([P[T.ravel()], U[L.ravel()], vn[T.ravel()]], 1).round(4); g, inv = np.unique(rows[:, :5], axis=0, return_index=True, return_inverse=True)[0::2]; first = np.zeros(len(g), int); first[inv.reshape(-1)] = np.arange(len(rows)); I = inv.reshape(-1).astype('u4'); J = np.zeros_like(I); pos = np.ascontiguousarray(g[:, :3]).astype('f4')
        n = mo.simplify(J, I, pos, target_index_count=nt * 3, target_error=1.0, options=0); J = J[:n]; u, J = np.unique(J, return_inverse=True); J = J.reshape(-1); R = rows[first[u]]; J = np.stack([J[0::3], J[2::3], J[1::3]], 1).ravel(); V = R[:, :3]
        OUT[k] = (V, R[:, 5:8], np.stack([(R[:, 3] % 1 + q % 4) / 4, (1 - R[:, 4] % 1 + q // 4) / 2], 1), np.clip(.55 + .5 * (V[:, 1] - V[:, 1].min()) / np.ptp(V[:, 1]), 0, 1), J); print(k, len(J) // 3)
    print([p.split('/')[-1] for p in pics]); o.save(DST + 'rocks.webp', quality=92, method=4)
def pic(k, m, s=1024): return np.asarray(Image.open(f'{PH}/t/{k}_{m}.jpg').convert('RGB').resize((s, s), Image.LANCZOS)).astype('f4') / 255
def land():
    """땅 재질 여덟 겹. 0 풀밭 1 마른 흙풀 2 낙엽 숲 바닥 3 흙 4 바위 5 층진 붉은 절벽 6 자갈흙 7 바위 섞인 산비탈. 법선 그림의 파랑 = 높이"""
    from scipy.ndimage import gaussian_filter as blur
    C, N = [], []
    for k, k2 in [('forrest_ground_01', None), ('grass_path_2', None), ('forest_leaves_03', 'leaves_forest_ground'), ('dirt_floor', None), ('rock_face_03', None), ('cliff_side', None), ('gravel_road', None), ('aerial_rocks_02', None)]:
        c, n, h = pic(k, 'c'), pic(k, 'n'), pic(k, 'h')[..., 0]; ao = pic(k, 'a')[..., :1]
        if k2: e = pic(k2, 'h')[..., 0]; w = np.clip((e - np.median(e)) * 9 + .1, 0, 1)[..., None]; c = c * (1 - w) + pic(k2, 'c') * [.8, .74, .6] * w; n = n * (1 - w) + pic(k2, 'n') * w; h = np.maximum(h, e)
        c = c * (.3 + .7 * ao); m = c.mean((0, 1)); c = c * (.25 + .75 * m / np.stack([blur(c[..., i], 170, mode='wrap') for i in range(3)], -1)); C.append(c); h = (h - np.percentile(h, 1)) / np.ptp(np.percentile(h, [1, 99])); N.append(np.stack([n[..., 0], n[..., 1], h], -1)); print(k, (c.mean((0, 1)) ** 2.2).round(3))
    from street import sheet; sheet('land', C, 4, 90); sheet('land_n', N, 4, 90)
def home():
    """집 재질 여덟 겹. 0 흰 판자벽 1 나무 너와벽 2 지붕 너와 3 벽돌 4 돌담 5 헛간 세로 판자 6 골함석 7 마루널. 0, 1, 5, 6, 7은 밝기만 남겨 색을 입힌다"""
    C, N = [], []; S = 512
    for k, keep, rot, lum in [('white_planks_clean', .15, 0, .62), ('roof_slates_02', .25, 0, .5), ('grey_roof_01', .5, 0, .30), ('red_brick', 1, 0, 0), ('stacked_stone_wall', .7, 0, 0), ('weathered_plank_siding', .3, 1, .45), ('corrugated_iron_02', .35, 0, .5), ('brown_planks_09', .5, 0, .5)]:
        f = f'{PH}/t/{k}_'; f = f if os.path.exists(f + 'c.jpg') else '/tmp/st/tx/' + k + '_'; g = lambda m: np.asarray(Image.open(f + m + '.jpg').convert('RGB').resize((S, S), Image.LANCZOS)).astype('f4') / 255; c, n = g('c') * (.35 + .65 * g('a')[..., :1]), g('n')
        if k == 'white_planks_clean': # 겹쳐 댄 판자: 일곱 줄, 아래 끝이 튀어나와 그늘이 진다
            y = (np.arange(S) / S * 8) % 1; sh = 1 - .5 * np.exp(-y / .05) - .10 * (1 - y); c = c.mean() * .5 + c * .5; c = c * sh[:, None, None]; n[..., 1] = np.clip(.5 - .09 + .5 * np.exp(-(1 - y) / .04)[:, None], 0, 1); n[..., 0] = .5 + (n[..., 0] - .5) * .4
        if rot: c = np.rot90(c); n = np.rot90(n); n = np.stack([1 - n[..., 1], n[..., 0], n[..., 2]], -1)
        gr = c.mean(-1, keepdims=True); c = gr + (c - gr) * keep
        if lum: c = c * lum / c.mean()
        C.append(np.clip(c, 0, 1)); N.append(np.stack([n[..., 0], n[..., 1], g('r')[..., 0]], -1)); print(k, c.mean((0, 1)).round(2))
    from street import sheet; sheet('home', C, 4, 92); sheet('home_n', N, 4, 92)
def bark():
    for a, b in [('bark_brown_02', 'bark'), ('pine_bark', 'bark_pine')]: Image.fromarray((pic(a, 'c', 512) * 255).astype('u1')).save(TEX + b + '.png'); Image.fromarray((pic(a, 'n', 512) * 255).astype('u1')).save(TEX + b + '_n.png')
if __name__ == '__main__':
    for k in sys.argv[1:]: globals()[k]()
    if OUT:
        f = SRC + 'plants.json'; D = json.load(open(f)) if os.path.exists(f) else {}; g = lambda a: np.asarray(a, 'f8').round(4).ravel().tolist()
        for k, (V, N, U, C, I) in OUT.items(): D[k] = dict(V=g(V), N=g(N), U=g(U), C=g(C), I=[int(x) for x in I])
        json.dump(D, open(f, 'w'))
