# 굵은 밧줄 같던 머리 그림(16번 칸)을 결을 따라가는 가는 가닥으로 바꾼다. 쓰기: python3 tools/people/strands.py 원본.webp 결과.webp (bake.py hair 다음에 돌린다)
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, map_coordinates as M
im = Image.open(sys.argv[1]).convert('RGBA'); A = np.array(im); N = 1024; k = 16; y0, x0 = k // 5 * N, k % 5 * N
t = A[y0:y0+N, x0:x0+N].astype(np.float32); L = t[..., :3].mean(-1); a = t[..., 3] / 255
gy, gx = np.gradient(G(L, 1.2)); J11, J22, J12 = G(gx*gx, 7), G(gy*gy, 7), G(gx*gy, 7)
th = .5 * np.arctan2(2*J12, J11-J22) + np.pi/2; dx, dy = np.cos(th), np.sin(th)  # 결의 방향
rng = np.random.default_rng(7); yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); F = np.zeros((N, N), np.float32)
for sig, amp in ((.55, 1.0), (1.5, .7)):
    n = G(rng.standard_normal((N, N)).astype(np.float32), sig); n /= n.std(); s = n.copy(); c = 1
    for sg in (1, -1):
        px, py, ux, uy = xx.copy(), yy.copy(), dx*sg, dy*sg
        for i in range(34):
            px += ux*1.4; py += uy*1.4; q = [py, px]; vx, vy = M(dx, q, order=0, mode='nearest'), M(dy, q, order=0, mode='nearest')
            f = np.where(vx*ux + vy*uy < 0, -1, 1); ux, uy = vx*f, vy*f; s += M(n, q, order=1, mode='nearest'); c += 1
    s /= s.std(); F += s*amp
F /= F.std(); w = a + 1e-3; low = G(L*w, 16) / G(w, 16)
out = np.clip(low*.9 + 12 + (L-low)*.26 + F*25, 8, 250)
t[..., :3] = out[..., None]; A[y0:y0+N, x0:x0+N] = t.astype(np.uint8)
Image.fromarray(A).save(sys.argv[2], quality=88, method=2, exact=True)
