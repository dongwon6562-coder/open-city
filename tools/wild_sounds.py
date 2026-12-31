"""숲의 소리: 미국 국립공원관리청 옐로스톤 소리 자료실(퍼블릭 도메인) 녹음을 잘라 다듬는다.
python3 tools/wild_sounds.py 받은폴더   (주소는 assets/snd/CREDITS.txt)"""
import subprocess, sys, numpy as np
from scipy.signal import butter, sosfilt
S = sys.argv[1] + "/"; O = "assets/snd/"; R = 44100
def rd(f, a, b): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-ss", str(a), "-t", str(b - a), "-i", S + f + ".mp3", "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
def wr(f, a, pk): a = a / np.abs(a).max() * pk; subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(R), "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", O + f + ".ogg"], input=a.astype(np.float32).tobytes(), check=True); print(f, round(len(a) / R, 2), "s  rms", round(float(np.sqrt((a * a).mean())), 3))
def hp(a, hz): return sosfilt(butter(4, hz, "high", fs=R, output="sos"), a)
def fade(a, i, o): n = int(i * R); m = int(o * R); a = a.copy(); a[:n] *= np.linspace(0, 1, n); a[-m:] *= np.linspace(1, 0, m) ** 1.5; return a
W = "YELLWolves20160111T20ms2"; G = "YELLgrizzlyC20160626SM303143"
wr("howl0", fade(hp(rd(W, 1.8, 6.3), 220), .1, .7), .8); wr("howl1", fade(hp(rd(W, 29.9, 34.2), 220), .1, .7), .8); wr("howl2", fade(hp(rd("YELLWolvesDec252013", 11.2, 16.6), 260), .1, .9), .8)
wr("growl0", fade(hp(rd(G, 6.7, 10.6), 60), .06, .4), .9); wr("growl1", fade(hp(rd(G, 18.0, 23.8), 60), .06, .5), .9); wr("growl2", fade(hp(rd(G, 35.0, 37.6), 60), .06, .3), .9)
wr("bugle", fade(hp(rd("ElkBugle2", 12.5, 16.5), 300), .05, .6), .8); wr("loon", fade(hp(rd("YELLCOLO20160913T18ms", 24.0, 30.0), 900), .4, 1.0), .7)
a = hp(rd("YELLMapleFire20160814T12ms", 12, 22.5), 420); n = R * 10; k = np.linspace(0, 1, len(a) - n); a[:len(k)] = a[:len(k)] * np.sqrt(k) + a[n:] * np.sqrt(1 - k); a = a[:n]; a = np.tanh(a / (np.sqrt((a * a).mean()) * 5)); wr("campfire", a, .85) # 튀는 소리를 눌러 잔불 소리를 살린다
