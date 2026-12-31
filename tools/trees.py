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
ORDER = list(KIND); TILE = 256; NX = 8; NR = 4 # 잔가지 사진 한 종류 = 8 x 4칸 (2048 x 1024). 잔가지 서른두 장을 나무 한 그루에 삼백 번 넘게 돌려 쓴다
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
    R = [min(r, max(R[3], R[4]) * m) for r, m in zip(R, [1.55, 1.38, 1.22, 1.1] + [9] * 9)] # 밑동은 살짝만 벌어진다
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
    # 잔가지: 잎을 잘게 나눈 자리마다 바깥으로 뻗은 잔가지 사진 두 장을 엇갈려 세운다. 잎이 반 토막 나지 않게 잎(세모꼴)째로 고른다
    lpos = pos[lp]; s = r.choice(len(lpos), 90000); K = 170 if not fir else 190; cen, _ = kmeans2(lpos[s].astype('f8'), K, seed=4, minit='++', iter=30); from scipy.spatial import cKDTree
    keep = np.where(~trp)[0]; own = cKDTree(cen).query(pos[keep])[1]; ax = mid * [1, 0, 1]; fc = P[T].mean(1); sheet = np.zeros((TILE * NR, TILE * NX, 4), 'f4'); cards = []; y = np.array([0, 1.0, 0]); un = lambda v: v / (np.linalg.norm(v) + 1e-9)
    import functools; pic_ = functools.lru_cache(None)(img); U_ = lambda F: np.stack([U[L[F, 0]], U[L[F, 1]], U[L[F, 2]]], 1); edge = np.sqrt(np.maximum.reduce([((B - A) ** 2).sum(1), ((C - A) ** 2).sum(1), ((C - B) ** 2).sum(1)])); G = []
    for c in range(K):
        i = keep[own == c]; q = pos[i]; o = np.median(q, 0) if len(i) else cen[c]; R = np.percentile(np.linalg.norm(q - o, axis=1), 88) if len(i) > 50 else 0; wood = 1 - lp[i].mean() if len(i) else 1
        out = un(o - (ax + [0, o[1] + (.25 if o[1] < tall * .8 else -.8) * np.linalg.norm((o - ax)[[0, 2]]), 0]) if fir else o - (mid - [0, rad * .35, 0])); G.append((o, R, out, len(i), wood))
    ok = [c for c in range(K) if G[c][1] > 0]; med = np.median([G[c][1] for c in ok]); score = {c: G[c][3] / G[c][1] ** 1.6 * (1 - min(G[c][4], .9)) ** 3 for c in ok if .7 * med < G[c][1] < 1.6 * med}; best = sorted(score, key=lambda c: -score[c])[:NX * NR]
    def frame(out, turn, lean): # 위 = 뻗은 방향, 앞 = 되도록 하늘 쪽
        n = y - out * (y @ out); n = un(n) if np.linalg.norm(n) > .25 else un(np.cross(out, [1, 0, .3])); rt = np.cross(out, n); n = n * np.cos(turn) + rt * np.sin(turn); up = un(out + un(np.cross(n, out)) * lean); rt = un(np.cross(up, n)); return rt, up, np.cross(rt, up)
    tree = cKDTree(pos[keep][::3]); tiles = []
    for slot, c in enumerate(best):
        o, R, out, _, _ = G[c]; i = keep[::3][tree.query_ball_point(o, R * 1.6)]; i = i[np.linalg.norm(fc[f[i]] - o, axis=1) < R * (1.02 + .32 * ((f[i] * 7919) % 101 / 101))]; near = np.where(np.linalg.norm(pos - o, axis=1) < R * 1.7)[0]; near = near[~trp[near]]; near = near[np.isin(f[near], np.unique(f[i]))]
        rt, up, n = frame(out, 0, 0); ex = R * 1.36; F = np.unique(f[near]); dz = np.abs((fc[F] - o) @ n) / R; F = F[(dz < (.30 if fir else .62)) & (np.linalg.norm(fc[F] - o, axis=1) < R * (.88 + .42 * ((F // 6 * 7919) % 101 / 101)))]; F = F[leaf[F] | (edge[F] < R * .3)]; q = ar[F] / ar[F].sum() * 5e6; q = np.floor(q + r.random(len(q))).astype(int); F = np.repeat(F, q); u_, v_ = r.random(len(F)), r.random(len(F)); g = u_ + v_ > 1; u_[g], v_[g] = 1 - u_[g], 1 - v_[g] # 고른 잎에만 점을 촘촘히 다시 뿌린다
        p = A[F] + (B[F] - A[F]) * u_[:, None] + (C[F] - A[F]) * v_[:, None]; w3 = np.stack([1 - u_ - v_, u_, v_], 1)[..., None]; uv_ = (np.asarray(U_(F)) * w3).sum(1); cl = np.zeros((len(F), 3), 'f4'); al_ = np.ones(len(F), 'f4')
        for j, (_, tx_) in enumerate(mats):
            z_ = M[F] == j; dd = [x for x in tx_ if 'diff' in x]; aa_ = [x for x in tx_ if 'alpha' in x]
            if not z_.any() or not dd: continue
            xx = ((uv_[z_, 0] % 1) * 1023).astype(int); yy = ((1 - uv_[z_, 1] % 1) * 1023).astype(int); cl[z_] = pic_(dd[0])[yy, xx]
            if aa_: al_[z_] = pic_(aa_[0], 'L')[yy, xx]
        if not fir: w_ = cl.min(1) > .30; cl[w_] = cl[~w_].mean(0) # 하얀 잎맥 조각
        if not fir: al_ = np.where(al_ > .78, 1, 0) # 잎 그림 가장자리의 흰 테를 버린다
        d = p - o; cc, _, aa = paint(p, cl * (.62 + .38 * np.clip(((d @ n) / R + 1) / 1.5, 0, 1))[:, None], cl, al_, d @ rt, d @ up, d @ n, (ex * 2, ex * 2), TILE, TILE, 2); aa = np.clip(aa * (2.4 if fir else 1.25), 0, 1)
        tx, ty = slot % NX, slot // NX; e = np.ones((TILE, TILE)); e[:4] = e[-4:] = 0; e[:, :4] = e[:, -4:] = 0; aa = aa * e; sheet[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE, :3] = grow(cc, aa, 20); sheet[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE, 3] = aa; tiles.append((R, tx, ty, aa.mean()))
    print(' 잔가지 크기', round(med, 2), '사진', len(tiles), '채움', np.mean([t[3] for t in tiles]).round(2))
    for c in ok:
        o, R, out, _, _ = G[c]; near = np.argsort([abs(t[0] - R) for t in tiles])[:12]
        for way in (0, 1):
            t = tiles[near[r.integers(len(near))]]; turn = (r.uniform(-.5, .5) if way == 0 else r.uniform(1.0, 2.1)) if not fir else (r.uniform(-.35, .35) if way == 0 else r.choice([-1, 1]) * r.uniform(.6, 1.0)); rt, up, n = frame(un(out + r.normal(0, .16, 3)), turn, r.uniform(-.3, .3)); ex = np.clip(R, .6 * med, 1.7 * med) * 1.36 * r.uniform(.98, 1.14) * (1.08 if fir else 1); flip = r.choice([-1, 1])
            cards.append([*(o + out * R * .08), *(rt * ex * flip), *(up * ex), t[1] / NX, t[2] / NR, 1 / NX, 1 / NR])
    if os.environ.get('NEAR'): B = dict(np.load(SRC + name + '_b.npz')); B['sheet'] = sheet; B['cards'] = np.array(cards); np.savez(SRC + name + '_c.npz', **B); Image.fromarray((np.clip(sheet, 0, 1) * 255).astype('u1')).save(SRC + name + '_s.png'); print(name, len(cards)); return # 가까운 나무만 다시
    # 먼 사진: 여덟 방향
    W = np.percentile(np.abs(pos[:, [0, 2]]), 99.7) * 2.1; views = np.zeros((VH * 2, VW * 4, 4), 'f4'); vn = np.zeros((VH * 2, VW * 4, 3), 'f4'); soft = pos - mid; soft = soft / (np.linalg.norm(soft, axis=1, keepdims=True) + 1e-6); soft = np.where(trp[:, None], nrm, soft * .85 + nrm * np.sign((nrm * soft).sum(1))[:, None] * .4 + [0, .3, 0]); soft /= np.linalg.norm(soft, axis=1, keepdims=True); hh = tall * 1.02
    for q in range(8):
        g_ = q * np.pi / 4; n = np.array([np.sin(g_), 0, np.cos(g_)]); rt = np.array([np.cos(g_), 0, -np.sin(g_)]); nn = np.where(trp[:, None] & ((nrm @ n) < 0)[:, None], -nrm, soft); nn = np.stack([nn @ rt, nn[:, 1], nn @ n], 1)
        cc, cn, aa = paint(pos, col * shade[:, None], nn, alp, pos @ rt, pos[:, 1] - hh / 2, pos @ n, (W, hh), VW, VH, 2); X, Y = q % 4 * VW, q // 4 * VH; views[Y:Y + VH, X:X + VW, :3] = grow(cc, aa, 16); views[Y:Y + VH, X:X + VW, 3] = aa; vn[Y:Y + VH, X:X + VW] = grow(cn, aa, 16) * .5 + .5
    np.savez(SRC + name + '_b.npz', V=V, VN=VN, J=J, cards=np.array(cards), sheet=sheet, views=views, vn=vn, mid=mid, rad=rad, W=W, H=hh, fir=fir); Image.fromarray((np.clip(sheet, 0, 1) * 255).astype('u1')).save(SRC + name + '_s.png'); Image.fromarray((np.clip(views, 0, 1) * 255).astype('u1')).save(SRC + name + '_v.png'); print(name, 'W', W, 'mid', mid, 'rad', rad, slot)
def atlas():
    B = [np.load(SRC + k + ('_c' if os.path.exists(SRC + k + '_c.npz') else '_b') + '.npz') for k in ORDER]; f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype('u1'))
    f(np.concatenate([b['sheet'] for b in B])).save(DST + 'cards.webp', quality=90, method=4, exact=True); f(np.concatenate([b['views'] for b in B])).save(DST + 'far.webp', quality=92, method=4, exact=True); f(np.concatenate([b['vn'] for b in B])).save(DST + 'far_n.webp', quality=92, method=4)
    json.dump({k: dict(V=b['V'].round(3).ravel().tolist(), N=b['VN'].round(3).ravel().tolist(), I=b['J'].ravel().tolist(), cards=b['cards'].round(4).tolist(), mid=b['mid'].tolist(), rad=float(b['rad']), W=float(b['W']), H=float(b['H']), fir=int(b['fir'])) for k, b in zip(ORDER, B)}, open(SRC + 'trees.json', 'w'))
def trunk(name): # 줄기만 다시
    z = np.load(SRC + name + '.npz'); mats = json.loads(str(z['mats'])); P = z['P'] * (KIND[name][2] / z['P'][:, 1].max()); b = P[P[:, 1] < KIND[name][2] * .04]; P[:, [0, 2]] -= b[:, [0, 2]].mean(0); isT = np.array([bool(re.search(KIND[name][0], m)) and 'dead' not in m for m, _ in mats])
    for e in ('_b', '_c'):
        if not os.path.exists(SRC + name + e + '.npz'): continue
        B = dict(np.load(SRC + name + e + '.npz')); B['V'], B['VN'], B['J'] = pole(P[z['T'][isT[z['M']]]].reshape(-1, 3), KIND[name][2]); np.savez(SRC + name + e + '.npz', **B)
if __name__ == '__main__':
    for k in sys.argv[1:]: atlas() if k == 'atlas' else trunk(k[1:]) if k[0] == '-' else bake(k)
