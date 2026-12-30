"""구운 도시 자료로 게임 안의 지도 그림 assets/map.png를 그린다. bake.py 다음에 돌린다."""
import json, zlib, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
d = json.load(open("assets/world/world.json"))
def raw(f): return zlib.decompress(open("assets/world/" + f, "rb").read())
h = np.frombuffer(raw("height.bin"), np.float32).reshape(2181, 2181); g1 = np.frombuffer(raw("ground.bin"), np.uint8).reshape(1201, 1201, 4); g2 = np.frombuffer(raw("ground2.bin"), np.uint8).reshape(2001, 2001, 4); g3 = np.frombuffer(raw("ground3.bin"), np.uint8).reshape(2001, 2001, 4)
from scipy import ndimage as nd
CM = Image.new("L", (1001, 1001)); _d = ImageDraw.Draw(CM) # 건물이 모인 자리: 도시의 바탕색이 네모로 끊기지 않고 건물을 따라 번진다
for l in d["lots"]: _x, _z = (l[0] + 5000) / 10, (l[1] + 7800) / 10; _d.ellipse((_x - 3.4, _z - 3.4, _x + 3.4, _z + 3.4), fill=1)
CM = nd.gaussian_filter(np.asarray(CM, np.float32), 2.2)
B = dict(tower=(150, 146, 150), old=(176, 142, 122), row=(182, 150, 130), mid=(170, 156, 142), fact=(160, 160, 160), sub=(190, 168, 146), beach=(206, 178, 148))
import subprocess
_o = np.frombuffer(zlib.decompress(subprocess.run(["git", "show", "3fd4a79:assets/world/ground.bin"], capture_output=True, check=True).stdout), np.uint8).reshape(1201, 1201, 4); LAWN = ((_o[..., 0] > 60) & (g1[..., 0] == 0)).astype(np.float32); WALK = np.frombuffer(raw("walk.bin"), np.uint8).reshape(1201, 1201)
def draw(out, X0, Z0, L, W, SS, big):
    """왼쪽 위 (X0, Z0)에서 한 변 L미터를 W픽셀로"""
    S = W * SS; k = S / L; m = L / W; P = lambda x, z: ((x - X0) * k, (z - Z0) * k)
    def grid(a, x0, z0, c): return np.asarray(Image.fromarray(a.astype(np.float32)).transform((W, W), Image.AFFINE, (m / c, 0, (X0 - x0) / c, 0, m / c, (Z0 - z0) / c), Image.BILINEAR))
    x = X0 + np.arange(W) * m; z = Z0 + np.arange(W) * m; city = (abs(x[None, :]) < 1498) & (abs(z[:, None]) < 1498)
    H = grid(h, -5450, -8250, 5.0); gy, gx = np.gradient(H, m); sh = np.clip(1 - (gx + gy) * .55, .62, 1.25)[..., None]; col = np.zeros((W, W, 3), np.float32); t_ = np.clip(grid(CM, -5000, -7800, 10.0), 0, 1)[..., None]; col[:] = np.array((214, 208, 190)) * t_ + np.array((178, 192, 138)) * (1 - t_)
    G = np.stack([np.where(city, grid(g1[..., c], -1500, -1500, 2.5), grid(g2[..., c], -5000, -7800, 5.0)) / 255 for c in range(4)], -1); wild = np.stack([grid(g3[..., c], -5000, -7800, 5.0) / 255 * ~city for c in range(3)], -1); mix = lambda c, a, t: c * (1 - a[..., None]) + np.array(t, np.float32) * a[..., None]
    col = mix(col, wild[..., 0], (216, 172, 130)); col = mix(col, np.clip((H - 60) / 40, 0, 1) * wild[..., 0], (190, 126, 94))
    for c, t in ((3, (134, 160, 112)), (1, (232, 214, 164)), (0, (206, 201, 190)), (2, (188, 187, 182))): col = mix(col, G[..., c], t)
    col = mix(col, np.where(city, grid(LAWN, -1500, -1500, 2.5), 0), (150, 170, 122)) # park.py가 콘크리트에서 잔디로 바꾼 땅
    rock = np.clip((H - 220) / 80, 0, 1) * (1 - wild[..., 0]); col = mix(col, rock, (170, 166, 158)); col = mix(col, np.clip((H - 310) / 40, 0, 1), (244, 246, 249))
    sea = np.clip((.1 - H) / .5, 0, 1)[..., None]; deep = np.clip(-H / 9, 0, 1)[..., None]; col = col * sh * (1 - sea) + (np.array((122, 170, 186)) * (1 - deep) + np.array((74, 122, 146)) * deep) * sea
    im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((S, S), Image.BILINEAR); D = ImageDraw.Draw(im, "RGBA")
    for x, z, y, u, v, c in d["fields"]: s_, c_ = math.sin(-y), math.cos(-y); D.polygon([P(x + a * u / 2 * c_ - b * v / 2 * s_, z + a * u / 2 * s_ + b * v / 2 * c_) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=[(214, 198, 122), (158, 178, 98), (188, 164, 112), (138, 162, 92), (184, 188, 116)][c])
    for _, p in d["parks"]: D.polygon([P(p[i], p[i + 1]) for i in range(0, len(p), 2)], fill=(126, 160, 104, 150))
    if not big: wk = np.where(city, np.clip(.5 - (grid(WALK, -1500, -1500, 2.5) / 20 - 2.5) / m, 0, 1), 0); im.paste((222, 214, 190), (0, 0), Image.fromarray((wk * 235).astype("u1")).resize((S, S), Image.BILINEAR)); D = ImageDraw.Draw(im, "RGBA") # 산책로
    for l in d["lots"]: x, z, yaw, w, dd = l[:5]; c, s = math.cos(yaw), math.sin(yaw); D.polygon([P(x + a * w / 2 * c + b * dd / 2 * s, z - a * w / 2 * s + b * dd / 2 * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=B[l[5]] + (255,))
    wide = 1.9 if big else 1.0 # 큰 지도에서는 길을 굵게 그려야 보인다
    def road(kinds, extra, c, dirt=0):
        for e in d["edges"]:
            if e["k"] in kinds and e.get("d", 0) == dirt: q = [P(e["p"][i], e["p"][i + 1]) for i in range(0, len(e["p"]), 2)]; w = (e["w"] * 2 * (wide if e["k"] != "st" or abs(e["p"][0]) > 2350 or abs(e["p"][1] + 200) > 2100 else 1) + extra) * k; D.line(q, fill=c, width=max(1, round(w)), joint="curve"); [D.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=c) for x, y in (q[0], q[-1])]
    for q in d.get("cuts", []) + d.get("rally", []): D.line([P(q["p"][i], q["p"][i + 1]) for i in range(0, len(q["p"]), 2)], fill=(188, 146, 98), width=max(1, round(8 * wide * k)), joint="curve") # 흙길 지름길과 경주장
    road(("st",), 0, (196, 158, 112), 1); road(("st", "main", "bridge"), 5, (120, 116, 110)); road(("st",), 0, (250, 247, 238)); road(("main", "bridge"), 0, (255, 226, 150)); road(("hw", "ramp"), 4, (150, 92, 48)); road(("ramp",), 0, (244, 170, 96)); road(("hw",), 0, (240, 150, 72))
    x, z, r = d["stad"][:3]; a = P(x, z); D.ellipse((a[0] - r * k * .8, a[1] - r * k * .8, a[0] + r * k * .8, a[1] + r * k * .8), fill=(214, 210, 204), outline=(120, 116, 110), width=4); D.ellipse((a[0] - r * k * .45, a[1] - r * k * .35, a[0] + r * k * .45, a[1] + r * k * .35), fill=(120, 170, 96))
    x, z = d["sites"]["runway"][:2]; a, b = P(x - 24, z - 300), P(x + 24, z + 300); D.rectangle((*a, *b), fill=(96, 98, 102)); D.line((P(x, z - 280), P(x, z + 280)), fill=(236, 234, 226), width=max(1, int(1.4 * k)))
    im.resize((W, W), Image.LANCZOS).save(out)
draw("assets/map.png", -1560, -1560, 3120, 2048, 2, False); draw("assets/map_big.png", -5000, -7800, 10000, 4096, 1, True)
