# 겨울 나무: 잎이 있던 자리 안에서 잔가지를 자라게 해(빈 곳을 향해 뻗는 가지) 가까운 잎판(cards)과 먼 사진(far)의 활엽수 칸을 벌거숭이로 그린다
# python3 tools/bare.py → assets/trees/cards_bare.webp(위 여덟 줄), far_bare.webp(위 네 줄)
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import cKDTree
from scipy.ndimage import label
def twigs(mask, seeds, rng, n, step, reach, kill, up=.10):
    ys, xs = np.nonzero(mask); pick = rng.choice(len(xs), min(n, len(xs)), replace=False); A = np.stack([xs[pick], ys[pick]], 1).astype(float) + rng.random((len(pick), 2))
    P = [np.array(s, float) for s in seeds]; par = [-1] * len(P)
    for it in range(260):
        if not len(A): break
        T = cKDTree(np.array(P)); d, i = T.query(A); ok = d < reach
        if not ok.any(): reach *= 1.5; continue
        pull = {}
        for a, k, dd in zip(A[ok], i[ok], d[ok]): pull.setdefault(k, np.zeros(2)); pull[k] += (a - P[k]) / max(dd, .01)
        new = 0
        for k, v in pull.items():
            v = v / (np.hypot(*v) + 1e-6) + rng.normal(0, .28, 2) + [0, -up]; q = P[k] + v / (np.hypot(*v) + 1e-6) * step
            P.append(q); par.append(k); new += 1
        d, _ = cKDTree(np.array(P)).query(A); A = A[d > kill]
        if len(P) > 5200: break
    w = np.zeros(len(P))
    kids = np.bincount([p for p in par if p >= 0], minlength=len(P))
    for k in range(len(P) - 1, -1, -1):
        if kids[k] == 0: w[k] = 1
        if par[k] >= 0: w[par[k]] += w[k]
    return P, par, w
def draw(size, P, par, w, lo, gain, ss=4):
    im = Image.new('L', (size[0] * ss, size[1] * ss)); sh = Image.new('L', im.size, 110); d = ImageDraw.Draw(im); e = ImageDraw.Draw(sh)
    for k, p in enumerate(par):
        if p < 0: continue
        t = (lo + gain * w[k] ** .42) * ss; a = tuple(P[p] * ss); b = tuple(P[k] * ss); d.line([a, b], 255, max(1, round(t))); e.line([a, b], int(np.clip(70 + 90 * ((P[k][0] * 7.3 + k * .61) % 1), 0, 255)), max(1, round(t)))
    return np.asarray(im.resize(size, Image.BOX)).astype('f4') / 255, np.asarray(sh.resize(size, Image.BOX)).astype('f4') / 255
def main():
    rng = np.random.default_rng(5); C = np.asarray(Image.open('assets/trees/cards.webp').convert('RGBA')).astype('f4') / 255; out = np.zeros((2048, 2048, 4), 'f4'); out[..., :3] = [.20, .165, .135]
    for r in range(8):
        for c in range(8):
            a = C[r * 256:r * 256 + 256, c * 256:c * 256 + 256, 3] > .4; m = np.asarray(Image.fromarray((a * 255).astype('u1')).filter(ImageFilter.GaussianBlur(7))) > 90; m[:5] = m[-5:] = False; m[:, :5] = m[:, -5:] = False
            if m.sum() < 900: m = a
            ys, xs = np.nonzero(m); s = [(xs.mean() + rng.normal(0, 14), min(ys.max() + 4, 250))]
            P, par, w = twigs(m, s, rng, 900, 4.2, 60, 6.2); al, sh = draw((256, 256), P, par, w, .72, .42)
            o = out[r * 256:r * 256 + 256, c * 256:c * 256 + 256]; o[..., 3] = al; o[..., :3] *= (.55 + 1.05 * sh)[..., None]
    Image.fromarray((np.clip(out, 0, 1) * 255).astype('u1')).save('assets/trees/cards_bare.webp', quality=88, exact=True)
    F = np.asarray(Image.open('assets/trees/far.webp').convert('RGBA')).astype('f4') / 255; out = np.zeros((1024, 1024, 4), 'f4')
    for r in range(4):
        for c in range(4):
            t = F[r * 256:r * 256 + 256, c * 256:c * 256 + 256]; a = t[..., 3] > .4; lin = t[..., :3] ** 2.2; leaf = (lin[..., 1] > lin[..., 0] * .98) & a; wood = a & ~leaf; low = np.zeros_like(a); low[204 if r > 1 else 190:] = True; yy, xx = np.indices(a.shape); mid = xx[a & low].mean(); low &= abs(xx - mid) < (46 if r > 1 else 30); wood |= a & low; leaf &= ~wood
            lb, n = label(wood); big = np.bincount(lb.ravel()); big[0] = 0; wood = lb == big.argmax()
            leaf = np.asarray(Image.fromarray((leaf * 255).astype('u1')).filter(ImageFilter.MedianFilter(5))) > 0
            ys, xs = np.nonzero(wood); top = np.nonzero(leaf)[0].min(); sel = rng.choice(len(xs), 200); cut = ys.min() + (ys.max() - ys.min()) * .55; seeds = [(xs[k], ys[k]) for k in sel if ys[k] < cut]
            P, par, w = twigs(leaf, seeds, rng, 1100, 2.4, 60, 3.2); al, sh = draw((256, 256), P, par, w, .36, .24)
            o = out[r * 256:r * 256 + 256, c * 256:c * 256 + 256]; col = np.array([.20, .165, .135]) * (.55 + 1.05 * sh)[..., None]; k = wood * t[..., 3]; al = np.maximum(al * 1.25, k); o[..., :3] = np.where((k > .3)[..., None], t[..., :3], col); o[..., 3] = np.clip(al, 0, 1)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype('u1')).save('assets/trees/far_bare.webp', quality=88, exact=True)
main()
