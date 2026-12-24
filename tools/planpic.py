"""plan.py 결과를 지도 그림으로"""
import math, sys, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Polygon, LineString
from shapely.ops import polygonize, unary_union
from shapely import affinity
M = sys.modules["__main__"]
K = .8 # 픽셀/m
KIND = {"tower": ((108,120,140), 16), "old": ((176,112,88), 6), "row": ((186,134,104), 8), "mid": ((150,146,142), 9), "fact": ((140,134,122), 24), "sub": ((206,186,160), 7), "beach": ((222,186,142), 7)}
def lots(p, size, r, d=0):
    if p.area < size * size * 1.6 or d > 9: return [p]
    b = p.minimum_rotated_rectangle; c = list(b.exterior.coords); a, e = math.dist(c[0], c[1]), math.dist(c[1], c[2])
    if min(a, e) < 5: return [p]
    i = 0 if a > e else 1; t = r.uniform(.4, .6); q = lambda u, v: (u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t); m0 = q(c[i], c[i + 1]); m1 = q(c[(i + 3) % 4], c[i + 2]); dx, dz = m1[0] - m0[0], m1[1] - m0[1]; n = math.hypot(dx, dz); dx, dz = dx / n * 4000, dz / n * 4000
    nx, nz = -dz, dx; A = Polygon([(m0[0] - dx, m0[1] - dz), (m0[0] + dx, m0[1] + dz), (m0[0] + dx + nx, m0[1] + dz + nz), (m0[0] - dx + nx, m0[1] - dz + nz)])
    o = []
    for g in (p.intersection(A), p.difference(A)):
        for h in getattr(g, "geoms", [g]):
            if h.geom_type == "Polygon" and h.area > 30: o += lots(h, size, r, d + 1)
    return o
def draw(path, segs, kind, city):
    R = M.R; W = int(2 * R * K); r = random.Random(5); up = lambda A: np.array(Image.fromarray(A.astype("f4")).resize((W, W), Image.BICUBIC))
    H = up(M.H); isl = np.array(Image.fromarray(M.isl).resize((W, W))); dw = up(M.dw); dl = up(M.dl); gz, gx = np.gradient(H, 1 / K); sh = np.clip(1 - (gx * .7 + gz * .7) * 1.9, .55, 1.35)[..., None]
    c = np.zeros((W, W, 3)); t = np.clip(H / 90, 0, 1)[..., None]; c[:] = (150, 170, 112); c = c * (1 - t) + np.array((112, 134, 84)) * t
    ct = up(M.city.astype("f4"))[..., None].clip(0, 1); c = c * (1 - ct * .75) + np.array((196, 194, 180)) * ct * .75
    sand = ((dl < 26) & isl & (up((M.who["spit"] | (M.who["west"] & (M.Z > 400) & (M.Z < 760))).astype("f4")) > .5)) ; c[sand] = (232, 214, 168); edge = (dl < 9) & isl & ~sand; c[edge] = c[edge] * .6 + np.array((150, 146, 130)) * .4
    c *= sh; dq = np.clip(dw / 130, 0, 1)[..., None]; wa = np.array((112, 176, 190)) * (1 - dq) + np.array((56, 112, 146)) * dq; c = np.where(isl[..., None], c, wa)
    im = Image.fromarray(c.clip(0, 255).astype("u1")).resize((W * 2, W * 2), Image.BILINEAR); d = ImageDraw.Draw(im); q = 2 * K; pt = lambda g: [((x + R) * q, (z + R) * q) for x, z in g]
    for n, p in M.PARKS.items(): d.polygon(pt(p.intersection(M.ALL).exterior.coords), fill=(122, 158, 88) if n != "놀이공원" else (216, 160, 104))
    for n, p in M.PARKS.items(): # 나무
        a = p.intersection(M.ALL); x0, z0, x1, z1 = a.bounds
        for _ in range(int(a.area / (200 if "공원" not in n else 420))):
            x, z = r.uniform(x0, x1), r.uniform(z0, z1)
            if a.contains(M.Point(x, z)): v = r.randint(-10, 12); d.ellipse([(x - 5 + R) * q, (z - 5 + R) * q, (x + 5 + R) * q, (z + 5 + R) * q], fill=(82 + v, 122 + v, 64 + v))
    for g in M.land.values(): d.line(pt(g.exterior.coords), fill=(126, 128, 116), width=int(3 * q), joint="curve")
    for x, z, a, n in [(455, 560, 2.75, 6), (-690, 905, .3, 5)]: # 부두
        for e in range(n): px, pz = x + e * (6 if x > 0 else 8), z + e * 34 - 70; d.line(pt([(px + 40 * (1 if x > 0 else -1), pz), (px + 85 * math.cos(a), pz + 85 * math.sin(a))]), fill=(156, 150, 138), width=int(13 * q))
    A = M.AIR.intersection(M.ALL.buffer(-10)); d.polygon(pt(A.exterior.coords), fill=(168, 186, 128)); d.line(pt([(1400, 510), (1400, 1030)]), fill=(92, 94, 98), width=int(38 * q)); d.line(pt([(1400, 510), (1400, 1030)]), fill=(230, 230, 224), width=int(2 * q)); d.polygon(pt([(1020, 640), (1180, 590), (1200, 640), (1040, 690)]), fill=(224, 222, 214))
    from shapely import STRtree
    roads = [s.buffer({"hw": 13, "main": 9, "bridge": 9, "st": 6.5}[k] + 3) for s, k in zip(segs, kind)]; tree = STRtree(roads); edge = M.ALL.buffer(-8); blocks = [b for b in polygonize(segs) if b.area < 90000]
    nb = 0
    for b in blocks:
        g = b.representative_point(); i = M.at(M.dist, g.x, g.y); k = M.D[i][8]
        if M.at(M.NOGO, g.x, g.y): continue
        col, sz = KIND[k]; b = b.intersection(edge).difference(unary_union([roads[j] for j in tree.query(b)]))
        for h in getattr(b, "geoms", [b]):
            if h.geom_type != "Polygon" or h.area < 60: continue
            for l in lots(h, {"tower": 34, "fact": 46, "sub": 21, "old": 15, "mid": 24, "beach": 18}.get(k, 18), r):
                l = l.buffer(-(4.5 if k == "sub" else 1.2 if k in ("old", "row") else 2.5))
                if l.is_empty or l.geom_type != "Polygon" or l.area < 30: continue
                nb += 1; v = r.randint(-16, 16); s = pt(l.exterior.coords); hh = {"tower": 9, "mid": 4, "fact": 3}.get(k, 2) * (1 + r.random()); d.polygon([(x + hh * .7, y + hh) for x, y in s], fill=(84, 86, 84)); d.polygon(s, fill=tuple(int(e + v) for e in col))
    for wd, c1, ks in [(13, (120, 122, 120), ("st",)), (18, (112, 112, 112), ("main", "bridge")), (10.5, (238, 236, 228), ("st",)), (15, (252, 244, 214), ("main", "bridge")), (26, (150, 104, 40), ("hw",)), (21, (246, 184, 76), ("hw",))]:
        for s, k in zip(segs, kind):
            if k in ks: d.line(pt(s.coords), fill=c1, width=max(1, int(wd * q)), joint="curve"); [d.ellipse([a - wd * q / 2, b - wd * q / 2, a + wd * q / 2, b + wd * q / 2], fill=c1) for a, b in pt([s.coords[0], s.coords[-1]])]
    f = lambda z: ImageFont.truetype("assets/font/GothicA1-Bold.ttf", z)
    for n in M.D[:-1]: d.text(((n[1] + R) * q, (n[2] + R) * q), n[0], font=f(50), fill=(24, 30, 38), stroke_width=7, stroke_fill=(255, 255, 255), anchor="mm")
    for n, p in M.PARKS.items(): g = p.intersection(M.ALL).centroid; d.text(((g.x + R) * q, (g.y + R) * q), n, font=f(34), fill=(30, 74, 30), stroke_width=5, stroke_fill=(240, 250, 230), anchor="mm")
    d.text(((1250 + R) * q, (880 + R) * q), "오픈시티 공항", font=f(38), fill=(40, 50, 70), stroke_width=5, stroke_fill="white", anchor="mm")
    im = im.resize((W, W), Image.LANCZOS); im.save(path); print("블록", len(blocks), "건물", nb, path)
