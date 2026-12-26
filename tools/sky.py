"""구름 무늬(cloud.png)와 물결 무늬(wave.png)를 만든다. 둘 다 이음매가 없다.
실행: python3 tools/sky.py  (numpy, scipy, pillow)
cloud: R 뭉게구름, G 잔 결, B 높은 새털구름
wave: RG 물결의 기울기, B 높이, A 물거품 그물"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, map_coordinates
from materials import fbm, cells, ROOT, F

def norm(a, lo=1, hi=99):
    p, q = np.percentile(a, [lo, hi]); return np.clip((a - p) / (q - p), 0, 1)

def puffs(S, n, seed):
    """둥근 덩어리: 가장 가까운 점까지의 거리를 뒤집은 것"""
    d = cells(S, n, seed); d = d[0] if isinstance(d, tuple) else d
    if d.ndim == 3: d = d[..., 0]
    return 1 - norm(d, 0, 99.5)

def cloud(S=1024):
    base = norm(fbm(S, 11, 1.75, 2)); b = sum(puffs(S, n, 20 + i) * w for i, (n, w) in enumerate([(60, .5), (300, .28), (1400, .15), (6000, .07)]))
    r = norm(base * .68 + b * .42); g = norm(fbm(S, 12, 1.15, 12)) * .5 + puffs(S, 9000, 31) * .5
    y, x = np.mgrid[0:S, 0:S].astype(F); w = fbm(S, 13, 2.2, 1, 12) * 26; w2 = fbm(S, 14, 2.2, 1, 12) * 26 # 바람에 길게 끌린 새털구름
    s = fbm(S, 15, 1.1, 4); s = blur(s, (1.2, 22), mode='wrap'); s = map_coordinates(s, [(y + w) % S, (x + w2) % S], order=1, mode='wrap')
    c = norm(s) * norm(fbm(S, 16, 2.0, 1), 25, 95)
    return np.stack([r, g, c], -1)

def wave(S=512, L=48.0, wind=6.5):
    """바람이 만든 물결(필립스 스펙트럼)을 거꾸로 푼 것. 한 장이 L미터"""
    r = np.random.default_rng(5); kx = np.fft.fftfreq(S)[None] * S * 2 * np.pi / L; ky = np.fft.fftfreq(S)[:, None] * S * 2 * np.pi / L; k = np.hypot(kx, ky); k[0, 0] = 1
    lw = wind ** 2 / 9.8; c = (kx * .8 + ky * .6) / k; P = np.exp(-1 / (k * lw) ** 2) / k ** 4 * (c ** 2 * .85 + .15) * np.where(c < 0, .35, 1) * np.exp(-(k * .05) ** 2); P[0, 0] = 0
    f = np.sqrt(P) * (r.standard_normal((S, S)) + 1j * r.standard_normal((S, S))); re = lambda q: np.fft.ifft2(q).real
    h = re(f); sx, sy = re(1j * kx * f), re(1j * ky * f); m = np.sqrt((sx ** 2 + sy ** 2).mean()); n = np.stack([sx, sy], -1) / m * .19
    d = puffs(S, 260, 41); d2 = puffs(S, 1500, 42); q = fbm(S, 43, 1.6, 3) * .5 + .5 # 거품은 그물처럼 얽힌다
    foam = np.clip(norm(1 - d) ** 3 * .8 + norm(1 - d2) ** 3 * .5, 0, 1) * np.clip(q, .2, 1)
    return np.dstack([np.clip(n * .5 + .5, 0, 1), norm(h), norm(foam)])

if __name__ == "__main__":
    for name, a in [("cloud", cloud()), ("wave", wave())]:
        Image.fromarray((a * 255 + .5).astype(np.uint8)).save(f"{ROOT}/assets/tex/{name}.png"); print(name, a.mean((0, 1)).round(3), a.std((0, 1)).round(3))
