#!/usr/bin/env python3
"""녹음에서 게임 소리를 만든다: python3 tools/sounds.py 녹음폴더  → assets/snd/*.ogg
녹음폴더에는 tdc/(The Designer's Choice, CC0), gun/(Still North Media, CC0), ny/(radio aporee, 공용)가 있다. 출처는 assets/snd/CREDITS.txt"""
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

## 엔진: 녹음한 공회전의 음색으로 폭발 하나하나를 울린다. 폭발 간격과 세기는 조금씩 흔들린다
def engine():
    idle = tdc('Vehicles_4', a=6, n=14); f, P = signal.welch(idle, S, nperseg=8192); rough = tdc('Vehicles_6', a=1, n=8); f2, P2 = signal.welch(rough, S, nperseg=8192)
    P = signal.medfilt(P / P.max(), 31) + .4 * signal.medfilt(P2 / P2.max(), 31)
    for name, cyl, uneven, body, base, tone in [('i4', 4, .05, [(95, 1.6), (210, 2.2), (430, 2), (900, 1.2)], 8.5, 1.0), ('v8', 8, .34, [(62, 2.6), (120, 2.8), (260, 2), (620, 1.6)], 8.5, .8), ('dsl', 4, .1, [(70, 2.2), (150, 2), (700, 1.8), (1900, 1.6)], 6.5, .7)]:
        # 배기 울림: 녹음의 스펙트럼 + 몸통 공명
        n = 8192; fr = np.fft.rfftfreq(n, 1 / S); A = np.sqrt(np.interp(fr, f, P)); A /= A.max(); A = A ** .55
        for c, g in body: A *= 1 + g * np.exp(-(np.log((fr + 1) / c) / .16) ** 2)
        A[fr < 28] = 0; ir = np.fft.irfft(A * np.exp(1j * rng.uniform(-.9, .9, len(fr)).cumsum() * .12), n); ir = np.roll(ir, 200) * np.exp(-np.arange(n) / (S * .018)); ir /= np.abs(ir).sum() ** .5
        for step, rev in enumerate([1.0, 2.2, 4.6]): # 낮은, 중간, 높은 회전수
            for on in (1, 0):
                hz = base * rev; per = S / hz; cyc = max(8, round(2.4 * S / per / 2) * 2); N = int(round(cyc * per)); x = np.zeros(N); amp = 1 + rng.normal(0, .05, cyl) + np.where(np.arange(cyl) % 2, uneven, -uneven)
                offs = (np.arange(cyl) + (uneven * .55 * np.array([0, 1, -1, 0, 1, 0, -1, 1])[:cyl] if uneven > .2 else 0)) / cyl
                for c in range(cyc):
                    for k in range(cyl):
                        p = (c + offs[k]) * per + rng.normal(0, per * .006 * (2.2 if rev == 1 else 1)); w = max(6, int(min(per / cyl * .4, .0045 * S) * (1 if on else .7))); a = amp[k] * (1 + rng.normal(0, .07 if on else .16)) * (1 if on else .45)
                        pulse = np.sin(np.linspace(0, np.pi, w)) ** 2 * np.linspace(1.2, .3, w) + rng.normal(0, .5 if name == 'dsl' else .28, w) * np.linspace(1, 0, w)
                        np.add.at(x, (int(p) + np.arange(w)) % N, pulse * a)
                X = np.fft.fft(x - x.mean()) * np.fft.fft(ir, N); y = np.real(np.fft.ifft(X)); y /= rms(y)
                # 흡기와 기계 소리: 폭발에 맞춰 떨리는 잡음
                nz = np.fft.irfft(np.fft.rfft(rng.normal(0, 1, N)) * np.interp(np.fft.rfftfreq(N, 1 / S), [0, 250, 900, 2600, 6000, 14000], [0, .5, 1, .55, .16, .02]), N); nz /= rms(nz)
                env = np.abs(y); env = np.real(np.fft.ifft(np.fft.fft(env) * np.fft.fft(np.exp(-np.arange(N) / (S * .003))))); env /= env.mean()
                y = y + nz * env * (.2 if on else .13) * (1 + .25 * step) * (1.6 if name == 'dsl' else 1)
                if step == 0 and name != 'v8': # 공회전은 녹음을 섞는다
                    g = loop(calm(idle, N / S + .6), .6)[:N]; g = np.pad(g, (0, N - len(g)), 'wrap'); y = y + g / rms(g) * (.55 if name == 'i4' else .4)
                y = np.tanh(y * (.75 if on else .5)) ; save(f'{name}{step}{"on" if on else "off"}', y, level=.22, q=4)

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
    x = tdc('Objects_40'); h = hits(x, .1, .4); save('coin', cut(hp(x, 1200), h[0] if h else 0, .55, .3), .6)
    x = tdc('Doors_59'); save('shopdoor', cut(x, 0, 2.4, .8), .7)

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

what = sys.argv[2:] or ['guns', 'cars', 'engine', 'body', 'world']
for w in what: globals()[w]()
