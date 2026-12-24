"""구운 도시 자료로 게임 안의 지도 그림 assets/map.png를 그린다. bake.py 다음에 돌린다."""
import json, zlib, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OFF, W, SS = 1560, 2048, 2
HN, HS, OUT = 0, 5.0, 1950
d = json.load(open("assets/world/world.json"))
def raw(f): return zlib.decompress(open("assets/world/" + f, "rb").read())
h = np.frombuffer(raw("height.bin"), np.float32); HN = int(round(len(h) ** .5)); h = h.reshape(HN, HN)
gnd = np.frombuffer(raw("ground.bin"), np.uint8); GN = int(round((len(gnd) / 4) ** .5)); gnd = gnd.reshape(GN, GN, 4)
S = W * SS; k = S / (OFF * 2)
def P(x, z): return ((x + OFF) * k, (z + OFF) * k)
def grid(a, half, n): # 도시 좌표 그림으로 늘린다
    g = Image.fromarray(a.astype(np.float32)); c = (n - 1) / (half * 2); return np.asarray(g.transform((W, W), Image.AFFINE, (OFF * 2 / W * c, 0, (half - OFF) * c, 0, OFF * 2 / W * c, (half - OFF) * c), Image.BILINEAR))
H = grid(h, OUT, HN); gy, gx = np.gradient(H, OFF * 2 / W); sh = np.clip(1 - (gx + gy) * .55, .72, 1.25)[..., None]
col = np.zeros((W, W, 3), np.float32); col[:] = (214, 208, 190)
edge = (abs(np.linspace(-OFF, OFF, W)[None, :]) < 1498) & (abs(np.linspace(-OFF, OFF, W)[:, None]) < 1498)
for c, t in ((3, (134, 160, 112)), (1, (232, 214, 164)), (0, (206, 201, 190)), (2, (188, 187, 182))): m = (grid(gnd[..., c] / 255.0, 1500, GN) * edge)[..., None]; col = col * (1 - m) + np.array(t, np.float32) * m
col[~edge] = (134, 160, 112); sea = np.clip((.1 - H) / .5, 0, 1)[..., None]; deep = np.clip(-H / 9, 0, 1)[..., None]
col = col * sh * (1 - sea) + (np.array((122, 170, 186)) * (1 - deep) + np.array((74, 122, 146)) * deep) * sea
im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((S, S), Image.BILINEAR); D = ImageDraw.Draw(im, "RGBA")
for _, p in d["parks"]: D.polygon([P(p[i], p[i + 1]) for i in range(0, len(p), 2)], fill=(126, 160, 104, 150))
B = dict(tower=(150, 146, 150), old=(176, 142, 122), row=(182, 150, 130), mid=(170, 156, 142), fact=(160, 160, 160), sub=(190, 168, 146), beach=(206, 178, 148))
for l in d["lots"]:
    x, z, yaw, w, dd = l[:5]; c, s = math.cos(yaw), math.sin(yaw); D.polygon([P(x + a * w / 2 * c + b * dd / 2 * s, z - a * w / 2 * s + b * dd / 2 * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=B[l[5]] + (255,))
def road(kinds, extra, c):
    for e in d["edges"]:
        if e["k"] in kinds: q = [P(e["p"][i], e["p"][i + 1]) for i in range(0, len(e["p"]), 2)]; w = (e["w"] * 2 + extra) * k; D.line(q, fill=c, width=max(1, round(w)), joint="curve"); [D.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=c) for x, y in (q[0], q[-1])]
road(("st", "main", "bridge"), 5, (120, 116, 110)); road(("st",), 0, (250, 247, 238)); road(("main", "bridge"), 0, (255, 226, 150)); road(("hw", "ramp"), 4, (150, 92, 48)); road(("ramp",), 0, (244, 170, 96)); road(("hw",), 0, (240, 150, 72))
x, z, r = d["stad"][:3]; a = P(x, z); D.ellipse((a[0] - r * k * .8, a[1] - r * k * .8, a[0] + r * k * .8, a[1] + r * k * .8), fill=(214, 210, 204), outline=(120, 116, 110), width=4); D.ellipse((a[0] - r * k * .45, a[1] - r * k * .35, a[0] + r * k * .45, a[1] + r * k * .35), fill=(120, 170, 96))
x, z = d["sites"]["runway"][:2]; a, b = P(x - 24, z - 300), P(x + 24, z + 300); D.rectangle((*a, *b), fill=(96, 98, 102)); D.line((P(x, z - 280), P(x, z + 280)), fill=(236, 234, 226), width=4)
im.resize((W, W), Image.LANCZOS).save("assets/map.png")
