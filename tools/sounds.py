#!/usr/bin/env python3
"""녹음에서 게임 소리를 만든다: python3 tools/sounds.py 녹음폴더  → assets/snd/*.ogg
녹음폴더에는 tdc/와 tdc2/(The Designer's Choice, CC0), car/(muted.io, CC0), mus/(Loyalty Freak Music과 HoliznaCC0, CC0), gun/(Still North Media, CC0), ny/(radio aporee, 공용)가 있다. 출처는 assets/snd/CREDITS.txt"""
import subprocess, sys, os, glob
import numpy as np
from scipy import signal
S = 44100; SRC = sys.argv[1]; OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'snd'); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def load(p, ch=1, a=0, n=None):
    c = ['ffmpeg', '-v', 'error', '-ss', str(a)] + (['-t', str(n)] if n else []) + ['-i', p, '-ac', str(ch), '-ar', str(S), '-f', 'f32le', '-']
    x = np.frombuffer(subprocess.run(c, capture_output=True, stdin=subprocess.DEVNULL).stdout, np.float32).astype(np.float64)
    return x.reshape(-1, ch) if ch > 1 else x
def tdc(k, **q): return load(f'{SRC}/tdc/{k}.mp3', **q)
def gun(d, f): return load(f'{SRC}/gun/Prepared SFX Library/{d}/{f}.wav')
def rms(x): return np.sqrt((x ** 2).mean() + 1e-12)
def hp(x, f): return signal.sosfiltfilt(signal.butter(2, f, 'hp', fs=S, output='sos'), x, axis=0)
def lp(x, f): return signal.sosfiltfilt(signal.butter(2, f, 'lp', fs=S, output='sos'), x, axis=0)
def fade(x, a=.002, b=.03):
    x = x.copy(); n = int(a * S); m = min(int(b * S), len(x)); w = np.linspace(0, 1, n) if n else np.ones(0); v = np.linspace(1, 0, m) ** 1.5
    if x.ndim > 1: w = w[:, None]; v = v[:, None]
    x[:n] *= w; x[-m:] *= v; return x
def save(name, x, peak=.9, q=4, level=None):
    x = x - x.mean(axis=0)
    if level: x = np.tanh(x / rms(x) * level / .9) * .9
    else: x = x / np.abs(x).max() * peak
    ch = 1 if x.ndim == 1 else x.shape[1]
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(S), '-ac', str(ch), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{name}.ogg'], input=x.astype(np.float32).tobytes())
    print(f'{name:10} {len(x) / S:5.2f}s')
## 조용하다가 갑자기 커지는 순간들
def hits(x, gap=.18, thr=.25):
    h = 256; e = np.array([np.abs(x[i:i + h]).max() for i in range(0, len(x) - h, h)]); out = []; last = -9e9; top = e.max()
    for i in range(1, len(e)):
        if e[i] > top * thr and e[i] > 2.2 * e[max(0, i - 6):i].mean() and (i - last) * h > gap * S: out.append(max(0, i * h - int(.004 * S))); last = i
    return out
def cut(x, at, sec, b=.06): return fade(x[at:at + int(sec * S)], .001, b)
## 끝과 처음을 겹쳐 이어지는 소리로
def loop(x, over=.5):
    n = int(over * S); t = np.linspace(0, np.pi / 2, n); t = t if x.ndim == 1 else t[:, None]
    y = x[:-n].copy(); y[:n] = x[:n] * np.sin(t) + x[-n:] * np.cos(t); return y
## 튀는 소리(말소리, 경적)가 가장 적은 구간
def calm(x, sec):
    m = x if x.ndim == 1 else x.mean(1); h = S // 5; e = np.array([rms(m[i:i + h]) for i in range(0, len(m) - h, h)]); w = int(sec * 5); med = np.median(e)
    c = [np.percentile(e[i:i + w], 98) / (np.median(e[i:i + w]) + 1e-9) + abs(np.log(np.median(e[i:i + w]) / med)) * .5 for i in range(0, max(1, len(e) - w), 5)]; i = int(np.argmin(c)) * 5 * h
    return x[i:i + int(sec * S)]

def guns():
    n = 0
    for d, f in [('Walther PPQ', 'X_39P'), ('1911', 'A_42P'), ('Bersa', 'F_47P')]: # 가까이에서 쏜 권총
        x = gun(d, f); h = hits(x, 1.0, .5)
        for a in h[:2 if n < 2 else 1]: y = cut(x, a, 1.1, .7); y = np.tanh(y / np.abs(y).max() * 2.2); save(f'shot{n}', y, .95); n += 1
    x = gun('1911', 'A_34P'); save('shotfar', lp(cut(x, hits(x, 1.0, .5)[0], 1.8, 1.2), 5200), .9)
    for i, (d, f) in enumerate([('Nova', 'O_21P'), ('Mossberg', 'N_30P')]): x = gun(d, f); y = cut(x, hits(x, 1.0, .5)[0], 1.5, 1.0); save(f'boom{i}', np.tanh(y / np.abs(y).max() * 2.6), .97)
    x = tdc('Bullets_0')
    for i, a in enumerate(hits(x, .5, .3)[:4]): save(f'ping{i}', cut(x, a, .5, .3), .8)
    x = tdc('Doors_35'); y = tdc('Metal_57'); a = cut(hp(x, 700), hits(x, .3, .4)[0], .12); c = cut(hp(y, 900), hits(y, .4, .4)[0], .14); r = np.zeros(int(.62 * S)); r[:len(a)] += a / np.abs(a).max(); r[int(.36 * S):int(.36 * S) + len(c)] += c / np.abs(c).max(); save('reload', r, .7)

def guns2(): # 1.4.5: 기관단총, 소총, 산탄총 펌프, 탄피, 장전
    x = gun('Carl Gustav M45', 'G_20P'); h = hits(x, .4, .5); print('기관단총', len(h), [round(a / S, 2) for a in h])
    src = [(x, a) for a in h[:3]]
    for f2 in ['G_22P', 'G_24P']:
        if len(src) < 3: y = gun('Carl Gustav M45', f2); src += [(y, a) for a in hits(y, .4, .5)[:2]]
    for i, (y, a) in enumerate(src[:3]): z = hp(cut(y, a, .5, .38), 90); save(f'smg{i}', np.tanh(z / np.abs(z).max() * 2.0), .9)
    for i, (d, f2) in enumerate([('Tikka', 'W_24P'), ('Mosin Nagant', 'M_26P')]): x = gun(d, f2); y = cut(x, hits(x, 1.0, .5)[0], 1.6, 1.1); save(f'rifle{i}', np.tanh(y / np.abs(y).max() * 2.8), .97)
    x = tdc('Doors_35'); y = tdc('Metal_57'); a = cut(hp(x, 500), hits(x, .3, .4)[0], .13); c = cut(hp(y, 900), hits(y, .4, .4)[0], .14); a /= np.abs(a).max(); c /= np.abs(c).max()
    r = np.zeros(int(.42 * S)); r[:len(a)] += a; r[int(.17 * S):int(.17 * S) + len(c)] += c * .8; save('pump', r, .8)
    r = np.zeros(int(.16 * S)); r[:len(a)] += a; save('shellin', r, .6)
    for i in range(2): # 탄피: 가늘고 높은 쇳소리가 두 번 튄다
        z = hp(signal.resample(y[hits(y, .4, .4)[i]:][:int(.5 * S)], int(.5 * S / (2.6 + i * .3))), 3200); z = fade(z[:int(.12 * S)], .001, .09); z /= np.abs(z).max(); r = np.zeros(int(.42 * S)); r[:len(z)] += z; k = int((.13 + .03 * i) * S); r[k:k + len(z)] += z * .5; k = int((.22 + .03 * i) * S); r[k:k + len(z)] += z * .25; save(f'shell{i}', r, .6)

def cars():
    x = tdc('Destruction_0'); save('crunch', cut(x, 0, 3.4, 1.8), .95)
    y = tdc('Destruction_3'); e = np.array([rms(y[i:i + 2205]) for i in range(0, len(y) - 2205, 2205)]); a = int(np.argmax(np.diff(np.log(e + 1e-3)) * (np.arange(len(e) - 1) > 60))) * 2205
    save('crash0', cut(y, a, 1.6, 1.0), .95); save('crash1', cut(x, int(2.78 * S), 1.5, 1.0), .95)
    m = tdc('Metal_45'); h = hits(m, .5, .35)
    for i in range(3): save(f'bump{i}', cut(lp(m, 3800), h[i * 2 % len(h)], .45, .3), .85)
    save('glass', cut(tdc('Glass_1'), int(.02 * S), 1.15, .4) + 0, .9)
    x = tdc('Vehicles_10'); save('door_in', np.concatenate([fade(tdc('Vehicles_11')), np.zeros(int(.35 * S)), fade(x)]), .85); save('door_out', np.concatenate([fade(tdc('Vehicles_11')), np.zeros(int(.5 * S)), fade(x)]), .85)
    x = tdc('Vehicles_22'); h = hits(x, .25, .5); save('horn', cut(x, h[1], .5, .08), .8); save('hornlong', cut(x, 0, 1.15, .1), .8)
    save('start', cut(tdc('Vehicles_4'), 0, 1.7, .5), .8)
    # 타이어: 급정거 녹음에서 끼익 하는 부분
    x = tdc('Vehicles_35'); y = hp(x[int(1.5 * S):int(2.92 * S)], 300); save('skid', loop(y, .45), level=.2)
    x = tdc('Vehicles_24', a=20, n=40); save('tyre', loop(calm(x, 6), 1), level=.2)
    x = tdc('Vehicles_18'); save('pass', loop(x[int(4.4 * S):int(7.4 * S)], 1), level=.2)
    x = tdc('Vehicles_34'); save('siren', loop(hp(x[int(.1 * S):int(5.3 * S)], 350), .25), level=.2)
    # 구급차 같은 먼 사이렌
    x = load(f'{SRC}/ny/aporee_63719_73383.wav', a=20, n=26); save('sirenfar', fade(lp(x, 2600), 2, 4), level=.12)

## 엔진: 진짜 차의 회전수가 오르내리는 녹음에서, 회전수가 다른 다섯 구간을 골라 고르게 펴고 이어 붙인다
def new(k, **q): return load(f'{SRC}/tdc2/{k}.mp3', **q)
def track(x, hop=.02, nw=8192): # 이웃한 순간의 스펙트럼을 로그 축에서 맞대어 회전수의 상대 변화를 잰다
    H = int(hop * S); w = np.hanning(nw); g = np.exp(np.arange(np.log(30), np.log(1500), .002)); X = np.pad(x, nw // 2); L = []
    for i in range(0, len(x), H):
        v = np.log(np.interp(g, np.fft.rfftfreq(nw * 4, 1 / S), np.abs(np.fft.rfft(X[i:i + nw] * w, nw * 4))) + 1e-6); v -= signal.fftconvolve(v, np.hanning(121) / 60, 'same'); L.append(np.maximum(v, 0))
    L = np.array(L); d = [0.]; M = 30
    for i in range(1, len(L)): a = L[max(0, i - 5)]; d.append((np.argmax([(a[M:-M] * L[i][M + k:len(g) - M + k]).sum() for k in range(-M, M + 1)]) - M) * .002 / min(i, 5))
    return np.cumsum(signal.medfilt(d, 9))
def flat(x, r): # 회전수가 변하는 구간을 가운데 회전수로 편다
    n = len(x); R = np.interp(np.arange(n), np.linspace(0, n - 1, len(r)), signal.savgol_filter(r, min(len(r) // 2 * 2 - 1, 15), 2)); R -= R[n // 2]; u = np.cumsum(np.exp(R)); t = np.interp(np.arange(int(u[-1])), u, np.arange(n))
    up = signal.resample_poly(x, 4, 1); y = np.interp(t * 4, np.arange(len(up)), up); return y / np.sqrt(signal.fftconvolve(y ** 2, np.hanning(int(.25 * S)) / (.125 * S), 'same') + 1e-9)
def weave(y, sec, grain, xf): # 조각의 위상을 맞춰 이어 붙인다. 되풀이가 들리지 않게 조각 자리를 섞는다
    G = min(int(grain * S), int(len(y) * .72)); X = min(int(xf * S), G // 3); w = np.sin(np.linspace(0, np.pi / 2, X)); seek = int(S / 24); lo = lp(y, 500); out = y[:G].copy(); lout = lo[:G].copy(); last = -1
    while len(out) < int((sec + .6) * S):
        for _ in range(9):
            p = int(rng.integers(0, max(1, len(y) - G - seek)))
            if abs(p - last) > S * .05: break
        last = p; p += 3 * int(np.argmax([(lout[-X:] * lo[p + k:p + k + X]).sum() / (rms(lo[p + k:p + k + X]) + 1e-9) for k in range(0, seek, 3)])); g = y[p:p + G]; gl = lo[p:p + G]
        out[-X:] = out[-X:] * w[::-1] + g[:X] * w; lout[-X:] = lout[-X:] * w[::-1] + gl[:X] * w; out = np.concatenate([out, g[X:]]); lout = np.concatenate([lout, gl[X:]])
    N = int(sec * S); N += 2 * int(np.argmax([(lout[:X] * lout[N + k:N + k + X]).sum() for k in range(0, seek, 2)])); z = out[:N].copy(); z[:X] = out[:X] * w + out[N:N + X] * w[::-1]; return z
ENG = {'v8': [(10.45, 12.45, 40, 52, .74), (44.45, 45.3, 50, 60, 1), (45.9, 46.7, 60, 70, 1), (47.0, 47.7, 84, 96, 1), (47.9, 48.6, 108, 124, 1)],
       'v6': [(6.6, 9.0, 24, 34, 1), (10.2, 12.4, 36, 46, 1), (13.0, 15.4, 47, 57, 1), (17.6, 18.9, 57, 67, 1), (19.2, 19.62, 78, 98, 1)]}
def engine():
    for k, L in ENG.items():
        src = load(f'{SRC}/car/pack.mp3') if k == 'v8' else new('rev'); at = []
        for i, (a, b, lo, hi, sh) in enumerate(L):
            x = src[int(a * S):int(b * S)]; y = hp(flat(x, track(x)), 26); short = b - a < .6; z = weave(y, 2.6, .2 if short else .42, .05 if short else .09)
            if sh != 1: z = np.interp(np.arange(0, len(z) - 1, sh), np.arange(len(z)), z)
            F = np.abs(np.fft.rfft(z * np.hanning(len(z)), 1 << 19)); f = np.fft.rfftfreq(1 << 19, 1 / S); m = (f > lo) & (f < hi); at.append(f[m][np.argmax(F[m])]); save(f'{k}{i}', z, level=.2, q=5)
        print(k, '회전수 비율', [round(q / at[0], 3) for q in at]) # sfx.gd의 AT에 적는다

## 오토바이와 배: USC 영화 학교 옛 효과음(CC0). 회전수가 오르는 다섯 구간
RIDE = {'mt': [('moto', 6.8, 8.0, 1), ('moto', 9.2, 10.3, 1), ('moto', 11.5, 12.8, 1), ('moto', 34.0, 35.2, 1), ('moto', 36.3, 37.35, 1)],
        'bo': [('slow', 24, 28, 1), ('slow', 5.2, 8, 1), ('buzz', 8, 20, .86), ('buzz', 8, 20, 1), ('buzz', 8, 20, 1.28)]}
def turn(x, top=62): # 한 바퀴의 진동수: 배음이 가장 잘 맞는 간격
    y = signal.resample_poly(x, 1, 5)[:8820 * 2]; F = np.log(np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 17)) + 1e-4); f = np.arange(len(F)) * S / 5 / (1 << 17); F = np.maximum(F - signal.fftconvolve(F, np.hanning(901) / 450, 'same'), 0)
    g = np.arange(10, top, .05); return g[int(np.argmax([np.mean([np.interp(h * q, f[:16000], F[:16000]) for h in range(1, 9)]) - .6 * np.mean([np.interp((h + .5) * q, f[:16000], F[:16000]) for h in range(1, 8)]) for q in g]))]
def ride():
    for k, L in RIDE.items():
        at = []
        for i, (n, a, b, sh) in enumerate(L):
            x = load(f'{SRC}/usc/{n}.flac', a=a, n=b - a); y = hp(flat(x, track(x)), 30); z = weave(y, 2.6, .42, .09); z = np.interp(np.arange(0, len(z) - 1, sh), np.arange(len(z)), z); at.append(turn(z, 36 if (k, i) == ('bo', 1) else 62)); save(f'{k}{i}', z, level=.2, q=5)
        print(k, '회전수', [round(float(q), 1) for q in at], '비율', [round(float(q / at[0]), 3) for q in at])

## 말: USC 영화 학교 옛 효과음(CC0). 발굽은 한 번 디딜 때마다 하나씩
def horse():
    x = hp(load(f'{SRC}/horse/trot.flac', a=8, n=16), 60); h = sorted(hits(x, .2, .3), key=lambda i: -np.abs(x[i:i + 2000]).max())[2:]; print('발굽', len(h))
    for i in range(6): save(f'hoof{i}', cut(x, h[i], .2, .09), .8)
    a = load(f'{SRC}/horse/whinny.flac'); b = load(f'{SRC}/horse/whinny2.flac')
    for i, (y, t, n) in enumerate([(a, .6, 1.6), (a, 3.5, 1.9), (b, 6.9, 1.9)]): save(f'neigh{i}', fade(lp(hp(y[int(t * S):int((t + n) * S)], 180), 9000), .03, .3), .8)

## 사람 목소리
def pit(x, k): return signal.resample_poly(x, 100, int(100 * k))
def voice():
    x = new('grunts'); h = hits(x, .7, .35)
    for i in range(6): save(f'ugh{i}', cut(x, h[(i * 3 + 1) % len(h)], .55, .2), .8)
    for i, (k, p) in enumerate([('man1', 1), ('man3', 1), ('yelp', 1), ('ouch', 1), ('manangry', 1)]): save(f'yell{i}', fade(pit(new(k), p), .005, .2), .85)
    for i, k in enumerate(['man2', 'manno', 'scrmed', 'help']): save(f'scream{i}', fade(new(k)[:int(2.2 * S)], .005, .35), .85)
    x = new('woman')
    for i, (a, n) in enumerate([(.1, 2.1), (3.2, 1.6), (6.65, 1.9)]): save(f'screamw{i}', fade(x[int(a * S):int((a + n) * S)], .01, .4), .85)
    g = new('gasps'); h = hits(g, .9, .3)
    save('yellw0', fade(pit(new('scrshort'), 1.3), .005, .2), .8); save('yellw1', fade(pit(new('gasp')[:int(.9 * S)], 1.16), .005, .3), .8); save('yellw2', cut(pit(g, 1.15), int(h[0] / 1.15), .7, .3), .8)
    c = new('cough'); h = hits(c, .35, .4)
    for i in range(3): save(f'cough{i}', cut(c, h[i * 2 % len(h)], .42, .15), .6)
    save('cough3', fade(new('throat')), .5)

## 메뉴, 보상, 몸 움직임: 진짜 물건과 악기
def ui():
    save('tap', fade(hp(new('chess'), 200)[:int(.16 * S)], .001, .08), .45)
    for i in range(3): save(f'coin{i}', fade(hp(new(f'q{i + 1}'), 900)[:int(.7 * S)], .001, .3), .4)
    d = new('drum'); h = hits(d, 1.0, .4); n = cut(d, h[0], 2.2, 1.4); n2 = cut(d, h[1], 2.2, 1.4)
    def tune(notes, step, sec):
        o = np.zeros(int(sec * S))
        for i, k in enumerate(notes): y = pit(n if i % 2 == 0 else n, 2 ** (k / 12)); a = int(i * step * S); m = min(len(y), len(o) - a); o[a:a + m] += y[:m] * (.8 + .08 * i)
        return fade(lp(o, 6500), .002, .8)
    save('win', tune([0, 4, 7, 12], .11, 2.4), .55); save('go', tune([0, 7], .13, 1.5), .5); save('fail', tune([-5, -9, -12], .22, 2.4), .55)
    save('star', fade(hp(new('psiren'), 300)[int(2.55 * S):int(3.5 * S)], .02, .4), .5)
    x = new('swish'); h = hits(x, .8, .4)
    for i in range(4): save(f'swing{i}', cut(hp(x, 150), h[i * 2], .38, .2), .6)
    x = new('cloth'); h = hits(x, .5, .3)
    for i in range(3): save(f'cloth{i}', cut(hp(x, 120), h[i * 2 % len(h)], .4, .25), .5)
    b = new('belt'); a = hits(b, .5, .5); save('belt', cut(hp(b, 300), a[0], .35, .15), .4)
    o = fade(new('cdopen')); c = fade(new('cdclose')); save('door_in', np.concatenate([o / np.abs(o).max() * .6, np.zeros(int(.22 * S)), c / np.abs(c).max()]), .8); save('door_out', np.concatenate([o / np.abs(o).max() * .6, np.zeros(int(.3 * S)), c / np.abs(c).max()]), .8)
    x = new('conc'); h = hits(hp(x, 80), .25, .12); y = tdc('Footsteps_14'); g = hits(y, .3, .22)
    for i in range(6): save(f'step{i}', lp(cut(hp(y, 60), g[(i * 2 + 1) % len(g)], .26, .16), 5200), .7)

## 시골: 새와 바람, 풀벌레, 멀리서 우는 짐승들
def country():
    def amb(name, x, sec, lv, f=90): save(name, loop(calm(hp(x, f), sec + 2), 2), level=lv, q=3)
    amb('field', new('rural2', ch=2), 26, .11, 160); amb('meadow', new('rural', ch=2), 24, .12, 160); amb('cric', new('cricket', ch=2), 20, .1, 250); amb('river', new('river', ch=2), 14, .13); amb('walla', new('walla', ch=2), 30, .12, 130)
    x = new('dog'); h = hits(x, .6, .5); save('dog0', cut(x, h[0], .5, .25), .8); save('dog1', cut(x, h[1], .5, .25), .8); save('dog2', cut(new('dog3'), int(1.0 * S), 1.6, .4), .8)
    x = hp(new('crow'), 400); save('crow0', fade(x[int(9.6 * S):int(12.6 * S)], .02, .8), .7); save('crow1', fade(x[int(33 * S):int(36.2 * S)], .02, .8), .7)
    x = hp(new('gull'), 500); save('gull0', fade(x[int(3 * S):int(6 * S)], .1, 1), .7); save('gull1', fade(x[int(12 * S):int(15 * S)], .1, 1), .7)
    save('rooster', fade(new('rooster'), .005, .3), .8); x = new('bull'); save('cow0', fade(x[int(5.6 * S):int(9 * S)], .1, .8), .8); save('cow1', fade(x[int(11.6 * S):int(14.8 * S)], .1, .8), .8)
    x = new('trby'); save('trucky', fade(x, .3, 1), .8)

## 라디오: 음악가가 스스로 저작권을 푼 곡들
RADIO = {'rnb': ['INSTRUMEN_01_-_Sunglasses', 'INSTRUMEN_15_-_Walking_Shoes', 'cc_Hooptie'], 'disco': ['ROLLERDIS_01_Roller', 'ROLLERDIS_04_Can', 'ROLLERDIS_05_Grab'],
         'chill': ['freak_01_Where', 'freak_02_Happy', 'freak_05_Soft'], 'metal': ['HYPERMETA_02Maxi', 'HYPERMETA_03Mega', 'HYPERMETA_04Ultra']}
def radio():
    for k, L in RADIO.items():
        for i, f in enumerate(L): x = load(f'{SRC}/mus/{f}.mp3', 2); x = fade(x, .05, 2.5); save(f'fm_{k}{i}', x, level=.15, q=1.5)

def body():
    x = tdc('Footsteps_14'); h = hits(x, .3, .22)
    for i in range(6): save(f'step{i}', cut(hp(x, 60), h[(i * 2 + 1) % len(h)], .3, .15), .8)
    x = tdc('Footsteps_7'); h = hits(x, .3, .3)
    for i in range(4): save(f'grass{i}', cut(hp(x, 120), h[(i * 2 + 1) % len(h)], .34, .18), .7)
    x = tdc('Fight_7'); h = hits(x, .4, .4)
    for i in range(4): y = cut(x, h[(i * 3) % len(h)], .35, .2); save(f'hit{i}', np.tanh(y / np.abs(y).max() * 1.8), .9)
    save('fall', cut(tdc('Fight_0'), int(.18 * S), .9, .4), .85)
    x = tdc('Metal_16'); save('parry', cut(hp(x, 500), hits(x, 1, .4)[0], .9, .7), .7)
    save('splash', tdc('Water_66'), .9)
    x = tdc('Doors_59'); save('shopdoor', cut(x, 0, 2.4, .8), .7)

def play():
    x = load(f'{SRC}/air/heli.wav', a=37, n=17); save('heli', loop(hp(x, 45)[:int(8 * S)], 1.0), level=.24, q=4) # 떠 있는 헬리콥터
    x = load(f'{SRC}/air/b1.wav'); h = [i for i in hits(x, .15, .4)][:4]; print(len(h), '번 튐')
    for i, a in enumerate(h): save(f'ball{i}', cut(hp(x, 60), a, .2, .1), .85)
    y = tdc('Metal_57'); save('rim', cut(hp(y, 300), hits(y, .4, .4)[1], .45, .35), .8) # 공이 림을 때리는 쇳소리
    y = hp(new('cloth'), 1800); a = hits(y, .5, .3)[1]; save('swish', fade(y[a:a + int(.32 * S)], .05, .2), .7) # 그물을 스치는 소리

def world():
    for i, k in enumerate(['Weather_36', 'Weather_56', 'Weather_34']): x = tdc(k, ch=2); save(f'thunder{i}', fade(x[:int(13 * S)], .01, 5), .95, q=3)
    def amb(name, x, sec, lv, over=2.0, q=3): save(name, loop(calm(hp(x, 110 if name not in ('sea', 'raincar') else 45), sec + over), over), level=lv, q=q) # 마이크에 스친 바람의 낮은 웅웅거림을 뺀다
    amb('rain', tdc('Rain_2', ch=2), 14, .16); amb('raincar', tdc('Rain_9'), 12, .16)
    amb('wind', tdc('Wind_4'), 9, .18, 1.5)
    amb('sea', load(f'{SRC}/ny/aporee_61116_70262.mp3', 2), 24, .16)
    amb('city', load(f'{SRC}/ny/aporee_63736_73416.mp3', 2), 34, .16)
    amb('street', load(f'{SRC}/ny/aporee_58913_67596.mp3', 2, 10, 170), 30, .15)
    amb('beach', load(f'{SRC}/ny/aporee_62758_72199.mp3', 2), 28, .15)
    amb('park', hp(tdc('Ambiences_3', ch=2), 180), 28, .13); amb('night', hp(tdc('Ambiences_13', ch=2), 200), 20, .12)

def road(): # 1.4.6: 흙길, 잔디, 덜컹거림, 배기구가 튀는 소리. 발소리와 나뭇잎, 쇳소리 조각을 잘게 흩뿌려 구르는 소리로 만든다
    def rain(src, sec, rate, lo, hi, peak=1.0):
        o = np.zeros(int((sec + 1) * S))
        for a in np.sort(rng.random(int(sec * rate))) * sec:
            n = int(rng.uniform(lo, hi) * S); b = rng.integers(0, len(src) - n); g = src[b:b + n]; g = g * np.hanning(n) / (rms(g) + 1e-4) * rng.uniform(.3, 1) ** 2; i = int(a * S); o[i:i + n] += g[:len(o) - i]
        return o[:int(sec * S)]
    y = hp(tdc("Footsteps_7"), 250); e = np.concatenate([cut(y, a, .3, .1) for a in hits(y, .3, .3)]); t = calm(tdc('Vehicles_24', a=20, n=40), 6)
    g = rain(e, 6, 130, .012, .05); save('gravel', loop(hp(g / rms(g) + lp(t, 900)[:len(g)] / rms(lp(t, 900)) * .55, 90), .6) if 0 else loop(lp(hp(g / rms(g) + lp(t, 900)[:len(g)] / rms(lp(t, 900)) * .55, 90), 4800), .6), level=.2)
    l = hp(new('leaves'), 300); g = rain(l, 6, 60, .06, .2); save('turf', loop(lp(hp(g / rms(g) + lp(t, 500)[:len(g)] / rms(lp(t, 500)) * .9, 80), 5200), .6), level=.17)
    m = hp(tdc('Metal_45'), 500); k = np.concatenate([cut(m, a, .12, .05) for a in hits(m, .5, .35)[:8]]); g = rain(k, 5, 15, .025, .09); save('rattle', loop(lp(g, 4200), .4), level=.13)
    x = gun('Bersa', 'F_47P'); y = cut(lp(x, 1500), hits(x, 1.0, .5)[0], .16, .11); save('pop', np.tanh(y / np.abs(y).max() * 2.5), .8)

what = sys.argv[2:] or ['guns', 'guns2', 'road', 'cars', 'engine', 'ride', 'horse', 'play', 'body', 'world', 'voice', 'ui', 'country', 'radio']
for w in what: globals()[w]()
