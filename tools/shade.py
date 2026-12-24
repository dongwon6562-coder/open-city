#!/usr/bin/env python3
"""그늘 지도 2/2: 자리마다 하늘이 얼마나 보이는지 계산한다. python3 tools/shade.py 상자.json → assets/world/shade.bin
RGBA8 1201칸(2.5m): R 땅에서 보이는 하늘, G 땅 높이/0.5m, B 둘레 건물 꼭대기 높이/1m, A 떠 있는 길 밑(0)이면 어둡다"""
import json, sys, zlib, os
import numpy as np
from scipy import ndimage as nd
N = 1201; C = 2.5; R = 1500; D = json.load(open(sys.argv[1])); W = os.path.join(os.path.dirname(__file__), '..', 'assets', 'world')
raw = np.frombuffer(zlib.decompress(open(f'{W}/../../tools/city/height.bin', 'rb').read()), '<f4').reshape(781, 781); q = (np.arange(N) * C - R + 1950) / 5
G = nd.map_coordinates(raw, np.meshgrid(q, q, indexing='ij'), order=1).astype(np.float32); G = np.maximum(G, 0); H = G.copy(); S = np.zeros((N, N), bool)
def span(c, r): a = max(0, int((c - r + R) / C)); return a, min(N, int((c + r + R) / C) + 2)
for cx, cz, hx, hz, co, si, h, y0 in D['cols']:
    r = np.hypot(hx, hz) + 1; a, b = span(cx, r); c, d = span(cz, r)
    if a >= b or c >= d: continue
    X, Z = np.meshgrid(np.arange(a, b) * C - R - cx, np.arange(c, d) * C - R - cz); m = (abs(X * co - Z * si) < hx + .4) & (abs(X * si + Z * co) < hz + .4)
    if y0 - G[min(N - 1, int((cz + R) / C)), min(N - 1, int((cx + R) / C))] > 3: continue # 떠 있는 것
    H[c:d, a:b] = np.where(m, np.maximum(H[c:d, a:b], h), H[c:d, a:b]); S[c:d, a:b] |= m
vis = np.zeros((N, N), np.float32); top = np.zeros((N, N), np.float32); K = 16; ds = [2.5, 5, 7.5, 11, 15, 20, 27, 36, 48, 64, 90]; P = 40; HP = np.pad(H, P, mode='edge')
for k in range(K):
    a = (k + .5) / K * 2 * np.pi; t = np.zeros((N, N), np.float32); hi = G.copy()
    for d in ds:
        i, j = round(np.sin(a) * d / C), round(np.cos(a) * d / C); s = HP[P + i:P + i + N, P + j:P + j + N]; t = np.maximum(t, (s - G - 1) / d)
        if d <= 36: hi = np.maximum(hi, s)
    vis += 1 / (1 + t * t) / K; top += hi / K
under = np.ones((N, N), np.float32)
for hw, p, h in D['ways']:
    for (x0, z0), (x1, z1), h0, h1 in zip(p, p[1:], h, h[1:]):
        L = max(np.hypot(x1 - x0, z1 - z0), .01); a, b = span((x0 + x1) / 2, abs(x1 - x0) / 2 + hw + 3); c, d = span((z0 + z1) / 2, abs(z1 - z0) / 2 + hw + 3)
        if a >= b or c >= d: continue
        X, Z = np.meshgrid(np.arange(a, b) * C - R, np.arange(c, d) * C - R); u = ((X - x0) * (x1 - x0) + (Z - z0) * (z1 - z0)) / L; v = abs((X - x0) * (z1 - z0) - (Z - z0) * (x1 - x0)) / L
        gap = h0 + (h1 - h0) * np.clip(u / L, 0, 1) - G[c:d, a:b]; m = (u > -2) & (u < L + 2) & (v < hw) & (gap > 3); under[c:d, a:b] = np.where(m, np.minimum(under[c:d, a:b], np.clip(.25 + gap * .022, 0, .75)), under[c:d, a:b])
i = nd.distance_transform_edt(S, return_distances=False, return_indices=True); vis = np.maximum(vis[tuple(i)], .16); top = top[tuple(i)]
b = lambda x, s: nd.gaussian_filter(x, s)
o = np.stack([b(vis, .7) * 255, G * 2, b(top, 1.5), b(under, .6) * 255], -1).clip(0, 255).round().astype(np.uint8)
open(f'{W}/shade.bin', 'wb').write(zlib.compress(o.tobytes(), 9)); print('shade.bin', os.path.getsize(f'{W}/shade.bin') // 1024, 'KB 하늘 평균', vis.mean(), '가장 어두운', vis.min(), '꼭대기', H.max(), '땅', G.max())
from PIL import Image; Image.fromarray(o[..., 0]).save('/tmp/vis.png')
