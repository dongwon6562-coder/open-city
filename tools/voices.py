#!/usr/bin/env python3
"""거리의 사람 목소리: python3 tools/voices.py 녹음폴더 → assets/snd/*.ogg
녹음은 모두 USC Cinema의 옛 영화 효과음(CC0). 주소는 assets/snd/CREDITS.txt. 표의 숫자는 [파일, 시작(초), 길이(초), 빠르기]"""
import subprocess, sys, os
import numpy as np
from scipy import signal
S = 44100; SRC = sys.argv[1]; OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'snd'); rng = np.random.default_rng(9)
FEM = 'VOXFem_Group_of_girls_talking_laughing_g'; GR = 'VOXEfrt_Man_Grunts_CS_USC_mp_'; DY = 'VOXMale_Wheezing_of_dying_man_who_s_been'
TAKE = {
    'laughm': [('R15-32', .7, 2.0, 1), ('R15-32', 4.1, 2.0, 1), ('R16-04', 1.1, 1.2, 1), ('R16-04', 2.4, 2.0, 1), ('R07-31', .6, 2.0, 1)],
    'laughw': [('R15-87', .85, 1.4, 1), ('R15-87', 3.0, 1.9, 1), ('R16-06', .4, 1.7, 1), ('R16-06', 1.3, 1.8, .94)],
    'ughw': [('R21-15', 8.05, .6, 1), ('R21-15', 15.75, .5, 1), ('R21-15', 17.85, .45, 1), ('R21-15', 19.15, .6, 1), ('R21-15', 22.95, .4, 1)], # 이 테이프는 앞에 남자가 제목을 읽는다. 높은 소리만 고른다
    'groanm': [(DY, 4.25, .85, 1), (DY, 6.85, 1.3, 1), (DY, 13.75, 1.2, 1), (DY, 15.35, .8, 1), (GR, 1.45, .75, 1)],
    'groanw': [('R21-34', 7.85, 1.1, 1), ('R21-34', 9.55, 1.4, 1), ('R21-34', 11.85, 1.1, 1), ('R21-34', 35.55, 1.0, 1)],
    'angrym': [('R15-72', .05, 1.4, 1), ('R15-72', 4.85, 1.5, 1), ('R15-72', 8.8, 1.6, 1), ('R15-71', 9.35, 1.7, 1), ('R15-71', 11.45, 1.3, 1)],
    'angryw': [('R15-75', 1.35, 1.15, 1), ('R15-75', 2.85, .8, 1), ('R15-75', 5.05, 1.1, 1), ('R15-75', 6.65, .85, 1)],
    'talkm': [('R07-28', 2.25, 2.7, 1), ('R07-28', 5.45, 1.95, 1), ('R07-28', 7.65, 1.0, 1), ('R07-28', 9.75, 1.3, 1), ('R07-28', 18.25, 2.6, 1), ('R08-58', .4, 2.4, 1), ('R08-58', 3.2, 2.2, 1.06)],
    'talkw': [(FEM, 1.05, 2.6, .87), (FEM, 3.75, 2.4, .87), (FEM, 11.45, 1.7, .85), (FEM, 19.55, 1.2, .9), (FEM, 27.75, 1.7, .86), (FEM, 33.55, 1.7, .88), (FEM, 39.05, 2.6, .9)],
    'sighm': [('R15-42', .05, .95, 1), ('R15-42', 13.25, .9, 1), ('R15-42', 27.25, .85, 1)],
    'horror': [('CRWDReac_Horrified_crowd_reaction_exteri', 1.15, 3.6, 1), ('CRWDReac_Horrified_crowd_reaction_exteri', 5.0, 3.6, 1)],
    'panic': [('CRWDPanic_Medium_distance_panic_crowd_sc', 3.1, 3.4, 1), ('CRWDPanic_Medium_distance_panic_crowd_sc', 6.5, 3.6, 1), ('CRWDPanic_Medium_distance_panic_crowd_sc', 9.6, 3.6, 1)],
}
LEVEL = dict(laughm=.16, laughw=.16, ughw=.2, groanm=.15, groanw=.13, angrym=.2, angryw=.2, talkm=.13, talkw=.13, sighm=.08, horror=.16, panic=.16)
def load(k): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{SRC}/{k}.mp3', '-ac', '1', '-ar', str(S), '-f', 'f32le', '-'], capture_output=True, stdin=subprocess.DEVNULL).stdout, np.float32).astype('f8')
def rms(x): return np.sqrt((x ** 2).mean() + 1e-12)
def band(x, lo, hi, o=2): return signal.sosfiltfilt(signal.butter(o, [lo, hi], 'bp', fs=S, output='sos'), x)
## 필름의 쉬익거림을 줄인다: 가장 조용한 때의 소리 빛깔을 재서 그만큼 덜어 낸다
def clean(x):
    f, t, Z = signal.stft(x, S, nperseg=2048, noverlap=1536); A = np.abs(Z); e = A.sum(0); q = A[:, e <= np.percentile(e, 12)].mean(1, keepdims=True)
    G = np.clip(1 - 1.7 * q / (A + 1e-9), .06, 1) ; G = signal.convolve2d(G, np.ones((3, 5)) / 15, 'same', 'symm'); return signal.istft(Z * G, S, nperseg=2048, noverlap=1536)[1][:len(x)]
def fade(x, a=.012, b=.09): x = x.copy(); n, m = int(a * S), min(int(b * S), len(x) // 2); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x
## 음절을 소리가 잦아드는 곳에서 잘라 순서를 바꾼다: 억양은 말 같지만 뜻은 들리지 않는다
def mumble(x):
    h = 220; e = np.array([rms(x[i:i + h * 4]) for i in range(0, len(x) - h * 4, h)]); lo = [i for i in range(4, len(e) - 4) if e[i] == e[i - 4:i + 5].min()]; at = [0]
    for i in lo:
        if i * h - at[-1] > .11 * S and len(x) - i * h > .11 * S: at.append(i * h)
    P = [x[a:b] for a, b in zip(at, at[1:] + [len(x)])]; n = int(.012 * S)
    if len(P) > 3:
        ix = list(range(len(P) - 1))
        for i in range(0, len(ix) - 1, 2): ix[i], ix[i + 1] = ix[i + 1], ix[i]
        P = [P[i] for i in ix] + [P[-1]]
    o = P[0].copy()
    for p in P[1:]: w = np.linspace(0, 1, n); o[-n:] = o[-n:] * (1 - w) + p[:n] * w; o = np.concatenate([o, p[n:]])
    return o
if __name__ == '__main__':
    C = {}
    for name, L in TAKE.items():
        for i, (k, a, n, sp) in enumerate(L):
            if k not in C: C[k] = clean(load(k))
            x = C[k][int(a * S):int((a + n) * S)]
            if sp != 1: x = signal.resample_poly(x, 100, int(round(100 * sp)))
            if name.startswith('talk'): x = band(mumble(x), 110, 2300)
            elif name in ('horror', 'panic'): x = band(x, 160, 7000)
            elif name.startswith('angry'): x = band(mumble(x), 100, 4200)
            else: x = band(x, 90, 8500)
            x = fade(x, .012 if name not in ('horror', 'panic') else .06, .09 if name not in ('horror', 'panic') else .9)
            on = np.abs(x) > np.abs(x).max() * .08; x = np.tanh(x / rms(x[on]) * LEVEL[name] / .9) * .9
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(S), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', f'{OUT}/{name}{i}.ogg'], input=x.astype('f4').tobytes()); print(f'{name}{i} {len(x) / S:.2f}s 꼭대기 {np.abs(x).max():.2f}', end=' | ')
        print()
