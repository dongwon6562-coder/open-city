"""구운 도시 자료를 다듬는다: 건물도 길도 없이 비어 있던 콘크리트 땅을 잔디로 바꾸고, 공원에 산책로를 놓는다.
assets/world/walk.bin = 산책로까지의 거리(2.5m 칸, 0.05m 단위), walks.json = 산책로 가의 가로등, 벤치, 가로수 자리.
ground.bin과 park.bin은 늘 처음 것(git의 3fd4a79)에서 다시 만든다. python3 tools/park.py [그림]"""
import json, zlib, math, subprocess, sys
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw
R, GN, PN, X0, Z0 = 1500, 1201, 1001, -5000, -7800
old = lambda f: zlib.decompress(subprocess.run(["git", "show", "3fd4a79:assets/world/" + f], capture_output=True, check=True).stdout)
d = json.load(open("assets/world/world.json")); g = np.frombuffer(old("ground.bin"), np.uint8).reshape(GN, GN, 4).copy(); pk = np.frombuffer(old("park.bin"), np.uint8).reshape(PN, PN).copy()
sdf = np.frombuffer(zlib.decompress(open("assets/world/sdf.bin", "rb").read()), np.float16).astype(np.float32).reshape(1501, 1501)
xs = np.arange(GN) * 2.5 - R; X, Z = np.meshgrid(xs, xs); S = nd.map_coordinates(sdf, [(Z + R) / 2, (X + R) / 2], order=1)
px = lambda x, z: ((x + R) / 2.5 * 4, (z + R) / 2.5 * 4)
im = Image.new("L", (GN * 4, GN * 4)); dr = ImageDraw.Draw(im)
for l in d["lots"]:
    if abs(l[0]) > R or abs(l[1]) > R: continue
    c, s = math.cos(l[2]), math.sin(l[2]); dr.polygon([px(l[0] + a * l[3] / 2 * c + b * l[4] / 2 * s, l[1] - a * l[3] / 2 * s + b * l[4] / 2 * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=255)
lot = np.asarray(im)[::4, ::4] > 0; ld = nd.distance_transform_edt(~lot) * 2.5
fact = np.zeros((GN, GN), bool); plc = np.frombuffer(zlib.decompress(open("assets/world/place.bin", "rb").read()), np.uint8).reshape(PN, PN)
P = plc[np.clip(np.round((Z - Z0) / 10).astype(int), 0, PN - 1), np.clip(np.round((X - X0) / 10).astype(int), 0, PN - 1)]; kinds = [p[3] for p in d["places"]]; fact = np.isin(P, [i for i, k in enumerate(kinds) if k == "fact"])
keep = np.zeros((GN, GN), bool)
for n, r in dict(stad=190, college=75, plaza=48, wheel=60, carousel=40, coaster=80, term=200, tower=60, hangar=90).items(): s = d["sites"][n]; keep |= np.hypot(X - s[0], Z - s[1]) < r
hw = [np.array(e["p"], float).reshape(-1, 2) for e in d["edges"] if e["k"] in ("hw", "ramp")]; hm = Image.new("L", (GN, GN)); hd = ImageDraw.Draw(hm) # 고가도로 밑은 그늘이라 포장된 채로 둔다
for p in hw: hd.line([((x + R) / 2.5, (z + R) / 2.5) for x, z in p], fill=255, width=11)
under = np.asarray(hm) > 0
void = (g[..., 0] > 90) & (S > 6.5) & (ld > 7) & ~fact & ~keep & ~under & (g[..., 2] < 40)
void = nd.binary_opening(void, nd.generate_binary_structure(2, 1), iterations=4); lab, n = nd.label(void); size = nd.sum(void, lab, range(n + 1)) * 6.25; void = size[lab] > 900; void[lab == 0] = False
print("잔디로 바꾼 땅 %.0f m2, %d곳" % (void.sum() * 6.25, len(np.unique(lab[void]))))
g[..., 0] = np.where(void, 0, g[..., 0])
# 하버 파크는 둘레의 빈 땅까지 넓힌다
park = pk[np.clip(np.round((Z - Z0) / 10).astype(int), 0, PN - 1), np.clip(np.round((X - X0) / 10).astype(int), 0, PN - 1)] == 1
big = nd.binary_closing((park & (S > 6)) | void, iterations=5) & (S > 6) & (ld > 5) & ~under; lb, _ = nd.label(big); hb = lb == lb[int((-440 + R) / 2.5), int((-60 + R) / 2.5)]
g[..., 0] = np.where(hb, 0, g[..., 0]); q = hb[np.clip(((np.arange(PN) * 10 + Z0 + R) / 2.5).round().astype(int), 0, GN - 1)][:, np.clip(((np.arange(PN) * 10 + X0 + R) / 2.5).round().astype(int), 0, GN - 1)]
ax = np.arange(PN) * 10; q &= (np.abs(ax + Z0) < R)[:, None] & (np.abs(ax + X0) < R)[None]; pk[q & (pk == 0)] = 1
# 산책로: 가장자리를 따라 도는 길과, 연못에서 바깥으로 굽어 나가는 길
W = np.full((GN, GN), 99.0, np.float32)
def loop(m, inset):
    D = nd.distance_transform_edt(m) * 2.5; D = nd.gaussian_filter(D, 5); gx, gz = np.gradient(D, 2.5); k = np.hypot(gx, gz); return np.where(m, np.abs(D - inset) / np.clip(k, .35, 1), 99) - 2.0
W = np.minimum(W, loop(hb, 24))
fi = Image.new("L", (GN * 4, GN * 4)); fd = ImageDraw.Draw(fi); C = d["sites"]["pond"]; wh = lambda x, z: hb[int(round((z + R) / 2.5)), int(round((x + R) / 2.5))]
for i in range(7):
    a = i * math.tau / 7 + .35; pts = []; r = 24.0
    while r < 330:
        b = a + .42 * math.sin(r / 62 + i * 1.7) * min((r - 24) / 60, 1); x, z = C[0] + math.cos(b) * r, C[1] + math.sin(b) * r; pts.append(px(x, z)); r += 2
        if r > 60 and not wh(x, z) and not wh(C[0] + math.cos(b) * (r + 8), C[1] + math.sin(b) * (r + 8)): break
    fd.line(pts, fill=255, width=2)
big4 = nd.distance_transform_edt(np.asarray(fi) == 0)[::4, ::4] * .625; W = np.minimum(W, np.where(nd.binary_dilation(hb, iterations=3) & (S > 4.0), big4, 99) - 1.6)
W = np.minimum(W, np.abs(np.hypot(X - C[0], Z - C[1]) - 24.5) - 2.2)
lab, n = nd.label(void & ~hb)
for i in range(1, n + 1):
    m = lab == i
    if m.sum() * 6.25 > 5000 and (nd.distance_transform_edt(m).max() * 2.5) > 24: W = np.minimum(W, loop(m, 11) + .5)
W[lot | (S < 1)] = 99
# 길가: 가로등과 벤치는 가장자리에서 1m, 나무는 4m
gz, gx = np.gradient(nd.gaussian_filter(np.clip(W, -5, 30), .8)); out = dict(lamp=[], bench=[], tree=[]); rg = np.random.default_rng(7)
def place(name, lo, hi, gap, far=()):
    ok = np.argwhere((W > lo) & (W < hi) & (S > 7) & (ld > 5)); rg.shuffle(ok); got = []
    ok = ok[np.argsort((np.hypot(X[ok[:, 0], ok[:, 1]] - C[0], Z[ok[:, 0], ok[:, 1]] - C[1]) / 6).astype(int), kind="stable")]; cell = {}
    for j, i in ok:
        x, z = X[j, i], Z[j, i]; c = (int(x // gap), int(z // gap))
        if any((x - a[0]) ** 2 + (z - a[1]) ** 2 < gap * gap for u in (-1, 0, 1) for v in (-1, 0, 1) for a in cell.get((c[0] + u, c[1] + v), ())): continue
        if any(((np.array(o)[:, :2] - (x, z)) ** 2).sum(1).min() < r * r for o, r in far if len(o)): continue
        cell.setdefault(c, []).append((x, z)); got.append([round(float(x), 1), round(float(z), 1), round(math.atan2(-gx[j, i], -gz[j, i]), 2)])
    out[name] = got; return got
L = place("lamp", .3, 1.9, 34); B = place("bench", .3, 1.6, 23, [(L, 5)]); T = place("tree", 3.2, 6.0, 10.5, [(L, 4), (B, 3.5)])
print({k: len(v) for k, v in out.items()})
wr = lambda f, a: open("assets/world/" + f, "wb").write(zlib.compress(a.tobytes(), 9)); wr("ground.bin", g); wr("park.bin", pk); wr("walk.bin", (np.clip(W + 2.5, 0, 12.7) * 20).astype("u1")); json.dump(out, open("assets/world/walks.json", "w"), separators=(",", ":"))
if len(sys.argv) > 1:
    v = np.stack([g[..., 0] // 2 + 60] * 3, -1).astype("u1"); v[g[..., 0] < 90] = (120, 160, 90); v[S < 0] = (60, 60, 60); v[lot] = (150, 90, 80); v[void] = (90, 200, 80); v[hb] = (60, 160, 60); v[W < 0] = (240, 220, 160)
    for x, z, _ in T: v[int((z + R) / 2.5), int((x + R) / 2.5)] = (0, 70, 0)
    Image.fromarray(v[330:760, 380:830]).resize((1350, 1290), 0).save("/tmp/park.png"); Image.fromarray(v).save("/tmp/parkall.png")
