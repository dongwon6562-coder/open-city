"""공장, 부두, 주유소의 재질과 시골 흙길 재질(Poly Haven, CC0). 받기: ph.py tex 1k /tmp/yd 이름… → python3 tools/yard.py yard land"""
import sys, os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from street import sheet, T
P = os.environ.get('YD', '/tmp/yd') + '/'
def pic(k, m, s=1024):
    for e in ('jpg', 'png'):
        if os.path.exists(P + k + '_' + m + '.' + e): return np.asarray(Image.open(P + k + '_' + m + '.' + e).convert('RGB').resize((s, s), Image.LANCZOS)).astype('f4') / 255
    return np.ones((s, s, 3), 'f4')
def yard():
    """0 골판 벽 1 녹슨 골함석 2 컨테이너 옆면 3 셔터 문 4 녹 5 얼룩진 콘크리트 6 공장 벽돌 7 칠한 철판. 4와 6 말고는 밝기와 녹만 남겨 색을 입힌다. 법선 그림의 파랑 = 거칠기"""
    C, N = [], []; S = 512
    for k, keep, lum in [('box_profile_metal_sheet', .0, .62), ('worn_corrugated_iron', .5, .56), ('container_side', .0, .62), ('painted_metal_shutter', .1, .60), ('rust_coarse_01', 1, 0), ('concrete_wall_006', .45, .60), ('factory_brick', 1, 0), ('green_metal_rust', 0, .64)]:
        c, n, h, a, r = pic(k, 'c', S), pic(k, 'n', S), pic(k, 'h', S)[..., 0], pic(k, 'a', S)[..., :1], pic(k, 'r', S)[..., 0]
        g = c.mean(-1, keepdims=True); m = g.mean()
        if k == 'green_metal_rust': # 바탕 초록은 빼고 녹슨 자리만 남긴다
            w = np.clip((c[..., :1] - c[..., 1:2] * .92) * 14, 0, 1); g = g * (1 - w) + m * w; c = g / m * lum * (1 - w * .55) * (1 - w + w * np.array([1.15, .72, .45]))
        else:
            c = g + (c - g) * keep
            if lum: c = c * lum / c.mean()
        if k in ('box_profile_metal_sheet', 'container_side'): # 골의 옆면과 바닥을 어둡게: 멀리서도 골이 보인다
            hh = (h - h.min()) / max(np.ptp(h), 1e-3); c = c * (.72 + .34 * hh[..., None]) * (1 - .22 * np.abs(n[..., :1] * 2 - 1))
        c = c * (.4 + .6 * a); C.append(np.clip(c, 0, 1)); N.append(np.stack([n[..., 0], n[..., 1], r], -1)); print(k, C[-1].mean((0, 1)).round(2), 'n', n.std((0, 1)).round(2))
    sheet('yard', C, 4, 92); sheet('yard_n', N, 4, 92)
def land():
    """land.webp 아래에 한 줄(네 겹)을 더한다. 8 자갈 섞인 흙길 9 돌 박힌 마른 흙 10 마른 진흙 11 낡은 콘크리트 바닥"""
    C, N = [], []; S = 1024
    for k in ('gravel_ground_01', 'dry_ground_rocks', 'dry_mud_field_001', 'concrete_floor_worn_001'):
        c, n, h, a = pic(k, 'c'), pic(k, 'n'), pic(k, 'h')[..., 0], pic(k, 'a')[..., :1]; c = c * (.3 + .7 * a); m = c.mean((0, 1)); c = c * (.35 + .65 * m / np.stack([blur(c[..., i], 170, mode='wrap') for i in range(3)], -1))
        lo, hi = np.percentile(h, [1, 99]); h = np.clip((h - lo) / max(hi - lo, 1e-3), 0, 1); C.append(np.clip(c, 0, 1)); N.append(np.stack([n[..., 0], n[..., 1], h], -1)); print(k, C[-1].mean((0, 1)).round(2))
    for f, L in (('land', C), ('land_n', N)):
        o = np.asarray(Image.open(T + f + '.webp').convert('RGB')).astype('f4') / 255; L0 = [o[y * S:(y + 1) * S, x * S:(x + 1) * S] for y in range(2) for x in range(4)]; sheet(f, L0 + L, 4, 92)
if __name__ == '__main__':
    for k in sys.argv[1:]: globals()[k]()
