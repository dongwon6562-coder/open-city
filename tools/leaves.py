#!/usr/bin/env python3
"""나뭇잎, 솔잎, 풀 무늬를 그린다. python3 tools/leaves.py → assets/tex/leaf.png needle.png tuft.png
색은 회색에 가깝게 두고(나무마다 색을 곱함), 잎 하나하나의 명암과 잎맥만 넣는다"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'tex'); S = 3
def save(im, name, n):
    a = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(np.float32); al = a[..., 3]
    i = nd.distance_transform_edt(al < 200, return_distances=False, return_indices=True); rgb = a[..., :3][tuple(i)] # 투명한 곳에 이웃 잎 색을 번지게 해서 테두리가 검어지지 않게
    Image.fromarray(np.dstack([rgb, al]).clip(0, 255).astype(np.uint8)).save(f'{OUT}/{name}.png'); print(name, '덮은 넓이', (al > 110).mean().round(2))
def leaf(d, x, y, a, s, v, q):
    ca, sa = math.cos(a), math.sin(a); P = lambda u, w: (x + ca * u - sa * w, y + sa * u + ca * w); wd = s * q.uniform(.21, .29); bend = q.uniform(-.12, .12) * s
    up, dn = [], []
    for k in range(11):
        t = k / 10; w = wd * math.sin(math.pi * t ** .8) ** .9 * (1 + .10 * (k % 2)); b = bend * math.sin(math.pi * t); up.append(P(t * s, b - w)); dn.append(P(t * s, b + w))
    c = lambda k: (int(min(255, v * k * 1.0)), int(min(255, v * k)), int(min(255, v * k * .80)), 255); mid = [P(t / 10 * s, bend * math.sin(math.pi * t / 10)) for t in range(11)]
    d.polygon(up + mid[::-1], fill=c(1.08)); d.polygon(dn + mid[::-1], fill=c(.86)); d.line(mid, fill=c(1.28), width=S)
    for k in (3, 5, 7): d.line([mid[k], up[min(10, k + 2)]], fill=c(.98), width=1); d.line([mid[k], dn[min(10, k + 2)]], fill=c(.77), width=1)
def spray(n=512):
    q = random.Random(5); W = n * S; im = Image.new('RGBA', (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im); L = []
    def twig(x, y, a, ln, w, dep):
        step = 15 * S
        for i in range(int(ln * S / step)):
            X, Y = x + math.cos(a) * step, y + math.sin(a) * step; d.line([(x, y), (X, Y)], fill=(96, 78, 60, 255), width=max(2, int(w * S))); x, y = X, Y; a += q.uniform(-.17, .17); w *= .92
            if dep < 2 and i > 1 and q.random() < .30: twig(x, y, a + q.choice([-1, 1]) * q.uniform(.5, .95), ln * q.uniform(.38, .6), w * .7, dep + 1)
            if dep or i > 1:
                for sd in (-1, 1):
                    if q.random() < .74: L.append((x, y, a + sd * q.uniform(.5, 1.25), q.uniform(27, 40) * S))
        L.append((x, y, a, 40 * S))
    for a in (-1.57, -2.3, -.85, -3.0, -.15, 1.0, 2.2): twig(W / 2, W * .56, a, q.uniform(160, 195) * (1 if a < 0 else .85), 5, 0)
    q.shuffle(L)
    for i, (x, y, a, s) in enumerate(L): leaf(d, x, y, a, s, 105 + 120 * i / len(L) * q.uniform(.75, 1.1) + 10, q)
    save(im, 'leaf', n)
def needle(n=512):
    q = random.Random(9); W = n * S; im = Image.new('RGBA', (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    def twig(x, y, a, ln, dep):
        step = 5 * S; m = int(ln * S / step)
        for i in range(m):
            x += math.cos(a) * step; y += math.sin(a) * step; a += q.uniform(-.05, .05); t = i / m
            for sd in (-1, 1):
                for _ in range(2):
                    b = a + sd * q.uniform(.55, 1.0); r = q.uniform(17, 27) * S * (1 - t * .45); v = int(q.uniform(105, 235)); d.line([(x, y), (x + math.cos(b) * r, y + math.sin(b) * r)], fill=(int(v * .93), v, int(v * .9), 255), width=int(2.3 * S))
            if dep < 1 and i % 8 == 5 and t < .85:
                for sd in (-1, 1): twig(x, y, a + sd * q.uniform(.75, .95), ln * (.52 - t * .34), 1)
            d.line([(x, y), (x - math.cos(a) * step, y - math.sin(a) * step)], fill=(120, 96, 72, 255), width=3 * S)
    for a in (-1.57, -2.5, -.64, 2.6, .5): twig(W / 2, W * .62, a, 285 if a == -1.57 else 230, 0)
    save(im, 'needle', n)
def tuft(n=256):
    q = random.Random(3); W = n * S; im = Image.new('RGBA', (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im); B = sorted((q.random() for _ in range(64)))
    for k in B:
        x = W * (.08 + .84 * q.random()); h = W * q.uniform(.45, .97) * (1 - .5 * abs(x / W - .5)); lean = q.uniform(-.24, .24) * W; w = q.uniform(2.6, 5.0) * S; v = 110 + 125 * k; ls, rs = [], []
        for t in range(9): u = t / 8; cx = x + lean * u * u; y = W - h * u; ww = w * (1 - u ** 1.7) + .4; ls.append((cx - ww, y)); rs.append((cx + ww, y))
        for t in range(8):
            c = v * (.42 + .62 * t / 8); d.polygon([ls[t], rs[t], rs[t + 1], ls[t + 1]], fill=(int(c), int(c), int(c * .8), 255))
    save(im, 'tuft', n)
spray(); needle(); tuft()
