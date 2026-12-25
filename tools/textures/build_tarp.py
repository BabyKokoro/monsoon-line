"""Canvas tarp: long folds, a tight weave, water stains. Tiles over 4 m. Usage: python3 build_tarp.py"""
import pathlib
import cv2
import numpy as np
OUT = pathlib.Path(__file__).resolve().parents[2] / 'game/assets'
N = 1024
rng = np.random.default_rng(11)

def soft(sx, sy):
    """Tiling noise, blurred by sx, sy pixels, scaled to 0..1."""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    y, x = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing='ij')
    a = np.real(np.fft.ifft2(f * np.exp(-2 * np.pi ** 2 * ((x * sx) ** 2 + (y * sy) ** 2))))
    return (a - a.min()) / (a.max() - a.min())

ridge = lambda a: (1 - np.abs(a * 2 - 1)) ** 3
folds = ridge(soft(16, 90)) * 1.0 + ridge(soft(60, 14)) * 0.55 + soft(5, 26) * 0.35
u = np.arange(N) * 2 * np.pi / N
weave = 0.5 * np.maximum(np.sin(u * 170)[None, :] * np.ones((N, 1)), np.sin(u * 170)[:, None] * np.ones((1, N)))
h = folds * 9.0 + weave * 0.12
dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * 0.5
nx, ny = -dx, -dy
length = np.sqrt(nx * nx + ny * ny + 1)
stain = np.clip((soft(40, 60) - 0.45) * 3, 0, 1) * 0.6 + np.clip((soft(7, 9) - 0.55) * 3, 0, 1) * 0.25
detail = np.stack([nx / length * 0.5 + 0.5, ny / length * 0.5 + 0.5, 0.80 - 0.22 * stain], -1)
base = np.array([0.560, 0.350, 0.070]) * (0.80 + 0.30 * folds / folds.max())[..., None] * (1 - 0.45 * stain)[..., None] * (1 + weave * 0.03)[..., None]
for name, a in (('colour', base), ('detail', detail)):
    cv2.imwrite(str(OUT / f'tex_tarp_{name}.png'), (np.clip(a, 0, 1)[..., ::-1] * 255 + 0.5).astype(np.uint8))
print('TARP OK')
