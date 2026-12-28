"""거리와 건물의 사진 재질을 굽는다. 사진은 모두 Poly Haven의 CC0 자료이고 $PH 폴더(tx = 재질 1k, in = 실내 파노라마 jpg)에 받아 둔다.
실행: python3 tools/street.py [walls rooms road pave grass facade shop awning]"""
import os, sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as blur, binary_closing, binary_dilation, zoom
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from materials import fbm, step, mix, normal, cavity, rgb, save, load, ROOT, F

PH = os.environ.get('PH', '/tmp/st'); T = ROOT + '/assets/tex/'
# 이름: 사진 한 장이 덮는 미터 (scripts/city.gd의 WALLS와 순서가 같다)
WALLS = {'red_brick': 1.4, 'brick_wall_001': 3, 'brick_wall_003': 4, 'red_brick_03': 1, 'brick_wall_10': 1.9, 'sandstone_blocks_08': 3, 'concrete_wall_008': 3, 'beige_wall_001': 3}
ROOMS = ['comfy_cafe', 'decor_shop', 'witsand_woolshop', 'warm_bar', 'bush_restaurant', 'hotel_room', 'relax_inn_seaview_suite', 'wooden_lounge', 'kiara_interior'] # 앞 다섯은 가게, 뒤 넷은 집. 순서와 보는 쪽은 room.gdshaderinc와 같다

def pic(k, m, s=1024):
    a = Image.open(glob.glob(f'{PH}/tx/{k}_{m}.*')[0])
    if a.mode.startswith('I'): a = Image.fromarray((np.asarray(a).astype(F) / 257).astype(np.uint8))
    return np.asarray(a.convert('RGB').resize((s, s), Image.LANCZOS)).astype(F) / 255
def sheet(name, L, nx, q=90):
    h, w = L[0].shape[:2]; o = Image.new('RGB', (w * nx, h * -(-len(L) // nx)))
    for i, a in enumerate(L): o.paste(Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)), (i % nx * w, i // nx * h))
    o.save(T + name + '.webp', quality=q, method=4); print(name, o.size, os.path.getsize(T + name + '.webp') // 1024, 'KB')

def walls():
    C = []; N = []
    for k in WALLS:
        c = pic(k, 'c'); n = pic(k, 'n'); r = pic(k, 'r')[..., 0]
        try: c = c * mix(1, pic(k, 'a')[..., :1], .7)
        except IndexError: pass
        m = c.mean((0, 1)); lo = np.stack([blur(c[..., i], 200, mode='wrap') for i in range(3)], -1); c = c * mix(1, m / lo, .8) # 넓은 밝기 차이를 고르게: 되풀이가 덜 보인다
        C.append(c); N.append(np.stack([n[..., 0], n[..., 1], r], -1))
    sheet('walls', C, 4); sheet('walls_n', N, 4, 92)

# 사진 속 창밖(2048x1024 자리의 다각형, 밝기 문턱, 비치는 정도). 밤에는 이 자리를 어두운 바깥으로 바꾼다
OUT = {2: [([(66, 432), (242, 432), (242, 530), (66, 530)], .4, 1), ([(1190, 390), (1278, 412), (1278, 592), (1190, 592)], .3, 1)],
    4: [([(389, 440), (461, 415), (461, 520), (389, 520)], .22, 1), ([(494, 391), (716, 360), (716, 522), (494, 518)], .22, 1), ([(793, 345), (912, 320), (1050, 318), (1152, 332), (1152, 640), (975, 628), (985, 560), (793, 548)], .22, 1), ([(1216, 345), (1377, 414), (1377, 520), (1284, 530), (1275, 660), (1216, 660)], .22, 1), ([(1386, 428), (1422, 442), (1422, 522), (1386, 522)], .22, 1)],
    5: [([(1040, 262), (1432, 262), (1432, 660), (1040, 660)], .3, .6)],
    6: [([(1160, 462), (1398, 470), (1395, 660), (1168, 666)], .25, 1)],
    7: [([(217, 460), (254, 460), (254, 542), (217, 542)], .4, 1), ([(522, 455), (570, 455), (570, 542), (522, 542)], .4, 1), ([(730, 474), (750, 474), (750, 514), (730, 514)], .4, 1), ([(1268, 436), (1340, 432), (1340, 550), (1268, 552)], .4, 1), ([(1694, 442), (1735, 442), (1735, 538), (1694, 538)], .5, 1)],
    8: [([(750, 382), (918, 332), (922, 432), (936, 476), (922, 640), (750, 602)], .2, 1), ([(1123, 336), (1427, 344), (1422, 474), (1123, 464)], .25, 1)]}
def rooms():
    from scipy import ndimage as nd
    o = Image.new('RGBA', (2048 * 3, 1024 * 3))
    for i, k in enumerate(ROOMS):
        a = Image.open(f'{PH}/in/{k}.jpg').convert('RGB').resize((2048, 1024), Image.LANCZOS); b = np.asarray(a).astype(F) / 255; b = b * (.36 / b.mean()) ** .8; b = np.clip(mix(b.mean(-1, keepdims=True), b, .5 if k == 'warm_bar' else .85), 0, 1); w = np.zeros((1024, 2048), F)
        for p, t, s in OUT.get(i, []):
            m = Image.new('L', (2048, 1024)); ImageDraw.Draw(m).polygon(p, fill=255); w = np.maximum(w, nd.binary_opening((np.asarray(m) > 0) & (b.mean(-1) > t), iterations=1) * s)
        w = np.clip(nd.gaussian_filter(w, 1.2), 0, 1); g = b.mean(-1, keepdims=True); soft = nd.gaussian_filter(g, (3, 3, 0)) * .6 + .28; b = mix(b, soft * np.array([.95, 1, 1.05]), (w * (i != 5))[..., None]) # 낮의 창밖은 들판 대신 뿌연 도시 빛
        o.paste(Image.fromarray((np.clip(np.dstack([b, 1 - w]), 0, 1) * 255 + .5).astype(np.uint8)), (i % 3 * 2048, i // 3 * 1024))
    o.save(T + 'rooms.webp', quality=84, method=4, exact=True); print('rooms', o.size, os.path.getsize(T + 'rooms.webp') // 1024, 'KB')

def bomb(k, S, n, seed, ms='cnrh'):
    """사진을 어긋나게 겹쳐 되풀이가 안 보이는 큰 타일을 만든다. n = 한 변에 든 사진 수"""
    s = S // n; r = np.random.default_rng(seed); P = {m: np.tile(pic(k, m, s), (n, n, 1))[:S, :S] for m in ms if glob.glob(f'{PH}/tx/{k}_{m}.*')}
    if S % n: P = {m: np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((S, S), Image.LANCZOS)).astype(F) / 255 for m, a in P.items()}
    out = {m: a.copy() for m, a in P.items()}
    for q in range(5):
        w = step(-.12, .12, fbm(S, seed + q, 1.6, 2, 40) - .15)[..., None]; o = r.integers(0, S, 2)
        for m in P:
            a = np.roll(P[m], tuple(o), (0, 1))
            if q % 2: a = np.rot90(a); a = np.stack([1 - a[..., 1], a[..., 0], a[..., 2]], -1) if m == 'n' else a # 반은 눕혀서 금이 한 방향으로만 나지 않게
            out[m] = mix(out[m], a, w)
    return out

def even(c, r=160, k=.8):
    m = c.mean((0, 1)); return c * mix(1, m / np.stack([blur(c[..., i], r, mode='wrap') for i in range(3)], -1), k)

def road():
    S = 2048; A = bomb('asphalt_02', S, 3, 5); B = bomb('asphalt_04', S, 2, 6); w = step(.35, .75, fbm(S, 77, 1.7, 1, 9))[..., None]; nz = lambda a: even(a) / a.mean() # 금 간 곳은 군데군데만
    A = {'c': mix(nz(B['c']) ** 1.5, nz(A['c']), w), 'n': mix(B['n'], A['n'], w), 'r': mix(B['r'], A['r'], w)}; c = A['c']; g = c.mean(-1, keepdims=True); c = mix(g, c, .25) * np.array([1.02, 1.0, .965], F); save('asphalt', c * (.30 / c.mean())); save('asphalt_n', A['n']); save('asphalt_r', A['r'][::2, ::2])

def pave():
    """뉴욕식 콘크리트 인도: 사진 콘크리트를 1.33m 판으로 자르고 판마다 색과 방향을 달리한다"""
    S = 2048; N = 3; B = S / N; r = np.random.default_rng(12); A = bomb('asphalt_04', S, 1, 8); y, x = np.mgrid[0:S, 0:S].astype(F); cy, cx = np.minimum(y // B, 2).astype(int), np.minimum(x // B, 2).astype(int)
    w = fbm(S, 13, 1.5, 6) * 1.1; e = np.minimum(np.minimum(x % B, B - x % B), np.minimum(y % B, B - y % B)) + w; body = step(3, 8, e); lip = step(42, 34, e) * body
    c = even(A['c'], 300, .7); per = lambda s: r.random((N, N)).astype(F)[cy, cx] * s; c = c / c.mean() * mix(rgb('#8f8b82'), rgb('#a9a59a'), per(1)[..., None])
    wx, wy = fbm(S, 23, 1.7, 3) * 34, fbm(S, 24, 1.7, 3) * 34; from materials import cells; dc, _ = cells(S, 9, 25, (wy, wx)); crack = step(3.2, .8, dc[..., 1] - dc[..., 0]) * (r.random((N, N)) < .3)[cy, cx]
    gum = np.zeros((S, S), F)
    for _ in range(46): a, b, t = r.integers(0, S), r.integers(0, S), 5 + r.random() * 9; gum = np.maximum(gum, step(t, t * .6, np.hypot((x - a) * (.8 + r.random() * .5), y - b)))
    grime = step(-.4, 2.0, fbm(S, 16, 1.7, 1, 16)); c = c * (1 + lip * .05 - grime * .16)[..., None]; c = mix(c, c * .62, gum[..., None] * .7); c = mix(rgb('#46423a') * (1 + w[..., None] * .06), c, body[..., None]); c = mix(c, rgb('#3e3b35'), crack[..., None] * .8)
    h = body * 1.0 - crack * .5; n = normal(blur(h, 1.0, mode='wrap'), 1.6) + (A['n'] - A['n'].mean((0, 1))) * .9; save('pave', c * mix(1, cavity(h, 8, .4), .8)[..., None]); save('pave_n', n); save('pave_r', np.repeat(np.clip(A['r'][..., :1] * .9 + (1 - body[..., None]) * .1, 0, 1), 3, -1)[::2, ::2])

def grass():
    S = 1024; a = bomb('leafy_grass', S, 1, 3); b = bomb('sparse_grass', S, 1, 4); g = lambda q: q.mean(-1, keepdims=True); L = even(a['c']); green = np.clip((L[..., 1:2] - L[..., 0:1]) * 9 + .55, 0, 1); l = g(L) / g(L).mean()
    c = l ** 1.15 * mix(rgb('#8a8866'), rgb('#7c9460'), green); c = c * mix(1, g(even(b['c'])) / g(b['c']).mean(), .35); k = .74 / np.quantile(c[..., 1], .97); save('grass', c * k); save('grass_n', a['n'])

def facade(kind, seed):
    """창 그림은 그대로 두고 벽은 빛바램과 때만 남긴다. 실제 벽돌과 돌은 wall.gdshader가 실물 크기로 입힌다.
    _r: R = 사진을 입힐 벽, G = 거칠기, B = 창이 뚫린 자리"""
    m = load(kind); H = load(kind + '_h')[..., 0]; R = load(kind + '_r')[..., 0]; S = m.shape[0]; R = zoom(R, S / R.shape[0], order=1)
    dark = H < (.5 if kind == 'glass' else .3); win = dark & (R < .5); win = binary_closing(np.pad(win, 40, mode='wrap'), np.ones((25, 25)))[40:-40, 40:-40]
    flat = (step(.05, .02, np.abs(H - .627)) * step(.8, .88, R)) * (1 - win) if kind != 'office' else ((R > .85) & ~win).astype(F) * step(.05, .02, np.minimum(np.abs(H - .627), np.abs(H - .25)))
    fine = fbm(S, seed, .85); big = fbm(S, seed + 1, 1.7, 1, 14); run = blur(fbm(S, seed + 3, 1.1, 6), (110, 1.6), mode='wrap'); run /= run.std(); soot = step(.5, 2.6, run) * (.30 if kind != 'glass' else .08)
    dirt = 1 - soot - step(.0, 2.2, big) * .14; under = cavity(H, 14, 1.3); wallc = np.ones(3, F) * .72
    trim = m.mean(-1, keepdims=True); m = np.where(win[..., None], m, mix(trim, m, .55)) # 창틀과 돌림띠의 색을 가라앉힌다
    m = mix(m * (1 + fine * .03)[..., None], np.broadcast_to(wallc, m.shape), flat[..., None]) * np.where(win, 1, dirt * under)[..., None]
    save(kind, m); save(kind + '_n', normal(blur(H, .7, mode='wrap'), 3.4)); save(kind + '_r', np.stack([flat, R, win.astype(F)], -1))

def shop():
    """가게 앞 여덟 가지(한 칸 5m x 3.7m). shops: 색, shops_n: RG 노멀, B 유리"""
    S = 1024; C = []; N = []; X = S / 5.0; Y = S / 3.7; steel = pic('concrete_floor_worn_001', 'c').mean(-1); steel = steel / steel.mean(); plas = pic('asphalt_04', 'c').mean(-1); plas = plas / plas.mean(); brick = pic('red_brick_03', 'c'); bh = pic('red_brick_03', 'h')[..., 0]; B5 = np.asarray(Image.fromarray((np.tile(brick, (4, 5, 1)) * 255).astype(np.uint8)).resize((S, S), Image.LANCZOS)).astype(F) / 255; BH5 = np.asarray(Image.fromarray((np.tile(bh, (4, 5)) * 255).astype(np.uint8)).resize((S, S), Image.LANCZOS)).astype(F) / 255; stone = pic('sandstone_blocks_08', 'c'); sh = pic('sandstone_blocks_08', 'h')[..., 0]
    P = [('#23302a', 'paint', 'w'), ('#1c1d1f', 'steel', 'd'), ('#5b2a26', 'paint', 'w'), ('#c9c0ad', 'paint', 'd'), ('#1f2a3b', 'paint', 'w'), ('#6b6a66', 'steel', 's'), ('#4a3626', 'wood', 'd'), ('#7d7f7a', 'steel', 'w')]
    for i, (col, mat, kind) in enumerate(P):
        r = np.random.default_rng(100 + i); hgt = Image.new('L', (S, S), 90); dh = ImageDraw.Draw(hgt); gls = Image.new('L', (S, S), 0); dg = ImageDraw.Draw(gls); own = Image.new('L', (S, S), 0); do = ImageDraw.Draw(own)
        def R(d, x0, y0, x1, y1, v): d.rectangle([x0 * X, S - y1 * Y, x1 * X - 1, S - y0 * Y - 1], fill=v) # 미터, y는 바닥에서
        side = .34; R(do, 0, 0, side, 3.7, 1); R(do, 5 - side, 0, 5, 3.7, 1); R(dh, 0, 0, side, 3.7, 140); R(dh, 5 - side, 0, 5, 3.7, 140) # 기둥은 벽돌이나 돌
        R(do, 0, 0, side, .32, 2); R(do, 5 - side, 0, 5, .32, 2)
        R(dh, side, 2.98, 5 - side, 3.62, 130); R(dh, side, 3.5, 5 - side, 3.7, 170); R(dh, side + .12, 3.05, 5 - side - .12, 3.42, 112) # 간판 띠와 처마 몰딩
        dx0 = 3.42; wx0 = side + .08; top = 2.9; kick = .52 if kind != 'd' else .26
        if kind == 's':
            for q in range(0, 40): R(dh, side + .05, q * .075, 5 - side - .05, q * .075 + .045, 128); R(do, side + .05, 0, 5 - side - .05, 2.92, 3)
        else:
            def glass(x0, y0, x1, y1): R(dh, x0 - .055, y0 - .055, x1 + .055, y1 + .055, 150); R(dh, x0, y0, x1, y1, 40); R(dg, x0, y0, x1, y1, 255)
            tr = 2.3; n = 2 if i % 3 else 3; L = (dx0 - .1 - wx0) / n
            for q in range(n):
                a = wx0 + q * L + .055; b = wx0 + (q + 1) * L - .02; glass(a, kick + .1, b, tr - .04)
                m = 2 if i % 2 else 1
                for z in range(m): w = (b - a) / m; glass(a + z * w + (.03 if z else 0), tr + .08, a + (z + 1) * w - (.03 if z < m - 1 else 0), top - .02)
                if kind == 'w': R(dh, a + .04, .1, b - .04, kick - .06, 70); R(dh, a + .1, .16, b - .1, kick - .12, 100) # 아래 나무판
            R(dh, dx0, 0, 4.62, top, 60); R(do, dx0, 0, 4.62, tr, 4); glass(dx0 + .2, .34 if kind == 'w' else .16, 4.62 - .2, tr - .16); glass(dx0 + .06, tr + .08, 4.62 - .06, top - .02); R(dh, 4.30, .95, 4.36, 1.35, 230); R(do, 4.30, .95, 4.36, 1.35, 5)
        h = np.asarray(hgt).astype(F) / 255; g = np.asarray(gls).astype(F) / 255; o = np.asarray(own); fine = fbm(S, 200 + i, .9); mid = fbm(S, 220 + i, 1.5, 3); run = blur(fbm(S, 240 + i, 1.1, 4), (70, 1.4)); run /= run.std(); y = 1 - np.linspace(0, 1, S, dtype=F)[:, None] # 바닥에서 위로
        base = np.broadcast_to(rgb(col), (S, S, 3)).copy(); wearn = steel if mat != 'wood' else blur(np.random.default_rng(9).standard_normal((S, S)).astype(F), (34, .8)) * 2.2 + 1; c = base * mix(1, wearn, .55 if mat != 'wood' else .8)[..., None]; det = np.zeros((S, S), F)
        chip = step(1.5, 2.1, mid * .8 + fine * .5) * step(.32, .02, y) * (mat == 'paint'); c = mix(c, rgb('#7b7468') * plas[..., None], chip[..., None] * .7)
        if i in (0, 3, 4, 7): c[o == 1] = (B5 * [1, .55, .8, 1.25][(0, 3, 4, 7).index(i)])[o == 1]; det = np.where(o == 1, BH5 * .16, det)
        elif i in (2, 5): c[o == 1] = (stone * .85)[o == 1]; det = np.where(o == 1, sh * .1, det)
        c[o == 2] = (rgb('#6f6b64') * plas[..., None])[o == 2]; c[o == 3] = (rgb('#8b8d8b') * steel[..., None])[o == 3]; c[o == 4] = c[o == 4] * (.8 if kind != 'd' else .6); c[o == 5] = rgb('#b9b2a0')
        if kind == 's': # 셔터에 난 녹물과 낙서 자국
            tag = Image.new('L', (S, S), 0); dt = ImageDraw.Draw(tag)
            for q in range(3): pts = [(280 + q * 150 + r.random() * 130, 480 + r.random() * 240) for _ in range(9)]; dt.line(pts, fill=255, width=9, joint='curve')
            tag = np.asarray(tag.filter(ImageFilter.GaussianBlur(3))).astype(F) / 255 * (o == 3); c = mix(c, rgb('#2c3f55'), tag[..., None] * .75)
        ao = cavity(h, 16, 1.6) * cavity(h, 5, .8); dirt = 1 - step(.5, 2.4, run) * .22 - step(.12, .0, y) * .28 * (1 + mid * .3); c = c * (ao * dirt)[..., None]; c = c * (1 - g)[..., None] + g[..., None] * .02
        n = normal(blur(h, .8) * (S / 1024) * 1.0 + det + fine * .004 * (1 - g), 3.2); C.append(c); N.append(np.stack([n[..., 0], n[..., 1], g], -1))
    sheet('shops', C, 4); sheet('shops_n', N, 4, 94)

def cast():
    """기둥, 처마, 지붕 물건에 입히는 콘크리트"""
    a = bomb('asphalt_04', 1024, 1, 9, 'c'); c = even(a['c'], 200, .6).mean(-1, keepdims=True); c = (c / c.mean()) ** .5; save('cast', np.clip(c / c.mean() * .88, 0, 1) * np.array([1, .99, .97], F))

def sign():
    """간판: 햇빛에 바랜 칠과 빗물 자국"""
    m = load('sign'); S = m.shape[0]; g = m.mean(-1, keepdims=True); run = blur(fbm(S, 301, 1.1, 5), (26, .8), mode='wrap'); run /= run.std(); fine = fbm(S, 302, .9)
    c = mix(g, m, .70) * .86 * (1 - step(.6, 2.6, run) * .28 + fine * .025)[..., None]; c = mix(c, rgb('#8d8577'), step(1.9, 2.6, fbm(S, 303, 1.2, 6) + fine * .3)[..., None] * .5)
    a = np.asarray(Image.open(T + 'sign.png').convert('RGBA')).copy(); a[..., :3] = (np.clip(c, 0, 1) * 255 + .5).astype(np.uint8); Image.fromarray(a).save(T + 'sign.png')

def awning():
    """천막 여덟 가지: 빛바랜 단색과 줄무늬. 위 0.12는 옆면"""
    a = np.asarray(Image.open(T + 'awning.png').convert('RGBA')).copy(); H, W = a.shape[:2]; B = H // 8; r = np.random.default_rng(4); weave = np.asarray(Image.open(T + 'weave.png').convert('L').resize((W, H))).astype(F) / 255
    for i, (p, q) in enumerate([('#2c4a3b', None), ('#6e2c2a', '#cfc6b2'), ('#24324a', None), ('#2a2a2c', None), ('#7a2f2b', None), ('#2f4f4a', '#cbc4b2'), ('#8a7a5c', None), ('#26364f', '#c9c3b4')]):
        x = np.arange(W); c = np.broadcast_to(rgb(p), (B, W, 3)).copy()
        if q: c[:, (x // (W // 8)) % 2 == 1] = rgb(q)
        c = c * (.72 + weave[i * B:(i + 1) * B] * .55)[..., None] * (1 + fbm(256, 60 + i, 1.4, 2)[:B, :W] * .05)[..., None]; a[i * B:(i + 1) * B, :, :3] = (np.clip(c, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a).save(T + 'awning.png')

if __name__ == '__main__':
    J = {'walls': walls, 'rooms': rooms, 'road': road, 'pave': pave, 'grass': grass, 'awning': awning, 'cast': cast, 'sign': sign, 'shop': shop, 'glass': lambda: facade('glass', 40), 'office': lambda: facade('office', 50), 'brick': lambda: facade('brick', 60), 'deco': lambda: facade('deco', 70)}
    for k in sys.argv[1:] or J: J[k]()
