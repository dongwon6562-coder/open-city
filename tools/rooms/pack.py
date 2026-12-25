"""꺼낸 가구($PH/furn/*.npz)의 재질을 1024 그림 여러 장에 모아 담고 모양을 묶는다.
실행: python3 tools/rooms/pack.py → assets/rooms/furn_c.webp(색+오림), furn_n.webp(노멀 RG, 거칠기 B, 금속 A), $PH/furn/pack.json과 pack.bin → pack.gd가 .res로
방 표면 16가지는 surf_c.webp, surf_n.webp ($PH/t의 1k)"""
import sys, os, json
sys.path.insert(0, os.environ.get('BPY', '/tmp/bpyenv')); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from PIL import Image
from items import ITEMS
Image.MAX_IMAGE_PIXELS = None
PH = os.environ.get('PH', '/tmp/ph'); OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/rooms'); S = 1024; COLS = 4
CUT = ('leaves', 'label', 'sofa_03_op', 'decorative_book'); GLASS = {('till', 2), ('clock', 1), ('sconce', 1)}; NONE = {'banana', 'wine'}
_c = {}
def load(p, gray=False):
    """그림 -> uint8 HxWx3 (EXR은 블렌더로)"""
    k = (p, gray)
    if k in _c: return _c[k]
    if p.lower().endswith('.exr'):
        im = bpy.data.images.load(p); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w * h * im.channels, 'f4'); im.pixels.foreach_get(a); ch = im.channels; a = a.reshape(h, w, ch)[::-1]; a = np.repeat(a[..., :1], 3, 2) if ch < 3 else a[..., :3]; a = (a.clip(0, 1) * 255 + .5).astype('u1'); bpy.data.images.remove(im)
    else:
        i = Image.open(p); a = np.asarray(i.convert('I') if i.mode.startswith('I') else i.convert('RGB')); 
        if a.ndim == 2: a = np.repeat((a / (257 if a.max() > 255 else 1)).astype('u1')[..., None], 3, 2)
    a = a[..., :1] if gray else a
    if len(_c) > 24: _c.clear()
    _c[k] = a; return a
def fit(a, n): return np.asarray(Image.fromarray(a.squeeze()).resize((n, n), Image.LANCZOS)).reshape(n, n, -1)
def maps(m, n):
    c = fit(load(m['c']), n) if 'c' in m else np.tile((np.array(m.get('base', [.5] * 3)) ** (1 / 2.2) * 255).clip(0, 255).astype('u1'), (n, n, 1))
    o = fit(load(m['o'], True), n) if 'o' in m and any(k in os.path.basename(m['o']) for k in CUT) else np.full((n, n, 1), 255, 'u1')
    nn = fit(load(m['n']), n)[..., :2] if 'n' in m else np.full((n, n, 2), 128, 'u1')
    r = fit(load(m['r'], True), n) if 'r' in m else np.full((n, n, 1), 150, 'u1'); me = fit(load(m['m'], True), n) if 'm' in m else np.zeros((n, n, 1), 'u1')
    return np.dstack([c, o]), np.dstack([nn, r, 255 - me]) # 금속은 뒤집어 담는다 (투명한 곳의 색이 지워지지 않게)
def half(a): return ((a[::2, ::2].astype('u2') + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2] + 2) // 4).astype('u1') # 노멀은 반 크기면 충분하다
def furn():
    its = {}; cells = []
    for k in ITEMS:
        z = np.load(f'{PH}/furn/{k}.npz'); mats = json.loads(str(z['mats'])); P = z['P'].reshape(-1, 3, 3); N = z['N'].reshape(-1, 3, 3); U = z['U'].reshape(-1, 3, 2).copy(); M = z['M'].clip(0, len(mats) - 1)
        drop = [i for i, m in enumerate(mats) if (k, i) in GLASS or k in NONE and 'c' not in m]; ok = ~np.isin(M, drop); P, N, U, M = P[ok], N[ok], U[ok], M[ok]
        U -= np.floor(U.min(1, keepdims=True) + 1e-4); key = {}; L = np.zeros(len(M), int)
        for i in sorted(set(M)):
            s = M == i; j = json.dumps(mats[i], sort_keys=True); area = np.linalg.norm(np.cross(P[s][:, 1] - P[s][:, 0], P[s][:, 2] - P[s][:, 0]), axis=1).sum() / 2; e = U[s]; ea, eb = e[:, 1] - e[:, 0], e[:, 2] - e[:, 0]; ua = abs(ea[:, 0] * eb[:, 1] - ea[:, 1] * eb[:, 0]).sum() / 2; rep = max(1.0, min(4.0, float(e.max())))
            if j not in key: key[j] = len(cells); cells.append(dict(k=k, m=mats[i], d=0, rep=1.0))
            c = cells[key[j]]; c['d'] = max(c['d'], (area / max(ua, .02)) ** .5); c['rep'] = max(c['rep'], rep if rep > 1.06 else 1.0); L[s] = key[j]
        its[k] = [P, N, U, L]
    for c in cells: c['n'] = int(np.clip(2 ** round(np.log2(c['d'] * c['rep'] * 300)), 32, 512))
    order = sorted(range(len(cells)), key=lambda i: -cells[i]['n']); at = 0
    for i in order: # 큰 것부터 네모를 채우면 빈틈이 없다 (지그재그 순서)
        c = cells[i]; q = c['n'] // 32; idx = at; at += q * q; pg, r = divmod(idx, (S // 32) ** 2); x = y = 0
        for b in range(10): x |= (r >> (2 * b) & 1) << b; y |= (r >> (2 * b + 1) & 1) << b
        c.update(pg=pg, x=x * 32, y=y * 32)
    own = -(-at // (S // 32) ** 2); pages = own + 2; rows = -(-pages // COLS); print('재질', len(cells), '장', pages, {n: sum(c['n'] == n for c in cells) for n in (32, 64, 128, 256, 512)})
    A = np.zeros((rows * S, COLS * S, 4), 'u1'); B = np.zeros_like(A); A[..., 3] = 255; B[:] = (128, 128, 180, 255)
    for i in sorted(range(len(cells)), key=lambda i: cells[i]['m'].get('c', '')):
        c = cells[i]; n = c['n']; pad = max(1, n // 64); inn = n - 2 * pad; a, b = maps(c['m'], max(32, int(inn / c['rep']) if c['rep'] > 1 else inn)); t = a.shape[0]; ix = (np.arange(n) - pad) % t if c['rep'] > 1 else np.arange(n).clip(pad, pad + inn - 1) - pad
        X = c['pg'] % COLS * S + c['x']; Y = c['pg'] // COLS * S + c['y']; A[Y:Y + n, X:X + n] = a[np.ix_(ix, ix)]; B[Y:Y + n, X:X + n] = b[np.ix_(ix, ix)]; c['pad'] = pad; c['t'] = t
    import labels
    for q, im in enumerate(labels.pages()): X = (own + q) % COLS * S; Y = (own + q) // COLS * S; A[Y:Y + S, X:X + S, :3] = np.asarray(im); B[Y:Y + S, X:X + S] = (128, 128, 110, 255)
    print('그림 장', own, own + 1); os.makedirs(OUT, exist_ok=True); Image.fromarray(A).save(OUT + '/furn_c.webp', quality=90, method=4, exact=True); Image.fromarray(half(B)).save(OUT + '/furn_n.webp', quality=92, method=4, exact=True)
    info = {}; blob = b''
    for k, (P, N, U, L) in its.items():
        V = np.zeros_like(U); pg = np.zeros(len(L))
        for i in set(L): s = L == i; c = cells[i]; V[s, :, 0] = (c['x'] + c['pad'] + U[s, :, 0].clip(0, c['rep']) * c['t']) / S; v = U[s, :, 1]; V[s, :, 1] = (c['y'] + c['pad'] + (np.ceil(c['rep']) - v if c['rep'] > 1 else 1 - v.clip(0, 1)) * c['t']) / S; pg[s] = c['pg']
        e1 = P[:, 1] - P[:, 0]; e2 = P[:, 2] - P[:, 0]; d1 = V[:, 1] - V[:, 0]; d2 = V[:, 2] - V[:, 0]; r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; sg = np.where(r < 0, -1.0, 1.0); T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * sg[:, None]; T = np.repeat(T[:, None], 3, 1).reshape(-1, 3)
        F = np.hstack([P.reshape(-1, 3), N.reshape(-1, 3), V.reshape(-1, 2), np.repeat(pg, 3)[:, None], np.repeat(-sg, 3)[:, None]]); q = np.round(F * np.array([2000] * 3 + [30] * 3 + [4096] * 2 + [1, 1])).astype('i8'); _, fi, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); G = F[fi]; TT = np.zeros((len(fi), 3)); np.add.at(TT, inv, T); n = G[:, 3:6]; TT -= n * (TT * n).sum(1, keepdims=True); TT /= np.linalg.norm(TT, axis=1, keepdims=True) + 1e-9
        out = np.hstack([G, TT]).astype('<f4'); ind = inv.reshape(-1, 3)[:, [0, 2, 1]].astype('<i4'); info[k] = dict(o=len(blob), v=len(out), t=ind.size, lo=P.min((0, 1)).round(3).tolist(), hi=P.max((0, 1)).round(3).tolist()); blob += out.tobytes() + ind.tobytes()
    open(PH + '/furn/pack.bin', 'wb').write(blob); json.dump(info, open(PH + '/furn/pack.json', 'w')); print('점', sum(i['v'] for i in info.values()), '삼각형', sum(i['t'] for i in info.values()) // 3, len(blob) // 1024, 'KB')
SURF = 'laminate_floor_02 rectangular_parquet dark_wooden_planks dark_wood interior_tiles square_tiles floor_tiles_06 terrazzo_tiles marble_01 dirty_carpet concrete_floor_02 painted_plaster_wall painted_brick wood_cabinet_worn_long poly_wool_herringbone brown_leather'.split()
def surf():
    import glob
    A = np.zeros((4 * 1024, 4 * 1024, 4), 'u1'); B = A.copy()
    for i, k in enumerate(SURF):
        g = lambda s: (glob.glob(f'{PH}/t/{k}_{s}.*') or [None])[0]; c = fit(load(g('c')), 1024); n = fit(load(g('n')), 1024)[..., :2]; r = fit(load(g('r'), True), 1024) if g('r') else fit(load(g('a')), 1024)[..., 1:2]; ao = fit(load(g('a')), 1024)[..., :1] if g('a') else np.full((1024, 1024, 1), 255, 'u1'); print(i, k, (c / 255.0).mean((0, 1)).round(3), 'rough', round(r.mean() / 255, 2), 'a' if g('a') else '-')
        lin = (c / 255.0) ** 2.2; m = lin.mean((0, 1)); c = ((lin / m * .4).clip(0, 1) ** (1 / 2.2) * 255 + .5).astype('u1') # 평균을 .4로 맞춰 색은 방이 정한다
        Y, X = i // 4 * 1024, i % 4 * 1024; A[Y:Y + 1024, X:X + 1024] = np.dstack([c, np.full((1024, 1024, 1), 255, 'u1')]); B[Y:Y + 1024, X:X + 1024] = np.dstack([n, r, ao])
    Image.fromarray(A[..., :3]).save(OUT + '/surf_c.webp', quality=84, method=4); B[..., 3] = B[..., 3].clip(8, 255); Image.fromarray(half(B)).save(OUT + '/surf_n.webp', quality=78, method=4, exact=True)
for f in sys.argv[1:] or ['furn', 'surf']: globals()[f]()
