"""눈 소리(1.5.9): python3 tools/snow_sounds.py 녹음폴더 → assets/snd/snow0~5, snowhit, snowskid, plow.ogg
녹음은 The Designer's Choice(CC0)의 Footsteps, Snow, Crunchy(st) / Skid, Snow 01(sk1) / Snowball, Hit(hit) / Shovel, Snow(sho).flac"""
import sys, subprocess, numpy as np
from scipy import signal
S = 44100; D = sys.argv[1]
def load(n): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/{n}.flac', '-ac', '1', '-ar', str(S), '-f', 'f32le', '-'], capture_output=True).stdout, '<f4').astype('f8')
def hp(x, f): return signal.sosfiltfilt(signal.butter(2, f, 'hp', fs=S, output='sos'), x)
def fade(x, a=.004, b=.05): x = x.copy(); n = int(a * S); m = int(b * S); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x
def save(n, x, peak=.9): x = x / abs(x).max() * peak; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(S), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', f'assets/snd/{n}.ogg'], input=x.astype('<f4').tobytes()); print(n, round(len(x) / S, 2))
def env(x, w=.02): k = int(w * S); return np.sqrt(np.convolve(x ** 2, np.ones(k) / k, 'same'))
x = hp(load('st'), 90); e = env(x, .06); pk, _ = signal.find_peaks(e, height=np.percentile(e, 99) * .45, distance=int(.42 * S)); print('걸음', len(pk), np.round(pk[:12] / S, 2)); pk = sorted(pk, key=lambda i: -e[i])[2:] # 가장 큰 둘은 튄 것
got = 0
for i in pk:
    a = i - int(.16 * S); b = i + int(.26 * S)
    if a < 0 or b > len(x): continue
    while a < i and e[a] > e[i] * .6: a += 200
    save(f'snow{got}', fade(x[a:b], .012, .09)); got += 1
    if got == 6: break
h = hp(load('hit'), 70); i = int(env(h).argmax()); save('snowhit', fade(h[max(0, i - int(.05 * S)):i + int(.45 * S)], .003, .12))
k = hp(load('sk1'), 80); ke = env(k); i = int(ke.argmax()); save('snowskid', fade(k[max(0, i - int(.25 * S)):i + int(.5 * S)], .02, .15))
# 제설차: 삽이 긁는 소리 가운데 고른 데를 겹쳐 이어 되풀이할 수 있게
s = hp(load('sho'), 60); q = env(s, .05); T = np.percentile(q, 80); parts = []; i = 0
while i < len(s) - S and sum(map(len, parts)) < 9 * S:
    if q[i] > T: parts.append(s[i:i + int(.5 * S)] / q[i:i + int(.5 * S)].mean()); i += int(.5 * S)
    else: i += 400
o = int(.16 * S); r = np.linspace(0, 1, o) ** .5; y = parts[0]
for p in parts[1:]: y = np.concatenate([y[:-o], y[-o:] * r[::-1] + p[:o] * r, p[o:]])
y = np.concatenate([y[-o:] * r[::-1] + y[:o] * r, y[o:-o]]); save('plow', signal.sosfiltfilt(signal.butter(1, 3800, 'lp', fs=S, output='sos'), y), .7)
