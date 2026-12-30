"""떠 있는 것과 묻힌 것 찾기. tests/outskirts.gd dump 가 적은 조각을 읽는다: python3 tools/floating.py 폴더 [높이 .35]
맞닿은 덩어리끼리 묶고, 묶음의 가장 낮은 곳이 땅보다 높으면 떠 있는 것으로 본다"""
import sys, struct, glob, numpy as np, collections
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
D = sys.argv[1]; UP = float(sys.argv[2]) if len(sys.argv) > 2 else .35
HN = 2181; HX = -5450.; HZ = -8250.; H = np.fromfile(D + '/land.bin', '<f4').reshape(HN, HN)
def land(x, z):
    u = np.clip((x - HX) / 5, 0, HN - 1.001); v = np.clip((z - HZ) / 5, 0, HN - 1.001); a = u.astype(int); b = v.astype(int); u = u - a; v = v - b
    h00 = H[b, a]; h10 = H[b, a + 1]; h01 = H[b + 1, a]; h11 = H[b + 1, a + 1]
    return np.where(u + v < 1, h00 + (h10 - h00) * u + (h01 - h00) * v, h11 + (h01 - h11) * (1 - u) + (h10 - h11) * (1 - v))
def pieces(P, I): # 점이 붙은 삼각형끼리 한 덩어리
    k = np.round(P * 50).astype(np.int64); k = k[:, 0] * 1000003 * 1000003 + k[:, 1] * 1000003 + k[:, 2]; _, u = np.unique(k, return_inverse=True)
    t = u[I.reshape(-1, 3)]; n = u.max() + 1; c = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (n, n)), False)[1]; return c[u]
def boxes(P, c):
    n = c.max() + 1; lo = np.full((n, 3), 1e9); hi = np.full((n, 3), -1e9); np.minimum.at(lo, c, P); np.maximum.at(hi, c, P)
    g = P[:, 1] - land(P[:, 0], P[:, 2]); m = np.full(n, 1e9); np.minimum.at(m, c, g); return lo, hi, m
SKIP = {'ao', 'win', 'screen', 'water', 'mark', 'far'}
out = []; tot = 0; meshes = {}; deep = collections.Counter()
for fn in sorted(glob.glob(D + '/c*.bin')):
    f = open(fn, 'rb'); r = lambda n: struct.unpack('<%dI' % n, f.read(4 * n)); L = []; 
    def st(): return f.read(r(1)[0]).decode().rstrip('\0')
    while True:
        q = f.read(4)
        if len(q) < 4 or q == b'\0\0\0\0': break
        q = struct.unpack('<I', q)[0]
        if q == 1:
            nm = st(); n = r(1)[0]; P = np.frombuffer(f.read(12 * n), '<f4').reshape(-1, 3).astype(float); n = r(1)[0]; I = np.frombuffer(f.read(4 * n), '<i4')
            if nm in SKIP or not len(I): continue
            c = pieces(P, I); lo, hi, m = boxes(P, c); L.append((lo, hi, m, [nm] * len(m)))
        elif q == 3: i = r(1)[0]; nm = st(); n = r(1)[0]; meshes[i] = (nm, np.frombuffer(f.read(12 * n), '<f4').reshape(-1, 3).astype(float))
        elif q == 2:
            i, n = r(2); T = np.frombuffer(f.read(48 * n), '<f4').reshape(-1, 4, 3).astype(float); nm, V = meshes[i]
            if not n or not len(V): continue
            V = V[:: max(1, len(V) // 400)] if len(V) > 400 else V; P = np.einsum('vk,nkj->nvj', V, T[:, :3]) + T[:, None, 3]
            g = P[..., 1] - land(P[..., 0], P[..., 2]); L.append((P.min(1), P.max(1), g.min(1), ['*%s%d' % (nm, i)] * n)); top = g.max(1); deep['*%s%d' % (nm, i)] += int((top < .02).sum())
        elif q == 9:
            r(2); tot += 1
            if not L: continue
            lo = np.concatenate([l[0] for l in L]) - .06; hi = np.concatenate([l[1] for l in L]) + .06; m = np.concatenate([l[2] for l in L]); nm = sum([l[3] for l in L], []); L = []
            # 땅에 닿은 것에서 시작해 맞닿은 것으로 번져 간다
            on = m < UP; idx = np.where(~on)[0]; fr = np.where(on)[0]; left = idx
            while len(left) and len(fr):
                hitm = np.zeros(len(left), bool)
                for s in range(0, len(fr), 2000):
                    F = fr[s:s + 2000]; hitm |= ((lo[left][:, None] <= hi[F][None]) & (hi[left][:, None] >= lo[F][None])).all(2).any(1)
                fr = left[hitm]; left = left[~hitm]
            if len(left): # 남은 것끼리 묶는다
                A = ((lo[left][:, None] <= hi[left][None]) & (hi[left][:, None] >= lo[left][None])).all(2); c = connected_components(coo_matrix(A), False)[1]
                for k in range(c.max() + 1):
                    w = left[c == k]; a = lo[w].min(0); b = hi[w].max(0); out.append((m[w].min(), (a + b) / 2, b - a, collections.Counter(nm[i] for i in w)))
out.sort(key=lambda e: -np.prod(e[2] + .05)); print('조각 %d개, 떠 있는 묶음 %d개' % (tot, len(out)))
by = collections.defaultdict(list)
for e in out: by[tuple(sorted(e[3]))].append(e)
for k, v in sorted(by.items(), key=lambda q: -len(q[1])): e = v[0]; print('%5d개 %s: 땅에서 %.2f~%.2fm, 보기 (%.0f, %.0f) 높이 %.1f 크기 %.1fx%.1fx%.1f' % (len(v), ','.join(k)[:60], min(q[0] for q in v), max(q[0] for q in v), e[1][0], e[1][2], e[1][1], *e[2]))
print('땅속에 다 묻힌 것', {k: v for k, v in deep.items() if v})
np.save(D + '/out.npy', np.array([[e[0], *e[1], *e[2]] for e in out]))
