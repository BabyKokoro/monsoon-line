"""A round that is stopped by one's own helmet, heard from inside it: a blow, the steel that sounds, and then the ears that ring.
All of it is made here, without recordings. Usage: python3 tools/audio/build_helmet.py"""
import numpy as np, wave, pathlib
from scipy.signal import butter, sosfilt
SR = 44100; OUT = pathlib.Path(__file__).resolve().parents[2] / 'game/assets/sounds'
def band(a, f, kind, o=2): return sosfilt(butter(o, f, kind, fs=SR, output='sos'), a)
def save(n, a, peak):
    a = a / np.abs(a).max() * peak; k = int(.03 * SR); a[-k:] *= np.linspace(1, 0, k)
    with wave.open(str(OUT / f'{n}.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((a * 32767).astype('<i2').tobytes())
def steel(seed, base):
    """A shell of steel: tones that do not belong to one chord, each with a close twin that beats against it. The high ones die first, and none of them glides."""
    r = np.random.default_rng(seed); t = np.arange(int(1.1 * SR)) / SR; a = np.zeros(len(t))
    for ratio, gain, fall in ((1., 1., 9.), (1.62, .85, 11.), (2.41, .7, 14.), (3.17, .5, 18.), (4.35, .36, 24.), (5.9, .24, 34.), (7.6, .15, 46.)):
        f = base * ratio * r.uniform(.985, 1.015)
        for twin, g in ((1., 1.), (1.007, .6)): a += gain * g * np.sin(2 * np.pi * f * twin * t + r.uniform(0, 6.3)) * np.exp(-t * fall)
    a *= np.minimum(1, t / .0007); blow = np.sin(2 * np.pi * np.cumsum(70 + 130 * np.exp(-t * 45)) / SR) * np.exp(-t * 17)
    tick = band(r.standard_normal(len(t)), [1200, 6500], 'band') * np.exp(-t * 190)
    room = band(r.standard_normal(len(t)), [300, 1500], 'band') * np.exp(-t * 21) * .10      # the head inside the shell
    return np.tanh((a / np.abs(a).max() * .75 + blow * .95 + tick * .45 + room) * 1.5)
for i, base in enumerate((612., 668.)): save(f'helmet_{i}', steel(11 + i, base), .95)
t = np.arange(int(3.4 * SR)) / SR      # after a blow close by: two high tones that hold and slowly go, a little rough at first
ears = (np.sin(2 * np.pi * 5230 * t) + .55 * np.sin(2 * np.pi * 5247 * t) + .30 * np.sin(2 * np.pi * 7410 * t)) * np.minimum(1, t / .12) * np.exp(-t * .95) * (1 + .12 * np.sin(2 * np.pi * 6.3 * t) * np.exp(-t * 2))
save('ears', ears, .40)
for n in ('helmet_0', 'helmet_1', 'ears'):
    w = wave.open(str(OUT / f'{n}.wav')); a = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768; early, late = (np.abs(np.fft.rfft(a[int(SR * s):int(SR * s) + 5292] * np.hanning(5292))) for s in (.02, .20)); f = np.fft.rfftfreq(5292, 1 / SR)
    print(n, 'loudest tones early', np.sort(f[np.argsort(early)[-5:]]).round(), 'late', np.sort(f[np.argsort(late)[-3:]]).round())
