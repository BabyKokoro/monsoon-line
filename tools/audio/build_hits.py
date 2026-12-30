"""What the shooter hears when a round of his lands: a body (a dull blow with a dry slap on cloth and vest) and a head (short, hard and brighter).
They come through one's own shots, because they sit where a shot has already died away. All of it is made here, without recordings.
Usage: python3 tools/audio/build_hits.py"""
import numpy as np, wave, pathlib
from scipy.signal import butter, sosfilt
SR = 44100; OUT = pathlib.Path(__file__).resolve().parents[2] / 'game/assets/sounds'; N = int(.24 * SR); t = np.arange(N) / SR
def band(a, f, kind='band', o=2): return sosfilt(butter(o, f, kind, fs=SR, output='sos'), a)
def tone(f0, f1, fast, fall): return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * fast)) / SR) * np.exp(-t * fall)
def save(n, a, drive):
    a = np.tanh(a / np.abs(a).max() * drive) * np.minimum(1, t / .0006); a = a / np.abs(a).max() * .95; k = int(.03 * SR); a[-k:] *= np.linspace(1, 0, k)
    with wave.open(str(OUT / f'{n}.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((a * 32767).astype('<i2').tobytes())
    return a
def read(n):
    w = wave.open(str(OUT / f'{n}.wav')); return np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768
for i in range(3):
    r = np.random.default_rng(60 + i); q = r.uniform(.94, 1.06)
    slap = band(r.standard_normal(N), [900 * q, 3600 * q]) * (np.exp(-t * 75) + .8 * np.exp(-np.abs(t - .011) * 260))       # the round, and the cloth right after it
    meat = band(r.standard_normal(N), [240, 900]) * np.exp(-t * 38)
    save(f'own_hit_{i}', tone(330 * q, 118 * q, 60, 26) * .9 + slap * 1.15 + meat * .75, 2.2)
for i in range(2):
    r = np.random.default_rng(80 + i); q = r.uniform(.96, 1.05)
    crack = band(r.standard_normal(N), [2100 * q, 7200]) * (np.exp(-t * 150) + .55 * np.exp(-np.abs(t - .016) * 330))
    knock = sum(g * np.sin(2 * np.pi * f * q * t + p) * np.exp(-t * d) for f, g, d, p in ((760, 1., 48, 0), (1210, .8, 60, 1), (1980, .6, 78, 2), (3050, .35, 95, 3)))
    save(f'own_head_{i}', crack * 1.1 + knock * .9 + tone(260, 130, 70, 34) * .6, 2.0)
# How far they stand out: the hit against one's own shot at the moment when it is heard, between 1 and 6 kHz.
if __name__ == '__main__':
    late = .045
    for gun, level in (('ironhorn', -3.), ('swiftlet', -3.), ('bulkhead', -2.5), ('heron', -2.), ('tern', -3.5)):
        s = band(read(f'shot_{gun}_0'), [1000, 6000])[int(late * SR):int((late + .07) * SR)] * 10 ** (level / 20); line = []
        for h, l in (('own_hit_0', -9.), ('own_head_0', -8.)):
            a = band(read(h), [1000, 6000])[:len(s)] * 10 ** (l / 20); line.append(f'{h} {10 * np.log10((a * a).mean() / (s * s).mean()):+.1f} dB')
        print(gun, *line)
