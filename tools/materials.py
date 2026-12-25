"""콘크리트 얼룩, 옷감, 나무껍질 재질과 street.py가 함께 쓰는 계산 도구.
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

def concrete():
    S = 1024; fine = fbm(S, 90, .8); big = fbm(S, 91, 1.7, 1, 24); mid = fbm(S, 92, 1.3, 10); pit = step(2.0, 2.8, fbm(S, 93, .8, 30))
    save('conc', np.clip(.9 + fine * .022 + big * .028 + mid * .022 - pit * .16, 0, 1)[..., None] * np.array([1, .99, .97], F))

def weave():
    """옷감: 실의 결과 보풀, 넓은 얼룩"""
    S = 512; y, x = np.mgrid[0:S, 0:S].astype(F); t = np.sin(x / S * 2 * np.pi * 64) * .5 * np.sin(y / S * 2 * np.pi * 64); save('weave', np.repeat(np.clip(.52 + t * .16 + fbm(S, 95, .8) * .06 + fbm(S, 96, 1.6, 2, 30) * .09, 0, 1)[..., None], 3, -1))

def bark():
    S = 512; w = blur(fbm(S, 97, 1.2, 5), (14, 1), mode='wrap'); w /= w.std(); h = np.abs(w) ** .7 * .5 + fbm(S, 98, .9) * .04; save('bark', (rgb('#8a7a68') * (.62 + h[..., None] * .5)) * cavity(h, 4, .6)[..., None]); save('bark_n', normal(h, 3.0))

if __name__ == '__main__':
    jobs = {'concrete': concrete, 'weave': weave, 'bark': bark}
    for k in sys.argv[1:] or jobs: jobs[k]()
