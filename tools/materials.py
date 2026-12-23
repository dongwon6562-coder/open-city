"""벽, 길, 인도, 풀의 재질을 높이부터 계산한다: 높이 -> 노멀, 틈의 그늘, 거칠기, 색.
실행: node tools/bake.mjs && python3 tools/materials.py  (numpy, scipy, pillow)"""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, zoom
from scipy.spatial import cKDTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = np.float32

def fbm(S, seed, beta=1.6, lo=1, hi=None):
    """이음매 없는 구름 모양 잡음, 평균 0 표준편차 1"""
    r = np.random.default_rng(seed); f = np.fft.rfft2(r.standard_normal((S, S)).astype(F))
    k = np.hypot(np.fft.fftfreq(S)[:, None] * S, np.fft.rfftfreq(S)[None] * S); k[0, 0] = 1
    a = k ** -beta; a[k < lo] = 0; a[0, 0] = 0
    if hi: a[k > hi] = 0
    n = np.fft.irfft2(f * a, (S, S)).astype(F); return n / n.std()

def cells(S, n, seed, warp=None, k=2):
    """둥근 알갱이나 갈라진 칸: 가까운 점까지 거리와 번호"""
    r = np.random.default_rng(seed); p = r.random((n, 2)) * S; y, x = np.mgrid[0:S, 0:S].astype(F)
    if warp is not None: y = y + warp[0]; x = x + warp[1]
    d, i = cKDTree(p, boxsize=S).query(np.stack([y % S, x % S], -1).reshape(-1, 2), k=k, workers=-1)
    return d.reshape(S, S, k).astype(F), i.reshape(S, S, k)

def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], F) / 255

def normal(h, k):
    dx = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([dx, dy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5

def cavity(h, r, k):
    """주변보다 낮은 곳은 빛이 덜 든다"""
    return np.clip(1 - np.maximum(blur(h, r, mode='wrap') - h, 0) * k, .25, 1)

def save(name, a): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{ROOT}/assets/tex/{name}.png')
def load(name): return np.asarray(Image.open(f'{ROOT}/tools/raw/{name}.png').convert('RGB')).astype(F) / 255

def asphalt():
    S = 2048; d, i = cells(S, 260000, 1); r = np.random.default_rng(2)
    tone = r.random(260000).astype(F)[i[..., 0]]; size = r.random(260000).astype(F)[i[..., 0]]
    stone = step(3.0, .6, d[..., 0]) * step(.25, .6, size); big = fbm(S, 3, 1.5, 2, 60); fine = fbm(S, 4, .9)
    worn = step(-.6, 1.4, big); h = stone * mix(.55, .3, worn) + fine * .06
    w = (fbm(S, 5, 1.7, 3) * 26, fbm(S, 6, 1.7, 3) * 26); c, _ = cells(S, 26, 7, w); e = c[..., 1] - c[..., 0]
    where = step(.2, 1.0, fbm(S, 8, 1.8, 1, 12)); crack = step(3.4, .8, e + np.abs(fine) * .5) * where; near = step(26, 0, e) * where
    h = h - crack * 1.3
    base = mix(rgb('#5a5a5a'), rgb('#686765'), worn[..., None]); col = base * (1 + (tone - .5)[..., None] * stone[..., None] * .75 + fine[..., None] * .05)
    col = mix(col, rgb('#3a3936'), (near * .35)[..., None]); col = col * (1 - crack * .72)[..., None]
    oil = step(1.1, 2.2, fbm(S, 9, 1.9, 4, 40)); col = col * (1 - oil * .2)[..., None]
    rough = np.clip(.86 - stone * .1 * worn + crack * .1 - oil * .34, .2, 1)
    # 메운 자국: 네모나게 새로 덮은 곳
    for q in range(3):
        x, y, a, b = r.integers(200, 1500), r.integers(200, 1500), r.integers(180, 420), r.integers(140, 380); m = np.zeros((S, S), F); m[y:y + b, x:x + a] = 1; ed = np.clip(blur(m, 2) * 2 - np.abs(blur(m, 6) - .5) * 0, 0, 1); rim = np.clip(1 - np.abs(blur(m, 3) - .5) * 5, 0, 1)
        col = mix(col, col * .86, ed[..., None] * .9); col = col * (1 - rim * .3)[..., None]; h = h + ed * .12 - rim * .5
    save('asphalt', col * cavity(h, 2.2, 1.0)[..., None]); save('asphalt_n', normal(h, 1.15)); save('asphalt_r', np.repeat(rough[..., None], 3, -1)[::2, ::2])

def pave():
    """미국식 콘크리트 인도: 1.3m 판, 쇠솔 자국, 줄눈, 금, 껌 자국"""
    S = 1024; N = 3; B = S / N; r = np.random.default_rng(12); y, x = np.mgrid[0:S, 0:S].astype(F); cy, cx = np.minimum(y // B, 2).astype(int), np.minimum(x // B, 2).astype(int)
    w = fbm(S, 13, 1.6, 6) * .7; u = np.minimum(x % B, B - x % B) + w * .5; v = np.minimum(y % B, B - y % B) + w * .5; e = np.minimum(u, v)
    body = step(1.6, 4.6, e); edge = step(22, 18, e) * body; per = lambda s: r.random((N, N)).astype(F)[cy, cx] * s
    tone = per(1); tilt = ((x % B) / B - .5) * (per(1) - .5) * 2 + ((y % B) / B - .5) * (per(1) - .5) * 2
    d, i = cells(S, 90000, 14); grain = r.random(90000).astype(F)[i[..., 0]]; fine = fbm(S, 15, .8); big = fbm(S, 16, 1.7, 1, 16); mid = fbm(S, 19, 1.4, 4, 60)
    broom = blur(r.standard_normal((S, S)).astype(F), (0, 26), mode='wrap'); broom = broom / broom.std() * (1 - edge) # 쇠솔로 쓴 결, 가장자리는 매끈하다
    wx, wy = fbm(S, 23, 1.8, 3) * 16, fbm(S, 24, 1.8, 3) * 16; dc, _ = cells(S, 9, 25, (wy, wx)); has = (r.random((N, N)) < .34)[cy, cx]; crack = step(2.4, .6, dc[..., 1] - dc[..., 0]) * has
    pit = step(2.1, 2.9, fbm(S, 18, .7, 20)); h = body * (.8 + tilt * .12) + broom * .03 + fine * .02 + grain * .03 * body - pit * .15 * body - crack * .4
    col = mix(rgb('#a5a197'), rgb('#bdb8ab'), tone[..., None]) * (1 + (grain - .5)[..., None] * .16 + (fine * .025 + broom * .022 + mid * .03)[..., None]); col = col * (1 + edge * .05)[..., None]
    col = mix(rgb('#5f5a4d') * (1 + fine * .12)[..., None], col, body[..., None]); col = mix(col, rgb('#4a463d'), crack[..., None] * .75)
    moss = step(.9, 1.8, big) * (1 - body); col = mix(col, rgb('#55602f'), moss[..., None] * .7)
    grime = step(-.2, 1.8, big); col = col * (1 - grime * .16)[..., None]; gum = np.zeros((S, S), F)
    for _ in range(38): a, b, t = r.integers(0, S), r.integers(0, S), 3 + r.random() * 4; gum = np.maximum(gum, step(t, t - 1.6, np.hypot((x - a) * (.8 + r.random() * .5), y - b)))
    col = mix(col, rgb('#3d3a34'), gum[..., None] * .5)
    save('pave', col * cavity(h, 4, .55)[..., None]); save('pave_n', normal(h, 2.2)); save('pave_r', np.repeat(np.clip(.72 + (1 - body) * .22 + grain * .1 - grime * .1, 0, 1)[..., None], 3, -1)[::2, ::2])

def grass():
    S = 1024; r = np.random.default_rng(21); h = np.zeros((S, S), F); col = np.zeros((S, S, 3), F) + rgb('#5b6340'); clump = fbm(S, 22, 1.5, 2, 40)
    for layer in range(5): # 겹겹이 자란 잎
        n = 15000; px = r.integers(0, S, n); py = r.integers(0, S, n); a = r.random(n) * 6.283; L = r.integers(9, 24, n); t = r.random(n)
        for s in range(24):
            on = s < L; bend = a + s * .035 * (t - .5) * 4; X = (px + np.cos(bend) * s).astype(int) % S; Y = (py + np.sin(bend) * s).astype(int) % S; X, Y = X[on], Y[on]
            c = mix(rgb('#74803f'), rgb('#dbe0a4'), (t * .6 + .4 * s / 24)[:, None]) * (.55 + .11 * layer); dry = (t > .93)[:, None]; c = np.where(dry, c * np.array([1.2, 1.02, .8], F), c)
            for o in (0, 1): col[Y, (X + o) % S] = c[on]; h[Y, (X + o) % S] = layer * .16 + s / 24 * .25
    col = col * (1 + clump * .09)[..., None]; k = .93 / np.quantile(col[..., 1], .97); save('grass', np.clip(col * k, 0, 1) * cavity(h, 4, .8)[..., None]); save('grass_n', normal(h, 1.2))

def wall(kind, seed):
    """창 그림 위에 벽 재질을 입힌다. 창은 거칠기가 낮은 곳"""
    m = load(kind); H = load(kind + '_h')[..., 0]; R = load(kind + '_r')[..., 0]; S = m.shape[0]
    if R.shape[0] != S: R = zoom(R, S / R.shape[0], order=1)
    flat = step(.04, .015, np.abs(H - .627)) * step(.8, .88, R); y, x = np.mgrid[0:S, 0:S]; r = np.random.default_rng(seed); fine = fbm(S, seed, .85); big = fbm(S, seed + 1, 1.7, 1, 14); mid = fbm(S, seed + 2, 1.4, 8, 160); d = np.zeros((S, S), F); t = np.ones((S, S, 3), F)
    if kind == 'brick':
        bh, bw = 8, 32; row = y // bh; xx = (x + (row % 2) * bw // 2) % S; idx = xx // bw; e = np.minimum(np.minimum(y % bh, bh - 1 - y % bh) * 1.0, np.minimum(xx % bw, bw - 1 - xx % bw) * .8); face = step(-.2, 1.3, e + fine * .15)
        v = r.random((S // bh, S // bw)).astype(F)[row, idx]; v2 = r.random((S // bh, S // bw)).astype(F)[row, idx]
        brickc = mix(rgb('#a9765c'), rgb('#e0b196'), v[..., None]) * np.where(v2 > .9, .62, 1.0)[..., None]; t = mix(rgb('#a59d92'), brickc, face[..., None]) * (1 + fine * .06 + mid * .05)[..., None]; d = face * (.2 + v2 * .06) + fine * .02
        base = np.ones(3, F)
        m = mix(m, m / np.maximum(rgb('#e2d3c4'), .1) * t * 1.06, flat[..., None])
    else:
        if kind == 'office': # 판석: 이음매와 돌결
            P = 128; e = np.minimum(np.minimum(x % P, P - 1 - x % P), np.minimum(y % (P // 2), P // 2 - 1 - y % (P // 2))).astype(F); seam = step(2.6, .6, e); v = r.random((S * 2 // P, S // P)).astype(F)[y // (P // 2), x // P]; d = (1 - seam) * .22 + fine * .02 + (v - .5) * .05; t = (1 + (v - .5) * .13 + mid * .035 + fine * .035 - seam * .36)[..., None] * np.ones(3, F)
        elif kind == 'deco': # 뿜칠한 콘크리트와 실금
            w = (fbm(S, seed + 5, 1.7, 3) * 30, fbm(S, seed + 6, 1.7, 3) * 30); c, _ = cells(S, 40, seed + 7, w); crack = step(2.2, .5, c[..., 1] - c[..., 0]) * step(.7, 1.3, big); d = fine * .05 + mid * .03 - crack * .2; t = (1 + fine * .035 + mid * .04 - crack * .3)[..., None] * np.ones(3, F)
        else: t = (1 + fine * .01)[..., None] * np.ones(3, F)
        m = mix(m, m * t, flat[..., None])
    # 빗물이 흘러내린 자국과 처마 밑 그늘은 벽 전체에
    run = fbm(S, seed + 3, 1.1, 6); run = blur(run, (90, 1.2), mode='wrap'); run /= run.std(); soot = step(.7, 2.4, run) * (.25 if kind != 'glass' else .08); m = m * (1 - soot * flat - step(.2, 2.2, big) * .1 * flat)[..., None]
    H = H + d * flat * .55; m = m * mix(1, cavity(H, 9, 1.0), .75)[..., None]
    save(kind, m); save(kind + '_n', normal(H, 3.0)); save(kind + '_r', np.repeat(np.clip(R - flat * (.06 + mid * .03), 0, 1)[..., None], 3, -1)[::2, ::2])

def shop():
    """가게 앞면: 닳은 칠, 먼지, 셔터 골"""
    m = load('shop'); R = np.asarray(Image.open(f'{ROOT}/tools/raw/shop_r.png').convert('L')).astype(F) / 255; H, W = m.shape[:2]; R = zoom(R, (H / R.shape[0], W / R.shape[1]), order=1); solid = step(.5, .8, R)
    n = lambda s, b, lo: np.concatenate([fbm(H, s + k, b, lo) for k in range(W // H)], 1); fine = n(80, .9, 2); mid = n(100, 1.5, 3); run = blur(n(120, 1.1, 4), (40, 1), mode='wrap'); run /= run.std(); y = np.linspace(0, 1, H, dtype=F)[:, None]
    lum = m.mean(-1); wear = step(1.3, 2.2, mid + fine * .5) * solid; foot = step(.8, 1.0, y + mid * .03) * solid
    c = m * (1 + fine * .03 * solid + mid * .05 * solid)[..., None]; c = mix(c, rgb('#9c968a'), wear[..., None] * .3); c = c * (1 - step(.6, 2.4, run) * .2 * solid)[..., None]; c = mix(c, rgb('#5d5548'), foot[..., None] * .42)
    save('shop', c); save('shop_n', normal(blur(lum, .7) * solid * .5 + fine * .015 * solid, 2.2)); save('shop_r', np.repeat(np.clip(R - wear * .12 + fine * .02, 0, 1)[..., None], 3, -1)[::2, ::2])

def concrete():
    S = 1024; fine = fbm(S, 90, .8); big = fbm(S, 91, 1.7, 1, 24); mid = fbm(S, 92, 1.3, 10); pit = step(2.0, 2.8, fbm(S, 93, .8, 30))
    save('conc', np.clip(.9 + fine * .022 + big * .028 + mid * .022 - pit * .16, 0, 1)[..., None] * np.array([1, .99, .97], F))

def weave():
    """옷감: 실의 결과 보풀, 넓은 얼룩"""
    S = 512; y, x = np.mgrid[0:S, 0:S].astype(F); t = np.sin(x / S * 2 * np.pi * 64) * .5 * np.sin(y / S * 2 * np.pi * 64); save('weave', np.repeat(np.clip(.52 + t * .16 + fbm(S, 95, .8) * .06 + fbm(S, 96, 1.6, 2, 30) * .09, 0, 1)[..., None], 3, -1))

def bark():
    S = 512; w = blur(fbm(S, 97, 1.2, 5), (14, 1), mode='wrap'); w /= w.std(); h = np.abs(w) ** .7 * .5 + fbm(S, 98, .9) * .04; save('bark', (rgb('#8a7a68') * (.62 + h[..., None] * .5)) * cavity(h, 4, .6)[..., None]); save('bark_n', normal(h, 3.0))

if __name__ == '__main__':
    jobs = {'shop': shop, 'concrete': concrete, 'weave': weave, 'bark': bark, 'asphalt': asphalt, 'pave': pave, 'grass': grass, 'glass': lambda: wall('glass', 40), 'office': lambda: wall('office', 50), 'brick': lambda: wall('brick', 60), 'deco': lambda: wall('deco', 70)}
    for k in sys.argv[1:] or jobs: jobs[k]()
