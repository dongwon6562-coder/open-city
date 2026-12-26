#!/usr/bin/env python3
"""거리의 글자와 표지판 한 장: python3 tools/street_signs.py 굵은글꼴.ttf → assets/street/signs.png (1024x1024). 자리는 scripts/street.gd의 SIGN"""
import sys, os, random
from PIL import Image, ImageDraw, ImageFont
W = 2048; im = Image.new('RGBA', (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im); F = lambda s: ImageFont.truetype(sys.argv[1], s)
def text(t, box, col, k=.82, sp=0, bg=None):
    x0, y0, x1, y1 = box; 
    if bg: d.rectangle(box, fill=bg)
    L = t.split('\n'); s = 400
    while s > 8:
        f = F(s); w = max(d.textlength(q, font=f) for q in L); h = s * 1.02 * len(L)
        if w <= (x1 - x0) * k and h <= (y1 - y0) * k: break
        s -= 4
    for i, q in enumerate(L): w = d.textlength(q, font=f); d.text(((x0 + x1 - w) / 2, (y0 + y1) / 2 + (i - len(L) / 2) * s * 1.02 + s * .5), q, font=f, fill=col, anchor='lm')
text('HOT DOGS  $3', (0, 0, 1536, 256), '#f6ead0', bg='#b3221c'); d.rectangle((14, 14, 1521, 241), outline='#e9b93a', width=10)
text('COFFEE & BAGELS', (0, 256, 1536, 512), '#2a1a12', bg='#e8dfc9'); d.rectangle((14, 270, 1521, 497), outline='#7a2a1e', width=10)
text('FRESH FRUIT', (0, 512, 1536, 704), '#f7f1dc', bg='#1f5a34')
def octo(x, y, r, c, t, tc):
    import math
    P = lambda q: [(x + q * math.cos(math.pi / 8 + k * math.pi / 4), y + q * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]; d.polygon(P(r), fill='#f2f2ee'); d.polygon(P(r * .93), fill=c); text(t, (x - r * .86, y - r * .5, x + r * .86, y + r * .5), tc, .95)
octo(1792, 256, 250, '#b5161a', 'STOP', '#f4f4f0'); octo(1792, 768, 250, '#e8741a', 'SLOW', '#15130f')
def dia(x, y, r, t): d.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill='#15130f'); q = r * .955; d.polygon([(x, y - q), (x + q, y), (x, y + q), (x - q, y)], fill='#ee7a1c'); text(t, (x - r * .56, y - r * .46, x + r * .56, y + r * .46), '#15130f', .98)
dia(256, 960, 250, 'ROAD\nWORK\nAHEAD'); dia(768, 960, 250, 'ONE LANE\nROAD\nAHEAD')
text('SIDEWALK CLOSED\nUSE OTHER SIDE', (1024, 712, 1536, 968), '#15130f', .86, bg='#f3f1ea'); d.rectangle((1032, 720, 1527, 959), outline='#15130f', width=8)
text('THANK YOU!\nTIPS = LOVE', (1024, 976, 1536, 1216), '#1d1a18', .84, bg='#b98f58')
# 정류장 표지와 노선표
d.rectangle((0, 1216, 512, 1920), fill='#173f7a'); d.rounded_rectangle((90, 1290, 422, 1560), 46, fill='#f4f5f2'); d.rounded_rectangle((122, 1326, 390, 1440), 16, fill='#173f7a')
for x in (158, 354): d.ellipse((x - 26, 1530, x + 26, 1582), fill='#f4f5f2')
for x in (150, 362): d.ellipse((x - 16, 1478, x + 16, 1510), fill='#e2a21e')
text('BUS STOP', (20, 1610, 492, 1730), '#f4f5f2', .94); text('NO STANDING', (20, 1760, 492, 1860), '#e8c14a', .84)
d.rectangle((512, 1216, 1024, 2000), fill='#f3f2ec'); text('BUS MAP', (532, 1230, 1004, 1320), '#173f7a')
rg = random.Random(3)
for k, c in enumerate(('#2f9a5a', '#c23a2a', '#3a78c9')):
    x, y = 590 + k * 60, 1360; P = [(x, y)]
    while y < 1940: y += rg.randint(60, 120); x = min(970, max(560, x + rg.choice((-90, 0, 0, 90)))); P.append((x, min(y, 1940)))
    d.line(P, fill=c, width=16, joint='curve'); [d.ellipse((a - 13, b - 13, a + 13, b + 13), fill='#ffffff', outline='#222222', width=4) for a, b in P]
# 정류장 광고 두 장(지어낸 상표)
def ad(x, c1, c2, big, small):
    for i in range(832): t = i / 831; d.line((x, 1216 + i, x + 512, 1216 + i), fill=tuple(int(a + (b - a) * t) for a, b in zip(c1, c2)))
    text(big, (x + 20, 1250, x + 492, 1480), '#ffffff', .94); text(small, (x + 20, 1900, x + 492, 2010), '#ffffff', .8)
ad(1024, (24, 60, 120), (240, 130, 70), 'HARBOR\nLIGHTS', 'NEW ALBUM OUT NOW'); [d.rectangle((1050 + k * 52, 1860 - h, 1092 + k * 52, 1880), fill=(16, 22, 44)) for k, h in enumerate((120, 210, 160, 300, 240, 180, 270, 140, 90))]; d.ellipse((1330, 1560, 1450, 1680), fill='#ffe2a0')
ad(1536, (214, 60, 48), (250, 190, 90), 'SUNNY\nCOLA', 'ICE COLD. ALL DAY.'); d.rounded_rectangle((1702, 1540, 1882, 1880), 40, fill='#f6f2ea'); d.rectangle((1702, 1640, 1882, 1780), fill='#c5261f'); text('SUNNY', (1702, 1650, 1882, 1770), '#ffffff')
for k, t in enumerate(('M1 CROSSTOWN', 'M2 HARBOR LOOP', 'M3 UPTOWN')): text(t, (1536, 976 + k * 80, 2048, 1056 + k * 80), '#ffa21c', .92, bg='#0c0b0a') # 버스 행선지
im.resize((1024, 1024), Image.LANCZOS).save(os.path.join(os.path.dirname(__file__), '..', 'assets', 'street', 'signs.png'))
