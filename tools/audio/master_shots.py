"""Makes the shots firmer: more weight below, more bite above, and denser, without cutting the first crack off.
Always starts from the recordings as they were in commit SOURCE, so it can be run again and again. Usage: python3 tools/audio/master_shots.py"""
import io, subprocess, wave, pathlib, numpy as np
from scipy.signal import butter, sosfilt
SOURCE = 'a824020'; HERE = pathlib.Path(__file__).resolve().parents[2]; DIR = 'game/assets/sounds'
# level: the loudest tenth of a second, in dB. low and high: dB added below 170 Hz and between 1.8 and 5 kHz
GUNS = {'ironhorn': (-8.8, 3.5, 2.5, 3), 'swiftlet': (-10.6, 4.0, 2.5, 3), 'bulkhead': (-6.6, 2.5, 2.0, 2), 'heron': (-6.6, 3.0, 2.0, 2), 'tern': (-11.2, 4.0, 2.0, 3)}
FAR = {'ironhorn': -14., 'swiftlet': -15., 'bulkhead': -12.5, 'heron': -12., 'tern': -16.}
def read(n):
    w = wave.open(io.BytesIO(subprocess.run(['git', 'show', f'{SOURCE}:{DIR}/{n}.wav'], capture_output=True, check=True, cwd=HERE).stdout)); a = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float) / 32768
    return a.reshape(-1, w.getnchannels()).T, w.getframerate()
def level(a, sr):
    n = sr // 10; m = (a ** 2).mean(0); return 10 * np.log10(max(m[i:i + n].mean() for i in range(0, max(1, len(m) - n), n // 4)))
def band(a, sr, f, kind, o=1): return sosfilt(butter(o, f, kind, fs=sr, output='sos'), a)
def master(a, sr, goal, low, high):
    a = a + band(a, sr, 170, 'low') * (10 ** (low / 20) - 1) + band(a, sr, [1800, 5000], 'band') * (10 ** (high / 20) - 1); a /= np.abs(a).max(); drive = 1.
    for _ in range(60):       # just as much drive as the level asks for
        y = np.tanh(a * drive); y = y / np.abs(y).max() * .96
        if level(y, sr) >= goal: break
        drive *= 1.05
    return y, drive
def save(n, a, sr):
    with wave.open(str(HERE / DIR / f'{n}.wav'), 'wb') as w: w.setnchannels(len(a)); w.setsampwidth(2); w.setframerate(sr); w.writeframes((a.T * 32767).astype('<i2').tobytes())
for g, (goal, low, high, many) in GUNS.items():
    for i in range(many): a, sr = read(f'shot_{g}_{i}'); y, d = master(a, sr, goal, low, high); save(f'shot_{g}_{i}', y, sr); print(f'shot_{g}_{i}  {level(a, sr):6.1f} -> {level(y, sr):6.1f} dB   drive {d:.2f}')
    a, sr = read('far_' + g); y, d = master(a, sr, FAR[g], 2., 1.); save('far_' + g, y, sr); print(f'far_{g}  {level(a, sr):6.1f} -> {level(y, sr):6.1f} dB   drive {d:.2f}')
