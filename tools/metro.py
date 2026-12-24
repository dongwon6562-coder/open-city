"""도시 바깥 동네의 길: 도시 가장자리에서 이어져 큰길을 따라 들쭉날쭉하게 뻗어 나간다. 윤곽이 네모가 되지 않게 손으로 그린 모양을 쓴다.
country.py가 부른다. lines(H, ax0, az0, 칸) -> {동네: [길]}, area = 동네 땅"""
import os, json, math
import numpy as np
from scipy import ndimage as nd
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); P = {"__name__": "metro_plan"}
exec(open(HERE + "/plan.py").read().replace("R = 1500; S = 5", "R = 2700; S = 6", 1), P); R, S, N, X, Z, ax = (P[k] for k in ("R", "S", "N", "X", "Z", "ax")); curve, raster, noise = P["curve"], P["raster"], P["noise"]
SHAPE = {
 "west": [(-520,-1300),(-600,-1560),(-570,-1800),(-680,-2060),(-790,-2380),(-960,-2500),(-1130,-2360),(-1230,-2120),(-1400,-1930),(-1680,-1880),(-1960,-1960),(-2100,-1820),(-2020,-1590),(-1880,-1400),(-1860,-1200),(-1990,-1040),(-2260,-930),(-2500,-760),(-2580,-560),(-2420,-400),(-2130,-330),(-1900,-190),(-1720,30),(-1520,150),(-1200,260),(-1000,-300)],
 "east": [(430,-1300),(560,-1560),(550,-1800),(740,-1990),(900,-2230),(1090,-2430),(1310,-2390),(1430,-2150),(1500,-1930),(1700,-1840),(1960,-1920),(2240,-1930),(2400,-1720),(2220,-1520),(1990,-1390),(1850,-1200),(1840,-1000),(1980,-840),(2240,-720),(2430,-530),(2400,-310),(2180,-190),(1930,-190),(1750,-90),(1620,50),(1200,60),(1000,-600)]}
AT = {"애시우드": (-2050, -640), "노스게이트": (-1000, -1950), "이스트브룩": (1150, -2000), "버치 레인": (2050, -480)}
w1, w2 = noise(420, 61, 4), noise(420, 62, 4)
def wob(p, a): i = (p + R) / S; q = p.copy(); q[:, 0] += a * nd.map_coordinates(w1, [i[:, 1], i[:, 0]], order=1, mode="nearest"); q[:, 1] += a * nd.map_coordinates(w2, [i[:, 1], i[:, 0]], order=1, mode="nearest"); return q
area = unary_union([Polygon(wob(curve(v, True), 70)).buffer(0) for v in SHAPE.values()])
CJ = json.load(open(HERE + "/city/world.json")); ED = [LineString(np.array(e["p"]).reshape(-1, 2)) for e in CJ["edges"] if e["k"] not in ("hw", "ramp", "bridge")]
def lines(H, isl, cis, X0, Z0, S0):
    """H, isl, cis: 시골 칸의 높이, 땅, 도시 땅"""
    f = lambda A, o=1: nd.map_coordinates(A.astype("f4"), [(Z - Z0) / S0, (X - X0) / S0], order=o, mode="nearest")
    h = nd.gaussian_filter(f(H), 4); land = f(isl) > .5; city = f(cis) > .5; deep = nd.distance_transform_edt(city) * S; out_ = nd.distance_transform_edt(~city) * S
    reg = raster(area) & land & (deep < 58); dl = nd.distance_transform_edt(reg) * S; gz, gx = np.gradient(nd.gaussian_filter(h, 4), S); P["dl"] = dl; P["slope"] = np.hypot(gx, gz) * 1.5; P["NOGO"] = np.zeros((N, N), bool); P["isl"] = reg
    sd = nd.gaussian_filter(np.where(city, -deep, out_), 14); sz, sx = np.gradient(sd, S); t = np.arctan2(sx, -sz); k = .35 + 1.6 * np.exp(-(np.maximum(sd, 0) / 330) ** 2) # 가장자리 가까이는 도시와 나란히, 멀어지면 제멋대로
    a = noise(900, 71, 2) * 2.2 + .3; tc = k * np.cos(2 * t) + np.cos(2 * a); ts = k * np.sin(2 * t) + np.sin(2 * a); lt = np.arctan2(gx, -gz); q = np.clip((np.hypot(gx, gz) - .05) * 14, 0, 2.2); tc += q * np.cos(2 * lt); ts += q * np.sin(2 * lt)
    P["T"] = np.arctan2(nd.gaussian_filter(ts, 5), nd.gaussian_filter(tc, 5)) / 2
    far = np.clip(sd / 900, 0, 1); inside = reg & (deep < 24); box = area.buffer(60); ring = [l for l in ED if l.intersects(area) and np.mean([P["at"](deep, *l.interpolate(v, True).coords[0]) < 90 for v in (0, .25, .5, .75, 1)]) > .5]
    big = P["grow"](ring, 330 + 60 * far, 360 + 90 * far, 30, 240, inside, 400)
    small = P["grow"](ring + big, 84 + 34 * far, 130 + 70 * far, 26, 90, inside, 5000)
    P["slope"] = np.zeros((N, N)); P["dl"] = nd.distance_transform_edt((raster(area) & land) | (deep > 0)) * S; big = P["join"](big, ring, 260); small = P["join"](small, big + ring, 150); big = P["join"](big, small + ring, 90)
    ru = unary_union(ring).buffer(1); bu = unary_union(big).buffer(1.2); segs = P["clean"](P["graph"](big + small + ring), ru.contains, 150); segs = [s for s in segs if not ru.contains(s)]
    o = {n: [] for n in AT}
    for s in segs: c = s.centroid; o[min(AT, key=lambda n: math.dist(AT[n], (c.x, c.y)))].append((s, bool(bu.contains(s))))
    return o
if __name__ == "__main__":
    import pickle; K = pickle.load(open("/tmp/country.pkl", "rb")); H = K["H"]; n = H.shape[0]; S0 = 10000 / (n - 1); cis = np.zeros((n, n), bool); j, i = int(round((-1500 + 7800) / S0)), int(round(3500 / S0)); c = K["cH"][::2, ::2] > 0; cis[j:j + c.shape[0], i:i + c.shape[1]] = c
    o = lines(H, K["isl"], cis, -5000, -7800, S0); print({k: (len(v), round(sum(l.length for l, _ in v))) for k, v in o.items()})
    from PIL import Image, ImageDraw
    im = Image.open(HERE + "/../assets/map_big.png").convert("RGB"); q = 4096 / 10000; im = im.crop((int(2100 * q), int(4900 * q), int(7900 * q), int(9500 * q))).resize((1450, 1150)); d = ImageDraw.Draw(im); pt = lambda l: [((x + 2900) / 4, (z + 2900) / 4) for x, z in l.coords]
    for a in area.geoms: d.polygon(pt(a.exterior), fill=(200, 192, 176))
    for l in ED: d.line(pt(l), fill=(120, 100, 90), width=2)
    for v in o.values():
        for l, b in v: d.line(pt(l), fill=(255, 215, 110) if b else (255, 255, 255), width=3 if b else 2)
    im.save("/tmp/metro.png")
