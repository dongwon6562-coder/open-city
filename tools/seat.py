"""언덕에 옆구리나 등이 묻힌 건물의 둘레를 깎아 땅에 앉힌다. mend.py 뒤에 돌린다: python3 tools/seat.py   (여러 번 돌려도 같다)
길은 건드리지 않고, 뒷집의 콘크리트 기초(땅 밑 7m)가 드러날 만큼은 깎지 않는다"""
import json, math, os, sys, zlib, numpy as np
from scipy.spatial import cKDTree
W = os.path.dirname(os.path.abspath(__file__)) + "/../assets/world/"; X0, Z0 = -5000, -7800
rd = lambda f, t: np.frombuffer(zlib.decompress(open(W + f, "rb").read()), t).copy()
H = rd("height.bin", "<f4").reshape(2181, 2181); S2 = rd("sdf2.bin", "<f2").reshape(2501, 2501); S1 = rd("sdf.bin", "<f2").reshape(1501, 1501); L = json.load(open(W + "world.json"))["lots"]
def land(x, z):
    u = (x + 5450) / 5; v = (z + 8250) / 5; a = int(u); b = int(v); u -= a; v -= b
    return H[b, a] + (H[b, a + 1] - H[b, a]) * u + (H[b + 1, a] - H[b, a]) * v if u + v < 1 else H[b + 1, a + 1] + (H[b + 1, a] - H[b + 1, a + 1]) * (1 - u) + (H[b, a + 1] - H[b + 1, a + 1]) * (1 - v)
def sdf(x, z):
    A, u, v = (S1, (x + 1500) / 2, (z + 1500) / 2) if max(abs(x), abs(z)) < 1498 else (S2, (x - X0) / 4, (z - Z0) / 4); a = int(u); b = int(v); u -= a; v -= b; A = A[b:b + 2, a:a + 2].astype(float); return (A[0, 0] * (1 - u) + A[0, 1] * u) * (1 - v) + (A[1, 0] * (1 - u) + A[1, 1] * u) * v
def off(l, x, z): # 집 벽에서 떨어진 거리(안쪽은 음수)
    c, s = math.cos(l[2]), math.sin(l[2]); x -= l[0]; z -= l[1]; return max(abs(x * c - z * s) - l[3] / 2, abs(x * s + z * c) - l[4] / 2)
def rim(l): # 벽 바로 밖 땅이 바닥보다 얼마나 높은가
    c, s = math.cos(l[2]), math.sin(l[2]); w, d = l[3] / 2 + .6, l[4] / 2 + .6; m = []
    for a in np.linspace(-1, 1, 7):
        for x, z in ((a * w, -d), (a * w, d), (-w, a * d), (w, a * d)): m.append(land(l[0] + x * c + z * s, l[1] - x * s + z * c) - l[6])
    return max(m)
def count(t): r = np.array([rim(l) for l in L]); print(t, {k: int((r > k).sum()) for k in (1.2, 1.5, 2.5, 4)}); return r
r = count("깎기 전"); tree = cKDTree([l[:2] for l in L]); H0 = H.copy(); n = 0
for j in np.argsort(-r):
    l = L[j]
    if r[j] < 1.2: break
    R = math.hypot(l[3], l[4]) / 2 + 6; near = [L[i] for i in tree.query_ball_point(l[:2], R + 40) if i != j]; n += 1
    for gz in range(int((l[1] - R + 8250) / 5), int((l[1] + R + 8250) / 5) + 2):
        for gx in range(int((l[0] - R + 5450) / 5), int((l[0] + R + 5450) / 5) + 2):
            x, z = gx * 5 - 5450, gz * 5 - 8250; o = off(l, x, z)
            if o > 5.5 or sdf(x, z) < 4: continue
            y = l[6] + .35 + max(0, o - 4.2) * .8; y = max([y] + [q[6] - 5.2 for q in near if off(q, x, z) < 6]); H[gz, gx] = min(H[gz, gx], y)
count("깎은 뒤"); print("집터", n, "고친 점", int((H != H0).sum()), "가장 깊이", round(float((H0 - H).max()), 1)); low = [l for l in L if min(land(l[0] + x, l[1] + z) for x in (-6, 0, 6) for z in (-6, 0, 6)) - l[6] < -6.8]; print("기초가 드러난 집", len(low))
if "-n" not in sys.argv: open(W + "height.bin", "wb").write(zlib.compress(H.tobytes(), 9))
