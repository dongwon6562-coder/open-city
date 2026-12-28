#!/usr/bin/env python3
"""사람들의 영어 목소리와 입 모양. Kokoro-82M(Apache 2.0) 음성 모델로 만든다.
준비: 모델 폴더에 config.json, kokoro-v1_0.pth, 목소리 *.pt (huggingface.co/hexgrad/Kokoro-82M), pip로 torch kokoro misaki phonemizer-fork espeakng-loader soundfile
쓰기: KOKORO=모델폴더 python tools/voice/speak.py story|street|index [몇째/몇]  → assets/voice/*.ogg, voice.json"""
import sys, types, os, json, hashlib, subprocess, importlib.util, glob
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import lines
OUT = os.path.join(HERE, '../../assets/voice'); W = os.environ.get('WORK', '/tmp/voice'); K = os.environ.get('KOKORO', 'm'); os.makedirs(OUT, exist_ok=True); os.makedirs(W, exist_ok=True)
SR = 24000; FR = 600  # 음소 길이 한 칸의 표본 수
# 인물: 목소리 섞기, 빠르기, 높이(반음)
CAST = dict(ryan=([('am_michael', .55), ('am_puck', .45)], 1.04, 0), walt=([('am_fenrir', .65), ('am_onyx', .35)], .93, -1.6), ella=([('af_heart', .75), ('af_bella', .25)], 1.03, 0), carter=([('am_eric', .5), ('am_michael', .5)], 1.05, .8),
	crawford=([('bm_george', 1.0)], .92, -.8), daniel=([('am_michael', .7), ('am_fenrir', .3)], 1.0, -.6), driver=([('am_puck', .6), ('am_eric', .4)], 1.08, .3), thug=([('am_fenrir', 1.0)], 1.05, -1.2),
	m0=([('am_michael', 1.0)], 1.05, 0), m1=([('am_puck', .6), ('am_michael', .4)], .97, .5), m2=([('am_fenrir', 1.0)], 1.02, -.8), w0=([('af_bella', 1.0)], 1.05, 0), w1=([('af_sarah', 1.0)], 1.05, 0), w2=([('af_kore', 1.0)], 1.03, .4))
# 음소 → 입 모양 글자. a 아, e 에, i 이, o 오, u 우, m 다문 입, f 아랫입술, s 이, r 내민 입술, l 혀, k 조금 벌림, _ 쉼
V = {**dict.fromkeys('ɑæaɐ', 'a'), **dict.fromkeys('ɛəʌɜᵊɚ', 'e'), **dict.fromkeys('iɪj', 'i'), **dict.fromkeys('ɔɒ', 'o'), **dict.fromkeys('uʊw', 'u'), **dict.fromkeys('mbp', 'm'), **dict.fromkeys('fv', 'f'), **dict.fromkeys('szn', 's'), **dict.fromkeys('td', 's'), **dict.fromkeys('ʃʒʧʤɹ', 'r'), **dict.fromkeys('lθðɾT', 'l'), **dict.fromkeys('kɡghŋʔ', 'k'), 'I': 'ai', 'W': 'au', 'A': 'ei', 'O': 'ou', 'Q': 'ou', 'Y': 'oi'}
M = None
def boot():
	global M, B, E2M, torch, KM
	import torch; spec = importlib.util.find_spec('kokoro'); k = types.ModuleType('kokoro'); k.__path__ = list(spec.submodule_search_locations); sys.modules['kokoro'] = k
	from loguru import logger; logger.remove()
	import espeakng_loader; from phonemizer.backend.espeak.wrapper import EspeakWrapper
	EspeakWrapper.set_library(espeakng_loader.get_library_path()); EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
	import phonemizer; from kokoro.model import KModel; from misaki import espeak
	torch.set_num_threads(int(os.environ.get('THREADS', 1))); M = KModel(repo_id='hexgrad/Kokoro-82M', config=f'{K}/config.json', model=f'{K}/kokoro-v1_0.pth').eval(); E2M = espeak.EspeakFallback.E2M
	B = phonemizer.backend.EspeakBackend('en-us', preserve_punctuation=True, with_stress=True, tie='^', language_switch='remove-flags')
def phon(t):
	p = B.phonemize([t.replace('...', '…')])[0].strip()
	for a, b in E2M: p = p.replace(a, b)
	import re; p = re.sub(r'(\S)\u0329', r'ᵊ\1', p).replace(chr(809), '')
	for a, b in [('o^ʊ', 'O'), ('ɜːɹ', 'ɜɹ'), ('ɜː', 'ɜɹ'), ('ɪə', 'iə'), ('ː', ''), ('o', 'ɔ'), ('^', '')]: p = p.replace(a, b)
	return ''.join(c for c in p if c in M.vocab)
def make(who, en, name):
	mix, sp, st = CAST[who]; v = sum(torch.load(f'{K}/{n}.pt', weights_only=True) * w for n, w in mix); p = phon(en); rate = 2 ** (st / 12)
	with torch.no_grad(): o = M(p, v[len(p) - 1], sp / rate, return_output=True)
	a = o.audio.numpy(); d = [int(x) for x in o.pred_dur]; cut = max(0, d[0] - 3); a = a[cut * FR:]; d[0] -= cut; tail = max(0, d[-1] - 2); a = a[:len(a) - tail * FR] if tail else a; d[-1] -= tail
	lip = []; put = lambda c, n: (lip.__setitem__(-1, (c, lip[-1][1] + n)) if lip and lip[-1][0] == c else lip.append((c, n))) if n > 0 else None
	for c, n in zip('_' + p + '_', d):
		s = V.get(c, '_' if c in ' .,!?…;:—' and n > 2 or c == '_' else None)
		if s is None: put(lip[-1][0] if lip else '_', n)
		elif len(s) == 2: put(s[0], n - n // 2); put(s[1], n // 2)
		else: put(s, n)
	a = a / (np.sqrt(np.mean(a[np.abs(a) > .01] ** 2)) + 1e-6) * .11; a = np.tanh(a * 1.1) / 1.1; n = int(SR * .02); a[:n] *= np.linspace(0, 1, n); a[-n:] *= np.linspace(1, 0, n)
	import soundfile as sf; w = f'{W}/{name}.wav'; sf.write(w, a, int(SR * rate)) # 빠르기를 미리 늦춰 두고 높이를 옮긴다
	subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', w, '-af', 'highpass=f=70', '-ar', '24000', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '1.5', f'{OUT}/{name}.ogg'], check=True)
	json.dump(dict(len=round(len(a) / SR / rate, 2), lip=''.join(c + chr(n + 40) for c, x in lip for n in [min(x, 80)]), k=round(FR / SR / rate, 5)), open(f'{W}/{name}.json', 'w'))
rows = lambda s: [l.split('|') for l in s.strip().split('\n')]
idn = lambda *a: hashlib.md5('|'.join(a).encode()).hexdigest()[:10]
def jobs(k):
	if k == 'story': return [(w, en, 's_' + idn(w, ko, en)) for w, ko, en in rows(lines.STORY)]
	J = [(v, en, f'{v}_' + idn(en)) for ko, en in rows(lines.STREET) for v in ['m0', 'm1', 'm2', 'w0', 'w1', 'w2']]
	return J + [(v, en, f'{v}_' + idn(en)) for t in [lines.TALK, lines.MAD] for en in t.split('|') for v in ['m0', 'm1', 'm2', 'w0', 'w1', 'w2']]
if __name__ == '__main__':
	if sys.argv[1] == 'index':
		D = dict(story={}, street={}, talk=[], mad=[]); keep = set(); g = lambda n: (keep.add(n), json.load(open(f'{W}/{n}.json')))[1]
		for w, ko, en in rows(lines.STORY): n = 's_' + idn(w, ko, en); D['story'][w + '|' + ko] = [n, *g(n).values()]
		for ko, en in rows(lines.STREET): n = idn(en); D['street'][ko] = [n, [list(g(f'{v}_{n}').values()) for v in ['m0', 'm1', 'm2', 'w0', 'w1', 'w2']]]
		for k, t in [('talk', lines.TALK), ('mad', lines.MAD)]: D[k] = [[idn(en), [list(g(f'{v}_{idn(en)}').values()) for v in ['m0', 'm1', 'm2', 'w0', 'w1', 'w2']]] for en in t.split('|')]
		json.dump(D, open(f'{OUT}/voice.json', 'w'), ensure_ascii=False, separators=(',', ':'))
		for f in glob.glob(OUT + '/*.ogg'):
			if os.path.basename(f)[:-4] not in keep: os.remove(f); print('지움', f)
	else:
		i, n = map(int, (sys.argv[2] if len(sys.argv) > 2 else '0/1').split('/')); J = [j for j in jobs(sys.argv[1])[i::n] if not (os.path.exists(f'{W}/{j[2]}.json') and os.path.exists(f'{OUT}/{j[2]}.ogg'))]; boot() if J else None
		for w, en, name in J: make(w, en, name)
		print('끝', len(J))
