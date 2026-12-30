"""The C4: a key on its pad, the tone when it is armed, the quiet beep while it lies there, and the case being set down.
All of it is made here, without recordings. Usage: python3 tools/audio/build_charge.py"""
import numpy as np, wave, pathlib
from scipy.signal import butter, sosfilt
SR = 44100; OUT = pathlib.Path(__file__).resolve().parents[2] / 'game/assets/sounds'; r = np.random.default_rng(4)
def band(a, f, kind, o=2): return sosfilt(butter(o, f, kind, fs=SR, output='sos'), a)
def save(n, a, peak):
    a = a / np.abs(a).max() * peak; k = int(.01 * SR); a[-k:] *= np.linspace(1, 0, k)
    with wave.open(str(OUT / f'{n}.wav'), 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((a * 32767).astype('<i2').tobytes())
def tone(f, long, hold):   # a small buzzer in a box: a soft square with its first odd partials
    t = np.arange(int(long * SR)) / SR; a = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.5 for k in (1, 3, 5)); return a * np.minimum(1, t / .002) * np.where(t < hold, 1, np.exp(-(t - hold) * 90))
def click(long, f, fall): t = np.arange(int(long * SR)) / SR; return band(r.standard_normal(len(t)), f, 'band') * np.exp(-t * fall)
def mix(*q):
    a = np.zeros(max(int(s * SR) + len(x) for s, x, _ in q)); 
    for s, x, g in q: i = int(s * SR); a[i:i + len(x)] += x / np.abs(x).max() * g
    return a
save('c4_key', mix((0, click(.05, [900, 5200], 210), .55), (.012, tone(1870, .13, .070), .8)), .75)
save('c4_armed', mix((0, tone(1870, .12, .07), .7), (.13, tone(1870, .12, .07), .7), (.26, tone(2500, .50, .34), .85)), .8)
save('c4_beep', mix((0, tone(2240, .16, .075), 1.)), .7)
t = np.arange(int(.5 * SR)) / SR; thud = np.sin(2 * np.pi * np.cumsum(62 + 90 * np.exp(-t * 50)) / SR) * np.exp(-t * 22)
save('c4_down', mix((0, thud, .9), (.002, click(.25, [250, 1800], 38), .5), (.055, click(.12, [1500, 6000], 90), .22)), .9)
