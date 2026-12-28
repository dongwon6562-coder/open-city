"""추격전 소리: 이미 있는 CC0 녹음(총소리, 버스 공기 빠지는 소리, 부딪히는 소리, 타이어)을 다듬어 만든다.
burst = 바퀴 터지는 소리, flap = 터진 바퀴가 도로를 때리는 소리(되풀이)"""
import subprocess, numpy as np
from scipy.signal import butter, sosfilt
S = "assets/snd/"; R = 44100
def rd(f): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", S + f + ".ogg", "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True, check=True).stdout, np.float32).copy()
def wr(f, a, pk): a = a / np.abs(a).max() * pk; subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(R), "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", S + f + ".ogg"], input=a.astype(np.float32).tobytes(), check=True)
def low(a, hz): return sosfilt(butter(4, hz, "low", fs=R, output="sos"), a)
def high(a, hz): return sosfilt(butter(2, hz, "high", fs=R, output="sos"), a)
def lead(a): return a[max(0, int(np.argmax(np.abs(a) > .3 * np.abs(a).max())) - 60):] # 소리가 시작되는 곳부터
shot, air, tyre = lead(rd("shot0")), lead(rd("busair")), rd("tyre")
n = int(R * 1.1); t = np.arange(n) / R; o = np.zeros(n)
b = low(shot, 2600)[:int(R * .22)]; b = b / np.abs(b).max() * np.exp(-np.arange(len(b)) / R * 16); o[:len(b)] += b
h = high(air, 700)[:n - 700]; o[700:700 + len(h)] += h / np.abs(h).max() * .5 * np.exp(-np.arange(len(h)) / R * 3.6)
o[-2000:] *= np.linspace(1, 0, 2000); wr("burst", o, .92)
# 1초에 여덟 번 때리고, 때릴 때마다 조금씩 다르다. 끝과 처음이 이어지게 돌려 더한다
n = R * 2; o = np.zeros(n); rng = np.random.default_rng(4); hits = [lead(rd("bump%d" % i)) for i in range(3)]
for q in range(16):
    a = low(high(hits[q % 3], 90), 1500)[:int(R * .16)]; a = a / np.abs(a).max() * np.exp(-np.arange(len(a)) / R * 26) * rng.uniform(.7, 1); at = int(q * n / 16 + rng.integers(-300, 300)); np.add.at(o, (at + np.arange(len(a))) % n, a)
bed = low(tyre, 1800); bed = np.tile(bed, 1 + 2 * n // len(bed))[:n + 4000]; bed = bed / np.abs(bed).max(); k = np.linspace(0, 1, 4000); bed[:4000] = bed[:4000] * k + bed[n:n + 4000] * (1 - k)
wr("flap", o + bed[:n] * .22, .85)
