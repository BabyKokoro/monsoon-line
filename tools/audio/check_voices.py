"""Lets a speech recogniser listen to every line in game/assets/voices: among all lines, does it hear the right one?
pip install pocketsphinx scipy soundfile, then: python3 tools/audio/check_voices.py"""
import json, pathlib, re, numpy as np, soundfile as sf
from scipy.signal import resample_poly
from pocketsphinx import Decoder
HERE = pathlib.Path(__file__).resolve().parents[2]; book = json.loads((HERE / 'game/data/voices.json').read_text())
WORDS = {'flashbang': 'flash bang', 'headshot': 'head shot', 'reloading': 'reloading', 'ct': 'c t', 'unstoppable': 'unstoppable'}
def plain(t): return ' '.join(WORDS.get(w, w) for w in re.sub(r"[^a-z ]", '', t.lower()).split())
said = {}
for line, v in book['announcer'].items(): said['announcer_' + line] = plain(v['text'])
for voice in book['voices']:
    for line, texts in book['radio'].items():
        for i, t in enumerate(texts): said[f'{voice}_{line}_{i}'] = plain(t)
def hear(names, noise=None):      # noise: dB of battle noise under the voice, against the voice itself
    d = Decoder(lm=None, loglevel='FATAL'); have = [t for t in sorted({said[n] for n in names}) if all(d.lookup_word(w) for w in t.split())]
    d.add_jsgf_string('all', '#JSGF V1.0; grammar g; public <s> = ' + ' | '.join(have) + ' ;'); d.activate_search('all'); right = 0; wrong = []; skipped = []
    for n in names:
        if said[n] not in have: skipped.append(n); continue
        a, sr = sf.read(HERE / f'game/assets/voices/{n}.wav'); v = book['announcer'].get(n.removeprefix('announcer_'), {}); a = a[int(.1 * sr):int((v['word'] + .12) * sr)] if v.get('firm') == 3 else a; a = resample_poly(a, 2, 3); a = np.concatenate([np.zeros(3000), a / np.abs(a).max() * .7, np.zeros(4000)])
        if noise is not None: rng = np.random.default_rng(5); a = a + np.convolve(rng.standard_normal(len(a)), np.ones(6) / 6, 'same') / .41 * np.sqrt((a ** 2).mean()) * 10 ** (noise / 20); a = a / np.abs(a).max() * .7
        d.start_utt(); d.process_raw((a * 32000).astype('<i2').tobytes(), full_utt=True); d.end_utt(); h = d.hyp(); got = h.hypstr if h else ''
        if got == said[n]: right += 1
        else: wrong.append(f'{n}: "{said[n]}" heard as "{got}"')
    print(f'{right} of {len(names) - len(skipped)} right', '| words the recogniser does not know:', skipped)
    if noise is None: [print('  ', w) for w in wrong[:12]]
hear([n for n in said if n.startswith('announcer')]); radio = [n for n in said if not n.startswith('announcer')]; hear(radio)
print('and in the noise of a fight, dB of noise against the voice:')
for db in (-14., -11., -8., -5.): print(db, end='  '); hear(radio, db)
