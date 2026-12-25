"""실물 스캔 나무(Poly Haven, CC0)를 게임용으로 줄인다: 줄기 그물 + 잎 덩어리마다 찍은 사진판 + 멀리서 쓰는 여덟 방향 사진.
받기: phget → 블렌더로 out/이름.npz(점, 세모꼴, UV, 재질)로 꺼내기(ext.py) → python3 tools/trees.py oak elm fira firb → python3 tools/trees.py atlas → godot -s tools/trees_pack.gd"""
import sys, os, json, re
import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2
import meshoptimizer as mo
SRC = os.environ.get('PH', '/tmp/ph') + '/out/'; HERE = os.path.dirname(os.path.abspath(__file__)); DST = HERE + '/../assets/trees/'; os.makedirs(DST, exist_ok=True)
# 이름: (줄기 재질, 잎 재질, 키 m, 잎 덩어리 수, 침엽수인가, 줄기 세모꼴)
KIND = {'oak': ('trunk', 'leaves', 9.0, 66, 0, 460), 'elm': ('island_tree_01$', 'leaves', 8.0, 66, 0, 460), 'fira': ('bark|trunk', 'twig', 17.0, 66, 1, 300), 'firb': ('bark|trunk', 'twig', 13.0, 66, 1, 300)}
ORDER = list(KIND); TILE = 128; NX = 16; NR = 8 # 잎판 그림 한 종류 = 16 x 8칸 (2048 x 1024)
VW, VH = 256, 256 # 먼 사진 한 장
def img(p, mode='RGB'): return np.asarray(Image.open(p).convert(mode).resize((1024, 1024), Image.BOX)).astype('f4') / 255
def paint(P, C, N, A, u, v, w, S, W, H, ss=3):
    """점들을 화면에 뿌려 앞의 것이 남게 그린다. u, v, w = 오른쪽, 위, 보는 쪽(카메라 방향) 자리"""
    W2, H2 = W * ss, H * ss; x = ((u / S[0] + .5) * W2).astype(int); y = ((.5 - v / S[1]) * H2).astype(int); ok = (x >= 0) & (x < W2) & (y >= 0) & (y < H2) & (A > .4); i = np.where(ok)[0]; i = i[np.argsort(w[i], kind='stable')]; k = y[i] * W2 + x[i]
    c = np.zeros((H2 * W2, 3), 'f4'); n = np.zeros((H2 * W2, 3), 'f4'); a = np.zeros(H2 * W2, 'f4'); c[k] = C[i]; n[k] = N[i]; a[k] = 1
    f = lambda q: q.reshape(H, ss, W, ss, -1).mean((1, 3)); a4 = f(a); m = np.maximum(a4, 1e-4); return f(c) / m, f(n) / m, a4[..., 0]
def grow(c, a, n=12): # 빈 곳에 둘레 색을 번지게: 축소 그림에서 검은 테가 생기지 않는다
    from scipy.ndimage import uniform_filter
    c = c.copy(); a = a.copy()
    for _ in range(n):
        s = uniform_filter(a, 3, mode='constant'); q = np.stack([uniform_filter(c[..., j] * a, 3, mode='constant') for j in range(c.shape[2])], -1) / np.maximum(s, 1e-5)[..., None]; h = (a < .02) & (s > 1e-4); c[h] = q[h]; a[h] = .021
    c[a < .02] = c[a > .02].mean(0) if (a > .02).any() else .3; return c
def pole(P, tall):
    """곧은 침엽수 줄기는 높이마다 가운데와 굵기를 재서 일곱모 기둥으로 새로 세운다(그냥 줄이면 조각난다)"""
    ys = np.array([0, .012, .03, .07, .16, .28, .42, .56, .70, .84, .95]) * tall; C, R = [], []; c = np.zeros(2); rr = .5
    for y in ys:
        q = P[np.abs(P[:, 1] - y) < tall * .012][:, [0, 2]]; near = q[np.linalg.norm(q - c, axis=1) < max(rr * 1.6, .12)]
        if len(near) > 30:
            for _ in range(4): c = (np.percentile(near, 10, 0) + np.percentile(near, 90, 0)) / 2
            rr = min(rr * 1.02, np.median(np.linalg.norm(near - c, axis=1)) * 1.05)
        C.append(c.copy()); R.append(max(min(rr, .3 if y < .001 else 9), .02))
    V, N, J = [], [], []; k = 7
    for y, c, r in zip(ys, C, R):
        for a in range(k): t = a * 2 * np.pi / k; V.append([c[0] + np.cos(t) * r, y - .05, c[1] + np.sin(t) * r]); N.append([np.cos(t), 0, np.sin(t)])
    for i in range(len(ys) - 1):
        for a in range(k): p, q = i * k + a, i * k + (a + 1) % k; J += [[p, p + k, q], [q, p + k, q + k]]
    print(' 기둥', len(J), np.round(R, 2)); return np.array(V), np.array(N), np.array(J)
def bake(name):
    tr, lf, tall, K, fir, nt = KIND[name]; z = np.load(SRC + name + '.npz'); mats = json.loads(str(z['mats'])); P, T, L, M, U = z['P'], z['T'], z['L'], z['M'], z['U']; sc = tall / P[:, 1].max(); P = P * sc; r = np.random.default_rng(3)
    base = P[P[:, 1] < tall * .04]; P[:, [0, 2]] -= base[:, [0, 2]].mean(0)
    isT = np.array([bool(re.search(tr, m)) and 'dead' not in m and not re.search('leaves|branches', m) for m, _ in mats]); print(name, len(T), [(m, bool(t)) for (m, _), t in zip(mats, isT)])
    # 줄기
    t = T[isT[M]]; g, inv = np.unique(P[t].reshape(-1, 3).round(3), axis=0, return_inverse=True); I = inv.reshape(-1).astype('u4'); J = np.zeros_like(I); e = .02
    n = mo.simplify(J, I, g.astype('f4'), target_index_count=nt * 3, target_error=.05, options=0); J = J[:n]
    if n > nt * 4: J2 = np.zeros_like(I); n = mo.simplify_sloppy(J2, I, g.astype('f4'), target_index_count=nt * 3, target_error=.1); J = J2[:n]
    u, J = np.unique(J, return_inverse=True); V = g[u]; J = J.reshape(-1, 3); fn = np.cross(V[J[:, 1]] - V[J[:, 0]], V[J[:, 2]] - V[J[:, 0]]); VN = np.zeros_like(V); [np.add.at(VN, J[:, q], fn) for q in range(3)]; VN /= np.maximum(np.linalg.norm(VN, axis=1, keepdims=True), 1e-9); print(' 줄기', len(J))
    if fir: V, VN, J = pole(P[t].reshape(-1, 3), tall)
    # 모든 겉면에 점을 뿌린다
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; cr = np.cross(B - A, C - A); ar = np.linalg.norm(cr, axis=1) / 2; NF = cr / np.maximum(ar * 2, 1e-12)[:, None]; leaf = np.array([bool(re.search(lf, m)) for m, _ in mats])[M]
    want = 14e6 if not fir else 16e6; q = ar / ar.sum() * want; q = np.floor(q + r.random(len(q))).astype(int); q[~leaf] = np.maximum(q[~leaf], 0); f = np.repeat(np.arange(len(T)), q); a, b = r.random((2, len(f))).astype('f4'); h = a + b > 1; a[h] = 1 - a[h]; b[h] = 1 - b[h]; pos = (A[f] + (B - A)[f] * a[:, None] + (C - A)[f] * b[:, None]).astype('f4'); uv = U[L[f, 0]] * (1 - a - b)[:, None] + U[L[f, 1]] * a[:, None] + U[L[f, 2]] * b[:, None]
    col = np.zeros((len(f), 3), 'f4'); alp = np.ones(len(f), 'f4')
    for i, (m, tx) in enumerate(mats):
        s = M[f] == i; d = [x for x in tx if 'diff' in x]; al = [x for x in tx if 'alpha' in x]
        if not s.any() or not d: continue
        x = ((uv[s, 0] % 1) * 1023).astype(int); y = ((1 - uv[s, 1] % 1) * 1023).astype(int); col[s] = img(d[0])[y, x]
        if al: alp[s] = img(al[0], 'L')[y, x]
    k = alp > .4; pos, col, f = pos[k], col[k], f[k]; alp = alp[k]; nrm = NF[f]; lp = leaf[f]; trp = isT[M[f]]
    mid = pos[lp].mean(0); rad = np.percentile(np.linalg.norm((pos[lp] - mid), axis=1), 92); hollow = np.linalg.norm((pos - mid) / (1 if not fir else np.array([.55, 1.6, .55])), axis=1) / rad # 속일수록 어둡다
    top = pos[:, 1]; shade = np.clip(.42 + .5 * np.clip(hollow, 0, 1.1) + .12 * np.clip((top - mid[1]) / rad, -1, 1), .35, 1.0)
    # 잎 덩어리
    lpos = pos[lp]; s = r.choice(len(lpos), 60000); cen, _ = kmeans2(lpos[s].astype('f8'), K, seed=4, minit='++', iter=30); from scipy.spatial import cKDTree
    keep = ~trp; own = np.full(len(pos), -1); dd, own_ = cKDTree(cen).query(pos[keep]); own[keep] = own_; ax = mid * [1, 0, 1]
    sheet = np.zeros((TILE * NR, TILE * NX, 4), 'f4'); cards = []; slot = 0
    sel = [np.where(own == c)[0] for c in range(K)]; big = np.argsort([-len(s) for s in sel])[:NX * NR // 2]
    for c in big:
        i = sel[c]; p = pos[i]; o = np.median(p, 0); out = (o - (ax + [0, o[1], 0] if fir else mid)); out = out / (np.linalg.norm(out) + 1e-6); R = np.percentile(np.linalg.norm(p - o, axis=1), 96)
        for way in (0, 1):
            y = np.array([0, 1.0, 0]); side = np.cross(y, out); side /= np.linalg.norm(side) + 1e-6
            if fir: n = out * (.75 if way == 0 else -.25) + y * (.66 if way == 0 else .9) + side * (.0 if way == 0 else .5)
            else: n = (out + side * .55 + y * .15) if way == 0 else (out * .5 - side * .8 + y * .55)
            n /= np.linalg.norm(n); rt = np.cross(y, n); rt /= np.linalg.norm(rt) + 1e-6; up = np.cross(n, rt); d = p - o; ex = R * 1.02
            cc, _, aa = paint(p, col[i] * (.72 + .28 * np.clip(((d @ n) / R + 1) / 1.4, 0, 1))[:, None], nrm[i], alp[i], d @ rt, d @ up, d @ n, (ex * 2, ex * 2), TILE, TILE)
            tx, ty = slot % NX, slot // NX; e = np.ones((TILE, TILE)); e[:2] = e[-2:] = 0; e[:, :2] = e[:, -2:] = 0; aa = aa * e; sheet[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE, :3] = grow(cc, aa); sheet[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE, 3] = aa
            cards.append([*o, *(rt * ex), *(up * ex), tx / NX, ty / NR, 1 / NX, 1 / NR]); slot += 1
    # 먼 사진: 여덟 방향
    W = np.percentile(np.abs(pos[:, [0, 2]]), 99.7) * 2.1; views = np.zeros((VH * 2, VW * 4, 4), 'f4'); vn = np.zeros((VH * 2, VW * 4, 3), 'f4'); soft = pos - mid; soft = soft / (np.linalg.norm(soft, axis=1, keepdims=True) + 1e-6); soft = np.where(trp[:, None], nrm, soft * .85 + nrm * np.sign((nrm * soft).sum(1))[:, None] * .4 + [0, .3, 0]); soft /= np.linalg.norm(soft, axis=1, keepdims=True); hh = tall * 1.02
    for q in range(8):
        g_ = q * np.pi / 4; n = np.array([np.sin(g_), 0, np.cos(g_)]); rt = np.array([np.cos(g_), 0, -np.sin(g_)]); nn = np.where(trp[:, None] & ((nrm @ n) < 0)[:, None], -nrm, soft); nn = np.stack([nn @ rt, nn[:, 1], nn @ n], 1)
        cc, cn, aa = paint(pos, col * shade[:, None], nn, alp, pos @ rt, pos[:, 1] - hh / 2, pos @ n, (W, hh), VW, VH, 2); X, Y = q % 4 * VW, q // 4 * VH; views[Y:Y + VH, X:X + VW, :3] = grow(cc, aa, 16); views[Y:Y + VH, X:X + VW, 3] = aa; vn[Y:Y + VH, X:X + VW] = grow(cn, aa, 16) * .5 + .5
    np.savez(SRC + name + '_b.npz', V=V, VN=VN, J=J, cards=np.array(cards), sheet=sheet, views=views, vn=vn, mid=mid, rad=rad, W=W, H=hh, fir=fir); Image.fromarray((np.clip(sheet, 0, 1) * 255).astype('u1')).save(SRC + name + '_s.png'); Image.fromarray((np.clip(views, 0, 1) * 255).astype('u1')).save(SRC + name + '_v.png'); print(name, 'W', W, 'mid', mid, 'rad', rad, slot)
def atlas():
    B = [np.load(SRC + k + '_b.npz') for k in ORDER]; f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype('u1'))
    f(np.concatenate([b['sheet'] for b in B])).save(DST + 'cards.webp', quality=90, method=4, exact=True); f(np.concatenate([b['views'] for b in B])).save(DST + 'far.webp', quality=92, method=4, exact=True); f(np.concatenate([b['vn'] for b in B])).save(DST + 'far_n.webp', quality=92, method=4)
    json.dump({k: dict(V=b['V'].round(3).ravel().tolist(), N=b['VN'].round(3).ravel().tolist(), I=b['J'].ravel().tolist(), cards=b['cards'].round(4).tolist(), mid=b['mid'].tolist(), rad=float(b['rad']), W=float(b['W']), H=float(b['H']), fir=int(b['fir'])) for k, b in zip(ORDER, B)}, open(SRC + 'trees.json', 'w'))
def trunk(name): # 줄기만 다시
    z = np.load(SRC + name + '.npz'); mats = json.loads(str(z['mats'])); P = z['P'] * (KIND[name][2] / z['P'][:, 1].max()); b = P[P[:, 1] < KIND[name][2] * .04]; P[:, [0, 2]] -= b[:, [0, 2]].mean(0); isT = np.array([bool(re.search(KIND[name][0], m)) and 'dead' not in m for m, _ in mats])
    B = dict(np.load(SRC + name + '_b.npz')); B['V'], B['VN'], B['J'] = pole(P[z['T'][isT[z['M']]]].reshape(-1, 3), KIND[name][2]); np.savez(SRC + name + '_b.npz', **B)
if __name__ == '__main__':
    for k in sys.argv[1:]: atlas() if k == 'atlas' else trunk(k[1:]) if k[0] == '-' else bake(k)
