"""상자, 캔, 병, 책등, 포스터, 메뉴판 그림(모두 지어낸 이름)을 1024 두 장으로 그린다. pack.py가 가구 그림 뒤에 붙인다
0장: 128칸 8x8 = 물건 48가지(0~47)와 책등 무리 16가지(48~63), 1장: 256칸 4x4 = 포스터 8, 메뉴판 2(가로 두 칸씩), 화면 4"""
import os, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.dirname(os.path.abspath(__file__)); F1 = R + '/../../assets/font/BlackHanSans-Regular.ttf'; DJ = '/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'
def font(n, b=1): return ImageFont.truetype(F1 if b == 1 else DJ % ('-Bold' if b == 2 else ''), n)
PAL = [('#c8281e', '#fff3d8', '#f2b41c'), ('#13508c', '#f4f4ee', '#e8502f'), ('#e9a21b', '#5a1c10', '#fff6de'), ('#1f6b3e', '#f6efd6', '#d8c23a'), ('#f1ece0', '#a02018', '#30506e'), ('#5b2a72', '#f3e6ff', '#f0b23c'), ('#101418', '#e9d9a4', '#b8322c'), ('#d9e6ea', '#17486e', '#e0542a'), ('#e06a9a', '#fff', '#ffe27a'), ('#6b3a1c', '#f7e6c4', '#e39a2e'), ('#0f8a86', '#fdf6e4', '#f6c945'), ('#f5d64a', '#1d2a44', '#d6362b')]
NAMES = 'HARBOR,OAT RINGS,SUNRAY,CRISPO,MELLOW,WAVE POP,GOLDLEAF,RIDGE,BRISK,NOODLO,PEPPIN,DOCKSIDE,CORNA,HONEY HILL,FIZZO,SALTINE,BEANERY,MAPLE,KRUNCH,LEMO,PASTA,TOMATO,TUNA,COCOA,RICE,FLOUR,SOAP,BLANCO,VERDE,NOVA,PIXO,SUDS,CHILI,COFFEE,TEA,MILK,JUICE,WATER,ALE,RUM,GIN,RYE,WINE,SODA,COLA,CHIPS,NUTS,JERKY'.split(',')
def mid(d, xy, s, f, c): b = d.textbbox((0, 0), s, font=f); d.text((xy[0] - (b[0] + b[2]) / 2, xy[1] - (b[1] + b[3]) / 2), s, font=f, fill=c)
def fitf(d, s, w, n, b=1):
    while n > 6 and d.textlength(s, font=font(n, b)) > w: n -= 1
    return font(n, b)
def good(i, S=256):
    r = random.Random(i * 7 + 3); a, b, c = PAL[r.randrange(12)]; m = Image.new('RGB', (S, S), a); d = ImageDraw.Draw(m); k = i % 6; s = NAMES[i]
    if k == 0: d.ellipse((20, 120, 236, 336), fill=c); d.ellipse((60, 150, 196, 250), fill=b); [d.ellipse((x := r.randint(70, 170), y := r.randint(160, 220), x + 22, y + 22), outline=c, width=7) for _ in range(9)]
    elif k == 1: d.polygon([(0, 150), (256, 90), (256, 200), (0, 256)], fill=b); d.polygon([(0, 165), (256, 105), (256, 118), (0, 178)], fill=c)
    elif k == 2: [d.rectangle((0, y, 256, y + 12), fill=c) for y in range(130, 256, 26)]; d.ellipse((78, 116, 178, 216), fill=b); d.ellipse((92, 130, 164, 202), fill=a)
    elif k == 3: d.rectangle((0, 128, 256, 256), fill=b); [d.pieslice((x, 104, x + 52, 156), 0, 180, fill=a) for x in range(0, 256, 52)]; d.ellipse((96, 172, 160, 236), fill=c)
    elif k == 4: [d.polygon([(128, 172), (128 + 200 * math.cos(t), 172 + 200 * math.sin(t)), (128 + 200 * math.cos(t + .13), 172 + 200 * math.sin(t + .13))], fill=c) for t in [q * .2617 for q in range(24)]]; d.ellipse((74, 118, 182, 226), fill=b)
    else: d.rectangle((18, 118, 238, 238), outline=c, width=8); d.ellipse((60, 132, 196, 224), fill=c)
    d.rectangle((0, 28, 256, 100), fill=b if k % 2 else a); mid(d, (128, 64), s, fitf(d, s, 226, 66), a if k % 2 else b); d.rectangle((0, 0, 256, 12), fill=c)
    mid(d, (60, 243), 'NET WT 12 OZ', font(11, 2), b if k != 3 else a); d.rectangle((206, 226, 248, 250), fill='#fff'); [d.line((x, 228, x, 248), fill='#111', width=r.choice([1, 1, 2])) for x in range(209, 246, 4)]
    return m
def spines(i, S=256):
    r = random.Random(i + 90); m = Image.new('RGB', (S, S), '#1a1410'); d = ImageDraw.Draw(m); x = 0
    while x < S:
        w = r.randint(16, 40); h = r.randint(0, 26); c = r.choice(['#5a1f1c', '#1f3a52', '#2f4a34', '#8a6a3a', '#d8cdb4', '#3a2a22', '#6b2f4a', '#b8842c', '#26303c', '#a03a26', '#4f6f7a', '#cfc7b8']); L = r.choice(['#e8d8a4', '#f2ecdc', '#d0a850']) if c not in ('#d8cdb4', '#cfc7b8') else '#3a2a22'
        d.rectangle((x, h, x + w - 2, S), fill=c); d.line((x + 2, h, x + 2, S), fill='#ffffff22'); d.line((x + w - 3, h, x + w - 3, S), fill='#00000088')
        for y in (h + 14, h + 20, 226): d.line((x + 1, y, x + w - 3, y), fill=L, width=2)
        t = Image.new('L', (170, w)); ImageDraw.Draw(t).text((4, w / 2 - 8), r.choice(['THE LONG TIDE', 'HARBOR LIGHTS', 'A HISTORY OF STEEL', 'NORTH RIVER', 'COOKERY', 'NIGHT TRAIN', 'POEMS', 'ATLAS', 'THE QUIET MILE', 'GARDENS', 'SALT & SMOKE', 'ENGINES']), font=font(15, 2), fill=255); t = t.rotate(-90, expand=True); m.paste(L, (x, h + 34), t.crop((0, 0, min(w - 4, t.width), 170))); x += w
    return m
def poster(i, S=512):
    r = random.Random(i + 40); T = [('HARBOR JAZZ', 'EVERY FRIDAY  9 PM'), ('ISLAND FERRY', 'SEE THE CITY FROM THE WATER'), ('NORTH WOODS', 'NATIONAL FOREST'), ('FRESH ROAST', 'GROUND THIS MORNING'), ('CITY MARATHON', '26 MILES, ONE ISLAND'), ('RED ROCK RODEO', 'SPRING SEASON'), ('WASH  DRY  FOLD', 'OPEN ALL NIGHT'), ('LIFT HEAVY', 'NO EXCUSES')][i]
    P = [('#12182e', '#f0b040', '#c8402c'), ('#8fc4d4', '#f6efdc', '#1c4a6a'), ('#e8c890', '#2c5a44', '#123024'), ('#efe2c8', '#5a2e18', '#b8642c'), ('#f4f0e4', '#d8381e', '#1c2a44'), ('#e8a050', '#8a2f1c', '#3a1a14'), ('#dcecec', '#2a7a90', '#143c4c'), ('#17181a', '#e8e4da', '#d8381e')][i]; m = Image.new('RGB', (S, S), P[0]); d = ImageDraw.Draw(m)
    if i == 0: d.ellipse((150, 70, 380, 300), fill=P[1]); d.polygon([(200, 380), (250, 120), (285, 130), (260, 390)], fill=P[2]); d.ellipse((180, 330, 300, 400), fill=P[2])
    elif i == 1: d.ellipse((330, 60, 430, 160), fill=P[1]); [d.rectangle((40 + q * 44, 250 - r.randint(20, 130), 78 + q * 44, 300), fill='#5a93a8') for q in range(10)]; d.rectangle((0, 300, 512, 400), fill=P[2]); d.polygon([(120, 300), (390, 300), (360, 345), (150, 345)], fill=P[1]); d.rectangle((190, 262, 330, 300), fill=P[1])
    elif i == 2: d.ellipse((190, 60, 320, 190), fill='#f6e4b8'); d.polygon([(0, 400), (150, 150), (300, 400)], fill='#7a9a80'); d.polygon([(200, 400), (370, 120), (512, 400)], fill='#5a8068'); [d.polygon([(x, 400), (x + 26, 260 + r.randint(0, 50)), (x + 52, 400)], fill=P[1]) for x in range(-20, 512, 40)]
    elif i == 3: d.ellipse((130, 90, 380, 340), fill=P[2]); d.pieslice((180, 150, 330, 330), 0, 180, fill=P[0]); d.rectangle((180, 210, 330, 245), fill=P[0]); d.arc((300, 215, 365, 280), -90, 90, fill=P[0], width=14)
    elif i == 4: [d.line((60 + q * 55, 380, 160 + q * 40, 80), fill=P[1] if q % 2 else P[2], width=26) for q in range(7)]
    elif i == 5: d.ellipse((160, 60, 350, 250), fill='#f6dca0'); d.polygon([(0, 400), (0, 260), (90, 240), (130, 300), (330, 300), (360, 220), (450, 220), (470, 290), (512, 300), (512, 400)], fill=P[1])
    elif i == 6: [d.ellipse((60 + q * 135, 120, 180 + q * 135, 240), outline=P[1], width=16) for q in range(3)]; [d.ellipse((85 + q * 135, 145, 155 + q * 135, 215), fill='#a8d4dc') for q in range(3)]
    else: d.rectangle((90, 200, 422, 222), fill=P[1]); [d.rectangle((x, 130, x + 34, 292), fill=P[2]) for x in (90, 130, 348, 388)]
    d.rectangle((0, 400, 512, 512), fill=P[2]); f = P[1] if i == 0 else '#fff'; mid(d, (256, 442), T[0], fitf(d, T[0], 460, 66), f if i != 7 else '#fff'); mid(d, (256, 490), T[1], fitf(d, T[1], 440, 22, 2), '#f4ecd8'); d.rectangle((6, 6, 505, 505), outline='#f4ecd8', width=8); return m
def menu(i):
    m = Image.new('RGB', (1024, 512), ['#1c1d1c', '#22292a'][i]); d = ImageDraw.Draw(m); L = [[('BURGERS', [('CLASSIC', '6'), ('DOUBLE', '8'), ('BACON', '9'), ('VEGGIE', '7')]), ('SIDES', [('FRIES', '3'), ('RINGS', '4'), ('SLAW', '2')]), ('DRINKS', [('SODA', '2'), ('SHAKE', '5'), ('COFFEE', '2')])], [('COFFEE', [('DRIP', '3'), ('LATTE', '5'), ('MOCHA', '5'), ('COLD BREW', '5')]), ('BAKERY', [('CROISSANT', '4'), ('CARROT CAKE', '6'), ('COOKIE', '3')]), ('TEA', [('BLACK', '3'), ('MINT', '3'), ('CHAI', '4')])]][i]
    for q, (h, e) in enumerate(L):
        x = 40 + q * 335; d.text((x, 30), h, font=font(56), fill=['#f2b632', '#e8d8b0'][i]); d.line((x, 100, x + 270, 100), fill='#b8322c' if i == 0 else '#8aa89a', width=5)
        for k, (n, p) in enumerate(e): d.text((x, 130 + k * 84), n, font=fitf(d, n, 200, 36, 2), fill='#f2ecdc'); d.text((x + 225, 130 + k * 84), '$' + p, font=font(36, 2), fill='#f2b632')
    return m
def screen(i, S=512):
    m = Image.new('RGB', (S, S), ['#0c1420', '#101c14', '#1a1030', '#0a0a18'][i]); d = ImageDraw.Draw(m); r = random.Random(i)
    if i == 0: d.rectangle((0, 0, S, 60), fill='#24507a'); [d.rectangle((30, 90 + q * 44, 30 + r.randint(160, 440), 108 + q * 44), fill='#9ab8d0' if q % 3 else '#e8c060') for q in range(9)]
    elif i == 1: [d.line((q * 32, 0, q * 32, S), fill='#1c3a28', width=2) for q in range(16)]; [d.line((0, q * 32, S, q * 32), fill='#1c3a28', width=2) for q in range(16)]; p = [(0, 256)] + sum([[(x + 40, 256), (x + 52, 220), (x + 60, 90), (x + 74, 380), (x + 86, 256)] for x in range(0, 440, 110)], []) + [(512, 256)]; d.line(p, fill='#6aff9a', width=7)
    elif i == 2: d.rectangle((0, 350, S, S), fill='#ff5aa0'); [d.line((256, 350, x, S), fill='#ffe05a', width=4) for x in range(-600, 1200, 120)]; d.ellipse((156, 120, 356, 320), fill='#ffb03a'); d.rectangle((0, 330, S, 352), fill='#5ae8ff'); mid(d, (256, 60), 'NEON RUN', font(80), '#5ae8ff')
    else: [d.rectangle((70 + x * 48, 60 + y * 44, 104 + x * 48, 88 + y * 44), fill=['#ff5a5a', '#5aff8a', '#ffe05a'][y]) for x in range(8) for y in range(3)]; d.polygon([(236, 450), (276, 450), (256, 400)], fill='#8ad0ff'); d.line((256, 380, 256, 300), fill='#fff', width=6); mid(d, (256, 34), '042 900', font(40, 2), '#fff')
    return m
def pages():
    a = Image.new('RGB', (1024, 1024)); b = a.copy()
    for i in range(64): a.paste((good(i) if i < 48 else spines(i)).resize((128, 128), Image.LANCZOS), (i % 8 * 128, i // 8 * 128))
    for i in range(8): b.paste(poster(i).resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
    for i in range(2): b.paste(menu(i).resize((512, 256), Image.LANCZOS), (i * 512, 512))
    for i in range(4): b.paste(screen(i).resize((256, 256), Image.LANCZOS), (i * 256, 768))
    return a, b
if __name__ == '__main__': a, b = pages(); o = Image.new('RGB', (2048, 1024)); o.paste(a, (0, 0)); o.paste(b, (1024, 0)); o.save('/tmp/furn/labels.png')
