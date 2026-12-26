#!/usr/bin/env python3
"""거리의 소리(거리 공연, 공사장, 노점, 버스): python3 tools/street_sounds.py 녹음폴더 → assets/snd/*.ogg
g1, g2 = Brylie Christopher Oxley의 기타(CC0), beat = EatMe의 드럼(CC0), rivet, crane, saw, bus*, cheer2 = USC Cinema(CC0), 나머지 = The Designer's Choice(CC0). 주소는 assets/snd/CREDITS.txt"""
import subprocess, sys, os
import numpy as np
from scipy import signal
S = 44100; SRC = sys.argv[1]; OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'snd'); rng = np.random.default_rng(5)
def load(k, a=0, n=None): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a)] + (['-t', str(n)] if n else []) + ['-i', f'{SRC}/{k}', '-ac', '1', '-ar', str(S), '-f', 'f32le', '-'], capture_output=True, stdin=subprocess.DEVNULL).stdout, np.float32).astype(float)
def f(x, lo=None, hi=None, o=2):
    if lo: x = signal.sosfilt(signal.butter(o, lo, 'hp', fs=S, output='sos'), x)
    if hi: x = signal.sosfilt(signal.butter(o, hi, 'lp', fs=S, output='sos'), x)
    return x
def bell(x, hz, db, q=1.0):
    A = 10 ** (db / 40); w = 2 * np.pi * hz / S; al = np.sin(w) / 2 / q; c = np.cos(w); return signal.lfilter([1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A], x)
def rms(x): return np.sqrt((x ** 2).mean() + 1e-12)
def fade(x, a=.003, b=.05): x = x.copy(); n, m = int(a * S), int(b * S); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x
def ring(x, t=.5): # 이음매 없이 되풀이되게 끝을 처음에 겹친다
    n = int(t * S); y = x[:-n].copy(); w = np.sqrt(np.linspace(0, 1, n)); y[:n] = y[:n] * w + x[-n:] * w[::-1]; return y
def save(n, x, level=None, peak=.9, q=4):
    x = x - x.mean(); x = np.tanh(x / rms(x) * level / .9) * .9 if level else x / np.abs(x).max() * peak
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(S), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{n}.ogg'], input=x.astype(np.float32).tobytes()); print(f'{n:10} {len(x) / S:6.2f}s')
def hits(x, gap=.12, k=.12): # 한 번씩 친 자리들
    e = np.convolve(np.abs(x), np.ones(200) / 200, 'same'); t = e.max() * k; o = []; i = 0
    while i < len(x):
        j = i + np.argmax(e[i:] > t) if (e[i:] > t).any() else len(x)
        if j >= len(x): break
        o.append(max(0, j - 260)); i = j + int(gap * S)
    return o

# ---------- 거리 공연 ----------
for i, (k, a, n) in enumerate((('g1.flac', 2.0, 108.0), ('g2.flac', 2.0, 124.0))): # 기타: 작은 앰프를 거친 듯 가운데를 살린다
    x = f(load(k, a, n), 90, 9000); x = bell(bell(x, 2400, 5, .8), 260, -3); g = 1 / np.maximum(np.convolve(np.abs(x), np.ones(S) / S, 'same'), .012); save(f'busk{i}', fade(x * g ** .55, .4, 2.5), .16)
BPM = 112; T16 = 60 / BPM / 4; BARS = 16
toy = load('toydrum.mp3', 0, 49); big = load('bigdrum.mp3', 0, 53); lil = load('lildrum.mp3', 36, 42); rim = load('rim.mp3')
def cut(x, n, L, mn=.35): h = [q for q in hits(x, .5) if q + int(L * S) < len(x)]; p = [np.abs(x[q:q + int(L * S)]).max() for q in h]; m = np.median(p); h = [q for q, v in zip(h, p) if v > m * mn]; return [fade(x[q:q + int(L * S)] / np.abs(x[q:q + int(L * S)]).max(), .001, L * .4) for q in h[:n]]
low = [bell(f(q, 55, 3200), 105, 9, 1.2) for q in cut(toy, 8, .30)]; mid = [bell(f(q, 170, 6500), 420, 7, 1.5) for q in cut(lil, 8, .16)]; hi = [bell(f(q, 500, 9000), 1500, 6, 1.6) for q in cut(rim, 10, .09)] # 뒤집은 큰 통, 작은 통, 통의 가장자리
low = [q / np.abs(q).max() for q in low]; mid = [q / np.abs(q).max() for q in mid]; hi = [q / np.abs(q).max() for q in hi]
PAT = [("X..x..X...X.x...", "....X.......X..x", "x.xx.xx.x.xx.xx."), ("X..x..X.X...x.x.", "....X..x....X...", "x.xx.xx.x.xx.xx."), ("X.....X..xX.....", "....X..x.x..X.xx", "xxx.xxx.xxx.xxx."), ("X..X..X...x.....", "....X...XxXxXXXX", "x.xx.xx.........")]
out = np.zeros(int((BARS * 16 * T16 + .4) * S)); BEAT = []
for b in range(BARS):
    P = PAT[[0, 1, 0, 2, 0, 1, 0, 3][b % 8]]
    for lane, (kit, g) in enumerate(((low, 1.0), (mid, .72), (hi, .34))):
        for s, c in enumerate(P[lane]):
            if c == '.': continue
            v = g * (1.0 if c == 'X' else .5) * rng.uniform(.85, 1.08); t = (b * 16 + s + (.08 if s % 2 else 0)) * T16 + rng.normal(0, .004); q = kit[rng.integers(len(kit))]; i = max(0, int(t * S)); out[i:i + len(q)] += q[:len(out) - i] * v
n = int(BARS * 16 * T16 * S); out[:len(out) - n] += out[n:]; save('bucket', out[:n], .17)
x = load('beat.wav'); bar = 60 / 108 * 4; L = int(round(bar * 4 * S)); br = np.resize(x[:L], L); br = np.concatenate([br, np.zeros(L - len(br))]) if len(br) < L else br # 춤판: 드럼에 낮은 신스와 짧은 화음
o = np.tile(f(br, 60), 4); o /= np.abs(o).max(); six = bar / 16; N = {'A': 55.0, 'C': 65.41, 'D': 73.42, 'E': 82.41, 'G': 49.0}
for b in range(16):
    root = 'AADC'[b // 2 % 4]
    for s, d, k in ((0, 2, 1), (3, 1, 1), (6, 2, 2), (10, 1, 1), (11, 2, 1.5), (14, 1, 2)):
        t = np.arange(int(d * six * S * .9)) / S; hz = N[root] * k; w = np.tanh(2.2 * signal.sawtooth(2 * np.pi * hz * t, .5)) * np.exp(-t * 5); w = f(w, None, 700); i = int((b * bar + s * six) * S); o[i:i + len(w)] += fade(w, .004, .02) * .42
    if b >= 4:
        for s in (4, 12, 7) if b % 2 else (4, 12):
            t = np.arange(int(.16 * S)) / S; w = sum(signal.sawtooth(2 * np.pi * N[root] * 4 * r * t * (1 + dt)) for r in (1, 1.189, 1.498) for dt in (-.003, .003)); w = f(w, 400, 2600) * np.exp(-t * 16); i = int((b * bar + s * six) * S); o[i:i + len(w)] += fade(w, .003, .03) * .045
o = np.tanh(o * 1.5); save('boombox', bell(f(o, 80, 8500), 900, 2), .19) # 카세트 스피커의 좁은 소리
clap = load('clap1.mp3'); h = hits(clap, .16, .2); one = [clap[q:q + int(.17 * S)] for q in h[2:40]]
def crowd(sec, men, rate, whoop):
    x = np.zeros(int(sec * S))
    for m in range(men):
        t = rng.uniform(0, .5); r = rate * rng.uniform(.88, 1.14); g = rng.uniform(.35, 1.0); stop = sec * rng.uniform(.6, .95); p = rng.uniform(.86, 1.16)
        while t < stop - .3: q = one[rng.integers(len(one))]; q = signal.resample(q, int(len(q) * p)); i = int(t * S); x[i:i + len(q)] += fade(q, .001, .05)[:len(x) - i] * g * min(1, (stop - t) / 1.2); t += r * rng.uniform(.93, 1.07)
    w = f(load('cheer2.mp3', whoop, sec * .5), 200, 6000); x[:len(w)] += fade(w, .1, .8) * rms(x) / rms(w) * .5; return f(x, 150, 9000)
for i, (m, w) in enumerate(((6, 0.0), (9, 5.6))): save(f'clap{i}', crowd(4.2, m, .24, w), .15)
# ---------- 공사장 ----------
x = load('rivet.mp3', 27.5, 9.5); save('jack', ring(bell(bell(f(x, 45, 9000), 85, 9, .9), 1800, 4), .3), .2) # 바닥을 깨는 소리는 낮게 울린다
save('digger', ring(bell(f(load('crane.mp3', 14, 14), 45, 7000), 110, 5), 1.0), .16)
x = load('saw.mp3', 8.2, 5.4); save('saw', fade(f(x, 120), .25, .5), .14)
x = load('shovel.mp3'); e = np.convolve(np.abs(f(x, 300)), np.ones(4000) / 4000, 'same'); b = np.sort(np.argsort([-e[int(t * S):int((t + .9) * S)].mean() for t in np.arange(0, 90, 1.5)])[:3])
for i, q in enumerate(b): a = int(q * 1.5 * S); save(f'shovel{i}', fade(f(x[a:a + int(.9 * S)], 160, 8000), .03, .25), None, .7)
x = load('hammer.mp3', 6.9, 6.2); h = hits(x, .3, .2)
for i in range(3): save(f'hammer{i}', fade(x[h[i * 2]:h[i * 2] + int(.34 * S)], .001, .15), None, .8)
# ---------- 노점과 버스 ----------
save('grill', ring(f(load('fry.mp3', 3, 13), 250), 1.0), .08)
x = f(load('busidle.mp3', 2, 14), 35, 5000); save('busidle', ring(bell(bell(x, 90, 6), 420, 3), 1.0), .16)
x = load('hiss.mp3', 1.0, 2.0); t = np.arange(int(.75 * S)) / S; w = f(x[:len(t)], 700, 9000) * np.exp(-t * 5.5) * np.minimum(1, t * 90); k = f(load('hydr.mp3'), 60, 4000); w = w / np.abs(w).max(); w[int(.02 * S):][:len(k)] += (k / np.abs(k).max() * .5)[:len(w) - int(.02 * S)]; save('busair', fade(w, .002, .2), None, .8)
t = np.arange(int(1.1 * S)) / S; save('busding', fade((np.sin(2 * np.pi * 1318 * t) * np.exp(-t * 6) + .5 * np.sin(2 * np.pi * 1047 * t) * np.exp(-np.maximum(t - .22, 0) * 5) * (t > .22)) * .5, .003, .2), None, .5)
